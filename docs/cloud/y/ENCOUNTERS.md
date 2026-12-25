# Cloud Y part 1: encounters on the road and in the wild

Branch `claude/cloud-y-encounters`. Reach audit before: `docs/cloud/y/REACH.md` section 1.

## What was built

| File | What it is |
| --- | --- |
| (cloud PR) a land that lives by trade | `trade_world` 0..1 (`TownWorld.trade_level`: many guilds 0.4, a council or free city 0.4, half of what `economy.caravan_density` has over 1) brings `toll_clerk`, `rival_carters` and `factor`, more caravans, and fewer beasts (x0.4) and hunters (x0.5). At 0 every weight is what it was. |
| `data/surfacing/wild_encounters.json` | Every word and number: pacing, the road biomes and names, 10 kinds (highwaymen, deserters, refugees, pilgrims, hunters, patrol, duel, broken_cart, beast_on_kill, ghost) with their world conditions, cast, texts and 3-5 choices each (costs, odds, effects), the fighters' kits, placeholder colours. |
| `game/world/wild/wild_world_read.gd` (`WildWorldRead`) | The facts, read-only from the live world: the valley realm at war and with whom, armies within reach and their morale, settlements within reach starving or besieged, RealmWatch's refugee heralds (lately taken towns), caravans in transit, home unrest / famine / garrison, lairs within reach (outlaw camps, graves, dens), valley-clock hour (night), season, weather (storm, fog), the slot's money, fame, infamy and best weapon skill (FactionLedger, ProgressionWorld), the slot's own road traces, the road and its class, a crossroads, and whether a beast or a spirit of `data/monsters` could be here at all. |
| `game/world/wild/wild_encounter_director.gd` (`WildEncounterDirector`) | Pure, deterministic (RealmRng, TRV_Encounter, keyed by seed, slot and the slot's check counter). Weights from facts and other providers' `encounter_hooks`, the short memory, the quiet stretch, the rate; the cast from `data/monsters/species.json` (habitat x the road's biome, lairs near, `night_only`, winter packs x1.5) with theme names from the active theme's `monsters/species.json` and the species' first `tell`. |
| `game/world/wild/wild_encounters.gd` (`WildEncounters`) | The ValleyLife provider `"wild"` (one line in `ValleyLife.register_all`). Watches the local player, places the drawn encounter ahead on the road, offers the interact candidate and prompt, opens the shared interaction card, resolves the choice, leaves the trace, runs fights, lets encounters left behind wander off. Also `travel_encounter()` for fast travel. |
| `game/world/wild/wild_encounter_log.gd` (`WildEncounterLog`) | Per-slot saved state (GameSession subsystem `wild_encounters`, PLYR, slot scope): the encounter log, the memory, the stretch. |

### What a choice does (all through existing paths)

- **Money**: the one purse (`ValleySurfaces.credit_coin`, `ValleyPurse.reconcile`, `ValleyDeeds.adopt_purse`). Tolls, alms and bribes scale with the purse within bounds (`amounts`: pct, min, max).
- **Standing**: `ProgressionWorld.dispatch_deed` on the faction of the realm that holds the place (`ValleyRankVerbs.home_faction`): help_poor, defend_town, steal, bribe, civic_service, escort_caravan, consecrate_shrine, deed.Inform, deed.Kill, deed.Defeat.
- **The law and the town's talk**: `ValleyDeeds.record` (Gift, Theft, Assault, Inform, Bribe, Escort, Repair, Consecrate, Kill) with `report_to` a person of Belorgard (Captain Torwald Reed for crimes and slain outlaws, Marta at the Flagon for kindness, Sister Odile or Matron Edyth for the pious, Tessa Road for carters). The deed is in Belorgard's PersonStore, the told person knows it, and the town's gossip and the dialogue rumour topic carry it; the watch's arrest goal follows the store's own rules.
- **A rumour**: `PlayerQuestLog.record_rumor` (the slot's rumour list), and a journal line (`add_journal`, kind road).
- **Time**: `ValleyDeeds.advance_minutes` runs the Chronicle on by the choice's minutes (the sky clock is not moved).
- **Wounds**: `ValleySurfaces.set_hp` (the road wounds, never below 1 outside a fight). **Goods**: `credit_goods`.
- **A fight with people** (highwaymen, deserters, patrol, duel): real bodies through `ValleyCombatEncounters.spawn_battle_fighter` (the crag bandits' own spawn, kit, colliders, CombatBrain rows `bandit_skirmisher` / `bandit_cleaver`; numbers in `fighter_kits`), hostile, aggro, lockable and strikeable. Each one the player kills is a `Kill` deed (self-defence against outlaws; murder against the watch, magnitude 1.4). All down: the `won` block (standing, a deed told to the watch or the inn, a rumour). Walking `fight_leave_m` away: fled, logged. Bodies come off the road `done_clear_m` behind the player or `corpse_min` after.
- **Beasts and the dead are fought by odds**, not bodies: the combat spawn has humanoid rigs only (the wolves and stags of `valley_combat_encounters.gd` are built inside its fixed anchors with frame-swapped voxel models, not through a spawn call). Honest status: "fight" with a beast or a ghost is abstract (wounds, a pelt's worth, a trace).
- **Hooks**: another provider's `encounter_hooks` adds weight to the kind it names and fills the texts with its facts; the source provider hears `on_encounter_outcome(lv, hook, choice, outcome)`. A hook kind this table cannot stage (e.g. `cultists`) is not drawn here.

### A trace others remember

The log entry (per slot, saved), the store deed told to a named townsperson (town talk), the rumour line and the
journal. The traces feed back into the weights: paid tolls draw more toll-takers (`trace_paid_toll`), killed outlaws
fewer (`trace_killed_outlaws`), robbed travellers bring the watch (`trace_robbed`), and fame draws challengers.
An encounter left behind is logged as `passed`, and its "seen" line goes into the rumours.

## The loop: mean, loop back, bounds (VISION 2.1)

- **Mean**: about one encounter per `mean_gap_m(rate)` metres walked outside Belorgard's streets
  (`town_clear_m` = 85 m from the market cross): a quiet stretch of `quiet_m / rate` metres (150) and
  `quiet_min / rate` game minutes (20) after the last one, then a check every `check_m` (15 m) that comes up with
  `p = rate * check_m / extra_m` (extra_m 150, p capped at 0.5). At rate 1 that is 150 + 150 = **about 300 m** between
  encounters (measured 270 m over 20 km in WD7c); at rate 3 about 110 m.
- **Loop back**: every encounter restarts the stretch and enters the short memory (`memory` = 4 kinds are not drawn
  again), so after a burst the road falls quiet and the next one is something else. The world's state moves *who*
  is met (war -> deserters and the watch; famine near -> refugees; night at a crossroads near graves -> the dead), never
  *how often*. The player's own traces pull weights back toward the mean (killing toll-takers thins them; paying
  them feeds them; robbing brings the watch).
- **Bounds**: `travel.encounter_rate` is clamped 0..3; 0 = none; the stretch never drops below `floor_m` (60 m) and
  `floor_min` (8 game minutes) at any rate; p never above `max_check_p`; one live encounter per slot; an encounter not
  answered wanders off after `lifetime_min` (180 game minutes) or `leave_behind_m` (120 m); the log is capped at
  `log_cap` (48); odds are clamped 0.05..0.95; amounts by min/max. A kind with no weight in this world (no war, no
  species to cast) is never drawn: there is no flat fallback table.

- **Play time and holds**: at least `quiet_play_s` (210 s of play at rate 1, floor 45 s) between two meetings, saved with the slot;
  after a place is found nobody is met for `hold_place_s` (75 s), after an outlying town for `hold_town_s` (45 s), both shorter at
  a higher rate. A den near the road sends its own beasts, told by their name (`cast_hook`).

## The knobs

| Knob | Where | Effect |
| --- | --- | --- |
| `travel.encounter_rate` (0..3, default 1) | journey settings (`JourneyKnobs.overrides_of(session)`) | density on the walked roads and in fast travel; 0 = none |
| `pacing.*` | `data/surfacing/wild_encounters.json` | the mean, stretch, floors, memory, lifetime, reach (data, not a player knob) |

## Fast travel

`ValleySession.travel_to_settlement` keeps its roll (STREAM_TRV_ENCOUNTER, same entity and key, `encounter_chance`
from `plan_settlement_travel` and the rate knob) and return keys. When the roll says an encounter happens, the kind is
now the director's draw from the live world (draw 2 of the same stream), logged and remembered for the slot;
`encounter_kind` is the kind id (`"none"` when nothing in this world fits), `trip.encounter_text` the short outcome,
and the journal body ends with it. The atlas shows the new kinds (`atlas.encounter.<kind>` in `en_ui.json`).

## Tests

- `game/tests/wild/test_wild_director.gd` (headless, 50 checks with planted faults since the hour of play and the country; about 40 s): world facts drive draws
  (war -> deserters and patrol up; famine near -> refugees; night + crossroads -> the dead, from species.json; beasts
  from the road's biome and the lairs near, winter packs heavier, none on the open meadow), no repeats in memory over
  200 encounters, the quiet stretch holds in metres and minutes, rate 0 -> none, rate 3 denser but never under the
  floor, the named mean, determinism, hooks, bounded odds and amounts; fast travel (a booted session, 20 trips at
  rate 3) meets the director's kinds with a text, logged, none repeated in memory; rate 0 meets nobody.
- `game/tests/wild/test_wild_encounters_journey.gd` (New Journey, 22 checks, about 2-3 min): walk out along the longest road,
  something waits ahead (12-40 m), the HUD prompt names it, `interact` opens the card with its choices, a card button
  answers it: purse, standing, the log, a deed told to a townsperson, a rumour; the same kind is not offered next; the
  stretch stays quiet; save and load keep the log; "Fight them" on toll-takers puts lockable bodies on the road, one
  struck down is a Kill deed (the test plays the blow's result, not the swing), and walking away ends the fight. Planted faults: a choice the card does not hold, a forged target id, a corrupt saved
  section.

Both are registered in `tools/ci/run_godot_headless_ci.ps1` after `test_valley_life_hook`.

## Photo list (for the PC)

Placeholder bodies only (capsules, a box for the cart, low boxes for beasts, a pale capsule for the dead), drawn only
when the valley draws. Set `travel.encounter_rate` to 3 in the journey settings for a short walk.

1. **The mill road, afternoon.** New Journey; walk west from the market cross along `west_bridge_mill` past the
   last houses (about (-95, 15)) toward (-200, 48). Within about 100-200 m something stands about 20-26 m ahead on the
   road. Photo from 10 m behind the player facing it, then the card open.
2. **The caravan highroad, morning.** Walk east along `east_caravan_highroad` from (90, -6) to (250, -18); a broken
   cart or pilgrims are likely on an arterial road. Photo of the cart box canted on the road with the carter.
3. **The farmland lane junction at night.** Walk to (88, -6), where `east_farmland_lane` leaves the highroad, after
   20:00 on the valley clock; where the hamlet's biome holds the dead by night (the meadow's black dog and barrow
   wight), the ghost can wait there (more likely with graves among the lairs near).
4. **The deepwood trail, dusk.** Walk `deepwood_glade_trail` from (44, 88) toward (128, 146): wolves on a kill (by
   night, werewolves) among the trees.
5. **A fight.** Meet toll-takers (watchtower switchback or the mill road), choose "Fight them": two to four fighters in
   the outlaw kit close in. Photo mid-swing.

## Species that need 3D bodies most (in order)

From what this valley's roads draw (road biomes `temperate_meadow`, `mixed_forest`, `birch_hills`, `deepwood` plus
lairs within reach):

1. `wolf` (beast_on_kill and hunters' quarry on the switchback and deepwood trail; a wolf den is in reach at seed 11)
2. `black_dog` (the dead at a meadow crossroads by night)
3. `barrow_wight` (the dead near barrows by night)
4. `werewolf` (beast_on_kill on the deepwood trail by night)
5. `draugr` (the dead on the quarry road's birch hills by night)

People kinds (toll-takers, deserters, refugees, pilgrims, hunters, the watch, the challenger, the carter) already have
crowd rigs and the outlaw / watch / sergeant kits; only the fight path spawns them as real bodies today.

## REACH "after" rows (section 1)

| What | Before | After | Where |
| --- | --- | --- | --- |
| Encounters drawn from wars, famine, sieges, caravans, lairs, season, hour, weather, standing | - | W | `wild_world_read.gd` -> `wild_encounter_director.gd`, placed by `wild_encounters.gd` on the walked roads |
| Highwaymen, deserters, refugees, pilgrims, hunters, a patrol, a duel, a broken cart, a beast on a kill, a ghost at a crossroads, each talk / avoid / help / rob / fight | - | W (fight with people: real bodies; with beasts and the dead: by odds) | `data/surfacing/wild_encounters.json`, the interaction card |
| A trace others remember | - | W | slot log (saved), a deed told to a named townsperson, a rumour, the journal, weights fed back |
| Pacing: quiet stretches, no repeats, density by settings | - | W / H | `travel.encounter_rate`; named mean about 300 m at rate 1; WD5-WD7 |
| Fast travel encounter | H (a word in the journal) | P (the atlas shows the director's kind and text) | `valley_session.gd travel_to_settlement` -> `WildEncounters.travel_encounter` |
| Caravans met, escorted, raided | W | W (unchanged; not duplicated: the director has no caravan kind) | `valley_caravan_parties.gd` |

## Not done / limits

- Beast and spirit fights are by odds; bodies need a beast spawn call in `valley_combat_encounters.gd` (PC lane) or
  a creature rig.
- Time costs move the Chronicle, not the sky clock.
- The fighters on the road use the crag bandits' CombatBrain rows; a duel is to the death or until the player walks
  away (no yield rule yet for the challenger).
- Region roads (REALM_REGION=1): walked since the country section below (INBOX_Y 2026-12-22 #3).

## The live encounter in a save

The encounter standing before the player is part of the slot's `wild_encounters` section (key `live`). A load, by F9 or
Continue, brings back the same people: id, kind, cast, words and sums, the facts their odds are worked out from, the
hook, the place, the age (their `lifetime_min` runs on, it does not start again), whether he has spoken to them. The
odds roll is keyed by the seed, the slot and the encounter id, so a reload gives the same answer to the same choice.

- **Never twice.** `WildEncounters` keeps owning the live encounter; the log only reads it when a save is made. A load
  leaves a packed one (or nobody) with the log, and the provider's first tick after it clears whoever stood on the road
  of the journey left behind, with bodies, fighters and card, unrecorded, then sets the saved one down.
- **Answered is answered.** Only `waiting` and `fighting` are written. What the player already answered is in the log,
  so a save made after it cannot bring it back. The bodies of those answered are not saved: they are gone after a load.
- **A fight goes on as a fight.** The choice's price, the time and the Kill deeds of a running fight are already booked.
  To bring it back as people waiting would book them again and let the player kill the same men twice for their goods;
  to leave it out would make F5, F9 a free way out of a losing fight. So those who still stood come back hostile,
  where they stood and as hurt as they were; the dead stay dead (and count when the fight is won), those who had fled
  stay gone. A swing in the air, their poise and a corpse not yet searched are not kept.
- **A load that fails** puts the running journey back; a fight in it keeps its bodies.
- **Older saves** have no key, or no section: nobody on the road.
- An encounter saved on arrival in another town's valley (the trip's autosave) is left behind, as the trip does.

Gate: `game/tests/wild/test_wild_encounter_save.gd` (New Journey, keys F5 and F9, card buttons, Continue). 14/14 here.
On the code before it, 4/14: an answered or later encounter stayed on the road after a load, Continue found nobody, and
F9 in a running fight booked it as won (the bodies were gone, so nobody was left standing). About 13-19 min on a shared
4-core machine. The placeholder bodies are drawn only with a window: their rebuilding after a load is not checked
headless (their removal is, with a stand-in node).

## No kind twice within an hour of play (a rule, region on or off)

The owner's order: "never repeat within an hour". **The hour is an hour of play, not of the valley clock.** The valley
clock (`data/ai/valley_clock.json`, `ValleyClock`) follows the sky at `time_scale` 48: one game day is 30 real minutes,
so 60 game minutes are 75 seconds of walking, and the clock also jumps hours at a time on a sleep, a wait or a trip.
An hour on that clock would let the same toll-takers come back three or four times in a real hour. So each player slot
keeps its own play clock in `WildEncounterLog` (`play_s`: the frame time the valley ran for that slot, a hitch or a
load counted as one second at most), and each kind met is stamped on it (`recent`: kind -> play second). The director
bars a kind met less than `pacing.repeat_window_play_min` (60) minutes of play ago (`WildEncounterDirector.barred`,
used by the walk-ins, `peek` and fast travel), on top of the old short memory (`memory`, the last 4 kinds), which is
kept. Fast travel meets are stamped too; a trip takes days of the Chronicle but seconds of play, so twenty trips in a
row never meet a kind twice. When every kind that fits the ground was met within the hour, the road stays empty
(`nothing_fits`) rather than repeat: at rate 1 that is rare (about 10 kinds fit a busy road, about 12 encounters an
hour at a walk); at rate 3 on a quiet road it does happen, by design.

Saved: `play_ms` and `recent_ms` in the slot's `wild_encounters` section (`docs/SAVES.md` row); an older save loads
with play 0 and nothing recent (WD13e). 0 for the window keeps the short memory only.

## Country (REALM_REGION=1)

With the country round Belorgard on (`ValleyWorld.region_on()`), the walk-in director reads the ground by position.
With the region off nothing here changes (WD15c; the valley tests below are unchanged and green).

| What | How | Where |
| --- | --- | --- |
| Town | `in_town` from the world's hamlet places (`ValleyWorld.hamlet_places`: idx, settlement_id, pos, radius_m; Belorgard at the origin): inside a pad (`radius_m` + `country.town_pad_m` 20 m; Belorgard never less than `town_clear_m` 85 m) no metres count, no check is made and nothing is drawn; an encounter that would be set down inside a pad is not drawn (`town_ahead`). Not `hamlet_containing`: that counts Belorgard's whole 512 m page as the hub. | `WildEncounters.town_at`, `on_valley_tick`, `place_info`, `check` |
| Roads | `_ensure_roads` adds the plan's own roads outside the basin (`region.design.plan["roads"]`, `basin: false`) with their kind and a class from data (`country.road_class`: highroad -> arterial, lane, trail), and the plan's junction nodes as crossroads; the basin keeps the traffic roads. `on_road`, the road's class, crossroads, `place_ahead` and the card's road name (`country.road_kind_names`) work on country roads. Ground height is `ValleyWorld.ground_y_at` (the basin's inside it, the region's past it). | `_add_country_roads`, `_ground` |
| Facts at the spot | The encounter's spot is chosen first (ahead on the road walked) and the facts are read there: the biome is `RegionDesign.biome_at(x, z)` (the monster pools follow it; a `biome_<id>` fact for the weights); the nearest town by `RegionPlaces.nearest` over the hamlet places and the metres from its pad's edge give `near_town` (1 at the edge, 0 at `near_town_m` 150) and `far_from_town` (0 at 150 m, 1 at `far_town_m` 450); war and hunger (`home_famine`, `famine_near`, `patrol_strength`, the realm at war ...) are read for **that town's** Chronicle settlement, and `{home}` in the texts is its name. | `WildWorldRead.read` (`place.country`, `biome`, `town_sid`, `town_m`) |
| Weights (data) | near a town: `patrol` +0.7 (and x0.5 far out), `pilgrims` +0.5, `broken_cart` +0.4, `caravan` +0.3; far from every town: `beast_on_kill` +0.8 (x0.5 near), `ghost` +0.6, `deserters` +0.6, `hunters` +0.3, `highwaymen` +0.3 | `data/surfacing/wild_encounters.json` `kinds.*.weight`, `country` |
| What is recorded | the live encounter's `ground` {at, from, biome, on_road, road, klass, road_kind, town_idx, town_sid, town_m}; the log row adds `biome`, `town`, `town_m` | `ground_of`, `_ground_row` |

### Gates

- `test_wild_director.gd` (pure, 50 checks, about 40 s): WD13 the window is an hour of play or more; WD13b `barred`
  bars a kind met 10 min ago and not one met 61 min ago (fault: window 0 bars only the memory); WD13c three hours of a
  busy road at rate 3: 30 encounters, no kind twice within 60 min of play (fault: window 0 -> 9001 repeat pairs);
  WD13d past the hour kinds come back; WD13e the play clock and the stamps survive a save, an old save loads with
  nothing barred (fault: a save without the stamps forgets the hour); WD14 twenty fast-travel trips meet no kind
  twice; WD15 near/far and the ground's biome as facts; WD15b near a town patrols, pilgrims and carts weigh more, far
  out the dead, deserters and beasts (fault: a table without the near_town weights); WD15c region off reads neither.
- `test_wild_country_encounters.gd` (New Journey by clicks with the country on and the encounter rate 3, keys only,
  about 6 min): CE0 boot; CE1 the road from Belorgard to the nearest outlying hamlet (seed 11: Belunford at (480, 280),
  934 m by road) walked by keys, no teleport, no stepping; CE2 walk-ins on the way (4 at seed 11: caravan, highwaymen,
  hunters, beast_on_kill); CE3 none drawn or set down in a town, and no director check at all inside a pad (back out
  to the pad's edge and in again twice); CE4 each one's recorded ground is the world's (biome_at, on a road, nearest
  town and its metres, `near_town`, the town's name); CE5 the director's roads hold the country's (14, with classes, 48
  crossroads) and walk-ins stand on them; CE6 no kind twice within the hour of play; CE7 no SCRIPT ERROR.
  Run against the base (d0b97bfe2's wild code and data with this test): 4/8, CE3 FAIL (refugees set down inside
  Belunford's pad, at the basin landscape's height 18.25 m, some 14 m under the country's ground), CE4 FAIL (no ground
  recorded), CE5 FAIL (0 country roads, every walk-in "on the open country"), CE6 FAIL (no hour window; play clock
  absent). Here: 8/8 (4 walk-ins, 17 checks, 0 in a pad, keys 46, step 0, tp 0; about 5-6 min).
- Region off, unchanged: `test_wild_encounters_journey.gd` 22/22. `test_wild_road_party.gd` (the last repair on this
  base, never run: it did not parse, a loop variable shadowing `want`; renamed here) now runs: RP0-RP2 and RP5 pass,
  RP3 fails (at the party the HUD offers "Drink from the river" instead of the party's prompt, 2.1 m from it) and RP4
  follows from it (the party still stands, so no walk-in is drawn, as RP2 requires). The same on the base's wild code (RP3
  fails identically there); left to the road party's owner.

### Known, not this lane's

- Walking into Belunford's middle (about 14 m from its centre at seed 11) the player fell through the ground and the
  fall net put him back at Belorgard (`FALL-THROUGH caught: ... 14.21 m under ground`), twice in one run; the test
  stops at 60% of the pad's radius on the road it came by. Reported to the settlement / region owners
  (`game/world/settlement`, `game/world/region` are read-only here).

### Photo list (for the PC; llvmpipe here, NOT GPU-verified)

All with `REALM_REGION=1`, New Journey preset `old_empire`, seed 11, background `market_craft`, encounter rate 3,
starting in Belorgard at 18:00 on day 1; walk the highroad east then the lane north-east to Belunford.

1. The caravan on the highroad about 130 m out of Belorgard (temperate meadow), about 18:50: carts near a town.
2. The toll-takers on the highroad in the witchwood, about 290 m from the nearest town (around (410, -70)), 19:20.
3. The hunters on the highroad in the pine upland, about 320 m from a town (around (540, 15)), 19:50.
4. The beast on a kill on the country lane in the mixed forest, about 120 m short of Belunford (around (525, 215)),
   20:25, dusk.
5. Standing in Belunford's pad (inside 48 m of (480, 280)) for a minute: no prompt, nothing on the road.

- Region roads (REALM_REGION=1) are not walked by this provider yet: it reads the valley's six roads.

## One encounter at a time with the road party (2026-12-22, `claude/cloud-y-fix-roadparty`)

The open item in `docs/cloud/z/OWNERS.md` ("W's road party and a Y walk-in encounter do not check each other"):
- While lane W's road party from a trip stands (stage open or fight), it is the encounter: the walk-in director draws
  nothing, and the party's time and place count as the last encounter, so the quiet stretch runs from its end.
- A trip's encounter (`travel_encounter`) counts as the last one too: the quiet stretch runs from the arrival.
- A waiting walk-in left behind by a trip (a jump of the body, a rebuilt hamlet world, or a new road trip) is traced
  as passed with no "No sign now of ..." toast in the town of arrival.
- W's `_stage` sets the party down on dry ground (`_dry_spot`): in a river the wading "Drink" prompt took E from
  every side and the party could not be spoken to.
- Test `game/tests/wild/test_wild_road_party.gd` (New Journey by clicks with encounter rate 3, trips by E at the
  wayfarers' waystone and the trip's button, walking by keys): 6/6; on `cloud-z-all` `b274da63` without the repair
  3/6 (RP2: highwaymen drawn while the pilgrims' party stood; RP3: the party in the river; RP4 follows).
