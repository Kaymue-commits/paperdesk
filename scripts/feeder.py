#!/usr/bin/env python3
"""Price feeder for PaperDesk: reads PUBLIC CoinGecko spot prices and posts them on-chain.

Dry-run by default (prints the gnokey commands). Pass --send to broadcast.
Only test tokens are spent on a testnet; nothing here touches a real-money account.

  python3 scripts/feeder.py                       # print commands
  KEY=mykey PKG=gno.land/r/g1.../paperdesk/v1 python3 scripts/feeder.py --send
"""
import json, os, subprocess, sys, time, urllib.request

COINS = {"BTC": "bitcoin", "ETH": "ethereum", "SOL": "solana"}   # symbol -> coingecko id
def _default_pkg():
    f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "DEPLOYED_PATH.txt")
    return open(f).read().strip() if os.path.exists(f) else "gno.land/r/paperdesk"


PKG = os.environ.get("PKG") or _default_pkg()
KEY = os.environ.get("KEY", "dev")
CHAIN = os.environ.get("CHAIN", "onyx-1")
REMOTE = os.environ.get("REMOTE", "https://rpc.onyx.testnets.gno.land:443")
PASSFILE = os.environ.get("PASSFILE", "")  # optional: keybase passphrase file (testnet keys only)


def fetch():
    url = "https://api.coingecko.com/api/v3/simple/price?ids=%s&vs_currencies=usd" % ",".join(COINS.values())
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "paperdesk-feeder"}), timeout=20) as r:
        return json.load(r)


def micro(usd: float) -> int:
    return int(round(usd * 1_000_000))


def main():
    send = "--send" in sys.argv
    data = fetch()
    batch = ",".join("%s:%d" % (sym, micro(data[cid]["usd"])) for sym, cid in COINS.items())
    cmd = ["gnokey", "maketx", "call", "-pkgpath", PKG, "-func", "PostPrices",
           "-args", batch, "-args", "coingecko",
           "-gas-fee", "40000ugnot", "-gas-wanted", "39000000",
           "-broadcast", "-chainid", CHAIN, "-remote", REMOTE]
    cmd += (["-insecure-password-stdin"] if PASSFILE else []) + [KEY]
    if not send:
        print(" ".join(cmd))
        return
    print("posting", batch)
    pw = open(PASSFILE).read() if PASSFILE else None
    r = subprocess.run(cmd, input=pw, text=True, timeout=120, capture_output=True)
    out = r.stdout + r.stderr
    field = lambda k: next((l.split(":", 1)[1].strip() for l in out.splitlines() if l.startswith(k + ":")), "")
    ok = "OK!" in out
    # same columns as scripts/tx.sh: time, chain, key, call, height, hash, cost, status
    log = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "tx-log.tsv")
    with open(log, "a") as f:
        f.write("\t".join([time.strftime("%F %T %Z"), CHAIN, KEY, "PostPrices " + batch, field("HEIGHT"), field("TX HASH"),
                           field("TOTAL TX COST"), "ok" if ok else "FAILED " + out[-200:].replace("\n", " ")]) + "\n")
    print(("ok height=%s hash=%s cost=%s" % (field("HEIGHT"), field("TX HASH"), field("TOTAL TX COST"))) if ok else out[-400:])
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
