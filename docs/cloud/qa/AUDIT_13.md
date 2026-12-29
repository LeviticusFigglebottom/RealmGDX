# QA audit 13 (29 December 2026, evening): the repair join by keys

Tree: `claude/cloud-z-r29`, played as it moved: c6b837517e, b915e3b694, 8470b9c420, 5acdee5ea0; the batch sha 6cde800646 is being played now. Linux, no window, seed 1 unless said, two or three games at once: load times are this machine's. Drivers: `claude/cloud-qa-r29`, `game/tests/qa/pt13/` and `pt14/`. HARNESS marks what my driver did and a player cannot. **0 script errors of the game in every run so far.**

**Where it stands (22:45 UTC): what the ten commits broke is mended, all five, and the owner's worst is mended too: a killing in the inn counts. My word for the owner comes when the batch sha has been played.**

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
| **1** | **After the killing nobody touches him.** Pip lies dead. "Rusk bursts through the Flagon door with steel drawn!", and then Rusk stands 3.7 m from the killer for 45 s, and Mags, Brannoc and Marta with him: all "fight", all with him as their foe, not one step and not one blow. The other three sit down after 25 s beside the dead man: "That's a new knot. Who taught you that one?" He walks out by the door | `py_evening.gd mode=kill hale=1 who=Pip`, twice (Harl the other time). By reading: `InnNpc._fight` walks straight at its foe and never round a table. Being proved | PEOPLE, WEAPONS |
| **2** | **The salt-road escort leads nowhere.** The bounty post takes his word ("Accepted. It is in your journal"), 18 coppers promised; the next morning his journal does not have it, and nothing in the code but the post itself knows the job (`belongard_road_salt_escort`) | `pz_night.gd`; being read once more in the hall | X, W |
| **3** | **The five pages of the hall (kettle, notices, peddler, songs, guest-book) answer to the mouse alone.** The rows say "1.", "2.", "3.": the numbers do nothing, the arrows find nothing, for nothing has the focus. On a pad they cannot be used. The talk beside them takes numbers. Old: the same file as on 86ae59887d | `pz_night.gd` | interface |
| **4** | **Words of the workshop in the hall:** "(Flagon & Wayfarer Slot 0)" in the chorus; "Pinned rumour note #1"; "Collected Innkeeper's Warmth Provision: +10 coppers road stipend & freshly stoked hearth warmth"; "Inspected 3 Belorgard Valley notices: Road-Salt Escort (18s), ..." | the same; `en_ui.json`, `inn.hearth_activities.*` | N, interface |
| **5** | **A man on the floor is hard to finish by a table:** of 19 cuts meant for Harl where he lay, in three evenings, 4 landed, and he died in one of the three; one cut passed 10 cm from his middle and did nothing. Pip, on the open floor, was dead within the two swings after his fall | the same as 1 | WEAPONS |
| **6** | **Who has called his name takes the key from whatever he looks at:** he stands 1.2 m from his horse and looks at her, and E means "Speak with Delia" | `pz_things.gd part=stable`, 1 side of 8 | N, interface |
| **7** | After two javelins his hand is empty until he presses Q, though he owns a sword | `pz_shots.gd` | WEAPONS |

## 3. What is right
- **One whole evening and the morning after** on 5acdee5ea0, seed 1: street, hall, kettle, notices, peddler, songs, guest-book, F5 and F9 in the hall, Marta, the room for 7 coppers, up at 07:00, F5 and F9, the horse, 130 m to the barrow in the saddle, down, F5 and F9 below, a fight won with 88 of 100 health: he walks after every single thing, and every load puts him back where he was. (The dice were not played: my walker's fault, the table can be reached.)
- **Long talks:** 9 of 9, 14 to 18 s each, in the street of seeds 1 and 2 and in the hall: no step in the talk, two Esc, then he walks.
- **An old journey of 86ae59887d** opened on 5acdee5ea0, played ten minutes (five quick loads, up and down the horse, all pages), saved, title, Continue: only the clock and where people stand differ.
- **The horse:** 7 of 8 sides at the stable; over the town's bridge and the country bridge (-337, 539) and past the river, eight rides without a stop.
- **The bow:** tapped 6, half or full drawn 30. **Casting:** each spell by its key, by G and by the button; refused in words without a staff or when the Will is spent, and it comes back.
- **A death from near:** down in 0.6 s, arms and head on the ground (by the joints; no picture).

## 4. Not proved
The Flagon's door while the loading card is up: without a window the card is gone before the first press; pressed at once after it the door takes him in. Stairs of a stilt house: no fenfolk in seeds 1 to 4 of the Old Empire. A hit by an arrow in a dungeon. Any picture, Windows.
