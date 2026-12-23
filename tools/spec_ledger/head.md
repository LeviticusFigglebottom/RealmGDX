# The spec ledger

Every demand the owner or the plan makes that can be checked, one row each, with its state on `claude/one` 022f03905. Most rows were read on 533491564 and looked through again for what each merge since then changed. Kept by lane SP. Data and checks: `tools/spec_ledger/` on `claude/cloud-sp-gauges`; this page is made from them, so do not edit it by hand.

**Second version, 23 December 2026.** Most rows were measured by reading code, tests and QA's plays, not by a new run. QA plays on newer batches (`cloud-z-next2` 42c8d9671, `cloud-z-next3` 04effe61f): a yes there makes a row "met" only where what was played is already in `claude/one`; otherwise the row says what it waits for. "Nothing found" means a search found nothing. A commit named under "Next" is where the branch stood on 23 December, 10:10 UTC.

What the states mean:
- **Met:** a player, or a run driven by a player's keys, has met it whole. A test alone is never enough.
- **Partial:** reached in part, or proved from end to end by a test and never played.
- **Built, not reached:** code or data are there, but no way from New Journey leads to them.
- **Missing:** nothing, or data that nothing reads.
- **Put off:** by the lead's word it comes after the slice; not counted against it.
- **Not measured:** nobody could tell; "PC:" means it needs eyes, ears or a graphics card.

Where two sources ask for the same thing, they share a row and the second stands under "also" with its old number. Some near-doubles remain. V is the vision, the slice plan and the owner's words; G and P the game plan; A the gap audit; S what the gauges and QA found beside these. "DIFFERS" in the last column marks sources that contradict each other.

**Missed by:** how many players would miss it. 1 nearly everyone in the first hour or two, 2 most within three days, 3 many later, 4 few, 5 nobody would notice. Rows are in this order inside each slice row. **Next** is the one step that would make the row met. Both are SP's judgement from reading, not a measurement.
