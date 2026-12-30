# Red by chance: the town and its people (the numbers of this lane; the one table is BY_CHANCE.md)

"Shown" is a planted case that is red without the cure and green with it. Runs are named plain/slow/hurried. Runs before the join
52af92f23a are named as such: they had this lane's wording of FE5, SP2b and TD5, not PEOPLE's.

| suite, row | how often red, where seen | cause, and how it was shown | G, T or C | cure | runs after the cure | for others |
|---|---|---|---|---|---|---|
| test_town_dead TD5, TD6 | 2 of 2 on a full box, d972e8f90c (GT4) | the watch comes up over the dead, the page of the arrest holds the keys. Shown: the captain with the warrant set beside the body turns the same three rows red; answered first they are green (0 failed) | T | the watch is answered (`_answered`) | after the join 0/1/0, green; before it 0/1/1 with `_let_be` (and 2/0/1 with the first half of the cure), all green | a player does meet the page; it is the game as meant: he answers it and the key is his again |
| test_town_dead TD4 | once here, plain, before the cure (a killing never came in four cuts) | a man of the watch fights him over the fallen, and a foe on his feet is met before one who lies there. The swing's own record names him (resident:5529036264141767517, 45 degrees off). With one set there on purpose the cure is green | T | `_let_be`: before each cut over the fallen the watch is answered and whoever goes for him has given up | the planted case 1 of 1 green; the suite as in the row above. The same planted case without the cure was not run | test_taken_by_the_watch TW1 was red by the same man on 30 December (GT8) |
| test_struck_people SP3, and by the same `_before` SP1's planted row, SP2 | 1 in 3 to 5 | the wares of a stall stand between: maelis_coin at (10.5, -16.75) and dain_copper at (-15.25, -6.25), struck from their three counter sides. Shown at will: both unhurt at 1.32 m, locked on, `hit` nobody, which are the gate's own numbers; from a free side all fifteen of the town are hit | T | he stands only where no wall is between them and nobody else stands; who has fewer than three such sides is not picked | after the join 1/1/0, green; before it (f091e14f6a) 1/1/2, all green; and 2/1/1 with frames still counted: SP3 green in all four | WEAPONS or PEOPLE: a customer before a counter, locked on the keeper at 1.3 m, strikes air and is told nothing |
| test_struck_people SP2b | 1 of 2 slow runs here | `_physics(n)` counted frames: at twelve frames a second 105 of them are 8.7 s, and who begs does so for 6 s. By the row's own values, not planted | C | `_physics` counts the game's steps (also in test_town_dead and the three suites built on it) | as in the row above: 6 of 6 green since | PEOPLE's own cure (he stands in their way) stands beside it |
| test_first_evening_keys FE5 | 3 of 10 (GT10) | in a brawl a cut is for a fallen man only when he looks down at him. Shown by planting: floored first and one of the others at him, the lens level, it took 74 cuts of 100 | T | PEOPLE's `_look_down` (98edbccd38) | after the join 0/1/0, green; before it FE5 1/2/1, green in all four, one of them slow with 68 cuts of 100. The planted case with the cure was not finished (the box ran out of memory) | nothing tells a player why level cuts pass over the fallen man |
| test_first_evening_keys FE7 | 1 of 2 slow runs here | he is wanted outside after the killing, and the captain stops him before the door. By the log of the red run | T | the watch is answered before he goes in again | one slow run after the join, green; no other | |
| test_life_sentence LS1b | 2 of 6 before d72e62e467 | the released person still had "indoors" from his bed and was at home in the same second (PEOPLE; the trail of GT8) | G | d72e62e467, in the base; the waits of LS1 now count the game's steps | before the join 2/0/1, all green; slow not run | |
| test_life_law LW14 to LW19, LW21 | 1 of 2 on 6cde800646 | somebody who called him holds the key at the inn's door (GT10's log) | T | 820c11a057, in the base; three waits now count the game's steps | before the join 0/1/2, all green, 22 of 22 in the slow one; plain not run. In none did anybody call him at the door, as far as was read | in the town's own hall the bed is asked for at the bar, and there the helper does not hear a caller out |
| test_life_regard RG10 | 2 runs of the gate | not shown. By reading the game tells the way back at most once in three days, and the row counts every journal line with "holds a" in it | T | counts the sentence itself; a red row prints the lines | not run | RG4 is cured on claude/cloud-x-rooms, 31c7b8c3f9 |
| test_life_family_home FH2 | 1 of 3 (GT5), a slow box, before 820c11a057 | not found; by reading the caller at the inn's door is likely, whose nights it needs | open | none of its own | before the join 0/2/0, green | |
| test_magic_on_the_fallen MF2 | 1 of 2 (GT6) | not traced; lane SK rewrites how it aims (da18ce17ef) | open | none of its own | before the join 1/2/0, green | its javelin draws a raw `randi()` |
| test_struck_people SP9 | | lane SK's, 6e44d2084f | | | | |

## Stopped by the lead, 30 December, 20:20 UTC: what is open

Work in progress. The nine runs of the three first suites were not reached after the join; the last column above is all there is.

- **test_killing_in_the_hall KH6, PLANTED "with who is back at his day forgotten, nobody kneels": red once, slowed (0/1/0 run, before the
  join).** rowan_ash still knelt. The suite is built on test_town_dead, whose `_physics` now waits by the game's steps, so five times
  shorter than before at twelve frames a second. Whether the old file is red there too was not run: compare first, before the join goes on.
- test_taken_by_the_watch, built on the same file: 1/0/0, green.
- test_life_curfew uses the changed `_await_step`; it was not run. test_life_regard was not run (RG10).
- test_first_evening_keys FE3 was not seen red here and not looked into.
- No common cause was found that would cure many suites at once. The game draws no raw random numbers; what turned here was where people
  stood after a wall clock's first frames, waits counted in frames, and the watch arriving earlier or later.
- by_chance.sh asks for a slot every two seconds; a caller that waits with a plain `flock` on the slot's file always comes first.
- Next: town_dead, struck_people and first_evening_keys three times in each way on the join; the hall slowed on the old and the new file.
