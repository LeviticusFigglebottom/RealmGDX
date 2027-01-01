# The tests that go red by chance

Order of 30 December, 15:00 UTC. Base `d972e8f90c`, branch `claude/cloud-t-chance2` (it holds `cloud-t-chance`, `-town`, `-keys` and `-clock`).

**Which:** G is a fault of the game, cured with a row. T is a fault of the test, cured without loosening what it asks. C is a clock on a shared box, replaced by a count.
**Proved** means runs after the cure, with `tools/ci/by_chance.sh` on this branch (plain, slowed to 12 frames a second, hurried), unless the cell says otherwise. A cell without a number of runs is not proved yet.

## 1 January, on the join with `cloud-z-p4` a171c94e63: this goes before everything below

| test, row | what was found | state |
|---|---|---|
| test_road_life_journey RJ21 | T: the run came to the row in a storm that already blew, so nothing turned | it begins under a clear sky now; hurried 1/1 green, with the storm in it. A second run was ended by the box for want of memory: no verdict |
| the same, RJ15 | T: the party had walked 3.8 m on, no words stood there and nothing opened; the row read the card of the meeting before | he goes after them and presses again; 2/2 green, whole |
| test_killing_in_the_hall KH6 planted | T, by reading: everybody is sent home once before the cuts, and who walks back in while the cuts fall counts as there. Red at GT8 on INTERFACE's branch too, so not ours | sent home in every step until the last cut; the whole suite green 1/1 (1 January, on today's tip) |
| test_key_as_told KT10 planted | T: red once with 0 of 0 spots: a page that had come up by itself stood over every one of them, and the sweep passed each by | it is put away and the spot is played; the spots lost are counted. 1/1 green after it, 14 of 29 |
| test_n_time TM07, test_n_tavern TV04 to TV06, test_sk_acts ACT2 to 8, test_fix_companions FC9 | T: a card that only tells him something took the press; or Marta, or the watch, had the key | `LifeJourney.read_first` before every press; in `cloud-z-p4` since 42118f2819 |
| test_key_as_told KT5 (3.5 m from the bar), KC2 | T: words that came up with the press were hidden again by the card it opened, and the spot was called silent, 7 of 20 rounds. At the spot itself screen and key agreed 24 of 24 | the screen is read in the instant before the press; 20 rounds more about the bar: 0 |
| test_world_key_receivers KR1, KR3 | T: a tap of the run key is a roll since 31 December, and the press was a tap; an order's line waits for the line before it | held as a run; looked at up to three times. The three suites green 1/1 |
| test_pleas_left, and whatever sleeps at the Flagon in `story_play_lib` | T: no walker came down the stair | `down_and_out`; whole and green, LF2 too. Also alone on `claude/cloud-t-stair-p4` |
| test_defeat_frame DF1b | T: red once in four; in one of the two journeys a passer-by came within nine metres and told him who is on the roads, which goes by seconds of play | that hearsay is left out of the comparison, like the other things that count real seconds; whom he met himself stays in it |
| test_life_regard RG10 | T: a line that waits for its turn on the HUD is not in the journal yet | counted with the waiting ones; 1/1 green |
| test_key_by_the_look KL2 | T, by reading: it took the first two people who stood there in that instant, and once there was one | it waits for two; 3/3 green |
| test_pages_after_load PG2 hurried | the same waiting line as RG10 | see below |
| test_first_evening_keys FE3 | no chance and not ours: red on batch 11 too (Z), the lens set anew in Marta's talk | INTERFACE's |
| test_life_family_home FH2 | red once in three at GT5: no wedding took place (home empty). Where it stuck is not known, the log is gone | T, two causes: the one he courts kept indoors at the hour he looked, ten days running (looked for at other hours now); and at the door he pressed within a tenth of a second, on the words of the spot before (read first now). 4/4 green after it |

## 31 December, on batch 11's 70c780f260 (`claude/cloud-t-chance-p4`): this goes before everything below

| test, row | what was found today | state |
|---|---|---|
| test_road_life_journey RJ5 | a second cause, G: a party the drawing cap had left out counted as known and came up before his eyes when a place was free (RL14c, red on the old rule 6 frames of 6). And a third, made by the cure of 30 December: who already stood where he was carried, loaded or woke counted as a newcomer (RL14d, planted) | cured: RJ5 green plain, slowed and hurried, 1/1 each |
| the same, RJ7 to RJ9, RJ12 to RJ18 | ours: the E key of 30 December did nothing under a screen still empty, and the test presses three frames after he stops | cured: an early press brings the words and is obeyed; other words on the screen still hold it. plain 1/1, test_key_as_told plain 1/1 with its planted rows |
| test_pages_after_load PG2, hurried | T: the journal has a line only when the HUD has had its turn to say it; hurried, the refugees of the first morning still waited at the first look | the waiting lines are let out first; hurried 1/1 green (red 2 of 2 before it) |
| test_killing_in_the_hall KH6 planted | slowed 1/1 green with our test_town_dead. The red of 30 December did not come back; its cause is not shown | open |
| test_n_evening_e2e EV2 | **no chance: a constant fault of batch 11.** Red 3 of 3 here and 1 of 1 on plain 70c780f260, always the second house of Evebrook, always 4.58 m from his seat: he never sits down. Not traced | lane N's |
| test_road_life_journey RJ21, hurried | the storm did not turn within the row's twenty seconds; plain and slowed 1/1 green | open |
| test_first_evening_keys FE5, FE7, slowed | the run that was owed since 30 December | green 1/1 |
| test_every_script_loads | green on the join | |

## Where it stands, 30 December, 20:20 UTC: this goes before the cells "proved" below

Runs after the cure as plain/slowed/hurried, green of all. **Merged** = on the join 52af92f23a or later; **before** = on the part's own branch before the join, which changed `rig_actor.gd` and the road's life, so it is a hint and no proof. The parts' own notes: `BY_CHANCE_keys.md`, `BY_CHANCE_clock.md`, `BY_CHANCE_town.md`.

| test, row | merged | before | state |
|---|---|---|---|
| test_key_as_told KT5, KT5c, KT5d | 2/2, 1/1, 1/1 | 1/1, 1/1, 1/1 | green; `test_z_e_rule` and `test_sit_by_key` not run, they cover the same key |
| test_tpose_detector STRUCK, STAIR | 1/1, 1/1, 1/1 | red 2 of 2 without the cure | green; `test_rig` and `test_stairs_walked` not run |
| test_ws3_valley_talk_live L4 | 1/1, 1/1, - | 1/1, 2/2, 3/3 | green |
| test_road_life_model RL14b | 1/1, 1/1, 1/1 | | green |
| **test_road_life_journey RJ5** | plain red, slowed green | | **NOT CURED:** a party still comes up at 42 m. A second cause, or the new look at every frame is wrong |
| **test_road_life_journey RJ7, RJ8, RJ9** | slowed red | | the card does not open after the right words; whether this is old is not known. RJ20 was never reached |
| **test_pages_after_load PG2** | 2/2, 2/2, **0/2** | 2/2, 1/1, - | **NOT CURED when hurried:** the journal says (17), then (18). The map's part (PG7) and the rain are cured |
| test_n_evening_e2e EV2 | - | 1/1, 1/1, 1/1 | to be played on the join |
| test_world_key_receivers | - | -, -, 2/2 | the same; `_below` and `_saddle` too |
| test_vault_crypt_walk VK3, VK2 | - | 2/2, 2/2, 2/2 (VK2 after its own cure only one, hurried) | the same; `test_vault_way_up` too |
| test_defeat_frame DF3 | - | 1/1, 1/1, 1/1 | it asks LESS than it did: hours without the card and saves, not other long frames. Only together with DF6 of `prod-perf-wake` |
| test_sk_finesse FIN9 | - | 1/1, 1/1, 1/1 | that he was swimming is inferred, not shown |
| test_yard_animals GREET | - | 2/2, -, 1/1 | planted: 4 of 360 starts red the old way, 0 the new way |
| test_riding_growers, test_fix_defeat DW1 | - | 1/1, -, - | one run each |
| test_town_dead TD5, TD6, TD4 | -, 1/1, - | -, 1/1, 1/1 | green; shown by a planted watchman |
| test_struck_people SP2, SP2b, SP3 | 1/1, 1/1, - | 1/1, 1/1, 2/2 | green; shown at two stalls: the wares stand between them |
| test_first_evening_keys FE5, FE7 | -, 1/1, - | FE5 1/1, 2/2, 1/1 | green, FE5's margin is thin: 68 of 100 cuts in one slowed run |
| test_life_sentence, test_life_law | - | 2/2, -, 1/1 and -, 1/1, 2/2 | cured in the base; their waits count steps now |
| test_life_regard RG10, test_life_curfew | - | - | changed, not run |
| test_life_family_home FH2, test_magic_on_the_fallen MF2 | - | -, 2/2, - and 1/1, 2/2, - | cause not found, nothing changed (MF2: SK works there) |
| **test_killing_in_the_hall KH6, planted "they forget"** | - | slowed red, once | **MAY BE OURS:** it is built on test_town_dead, whose `_physics` waits up to five times shorter when slowed now. Play it slowed with the old and the new test_town_dead before anything here is taken |
| test_country_parties CP1, test_another_ground | - | - | not played after the cure |

**For all of them:** 656 suites open the valley, 610 of them on the real clock from the first frame, and after a long frame up to four physics frames pass before any node has its turn: `await physics_frame` two or three times proves nothing. No helper cures that from inside a test; `--fixed-fps 60` in the runner would. 211 of the 610 read the wall's clock too, so try it on ten suites first. Not tried yet.

## The lead's list

| test, row | cause, and how it was shown | which | cure | commit | proved |
|---|---|---|---|---|---|
| test_first_evening_keys FE5 | in a brawl a cut is for a fallen man only when he looks down at him; the test held the lens level (GT10 traced each click: red in 3 of 10) | T | he looks down at the middle of the one who lies there. PEOPLE wrote the same cure (98edbccd38); theirs stands here, word for word | 394d516e17, then PEOPLE's text | not proved yet here; GT10: 6 of 6 in a copy |
| test_first_evening_keys FE7 | slowed, the captain stops him before the door and he never comes in (seen in a slowed run) | T | the watch outside is answered before he goes in again | 12acf8447e | not proved yet |
| test_struck_people SP2, SP2b, SP3 | (1) where he strikes from hangs on who is nearest: before a stall the blow meets nobody from the counter's side and lands from the free sides (planted cases, f091e14f6a). (2) who runs is no longer where he was when the blade was lifted (PEOPLE) | T | (1) a side with no wall and nobody on it; who has fewer than three such sides is not picked. (2) PEOPLE's `_in_their_way` (98edbccd38), word for word | 394d516e17, f091e14f6a, then PEOPLE's text | 3 of 3 on 52af92f23a (plain 204 s, slowed 232 s, hurried 203 s), 34 rows each |
| test_struck_people SP9 | the row had put the foe into a house's wall (SK) | T | SK's: 6e44d2084f, 26e9c284e7, in batch 11. Not written here | - | SK's |
| test_town_dead TD5, TD6 | the watch comes up over the dead and the page of the arrest holds the keys (GT4's log, red 2 of 2 on a full box; a planted watchman turns the same rows red, answered first he does not) | T | the page is answered before he bends down. PEOPLE's two lines (98edbccd38) stand here; before a blow the page is answered too, and nobody fights him while he strikes one who lies there | 394d516e17, f091e14f6a, then PEOPLE's text | 3 of 3 on 52af92f23a (plain 212 s, slowed 203 s, hurried 223 s), 20 rows each |
| test_key_as_told KT5, KT5b | the words are asked ten times a second and the key asked the world at the press: who steps into reach between the two was known to the key and not to the screen (planted: KT5c, KT5d) | G | one asking at the press for the words and the deed: what the screen says holds the press; an empty screen does not (31 December: a press made just before the words was lost, and with it every suite that presses at once) | 7d37e0559c | 3 of 3 on 52af92f23a (plain 253 s, slowed 758 s, hurried 228 s), 18 rows each, the planted ones among them |
| test_n_evening_e2e EV2 | a card shut early leaves him on his way to his own seat; set down beside a sitter he walks back to it (by reading) | T | he gets off the bench by a step, as a player does | 3db40f90e1, ec81986ec1 | not proved yet |
| test_settlement_planner, cost | a clock on a shared box: 463 to 596 ms of 400 on full boxes, 218 to 277 alone | C | WORLDGEN's: a1fdd47d45, ba3e039f3f on `prod-worldgen-four` (places tried and points looked at, a planted double, the clock a gate on Windows only). The one written in fbcb98a2fb is taken out again | - | WORLDGEN's; it stays by chance here until number 4 is in |
| test_hud_perf | no file of that name on any branch of the last month; `test_wave8_hud_perf_l10n` is the only one near it, and it is green in every answer of 25 to 30 December | - | - | - | to be played |

## The others, seen red and green on one sha

| test, row | cause, and how it was shown | which | cure | commit | proved |
|---|---|---|---|---|---|
| test_pages_after_load PG2 | he stood in the rain between the two looks, and the map's words of mud and shut passes were those of its last filling, up to a day old | G and T | the map asks for the ways at each opening (PG7, planted); the world stands still between the two looks | 7d37e0559c | not proved yet |
| test_ws3_valley_talk_live L4 | the place-finder's look round fell into the compared frame | T | the look is made before the first snapshot | 7d37e0559c | not proved yet |
| test_world_key_receivers | the last press's swinging view fell into the next press's changes | T | each press begins from one look that has come to rest | 3db40f90e1 | not proved yet |
| test_vault_crypt_walk VK2, VK3 | a blow throws him off the stair and he pushes at its flank; he left the breath's line to one side only, at a walk | T | he looks for the way from where he stands; he leaves to the side he is nearer to, at a run | 699ae5f74c, ec81986ec1 | VK3: one green run (its commit); the rest not yet |
| test_yard_animals GREET | the dog walks as it is facing and left the clear line in an arc, by where the first frames had put it (by reading) | T | the guest comes from where the dog looks | fbcb98a2fb | not proved yet |
| test_defeat_frame DF3 | 102 to 127 ms of 100 with games beside it, 69 alone | C | minutes of the Chronicle in frames he sees, and saves, are counted | fbcb98a2fb, b7d16d6f23 | not proved yet |
| test_sleep_frame SF1 | the hours' account (PERF) | G | PERF's, `prod-perf-wake`. Not written here | - | PERF's |
| test_riding_growers RG1, RG2 | what grew at once hung on the speed and the cores of the box | T | the kinds are held in the making while they are counted; the planted row runs every time | fbcb98a2fb | not proved yet |
| test_tpose_detector STRUCK | who fled up the stair was set forward 0.19 m in a tick at each riser; whether anybody fled that way was chance | G | the figure is drawn along with the step (`RigActor.step_behind`); row STAIR, planted | b7d16d6f23, e4f35b6f32 | not proved yet |
| test_another_ground | the earth asks for the lodes' bare stone in every twentieth frame; ninety ticks on a full box are fewer. The bodies set down at the other journey's spot are another fault, fe47c37e1a (batch 11) | T | the earth is asked before it is judged | b7d16d6f23 | not proved yet |
| test_country_parties CP1 | after a long frame the engine runs several physics frames before any node's turn: yesterday's parties beside today's Chronicle (by reading) | T | waits until the roads have been read | fbcb98a2fb | not proved yet |
| test_road_life_journey RJ5 | a party that came into being in plain sight was held back for one frame, then counted as known | G | it waits until he looks away (RL14b in test_road_life_model) | fbcb98a2fb | not proved yet |
| test_road_life_journey RJ20 | two seconds of the wall for what the road's own clock does | T | waits by the road's time | fbcb98a2fb | not proved yet |
| test_sk_finesse FIN9 | the whistle was blown where she could not stand, by where the ride before had ended: a swimmer mounts nobody | T | blown where she can stand; he is let finish a blow first; the row says why | fbcb98a2fb, b7d16d6f23 | not proved yet |
| test_life_sentence LS1b | the released person still had "indoors" from his bed (PEOPLE) | G | d72e62e467, in the base; the waits count the game's steps now | 394d516e17 | not proved yet |
| test_life_law LW14 to LW19, LW21 | somebody who called him holds the key at the inn's door (GT10's log) | T | 820c11a057, in the base; three waits count the game's steps now | 394d516e17 | not proved yet |
| test_life_regard RG10 | the row counted every journal line with "holds a" in it (by reading) | T | it counts the sentence of the way back | 394d516e17 | not proved yet |
| test_life_family_home, test_magic_on_the_fallen, test_fix_defeat DW1 | see below | | | | |

Nobody has looked yet at test_life_family_home. test_magic_on_the_fallen was changed by SK in batch 11. test_fix_defeat DW1 is cured in the base (8c6b775f26). test_defeat_frame DF1b too (e4a023a99a).
