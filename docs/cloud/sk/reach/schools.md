# Who teaches where: the schools of the country's places

For the lead's order of 25 December ("teachers and schools in the quarters of a town"). The table of what was and what is: `TEACHERS_TOWNS.md` on the hub. Belorgard's
own teachers stay as they were (`teachers.md`, `magic_tutors.md`).

Path from the title: Title -> New Journey -> Begin -> any hamlet, village, town or city of the country.

| Step | Where | Input |
| --- | --- | --- |
| find one | "Ask about the town" at any counter names who teaches what; in a hamlet the people say it in talk. No notice, no mark | E, the row |
| ask | the card of the house they keep ("Ask Wynn to teach you"), or their own talk in the street ("I hear you know something worth learning.") | E |
| be taken on, once | coin; some hours' work; herbs; or a proof done before their eyes (three heavy blows, three shots at full draw) | the card's one row; for a proof his own weapon keys, within 30 m of the house |
| a lesson | coin and one and a half to two hours; the card names the price, the hours and the level it brings him to | "A lesson: Blades" |
| the step | after two lessons in one skill, or at once where he knows as much as they do: "Show me." He does a drill by his own keys, and from the last repetition on the step is his for good | the drill's own keys |
| a school of magic | the temple (Sanctity), a city's mages (Cold, Earth), the back room (Rot): the practice and the price of `data/magic/walked.json` at this place's price | "Learn Sanctity" |
| no | wanted here, ill thought of, had his lesson of them today or two in all (Belorgard's count too), no coin, the house shut | their words on the card |

## Who, by size
`TownSchools.plan_all`, one plan for the whole country: small places first, and each takes what no other place teaches yet, so two villages are not the same school. One person keeps one school, no place
teaches a skill twice, whoever has taken him on teaches on whatever burns or opens elsewhere, and a town and a city always have their yard and their temple.

| Place | Teachers | To level | Price | Examples (New Journey, seed 1, Old Empire) |
| --- | --- | --- | --- | --- |
| hamlet | 1 | 45 | x0.7 | a runner in Corarmere (Frontier Colonies) |
| village | 2 | 60 | x0.9 | Draunbrook: temple, healer. Ithenholt: forge, stable |
| town | 7, and 1 by night | 90 | x1.1 | |
| city | 12, and 1 by night | 130 | x1.4 | Fenothas: temple, yard, hall, butts, reading room, tavern, counting room, sand floor, guild, forge, stable, healer; the back room |

**The back room** (gaming house, slum lodging or pawnbroker) teaches light fingers, the knife and Rot. By day its card says nothing of it, and by night neither while anybody is within 7 m. It asks for a theft in that
town that nobody can name him for, costs half as much again, and does not mind that the watch wants him.

## The twenty steps
One value on an effect key the skill trees already have, so the game reads it where it reads a perk (`SkillBook.fx`), inside the same bounds; the skill's card on the K page names it ("Shown to you").

| Skill | Step | Key and value | Drill |
| --- | --- | --- | --- |
| blade, brawling | The Long Breath; The Loose Shoulder | stamina_mult 0.9 | three heavy blows before them |
| heavy | The Second Weight | stagger_add_s +0.2 | the same |
| polearm | The Back Hand Slides | reach_add_m +0.1 | the same |
| short, roguery | The Half Turn; Nobody's Face | backstab_arc_deg +15; name_range_mult 0.85 | twenty metres crouched, within 8 m of somebody |
| bow | The Back Pulls | draw_mult 1.15 | three shots at full draw before them |
| riding | The Quiet Seat | drain_mult 0.88 | 150 m in the saddle |
| athletics | In by the Nose | wind_mult 1.15 | three hundred metres' run |
| elements, mysteries | The Open Palm; The Pause Between | will_cost_mult 0.9; regen_wait_mult 0.75 | three spells of the kind |
| smithing | Strawberry, Not Cherry | hands_add +5 | one piece or one shift at a forge |
| scouting | What Has Changed | find_m_add +6 | new ground walked |
| trade, charm, medicine | The Walk to the Door; The Second Half; The Grey Leaf Last | sell_mult 1.06; persuade_add +0.05; brew_potency_mult 1.15 | three bargains; two tries at charm; two gatherings or a brew |
| tactics, engineering, leadership, stewardship | One Pebble Back; Measure, Then Shout; Every Name; The Bucket and the Leak | hold_add +0.05; wage_mult 0.9; shock_mult 0.92; upkeep_mult 0.85 | three hours over it together (no key of his own) |

## Lessons that taught nothing
Eleven things the towns' houses sold as a lesson or a training left a label for some days that nothing read. They give practice now (`{"skill": [id, xp]}` in `towns/kinds/*.json`, at most 900; `town_lint` C04 watches it):
the academy's fencing, disputation, master's lesson, warding circle and seminar; the barracks' drill; the armourer's pell; the surgeon's lamp; the library's chronicles, stacks, locked shelf and fair copy; the guild's task; the apothecary's simples.

## Where it is
Rules `data/progression/schools.json`, words `data/themes/<theme>/progression/schools.json` (both themes); `game/progression/town_schools.gd` (pure: who, terms, what a pupil's book keeps), `SkillBook` (`steps`, `has_step`, `give_step`,
the signal `used`), `game/scenes/valley/sk/valley_schools.gd` (the card, the drill), `game/world/townlife/parts/town_school.gd` (the row on a house's card, "Ask about the town"), two lines in `SettlementTalk`, `SpellCraft.check` place
`master`, `TownMemory` kind `taught` with four lines in `voices.json`. Saved in the skill book: `schools`, `steps`, `drill` (absent until he is taught; an older book keeps its bytes).

## Proof
Linux, headless, `godot --headless --path game --script res://tests/sk/<name>.gd`:

| Test | What it plays |
| --- | --- |
| `test_sk_schools` | nine rows, the rules alone: forty worlds of each size, the twenty steps, prices and bounds, saves, both themes, the hollow lessons |
| `test_sk_schools_live -- part=yard` | New Journey seed 1 by its buttons: the yard's card by E; light blows and blows 60 m off do not count, three heavy ones do; a lesson; the next day the step, after which a blow costs his arm 0.82 where it cost 0.91; F5, F9; they know their pupil |
| `... part=hamlet` | Frontier Colonies seed 1: the hamlet's one person met in the street by E, paid, a lesson |
| `... part=night` | the back room by day, then by night; the temple: three hours' work, then Sanctity |
| `... part=drills` | the bow (a shot let go too soon does not count), twenty metres crouched beside somebody (upright does not count), a run, three spells by the cast key out of town: each time the step's number is his afterwards |
| `... part=saddle` | Bramble mounted by E and ridden with the keys held: after 150 m the quiet seat is his, and her body goes by 0.88 where it went by 1 |
| `probe_sk_schools -- seeds=1,2` | prints who teaches where, without building the valley |

Set, not played: the purse, the hours (the wait's own rule), running in a straight line, being set down at the town, practice before Sanctity; the theft nobody saw is told to the skill book as the theft itself tells it.
**Not proved:** the drills by forge, forage, bargain, charm and new ground (they count the same doings the skills learn by, whose own tests play them); a city's mages (no journey met had an academy in its city); a full game on the prehistoric theme; the look of anything (no graphics card here).

## Photo list (PC)
1. Fenothas, seed 1, the watch tower's card by day with "Ask Wynn of Torormere to teach you", then the teacher's card before and after he is taken on, 100 % and the largest text: with three skills, a step and "leave" it has five rows.
2. The same person in the street: their talk with the row.
3. Three heavy blows in front of the tower: do the three short lines read well over the fight's HUD?
4. K, Skills, Blades after the step: the line "Shown to you: The Long Breath".

## The master on the road (30 December; the lead's order of 25 December: nobody is shut out of Frost and Earth)
Where no place of the near country has the mages' house, one master travels: a week at the inn (or tavern) of each place in turn, one name and one
id (`road:mages`) wherever that is, so a pupil stays a pupil. He is a row on that house's card like any teacher (60 coppers once, then by the lesson:
the elements to 100, Frost, Earth, the step of the elements). "Ask about the town" says in which house he is, or in which town this week.
Rules: `schools.json` `road`; `TownSchools._on_the_road`; `test_sk_schools` SC10. A country none of whose places has an inn has no such master.
