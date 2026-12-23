# Request 1223_061124_dungeons
- lane: dungeons
- branch: claude/prod-hoard-call
- commit: 507462ce119b77732ad648dd2b66b66734ee4446
- suites: Branch claude/prod-hoard-call @ 507462ce119b77732ad648dd2b66b66734ee4446 (base: claude/pc-one-trial 6578bc119). After --import: res://scenes/valley/tests/test_barrow_end.gd (want 11/0), the same with -- plant=asleep (BE9 red wanted); res://scenes/valley/tests/test_hoard_wakes.gd (6/0) and -- plant=asleep (red wanted); res://creatures/tests/test_creature_voices.gd; every suite under game/audio that reads creature_sounds.json or checks sfx files; python tools/op_lint/op_lint.py; tools/op_lint/lambda_lint.py; tools/theme_lint/theme_lint.py check. A red: say if 6578bc119 has it too.
