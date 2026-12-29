# A siege, from the first word to the end: what a player meets, and where to film it

Cloud U, 29 December 2026, for the lead. Walked headless on Linux by `game/tests/war/test_siege_seen.gd` on e65f0ec3b6 (a town of the open
country, somebody who is no ruler). **Nothing was looked at: no picture, no card.** Quoted words and numbers come out of that run unless a line says "read".
How a ruler wages one from either side: `SIEGE.md`.

## The place

"A Land at War", seed 3, the open country on. The town is **Duniafell** (30 houses, timber, clanfolk), its middle at (-500, -160).

| What | Where (x, z) |
| --- | --- |
| The camp: seven tents, palisade, trebuchet, ram | (-374, -173), 127 m from the middle, east of the town |
| The siege lines with their banner (the card) | (-400, -171) |
| The town's works | (-420, -168) |
| The watch at the edge, facing the camp | (-414, -169) |
| Delia of Kelewick's grain stall | (-496, -154) |

**To have the siege there at once:** a debug build; ride to Duniafell from the wayfarers' stone, open the console (the ` key), type `siege`. `siege lift` ends it.
It needs no enemy host in the field. A console siege is the walked town's only: it never moves by itself, and the news does not know of it.
In the test the Chronicle's own hosts lay the siege; there the wars and the hosts' numbers are set by hand, because no seed promises a siege of a given town.

## What he meets, in order

| | What | Film |
| --- | --- | --- |
| 1. **The word** | "Duniafell is besieged by 900 men of the Kingdom of Ithemere under Gisla of Coraemere", from the realm's herald; "People slip out of besieged Norarwick at night and come to Duniafell". On the roads (read) a carter: "There is an army round {place}, and it doesn't let mules through." | the notice, the refugees |
| 2. **It begins** | "The host of the Kingdom of Ithemere lays siege to Duniafell." | from the town's edge at (-414, -169), looking east |
| 3. **The camp** | tents, stakes, engines, a serjeant by the banner, pickets | from (-420, -168) to the camp by day, and again at dusk |
| 4. **The streets** | at 14:00: 29 of 111 people out of doors before, 9 now (three runs: 29 to 45 before, 9 to 11 during). In a village's fields nobody works (read: `village_day.json`, "indoors") | the same spot at 14:00 before and after `siege`: the best cut there is |
| 5. **The stall** | "The market is shut: the town is under siege." Nothing is bought or sold | the stall at (-496, -154), by the key |
| 6. **The talk** | "Nothing in, nothing out, and Maira still wants to know what's for supper." "I counted their fires from the roof. Then I stopped counting." (the second is read) | one talk, about 10:40 |
| 7. **The lines' card** | man the walls, join the assault, slip through with grain, ask for terms | the card at (-400, -171) |
| 8. **The assault** | five against five before the works, once a day | "Man the walls", from behind the player |
| 9. **The truce** | the ransom is by the host's size (here 400 coppers) for three days: the stall trades, grain at 19 where it would cost 11 | the stall again, with its price |
| 10. **The end** | Here, after about 30 days, the host storms the town and leaves it: "They are over the walls of Duniafell. The host of the Kingdom of Ithemere takes what it can carry.", then "Duniafell has been sacked. The host of the Kingdom of Ithemere goes, and its carts are full." The camp is gone, the works lie in ruins, people are out again. Grain is at 28 against a plain 11 and eases over twenty days | the works at (-420, -168); the stall |

Three ends are told apart: sacked (a realm that already holds all its land allows storms a town and does not keep it), fallen, and lifted: "The siege of {town} is lifted."

If the town falls instead, "{town} has fallen: {realm} holds it now", and three houses stand burnt when it is next built (`test_siege_host`).

## What was wrong until today

- The stalls of a country town knew nothing of a siege: usual prices, open all day. Only the home market did.
- A truce opened no stall there: the keepers stayed indoors.
- Whoever tried a stall read that nobody keeps it, not why.
- A town stormed, robbed and left was told as "the siege is lifted".
- Forty men of the town's realm "gave battle" to nine hundred round the player (2 against 28), and that shut the walls' own fight off.

## For the eye, please

1. Do the camp and the works stand free of trees and houses at Duniafell? The ground was chosen by rule.
2. About ten people out of 111: does the town look afraid, or only empty?
3. A country town's stall under siege is a stall nobody stands at. The home square's are packed away under crates; the country's are not.
