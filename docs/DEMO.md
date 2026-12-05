# Demo video

**File:** [`docs/video/paperdesk-demo.mp4`](video/paperdesk-demo.mp4) — 2 min 0 s, 1920×1080, captions only (no audio), 1.4 MB.
Raw link: https://raw.githubusercontent.com/Kaymue-commits/paperdesk/master/docs/video/paperdesk-demo.mp4

It is built headlessly by [`scripts/make-video.py`](../scripts/make-video.py) from **real** material: headless-Chrome screenshots of the live gnoweb pages on Onyx, real `gnokey` output of testnet transactions, and the real `gno test -v` output. Rebuild it any time (the pages are public, nothing is logged in):

```sh
RAWLOG=raw-tx.txt PASSFILE=... scripts/tx.sh desk_trend Close 1      # appends real gnokey output to raw-tx.txt
(cd realm && gno test -v . > ../test-output.txt)
python3 scripts/make-video.py /tmp/video-work raw-tx.txt test-output.txt
```

## Scenes (caption → what is on screen)
| # | Time | Caption | On screen |
|---|---|---|---|
| 1 | 0:00 | PaperDesk, an on-chain paper-trading league | title card |
| 2 | 0:05 | Why PaperDesk | trading journals are easy to fake; put them on a chain; Render() is the front end |
| 3 | 0:17 | Live on Onyx testnet: the realm renders its own front end | home page: prices, change, trend sparkline, leaderboard, activity |
| 4 | 0:26 | Leaderboard and activity feed, straight from chain state | lower half of the home page |
| 5 | 0:35 | Play from the browser: every function gets a form | gnoweb `$help&func=Open` form with the exact `gnokey` command |
| 6 | 0:43 | Real transactions, real hashes | terminal: `gnokey maketx call … Close/Open` with `OK!`, height and tx hash |
| 7 | 1:09 | Per-player page: rank, equity, positions, trade journal | rank, equity, open positions with live P&L, trade journal with notes |
| 8 | 1:19 | Price page: text chart and feeder address | text chart, last points, feeder address |
| 9 | 1:26 | The chain is the whole app | architecture diagram |
| 10 | 1:35 | 23 tests | terminal: `gno test -v .` all PASS |
| 11 | 1:43 | Evidence | tx count, link to docs/TESTNET.md, note that demo players are the author's |
| 12 | 1:52 | Try it | live URL, repo, faucet, wallet |

## If you want to re-record it by hand (optional, for a voice-over)
1. Open the live page https://onyx.testnets.gno.land/r/g1rrrykjgzvse5cqmswdzq525zaun6jjdylt5n82/paperdesk/v2 (30 s: say what it is, scroll prices, leaderboard, activity).
2. Click **Actions** → `Join` → fill a handle → **Execute** with Adena (needs faucet GNOT) (20 s).
3. `Open` BTC long 1000 with a note → reload the home page, show your row and the activity line (25 s).
4. Open `:u/<your handle>`: positions, mark-to-market P&L (15 s).
5. `Close` → journal row with entry, exit and note (15 s).
6. Show `:s/BTC` chart and **Source** tab (code is Go syntax) (15 s). Total about 2 minutes.
