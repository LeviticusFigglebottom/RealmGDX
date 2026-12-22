# Request 1222_141521_weapons-point
- lane: weapons-point
- branch: claude/prod-weapons
- commit: f2331f51e2ca452afecc7df532f7c870a4b3f1e0
- suites: test_combat_rules test_directional_live test_saddle_fight test_swing_contact test_overhaul_p6a_weapons

An addition to 132550_weapons-table2 (thank you, the first duels showed a real fault): the rapier fought with its edge. On this commit, same command and rules, after the jobs
that are running (jobs 1 and 2 of that request stay the most important):

    enc=aldric  arm=wpn.blade.thin,wpn.short.stiletto runs=30
    enc=bandits arm=wpn.blade.thin,wpn.short.stiletto runs=30

In 132550's job 3 (bandits) please leave out `wpn.blade.thin` and `wpn.short.stiletto` if it has not begun with them. Nothing else in the table changes with this commit.
Beside it, quickly: `test_combat_rules`, `test_directional_live`, `test_saddle_fight`, `test_swing_contact`, `test_overhaul_p6a_weapons`.
