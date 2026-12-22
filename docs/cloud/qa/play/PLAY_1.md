# PLAY_1: three players, played headless by keys (QA audit, 22 December)


> **Correction, 2026-12-22 (QA round 3, lead's note of 05:35 ET):** most of the long freezes in this file were the driver's
> clock, not the game. `qa_play_lib.observe()` measured the time since its last call as one frame, and when the walker
> got stuck `LifeJourney.walk_to` stepped the body the rest of the way without calling `observe()`, so a whole stepped
> walk was counted as one frame ("HITCH 9613 ms" 40 m short of the waystone). F9's load (28 and 30 s) is time to load,
> not a frame. With the clock mended (`claude/cloud-qa-play1` 9066df43) nothing out of town went over 3.6 s in 37 game
> hours on `cloud-z-all` 8ad22a4b (PLAY_1 round 3, "Frames"). What stays: the atlas' first opening (2.5-3.4 s), stairs
> (2.3-2.9 s), waking from a sleep (2-9 s), a barrow defeat (7.3 s), and the waystone trip (30 s, really a load).
> The walker stuck 40.4 m short of the waystone stands at (-13.6, 3.3, 8.7) against `FloraCollision/Flora_1_2`.

Tree: `claude/cloud-qa-play1` (the merged tree). Godot 4.8-beta5, headless, Linux, CPU shared with another
Godot process (so frame times below are worse than a desktop, but the *same* frames in the same places hitch).

Drivers (commit them, re-run them):

| Driver | Player | Run |
| --- | --- | --- |
| `game/tests/qa/qa_play_lib.gd` | shared hands and eyes: real `InputEventKey`s through `Input.parse_input_event` (the whole viewport, every node's handler), W held with the camera turned toward a goal, left mouse for swings, card buttons clicked (their `pressed` signal), Esc to close; reads the HUD prompt, the toast label, the open panel, purse, needs, skills, quests, map pins, errors | preload only |
| `game/tests/qa/qa_play_firsttimer.gd` | reads nothing, presses E on every prompt and the first button on every card | ~5 min |
| `game/tests/qa/qa_play_explorer.gd` | leaves town, walks the valley, avoids fights | ~10 min |
| `game/tests/qa/qa_play_fighter.gd` | yard, drill-master, forge, hunts, barrow, healer | ~10 min |

Run: `XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --script res://tests/qa/qa_play_<who>.gd`. Each prints
a timeline (`[day hh:mm +played] place | how | action => result | prompt | panel | what changed | slowest frame`),
`TOAST` and `HITCH` lines, ten-minute rows, a per-ten-minute count table, and the JSON (also in
`user://qa_play_<who>.json`).

## What the drivers had to fake (findings in themselves)

- **The New Journey wizard is driven by calling the menu** (`menu.select_preset`, `start_watch_world`,
  `spawn_picker.select_background`, `launch_new_world`, via `tests/life/life_journey.gd` and `tests/z/z_journey.gd`),
  not by clicking its buttons. Nobody here checked the wizard by clicks.
- **Walking is real**: W held, the controller moves the body; the camera's yaw is set each frame toward the goal
  (what the mouse does). Where the straight line hit a wall/fence/crowd for 4 s, `LifeJourney.walk_to` stepped
  the body the rest (logged as `keys+step`). Counts: first-timer 40 key walks / 3 stepped; explorer 45 / 19
  stepped (the open country has many things a straight line cannot pass); fighter: see below. **No teleports,
  no code calls** for any action a player takes (`how.tp = 0`, `how.code = 0` in all three JSONs).
- **There is no "wait" in the walked valley.** `rest_wait` (N) is bound and listed in the help only for the inn
  scene (`game/ui/hud/controls_help.gd:193`; the valley's `_unhandled_input` has no `rest_wait` branch,
  `game/scenes/valley/living_valley.gd:3158-3247`). To pass time a player stands about (a game hour is 75 real
  seconds: `time.day_length_min` 30, `game/world/weather/atmosphere_rig.gd:37`) or sleeps at the Flagon.
- The atlas (M) opens, but its text is drawn, not in Labels, so the drivers could not read what it shows.

## Player 1: the first-timer (defaults, reads nothing)

New Journey on the defaults (Old Empire, seed 11, market-craft background; needs at "wet and cold", crafting simple).
Log: run 2 (`qa_play_firsttimer.gd`), plus run 1 and a probe where noted.

### The first in-game hour, in detail

18:00, day 1. The body stands at (5, 16) on Belorgard's green. **No prompt.** One toast is already up:
*"A proclamation is nailed to the notice board: Cult leader: Odo of Selarthas"* - the first words of the game
are a cult leader's name and a place name the player has never heard. Nothing on screen says where to go.
The journal (J, if he finds it) says *"Objective: Reach the door of the Sunken Flagon before full dark."*

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 18:00 | (5,16) green | stand 4 s | no prompt; the clock does not visibly move (the Chronicle moves in whole hours) |
| 18:00-18:12 | green -> Flagon forecourt | W toward the Flagon | stuck on something 13 m short for ~4 s (stepped the rest); a 2.7 s frame hitch |
| 18:12 | (-21,-13) forecourt | E on *"[E] Talk to Dain Copper"* | talk panel (dialogue) opens; Esc closes it |
| 18:14 | (-16,-6) market | E on *"[E] Look over the stall"* | toast *"The stall is shut for the day. Its keeper is at the Flagon; it opens again in the morning."* |
| 18:14-19:19 | town | walking the round | nothing answered for 65 minutes of game time (most of it a straight-line walker against a wall; real hitches of 2-3 s) |
| 19:19 | (-9,5) by the well | I, J, M, K, F1, L | inventory (load, swim warning, sword stats), journal (1 active, 12 rumours & notices), atlas, character (6 weapon families, perks), help, chronicle (30 annals) - every panel opens and Esc closes it |
| 19:25 | market | E on *"[E] The produce buyer"* | *"You carry nothing the buyer wants."* |
| 19:27 | (1,-18) | E on *"[E] Ask Vespera the Cutpurse to join you"*, first button `join` | **-40 copper**, Vespera joins the war band |
| 19:31 | (-13,-16) | E on *"Kneel by a stray hound"*, `adopt`; E on *"See to Patch"*, `feed` x2 | Patch follows; each feed -2 copper, loyalty 60 -> 70 -> 80 though hunger was already 0 |
| 19:32 | (-16,-15) | E on *"Ask Ser Alden of Oakhaven to join you"*, `join` | Alden joins **free** |
| 19:33 | (-18,-14) | E on *"Step up on the performer's barrel"*, `act:lute` | **+25 copper** at once (*"25 copper in tips from a crowd of 18."*); the second press of the same act is refused |
| 19:39 | (-12,9) | E on *"Look at the stocks"* | *"The stocks stand empty."* |
| 19:43 | (12,18) | E on *"[E] Descend into Hollowbone Barrow"* | down in the barrow: 7 foes in sight; a trap drops (*"Something heavy drops onto you from the dark above!"*) hp 100 -> 64 -> 42; E takes him back up |
| 19:57 | (16,18) | E on *"[E] Work at the Smithy"* (the pick is empty; the old fallback works it) | **+26 copper, clock +0**, smithing 40 -> 41.5 |
| 19:58 | stables | E on *"[E] Look"*, `groom_destrier` x2 | *"Royal Stables: Groomed Destrier - Bond 55% (Steadied)!"* then *"...Bond 67% (Battle Trained)!"*: free, no time |
| 20:01 | yard | E on *"Ask Bram Ironheel to join you"*, `join` | Bram joins free (third companion in 34 minutes) |
| 20:05 | Eastgate | E on the cottage, `home_buy` | *"You cannot pay: the house costs 200 coppers and you carry 137."* |
| 20:06 | granary | `deliver` | refused (no grain), no words why on the card |
| 20:10 | faction hall | `rank` | *"... Your standing is 0; it asks 100."* |
| 20:17-20:19 | Flagon forecourt | E on *"[E] Rest at the Tavern"* | **slept to 07:00 day 2** (-12 copper) |

In the first in-game hour a first-timer can hold three companions and a dog, has been in a dungeon and nearly died,
has met 25+ named people and places in toasts and panels, and has had no sense of a goal. The fourteen panel/card
titles he saw in that hour are in the JSON (`panels`).

### Samples

| Sample | Played | Where | Purse | HP | Companions | Quests | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 h (19:19) | 79 min | by the well | 130 | 100 | 0 | 1 (*Dusk on the Meadow Road*) | 65 min passed with nothing done |
| 2 h 20 (20:19) | 139 min | Flagon | 137 | 42 | 3 + dog | 1 | then E on "Rest at the Tavern" |
| "5 h" | (asleep) | - | - | - | - | - | **hours 3-13 were slept through**: the 5 h sample was taken at 07:00 day 2 (780 min) |
| 13 h (07:00 d2) | 780 | Flagon | 125 | 100 | 3 + dog | 1 (*A Cup at the Sunken Flagon*) | the first quest turned over during the sleep |
| 21 h (15:00 d2) | 1260 | Flagon | 113 | | | | **E on "Rest at the Tavern" at 07:00 slept 8 more hours** |
| 37 h (07:00 d3) | 2220 | Flagon | 89 | 100 | | 1 | 4 sleeps, each -12; quick save works (*"Journey saved."*) |

Hours 13-37: the first-timer, standing where the game put him (the Flagon's forecourt), sees "[E] Rest at the
Tavern" and loses 8 hours per press. Two of his four sleeps were by day. Nothing on the HUD ever pointed elsewhere.

### Counts per ten minutes (first-timer)

Played minutes: toasts / distinct prompts / keys / panels / new capitalised words. (Minutes with nothing are left out.)

| Min | Toasts | Prompts | Keys | Panels | New words |
| --- | --- | --- | --- | --- | --- |
| 0-9 | 1 | 1 | 0 | 0 | 2 |
| 10-19 | 1 | 2 | 4 | 1 | 4 |
| 20-69 | 0 | 0 | 0 | 0 | 0 |
| 70-79 | 0 | 0 | 12 | 5 | **78** (the six panels) |
| 80-89 | 3 | 4 | 4 | 2 | 9 |
| 90-99 | 7 | 6 | 9 | 4 | 10 |
| 100-109 | 1 | 1 | 1 | 0 | 3 |
| 110-119 | 7 | 4 | 6 | 2 | 15 |
| 120-129 | 4 | 4 | 6 | 3 | 11 |
| 130-139 | 2 | 3 | 5 | 2 | 5 |
| 140-779 | (asleep) | | | | |

143 new capitalised words in the first 140 minutes (*Caeliabrook, Pellaemund, Morawick, Selarthas, Ciderfall,
Reapmoon, Zanaven, Hollowbone, Riposte, Half-Sword, Poise...*). 30 toasts read, 38 shown by the HUD (stacked lines
counted once each by the HUD); 0 cut. Map markers: 1 (*The Road In: A Cup at the Sunken Flagon*). Open quests: 1.
Keys used: E 26, Esc 18, I/J/M/K/L once, F1 twice, F5 once; 23 card clicks. **Script errors: 0.**

### Findings (first-timer)

1. **broken - E on the barrel's prompt sleeps the night.** Probe run: at (-20,-15) the HUD said
   *"[@interact] Step up on the performer's barrel"*, the valley's pick was empty, E rented a room and slept
   13 hours (clock +767, purse 130 -> 118, toast *"You take a room for the night and sleep..."*). Run 2 at
   (-18,-14): the same prompt opened the barrel. The family's prompt (`valley_family.gd:1048 prompt_for`) does
   not ask whether a resident is nearer, but its key handler does (`try_interact`, `valley_family.gd:1065-1077`,
   it returns false when a talker is nearer) - and then the valley's old fallback `legacy_key_action` rests
   because the Flagon is within 8 m (`living_valley.gd:3084`). The HUD names one thing, E does another.
2. **broken - the reverse: *"[E] Talk to Nell Barrow"* opened Patch's card** (run 1, 19:42, purse -2 twice from
   the policy's `feed`). Same cause: the family's key reader and the valley's prompt use different rules.
3. **broken - walking in the barrow by keys left the level** (run 1): the body walked from x 8201 to x 7732 inside
   the barrow and `fall_net.gd:106/130` logged *"FALL-THROUGH caught ... respawned at (0.03, 3.27, 0.03)"*
   **8,508 times** without moving the body (it stayed at x 7732). A player holding W in the barrow can leave its
   walls behind (headless: are the barrow's walls colliders here?) and the fall net cannot get him back.
   (Run 1 walked toward town spots while below ground: the driver's walk, a player's keys.)
4. **too much - three companions and a dog in 34 minutes, by pressing E and the first button.** Alden and Bram join
   free, Vespera for 40 (`join` is the first choice on their cards). PLAYTEST says Hilda wants 2500. Nothing
   asks the player to want a war band first.
5. **too much / exploit - free money and bond without time.** Forge shift via the old fallback: +26 copper,
   clock +0 (19:57); `TradeSkills` says a shift is six world hours (`game/progression/trade_skills.gd:9`). Barrel:
   +25 in one press. Grooming: Bond 55% -> 67% (*Battle Trained*) in two clicks, free. Patch: loyalty 60 -> 100 by
   feeding a dog whose hunger is 0 (2 copper a press). See the fighter's repeat test (finding F2) for the forge cap.
6. **dull - the same line from every companion**: *"... glances at you. 'Still here. Still watching how you go
   about things.'"* from Vespera, Alden and Bram, each a minute after they joined.
7. **unreachable (for him) - the goal.** The only objective is in the journal (J). There is no on-screen marker or
   compass mark for it (the compass ribbon shows only the tavern, smithy and barrow bearings,
   `valley_hud.gd:940-947`). He reached the quest's door at 18:12 but the quest only turned over during his sleep.
8. **too much - E near the Flagon costs whole days.** *"[E] Rest at the Tavern"* sleeps without a card: at 20:19 to
   07:00, and again at 07:00 to 15:00 (8 h by day). 2 of 4 sleeps were by day; no confirmation, no "wait an hour".
9. **dull - an empty first hour.** 65 of the first 79 minutes passed with no prompt answered (walking, a wall, the
   hitches). The game's clock (75 real seconds an hour) eats the first hour before most players leave the green.
10. **good** - every panel key (I, J, M, K, L, P, U, F1) opens its panel and Esc closes it; no stuck modal in any
    run (`close_all` never needed a 7th Esc). Quick save works. 0 script errors in run 2.
11. **dull - the first toast is jargon**: *"A proclamation is nailed to the notice board: Cult leader: Odo of
    Selarthas"*. Then *"Admiralty & Caravan Wayfarer Post — Shipyards & Armadas · Royal Post-Roads & Relays"* at
    the waystone (explorer) - a codex heading as a toast.

## Player 2: the explorer (every rule on: needs full, crafting deep)

Route: map, the waystone, the mill road west, the gibbet and boar wallow, the bandit lookout and crag camp, the
deepwood trail, the wolf den and the standing stones, Stag Hollow, the shrine, the east highroad, the north quarry
road, the falls, the barrow, sleep, a trip from the waystone. Card policy: look/kneel/talk/pray/travel, never
fight/rob/buy.

### Timeline

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 18:00 | green | M | atlas opens (2 s hitch); 0 pins of his own |
| 18:14 | (-51,0) waystone | E on *"[E] Look"* | card *"Admiralty & Caravan Wayfarer Post"*, *"3 new pages for your codex"*, choices `open_codex, trip_1, trip_2, trip_3`; toast *"Admiralty & Caravan Wayfarer Post — Shipyards & Armadas · Royal Post-Roads & Relays"*. 9.6 s hitch on the way |
| 18:15 | bridge | walking | toast *"Bridge-warden Edwin takes the toll at the Belorgard bridge: 3 coin..."* (purse -3, unasked) |
| 18:16 | (-59,3) river | E on *"[@interact] Drink from the river (the water is not clean)"* | *"You cup the river water and drink. It tastes of mud."* |
| 18:29-18:42 | mill road | W | 8.2 s and 3.5 s hitches |
| 18:32 | (-101,20) | E on *"[E] Watch the deer"* | toast *"The rut: a stag belling ... Stag Hollow is the place to hunt them: east."* |
| 18:55 | (-197,47) road | E on *"[E] Talk to Mabel Yarrow, farmer bound for Uloholt"*, `greet` | *"And to you. We are bound for Uloholt, out of Belorgard."* |
| 19:05 | (-147,48) | arrive | *"Found: The gibbet cage"* (pinned) |
| 19:17 | (-140,98) | E on *"[E] Creep up to the boar wallow"*, `scout` | text only ("Settled. ... the beasts are fattening") |
| 19:36 | (-68,148) lookout | arrive | *"From up here you can see far across the valley."* No chief, no prompt |
| 19:45 | (-31,145) crag camp | arrive | nothing to press (the camp is "at night", PHOTOS 47); pinned *The bandit camp* |
| 20:07 | (44,91) | E on *"[E] The hunting ground"* | *"The warden sells a bow..."* (18.4 s hitch on the way) |
| 20:22 | (116,136) wolf den | walking past | **10 foes in sight**, no prompt; hp 100 -> 84 -> 66 while walking on |
| 20:28 | (133,135) | arrive | *"Found: The standing stones"*; no prompt at night |
| 20:39 | (132,95) Stag Hollow | arrive | nothing |
| 20:47 | (117,47) | E on *"[E] Look at the burned walls"* | *"A burned waystation"*, history text |
| 21:01 | (97,-15) | arrive | *"Found: The wayside shrine"* |
| 21:03 | shrine | E on *"[E] Kneel at the wayside shrine"*, `pray` x2 | text only; no effect shown, clock +1 |
| 21:17-21:30 | east highroad to (247,-18) | W | toasts *"The pilgrims you passed on the open country have moved on."* (he never saw them) |
| 21:30-22:21 | to the quarry road | W | **one 54-second frame** (53,975 ms) |
| 22:48 | (-70,-150) falls | arrive | *"Found: The waterfall grotto"* (13.6 s hitch on the way) |
| 22:48 | | M | markers gained: *The gibbet cage, The bandit camp, The standing stones* |
| 23:30 | barrow | E | down; 7 foes; trap: hp 66 -> 30 -> 12 |
| 23:43 | barrow | (downed) | *"Someone found you and tended your hurts. Hours have passed."* - **the clock moved 4 minutes** (23:40 -> 23:44); hp 12 -> 50 |
| 23:54 | Flagon | sleep | **woke 07:00 day 3: clock +1,866 min (31 hours)**; fever: *"You feel the fever coming on: Swamp Ague"*; needs *Hungry Parched* |
| 07:11 d3 | waystone | E, `trip_1` | *"You reach Zanigard."*; card *"News on arrival: Zanigard | 2.5 hours on the road from Belorgard. It is y  5 m07."* (18 s hitch) |
| 09:00-09:42 d3 | "Zanigard" | walking | the place still reads *Belorgard Village* at (-53,-1); 40 minutes to walk 15 m (stuck) |
| 09:42 | | E on *"[E] Meet the caravan"*, `meet` x2 | text; nothing else |

### Samples

| Sample | Played | Where | Purse | HP | Needs | Markers | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 h (19:17) | 77 | boar wallow | 127 | 100 | - | 1 | 2 legs; 4 prompts used |
| 5 h (23:44) | 344 | barrow stair | 127 | 50 | - | 4 | all 9 legs walked; downed once |
| 30 h | 2220 (after the 31-h sleep) | Flagon | 115 | 100 | Hungry Parched, Swamp Ague | 6 | the shrine and the grotto pins appeared only after the sleep |
| 39.7 h | 2382 | Zanigard | 115 | 100 | | 6 | one trip taken |

### Counts per ten minutes (explorer)

24 toasts in 40 hours, 15 distinct prompts, 57 new words, **2-3 prompts an hour outside town** and long empty walks.
Toasts per ten minutes never above 4. Keys: E 15, Esc 10, M 2, 11 clicks. 23 hitches over 1 s, **235 s in all**.

### Findings (explorer)

1. **broken - a sleep just before midnight skips a day.** Sleep at 23:54 day 1 -> 07:00 day 3, clock +1,866 min,
   toast *"You take a room for the night and sleep..."*. `ValleyOrientation.sleep_until_morning` adds the rig's
   minute to the *Chronicle's* day (`valley_orientation.gd:118`, `target := t0 - posmod(t0, 1440) + minute +
   to_wake`): if the Chronicle has crossed midnight while the sky clock still reads 23:54 the target lands a day
   late (likely cause; the symptom is certain). The first-timer's 20:19 sleep was right (+640).
2. **broken - "It is y  5 m07."** The News on arrival card for Zanigard (07:11 day 3) shows a half-filled date.
3. **broken - "Hours have passed" but 4 minutes did** after being downed in the barrow (23:40 -> 23:44).
4. **broken (headless, needs a GPU check) - frame hitches outside town**: 54 s, 25 s, 18 s, 18 s, 13.6 s, 12.5 s,
   9.6 s, 9.2 s ... (235 s over 23 hitches in 40 game hours). In town the worst was 3.5 s. Each long hitch moves the
   game clock (a 54 s hitch = 43 game minutes in one frame). The CPU was shared; even so, these are streaming
   stalls, not steady slowness (the frames around them are 6-40 ms).
5. **unreachable (as written) - the wolf den, standing stones, Stag Hollow, the bandit lookout and the crag camp
   gave nothing to press** at 19:36-20:39. PHOTOS.md 46-48 times them at dusk/dawn/night; a walker arriving at the
   wrong hour sees no sign of what is there or when. The wolf den's pack (10 foes) hurt him as he passed (hp 100 ->
   66) with no prompt or card.
6. **broken - after the trip the place name stays "Belorgard Village"** (`_last_district_name`) though the toast
   says *"You reach Zanigard."* and the settlement id changed.
7. **dull - found places are pinned late.** *"Found: The wayside shrine"* (21:01) and *"Found: The waterfall
   grotto"* (22:48) were not on the map at 22:48; they appeared after the sleep. Gibbet, bandit camp and stones were
   pinned at once.
8. **dull - the shrine's `pray` does nothing visible** (text only, twice; clock +1). The boar wallow's `scout` and
   the caravan's `meet` the same.
9. **too much (unasked) - the bridge toll** takes 3 coin as he walks by, as a toast.
10. **good** - the road is alive: a farmer on the road with a destination, a burned waystation with history, deer
    and a fox to watch with a hint (*"Stag Hollow is the place to hunt them: east"*), river water that is "not
    clean", a caravan to meet. The waystone's trip works by E and one click (2.5 h, News on arrival). 0 script
    errors.
11. **dull - "moved on" toasts for things never met**: *"The pilgrims you passed on the open country have moved
    on."*, *"The refugees you passed on the caravan highroad have moved on."*, *"The caravan you passed on the
    watchtower switchback have moved on."* (also a grammar slip: *caravan ... have*).


## Player 3: the fighter (every rule on)

Route: K, Bram, the timber post (sword then dagger), the drill-master, the forge shift pressed five times, round
the yard (sellswords, stables, forge card, armory rack), then the mill road, the crag camp and the bandit lookout.
Card policy: fight/challenge/raid/lesson first; never join/hire. Run 1 is below; its fight loop then swung at the
fallen for two game hours (the driver read the lock-on list without its `valid` flag - a driver fault, fixed in
`qa_play_lib.gd foes()`); the barrow, the wolf den, the defeat and the healer were therefore **not reached by the
fighter in run 1** (the explorer was downed in the barrow, see above). A re-run with the fix is noted at the end if
finished. It did not finish in the time box: the re-run with the fix (run 2) repeated run 1 line for line up to the
mill road at 19:10 (the same five forge presses, the same toasts: the drivers are deterministic on seed 11), and
was stopped there. Running `qa_play_fighter.gd` to the end is the next step.

### Timeline (run 1)

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 18:00 | green | K | character sheet: Blade 25 Apprentice, five other families at 0-5 |
| 18:06 | yard | E on Bram, `leave` | (stuck 17 m short of Bram's spot by a straight walk; 3.9 s hitch) |
| 18:11 | timber post | 8 left-mouse swings with the arming sword | **no skill change** |
| 18:13 | timber post | key 2, 8 swings | *"Your short-blade work improves: level 1."* |
| 18:18 | drill-master | E, `lesson_blade` | -120 copper, *"Your blade work improves: level 26."*; the next lesson costs 124 (*"The lesson is 124 copper and your purse..."*) |
| 18:25-18:26 | (17,18) smithy | **E five times** on *"[E] Work at the Smithy"* | **+26, +26, +26, +27, +27 copper, clock +0/+1, smithing 40 -> 47.5**; a 6th E by the roam: +27 (purse 10 -> 169 in one game minute) |
| 18:32 | sellswords | E on *"[@interact] Talk to the sellsword captain"*, `sign:3` | -80, *"The Grey Lances join your war band: 4 swords until the dawn of day 1999."* (then the policy pressed `break`: *"...the advance lost."*) |
| 18:34 | stables | `groom_destrier` x2 | Bond 55% -> 67% *Battle Trained*, free |
| 18:36 | armory | E on *"Look over the smith's rack"* | no card, no words |
| 19:09 | (-92,15) mill road | W | *"Your lungs burn. Swim up!"* (the road walks into the river); 15.5 s hitch |
| 19:10 | | E on *"Talk to Kenric Wainwright, pedlar bound for Uloholt"*, `greet` | the **same reply as the explorer's farmer**: *"And to you. We are bound for Uloholt, out of Belorgard."* |
| 20:14 | crag (-31,143) | W | **45.6 s hitch**; *"From up here you can see far across the valley."* |
| 20:22-20:53 | lookout (-56,153) | fight by keys: W to the nearest, left mouse | blade 27 -> 31; *"You let the iron great dane axe fall. Press E to take it up."*, *"Gorm: Trust me, sweet suffering saints, gods have mercy - the blood -"*, *"Ketil: Murderer! Seize them!"*; **markers +"Bandit Captain Slain"**; hp 100 -> 79 |
| 20:53 / 22:05 | | E on *"[E] Search Ironhand Cleaver"*, *"Search Crag Skirmisher"* | *"You take 20 coin and 6 things."*, *"You take 18 coin and 7 things."* (iron great axe, sabre, buckler, bread, Bandit Loot x3) |

### Samples (run 1)

| Sample | Played | Where | Purse | HP | Skills | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| 1 h (19:34) | 94 | (-197,47) mill road | 86 | 100 | blade 27, short 1, smithing 49 | 120 for one lesson level; 160 from six forge presses |
| 5 h (23:16) | 316 | bandit lookout | 124 | 79 | blade 31 | captain and two fighters dead by keys; looted |
| 30 h | - | - | - | - | - | not reached in run 1 (see above) |

### Findings (fighter)

1. **broken / runaway money - the forge shift has no cap and takes no time.** Five presses of E at (17,18) under
   *"[E] Work at the Smithy"*: +26/+26/+26/+27/+27 copper with the clock at +0 or +1, smithing +1.5 a press, the
   *"The smith adds 2 copper"* bonus growing to 3. 159 copper a game minute, by holding E. The old fallback
   (`living_valley.gd:3054-3060`, `day_labour` submitted straight away) is what answers: the pick is empty there.
   TradeSkills says a shift is six world hours (`trade_skills.gd:9`).
2. **good - fighting by keys works.** W and the left mouse killed the bandit captain and two fighters at the
   lookout: blade 27 -> 31, a marker *"Bandit Captain Slain"*, bodies to search (*"[E] Search ..."*), loot and coin.
   The training post taught the dagger (level 1 after 8 swings).
3. **dull - the arming sword teaches nothing at the post** (8 swings, no change; the dagger did) and a lesson buys
   one level for 120 (25 -> 26), with the next priced 124: a fight at the lookout gave 4 levels.
4. **too much - "Press E to take it up" for a foe's dropped weapon** comes as a toast in mid-fight with three other
   toasts (*Gorm's* death line, *Ketil's* shout, a level-up) inside two minutes.
5. **dull - the armory rack's prompt (*"Look over the smith's rack"*) opens nothing and says nothing** (18:36).
6. **dull - travellers share one line**: the pedlar and the farmer both answer *"And to you. We are bound for
   Uloholt, out of Belorgard."*
7. **broken (headless) - 45.6 s and 15.5 s hitches** on the way out (see explorer finding 4).
8. **unreachable in this run** - the barrow fight, the wolf den, losing on purpose and the healer (driver fault,
   above). The explorer's barrow defeat shows the defeat path works (*"Someone found you and tended your hurts.
   Hours have passed."*) but with the clock wrong.


## Across the three

### Overwhelming or empty?

Both, at different times. In town the first-timer meets a burst (7 toasts, 6 prompts, 4 panels and 10-15 new
proper names in a ten-minute window, three companions and a dog in half an hour); between bursts there are long
stretches with nothing (65 minutes in the first hour, walks of 10-50 game minutes in the wild with no prompt, and
hours lost to sleeping by mistake). Toasts never piled up (0 cut by the HUD in all runs) and no panel trapped the
player: the overload is in **names and offers**, not in screen clutter.

### The worst, in order

1. **Runaway money**: the forge shift by holding E (fighter F1), plus barrel tips and free companions (first-timer 4-5).
2. **E does what the prompt does not say**: the barrel prompt sleeps the night; a talk prompt opens the dog's card
   (first-timer 1-2). One press, one meaning is the house rule (OWNERS.md); it is not true at the Flagon.
3. **Sleep before midnight skips a day** (explorer 1) and **"Hours have passed" after four minutes** (explorer 3).
4. **The barrow can be walked out of**, and the fall net then spams 8,508 warnings without moving the body
   (first-timer 3).
5. **Hitches of 10-54 s outside town** (explorer 4, fighter 7) - to be checked on a real machine.
6. **A first-timer has no goal on screen**, and E at the Flagon sleeps without asking (first-timer 7-8).

### What was never reached by any of the three

The wizard by clicks; the map's fast travel by clicking a site (M opened the atlas; the drivers cannot click its
drawn sites); the dice table; the hooded fence at night; the healer's cure (the explorer caught Swamp Ague and the
fighter did not get to Matron Edyth in run 1); courtship, homes bought (no one had 200 in hand except by the forge
exploit); factions above standing 0; the standing stones' ritual and the wolf den's "Fight them" card (no prompt
at the hour they came); quick load (F9) after the quick save.

### Errors

0 SCRIPT ERRORs and 0 push_errors in the first-timer run 2, the explorer and the fighter run 1 (`errors` in each
JSON). Warnings: 8,508 FALL-THROUGH warnings in the first-timer's run 1 (finding 3).


## Round 2 (same tree, same seed 11; nothing merged)

New drivers, all keys through the real scene as in round 1 (`how.tp = 0`, `how.code = 0` in every JSON; the
stepping fallback is still counted as `step`):

| Driver | What | Run |
| --- | --- | --- |
| `game/tests/qa/qa_play_repro.gd` | repros (b)-(e): F5 on the green, F9 after walking off; the barrow held-W test; sleep at 23:50; E wherever the HUD names the barrel | ~10 min |
| `game/tests/qa/qa_play_repro2.gd` | repro (a) the forge from the spot where the HUD says *"[E] Work at the Smithy"*; (e) F5 inside a real barrow fight, fight on, F9 | ~5 min |
| `game/tests/qa/qa_play_fighter2.gd` | the fighter past round 1: post, drill-master, the barrow, the wolf den, the roads, losing on purpose, the healer, nights to 30 h | ~15-25 min |
| `game/tests/qa/qa_play_firsttimer60.gd` | the first-timer's first 60 game minutes; first 20 toasts and first 20 prompts in order (`QA_BLIND_E=1`: E at the quest's door even without a prompt) | ~2-5 min |

`qa_play_lib.gd` gained `prompt_log` (each prompt the first time it shows, with the minute) and `seek()` (walk by
keys round a wall: when W toward the goal stops gaining, try 45/90/135 degrees off for a second each). Neither
changes what the round 1 drivers do.

### Round 1's key bugs, re-verified

| # | Round 1 finding | Round 2 | Evidence |
| --- | --- | --- | --- |
| a | Forge shift: no cap, no time (fighter F1) | **CONFIRMED, identical numbers** | `repro2`: at (17,18), HUD *"[E] Work at the Smithy"*, pick `''`, `legacy_key_action` = `forge`. E x5: purse **+26, +26, +26, +27, +27** (130 -> 262), sky clock +0/+1/+0/+0/+0, Chronicle +0 every press, craft skill 40.0 -> 41.5 -> 43.0 -> 44.5 -> 46.0 -> 47.5, journal +1 a press, toast *"You put in a shift at the forge. The smith pays you, and the work goes to market."* Path: `living_valley.gd:3053-3060` submits `day_labour` straight away. One step west, at (15,18), the HUD says *"[E] Descend into Hollowbone Barrow"* and E goes down (the HUD and the key agree there). |
| b | E under the barrel's prompt sleeps the night (first-timer 1) | **CONFIRMED** (1 spot of 4) | `repro`, day 2: at (-19.7,-13.2) HUD *"[@interact] Step up on the performer's barrel"*, pick `''`, legacy `rest`: E -> **clock +480, purse -12**, no card, toast *"You take a room for the night and sleep..."* (07:02 -> 15:05, a sleep by day). At (-18.4,-14.1), (-18.9,-15.7), (-17.3,-14.9) the same prompt opened *"The performer's barrel / A crowd of 3 would hear you now."* At (-17.3,-14.9) the HUD said barrel while the pick said *"[E] Ask Ser Alden of Oakhaven to join you"* (E opened the barrel). Cause unchanged: `valley_family.gd:1066-1076 try_interact` yields to a nearer talker, then `legacy_key_action` rests (`living_valley.gd:3082`). |
| c | Sleep at 23:54 skips a day (explorer 1) | **REFUTED as stated; CONFIRMED with its real cause** | `repro`: sleep at **23:50** with the Chronicle at 23:00 (day-min 1380) woke **07:00 day 2, sky +430, Chronicle +480**: correct. The day is lost only when the Chronicle runs *ahead* of the sky. What puts it ahead is a defeat: `valley_defeat.gd:138-140` advances the living clock `hours * 60` but never moves the sky (`AtmosphereRig.set_hour`), unlike `valley_orientation.gd:128-131`. `fighter2`: downed in the barrow at sky 18:54, Chronicle day-min 1080 -> **1380 by 19:02** (sky +8 min); at 19:36 the Chronicle read 03:00 next day, at 23:38 it read 07:00, after the lookout defeat 11:00, at 00:26 sky it read 12:00 (**12 h ahead**). `sleep_until_morning` (`valley_orientation.gd:118`) then lands a day late. Round 1's explorer had been downed at 23:40 just before his 23:54 sleep: same chain. |
| - | "Hours have passed" after 4 minutes (explorer 3) | **CONFIRMED, same cause** | `fighter2`: toast *"Someone found you and tended your hurts. Hours have passed."* at 18:56; sky clock 18:54 -> 19:02; `last_defeat.hours` = 4 (Chronicle +5 h). The player sees an evening sky and a clock that did not move. |
| d | Walking in the barrow by keys leaves the level (first-timer 3) | **REFUTED: a driver artifact** | `repro`: from the barrow entry (8201,-10) W held 10 s at four headings (0/90/180/270 degrees): moved 2.1/1.5/4.2/2.7 m, the walls stopped him every time, y stayed 2.5, **0 warnings** (no FALL-THROUGH). Round 1's 469 m walk came from the drivers' stepping fallback (`LifeJourney.walk_to`, `tests/life/life_journey.gd:50-62`, which sets the position through walls at y 0 toward a *town* spot) - not from keys. The fall net's 8,508 lines were it fighting the stepping each frame. No game bug found here. |
| e1 | F9 never pressed in round 1 | **WORKS** (one nit) | `repro`: F5 on the green at 18:00 (*"Journey saved."*), walked off and went down the barrow, F9 at 18:08 -> back at (5,16) in town, out of the barrow, purse 130, 0 errors, toast *"Journey restored."*. Nit: the **sky clock does not go back** (18:08 stays 18:08; the Chronicle was in the same hour so it could not show). **A 28.8 s frame** on F9 (30.7 s in `repro2`). |
| e2 | F5 in a fight, then F9 | **WORKS** | `repro2`: in the barrow 1.6 m from a foe, 3 swings, F5 (hp 100, 5 foes, 12 item kinds); fought on 8 min to **hp 19, 3 foes killed, +Shiny Hoard, +Stolen Tools**; F9 -> still below ground at the save spot, **hp 100, 5 foes back, the two loot items gone**, the fight resumes (hp 76 -> 65 within 5 s). Sky clock again not restored (18:29 saved, 18:37 after). |

### Fighter, round 2 (`qa_play_fighter2.gd`, every rule on)

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 18:09 | timber post | 8 left-mouse swings, arming sword | **no skill change** (round 1 confirmed) |
| 18:14 | drill-master | E, `lesson_blade` | -120 (130 -> **10**), *"Your blade work improves: level 26."*; second click *"The lesson is 124 copper and your purse will not cover it."* |
| 18:22 | barrow | E | *"You go down into the Hollowbone Barrow."*, 5 foes in sight |
| 18:36-18:54 | barrow | `seek` by keys round the walls, left mouse | the foes sit behind walls: first round 0 swings; hp 100 -> 56 -> 6 (*"A goblin flings its torch at your feet."*), 4 swings, **down** |
| 18:56 | barrow | (down 2.5 s) | `last_defeat` = `{outcome: rescued, victor: environment, hours: 4, hp: 0.5, coin_taken: 0}`, toast *"Someone found you and tended your hurts. Hours have passed."*; **he wakes where he fell, among the same five, with 1 s of grace** (`living_valley.gd:4268-4270`), hp 50 -> 16 -> 0: **down again** (`_defeat_seq` 2) |
| 19:02 | barrow | E | up into Belorgard **at hp 0, still downed**; a second *"Someone found you..."* toast at 19:03 |
| 19:36-19:41 | wolf den (116,136) | fight by keys | 9 foes; 26 swings, 3 killed, blade 28 -> 30 (*level 28*, *level 29* toasts), hp 50 -> 33; no prompt, no card at the den (19:36) |
| 19:45-22:55 | hunting ground, mill road, east highroad | W, E on fresh prompts | met: boar, the hunting ground (`buy:bow` refused at 10 copper, no words why), the Hunter's Trailhead (`inspect_spoor`: *"Red Deer · Cloven Hoofprint [chevron_hoof ^V] · Fresh 96% · Conf 83%"*), the river (*"Your lungs burn. Swim up!"* on the mill road again), Odile Vane, **pilgrims** (`wild:2`, choices `talk, help, rob, avoid`; *"You walk with them a mile. Their leader says: They say Rosiaholt is starving."*), a fox. **No highwaymen in 3 h 10 of road** (and no card with a `fight` choice) |
| 23:38 | bandit lookout | stand still among them (lose on purpose) | down in 16 s; **robbed twice** (two downs again: `_defeat_seq` 3 -> 4): `{outcome: robbed, victor: brawl, hours: 2, hp: 0.25, coin_taken: 2}`, *"You come to with a lighter purse."*; purse 7 -> 2, hp 25, needs *Hungry*; sky +21 min, Chronicle +4 h |
| 00:26 d2 | Edyth's cottage (-23,13) | E on *"[@interact] Matron Edyth, the healer"* | card *"Matron Edyth Barrow / You look hale enough to me. Come back if a fever takes you."* **at hp 25 of 100**, no buttons |
| 00:33 | Flagon forecourt | E (no prompt shown) | *"The innkeeper shakes their head: a room is 12 copper and your purse cannot pay it."* - the fighter is broke after one lesson and one defeat; run 1 of this driver stopped here at 393 played minutes |

The same driver run twice gave two different evenings (round 1 called the drivers deterministic; they are not:
the frame hitches change what the clock shows on arrival). Run 2: no barrow defeat (the five barrow foes stood
2.4-2.5 m away behind the walls for seven 45 s rounds: **0 swings landed, 0 damage either way**), the wolf den at
20:47 (9 foes, 27 swings, 3 killed, hp 100 -> 90), and on the mill road *"Leofa Wainwright / And to you. We are bound
for the mill, out of Belorgard."* (the travellers' one line again, round 1 fighter F6).

Run 2 went on from there (the driver now earns the room at the forge when the innkeeper refuses):

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 01:07 d2 | bandit lookout | stand still (lose on purpose) | down in 26 s; `{outcome: none, victor: brawl, hours: 0, hp: 0.4}` *"You get back on your feet."* - then, still among them, **down again** (`_defeat_seq` 2): *"You were patched up on credit; the debt is paid from your purse."* (purse 7 -> 0) |
| 01:44 | Edyth (-23,13) | E on *"Matron Edyth, the healer"* | again *"You look hale enough to me..."* **at hp 31** |
| 01:50 | Flagon | E | *"The innkeeper shakes their head: a room is 12 copper..."* |
| 02:04-02:05 | smithy (17,18) | E twice on *"[E] Work at the Smithy"* | +26, +26 (0 -> 52) in one minute: the forge is the broke player's way back |
| 02:17 -> 07:00 | Flagon | E | slept +283, -12 |
| 07:13 / 07:17 | post / drill-master | 6 swings; `lesson_blade` | no skill change; *"The lesson is **136** copper"* (124 yesterday) |
| 07:17 -> 15:33 | Flagon | E (by day) | **slept +480 by day**, -12; toast *"You feel the fever coming on: Swamp Ague"* |
| 15:46 -> 00:07 d3 | Flagon | E | +480, -12 |

### Fighter samples (round 2)

| Sample | Played | Where | Purse | HP | Needs | Skills | Quests / markers |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 h (run 1, 19:02) | 62 | barrow stair | 10 | 0 (downed) | - | blade 27 | Dusk on the Meadow Road / 1 |
| 5 h (run 1, 00:26 d2) | 386 | Edyth's door | 2 | 25 | Hungry | blade 30 | same / 2 |
| 5 h (run 2, 01:44 d2) | 464 | Edyth's door | 0 | 31 | - | blade 30 | same / 2 |
| **30 h (run 2, 00:07 d3)** | **1807** | Flagon | **16** | **31** | **Hungry Parched Swamp Ague** | blade 30, craft 43 (from 2 forge presses) | **still "Dusk on the Meadow Road"** / 2 (the road in, the wayside shrine) |

At 30 hours the fighter has 16 copper, the hit points he had after his second defeat (three paid nights did not
heal him), a fever, blade 30 (25 at the start: +1 bought, +4 at the wolf den), and the first quest still open
(his sleeps were at the Flagon's forecourt but the quest's *"Reach the door of the Sunken Flagon"* never turned
over for him - the first-timer's did, in round 1, during a sleep).

### Findings, round 2 (new)

R1. **broken - a defeat moves the Chronicle hours ahead of the sky, and every clock rule after it is off.**
    `valley_defeat.gd:138-140` (`clock.advance_minutes(hours * 60)`) without `AtmosphereRig.set_hour`. Measured:
    sky +8 min, Chronicle +5 h (barrow); 12 h apart by 00:26. This is the cause of round 1's explorer 1 (sleep skips
    a day) and explorer 3 ("Hours have passed" after 4 minutes).
R2. **broken - waking from a defeat among the same foes downs you again.** Barrow (run 1): *rescued* -> woke where he
    fell, hp 50, 1 s of grace (`living_valley.gd:4264-4268`), down again within 10 s, a second *"Someone found
    you..."*; he then climbed the stair **at hp 0, still downed**. Lookout (run 1): robbed twice, 7 -> 4 -> 2. Lookout
    (run 2): *"You get back on your feet."* then patched up on credit, 7 -> 0. Every defeat in round 2 was a double
    defeat. "Rescued" and "patched up" happen where the enemy still stands.
R3. **broken - the healer does not heal wounds**: *"You look hale enough to me. Come back if a fever takes you."* at
    hp 25/100 and 31/100, no buttons (`valley_needs.gd`, the healer only sells fever remedies). **Sleep does not
    heal either** with every rule on: hp 31 through three paid nights (*"You wake warm, dry and rested."*). With
    the defaults it does (round 1 first-timer: 42 -> 100).
R4. **broken (first E of the game) - E at the quest's door with no prompt rents a room and sleeps 12 h 48.** First-timer
    run A, 18:12 at (-21,-13): HUD empty, pick empty, E -> clock +768, -12, the first hour gone at minute 12. Run B
    reached the same spot with Dain Copper there and got his talk. `legacy_key_action` answers `rest` within 8 m of
    the Flagon whatever the HUD shows (`living_valley.gd:3082`). Same root as round 1 first-timer 1 and 8.
R5. **unreachable - the barrow fight by keys.** The five barrow foes stood 2.4-3.9 m from the entry corridor behind
    its walls; `seek` by keys round the walls got no closer than 2.4 m (fight needs 2 m), 7 rounds x 45 s, 0 swings,
    in run 2; in run 1 the foes came to him (torch thrower) and downed him. Either they are behind something a
    player cannot pass or the way round is longer than a corridor-feel walk; worth a look with eyes.
R6. **unreachable - highwaymen.** 3 h 10 (run 1) and 3 h (run 2) of mill road and east highroad: pilgrims twice
    (`talk, help, rob, avoid`), travellers, beasts; no toll-takers, and no road card offered `fight`. The road
    encounter director's mean is one encounter per ~300 m outside town (`wild_encounter_director.gd:9-12`); the
    pilgrims are the only `wild:` encounter met in ~6 h of road across the two runs.
R7. **too much - the drill-master's price climbs on a broke man**: 120 for one level, 124 the same evening, 136 the next
    morning. One lesson leaves a starting fighter with 10 copper; the only quick money is the forge exploit.
R8. **dull - the timber post teaches the sword nothing** (8 swings day 1, 6 swings on day 2 morning and afternoon: no
    change; round 1 fighter 3 confirmed).
R9. **good - the wolf den fights by keys** (both runs: 9 foes, 26-27 swings, 3 killed, blade +2 and level-up toasts),
    **quick save/load works in town and mid-fight** (repro e1/e2), the innkeeper's refusal says why, and **0 script
    errors, 0 warnings** in all five round 2 runs.
R10. **broken (headless) - the hitches again**: 39.0 s, 36.5 s, 27.3 s, 25.2 s, 13.0 s on the fighter's road legs;
    28.8 s and 30.7 s on F9. Same places as round 1 (leaving town, long walks).

### First-timer, round 2: the first 60 minutes (`qa_play_firsttimer60.gd`)

**Run A (E at the quest's door, as round 1 did).** 18:00 arrive, the cult-leader proclamation toast. 18:08 *"[E]
Look over the stall"*. 18:12 at the Flagon forecourt (-21,-13) (stuck 13 m short by a straight walk; 2.7 s frame):
**no prompt on the HUD, no pick** (round 1 had *"[E] Talk to Dain Copper"* here: Dain was elsewhere this time).
The journal's only objective is *"Reach the door of the Sunken Flagon before full dark."*; he presses E at the door:
**clock +768, d2 07:00, purse -12**, toast *"You take a room for the night and sleep. You wake warm, dry and
rested."* His first hour ended at minute 12, with one E press on a blank prompt.

| Played min | Toasts | Prompts | Keys | Panels | New words |
| --- | --- | --- | --- | --- | --- |
| 0-9 | 1 | 1 | 0 | 0 | 3 |
| 10-19 | 0 | 0 | 1 | 0 | 0 |
| 20-779 | (asleep) | | | | |
| 780-789 | 1 | 0 | 12 | 5 | **79** (I, J, M, K, L panels) |

First toasts, in order: T1 [18:00] *"A proclamation is nailed to the notice board: Cult leader: Odo of Selarthas"*;
T2 [d2 07:00] *"You take a room for the night and sleep. You wake warm, dry and rested."*. First prompts: P1 [18:08]
*"[E] Look over the stall"*. That is all there was before the night was gone.

**Run B (E only under a prompt; Dain Copper was at the door this time).** Counts per ten minutes:

| Played min | Toasts | Prompts | Keys | Panels | New words |
| --- | --- | --- | --- | --- | --- |
| 0-9 | 1 | 1 | 0 | 0 | 3 |
| 10-19 | 1 | 2 | 4 | 1 | 4 |
| 20-29 | 3 | 4 | 16 | 7 | **87** (the I/J/M/K/L panels) |
| 30-39 | **8** | **8** | 13 | 4 | 14 |
| 40-49 | 1 | 3 | 5 | 2 | 4 |
| 50-59 | 6 | 3 | 4 | 1 | 13 |

21 toasts, 18 prompts, 16 distinct panels/cards and **126 new capitalised words in 60 minutes**; 0 errors. Round 1's
"65 empty minutes" (first-timer 9) did not recur: that hour was emptied by the round 1 roam's 40/80 s real-time caps
and a wall, so finding 9 is **refuted as a game fault** (partly a driver one). The burst is real: minutes 28-34 bring
a cutpurse, a dog and a knight into the war band and a lute performance.

First 20 toasts, in order (played minute):

1. [0] *A proclamation is nailed to the notice board: Cult leader: Odo of Selarthas*
2. [14] *The stall is shut for the day. Its keeper is at the Flagon; it opens again in the morning.*
3. [28] *Vespera pockets the money. 'Pleasure doing business. Let's find something worth taking.'*
4. [28] *Vespera the Cutpurse joins your war band.*
5. [28] *Vespera the Cutpurse glances at you. 'Still here. Still watching how you go about things.'*
6. [32] *Patch follows you now. Feed them each day; whistle to call them.*
7. [32] *Patch eats every scrap.*
8. [33] *Alden bows his head. 'Then my blade and my name ride with you.'*
9. [33] *Ser Alden of Oakhaven joins your war band.*
10. [33] *Ser Alden of Oakhaven glances at you. 'Still here. Still watching how you go about things.'*
11. [34] *23 copper in tips from a crowd of 16.*
12. [34] *Orin Forge: "A fair turn."*
13. [38] *Patch eats every scrap.*
14. [44] *You go down into the Hollowbone Barrow.*
15. [54] *Something heavy drops onto you from the dark above!*
16. [57] *The spider spits a rope of silk. It clings to your legs.*
17. [57] *You come back up into Belorgard.*
18. [58] *You put in a shift at the forge. The smith pays you, and the work goes to market.*
19. [59] *Royal Stables: Groomed Destrier — Bond 55% (Steadied)!*
20. [59] *Royal Stables: Groomed Destrier — Bond 67% (Battle Trained)!*

First prompts, in order (18 in the hour):

1. [8] *[E] Look over the stall*
2. [12] *[E] Talk to Dain Copper*
3. [26] *[E] The produce buyer*
4. [28] *[E] Ask Vespera the Cutpurse to join you*
5. [28] *[E] Speak with Vespera the Cutpurse*
6. [32] *[@interact] Kneel by a stray hound*
7. [32] *[@interact] See to Patch*
8. [33] *[E] Ask Ser Alden of Oakhaven to join you*
9. [33] *[E] Speak with Ser Alden of Oakhaven*
10. [33] *[E] Talk to Orin Forge*
11. [34] *[@interact] Step up on the performer's barrel*
12. [38] *[E] Talk to Nell Barrow* - **E opened Patch's card** (pick `talk:children_0`, panel *"Patch / Hunger 0 of 100. Loyalty 80 of 100."*, `feed` x2 at -2 each, loyalty 80 -> 100): round 1 first-timer 2 **confirmed**
13. [40] *[E] Talk to Garren Pike*
14. [40] *[E] Look at the stocks*
15. [44] *[E] Descend into Hollowbone Barrow*
16. [58] *[E] Work at the Smithy*
17. [59] *[E] Look*
18. [60] *[E] Work at the forge* (a second wording for the same forge, a minute after the first)

What a reader of these lists meets: a cult leader and a place name before anything to do; the first help a stall
that is shut; then in six minutes three companions (one a cutpurse paid 40), a dog fed though not hungry, and the
same "Still watching how you go about things" from two of them; a dungeon at minute 44; a trap and a spider; the
forge's free money; a horse bonded in two clicks. Nothing on the list is the quest the journal names.

### Round 1 findings: confirmed or refuted

| Round 1 | Verdict (round 2) |
| --- | --- |
| first-timer 1 (barrel prompt sleeps) | **confirmed** (repro b; 1 spot in 4, +480 min, -12) |
| first-timer 2 (talk prompt opens the dog's card) | **confirmed** (first-timer B, *Talk to Nell Barrow* -> Patch, -4) |
| first-timer 3 (barrow walked out of; 8,508 fall-net lines) | **refuted**: the driver's stepping fallback, not keys (repro d: walls hold, 0 warnings) |
| first-timer 4 (companions in half an hour) | **confirmed** (Vespera 28, Patch 32, Alden 33) |
| first-timer 5 / fighter 1 (forge: no cap, no time) | **confirmed**, same numbers (+26 x3, +27 x2, clock +0/+1) |
| first-timer 8 (E at the Flagon sleeps without asking) | **confirmed and worse**: also with no prompt at all (R4); by day 8 h (fighter run 2 07:17 -> 15:33) |
| first-timer 9 (an empty first hour) | **refuted** as a game fault (run B: 21 toasts, 18 prompts in 60 min) |
| first-timer 11 (jargon first toast) | **confirmed** (same toast at 18:00 in all five runs) |
| explorer 1 (sleep at 23:54 skips a day) | **refuted at 23:50 on its own** (+430, woke 07:00 d2); **confirmed after a defeat**: the cause is R1 |
| explorer 3 ("Hours have passed" in 4 minutes) | **confirmed**: sky +8, Chronicle +5 h (R1) |
| explorer 4 / fighter 7 (hitches) | **confirmed** (R10) |
| fighter 3 (the sword teaches nothing at the post; lessons dear) | **confirmed** (R7, R8) |
| fighter 6 (travellers share one line) | **confirmed** (*"And to you. We are bound for the mill / for Belorgard, out of ..."*) |
| fighter 8 (barrow, den, defeat, healer unreached) | **reached**: den good (R9); defeat double (R2); healer does not heal (R3); barrow fight unreachable by keys in run 2 (R5) |
| "quick load never pressed" | **works**, sky clock not restored, 29-31 s frame (repro e1/e2) |
| "the drivers are deterministic" (fighter, round 1) | **refuted**: same seed, two fighter runs, two different evenings (the hitches move the clock) |

Raw logs are not committed (scratch only); every number above is from a log line of these drivers.



## Round 3 (AUDIT_2 replay on cloud-z-all c43a2c12, 2026-12-22)

Two trees, said per run:
- **Tree A** = `claude/cloud-qa-play1` at `e5f94557` = `cloud-z-all` **c43a2c12** + QA drivers (the first batch of AUDIT_1
  repairs: Z E-rule, Z first hour, X forge, N barrel/dog, Y places, W trade/ruler). Used for a first pass of all four
  drivers; it is kept below only where it shows what the second batch changed.
- **Tree B** = `claude/cloud-qa-play1` at `9e070df6` = `cloud-z-all` **8ad22a4b** (13:27 UTC: + N fix-time, X
  fix-crime, fix-defeat, fix-companions, fix-factions, N fix-healer, fix-land-market) + QA drivers, toolchain re-imported.
  **Every verdict below is graded on tree B** unless it says A.

Headless Linux, Godot 4.8-beta5, llvmpipe, **not GPU-verified**; the CPU was shared with up to three Godot processes of
the other QA agent (frame times are an upper bound). Seed 11, Old Empire, the wizard's defaults. Raw logs stayed in
scratch (`scratchpad/play1/`, tree A logs under `old_tree/`).

### Driver changes (all under `game/tests/qa/`, not registered in CI)

| What | Why |
| --- | --- |
| `qa_play_lib.gd` `boot_clicks()` | **New Journey by button clicks**: Title's `NewGameButton`, the seed typed into `SeedSpin`, the way to begin left open (or an `Experience_<id>` card), `WizardQuickBeginButton` ("Begin Journey"); each a `Button.pressed` emit. Rounds 1-2 of play1 called menu methods (`LJ.begin`/`ZJ.begin`); every round 3 run here boots by clicks. Consequence: the defaults (round 2 fighter/explorer had "every rule on" by method calls; no click path sets 259 knobs). |
| `observe()` | reads the **goal line** (`ValleyHUD.goal_text`/`is_goal_visible`) every frame, logs each change and the exact words at each ten-minute mark; counts frames where no card/panel is open and the goal is blank. Reads the **notice bar** (`toast_bar.cards_shown/shown_texts`) as well as the feedback line. Counts **followers** by the words told ("joins your war band", "follows you now"). Records **both clocks at every step of `_defeat_seq`** (`defeat_events`) and `sky_played` (minutes the sky has shown; a defeat moves only the Chronicle, so `played_min()` runs ahead). |
| `_what_blocks()` | rays at 0.15/0.4/0.8/1.2 m, plus the collider under the feet, `is_on_floor`, ground and body height. |
| `items()` | counts the pack's **goods** (`slot_state.commodities`: meat, hides, flour, a ring) as `goods:<id>`; round 1-2 missed them (a hunt looked like "nothing"). |
| `sleep_flagon()` | presses E **only under the rest's words** (steps round the door by keys until the HUD says Rest), clicks a sleep choice if a card asks first, logs "ASKED" when it does. |
| `names_by_bin()` | new capitalised words never also seen in lower case (a rough proper-name count; it still counts UI words from the I/J/K/L panels, read with that in mind). |
| new drivers | `qa_play_bonds3.gd` (items 3/4: barrel, hound, forge, farrier, E on blank spots, rest twice), `qa_play_firsttimer3.gd` (item 7, to 37 h), `qa_play_explorer3.gd` (item 10: every planned place, every non-fight choice, the waystone walk), `qa_play_fighter3.gd` (barrow, den, captain, defeat clocks, nights to 30 h by the sky; `QA_SKIP_ROADS=1` skips the road leg). |
| merge of `cloud-z-all` 8ad22a4b | Z's edit to `sleep_flagon` (2 m from the door) taken; its `LJ.answer_inn` was **not** kept: it presses E through `_unhandled_input`, not a key. Our `sleep_flagon` reads the Flagon's question (`ValleyRest` card), clicks `sleep` (by day `wait_dusk`, then E by key, then `sleep`) and logs `ASKED [...]`. |

The mended clock (`_step_to` observing every stepped frame) works: a stuck walk shows as `STUCK n m short at (x,y,z)
heading (x,z): <collider per height>` and its stepped frames are ordinary (20-300 ms). No F9 was pressed in round 3, so
`loads` is empty; the waystone trip's 30 s frame (below) is a load in all but name and is listed with the loads.

### Players and hours reached (tree B)

| Player | Driver | Wall | Game time reached | Walks by keys / stepped where stuck | Script errors / warnings |
| --- | --- | --- | --- | --- | --- |
| Bonds probe | `qa_play_bonds3.gd` | ~4 min | d4 07:00 (61 h; 2 waits, 3 nights) | 36 / 1 | 0 / 0 |
| First-timer | `qa_play_firsttimer3.gd` | 385 s | d3 01:42 (**31.7 h**, sky and Chronicle agree) | 75 / 11 | 0 / 0 |
| Explorer | `qa_play_explorer3.gd` | ~25 min | d3 07:00 (**37 h**) | 73 / 18 | 0 / 0 |
| Fighter | `qa_play_fighter3.gd` (`QA_SKIP_ROADS=1`) | 862 s | d3 07:00 (**37 h of sky = 37 h of Chronicle**; round 1-2 never reached 30 h) | 92 / 10 | 0 / 0 |

`how.tp = 0`, `how.code = 0` in every JSON; New Journey by clicks in every run (`boot_info.how = clicks`, boot 72-92 s).
No crash, no stuck modal. Tree A: the same four, 0 errors, 0 crashes (fighter A run 1 to sky d3 03:00; a second fighter
A run was stopped by QA when tree B landed).

### Player 1, the first-timer (tree B)

| Time (played) | What he did | What happened |
| --- | --- | --- |
| 18:00 (0) | arrives at (5,16) | **goal line: "Reach the door of the Sunken Flagon before full dark."**; no toast (the cult-leader proclamation of rounds 1-2 is held to the first morning: the gate shows 8 held, 1 dropped at arrival) |
| 18:11 | W toward the Flagon | stuck 13 m short at (-13.3, 3.3, -5.1) on `VoxelDressing/CraftCollision_64_14` at 0.5 m (knee to chest: market stall dressing) |
| 18:13 (13) | **E at the quest's door, no words on the HUD** | **nothing** (clock +0, purse +0, no panel). Round 2 slept 12 h 48 here. |
| 18:21-18:23 | I, J, M, K, F1, L | each opens, Esc closes; 3.0 s frame on M |
| 18:31 | E "Ask Vespera the Cutpurse to join you", first button `hear` | **a test, not a sale**: "A fat merchant drops his purse... What do you do?"; first answer `answer:return` -> "Then you want a priest, not me. Ask me again when you've grown some teeth." (no join, no charge) |
| 18:36 | E "Kneel by a stray hound", `adopt` | "Patch follows you now." (free; the one free follower) |
| 18:37 | E "Ask Ser Alden of Oakhaven to join you" | **a deed asked**: "The crag bandits prey on the mill road. Bring one of them down, or do some plain good folk will speak of..."; buttons `leave, join` (first is now `leave`) |
| 18:37 -> 19:37 | barrel, `act:lute` | one click = one hour: "An hour on the barrel: 8 copper in tips from a crowd of 16."; second act refused |
| 19:37 | feeds Patch twice | -2 then **refused**: "Patch sniffs the food and turns away: not hungry. You keep your copper." |
| 20:06-20:21 | barrow by E, a look round | trap and spider, hp 100 -> 44, E back up |
| 20:22 -> 02:22 | E "Work at the Smithy" | "You put in a 6-hour shift at the forge." +26, clock +360; prompt then "Work at the Smithy: worked today, again after dawn (06:00)" |
| 02:30 d2 | at the forecourt | goal turns: "Go into the Flagon and be welcomed by Marta Quillfeather." (the first goal still said "before full dark" until 02:30) |
| 02:30 -> 07:00 | E "Rest at the Tavern" | **asked first**: card "A room for the night is 12 copper. You will sleep until first light (07:00)." `sleep, wait_hour, leave` -> slept, -12 |
| 07:00 | E "Rest at the Tavern" again (by day) | **refused by day**: "The rooms are made up for the night and let from dusk (18:00)... wait anywhere with the rest key." `wait_hour, wait_dusk, leave`; first button: +60 min "You wait 1 h. It is 08:00." |
| 08:02 | E "Trade at the stall" | Dain's stall is open by day and sells (grain 3); sold 2 grain at the produce buyer later for 2 each |
| 09:22 | E "Talk to Marta Quillfeather" (outside) | **"Marta has decided you will do. For tonight."**; quest -> "A Night Under the Flagon's Roof", goal "Rest the night at the Sunken Flagon." |
| 09:54-16:54 | farrier `groom_destrier`, forge | groom: an hour, bond 55%, second refused; forge 6 h, +26 |
| 17:07 | barrow, down | 7.3 s frame; **"Someone found you, carried you to safety and tended your hurts. Hours have passed."**: woke in town (12,18) at 21:09 (**+4 h on the sky**), one defeat |
| 21:40 -> 01:42 | barrow again, down | same words, +4 h, carried out, one defeat; F5 "Journey saved." |

Samples: 1 h (played 97, inside the barrel's hour): purse 158, hp 100, **1 follower** (Patch), quest "Dusk on the
Meadow Road". 5 h (played 502): purse 182, hp 44. End (31.7 h): purse 197, hp 50, quest "A Night Under the Flagon's
Roof", 1 follower. Tree A for contrast: Vespera joined for 40 and Alden free in the same minutes (3 followers by
minute 36, 7 toasts in minutes 30-39), and "Rest at the Tavern" slept 8 h by day three times in a row (07:00 -> 15:00
-> 23:00, no question).

#### First hour, per ten played minutes (first-timer, tree B)

| Min | Goal line (exact, at the mark) | Toasts | Distinct prompts | Keys | Panels/cards | New proper names | New systems | Followers |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0-9 | "Reach the door of the Sunken Flagon before full dark." | 0 | 1 | 0 | 0 | 0 | 0 | 0 |
| 10-19 | same | 1 | 1 | 2 | 0 | 1 (Flagon) | 1 (stall) | 0 |
| 20-29 | same | 0 | 3 | 16 | 7 | 1 told (Orin Forge) + ~11 in the panels he opened (Sigrid, Pellaemund, Belorgard, Ciderfall, Dusk on the Meadow Road, Empire of Caeliabrook, Principality, Morawick, Reapmoon, Sunken Flagon) | 7, of which 5 are panels he opened himself (talk, produce buyer) | 0 |
| 30-39 | same | 2 | 7 | 8 | 5 | 5 (Vespera, Vela Loom, Patch, Alden, Oakhaven) | 3 (companions, pet, barrel) | 1 |
| 40-59 | (inside the barrel's hour: one click, no frame) | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

The goal line was on screen in **every frame with no card or panel open** (0 of 2,666 blank; it steps aside under a
card). Against the limits: notices max 2 (<= 4), names within 8 for what the world tells him, followers 1 (free, by a
kneel), systems over 1 in two windows (20-29 counts panels he opened himself; 30-39 offers three: companions, a dog, a
stage).

### Player 2, the explorer (tree B)

| Time | Place | Words on the HUD | Choices pressed | What changed |
| --- | --- | --- | --- | --- |
| 18:07 | walk (5,16) -> waystone (-53,0) | | | **stuck 40.4 m short at (-13.6, 3.3, 8.7) on `FloraCollision/Flora_1_2` at 0.3 m, at 0.1, 0.4, 0.8 and 1.2 m** (a tree trunk's collider on the straight line; on the floor, body y = ground y) - **same spot and collider in both trees** |
| 18:15 | waystone (-51,0) | "[E] Read the wayfarers' waystone" | (read) | toast "Admiralty & Caravan Wayfarer Post — Shipyards & Armadas · Royal Post-Roads & Relays" (unchanged: 10 names in a line) |
| 18:26 | millpond reeds (-62,50) | "[E] Hunt fowl in the millpond reeds" | stalk / track / snares | a miss ("Nothing today here"), sign read, snares "set" (taken next day) |
| 18:44 | gibbet (-144,48) | "[E] Look up at the gibbet" | listen / lay / take | lay **purse -1**; take **+victim_belongings** |
| 18:56 | boar wallow (-140,100) | "[E] Creep up to the boar wallow" | scout / drive (fight not pressed) | words only ("quieter for 10 days") |
| 19:16 | lookout (-66,151) | "[E] Look out over the valley" | (no card) | **+7 map pins** |
| 19:26 | crag camp (-28,150) | "[E] Creep up on the outlaws' camp" | scout / pay | **+pin** warren; **purse -5** safe passage |
| 19:35 | cave mouth (24,156) | "[E] Look into the cave mouth" | peer / mark | **+pin** fishing weir |
| 19:56 | wolf den (112,147) | "[E] Creep up to the wolf den" | scout / drive (fight not pressed) | words only; the fighter's `fight` here: "The pack is up", 9 wolves, 3 killed |
| 20:05 | standing stones (136,145) | "[E] Walk among the standing stones" | ritual / rest / look | **hp 74 -> 99**, **+pin** windmill |
| 20:17 | Stag Hollow (140,94) | "[E] Hunt in Stag Hollow" | stalk / track | **+2 meat, +1 hide** |
| 20:36 | warren (190,30) | "[E] Hunt along the warren bank" | stalk / track / snares | **+1 meat** |
| 20:57 | windmill (192,-72) | "[E] Call at the windmill" | help / buy / news | "Nobody works in the dark"; **-4 +flour** ("You pay and stow the a sack of flour."); **+pin** hillfort |
| 21:18 | hillfort (144,-168) | "[E] Walk the hillfort's banks" | search / view / read | **+old_weapon** |
| 21:50 | wayside shrine (88,-14) | "[E] Kneel at the wayside shrine" | offer / pray | **-2, hp 92 -> 100**; **+pin** barrow. Then see finding B2. |
| 22:33 | fishing weir (-96,-96) | "[E] Check the fishing weir" | help / buy / news | **-4 +fish** |
| 22:48 | waterfall grotto (-73,-155) | "[E] Stand in the spray of the falls" | ritual / rest / look | words only (a "Clear head" boon; hp already full) |
| 23:18 | barrow (-216,-168) | "[E] Kneel at the barrow's stone door" | respects / read (rob not pressed) | words only; read: "The valley remembers: SITUATION threat opens in Pellaemund" (a raw caps id) |
| 07:00 d2 | sleep | "[E] Rest at the Tavern" | asked first, `sleep` | +410 min to 07:00, -12 |
| 08:54 | sacrificial altar (-204,204) | "[E] Approach the stained altar" | listen / lay / take | lay **-1**; take **+ritual_dagger** |
| 11:00 | waystone trip_1 | | | **30.0 s frame**; card "News on arrival: Zanigard / 2.5 hours on the road from Belorgard. It is y  5 m07."; place still "Belorgard Village" at (-53,-1) (round 1 explorer 2 and 6 unchanged) |
| 13:02 -> 07:00 d3 | the Flagon by day | "[E] Rest at the Tavern" | asked: `wait_hour, wait_dusk, leave` -> wait to dusk, E, `sleep` | one sleep, to 07:00 |

**17 of 17 planned places reached by keys; each showed its words and E opened its own card on arrival; 14 gave a
consequence a player sees on a number** (purse, pack, hp, map pins); 3 (wolf den and boar wallow without the fight,
the grotto) give one only in words (a boon, "quieter for 10 days"), the barrow too unless robbed.

### Player 3, the fighter (tree B)

| Time | Place | Action | Result |
| --- | --- | --- | --- |
| 18:10 | timber post | 8 swings | "The post has taught your blade work all it can (it teaches to level 15)..." (round 2's silent post now says why) |
| 18:15 | drill-master | `lesson_blade` twice | -60 -> blade 26, -62 -> blade 27, **clock +0 both** (a lesson takes no time; two in a minute) |
| 18:24-20:02 | barrow | seek + left mouse | 3 rounds of 0 swings (foes behind walls, 2.4-3.7 m), then 88 swings: **5 foes killed** (goblins, skeletons), loot (Shiny Hoard, tribal token, Grave Goods, grave dust), hp 100 -> 33, "The bones knit together, and the skeleton rises again." |
| 20:36 | wolf den | E, `fight` | "The pack is up." 9 wolves, 17 swings, 3 killed, blade 28 -> 30 |
| 21:25 | bandit lookout | fight at hp 24 | **down after 1 swing** (the captain not reached this run) |
| 21:25 -> 23:27 | | (down) | **"You come to with a lighter purse, dumped well clear of the fight."** -14; woke at (-37,108), 46 m from the fight; **one** defeat; sky 21:25 -> 23:27 (+2 h), Chronicle +120: **the clocks agree** |
| 00:25 d2 | lookout, standing still | lose on purpose | **"You were held until a ransom was paid, then turned loose. Half a day is gone."** -3; woke 10:27 (+10 h sky, Chronicle +600); **one** defeat |
| 11:19 | Edyth (-6,11) | E | HUD "[E] Talk to Edyth Barrow" -> talk (no healer card met; hp 30) |
| 11:20 | town | **key N** | card "Pass the time" `wait_hour, wait_dusk, leave`; `wait_hour`: **+60 min**, "You wait 1 h. It is 12:20." |
| 12:35 | drill-master | lesson | refused (purse 11) |
| 12:40 -> 18:40 | forge | E | 6 h shift, +26 |
| 21:01 -> 07:00 d3 | Flagon | E under "Rest at the Tavern" | asked: `sleep, wait_hour, leave`; slept 599 min, -12, **hp 30 -> 100** |

Samples: 1 h (in the barrow, 0 swings yet): purse 28, hp 100. 5 h (23:27): purse 14, hp 25, robbed once. **30 h
(37 h, d3 07:00): purse 25, hp 100, blade 31, smithing 41.5, quest "A Cup at the Sunken Flagon"**, 2 defeats, sky and
Chronicle both at d3 07:00. Tree A for contrast (same seed and steps): the barrow defeat was **5 downs in 40 s**
(rescued, down, robbed 28 -> 7, rescued, down), the lookout fight **7 downs in 40 s** and losing on purpose **7 more**:
20 defeats in all, each moving the Chronicle 2-4 h while the sky moved 6-9 min, the Chronicle 34 h ahead of the sky by
d3 02:00.

### First hour counts, explorer and fighter (tree B, per ten played minutes: toasts / prompts / keys / panels / followers)

| Min | Explorer | Fighter |
| --- | --- | --- |
| 0-9 | 0 / 1 / 2 / 1 / 0 | 0 / 6 / 7 / 0 / 0 |
| 10-19 | 2 / 3 / 3 / 2 / 0 (10 names in the waystone's one toast and card) | 2 / 1 / 3 / 1 / 0 |
| 20-29 | 1 / 3 / 4 / 1 / 0 | 1 / 4 / 1 / 0 / 0 |
| 30-39 | 1 / 1 / 1 / 0 / 0 | in the barrow (W and the mouse; no toast) |
| 40-49 | 1 / 2 / 4 / 1 / 0 | same |
| 50-59 | 1 / 1 / 4 / 1 / 0 | same |

### AUDIT_1 items (graded on tree B)

| Item | Verdict | Steps and evidence |
| --- | --- | --- |
| **3** E does what the prompt says | **HALF** | Closed where QA met it before: E with a blank HUD did nothing **7 of 7** times round the Flagon's forecourt (bonds, clock +0, purse +0, no panel) and at the quest's door (first-timer 18:13); barrel prompt -> barrel card every time (0 rooms rented); "Talk to Nell Barrow" -> Patch did not recur. **Still open at the wayside shrine (88,-14)**: after the place's card closed, the HUD said "[E] Kneel at the wayside shrine" while the valley's pick was "[E] Look over the old shrine" (`rehost:shrine`); E opened **"Elder Moss Standing-Stone Wayshrine"**, a second shrine card from another system, whose `read_celestial_alignment` pressed 4 times gave 4 toasts "Elder Moss Wayshrine: Read waxing gibbous alignment & charted The Tide-Drifter / Reed-Coil Wyrm / Smith's Rest / Antlered King" (both trees, same spot). |
| **4** forge, barrel, pet, horse | **CLOSED** | Forge: E -> "You put in a 6-hour shift at the forge." +26, **clock +360**, smithing +1.5; E twice more -> "You have worked your shift today. The smith has work again after dawn (06:00).", +0. Barrel: `act:lute` **+60 min, +7** (crowd 14; cap 14); a second act the same night `ok=false`, +0. Dog: fed at hunger 15 -> -2, loyalty 60 -> 70; fed full **refused**, "You keep your copper.", +0 x2. Horse: groom **+60 min**, bond 55%; second groom `ok=false`, bond unchanged. "When tired" not tested (no stamina on the actor to read). Not closed by this item but next to it: the drill-master sells two lessons in a minute with no time (-60, -62, blade 25 -> 27). |
| **7** first hour | **HALF** | Closed: one goal on screen at all times (0 blank free frames in 2,666); ambient notices held (8 held, 1 dropped at arrival; the proclamation waits for morning); notices <= 2 per ten minutes; one free follower (Patch, by a kneel); Vespera now tests you ("What do you do?") and Alden asks a deed ("Bring one of them down"). Open: **3 new systems in minutes 30-39** (companions, pet, stage) against "at most 1"; the goal's words go stale ("...before full dark." shown until 02:30, finding B1); the waystone's toast still puts 10 names in one line (explorer minutes 10-19). |
| **8** time and sleep (and the defeat part) | **CLOSED** (sleep, wait, defeat) | Wait key: N opens "Pass the time" (`wait_hour, wait_dusk/wait_dawn, wait_midday, leave`), `wait_hour` **+60** on both clocks, "You wait 1 h. It is 12:20." Sleep: E under "Rest at the Tavern" **asks first** ("A room for the night is 12 copper. You will sleep until first light (07:00)."); by day **refused** ("let from dusk (18:00)... wait anywhere with the rest key"); bonds took 3 nights in 3 days, one sleep each, none lost (d2 07:00, d3 07:00, d4 07:00). Defeat: **one defeat per fall** in 4 falls (first-timer x2, fighter x2: `downs_in_40s` = 1), each woken **away from the foes** ("carried you to safety", "dumped well clear of the fight", "held until a ransom was paid"), and **the words agree with the clock**: "Hours have passed" = +4 h sky; "lighter purse" = +2 h sky and Chronicle +120; "Half a day is gone" = +10 h sky and Chronicle +600. Tree A had 20 defeats in three falls and the Chronicle 34 h ahead. |
| **10** places | **CLOSED** (with notes) | 17 of 17 planned places by keys, words and card each; 14 with a consequence on a number (table above); the three that change only words (wolf den/boar wallow without the fight, the grotto) have a fight or a boon as their act. Notes: writing slips ("stow the a sack of flour", "SITUATION threat opens in Pellaemund", "ARMY      the Empire of Caeliabrook raises a host" in the windmill's news); boons are told only in brackets in the card text. No caravan met in 37 h ("[E] Meet the caravan" not seen). |
| waystone stuck spot | **found** | Both trees, explorer from the arrival spot: **stuck 40.4 m short at (-13.6, 3.3, 8.7) heading (-53, 0) on `FloraCollision/Flora_1_2`**, 0.3 m ahead at all four heights (0.1-1.2 m), standing on `ValleyTerrainCollision`. It is a flora (tree) collider on the straight line; a player turns round a tree, so this is a game fault only if no trunk is drawn there (PC). 18 stuck walks in the explorer B run: 12 on `FloraCollision/*` (trees), 3 on `VoxelDressing/BoundaryCollision_*`, 2 on `VoxelDressing/CraftCollision_*`, 1 on terrain. |

### New findings (round 3)

B1. **broken - the first goal goes stale and the second sits behind another prompt.** "Reach the door of the Sunken
    Flagon before full dark." stays the goal line until the player stands right at the door (first-timer: 18:00 ->
    d2 02:30, 8 h after full dark; he stood 4 m from the door at 18:13 and it did not count). The second goal, "Go
    into the Flagon...", is met by talking to Marta outside (09:22); "[E] Enter the Sunken Flagon" never showed on any
    player's HUD in round 3 (it shows within 1.6 m of the door, `flagon_door.gd:30`; "Rest at the Tavern" owns the
    forecourt). **Z (orientation).**
B2. **broken (item 3) - two shrines answer one E at the wayside shrine (88,-14).** HUD "[E] Kneel at the wayside
    shrine", pick "[E] Look over the old shrine" (`rehost:shrine`), E -> "Elder Moss Standing-Stone Wayshrine" card;
    its `read_celestial_alignment` is free and repeatable (4 presses, 4 jargon toasts, clock +0). Both trees. **Z
    (E-rule, `rehost`) with Y (places).**
B3. **too much - the drill-master sells levels with no time**: two lessons in one minute, -60 and -62, blade 25 -> 27,
    clock +0 (both trees). The forge now takes 6 h; a lesson should take its hour too. **X.**
B4. **dull - the barrow's foes sit behind walls for the first 30-40 minutes** (fighter, both trees: 3 rounds of 0
    swings at 2.4-3.7 m) before they come out; round 2 R5 stands in part. **PC dungeons lane / K.**
B5. **broken (writing) - Y's place texts**: "You pay and stow the a sack of flour." / "...the a string of fish."
    (windmill, weir); "The valley remembers: SITUATION threat opens in Pellaemund" (barrow `read`); "ARMY      the
    Empire of Caeliabrook raises a host of 174 at Pellaemund" (windmill and weir `news`). **Y.**
B6. **broken (unchanged) - the trip to Zanigard**: a 30.0 s frame on `trip_1`, "It is y  5 m07." on the arrival card,
    the place still reads "Belorgard Village" at (-53,-1). **Z / lead (item 2), U (roads).**
B7. **dull - "No sign now of the ghost / toll-takers / refugees / pilgrims / hunters you saw on the open country."**
    for parties the player never spoke to (round 1 explorer 11, reworded, still there). **W (road party).**
B8. **dull - the healer is a talk**: at Matron Edyth's spot by day the HUD says "[E] Talk to Edyth Barrow" and opens
    dialogue; the fighter at hp 30 met no healer card (N fix-healer may need its own prompt; not graded). **N.**
B9. **good** - the forge's prompt tells when ("worked today, again after dawn (06:00)"); the post says why it stops
    teaching; Dain's stall is open by day and sells; the defeat lines now say where you woke and what it cost; sleep
    heals (30 -> 100).

### Frames (mended clock; headless, shared CPU)

| Run (tree B) | Frames over 1 s (ms, what) |
| --- | --- |
| First-timer | 3,033 (M, the atlas), 2,858 (E into the barrow), 3,554 (walking in town, d2 09:20), **7,325 (the barrow defeat, d2 17:07)**, 2,632 (barrow defeat, d3 01:42) |
| Explorer | 2,540 (M at arrival), 2,106 and 9,088 (the wake after a sleep), 1,215 (M), **30,002 (waystone trip_1 -> Zanigard: a load, listed here)** |
| Fighter | 2,276 (E into the barrow), 4,890 (the wake after a sleep) |

**No frame over 3.6 s while walking out of town in 37 h** (round 1: 54 s, 25 s, 18 s...; round 2: 39 s, 36 s, 27 s).
The old drivers counted a stuck stepped walk as one frame; with that mended, what is left are the atlas (2.5-3 s),
going down a stair (2.3-2.9 s), the wake after a sleep (2-9 s), a defeat in the barrow (7.3 s) and the trip (30 s).
Loads (F9): none pressed.

### What the PC must look at

1. **(-13.6, 8.7), Belorgard's green, facing west toward the waystone (-53,0)**, New Journey defaults, any hour: is a
   tree trunk drawn 0.3 m ahead where `FloraCollision/Flora_1_2` stops the body? Photograph from the arrival spot
   (5,16) walking straight at the waystone. Same question at (-110.6, 48.3) heading west and (-98.2, 128.9) heading
   to the lookout.
2. **The wayside shrine (88,-14) at ~21:50**: stand where "[E] Kneel at the wayside shrine" shows, open and close its
   card, press E again: photograph the HUD words and the card that opens (B2).
3. **The Flagon forecourt at 18:13 on day 1**: stand 4 m from the door (-21,-13): the goal line still says "Reach the
   door"; then step to the door: where does "[E] Enter the Sunken Flagon" show, if anywhere (B1)?
4. **The waystone's trip** (E, trip_1, day 2 morning): time the frame, photograph the arrival card's date line and the
   place name (B6).
5. **The barrow**: a defeat inside (7.3 s frame) and the wake "carried you to safety" at (12,18) - check the fade/black
   screen covers the jump.
