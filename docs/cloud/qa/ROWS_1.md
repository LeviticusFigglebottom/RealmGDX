# ROWS 1: the slice's rows on the one tree, by what a player meets

QA, the third session, from 2026-12-23 05:18 UTC. **Tree:** `claude/cloud-z-next2` 42c8d9671 (holds `cloud-z-one` ad69750d3, and CT, U's siege, Y, N, MQ's seven lines after it), the country switched off as it ships. Headless Linux: nothing here is about looks, sound or frame rate. Missing things first.
Rows 4, 7, 10, 11 and 12 are the first session's (`ROWS_2.md`). Where a line says **next3**, it was played on `cloud-z-next3` 04effe61f.

## Grades so far
| Row | Grade | Why, in one line |
| --- | --- | --- |
| 1 Worlds and ways to begin | **D+** | Two ways are lives of their own now (ruler, war); the town still greets an emperor as a stranger |
| 5 Dungeons | **D as shipped, C- with the country on** | A player meets two, the Barrow and the Vault. The 25 kinds lie in the country, which is off; see below |
| 6 Bosses | **not graded** | No boss was met by play here |
| 14 Modular | **D** | The second setting is a button, not a world; packs and mods were not tried by play |
| 8 Quests | **B-** | All seven great lines play to an ending by keys, and the first is met at the Flagon's door; one is over in an hour, and 7 of 41 endings were seen |
| 9 Politics and war | **B** | War from above and from below: declared, fought, ended; a siege in one's own town; a man of no rank enlists, fights and rises (next3) |

## Row 8: the seven great lines
Played with MQ's own player (keys and clicks, F5 and F9 in the middle, the way found from the screen), one run each, 0 script errors from the game.
| Line | Ending reached | Meetings | Days | Checks |
| --- | --- | --- | --- | --- |
| What You Left Behind | named | 7 | **none: one hour of the first afternoon** | 7 of 7 |
| The Guilds and the Knife | commune | 9 | 11 | 8 of 8 |
| The Faith | fraud | 8 | 11 | 8 of 8 |
| The Wild | covenant | 8 | 17 | 8 of 8 |
| What lies below | sealed | 5 | 10 | 8 of 8 |
| The War | an ending | 6 | 10 | 7 of 7 |
| The Crown | crowned | 5 | 13 | 8 of 8, on the second try |

- **The Crown's first try stood still on day 5:** the player had waited in a fenced pen by the yard, (28, 36), and walked against its fence for the rest of his 40 minutes. A jump gets a person out on every side (12 directions tried). Not a fault of the line.
- **Missing:** 7 of the 41 endings were seen. In four lines (Crown, Guilds, Faith, Wild) the goal line does not name the next meeting; it says "Rest the night at the Sunken Flagon.", and only the map's mark knows (MQ).
- **Too fast:** a man's whole past is dug up, judged and forgiven between 15:00 and 16:00, and "On market day you stand by the fountain and say it" is told on the same afternoon. The other lines breathe.
- **A pack of nights:** a player of these lines sleeps or waits 14 to 25 times for 5 to 9 meetings. What fills those days is row 12's and 11's.

## Row 5: dungeons (country on, `REALM_REGION=1`, the DB lane's own player, set down 15 m from the mouth)
- **Insect hive, 1 run:** the mouth reads "a hold, one level down ... **well within your strength**". A new hero lasted 12 seconds: one room of six, killed by giant termites. Its words and its danger do not agree (DB).
- **Two names for one place, both kinds:** the banner says "The Crypt of the House of Quintus", "Thatcher Comb"; the next line and the defeat say "You go into the **Haunted Manor** near Draunbrook". A size asked as "den" is called "a hold" in one of them.
- **A defeat below costs:** thrown out at the mouth four hours later, "your purse is lighter".
- **Crypt, 3 runs, none to its end, and that is the test player's fault, not the game's:** `DelveBot._refresh` never returns at the lift cage (seen by printing each step; `pt_delve.gd`). So no kind has been played from door to door by QA. (DB: the same bot stands behind your measured runs.)

## Row 9: war
- **Ruling:** declared, second war refused, march, battle, terms with their price, peace. AUDIT_4's inn that sold hours in mid-battle is cured: "Not while the lines are fighting."
- **The clock on the march:** 61 minutes apart on next2; **cured on next3** (sky 09:00, Chronicle 09:01; the whole campaign 23 of 23 by U's own player).
- **"A Land at War" is at war**: "Variaven is in the field: 328 men" on arrival, Orin: "Let the Kingdom of Yruven come. We'll be ready.", Marta: "If a siege comes, you won't find salt for any price."
- **Enlisting, next3, U's own player, by keys and cards:** a recruiting serjeant by the yard names wage, bounty, drum, desertion and discharge in numbers before he signs; 20 coppers bounty; the drum calls him to a siege 1.6 km off; he fights in a sally, is paid, thought better of (0 to 81), made file-leader. F5 and F9 in service and on the road hold. 21 of 21.
- **A siege in the player's own town, next3, the same means, 16 of 16:** the beset crown loses its battle, a runner tells it to his face, their host rings the town next night, he leads a sally, the siege is raised within a day; afterwards the works lie in ruins, houses stand burnt, bread is dear for days.
- **To weigh (U):** ringed and raised within about a day. A siege is the largest thing in the realm; this one hardly lets hunger begin.
- **Before their town, next3, 20 of 20:** he is the commander, 133 men; storm, engines, gates, each with its price; he climbs in himself; the town is taken after three days and shows it: three houses burnt, bread dear, the works in ruins.
- Not played yet: a league, a plot.

## SP's rows
| Row | Answer | |
| --- | --- | --- |
| **A81** wounded, odd minute, quit, Continue | **yes** | 37 health at 15:24, back at 37 and 15:24; purse, pack, quest, place the same |
| **V06** six ways begun, first evening, saved and loaded | **no, five of six** | "A Merchant's Life" is not offered while the country is off (Z, on purpose). The others: yes, 0 errors |
| **V188** the 18 and 21 December journeys | **yes**, next3 | Both open by Continue; every page opens; an hour of town, talk, board, F5 and F9, 0 errors. (The two fixtures hold the same hour of the same town, so this is one journey twice; going down the barrow was played on next2) |
| **P23** a maker on each blade | **two of three**, next3 | Every thing he comes with, a bought cap and an outlaw's mace name theirs ("Made by Wilmot Reed of the watchtower camp, year 5"). What he bought was a cap, not a blade; the rack's blades name their makers before the sale. A blade of his own forging was **not played** |
| **V14** a watched history, entered as himself | **yes**, next3 | Advanced, History, twice "+10 years", "Begin Here", his own character: he arrives in year 25, the annals know a war of year 19, talk and F5 work. **Slip:** the annals' page is headed "Chronicle of Selomar", the town is called Belorgard everywhere else (Z). And the card still says "a stranger", the people still say the harvest is good |
| **A122** all seven of the barrow | **yes** | Five of seven fell in the first descent, then he fell too, was carried to the village (four to five hours, 50 health), went in again, and the last ones fell. Dodging and guarding, 1 run each, 1 defeat each. The fallen stay fallen |

| **V198** first hour, one new system and eight names in ten minutes | **no**, next3 the same | Minutes 30 to 39 bring **five** systems in six minutes, all on the way to the Flagon: a companion (Vespera), a stray dog, a second companion, a great line, the performer's barrel; and 14 new names. The other ten-minute stretches keep it (3 and 7 names; minutes 20 to 29 do not count, he opened six pages) |
| **V13** the Open World, three things found without a guide | **yes** | On foot in one afternoon: the toll bridge and its warden, the millpond reeds, Gallows Hill; and toll-takers at the crag. **But** he "set the guided road aside" and his map still carries all eight of its marks (Z) |
| **V15** take over anyone, a beggar and a lord | **no** | Eight people are offered: nobles, priests, scholars, and "N more live here" without a way to them. No beggar, no servant. The lord (Thora) works, but is greeted by the card as "a stranger with the road still on your boots" |

**Z's status says V198 is met on next3** (`test_z_first_hour` FH2, FH5). Both are honest: that player walks where the goal line sends him; mine presses E on what stands in his way between the market and the Flagon, as a first-timer does. Vespera, the hound, Ser Alden, Emeric and the barrel stand within 20 m of each other, on that way, from the first minute. Wanted: before the Flagon's welcome only one of them.

## Row 14: the second setting
"Prehistoric" on New Journey: "Bone, hide and fire at the dawn of the clans. **Nothing is bought: everything is bartered.**" He arrives in Belorgard with a steel arming sword made by Wilmot Reed; the market asks 48 coin for grain; the Flagon, Marta, the same road. 1 run. The button should not stand there until its world does (T).

## What a ruler hears
Begun by "Rule a Realm" he is now the Emperor himself, Cedric of Draordor: 4075 coin, "Councillor (+820)", his word at the war table. The smith Orin to him, to a guard and to a newcomer, word for word: "Hullo! You've the look of someone with stories. Sit, sit." (X; the cheapest thing that would lift row 1.) **On next3 the same,** word for word, to the Emperor and to the guard.

## Small things met on the way
- After every outlaw he kills: "Nobody else saw you, but **Ketil** knows your face." Ketil is the dead man. Reported in AUDIT_4, still there on next3 (X).
