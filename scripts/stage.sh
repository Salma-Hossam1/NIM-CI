#!/usr/bin/env bash
set -euo pipefail

CONFIG_NAME="${CONFIG_NAME:-github-main}"

FILES=$(cd nginx && find . -type f | while read -r f; do
  jq -n --arg name "/etc/nginx/${f#./}" \
        --arg c "$(base64 -w0 "$f")" \
        '{name:$name, contents:$c}'
done | jq -s .)

jq -n \
  --arg name "$CONFIG_NAME" \
  --arg sha  "$GITHUB_SHA" \
  --arg ts   "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --argjson files "$FILES" '{
    name: $name,
    configFiles: { rootDir: "/etc/nginx", files: $files },
    externalIdType: "git",
    externalId: $sha,
    updateTime: $ts
  }' > payload.json

curl -sSf -k -u "$NIM_USERNAME:$NIM_PASSWORD" \
  -X POST "$NIM_URL/api/platform/v1/configs" \
  -H "Content-Type: application/json" \
  --data @payload.json
