# STATUS DG: digging, building, a homestead that becomes a hamlet

Linux headless only; any render is `llvmpipe / NOT GPU-verified`. How the parts fit: `docs/cloud/dg/CONTRACT.md` on `claude/cloud-dg-base`.

## Now
**Second session, 2026-12-23.** All parts are joined on `claude/cloud-dg-all`. **`chronicle/` changed (`places.cpp`, op `OP_P_PLACE` behind `OP_P_SEAT`): the PC must rebuild the DLLs.**
- **7c94f8fcf, on the old `claude/one` 022f03905:** data tools 99/99, goldens 6/6 and 18/18, all eleven DG suites green (cell and siege on a commit before the last repairs; the dig suite with its test mended in the next commit), 33 of 37 neighbour suites green (run while the last repairs of DG's own files were being made). The four red ones (`test_n_land_e2e` PEN, `test_valley_mounts` PERF, `test_valley_deeds_live`, `test_ws8_dungeon_occupants` W3) are red with the same rows on the untouched `claude/one`.
- **00d298cf4 = that, with today's `claude/one` 818bd4e47 (next4) merged in: WIP, being gated.** Goldens, `places.sh`, `claim.sh` and the quick lints are green on it, the Godot suites are running. READY follows when they are.

**The bot (item 7) lives its season, 10 of 10:** from New Journey it buys a pick, follows a seam, sells the iron, raises a hut, sleeps in it, and finds hut and diggings again after 90 days, a save and Continue. Coin and timber are given by code. The way out of the gaol is its own suite, `test_dg_ways_cell_e2e`, 14 of 14.

| Part | Branch | State |
|---|---|---|
| joined | `claude/cloud-dg-all` | see above |
| the mine's real cave-in, out of the oubliette | `claude/cloud-dg-mine` | WIP; goes in after `prod-moments-one` |
| people and beasts know his walls and pits; his house burns; a raid that is seen | `claude/cloud-dg-alive` | WIP |
| ore at two places (A04), a cellar, digging in the country, the swap's hitch | `claude/cloud-dg-ore` | first part done on its branch; WIP |

**Found by joining and playing, repaired:** the line that says what the tool would bite stayed on the HUD for good, and while it stood the interact key did nothing anywhere in the valley. The builder's card gave blocks of earth for nothing and charged four times the hand's price for stone and timber.

## Log
- **2026-12-23 14:31 UTC:** `claude/one` 818bd4e47 merged in; nine conflicts, both sides kept. A man who breaks out with his pack keeps all of it, stolen goods too; who is let out leaves those with the watch (X's rule).
- **2026-12-23 11:09 UTC:** the bot green; two faults of the join repaired (see Now). Four suites at once run this box out of memory; three do not.
- **2026-12-23 10:15 UTC:** second session: the parts joined, three subagents on the gaps named in our own docs. N and PR said yes to the hamlet (read in their STATUS files); A04 is ours by N's word.
- **2026-12-23 06:30 UTC:** digging and building joined. The dungeons lane's note on the mine's cave-in and the oubliette is read and given to the ways part.
- **2026-12-23 05:50 UTC:** first session started. The walked ground is a height table (0.25 m cells) with height-map collision. It cannot hold a tunnel, and `DigMine` works on a `VoxelVolume` that no walked place uses. So digging gets its own layer of edited cells over that ground, on the same grid.
