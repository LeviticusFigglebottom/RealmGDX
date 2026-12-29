# Request 1229_222413_lead-core
- lane: LEAD, the repair join, THE FULL BATCH, ONCE
- branch: claude/cloud-z-r29
- commit: 6cde800646697476d78f816db49064e1c4cd1d95
- suites: core (six parts, see why)
- why: the owner's next build. The list: `bash tools/ci/run_godot_headless_ci.sh --list --profile core` at this commit; part k of 6 = every sixth row from row k on: GT3 part 1, GT4 part 2, GT5 part 3, GT6 part 4, GT7 part 5, GT8 part 6. Whoever is done takes from the end of the longest part left and says so. Rows already green on this very commit need not run again: name them. Red: run it alone once more, then on 86ae59887d, and say new or old. Known old: combat_sys outlaw_caster, sk_finesse FIN4 and FIN3 (ride too short), P6B-03, test_at_ease's two saddle rows; test_data_packs and test_shipped_cache until the lead's bake. Write each red to INBOX_Z at once, do not wait for the end. If a newer sha is named, go on with what you have unless the row lies in what changed.
