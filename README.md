<div align="center">

<img src="https://raw.githubusercontent.com/METEVO/metevo-app/main/src/assets/logo_lockup_dark.svg" alt="METEVO" height="72" />
<!-- Project logo slot: add the project-specific logo next to the METEVO lockup. -->

# METEVO Infrastructure

**Docker orchestration for the METEVO USDm flow: our LSP on the UTEXO signet stack**

![Status](https://img.shields.io/badge/status-hackathon%20build-orange)
![Network](https://img.shields.io/badge/network-regtest%20%7C%20signet-blue)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker)
![License](https://img.shields.io/badge/license-not%20specified-lightgrey)

</div>

---
## 🚀 Overview / Project Summary

Runs our fork of the UTEXO LSP (`utexo-lsp`) next to its rgb-lightning-node, connects it to the public UTEXO signet LSP peer and issues the USDm inventory the METEVO wallets buy from over Lightning. The app connects to this LSP with a bearer token that is provisioned on the device.

## 📱 Hackathon Testing & Quick Start Guide

The original setup and testing guide is kept verbatim below, in **Original Documentation → Usage**. The end-to-end two-phone test on regtest lives in the app README: [METEVO/metevo-app → Run it: two phones on a local regtest network](https://github.com/METEVO/metevo-app#-hackathon-testing--quick-start-guide).

## ⚠️ Known Limitations & Architectural Constraints

> [!WARNING]
> These constraints apply to the hackathon build.

- **No Offline Support.** We could not run the RGB Lightning nodes directly inside the smartphone during the hackathon, because of technical and architectural constraints: the on-device node (WDK RGB Lightning in a Bare worklet) does not run reliably on Android yet. Each phone therefore talks to its own rgb-lightning-node server over REST (`EXPO_PUBLIC_WALLET_MODE=remote`) and needs a connection to it; when the node is unreachable the app shows the last known balances and disables payments until it is back.
- **No Swap Support.** Swap functionality is not implemented yet. Future work: connect the LSP (Lightning Service Provider, our `utexo-lsp` fork) to the swap mechanism, so USDm and BTC can be swapped over the same channels.

## 📚 Original Documentation

# METEVO infrastructure

Local orchestration for the METEVO USDm flow on the **UTEXO signet** stack.

### Topology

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

### Files

- `.env.signet.example` — UTEXO signet backend, LSP peer, VSS (provided upstream).
- `.env` — our LSP's own settings (copy from `.env.example`, fill tokens).
- `docker-compose.yml` — our utexo-lsp + a bootstrap job that connects it to
  the UTEXO LSP peer and issues USDm via `/metevo/bootstrap`.
- `scripts/bootstrap-our-lsp.sh` — wait for node unlock, connect to UTEXO peer,
  issue USDm, print the asset id and the lines to put in the LSP `.env`.

### Usage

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
