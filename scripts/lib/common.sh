#!/usr/bin/env bash
# Shared paths and data access. No output formatting and no network calls here.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DATA_DIR="${ROOT_DIR}/data"
PORTALS_FILE="${DATA_DIR}/portals.json"
export ROOT_DIR DATA_DIR PORTALS_FILE

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

require() {
  local tool
  for tool in "$@"; do
    command -v "$tool" >/dev/null 2>&1 || die "missing required tool: $tool"
  done
}

# Prints every vendor file, one per line (portals.json has its own shape).
vendor_files() {
  find "$DATA_DIR" -maxdepth 1 -name '*.json' ! -name 'portals.json' | LC_ALL=C sort
}

# Fills VENDOR_FILES. A loop rather than mapfile, so the bash 3.2 on macOS works.
load_vendor_files() {
  local file
  VENDOR_FILES=()
  while IFS= read -r file; do VENDOR_FILES+=("$file"); done < <(vendor_files)
}

# Prints every unique URL in the data set.
all_urls() {
  load_vendor_files
  {
    jq -r '.portal, (.chips[].links[])' "${VENDOR_FILES[@]}"
    jq -r '(.architectures + .vendors)[].url' "$PORTALS_FILE"
  } | LC_ALL=C sort -u
}
