#!/usr/bin/env bash
# Seeds the deployed realm with a few demo players so the leaderboard shows real activity.
# The demo players are keys run by the author (handles start with "demo_"); say so in the README.
#   scripts/demo-trades.sh keys | fund | join | open | status
# Env: ADMIN_KEY (funded key), PASSFILE, plus the usual CHAIN/REMOTE/PKG.
set -uo pipefail
export PATH="$PATH:$HOME/.gno/bin"
ROOT=$(cd "$(dirname "$0")/.." && pwd)
ADMIN_KEY=${ADMIN_KEY:-jin-testnet}; PASSFILE=${PASSFILE:?PASSFILE}
CHAIN=${CHAIN:-onyx-1}; REMOTE=${REMOTE:-https://rpc.onyx.testnets.gno.land:443}
PLAYERS="desk_trend:demo_trend desk_fade:demo_fade desk_hodl:demo_hodl"
addr() { gnokey list | grep " $1 " | sed -E 's/.*addr: ([a-z0-9]+).*/\1/' | head -1; }
tx() { "$ROOT/scripts/tx.sh" "$@"; }
case "${1:-}" in
keys)
  for p in $PLAYERS; do k=${p%%:*}
    if [ -z "$(addr $k)" ]; then printf '%s\n%s\n' "$(cat $PASSFILE)" "$(cat $PASSFILE)" | gnokey add "$k" -insecure-password-stdin >/dev/null 2>&1; fi
    echo "$k $(addr $k)"
  done ;;
fund)
  for p in $PLAYERS; do k=${p%%:*}; a=$(addr $k)
    OUT=$(timeout 120 gnokey maketx send -send 6000000ugnot -to "$a" -gas-fee 40000ugnot -gas-wanted 5000000 \
      -broadcast -chainid "$CHAIN" -remote "$REMOTE" -insecure-password-stdin "$ADMIN_KEY" < "$PASSFILE" 2>&1)
    H=$(printf '%s\n' "$OUT" | sed -n 's/^TX HASH: *//p' | head -1); HT=$(printf '%s\n' "$OUT" | sed -n 's/^HEIGHT: *//p' | head -1)
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date '+%F %T %Z')" "$CHAIN" "$ADMIN_KEY" "send 6 GNOT to $k" "$HT" "$H" "" "ok" >> "$ROOT/docs/tx-log.tsv"
    echo "funded $k height=$HT hash=$H"
  done ;;
join)
  for p in $PLAYERS; do tx "${p%%:*}" Join "${p##*:}"; done ;;
open)
  tx desk_trend Open BTC long 20000 "momentum: BTC holding above the 24h mean, riding it"
  tx desk_trend Open SOL long 8000 "SOL beta play on the BTC bounce"
  tx desk_fade  Open ETH short 15000 "fading the ETH bounce into resistance"
  tx desk_fade  Open BTC short 10000 "hedge against my own trend friend"
  tx desk_hodl  Open BTC long 50000 "buy and hold, no stops, no opinions" ;;
status)
  for p in $PLAYERS; do k=${p%%:*}; echo "$k $(addr $k) $(gnokey query bank/balances/$(addr $k) -remote $REMOTE | grep data)"; done ;;
*) echo "usage: $0 keys|fund|join|open|status"; exit 2 ;;
esac
