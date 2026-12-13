#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANIFEST="${1:-${ROOT_DIR}/config/artifacts.txt}"
OUT_DIR="${ROOT_DIR}/config/includes.chroot/opt/felino-artifacts"
OUT_MANIFEST="${OUT_DIR}/manifest.txt"

[[ -f "${MANIFEST}" ]] || { echo "Manifest tidak ditemukan: ${MANIFEST}" >&2; exit 1; }
command -v curl >/dev/null || { echo "curl wajib tersedia." >&2; exit 1; }
command -v sha256sum >/dev/null || { echo "sha256sum wajib tersedia." >&2; exit 1; }

rm -rf "${OUT_DIR}"
mkdir -p "${OUT_DIR}"
printf '# type|local_file|install_path\n' > "${OUT_MANIFEST}"

index=0
while IFS='|' read -r type url sha256 install_path || [[ -n "${type:-}" ]]; do
  type="${type:-}"
  [[ -z "${type}" || "${type}" == \#* ]] && continue
  [[ "${type}" == "binary" || "${type}" == "deb" ]] || { echo "Tipe artefak tidak valid: ${type}" >&2; exit 1; }
  [[ "${url}" =~ ^https:// ]] || { echo "URL harus HTTPS: ${url}" >&2; exit 1; }
  [[ "${sha256}" =~ ^[A-Fa-f0-9]{64}$ ]] || { echo "SHA-256 tidak valid untuk ${url}" >&2; exit 1; }
  if [[ "${type}" == "binary" && "${install_path}" != /* ]]; then
    echo "install_path binary harus absolut: ${install_path}" >&2
    exit 1
  fi

  index=$((index + 1))
  filename="$(basename "${url%%\?*}")"
  [[ -n "${filename}" && "${filename}" != "/" ]] || filename="artifact-${index}"
  local_file="${OUT_DIR}/${index}-${filename}"
  echo "Mengunduh ${type}: ${url}"
  curl --fail --location --silent --show-error --retry 3 "${url}" -o "${local_file}"
  actual="$(sha256sum "${local_file}" | awk '{print $1}')"
  [[ "${actual,,}" == "${sha256,,}" ]] || { echo "Checksum gagal: ${url}" >&2; exit 1; }
  printf '%s|%s|%s\n' "${type}" "${local_file}" "${install_path}" >> "${OUT_MANIFEST}"
done < "${MANIFEST}"

echo "Manifest artefak dibuat: ${OUT_MANIFEST} (${index} artefak)"
