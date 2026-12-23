# Result 1223_060126_netflask (final)
- branch: claude/prod-weapons-netflask @ 8a2fef9f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 2 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**Each flies and strikes as itself now:** knife 16.2 pierce, javelin 28.0 pierce, axe 26.6 cut, stone 9.7 crush (all four were 27.2 pierce in 1223_053502). No CHECK FAIL line; the 'as thrown' line is in the output below.

test_thrown_each, whole output:
```
CHECK ok   TE1 no two of the four do the same  | throwing_knife 19.5 pierce 27 m/s poise 9 wind 0.70, javelin 36.4 pierce 25 m/s poise 22 wind 1.15, throwing_axe 33.8 cut 20 m/s poise 28 wind 1.30, sling_stone 12.6 crush 19 m/s poise 20 wind 0.90
CHECK ok   TE1 a stone crushes, an axe cuts, a knife and a javelin pierce 
CHECK ok   TE3 on the average they do what one did 25.6 against 25.2
CHECK ok   TE2 planted, the numbers of before: seen throwing_knife and javelin: damage 18.0, flicked
CHECK ok   TE5 the dead in the barrow are struck each in its own way { "throwing_knife": { "type": "pierce", "share": 0.4, "poise": 9.0, "reels": false }, "javelin": { "type": "pierce", "share": 0.4010989010989, "poise": 22.0, "reels": false }, "throwing_axe": { "type": "cut", "share": 0.70118343195266, "poise": 28.0, "reels": false }, "sling_stone": { "type": "crush", "share": 1.8015873015873, "poise": 20.0, "reels": false } }
CHECK ok   TE5 a stone breaks bones, a knife goes between them 
CHECK ok   TE5 the axe shakes him more than the knife 
  as thrown: { "throwing_knife": { "frames": 6, "raw": 16.2, "type": "pierce", "speed": 19.9999980926514 }, "javelin": { "frames": 15, "raw": 28.0, "type": "pierce", "speed": 17.0 }, "throwing_axe": { "frames": 20, "raw": 26.6, "type": "cut", "speed": 14.9999990463257 }, "sling_stone": { "frames": 14, "raw": 9.7, "type": "crush", "speed": 14.0000009536743 } }
CHECK ok   TE4 each strikes the straw man in its own way 
CHECK ok   TE4 no two for the same damage or at the same speed [{ 16.2: "throwing_knife", 28.0: "javelin", 26.6: "throwing_axe", 9.7: "sling_stone" }, { 20.0: "throwing_knife", 17.0: "javelin", 15.0: "throwing_axe", 14.0: "sling_stone" }]
CHECK ok   TE4 the knife leaves first, the axe last 
TEST thrown_each PASS (10 checks, 0 failed)
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_combat_profiles | PASS | 2 | 0.2 |  |
| test_overhaul_p6a_weapons | PASS | 2 | 0.3 |  |
| test_throwing | PASS | 88 | 2.9 |  |
| test_thrown_each | PASS | 94 | 3.2 |  |
| test_ws8b_ranged_spells | PASS | 49 | 2.3 |  |
