# Request 1222_132143_weapons-reach2
- lane: weapons-reach2
- branch: claude/prod-weapons
- commit: 177a40d1c999e21c0d969a685d973d9f351d4e65
- suites: none (a measurement, see below)

One more short measurement, please (under a minute). Paste its whole printed output:

    godot --headless --fixed-fps 60 --path game --script res://combat/tests/measure_weapon_reach.gd -- items=wpn.short.parrying,wpn.heavy.hatchet,wpn.heavy.axe,wpn.heavy.war_pick,wpn.heavy.woodaxe,wpn.blunt.club,wpn.blunt.mace,wpn.blunt.warhammer,wpn.polearm.halberd,wpn.polearm.pitchfork,wpn.polearm.billhook,wpn.blade.long,wpn.blade.curved,wpn.thrown.javelin,wpn.thrown.axe,wpn.thrown.knife

A correction to 131153: I wrote that test_weapon_fit had ended with exit code 0 on Windows four minutes before. It was about half an hour before, and I only saw that it ended
(the next step ran); I did not read its exit code.
