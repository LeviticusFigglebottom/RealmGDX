# QA audit 13 (29 December 2026, evening): the repair join by keys

Tree: `claude/cloud-z-r29`, played as it moved: c6b837517e, b915e3b694, 8470b9c420, 5acdee5ea0; the batch sha 6cde800646 is being played now. Linux, no window, seed 1 unless said, two or three games at once: load times are this machine's. Drivers: `claude/cloud-qa-r29`, `game/tests/qa/pt13/` and `pt14/`. HARNESS marks what my driver did and a player cannot. **0 script errors of the game in every run so far.**

**Where it stands (23:15 UTC): what the ten commits broke is mended, all five, and the owner's worst is mended too: a killing in the inn counts. On the batch sha 6cde800646 the whole evening, the morning and the barrow are walked on seeds 1 and 2, and three midnights: nothing new is broken. The seven rows below are out to their lanes for the second round; my word for the owner comes on that sha.**

## 1. What the join mends
| AUDIT_12 | Now | On |
| --- | --- | --- |
| Dead controls after something done on a page | cured: pack, market, bench, saddle; after each he walks and strikes | 93838781f6, 5acdee5ea0 |
| F9 or a long sleep in the quest round | cured (RD3, RD4) | 8470b9c420 |
| The lock goes to a townsman | cured, on a fall and on a flick (L2, L3). The button itself still takes one when no foe is about: WEAPONS' rule | 8470b9c420 |
| A debt that vanishes | cured (RD1) | c6b837517e |
| The leap stutters | cured (J1) | c6b837517e |
| Keys 5 to 7 in the inn | cured | c6b837517e |
| A killing in the inn does not count | **counts:** Kill, 6 or 7 witnesses, the watchman bursts in, "murder and assault" outside, 211 to 222 coppers against a purse of 150 | 8470b9c420, 5acdee5ea0 |
| A brawl fills his purse | cured: 150 before, 150 after | 8470b9c420 |

## 2. What is left, the worst first
| | What he meets | Shown by | Whose |
| --- | --- | --- | --- |
| **1** | **After the killing it hangs on where he stands.** On 8470b9c420 and 5acdee5ea0: "Rusk bursts through the Flagon door with steel drawn!", and then Rusk stands 3.7 m from the killer for 45 s, and Mags, Brannoc and Marta with him: all "fight", all with him as their foe, not one step and not one blow; the others sit down after 25 s beside the dead man ("That's a new knot. Who taught you that one?"), and he walks out by the door. On 6cde800646, third evening, Rusk came to him within 15 s and struck him down; the others stood as before. **Then:** "You are down. (law: captured)" and in the same breath "A fight won. The champion yields to you." After 20 s he stands in the same hall, health 100, free, and walks out | `py_evening.gd mode=kill hale=1`, three evenings. By reading: `InnNpc._fight` walks straight at its foe and never round a table; `inn.bubble.you_are_down` prints "({victor_kind}: {outcome})" | PEOPLE, WEAPONS |
| **2** | **The salt-road escort leads nowhere.** The bounty post takes his word ("Accepted. It is in your journal"), 18 coppers promised; in the hall it stands there ("3 days left, accepted 1 Haytide, Year 0", on the 17th of Ciderfall, Year 100); the next morning it is gone from the journal without a word, and nothing in the code but the post itself knows the job (`belongard_road_salt_escort`) | `pz_night.gd` on two seeds | X, W |
| ~~3~~ | **Withdrawn, my fault.** I had written that the hall's pages answer to the mouse alone. That was the old panel, which only a run without a window shows. On the card a player gets (`ModalCard.force`) I have now walked it on 6cde800646: all 16 rows of the five pages by Down and Enter, each does what it says | `pz_night.gd only=_`; INTERFACE's letter in INBOX_QA | none |
| **4** | **Words of the workshop in the hall:** "(Flagon & Wayfarer Slot 0)" in the chorus; "Pinned rumour note #1"; "Collected Innkeeper's Warmth Provision: +10 coppers road stipend & freshly stoked hearth warmth"; "Inspected 3 Belorgard Valley notices: Road-Salt Escort (18s), ..." | the same; `en_ui.json`, `inn.hearth_activities.*` | N, interface |
| **5** | **A man on the floor is hard to finish by a table:** of 19 cuts meant for Harl where he lay, in three evenings, 4 landed, and he died in one of the three; one cut passed 10 cm from his middle and did nothing. Pip, on the open floor, was dead within the two swings after his fall. **Cause seen on e826615330:** at each of five more cuts the table (`RegionCollision/Chunk_5_1`) stands between his shoulder and Harl's trunk, 1.0 to 1.2 m off; one of the five landed (`_try_hit` asks `world_blocks` from the shoulder to the hit) | the same as 1 | WEAPONS |
| **6** | **Who has called his name takes the key from whatever he looks at:** he stands 1.2 m from his horse and looks at her, and E means "Speak with Delia" | `pz_things.gd part=stable`, 1 side of 8 | N, interface |
| **7** | After two javelins his hand is empty until he presses Q, though he owns a sword | `pz_shots.gd` | WEAPONS |
| **8** | **A neighbour who stands in a quarrel of the street cannot be struck.** Orin, Marta and Lyra argue by the market at ten; he goes for Orin with his sword, from 3.2 m down to 1.5: 36 blows in two runs, all swung, and Orin does not start, says nothing, is not hurt, no one cries out, no crime. Ser Aldric beside them answers as he should | `pz_street.gd part=strike` (6cde800646; e826615330 with the killing). By reading: `TownFighters._before` leaves out whoever another matter holds (`external_hold {"matters": true}`) | PEOPLE |
| **9** | **Rowan by the wayside shrine cannot be spoken to:** he looks straight at Rowan from 2.2 m, and E means "Kneel at the wayside shrine", 11 times of 11. Between two people the words follow his eyes, 11 of 11 | `pz_street.gd part=look`; belongs to row 6, for E by the lens | INTERFACE |
| **10** | **A sergeant of the watch, cut down in the street.** Once: Garren Pike lies on the ground at no health, and the arrest page opens in his name: "Come quietly. Or don't. I've not hit anyone all week, traveller. This is about assault." 22 coppers, paid to the man on the floor. Another time, with nobody else about: "Nobody else saw you, but Garren knows your face. Word will reach the watch through the town's talk"; he comes to after 45 s and walks on with his day, and nothing is owed. He is the watch | `pz_street.gd part=strike skip=2`, two runs on e826615330 (Z's d312fbf031 with the killing) | PEOPLE |
| **11** | **A New Journey takes half a minute longer than on his old build:** 79 and 83 s against 48 and 52 on 86ae59887d, alone on this machine, two runs each in turn; F5 (2 s) and F9 (21 to 37 s) are the same on both. **Cause proved:** the shipped caches are stale. Baked anew in my tree (`shipped_cache_check.sh --write`, 1.5 min, not pushed): 56 and 49 s. So the final sha must not go to him without its bake | `pz_load.gd` | Z, lead |

## 3. What is right
- **On the batch sha 6cde800646:** the whole evening and the morning after on seeds 1 and 2 (on seed 2 the barrow beat him, and he came to at its mouth in the afternoon with half his health, as he should); three midnights, saved at 23:55 and loaded 0, 2 and 5 s after twelve: not one quest differs, nor 20 s later; RD1 to RD4 green; the horse from 8 of 8 sides on seed 2.
- **The dice:** sat down, stake, throw, double, stand: 150 to 130 to 170 coppers, "Your 9 beats the house's 7 (3 and 4)".
- **A stall by day:** grain bought for 8 and sold for 6; the card says who sees him and what a theft would mean.
- **Ser Aldric struck in the street:** he turns the blow aside, then "Twice, now. Put it up, or I call the watch", then calls it; the captain comes on foot within a minute, assault, 120 coppers; paid on the page, the page goes, he walks.
- **One whole evening and the morning after** on 5acdee5ea0, seed 1: street, hall, kettle, notices, peddler, songs, guest-book, F5 and F9 in the hall, Marta, the room for 7 coppers, up at 07:00, F5 and F9, the horse, 130 m to the barrow in the saddle, down, F5 and F9 below, a fight won with 88 of 100 health: he walks after every single thing, and every load puts him back where he was. (The dice were not played: my walker's fault, the table can be reached.)
- **Long talks:** 9 of 9, 14 to 18 s each, in the street of seeds 1 and 2 and in the hall: no step in the talk, two Esc, then he walks.
- **An old journey of 86ae59887d** opened on 5acdee5ea0, played ten minutes (five quick loads, up and down the horse, all pages), saved, title, Continue: only the clock and where people stand differ.
- **The horse:** 7 of 8 sides at the stable; over the town's bridge and the country bridge (-337, 539) and past the river, eight rides without a stop.
- **The bow:** tapped 6, half or full drawn 30. **Casting:** each spell by its key, by G and by the button; refused in words without a staff or when the Will is spent, and it comes back.
- **A death from near:** down in 0.6 s, arms and head on the ground (by the joints; no picture).

## 4. Not proved
The Flagon's door while the loading card is up: without a window the card is gone before the first press; pressed at once after it the door takes him in. Stairs of a stilt house: no fenfolk in seeds 1 to 3 of the Old Empire, nor in seed 1 of Dark Age, Shattered Provinces and Frontier Colonies. A hit by an arrow in a dungeon. Any picture, Windows.
