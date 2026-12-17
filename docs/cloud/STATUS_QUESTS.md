# Cloud quests status: dynamic quest groundwork

A cloud thread working from the user's main channel while the lead is paused. It never pushes integration, main
or a lane branch.

## Now
Updated 2026-12-17, on integration `292dada3`.

Branch `claude/project-thread-b7r9qy` (based on `292dada3`), one commit, new files only:

| Commit | Files | What |
|---|---|---|
| f3696304 | `game/quests/dynamic/*.gd` (5 scripts), `game/quests/dynamic/tests/test_dynamic_quests.gd`, `docs/DYNAMIC_QUESTS.md` | Goal predicates from `data/quests` evaluated on world state ("any method counts", unknown never resolves, progress 0..1, "0.6 * original" baselines); a fact snapshot built from the Chronicle's read-only getters and from PersonStore events; story slots filled from real people with QST_Beat draws and template preconditions/fit; causal-chain approach credit (solved, shared, moot). Nothing calls it yet. |

No existing file changes. `docs/DYNAMIC_QUESTS.md` has the wiring plan for `QuestDirector.sync`, `M5BeatEngine`
and the quest board (lead-owned, behind a flag), a coverage table of what each goal needs from the world,
proposals for data the templates leave as prose, and two requests to the Chronicle owner (actor ids on events,
a party's current place).

## Checks
- data_tools_ci: 53/55; the 2 failures are save_audit, already failing on `292dada3` (unmapped
  `game/tools/perf/draw_call_report.gd`), same with and without these files.
- datalint: 13 errors, all the pre-existing R101 ones in `world/region_rules.json`. datalint tests 124 pass,
  doccounts 0 stale, overhaul_checks OK.
- gdparse: all 6 new scripts parse. Every goal and detector row in `data/quests` cross-checked against
  `predicates.json` (60 rows, field and cmp all known).
- **Not run yet: `test_dynamic_quests.gd` in Godot.** Godot is not installed on this cloud machine; running it
  waits on the user's yes. Until it runs, treat the GDScript as unrun.

## Merge order
After the lanes, any time: it adds files only. Run first:
`godot --headless --path game --script res://quests/dynamic/tests/test_dynamic_quests.gd`
(expects `TEST dynamic_quests PASS`), plus the existing quest tests as neighbours.

## Needs the lead
- Run the test above on the PC and fix what Godot finds.
- Decide whether to wire it in (DYNAMIC_QUESTS.md section 3) and the proposals in section 5.
