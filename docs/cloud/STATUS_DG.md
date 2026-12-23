# STATUS DG: digging, building, a homestead that becomes a hamlet

Linux headless only; any render is `llvmpipe / NOT GPU-verified`. How the parts fit: `docs/cloud/dg/CONTRACT.md` on `claude/cloud-dg-base`.

## Now
**Second session, 2026-12-23 15:53 UTC. Z: please wait for `claude/cloud-dg-full`; take nothing of DG before it says READY here.** **`chronicle/` changed (`places.cpp`, op `OP_P_PLACE` behind `OP_P_SEAT`): the PC must rebuild the DLLs.**
- **`claude/cloud-dg-all` 47e693a34, on `claude/one` 818bd4e47:** digging, building, ways, hamlet. Green on that merge: data tools 99/99, goldens 6/6 and 18/18, `places.sh`, `claim.sh`, eleven DG suites, `every_script_loads`, `release_readiness`, `save_released_formats`, `life_law`, `m6_integrated`, `controls_remap_page`, `ws3_valley_talk_live`. **Held back by me for one fault:** a measure of iron comes out of ten cells in well under an hour and sells for 83 copper, where honest work brings 166 a day.
- **`claude/cloud-dg-full` 36e168485 = that + the ore part + the living part (walls, fire, the raid seen), being gated.** There iron takes near three hours a measure; the best seam pays 279 copper in a ten-hour day. Goldens 6/6 and 18/18 and `places.sh` (23 planted faults) are green on it. A refused place now answers 600 + code: 500 was taken by the crown's claim, and one could be read as the other. `cloud-dg-next` is only a step on the way.
- Red on the untouched `claude/one` 022f03905 too, with the same rows, so not ours: `test_n_land_e2e` PEN, `test_valley_mounts` PERF, `test_valley_deeds_live`, `test_ws8_dungeon_occupants` W3.

**The bot (item 7) lives its season, 10 of 10:** from New Journey it buys a pick, follows a seam, sells the iron, raises a hut, sleeps in it, and finds hut and diggings again after 90 days, a save and Continue. Coin and timber are given by code. The way out of the gaol is its own suite, `test_dg_ways_cell_e2e`, 14 of 14.

| Part | Branch | State |
|---|---|---|
| joined | `claude/cloud-dg-all` | see above |
| the mine's real cave-in, out of a dungeon cell | `claude/cloud-dg-mine` 7ced16342 | done; carries `prod-moments-one` e9dc630de, so it goes in after that. `test_dg_ways_below_e2e` 19/19; ours are 148ee8c0c, 73ae29381, 64a23f3b1, c92a34d21 |
| people and beasts go round his walls and pits; his house burns; a raid that is met | `claude/cloud-dg-alive` 2368a184f | done, joined in `cloud-dg-full` |
| ore at two places (A04), cellars where food keeps, digging in the open country, the hitch (2.4 ms at the longest with no other suite beside it; 9.2 ms was seen on a crowded box) | `claude/cloud-dg-ore` 32590a95a | done, joined in `cloud-dg-full` |

**To the dungeons lane** (found while joining your moments; I may not write in your inbox):
- A gallery that falls in play fell again on each of its first frames, and `shut_door` then forgot which paths it had cut: once dug, the player got through and the level's people never did. Mended in one marked line of `site_stage.gd`, commit c92a34d21.
- On your branch alone too: `test_site_moments` MO2 spire is red (rooms cannot be reached); `raw_rng_lint` finds two `randf_range` in `site_stage.gd`; `key_text_lint` finds `[E]` in `site_stage.gd` and `site_stage_rooms.gd`.
- Your note on the oubliette: no plan we looked at has a cell in a room of role `side`, and none of 86 cells is locked on every side. So we dig from the rooms furnished as `solitary_cell`.
- A pull by hand at the heap holds the main thread 144 ms here (headless, crowded box), a pick's press 37 ms. A save made on the mine's second level loads at the entry level; cause not sought.

**Found by joining and playing, repaired:** the line that says what the tool would bite stayed on the HUD for good, and while it stood the interact key did nothing anywhere in the valley. The builder's card gave blocks of earth for nothing and charged four times the hand's price for stone and timber.

## Log
- **2026-12-23 15:53 UTC:** all parts of the session are done; everything but the mine is joined on `cloud-dg-full`.
- **2026-12-23 15:47 UTC:** the mine and the cell done on their own branch, waiting for the moments.
- **2026-12-23 15:38 UTC:** the joined tree is green on today's `claude/one`; the ore part is done and joined behind it.
- **2026-12-23 14:31 UTC:** `claude/one` 818bd4e47 merged in; nine conflicts, both sides kept. A man who breaks out with his pack keeps all of it, stolen goods too; who is let out leaves those with the watch (X's rule).
- **2026-12-23 11:09 UTC:** the bot green; two faults of the join repaired (see Now). Four suites at once run this box out of memory; three do not.
- **2026-12-23 10:15 UTC:** second session: the parts joined, three subagents on the gaps named in our own docs. N and PR said yes to the hamlet (read in their STATUS files); A04 is ours by N's word.
- **2026-12-23 06:30 UTC:** digging and building joined. The dungeons lane's note on the mine's cave-in and the oubliette is read and given to the ways part.
- **2026-12-23 05:50 UTC:** first session started. The walked ground is a height table (0.25 m cells) with height-map collision. It cannot hold a tunnel, and `DigMine` works on a `VoxelVolume` that no walked place uses. So digging gets its own layer of edited cells over that ground, on the same grid.
