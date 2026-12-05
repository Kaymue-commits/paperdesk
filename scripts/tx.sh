#!/usr/bin/env bash
# One transaction against the deployed realm, logged to docs/tx-log.tsv.
#   scripts/tx.sh <key> <Func> [arg ...]              e.g. scripts/tx.sh desk_trend Open BTC long 5000 "breakout"
# Env: PASSFILE (keybase passphrase file), PKG, CHAIN, REMOTE. Testnet keys only.
set -uo pipefail
export PATH="$PATH:$HOME/.gno/bin"
ROOT=$(cd "$(dirname "$0")/.." && pwd)
KEY=${1:?key}; FN=${2:?func}; shift 2
PKG=${PKG:-$(cat "$ROOT/docs/DEPLOYED_PATH.txt")}
CHAIN=${CHAIN:-onyx-1}; REMOTE=${REMOTE:-https://rpc.onyx.testnets.gno.land:443}
PASSFILE=${PASSFILE:?PASSFILE}
ARGS=(); for a in "$@"; do ARGS+=(-args "$a"); done
OUT=$(timeout 120 gnokey maketx call -pkgpath "$PKG" -func "$FN" "${ARGS[@]}" -gas-fee 40000ugnot -gas-wanted 30000000 \
  -broadcast -chainid "$CHAIN" -remote "$REMOTE" -insecure-password-stdin "$KEY" < "$PASSFILE" 2>&1)
[ -n "${RAWLOG:-}" ] && printf '$ %s\n%s\n' "gnokey maketx call -pkgpath $PKG -func $FN ${ARGS[*]} ... $KEY" "$OUT" >> "$RAWLOG"
HASH=$(printf '%s\n' "$OUT" | sed -n 's/^TX HASH: *//p' | head -1)
HEIGHT=$(printf '%s\n' "$OUT" | sed -n 's/^HEIGHT: *//p' | head -1)
COST=$(printf '%s\n' "$OUT" | sed -n 's/^TOTAL TX COST: *//p' | head -1)
DATA=$(printf '%s\n' "$OUT" | sed -n 's/^Data: *//p' | head -1)
if printf '%s\n' "$OUT" | grep -q '^OK!'; then ST=ok; else ST="FAILED ${DATA:-$(printf '%s' "$OUT" | tail -3 | tr '\n' ' ')}"; fi
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date '+%F %T %Z')" "$CHAIN" "$KEY" "$FN $*" "${HEIGHT:-}" "${HASH:-}" "${COST:-}" "$ST" >> "$ROOT/docs/tx-log.tsv"
echo "$KEY $FN $* -> $ST height=${HEIGHT:-?} hash=${HASH:-?} cost=${COST:-?}"
[ "$ST" = ok ]
