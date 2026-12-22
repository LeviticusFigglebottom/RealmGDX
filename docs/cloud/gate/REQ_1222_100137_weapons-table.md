# Request 1222_100137_weapons-table
- lane: weapons-table
- branch: claude/prod-weapons
- commit: eae0daab0582c89289d24b5bbe9184c44df19e60
- suites: none (a measurement, see below)

Not suites: a measurement, and it is long. Please run these as separate jobs beside your other work, at low priority; send what is done as it comes, in parts
if you like. Each line is one job (about 30 scripted fights a weapon in the real valley, headless).

    godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=E policy=skilled runs=30 arm=A wall=14000 out=user://wt_X

with E = `bandits` (three men, one an archer) and again E = `aldric` (one man with a shield, a duel), and these groups for A:

1. `arming_sword+heater_shield,wpn.blade.curved+buckler,wpn.blade.thin,wpn.blade.chopper`
2. `bastard_longsword,wpn.blade.great,great_dane_axe,wpn.heavy.axe+heater_shield`
3. `wpn.short.knife,wpn.short.dagger,wpn.short.stiletto,wpn.short.sickle`
4. `wpn.blunt.mace+heater_shield,wpn.blunt.flail,wpn.polearm.lucerne,wpn.blunt.maul`
5. `ash_spear,wpn.polearm.boar_spear,halberd,wpn.polearm.glaive`

Please paste every line that begins with `SUMMARY {` (one per weapon) into the answer, and the exit codes. If a weapon id is refused, say so and go on.
