#!/usr/bin/env bash
set -Eeuo pipefail

# Membuat daftar seluruh artefak dalam repository aplikasi.
# Pemakaian:
#   ./scripts/list-artifacts.sh [folder-artifacts] [file-output]
# Default:
#   folder-artifacts = artifacts
#   file-output      = artifacts.manifest

ARTIFACT_DIR="${1:-artifacts}"
OUTPUT_FILE="${2:-artifacts.manifest}"

if [[ ! -d "${ARTIFACT_DIR}" ]]; then
  echo "Folder artefak tidak ditemukan: ${ARTIFACT_DIR}" >&2
  exit 1
fi

TEMP_FILE="$(mktemp)"
trap 'rm -f "$TEMP_FILE"' EXIT

{
  printf '# Felino artifact manifest\n'
  printf '# path\tsize_bytes\tsha256\ttype\n'
  find "${ARTIFACT_DIR}" -type f -print0 \
    | sort -z \
    | while IFS= read -r -d '' artifact; do
        size="$(stat -c '%s' "$artifact")"
        sha256="$(sha256sum "$artifact" | awk '{print $1}')"
        type="$(file -b "$artifact" | tr '\t\n' '  ' | sed 's/[[:space:]]\+/ /g; s/[[:space:]]$//')"
        printf '%s\t%s\t%s\t%s\n' "$artifact" "$size" "$sha256" "$type"
      done
} > "$TEMP_FILE"

mv "$TEMP_FILE" "$OUTPUT_FILE"
count="$(grep -vc '^#' "$OUTPUT_FILE" || true)"
printf 'Manifest dibuat: %s (%s artefak)\n' "$OUTPUT_FILE" "$count"
