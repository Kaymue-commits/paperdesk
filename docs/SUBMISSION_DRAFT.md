# DoraHacks submission text (final draft; copy into the form — NOT submitted yet)

**Project name:** PaperDesk  (no "Gno" prefix, no implied official connection)

**One-liner:** An on-chain paper-trading league: join, trade long/short at public prices, and publish the reason for every trade — leaderboard, journals and charts are rendered by the realm itself.

**Short description (paste):**
PaperDesk is a Gno realm where anyone can open a paper account with 100,000 virtual USD, take long or short positions on BTC, ETH or SOL at the latest feeder-posted price, and attach a public note to every trade. Because the note is written when the trade is opened and the entry, exit and P&L are recorded on-chain, the trading journal can be verified and cannot be edited afterwards. The realm's `Render` function is the whole front end: a live leaderboard, per-player pages with open positions and a trade journal, price pages with a trend chart, and an activity feed. Players can play straight from gnoweb (every function has a `$help` form) with a Gno wallet. Engineering highlights: integer fixed-point maths with an explicit overflow analysis and a property test, crossing functions with explicit caller checks, chain-time-only price stamping, staleness and 50% jump guards that re-arm after an outage, sanitised markdown output, bounded state, `chain.Emit` events, 23 unit tests. No real money is involved, anywhere.

**Live deployment (Onyx testnet, onyx-1):** https://onyx.testnets.gno.land/r/g1rrrykjgzvse5cqmswdzq525zaun6jjdylt5n82/paperdesk/v2
**Realm path:** `gno.land/r/g1rrrykjgzvse5cqmswdzq525zaun6jjdylt5n82/paperdesk/v2`
**Public repository:** https://github.com/Kaymue-commits/paperdesk
**Demo video:** https://raw.githubusercontent.com/Kaymue-commits/paperdesk/master/docs/video/paperdesk-demo.mp4 (2 min, captions; also in the repo at docs/video/paperdesk-demo.mp4). If the form wants an uploaded video or a YouTube/Bilibili link, upload that same file and paste the link here.
**Transaction evidence:** https://github.com/Kaymue-commits/paperdesk/blob/master/docs/TESTNET.md (every hash has an RPC verification link)
**Genuine Gno component:** realm `paperdesk/v2` (crossing functions, AVL-tree state, `Render`, events, `p/nt/markdown/sanitize` and `p/nt/avl` imports).
**Team:** individual (pseudonymous is allowed; winners complete KYC with the organizer).
**Wallet for prize:** a Gno.land address supplied by the winner after KYC (not the testnet key).

**Honest notes for the judges:**
- Demo players `demo_trend`, `demo_fade`, `demo_hodl` are operated by the author to seed the leaderboard.
- Prices come from a whitelisted feeder (public CoinGecko data), so players trust the feeder; every price shows source, age and feeder address.
- `paperdesk/v1` on the same address is an earlier prototype of this code; `paperdesk/v2` is the submission.
- Developed with AI coding assistance; reviewed and covered by tests. (Remove this line only if Jin prefers not to say so; the rules do not require it.)

**Do not enter** a Retention-Prize claim now; that needs mainnet usage numbers at months 3 and 6.
