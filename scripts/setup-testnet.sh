#!/usr/bin/env bash
# After deploy-testnet.sh: list BTC/ETH/SOL, post one round of public prices, and query state.
# Spends only faucet test tokens. Usage: KEY=<name> [PASSFILE=<file>] scripts/setup-testnet.sh
set -euo pipefail
export PATH="$PATH:$HOME/.gno/bin"
ROOT=$(cd "$(dirname "$0")/.." && pwd)
KEY=${KEY:?set KEY}; PASSFILE=${PASSFILE:-}
CHAIN=${CHAIN:-onyx-1}; REMOTE=${REMOTE:-https://rpc.onyx.testnets.gno.land:443}
GNOWEB=${GNOWEB:-https://onyx.testnets.gno.land}
PKG=${PKG:-$(cat "$ROOT/docs/DEPLOYED_PATH.txt")}
PWARGS=(); [ -n "$PASSFILE" ] && PWARGS=(-insecure-password-stdin)
pw() { if [ -n "$PASSFILE" ]; then cat "$PASSFILE"; else cat /dev/tty; fi; }
call() { local fn=$1; shift
  pw | timeout 120 gnokey maketx call -pkgpath "$PKG" -func "$fn" "$@" -gas-fee 1000000ugnot -gas-wanted 50000000 \
    -broadcast -chainid "$CHAIN" -remote "$REMOTE" "${PWARGS[@]}" "$KEY"; }
for s in BTC ETH SOL; do echo "== ListSymbol $s"; call ListSymbol -args "$s"; done
echo "== feeder"; KEY=$KEY PASSFILE=$PASSFILE PKG=$PKG CHAIN=$CHAIN REMOTE=$REMOTE python3 "$ROOT/scripts/feeder.py" --send
echo "== query"; timeout 30 gnokey query vm/qrender --data "$PKG:" -remote "$REMOTE" | head -40
timeout 30 gnokey query vm/qeval --data "$PKG.LatestPrice(\"BTC\")" -remote "$REMOTE"
URL="$GNOWEB/r/${PKG#gno.land/r/}"; echo "== gnoweb $URL"; curl -s -o /dev/null -m 20 -w "HTTP %{http_code}\n" "$URL"
