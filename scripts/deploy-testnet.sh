#!/usr/bin/env bash
# Deploys PaperDesk to a shared Gno.land testnet (default: Onyx, chain-id onyx-1).
#
# ** NOT RUN YET. ** It needs a funded testnet key that only Jin should create:
#   1. gnokey add <keyname>                       (write the 24 words down)
#   2. get free test tokens at https://faucet.gno.land (reCAPTCHA; pick Onyx)
#   3. KEY=<keyname> scripts/deploy-testnet.sh
# Gas and the storage deposit are paid in TEST ugnot from the faucet (no
# monetary value). The script refuses to run if the key has no balance.
set -euo pipefail
export PATH="$PATH:$HOME/.gno/bin"
KEY=${KEY:?set KEY=<gnokey key name>}
CHAIN=${CHAIN:-onyx-1}
REMOTE=${REMOTE:-https://rpc.onyx.testnets.gno.land:443}
NAME=${NAME:-paperdesk}
ROOT=$(cd "$(dirname "$0")/.." && pwd)

ADDR=$(gnokey list | grep " $KEY " | sed -E 's/.*addr: ([a-z0-9]+).*/\1/' | head -1)
[ -n "$ADDR" ] || { echo "key $KEY not found"; exit 1; }
BAL=$(gnokey query "bank/balances/$ADDR" -remote "$REMOTE" | grep -oE '[0-9]+ugnot' | head -1 || true)
[ -n "$BAL" ] || { echo "address $ADDR has no testnet balance; use https://faucet.gno.land first"; exit 1; }
echo "deployer $ADDR balance $BAL"

PKG="gno.land/r/$ADDR/$NAME"
OUT=$(mktemp -d)
cp "$ROOT"/realm/*.gno "$OUT"/
rm -f "$OUT"/*_test.gno
printf 'module = "%s"\ngno = "0.9"\n' "$PKG" > "$OUT/gnomod.toml"
sed -i "s|const base = \"/r/paperdesk\"|const base = \"/r/$ADDR/$NAME\"|" "$OUT/render.gno"
( cd "$OUT" && gno lint . )

echo "deploying $PKG to $CHAIN"
gnokey maketx addpkg -pkgpath "$PKG" -pkgdir "$OUT" \
  -gas-fee 5000000ugnot -gas-wanted 50000000 -max-deposit 5000000ugnot \
  -broadcast -chainid "$CHAIN" -remote "$REMOTE" "$KEY"
echo "$PKG" > "$ROOT/docs/DEPLOYED_PATH.txt"
echo "browse: https://latest.testnets.gno.land/r/$ADDR/$NAME  (wait a few seconds after addpkg)"
