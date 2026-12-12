#!/bin/bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"
git init -q
git config user.email test@example.invalid
git config user.name test
write() {
    printf '%s\n' "$1" > VERSION
    printf 'ARG BETTERBIRD_VERSION=%s\nARG NOVNC_VERSION=%s\nARG WEBSOCKIFY_VERSION=%s\n' "$1" "$2" "$3" > Dockerfile
}
write 153.7.0esr-bb13 1.7.0 0.13.0
git add -A && git commit -qm base
expect() {
    local want="$1"
    shift
    write "$@"
    [[ "$(bash "$ROOT/scripts/check-update-major.sh" | tail -n 1)" == "same_major=$want" ]] || { echo "Expected same_major=$want for $*" >&2; exit 1; }
}
expect true 153.7.0esr-bb13 1.7.0 0.13.0
expect true 153.9.0esr-bb15 1.7.0 0.13.0
expect true 153.9.0esr-bb15 1.8.2 0.14.0
expect false 160.0.0esr-bb1 1.7.0 0.13.0
expect false 153.9.0esr-bb15 2.0.0 0.13.0
expect false 153.7.0esr-bb13 1.7.0 1.0.0
# Unparseable versions must fail rather than silently allow auto-merge.
printf 'ARG NOVNC_VERSION=1.7.0\nARG WEBSOCKIFY_VERSION=0.13.0\n' > Dockerfile
printf '%s\n' 153.7.0esr-bb13 > VERSION
sed -i '/NOVNC_VERSION/d' Dockerfile
if bash "$ROOT/scripts/check-update-major.sh" >/dev/null 2>&1; then echo 'Expected failure on missing version' >&2; exit 1; fi
echo 'check-update-major tests passed'
