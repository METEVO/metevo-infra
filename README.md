# METEVO infrastructure

Local orchestration for the METEVO USDm flow on the **UTEXO signet** stack.

## Topology

```
metevo-app (WDK RGB Lightning wallet)          our LSP (utexo-lsp fork)
  |  connects to our LSP peer                    |  connects to UTEXO LSP
  |  pays /metevo/buy invoices over channel      |  holds USDm inventory
  +-- lspBearerToken == APAY_BEARER_TOKEN -------+
                                                 +-- upstream: lsp-signet.utexo.com
                                                     peer 0312c36f...@49.12.99.77:9735
```

- **Our LSP** (utexo-lsp) runs as a container. It needs an upstream
  rgb-lightning-node (RLN) REST API; signet settings come from `.env.signet`.
  The `our-lsp` service connects its RLN node to the UTEXO LSP peer via
  `RLN_CONNECT_PEER`.
- **WDK nodes** (the mobile wallets, driven by the metevo-app service layer)
  connect to **our** LSP: set `METEVO_LSP_URL` / `METEVO_LSP_BEARER_TOKEN` in
  the app `.env` to our LSP, and use `OUR_LSP_PEER` for `connectPeer`.

## Files

- `.env.signet.example` — UTEXO signet backend, LSP peer, VSS (provided upstream).
- `.env` — our LSP's own settings (copy from `.env.example`, fill tokens).
- `docker-compose.yml` — our utexo-lsp + a bootstrap job that connects it to
  the UTEXO LSP peer and issues USDm via `/metevo/bootstrap`.
- `scripts/bootstrap-our-lsp.sh` — wait for node unlock, connect to UTEXO peer,
  issue USDm, print the asset id and the lines to put in the LSP `.env`.

## Usage

```sh
cp .env.signet.example .env.signet   # fill tokens/mnemonics
cp .env.example .env                 # our LSP settings
docker compose --env-file .env.signet up -d
docker compose --env-file .env.signet logs -f our-lsp-bootstrap
# then point the WDK wallets at our LSP:
#   METEVO_LSP_URL=https://<our-lsp-host>   METEVO_LSP_BEARER_TOKEN=<same token>
```

The utexo-lsp image is built from the sibling `utexo-lsp` checkout
(`build: ../utexo-lsp`). Until the METEVO fork exists, the compose file
expects `../utexo-lsp` to be present.
