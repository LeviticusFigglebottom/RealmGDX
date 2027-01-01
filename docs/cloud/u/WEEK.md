# A week that begins somewhere else (U, 1 January; begun, NOT finished)

The order: three worlds, three beginnings that are not Belorgard (hamlet, town, city), seven days each by keys; one table; then the cures.
**What there is: one evening in a village and one hour in a hamlet. No whole week has run.** Linux, headless, no picture looked at.

## How it is measured
`game/tests/rumours/probe_week.gd` (a tool, in no list) plays from New Journey and writes every word that reaches him, one line each;
`tools/week/week_table.py <log> --twice --home` makes the days of it. Both on `claude/cloud-u-week`.
```
godot --headless --fixed-fps 60 --path game --script res://tests/rumours/probe_week.gd -- --preset=free_cities --seed=3 --place=hamlet_1 --days=7 --kill=1
```
- **The three chosen:** hamlet Halorholt (`free_cities`, seed 3, `hamlet_1`); town Moraedor (`shattered_provinces`, seed 3, `hamlet_1`); city Alenbrook (`free_cities`, seed 5, `hamlet_3`). `--place=none --list=1` only prints what a world offers.
- **Honest about itself:** he is stepped over the ground (7 m/s, long ways 14), not driven by the move keys; talk rows and cards are pressed by their buttons; he is given coin for the beds when his purse is under 40. "Twice" counts a notice that stepped aside and came back as two: look before believing it.
- **Cost:** 5 to 6 GB a game. Two at once, nothing beside them: a third program had one killed here.

## What he met so far
| Where | Hours | What came | True there? |
|---|---|---|---|
| Fenarbrook, village (`old_empire`, seed 5) | 15:00 to the next 07:00 | the village's matter as first goal; five people; a rumour from the hall's notices, followed: "As told" | yes |
| Halorholt, hamlet (`free_cities`, seed 3) | 15:00 to 15:50 (stopped for the handoff) | the hamlet's matter as first goal; three people; a talk with the pit-warden | nothing false seen |

## Faults, worst first
| | What a player meets | How known | Whose | State |
|---|---|---|---|---|
| 1 | **Outside Belorgard nobody he speaks with can tell him of a place.** Asked for the news they say "The cow's poorly" and two sayings about the village. Only a house's card had a rumour | played, in three places | U | cured on `cloud-u-week-cures`, played in Evorias |
| 2 | **The plot:** "can be found by the notice board", and the one to be won stood by Belorgard's board, 669 m off; the plotters by Belorgard's stone, 608 m off | read, then shown with the stage set by the test | U | cured, same branch. The whole plot has not been played there |
| 3 | **A rider who is let wait** went to stand by the Flagon | read; the place he now takes is measured | U, W | cured, same branch |
| 4 | **"Sister Maudry is asking for you: outside the Flagon."** The great line's caller is 600 m away in a village he has never seen; in Halorholt the first mark on his map is such a one too | played | MQ, PR | **open, no letter sent** |
| 5 | After a night's sleep the dusk bell of the evening before is told at seven in the morning, after the dawn bell | played once | not looked into | open |
| 6 | The same two or three sayings from one person to the next ("A prosperous place, and a watchful one" three times in two hours) | played | U (`SettlementPeople.talk`) | open; fewer now when there is a tale |
| 7 | **The realm's collector and the refugees** seem to take Belorgard's places (`realm_arrivals_view.gd` `_stand_of`, `_face_yaw`, `realm_collectors.gd` `COLLECTOR_STAND`) while the town followed is another | read only, not seen | U | open |
| 8 | `kin_caller.gd` `_road_in` asks for Belorgard's stone | read only | PEOPLE | open, in Z's REACH as kin |

Not touched yet: killings, quarrels, the siege and the map in such a week; which days are empty or crowded.
