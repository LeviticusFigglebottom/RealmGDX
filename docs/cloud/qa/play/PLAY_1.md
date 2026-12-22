# PLAY_1: three players, played headless by keys (QA audit, 22 December)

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
