# QA audit 1 (2026-12-22): does RealmGDX hold together, and is it fun?

Tree audited: `claude/cloud-qa-audit` `9e0f9493` = `cloud-u-all` f97d0ee9 + `cloud-z-all` fb72922f + `overhaul-integration`
ae62fb98. Headless Linux, Godot 4.8-beta5, llvmpipe / NOT GPU-verified: nothing here judges the look.
Evidence: `qa/REACH.md` (101 systems traced in code), `qa/play/PLAY_1.md` (first-timer, explorer, fighter; keys through
the real scene, commit `d90991fe` on `claude/cloud-qa-play1`), `qa/play/PLAY_2.md` (trader, lord, chaos-maker; New
Journey by button clicks, commit `5e09de43` on `claude/cloud-qa-play2`), `qa/QUALITY.md`, `qa/PROGRESS.md`.

## Verdict

**A wide town with real moments, but not yet a game that holds together.** Belorgard is busy (roads with travellers, a
bandit captain you can kill by keys, a court bench, a granary fire the town answers with curfew and famine). Around
that, half of what the lanes built is either unreachable from New Journey or breaks the moment a player leans on it:
a ruler cannot save after his first decree, the forge prints money, E does something other than what the prompt says,
the merchant has nothing to trade, and the whole generated country is behind an environment variable. The first hour is
both overwhelming (79-143 new names, three free companions and a dog in 34 minutes) and empty (65 of the first 79
minutes with nothing to do, no on-screen goal). Fewer things that work completely would beat this.

| Area | Grade | One line |
| --- | --- | --- |
| Reach (VISION pillars from New Journey) | **D** | 101 systems: 49 good, 31 need work, 13 unreachable (78 if the 66 realm-house sims count one by one), 8 missing |
| First hour (first-timer) | **D** | Overload of names and free gifts, then long empty stretches; no goal on screen |
| Core loop: town life, work, rest | **C-** | Works by keys; forge shift is uncapped and timeless; sleep is unlimited and can skip a day |
| Combat (fighter) | **C** | Killing the bandit captain by keys works; barrow can be walked out of; defeat text lies about time |
| Trade (trader) | **F** | No goods, stalls shut, purse moved 0 in six buy/sell rounds, grain pinned at 3 for 37 h |
| Ruling (lord) | **F** | Save broken after a decree; one tax decree locks out war, levy and walls for 180 days; war band vanishes |
| Crime (chaos-maker) | **D** | Town reacts to arson well; arson never charged; "Resist" costs nothing; paid fine does not clear warrant |
| Exploring | **C-** | Roads alive; POIs (wolf den, stones, hollow, bandit lookout) give nothing to press; 15-54 s frame freezes out of town (headless, re-check on PC; **corrected below: mostly the driver's clock**) |
| Saves | **D** | Quick save/load round-trips for most; DIRV breaks a ruler's save; fights, pursuit, road party not saved |
| Writing and consistency | **C** | New data text is clean; old Wave 5 sims shout raw ids; five names for money; "[E]" hard-coded 80 times |
| Accessibility | **C** | Captions, colour cues, UI scale; no key remapping UI, no wait key, 58 actions with no pad binding |
| Repository hygiene (public) | **F** | Owner's personal profile path in 262 tracked files; decompiled code and 71 mp3s of unsettled licence; 33 DLLs |
| Lane progress | **C** | Z merges well; 7 lanes idle with unread inboxes; 5 lanes' work never merged; most effort goes into tests/sims no player meets |

Crashes: none. SCRIPT ERROR / push_error: 0 in the final runs of all six players. No stuck modal.

## The ten things that would improve the game most, in order

1. **Saving breaks after any ruler's decree.** F5 after "Raise the taxes": `quick save failed: Chronicle snapshot invalid:
   unknown chunk 'DIRV' is not OPTIONAL; refusing (15.1)`, toast "The journey could not be saved." The Chronicle writes
   `DIRV` (`chronicle/src/save.cpp:251`) but the GDScript envelope's chunk table has no `DIRV` row, so
   `game/core/save_game.gd:822` refuses it. Every "Rule a Realm" game is unsaveable after one press. Add the spec row
   and a save/load test from New Journey that issues a decree first (PLAY_2 lord #1). **Lane: Z (merge owner) with M
   (directives); planted fault: a decree then F5/F9.**
2. **Turn on the country, or stop promising it.** `valley_world.gd:222` `region_on()` reads `REALM_REGION=1`; New
   Journey never sets it, so cloud F's towns, K's 13 site dungeon kinds, D's entrances, L's biomes and T's pack biomes
   are unreachable, and fast travel rebuilds the same basin under a new name ("You reach Zanigard." at Belorgard's
   waystone coordinates; the place name still reads "Belorgard Village"). Owner/lead decision; PC branch
   `prod-look-default-on` waits. (REACH #1-2, PLAY_1 #4, PLAY_2 trader #9.) **Lane: lead + Z, then D/F/K.**
3. **E must do what the prompt says, everywhere.** HUD "Step up on the performer's barrel" -> E rented a room and slept
   13 h; "Talk to Nell Barrow" -> opened the dog's card. `valley_family.gd:1048` `prompt_for` skips the nearer-resident
   check that `try_interact` (`:1065-1077`) makes, then `legacy_key_action` rests within 8 m of the Flagon. Z's FIT8
   already counts 208 rest / 108 barrow / 36 forge grid spots where E acts with no words. One rule: no prompt, no act.
   **Lane: Z (ValleyKeyGate, legacy_key_action) + N (family).**
4. **Cap the forge shift and make it take time.** Five E presses at (17,18): +26 +26 +26 +27 +27, clock +0-1 min,
   smithing 40 -> 47.5, purse 10 -> 169 in a game minute (`living_valley.gd:3054-3060` submits `day_labour` with no
   cap and no clock; `trade_skills.gd:9` says a shift is six hours). Also cap the barrel tips (+25 a press), the
   destrier bond (55 -> 67% in two free clicks) and feeding a full dog (loyalty 60 -> 100). **Lane: X (skills/forge) +
   N (pets, barrel) + U (mounts).**
5. **Give the merchant something to trade.** "A Merchant's Life" starts with 1875 coppers and an empty pack; a stall
   sells only grain (`valley_deeds_presenter.gd:261`); the produce buyer takes only land yield; stalls were "shut for
   the day" or "Nobody minds the stall just now" on 6 of 6 visits; six buy/sell rounds moved the purse by 0; grain
   sat at 3 for 37 h. Needs: stock in the pack, stalls open in daylight, a buy price and a sell price that differ by
   town, and Belorgard's board moving with what the player sells. **Lane: W (craft/market) with N (produce), MQ/CT
   if they own shops.**
6. **Make a ruler able to rule.** One tax decree disables every other decree, every war declaration, the levy and the
   walls for 180 days; the ruler is an "Outsider" at his own hall (standing 0 of 100), has no vault, and is offered
   "Start a plot against Yvain of Keliford" against himself; his war band of three was gone by morning with no
   readable toast and no way to pay wages. (PLAY_2 lord #2-#4.) **Lane: M (directives, warband) + X (factions) + R
   (plots).**
7. **A first hour with a goal and fewer gifts.** The first-timer pressed the first button and had Alden, Bram and
   Vespera and a dog in 34 minutes, saw 143 new proper names in 140 minutes, then did nothing for 65 of his first 79
   minutes; the objective lives only in the journal. Put one goal on screen, gate companions behind a reason (a deed,
   a price that matters, a conversation), introduce names as the player meets them. Limits proposed for the first
   hour: at most 1 new system and 8 new proper names per ten minutes, at most 4 toasts per ten minutes, never more than
   one free follower. **Lane: Z (orientation) + X (companions) + PC HUD for the goal line.**
8. **Time: a wait key, one sleep a night, no skipped days.** There is no wait in the valley (`rest_wait` is handled only
   in `inn_evening.gd:3334`); "Rest at the Tavern" sleeps without asking (2 of 4 first-timer sleeps by day, 8 h each);
   the Flagon sells a room at 07:00 after a full night; sleeping at 23:54 woke at 07:00 two days later (+1866 min,
   likely `valley_orientation.gd:118` adding the sky minute to a Chronicle day that already rolled); defeat says "Hours
   have passed" and moves the clock 4 minutes. **Lane: N (rest/needs) + Z (after_rest).**
9. **Crime must charge what you did, and resisting must cost.** Granary arson pushed grain 3 -> 48 with curfew and
   "Famine: rationing" (good) but was never charged; "Resist" at arrest three times changed nothing; paying the
   assize's 120 fine left the warrant standing; the Crime screen shows "wanted · Bounty 120" while the session's
   wanted/bounty are false/0 (two records, one dead). Theft paid 4 coppers. **Lane: X (law).**
10. **Make places worth finding, and fix the barrow's floor.** The wolf den, standing stones, Stag Hollow, bandit lookout
   and crag camp gave nothing to press; the shrine's "pray", the wallow's "scout" and the caravan's "meet" show only
   text; holding W carries the body out of the barrow (x 8201 -> 7732) while `fall_net.gd` logs "FALL-THROUGH caught"
   8508 times without moving it. Every POI on the map needs one act with a consequence. **Lane: Y (places) + K/PC
   dungeon scenes (fall net).**

Outside the game, and urgent because the repository is public: **the owner's personal Windows profile path is in 262
tracked files (435 lines)**, and the repo holds 949 Ghidra-decompiled `.c` files, a `reference/` folder with 71 mp3s
whose permission CREDITS.md says is not archived, 33 DLLs (68.8 MB) and root `dumps_*.log` files. That is the owner's
call (QA does not touch `reference/` or `analysis/ghidra`); find the paths with the command in `QUALITY.md` A5.

## Detail

### What each player did (summaries; timelines in PLAY_1 / PLAY_2)

| Player | 1 h | 5 h (really ~13 h: the first sleep runs to first light) | 30 h |
| --- | --- | --- | --- |
| First-timer (reads nothing) | Opened every panel key (all close with Esc), three companions and a dog by pressing the first button, barrel tips | Mostly asleep: two day sleeps by an E near the Flagon | Wandered; no goal; 0 quests taken |
| Explorer | Roads alive, travellers talk; waystone trip by E + one click | Wolf den, stones, hollow: nothing to press; wolves hurt him (hp 100 -> 66) with no prompt | Skipped a day by sleeping at 23:54; long frame freezes out of town |
| Fighter | Yard, bandits on the mill road; bandit captain killed by keys, marker "Bandit Captain Slain", blade 27 -> 31, loot | Barrow: downed, "Hours have passed" (4 min) | Not reached (driver re-run stopped for time) |
| Trader | Deposit, loan, cottage bought; stalls shut | Six buy/sell rounds, purse +0; land places each sell a tool first, 100-150 m out, toll bridge 3 each way | Zanigard by waystone: a price board swap at the same spot |
| Lord | Took over Yvain of Keliford; court bench works (verdicts, fine share) | One tax decree locks out all others; save fails (DIRV) | War band gone; no war, levy, walls or plot reached |
| Chaos-maker | Theft (4 coppers), wanted | Granary arson: curfew, famine, captain asks after you | Resist x3 costs nothing; fine paid, warrant stands; arson never charged |

### Too much and too little (counts per ten in-game minutes)

- First ten minutes: 79 (trader), 48 (lord), 34 (chaos) new words; 17 keys and 10 panels for the trader. First-timer:
  143 proper names in 140 minutes, bursts of 7 toasts, 6 prompts and 4 panels in a window.
- Then 0-6 toasts per active window, 0 open quests for every player throughout, and long stretches of 0 (walks of
  10-50 minutes outside town with no prompt, hours slept away).
- Interface size (REACH): 67 world actions on 69 keys, 10 hub pages plus a 27-page Realm Ledger, 259 New Journey knobs,
  23 kinds of thing plus 11 providers and 8 self-reading systems competing for E.
- Offenders: free companions and pet bonds (X, N, U), the Realm Ledger's 27 pages of sims with nothing in the world
  (old Wave 5 pillars), New Journey's 259 knobs of which 81 change only the history sim, "[E] Look" on the waystone,
  the war-council table and many props (prompts that do not say what they do).
- Repeated lines: every companion says "Still here. Still watching how you go about things." right after joining; two
  travellers give the same "And to you. We are bound for Uloholt, out of Belorgard."; "you passed ... have moved on"
  toasts for travellers never met (and "caravan ... have"); one-line bark pools `bark.idle.guard`, `bark.weather`,
  `bark.quirk`.

### Reach (from REACH.md): built but unreachable, in order of what a player would miss

1. The generated country, its towns, services, interiors and roads (`REALM_REGION`).
2. Site dungeons, 13 kinds (`site_dungeon_slot` null with the region off, `valley_world.gd:976`).
3. Composed magic: compose on the Ledger, no key casts it (`action_cast_composed` `living_valley.gd:3876`, only caller
   a visual-audit tool; `cast_from_book` no caller).
4. Pickpocketing, lockpicking, heists in the valley (`steal` handled only in `inn_evening.gd:3304`); `rest_wait` the
   same; `companion_order` has no handler anywhere.
5. Procedural dungeons with mechanics (`ProceduralDungeonHost` only from a capture tool).
6. Building and digging by hand (`LandPlan`, `StagedConstruction`, `VoxelBreachSim` ... no non-test caller, yet
   `docs/GAPS.md` §2 marks them CLOSED).
7. Elections, naval play, bosses, 66 realm-house sims: card pages only.
Missing from this tree: CT, DB, MQ, SK, S, L work on branches never merged (`cloud-ct-work` 39 ahead, `cloud-db-all`
75, `cloud-l-all` 71). Cities of hundreds of buildings are not walkable (P5).

### How the lanes prove reach (and why a green gate is not reach)

The lanes' journey tests start New Journey by calling `MainMenu` methods and move the player by stepping teleports;
the X life helper presses E by calling `LivingValley._unhandled_input` directly (skipping the eight self-reading
systems and `ValleyKeyGate`); `test_ruler_war`, `test_m_warband_live`, `test_valley_deeds_live`,
`test_valley_crime_chain` load the valley scene directly; `test_plot_live` uses `ValleySession.new()`. That is why
the DIRV save break, the decree lockout and the E/prompt mismatch are green in CI. QA's drivers in
`game/tests/qa/` (branches `claude/cloud-qa-play1`, `-play2`) are offered as the model: clicks on the wizard,
`Input.parse_input_event` for keys, card buttons pressed.

### Saves (QUALITY A3)

Quick save/load round-trips purse, pack and prices for the trader and explorer. Broken: any decree (DIRV). Not saved:
open fights and loot drops (`valley_combat_encounters.gd`), the watch's pursuit, W's road party. Quick save is allowed
mid-fight and mid-arrest; the autosave blocks only combat. `docs/SAVES.md` §1 still says "The playable game has no save."

### Quality (QUALITY.md)

Two voices: clean data text vs Wave 5 sims with 335 all-caps literals, °C, Hz, raw ids ("INFAMY
[oath_broken_degradation]!"). Money in five words (cp, copper, coin, silver, pence). "Aldric" is three people;
"Belongard" misspelt in 7 files. The prehistoric theme falls back to 687 of 810 fantasy grammar symbols (swords, the
watch, lords, coin); all `.gd` toasts are fantasy in every theme. Lints green but theme_lint is measured against a
baseline of 12,949 findings and l10n never sees ~17,600 hard-coded English literals.

### Progress (PROGRESS.md)

`cloud-z-all` is the working tree and merges well, but lacked `ae62fb98` (every tree on the square) until
overhaul-integration moved; `main` is 7 days and ~2,200 commits behind. Idle with unread inboxes: B, C, D, F, K, L, M.
Done and idle: N, P, R, V, W, X, Y. READY not merged: S, T, U. New today and overlapping held ground: CT, DB, MQ, SK.
Cut candidates: the 48 Wave 5 "pillar" sims (112k lines, reachable only through hidden kiosks/the dev console);
showcase scripts. Effort no player sees: 614 test files (255k lines), multi-hour soaks tuning preset bands while the
walked game above has the breaks listed here.

### What the PC must look at (cannot be judged headless)

> **Correction, 2026-12-22 (QA round 3, lead's note of 05:35 ET):** most of the long freezes above were the driver's
> clock, not the game. `qa_play_lib.observe()` measured the time since its last call as one frame, and when the walker
> got stuck `LifeJourney.walk_to` stepped the body the rest of the way without calling `observe()`, so a whole stepped
> walk was counted as one frame ("HITCH 9613 ms" 40 m short of the waystone). F9's load (28 and 30 s) is time to load,
> not a frame. With the clock mended (`claude/cloud-qa-play1` 9066df43) nothing out of town went over 3.6 s in 37 game
> hours on `cloud-z-all` 8ad22a4b (PLAY_1 round 3, "Frames"). What stays: the atlas' first opening (2.5-3.4 s), stairs
> (2.3-2.9 s), waking from a sleep (2-9 s), a barrow defeat (7.3 s), and the waystone trip (30 s, really a load).
> The walker stuck 40.4 m short of the waystone stands at (-13.6, 3.3, 8.7) against `FloraCollision/Flora_1_2`.

- Frame freezes of 15-54 s out of town (explorer, `[hitch]` lines in PLAY_1); in town worst 3.5 s. Headless on a
  shared CPU: confirm or clear on the PC.
- After "You reach Zanigard.": stand at the wayfarers' waystone and photograph what town is around you.
- The Flagon forecourt at 20:00: where the barrel's prompt shows and where E rests.
- The barrow's floor: hold W along the main corridor and see whether the body leaves the level.
- The arrival card's "It is y  5 m07." text.

## Round 2 (2026-12-22, later): corrections and new findings

Same base for play1 (`ec16432b`, so it compares with round 1); play2 merged `cloud-z-all` 7e1c3003 first (`9a32d24b`).
Details: the "Round 2" sections of `play/PLAY_1.md` and `play/PLAY_2.md`.

### Corrections to the ten (the audit was wrong or imprecise here)

- **#10 barrow floor: refuted.** Holding W for 10 s at four headings by keys only: the walls held, 0 FALL-THROUGH. Round
  1's 469 m walk came from the driver's stepping fallback (`tests/life/life_journey.gd:50-62`), not from the game. The
  PC dungeons lane can drop that row of the orders. (The barrow's foes stand where a key player cannot reach them:
  0 swings in 7 rounds, R5.)
- **#8 the lost day: right effect, wrong cause.** A sleep at 23:50 is correct (+430 min, wakes 07:00). The day is
  lost because a **defeat moves the Chronicle without moving the sky** (`valley_defeat.gd:138-140`, no `set_hour`):
  sky +8 min against Chronicle +5 h, drifting up to 12 h apart; the next sleep then computes from the wrong hour. This
  is also why "Hours have passed" showed 4 minutes. A quick load does not restore the sky clock either.
- **#7 first hour: "65 of 79 minutes empty" was the driver's fault.** Measured again with E pressed only under a
  prompt: 21 toasts, 18 prompts, 16 panels and 126 new names in the first hour; minutes 30-39 alone had 8 toasts and 8
  prompts. So the first hour is too full, not too empty: against the lead's limits (4 notices / 10 min, 8 names /
  10 min) it is roughly double on notices at its peak and about two and a half times on names across the hour.
- **#5 trade: half right.** Land goods do move the board (stone 63 -> 51 -> 44 with "Stone is cheap at Belorgard's
  market today", recovering overnight), and the quarry is a bounded profit loop (+200-280 a day, the face runs out,
  the body tires). What stands: the merchant starts with nothing and stalls sell only grain.
- **#9 crime: "no way to wait" and the fence's hours were wrong.** The fence works 19:00-05:00, "Wait in the alley
  until dark" waits, he buys stolen goods and sells a disguise; the lock-up works (48 h, one click to sit it out).
- **#6 ruler: the vanished war band is caused by a failed quick load**, not by the night (below).

### New findings

1. **A failed F9 deletes the whole war band, silently** (broken). Loading clears the band before the file is opened
   (`valley_session.gd:2925` -> `war_band_save.gd:46-49`) and the failure rollback does not restore it. With the DIRV
   break every ruler's F9 fails, so every ruler loses his band. **Z (save) with W.**
2. **Every defeat is a double defeat** (broken): you wake among the same foes with 1 s of grace and go down again
   (rescued in the barrow then downed on the stair at hp 0; robbed twice; "back on your feet" then patched on credit).
   **Fighter lane / X (defeat).**
3. **Defeat promises consequences it does not deliver**: downed in the bandits' camp cost nothing (no robbery, debt,
   capture or rescue) though `valley_defeat.gd:16` promises them. **X.**
4. **The healer refuses the hurt**: Matron Edyth says "You look hale enough to me" at hp 25/100, no buttons; three paid
   nights left the fighter at hp 31. **N (needs/healer).**
5. **The forge always loses and its card lies**: materials 173, knife sells for 72 at best, the card says "worth about
   45 copper (the materials cost 40)" (`valley_craft_stations.gd:331-333`); ten rounds lost 412. Making takes no time;
   the buy button stays on after the 3-a-day sales cap. **W.**
6. **A declared war does nothing**: army 0, no march (`valley_war_band.gd:1309`), no battle, no siege, treasury 25830 in
   every sample; war first also locks "Muster the levies" and "Seek peace" for 180 days (`players.cpp:711`,
   `politics.directive_days`). **W (ruler, per the orders).**
7. **Townsfolk cannot be struck** (`living_valley.gd:1644-1652`: blows reach only combat encounters): 14 held attacks,
   nothing landed, nobody reacted. The chaos-maker's main verb is missing. **X (law) / owner decision.**
8. **A loan default has no teeth**: "in default: 243 cp posted on your name" toasts three times, nobody collects, no
   repay choice; the Crime screen says "Bounty 0" while the session holds 243 (the two wanted records again). **X.**
9. **E with no prompt still sleeps**: at minute 12 of a game, E at the quest's door with nothing on the HUD slept 768
   minutes. Same rule as #3. **Z.**
10. **Permadeath's words disagree**: the menu hint says defeat still only robs you (`schema_config.gd:1704`); with it on
    the code kills the character (`rig_actor.gd:1700-1703`). Read, not played. **X / T (config).**
11. Smaller: drill-master lessons 120 -> 124 -> 136 (too much); the timber post never teaches; no highwaymen in ~6 h of
    road (only pilgrims); the lock-up returns "0 things back in your pack" and a stale "47 hours left" toast; F9 costs a
    29-31 s frame (headless); hitches of 25-39 s again out of town (headless, PC to confirm).

Good, confirmed by play: the wolf den fights by keys; quick save/load in town and mid-fight round-trips position, purse,
hp, foes and loot; the court bench; the counting house; the fence and the lock-up.
