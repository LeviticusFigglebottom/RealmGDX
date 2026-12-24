# Lane N, part water: rowboats, swimming, coastal sailing, mounted combat and mount gear

Branch `claude/cloud-n-water`. Seed 1 (New Journey defaults). Headless Linux only (llvmpipe / NOT GPU-verified: no
picture was taken; the PC judges the look).

## Path from Title

Title -> New Journey (`MainMenu.launch_new_world`) -> the Living Valley. Everything below is reached on foot from there.
`ValleyEconomyBinding.after_world_ready` builds `ValleyWater` (game/scenes/valley/valley_economy_binding.gd:340), which
builds `ValleySaddle` (game/scenes/valley/n/valley_water.gd:136).

## Before this part

| System | Reachable? | Where |
|---|---|---|
| Swimming (`SwimController`) | yes, already | ValleySession.swim over `ValleyWorld.query_water_y` (valley_world.gd:404, :1454); bodies get it in `add_player_body` (:868); RigActor steps it (rig_actor.gd:558); jump/crouch swim up/down (player_controller.gd:1086). Millpond west of Belorgard (about x -100..-60, z 14..46, 3 m deep) and the river channel north of it |
| Drowning | no consequence | `SwimController.drowned` is emitted (swim_controller.gd:208) and nobody listens; breath simply stays at 0 |
| Swim stamina | none | swimming cost nothing |
| Rowboats (`RowboatSim`) | panel/command only | `rowboat_spawn` / `rowboat_board_sim` / `rowboat_row_sim` sim commands (valley_sim_command_router.gd:874-889); no boat, jetty keeper or key in the world |
| Coastal sailing (`SailingNavalSim`) | headless only | game/depth/sailing_naval.gd; the walked valley has no coast; `maritime_book_ferry` is a router op with no place |
| Mounted combat (`MountedCombatSim`) | headless only | game/depth/mounted_combat.gd; in the valley the saddle refused every attack ("dismount first", valley_mounts.gd `_on_rider_executed`) |
| Mount gear | data only in the sim | `MountedCombatSim` tiers; nothing sold, nothing on `HorseBody` |

## Now reachable (player keys and prompts)

**Wade's Boats** (data/ai/water_craft.json, `ValleyWater`): a hire post on the bank at the landward end of the millpond's
fishing jetty, (-55.0, 0.0, 28.4). Osric Wade trades 06:00-20:00.
- `[interact] Wade's Boats` opens the card: **Hire a skiff** (6 copper fee + 20 deposit), **Buy a skiff** (90), Leave.
  The skiff is tied off the jetty head's west end, (-71.3, 30.25). The one purse pays (ValleyPurse reconcile, Person wealth).
- On the jetty head (-68.9, 30.25): `[interact] Board your boat`. The body is carried in the rower's seat
  (`RigActor.carrier` = the boat's `BoatCarrier`).
- Rowing: the movement actions. Forward pulls both oars, steering pulls one oar harder toward where the camera's
  forward points (`ValleyWater.oars_for`), back backs water. RowboatSim floats, drifts and turns her; a bank stops her
  (she never leaves the water).
- `[interact] Step ashore`: the nearest dry, walkable bank within 3.5 m; `No bank within reach` otherwise. At the jetty
  the prompt reads `Tie up at the jetty`: she is moored and the rower steps onto the head.
- A hired skiff tied up at the jetty is handed back at the card (**Return the hired skiff**): the deposit comes back.
- Boats stay where they were left and save with the journey (livelihoods state, `valley_state`); the hire and deposit
  save in the new `n_water` adapter (TRVL). A rower saved aboard is seated again on Continue.

**Swimming rules** (`ValleyWater._tick_swim`, valley_water.gd:675): swimming costs stamina (3/s stroking, 0.6/s treading);
at no stamina the toast says to make for the bank. Under water with breath below 35: `Your lungs burn. Swim up!`. At no
breath the swimmer chokes: 14 health a second until his head is up (`_choke`). At none left the water has beaten him, a defeat
like any other (lead, 2026-12-23): down, not dead (dead only in a permadeath journey), and `rescue` says what came of it. By the millpond
Osric Wade has him out with a boathook, three hours pass, he wakes by Wade's post with three tenths of his health and pays 12 coppers
and a twentieth of his purse, 60 at most; elsewhere somebody on the bank does it and he wakes in the town; an empty purse pays
nothing. A full breath lasts about six seconds under water (SwimController), the choking about seven more. For the motion lane: he
lies on the surface as `RigActor._down` leaves him; the floating body is yours.

**Harrow's Stable, tack and gear** (data/ai/mount_gear.json, `MountGear`, `ValleySaddle`): once a horse is owned the
stable card gains **Tack and gear**: war saddle (60), curb bridle (25), quilted caparison (40), mail barding (110); each
slot's stock piece is free and can be fitted back. Fitted gear sets `HorseBody.gear_speed / gear_drain / gear_turn`
(mail barding: 0.9 speed, 1.25 stamina cost; curb bridle: 1.2 turn).

**Fighting from the saddle** (`ValleySaddle.strike_from_saddle`): needs a saddle you can fight from (the war saddle).
Without one the old refusal stands unchanged (today's safe behaviour is the default: nobody's game changes until they
buy one). With one:
- The attack key strikes with the weapon in hand: its moveset damage x `MountedCombatSim.resolve_mounted_swing`'s speed
  and height multipliers, landing on what the valley's blows land on (`apply_player_melee_hit`). Each strike costs the
  horse 4 stamina; 0.6 s between strikes.
- A polearm in hand, at 7.5 m/s or more (a gallop) held over a 12 m run-up: the strike is a couched lance
  (`couch_lance` + `resolve_couched_lance`: velocity multiplier, lance may shatter), reach 3.6 m; it spends the charge
  (speed x 0.62) and 10 stamina. A blown horse will not charge.
- A blow on the rider may throw him: force (damage, +14 heavy, less the barding's ward) against seat (22 + gear).
  Thrown: dismounted beside her, 10 health lost, never below 1. Only riders in a war saddle can be thrown.
- Guard, dodge and shove stay refused in the saddle; casting too.

**Coastal sailing** (`CoastalVoyage`, game/depth/coastal_voyage.gd): ports Saltmouth, Gullhaven, Cragport and three
routes in data; the day's wind (RealmRng TRV_Weather by seed and day); each leg sailed by `SailingNavalSim` (a reach held
on its bearing; a leg into the wind beaten up in tacks); helm steady / brisk / press (press is faster and strains the
hull in a gale: a repair in copper, never a sinking). `CoastalVoyage.offers(port)` returns the rows a harbour card
would show.

## Not walkable yet (plainly)

- **The valley has no coast and no harbour.** Coastal passages exist as rules, data and tests only; no place offers
  them. A harbour scene (a PC/world lane) would call `CoastalVoyage.offers` and `sail` from its card.
- The boatwright is a post, not a resident rig; he has no schedule or talk lines in ValleyTalk.
- No swing animation from the saddle: the strike resolves and the FSM is set back to idle (as the refusal did), so
  the rider's body does not swing. The rower sits in the ride pose (gait halt), not a rowing pose. Boat mesh is
  RowboatSim's voxel skiff, untested on screen.
- The living world does not answer yet: no resident remarks about boats, no notice/Chronicle event, the fees do not
  reach a Person's wealth (no bounded hook found without new notice channels).
- Swimming in the river channel works where `query_water_y` says water (the millpond and river within Belorgard's
  square); the region pager's rivers use `region.water_y` (not exercised by the tests).
- No schema knob was added: the saddle rules are gated by gear the player buys, and a knob would change chronicle
  (`chronicle/src/knob_ids.h` is generated from schema.json) while five parts run.

## Tests

- `game/scenes/valley/n/tests/test_n_water_e2e.gd` (from New Journey, player commands; ~4 min): jetty, hire, board,
  row, land, swim, gasp rule, save -> Title -> Continue, row back and return; horse, gear, spear from the armory rack,
  lance charge and swing at the training yard's timber straw man, gear save. One setup step tops up the purse.
- `game/scenes/valley/n/tests/test_n_water_rules.gd` (fast): oars, RowboatSim hooks, MountGear, save planted faults,
  CoastalVoyage, the fall rule in the valley (riding saddle: unchanged), the gasp floor.

## For the PC to photograph (seed 1, New Journey)

1. 10:00, stand on the bank at (-55, 0, 28.4) facing west: the hire post with the jetty behind it.
2. Hire, then from (-68.9, -1.0, 30.25) look west: the skiff tied off the jetty head.
3. Board and row south 10 m: the rower in the boat on the pond (third person; the ride pose is the open problem).
4. Step ashore near (-67, -1, 42): the boat beached at the bank.
5. Swim out to (-78, 34) and dive (crouch): the breath warning toast, then the gasp toast.
6. Harrow's Stable card with a horse owned: the "Tack and gear" row and the gear card's facts.
7. West of the training yard on z = 16, gallop east with an ash spear (armory rack) at the timber straw man: the lance
   toast, and whether anything on screen shows the strike (it will not swing: open problem).
