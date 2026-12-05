# PaperDesk — an on-chain paper-trading league for Gno.land

> Join with a handle, get **$100,000 of paper money**, go long or short **BTC / ETH / SOL** at public prices, and leave a **public note on every trade**. The leaderboard, trade journals and price charts are rendered **by the realm itself** in gnoweb. No real money moves anywhere.

Built for the [Gnome Tavern hackathon](https://dorahacks.io/hackathon/gnome-tavern/detail) (Gno.land × DoraHacks).

| | |
|---|---|
| **Live on Onyx testnet (`onyx-1`)** | https://onyx.testnets.gno.land/r/g1rrrykjgzvse5cqmswdzq525zaun6jjdylt5n82/paperdesk/v2 |
| Realm path | `gno.land/r/g1rrrykjgzvse5cqmswdzq525zaun6jjdylt5n82/paperdesk/v2` |
| Play from the browser | [`Join`](https://onyx.testnets.gno.land/r/g1rrrykjgzvse5cqmswdzq525zaun6jjdylt5n82/paperdesk/v2$help&func=Join) · [`Open`](https://onyx.testnets.gno.land/r/g1rrrykjgzvse5cqmswdzq525zaun6jjdylt5n82/paperdesk/v2$help&func=Open) · [`Close`](https://onyx.testnets.gno.land/r/g1rrrykjgzvse5cqmswdzq525zaun6jjdylt5n82/paperdesk/v2$help&func=Close) (needs a Gno wallet such as [Adena](https://adena.app) and free GNOT from the [faucet](https://faucet.gno.land)) |
| Transaction evidence | [docs/TESTNET.md](docs/TESTNET.md): every transaction hash with a one-click RPC verification link |
| Demo video | [docs/video/paperdesk-demo.mp4](docs/video/paperdesk-demo.mp4) (2 min, captions) · details in [docs/DEMO.md](docs/DEMO.md) |
| Tests | 23 tests, `cd realm && gno test .` |

## Why it exists

Learning to trade in public is awkward: real money makes people hide their mistakes, and screenshots of paper trades are easy to fake. PaperDesk puts the whole trading journal on a chain: every position, entry, exit and the *reason written at entry time* is permanent and verifiable. It is also a compact tour of what makes Gno different: a stateful realm whose `Render` function **is** the front end, written in plain Go syntax that anyone can read in the *Source* tab.

## What you see

| Page | What it shows |
|---|---|
| `/` home | player / position counts, a three-call quick start with wallet links, prices with change, trend sparkline and age (stale prices are flagged), leaderboard by equity, live activity feed |
| `:u/<handle>` | rank, equity, cash, realised P&L net of fees, open positions with live mark-to-market P&L, the last 50 closed trades with their notes |
| `:s/<SYMBOL>` | latest price, change over the window, text chart, last 30 price points with feeder address |
| `:rules` | the exact rules of the desk |

## How it works

```mermaid
flowchart LR
  CG["CoinGecko public prices"] --> FD["scripts/feeder.py<br/>(whitelisted feeder key)"]
  FD -- "PostPrices(batch)" --> RL
  PL["Players<br/>gnoweb $help / Adena / gnokey"] -- "Join · Open · Close" --> RL
  subgraph RL["realm gno.land/r/.../paperdesk/v2"]
    SE[("series<br/>avl.Tree: symbol → last 120 prices")]
    AC[("players<br/>avl.Tree: address → account")]
    FE[("activity feed<br/>last 20 events")]
  end
  RL -- "Render(path)" --> GW["gnoweb pages<br/>home · u/handle · s/SYMBOL · rules"]
  RL -- "chain.Emit" --> EV["events: Joined · Opened · Closed · PricePosted"]
```

Plain-text version: `feeder → PostPrices → realm state (series / players / feed) → Render → gnoweb`, with players calling `Join / Open / Close` straight on the realm.

### Rules in one paragraph

Join with a handle (3–16 chars of `a-z 0-9 _`) for $100,000 paper cash. `Open` a long or short on a listed symbol ($1–$1,000,000 notional, no leverage, up to 10 open positions) at the latest posted price, with a note of up to 140 characters; a 0.05% fee is charged on each side. `Close` at the latest price. A position can never lose more than its collateral. Equity = cash + collateral + unrealised P&L; the leaderboard ranks by equity. A price older than 12 hours (configurable) cannot be traded against, and one update that moves a price more than 50% within 24 h of the previous one is rejected.

### API (all crossing functions, `func F(cur realm, ...)`)

| Function | Caller | Effect |
|---|---|---|
| `Join(handle)` | anyone | open an account with 100,000 paper USD |
| `Open(symbol, "long"/"short", notionalUSD, note) int` | player | open a position at the latest price; returns its id |
| `Close(positionID) int64` | player | close at the latest price; returns P&L in micro-USD before the closing fee |
| `PostPrice(symbol, priceMicroUSD, source)` / `PostPrices("BTC:…,ETH:…", source)` | feeder / admin | record prices (stamped with chain time); the batch form is one atomic transaction |
| `ListSymbol`, `AddFeeder`, `RemoveFeeder`, `SetPaused`, `SetMaxStaleSeconds`, `TransferAdmin` | admin | configuration |
| `LatestPrice(symbol)`, `Equity(addr)`, `Admin()`, `Render(path)` | anyone (read) | queries |

### Engineering choices a reviewer may care about

- **Integer fixed-point only** (micro-USD, parts-per-million returns). No floats. `pnl()` carries an explicit overflow analysis (notional ≤ 10¹², clamped return ≤ 10⁹ ppm, so every product ≤ 10¹⁵ ≪ int64 max) and a property test sweeps entry/exit/notional combinations: flat price → zero P&L, loss never exceeds collateral, long and short are exact mirror images, P&L is monotonic in the exit price.
- **Caller identity** comes from `cur.Previous().Address()`; every entry point checks `cur.IsCurrent()`; admin and feeder rights are explicit and tested (including `TransferAdmin` and `RemoveFeeder`).
- **Chain time only.** Prices are stamped with the transaction's block time, never a caller-supplied value; staleness and the jump guard use it. The jump guard re-arms after 24 h so a long feeder outage can never wedge the desk.
- **Everything user-supplied is sanitised** before it reaches markdown (`p/nt/markdown/sanitize/v0`): trade notes and price sources cannot inject headings or links; handles and symbols are restricted to safe characters, so activity-feed lines are built only from validated text. Tested with an injection attempt.
- **Bounded state.** 120 price points per symbol, 50 closed trades per player, 20 feed entries, 10 open positions: nothing grows without limit. Players pay for the storage they create.
- **Events** (`Joined`, `Opened`, `Closed`, `PricePosted`, …) via `chain.Emit` for indexers.

## Run it

```sh
# 1. toolchain (https://docs.gno.land/builders/getting-started)
export PATH="$PATH:$HOME/.gno/bin"          # gno, gnokey, gnodev

# 2. tests
cd realm && gno test -v .                    # 23 tests

# 3. local chain with gnoweb at http://localhost:8888/r/paperdesk
gnodev local .

# 4. the whole flow scripted on a local chain (list symbols, feed prices, join, open, close, render)
scripts/demo-local.sh

# 5. deploy to the Onyx testnet with your own key (free faucet GNOT, no real value)
gnokey add mykey                             # then fund it at https://faucet.gno.land
KEY=mykey scripts/deploy-testnet.sh          # path: gno.land/r/<your address>/paperdesk/v2
KEY=mykey scripts/setup-testnet.sh           # list BTC/ETH/SOL, post prices, query, check gnoweb
```

Prices: `scripts/feeder.py` reads the public CoinGecko API (no key) and posts one `PostPrices` transaction (dry-run unless `--send`). `scripts/feeder-loop.sh` repeats it hourly. `scripts/tx.sh` sends one call and logs the hash, `scripts/demo-trades.sh` seeds the leaderboard, `scripts/make-testnet-doc.py` rebuilds [docs/TESTNET.md](docs/TESTNET.md).

## Honest limits

- **Prices are trusted.** Whitelisted feeders post them, so players trust the feeder; this is a game, not an oracle. Every price shows its source, age and feeder address.
- **Handles are free**, so one person can hold many accounts. The demo players `demo_trend`, `demo_fade`, `demo_hodl` are operated by the author to seed the leaderboard and are not independent users.
- **The leaderboard is computed on read** over all players; fine for a league of hundreds, a mainnet version would keep a sorted index.
- **Not financial advice**, no real orders, no real funds, testnet only.
- `paperdesk/v1` on the same address is an earlier prototype of this code; **`paperdesk/v2` is the submission**.

## Layout

| Path | What |
|---|---|
| `realm/` | the realm: `desk.gno` (state and entry points), `math.gno` (fixed-point P&L), `types.gno`, `format.gno`, `render.gno`, tests |
| `scripts/` | deploy, setup, feeder, hourly loop, local demo, tx logger, demo seeding, doc generator |
| `docs/` | `TESTNET.md` (tx evidence), `DEMO.md` (video + shot list), `RULES_SUMMARY.md`, `SUBMISSION_DRAFT.md`, `PLAN.md` |

## Credits

Gno.land standard libraries (`avl`, `markdown/sanitize`), CoinGecko public price API. Developed with AI coding assistance; all code is reviewed and covered by the tests above.
