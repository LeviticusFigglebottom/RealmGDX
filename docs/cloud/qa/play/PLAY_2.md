# QA play 2: three players, by player commands, from New Journey (2026-12-22)

Independent QA. Tree: `claude/cloud-qa-play2` (merged tree, Godot 4.8-beta5, headless, Linux). Seed 11, preset
Old Empire (the default New Journey preset), world rules left at their defaults (the player did not open Advanced).

Drivers (committed): `game/tests/qa/qa_play_common.gd` (shared), `qa_play_trader.gd`, `qa_play_lord.gd`,
`qa_play_chaos.gd`, `qa_play_survey.gd`, `qa_play_trader2.gd` (written, not run: out of time). Each prints a
timeline and writes `user://qa_play_<tag>.json`. Run: `godot --headless --path game --script res://tests/qa/qa_play_lord.gd`
(about 10-12 real minutes each).

## How "player commands only" was kept, and where it was not

| Step | How | Honest? |
| --- | --- | --- |
| Title -> New Journey -> way to begin -> Begin Journey | `NewGameButton`, `Experience_<id>`, `WizardQuickBeginButton` `.pressed.emit()` (a click); the seed typed in `SeedSpin` | yes (clicks) |
| Walking | the body is stood on the ground one physics frame at a time along a straight line at 7 m/s (LifeJourney's method). The move keys, the controller and collision are **not** used: the body passes through walls | **no** (teleport-walk; every existing life/Z driver does the same) |
| Facing | `player_actor.face_yaw` is set | **no** (the mouse is not used) |
| E, Esc, F5/F9, K/J/M/O/\\, war-band keys | `Input.parse_input_event(InputEventAction)` | yes |
| A card's choice | the choice Button's `pressed.emit()` | yes (a click) |
| Attack (chaos) | `Input.action_press(&"attack")` held 6 physics frames | yes |
| Where things are | a survey stands the body on a 2.5 m grid over the town (and next to every grounded prop and land place) and asks `interact_target()`/`interact_prompt()` at four facings | **not a player act**: it stands in for the player's eyes and map |

The survey found 84-89 use points in Belorgard (`[survey_*] SURVEY` lines). It is the evidence base for the prompts.

## Clock and sampling (applies to all three)

- The Chronicle steps **an hour at a time** (`living_clock.gd:51` `DEFAULT_STEP_MINUTES := 60`); the sky clock gives
  the minute inside the hour (the drivers read both; the trader's run predates that and shows whole hours).
- 1 in-game hour costs about 75 real seconds of standing; standing 30 s real at arrival moved the Chronicle 0 minutes
  (`[trader] ... stand 30 s real | the clock moved 0 in-game minutes`).
- There is **no way to wait** in the walked valley except sleeping: `rest_wait` (N) is listed in the controls only for
  the inn (`ui/hud/controls_help.gd:193`) and the valley's `_unhandled_input` has no handler for it
  (`living_valley.gd:3158-3245`). So the "+5 h" sample is **really +13 h** (the first sleep runs from evening to first
  light, 12-13 h in one press) for every player. Nobody can stop at +5 h without standing still for 6 real minutes.
- "Per ten minutes" counts are in each driver's `BUCKETS` line. Ten-minute windows with no activity are not printed
  (whole nights are one press).

---

## 1. The TRADER ("A Merchant's Life")

Boot: `{"experience_id":"trade","journey":{"id":"trade","road":"sandbox"},"who":"Ivo of Dunilbrook (merchant)","purse":1875,"boot_ms":45833}`.
A 62-year-old merchant with 1875 coppers and **an empty pack** (`"inv":{}`): no trade goods, no shop, no stall of his own.

### +1 h (18:00-19:00, day 1996)

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 18:00 | square | K / J / M | Character, Journal ("Nothing is owed of you yet"), Atlas ("1% of the land charted") all open and close with Esc |
| 18:00 | notice board | E | 4 quests offered: Bread for Zanaven, Bread for Evunwyn, A Hungry Season, Wolves at The Wolf Ridge |
| 18:00 | Maelis Coin's stall | E | card "Maelis's Stall": `buy_grain`, `steal`, `wares` (the only buy at a stall is grain) |
| 18:00 | produce buyer (market cross) | E | "You carry nothing the buyer wants." (only `leave`) |
| 18:00 | another stall | E | toast "The stall is shut for the day. Its keeper is at the Flagon; it opens again in the morning." |
| 18:00 | counting house | E, Deposit 50 | purse 1875->1825 |
| 18:00 | counting house | E, Borrow 200 for 7 days | purse 1825->2025; next card offers "Repay 100 coin of loan #40001" |
| 18:00 | Eastgate Cottage | E, Buy the house | purse 2025->1825; toast "The key is yours. Eastgate Cottage is your home now, and its hearth too." |
| 18:00 | forge / kitchen / bench | E | cards open; "Forge a knife" is **disabled** until materials are bought (175 coppers for iron and charcoal) |
| 18:00 | wayfarers' waystone | E (prompt "[E] Look") | travel card: trip_1 Zanigard 14.7 km 1.5 h, Wilimere, Uloholt; "Learned: 3 new pages for your codex." |
| 19:00 | guild strongbox | E (prompt "[E] Look") | "The Guild's Practice Lock" (a lock-picking minigame card) |
| 19:00 | signpost | E | toast "The signpost names the east highroad, the quarry road, the watchtower road, the mill road." |

Sample +1 h: purse 1825, pack empty, prices **unchanged** (grain 3, iron 112, tools 189, cloth 96), 0 quests, standing 0,
8 toasts total, 11 panels, 98 new words.

### "+5 h" (really +13 h: slept at home 19:00 -> 07:00)

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 19:00 | Eastgate Cottage | E, "Sleep until morning" | to 07:00; toast "You sleep in your own bed until first light. You wake rested." Prices drift by 1-5 (iron 112->109, luxury 315->320) |
| 07:00 | Flagon | E outside the door (room) | **slept another 8 h, 07:00 -> 15:00, right after a full night**, purse -12 |
| 15:00 | the stalls | E x6 | "Nobody minds the stall just now. Its keeper is about the square; come back when someone stands behind the counter." at every stall tried, six times |
| 15:00 | produce buyer | E x6 | "You carry nothing the buyer wants." six times |
| 15:00 | forge / kitchen | E | the deep / simple toggles cycle; nothing made (the driver never bought materials: a driver gap) |
| 15:00 | counting house | Repay 100 | purse 1813->1713 |
| 15:00 | mill race | E | toast **"Bridge-warden Edwin takes the toll at the Belorgard bridge: 3 coin"** on the way; card: only "Buy a hazel rod and a tin of worms (12)" |
| 16:00 | rented strip | E, Rent (20) | "The strip and the hoe are yours this season"; next: "Turn the soil (an hour's work)" |
| 16:00 | quarry face | E | only "Buy a quarry pick (30)" |
| 16:00 | F5 then F9 | | "Journey saved." / "Journey restored."; purse, pack, prices came back as saved |

### +30 h (and the road)

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 17:00 | wayfarers' waystone | trip_1 (Zanigard, "1.5 h") | toast "You reach Zanigard." Clock +1 h. Prices now Zanigard's: **meat_fish 25->64, timber 48->27** |
| 18:00 | "after the trip" | look about | the body stands at (-53, 1, -1): **the same coordinates as Belorgard's wayfarer post**, same prompt "[E] Look" |
| 18:00 -> 07:00 (+37 h) | Flagon | sleep | 780 min, purse -12 |
| 07:00 | counting house spot | E | "A money-changer's table -- No counting house keeps a branch in Zanigard. The nearest branches: Belorgard, Uloholt." |

Sample +30 h (taken at +37 h): purse 1678 (start 1875), pack empty, 0 quests, standing 0, 15 panels seen, 55 keys.
Ten-minute counts: first ten minutes 17 keys / 10 panels / 79 new words / 3 toasts; then 0-6 toasts per active
window; long stretches of 0 (nights).

### Trader findings

1. **A Merchant's Life starts with no trade.** (dull / broken promise) The pitch says "with a trade and a purse"
   (`data/config/experiences.json`); the merchant gets 1875 coppers and an empty pack (`"inv":{}` in every sample),
   no stall, no stock, no shop. Nothing in town treats him as a merchant.
2. **There is nothing to trade.** (broken for this role) The only thing a stall sells is a measure of grain
   (`valley_deeds_presenter.gd:261`); the produce buyer buys only what the land yields ("You carry nothing the
   buyer wants."). No buy-low-sell-high was possible in 37 hours: the six-round buy/sell loop moved the purse
   **0** (`market | buy-sell loop x6 | purse 1813 -> 1813`). No runaway money; no money at all from trading.
3. **The stalls are almost never open when a player is.** (broken) At 18:00: "shut for the day"; at 15:00 on day 2:
   "Nobody minds the stall just now" at every stall, six times. Only Maelis Coin's stall answered (at 18:00 on
   arrival). The survey (18:00) found 4 open stalls and 5 shut ones.
4. **Belorgard's price board does not move.** (dull) Grain is 3 coppers in every sample of every player for 37 h
   (`"grain":3`). The others drift by 1-5 per night (iron 112->109->112). Nothing the trader did moved a price.
   Only travel changes the numbers (Zanigard: meat_fish 64, timber 27).
5. **Loans work and are honest.** (good) Deposit 50, borrow 200 for 7 days, repay 100: each moves the purse by the
   exact amount and writes a journal line; Zanigard has no branch and says where the nearest are.
6. **Eastgate Cottage works.** (good) Buy for 200; the door then offers sleep, chest, furnish (30), let (10 a week).
7. **Sleeping twice in a row is allowed.** (too much) After a full night at home (07:00), the Flagon sold a room and
   slept 8 more hours (07:00 -> 15:00, `slept 480 min`). The lord's run slept 16:08 -> 00:23. Time is the only
   cheap resource and it can be burnt at will.
8. **Land: every place starts with a purchase, and the produce buyer is 100+ m away.** (dull) The mill race (-99, 27),
   the strip (101, 32), the pen (120, 22), the quarry (16, -144) are all 100-150 m from the market cross; each card
   first sells a tool (rod 12, pick 30, strip 20); the walk to the race crosses a toll bridge (3 coin each way).
9. **Travel is a price board swap at the same spot.** (unclear / possibly broken) "You reach Zanigard." leaves the
   body at Belorgard's wayfarer-post coordinates with the same prompt; the counting house spot becomes "A
   money-changer's table". Whether the town around is Zanigard or Belorgard renamed was not checked visually.
10. **Many prompts say only "[E] Look".** (dull / unclear) The wayfarers' waystone (the only fast travel), the war
    council table, the guild strongbox, the sparring ring, the minstrel, the road patrol, the shrine, the smithy and
    three waystones all prompt "[E] Look" (survey list). The fast-travel stone does not say it travels.
11. **Crafting needs a purchase first, and the deep mode needs hands-on work.** (not reached) "Forge a knife" is off
    until "Buy a bar of iron and a sack of charcoal (175 coppers)". The driver cycled modes and recipes but never
    made an item: **crafting income was not reached** in this run (a driver gap; `qa_play_trader2.gd` is written for it).
12. Quick save / load round trip for the trader: clean ("came back as saved"). (good)

---

## 2. The LORD ("Rule a Realm")

Boot: `{"experience_id":"ruler","who":"Yvain of Keliford (ruler)","purse":4075}` - the take-over worked through the
buttons. Realm state at arrival: `tax 0.0166, troops 0, walls 1, no decree`.

### +1 h

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 18:00 | anywhere | K, O, \\, P | Character ("No perks earned yet"), Treasury & Council ("Nothing of yours is in the vault"), Ledger, Companions ("You ride alone", "No deed to land or house is held in your name") |
| 18:07 | war council table (prompt "[E] Look") | E | "You lead nobody yet: ask for company at the Sunken Flagon, or hire a sword from the Realm Ledger, under War band." Choices: Realm decrees, Plots |
| 18:07 | table | Realm decrees -> Raise the taxes | toast "Decree: Yvain of Keliford raises the taxes of the Empire of Caeliabrook"; notice "treasury 25830 · tax 2.5% · 0 under arms"; tax 0.0166 -> 0.0249, **days 180** |
| 18:07 | table | Realm decrees again | **every decree is now disabled**, including "Lower the taxes", "Muster the levies", "Raise the town walls" and all "Declare war on ..." (the card: "One decree holds at a time.") |
| 18:08 | table | Plots | "(off) Start a plot against Yvain of Keliford" - the ruler is offered a plot against himself (disabled) and four "(off) Back X for the seat" |
| 18:13 | court bench | E | "The bench does not sit now: it sits from 7:00 to 18:00." |
| 18:24 | town wall | E | "Belorgard's wall stands finished: walls at 1." (before any decree) |
| 18:31 | the Hall of the Empire | Ask to join | **"The reeve shakes his head: the Empire of Caeliabrook raises those it knows. Your standing is 0; it asks 100."** |
| 18:31 | Hall | Put a motion | "Only an Elder of the Empire of Caeliabrook may put a motion before the council (you are Outsider)." |
| 18:38 | yard muster (reads E itself) | Hire Hild Longstride (40) | purse -40, toast "Hild Longstride joins your war band." |
| 18:39 | sellswords' camp | E | "Contract 4 swords for 3 days: 80 copper now, then ..." (not signed: driver keyword miss) |
| 18:41 / 18:45 | Bram, Sister Maren | Take on | both join ("Bram Ironheel joins your war band."); band = 3 |
| 18:45 | square | follow / hold / charge keys | no visible change logged (bodies not checked) |
| 18:45 | | | toast **"Another tax, and the harvest not in."** - the town grumbles (good) |

Sample +1 h: purse 4035, standing 0, 13 toasts, band 3.

### "+5 h" (really +13 h) and +30 h

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 19:14 -> 07:00 | Flagon | sleep | 720 min, purse -18; the second wake toast was replaced before it could be read ("(+1 more not read)") |
| 07:08 | yard muster | E | the card offers only "Send Sister Maren home": **Hild (hired) and Bram are no longer in the band**; no "pay wages" choice anywhere |
| 07:12 | court bench | Hear Old Wendel Marsh (taking coneys) -> Fine 25 | purse +12; "Matron Edyth Barrow think the better of you." Choices were Acquit / Fine / Stocks 24 h / Gaol 7 days / Pardon for 40 (good) |
| 08:06 | war council table | E | the card reopens **on the Plots page** (last page kept); the decrees are one more click away |
| 08:07 | F5 | | **"The journey could not be saved."** stderr: `quick save failed: Chronicle snapshot invalid: unknown chunk 'DIRV' is not OPTIONAL; refusing (15.1)` at `living_valley.gd:3112`; F9: "There is no quick save to go back to." |
| 16:16 / 00:31 | yard muster | E | "Call your companions into the band" - the band is empty (`band_members 0`) |
| +30 h | table | decrees | still all disabled (tax decree has 179 of 180 days left) |

### Lord findings

1. **After a decree the game cannot be saved.** (broken, severe) Raising the taxes at the map table and then F5:
   `quick save failed: Chronicle snapshot invalid: unknown chunk 'DIRV' is not OPTIONAL; refusing (15.1)`
   (`living_valley.gd:3112`), toast "The journey could not be saved." The trader (no decree) saved and loaded
   cleanly in the same build. A lord's journey is unsaveable from the first decree on (the night's autosave was not
   checked; it likely shares the snapshot).
2. **One tax decree locks the realm for 180 days.** (broken for play) `kind raise_taxes, days 180`; every other
   decree, including lowering the taxes, mustering, walls and every declaration of war, is disabled for the rest of
   the 30 h and beyond. War, levy and walls were **unreachable** after the first choice. A player who clicks the
   first decree on the list loses the realm's whole verb set for half a year.
3. **The ruler is a stranger in his own realm.** (broken fiction) The Empire's hall: "I do not know your name ...
   Your standing is 0; it asks 100" and "(you are Outsider)"; Treasury: "Nothing of yours is in the vault";
   Companions: "No deed to land or house is held in your name". The take-over gives the ruler's purse (4075) and
   the decrees, nothing else of a ruler.
4. **The plots page offers a plot against yourself.** (dull/bug) "(off) Start a plot against Yvain of Keliford",
   shown to Yvain.
5. **The war band dissolves overnight, silently.** (broken) Band 3 at 19:14 (Hild hired for 40, Bram, Maren); by
   07:08 only Maren is listed; by 14:00 the band record is empty, at 30 h "Call your companions into the band".
   There was no wage choice at the muster at any time, and no toast that was read said anyone left (one wake toast
   was cut: "(+1 more not read)"). Wages were **not reachable** as a player act.
6. **Decrees answer in the world.** (good) The tax toast, the notice "treasury 25830 · tax 2.5%", and a resident's
   grumble "Another tax, and the harvest not in." within 40 minutes. Prices at the stalls under the tax were not
   seen (the stalls were shut or unmanned whenever the lord came by).
7. **The court bench is the best-made lord verb.** (good) Two cases on the docket, five verdicts with prices, a
   share to the purse and a named resident's opinion. It sits only 07:00-18:00 and a ruler arriving at 18:00 meets
   it closed.
8. **The map table's prompt is "[E] Look"** and it remembers the last page (Plots), so the next visit needs
   "Back to the map" first. (dull)
9. **The muster field was not found** (`nothing in town answers to ["side:muster_field"]`) and the sellswords'
   camp is a choice at the yard rail; the table tells the lord to "hire a sword from the Realm Ledger" (a panel).
10. War declared, a battle, a plot that topples someone, a siege: **not reached** (blocked by finding 2).

---

## 3. The CHAOS-MAKER ("The Open World")

Boot: `{"experience_id":"sandbox"}`, purse 225, pack empty. Run 2 of the driver is the one reported here; run 1 got
stuck in a talk panel because the driver sent only `ui_cancel` and the talk panel closes on `dialogue_close`
(`dialogue/ui/dialogue_panel.gd:814-832`). A real Esc key matches both, so that was a driver gap, not a game bug.

### +1 h

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 18:06 | counting house | Borrow 200 for 7 days (meant never to be repaid) | purse 225->425 |
| 18:08 | wanted post | E | "Wanted -- Usurper: Brana of Torunholt ... the claimant's party number about 12; they are rising." Bounty can be taken up |
| 18:08 | Maelis's stall | Lift something | purse **+4**; toasts "Maelis: Put that back! I saw you!", "Maelis: Watch! Watch, over here!" |
| 18:18 | stall | stand 12 s real (about 10 in-game min) | nobody came |
| 18:20 | tithe granary | Set the thatch alight | **grain 3 -> 48** on the same minute; a map pin added |
| 18:30 | granary | stand 12 s | toast "A proclamation is nailed to the notice board: **Curfew**" ("Curfew at dusk by order of Yvain of Keliford. Anyone found out will be taken to the watch-house.") |
| 18:37 | Ser Aldric | attack held x4 | no visible change (whether a hit landed was not measured) |
| 18:55 | behind the Flagon | E | "Whoever deals here comes after dark." only "Wait in the alley until dark" (it was 18:55, after dusk) |
| 19:15 | U (Crime) | | "Warrants & Shadow Ledger / ▲ wanted · Bounty 120 / Crown Watch · 120 coin" |
| 19:32 | the assize | Plead guilty | "Ser Aldric of Belorgard hears **0 eyewitnesses and 0 who heard it said**. Verdict: guilty, a fine. You pay 120 coppers." |
| 19:49 | south road | ran 148 m out of town and back | nothing followed, nothing changed |

Sample +1 h: purse 429 (+204: the loan and the theft), grain 48, 5 toasts.

### "+5 h" (really +13 h) and +30 h

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 20:22 -> 07:00 | Flagon | sleep | 660 min. Morning toasts: "Captain Torwald Reed of the watch is asking after you.", "A proclamation is nailed to the notice board: **Famine: rationing**" |
| 07:07 | granary | E | "Blackened posts stand over a floor of ash." both choices off |
| 07:09 | stall | E | "The stall is still shuttered. Its keeper opens it at half past seven." |
| 07:12 | F5/F9 | | came back as saved |
| 07:17 | Flagon door | E (to rest) | **the arrest card** instead of the room: "Stop right there, Friend! You're wanted for theft." Pay 22 / Go quietly / Resist |
| 07:21 / 07:24 / 15:30 | the watch | Resist, three times | toasts "Oh, you'll regret that.", "Resisting! To arms!", "Grab them! Nobody hits a watchman twice!" - **purse, hp, wanted, fines all unchanged; the next press at the Flagon sleeps 8 h as normal** |
| 23:31 -> 07:00 | Flagon | sleep x2 | 8 h each; nothing else asked |
| +37 h | wanted post | E | the usurper's party "about 13; they are rising" (was 12) |
| +37 h | Ser Aldric (the town's lord's man) | attack held x12 | "no visible change", hp 100, the valley alive, nobody came in 10 s |

Sample +30 h (at +37 h): purse 261 (the loan still owed; 7-day term not reached), grain 47-48 for the whole day after
the fire, 0 quests, standing 0, stuck 0.

### Chaos findings

1. **Resisting arrest costs nothing.** (broken / exploit) Three "Resist" clicks: three angry toasts and no change:
   purse 297 -> 297, hp 100, no fight, no chase that reached the player, and the very next E at the Flagon slept 8 h.
   The watch comes back each morning with the same 22-copper fine.
2. **Burning the granary is never charged.** (broken) The arson tripled the town's misery (grain 3 -> 48 for 37 h,
   a curfew, "Famine: rationing"), but the only charge the watch ever named was "wanted for theft" (fine 22 coppers).
3. **Paying at the assize does not clear the warrant.** (broken) Pleaded guilty at 19:32 and paid the 120-copper fine
   ("Verdict: guilty, a fine. You pay 120 coppers."); next morning "You're wanted for theft" again (fine 22).
4. **Guilty on no evidence.** (dull/bug) "hears 0 eyewitnesses and 0 who heard it said. Verdict: guilty" - pleading
   guilty is a confession, so this is legal, but the line reads as a verdict on nothing.
5. **The watch is slow and only at doors.** (dull) In five 10-15 s waits (about 10-15 in-game minutes each) right
   after a theft, an arson and an assault, nobody came. The arrest happened only the next morning, triggered by
   pressing E at the Flagon. The curfew ("Anyone found out will be taken to the watch-house") was broken every night
   with no consequence.
6. **The world answers the arson.** (good) Curfew proclamation within 10 minutes, "Famine: rationing" by morning,
   "Captain Torwald Reed of the watch is asking after you.", the granary card shows ash. Grain stays at 47-48 (the
   price board does move for a deed, unlike trade).
7. **Two records of the law disagree.** (unclear) The Crime screen (U) shows "▲ wanted · Bounty 120"; the session's
   player state (`ValleySurfaces.player_state().wanted/bounty`, read by the driver) stayed `false / 0` throughout.
   Whichever is the truth, one of them is dead data.
8. **Theft pays 4 coppers.** (dull) "Lift something" gave +4; the crime then cost 120 at the assize.
9. **The fence is closed until "dark", and 18:55 after dusk is not dark.** (dull) Only "Wait in the alley until dark".
   The fence, the disguise and the lock-up were **not reached** (the player was never jailed: resisting was free).
10. **Attacking townsfolk does nothing visible.** (unreached / possibly broken) 16 held attack presses at Ser Aldric
    from about a metre: no toast, no witness line, no fight, hp 100. Hits were not measured, so this may be a driver
    gap (facing, mouse capture "the click that took the cursor back is not an attack", `player_controller.gd:1060`).
11. **Loan default and permadeath were not reached** within 30 h (the loan's term is 7 days; permadeath is off by
    default and the player never fell).

---

## Across the three players

| Measure (per 10 in-game minutes while awake) | Trader | Lord | Chaos |
| --- | --- | --- | --- |
| Toasts | 0-6 (first 10 min: 3) | 0-5 | 0-1 |
| Keys pressed | 1-17 | 0-10 | 0-5 |
| Panels opened | 0-10 | 0-5 | 0-3 |
| Distinct prompts | 0-10 | 0-3 | 0-3 |
| New words/terms | 79 in the first 10 min, then 0-25 | 48 first, then 0-24 | 34 first, then 0-22 |
| Open quests | 0 throughout (none taken) | 0 | 0 |
| Markers (map pins) | 8 -> 9 | 8 | 8 -> 9 |
| SCRIPT ERROR lines | 0 | 0 (one WARNING: the save) | 0 |
| Esc left a panel open | 0 | 0 | 0 (run 2) |

Cross-cutting findings:

1. **No wait key in the walked valley; sleep is the only clock.** (dull) See "Clock and sampling". Every player's
   "+5 h" is +13 h.
2. **Sleep is unlimited and cheap** (12 coppers a night, 8 h by day, any hour). (too much)
3. **"[E] Look" on the things that matter most** (fast travel, the map table). (dull)
4. **A toast can still be lost**: "(+1 more not read)" on waking (lord, chaos) - two toasts came in one frame and
   the driver could read only the top of the stack. (minor)
5. **Nothing runs away.** No exploit made money: trade had no loop, theft paid 4, the bench paid 12, the loan is a
   loan. The purse only fell for all three over 37 h (1875 -> 1678, 4075 -> 4005, 225 -> 261 with an unpaid loan).
6. **Reached by code only:** nothing the players needed had to be called as code except walking/facing (teleport-walk)
   and the survey; every verb above was a key or a click.
7. **Not reached by any player here** (say so, do not assume): crafting an item and selling it, fishing/farming/quarry
   output, a caravan met on the road, a road encounter, sieges, war, plots, a lock-up stay, the fence, a disguise,
   loan default, death and permadeath, the counting house's interest.

---

# Round 2 (same day, merged tree `claude/cloud-z-all` taken in first; no native or schema change came with it)

New drivers: `qa_play_trader3.gd` (the profit loop, repeated), `qa_play_lord2.gd` (war first), `qa_play_lord3.gd`
(a war band census; user args `-- war f5`), `qa_play_chaos2.gd` (loan default, fence, lock-up, attack key, a fall).
`qa_play_trader2.gd` was run as written. Same seed (11), same preset, same honesty table as round 1: walking is the
teleport-walk, facing is set, every verb is E / a key / a clicked choice. Two things are **not** player acts and
are marked where used: `qa_play_lord3.gd` listens to the band's `member_left` signal, and `qa_play_chaos2.gd` reads
`ValleyLaw` and the encounters' hit counter to see whether a blow landed.

## R2.1 The TRADER: making, the land, the price board

### Timeline (trader2 then trader3, both from New Journey; Eastgate Cottage bought, one night slept there)

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| d1997 07:01 | a stall | E | "The stall is still shuttered. Its keeper opens it at half past seven." (no grain bought: the driver was early) |
| 07:11 | forge | Buy, Forge a knife, Sell | buy **-173** ("a bar of iron and a sack of charcoal"); notice "You made Iron Knife: sound work, worth about 45 copper **(the materials cost 40)**"; sell **+72** |
| 07:18 | yard kitchen | Buy, Cook a pot of stew, Sell | -31, "worth about 37 copper (the materials cost 28)", **+59** |
| 07:22 | wise-woman's bench | Buy, Brew, Sell | -21, "Healing draught (water): rough work, worth about 11 (the materials cost 12)", +18 |
| 07:39 | mill race | Buy a rod (12), Cast (20 min) | toll 3 coin on the bridge; "You land Brook Trout (1.3 kg)" |
| 08:31 | produce buyer | Sell 1 Meat and Fish | +19 |
| 08:45-10:15 | quarry | Buy a pick (30), Work the face x2 (45 min each) | stone 2, iron 1 |
| 10:29 | produce buyer | Sell 2 Stone at 47, 1 Iron at 82 | **+176**; price board stone 63->59, iron 109->106 |
| 10:34-10:35 | forge x3 | buy/make/sell | sells **72 -> 53 -> 42**, then "(off) Sell the smith your Iron Knife (35 copper)", hint "Fair worth 45; the town pays x0.78; **3 sold here today of 3**"; buy "(off)": "From the smith's own store: 0 more today". Forge loop x10: purse 1749 -> 1337 (**-412**) |
| trader3 d1997 07:05 | kitchen x10 | buy/make/sell | gains **+28, +14, +5**, then **-31** (bought, cannot sell: 3 a day), then everything off |
| 07:21-09:36 | quarry | Work the face x4 | "The face gives 2 blocks of stone." x3, 4th: "You are too winded for that. Catch your breath first." |
| 09:50 | produce buyer | Sell 6 Stone | **+282**, stone 63->51; toast "Stone is cheap at Belorgard's market today: the stalls are full of it." |
| 10:05-12:34 | quarry, buyer | 3 digs, sell 6 | +228, stone 51->44 |
| 12:49-18:02 | quarry | 8 digs | "The loose stone is all taken. The face wants a day or two of weather before it gives more." x6, nothing |
| 18:14-21:07 | mill race | 8 casts (20 min each) | 4 fish, 4 "Nothing bites."; sold 4 for **+76**, meat_fish 25->22, "Meat & Fish is cheap ... today" |
| 21:08 | a stall | E | "The stall is shut for the day." |
| d1998 07:00 | home | sleep | board recovers overnight: **stone 44->62, meat_fish 22->26** |
| 07:05 | kitchen x4 | | +13, +4, **-2**, -30 (the stew sells lower than yesterday: the glut is still on) |
| 07:20-09:49 | quarry, buyer | 3 digs + sell | the face gives again (**next morning**, not "a day or two"): +202 |

Purse: 1875 -> 1675 (house) -> **2419** at +39h49 (trader3). Profit per in-game day, best route: quarry about
+500 on day 1, +200 on day 2; kitchen +47 a day at most; fish about +10 an hour; forge and bench lose.

### Trader findings, round 2

R2-T1. **There is a profit loop, and it is bounded.** (good) The quarry and the yard kitchen earn; every earner has
three limits that a player meets in one morning: a stock (the quarry face empties after about 12 blocks: "The loose
stone is all taken"), the body ("You are too winded for that"), and a sale cap or glut (kitchen and forge: "3 sold
here today of 3", `valley_craft_stations.gd:188`; land goods: the buyer's glut, `n/valley_land.gd:1156-1176`).
The price recovers overnight. Roughly +2.3x the starting purse in a week of quarrying: not runaway.
R2-T2. **The price board moves with what the player sells.** (good; refutes round 1 finding 4 for land goods)
Stone 63 -> 59 -> 51 -> 44 as the trader sold 2, 6, 6 blocks; meat_fish 25 -> 22 after 4 fish; with a toast
"Stone is cheap at Belorgard's market today: the stalls are full of it." and a journal page. Grain still never
moved (no grain was sold; the stalls were shut at 07:01 and 21:08).
R2-T3. **The forge always loses, and its card says otherwise.** (broken) Materials cost **173** (iron and charcoal
at the board's price), the knife is "worth about 45 copper (**the materials cost 40**)" and sells for 72 at best:
-101 a knife, -412 over the forge loop. The "materials cost" in the notice is not what the player paid
(`valley_craft_stations.gd:331-333` prints `cost_cp`, the recipe's own figure). The bench loses too (-21 / +18).
A merchant who tries the trade the town's biggest building offers is punished for it, and told he made a profit.
R2-T4. **Making takes no time.** (too much / odd) Buy, make and sell at the forge or kitchen all happen inside the
same in-game minute (07:18, 10:34-10:35), while a cast is 20 minutes and a dig 45. The deep mode (hands-on) was
not tried.
R2-T5. **The quarry's words and its refill disagree.** (dull) "The face wants a day or two of weather" at 13:34;
it gives again at 08:05 the next morning.
R2-T6. **The cap is per station per day and silent until hit.** (dull) The 4th stew is bought (-31) before the card
says sell is off; the buy stays enabled after the 3rd sale ("buy" on, "sell" off: a trap). trader3 lost 31 twice.

## R2.2 The LORD: war first

### Timeline (lord2, from New Journey -> "Rule a Realm"; Yvain of Keliford, ruler)

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| d1996 18:06 | war-council table | Realm decrees | all on except "Seek peace" ("The realm is at peace."); **7 "Declare war on ..." choices** (Corobrook, Ithendor, Asharven, Ularic, Dunaegard, Morawick, Halunias) |
| 18:07 | table | Declare war on the Kingdom of Corobrook | toast "Decree: Yvain of Keliford takes the Empire of Caeliabrook to war against the Kingdom of Corobrook"; realm `wars 1`, directive `declare_war, days_left 180` |
| 18:07 | table | Realm decrees again | **every decree off**, each "The realm already follows a decree." - including "Muster the levies" and "Seek peace" |
| 18:07 | anywhere | F5, F9 | "The journey could not be saved." / "There is no quick save to go back to."; stderr `quick save failed: Chronicle snapshot invalid: unknown chunk 'DIRV' is not OPTIONAL; refusing (15.1)` (`living_valley.gd:3112`) |
| 18:07 | | (toast) | "A proclamation is nailed to the notice board: Siege orders" |
| 18:16-18:21 | yard muster, Bram, sellswords' camp | Hire x2 (40 each), Take Bram on, Contract 3 swords for 3 days (60) | band 6: "The Grey Lances join your war band: 3 swords until the dawn of day 1999." |
| 18:20 | yard muster | look for "March with the levy" | **not offered** (the realm has `army 0, army_troops 0`: no host to march with) |
| 18:30 | table | Plots | every choice off: "**You rule here. Nobody plots against themselves.**" (start a plot against Yvain; back Maud / Brana / Fulk / Jory) |
| 18:35 | notice board | E | "Proclamation: Able-bodied folk report to the watch-house for drill." |
| d1997 07:00 | Flagon | sleep | toast "War with the Kingdom of Corobrook"; dawn wages paid automatically: wage log `paid 36` |
| 07:08 | yard muster | E | band 6 of 6 ("Your war band is full (6)"); **no "Pay the wages" choice** (nothing owed: wages are taken at dawn) |
| 07:18 | F5 | | fails again, same line |
| 15:19 | Flagon (slept 8 h by day) | | **band 0**; wage log unchanged (no desertion recorded); the Grey Lances' contract ran to day 1999 |
| +21 h .. +54 h | table, muster, F5 every 8 h | | decrees all off (days_left 180 -> 178), `army 0`, no march, no battle, no siege; **realm treasury 25830 in every sample**; every F5 fails |

### Band census (lord3, the `member_left` signal listened to)

- No decree, no F5: hired the same six; three sleeps at the Flagon (18:07 -> d1997 23:12): **all six still there**,
  `losses 0 deserted 0`, no `member_left` at all.
- War declared first, then a (failing) F5 after the first sleep, **no F9**: all six still there after three sleeps.
- So neither the decree nor the failed save empties the band. What lord2 (and round 1's lord) did and lord3 did not:
  **F9 with no quick save on disk** ("There is no quick save to go back to.").

### Lord findings, round 2

R2-L1. **Confirmed: after any decree the game cannot be saved.** (broken, severe) War this time, not taxes: the very
first F5 after the war decree fails, and so does every F5 for 54 in-game hours. Cause confirmed in code:
`chronicle/src/save.cpp:251` writes a `DIRV` chunk whenever a directive is active (`{"DIRV", 1, ..., true, true}`,
"absent while empty", `save.cpp:263-265`); `game/core/save_game.gd:55-81` (`REGISTRY_LIST`) has no `DIRV` row, so
`save_game.gd:818-822` refuses it as an unknown contract chunk. The trader's and chaos-maker's F5 (no decree) work.
R2-L2. **Confirmed: one decree locks every decree for 180 days - and war locks the levy.** (broken for play)
`chronicle/src/players.cpp:711` `if (w.directive_of(fid)) return DR_ACTIVE; // one active directive per realm`;
the length is the world knob `politics.directive_days` (default 180, range 30-1080, `data/config/schema.json:6108`).
Declaring war first is worse than taxing first: "Muster the levies" is refused with "The realm already follows a
decree", the realm keeps `army 0, army_troops 0`, and "Seek peace" is also locked. A ruler at war cannot raise a
host or make peace for half a year.
R2-L3. **War declared, then nothing.** (broken / unreachable) In 54 hours after the declaration: no host, no march
("March with the levy" needs the realm's army, `combat/warband/valley_war_band.gd:1309-1335`), no battle
(`ValleyBattle.is_active()` false in every sample), no siege, nothing on the map table but the locked decrees.
The world answers only with notices ("Siege orders", "War with the Kingdom of Corobrook", "report to the
watch-house for drill"). The treasury reads 25830 at every sample (taxes do not visibly arrive either).
R2-L4. **A failed quick load (F9) dismisses the whole war band, silently.** (broken) lord2: band 6 at 07:08, F5 fails
(DIRV) and F9 says "There is no quick save to go back to." at 07:18; at the next look (15:19) the band is 0, with no
desertion in the wage log and a sellsword contract that ran to day 1999. lord3 without F9 (with and without the war
decree and the failed F5) keeps all six through three sleeps. Cause in code: `ValleySession.load_valley`
(`scenes/valley/valley_session.gd:2925`) calls `WarBandSave.begin_load` before the file is opened, which clears every
slot's band (`combat/warband/war_band_save.gd:46-49`, `band.slot_from_dict(s, {})`); the failure path's rollback
(`valley_session.gd:3040-3071`) restores many subsystems from the pre-load snapshot but not the band. With R2-L1 a
ruler hits this every time: the save fails, so the load fails, so the band is gone. **This explains round 1 lord
finding 5**, and corrects part of it: at 07:08 round 1 the muster card listed only "Send Sister Maren home" because the
card offers a dismiss row for the *last* living member only (`valley_war_band.gd:1288-1293`), not because Hild and
Bram had left; the band emptied after round 1's F5+F9 at 08:07.
R2-L5. **Wages: no player path, and none needed.** (dull) Wages are taken at dawn from the purse ("paid 36" on
day 1997); "Pay the wages you owe" (`valley_war_band.gd:1297-1300`) appears only when the purse was short. With
4000 coin it never shows. A ruler never pays his band from the realm's treasury.
R2-L6. **The plots page is dead for the ruler and for a commoner.** (dull) Ruler: every row off, "You rule here.
Nobody plots against themselves." Commoner (chaos2, 18:59): "(off) Start a plot against Yvain of Keliford" and four
"(off) Back X for the seat" - no row was ever enabled for either player.

## R2.3 The CHAOS-MAKER, part 2

### Timeline (chaos2, from New Journey -> "The Open World"; purse 225)

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| d1996 18:06 | counting house | Borrow 200 for 7 days | purse 225 -> 425; loan #40001 |
| 18:08 | Maelis's stall | Lift something | +4; "Maelis: Put that back! I saw you!"; `ValleyLaw` heat 0.2, 1 stolen good |
| 18:11-18:22 | by Maelis, Watchman Jory Wick, Ser Aldric | attack held x6, x4, x4 (8 frames each) | **no blow landed** (encounters' hit counter 0), hp 100, no charge, no toast but Maelis's "Watch! Watch, over here!" |
| 18:22 | behind the Flagon | E | "Whoever deals here comes after dark." -> **Wait in the alley until dark** (a 37-minute wait) -> "Dusk settles over the alley. A hooded man steps out of a doorway." |
| 18:59 | the hooded man | Sell stolen goods / Buy a hood and coat / Ask for work | +10 for the goods; -150 for the disguise ("The hood comes down over your brow"); a job: "Take this to the village well and leave it under the bucket ledge. Come back and I'll pay you 20." (one choice a visit: the card closes after each) |
| 18:59 | the map table | Plots | every choice off (R2-L6) |
| d1997 07:00 | Flagon | E | slept 13 h; "Captain Torwald Reed of the watch is asking after you."; charge **Theft (16)**; no arrest card |
| 07:03 | the assize | Plead not guilty | "Ser Aldric of Belorgard hears 1 eyewitness and 6 who heard it said. Verdict: guilty, **time in the cells**." 48 hours; the hood is gone |
| 07:03 | anywhere | E | the lock-up's card ("Stout posts and a barred gate ... You were sentenced by the assize."); a walk to the Flagon is pulled back to the pen |
| 07:03 -> 08:03 | lock-up | Wait an hour | 47 h left |
| 08:03 -> d1999 07:03 | lock-up | Sit out the rest (47 hours) | "Time served. Here's your things." **0 things back in your pack.** Then a stale toast: "An hour passes. 47 hours left." |
| d1999 15:12 .. d2004 07:00 | Flagon | sleep x15 (8 h each, 12 coppers each) | purse 277 -> 97 |
| **d2004 07:00** | | (dawn) | "**Your loan at Belorgard is in default: 243 cp posted on your name.**" fine `{jurisdiction counting_house, amount 243, reason "loan #40001 in default"}` |
| d2004 15:00, 23:00 | Flagon | sleep | the same default toast twice more |
| d2005 07:05 | counting house | E | no repay choice; "Borrow" off; deposit 50 still on |
| 07:07 | U (Crime) | | "**✓ clear of the law · Bounty 0** ... Your writ is clean: no bounty stands against you in any jurisdiction." while the session's own record says `bounty 243, fines 1` |
| 07:07 | F5/F9 | | "Journey saved." / "Journey restored." (no decree in this world) |
| 07:30 | the bandits' camp (-42, 172), 201 m out | stood still | downed by 07:57; no card, no robbery (purse 61 -> 61), no capture; 07:59 "You get back on your feet." |

### Chaos findings, round 2

R2-C1. **A townsperson cannot be hit; the game says nothing.** (unreachable, by design or not) The player's blows
resolve only against the valley's combat encounters (the training-yard duelist, bandits, wolves, battle soldiers):
`living_valley.gd:1644-1652` `_melee_foes()` returns the dungeon's, the wilds' or `combat_encounters`. Residents are
not in it. 14 held attacks at Maelis, the watchman and Ser Aldric (the talking one) landed nothing; no crime, no
reaction. Attacking townsfolk is not a verb in the walked town (the inn's brawl, `inn/inn_npc.gd`, is the only one).
R2-C2. **Loan default works, late and toothless.** (good / dull) The 7-day loan (d1996 18:06) is posted as a
243-copper fine at dawn of d2004 (half a day after the term), with a toast that then repeats on the next two wakes.
After that: no collector, no watch, no arrest for a day; the counting house simply stops offering a loan.
R2-C3. **The Crime screen and the session disagree - again, the other way round.** (broken) Round 1: the screen said
"wanted · Bounty 120" while the session said 0. Round 2: the session holds `bounty 243, fines 1` (the default) and
the screen says "clear of the law · Bounty 0". The loan-default fine is not on the screen the player reads.
R2-C4. **The lock-up holds, and sitting it out is one click for 47 hours.** (good / too much) Pleading not guilty with
1 eyewitness gave 48 hours; the body is kept in the pen; "Sit out the rest" jumps two days. "0 things back in your
pack" is shown when nothing was taken (odd wording). A toast from the wait ("An hour passes. 47 hours left.")
arrives after the release.
R2-C5. **The fence is reachable and works.** (good; corrects round 1 finding 9) He keeps 19:00-05:00
(`scenes/valley/valley_law_life.gd:20-21`); round 1 came at 18:55, which is before his hour, not "after dusk". The
alley's "Wait in the alley until dark" is itself a wait (`valley_law_life.gd:264`): round 1's cross-cutting finding 1
("no way to wait except sleeping") is wrong for the alley. Theft pays 4 + the fence 10.
R2-C6. **The disguise is lost at the assize and does nothing at the door.** (unclear) The theft was done undisguised;
the hood was bought after. The arrest card never came in chaos2 (the morning E at the Flagon slept). After the
trial `disguised` is false.
R2-C7. **A fall in the bandits' camp costs nothing.** (broken against its own rule) Downed and up again in two
minutes; purse 61 -> 61, nothing taken, no capture, no rescue, no card. The rules promise "robbed, in debt, captured
or rescued" (`data/config/schema.json` `combat.defeat_outcomes`; `game/scenes/valley/valley_defeat.gd:16`). Not
seen here.
R2-C8. **Permadeath: the setting's two descriptions disagree.** (broken words) The knob `combat.permadeath` is shown
in New Journey's world rules as "**Ironman saves**" with the hint "On, your journey keeps a single save ... **Defeat
still leaves you robbed, in debt, captured or rescued.**" (`scenes/menu/schema_config.gd:1670,1704`), but the code
kills the player at 0 hp when it is on (`actors/player/rig_actor.gd:1700-1703`: `die(push)` and a KILL deed) and
the schema says "On: death ends the character." Not run in game (one more 10-minute boot through Advanced; out of
time).

## Round 2: what round 1 got wrong

- Round 1 trader finding 4 ("the price board does not move"): **wrong for land goods** (R2-T2). It holds for grain.
- Round 1 chaos finding 9 ("18:55 after dusk is not dark"): the fence's hour is 19:00; 18:55 is before it (R2-C5).
- Round 1 lord finding 5 ("the band dissolves overnight"): it dissolves on a failed F9, not overnight (R2-L4).
- Round 1 cross-cutting 1 ("no way to wait except sleeping"): the alley has a wait until dusk, the lock-up an hour
  wait (R2-C4, R2-C5). The valley at large still has none.

## Round 2: still not reached

A battle, a march, a siege (blocked by R2-L2/L3); a plot of any kind (R2-L6); permadeath in game (R2-C8); the
fence's job paid (the parcel was not carried to the well); the deep (hands-on) craft mode; a caravan or road
encounter.

---

# Round 3 (AUDIT_2 replay on cloud-z-all c43a2c12, 2026-12-22)

Independent QA, same seed (11), same preset (Old Empire), same three people from Title -> New Journey by button
clicks. Two trees, because Z merged the rest of the repairs while this round ran:

| Tree | What it has | Runs on it |
| --- | --- | --- |
| **T1** = `claude/cloud-qa-play2` at `ffe235a3` = cloud-z-all **c43a2c12** + QA drivers | lead fix-directive-save, W fix-trade, W fix-ruler, Z fix-e-rule, X fix-forge, N fix-barrel-dog, Z fix-band-load, Z fix-first-hour, Y fix-places | `qa_play_trader4`, `qa_play_lord4`, `qa_play_lord5`, `qa_play_chaos3` (logged as chaos3/T1) |
| **T2** = `claude/cloud-qa-play2` at `f671d9a0` = cloud-z-all **8ad22a4b** + QA drivers (native unchanged, re-imported) | T1 + X fix-crime, N fix-time, X fix-defeat, X fix-companions, X fix-factions, N fix-healer, N fix-land-market | `qa_play_chaos3` (partial, to the lock-up), `qa_play_chaos4`, `qa_play_erule`, `qa_play_erule2`, `qa_play_trader5` |

Items 1, 5 and 6 were graded on T1; nothing that W's or the lead's repairs touch changed between T1 and T2 except
N fix-land-market (the market). That is why trader5 (the arbitrage loop) was run again on T2. Items 3, 8 and 9 were
graded on T2.

## R3.0 Driver changes, and how much was walked by keys

- `run_to` (commit b1493c9d) walks by keys first: W held (`move_forward`) and Shift (`sprint`) through `Input`, the camera
  turned toward the goal. Only where progress stops for 3 s does the old stand-along-a-line step carry the body the
  rest. Each such case is counted in `walk_stats` and `stuck_spots`. It works: no run was made impossibly slow.
  But the straight-line key walk has no pathing, so it runs into houses and stalls.

  | Run | walks | by keys (m) | walks that stuck and were stepped | stepped (m) |
  | --- | --- | --- | --- | --- |
  | trader4 (T1) | 78 | 1272 | 21 | 407 |
  | lord4 (T1) | 33 | 436 | 24 | 736 |
  | lord5 (T1) | 13 | 289 | 7 | 303 |
  | chaos3 (T1) | 41 | 149 | 15 | 861 (the 202 m run to the bandits' camp, the lock-up) |
  | erule2 (T2) | 6 | 133 | 2 | 28 |
  | **all** | **171** | **2279** | **69** | **2335** |

  About half the distance was stepped (not a player act). The stuck spots are spread over the whole town (top cells:
  (55,-10) 7, (10,-15) 6, (20,15) 5, (-5,-5) 5, (-25,-15) 5). That is the driver steering in a straight line, not a
  game fault: a player steers round a stall.
- The survey still stands the body on a 2.5 m grid (a map, not a player act). The E-rule grid (`qa_play_erule`) stands
  the body on a 5 m grid and presses E as a real key event at each spot. The standing is not a player act; the key
  is a player act.
- `sleep_flagon` now stands 1-3 m out of the Flagon's door, where the HUD says "Rest at the Tavern". The old 5-6.5 m
  spot is now silent (the E rule). On T2 the driver logs the inn's question card, then answers it (`LJ.answer_inn`:
  by day "until dusk", then "sleep").
- New helpers: `hud_prompt()` (the words the player sees, `ValleyHUD.prompt_text` when visible), `e_probe` (one E,
  measured: clock, purse, modal, card, toasts), `find_prompt` (walk round by keys until the HUD shows a word), and
  `wait_until_hour` (stand still). `close_all`'s fallbacks (Esc sent to `_unhandled_input`, a card closed by code) are
  now counted in `not_player_acts`: **0 in every run**.
- Reading `ValleyLaw`, the realm policy, the war band's `member_left` signal and the stall positions is not a player
  act. It is used to log, never to act.
- Time to load: **boot (Begin Journey to the valley) 52-93 s; F9 36-78 s** (10 loads: 36, 40, 49, 51, 52, 53, 54,
  55, 60, 78 s). Headless on a shared 4-core box with another QA agent's Godot running. Measure again on the PC.
- SCRIPT ERROR: 0 in every game run. Exception: erule run 1, which had 2 from my own driver (a toast read twice,
  `qa_play_erule.gd:161`), fixed and rerun. Crashes: none. Stuck modals: none (`notes` empty).

## R3.1 The TRADER (T1 `qa_play_trader4`, +68 h 43 min reached; T2 `qa_play_trader5`, the arbitrage loop)

Boot: Ivo of Dunilbrook (merchant), purse 1875, **pack cloth 6, iron 4, luxury 2** (round 1-2: empty).

| Time (+elapsed) | Place | Action | Result |
| --- | --- | --- | --- |
| d1996 18:00 (+0h00) | square | arrive; K, J | pack cloth 6 iron 4 luxury 2; panels open and close with Esc |
| 18:07-18:27 | the 5 stalls | E at each | **1 of 5 open** (Maelis's); 4: "The stall is shut for the day. Its keeper is at the Flagon; it opens again in the morning." (HUD "[E] Look over the stall") |
| 18:30 | Maelis's stall | Sell cloth x2 | card "Sell Cloth for 72 coin" -> **+72**, board cloth buy 96->93 sell 72->69; then +69, 93->90 |
| 18:40 | wayfarers' waystone | E ("[E] Read the wayfarers' waystone") | trips with a price line in the hint: "Word from there: iron fetches 84 cp a unit (here 84)" (Zanigard), "cloth 71 (here 72)" (Wilimere), "luxury goods 240 (here 236)" (Uloholt) |
| 18:48 -> d1997 00:54 | smithy | E under "[E] Work at the Smithy" | **clock +360, +26**, "You put in a 6-hour shift at the forge."; E again: +0 clock, +0 coin, "You have worked your shift today. The smith has work again after dawn (06:00)." (HUD now "...: worked today, again after dawn (06:00)") |
| 00:59 | yard kitchen | buy, make, sell x2 | -31 +59 (+28), -31 +45 (+14): **still no time passes** (all at 00:59) |
| 00:59 -> 07:00 | Flagon | E under "Rest at the Tavern" | slept 420 min, -12 |
| d1997 08:18 | the 5 stalls | E at each | **5 of 5 open** |
| 08:20 | Dain's stall | read | "Buy Meat and Fish for 25", "Buy Cloth for 90", "Sell Cloth for 67", "Sell Iron for 82", "Sell Luxury Goods for 240", steal, wares |
| 08:20-08:21 | Dain's stall | Sell cloth x3 | 67, 65, 63; board cloth 90->87->84->82; toast "Cloth is cheap at Belorgard's market today: the stalls are full of it." |
| 08:21-08:23 | Dain's stall | buy then sell meat & fish x5 | -6, -7, -6, -6, -5: **purse 2267 -> 2237 (-30)**, a loss each round |
| 08:31 -> 14:31 | smithy | the shift, E x2 | +26 and 6 h; second press refused |
| 14:53 / 15:48 | the 5 stalls | E at each | **4 of 5** each time; Harl's: "Nobody minds the stall just now. Its keeper is about the square" |
| 15:48 | anywhere | F5, F9 | "came back as saved" (F9 55 s) |
| 15:57 -> 18:00 | waystone | trip to Wilimere ("iron 84 there, here 82") | "You reach Wilimere." at **the same coordinates as Belorgard's waystone** (-53, -2) |
| 18:23 | Wilimere's stalls | E at each | 2 of 5 open, then shut 4 min later; **the keepers are Belorgard's (Harl's, Maelis's Stall)**; nothing sold |
| 19:59 | Wilimere's waystone | read | all three trips quote the same line: "Word from there: luxury goods fetches 240 cp a unit (here 56)" |
| 19:59 -> 22:01 | waystone | trip to Belorgard | "You reach Belorgard." (clock +2 h for a "3.5 h" road) |
| d1998 07:00 | Flagon | sleep | board recovered overnight: cloth 82->96, meat_fish 21->26; "The market has taken up the slack" |
| 08:21-08:22 | Dain's stall | sell cloth 1, iron 2, luxury 2 | 67; 82, 79; **239, 232** (luxury board 319->309->300) |
| 08:31 -> 14:30 | smithy, kitchen | shift, a stew | +26; +27 |
| 14:46 -> 22:46 | Flagon | E | **slept 480 min by day** (T1 has no N fix-time: one sleep a night not enforced) |
| d1999 08:22 | Dain's stall | sell iron x2 | 81, 78; stock gone |
| 14:31-14:43 | smithy, kitchen | shift, a stew | +27, +29 |

Purse by morning: d1996 18:00 **1875** -> d1997 07:00 **2072** -> d1998 07:00 **2251** -> d1999 07:00 **2991** -> d1999
14:43 **3206**. Of the +1331 in 68 h, **about +1190 is the starting stock sold** (cloth 6, iron 4, luxury 2 at the
board), and the rest is labour: forge +26-27 a day (once a day, 6 h) and the kitchen +14-29 a stew (3 a day, no time).
Nights cost 12. Buying at a stall and selling back loses 5-7 a round (the spread is about 25 %).

### Trader findings, round 3

R3-T1. **The merchant starts with goods.** (good) Cloth 6, iron 4, luxury 2; every stall's card buys what is in the
pack at the board's sell price and sells its own line.
R3-T2. **Stalls keep daylight hours and are staffed.** (good) 5 of 5 at 08:18 (two mornings), 4 of 5 at 14:53 and
15:48 (Harl's "about the square"), 1 of 5 at 18:07, 0 of 5 at 23:05 ("shuttered and its awning tied down. Its
keeper has gone home to sleep").
R3-T3. **Selling moves the board, and it recovers overnight.** (good) Cloth 96 -> 82 in five sales, back to 96 next
morning with "The market has taken up the slack: Cloth fetches its price again."; luxury 319 -> 300 in two.
R3-T4. **The price is learnable before the trip, but the trip lands in a renamed Belorgard.** (broken, W/Y; item 2)
The waystone's hint gives a price there and here. "You reach Wilimere." puts the body at Belorgard's waystone
coordinates, with Belorgard's keepers (Harl, Maelis) behind the same five stalls, and Wilimere's board is a different
price list on the same town (luxury 74, stone 18, grain 22). Arriving at 18:00 after a 15:57 start, the stalls shut
within minutes of arrival: nothing could be sold away (2 of 5 open at 18:23, shut at 18:27). The return "3.5 h" road
took 2 h (19:59 -> 22:01).
R3-T5. **The waystone's "here" price is the base, not the board.** (unclear, W) After two cloth sales (board sell 67)
the hint said "cloth fetches 71 cp a unit (here 72)". In Wilimere all three destinations' hints read the same line,
"luxury goods fetches 240 (here 56)": the hint names one good for every road.
R3-T6. **The forge shift takes six hours and is paid once a day.** (good: item 4 closed for the forge) +26/+27,
clock +360; the second and third press pay nothing, and the toast and the HUD say when there is work again. Smithing
rises a level a shift (40 -> 46 over four shifts) with a +2-3 skilled-hand bonus.
R3-T7. **The kitchen still makes in no time** (dull, X/W; not in the orders): buy, make, sell inside one minute.
+14 to +29 a stew, three a day. A bounded loop, not runaway.
R3-T8. **Trading for a living is not yet a living** (dull, W): after the starting stock is sold, a day of work earns
+26 (forge) + about +60 (three stews) - 12 (room) = **about +75 a day**, against 1875 at the start. Every buy-and-resell
at one stall loses. The only margin left is between towns, which R3-T4 makes hard to reach (see trader5 below).
R3-T9. **Time to load F9: 55 s** (headless).

## R3.2 The LORD (T1 `qa_play_lord4` to +54 h 35 min; `qa_play_lord5` war first, to +38 h)

Boot: Yvain of Keliford (ruler), purse 4075; realm: tax 1.7 %, treasury 25830, troops 0, no decree.

| Time (+elapsed) | Place | Action | Result |
| --- | --- | --- | --- |
| 18:01 (+0h01) | anywhere | O | "**You command the treasury of the Empire of Caeliabrook: 25830 coin, taxes at 1.7 in the hundred**" |
| 18:11 | map table | E: HUD "**[E] Study the map table: the band, decrees and plots**" | the decrees page: raise / lower taxes, muster, walls, 7 "Declare war on ..."; "Seek peace" off ("The realm is at peace.") |
| 18:12 | table | Raise the taxes | tax 1.66 % -> 2.49 %; toast "Decree: Yvain of Keliford raises the taxes ..." |
| 18:13 | anywhere | **F5, F9** | "Journey saved." / "Journey restored." (F9 52 s); **in force raise_taxes (180 d) -> raise_taxes (180 d), tax 2.49 % -> 2.49 %** |
| 18:14 | table | Muster the levies | troops 0 -> 275, treasury 25830 -> 25280 (-550) |
| 18:14 | table | Raise the town walls | treasury 25280 -> 24280 (-1000); "orders the walls of Pellaemund raised" |
| 18:15 | table | Declare war on Corobrook | wars 0 -> 1; four decrees in force at once; the page: the four taken are off ("A decree of this kind already holds (180 days left)"), Lower the taxes, **Seek peace** and the six other wars stay on |
| 18:15 | table | Plots | "(off) **No plot against you has reached your ears**" and Back: no plot against himself, no claimant |
| 18:23 | the Hall | E | "The reeve finds your name in the realm's book: **Councillor** of the Empire"; Motion -> "Move: Fund Town Watch / Lower Market Tariff" |
| 18:33-18:50 | yard muster, Bram, Maren | hire Hild (40), two join, **Pay the band's wages ahead (42 copper for 7 days)** | band 3, paid ahead 42 |
| 18:50 | muster | March with the levy | "no visible change"; the row flips to "Stay" |
| 18:59 | court bench | E | the card offers only "leave" (the bench sits 07:00-18:00) |
| 19:05 | anywhere | F5, F9 | band 3, paid 42, all four decrees back (F9 49 s) |
| d1997 07:00 | Flagon | sleep | 720 min; band 3; paid ahead 42 -> 36 (wages taken at dawn) |
| 07:06-09:00 | court bench | case 1: Fine; case 2: Stocks | +12 coin, a journal line each; **each case takes an hour** |
| 09:07 | muster | pay ahead (6) | 42 again |
| 09:20 | F5, F9 | | everything back (F9 60 s) |
| 09:25 -> 17:25 | Flagon | E | **slept 480 min by day** (T1 has no N fix-time) |
| +23 h .. +54 h | muster, table, F5/F9 each morning | | band 3 kept through 5 sleeps and 7 loads; `member_left` never fired; treasury **24280 in every sample**; no battle, no siege |

lord5 (war first, no muster): Declare war on Corobrook: **troops 0 -> 183, treasury 25830 -> 25464 (-366)**. A
second war (Ithendor) at once: wars 1 -> 2, troops and treasury unchanged. March with the levy: no visible change.
Next morning, the notice board: "**28 of Belorgard's men and women marched with the levy of the Empire of
Caeliabrook (183 under arms of 8,442 souls, 2.2%): Clerk Rowan Ash, Mastersmith Orin Forge, Mistress Vela Loom and
25 others.**" Three nights: wars 2, troops 183, treasury 25464 throughout, no battle, nothing on the road.

### Lord findings, round 3

R3-L1. **A ruler saves after a decree, and the decree stands.** (good: item 1 closed) Raise the taxes, F5, F9:
"Journey saved." / "Journey restored.", the decree in force with 180 days, the tax rate unchanged. Seven F5/F9 over
54 h with four decrees and a war band, all came back. 0 "DIRV" lines.
R3-L2. **Several measures a season, each priced in words.** (good, half) Tax, levy, walls and war held together; each
kind is locked only for itself. The prices are words ("Price: the towns grow restless", "the treasury pays the
masons"); the muster cost 550 and the walls 1000 from the treasury, but the card did not say so before the click.
R3-L3. **Known at his hall, and he sees his treasury.** (good) Councillor, motions open; O names the treasury and the
rate.
R3-L4. **No plot against himself.** (good) "No plot against you has reached your ears"; no claimant rows.
R3-L5. **The war band is kept and can be paid.** (good) Pay ahead (42 for 7 days, 6 to top up), dawn wages taken from
it, the band through 5 sleeps and 7 F9s, no `member_left`.
R3-L6. **A declared war raises the host, and then nothing happens that a player can act on.** (half, W) The host is
called up at once (183, paid from the treasury) and the town reads who marched. But "March with the levy" only
flips to "Stay" (no toast, no change), and in 38-54 h of two wars there was no battle, no siege, no enemy on the road,
no peace offer. The treasury never moved after the first payment: **taxes do not visibly come in** (24280 for 54 h
at 2.5 %), and the host "kept by the treasury" costs nothing after the first day.
R3-L7. **Any number of wars at once.** (too much, W) After one declaration the six other "Declare war on ..." rows stay
open; two were declared in one minute with no extra cost and no change in the host.
R3-L8. **The levy takes the town's tradespeople by name** (good, but watch it, W/N): Mastersmith Orin Forge and Mistress
Vela Loom (a stall keeper) marched. Whether the forge and Vela's stall then go unmanned was not checked.
R3-L9. **The court bench costs an hour a case** (good) and is shut at 18:00, when every game starts.

## R3.3 The CHAOS-MAKER (T1 `qa_play_chaos3` to +237 h; T2 `qa_play_chaos3` to +30 h and `qa_play_chaos4` to +38 h)

### On T2 (8ad22a4b, X fix-crime merged): the graded run, chaos4

| Time (+elapsed) | Place | Action | Result |
| --- | --- | --- | --- |
| d1996 18:04 | Vela's stall (manned) | Lift something | **+7**; toasts "Vela: Thief! Stop, thief!", "Garren saw you."; **wanted, Theft 22 at once**; U: "▲ wanted · Bounty 22"; session wanted true, bounty 22 |
| 18:09 | the tithe granary | Set the thatch alight | grain 3 -> 48; "Garren: Bloody hell, somebody fetch the sergeant!"; no charge yet |
| 18:09 -> 19:12 | by the granary | stand still (79 s real, 59 in-game min) | **the watch comes**: card "Sergeant Garren Pike"; the record now **Theft 22, Arson 40** (bounty 62) |
| 19:13 | the arrest card | **Resist** | **hp 100 -> 85, bounty 62 -> 92, a new charge Assault (30)**; "You shove the guard off and he lands a blow. Resisting the watch is on the charge sheet now: the bounty on you is 92 coppers."; U: Bounty 92 |
| 19:16 | (3 s later) the watch again | **Pay** | **purse 232 -> 140 (-92); wanted false, bounty 0, no charges**; "Bloody hell, coin's cheaper than rope. Next time it's the cells."; U: "✓ clear of the law · Bounty 0" |
| 19:24 -> d1997 07:00 | Flagon | E under "Rest at the Tavern" | the inn asks ("A room for the night is 12 copper. You will sleep until first light (07:00)."); slept 720 min; hp 85 -> 100 |
| 07:04 | the assize | E | nothing to answer (no choices): the paid fine closed the case |
| 07:09 | Flagon | E | by day: "The rooms are made up for the night and let from dusk (18:00). It is 07:00." -> wait until dusk -> sleep |
| d1998 07:00-07:42 | Flagon, square | stand 60 s | nobody came: no arrest after the fine was paid |

chaos4 run 1 (the theft picked a shut stall, so the arson was the only deed): the granary burnt at 18:12 with no
toast from anyone. **Nobody came in 5 h 49 min of standing (240 + 180 s real), no charge, U "clear"**. Unwitnessed
arson is not a crime on the record.

chaos3 on T2 (to the lock-up): a theft at Maelis's stall ("Oh! Oh, they've taken it!", no one else named) was **not
charged until the next morning** (Theft 16, wanted true, U Bounty 16: the two records agree). The arson was never
on the sheet, yet the assize's confession read "**You confess to arson and theft** before Ser Aldric of Belorgard.
Verdict: guilty, time in the cells." At the Flagon while wanted: "The innkeeper looks past you to the door. 'The
watch is asking after you. No room here until that's settled.'" No arrest card came in 24 h of game time, because the
driver did not stand still for the watch after the deeds.

### On T1 (c43a2c12, before X fix-crime): chaos3 for comparison

Arson charged at once (Arson 120) on the law's record; U "▲ wanted · Bounty 120"; **session wanted false / bounty 0**
(two records, as round 1). The witnessed theft was charged next morning (Theft 16). No arrest card in 9 days (the
Flagon's E always slept). Plead guilty at the assize -> "time in the cells"; **an hour later a fresh "Arson (34)" was
on the sheet again, decaying 34 -> 28 -> 22 ... -> 4 over five days**. Lock-up "Sit out the rest" 47 h: "0 things
back in your pack" (unchanged). Loan default at d2004 07:00: "Your loan at Belorgard is in default: 243 cp posted
on your name", session bounty 243 / fines 1, **U "clear of the law · Bounty 0"**, no repay row at the counting house
(as round 2). Bandits' camp at +237 h: hp 100 after 60 s standing, no fall ("From up here you can see far across the
valley."): defeat not reached.

### Chaos findings, round 3

R3-C1. **Resisting costs.** (good: item 9) hp -15, bounty +30, an Assault charge; the warrant stands, and the watch is
back in 3 s.
R3-C2. **Paying clears the warrant everywhere.** (good: item 9) Pay 92 -> wanted false, bounty 0, no charges, U clear,
no arrest next morning, the assize has nothing to hear.
R3-C3. **One wanted record.** (good: item 9 on T2) The law, the session's player state and U agree at every sample
(22, 62, 92, 0; 16, 0). On T1 they disagreed (U 120, session 0).
R3-C4. **Arson is charged only when someone saw it, and then by the watch's visit, not by the deed.** (half, X) Seen
(Garren nearby): Arson 40 on the sheet an hour later when the watch came. Unseen: never charged, though the town
lives with famine and a curfew for days, and the granary is the only one. But when the player confesses at the assize
the toast names the arson anyway ("You confess to arson and theft") with no arson on the sheet (T2 chaos3).
R3-C5. **The fine for theft + arson + assault is 92 copper** (too little?, X): the arson that raised grain 3 -> 48
for days costs 40, less than two nights at the forge. "Next time it's the cells."
R3-C6. **The watch comes only if the player waits for it.** (dull, X) Standing still near the granary: 59 in-game
minutes. Walking on (chaos3 T2): no arrest in 24 h, only "the watch is asking after you", and the inn refuses a room.
R3-C7. **A loan default is still off the Crime screen and nobody collects** (unchanged on T1: 243 posted, U Bounty 0,
no repay row). X's CR11 says the assize collects it on T2; **not replayed on T2** (the T2 chaos3 run was stopped at
the lock-up for time).
R3-C8. **T1 only: a sentenced arson came back on the sheet an hour later** (Arson 34 after "time in the cells").
Not seen on T2 (the T2 run did not reach a sentence with arson on the sheet).
R3-C9. The lock-up's "0 things back in your pack" (T1) is unchanged; X's fix lists "lock-up wording" (4f97131c), not
replayed on T2.
R3-C10. Theft pays more: +7 (Vela), +20 (Maelis) on T2 against +4 before.

## R3.4 Item 3, the E rule (T2 `qa_play_erule`, `qa_play_erule2`)

The two round-1 cases, retested by keys exactly:

| Case | Steps | Result |
| --- | --- | --- |
| The performer's barrel (round 1: E rented a room and slept 13 h) | 18:07, walked by keys to (-20,-15), (-18,-14), (-19,-16), (-17,-15), (-20,-13), (-18.4,-14.1) where the HUD said "[@interact] Step up on the performer's barrel"; E | **6 of 6: no sleep, no clock.** 5 opened "The performer's barrel" ("A crowd of 14 would hear you now."; "Play a set of tunes (an hour)" ...). At (-18.4,-14.1) E did nothing under the barrel's words (1 spot). Again at 21:41: 2 of 2 opened the barrel |
| "Talk to Nell Barrow" with Patch at heel (round 1: the dog's card opened) | adopted the stray hound ("Kneel by a stray hound", "Patch follows you now"); walked in by keys at Nell from 8 sides, E the first frame the HUD said "[E] Talk to Nell Barrow" | **6 of 6 opened her talk; the dog's card 0.** 2 sides never showed her name (a bench and a wall in the way) |

The grid (5 m, 1332 spots, 18:47-21:39, E pressed at every spot except the barrow's stair, the Flagon's rest and
the forge's shift, which move the body or the clock and were pressed in their own tests):

- **Silent acts (E acts with no words): 4 candidates on the grid, 0 when walked to by keys.** Harrow's Stable (10,40),
  "A plot by the road" (15,65), the yard muster (35,25) and the sellswords (25,25, run 1) opened their cards with no
  words on the HUD 3 frames after the body was stood there. Walked to by keys and given 1.5 s, the HUD shows "[@interact]
  Harrow's Stable", "Land for sale", "Hire swords", "Talk to the sellsword captain". At (90,5) the "clock +60" was the
  Chronicle's hourly step (`tick()` moves by the hour), and walked to by keys E did nothing.
- **Words and act disagree: 0 confirmed.** 79 spots had words. The grid flagged "Hail the ferryman" -> "Wade's Boats" and
  7 spots where side-system words ("Harrow's Stable", "Wade's Boats", "Talk with Maud", "Talk to the sellsword
  captain") showed and E did nothing. Walked to by keys: the ferry spot reads "Hail the ferryman" -> "The ferry",
  Wade's spot "Wade's Boats" -> "Wade's Boats", and the 6 other spots show no words and E does nothing. These were
  stale words.
- R3-E1. **The words of the systems that read E themselves lag behind the body** (minor, Z): at the sellswords and the
  muster, walked to by keys, the HUD showed nothing for a moment after arrival and then the words (`hud_seen ["",
  "[@interact] Hire swords"]`). For a few frames a quick E acts under no words, or under the words of the spot just
  left. The grid's 4 "silent" and 7 "words but nothing" spots are this lag. These prompts are also the only ones still
  written "[@interact] ..." (the raw action name; every other prompt says "[E]").
- R3-E2. One spot under the barrel's words did nothing (-18.4,-14.1). That is harmless, but it is a word with no act.

## R3.5 Item 8, sleep (T1 has no N fix-time; T2 has it)

- T1: one sleep a night is **not** kept. The lord slept 09:25 -> 17:25 and the trader 14:46 -> 22:46 at the Flagon by
  day, 8 h each, after a full night.
- T2: E under "Rest at the Tavern" **asks first**. By night: "A room for the night is 12 copper. You will sleep until
  first light (07:00)." (Take a room / Sit an hour / Not now). By day: "The rooms are made up for the night and let
  from dusk (18:00). It is 07:00. You can sit in the common room, or wait anywhere with the rest key." (Sit an hour /
  until dusk / Not now). While wanted: "No room here until that's settled."
- T2: **the wait key works anywhere**. `rest_wait` at the market cross opened "Pass the time" ("Waiting is not
  sleeping: you will be as tired and hungry as the hours make you."): Wait an hour -> +60, "You wait 1 h. It is
  19:35."; again -> Wait until first light (07:00) -> +780, "You wait 11 h 25 min. It is 07:00."
- Not re-checked on T2: defeat's clock (X fix-defeat) and a sleep at 23:50 (the lost day).

## R3.6 trader5 on T2: the arbitrage loop (a morning trip to Wilimere, back, sell)

| Day | Steps | Result |
| --- | --- | --- |
| d1997 | Flagon (asked, slept to 07:00); 07:06 waystone "Take the road to Wilimere (3.5 h)" -> 10:00 "You reach Wilimere."; stalls: Tessa's sells luxury; buy x4 | **74 each (296)**; the row goes off after 4 |
| | 10:31 waystone -> Belorgard, 13:00; sell 6 luxury (the 4 bought + 2 from the start) | 240, 232, 225, 218, 211, 204 = **1330**; board luxury 320 -> 262; **net +1034, purse 1863 -> 2897** |
| d1998 | same trip; luxury in Wilimere 73 x4 (292); home board recovered overnight 262 -> 290 | sold 4 for 827; **net +535, purse 3420** |
| d1999 | same trip; 72 x4 (288) | sold 4 for 621; **net +333, purse 3741** (+67 h 21 min) |

R3-T10. **A money loop between towns, too rich but slowly closing** (too much, W): Wilimere sells luxury at 72-74,
and Belorgard buys it back at 240 falling by about 7 a unit. Four units a day (one stall's stock) paid **+535 and
then +333 net a day** for two road trips and no effort (purse 1863 -> 3741 in 54 h), against about +75 a day from a
forge shift and three stews (R3-T8). Belorgard's board recovers only part of the way overnight (262 -> 290), so the
margin shrinks day by day. It is bounded, but it is 4-7 times honest work for the first week. The travel takes about 6 game hours a day; there is no road toll, no
risk met (the "road risk 9%" never struck in 4 trips), no carrying limit. The price was learnable at the waystone
("Word from there: luxury goods fetches 240 cp a unit (here 56)"), which is what the orders asked. The gap is
three-fold and the glut is too small to close it.

## R3.7 The first hour, per ten in-game minutes (T1 runs; counts are what the driver logged: toasts read, distinct HUD prompts, panels/cards opened, keys and clicks, new capitalised words)

| Minutes | Trader4: toasts / prompts / panels / keys / words | Lord4 | Chaos3 (T1) |
| --- | --- | --- | --- |
| 0-9 | 0 / 1 / 1 / 1 / 21 | 0 / 0 / 0 / 0 / 2 | 0 / 0 / 0 / 0 / 2 |
| 10-19 | 0 / 0 / 0 / 2 / 0 | **6** / 1 / 0 / **20** / **40** | 1 / 2 / 2 / 4 / **36** |
| 20-29 | 2 / 0 / 0 / 3 / 4 (the stall round: 5 E, 4 "shut" toasts; 3 more not read) | 0 / 1 / 2 / 3 / 17 | 1 / 1 / 1 / 2 / 8 |
| 30-39 | 2 / 0 / 0 / 3 / 1 | 3 / 1 / 2 / 4 / 18 | 0 / 1 / 1 / 1 / 20 |
| 40-49 | 1 / 1 / 0 / 1 / 19 (the waystone: "3 new pages for your codex") | 2 / 1 / 1 / 2 / 4 | 0 / 1 / 1 / 1 / 5 |
| 50-59 | 0 / 0 / 0 / 1 / 0, then **the forge shift eats 6 h** (18:48 -> 00:54) | 1 / 1 / 2 / 4 / 3 | (50-59: walking) 0 / 0 / 0 / 0 / 0; 60-69: 2 / 1 / 1 / 4 / 6 |

Against the lead's limits (4 notices, 8 new names a ten minutes), the lord's minutes 10-19 (the decrees page: 6
toasts, 40 new words, 20 keys and clicks) and the chaos-maker's 10-19 (36 words) are over. The rest is under.
Waiting: the trader stood still an in-game hour (07:00 -> 08:00) for the stalls, and every game starts
at 18:00, when 4 of 5 stalls, the court bench and the fence are shut. Dead ends: "March with the levy" (flips to
"Stay"), the assize card with no choices after a paid fine (fine: nothing to answer, but it opens anyway), the lord's
table text "You lead nobody yet ... hire a sword from the Realm Ledger" after the band was hired (stale). Repeated
lines: "Captain Torwald Reed of the watch is asking after you." at every wake while wanted (T1: 9 days).

## R3.8 AUDIT_1 items, graded

| Item | Verdict | Tree | Evidence (steps above) |
| --- | --- | --- | --- |
| 1 saving after a decree | **CLOSED** | T1 | Raise the taxes, F5, F9: "Journey saved." / "Journey restored.", raise_taxes 180 d and tax 2.49 % both sides; 7 F5/F9 over 54 h with 4 decrees and a band, all back (R3-L1) |
| 3 E does what the words say | **CLOSED** (one small lag) | T2 | barrel 8 of 8 no sleep (7 opened the barrel, 1 nothing); Nell 6 of 6 talk, 0 dog; grid 1332 spots: 0 silent acts and 0 disagreements once walked to by keys; the side systems' words lag a few frames (R3-E1) |
| 4 forge (shift) | **CLOSED** for the forge | T1 | +26/+27 and 6 h a shift, once a day, the HUD and the toast say when (R3-T6). Barrel: a set takes an hour (card "(an hour)"), not played here. Kitchen still timeless (R3-T7) |
| 5 the merchant has something to trade | **HALF** | T1 + T2 | goods at start, stalls kept by day and staffed, prices differ by town and can be learnt at the waystone, selling moves the board (R3-T1..T3). But the other town is Belorgard renamed with Belorgard's keepers (R3-T4), and the price gap makes a money loop worth +535, then +333 a day for two trips, shrinking slowly (R3-T10) |
| 6 a ruler can rule | **HALF** | T1 | known at his hall, treasury on O, four measures in a season, no plot against himself, band paid and kept (R3-L2..L5); war raises the host (183, -366 treasury). But the war then does nothing a player can act on: no march, battle or siege in 54 h; the treasury never moves; any number of wars (R3-L6, L7) |
| 8 time (the sleep part) | **CLOSED** on T2 (sleep and wait), OPEN on T1 | T2 | the inn asks first, rooms from dusk only, the wait key "Pass the time" anywhere (R3.5). Lost day and defeat clock not replayed |
| 9 crime | **CLOSED** on T2, with two halves left | T2 | Resist: hp -15, Assault charge, bounty +30. Pay: warrant, bounty and U all cleared. One record (R3-C1..C3). Left: arson is charged only if seen, and only when the watch arrives (R3-C4); the confession names an arson not on the sheet; the loan default not replayed on T2 |

## R3.9 New findings, numbered, with lane

1. **W** - A money loop between Wilimere and Belorgard: luxury bought at 72-74, sold at 240 falling 7 a unit,
   +1034, +535, +333 net on three days for two road trips each (R3-T10). Bounded by the board, but 4-7x a day's work.
2. **Y / W / lead (item 2)** - The other towns are Belorgard renamed: same waystone coordinates (-53, -2), same keepers
   (Harl, Maelis, Tessa, Vela, Dain), a different price list (R3-T4).
3. **W** - The waystone's "here" price is not the board (cloth "here 72" with the board at 67), and in Wilimere all three
   roads quote one line ("luxury goods ... 240 (here 56)") (R3-T5).
4. **W** - A trip at 15:57 arrives at 18:00 into shutting stalls; the "3.5 h" road home took 2 h (19:59 -> 22:01).
5. **W** - A declared war raises the host and then nothing happens: "March with the levy" flips to "Stay" with no toast;
   54 h, no battle, siege, enemy, terms; the treasury reads 24280 throughout (R3-L6).
6. **W** - Any number of wars may be declared at once, at no extra cost (R3-L7).
7. **W / N** - The levy names the town's tradespeople (Mastersmith Orin Forge, Mistress Vela Loom, Clerk Rowan Ash) as
   marched; whether the forge and Vela's stall go unmanned was not checked (R3-L8).
8. **W** - Decree prices are words only; the muster took 550 and the walls 1000 from the treasury without a number on
   the card (R3-L2).
9. **X** - Arson unseen is never charged; seen, it is charged only when the watch comes (59 min later); the guilty
   plea's toast names arson with no arson on the sheet (R3-C4).
10. **X** - The fine for theft + arson + assault is 92 copper; the arson part 40 (R3-C5).
11. **X** - The watch comes only to a player who stands still; walking on, no arrest in 24 h (R3-C6).
12. **X** (T1 only) - After "time in the cells" for arson, a fresh Arson (34) charge an hour later (R3-C8).
13. **Z** - Words of the systems that read E themselves (muster, sellswords, stable, land, Maud) lag behind the body for
    a few frames; they are also the only prompts still printed "[@interact]" (R3-E1).
14. **X / W** - The kitchen still makes in no time (R3-T7).
15. **W** - A day's honest work earns about +75 after the starting stock is sold (R3-T8).
16. **driver, not game** - The keys-first walk has no pathing: 69 of 171 walks stuck on a house or stall and were
    stepped (2335 of 4614 m).
17. **lead / Z (tests)** - On 8ad22a4b `test_fix_crime._rest()` still pressed E 5-6.5 m from the Flagon's door with no
    words (it fixes itself only on 1c1b1a15, 14:11 UTC, which is later than T2).

## R3.10 What the PC must look at

- **Wilimere after "You reach Wilimere."** (trader5: Belorgard's waystone, 07:06 -> 10:00): photograph the square and
  the five stalls' keepers. Is it another town or Belorgard renamed?
- **Load times**: boot 52-93 s and F9 36-78 s headless. Time F9 after a decree and a band on the PC.
- **The muster rail and the sellswords' camp** (35,25) and (25,25): walk in and watch when the words appear;
  then press E the moment you arrive.
- **The map table after "March with the levy"**: is there anything on screen (a host on the road, a banner)?
- **The granary fire at 18:10 with Garren in view**: does the sergeant come within the hour, and what does the
  arrest card say?
- **The barrel at (-18.4,-14.1)**: the HUD names it and E does nothing.

## R3.11 Not reached in round 3 (say so)

A battle, a march, a siege; a plot started; the barrel's set played (tips); the loan default and the lock-up on T2;
defeat on T2 (the bandits' camp at +237 h on T1 stood empty); permadeath; the levy's effect on stalls; the first-hour
goal line (Z fix-first-hour) was not measured.
