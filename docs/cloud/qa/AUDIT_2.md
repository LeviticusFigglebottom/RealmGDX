# QA audit 2 (2026-12-22): the six players again, on the repaired tree

The trees audited:
- **Tree B, `cloud-z-all` 8ad22a4b (13:27 UTC):** every AUDIT_1 repair merged. This is the tree that is graded.
- **Tree A, `c43a2c12` (12:12 UTC):** without N fix-time, X fix-crime, defeat, companions and factions. It is kept for comparison where a run started there.
- `1c1b1a15` (14:11) changes only tests.

All runs were headless on Linux, Godot 4.8-beta5, on llvmpipe, and **NOT GPU-verified**: nothing here judges the look.

Evidence:
- `qa/play/PLAY_1.md` "Round 3": first-timer, explorer and fighter; `claude/cloud-qa-play1` 4759275e.
- `qa/play/PLAY_2.md` "Round 3": trader, lord and chaos-maker; `claude/cloud-qa-play2` d2d46393.
- QA's own crime-at-night runs: `claude/cloud-qa-preview`, `qa_play_chaos_night.gd`.

Every player started from Title -> New Journey by button clicks. They used keys through `Input.parse_input_event` and clicked card buttons.

Walking was done by keys first: W held, with the camera turned toward the goal. The driver's stepping took over only where the body stood still for 3-4 s. That happened in 69 of 171 walks in PLAY_2, because the walker has no pathing (a limit of the driver). The play1 drivers used 0 teleports and 0 code calls.

0 SCRIPT ERROR in every game run, no crash, no stuck modal. Hours reached: first-timer 31.7, explorer 37, fighter 37, trader 68, lord 54, chaos-maker 237 (tree A) and 38 (tree B).

## Verdict

**The repairs are real: the town now holds together for an evening, a night and a working day.**
- E does what the words say (1332 grid spots, 0 disagreements).
- A ruler can save after a decree.
- The forge takes six hours, once a day.
- The inn asks before you sleep, and there is a wait key.
- Each defeat is a single defeat, and its words match the clock.
- Crime has one record, resisting costs, and a paid fine clears it.
- The merchant has goods, and the stalls keep daylight hours.
- Every place on the map answers E.

The long "freezes" of round 1 were mostly QA's own driver clock (see the correction in AUDIT_1 and PLAY_1).

What is still wrong is no longer "broken at the first press". It is **the second layer**:
- A declared war never becomes a battle.
- The other towns are Belorgard renamed, and a luxury run between them earns 4-7x honest work.
- Burning the granary unseen costs nothing until the night report, ten hours later, and then 20 coppers.
- The first evening starts at 18:00, when the stalls, the court and the fence are shut, and its first goal goes stale.

It is now a small game that works, with a big promise (the country, war) still behind it.

| Area | AUDIT_1 | AUDIT_2 | One line, now |
| --- | --- | --- | --- |
| Reach (VISION pillars from New Journey) | D | **C** | The town's loops are reachable and honest. The generated country is still switched off, and its towns are Belorgard renamed. War, siege and plots were not reached by anyone |
| First hour (first-timer) | D | **C+** | A goal line is on screen in every frame. At most 2 notices per ten minutes. One free follower (the dog); Vespera tests you and Alden asks for a deed. But the first goal is stale for 8 h, there are 3 new systems in minutes 30-39, and the lord's decrees page puts 40 new words in ten minutes |
| Core loop: town life, work, rest | C- | **B-** | Forge 6 h once a day, barrel an hour, the inn asks and lets rooms from dusk, wait key, sleep heals. Drill-master lessons and the Flagon kitchen still take no time |
| Combat (fighter) | C | **C+** | Single defeats; "Hours have passed" = +4 h on the sky. The barrow's foes sit behind walls for ~40 min. The bandit captain was not killed on tree B (the fighter arrived at hp 24) |
| Trade (trader) | F | **C** | Pack starts with cloth 6, iron 4, luxury 2. Stalls 5/5 open at 08:18. Selling moves the board, which recovers overnight. The other town is Belorgard's square with Belorgard's keepers. Luxury arbitrage +1034, +535, +333 a day against ~+75 for honest work |
| Ruling (lord) | F | **C** | Saves with decrees (7 F5/F9 over 54 h), a Councillor at his own hall, the treasury shown, several measures, the band paid and kept, no plot against himself. A declared war raises 183 troops and then nothing happens for 54 h; any number of wars at once |
| Crime (chaos-maker) | D | **B-** | One record (law, session and Crime screen agree). A seen theft is charged at once. Resist: -15 hp, an Assault charge, bounty 62 -> 92. Paying 92 clears it all. Unseen arson is free until the 04:00 report, then 20 coppers. The watch comes only to a player who stands still |
| Exploring | C- | **B-** | 17 of 17 places reached by keys, each with its own words and card; 14 change a number. No frame over 3.6 s out of town in 37 h. Two shrines answer one E; slips in place texts |
| Saves | D | **B-** | Decree + band + F9 round-trips (7 times). F9 takes 36-78 s headless. A save in mid-fight or mid-pursuit was not tested |
| Writing and consistency | C | **C** | New: "stow the a sack of flour", "SITUATION threat opens in Pellaemund", "ARMY      the Empire...", "It is y  5 m07." on the trip card, "[@interact]" raw in five prompts, a confession naming arson that is not on the sheet |
| Accessibility | C | **C** | Unchanged in this tree. T's controls part (remap, pad, no key names in text) is IN PROGRESS and not merged |
| Repository hygiene (public) | F | **D** | `overhaul-integration` ff0909c1 scrubbed the personal paths (8 files left, all in `analysis/ghidra` and lint fixtures). `cloud-z-all` has not merged it and still holds **264** such files. 33 DLLs, 3 EXEs, root `dumps_*.log` and the decompiled code are unchanged. The paths are still in the public history |
| Lane progress | C | **B-** | Ten repairs arrived and were merged within about five hours of the orders. Breadth lanes CT, DB, MQ and SK sit READY and unmerged, each adding to the first hour. N's fix-time collided with Z's E rule, and Z resolved it |

## AUDIT_1's ten, item by item (graded on tree B)

| # | Item | Status | Player's steps and evidence |
| --- | --- | --- | --- |
| 1 | Saving breaks after a decree | **CLOSED** | Lord: Raise the taxes, F5 "Journey saved", F9 "Journey restored"; the decree holds with 180 days and tax 2.49% on both sides. 7 F5/F9 over 54 h with four decrees and a band all came back (PLAY_2 R3.2) |
| 2 | The country is switched off | **OPEN** | "You reach Wilimere" / "You reach Zanigard" land on Belorgard's waystone (-53,-2) with Harl, Maelis, Tessa, Vela and Dain. The place still reads "Belorgard Village". The trip is a 30 s frame, and its card reads "It is y  5 m07." (PLAY_1 B6, PLAY_2 #2). Lead's decision, waiting on the PC look lane |
| 3 | E does what the prompt says | **CLOSED, two leftovers** | Barrel 8/8 under its words, never a sleep. Nell Barrow 6/6 talk, 0 dog cards. 1332-spot grid: 0 silent acts and 0 disagreements after walking in. E on a blank HUD 7/7 did nothing. Leftovers: at the wayside shrine (88,-14) "Kneel at the wayside shrine" opens another shrine's card, whose button is free and repeatable (4 presses, 4 jargon toasts). Five self-reading systems' words lag the body a few frames and print "[@interact]" |
| 4 | Forge, barrel, pet and horse bonds | **CLOSED** (forge, barrel, dog, grooming) | Forge +26 for 360 min, then "worked today, again after dawn (06:00)". Barrel: an hour, +7/+8, a second act refused. Full dog: "You keep your copper." Groom: an hour, then refused. Not covered by the item but the same kind of fault: the drill-master sold two lessons in one game minute (blade 25 -> 27, -122), and the Flagon kitchen makes in no time |
| 5 | The merchant has nothing to trade | **HALF** | Goods at start; stalls by daylight (5/5 at 08:18, 4/5 at 15:48, 1/5 at 18:07); the waystone tells prices; the board moves when you sell and recovers overnight. But the other towns are Belorgard renamed. The waystone's "here" price is not the board's (cloth "here 72" with the board at 67). Luxury 72 -> 240 pays +1034 on day one |
| 6 | A ruler cannot rule | **HALF** | Known at his hall, treasury 25830 on O, tax + levy + walls + war together, "No plot against you", band paid 42 for 7 days and kept through 5 sleeps and 7 F9. War raises 183 troops (treasury -366) and the board names who marched. Then **nothing**: "March with the levy" only flips to "Stay", there is no battle, siege, enemy or terms in 54 h, and the treasury reads 24280 throughout. Wars are unlimited and free. Decree prices are words only (the muster took 550 and the walls 1000 with no number on the card) |
| 7 | The first hour | **HALF** | The goal line is on screen in every frame. Notices 0-2 per ten minutes (limit 4). One free follower (limit 1). Companions are earned (Vespera's test, Alden's deed). Over the limits: 3 new systems in minutes 30-39 (limit 1); the lord's minutes 10-19 have 40 new words (limit 8 names); the waystone toast puts 10 names in one line. The first goal "Reach the door of the Sunken Flagon before full dark." stays until d2 02:30 even with the player 4 m from the door at 18:13; "[E] Enter the Sunken Flagon" never shows, because the rest prompt owns the forecourt. Every journey starts at 18:00, when the stalls, the court bench and the fence are shut |
| 8 | Time and sleep | **CLOSED** | A wait key ("Pass the time", +60, then to 07:00 +780). The Flagon asks first and lets rooms only from dusk. One sleep a night over 3 nights. Defeat: "Hours have passed" = +4 h on the sky, "Half a day is gone" = +10 h on both clocks. On tree A the same steps gave 20 defeats in 3 falls and a Chronicle 34 h ahead |
| 9 | Crime | **CLOSED, with gaps** | A seen theft is charged at once (Theft 22). The watch came after 59 min standing; the sheet read Theft 22 + Arson 40. Resist: hp 100 -> 85, Assault, bounty 62 -> 92. Paying 92 cleared the warrant, the bounty and the Crime screen; nobody came the next morning. Gaps below (top-ten #4) |
| 10 | Places worth finding; barrow floor | **CLOSED** (places); barrow floor refuted in round 2 | 17 of 17 places by keys, each with its own words and card; 14 change purse, pack, hp or pins. The wolf den, the boar wallow (when not fought) and the grotto change only words |

Also from round 2:
- A failed F9 deleting the war band is **closed**: the band survived 7 F9s.
- Every defeat being double is **closed** (4 falls, 4 defeats).
- A declared war doing nothing is **half closed**: it raises the host, and nothing after that.

## The ten things that would now improve the game most, in order

1. **Make war happen, or do not offer it yet.**
   - What the lord saw: declaring war raised 183 troops and named the marchers on the board. Then "March with the levy" only flipped to "Stay" (no toast). 54 game hours brought no battle, siege, enemy host on a road or offer of terms, and the treasury sat at 24280.
   - Any number of wars can be declared at once, at no extra cost (PLAY_2 R3-L6/L7).
   - Needed: one war that comes to you in a day or two (a host on the road, a siege at Belorgard's gate, terms offered), with a price per war.
   - **Lane: W (war), with Y if the host meets the player on the road.**
2. **The other towns must be other places (AUDIT_1 #2, still open).**
   - "You reach Wilimere" and "You reach Zanigard" are Belorgard's square (-53,-2) with its five keepers.
   - The trip is a 30 s frame, and its card reads "It is y  5 m07.".
   - Trade between towns (item 5) and war (item 6) both stand on this.
   - **Lead decision + Z; then F/D/K for the towns, and U for the trip card.**
3. **Bound the luxury run.**
   - Buying luxury at 72-74 in Wilimere and selling at 240 in Belorgard paid +1034, +535, +333 on three days, against ~+75 a day for honest work once the starting stock is gone (PLAY_2 R3-T8/T10).
   - The waystone's "here" price disagrees with the board, and Wilimere quotes one line for all three roads.
   - Needed: a buying glut at the source, a carrying limit, or a road risk the trader can see, so that trading pays about 1.5-2x work, not 5x.
   - **Lane: W.**
4. **Crime: charge what the town saw, when it saw it, at a price that hurts.**
   - Granary burnt unseen at 18:12: grain 3 -> 48 and famine, then "wanted false, bounty 0" for 9 h 48 (QA night run, 8ad22a4b). It was charged only at the 04:00 night report (bounty 40).
   - Pleading guilty cost **20 coppers** ("a fine and two hours in the stocks", with the clock not moved).
   - The same plea's toast confessed to arson with no arson on the sheet (PLAY_2 R3-C4).
   - The watch comes only to a player who stands still; walking on, there was no arrest in 24 h (R3-C6).
   - On tree A a fresh Arson (34) appeared an hour after the cells.
   - **Lane: X.**
5. **The first evening.**
   - Every journey starts at 18:00, when the stalls, the court and the fence are shut.
   - The first goal stays "before full dark" until 02:30.
   - "Enter the Sunken Flagon" never shows, because the rest prompt owns the forecourt.
   - Three new systems arrive in minutes 30-39; the decrees page shows 40 new words in ten minutes.
   - Needed: start at mid-afternoon or keep one stall open; count the first goal met within 4 m of the door; let the door's words win at the door; pace the lord's page.
   - **Lane: Z (orientation), W (the decrees page).**
6. **No progress without time.**
   - The drill-master sells two lessons in one game minute (blade 25 -> 27, -60 and -62; PLAY_1 B3).
   - The Flagon kitchen makes in no time (PLAY_2 #14).
   - The forge now takes 6 h; lessons and cooking should take their hour too, with the same "again after dawn" words.
   - **Lane: X (lessons), W/N (kitchen: OWNERS has no row for it; the lead assigns).**
7. **One E, one shrine.**
   - At (88,-14) "[E] Kneel at the wayside shrine" opens the "Elder Moss Standing-Stone Wayshrine" card.
   - Its `read_celestial_alignment` is free and repeatable, one jargon toast a press (PLAY_1 B2).
   - The five self-reading systems (muster, sellswords, stable, land, Maud) show their words a few frames late and print "[@interact]" raw (PLAY_2 #13).
   - **Lane: Z (E rule, `rehost`), Y (places).**
8. **The barrow fights back.**
   - The foes sit behind walls for 30-40 minutes with 0 swings at 2.4-3.7 m; then the fighter killed all 5 by keys (PLAY_1 B4).
   - A barrow defeat is a 7.3 s frame.
   - **Lane: PC dungeons / K.**
9. **Words.**
   - Y's place texts: "You pay and stow the a sack of flour", "SITUATION threat opens in Pellaemund", "ARMY      the Empire of Caeliabrook raises a host...".
   - "No sign now of the ghost / toll-takers / refugees..." for parties never met (W road party).
   - Decree prices that are words only (W).
   - A healer who is only a talk by day: "Talk to Edyth Barrow" at hp 30, and no healer card (N).
   - **Lanes: Y, W, N; X's voice pass (`claude/cloud-x-voice`) should sweep these.**
10. **The public repository.**
    - `cloud-z-all` has not taken `overhaul-integration` ff0909c1 (`scrub-local-paths`), so it still carries the owner's profile path in **264** tracked files, against 8 on integration.
    - 33 DLLs, 3 EXEs and root `dumps_ours.log`/`dumps_ref.log` are tracked, and the paths remain in history.
    - **Lane: Z (merge integration now), then the owner (history, binaries).**

## Detail

### What each player did (summaries; timelines in PLAY_1 and PLAY_2 "Round 3")

| Player | 1 h | 5 h | 30 h+ |
| --- | --- | --- | --- |
| First-timer | Panels by keys, all close with Esc. Vespera tests him, Alden asks a deed, Patch the dog follows free. An hour on the barrel (+8) | Barrow (hp 100 -> 44), forge 6 h (+26), asked before a room, refused by day, waits an hour; Marta welcomes him | 31.7 h: purse 197, one follower, quest "A Night Under the Flagon's Roof"; two barrow defeats, each +4 h and carried to town |
| Explorer | Roads, the waystone, the atlas (2.5-3 s on first opening) | 17 places by keys, each a card; 14 change something | 37 h; no frame over 3.6 s out of town; stuck once at (-13.6, 8.7) on `FloraCollision/Flora_1_2` 40 m short of the waystone (a tree collider in the straight line: the PC checks a trunk is drawn) |
| Fighter | Yard, mill road | Barrow foes behind walls ~40 min, then 5 kills by keys | 37 h, the first fighter past 30 h; sky and Chronicle agree at d3 07:00. Bandit captain not killed on tree B (arrived at hp 24) |
| Trader | Pack of cloth, iron and luxury; stalls shut at 18:00 | Stalls by day; sold cloth, the board moved 93 -> 84 and back | 68 h: Wilimere luxury run +1034/+535/+333 a day; honest work ~+75 a day |
| Lord | Decrees page (40 new words in ten minutes); tax decree; F5/F9 holds | Levy, walls and war together; band paid ahead | 54 h of war, no battle; treasury 24280 throughout |
| Chaos-maker | Theft (charged at once if seen), granary arson (charged only if seen, or at the 04:00 report) | The watch after 59 min standing; resist costs; paid 92, clean | 237 h on tree A; bandits' camp empty; loan default, lock-up, permadeath not reached on tree B |

### QA's own crime-at-night run (`qa_play_chaos_night.gd`, tree B 8ad22a4b + test-only merges)

New Journey -> "The Open World". At 18:05 the stall the survey picked was shut ("Its keeper is at the Flagon"), so there was no theft. At 18:12 the granary was set alight by its card button: grain 3 -> 48, journal +1, map pin +1, no toast naming the player.

At 18:17 the assize said "The clerk finds no charge against you."

The player then stood in the square, pressing nothing. The record was read every half hour:

| Time | wanted | bounty |
| --- | --- | --- |
| 18:17 to 03:30 | false | 0 |
| 04:00 | true | 0 |
| 04:30 to 05:00 | true | 40 |

No watchman came between 04:00 and 05:00.

At 05:00, "Go before the assize" -> plead guilty: "You confess to arson before Ser Aldric of Belorgard. Verdict: guilty, a fine and two hours in the stocks. You pay 20 coppers." Purse 225 -> 205, wanted -> false, bounty -> 0, clock still 05:00. 0 SCRIPT ERROR.

### Too much and too little (first hour, per ten in-game minutes)

| Minutes | First-timer (toasts / prompts / keys / panels / new names / followers) |
| --- | --- |
| 0-9 | 0 / 1 / 0 / 0 / 0 / 0 |
| 10-19 | 1 / 1 / 2 / 0 / 1 / 0 |
| 20-29 | 0 / 3 / 16 / 7 / 1 (plus ~11 in panels he opened himself) / 0 |
| 30-39 | 2 / 7 / 8 / 5 / 5 / 1 |
| 40-59 | nothing: the barrel's hour passes in one click |

Within the item 7 limits: notices (max 2), followers (1), goal line (always). Over them: systems (3 in minutes 30-39). Names stay within 8 for the first-timer, but the lord's decrees page has 40 new words and the chaos-maker sees 36 in minutes 10-19.

Compared with AUDIT_1: 79-143 names and 3 followers plus a dog in 34 minutes. The first hour is now calm. If anything it is empty in minutes 40-59, because one click buys an hour. That is honest, but a first-timer meets an hour of nothing after one press.

### Frames and loads (mended driver clock; headless, shared CPU)

Out of town nothing went over 3.6 s in 37 h; round 1's 15-54 s lines were the driver. What remains:

| Moment | Time |
| --- | --- |
| Atlas, first opening | 2.5-3 s |
| A stair | 2.3-2.9 s |
| Waking from a sleep | 2-9 s |
| A barrow defeat | 7.3 s |
| The trip | 30 s (a load) |
| Boot to the world | 52-93 s |
| F9 | 36-78 s |

These numbers are for the PC to re-time; headless on 4 shared cores they are worse than a desktop.

### Lane progress (part 5)

- **Repairs:** Z, X, W, N and Y turned AUDIT_1 into eleven repair branches, each with a player-path test, in about five hours. Z merged them in two batches (12:11 and 13:25). Z also re-fitted the other lanes' test drivers, QA's included, to the E rule and the inn's question (cf6ec5da, 8ad22a4b, 1c1b1a15). That is good integration work.
- **Overlap:** two forge repairs (X `fix-forge`, merged, and W `fix-forge` b1ee0f82, READY and **not merged**). Z should say whether W's is still needed.
- **N `fix-time`** was based on an older tip. On a plain merge it conflicts with Z's E rule in `living_valley.gd` `action_context_interact`; Z resolved it at 7573cebc.
- **Breadth waiting:**
  - CT (37 kinds of business, ledger READY 64315744), DB (dungeons READY a8d88b7b, a new knob id 324), MQ (seven quest lines READY) and SK (skill trees, gating) are not in `cloud-z-all`.
  - Each adds to the first hour that item 7 just calmed.
  - Recommendation: merge one at a time behind the first-hour test (`test_z_first_hour`), with a first-hour count after each.
  - DB's new knob means the PC rebuilds the DLLs.
- **Idle/stale:** STATUS B, C, D, E, F, G, H, I, K, L, M, DUNGEONS and QUESTS have not moved since 16-18 December. Their work is merged or superseded; their INBOX rows can be closed.
- **Test runners:** GT, GT2 and GT3 queue well. GT reports `test_weapon_fit` and `test_ways_ridden` hanging after quit on Linux.

### Invariant lints on the audited tree (`claude/cloud-qa-play1` = `cloud-z-all` + QA drivers)

| Lint | Result |
| --- | --- |
| input_lint --strict-raw | 0 raw keys, 0 schema errors |
| save_audit --check | OK, 524 entry points |
| theme_lint | 0 T01/T02, at baseline 12978 |
| config_reach | 0 errors, 5 warnings (W1 `culture.weights`, `start.place` pending but read) |
| fork_drift | fresh |

l10n and raw_rng run inside data_tools_ci, which QA did not rerun in this round.

### What the PC must look at

1. **The waystone trip.** After "You reach Wilimere." / "You reach Zanigard." (trader: Belorgard's waystone, 07:06 -> 10:00), photograph the square and the five stall keepers: is it another town? Also the trip's card line "It is y  5 m07.".
2. **The arrival walk.** At (-13.6, 3.3, 8.7) facing west on the walk from arrival to the waystone, check that a tree trunk is drawn where `FloraCollision/Flora_1_2` stops the body.
3. **The wayside shrine** at (88,-14): what stands there, and which of the two shrines the player sees.
4. **The Flagon door.** Does "[E] Enter the Sunken Flagon" show anywhere before "Rest at the Tavern" takes over?
5. **The map table** after "March with the levy": is anything on screen (a host on the road, a banner)?
6. **The muster rail and the sellswords' camp** at (35,25) and (25,25): watch the prompt arrive as you walk in.
7. **The barrel** at (-18.4,-14.1): the HUD names it and E does nothing there.
8. **The barrow.** The foes behind walls in the first 40 minutes; the fade on a defeat (7.3 s frame).
9. **Load times.** Time F9 after a decree with a band, and the boot, on the PC.

### Not reached in this round (said plainly)

- A battle, a march or a siege.
- A plot started.
- The loan default, the lock-up and permadeath on tree B.
- The bandit captain on tree B.
- The healer's card.
- A save in mid-fight or mid-pursuit.
- The generated country (still off).
