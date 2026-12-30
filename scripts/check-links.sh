#!/usr/bin/env bash
# Checks every URL online.
#   OK       page or PDF loads
#   BLOCKED  site refuses scripts (401, 403, 429, or 404 from nxp.com) or did not
#            answer; check by hand
#   DEAD     missing page, or a PDF link that now returns a web page
# Exits 1 only when a link is DEAD.
set -euo pipefail
# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
require jq curl

readonly JOBS="${JOBS:-4}"
readonly CONNECT_TIMEOUT="${CONNECT_TIMEOUT:-15}"

# Pure decision: status, content type, requested URL, final URL -> verdict.
classify() {
  local status="$1" type="$2" url="$3" final="$4"
  case "$status" in
    404)
      # nxp.com answers 404 to scripts even when the page loads in a browser.
      if [[ "$url" =~ ^https://([^/]+\.)?nxp\.com/ ]]; then echo BLOCKED
      else echo DEAD; fi ;;
    410) echo DEAD ;;
    2??)
      if [[ "$final" =~ /404/?$ ]]; then echo DEAD
      elif [[ "$url" == *.pdf && "$type" == text/html* ]]; then echo DEAD
      else echo OK; fi ;;
    *) echo BLOCKED ;;
  esac
}

check_url() {
  local url="$1" result status type final
  # Range keeps PDF downloads small; --max-time covers servers that ignore it.
  result="$(curl --silent --location --range 0-1023 --output /dev/null \
    --connect-timeout "$CONNECT_TIMEOUT" --max-time 40 --retry 1 \
    --user-agent 'Mozilla/5.0 (compatible; awesome-chip-docs-link-check)' \
    --write-out '%{http_code}\t%{content_type}\t%{url_effective}' "$url")" || true
  status="$(cut -f1 <<<"$result")"
  type="$(cut -f2 <<<"$result")"
  final="$(cut -f3 <<<"$result")"
  printf '%s\t%s\t%s\n' "$(classify "$status" "$type" "$url" "$final")" "${status:-000}" "$url"
}

main() {
  local report
  export -f check_url classify
  export CONNECT_TIMEOUT
  # shellcheck disable=SC2016
  report="$(all_urls | xargs -P "$JOBS" -I{} bash -c 'check_url "$1"' _ {} | LC_ALL=C sort)"
  printf '%s\n' "$report"
  printf '\nSummary:\n'
  cut -f1 <<<"$report" | sort | uniq -c
  if grep -q '^DEAD' <<<"$report"; then exit 1; fi
}

# Lets tests source this file without running the network check.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
