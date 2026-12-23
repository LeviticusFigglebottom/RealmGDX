# STATUS SP: the spec ledger and its gauges

## Now
| Part | Branch | Commit | State | Gates |
| --- | --- | --- | --- | --- |
| The ledger, first version | `claude/cloud-hub` `SPEC_LEDGER.md`; data and checks on `claude/cloud-sp-gauges` `tools/spec_ledger/` | b25165ed8 | 660 rows, coarse | its own check 0 faults, 8 planted faults caught |
| Gauge: world events | `claude/cloud-sp-gauges` `tools/gauges/world_events.py` | b25165ed8 | runs, 3 minutes; what a bystander, a servant and a lord can do is still missing in it | 2 planted faults caught; not in CI yet |
| Gauge: determinism | `claude/cloud-sp-gauges` | - | next | - |
| Gauges: breadth, depth, fun | - | - | next | - |

Measured tree: `claude/one` 533491564. The feeder is far ahead of it; a row that waits on a branch says so.

**660 demands: 18 met by a player, 426 partial, 95 built but not reached, 73 missing, 48 not measured.** The widest single cause: the country is off (`REALM_REGION`), and most of rows 2 to 6 wait behind it.

## What the world-events gauge found (6 presets, 10 seeds, 300 years)
- No festival and no crown taken by force in 60 histories.
- Sieges are common (55 to 1,386 a century by preset), yet no event is written for one, so nobody remembers it.
- A town that starves for 149 years; median famine half a year.
- 75 % of wars and all plagues name no cause. No notable holds a succession or a realm's fall in memory a month later; wars are remembered.
- The world is never quiet: longest stretch without a great event 18.6 years, median 4.6.

## Orders sent (23 December)
PR S05, S01, G019. U S02, S03/S04, S06. MQ V88, G047. X A100, V129. W A112/P146. CT P50. SK P06, G124. DB P24. T P94/G091.

**For the lead to pass on: lanes on the PC that have no inbox on the hub.** Weapons: V77/V78 net and flask are only struck with, never thrown; G095 no blow breaks a crate or a door; G101 foes never choose a stance by nature, though the weights are in the data. Motion: A27 ladder and rope. Dungeons: A53 a torch in the hand, P40 occupants without watch or sleep. Nature: V82 leaves that stir at a shot.

## Nobody
| Rows | Demand | Question |
| --- | --- | --- |
| A01, G104, G149, P131, A117 | Digging and building with voxels by the player's hand. Binding by GAME_PLAN section 8 row 9, and neither in the slice nor after it | In the slice, after it, or struck? Then a lane |
| A98 | Weather that does something: rain on fire, fog on sight, mud, snowed-in passes | Which lane? X and W are nearest |
| A17 | Horse theft as a deed, saddlebags | X and N? |
| A03, A06 | A hamlet of the player's own; poaching on a lord's land | After the slice? |
| A23, A80, A93, G007 | Ships, translations, network play, forest turning to heath | Belong into section 5 of the plan |
| A120 | A person's skills follow the household's work | Strike or give to people |
| A91, A126 | The friend's written permission; old spikes in the tree | The owner's |

**Sources that differ, for a decision:** first person is the owner's default, the game opens in third (G141); drowning is a defeat in GAPS, lane N built "nobody drowns" (A26); a history of 100 years against the 5 a default journey opens on (P102, G016); 41 endings in the plan, 44 in the files; ten peoples, 11 in the data.

**First to bring into `claude/one`:** V190, a second New Journey on one seed writes over the first one's save. Cured on `trial-s4b`.

## Not measured here, for the PC lead
48 rows are "not measured"; those that need eyes, ears or a graphics card begin with "PC:" in the last column of the ledger (search for `PC:`).

## Log
- 2026-12-23 05:40 UTC: ledger's first version, world-events gauge, first orders. Goldens, `chronicle/` and `game/` untouched.
- 2026-12-23 05:20 UTC: started.
