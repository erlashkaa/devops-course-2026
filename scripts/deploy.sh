#!/usr/bin/env bash
# Доставка статического ресурса на devops-vm.
# Использование: scripts/deploy.sh [--dry-run]
set -euo pipefail

REMOTE="devops"
REMOTE_DIR="/var/www/devops-site"
SITE_URL="https://devops.local"
CA_CERT="${HOME}/devops.crt"
REPO_ROOT="$(git rev-parse --show-toplevel)"
LOCAL_DIR="${REPO_ROOT}/site/"
DRY_RUN=0

cleanup_error() {
    local code=$?
    printf 'Deployment failed (exit code %d).\n' "$code" >&2
    exit 1
}
trap cleanup_error ERR

if (( $# > 1 )); then
    printf 'Usage: %s [--dry-run]\n' "$0" >&2
    exit 1
fi
if (( $# == 1 )); then
    if [[ "$1" != "--dry-run" ]]; then
        printf 'Unknown argument: %s\n' "$1" >&2
        exit 1
    fi
    DRY_RUN=1
fi

if [[ ! -f "${LOCAL_DIR}index.html" ]]; then
    printf 'Required file is missing: site/index.html\n' >&2
    exit 1
fi

if [[ -n "$(git -C "$REPO_ROOT" status --porcelain)" ]]; then
    printf 'Repository contains uncommitted changes; deployment aborted.\n' >&2
    exit 1
fi

RSYNC_OPTIONS=(-avz --delete --chmod=D755,F644)
if (( DRY_RUN )); then
    RSYNC_OPTIONS+=(--dry-run)
fi

rsync "${RSYNC_OPTIONS[@]}" \
    -e "ssh -o BatchMode=yes -o ConnectTimeout=5" \
    "$LOCAL_DIR" "${REMOTE}:${REMOTE_DIR}/"

if (( DRY_RUN )); then
    printf 'Dry run completed; server content was not changed.\n'
    exit 0
fi

curl --fail --silent --show-error --cacert "$CA_CERT" "$SITE_URL" >/dev/null
printf 'Deployment succeeded: %s\n' "$(git -C "$REPO_ROOT" rev-parse --short HEAD)"
