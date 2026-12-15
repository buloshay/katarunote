#!/usr/bin/env bash
# Deploy KataruNote（語るノート）static showcase, Privacy Policy & Support pages to https://demo2b.com/KataruNote/
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
WEB_DIR="${PROJECT_ROOT}/AppStore/web"

REMOTE="${REMOTE:-root@45.207.215.241}"
STACK_DIR="${STACK_DIR:-/opt/dujiao_shop}"
REMOTE_STATIC_DIR="${STACK_DIR}/static/KataruNote"
SSH_BIND_ADDR="${SSH_BIND_ADDR:-$(ipconfig getifaddr en0 2>/dev/null || true)}"

SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=15)
if [[ -n "${SSH_BIND_ADDR}" ]]; then
  SSH_OPTS+=(-b "${SSH_BIND_ADDR}")
fi
SSH=(ssh "${SSH_OPTS[@]}")
SSH_RSYNC_CMD="ssh ${SSH_OPTS[*]}"

if [[ ! -d "${WEB_DIR}" ]]; then
  echo "Error: static web directory missing at ${WEB_DIR}" >&2
  exit 1
fi

echo "[deploy_demo2b] Syncing ${WEB_DIR}/ -> ${REMOTE}:${REMOTE_STATIC_DIR}/"
"${SSH[@]}" "${REMOTE}" "mkdir -p ${REMOTE_STATIC_DIR}"
rsync -az --delete -e "${SSH_RSYNC_CMD}" "${WEB_DIR}/" "${REMOTE}:${REMOTE_STATIC_DIR}/"

echo "[deploy_demo2b] Setting permissions, validating & reloading Caddy on ${REMOTE}..."
"${SSH[@]}" "${REMOTE}" "chmod -R a+rX ${REMOTE_STATIC_DIR} && cd ${STACK_DIR} && docker compose exec -T caddy caddy validate --config /etc/caddy/Caddyfile && docker compose exec -T caddy caddy reload --config /etc/caddy/Caddyfile"

echo "[deploy_demo2b] Verifying live HTTPS endpoints..."
CURL_OPTS=(-4 -sSfI --retry 3 --retry-all-errors --connect-timeout 10 --max-time 15)
curl "${CURL_OPTS[@]}" "https://demo2b.com/KataruNote/" | head -n 5
curl "${CURL_OPTS[@]}" "https://demo2b.com/KataruNote/privacy.html" | head -n 5
curl "${CURL_OPTS[@]}" "https://demo2b.com/KataruNote/support.html" | head -n 5
curl "${CURL_OPTS[@]}" "https://demo2b.com/KataruNote/assets/appicon.png" | head -n 5
echo "[deploy_demo2b] Done."
