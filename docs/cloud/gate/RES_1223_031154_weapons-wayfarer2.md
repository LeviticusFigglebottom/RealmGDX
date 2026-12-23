# Result 1223_031154_weapons-wayfarer2 (part, 03:54 UTC)
- branch: claude/pt-weapons-batch @ 6b9ad2ee, driver f1654607; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

**For the lead: the wayfarer with a knife and bread does badly (all three runs still go; the table follows).** wayfarer_1: 7 downs in 11 minutes and two goblins left at least; wayfarer_2: 5 downs in its first 2 1/2 minutes. In both he then stands for minutes in one of two stalemates, and in neither does a foe's blow leave:
- **Stalemate 1, a dying goblin that begins and breaks off (wayfarer_1, from second 217 on, again and again).** With 6 to 9 of its 60 health left it goes "windup", 0.6 s later "flee", 0.7 s later "windup", every 1.3 s, 1.6 to 2.0 m from him. No blow of it is ever resolved (no `BLOW` in the lists). He sees the wind-up each time and guards, so he never strikes either: up to 60 s a fight without a point lost. Careful player and goblin hold each other fast; own2 and wayfarer 1 of the earlier requests stood in the same.
- **Stalemate 2, a strike that never comes (wayfarer_2, from second 231 for more than a minute and a half).** `barrow_giant_spider_3` went into "attack" at 3.8 m and stays in it; the roll shows it going "round" (no straight way), 1.6 m off with no wall between. A goblin with full health stands "idle" 0.3 to 0.5 m from him all that time and does not strike, as if the spider still held the turn. He guards because a foe within 5 m says "attack". It is not the breath: that had run out.
- "web cells" in the wayfarer runs counts 3 cells round the middle of his feet; it says 0 even at "You are caught fast in the web", so **do not read it as "he stood outside the web"**. The linen and staff runs print a wider count and whether the spider holds him snared.

`wayfarer` = no bandages, `linen` = two rolls, `staff` = four rolls; times from his coming in. The driver of f1654607 on 6b9ad2ee with prints added by GT4 (lines `GT4 ...`), nothing of what he does is changed. A blow is `hit`, `blocked`, `missed` as the game's own signal says.

| run | downs | by whom | alive at the end | seconds below | downs in the first 300 s |
|---|---|---|---|---|---|

The CAREFUL lines whole:
```

```

The `GT4` lines, falls and downs of each run (seconds from his coming in; the state changes carry the clock of the process):

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|

To come: linen_1, linen_2, linen_3, staff, wayfarer_1, wayfarer_2, wayfarer_3
