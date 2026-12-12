#!/bin/bash
# Decide whether pending update changes (working tree vs HEAD) stay within the
# same major version for Betterbird, noVNC and websockify. Same-major updates
# are safe to auto-merge once CI passes; major upgrades need manual review.
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'
fail() { printf "${RED}%s${NC}\n" "$*" >&2; exit 1; }

major() { printf '%s\n' "${1%%.*}"; }
dockerfile_arg() { sed -n "s/^ARG $1=//p" | head -n 1; }

SAME_MAJOR=true
compare() {
    local name="$1" old="$2" new="$3"
    [[ "$old" =~ ^[0-9]+\. && "$new" =~ ^[0-9]+\. ]] || fail "Cannot parse $name version: '$old' -> '$new'"
    if [[ "$(major "$old")" != "$(major "$new")" ]]; then
        printf "${YELLOW}%s: major upgrade %s -> %s (manual review required)${NC}\n" "$name" "$old" "$new"
        SAME_MAJOR=false
    else
        printf "${GREEN}%s: %s -> %s${NC}\n" "$name" "$old" "$new"
    fi
}

compare Betterbird "$(git show HEAD:VERSION)" "$(<VERSION)"
for arg in NOVNC_VERSION WEBSOCKIFY_VERSION; do
    compare "$arg" "$(git show HEAD:Dockerfile | dockerfile_arg "$arg")" "$(dockerfile_arg "$arg" < Dockerfile)"
done

printf 'same_major=%s\n' "$SAME_MAJOR"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    printf 'same_major=%s\n' "$SAME_MAJOR" >> "$GITHUB_OUTPUT"
fi
