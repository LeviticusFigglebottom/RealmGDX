# Result 1230_190235_dungeons-walk_gt4 (final)
- branch: claude/prod-dungeons-r29-z; run on e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**Taken by GT4, 19:05 UTC: both walks (with --whole and without).** The tree is being built; the PLAY_ lines and every SCRIPT ERROR come here whole, each run as soon as it ends.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| walk with the fight | --fixed-fps 60 --place=bearers_fire | RED (exit 1) | 239 | 4.4 | 0 | - | e92107fb |
| walk whole | --fixed-fps 60 --place=bearers_fire --whole | RED (exit -15) | 31 | 2.7 | 0 | - | e92107fb |

walk with the fight, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
PLAY_FAIL no mouth
```

walk whole, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```
