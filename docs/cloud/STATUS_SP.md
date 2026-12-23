# STATUS SP: the spec ledger and its gauges

## Now
| Part | Branch | Commit | State | Gates |
| --- | --- | --- | --- | --- |
| The ledger | `claude/cloud-hub` `SPEC_LEDGER.md`; data and checks `tools/spec_ledger/` on `claude/cloud-sp-gauges` | see log | 616 rows | own check 0 faults, 8 planted faults caught |
| Gauge: world events | `claude/cloud-sp-gauges` `tools/gauges/world_events.py` | same | runs, 3 minutes | 2 planted faults caught |
| Gauge: determinism | same, `tools/gauges/same_history.py --valley` | same | runs, 7 minutes beside three others | 2 planted faults caught, 1 difference found |
| Gauge: breadth | `claude/cloud-sp-breadth` | cb6e462c8 | in work | - |
| Gauge: depth, and who can do what in each world event | `claude/cloud-sp-depth` | 87923a5d6 | in work | - |
| Gauge: fun in numbers | `claude/cloud-sp-fun` | d0c72e7ac | in work | - |

Measured tree: `claude/one` ad69750d3; the gauges ran on 533491564 (no `chronicle/` source changed between them). None of the gauges is in a CI list yet.

**616 demands (45 doubles folded): 18 met by a player, 398 partial, 89 built but not reached, 67 missing, 44 not measured.** The widest single cause: the country is off (`REALM_REGION`), and most of rows 2 to 6 wait behind it.

**From 533491564 to ad69750d3.** Up: V52 the six hand-made dungeons are in the tree (missing -> built, not reached, they lie in the country); V64 bosses by all three answers (missing -> partial, 71 of 75). Down: none. Better inside their state: V05 a preset's rules reach the valley, V84 the horse leaves the river, V157 the night watch takes the night. V190, two journeys on one seed, is still open there: Z took the repair out again to wait for the trial.

## What the determinism gauge found
- The history is the same in 12 worlds over a year: again in another process, hour by hour, in uneven steps, with 8 workers, and across a save.
- The walked town is the same over ten days: twice in one process, in another process, with 4 workers, across a save.
- **The real scene at 60 and at 30 frames differs in one thing:** which idle lines the people have spoken (S08). Two hours, hero standing still; a walking hero is not measured.
- Small: the save rounds the last bit of a weight (1.9500000000000002 comes back as 1.95). The gauge compares to twelve places.

## What the world-events gauge found (6 presets, 10 seeds, 300 years)
- No festival and no crown taken by force in 60 histories.
- Sieges are common (55 to 1,386 a century by preset), yet no event is written for one, so nobody remembers it.
- Famines last half a year in the median, but 1.4 % last over five years, the longest 149 years (S05).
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
- 2026-12-23 06:05 UTC: ledger moved to ad69750d3, determinism gauge. Answers read: MQ has V88, G047, G025; W the forge game; T P94, G091, G058.
- 2026-12-23 05:30 UTC: ledger's first version, world-events gauge, first orders. Goldens, `chronicle/` and `game/` untouched.
- 2026-12-23 05:16 UTC: started.
