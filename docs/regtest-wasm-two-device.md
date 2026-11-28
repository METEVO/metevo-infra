# Regtest two-device WASM runbook

End-to-end flow for `EXPO_PUBLIC_WALLET_MODE=wasm`:

```
Phone A (Alice)  ->  LSP  ->  Phone B (Bob)
```

The phones run the RGB Lightning node in a WebView. The phone never mines.

## 1. Host services

All services run on the Linux host.

| Port | Service |
|------|---------|
| 18443/19445 | bitcoind regtest |
| 3002 | esplora |
| 3005 | RGB proxy |
| 3001 | WASM proxy gateway |
| 3101 | RGB Lightning LSP API |
| 9802 | RGB Lightning LSP peer port |
| 8080 | invoice relay |

```sh
# LSP (example datadir)
rgb-lightning-node <datadir>/mobile \
  --daemon-listening-port 3101 --ldk-peer-listening-port 9802 \
  --network regtest --disable-authentication --enable-virtual-channels-v0
```

Unlock the LSP with:

```json
{
  "password": "<password>",
  "indexer_url": "http://127.0.0.1:3002",
  "proxy_endpoint": "rpc://127.0.0.1:3005/json-rpc",
  "announce_addresses": []
}
```

Start the invoice relay on `8080` and the WASM gateway on `3001`.

### Channel bootstrap

The LSP opens the channel when each device first connects:

1. Start the LSP with `SUPPORTED_ASSET_IDS=<asset-id>` and the USDm inventory
   already issued.
2. Ensure the LSP has spendable USDm and colorable UTXOs. Each 20 USDm device
   channel needs `4000000000` base units: `2000000000` pushed to the phone and
   `2000000000` kept on the LSP side for forwarding.
3. Open METEVO on the phone. The app connects to the LSP peer on `9802`.
4. The LSP reads `/listconnections` on its reconcile tick and calls
   `/openchannel` for that peer with the supported asset, channel amount and
   push amount.
5. The channel becomes usable on both sides; `/listchannels` shows
   `asset_local_amount` and `asset_remote_amount`.

Use an LSP wire-compatible with the committed WASM SDK:
`UTEXO-Protocol/rgb-lightning-node@5f13bfbd10` (`rust-lightning@8b59f28041`).
Newer builds such as `af03c7f` use a different `OpenChannel` TLV layout and
the WASM peer disconnects with an invalid-value error.

If the channel does not appear:

```sh
curl -s http://127.0.0.1:3101/listpeers
curl -s http://127.0.0.1:3101/listconnections
curl -s http://127.0.0.1:3101/listchannels
```

Check the LSP log for `skip openchannel` or `openchannel failed`. Common causes:
the asset is not in `SUPPORTED_ASSET_IDS`, the LSP has no spendable USDm, or
the peer has not finished its first on-chain funding.

## 2. Build the APK

```sh
cd metevo-app
npm run bundle:qvac
cd android
EXPO_PUBLIC_WALLET_MODE=wasm \
EXPO_PUBLIC_WASM_INDEXER_URL=http://127.0.0.1:3002 \
EXPO_PUBLIC_WASM_NODE_PROXY_URL=ws://127.0.0.1:3001 \
EXPO_PUBLIC_LSP_PEER_URI=<lsp-pubkey>@127.0.0.1:9802 \
./gradlew :app:assembleRelease
```

For LAN instead of USB, set `EXPO_PUBLIC_METEVO_LAN_HOST=<host-ip>` and skip
the `adb reverse` step.

## 3. Install and connect

```sh
adb install -r android/app/build/outputs/apk/release/app-release.apk
adb reverse tcp:3001 tcp:3001
adb reverse tcp:3002 tcp:3002
adb reverse tcp:3005 tcp:3005
adb reverse tcp:8080 tcp:8080
```

1. Open METEVO on both phones.
2. Register or import a seed on each phone.
3. Wait for `Wallet connected`.
4. On Alice: Contacts -> Add contact -> Bob's node pubkey.

Both devices must use different seeds.

## 4. Pay by voice

1. Keep METEVO open on Bob.
2. On Alice, hold the microphone and say: “send 20 dollars to B”.
3. Release.
4. On Bob, open the invoice request and tap **Create invoice**.
5. On Alice, tap **Confirm payment**.

## 5. Verify

```sh
curl -s http://127.0.0.1:3101/listpayments
curl -s http://127.0.0.1:3101/listchannels
```

Expected:

- Alice -> LSP outbound payment.
- LSP -> Bob outbound payment.
- Both channels usable.
- Alice balance decreases by 20 USDm.
- Bob balance increases by 20 USDm.

## Troubleshooting

- `the on-device node did not become ready`: check
  `assets/wasm/pkg/rln_wasm_sdk.js` and `rln_wasm_sdk_bg.wasm` are in the APK.
- `Wallet offline`, `wasm ping failed`: the WebView renderer died; restart the
  app and check logcat for `WasmWebViewHost`.
- `Create invoice` never appears on Bob: Bob's invoice inbox requires the app
  to be open and `channelReady`.
- `No spendable USDM`: the LSP asset is locked. Wait for confirmations or
  restart the LSP to release allocations.
