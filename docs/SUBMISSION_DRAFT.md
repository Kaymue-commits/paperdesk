# DoraHacks submission draft (copy into the form; edit after the testnet deploy)

**Project name:** PaperDesk
**One-liner:** An on-chain paper-trading league: join, trade long/short at public prices, and publish a note on every trade — leaderboard and journals rendered by the realm itself.

**Description (short):**
PaperDesk is a Gno realm where anyone can open a paper account with 100,000 virtual USD, take 1x long or short positions on listed symbols at the latest feeder-posted price, and attach a public note to every trade. `Render` serves a live leaderboard, per-player trade journals with P&L, and price charts, so the chain is the whole front end. All maths is integer fixed-point (micro-USD) with an explicit overflow analysis, outputs are sanitised with `p/nt/markdown/sanitize`, and feeders are whitelisted and guarded (staleness limit, 50% jump limit). No real money is involved.

**Deployment link:** <fill in after deploy: https://latest.testnets.gno.land/r/<g1-address>/paperdesk>
**Repo:** <fill in: https://github.com/Kaymue-commits/paperdesk>
**Demo video:** <fill in after recording; script in docs/PLAN.md>
**Gno component:** realm `gno.land/r/<g1-address>/paperdesk` (crossing functions, AVL state, Render)
**AI use disclosure:** the code was written with AI assistance (Codex/assistant) and reviewed and tested by the team; 12 unit tests plus a local-chain end-to-end run.
