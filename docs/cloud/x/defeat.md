# Defeat: below ground, a death that is a death, and being held (cloud X, 2026-12-23)

Branch `claude/cloud-x-defeat`. The rules stay `ValleyDefeat` and `data/combat/defeat.json`; the one path is
`LivingValley._plan_defeat` -> `_wake_from_defeat` -> `_rise_from_defeat`.

## 1. Beaten below ground (V85)

**Why it was still seen.** Three causes, found by tracing and by play:

1. The figures (up at 40 health on the spot, four or five times in two minutes) are the playtest line's
   (`2d92b4e3f`, `a62d002e`: `living_valley.gd` "gets up after 2.5 s"), which never had this lane's repair.
2. `test_fix_defeat` could not have told: it pressed E at (12, 16) on the green, where the stair once was. The mouth is
   on the hill now, so E did nothing, DB1 was *skipped* and the test green. It goes to `world.barrow_way_up()` now, and
   not getting down is red.
3. The Sunken Vault had a revive of its own (`vault_fight.gd`): up at the altar, whole, among the bones, for nothing.

| | Before (this tree) | Now |
| --- | --- | --- |
| The barrow | carried up the stair; but whoever he had struck hunted him for good (`hurt_by_slot`), at any distance, and met him at the foot of the stair | every living foe goes back to its post and forgets him (`DungeonBestiary.stand_down`); the dead stay dead, wounds and chests stay as they are |
| A site dungeon | the place's own story, at its mouth (cloud DB) | the same, and the same standing down. `_wake_clear_of_foes` and DB's rule are untouched |
| The Vault | up at the altar, 100 health, no price | the journey's own defeat rules: hours, half health, perhaps a wound; he wakes by the way in, 8 s of grace, the bones back in their places. The row is in `journey.defeats` when he comes home |
| Who did it | every monster counted as "environment" (a fall from a height): goblins robbed nobody, wolves did | the species' family names the victor (`victor_of_family`): goblins and giants rob or hold for ransom; beasts and the dead take no prisoners |
| F5 or leaving while he lies there | the file held a man beaten and unpaid | the fall is settled first (`settle_fall`) |

Bounds: one row a fall, at most half the purse, at most 10 hours; never death without the rule below.

## 2. Ironman: a death ends the journey (G107, P123)

`combat.permadeath` stays off by default. On, any fall is a death, wherever it happens (road, camp, below, the Vault);
fists and Ser Aldric's bout are none. `ValleyJourneysEnd`:

- **No heir:** one second into the fall the file is closed (`AutosaveManager.on_player_death_ironman`): archived, no
  longer loadable. A card tells his name, how and where he died, his days, his purse and up to five deeds from the town's
  own record. Its one choice is the title.
- **An heir:** the sim's own succession (`ValleyFamily.succeed_on_death`), at home, whole, six hours
  later behind the dark card; the same card names both; the
  save is written at once, whatever the gap. The parent's wounds are not the heir's.
- F5 and F9 do nothing; leaving by the menu while he lies there settles the death first.
- The rule's hint said a defeat before there is an heir "still leaves you robbed". It says now what happens.

Limits: with an heir, a game *killed* within the 2.5 s of the fall (or the few seconds of the dark card) comes back to the last autosave, and so does one
killed in the 3 s of a fall in the Vault. The archive is the last write before the fall. Deeds are those the town still
remembers (`PersonStore` lets old ones go).

## 3. Held by the outlaws (G106)

"Captured" by the crag's men, or by outlaws met within 400 m of the camp while any of the crag's men lives: he wakes tied
to a post in their camp, four hours on, his purse untouched. They let him be, his hands are empty, and the rope keeps him
within a step. The card comes up once by itself, then by E.

| Way out | Price |
| --- | --- |
| Pay | the ransom: a quarter of the purse, 20 to 400 |
| Slip away, by night, once a night | 45 in 100, 30 more after each try; caught: 15 health and 3 hours. A load does not throw again |
| Wait for a companion (one in the party) | the hours to dark and half the ransom |
| Work it off (who cannot pay) | 10 hours |
| Do nothing | after 36 hours they take half the purse and turn him out |

He is set down clear of them by the same rule as after any defeat. Elsewhere (below ground, far from the camp, soldiers)
"captured" is still told in its line. Numbers: `defeat.json` `captive`; words: `themes/fantasy/realm/captive_words.json`,
`journeys_end.json`.

## 4. The burnt granary (`ValleyLaw.hold_back_bread`)

What a burnt granary's bread is worth is kept back also from one who goes quietly into the cell, or is sent there by the
court: out of the purse, then in grain from the pack. The cell is the fine's sum and the hours besides.

## Saves

`journey.captive`, and outcome `died` in `journey.defeats` (row in `docs/SAVES.md`). Old saves have neither and load.

## Tests

`test_life_dungeon_defeat`, `test_life_permadeath`, `test_life_captive` (New Journey, keys; what is staged is said in the
header and the log), `test_fix_defeat`, GR8 in `test_w_grain_run_live`. Planted faults are in each file's header.

## For the PC to photograph

1. The barrow (E at the arch on the hill), beaten below: the dark card, then the arch in daylight with the line.
2. The Vault: beaten by the altar; the wake by the way in, and the line under the place's name for 8 s: does it fit?
3. Ironman without an heir, at the crag (-42, 172): the last card. Is it long enough on the eye, and is the body behind it
   right? The same with an heir at the Flagon's door.
4. Tied to the post beside the crag's fire, by day and after 20:00: the post itself is not drawn, he stands with empty
   hands. A post and a rope on the wrists would tell it.

## Handoff (2026-12-23, 19:20 UTC)

Rows 1 to 4 are built. Code tip `8bf0920ab`; `f25d8c292` changes a test only. Base `8b64d269a`.

| Test | Result | Code it ran on |
| --- | --- | --- |
| test_life_permadeath | 16/16 | `8bf0920ab` (one run before was killed for memory after PV0, all green so far) |
| test_defeat_frame | 19/19, on a shared box, not alone | `8bf0920ab` |
| test_life_law | 22/22 | `8bf0920ab` |
| test_n_family_e2e | 64/64 (62/63 before its own change: the last card stood open, and it was night) | `f25d8c292` |
| test_combat_rules | green | `8bf0920ab` |
| test_life_captive | 21/21 | `c76380f03` |
| test_config_live_defeat, test_defeat_order | 8/8, 3/3 | `c76380f03`, the second with the last small edit under way |
| test_life_dungeon_defeat | 18/18 | `5834fcd87` |
| test_w_grain_run_live, test_vault_journey, test_vault_fight, test_n_family_unit, test_ws8b_valley_barrow, test_region_defeat_wake | 10/10, 13/13, 19/19, 21/21, 9/9, 5/5 | between `5834fcd87` and `8f31ebc07` |
| test_fix_defeat | 19/19; DB1 (by the foes' own blows) *skipped*, they did not find him in 120 s; test_life_dungeon_defeat has it | `a676b2001` |
| data_tools_ci | 99/99 | `a676b2001`; not again since |

**Red:** nothing known. **Not run to an end:** `test_delve_e2e` (a fall in a site dungeon, DB), `test_ws8_dungeon_occupants`,
`test_n_fights_e2e`: each was stopped or cut off by the queue. The planted run `-- plant=spare` of test_life_permadeath was never
made. No picture was taken. The heir's longest frame (59 ms) is from a probe, not a gate.

**Next:** 1. those three and the plant. 2. `data_tools_ci`, `test_fix_defeat` and `test_life_dungeon_defeat` on the tip. 3. Merge:
`cloud-x-night` and `cloud-x-stealth` also edit `valley_law.gd`, `cloud-x-stealth` also `living_valley.gd`; DB's
`cloud-db-barrow` edits `living_valley.gd` near `_tick_foes`. 4. A post and a rope to be seen at the camp.
