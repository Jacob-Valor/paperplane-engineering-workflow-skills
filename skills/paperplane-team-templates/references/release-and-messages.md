# Release checklist and messages

## 9. Release checklist (`assets/templates/9-release-checklist.md`)

The last look before real users get it. The developer fills it in; the CTO decides. One "No" is enough to wait.

- One file per release: `docs/project/releases/<YYYY-MM-DD>.md`. "Cards in this release" lists every card; "Version" is the commit or tag that will ship. For a `prod-*` tag, **paperplane-releasing** computes the name (team convention, not in the guide).
- Each of the 13 checks starts with **Yes**, **No** or **Not needed**, and says why. A Yes has proof (a link, a test run, a screenshot); "Not needed" has a reason ("Not needed: no database change in this release").
- Check 1 is Yes only when every card is **Done**: merged and confirmed by the CTO. Merged alone is not Done.
- Checks you cannot answer from the repo or `gh` (a restore was tested, an alert reaches a named person, legal and store rules, texts checked in every language) are `[UNKNOWN: who can answer]`, never Yes.
- Check 3 (iOS and Android) and check 13 (texts read by a person) are answered by the people who did them.
- "Known problems we accept" and "How we turn it off quickly" are filled; "None" only when true.
- **CTO decision**, reason and date are the CTO's fields. A filled checklist is not a Go; nothing is promoted or tagged until the CTO decides, and then the release follows **paperplane-releasing**.

## Messages (`assets/templates/messages.md`)

Short messages on the card or to the CTO, in the template's lines and order. Never put them in a document.

| Message | When | Rules |
|---|---|---|
| End of the day | After you push | Works = finished and tested; Not yet = unfinished or broken; Next = tomorrow |
| STUCK | Stuck for two hours; do not wait for the evening | The exact error or result, what was tried, who or what is needed, and other work meanwhile |
| DATE CHANGE | The day you see a date will slip | Old and new date, reason, what could be left out to keep the old date. A milestone date also gets a `Change:` row in document 3 |
| WEEK | Once a week, before the planning meeting | Agreed date and today's forecast, status (on track, at risk, late), cards with links, open D numbers |

Write facts from the card, the PRs and `git log`; the forecast and the status are the person's (team convention, not in the guide).
