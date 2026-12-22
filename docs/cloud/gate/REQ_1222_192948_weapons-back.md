# Request 1222_192948_weapons-back
- lane: weapons-back
- branch: claude/prod-weapons-back
- commit: 446875fe756cad7734d8a90f642839df2d9b65d4
- suites: none (a measurement, see below)

A measurement, low priority: what the short blades are worth from behind. A new policy of the script (flank) rolls past the blow and strikes in the back.

    godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=bandits policy=flank runs=30 arm=A wall=14000 out=<your log folder>

1. A=`wpn.short.knife,wpn.short.dagger`
2. A=`wpn.short.sickle,wpn.short.stiletto`
3. A=`arming_sword+heater_shield` (to compare: the same way of fighting without the short blade's rule)

Every `SUMMARY {` line into the answer, please.
