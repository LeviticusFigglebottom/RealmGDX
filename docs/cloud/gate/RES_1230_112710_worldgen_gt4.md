# Result 1230_112710_worldgen_gt4 (final)
- branch: claude/prod-country-b11; run on 1d6a9896; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**CLOSED. GT3 has all four points, see RES_1230_112710_worldgen_gt3.** Here only the Python gates (point 4) ran, 96 passed and 5 failed when GT4 stopped them for a measurement that wants the box alone (the last ones, from mod_lint on, are not judged here). They say the same as GT3's: theme_lint (4 T01: 'alehouse' quarter.gd:722; 'parish' quarter.gd:148, settlement_city.gd:847, settlement_planner.gd:1417) and land_lint (wild_country.gd, meadow 3, was 2) are red, each in its tests and its check. A third red here, audio_audit tests, is this box's and not the commit's: scipy was not installed; with it 25 of 25 pass.

**The new gates are green: "shader_lint tests" and "shader_lint check" ("66 shaders and 2 written in scripts, their includes opened: ok").**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| data_tools, whole | - | RED (exit -15) | 2116 | 2.8 | 0 | - | 1d6a9896 |

data_tools, whole, the failing lines:
```
  R104 ui/out_of_play.json $.house_sims.market_auction.joined_into: joined_into 'market_hall' is not a MatterSim material (magic/monster/crafting materials or magic base_materials_assumed)
  R104 ui/out_of_play.json $.house_sims.royal_mint.joined_into: joined_into 'money_changer' is not a MatterSim material (magic/monster/crafting materials or magic base_materials_assumed)
  R104 ui/out_of_play.json $.pillar_sims.mint.joined_into: joined_into 'money_changer' is not a MatterSim material (magic/monster/crafting materials or magic base_materials_assumed)
  R104 ui/out_of_play.json $.house_sims.troupe.joined_into: joined_into 'theatre' is not a MatterSim material (magic/monster/crafting materials or magic base_materials_assumed)
  R104 ui/out_of_play.json $.pillar_sims.troupes.joined_into: joined_into 'theatre' is not a MatterSim material (magic/monster/crafting materials or magic base_materials_assumed)

Summary by rule: R104/warn=30
datalint: 950 files in 18.50 s; 0 errors, 30 warnings, 0 info (22 known errors hidden by the baseline)
-- PASS: datalint data (baseline) (18 s)

== mod_lint tests
...
```
