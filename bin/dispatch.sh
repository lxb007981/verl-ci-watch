#!/usr/bin/env bash
# Called by the server's cron. GitHub Actions still runs bin/daily.sh.
set -euo pipefail

token_file="$HOME/.config/verl-ci-watch/token"
printf '%s ' "$(date -Is)"
token=$(<"$token_file")
if [[ -z "$token" ]]; then
  echo "Skipped dispatch (empty token file)"
  exit 0
fi
if [[ ! "$token" =~ ^[a-zA-Z0-9_]+$ ]]; then
  echo "Expected a single GitHub token in $token_file" >&2
  exit 1
fi

# Read the authorization header from stdin to keep it out of process listings.
printf 'Authorization: Bearer %s\n' "$token" |
  curl -q --silent --show-error --fail --output /dev/null \
    --write-out 'daily.yml dispatch HTTP %{http_code}\n' \
    --connect-timeout 10 --max-time 30 --retry 3 --retry-connrefused \
    --header @- --header 'Accept: application/vnd.github+json' \
    --header 'Content-Type: application/json' \
    --header 'X-GitHub-Api-Version: 2026-03-10' \
    --data '{"ref":"main","inputs":{"scheduled":"true"}}' \
    https://api.github.com/repos/lxb007981/verl-ci-watch/actions/workflows/daily.yml/dispatches
