# Development plan and status (updated 2026-12-06 03:30 Beijing time)

## Done (verified)
- Toolchain: Gno `v1.8.1` (`gno`, `gnokey`, `gnodev`) installed on the box; source reference clone at `/workspace/quant-bounty/ref/gno` (set `GNOROOT` to it).
- Realm written: `realm/{desk,math,types,format,render}.gno`.
- `gno test -v .` → all 12 tests pass; `gno fmt` and `gno lint` clean.
- End-to-end on a local `gnodev` chain (chain-id `dev`): ListSymbol → PostPrice → Join → Open → PostPrice → Render → Close → Render. Transcript: `docs/local-demo-transcript.txt`; placeholder video made from it: `docs/video/paperdesk-local-demo.mp4` (22 s, terminal text). 
- Deploy script (`scripts/deploy-testnet.sh`) transform + lint verified offline with a fake address; the actual `addpkg` is **not run**.

## Not done (needs Jin, because it is a web step, a wallet, or an account)
| # | Step | Where (real URL) | Cost |
|---|---|---|---|
| 1 | Create/log in a DoraHacks account, click Join/Register on the hackathon | https://dorahacks.io/hackathon/gnome-tavern/detail | free |
| 2 | Create a Gno testnet key on the ThinkPad/box: `gnokey add jin-testnet` and keep the 24 words offline | docs: https://docs.gno.land/builders/getting-started | free |
| 3 | Get free test tokens (reCAPTCHA in a browser; choose Onyx / `onyx-1`) | https://faucet.gno.land | free test tokens, no monetary value |
| 4 | Deploy: `KEY=jin-testnet scripts/deploy-testnet.sh`; then admin calls `ListSymbol BTC/ETH/SOL`, run `scripts/feeder.py --send` | https://rpc.onyx.testnets.gno.land:443 | test tokens only (gas + storage deposit) |
| 5 | Check it at https://latest.testnets.gno.land/r/<g1-address>/paperdesk | | |
| 6 | Create a **public** GitHub repo (e.g. `Kaymue-commits/paperdesk`) and push this folder | https://github.com/new | free |
| 7 | Record a 1–3 min screen video of gnoweb: join, open, post price, close, leaderboard (script below) | | free |
| 8 | Submit on DoraHacks (name, description from `SUBMISSION_DRAFT.md`, testnet link, repo, video) before **2026-12-18 09:00 Beijing time**; aim for 12-16 | https://dorahacks.io/hackathon/gnome-tavern/detail | free |
| 9 | Optional: join the builders' Discord channel #gnome-tavern-hackathon | https://discord.gg/gnoland | free |
| 10 | If it wins: KYC with real identity, W-8BEN, a Gno.land wallet address; due 2026-12-22 | emailed by organizer | free |

Do not use a VPN/proxy to reach any of these; if a site is unreachable, tell the assistant instead.

## Remaining engineering (I can do these without a browser)
- [ ] Add a second-opinion review pass on the realm (access control, integer bounds) and a fuzz-style table test for `pnl`.
- [ ] Add a `p/` pure package split (optional polish, would need a deployed path).
- [ ] After Jin deploys: run `scripts/feeder.py --send` periodically and capture real testnet output for the README/video.
- [ ] Optional: a leaderboard "season" freeze (`EndSeason`) so prizes/awards could be run.

## Demo video script (about 90 s)
1. Open the realm page (home): show empty leaderboard and the price table.
2. Actions tab: `Join("jin")` → refresh, leaderboard shows jin at $100,000.00.
3. `Open("BTC","long",10000,"breakout above the 20d high")` → open the player page, show position and note.
4. Run the feeder (or `PostPrice`) with a higher price → refresh: unrealised P&L and rank change.
5. `Close(1)` → trade journal row with entry/exit/P&L.
6. Open `:s/BTC` chart and `:rules`. Say: no real money, prices from feeders, integer maths, 12 tests.

## Risks
- Prize is GNOT at market price (or USDC); retention prizes need mainnet usage numbers that a solo paper game is unlikely to meet — counted as zero in the estimate.
- Judges weigh user appeal (20%) — a short, clean demo and README matter more than extra features.
- Testnet resets: Onyx follows mainnet releases and state persists, but redeploy with `deploy-testnet.sh` if a new testnet is announced before judging.
