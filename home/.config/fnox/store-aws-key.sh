#!/usr/bin/env bash
# Reads AWS_ACCESS_KEY_ID=... and AWS_SECRET_ACCESS_KEY=... on stdin and stores
# them in the Keychain for `fnox exec -P aws-admin`. Where each one goes is
# declared in config.toml next to this script.
set -euo pipefail; set +x
F=$(cd ~ && mise which fnox); id=""; secret=""
while IFS='=' read -r n v; do case "$n" in AWS_ACCESS_KEY_ID) id="$v";; AWS_SECRET_ACCESS_KEY) secret="$v";; esac; done
[[ -n "$id" && -n "$secret" ]]
cd "$(mktemp -d)"
printf '%s' "$secret" | "$F" set AWS_SECRET_ACCESS_KEY --global -P aws-admin
printf '%s' "$id" | "$F" set AWS_ACCESS_KEY_ID --global -P aws-admin
