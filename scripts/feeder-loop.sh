#!/usr/bin/env bash
# Posts public CoinGecko prices to the testnet realm every INTERVAL seconds (default 3600) until UNTIL (epoch).
# Testnet GNOT only (~0.03 GNOT per post). Stop with: pkill -f feeder-loop.sh
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
INTERVAL=${INTERVAL:-3600}
UNTIL=${UNTIL:-$(date -d '2026-12-22 00:00:00 +0800' +%s)}
KEY=${KEY:-jin-testnet}; export KEY PASSFILE
while [ "$(date +%s)" -lt "$UNTIL" ]; do
  python3 "$ROOT/scripts/feeder.py" --send || echo "$(date '+%F %T') feeder failed, will retry next round"
  sleep "$INTERVAL"
done
