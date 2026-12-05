#!/usr/bin/env python3
"""Price feeder for PaperDesk: reads PUBLIC CoinGecko spot prices and posts them on-chain.

Dry-run by default (prints the gnokey commands). Pass --send to broadcast.
Only test tokens are spent on a testnet; nothing here touches a real-money account.

  python3 scripts/feeder.py                       # print commands
  KEY=mykey PKG=gno.land/r/g1.../paperdesk python3 scripts/feeder.py --send
"""
import json, os, subprocess, sys, urllib.request

COINS = {"BTC": "bitcoin", "ETH": "ethereum", "SOL": "solana"}   # symbol -> coingecko id
PKG = os.environ.get("PKG", "gno.land/r/paperdesk")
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
    for sym, cid in COINS.items():
        px = micro(data[cid]["usd"])
        cmd = ["gnokey", "maketx", "call", "-pkgpath", PKG, "-func", "PostPrice",
               "-args", sym, "-args", str(px), "-args", f"coingecko:{cid}",
               "-gas-fee", "1000000ugnot", "-gas-wanted", "50000000",
               "-broadcast", "-chainid", CHAIN, "-remote", REMOTE]
        cmd += (["-insecure-password-stdin"] if PASSFILE else []) + [KEY]
        print(" ".join(cmd) if not send else f"posting {sym} {px}")
        if send:
            pw = open(PASSFILE).read() if PASSFILE else None
            subprocess.run(cmd, check=True, input=pw, text=True, timeout=120)


if __name__ == "__main__":
    main()
