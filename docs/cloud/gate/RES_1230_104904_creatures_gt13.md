# Result 1230_104904_creatures_gt13 (finished, 10:53 UTC, by GT13)
- branch: claude/prod-creatures-lens-trial @ 98701a0671; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 10:49 UTC: test_big_foe_camera.** What is not named here is free.
- **0 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 157; runs with leaks or orphans at exit: 0

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_big_foe_camera | 98701a0671 | **red** | 78 | 3.2 | 2 | 157 |

### test_big_foe_camera
```
SCRIPT ERROR: Parse Error: Too many arguments for "tick()" call. Expected at most 8 but received 9.
          at: GDScript::reload (res://ai/ai_director.gd:473)
SCRIPT ERROR: Parse Error: Identifier "MonsterPresence" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "MonsterPresence" not declared in the current scope.
          at: GDScript::reload (res://creatures/creature_voices.gd:166)
SCRIPT ERROR: Parse Error: Identifier "MonsterPresence" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "MonsterPresence" not declared in the current scope.
          at: GDScript::reload (res://creatures/creature_voices.gd:169)
SCRIPT ERROR: Parse Error: Identifier "MonsterPresence" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "MonsterPresence" not declared in the current scope.
          at: GDScript::reload (res://creatures/creature_voices.gd:180)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://world/wild/night/hungry_night.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://items/item_trade.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://ui/screens/market_screen.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://ui/screens/player_screens_host.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://ui/world_hud_orchestrator.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://scenes/valley/valley_pillar_hub.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://scenes/valley/valley_waystone_stones.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://scenes/valley/valley_travel_places.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://scenes/valley/valley_road_travel.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
```
