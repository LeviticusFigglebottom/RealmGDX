# Result 1222_075331_creatures
- branch: claude/cloud-ct-arena @ ae62fb98e46b4c6339947d3757286adb18b8b4bf (= claude/overhaul-integration head); Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3 jobs on 4 cores
- `direct` = not a row in run_godot_headless_ci.ps1, run with `--script` (exit code is the verdict)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_creatures | **FAIL 892/893** | 52 | direct; BAKED, see below |
| test_person_foe | PASS 8/8 | 15 | direct |
| test_wild_monsters | PASS 12/12 | 7 | direct |
| test_ws8_dungeon_occupants | PASS | 41 | |
| test_ws8b_species_hooks | PASS 10/10 | 27 | |
| test_monster_forms | PASS 5/5 | 10 | direct |
| test_creature_voices | PASS 17/17 | 62 | direct |

test_creatures failing line:
```
[FAIL] BAKED :: every creature is baked from its present data - 127 baked, stale ["shard_wraith"] (run tools/creatures/bake_creatures.gd)
```
Base: this commit is the claude/overhaul-integration head, so the base has it too (claude/prod-motion-ticks 4893ca2d shows the same line). History: data/creatures/shard_wraith.json last changed in f19f4e5e, and game/creatures/baked/shard_wraith.res was committed later in 5847656f, so the bake is newer than that file; the stale hash then comes from another input to `CreatureLibrary.spec_of("shard_wraith")` (species.json, theme species, VERSION) or from `JSON.stringify` of a float printing differently on Linux than where it was baked. Ask the PC: if BAKED passes on Windows at ae62fb98, it is a platform hash difference (source_hash = hash(JSON.stringify(spec))) and the check should hash something platform-stable; if it fails there too, rebake shard_wraith.

- SCRIPT ERROR: 0; engine orphans: none reported
