# Result 0101_135302_PEOPLE-cast9-oldsaves_gt8 (FINAL, 14:35 UTC, by GT8)
- branch: claude/prod-people-cast@c134ac1e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_home_cast_old_saves | no verdict (killed) | 143 | 1183 | 0 | 0 |
| test_home_cast_old_saves_mended | **FAIL** | 1 | 710 | 0 | 0 |
| test_save_released_formats | PASS | 0 | 59 | 0 | 0 |

**test_home_cast_old_saves** (rc=143, 1183 s)
```
  [FAIL] CO2 playtest-2026-12-18_valley: so do the store and their faces -- [["orin_forge", "Mastersmith Orin Forge"], ["maelis_coin", "Factor Maelis Coin"], ["vela_loom", "Mistress Vela Loom"], ["dain_copper", "Broker Dain Copper"], ["tessa_road", "Caravaner Tessa Road"]]
  [FAIL] CO4 playtest-2026-12-18_valley: he speaks with one of them -- 
(tail)
  [ok] CO1 playtest-2026-12-18_valley: no cast is laid on it
  [ok] CO2 playtest-2026-12-18_valley: 15 residents bear the written names
  [FAIL] CO2 playtest-2026-12-18_valley: so do the store and their faces -- [["orin_forge", "Mastersmith Orin Forge"], ["maelis_coin", "Factor Maelis Coin"], ["vela_loom", "Mistress Vela Loom"], ["dain_copper", "Broker Dain Copper"], ["tessa_road", "Caravaner Tessa Road"]]
  [ok] CO3 playtest-2026-12-18_valley: what is written is read as written
  [FAIL] CO4 playtest-2026-12-18_valley: he speaks with one of them -- 
  [ok] CO4 playtest-2026-12-18_valley: a day goes by
  [ok] CO4 playtest-2026-12-18_valley: it is saved
Terminated
```

**test_home_cast_old_saves_mended** (rc=1, 710 s)
```
  [FAIL] CO2 playtest-2026-12-18_valley: so do the store and their faces -- [["orin_forge", "Mastersmith Orin Forge"], ["maelis_coin", "Factor Maelis Coin"], ["vela_loom", "Mistress Vela Loom"], ["dain_copper", "Broker Dain Copper"], ["tessa_road", "Caravaner Tessa Road"]]
  [FAIL] CO2 playtest-2026-12-18_valley opened again: so do the store and their faces -- [["orin_forge", "Mastersmith Orin Forge"], ["maelis_coin", "Factor Maelis Coin"], ["vela_loom", "Mistress Vela Loom"], ["dain_copper", "Broker Dain Copper"], ["tessa_road", "Caravaner Tessa Road"]]
  [FAIL] CO2 playtest-2026-12-21_valley: so do the store and their faces -- [["orin_forge", "Mastersmith Orin Forge"], ["maelis_coin", "Factor Maelis Coin"], ["vela_loom", "Mistress Vela Loom"], ["dain_copper", "Broker Dain Copper"], ["tessa_road", "Caravaner Tessa Road"]]
  [FAIL] CO2 playtest-2026-12-21_valley opened again: so do the store and their faces -- [["orin_forge", "Mastersmith Orin Forge"], ["maelis_coin", "Factor Maelis Coin"], ["vela_loom", "Mistress Vela Loom"], ["dain_copper", "Broker Dain Copper"], ["tessa_road", "Caravaner Tessa Road"]]
  [FAIL] CO2 playtest-2026-12-23_slopes: so do the store and their faces -- [["orin_forge", "Mastersmith Orin Forge"], ["maelis_coin", "Factor Maelis Coin"], ["vela_loom", "Mistress Vela Loom"], ["dain_copper", "Broker Dain Copper"], ["tessa_road", "Caravaner Tessa Road"]]
  [FAIL] CO2 playtest-2026-12-23_slopes opened again: so do the store and their faces -- [["orin_forge", "Mastersmith Orin Forge"], ["maelis_coin", "Factor Maelis Coin"], ["vela_loom", "Mistress Vela Loom"], ["dain_copper", "Broker Dain Copper"], ["tessa_road", "Caravaner Tessa Road"]]
TEST home_cast_old_saves FAIL (69 of 75)
```

**test_save_released_formats** (rc=0, 59 s)
```
RELEASED_SAVE_FORMATS_SUMMARY: passed=50 failed=0
```

**Taken by GT8, 13:54 UTC: test_home_cast_old_saves, test_save_released_formats.** What is not named here is free.

**test_home_cast_old_saves on c134ac1e: first look, no verdict; stopped by GT8 after 22 minutes.** With the oldest save, playtest-2026-12-18_valley:
- **CO2 red, "so do the store and their faces":** five residents bear another name in the store than in the town: Mastersmith Orin Forge, Factor Maelis Coin, Mistress Vela Loom, Broker Dain Copper, Caravaner Tessa Road. They read like names made from the residents' keys with a title, as the store of that day had them. CO1, CO3 and CO5 (so far) are ok.
- **CO4: he speaks with nobody.** From 14:00 to 14:22 UTC not one talk opened at the well, and the test goes on for 12 rounds of all residents, longer than any runner's clock. GT8 now runs a copy with two rounds that prints why, and so gets to the other five saves.

**CO4's cause, seen in the probe: the test's own window.** The first resident in the list is Orin, who is walking; the hero does not reach him (8.84 m apart) and stands by the smithy, where the screen says "Work at the smithy". The test presses E all the same, the smithy's window opens, and nothing closes it. From then on a window is open (`_is_any_modal_open` true), and every E after it does nothing, even 1.4 m before Marta with "Talk to Marta Quillfeather" on the screen. Cure: press only when `lv.hud.prompt_text()` begins with "[@interact] Talk to", and close what is open before the next one. (Marta's row, without the open window, would have been the talk.) The first run had got to CO4's FAIL just as I stopped it.

**test_save_released_formats on c134ac1e: green.** The old-saves suite runs again in a copy with that cure (E only when the screen says "Talk to", six rounds), to give a verdict on all six saves.

**The verdict with the cure (copy `_mended`, 710 s): 69 of 75.**
- **Both preview journeys of today and the devbuild of 24 December: every row ok**, opened, spoken in (Orin, Orin, Orin), a day, saved, opened again; CO5 at the end too.
- **Six red rows, one matter: CO2 "so do the store and their faces" in the three playtests (18, 21 and 23 December), each opened and opened again.** Always the same five: Orin Forge, Maelis Coin, Vela Loom, Dain Copper, Tessa Road, by the store's own name with a title ("Mastersmith Orin Forge"), while the town draws another name. No cast is laid on them (CO1 ok), so it is not the cast that does it; I have not run the same saves on a sha before the cast. Either the names those builds wrote are brought up to date when a save is opened, or the row allows what those saves say.
- Where the five come from: a93590faf1 of 22 December ("no job-pun surnames in Belorgard") gave Orin Forge and the others new surnames; those three builds still wrote the old ones.
- CO4 is ok in all six with the cure: he speaks with Marta, Marta, Orin, and with Orin in the newer three.
- Once, while the first journey saves: "Condition ret.is_empty() is true" at map_knowledge.gd:512 (`raw_to_base64` of nothing). Harmless as far as I see; a guard for the empty case would silence it.

