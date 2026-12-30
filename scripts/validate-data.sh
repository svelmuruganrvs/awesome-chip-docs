#!/usr/bin/env bash
# Checks data files offline: shape, HTTPS, duplicates and official domains.
set -euo pipefail
# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
require jq

# Architecture manuals come from the owner of the instruction set.
readonly SHARED_DOMAINS='["support.arm.com","docs.riscv.org"]'
readonly RULES='
  def host: capture("^https://(?<h>[^/]+)").h;
  def official($domains): host as $h
    | any($domains[]; . as $d | $h == $d or ($h | endswith("." + $d)));
  ["iot","secure","mcu","classic","logic"] as $categories
  | ["product","datasheet","manual","architecture","schematic","errata"] as $kinds
  | (.domains + $shared) as $domains
  | (if (.portal | test("^https://")) and (.portal | official($domains)) then empty
     else "portal is not an official HTTPS URL" end),
    ((.chips | group_by(.family)[] | select(length > 1) | "duplicate family: " + .[0].family)),
    (.chips[] | . as $chip
      | (if $categories | index($chip.category) then empty
         else "\(.family): unknown category \(.category)" end),
        (if (.links | length) == 0 then "\(.family): no links" else empty end),
        (.links | to_entries[] | .key as $kind
          | if ($kinds | index($kind)) == null then "\($chip.family): unknown link type \($kind)"
            elif (.value | test("^https://[^ |)]+$") | not) then "\($chip.family): bad URL \(.value)"
            elif (.value | official($domains) | not) then "\($chip.family): not an official domain \(.value)"
            else empty end))
'

failures=0
while IFS= read -r file; do
  jq empty "$file" || die "invalid JSON: $file"
  while IFS= read -r problem; do
    printf '%s: %s\n' "$(basename "$file")" "$problem" >&2
    failures=$((failures + 1))
  done < <(jq -r --argjson shared "$SHARED_DOMAINS" "$RULES" "$file" || echo "could not be read")
done < <(vendor_files)

jq -e '(.architectures + .vendors) | all(.name != "" and (.url | test("^https://")))' \
  "$PORTALS_FILE" >/dev/null || die "invalid entry in portals.json"

(( failures == 0 )) || die "$failures problem(s) found"
echo "Data is valid."
