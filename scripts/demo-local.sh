#!/usr/bin/env bash
# Exercises the realm on a LOCAL gnodev chain (chain-id dev). No real money.
#   terminal 1:  cd realm && gnodev local -no-web -no-watch -home /tmp/gnohome .
#   terminal 2:  scripts/demo-local.sh
# The mnemonic below is gnodev's public, well-known dev key (test1). It only
# exists on local dev chains and must never hold real funds.
set -euo pipefail
export PATH="$PATH:$HOME/.gno/bin"
HOME_DIR=${GNOHOME:-/tmp/gnohome}
REMOTE=${REMOTE:-tcp://127.0.0.1:26657}
CHAIN=${CHAIN:-dev}
PKG=${PKG:-gno.land/r/paperdesk}
KEY=dev
MNEMONIC="source bonus chronic canvas draft south burst lottery vacant surface solve popular case indicate oppose farm nothing bullet exhibit title speed wink action roast"

PASS=pass1234   # local throwaway keybase password
call() { # call <func> [-args ...]
  local fn=$1; shift
  echo ">> $fn $*"
  gnokey maketx call -pkgpath "$PKG" -func "$fn" "$@" -gas-fee 1000000ugnot -gas-wanted 50000000 \
    -broadcast -chainid "$CHAIN" -remote "$REMOTE" -home "$HOME_DIR" -insecure-password-stdin "$KEY" <<<"$PASS" 2>&1 | grep -E "OK!|error|panic|Data" || true
}
render() { echo "---- Render($1)"; gnokey query vm/qrender -data "$PKG:$1" -remote "$REMOTE" -home "$HOME_DIR"; }

if ! gnokey list -home "$HOME_DIR" 2>/dev/null | grep -q " $KEY "; then
  mkdir -p "$HOME_DIR"
  printf '%s\n%s\n%s\n' "$MNEMONIC" "$PASS" "$PASS" | gnokey add --recover "$KEY" -home "$HOME_DIR" -insecure-password-stdin >/dev/null 2>&1
fi
ADDR=$(gnokey list -home "$HOME_DIR" | grep " $KEY " | sed -E 's/.*addr: ([a-z0-9]+).*/\1/' | head -1)
echo "dev address: $ADDR"

call ListSymbol -args BTC
call PostPrice  -args BTC -args 97000000000 -args "demo:local"
call Join       -args jin
call Open       -args BTC -args long -args 10000 -args "breakout above the 20d high"
call PostPrice  -args BTC -args 101000000000 -args "demo:local"
render ""
render "u/jin"
call Close      -args 1
render "u/jin"
render "s/BTC"
