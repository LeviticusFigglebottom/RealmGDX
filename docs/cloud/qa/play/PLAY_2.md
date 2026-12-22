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
