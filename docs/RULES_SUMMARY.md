# Gnome Tavern Hackathon — rules summary (checked 2026-12-06 against the official DoraHacks page)

Source: https://dorahacks.io/hackathon/gnome-tavern/detail (Terms & Conditions, sections 1–14). Organizer: GnoLand (BVI) Limited. DoraHacks only hosts.

## Dates (Beijing time, UTC+8)
| Event | Beijing time | Official |
|---|---|---|
| Submissions open | 2026-11-23 09:00 (already open) | 2026-11-23 01:00 UTC |
| **Submissions close** | **2026-12-18 09:00** | 2026-12-18 01:00 UTC |
| Judging | 12-18 to 12-21 | |
| Winners announced, contacted for KYC | 2026-12-21 | |
| Winner KYC deadline | 2026-12-22 (delays payout if missed) | |
| Prizes paid | 2026-12-23 to 12-24 | in GNOT, or USDC where required |

## Prizes
Total "$40,000": $10,000 upfront + up to $30,000 retention.
- 1st $2,000 ×1, 2nd $1,000 ×1, Builder Award $500 ×14 (16 projects). One upfront prize per project.
- Retention (not guaranteed): up to 1× the upfront prize at month 3 and up to 2× at month 6 after the announcement, judged on mainnet liveness, ≥50 unique addresses / 500 txs / 20 MAU / 200 followers by month 3 (and 100 / 1,500 / 50 / 500 by month 6), one other project importing it, ≥2 public updates a month. Team-funded wallets do not count.
- Paid in GNOT at market price when sent (organizer may pay equal-value USDC). Cannot ask for another form of payment.

## Judging criteria
Technical quality 40% · User appeal 20% · Creativity 20% · Docs and demo 20%. Judges' decisions final; the organizer may award fewer prizes or none.

## Submission requirements (all mandatory — otherwise disqualified)
1. Live deployment on the **Gno.land testnet**, with the deployment link.
2. Public code repository.
3. A genuine Gno component (realm or package).
4. README explaining what it does and how to use it.
5. Demo video showing the project working.
6. Short project description.
Project name must not use the "Gno" prefix or imply an official connection. Not eligible: mockups/slides, undeployed code, copied or mass-generated entries.

## Eligibility
- Individuals and teams worldwide, 18+ (or age of majority).
- Excluded: people located in or ordinarily resident in comprehensively sanctioned places (Cuba, Iran, North Korea, Syria, Crimea/Donetsk/Luhansk) or on UN/US/EU/UK/other sanctions lists. **Mainland China is not listed.**
- Pseudonymous submissions allowed. **Winners must disclose legal identity and pass KYC** (done by the organizer outside DoraHacks) and may need IRS W-8BEN (non-US individuals). Provide a Gno.land wallet address; claim within 30 days.
- Projects started before the hackathon may enter; one project can win one upfront prize; one team may submit several distinct projects.
- Employees/contractors of the organizer and judges are not eligible.
- Code deployed to the network is subject to the Gno.land Network Interaction Terms and CLA.

## Costs
Entry and submission are free. Deploying to the testnet uses **test** ugnot from https://faucet.gno.land (no monetary value). Nothing in this plan spends real money.

## Compliance notes for Jin
- KYC must use Jin's real identity; nothing here should be filled in falsely, and no VPN/proxy is used to reach any site.
- Prize is GNOT (or USDC). Converting it into RMB is a separate step with bank-freeze risk; do not use private/OTC exchange. Decide that only after winning.

## Requirement checklist against the repo (updated 2026-12-06 08:00 Beijing time)
| # | Requirement (official page) | Status | Evidence |
|---|---|---|---|
| 1 | Live deployment on the Gno.land testnet, with the deployment link | done, auto-fed | `onyx-1`, realm `.../paperdesk/v2`, link in README and docs/TESTNET.md; hourly price feed until 12-22 |
| 2 | Public code repository | done | https://github.com/Kaymue-commits/paperdesk (public) |
| 3 | A genuine Gno component (realm or package) | done | `realm/` (crossing functions, avl state, Render, events) |
| 4 | README that explains what it does and how to use it | done | README: what, why, pages, diagram, API, run, limits |
| 5 | Demo video showing the project working | done (file in repo); upload only if the form requires a hosted video | docs/video/paperdesk-demo.mp4, raw GitHub link in docs/SUBMISSION_DRAFT.md |
| 6 | Short description | done | docs/SUBMISSION_DRAFT.md |
| 7 | Project name without "Gno" prefix / official-sounding branding | ok | "PaperDesk" |
| 8 | Original work, open-source licences credited | ok | only Gno stdlib packages and the CoinGecko public API are used |
| 9 | Not mock-up/slides; deployed and working at submit time | ok | feeder keeps prices fresh (12 h staleness limit) |
| 10 | Submit on DoraHacks before 2026-12-18 09:00 Beijing time | **pending, Jin** | https://dorahacks.io/hackathon/gnome-tavern/detail |

Judging weights and what we did for each: technical quality 40% (23 tests incl. a property test, overflow analysis, guards), user appeal 20% (quick-start with `$help` forms, sparkline, activity feed, no-"-0.00%" polish), creativity 20% (public pre-trade notes as a verifiable journal, chain as front end), docs and demo 20% (README with architecture diagram, TESTNET.md evidence, captioned video).
