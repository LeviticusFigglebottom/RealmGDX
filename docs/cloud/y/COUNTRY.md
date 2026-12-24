# The country, counted as a player meets it: the "before" (lane Y, 2026-12-22)

Owner's order (INBOX_Y 07:05, item 1): ride every road from Belorgard through three towns and back, three seeds; for each
ten minutes, what he meets, what he can do with it, and how long nothing at all happens. The aim: **something worth a
look every 2-3 minutes, something to act on every ~5 minutes, and quiet stretches that are meant.**

This is the **before**. Base: `claude/cloud-y-country-count` at d0b97bfe2 (cloud-z-all b274da63 plus Y's road-party
fix), `REALM_REGION=1`. The two branches now putting Y's encounters and places into the country
(`claude/cloud-y-country-enc`, `claude/cloud-y-country-places`) get measured with the same command afterwards.

## Headline

| seed | loop (all three outlying towns) | road | played | looks / 10 min | look moments / 10 min (one every) | acts / 10 min | longest nothing | longest with no look moment | non-encounter looks: longest wait |
|---|---|---|---|---|---|---|---|---|---|
| 11 | Belunford, Halafell, Beliawyn | 4.1 km | 13.7 min | 29.2 | 15.3 (39 s) | 3.7 | 72 s | 85 s | 186 s (Halafell to Belorgard's basin, 10.3-13.4 min) |
| 13 | Alistead, Osundor, Osustead | 5.1 km | 17.3 min | 27.8 | 14.5 (41 s) | 6.9 | 58 s | 81 s | 322 s (Osundor to Osustead, 8.4-13.7 min) |
| 5 | Fenarbrook, Uliamund, Evorias | 3.2 km | 11.1 min | 29.6 | 16.2 (37 s) | 2.7 | 67 s | 79 s | 148 s (Uliamund to Evorias, 5.0-7.5 min) |

All three on foot: New Journey gives the player 130 copper and the only horse a player can reach (Bramble at Harrow's
Stable) costs 150. No tool failure on any seed; no SCRIPT ERROR. Seed 11 was run three times and gave the same numbers
each time (the walk is deterministic).

**Against the aim, in one line each:**
- *A look every 2-3 minutes*: by count, far over it: a look moment every 37-41 s. By kind, far under it: half to two
  thirds of them are the same thing, a wild encounter set 25-26 m ahead of the player about once a minute (10-14 a
  loop), each followed ~30 s later by its echo toast "No sign now of the ... you saw on the open country". Take the
  encounters out and the longest waits for anything else are 2.5 to 5.4 minutes (and what else there is: the
  farmstead, a town's edge, a midnight notice toast, thirst).
- *Something to act on every ~5 minutes*: 2.7-6.9 prompts per ten minutes, but almost all of them in Belorgard's own
  street (a stall, residents, the bridge-warden, the caravan at the east gate). **Out in the country: 3, 0 and 1 prompts
  in the three loops**, every one of them an encounter that happened to stand on the line he walked (Speak with the
  hunters / toll-takers / road watch, Approach the hooded figures). Every encounter could be walked to and spoken with
  (about one a minute), so the country is over-supplied with *possible* acts of one kind and has no other.
- *Quiet stretches that are meant*: none. The longest stretch with nothing at all is 58-72 s: on seed 11 from the
  wayside shrine at Belorgard's east edge to the first encounter (0.4-1.6 min), on seeds 13 and 5 just out of Osundor
  (8.4-9.3 min) and Evorias (8.1-9.3 min). The encounter director's quiet stretch (150 m, or 20 game minutes, which is
  25 s of play) is all the quiet there is; it is a gap, not a stretch made to be quiet.

## Method

**The tool**: `game/tests/wild/tools/country_count.gd` (a SceneTree script; not a CI test, not named `test_*`, not
registered). Re-run, one seed at a time (about 6-20 min wall each on the shared 4 cores; it writes JSON and prints a
`COUNT SUMMARY` and `COUNT BIN` lines):

```
export GODOT=/home/user/.cache/realmgdx-cloud/godot/godot
for s in 11 13 5; do
  REALM_REGION=1 XDG_DATA_HOME="$(mktemp -d)" timeout 5400 $GODOT --headless --fixed-fps 60 --path game \
    --script res://tests/wild/tools/country_count.gd -- seed=$s out=/abs/path/country_$s.json
done
```

Options: `preset=old_empire` (default), `towns=3`, `cap_min=120` (played-minute cap, recorded as a failure if hit),
`probe=1` (boot, print the towns, the road graph and the planned loop, quit). Seed also from env `COUNT_SEED`.

**As a player** (AUDIT1 rule 1): New Journey through the wizard by clicks (`ZJ.begin`: preset, seed, every lane's rule
picked on the option buttons, a background of the market_craft family, Launch), the journey's own encounter rate (1).
Whatever New Journey has up at the start is closed by Esc (nothing was up on any seed). The horse is tried the
player's way: to the stable's rail, E, the card's Buy, Saddle, then E beside her; the tool records why not (here: the
purse). Then the road by keys: `move_forward` and `sprint` held, the camera and facing turned each physics frame toward
the next road point 3 m ahead (6 m when riding), as `qa_play_lib.walk_keys` does. A card or panel that opens on the
way is counted and closed by Esc. Where the body makes no progress for 4 played seconds, the stepping fallback
(`LifeJourney.walk_to`, three road points on; on a horse, the horse set on) carries it, and each such step is counted
and placed (listed per seed below: 1-4 a seed, the first always the stall beside the start at (17, 0)).

**The roads**: the region design's `road_splines` (basin and region merged) and every settlement's streets, cut to 6 m
points, joined where two come within 14 m; Dijkstra (`settlement_walk.gd`'s graph). The three outlying towns nearest
Belorgard by road, in the shortest loop order (all orders tried); each seed has exactly three outlying towns, so all
three were visited. The leg ends at the town's centre, then the next leg starts from there. The loop rides the roads
that join the towns; the spur trails to the dungeon mouths are not ridden.

**Time**: played time is the physics frames run since the walk began divided by 60, with `--fixed-fps 60` so every
frame is exactly a sixtieth of a second of play whatever the wall clock does (the first frame of the walk can take up
to 2.5 wall minutes while the country streams in; it counts as 1/60 s, which is what a player at 60 fps would see apart from
the hitch). Wall seconds are printed beside it. The game clock is the HUD's (Chronicle minute refined by the sky's hour):
one game minute is 1.25 s of play, so **ten played minutes are eight game hours**. New Journey starts at 18:00 (dusk, by
design), so every loop was walked by night, into the small hours or the next dawn.

**What counts**:
- *look*: a new toast line; an encounter once in sight (80 m; they are placed 25-26 m ahead, so in sight at once); a
  road party standing; a place found (Y's places store); a set piece passed within 30 m (the region design's sites:
  farmstead and dungeon mouths; Y's places and nests); a town entered (Belorgard's 85 m circle, or an outlying town by
  `hamlet_containing`; Belorgard's basin is not a town); a moving group of the road traffic within 20 m (headless runs
  draw nobody, so moving and placed is counted, as a player with a screen would see it).
- *act*: an interact prompt as it appears on the HUD (the same words again only after 30 s without them); a card or
  panel that opens by itself.
- *look moment*: looks that are not an echo ("No sign now of ..."), those within 10 s of the moment's first look counted
  once (the shrine's set piece, its "Found:" toast and its store entry are one moment).
- *nothing at all*: the gaps between any two looks or acts (draw-log lines not counted), clipped to each bin.
- *draw* lines (logged, not counted): every encounter drawn, with its distance, whether inside a town, and its road.

Output JSON (`summary.bins`, `legs`, `events` with time, clock, place, leg; `plan.set_piece_list` with each set piece's
closest approach; `stuck`, `failures`, `errors`). The "before" JSON is in the session scratchpad
(`cc/seed{11,13,5}.json`); the tables below are made from it.

## The gaps, by place and time

1. **The encounters are the whole country, and they come too often.** 14, 14 and 10 encounters in loops of 13.7, 17.3
   and 11.1 played minutes: one every 280-360 m, on average every 60-75 s on foot and 35-60 s apart on the open road
   (on a horse at 9.6 m/s, one every 30-40 s). Each is placed 25-26 m ahead, waiting; each is passed; each is told
   again ~30 s later as "No sign now of the X you saw on the open country" (leave_behind 120 m). Kinds repeat
   within minutes (seed 13, Osundor through Osustead to Belorgard: road watch, toll-takers, beast, hunters, pilgrims, road watch, toll-takers, beast). By the pacing data
   (`data/surfacing/wild_encounters.json`: quiet_m 150 + extra_m 150, quiet_min 20 game min) the time floor is 25 s of
   play, so in the country only the metres hold them back.
2. **Encounters fire inside the outlying towns** (the encounters' town is only Belorgard's 85 m circle):
   seed 5, highwaymen ("toll-takers") **7 m from Uliamund's centre** at (-5, 585), 5.1 min; seed 13, a beast on its kill
   inside Alistead at (640, 0), 2.5 min, and pilgrims inside Osustead at (-213, 587), 12.9 min; seed 11, cultists
   ("Approach the hooded figures") at (246, -519) and highwaymen at (254, -519), both on Halafell's edge 61-63 m from its
   centre, 7.0 and 10.4 min, two seconds before "entered Halafell"; a road watch 55 m from Belunford (515, 238).
3. **The encounters do not know the region's roads**: every encounter outside the basin has road '' and is told "on the
   open country"; only those on the basin's six roads have a road name ("the caravan highroad", "the mill road").
4. **Places only in the valley.** Every one of Y's places (11-13 a seed) and all five nests lie inside Belorgard's 512 m
   basin, and the nests and several places sit at the same spots on every seed (nests at (190, 30), (-62, 50),
   (140, 94), (112, 147), (-140, 100); bandit camp (-28, 150); standing stones (136, 145); waterfall grotto (-73, -155)).
   On the loops he found one or two: the wayside shrine at (88, -14) on every seed (0.3-0.4 min, the first thing he
   meets), and the gibbet cage at (-228, 60) on seed 5 (10.1 min). **Outside the basin the only set pieces are one
   farmstead a seed** (passed at 24-26 m: seed 11 (566, -10) 2.2 min, seed 13 (510, -49) 1.8 min, seed 5 (455, 135)
   2.9 min) **and three dungeon mouths**, each at the end of its own trail, never nearer the loop than 263-1100 m.
   Between the outlying towns there is nothing to find at all.
5. **Long country roads with nothing but encounters**: seed 13, Osundor to Osustead (1376 m, 8.4-13.0 min): five
   encounters, no other look and no prompt; with thirst at 13.7 min the wait for anything not an encounter is 322 s.
   Seed 11, Halafell back to Belorgard's basin (10.3-13.4 min, 186 s). Seed 5, Uliamund to Evorias (5.0-7.5 min,
   148 s).
6. **Nobody on the region's roads.** The road traffic runs on the basin's six roads only (12 groups; at night 5-12 of
   them moving). He passed 8 travellers on seed 13, all on the east highroad and the mill road inside the basin
   (0.4-0.9 min and 4.7-6.0 min and on the way home at 16.6-16.9 min), and none on seeds 11 and 5. Between the towns
   no carter, pilgrim or hunter of the traffic is ever met; the only people on those roads are the encounters.
7. **Arriving in a town is not told.** "Entered X" here is the tool's own reading of `hamlet_containing`; no toast,
   no banner, no prompt meets him at Belunford, Halafell, Beliawyn, Alistead, Osundor, Osustead, Fenarbrook, Uliamund or
   Evorias (at night; their stalls and people gave him no prompt on the line from edge to centre either). Belorgard is
   the opposite: coming home he is greeted by the bridge-warden's toll toast (seeds 13 and 5) and three or four prompts
   in 30 s.
8. **No horse.** 130 copper against Bramble's 150 on every seed; a player starts on foot. (When the after-branches
   are measured the same, the walking speed holds the comparison fair.)
9. **Night.** New Journey starts at 18:00; a player who sets out at once walks every one of these roads in the dark,
   and the few non-encounter toasts are the night's: a proclamation at midnight (seed 11 "Curfew" at 21:00, "Refugees from
   Rosiaholt" at 00:00; seed 5 "A spotted fever is going round Belorgard" at 00:00) and "Your mouth is dry" at 05:00.
10. **Where the walker stuck** (stepping fallback, counted): the stall beside the start (17, 0) on every seed; Halafell's
    north-east edge (286, -520) seed 11; Evorias's centre (-583, 296) twice, seed 5; Belorgard's west bridge (-81, 8),
    seed 5.

## What each road felt like

- **Belorgard's east gate** (all seeds, 0-1.5 min): the liveliest minute of every loop and the only planned one: a
  stall, residents, the wayside shrine found at the gate, the caravan at the east gate, a traveller or two on the
  highroad (seed 13). Then 60-70 s of nothing until the first encounter.
- **Out to the first town** (2-3 min): encounter, farmstead at ~25 m, echo, encounter, town. Reads busy on the count;
  in the game it is "someone stands on the road ahead" twice, in the dark.
- **Town to town** (2-6 min each): only encounters, about one a minute, then their echoes. A town arrives without a word.
  The longest (seed 13 Alistead to Osundor, 1.7 km, crossing back through Belorgard) is the only one with variety, and
  all of it is Belorgard's: the patrol at its gate, the quiet man by the well, the bridge-warden, the caravan at the
  west gate, a cart on the mill road.
- **The road home** (3-5 min): the same; the basin edge brings back a named road ("the caravan highroad", "the mill
  road"), a broken cart, a found gibbet cage (seed 5), Belorgard's toll.

So: alive by count, not by variety; overwhelming in one kind (an encounter about once a minute, each told twice), empty in all the
others (places, travellers, towns' own welcome), and with no quiet that is meant.

## Per seed: ten-minute tables, legs, timeline

The loops are 11-17 played minutes on foot, so each has one full ten-minute bin and one short one; the leg table and
the timeline give the finer grain. "met (look)" counts every look by kind; "could act on" lists the distinct prompts.


### Seed 11: Belorgard -> Belunford -> Halafell -> Beliawyn -> Belorgard

- Route 4056 m by road (3954 m moved), **walk** (the purse holds 130 copper; Bramble costs 150 (no other horse a player can reach at the start)).
- Played 13.7 min (game clock d1 18:04 to d2 04:50, 658 game min); wall 579 s.
- Looks 40 (29.2 per 10 min), of them 14 echoes ("No sign now of ..."); **21 look moments** (15.3 per 10 min, one every 39 s). Acts 5 (3.7 per 10 min).
- Longest nothing at all: 72 s; longest without a look moment: 85 s. Stepping fallback 2x; failures 0; script errors 0.

| minutes (played) | game clock | metres | met (look) | could act on | longest nothing |
|---|---|---|---|---|---|
| 0-10.0 | d1 18:04 - d2 01:42 | 2903 | 27 (9 encounter, 8 echo toast, 4 town, 3 toast, 2 setpiece, 1 found) | 3: Approach the hooded figures; Look over the stall; Speak with the hunters | 72 s (0.4-1.6 min) |
| 10-13.7 | d2 02:06 - d2 04:50 | 1051 | 13 (6 echo toast, 5 encounter, 2 town) | 2: Speak with the carter; Speak with the toll-takers | 34 s (10.4-11.0 min) |

By leg:

| leg | played | metres | look moments | encounters drawn | acts | stuck |
|---|---|---|---|---|---|---|
| Belorgard -> Belunford | 3.2 min | 887 | 5 | 3 | 1 | 1 |
| Belunford -> Halafell | 3.4 min | 1026 | 5 | 3 | 1 | 0 |
| Halafell -> Beliawyn | 2.1 min | 614 | 4 | 2 | 1 | 0 |
| Beliawyn -> Belorgard | 4.9 min | 1428 | 7 | 6 | 2 | 1 |

Timeline (played minutes, game clock; looks, acts and draws; the echo toasts and "passed within 40 m" lines left out):

```
  0.1 min d1 18:04 act  prompt    [E] Look over the stall                                                (15, 0)
  0.3 min d1 18:16 look setpiece  place:wayshrine wp:wayshrine                                           (88, -14)
  0.4 min d1 18:19 look toast     Found: The wayside shrine                                              (75, -6)
  0.4 min d1 18:19 look found     a place found (1 now): ["wp:wayshrine"]                                (75, -6)
  1.6 min d1 19:17 draw encounter drawn: hunters, 25 m away, open country, road ''                       (440, -86)
  1.6 min d1 19:17 look encounter in sight: hunters (25 m)                                               (440, -86)
  2.2 min d1 19:45 look setpiece  site:farmstead farmstead_565_-10                                       (566, -10)
  2.4 min d1 19:55 draw encounter drawn: refugees, 26 m away, open country, road ''                      (540, 66)
  2.4 min d1 19:55 look encounter in sight: refugees (26 m)                                              (540, 66)
  3.0 min d1 20:24 draw encounter drawn: patrol, 26 m away, open country, road ''                        (515, 238)
  3.0 min d1 20:24 look encounter in sight: patrol (26 m)                                                (515, 238)
  3.1 min d1 20:29 look town      entered Belunford                                                      (510, 243)
  3.7 min d1 21:00 look toast     A proclamation is nailed to the notice board: Curfew                   (540, 149)
  3.9 min d1 21:09 draw encounter drawn: beast_on_kill, 26 m away, open country, road ''                 (540, 65)
  3.9 min d1 21:09 look encounter in sight: beast_on_kill (26 m)                                         (540, 65)
  4.7 min d1 21:44 draw encounter drawn: highwaymen, 26 m away, open country, road ''                    (457, -80)
  4.7 min d1 21:44 look encounter in sight: highwaymen (26 m)                                            (457, -80)
  6.1 min d1 22:52 draw encounter drawn: hunters, 26 m away, open country, road ''                       (337, -457)
  6.1 min d1 22:52 look encounter in sight: hunters (26 m)                                               (337, -457)
  6.2 min d1 22:56 act  prompt    [E] Speak with the hunters                                             (338, -453)
  6.5 min d1 23:13 look town      entered Halafell                                                       (280, -540)
  7.0 min d1 23:35 draw encounter drawn: cultists, 26 m away, open country, road ''                      (246, -519)
  7.0 min d1 23:35 look encounter in sight: cultists (26 m)                                              (246, -519)
  7.0 min d1 23:39 act  prompt    [E] Approach the hooded figures                                        (250, -522)
  7.1 min d1 23:41 look town      entered Halafell                                                       (240, -523)
  7.5 min d2 00:00 look toast     A proclamation is nailed to the notice board: Refugees from Rosiaholt  (138, -583)
  7.9 min d2 00:18 draw encounter drawn: refugees, 26 m away, open country, road ''                      (28, -669)
  7.9 min d2 00:18 look encounter in sight: refugees (26 m)                                              (28, -669)
  8.6 min d2 00:53 look town      entered Beliawyn                                                       (-141, -754)
  9.6 min d2 01:42 draw encounter drawn: beast_on_kill, 26 m away, open country, road ''                 (77, -646)
  9.6 min d2 01:42 look encounter in sight: beast_on_kill (26 m)                                         (77, -646)
 10.3 min d2 02:14 look town      entered Halafell                                                       (208, -534)
 10.4 min d2 02:18 draw encounter drawn: highwaymen, 26 m away, open country, road ''                    (254, -519)
 10.4 min d2 02:18 look encounter in sight: highwaymen (26 m)                                            (254, -519)
 10.4 min d2 02:21 act  prompt    [E] Speak with the toll-takers                                         (250, -522)
 11.0 min d2 02:51 draw encounter drawn: hunters, 26 m away, open country, road ''                       (356, -400)
 11.0 min d2 02:51 look encounter in sight: hunters (26 m)                                               (356, -400)
 11.8 min d2 03:26 draw encounter drawn: duel, 26 m away, open country, road ''                          (396, -183)
 11.8 min d2 03:26 look encounter in sight: duel (26 m)                                                  (396, -183)
 12.5 min d2 04:01 draw encounter drawn: pilgrims, 26 m away, open country, road ''                      (323, -24)
 12.5 min d2 04:01 look encounter in sight: pilgrims (26 m)                                              (323, -24)
 13.0 min d2 04:27 draw encounter drawn: broken_cart, 25 m away, inside hamlet Belorgard's basin, road ' (163, -13)
 13.0 min d2 04:27 look encounter in sight: broken_cart (25 m)                                           (163, -13)
 13.1 min d2 04:30 act  prompt    [E] Speak with the carter                                              (167, -13)
 13.4 min d2 04:43 look town      entered Belorgard                                                      (84, -6)
```

- Set pieces, closest approach on the loop:  place:wayshrine (88,-14) basin 8 m; site:farmstead (566,-10) 26 m; nest:ground (190,30) basin 45 m; place:windmill (192,-72) basin 56 m; nest:ground (-62,50) basin 75 m; nest:ground (140,94) basin 104 m; place:bandit_camp (-28,150) basin 139 m; place:cave_mouth (24,156) basin 142 m; place:fishing_weir (-96,-96) basin 144 m; place:gibbet_cage (-144,48) basin 152 m; place:standing_stones (136,145) basin 154 m; nest:nest (112,147) basin 154 m; place:hillfort (144,-168) basin 156 m; nest:nest (-140,100) basin 168 m; place:waterfall_grotto (-73,-155) basin 177 m; place:crypt (-204,0) basin 209 m; place:sacrificial_altar (-204,204) basin 281 m; place:barrow (-216,-168) basin 282 m; site:entrance (860,0) 320 m; site:entrance (-820,-200) 851 m; site:entrance (-840,720) 1100 m
- Road traffic (max over the run):  {'drawn_groups': 0, 'groups': 12, 'moving': 5, 'roads': ['west_bridge_mill', 'east_caravan_highroad', 'north_quarry_road', 'south_watchtower_switchback', 'east_farmland_lane', 'deepwood_glade_trail']}
- Stepping fallback:  [{'how': 'stepped', 'leg': 'Belorgard -> Belunford', 't': 8.8, 'to_x': 60, 'to_z': -6, 'x': 17, 'z': 0}, {'how': 'stepped', 'leg': 'Beliawyn -> Belorgard', 't': 636.7, 'to_x': 307, 'to_z': -509, 'x': 286, 'z': -520}]
- Tool failures:  []

### Seed 13: Belorgard -> Alistead -> Osundor -> Osustead -> Belorgard

- Route 5142 m by road (5066 m moved), **walk** (the purse holds 130 copper; Bramble costs 150 (no other horse a player can reach at the start)).
- Played 17.3 min (game clock d1 18:02 to d2 07:43, 830 game min); wall 558 s.
- Looks 48 (27.8 per 10 min), of them 14 echoes ("No sign now of ..."); **25 look moments** (14.5 per 10 min, one every 41 s). Acts 12 (6.9 per 10 min).
- Longest nothing at all: 58 s; longest without a look moment: 81 s. Stepping fallback 1x; failures 0; script errors 0.

| minutes (played) | game clock | metres | met (look) | could act on | longest nothing |
|---|---|---|---|---|---|
| 0-10.0 | d1 18:02 - d2 01:38 | 2899 | 27 (7 encounter, 6 traveller, 6 echo toast, 3 town, 2 setpiece, 2 toast, 1 found) | 9: Ask Bridge-warden Lambert about the toll; Face the ruler's patrol; Look over the stall; Meet the caravan; Speak with the quiet man by the well; Talk to Lyra Fenwick; Talk to Odile Vane; Talk to Vela Loom | 58 s (8.4-9.3 min) |
| 10-17.3 | d2 02:01 - d2 07:43 | 2167 | 21 (8 echo toast, 7 encounter, 2 town, 2 toast, 2 traveller) | 3: Ask Bridge-warden Lambert about the toll; Meet the caravan; Speak with the quiet man by the well | 53 s (15.7-16.6 min) |

By leg:

| leg | played | metres | look moments | encounters drawn | acts | stuck |
|---|---|---|---|---|---|---|
| Belorgard -> Alistead | 2.7 min | 726 | 5 | 2 | 4 | 1 |
| Alistead -> Osundor | 5.8 min | 1734 | 9 | 4 | 5 | 0 |
| Osundor -> Osustead | 4.6 min | 1376 | 5 | 5 | 0 | 0 |
| Osustead -> Belorgard | 4.1 min | 1231 | 6 | 3 | 3 | 0 |

Timeline (played minutes, game clock; looks, acts and draws; the echo toasts and "passed within 40 m" lines left out):

```
  0.0 min d1 18:02 act  prompt    [E] Talk to Lyra Fenwick                                               (7, 8)
  0.1 min d1 18:04 act  prompt    [E] Talk to Vela Loom                                                  (15, 0)
  0.1 min d1 18:04 act  prompt    [E] Look over the stall                                                (16, 0)
  0.3 min d1 18:16 look setpiece  place:wayshrine wp:wayshrine                                           (88, -14)
  0.4 min d1 18:18 look traveller cart on east_caravan_highroad (1 people, cart)                         (91, -6)
  0.4 min d1 18:19 look toast     Found: The wayside shrine                                              (75, -6)
  0.4 min d1 18:19 look found     a place found (1 now): ["wp:wayshrine"]                                (75, -6)
  0.4 min d1 18:20 look traveller traveller on east_farmland_lane (2 people)                             (98, 4)
  0.4 min d1 18:20 act  prompt    [E] Meet the caravan                                                   (83, -6)
  0.9 min d1 18:42 look traveller hunter on east_caravan_highroad (1 people)                             (238, -18)
  1.6 min d1 19:17 draw encounter drawn: refugees, 26 m away, open country, road ''                      (450, -51)
  1.6 min d1 19:17 look encounter in sight: refugees (26 m)                                              (450, -51)
  1.8 min d1 19:27 look setpiece  site:farmstead farmstead_510_-49                                       (510, -49)
  2.5 min d1 20:01 draw encounter drawn: beast_on_kill, 26 m away, inside hamlet Alistead, road ''       (640, 0)
  2.5 min d1 20:01 look encounter in sight: beast_on_kill (26 m)                                         (640, 0)
  2.5 min d1 20:02 look town      entered Alistead                                                       (640, -17)
  3.7 min d1 20:57 draw encounter drawn: highwaymen, 26 m away, open country, road ''                    (439, -46)
  3.7 min d1 20:57 look encounter in sight: highwaymen (26 m)                                            (439, -46)
  4.7 min d1 21:47 look traveller hunter on east_caravan_highroad (1 people)                             (143, -10)
  5.0 min d1 21:59 look town      entered Belorgard                                                      (84, -6)
  5.1 min d1 22:05 act  prompt    [E] Face the ruler's patrol                                            (48, -4)
  5.1 min d1 22:05 act  prompt    [E] Talk to Odile Vane                                                 (46, -4)
  5.3 min d1 22:17 act  prompt    [E] Speak with the quiet man by the well                               (-28, 3)
  5.4 min d1 22:20 act  prompt    [E] Ask Bridge-warden Lambert about the toll                           (-46, 5)
  5.4 min d1 22:21 look toast     Bridge-warden Lambert takes the toll at the Belorgard bridge: 3 coin f (-52, 5)
  5.5 min d1 22:25 look traveller mule_train on west_bridge_mill (1 people)                              (-95, 18)
  6.0 min d1 22:48 look traveller cart on west_bridge_mill (1 people, cart)                              (-227, 52)
  6.0 min d1 22:50 act  prompt    [E] Meet the caravan                                                   (-218, 50)
  6.2 min d1 22:57 draw encounter drawn: broken_cart, 19 m away, inside hamlet Belorgard's basin, road ' (-240, 54)
  6.2 min d1 22:57 look encounter in sight: broken_cart (19 m)                                           (-240, 54)
  7.2 min d1 23:44 draw encounter drawn: pilgrims, 26 m away, open country, road ''                      (-400, -128)
  7.2 min d1 23:44 look encounter in sight: pilgrims (26 m)                                              (-400, -128)
  8.1 min d2 00:28 draw encounter drawn: refugees, 26 m away, open country, road ''                      (-380, -393)
  8.1 min d2 00:28 look encounter in sight: refugees (26 m)                                              (-380, -393)
  8.4 min d2 00:42 look town      entered Osundor                                                        (-393, -453)
  9.5 min d2 01:38 draw encounter drawn: patrol, 26 m away, open country, road ''                        (-400, -188)
  9.5 min d2 01:38 look encounter in sight: patrol (26 m)                                                (-400, -188)
 10.3 min d2 02:13 draw encounter drawn: highwaymen, 25 m away, open country, road ''                    (-400, 34)
 10.3 min d2 02:13 look encounter in sight: highwaymen (25 m)                                            (-400, 34)
 11.2 min d2 02:57 draw encounter drawn: beast_on_kill, 25 m away, open country, road ''                 (-540, 239)
 11.2 min d2 02:57 look encounter in sight: beast_on_kill (25 m)                                         (-540, 239)
 12.3 min d2 03:52 draw encounter drawn: hunters, 25 m away, open country, road ''                       (-362, 518)
 12.3 min d2 03:52 look encounter in sight: hunters (25 m)                                               (-362, 518)
 12.9 min d2 04:21 draw encounter drawn: pilgrims, 26 m away, inside hamlet Osustead, road ''            (-213, 587)
 12.9 min d2 04:21 look encounter in sight: pilgrims (26 m)                                              (-213, 587)
 12.9 min d2 04:22 look town      entered Osustead                                                       (-227, 591)
 13.7 min d2 05:00 look toast     Your mouth is dry. Find water: a well, a river, an inn.                (-334, 544)
 14.0 min d2 05:13 draw encounter drawn: patrol, 25 m away, open country, road ''                        (-411, 469)
 14.0 min d2 05:13 look encounter in sight: patrol (25 m)                                                (-411, 469)
 14.6 min d2 05:41 draw encounter drawn: highwaymen, 25 m away, open country, road ''                    (-527, 337)
 14.6 min d2 05:41 look encounter in sight: highwaymen (25 m)                                            (-527, 337)
 15.2 min d2 06:12 draw encounter drawn: beast_on_kill, 26 m away, open country, road ''                 (-540, 146)
 15.2 min d2 06:12 look encounter in sight: beast_on_kill (26 m)                                         (-540, 146)
 16.6 min d2 07:17 look traveller mule_train on west_bridge_mill (1 people)                              (-167, 41)
 16.9 min d2 07:30 look traveller cart on west_bridge_mill (1 people, cart)                              (-92, 11)
 16.9 min d2 07:32 act  prompt    [E] Meet the caravan                                                   (-97, 18)
 17.0 min d2 07:35 look town      entered Belorgard                                                      (-84, 9)
 17.0 min d2 07:35 look toast     Bridge-warden Lambert takes the toll at the Belorgard bridge: 3 coin f (-80, 8)
 17.1 min d2 07:40 act  prompt    [E] Ask Bridge-warden Lambert about the toll                           (-51, 5)
 17.1 min d2 07:43 act  prompt    [E] Speak with the quiet man by the well                               (-33, 3)
```

- Set pieces, closest approach on the loop:  place:wayshrine (88,-14) basin 8 m; site:farmstead (510,-49) 24 m; nest:ground (-62,50) basin 44 m; nest:ground (190,30) basin 45 m; place:battlefield (-108,-36) basin 50 m; nest:nest (-140,100) basin 62 m; place:windmill (108,60) basin 67 m; nest:ground (140,94) basin 104 m; place:hermit_cottage (12,-108) basin 107 m; place:cave_mouth (-156,-96) basin 127 m; place:hanging_tree (132,-144) basin 133 m; place:bandit_camp (-28,150) basin 139 m; place:standing_stones (136,145) basin 154 m; nest:nest (112,147) basin 154 m; place:waterfall_grotto (-73,-155) basin 161 m; place:gallows_hill (24,-216) basin 213 m; site:entrance (-820,240) 280 m; site:entrance (-100,900) 332 m; site:entrance (-800,-60) 342 m
- Road traffic (max over the run):  {'drawn_groups': 0, 'groups': 12, 'moving': 12, 'roads': ['west_bridge_mill', 'east_caravan_highroad', 'north_quarry_road', 'south_watchtower_switchback', 'east_farmland_lane', 'deepwood_glade_trail']}
- Stepping fallback:  [{'how': 'stepped', 'leg': 'Belorgard -> Alistead', 't': 8.8, 'to_x': 60, 'to_z': -6, 'x': 17, 'z': 0}]
- Tool failures:  []

### Seed 5: Belorgard -> Fenarbrook -> Uliamund -> Evorias -> Belorgard

- Route 3239 m by road (3101 m moved), **walk** (the purse holds 130 copper; Bramble costs 150 (no other horse a player can reach at the start)).
- Played 11.1 min (game clock d1 18:02 to d2 02:47, 536 game min); wall 332 s.
- Looks 33 (29.6 per 10 min), of them 10 echoes ("No sign now of ..."); **18 look moments** (16.2 per 10 min, one every 37 s). Acts 3 (2.7 per 10 min).
- Longest nothing at all: 67 s; longest without a look moment: 79 s. Stepping fallback 4x; failures 0; script errors 0.

| minutes (played) | game clock | metres | met (look) | could act on | longest nothing |
|---|---|---|---|---|---|
| 0-10.0 | d1 18:02 - d2 01:59 | 2832 | 28 (10 encounter, 10 echo toast, 3 town, 2 setpiece, 2 toast, 1 found) | 3: Look over the stall; Speak with the road watch; Talk to Lyra Fenwick | 67 s (8.1-9.3 min) |
| 10-11.1 | d2 02:06 - d2 02:47 | 269 | 5 (2 toast, 1 setpiece, 1 found, 1 town) | 0: - | 34 s (10.2-10.7 min) |

By leg:

| leg | played | metres | look moments | encounters drawn | acts | stuck |
|---|---|---|---|---|---|---|
| Belorgard -> Fenarbrook | 2.3 min | 601 | 4 | 2 | 2 | 1 |
| Fenarbrook -> Uliamund | 2.9 min | 868 | 5 | 4 | 1 | 0 |
| Uliamund -> Evorias | 3.2 min | 928 | 5 | 3 | 0 | 1 |
| Evorias -> Belorgard | 2.8 min | 703 | 4 | 1 | 0 | 2 |

Timeline (played minutes, game clock; looks, acts and draws; the echo toasts and "passed within 40 m" lines left out):

```
  0.0 min d1 18:02 act  prompt    [E] Talk to Lyra Fenwick                                               (7, 8)
  0.1 min d1 18:04 act  prompt    [E] Look over the stall                                                (15, 0)
  0.3 min d1 18:16 look setpiece  place:wayshrine wp:wayshrine                                           (88, -14)
  0.4 min d1 18:19 look toast     Found: The wayside shrine                                              (75, -6)
  0.4 min d1 18:19 look found     a place found (1 now): ["wp:wayshrine"]                                (75, -6)
  1.3 min d1 19:02 draw encounter drawn: highwaymen, 26 m away, open country, road ''                    (357, 21)
  1.3 min d1 19:02 look encounter in sight: highwaymen (26 m)                                            (357, 21)
  1.9 min d1 19:34 draw encounter drawn: refugees, 25 m away, open country, road ''                      (535, 80)
  1.9 min d1 19:34 look encounter in sight: refugees (25 m)                                              (535, 80)
  2.1 min d1 19:43 look town      entered Fenarbrook                                                     (546, 60)
  2.9 min d1 20:18 look setpiece  site:farmstead farmstead_454_134                                       (455, 135)
  3.1 min d1 20:28 draw encounter drawn: beast_on_kill, 26 m away, open country, road ''                 (470, 210)
  3.1 min d1 20:28 look encounter in sight: beast_on_kill (26 m)                                         (470, 210)
  3.6 min d1 20:54 draw encounter drawn: cultists, 26 m away, open country, road ''                      (367, 333)
  3.6 min d1 20:54 look encounter in sight: cultists (26 m)                                              (367, 333)
  4.1 min d1 21:20 draw encounter drawn: patrol, 25 m away, open country, road ''                        (252, 446)
  4.1 min d1 21:20 look encounter in sight: patrol (25 m)                                                (252, 446)
  4.2 min d1 21:23 act  prompt    [E] Speak with the road watch                                          (255, 443)
  5.0 min d1 22:01 look town      entered Uliamund                                                       (39, 542)
  5.1 min d1 22:07 draw encounter drawn: highwaymen, 25 m away, inside hamlet Uliamund, road ''          (-5, 585)
  5.1 min d1 22:07 look encounter in sight: highwaymen (25 m)                                            (-5, 585)
  5.9 min d1 22:46 draw encounter drawn: refugees, 26 m away, open country, road ''                      (-103, 396)
  5.9 min d1 22:46 look encounter in sight: refugees (26 m)                                              (-103, 396)
  6.8 min d1 23:25 draw encounter drawn: hunters, 26 m away, open country, road ''                       (-328, 350)
  6.8 min d1 23:25 look encounter in sight: hunters (26 m)                                               (-328, 350)
  7.5 min d2 00:00 look toast     A spotted fever is going round Belorgard. Matron Edyth has draughts fo (-470, 234)
  7.8 min d2 00:16 draw encounter drawn: beast_on_kill, 25 m away, open country, road ''                 (-572, 211)
  7.8 min d2 00:16 look encounter in sight: beast_on_kill (25 m)                                         (-572, 211)
  8.1 min d2 00:32 look town      entered Evorias                                                        (-612, 266)
  9.5 min d2 01:35 draw encounter drawn: pilgrims, 25 m away, open country, road ''                      (-419, 73)
  9.5 min d2 01:35 look encounter in sight: pilgrims (25 m)                                              (-419, 73)
 10.1 min d2 02:06 look setpiece  place:gibbet_cage wp:gibbet_cage                                       (-228, 60)
 10.2 min d2 02:08 look toast     Found: The gibbet cage                                                 (-243, 54)
 10.2 min d2 02:09 look found     a place found (2 now): ["wp:gibbet_cage"]                              (-243, 54)
 10.7 min d2 02:35 look town      entered Belorgard                                                      (-84, 9)
 11.0 min d2 02:47 look toast     Bridge-warden Perkin takes the toll at the Belorgard bridge: 3 coin fo (-41, 4)
```

- Set pieces, closest approach on the loop:  place:wayshrine (88,-14) basin 8 m; place:gibbet_cage (-228,60) basin 8 m; site:farmstead (455,135) 25 m; nest:ground (190,30) basin 45 m; nest:ground (-62,50) basin 46 m; nest:nest (-140,100) basin 62 m; place:windmill (156,60) basin 72 m; place:shepherd_hut (60,72) basin 78 m; place:toll_bridge (-96,-72) basin 81 m; nest:ground (140,94) basin 104 m; place:giant_tree (-168,-72) basin 111 m; place:bandit_camp (-28,150) basin 139 m; place:cave_mouth (60,-156) basin 150 m; place:standing_stones (136,145) basin 154 m; nest:nest (112,147) basin 154 m; place:fairy_ring (120,-168) basin 158 m; place:waterfall_grotto (-73,-155) basin 163 m; place:cave_mouth (24,-168) basin 172 m; site:entrance (-840,120) 263 m; site:entrance (-760,-240) 456 m; site:entrance (800,540) 459 m
- Road traffic (max over the run):  {'drawn_groups': 0, 'groups': 12, 'moving': 6, 'roads': ['west_bridge_mill', 'east_caravan_highroad', 'north_quarry_road', 'south_watchtower_switchback', 'east_farmland_lane', 'deepwood_glade_trail']}
- Stepping fallback:  [{'how': 'stepped', 'leg': 'Belorgard -> Fenarbrook', 't': 8.8, 'to_x': 60, 'to_z': -6, 'x': 17, 'z': 0}, {'how': 'stepped', 'leg': 'Uliamund -> Evorias', 't': 500.9, 'to_x': -580, 'to_z': 300, 'x': -584, 'z': 295}, {'how': 'stepped', 'leg': 'Evorias -> Belorgard', 't': 507.9, 'to_x': -599, 'to_z': 281, 'x': -584, 'z': 296}, {'how': 'stepped', 'leg': 'Evorias -> Belorgard', 't': 648.0, 'to_x': -41, 'to_z': 4, 'x': -81, 'z': 8}]
- Tool failures:  []


## After: `claude/cloud-y-country` (encounters, places and the count merged), same tool, same seeds

Run on `claude/cloud-y-country` `4fc8111c` (contains `cloud-z-all` `8ad22a4b`), the command above, one seed after
another, on foot (no horse at the start: 130 copper, Bramble costs 150), `--fixed-fps 60`. llvmpipe, no frames.

| Seed | Played | Look moments / 10 min (before -> after) | Acts / 10 min | Longest nothing (s) | "No sign now" echoes | Encounters met | Places / set pieces met | Mean s between looks |
|---|---|---|---|---|---|---|---|---|
| 11 | 13.7 min | 15.3 -> 10.2 | 3.7 -> 6.6 | 72 -> 104 | 14 -> 0 | 13 -> 3 | 2 -> 5 | 39 -> 59 |
| 13 | 17.3 min | 14.5 -> 12.2 | 6.9 -> 13.3 | 58 -> 99 | 14 -> 0 | 14 -> 4 | 2 -> 6 | 41 -> 49 |
| 5 | 11.1 min | 16.2 -> 15.3 | 2.7 -> 9.0 | 67 -> 95 | 10 -> 0 | 9 -> 3 | 3 -> 8 | 37 -> 39 |

What changed for the player:
- **Encounters**: one every 280-360 m (about a minute) became 3-4 a loop: a play-time quiet stretch (150 s at rate 1,
  floor 45 s) on top of the metres and game minutes; none inside an outlying town; each knows its road, biome and
  nearest town; no kind twice within an hour of play.
- **No echo**: "No sign now of ..." is told only when people he saw left on their own, not when he walked on past them
  (14 a loop before, 0 after).
- **Places in the country**: 26-29 country places a seed (roads, round hamlets, empty pages, the farmstead), found
  only when in sight; each has an act with a consequence (prompt, card, a button that changes the purse, the pack, a
  pin, a boon).
- **Against the aim** (a look every 2-3 min, an act every ~5, quiet stretches meant): looks now come every 39-59 s and
  things to act on every 45-90 s, so the count is still **above** the aim by number. On seed 13 (23 acts) about a third are
  townsfolk, stalls, wardens and caravans passed on the way through towns, a third Y's encounters and villain patrol,
  a third country places, some met twice (out and back on the same road); the counter counts every prompt that comes
  up, not only what invites a stop. The longest quiet now reaches 95-104 s; no stretch of two minutes or more is empty.
  Not yet: travellers on the region's roads (road traffic is basin-only, not Y's) and a word on arriving in an
  outlying town (not Y's). The ten nature kinds' acts are proved only in a local merge with `claude/prod-nature`
  (PLACES.md); they add to the count once that lane is merged.

## After, second pass: quiet stretches and variety (2026-12-22, `claude/cloud-y-country` `d2a756b3`)

Same tool, seeds and loops, on foot, sprint held the whole way (5.0 m/s), headless, no frames. `prod-nature` not merged.

| Seed | Look moments (mean s between) before -> after -> now | Longest nothing (s) | Y's own looks (places, dens, encounters), now | Encounters | Acts / 10 min |
|---|---|---|---|---|---|
| 11 | 39 -> 59 -> 68 | 72 -> 104 -> 104 | 6 in 13.7 min: one in 134 s | 13 -> 3 -> 2 | 3.7 -> 6.6 -> 4.4 |
| 13 | 41 -> 49 -> 52 | 58 -> 99 -> 95 | 9 in 17.3 min: one in 114 s | 14 -> 4 -> 3 | 6.9 -> 13.3 -> 9.8 |
| 5 | 37 -> 39 -> 51 | 67 -> 95 -> 111 | 7 in 11.1 min: one in 94 s | 9 -> 3 -> 2 | 2.7 -> 9.0 -> 7.2 |

**Against the aim** (a look every 2-3 min, an act every five or so): what lane Y puts on the road is now at one in 1.6-2.2
minutes for a player who sprints without a stop, and at a walk (measured below) at one in 2.7-3.9 minutes: on the aim. All looks
together are still above it by number at a sprint. The rest is not the wild's: entering a town (4-6 a loop), the bridge toll, thirst, a
fever notice, and the basin's own carts and hunters. Most of the acts on seed 13 are Belorgard's street, crossed twice. Thinning
the wild further would empty the roads to make up for the towns, so it stops here.

At a walk (`gait=walk`, 2.8 m/s), same loops:

| Seed | Played | Mean s between looks (all) | Y's own looks | Longest nothing (s) | Acts / 10 min |
|---|---|---|---|---|---|
| 11 | 24.2 min | 104 | 6: one in 236 s | 185 | 3.3 |
| 13 | 30.6 min | 80 | 11: one in 166 s | 161 | 8.5 |
| 5 | 19.3 min | 72 | 7: one in 163 s | 196 | 4.2 |

What makes the difference, by quiet and variety and not by a plain cut:
- **Uneven gaps** between road places (300, 600, 900 or 1300 m, `road_gaps_m`) where there was one every 320 m.
- **One thing at a time:** after a find nobody is met for 75 s of play, and for 45 s after an outlying town (`hold_place_s`,
  `hold_town_s`); 210 s of play between two meetings (`quiet_play_s`, was 150), now kept over a save.
- **No kind of place twice** in the country, nor one the valley already has (the wayside shrine stood on two roads of seed 5).
- **Running past is not asking:** over 3.6 m/s a place's words come only within 3 m of it.
- **Dens and hunting grounds** (new, 3-5 a country) keep 260 m from the road's places; about half stand out in the pages for those who
  leave the road. A first count with 4-7 of them, 80 m clear, put seeds 5 and 13 back to a look every 45 s, hence these numbers.

## Third count: the one tree, every lane's road life in it (2026-12-23, `claude/cloud-y-one` `621af332`)

Same tool and loops, on foot, sprint held, headless. New since the second pass: 74 scenic places (lane Y), and the everyday traffic and
wayside of lane U, the nature lane's set pieces and the towns' life, which came with `claude/one`.

| Seed | Mean s between look moments | Longest nothing | Acts / 10 min | Lane Y's own: encounters, places |
|---|---|---|---|---|
| 13 | 52 -> **41** | 95 -> **50** s | 9.8 -> **43.5** | 3, 6 (was 3, 6: nine looks in all) |
| 5 | 51 -> **41** | 111 -> **45** s | 7.2 -> **50.8** | 2, 5 (was 7 looks in all) |
| 11 | 68 -> **43** | 104 -> **37** s | 4.4 -> **42.0** | 2, 4 (was 6 looks in all) |

**Far above the owner's aim** (something to act on every five minutes or so, quiet stretches that are meant). Lane Y's part has not
grown: no scenic place was met on any of the three loops, since they lie off the roads. What the prompts are:

| | Seed 13 (75) | Seed 5 (56) | Seed 11 (57) |
|---|---|---|---|
| Talk to a traveller on the road | 21 | 14 | 13 |
| Watch the rabbit, the birds, the crows, the deer | 22 | 16 | 19 |
| Rest at the camp, lend a hand in the field, meet the caravan, road posts | 16 | 14 | 14 |
| All the rest (towns, tolls, places, encounters) | 16 | 12 | 11 |

So about four in five are the road's everyday life (`road_life.json`, `wayside.json`), each pleasant and together a prompt every 12 to 14 seconds. (Seed 11 first hung in the tool itself, a rounding fault in its road graph; mended).
Not touched here: it is lane U's to tune. What helped lane Y's own places and may help there: no words while he runs past (`reach_m.running`), an animal
watched once an hour and not at each meeting, and a stretch of play with no prompt after one was used.


## Fourth count: a road's gaps at a walk (2026-12-23, ledger G137)

On foot at a walk, W held by keys, country on, old_empire, headless. **Before** = `df987def4` (the join, with the first `road_quiet`); **after** = `2e3bf3da5`.

    REALM_REGION=1 godot --headless --fixed-fps 60 --path game --script res://tests/wild/tools/country_count.gd -- seed=13 gait=walk out=/abs/13.json
    python3 tools/roadside/road_gauge.py [--open] 13.json 5.json 11.json

Tiers: `all` every prompt; `deeds` without watching a beast; `worth` also without a passer-by's greeting, a rest at a camp, a road post. A cell reads
"occasions: shortest to longest gap in minutes, gaps under two". A road's two ends count as something. "-": not walked. Before, both walks were killed
for want of memory part of the way (rebuilt from their logs), and seed 11 was never walked: no before for it.

**The whole walk, a town's edge counting for nothing** (a sleeping town has nobody to speak to)

| Walk | Seed | Minutes walked | Longest with nothing: all | deeds | worth |
|---|---|---|---|---|---|
| before (both killed for want of memory) | 13 | 15.0 | 4.4 | 4.4 | 4.7 |
| before (both killed for want of memory) | 5 | 14.7 | 3.4 | 3.8 | 3.8 |
| first rules only (`44be646ae`) | 13 | 30.5 | 4.9 | 4.9 | 10.1 |
| first rules only (`44be646ae`) | 5 | 19.2 | 4.7 | 4.7 | 5.4 |
| first rules only (`44be646ae`) | 11 | 15.5 | 7.0 | 8.4 | 15.4 |
| **after** | 13 | 30.5 | 4.9 | 4.9 | 10.1 |
| **after** | 11 | 24.2 | 5.7 | 6.9 | 9.8 |

**Between towns (`--open`: from leaving one to entering the next)**

| Seed | Road | Min | Before: all | Before: worth | After: all | After: deeds | After: worth |
|---|---|---|---|---|---|---|---|
| 13 | Belorgard -> Alistead | 3.8 | 2: 0.7 to 1.9, **3 under** | 2: 0.7 to 1.9, **3 under** | 0: 3.8 to 3.8 | 0: 3.8 to 3.8 | 0: 3.8 to 3.8 |
| 13 | Alistead -> Belorgard | 3.7 | 3: 0.3 to 1.9, **4 under** | 2: 0.8 to 1.9, **3 under** | 0: 3.7 to 3.7 | 0: 3.7 to 3.7 | 0: 3.7 to 3.7 |
| 13 | Belorgard -> Osundor | 5.0 | 1: 0.4 to 4.6, **1 under** | 1: 0.4 to 4.6, **1 under** | 1: 0.4 to 4.6, **1 under** | 1: 0.4 to 4.6, **1 under** | 1: 0.4 to 4.6, **1 under** |
| 13 | Osundor -> Osustead | 7.6 | - | - | 1: 2.7 to 4.9 | 1: 2.7 to 4.9 | 1: 2.7 to 4.9 |
| 13 | Osustead -> Belorgard | 6.5 | - | - | 3: 0.3 to 3.1, **2 under** | 3: 0.3 to 3.1, **2 under** | 3: 0.3 to 3.1, **2 under** |
| 11 | Belorgard -> Belunford | 4.8 | - | - | 1: 1.7 to 3.1, **1 under** | 0: 4.8 to 4.8 | 0: 4.8 to 4.8 |
| 11 | Belunford -> Halafell | 5.6 | - | - | 1: 1.1 to 4.5, **1 under** | 1: 1.1 to 4.5, **1 under** | 1: 1.1 to 4.5, **1 under** |
| 11 | Halafell -> Beliawyn | 2.5 | - | - | 0: 2.5 to 2.5 | 0: 2.5 to 2.5 | 0: 2.5 to 2.5 |
| 11 | Beliawyn -> Halafell | 2.5 | - | - | 1: 1.1 to 1.4, **2 under** | 1: 1.1 to 1.4, **2 under** | 1: 1.1 to 1.4, **2 under** |
| 11 | Halafell -> Belorgard | 5.2 | - | - | 2: 0.7 to 3.1, **2 under** | 2: 0.7 to 3.1, **2 under** | 2: 0.7 to 3.1, **2 under** |
| 5 | Belorgard -> Fenarbrook | 3.1 | 1: 0.7 to 2.4, **1 under** | 1: 0.7 to 2.4, **1 under** | - | - | - |
| 5 | Fenarbrook -> Uliamund | 4.6 | 2: 0.4 to 3.4, **2 under** | 2: 0.4 to 3.4, **2 under** | - | - | - |
| 5 | Uliamund -> Evorias | 5.0 | 2: 1.1 to 2.1, **2 under** | 1: 1.8 to 3.2, **1 under** | - | - | - |

On the 3 roads walked both times, gaps under two minutes: all 8 -> 1, worth 7 -> 1. Over ten: none, before or after.

**Leg by leg, market cross to market cross, streets and all**

| Seed | Road | Min | Before: all | Before: worth | After: all | After: deeds | After: worth |
|---|---|---|---|---|---|---|---|
| 13 | Belorgard -> Alistead | 4.6 | 4: 0.3 to 1.9, **5 under** | 3: 0.3 to 1.9, **4 under** | 1: 0.3 to 4.3, **1 under** | 1: 0.3 to 4.3, **1 under** | 1: 0.3 to 4.3, **1 under** |
| 13 | Alistead -> Osundor | 10.4 | 7: 0.3 to 4.6, **6 under** | 5: 0.5 to 4.9, **4 under** | 4: 0.3 to 4.6, **3 under** | 4: 0.3 to 4.6, **3 under** | 3: 0.5 to 4.9, **2 under** |
| 13 | Osundor -> Osustead | 8.2 | - | - | 3: 0.3 to 4.9, **2 under** | 3: 0.3 to 4.9, **2 under** | 2: 0.4 to 5.2, **1 under** |
| 13 | Osustead -> Belorgard | 7.4 | - | - | 5: 0.3 to 3.1, **4 under** | 5: 0.3 to 3.1, **4 under** | 5: 0.3 to 3.1, **4 under** |
| 11 | Belorgard -> Belunford | 5.7 | - | - | 1: 2.3 to 3.4 | 0: 5.7 to 5.7 | 0: 5.7 to 5.7 |
| 11 | Belunford -> Halafell | 6.2 | - | - | 1: 1.4 to 4.8, **1 under** | 1: 1.4 to 4.8, **1 under** | 1: 1.4 to 4.8, **1 under** |
| 11 | Halafell -> Beliawyn | 3.7 | - | - | 1: 0.9 to 2.7, **1 under** | 1: 0.9 to 2.7, **1 under** | 0: 3.7 to 3.7 |
| 11 | Beliawyn -> Belorgard | 8.7 | - | - | 4: 0.4 to 4.7, **4 under** | 4: 0.4 to 4.7, **4 under** | 4: 0.4 to 4.7, **4 under** |
| 5 | Belorgard -> Fenarbrook | 3.9 | 2: 0.5 to 2.7, **2 under** | 1: 1.2 to 2.7, **1 under** | - | - | - |
| 5 | Fenarbrook -> Uliamund | 5.1 | 3: 0.3 to 3.4, **3 under** | 3: 0.3 to 3.4, **3 under** | - | - | - |
| 5 | Uliamund -> Evorias | 5.6 | 3: 0.3 to 2.4, **3 under** | 1: 2.1 to 3.5 | - | - | - |

On the 2 roads walked both times, gaps under two minutes: all 11 -> 4, worth 8 -> 3. Over ten: none, before or after.


### Read honestly
- **No gap over ten minutes: met road by road, and on seed 11's whole walk (9.8, was 15.4 with the first rules); missed by 0.1 on seed 13's whole walk (10.1, tier `worth`).** There a road post
  read in a village ended the wait at minute 15.2: the game counts a post as something done, the tier does not. Mended
  24 Dec: `road_quiet.json` `passing` names the road posts; they are never held back, but reading one no longer ends `overdue_s`. The gauge by roads shows neither case, since it lets a town's edge count; hence the line for the whole walk.
- **Seed 5 was not walked with the last rules** (from `bafcb6a91`: `overdue_s`); its row is of `44be646ae`.
- **None under two: not met.** Fewer, not none. In the way stand (1) things with a fixed place: a villain's parley 63 m past Belorgard's west edge, a gibbet or gallows hill near a town, the first sign of
  a thread; they are never held back, on purpose; (2) the roads: 2.5 to 5 minutes from town to town at a walk, so a meeting two minutes from both ends has no room, or half a minute;
  (3) the two bounds pull against each other: after 4.5 minutes with nothing worth it, a meeting may come close to a town. (4) Counted leg by leg, the streets: townsfolk stand side by side.
- The price: short roads are often empty from town to town (3 to 5 minutes).

### What was changed
| Knob | Value | Why |
|---|---|---|
| `road_quiet.json` `after_any_s` | 120 (new) | the everyday road is silent after anybody's words, not only its own |
| `road_quiet.json` `ahead_m` | 350 (new) | nor just before a town, or a place whose words reach the road |
| `wild_encounters.json` `hold_leave_s`, `hold_words_s`, `hold_ahead_m` | 120, 110, 380 (new) | the same for encounters, wide country only; whole at rate 1, none at rate 3 |
| `country_eager` | 3 (new) | in the short stretch the holds leave, a check brings somebody three times as often |
| `overdue_s` | 270 (new) | so long with nothing but passers-by: the holds about towns fall, the next free check brings somebody |

The caravan, a farmstead and the small nature acts count as everyday while he walks past; whoever slows below 0.6 m/s has their words at once.
