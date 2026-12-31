#!/usr/bin/env bash
set -euo pipefail
cid=$(docker run -d --network none -e LISTEN_PORT=1234 \
  -e LM_API_TOKEN=sk-lm-abcdefgh:01234567890123456789 "llmster:$1")
trap 'docker rm -fv "$cid" >/dev/null' EXIT
docker exec -i "$cid" bash -seu -- "$1" "$2" <<'CHECK'
set -o pipefail
installed=$(cat /root/version)
echo "Installed $installed"
[[ $installed == "$2" || $installed == "$2"-linux-x64* ]]
cd "/root/.lmstudio/llmster/$installed/.bundle/bin/extensions/backends"
shopt -s nullglob
backends=(llama* vendor/linux-llama*)
if [[ $1 == gateway ]]; then
  (( ${#backends[@]} == 0 ))
else
  (( ${#backends[@]} > 0 ))
fi
url=http://127.0.0.1:1234/v1/models
code=$(curl -sS --retry 45 --retry-connrefused --retry-delay 1 --max-time 5 \
  -o /dev/null -w '%{http_code}' "$url")
[[ $code == 401 ]]
curl -fsS --max-time 15 -H "Authorization: Bearer $LM_API_TOKEN" "$url" |
  jq -e '.data | type == "array"'
CHECK
