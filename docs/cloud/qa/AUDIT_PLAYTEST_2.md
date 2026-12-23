# QA audit: the next playtest, `claude/trial-s4b` (2026-12-22)

**What was played.** `claude/trial-s4b` 12539b2ee (18:10 UTC). The two Esc faults were run again on b0ed02156, the newest
commit at the time of writing, and so were the yard, the saves in the barrow and the Vault, with the same result. The country is off, as intended, and its absence is not graded.

**How.** Title -> New Journey -> Begin Journey by button clicks, seed 11; then keys and mouse buttons through
`Input.parse_input_event`, W held with the camera turned. Headless Linux, llvmpipe, **NOT GPU-verified: nothing here judges the
look, the frame rate or the mouse pointer.** Drivers and repros: `claude/cloud-qa-pt2`, `game/tests/qa/pt2/`. Where the harness
had to help (it stepped a stuck body, or set him on a river bank) the row says so.

**0 SCRIPT ERROR from the game, no crash, no lost save** in more than 20 runs.

## Verdict

**Fit to hand out after five small repairs.** The first evening leads somewhere, a careful fight against Ser Aldric is good, the
river lets you out, and saves come back from awkward places. What would make somebody stop playing:
Esc that does not leave a conversation once they have loaded a save, a teacher who goes on beating a man who has lost, and two
dungeons that give nothing at their end.

## Fix before it goes out, in this order

| # | What the player meets | Steps | Evidence and cause |
| --- | --- | --- | --- |
| 1 | **After F9, Esc no longer leaves a conversation.** Each Esc opens or shuts the pause menu over the talk. Only a click on "Farewell" ends it | F5, F9, "Talk to Watchman Jory Wick", Esc | 2 of 2 on 12539b2ee, again on b0ed02156. The control without a load shuts on the second Esc. After Continue from the title it is right. Cards, screens and the map are right. Repro: `pt_probe.gd -- what=talkload`. Cause: `_spawn_local_player` moves the pause menu to the end of the tree on every load (`living_valley.gd`, `move_child(pause_menu, -1)`), so it hears Esc before the talk; its guard knows the interaction card, not the talk |
| 2 | **In the Sunken Vault, Esc never shuts the altar's panel**, whose own button reads "CLOSE [ESC]" | F7, Depart for Vault, E at the altar, Esc | 3 of 3, both commits. The same pattern: `dungeon.gd` `_mount_hero`, `move_child(vault_pause, -1)`. The trap, Warden and alcove panels were left open by Esc too. Repro: `pt_vault_esc.gd` |
| 3 | **Ser Aldric beats a man who has already lost.** The bout does not end when the hero goes down: he stands up at 40 health and is often struck down again where he stands | Spar, lose, stand still | 5 lost bouts, then 60 s of standing still: in 3 of them he was at 0 again at the end (both commits); in 2 he was left alone at 40. `spar_active` is cleared only when Aldric yields (`valley_combat_encounters.gd`) |
| 4 | **E with nothing on the screen spends the night.** 4.4 m before the Flagon's door the HUD is empty; E sleeps to 07:00 and takes 12 copper, without a question | Walk up to the door, stop 4 m short, E | Every time, in 6 runs on both commits. The key works within 8 m of the door (`action_context_interact`), the words show only much nearer. On the first evening it skips Marta and the inn, and **the card then stays on "A Cup at the Sunken Flagon"**: grain bought, board read and a bout won the next morning did not move it (b0ed02156) |
| 5 | **"You let the iron falchion fall. Press E to take it up."** That is said when an *outlaw* drops *his* weapon | Kill anybody at the crag | All three outlaws, two runs. `_on_loot_dropped` |

## What is broken, after those

| Finding | Steps and evidence |
| --- | --- |
| **The Vault's treasure does not exist.** The panel records 10,650 pence of relics (a chalice, a signet, a codex, a coffer). Home again: purse 150 -> 150, pack 12 kinds -> 12 | `pt_vault.gd`; no code hands the relics over. The panels also show a purse of 250p (it was 150) and "HP 100/100" while the hero lay at 0 |
| **The Vault takes no time.** The signpost says 5 leagues and 4 hours; there, all of it, and back, and the clock reads 18:00 as it did | same run |
| **A load heals.** Health is not saved: F5 at 23 health in the barrow, F9, 100. Saved lying beaten at 0: up at 40 | `pt_saves.gd -- part=b` |
| **A load turns the clock back to the last whole hour.** F5 at 18:41, F9: 18:03. Continue does the same | `pt_probe.gd -- what=clock` |
| **"Return to Title" asks nothing.** What was done since the last save is gone; only a tooltip says "Your last save is kept" | saved 18:12, left 18:38, Continue put him back at the save |
| **Nobody drowns.** 25 s on the bed of the millpond, breath at 0 from the seventh second, health 100. The inventory warns "you will sink in deep water" | `pt_water.gd`; `SwimController.drowned` reaches only the sound |
| **One bank that does not let you out:** the millpond's north-east side at (-66, 32), a wall 1.75 m high at the water's edge. W for 20 s, W and Space for 15 s. Swimming back works | `pt_water.gd`, place 7 |
| **F5 and F9 do nothing, silently, while a talk or a page is open** | no notice; a player may believe he has saved |

## What is dull

- **The barrow ends in an empty room.** From the stair to the last room in 128 and 132 s; seven and six of the seven foes killed. The hero room has no chest,
  prompt, word or story. E takes you out from 34 m off with nothing on the HUD.
- **Going down costs nothing.** 2.5 s, then up at 40 health on the same spot among the same foes: 6 and 5 downs in two barrow
  runs, and at the crag beaten again 10 s later. No loss, no way out offered, no word but "You get back on your feet."
  A beginner sees a loop; an expert cannot lose.
- **The five locks solve themselves.** Each has a button that does it: ALIGN SEAL, BALANCE SLUICE, MELT SEAL; the portcullis is
  PLATE A and then CO-OP PLATE B, alone. Only the bells ask for thought. All five took 2 s of clicking.
- **The Warden is a menu.** HEAVY OVERHEAD and TIMED PARRY, four clicks, victory, 17 health lost.
- **The barrow's mouth is 7 m from where the first journey starts**, with its prompt. Two spiders drop within the first
  room: 100 health to about 17, minute ten of the game.

## The first hour (one player who follows the card)

| Clock | What happened |
| --- | --- |
| 18:00 | The card "The Road In". No notice for 20 minutes: quiet, not empty |
| 18:22 | At the door. Words on the way up: nothing at 7, 5 and 3 m, "Rest at the Tavern" at 2.1 m, "Enter the Sunken Flagon" at 1.3 m |
| 18:23 | In. Marta greets him; in 45 s, 8 lines from 7 people, two of them only "*Fidgets*" |
| 18:30 | "Heard any rumours?" asked five times: one rumour, then four brush-offs, the last two the same |
| 19:38 | Out. The card: "Marta has a room under the eaves", but **her talk has no word about a room**; he sleeps by pressing E outside |
| 07:02 | "Bread, Nails and Notices": the board and the stalls. In one run no keeper stood at a stall at 07:07; in another he bought grain at 07:57 |
| 07:19 | Ser Aldric: three bouts, three wins with the shield |
| 09:00 | The crag: three outlaws dead in 38 s, 54 health left. An outlaw's friends cry "Guards! GUARDS!" and "Murderer! Seize them!" |

Notices: 9 in 16 hours, none repeated. That is the right amount.

## The fights

| Foe | Way of fighting | Result |
| --- | --- | --- |
| Ser Aldric | mash | lost 2 of 2 from full health, 14 s, three blows each |
| Ser Aldric | guard, strike after his blow | from full health won 3 of 3, every blow blocked (8, 9 and 8; the first version said up to 10, one too many in the second and third bout: the driver booked the last blow of the bout before, found by the weapons lane). **The blocked blows still took 79 to 84 health.** From 40 health, lost |
| Ser Aldric | parry as the blow comes | 15 parried, 0 health lost; one bout ran out of time at 75 s, one won |
| Ser Aldric | dodge sideways | won 1 of 3 (59 s; lost in 20 s and 31 s) |
| The crag's three | guard | won, 100 -> 54 in 38 s. A clumsier guard (dropped too soon, an early fault of the driver) won too, 100 -> 15 and 16 |
| The crag's three | standing still | down in 16 s |
| Three wolves | mash | won in 38 s, 100 -> 71 |
| The barrow (6 fights a run) | guard | 5 and 6 downs. The two spiders alone took him from 64 to 17 |
| The Vault's three skeletons | guard | lost once in 10 s, won once in 12 s with 24 health left |

The lesson works: a masher loses to the teacher, a patient man wins. But a perfect guard that costs four fifths of your health
teaches a beginner that guarding is wrong. Wolves are easier than the yard.

"Victim Belongings", "Shiny Hoard" and "Stolen Tools" stand in the loot notices as item names.

## Saves

| Saved | Came back |
| --- | --- |
| standing; just after V; swimming in the millpond; in the barrow; in a fight in the barrow; lying beaten | place within 0.5 m, purse, pack, quests: yes. Can walk: yes |
| first person | comes back in third person |
| in the saddle (b0ed02156) | in the saddle, same place: yes |
| in mid-spar (b0ed02156) | the bout is over, he stands idle and can be asked again: fine |
| from inside the barrow by the title and Continue | in the barrow, at the save: yes |

## Not proved

- Riding into the river: the driver rides straight at things, and Bramble stops dead at a trunk or a fence where a walker slides
  along it. Turned another way she goes on (30 m in 6 s). A person steers; whether it feels sticky is for a hand on the mouse.
- Thrown weapons (new in b0ed02156): not played. A blow from the saddle answers "You cannot fight from the saddle. Dismount first."
- Load times (26 to 36 s) and the 2.4 to 4.9 s frame at F5 are of a headless software machine with other runs beside it.

*Corrected 19:59 UTC: the first version said Bramble stuck 0.9 m above the ground at (3, 26). That was the rider's height in the
saddle, and a control ride without a load stops at the same kind of thing. It is not a fault of loading.*

## The PC must look at

1. The Flagon's forecourt at 18:10: what tells a newcomer where the door is, from 9 m to 1 m.
2. The vault's altar panel with a mouse: is the pointer shown, and can its Close be clicked?
3. The millpond's bank at (-66, 32).
4. The barrow's last room at (8179, 7): does anything there look like an end?
5. F5 in the real build: is there a stutter?

## Second round, on b0ed02156 (21:28 UTC, the lead's list of 15:05 ET)

| Asked | Answer |
| --- | --- |
| Tests for the five | `claude/cloud-qa-pt2`, `test_playtest2_valley.gd` and `test_playtest2_vault.gd`: the five red, the controls green; 7/7 and 3/3 with trial repairs in QA's tree (reverted). Offered in INBOX_MQ |
| Fights from the saddle | **Cannot be reached in this build.** Left mouse answers "You cannot fight from the saddle. Dismount first." `RigActor.saddle` is set by nobody: its comment names a `ValleySaddle`, which is not in the tree. `test_saddle_fight` builds its own stage, so it does not show this |
| Thrown weapons | Work. A knife, an axe and a javelin (put in his hand by the harness), the button held 0.9 s: each lay about 6 m on, "Take up iron javelin", E, back in the pack. No notice says that a weapon in the hand can be thrown |
| A save in mid-spar, in the saddle | Both right (see Saves) |
| Bramble at (3, 26) | Not a fault of its own: see the correction above |
| The first day to its end | see below |

**WITHDRAWN (22:38 UTC): "a spell cast from nearer than 2.3 m counts for nothing".** That was wrong, and so was the cause given (the touch).
Measured again on d001a62ba: along the row of straw men 22 of 24 casts counted, at every distance from 2 to 5 m, touches too, and 10 of 10 from 1.5 m.
What is left is small: from two spots, (34.5, 14.7) and (34, 10.3), casts with the crosshair on a straw man did nothing (0 of 7 and 0 of 3, after one
hit from the second). The cause is not known. A player who steps aside passes the lesson.
G with a sword in hand is only a shrug; the card does not say to take up the staff (Q).

### The first day to its end

Eight steps, done as the card says, on b0ed02156. The first seven in one sitting (about 8 real minutes for a player who knows where
to go); the last one with the steps before it given by the harness, because the horse did not come up to him in time in the long run.

| Clock | Step | |
| --- | --- | --- |
| 18:00 - 18:17 | The Road In; A Cup at the Sunken Flagon | Going in is enough: Marta need not be spoken to |
| 07:00 | A Night Under the Flagon's Roof | E outside the door |
| 08:39 - 08:46 | Bread, Nails and Notices | Grain 3 copper, the board. 95 minutes of waiting for a keeper at the stall |
| 08:46 - 09:58 | Ser Aldric's Yard | Guard, parry, light, heavy, bow, spell. Clear words at each. The spell: see the withdrawal above |
| 11:12 | Smoke over the Watchtower Crag | Three outlaws in 48 s, 100 -> 32 health |
| 11:43 | A Horse Called Bramble | "Ask Maud how a stranger might earn her": she is his |
| - | The Barrow Mouth | Ridden up to it: "The Road In is behind you. The valley is yours now, with all its roads and all its troubles." |

**The road ends at a door that is not one.** The card promises a stone archway, cold air, "whatever waits below". At the mouth (-14, 136),
on foot, from eight places within 2.5 m: no words, and E does nothing. The barrow one can go down into is another one, in the village
at (13, 17), 7 m from where the journey began. The card and the open quests are empty after that. The first day's best moment should
be here: let this mouth lead down (to the Hollowbone Barrow, if need be), or let the last step send him to the one that does.
**What it is like:** the yard is the best part, each lesson has its own line and its own answer. After the crag nothing asks for him again.

The PC should look at the mouth at (-14, 136): what does a player see there, and does it look as if one could go in?

## Third round: the repairs, on d001a62ba (22:38 UTC; not yet named the final candidate)

| Row | Now | Evidence |
| --- | --- | --- |
| 1 Esc after F9 | **Repaired** | PT1, by keys |
| 2 Esc at the altar | **Repaired** | PV1 to PV3 |
| 3 Ser Aldric stops | **Repaired.** "Enough. Up with you, and get your breath." Up with 100 health, let be for 20 s | PT3 |
| 4 E under an empty HUD | **Repaired.** It does nothing; at the door a card asks, with the price and the hour | PT4; the day's run |
| 5 The falchion's words | **Repaired.** "An iron falchion lies on the ground." | PT5 |
| The Vault's treasure and time | **Repaired.** Pack 12 kinds -> 16; 18:01 -> 02:31 | `pt_vault.gd` |
| The clock across F9 | **Repaired.** 18:41 stays 18:41 | `pt_probe.gd -- what=health` |
| Health across a load | **Open.** F5 at 23, F9: 100 | the same run |
| The road's end | **Open.** Nothing to do at the mouth (-14, 136): no words from eight places | `pt_day.gd -- part=mouth` |

Tests: 10 of 10 (valley 7, vault 3). 0 SCRIPT ERROR in eight runs. **The whole guided road was played in one sitting**, ridden to its end: 18:01 to 13:42 the next day,
under ten minutes of real play. The crag: 100 -> 68 health with the shield, against 32 before.
Not seen again: Return to Title, the barrow's end, the millpond's bank, Continue's hour with the sky.

## Fifth round: the ways to begin, on 180aea6b8 (2026-12-23, 04:15 UTC, the third QA session)

Each of the five ways beside "A Guided Beginning" picked by its card, seed 1, played from 18:00 to the next morning by keys (the night by the harness), 1 run each;
then the board's errand, the hamlet and the war table. 0 SCRIPT ERROR in all of them. `pt_starts.gd`, `pt_villages.gd` on `claude/cloud-qa-pt4` 6016d1105. Headless: nothing about looks.

**Verdict: they start, they save, they do not crash, and after the first page they are one start.** The purse and the clothes differ; the town does not know it.

| Way | What is his own | What speaks against it |
| --- | --- | --- |
| Rule a Realm | Thora, noble, 57; 2275 coin, a warhammer, a signet ring; the journal says her word carries at the War Council Table | Lyra: "Who's this, then? Not from round here, by the look." Ser Aldric: "**Commoner**, you look capable." The character page: "the Empire of Zanilstead: **Outsider**" |
| A Merchant's Life | Petra, merchant, 60; 1875 coin, a balance and a ledger | **No goods and no stall.** "Your trade is your own: the market (;) buys and sells". The same two greetings |
| Serve a Household | A halberd, a watch whistle, 400 coin; the guided road in words of its own ("Your day's work is done") | The watch's warden Lyra greets a man with a watch whistle: "Who's this, then?" Nobody gives him an order |
| A Land at War | Shattered Provinces, year 80; his journal: "no two flew the same banner" | **No war is met:** "no town lies under siege", iron 15, tools 30, everything cheap; four notices about lost wagons and debts |
| The Open World | 225 coin, the free road | As it promises |

**On arrival nothing says who he is.** For the noble and the merchant it stands only on the journal page (J).

### Broken or wrong, in order of weight
1. **The first errand on the board cannot be done.** In seed 1 the only notice on the first evening is "Bread for Fenarfell", and Ser Aldric hands it out too. Fenarfell lies in the country
   that is closed: none of the waystones offers a way, the waypost (F7) has three other places. Three measures bought (150 -> 6 coppers) and given at the tithe granary: "Generous soul, that one", and the errand stands as it did.
   Not tried: the carters on the road. Wanted while the country is closed: no notice whose place cannot be reached, or grain given at home counts for it.
2. **A bribe the sergeant seems to take costs a fine next day.** "(Bribe)": "I didn't see anything. I don't see much of anything, these days." Next morning: "Sergeant Garren Pike of the watch is asking after you", "Pay the fine of 16 coppers". The card does not say what for.
   In 3 of 3 runs where he was bribed; not in the one where he was not.
3. **Marta sells a bed at 08:39 in the morning, to wake at 16:39.** Who says yes loses the day. (Z has repaired it on the one tree: `test_martas_room`.)
4. **New Journey's "Choose Where You Begin" has one place, Belorgard.** HOW_TO_PLAY.txt says "Step 2: choose your settlement" and twice "the village you chose".
5. **The road to Halungard takes no time.** The waypost says "3 Leagues, 2 hrs by valley road"; there and back, and the clock goes from 18:01 to 18:04. (The Vault takes its hours.) Loading it took over 90 s here.
6. **Words:** "The gods' sense of humour. **Fidgets** (43 coppers now ...": a stage direction read as speech, in most talks. "**Delia** of Galagard, collector ... walks in ... **He** will stand by the notice board".

**Right:** the war table refuses a newcomer's decree ("The court does not heed you: you hold no office"); out to Halungard and back, purse, place and quests as they were.
