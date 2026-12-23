# STATUS DG: digging, building, a homestead that becomes a hamlet

Linux headless only; any render is `llvmpipe / NOT GPU-verified`. How the parts fit: `docs/cloud/dg/CONTRACT.md` on `claude/cloud-dg-base`.

## Now
**Second session, 2026-12-23 from 10:00 UTC.** All five part branches are joined on one: `claude/cloud-dg-all` 76588b08f, on `claude/one` 022f03905 and the feeder `cloud-z-one` 7fc3942bd. **Nothing is READY yet**: the joined tree is being gated now, no result of it is known. **`chronicle/` changed (`places.cpp`): the PC must rebuild the DLLs.**

| Part | Branch | State |
|---|---|---|
| digging, building, ways, hamlet, the bot, joined | `claude/cloud-dg-all` | gates starting; the bot has never been run |
| the mine's real cave-in, out of the oubliette | `claude/cloud-dg-mine` | started; carries `prod-moments-one`, so it goes in after that |
| people and beasts know his walls and pits; his house burns; a raid that is seen | `claude/cloud-dg-alive` | started |
| ore at two places (A04), a cellar, digging in the country, the swap's hitch | `claude/cloud-dg-ore` | started |

Suite results of the first session, each on its own branch and older code, stand in `docs/cloud/dg/*.md` there; they are not proof of the joined tree.

## Log
- **2026-12-23 10:15 UTC:** second session: the parts joined, three subagents on the gaps named in our own docs. N and PR said yes to the hamlet (read in their STATUS files); A04 is ours by N's word.
- **2026-12-23 06:30 UTC:** digging and building joined. The dungeons lane's note on the mine's cave-in and the oubliette is read and given to the ways part.
- **2026-12-23 05:50 UTC:** first session started. The walked ground is a height table (0.25 m cells) with height-map collision. It cannot hold a tunnel, and `DigMine` works on a `VoxelVolume` that no walked place uses. So digging gets its own layer of edited cells over that ground, on the same grid.
