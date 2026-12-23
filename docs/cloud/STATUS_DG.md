# STATUS DG: digging, building, a homestead that becomes a hamlet

Linux headless only; any render is `llvmpipe / NOT GPU-verified`. How the parts fit: `docs/cloud/dg/CONTRACT.md` on `claude/cloud-dg-base`.

## Now
**Second session, 2026-12-23.** All parts are joined on `claude/cloud-dg-all` c5c34e854, on `claude/one` 022f03905 and the feeder `cloud-z-one` 7fc3942bd. **Not READY:** one check is red (below) and neighbour suites are still running. **`chronicle/` changed (`places.cpp`): the PC must rebuild the DLLs.**

**The bot (item 7) lives its season, 10 of 10:** from New Journey it buys a pick, follows a seam, sells the iron, raises a hut, sleeps in it, and finds hut and diggings again after 90 days, a save and Continue. Coin and timber are given by code. The way out of the gaol is its own suite, `test_dg_ways_cell_e2e`, 14 of 14.

| Part | Branch | State |
|---|---|---|
| joined | `claude/cloud-dg-all` | goldens 6/6 and 18/18 unchanged; `places.sh` 22 faults caught; data tools: two mod_lint gates were red, repaired and run again green (176/176); green: earth ground 19, earth e2e, works unit 35, works e2e 38, hamlet unit and e2e, ways unit 36, cell 14, siege 15. **Red: ways ground e2e, 1 of 24** (no blow falls when he digs by hand for his cache; a page seems to hold his hands; cause sought) |
| the mine's real cave-in, out of the oubliette | `claude/cloud-dg-mine` | WIP; goes in after `prod-moments-one` |
| people and beasts know his walls and pits; his house burns; a raid that is seen | `claude/cloud-dg-alive` | WIP |
| ore at two places (A04), a cellar, digging in the country, the swap's hitch | `claude/cloud-dg-ore` | first part done on its branch; WIP |

**Found by joining and playing, repaired:** the line that says what the tool would bite stayed on the HUD for good, and while it stood the interact key did nothing anywhere in the valley. The builder's card gave blocks of earth for nothing and charged four times the hand's price for stone and timber.

## Log
- **2026-12-23 11:35 UTC:** the bot green; two faults of the join repaired (see Now). Four suites at once run this box out of memory; three do not.
- **2026-12-23 10:15 UTC:** second session: the parts joined, three subagents on the gaps named in our own docs. N and PR said yes to the hamlet (read in their STATUS files); A04 is ours by N's word.
- **2026-12-23 06:30 UTC:** digging and building joined. The dungeons lane's note on the mine's cave-in and the oubliette is read and given to the ways part.
- **2026-12-23 05:50 UTC:** first session started. The walked ground is a height table (0.25 m cells) with height-map collision. It cannot hold a tunnel, and `DigMine` works on a `VoxelVolume` that no walked place uses. So digging gets its own layer of edited cells over that ground, on the same grid.
