# A beast among the houses (cloud U, 1 January)

The rule is the lead's, its questions are WE's (`game/world/wild/beast_fear.gd`: who sees or hears it, who runs or stands, which door, when it is over).
What the people of villages, towns and Belorgard then do is `game/world/killing/beast_alarm.gd`, one for each `TownFighters`.

| He sees | Rule | Row (`test_beast_alarm`) |
| --- | --- | --- |
| Those near it start back; one cries what it is: "Wolf! Get inside!" | sight or hearing, each for themselves; nobody further off takes notice | BA2 |
| They run behind the nearest door that does not lead past it | BeastFear's door in sight, else a door of the place within 120 m; with none, away from it, and on while it is near | BA2, BA9 |
| A grown one waits for the child beside them and takes it along | within 12 m, one of its own house first; 3 s at most | BA4 |
| One of the watch comes at the cry and stands six metres before it, between it and the others | within 45 m. **He stands; he does not fight it:** beasts of the wild strike at the player only | BA3 |
| Nobody comes out while it is within 45 m; then one after another, and back to what they did | 12 s after it is gone, 1.3 s apart | BA5 |
| They tell of it: here the same day, in the next places one to five days later, on the road, and as a rumour with its place | TownMemory "beast", saved; once a day and place | BA6 |
| By night those who sleep sleep on | indoors nobody takes notice | BA7 |

Planted: nobody takes notice (BA1, as it was until today), nobody comes out (BA5).
Told from outside: `BeastAlarm.told_of(lv, at, species)`.
