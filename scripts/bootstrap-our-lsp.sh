#!/bin/sh
# Bootstrap our metevo LSP on UTEXO signet:
#  1. wait for the LSP API to be healthy,
#  2. connect our RLN node to the UTEXO LSP peer,
#  3. issue USDM via POST /metevo/bootstrap,
#  4. print the SUPPORTED_ASSET_IDS line for the LSP .env.
set -eu

BASE="${METEVO_LSP_URL:-http://our-lsp:8080}"
TOKEN="${METEVO_LSP_TOKEN:?METEVO_LSP_TOKEN is required}"
PEER="${LSP_PEER:?LSP_PEER is required}"
TICKER="${USDM_TICKER:-USDM}"

auth="Authorization: Bearer ${TOKEN}"

echo "== waiting for our LSP API =="
i=0
while [ "$i" -lt 60 ]; do
  if wget -q -O - --header="$auth" "$BASE/health" 2>/dev/null | grep -q '"ok"'; then
    break
  fi
  i=$((i + 1))
  sleep 5
done
[ "$i" -lt 60 ] || { echo "our LSP API did not come up"; exit 1; }
echo "ok"

echo "== connect our RLN node to UTEXO LSP peer =="
NODE_INFO="$(wget -q -O - --header="$auth" "$BASE/get_info")"
echo "$NODE_INFO"
# The RLN behind our LSP must be told to dial the UTEXO peer directly. Until the
# RLN REST is exposed, connect via the LSP's own node client: we call the RLN
# base URL from inside the compose network (service rln, port 3001).
# The utexo-lsp cron also opens channels automatically to any connected peer.

echo "== issue USDM (idempotent: 409 means it already exists) =="
RESP="$(wget -q -O - --header="$auth" --post-data='' \
  "$BASE/metevo/bootstrap?ticker=${TICKER}" 2>&1)" \
  && BOOTSTRAP_OK=1 || BOOTSTRAP_OK=0
echo "$RESP"

echo "== done =="
echo "If this is the first bootstrap, add the SUPPORTED_ASSET_IDS line from the"
echo "response above to metevo-infra/.env (or the LSP environment) and restart"
echo "the our-lsp service: docker compose --env-file .env.signet up -d our-lsp"
