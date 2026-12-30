# The tests that go red by chance

Order of 30 December, 15:00 UTC. Base `d972e8f90c`, branch `claude/cloud-t-chance2` (it holds `cloud-t-chance`, `-town`, `-keys` and `-clock`).

**Which:** G is a fault of the game, cured with a row. T is a fault of the test, cured without loosening what it asks. C is a clock on a shared box, replaced by a count.
**Proved** means runs after the cure, with `tools/ci/by_chance.sh` on this branch (plain, slowed to 12 frames a second, hurried), unless the cell says otherwise. A cell without a number of runs is not proved.

## The lead's list

| test, row | cause, and how it was shown | which | cure | commit | proved |
|---|---|---|---|---|---|
| test_first_evening_keys FE5 | in a brawl a cut is for a fallen man only when he looks down at him; the test held the lens level (GT10 traced each click: red in 3 of 10) | T | he looks down at the middle of the one who lies there. PEOPLE wrote the same cure (98edbccd38); theirs stands here, word for word | 394d516e17, then PEOPLE's text | 2 of 2 on 52af92f23a (plain 334 s, hurried 312 s), 15 rows each, with PEOPLE's text. Slowed: not proved (the run was ended by the handoff). GT10: 6 of 6 in a copy |
| test_first_evening_keys FE7 | slowed, the captain stops him before the door and he never comes in (seen in a slowed run) | T | the watch outside is answered before he goes in again | 12acf8447e | 2 of 2 on 52af92f23a (the same runs as FE5). The slowed way, in which it was red, is not proved |
| test_struck_people SP2, SP2b, SP3 | (1) where he strikes from hangs on who is nearest: before a stall the blow meets nobody from the counter's side and lands from the free sides (planted cases, f091e14f6a). (2) who runs is no longer where he was when the blade was lifted (PEOPLE) | T | (1) a side with no wall and nobody on it; who has fewer than three such sides is not picked. (2) PEOPLE's `_in_their_way` (98edbccd38), word for word | 394d516e17, f091e14f6a, then PEOPLE's text | 3 of 3 on 52af92f23a (plain 204 s, slowed 232 s, hurried 203 s), 34 rows each |
| test_struck_people SP9 | the row had put the foe into a house's wall (SK) | T | SK's: 6e44d2084f, 26e9c284e7, in batch 11. Not written here | - | SK's |
| test_town_dead TD5, TD6 | the watch comes up over the dead and the page of the arrest holds the keys (GT4's log, red 2 of 2 on a full box; a planted watchman turns the same rows red, answered first he does not) | T | the page is answered before he bends down. PEOPLE's two lines (98edbccd38) stand here; before a blow the page is answered too, and nobody fights him while he strikes one who lies there | 394d516e17, f091e14f6a, then PEOPLE's text | 3 of 3 on 52af92f23a (plain 212 s, slowed 203 s, hurried 223 s), 20 rows each |
| test_key_as_told KT5, KT5b | the words are asked ten times a second and the key asked the world at the press: who steps into reach between the two was known to the key and not to the screen (planted: KT5c, KT5d) | G | the key does what the screen says at the press; otherwise the words come up with that press and the next one is theirs | 7d37e0559c | 3 of 3 on 52af92f23a (plain 253 s, slowed 758 s, hurried 228 s), 18 rows each, the planted ones among them |
| test_n_evening_e2e EV2 | a card shut early leaves him on his way to his own seat; set down beside a sitter he walks back to it (by reading) | T | he gets off the bench by a step, as a player does | 3db40f90e1, ec81986ec1 | not proved, no run |
| test_settlement_planner, cost | a clock on a shared box: 463 to 596 ms of 400 on full boxes, 218 to 277 alone | C | WORLDGEN's: a1fdd47d45, ba3e039f3f on `prod-worldgen-four` (places tried and points looked at, a planted double, the clock a gate on Windows only). The one written in fbcb98a2fb is taken out again | - | WORLDGEN's; it stays by chance here until number 4 is in |
| test_hud_perf | no file of that name on any branch of the last month; `test_wave8_hud_perf_l10n` is the only one near it, and it is green in every answer of 25 to 30 December | - | - | - | not played |

## The others, seen red and green on one sha

| test, row | cause, and how it was shown | which | cure | commit | proved |
|---|---|---|---|---|---|
| test_pages_after_load PG2 | he stood in the rain between the two looks, and the map's words of mud and shut passes were those of its last filling, up to a day old | G and T | the map asks for the ways at each opening (PG7, planted); the world stands still between the two looks | 7d37e0559c | not proved |
| test_ws3_valley_talk_live L4 | the place-finder's look round fell into the compared frame | T | the look is made before the first snapshot | 7d37e0559c | not proved |
| test_world_key_receivers | the last press's swinging view fell into the next press's changes | T | each press begins from one look that has come to rest | 3db40f90e1 | not proved |
| test_vault_crypt_walk VK2, VK3 | a blow throws him off the stair and he pushes at its flank; he left the breath's line to one side only, at a walk | T | he looks for the way from where he stands; he leaves to the side he is nearer to, at a run | 699ae5f74c, ec81986ec1 | VK3: one green run (its commit); the rest not yet |
| test_yard_animals GREET | the dog walks as it is facing and left the clear line in an arc, by where the first frames had put it (by reading) | T | the guest comes from where the dog looks | fbcb98a2fb | not proved |
| test_defeat_frame DF3 | 102 to 127 ms of 100 with games beside it, 69 alone | C | minutes of the Chronicle in frames he sees, and saves, are counted | fbcb98a2fb, b7d16d6f23 | not proved |
| test_sleep_frame SF1 | the hours' account (PERF) | G | PERF's, `prod-perf-wake`. Not written here | - | PERF's |
| test_riding_growers RG1, RG2 | what grew at once hung on the speed and the cores of the box | T | the kinds are held in the making while they are counted; the planted row runs every time | fbcb98a2fb | not proved |
| test_tpose_detector STRUCK | who fled up the stair was set forward 0.19 m in a tick at each riser; whether anybody fled that way was chance | G | the figure is drawn along with the step (`RigActor.step_behind`); row STAIR, planted | b7d16d6f23, e4f35b6f32 | not proved |
| test_another_ground | the earth asks for the lodes' bare stone in every twentieth frame; ninety ticks on a full box are fewer. The bodies set down at the other journey's spot are another fault, fe47c37e1a (batch 11) | T | the earth is asked before it is judged | b7d16d6f23 | not proved |
| test_country_parties CP1 | after a long frame the engine runs several physics frames before any node's turn: yesterday's parties beside today's Chronicle (by reading) | T | waits until the roads have been read | fbcb98a2fb | not proved |
| test_road_life_journey RJ5 | a party that came into being in plain sight was held back for one frame, then counted as known | G | it waits until he looks away (RL14b in test_road_life_model) | fbcb98a2fb | not proved |
| test_road_life_journey RJ20 | two seconds of the wall for what the road's own clock does | T | waits by the road's time | fbcb98a2fb | not proved |
| test_sk_finesse FIN9 | the whistle was blown where she could not stand, by where the ride before had ended: a swimmer mounts nobody | T | blown where she can stand; he is let finish a blow first; the row says why | fbcb98a2fb, b7d16d6f23 | not proved |
| test_life_sentence LS1b | the released person still had "indoors" from his bed (PEOPLE) | G | d72e62e467, in the base; the waits count the game's steps now | 394d516e17 | not proved |
| test_life_law LW14 to LW19, LW21 | somebody who called him holds the key at the inn's door (GT10's log) | T | 820c11a057, in the base; three waits count the game's steps now | 394d516e17 | not proved |
| test_life_regard RG10 | the row counted every journal line with "holds a" in it (by reading) | T | it counts the sentence of the way back | 394d516e17 | not proved |
| test_life_family_home FH2 | open. Red in 1 of 3 on f1778dfe (GT5), the slowest run: no wedding came about, moved in 0. A wait that runs out on a slow box is only a guess | open | none | - | not proved |
| test_magic_on_the_fallen | not looked into; SK changed it in batch 11 | - | SK's | - | - |
| test_fix_defeat DW1 | by day the pack hunts nobody; he came at dusk | T | 8c6b775f26, in the base | - | not proved here |
| test_defeat_frame DF1b | a watchman's last word, by real seconds | T | e4a023a99a, in the base | - | not proved here |
| test_grand_full_game_e2e G35 (not by chance: a written 46) | the number of the settings stood in the test | T | read from the data, and every one must be taken up by the game | 1f5b959376 | not proved, no run |

## Not run

- Every row that says "not proved" has had no run after its cure on this branch. `test_every_script_loads` has not run on it either.
- The cure of KT5 is a change of the game's interact key: it needs its neighbours too (test_key_by_the_look, test_key_as_told_country, test_z_first_hour, test_hamlet_play, test_delve_e2e). None has run.
- Three runs show that a row holds in each way once. For a row red in one of three to five runs they are little; the order asks for ten.
