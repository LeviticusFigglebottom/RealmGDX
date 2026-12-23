# The spec ledger

Every demand the owner or the plan makes that can be checked, one row each, with its state on `claude/one` ad69750d3 (most rows were read on 533491564 and looked through again for what the merge changed). Kept by lane SP. Data and checks: `tools/spec_ledger/` on `claude/cloud-sp-gauges`; this page is made from them, so do not edit it by hand.

**First version, 23 December 2026: coarse.** Most rows were measured by reading code, tests and QA's plays, not by a new run. No QA play was made on these very commits; plays on its ancestors count. "Nothing found" means a search found nothing.

What the states mean:
- **Met:** a player, or a run driven by a player's keys, has met it whole. A test alone is never enough.
- **Partial:** reached in part, or proved from end to end by a test and never played.
- **Built, not reached:** code or data are there, but no way from New Journey leads to them.
- **Missing:** nothing, or data that nothing reads.
- **Put off:** by the lead's word it comes after the slice; not counted against it.
- **Not measured:** nobody could tell; "PC:" means it needs eyes, ears or a graphics card.

Where two sources ask for the same thing, they share a row and the second stands under "also" with its old number. Some near-doubles remain. V is the vision, the slice plan and the owner's words; G and P the game plan; A the gap audit; S what the gauges found. "DIFFERS" in the last column marks sources that contradict each other.

**Missed by:** how many players would miss it. 1 nearly everyone in the first hour or two, 2 most within three days, 3 many later, 4 few, 5 nobody would notice. Rows are in this order inside each slice row. **Next** is the one step that would make the row met. Both are SP's judgement from reading, not a measurement.
