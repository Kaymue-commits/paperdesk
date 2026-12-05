# Plan and status (updated 2026-12-06 Beijing time; target fully ready 12-15, deadline 12-18 09:00)

## Done
- Realm v2 deployed on Onyx (`onyx-1`), listed BTC/ETH/SOL, prices fed hourly by `scripts/feeder-loop.sh` until 2026-12-22.
- 23 tests, lint and fmt clean; README with architecture diagram; docs/TESTNET.md with tx evidence; demo video (docs/video/paperdesk-demo.mp4); submission text (docs/SUBMISSION_DRAFT.md).
- Repo public on GitHub; private text-only backup on GitLab.

## Still to do
| When | What | Who |
|---|---|---|
| 12-07 .. 12-14 | Keep the demo desk alive: a few opens/closes per day with `scripts/tx.sh` / `scripts/demo-trades.sh`, regenerate `docs/TESTNET.md` with `scripts/make-testnet-doc.py`, push | bot |
| 12-14 | Rebuild the video with `scripts/make-video.py` so the screenshots show a fuller leaderboard (optional) | bot |
| by 12-15 | Jin reads docs/SUBMISSION_DRAFT.md, decides on the AI-disclosure line, and, if the form wants a hosted video, uploads docs/video/paperdesk-demo.mp4 | Jin |
| 12-15 .. 12-17 | Submit on https://dorahacks.io/hackathon/gnome-tavern/detail (Jin only) | Jin |
| after submit | Leave the feeder running through judging (12-18 .. 12-21) | bot |
| if winner (12-21) | KYC with the organizer by 12-22, provide a Gno.land wallet address (not the testnet key) | Jin |

## Rules for realm changes from now on
`paperdesk/v2` is the submitted deployment and cannot be edited in place. Only fix a bug that breaks the live page; otherwise leave it. A fix means a new path (`paperdesk/v3`) and a new link in the submission.
