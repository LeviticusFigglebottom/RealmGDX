# Result 1230_190211_creatures_gt14 (complete, 19:13 UTC, by GT14)
- branch: claude/prod-creatures-guard @ 6f99ad447; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 1 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 1

- `test_creatures`: one red row, BAKED: 39 of 165 creatures are not baked from their present data (hounds, bears, cats, boars, deer, cattle, mammoths, four lords' bodies and the like). It is the overdue bake the other runners report on this lane's earlier commits. **The barrow-wight and the barrow king, which this commit baked, are not among them.** Every other row is green. Not repeated.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_creatures | 6f99ad44 | **red** | 1 | 316 | 3194 | 0 | 1 | 0 |

test_creatures  (6f99ad44):
```
[FAIL] BAKED :: every creature is baked from its present data - 165 baked, stale ["black_dog", "blight_hound", "boar", "boss_den_mother", "boss_flood_spirit", "boss_obsidian_warden", "boss_pillar_troll", "boss_rime_wight", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "ly
```
