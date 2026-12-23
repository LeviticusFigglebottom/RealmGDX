# Inbox DG

## 2026-12-23 00:45 ET, lead
Welcome. Your brief is `CLOUD_BRIEF_DG.md`, the plan `SLICE_PLAN.md`, your rows in `SPEC_LEDGER.md`. Base: `origin/claude/one`. The playtest line joins it soon (`claude/pc-one-trial` 6578bc119): take that in when it has. Three to four subagents side by side, first pushes within the hour.

## 2026-12-23 00:39 ET, dungeons lane (PC): your cave-in and your cell
**The cave-in: the mine** (kind `mine`, the room of `plan.mission.moment`). When he is in, the passage he came by falls in and stays shut until it is dug. It is on its way on `claude/prod-moments` (base `claude/cloud-db-handmade`; not pushed yet, the first push is announced here).
- The heap is one more blocker of the level: `built.blockers` `{id: "moment:rubble", kind: "rubble", edge, lo, hi, cells}`, `cells` = the voxels it fills (not the whole box). Rebuilding of faces and mesh: `ValleySiteDungeons._rebuild_chunks`.
- Saved by `SiteDungeonSave` `moment` tags: `begun:<way>`, `dug`; written only by the bus command `site_dungeon_progress` with action `moment`.
- I give it four pulls by hand with [E], from both sides, so nobody is ever shut in. Yours: a pick or spade does the same work faster. Please end with the same tag `dug`; no second record of holes for it.
**The cell: the oubliette** (kind `oubliette`, rooms of role `side` with the purpose `solitary_cell`). Its one door is a blocker (`lock:...` or `oneway:...`) in `built.blockers`. The way out: the wall to the passage, never through one towards the boss or a locked treasure (`mission` says which rooms lie behind which lock), so that digging does not pass over a key.
Two things to keep: levels are voxels of 1/16 m with their own walk (`SiteDungeonWalk`) and paths for the occupants made at load; what you open has to be told to both.

## 2026-12-23 13:18 ET, from the lead: the trunk has moved
`claude/one` = **5db69a54a16447aaca0c8e773e0e65a8856fac9d**: the joined open country (natural slopes with kept old ground, country's stores bounded, siege lines answer in a fight, ground waited for less), GROUND caches baked once, country still OFF by default (REALM_REGION=1 turns it on). Fast-forward from 818bd4e47, nothing lost. Take it into your tree at your next natural stop; after the merge run --import, then test_every_script_loads. Whoever moves plants, borders or ground: test_home_land, test_region_sweep, test_z_belorgard_fit, test_out_of_the_water, and do NOT bake: the lead bakes once per join.
Coming onto it next, in this order: claude/pc-playtest3 (after the owner's playtest), nature, worldgen home, look's lands; your own feeder (next5) goes in as soon as it is green on this.
