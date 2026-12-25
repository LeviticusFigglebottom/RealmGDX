# Result 1225_011609_switch-bake_gt6 (part, 2 to come, by GT6)
- branch: claude/pc-country-on @ f3bd0f7e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 0 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6 whole, 25 December 01:18 UTC, before everything else on this box: A and B on f3bd0f7e, then C and D on 85cb80fd, one after the other, each run in a fresh user folder. E follows only after these.

**Row A is in (01:21 UTC): STALE, by one file.** 19 of 20 files are byte for byte what a fresh build makes, the voxel field among them; `terrain_c2a361a87bab899d4d1e163f.bin` differs. Word for word:
```
BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 79.4 s -> /tmp/shipped_cache.Bn2jAe/out
shipped_cache_check: 20 files, 16398562 bytes shipped
shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write
  terrain_c2a361a87bab899d4d1e163f.bin differs
exit 1
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|


