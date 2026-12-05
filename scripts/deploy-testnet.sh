#!/usr/bin/env bash
# Deploys PaperDesk to a shared Gno.land testnet (default: Onyx, chain-id onyx-1).
#
# Needs a funded testnet key:
#   1. gnokey add <keyname>                       (write the 24 words down)
#   2. get free test tokens at https://faucet.gno.land (hCaptcha in a browser; pick "Onyx Faucet")
#   3. KEY=<keyname> [PASSFILE=<file with keybase passphrase>] scripts/deploy-testnet.sh
# Gas and the storage deposit are paid in TEST ugnot from the faucet (no
# monetary value). The script refuses to run if the key has no balance.
set -euo pipefail
export PATH="$PATH:$HOME/.gno/bin"
KEY=${KEY:?set KEY=<gnokey key name>}
CHAIN=${CHAIN:-onyx-1}
REMOTE=${REMOTE:-https://rpc.onyx.testnets.gno.land:443}
NAME=${NAME:-paperdesk/v2}
PASSFILE=${PASSFILE:-}
GNOWEB=${GNOWEB:-https://onyx.testnets.gno.land}
PWARGS=(); [ -n "$PASSFILE" ] && PWARGS=(-insecure-password-stdin)
pw() { if [ -n "$PASSFILE" ]; then cat "$PASSFILE"; else cat /dev/tty; fi; }
ROOT=$(cd "$(dirname "$0")/.." && pwd)

ADDR=$(gnokey list | grep " $KEY " | sed -E 's/.*addr: ([a-z0-9]+).*/\1/' | head -1)
[ -n "$ADDR" ] || { echo "key $KEY not found"; exit 1; }
BAL=$(timeout 30 gnokey query "bank/balances/$ADDR" -remote "$REMOTE" | grep -oE '[0-9]+ugnot' | head -1 || true)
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
pw | timeout 120 gnokey maketx addpkg -pkgpath "$PKG" -pkgdir "$OUT" \
  -gas-fee 100000ugnot -gas-wanted 50000000 -max-deposit 20000000ugnot \
  -broadcast -chainid "$CHAIN" -remote "$REMOTE" "${PWARGS[@]}" "$KEY"
echo "$PKG" > "$ROOT/docs/DEPLOYED_PATH.txt"
# Onyx/mainnet run code_submission_policy=inert: a new package is parked until an
# approver enables it (usually seconds). Calls fail with "unexpected node" until then.
for i in $(seq 1 40); do
  ST=$(timeout 20 gnokey query vm/qpkgmeta_json -data "$PKG" -remote "$REMOTE" 2>/dev/null | grep -oE '"status":"[a-z]+"' || true)
  echo "package status: ${ST:-unknown}"
  [ "$ST" = '"status":"live"' ] && break
  [ "$i" = 40 ] && { echo "still not live after ~10 min; ask on https://discord.com/invite/gnoland"; exit 2; }
  sleep 15
done
echo "browse: $GNOWEB/r/$ADDR/$NAME  (wait a few seconds after addpkg)"
