# PaperDesk — an on-chain paper-trading league (Gno.land)

Built for the **Gnome Tavern Hackathon** (Gno.land × DoraHacks, deadline 2026-12-18 09:00 Beijing time).

Join with a handle, get 100,000 paper USD, take long/short positions at public prices, and leave a public note on every trade. The realm renders a live leaderboard, per-player trade journals and price charts directly in gnoweb. **No real money is involved anywhere.**

## Why it fits Gno
- `Render` is the whole front end: leaderboard, player journals, ASCII price charts — served by the chain itself.
- Realm-only state in AVL trees, crossing functions (`cur realm`), caller identity via `cur.Previous().Address()`, sanitised markdown output (`p/nt/markdown/sanitize`), `chain.Emit` events.
- 100% integer fixed-point maths (micro-USD) with an explicit overflow analysis; no floats.

## Layout
| Path | What |
|---|---|
| `realm/` | the realm (`gno.land/r/paperdesk` locally; deployed under the deployer's address namespace) |
| `realm/*_test.gno` | 12 tests: maths, formatting, access control, validation, limits, staleness, render sanitisation |
| `scripts/demo-local.sh` | end-to-end run on a local `gnodev` chain |
| `scripts/deploy-testnet.sh` | one-command `addpkg` to Onyx testnet (needs Jin's funded test key; not run yet) |
| `scripts/feeder.py` | posts public CoinGecko prices on-chain (dry-run by default) |
| `docs/` | rules summary, plan, submission draft, local demo transcript |

## Run it
```sh
curl -fsSL https://raw.githubusercontent.com/gnolang/gno/master/misc/install.sh | sh
export PATH="$PATH:$HOME/.gno/bin"
cd realm && gno test -v .          # 12 tests
gnodev local .                     # local chain + gnoweb at http://localhost:8888/r/paperdesk
```

## API (crossing functions)
| Function | Who | Effect |
|---|---|---|
| `Join(handle)` | anyone | open an account with 100,000 paper USD |
| `Open(symbol, "long"/"short", notionalUSD, note)` | player | open a 1x position at the latest price; 0.05% fee |
| `Close(positionID)` | player | close at the latest price; loss capped at collateral |
| `PostPrice(symbol, priceMicroUSD, source)` | feeder/admin | record a price (chain-time stamped, >50% jumps rejected) |
| `ListSymbol`, `AddFeeder`, `RemoveFeeder`, `SetPaused`, `SetMaxStaleSeconds`, `TransferAdmin` | admin | configuration |

## Trust model and limits (honest list)
- Prices come from whitelisted feeders, so players trust the feeder. This is a game, not a price oracle.
- A price older than 48 h (configurable) cannot be traded against.
- One-sided leaderboard gaming (multiple handles per person) is not prevented; addresses are free.
- Not financial advice; no real orders, no real funds.
