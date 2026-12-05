#!/usr/bin/env python3
"""Builds docs/TESTNET.md from docs/tx-log.tsv (every tx sent by scripts/tx.sh, feeder.py, demo-trades.sh)."""
import base64, os, sys
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
pkg = open(os.path.join(root, "docs", "DEPLOYED_PATH.txt")).read().strip()
ns = pkg[len("gno.land/r/"):]
rows = [l.rstrip("\n").split("\t") for l in open(os.path.join(root, "docs", "tx-log.tsv")) if l.strip()]
out = ["# Onyx testnet evidence (chain `onyx-1`)", "",
       f"- Realm: `{pkg}`",
       f"- Live page: https://onyx.testnets.gno.land/r/{ns}",
       f"- Deployer / admin / feeder key: `{ns.split('/')[0]}` (testnet only, valueless GNOT)",
       "- Demo players `demo_trend`, `demo_fade`, `demo_hodl` are keys run by the author to seed the leaderboard; they are not independent users.",
       "- Every hash below can be checked on the public RPC: the **verify** link returns the transaction and its `success:true` result.", "",
       "| # | Time logged (Beijing) | Key | Call | Height | Tx hash | Cost (ugnot) | Result | Verify |", "|---|---|---|---|---|---|---|---|---|"]
for i, r in enumerate(rows, 1):
    r += [""] * (8 - len(r))
    t, chain, key, call, height, h, cost, st = r[:8]
    link = ""
    if h:
        try:
            link = "[verify](https://rpc.onyx.testnets.gno.land/tx?hash=0x%s)" % base64.b64decode(h).hex()
        except Exception:
            pass
    out.append(f"| {i} | {t} | `{key}` | `{call.replace('|', '/')}` | {height} | `{h}` | {cost} | {st[:30]} | {link} |")
out += ["", f"Total transactions: {len(rows)}. Prices come from the public CoinGecko `simple/price` API."]
open(os.path.join(root, "docs", "TESTNET.md"), "w").write("\n".join(out) + "\n")
print("wrote docs/TESTNET.md with", len(rows), "rows")
