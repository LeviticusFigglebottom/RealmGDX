# Cloud U part 1: traffic on every road

Branch `claude/cloud-u-traffic`. Reach audit: `docs/cloud/u/REACH_traffic.md`.

## What was built

| File | What it is |
| --- | --- |
| `data/surfacing/road_life.json` | Every number and word: the named mean by road class and hour, the world's multipliers, the caps, the knob, the night camp and the fair, 13 kinds (carter, farmer, shepherd, pedlar, pilgrim, courier, rider, hunter, brother of the road, minstrel, family on the move, the watch on patrol, the levy) with speed, size, animals, roads, places, departure hours, round trips, camping, sheltering, their own multipliers from the facts; the Chronicle's caravan and army; where each valley road leads; the view's rings and body caps; the talk card's texts; the pedlar's goods (ledger goods ids). |
| `game/world/roadlife/road_life_mix.gd` (`RoadLifeMix`) | Pure: who sets out and how many, from the world's state (WildWorldRead facts plus fair, market day, danger reported on this road) and the knob. |
| `game/world/roadlife/road_parties.gd` (`RoadParties`) | Pure: where every party on a road is at valley minute T. Two streams per road (outward, inward); stream n comes onto the road at about n x headway; whether it exists, its kind, size, destination and names are RealmRng draws (STREAM_TRV_ENCOUNTER with salts, names STREAM_GEN_NAME) keyed by seed, road, direction and n. It walks at its kind's speed in valley minutes, less night camps, rain spells (for the kinds that shelter), halts and flight. Round trips (farmer to market and home, shepherd to the pasture and back, hunter, the watch) are one party both ways. `chronicle_on_road` turns a Chronicle caravan or army into a party at its true distance from the market cross on the road that bears its way. The pedlar's pack. |
| `game/world/roadlife/road_life_view.gd` (`RoadLifeView`) | Bodies near the player only: crowd rigs from the AiDirector's `CrowdRigFactory` (as RoadTraffic's walkers), animals as `CreatureCrowd` (sheep with a dog for a shepherd, pack mules, a horse under a courier or rider). No pop-in in view; hard caps. |
| `game/world/roadlife/road_life.gd` (`RoadLife`) | The ValleyLife provider `"roadlife"` (one line in `ValleyLife.register_all`): builds the roads (Belorgard's six, RoadTraffic's windows so its keep-outs hold; with REALM_REGION=1 also every region plan road), reads the world every 8 s, works out the parties near the player 4 times a second (they walk on by their speed between), offers the interact candidate and prompt, the talk card, trade, help, threats, flight from danger, memory; `parties_near` and `danger_on_road` for the other parts. |
| `game/world/roadlife/road_life_log.gd` (`RoadLifeLog`) | Per-slot saved state, GameSession subsystem `road_life` (PLYR, slot scope); one line in `ValleySession._register_session_subsystems`. |

Decision: a party layer beside RoadTraffic, not an extension of it. RoadTraffic keeps its carts (they are the
Chronicle caravans `ValleyCaravanParties` binds, with escort and raid) and its walkers' wayside stops; this layer adds
the everyday kinds with real origins and destinations and the interaction, and reuses its road windows, the rig
factory, CreatureCrowd and the bark gate's road names. A Chronicle caravan already bound to a RoadTraffic cart is not
drawn twice (`_bound_caravans`).

### Real places

Valley roads (`places.valley_roads`): the highroad leads to the east hamlet of the valley map (its real Chronicle
name, at its real distance from the road's end), to the Chronicle settlement whose bearing from Belorgard matches the
road's, the wayside shrine, the east fields and the waypost; the mill road to the mill, the west hamlet, a settlement,
the river meadows; the quarry road to the quarry, the north hamlet, the upland pastures; the switchback to the
watchtower and the crag; the farmland lane to the farmsteads and the deepwood hamlet; the deepwood trail to the woods
and the glade. Inner end: Belorgard (`settlement_name`). On the New Journey seed 11 the highroad reads
`Zanigard, Beliaias, the wayside shrine, the east fields, the east waypost`. Region roads are named by the
places reached past their ends (a settlement, else a pass or a wild site; AUDIT_ITEMS.md 4).

### What a meeting does

`[E] Talk to Ysolde Pell, family on the move bound for Beliaias` (or "camped on the way to", "sheltering from the
rain"). The party stops while talked to (a halt: its valley minutes are taken off). The card: greet, ask for news (the
`"rumours"` provider's `tell(lv, teller)` when present, duck-typed; else this lane's lines from the facts: danger on
this road, war, famine near, the fair, peace), ask the way (the road, where it comes from, where it goes, how far),
see the wares (pedlars and caravans: up to 3 goods of the ledger, bought through the one purse: `credit_coin`,
`ValleyPurse.reconcile`, `ValleyDeeds.adopt_purse`, `credit_goods`; what was bought is gone from that pack), share
food (3 pieces, standing `help_poor` with the realm that holds the place, a Gift told to the innkeeper), threaten
(they drop 2-6 pieces and flee; standing `steal`, a Theft told to the watch captain; the party shies from the player
on sight after), farewell. Meeting a party again: "knows you at once" (helped), "we met before", or "not you again"
(harmed; no news, no trade). Walking into a moving party's path within 3 m also stops it (gives way).

### Flight from danger (the loop back)

A party within `flee_radius_m` (70 m) of a live road encounter of the outlaws, deserters, a beast on its kill or the
dead (cloud Y's `"wild"` provider) runs back the way it came at 2.6 m/s and leaves the road (a saved delta). The first
flight per danger is noted for the slot (road, place, valley minute, what): the road thins there
(`multipliers.danger_full` 0.25 at full danger, fading linearly over 12 valley hours), a toast says so, and the
`"rumours"` provider hears it (`hear_event(lv, {kind: "travellers_fled", pos, what, road, ...})`); travellers asked
for news on that road warn of it; `danger_on_road(lv, pos)` gives the level. Wolves of `WildlifeHerds` and armies are
not a flight trigger (armies thin the road through the mix instead).

## Mean, loop back, bounds, knob (VISION 2.1)

- **Named mean**: parties per km of road, both directions, measured at midday on ordinary days (knob 1, peace, fair
  weather): **arterial about 8 (band 6..10)**, lane about 3.3 (2..5), trail about 0.6 (0.5..2.5); night (21:00-05:00)
  under 0.8 per km on the move (couriers, riders, the watch) while the rest camp by the road. Data base values are the
  departure rates (`density.classes`: arterial 9.5 by day); the measured presence is lower because round trips spend
  hours at the market or the pasture. On Belorgard's ~250 m roads that is about two parties per road at once (plus
  RoadTraffic's own walkers and cart).
- **Loop back**: war x0.45 and armies near x0.6 on the everyday kinds (the watch x3, the levy appears, couriers x3);
  a fair x1.7 (every 28th valley day) or market day x1.3, with pedlars, minstrels, farmers weighted up; storm x0.5;
  winter x0.75; famine near or refugees bring families on the move (x4); danger the travellers fled from thins the
  road (x0.25 at full, fading over 12 h). The player's threats feed that danger: a road where the player robs
  travellers empties.
- **Bounds**: `cap_per_km` (arterial 18, lane 9, trail 5) on every km of road whatever the knob and multipliers;
  the knob is clamped 0..3 (0 = nobody); the headway caps departures at 18 per km at walking speed; bodies: at most
  6 parties, 16 people, 28 animals, 3 riders drawn (ghosts and bodies kept while seen count against the 6); memory
  capped at 64 parties, dangers at 24, flights pruned after a valley day.
- **Knob**: `travel.traffic_density` (0..3, default 1), read from the journey's overrides (`JourneyKnobs.overrides_of`)
  with the default from `density.scale` in the data (named `scale`, not `knob`: datalint K302 refuses a `knob` block naming a key the schema lacks). It is **a data value, not a schema knob**: adding a key to
  `data/config/schema.json` requires regenerating `chronicle/src/knob_ids.h` (`chronicle/tools/gen_knob_ids.py`,
  checked in CI), and `chronicle/` is read-only for this lane. **Request**: append `travel.traffic_density` (float,
  0..3, default 1, scope world, group travel, read_by player, reach live) to the schema, regenerate knob ids, docs and
  count pins; nothing in this lane changes then (the reader already uses that key).

## Cheap at a distance, no pop-in

Nothing is simulated between calls: a party's place is a function of the valley time, the world's facts and a few
deltas. Only roads whose box is within ~200 m of the player are worked out (about 0.65 ms per 250 m road, headless,
with the shared mix cache), 4 times a second; parties walk on by their speed between. Bodies are built inside 150 m,
dropped beyond 190 m. A party that comes into being inside 95 m and within 75 degrees of where the camera looks is not
drawn until the player looks away (counted as `deferred`); one that ends (or leaves the caps) in sight keeps its bodies
walking on as a ghost until out of sight; a body jumps to a far target only when out of sight.

## Region (REALM_REGION=1)

`build_roads` adds every non-basin road of the region plan (`RegionDesign.plan.roads`, splines from `road_splines`,
class from `road_kinds`: 1 highroad = arterial, 2 = lane), named from its two nodes. The model, the view and the
card are the same. Ridden end to end by `game/tests/roadlife/test_region_ride.gd` (AUDIT_ITEMS.md 4). Chronicle caravans and armies are put only on roads that leave the market
cross (their distance is measured from it).

## Tests

- `game/tests/roadlife/test_road_life_model.gd` (pure, about 10 s, **37 checks**, 15 with planted faults): the named
  mean per class (fault: base x2.5), determinism (fault: another seed), walking speed, war empties (fault: war x1) and
  brings the levy and the watch, a fair fills (fault: fair x1), night camps (fault: camps from 02:00), rain shelter
  (fault: no rain spell), flight (fault: no flight delta), danger thins and fades (fault: danger x1), caps and knob
  0/3/9 (fault: cap 999), a round trip is one party both ways, real named places, Chronicle caravan and army mapping,
  the view's sight rule (fault: zero cone) and body caps (fault: caps lifted), the pedlar's pack, cost, 13 distinct looks with known poses (fault: an unknown pose).
- `game/tests/roadlife/test_road_life_journey.gd` (New Journey, **23 checks**, several minutes): walk the valley roads
  and meet several kinds (seed 11: a Chronicle caravan, a family, the watch, a rider in 444 m), bodies drawn under the
  caps, none popping up in view, the prompt names the party and its destination, interact opens the card, the party
  halts, greet / news / way answered and remembered, a trader's wares bought through the purse, help remembered and
  recognised on meeting again, save and load keep the memory, a threat makes the party flee and the road dangerous,
  toll-takers placed on the road send nearby travellers running. Planted faults: a ware not in the pack, a corrupt
  saved section, a fleeing party, a forged id. Result on this branch: **23/23**, 0 SCRIPT ERROR (about 25 min with
  visuals on while the other parts' tests shared the 4 cores; most of it is the walk looking for a trader). Honest note:
  on seed 11 the trader met was the Chronicle's own caravan on the highroad (bought a sack of meal, 14 pieces); the test
  looks for a pedlar first over two road walks and then takes any trader. Pedlar packs are the same code path. The test remounts the AI stack with visuals on
  (`LivingValley._mount_ai_stack(true)`; headless otherwise draws no people) so the view is exercised too.

Both registered in `tools/ci/run_godot_headless_ci.ps1` after `test_wild_encounters_journey`.

## Photo list for the PC (all renders here would be `llvmpipe / NOT GPU-verified`; none were taken)

1. **The highroad at 10:00.** New Journey seed 11; walk east from the market cross along `east_caravan_highroad` to
   (140, -11), look east. Two or three parties: a carter with mules, pilgrims, a rider overtaking. Photo from behind
   the player; then face one and photo the prompt.
2. **A shepherd and flock, 06:00-08:00.** `north_quarry_road` or `east_farmland_lane` from its start outward: sheep
   in rows of three behind the shepherd, a dog at the side. Check the sheep's walk and their spacing.
3. **Night camp, after 21:00.** Any arterial road: parties at 6 m off the road, crouched and warming hands in a
   ring (no fire prop is placed: say if one is needed).
4. **A rider or courier.** The highroad: the rider rig sits on a horse (pose `sit_talk` at +1.05 m): judge the seat.
5. **The talk card and the pedlar's pack.** Face a pedlar, `[E]`, "See the wares": up to three goods with prices.
6. **Flight.** Set `travel.encounter_rate` 3, walk the mill road until toll-takers wait ahead: travellers near them turn
   and run back toward town; the toast says so.

## PC-lane and shared edits

- `game/scenes/valley/valley_life.gd`: one line (`add_provider("roadlife", RoadLife.new())`).
- `game/scenes/valley/valley_session.gd`: one line (`RoadLifeLog.register(self)`).
- `tools/ci/run_godot_headless_ci.ps1`: two test rows. `docs/SAVES.md`: one row.
- No edits in `game/rig/`, `game/ui/`, `game/world/settlement/`, `game/world/region/`, `chronicle/`.

## Look spec (owner's note: "nothing should look or play the same as its neighbour")

Done here, cheaply (data `kinds.*` + `RoadLifeView`): each of the 13 kinds has its own signature of pace (0.8 m/s
family and shepherd .. 4.2 m/s courier), number (1 .. 7), animals (a flock of 6-12 sheep in rows of three with a dog
at the side; one or two pack mules for carters, pedlars, farmers, families; a horse under a courier or rider), prop
in the right hand (sack, staff, spear) and carriage over the walk cycle (`ResidentPoses` overlay: `carry` under a
load for carters, pedlars, farmers (all of them), families; `patrol` for hunters, the watch and the levy (all)); after
dark a lantern held up in the left hand (AiProps lantern, shown only at night) by carters, pedlars, shepherds,
pilgrims, brothers of the road, couriers and the watch. Model check RL18: 13 kinds, 13 distinct signatures, every
pose known (planted fault: an unknown pose). Night camps sit in a ring; shelterers stand at the verge.

For the PC (form, finer cells, light; not done here):

| Kind | Silhouette and load | Gait / secondary motion | Light and material |
| --- | --- | --- | --- |
| carter | broad back, sacks lashed on the mules, a whip | heavy steady step, mules' loads sway | lantern on a pole at night; dusty wool, leather |
| farmer | baskets or a yoke with two pails | brisk to market, slower home (lighter load after market: drop the baskets on the return leg, `heading` < 0) | straw hat, undyed linen |
| shepherd | crook taller than the head, the flock as a moving blob | slow amble, flock drifts and bunches, dog circles (secondary loop) | sheepskin; lantern low at dusk |
| pedlar | towering back-frame pack, hung pots that glint | stooped, short steps; pots swing | bright patched cloth: the most colourful kind |
| pilgrim | staff, wide hat, shell badge | slow even pace, stop at shrines (RoadTraffic stops) | grey robes; candle-lantern at night |
| courier | lean rider, satchel, pennant on a short staff | trot/canter, overtakes everything | lantern and a reflective badge at night; the realm's colour |
| rider | mounted, cloak | walk or trot | cloak colour per wealth |
| hunter | bow or spear, game over the shoulder on the way home | quick quiet step, looks to the trees | greens and browns |
| brother of the road | hooded habit, rope belt, begging bowl | slow, hands folded | undyed habit; small lantern |
| minstrel | lute on the back, feathered cap | jaunty, bouncy step; plays when halted (a strum pose) | the brightest hat on the road |
| family on the move | adults with bundles, children, a mule piled high (bedding, a chair) | uneven pace, children lag and catch up | faded colours; no lantern (they fear the light) |
| the watch | spears upright in step, a captain in front | marching cadence, synchronised | the realm's tabard; torches at night |
| levy | mixed spears and tools, no uniform | ragged column | home clothes with one tabard piece |
| caravan (Chronicle) | 2-4 guards, 2-3 pack mules, a pennant | as carter, guards flank | the house's colours (ValleyGroundedProps pennant) |
| army (Chronicle) | a column of 8-12, banners | cadence, dust | banners, torches |

Detail by distance: inside 40 m full rigs and props; 40-150 m the rig without props, lantern as a point light only
when dark; beyond 150 m nothing (abstract). Cost to measure on the GPU: 6 parties x up to 16 people + 28 animals.

## For the measured ride (part 6)

`parties_near(lv, pos, radius_m)` returns RoadParties records with `id` (int, stable per party; negative for a
Chronicle party), `sid`, `kind` (one of the 13 kinds, or `caravan` / `army`), `pos` (Vector3), `from`, `to`, `state`.
13 kinds exist; on arterial roads by day 10 of them travel (hunters and shepherds keep to lanes and trails, the levy
only in war), so 6+ distinct kinds over 20 km is expected at knob 1; the named mean is about 8 parties per km on an
arterial road at midday (fewer at night, on lanes and trails). RoadTraffic's own walkers and carts are not in that
list.

## Not done

- No schema knob (see the request above); no menu row for the density.
- Rain shelter is under the trees at the verge, not at a real shelter; camps have no fire prop.
- The rain spells seen are kept for the run only (after a load, sheltering parties may stand a little elsewhere; out
  of sight, since a load puts the player down fresh).
- Flight from wolves of `WildlifeHerds` and from armies in sight is not wired (armies thin the road through the mix).
- Families' children use the adult rig with `age_band` child if the factory supports it; not checked visually.

## Between the towns (24 December 2026, `claude/cloud-u-country`)

With the country open (`REALM_REGION=1`) a caravan or host of the Chronicle that travels between two towns of this country, or in or out of it,
walks its real way: `RoadRoutes` (`game/world/roadlife/road_routes.gd`, pure) makes a net of the region plan's roads, finds the shortest way, and sets
the party as far along it as it is in the Chronicle (between two towns by its share of the road; to or from outside by the gate on that side, at its
true distance). `RoadLife._country_parties` puts its record on every road of its way, so that it goes on over a crossroads.

- One in the player's sight goes on by its own legs, whatever the Chronicle says of its place since, and is set right once he has lost it.
- It camps where it is at night. Its card names whence, whither, how many (a host its true number) and the caravan's load.
- Belorgard's own carts (`ValleyCaravanParties`) take caravans first; those are not drawn twice.
- Few, by the Chronicle's own count: in ten days of seed 11 at most three at once, 0.5 a km. The everyday traffic is unchanged.

Tests: `test_road_routes.gd` (pure, seconds), `test_country_parties.gd` (New Journey, by keys). Region off: nothing changes.
