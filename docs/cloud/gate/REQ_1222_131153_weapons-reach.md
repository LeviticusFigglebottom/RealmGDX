# Request 1222_131153_weapons-reach
- lane: weapons-reach
- branch: claude/prod-weapons
- commit: 5c15979b802ce01b199d66885e2b46d8f1d57d50
- suites: none (a measurement, see below)

One short measurement (about a minute), no verdict. Please paste its whole printed output into the answer:

    godot --headless --fixed-fps 60 --path game --script res://combat/tests/measure_weapon_reach.gd -- items=wpn.blunt.maul,wpn.polearm.lucerne,wpn.short.knife,wpn.short.sickle,wpn.short.stiletto,wpn.short.dagger,wpn.blade.chopper,wpn.blade.great,wpn.blade.thin,wpn.polearm.boar_spear,wpn.polearm.glaive,wpn.polearm.spear,wpn.heavy.great_axe,wpn.blunt.flail

About 1222_100137_weapons-table (thank you, parts 2 to 5 of the bandits were just what I needed): four weapons have changed since. Of the `aldric` jobs please
leave out the arms `wpn.short.knife`, `wpn.short.sickle`, `wpn.blunt.maul` and `ash_spear`; the others as asked. I send a new request for those four when their
numbers are final. test_weapon_fit does exit by itself on Windows (4 minutes ago, exit code 0).
