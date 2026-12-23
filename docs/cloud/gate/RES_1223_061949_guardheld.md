# Result 1223_061949_guardheld (final)
- branch: claude/prod-weapons-guard-held @ 0886392b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 10 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 2 runs, 366 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

test_guard_held, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [GH1] held through a roll
  [PASS] [GH2] what came up by itself holds the blow and is no parry: blocked
  [PASS] [GH1] pressed in the middle of a stagger
  [PASS] [GH3] let go it comes down
  [PASS] [GH2] one raised to meet it is still a parry: parried
  [PASS] [GH3] let go during the roll it stays down
  a cut with the button held: struck false, guard up after it true
  [PASS] [GH4] after a cut with the button held the guard is up again
  [PASS] [GF] planted, nobody asks again: he stands open with the button down
GUARD_HELD_SUMMARY: passed=8 failed=0
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_actor_fade_and_stick | PASS | 4 | 0.3 |  |
| test_bout_and_guard | PASS | 132 | 2.9 |  |
| test_combat_live_rules | PASS | 74 | 3.0 |  |
| test_combat_rules | PASS | 4 | 0.2 |  |
| test_config_live_combat | PASS | 4 | 0.3 |  |
| test_directional_live | PASS | 4 | 0.3 |  |
| test_guard_held | PASS | 4 | 0.3 |  |
| test_input_and_prefs_wiring | PASS | 32 | 2.0 | engine ERROR lines: 4 |
| test_orientation_live | PASS | 247 | 4.6 |  |
| test_rig | PASS | 20 | 0.3 |  |
