#!/usr/bin/env bash
set -euo pipefail
version=$(curl -fsSL https://lmstudio.ai/install.sh | sed -n 's/^APP_VERSION="\([^"]*\)"$/\1/p')
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+-[0-9]+$ ]]
printf 'version=%s\n' "$version"
if [[ $# == 1 ]]; then
  [[ $version == "$1" ]]
  exit
fi
[[ $GITHUB_EVENT_NAME == schedule ]] || exit 0

# A partial previous delivery must not suppress the scheduled rebuild.
for prefix in '' gateway-; do
  expected=''
  for registry in ghcr.io forgejo.treyturner.info; do
    for tag in "$version" latest; do
      ref="$registry/treyturner/llmster:$prefix$tag"
      digest=$(docker buildx imagetools inspect "$ref" --format '{{.Manifest.Digest}}') || exit 0
      [[ $digest =~ ^sha256:[a-f0-9]{64}$ && $digest == "${expected:-$digest}" ]] || exit 0
      expected=$digest
    done
  done
done
echo skip=true
