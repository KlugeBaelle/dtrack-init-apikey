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

jwt=$(curl -sf -X POST "$DTRACK_URL/api/v1/user/login" \
  --data-urlencode "username=$username" \
  --data-urlencode "password=$DTRACK_PASSWORD")

curl -sf -H "Authorization: Bearer $jwt" "$DTRACK_URL/api/v1/configProperty" \
  | jq -r --arg filter "$filter" \
      '.[] | select(.groupName | test($filter; "i")) | "\(.groupName) \(.propertyName) \(.propertyType)"'
