# Result 1224_215243_cloud-y-bodies-country2_gt4 (final)
- branch: claude/cloud-y-bodies-country; run on ecd31571; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| data_tools | - | RED (exit -15) | 99 | 0.2 | 0 | - | ecd31571 |

data_tools, the failing lines:
```

== ui_skin_lint tests
.................                                                        [100%]
17 passed in 0.13s
-- PASS: ui_skin_lint tests (1 s)

== ui_skin_lint skins (--strict)
ui_skin_lint: 13 skins checked (11 cultures + 2 special); 0 errors, 0 warnings, 0 info
-- PASS: ui_skin_lint skins (--strict) (0 s)

== ui_art tests
.......................
```
