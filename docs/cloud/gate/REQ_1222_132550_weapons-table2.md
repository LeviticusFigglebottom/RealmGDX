# Request 1222_132550_weapons-table2
- lane: weapons-table2
- branch: claude/prod-weapons
- commit: 3aecfd7088f1d160d3df7096e6df518387586db6
- suites: none (a measurement, see below)

The last long measurement of this round, and it replaces the rest of 1222_100137_weapons-table: please drop what is still to run of that one (its bandits results stay in use
where the weapon has not changed). The reach of most weapons was wrong and is now measured, so the fights change. Same command, same rules, parts as they come, low priority:

    godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=E policy=skilled runs=30 arm=A wall=14000 out=<your log folder>

In this order (the first two answer the question that was asked; if three runners can share the rest, all the better):

1. E=bandits A=`wpn.short.knife,wpn.short.sickle,wpn.blunt.maul,ash_spear`
2. E=aldric  A=`wpn.short.knife,wpn.short.sickle,wpn.blunt.maul,ash_spear`
3. E=bandits A=`wpn.blade.great,bastard_longsword,wpn.blade.thin,wpn.short.stiletto`
4. E=aldric  A=`wpn.blade.great,bastard_longsword,wpn.blade.thin,wpn.short.stiletto`
5. E=aldric  A=`arming_sword+heater_shield,wpn.blade.curved+buckler,great_dane_axe,wpn.heavy.axe+heater_shield`
6. E=aldric  A=`wpn.short.dagger,wpn.blunt.mace+heater_shield,wpn.blunt.flail,wpn.polearm.lucerne`
7. E=aldric  A=`wpn.polearm.boar_spear,halberd,wpn.polearm.glaive,wpn.blade.chopper`
8. E=bandits A=`arming_sword+heater_shield,wpn.blade.curved+buckler,wpn.blade.chopper,wpn.blunt.flail`

Every `SUMMARY {` line into the answer, please.
