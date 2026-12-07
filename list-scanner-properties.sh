#!/usr/bin/env bash
# Lists the Dependency-Track config properties that belong to scanners or
# analyzers, so the property names used by configure-scanners-job.yaml can be
# checked against the running version.
#
# Required environment:
#   DTRACK_URL        base URL of Dependency-Track
#   DTRACK_PASSWORD   admin password
#
# Optional environment:
#   DTRACK_USERNAME   admin account name (default: admin)
#   FILTER            case-insensitive regex on the group name
#                     (default: scanner|analyzer, use . to list everything)

set -Eeuo pipefail

: "${DTRACK_URL:?DTRACK_URL is required}"
: "${DTRACK_PASSWORD:?DTRACK_PASSWORD is required}"
username="${DTRACK_USERNAME:-admin}"
filter="${FILTER:-scanner|analyzer}"

login_status=$(curl -s -o /dev/null -w '%{http_code}' -X POST "$DTRACK_URL/api/v1/user/login" \
  --data-urlencode "username=$username" \
  --data-urlencode "password=$DTRACK_PASSWORD")
echo "login status: $login_status" >&2

jwt=$(curl -sS -X POST "$DTRACK_URL/api/v1/user/login" \
  --data-urlencode "username=$username" \
  --data-urlencode "password=$DTRACK_PASSWORD")

response_file=$(mktemp)
trap 'rm -f "$response_file"' EXIT

list_status=$(curl -sS -o "$response_file" -w '%{http_code}' \
  -H "Authorization: Bearer $jwt" "$DTRACK_URL/api/v1/configProperty")
echo "configProperty status: $list_status" >&2

if [ "$list_status" != "200" ]; then
  cat "$response_file" >&2
  exit 1
fi

total=$(jq 'length' "$response_file")
echo "properties returned: $total" >&2

jq -r --arg filter "$filter" \
  '.[] | select(.groupName | test($filter; "i")) | "\(.groupName) \(.propertyName) \(.propertyType)"' \
  "$response_file"

echo "group names present:" >&2
jq -r '.[].groupName' "$response_file" | sort -u >&2
