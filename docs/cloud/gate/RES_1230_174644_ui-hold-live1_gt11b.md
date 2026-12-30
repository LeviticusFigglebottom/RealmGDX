# Result 1230_174644_ui-hold-live1_gt11b (part, 10 to come, 18:19 UTC, by GT11's second session)
- branch: claude/prod-ui-holdings-live @ 689d9bd85f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 2 not**; SCRIPT ERROR lines, all runs: 51

Taken by GT11b, 17:47 UTC: the suites named here; what nobody has named is free.

Still to come: test_every_script_loads, test_holdings_live, test_holdings_page, test_journal_wishes, test_l10n_string_table, test_m6_integrated, test_n_household_page, test_story_wishes, test_toast_whole, test_town_holdings

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | 689d9bd85f | killed (memory?) | 20 | 3.0 | 49 | 0 | 1 |
| test_holdings_live | 689d9bd85f | RED | 1 | 0 | 2 | 0 | 1 |

### test_every_script_loads, run 1: killed (memory?) (exit -9)
```
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHUD" from "res://scenes/valley/valley_hud.gd".
at: GDScript::reload (res://scenes/valley/valley_life.gd:228)
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHUD" from "res://scenes/valley/valley_hud.gd".
at: GDScript::reload (res://scenes/valley/valley_life.gd:228)
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHUD" from "res://scenes/valley/valley_hud.gd".
at: GDScript::reload (res://scenes/valley/valley_life.gd:229)
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHUD", because of a parser error.
at: GDScript::reload (res://scenes/valley/flagon_door.gd:249)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://text/line_memory.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://ai/ambient_bark_gate.gd:0)
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHUD" from "res://scenes/valley/valley_hud.gd".
at: GDScript::reload (res://scenes/valley/dg/valley_earth_hand.gd:272)
SCRIPT ERROR: Parse Error: Cannot infer the type of "hud" variable because the value doesn't have a set type.
at: GDScript::reload (res://scenes/valley/dg/valley_earth_hand.gd:250)
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHUD" from "res://scenes/valley/valley_hud.gd".
at: GDScript::reload (res://scenes/valley/dg/valley_earth_hand.gd:274)
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHUD" from "res://scenes/valley/valley_hud.gd".
at: GDScript::reload (res://scenes/valley/dg/valley_earth_hand.gd:274)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://scenes/valley/dg/valley_earth.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://ai/road_breaks.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://ai/road_traffic.gd:0)
SCRIPT ERROR: Parse Error: Could not resolve external class member "hud".
at: GDScript::reload (res://world/dungeons/db/site_posts_live.gd:964)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/dungeons/db/scene_parts.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/dungeons/db/lord_roost.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/dungeons/db/lord_event.gd:0)
SCRIPT ERROR: Parse Error: Could not resolve script "res://scenes/valley/valley_hud.gd".
at: GDScript::reload (res://scenes/valley/living_valley.gd:31)
SCRIPT ERROR: Parse Error: Could not parse script from "res://scenes/valley/valley_hud.gd".
at: GDScript::reload (res://scenes/valley/living_valley.gd:110)
SCRIPT ERROR: Parse Error: Cannot infer the type of "h_open" variable because the value doesn't have a set type.
at: GDScript::reload (res://scenes/valley/living_valley.gd:2454)
... 58 more such lines
--- last lines
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHUD" from "res://scenes/valley/valley_hud.gd".
          at: GDScript::reload (res://scenes/valley/we/valley_open_sky.gd:245)
          GDScript backtrace (most recent call first):
              [0] _initialize (res://tests/test_every_script_loads.gd:34)
```

### test_holdings_live, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://tests/ui/test_holdings_live.gd:159)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://tests/ui/test_holdings_live.gd:159)
--- last lines
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
          at: GDScript::reload (res://tests/ui/test_holdings_live.gd:159)
ERROR: Failed to load script "res://tests/ui/test_holdings_live.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```
