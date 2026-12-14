#!/bin/bash
set -euo pipefail

if [[ $# -gt 1 || ($# -eq 1 && "$1" != --publish) ]]; then
    printf 'Usage: %s [--publish]\n' "$0" >&2
    exit 64
fi

repo="$(cd -- "$(dirname -- "$0")/.." && pwd)"
temp_root="${TMPDIR:-/tmp}"
staging="$(mktemp -d "${temp_root%/}/solem-content.XXXXXX")"
trap 'rm -rf -- "$staging"' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

catalog_url=https://solem-content.pages.dev/v1/catalog.json
manifest="$staging/public/v1/catalog.json"
previous="$staging/previous-catalog.json"

fetch_catalog() {
    curl -q --fail --silent --show-error --max-time 30 --max-filesize 524288 \
        --header 'Cache-Control: no-cache' --output "$1" "$catalog_url?check=${staging##*.}-$2"
}

python3 "$repo/Content/build.py" "$staging/public"
if ! fetch_catalog "$previous" before; then
    printf 'Could not fetch the currently published Solem catalog.\n' >&2
    exit 1
fi
mkdir -p "$staging/tmp"
TMPDIR="$staging/tmp" swiftc -parse-as-library -module-cache-path "$staging/module-cache" \
    "$repo/Shared/ContentCatalog.swift" "$repo/Content/Validate.swift" -o "$staging/validate-catalog"
"$staging/validate-catalog" "$manifest" "$previous"

if [[ $# -eq 0 ]]; then
    exit 0
fi

wrangler="$(command -v "${WRANGLER:-wrangler}")" || {
    printf 'Wrangler is required for --publish. Set WRANGLER to the existing executable.\n' >&2
    exit 1
}
case "$wrangler" in
    /*) ;;
    *) wrangler="$PWD/$wrangler" ;;
esac
(
    cd -- "$staging"
    "$wrangler" pages deploy public --project-name solem-content --branch main
)

online="$staging/published-catalog.json"
if ! fetch_catalog "$online" after || ! cmp -s "$manifest" "$online"; then
    printf 'Upload completed, but the production catalog could not be verified at %s.\n' "$catalog_url" >&2
    exit 1
fi
printf 'Verified published catalog at %s\n' "$catalog_url"
