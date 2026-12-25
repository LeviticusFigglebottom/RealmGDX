class_name ForestryGlassworksSim
extends RefCounted
## Pure Fixed-Point Integer Royal Forestry, Woodland Coppicing, River Timber Rafting,
## Charcoal Kilns & Forest Glasshouses Engine natively inside `game/livelihoods/forestry/`
## for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Woodland & Taiga Anchoring:
##       * Binds real Chronicle settlements into woodland/taiga forestry compartments (`mixed_forest`,
##         `deepwood`, `pine_upland`, `taiga`), Royal Hunting Reserves (`crown_reserve: bool`),
##         regional timber indices (`timber_index_bp`), Crown forestry tithe (`royalty_bp`) &
##         downstream river timber-rafting corridors feeding `ShipyardArmadaSim` dockyards.
##   - Ecological Canopy Balance & Live `FaunaEcologySim` Coupling:
##       * Sustainable Rotational **Coppicing & Replanting** (`coppice_replant`) harvests renewable
##         hazel/oak timber & potash brushwood while preserving canopy `>= 7500 bp` and keeping
##         live `FaunaEcologySim` `red_stag` / `wild_boar` woodland herds intact (`0` displacement!).
##       * Greedy **Clear-Cutting** (`clear_cut`) yields a short-term log surge but collapses canopy
##         `< 3000 bp`, displaces live `FaunaEcologySim` woodland herds away from the barren slope,
##         and spikes hillside soil-erosion flood risk (`>= 7500 bp` + `NoticeFeed` `event.Flood`!).
##   - Royal Forest Eyre Law (`TrialSim` & `NoticeFeed`):
##       * Felling Crown oaks inside a `crown_reserve` without a Woodreeve Charter (`charter_id`)
##         triggers **`forest_eyre_trespass`**: live `TrialSim` Trespass crime record, heavy Crown
##         Eyre fine into `crown_treasury_cp`, axe & timber confiscation, and a slot-scoped
##         `NoticeFeed` Woodreeve warrant (`deed.Trespass` + `event.BountyPosted`)!
##   - Live C++ `MatterSim` Thermal Physics:
##       * **Charcoal Clamp Slow-Pyrolysis (`380..480°C` / `3800..4800 dc`)**: turf-sealed earthen
##         mound produces pure smelter-grade charcoal (compatible with `MiningFoundrySim`!) + white
##         wood-ash potash with `0` wildfire breakout.
##       * **Dry-Gale Unsealed Charcoal Wildfire Breakout (`>= 850°C` / `>= 8500 dc`)**: leaving a
##         clamp unsealed during a dry summer gale (`WeatherClimateSim`) sparks live `MatterSim`
##         flame breakout scorching adjacent woodland canopy + `NoticeFeed` fire alarm!
##       * **Forest Glasshouse Potash Annealing Furnace (`>= 1100°C` / `>= 11000 dc`)**: melts
##         wood-ash potash + river quartz sand + smelter charcoal into promoted `$i64` `ItemLedger`
##         **Crown-Blown Stained-Glass Rose Panels** (`ruby`, `cobalt`, `emerald`, `amber`) for
##         Cathedrals & Abbeys!
##   - Live `WeatherClimateSim` River Timber Rafting & Promoted `$i64` Shipwright Oak Knees:
##       * Spring freshets float bound timber rafts rapidly & cheaply downstream to dockyards,
##         minting promoted `$i64` `ItemLedger` **Seasoned Shipwright Oak Knees** (`timber_grade:
##         "seasoned_oak"` for `ShipyardArmadaSim`!); summer drought low-water cleanly rejects heavy
##         raft launches with **`river_too_shallow`**.
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`
##     (`KNOB -> PSLT -> LDGR -> ECON -> END_`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-forestry-glassworks/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Ecological Canopy, Soil Erosion & Royal Forest Eyre Fixed-Point Constants
const SUSTAINABLE_CANOPY_FLOOR_BP := 7500      # >= 75.00% healthy coppice canopy preserves fauna!
const CLEARCUT_COLLAPSE_CEILING_BP := 3000     # < 30.00% clear-cut canopy collapses habitat!
const EROSION_FLOOD_ALERT_BP := 7000           # >= 70.00% hillside erosion spikes flood risk!
const WOODREEVE_CHARTER_FEE_CP := 140          # Royal Woodreeve Charter fee -> crown_treasury_cp
const EYRE_TRESPASS_FINE_CP := 260             # Heavy Royal Forest Eyre fine on unchartered Crown oak felling

## Live C++ MatterSim Thermal Thresholds (deci-°C, 10 dc = 1.0°C)
const PYROLYSIS_MIN_DC := 3800                 # 380.0°C lower slow-pyrolysis band
const PYROLYSIS_MAX_DC := 4800                 # 480.0°C upper controlled slow-pyrolysis band
const WILDFIRE_BREAKOUT_MIN_DC := 8500         # >= 850.0°C live MatterSim flame breakout!
const GLASSHOUSE_MELT_MIN_DC := 11000          # >= 1100.0°C live MatterSim potash-silica glass melt!

## River Timber Rafting Depth & Freight Constants (mm & cp)
const RAFT_MIN_RIVER_DEPTH_MM := 1100          # < 1100 mm drought stage rejects heavy timber rafts (`river_too_shallow`)
const FRESHET_DEPTH_MM := 2250                 # Spring snowmelt / freshet high-water channel depth
const DROUGHT_DEPTH_MM := 680                  # Dry summer low-water gravel-bar depth
const NORMAL_DEPTH_MM := 1480                  # Normal flow channel depth
const WAGON_FREIGHT_CP_PER_TON := 16           # Expensive muddy road ox-wagon cost
const RAFT_FRESHET_CP_PER_TON := 4             # Fast & cheap spring freshet river-raft cost
const RAFT_NORMAL_CP_PER_TON := 7              # Normal-stage river-raft cost
const QUARTZ_SAND_UNIT_CP := 4
const CHARCOAL_MARKET_UNIT_CP := 6
const POTASH_MARKET_UNIT_CP := 5
const COLORANT_UNIT_CP := 14

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const COMPARTMENT_ID_TAG := 0x51 << 56
const CHARTER_ID_TAG := 0x52 << 56
const CLAMP_ID_TAG := 0x53 << 56
const GLASS_ID_TAG := 0x54 << 56
const RAFT_ID_TAG := 0x55 << 56
const KNEE_ID_TAG := 0x56 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const FORESTRY_COMMANDS := [
	[&"forestry_charter_compartment", CommandOps.Route.SIM, ["compartment_id"]],
	[&"forestry_harvest_woodland",    CommandOps.Route.SIM, ["compartment_id", "harvest_mode", "tons_requested"]],
	[&"forestry_burn_charcoal_clamp", CommandOps.Route.SIM, ["compartment_id", "cordwood_tons", "turf_sealed", "windbreak_built"]],
	[&"forestry_blow_stained_glass",  CommandOps.Route.SIM, ["compartment_id", "glass_color", "charcoal_units", "potash_units", "quartz_sand_units"]],
	[&"forestry_float_timber_raft",   CommandOps.Route.SIM, ["compartment_id", "timber_tons", "season_oak_knees"]],
]

## 4 Canonical Jewel-Toned Cathedral Stained-Glass Crown Sheet Colors
const GLASS_COLOR_ORDER: Array[String] = [
	"ruby",
	"cobalt",
	"emerald",
	"amber",
]

const GLASS_COLOR_SPECS := {
	"ruby": {
		"id": "ruby",
		"title": "Crown-Blown Ruby Rose Panel",
		"mineral_oxide": "cuprous_gold_ruby",
		"base_value_cp": 480,
		"min_charcoal": 4,
		"min_potash": 2,
		"min_sand": 2,
		"quality_bonus": 14,
		"downstream": "Cathedral / Abbey Rose Window",
	},
	"cobalt": {
		"id": "cobalt",
		"title": "Crown-Blown Cobalt Rose Panel",
		"mineral_oxide": "zafre_cobalt_oxide",
		"base_value_cp": 460,
		"min_charcoal": 4,
		"min_potash": 2,
		"min_sand": 2,
		"quality_bonus": 12,
		"downstream": "Cathedral / Abbey Clerestory",
	},
	"emerald": {
		"id": "emerald",
		"title": "Crown-Blown Emerald Rose Panel",
		"mineral_oxide": "verdigris_copper_oxide",
		"base_value_cp": 420,
		"min_charcoal": 4,
		"min_potash": 2,
		"min_sand": 2,
		"quality_bonus": 10,
		"downstream": "Cathedral / Abbey Cloister",
	},
	"amber": {
		"id": "amber",
		"title": "Crown-Blown Amber Rose Panel",
		"mineral_oxide": "silver_stain_ochre",
		"base_value_cp": 390,
		"min_charcoal": 4,
		"min_potash": 2,
		"min_sand": 2,
		"quality_bonus": 8,
		"downstream": "Abbey Chapterhouse Lancet",
	},
}

## Authoritative Pure-Integer Simulation State (ZERO floats!)
var world_seed: int = 6101
var current_tick: int = 1440
var current_year: int = 114
var current_day: int = 1

var next_comp_seq: int = 1
var next_charter_seq: int = 1
var next_clamp_seq: int = 1
var next_glass_seq: int = 1
var next_raft_seq: int = 1
var next_knee_seq: int = 1
var next_event_seq: int = 1

var crown_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"compartment_count": 0,
}

var compartments: Dictionary = {}          # int ($i64) compartment_id -> Woodland Compartment Dictionary
var compartment_order: Array[int] = []     # Ordered compartment IDs matching Chronicle settlements
var charters: Dictionary = {}              # int ($i64) charter_id -> Woodreeve Charter Dictionary
var clamp_runs: Dictionary = {}            # int ($i64) clamp_id -> Charcoal Pyrolysis Run Record
var glass_ledger: Dictionary = {}          # int ($i64) glass_id -> Blown Stained-Glass Rose Panel Record
var raft_shipments: Dictionary = {}        # int ($i64) raft_id -> River Timber Raft Shipment Record
var oak_knee_ledger: Dictionary = {}       # int ($i64) knee_id -> Seasoned Shipwright Oak Knees Record
var slots: Dictionary = {}                 # int player_slot -> Per-Slot Isolated Forestry & Glassworks State
var eyre_docket: Array[Dictionary] = []
var hazard_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References
var fauna_sim: FaunaEcologySim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var weather_sim: WeatherClimateSim = null
var item_ledger: ItemLedger = null
var shipyard_sim: ShipyardArmadaSim = null


func _init(p_world_seed: int = 6101, p_tick: int = 1440, p_year: int = 114) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in FORESTRY_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


# ===================================================================== Live Cross-System Attachments

func attach_fauna_sim(sim: FaunaEcologySim) -> void:
	fauna_sim = sim
	if fauna_sim != null and not compartments.is_empty():
		_sync_compartments_to_fauna()


func attach_trial_sim(sim: TrialSim) -> void:
	trial_sim = sim


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_shipyard_sim(sim: ShipyardArmadaSim) -> void:
	shipyard_sim = sim


# ===================================================================== Integer Helpers & Lossless $i64 Allocators

static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


func _alloc_id64(tag: int, ent: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_compartment_id(settlement_id: int) -> int:
	var seq := next_comp_seq
	next_comp_seq += 1
	return _alloc_id64(COMPARTMENT_ID_TAG, settlement_id ^ (seq * 4099), RealmRng.STREAM_WG_RESOURCES, seq)


func _alloc_charter_id(slot_id: int, compartment_id: int) -> int:
	var seq := next_charter_seq
	next_charter_seq += 1
	return _alloc_id64(CHARTER_ID_TAG, compartment_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_POL_ADMIN, seq)


func _alloc_clamp_id(slot_id: int, compartment_id: int) -> int:
	var seq := next_clamp_seq
	next_clamp_seq += 1
	return _alloc_id64(CLAMP_ID_TAG, compartment_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_FIRE_IGNITE, seq)


func _alloc_glass_id(slot_id: int, compartment_id: int) -> int:
	var seq := next_glass_seq
	next_glass_seq += 1
	return _alloc_id64(GLASS_ID_TAG, compartment_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_raft_id(slot_id: int, compartment_id: int) -> int:
	var seq := next_raft_seq
	next_raft_seq += 1
	return _alloc_id64(RAFT_ID_TAG, compartment_id ^ (slot_id * 524287 + seq), RealmRng.STREAM_WG_RIVERS, seq)


func _alloc_knee_id(slot_id: int, compartment_id: int) -> int:
	var seq := next_knee_seq
	next_knee_seq += 1
	return _alloc_id64(KNEE_ID_TAG, compartment_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_ECO_TRADE, seq)


# ===================================================================== Player Slot Lifecycle (Strict 2P Isolation)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 2500,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Forester_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"oak_timber_tons": 0,
		"pine_cordwood_tons": 0,
		"seasoned_oak_knees": 0,
		"charcoal_stock": 0,
		"potash_stock": 0,
		"quartz_sand_stock": 12,
		"axe_confiscated": false,
		"confiscated_tons_total": 0,
		"eyre_trespass_count": 0,
		"eyre_fines_paid_cp": 0,
		"eyre_bounty_owed_cp": 0,
		"wildfire_incidents": 0,
		"charter_ids": [],                 # Array[int] ($i64)
		"glass_panel_ids": [],             # Array[int] ($i64)
		"oak_knee_ids": [],                # Array[int] ($i64)
		"raft_shipment_ids": [],           # Array[int] ($i64)
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
		"crown_fees_paid_cp": 0,
		"vendor_spent_cp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_compartment(compartment_id: int) -> Dictionary:
	if not compartments.has(compartment_id):
		return {}
	return (compartments[compartment_id] as Dictionary).duplicate(true)


func get_compartment_by_index(index: int) -> Dictionary:
	if index < 0 or index >= compartment_order.size():
		return {}
	return get_compartment(compartment_order[index])


func list_compartment_ids() -> Array[int]:
	return compartment_order.duplicate()


## Verifies exact copper-pence conservation across ALL slots + Crown Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current_coin := 0
	var sum_gross := 0
	var sum_crown_fees := 0
	var sum_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current_coin += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_crown_fees += int(st["crown_fees_paid_cp"])
		sum_fines += int(st["eyre_fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current_coin + crown_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and (sum_crown_fees + sum_fines) == crown_treasury_cp and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current_coin,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_fauna: FaunaEcologySim = null,
	p_trial: TrialSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_ledger, p_weather, p_fauna, p_trial)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_fauna: FaunaEcologySim = null,
	p_trial: TrialSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_fauna := p_fauna if p_fauna != null else fauna_sim
	var eff_trial := p_trial if p_trial != null else trial_sim

	match op:
		&"forestry_charter_compartment":
			return purchase_woodreeve_charter(player_slot, int(args["compartment_id"]), eff_ledger)
		&"forestry_harvest_woodland":
			return harvest_woodland(
				player_slot,
				int(args["compartment_id"]),
				String(args["harvest_mode"]),
				int(args["tons_requested"]),
				eff_fauna,
				eff_trial,
				eff_ledger
			)
		&"forestry_burn_charcoal_clamp":
			return burn_charcoal_clamp(
				player_slot,
				int(args["compartment_id"]),
				int(args["cordwood_tons"]),
				bool(args["turf_sealed"]),
				bool(args["windbreak_built"]),
				eff_weather,
				eff_fauna,
				bool(args.get("run_live_matter", true))
			)
		&"forestry_blow_stained_glass":
			return blow_stained_glass(
				player_slot,
				int(args["compartment_id"]),
				String(args["glass_color"]),
				int(args["charcoal_units"]),
				int(args["potash_units"]),
				int(args["quartz_sand_units"]),
				eff_ledger,
				bool(args.get("bellows_stoked", true))
			)
		&"forestry_float_timber_raft":
			return float_timber_raft(
				player_slot,
				int(args["compartment_id"]),
				int(args["timber_tons"]),
				bool(args["season_oak_knees"]),
				eff_weather,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unknown_forestry_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Woodland & River Corridor Binding

## Binds to a live C++ `Chronicle` world, indexing real woodland & taiga realms, Royal Hunting
## Reserves (`crown_reserve: bool`), timber indices & downstream river log-floating corridors.
@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, p_fauna: FaunaEcologySim = null, data_dir := "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	if p_fauna != null:
		fauna_sim = p_fauna

	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv in (sv_arr as Array):
				if sv is Dictionary:
					raw_setls.append(sv as Dictionary)
	if raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_has_no_settlements"}

	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := 0 if int(a.get("ruined", 0)) > 0 else 1
		var rb := 0 if int(b.get("ruined", 0)) > 0 else 1
		if ra != rb:
			return ra > rb
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var realms_by_id: Dictionary = {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv as Dictionary

	var forest_biomes: Array[String] = ["mixed_forest", "deepwood", "taiga", "pine_upland"]
	var river_names: Array[String] = ["Greenbough Reach", "Stagwater Run", "Pineflume Torrent", "Oakenford Channel"]
	var dock_targets: Array[String] = ["Royal Admiralty Slipway", "Hanseatic Timber Quay", "Highwater Mast Dock", "Estuary Shipwright Yard"]

	compartments.clear()
	compartment_order.clear()
	var count := mini(raw_setls.size(), 8)
	for i in range(count):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 6001 + i))
		var sname := String(sd.get("name", "Woodhaven %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Woodhaven %d" % (i + 1)
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Crown Forest Shire"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "hearthfolk"
		var biome_id := forest_biomes[i % forest_biomes.size()]
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary:
				var desc: Dictionary = desc_v
				if desc.has("culture"):
					culture_id = HeraldryGenerator.culture_id_from_index(int(desc["culture"]), data_dir)

		var timber_index_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				for gv in ((pr_v as Dictionary)["goods"] as Array):
					if gv is Dictionary:
						var gd: Dictionary = gv
						var gname := String(gd.get("name", gd.get("id", ""))).to_lower()
						if gname.contains("timber") or gname.contains("wood") or gname.contains("lumber"):
							var ir_v: Variant = gd.get("index_ratio", 1.0)
							if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
								timber_index_bp = clampi(int(round(float(ir_v) * 10000.0)), 8000, 16000)
								break

		# First two compartments are Royal Hunting Forest Reserves (`crown_reserve: true`) to showcase
		# chartered coppicing (Compartment 0) vs unchartered Royal Forest Eyre poaching (Compartment 1),
		# while Compartment 2+ provide open Taiga / Pine Upland guild tracts!
		var is_crown_reserve := (i < 2) or (posmod(i, 3) == 0)
		var comp_id := _alloc_compartment_id(sid)
		var royalty_bp := 900 + RealmRng.draw_int_range(world_seed, sid ^ realm_id, RealmRng.STREAM_POL_ADMIN, 601, i, 0, 500)
		var init_canopy := 8600 + RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_WG_RESOURCES, 602, i, 0, 600)
		var init_soil := 8800 + RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_WG_RESOURCES, 603, i, 0, 500)
		var stand_tons := 140 + RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_WG_RESOURCES, 604, i, 0, 60)

		compartments[comp_id] = {
			"compartment_id": comp_id,
			"compartment_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"woodland_name": "%s %s" % [sname, "Royal Hunting Wood" if is_crown_reserve else "Taiga Timber Reach"],
			"biome_id": biome_id,
			"crown_reserve": is_crown_reserve,
			"chartered_slots": {},             # str(slot_id) -> int ($i64) charter_id
			"canopy_bp": init_canopy,
			"soil_stability_bp": init_soil,
			"erosion_flood_risk_bp": 600,
			"stand_timber_tons": stand_tons,
			"coppice_cycles": 0,
			"clearcut_count": 0,
			"wildfire_scars": 0,
			"timber_index_bp": timber_index_bp,
			"royalty_bp": royalty_bp,
			"river_corridor_name": "%s (%s)" % [river_names[i % river_names.size()], sname],
			"dockyard_target": dock_targets[i % dock_targets.size()],
			"fauna_herd_ids": [],              # Array[int] ($i64) red_stag & wild_boar in live FaunaEcologySim
			"fauna_habitat_intact": true,
			"fauna_displaced_count": 0,
		}
		compartment_order.append(comp_id)

	if fauna_sim != null:
		_sync_compartments_to_fauna()

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"compartment_count": compartment_order.size(),
	}
	return {
		"ok": true,
		"compartment_count": compartment_order.size(),
		"compartment_ids": compartment_order.duplicate(),
		"chronicle_state_hash": c_hash,
	}


## Links live `FaunaEcologySim` `red_stag` and `wild_boar` woodland herds to each anchored compartment.
func _sync_compartments_to_fauna(target_fauna: FaunaEcologySim = null) -> void:
	var fsim := target_fauna if target_fauna != null else fauna_sim
	if fsim == null:
		return
	for idx in compartment_order.size():
		var cid := compartment_order[idx]
		var comp: Dictionary = compartments[cid]
		var existing: Array = comp["fauna_herd_ids"]
		if not existing.is_empty():
			continue
		var bid := String(comp["biome_id"])
		var sid := int(comp["chronicle_settlement_id"])
		var base_x := idx * 800
		var base_z := idx * 350
		var h_stag := fsim.spawn_herd("red_stag", bid, 12, base_x, base_z, "sheltered", sid, 620)
		var h_boar := fsim.spawn_herd("wild_boar", bid, 10, base_x + 70, base_z + 45, "sheltered", sid, 640)
		var hids: Array = []
		if bool(h_stag.get("ok", false)):
			hids.append(int(h_stag["herd_id"]))
		if bool(h_boar.get("ok", false)):
			hids.append(int(h_boar["herd_id"]))
		comp["fauna_herd_ids"] = hids


# ===================================================================== 2. Royal Woodreeve Charter (`$i64`)

func purchase_woodreeve_charter(
	player_slot: int,
	compartment_id: int,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not compartments.has(compartment_id):
		return {"ok": false, "error": "unknown_compartment"}

	var comp: Dictionary = compartments[compartment_id]
	var st: Dictionary = slots[player_slot]
	var cslots: Dictionary = comp["chartered_slots"]
	if cslots.has(str(player_slot)):
		return {
			"ok": true,
			"already_chartered": true,
			"charter_id": int(cslots[str(player_slot)]),
			"compartment_id": compartment_id,
		}

	var fee_cp := WOODREEVE_CHARTER_FEE_CP if bool(comp["crown_reserve"]) else 60
	if int(st["coin_cp"]) < fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_charter", "required_cp": fee_cp}

	st["coin_cp"] = int(st["coin_cp"]) - fee_cp
	st["crown_fees_paid_cp"] = int(st["crown_fees_paid_cp"]) + fee_cp
	crown_treasury_cp += fee_cp
	_sync_ledger_coin_delta(p_ledger, player_slot, -fee_cp)

	var charter_id := _alloc_charter_id(player_slot, compartment_id)
	cslots[str(player_slot)] = charter_id
	(st["charter_ids"] as Array).append(charter_id)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var rec := {
		"charter_id": charter_id,
		"compartment_id": compartment_id,
		"owner_slot": player_slot,
		"woodland_name": String(comp["woodland_name"]),
		"realm_name": String(comp["realm_name"]),
		"fee_cp": fee_cp,
		"issued_tick": current_tick,
		"issued_year": current_year,
		"revoked": false,
	}
	charters[charter_id] = rec

	_push_forestry_notice(
		player_slot,
		"event.Crafted",
		int(comp["chronicle_settlement_id"]),
		"ROYAL WOODREEVE CHARTER sealed for %s (%s) — legal rotational coppicing & oak felling authorized (%d cp)." % [
			String(comp["woodland_name"]), String(comp["realm_name"]), fee_cp
		],
		0.72,
		false
	)
	_log_command(player_slot, &"forestry_charter_compartment", compartment_id,
		"Sealed Woodreeve Charter 0x%s (%d cp)" % [RealmRng.to_hex64(charter_id).substr(0, 10), fee_cp])

	return {
		"ok": true,
		"charter_id": charter_id,
		"compartment_id": compartment_id,
		"fee_cp": fee_cp,
		"charter": rec.duplicate(true),
	}


func has_valid_charter(player_slot: int, compartment_id: int) -> bool:
	if not compartments.has(compartment_id):
		return false
	var cslots: Dictionary = (compartments[compartment_id] as Dictionary)["chartered_slots"]
	if not cslots.has(str(player_slot)):
		return false
	var chid := int(cslots[str(player_slot)])
	return charters.has(chid) and not bool((charters[chid] as Dictionary).get("revoked", false))


# ===================================================================== 3. Coppicing vs Clear-Cutting, Fauna Ecology & Royal Forest Eyre Law

@warning_ignore("integer_division")
func harvest_woodland(
	player_slot: int,
	compartment_id: int,
	harvest_mode: String,
	tons_requested: int,
	p_fauna: FaunaEcologySim = null,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not compartments.has(compartment_id):
		return {"ok": false, "error": "unknown_compartment"}
	if tons_requested <= 0:
		return {"ok": false, "error": "invalid_tons_requested"}

	var mode := harvest_mode.strip_edges().to_lower()
	if mode != "coppice_replant" and mode != "clear_cut":
		return {"ok": false, "error": "unknown_harvest_mode:%s" % mode}

	var comp: Dictionary = compartments[compartment_id]
	var st: Dictionary = slots[player_slot]
	var eff_fauna := p_fauna if p_fauna != null else fauna_sim
	var eff_trial := p_trial if p_trial != null else trial_sim
	var c_sid := int(comp["chronicle_settlement_id"])

	if eff_fauna != null and (comp["fauna_herd_ids"] as Array).is_empty():
		_sync_compartments_to_fauna(eff_fauna)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var is_reserve := bool(comp["crown_reserve"])
	var chartered := has_valid_charter(player_slot, compartment_id)
	var is_eyre_trespass := is_reserve and not chartered

	# 1. Apply Ecological Canopy & Soil-Erosion Mechanics FIRST (even if poacher is caught by Woodreeves!)
	var canopy_before := int(comp["canopy_bp"])
	var displaced_now := 0
	var erosion_alert := false

	if mode == "coppice_replant":
		# Sustainable Rotational Coppicing + Sapling Replanting:
		# Preserves canopy >= 7500 bp (replanting offsets selective felling!), holds soil stable,
		# and keeps live FaunaEcologySim red_stag / wild_boar woodland habitat 100% intact (0 displacement!).
		var net_canopy := clampi(canopy_before - 350 + 250, SUSTAINABLE_CANOPY_FLOOR_BP + 300, 9600)
		comp["canopy_bp"] = net_canopy
		comp["soil_stability_bp"] = clampi(int(comp["soil_stability_bp"]) + 150, 8400, 9800)
		comp["erosion_flood_risk_bp"] = clampi(int(comp["erosion_flood_risk_bp"]) - 100, 400, 1400)
		comp["coppice_cycles"] = int(comp["coppice_cycles"]) + 1
		comp["fauna_habitat_intact"] = true
	else:
		# Unchecked Greedy Clear-Cutting:
		# Collapses canopy strictly < 3000 bp, strips hillside root stability, spikes erosion flood risk >= 7500 bp,
		# and physically drives live FaunaEcologySim red_stag / wild_boar herds away from the barren hillside!
		comp["canopy_bp"] = clampi(mini(canopy_before - 6200, 2400), 800, CLEARCUT_COLLAPSE_CEILING_BP - 300)
		comp["soil_stability_bp"] = clampi(int(comp["soil_stability_bp"]) - 5600, 1600, 3400)
		comp["erosion_flood_risk_bp"] = clampi(int(comp["erosion_flood_risk_bp"]) + 7200, 7600, 9600)
		comp["clearcut_count"] = int(comp["clearcut_count"]) + 1
		comp["fauna_habitat_intact"] = false
		erosion_alert = int(comp["erosion_flood_risk_bp"]) >= EROSION_FLOOD_ALERT_BP
		displaced_now = _displace_compartment_fauna(comp, eff_fauna, "clearcut_barren")
		comp["fauna_displaced_count"] = int(comp["fauna_displaced_count"]) + displaced_now
		if erosion_alert:
			var e_msg := "HILLSIDE EROSION & FLOOD RISK (%d%%) in %s! Clear-cutting stripped canopy to %d%% & displaced %d wildlife herds!" % [
				int(comp["erosion_flood_risk_bp"]) / 100, String(comp["woodland_name"]),
				int(comp["canopy_bp"]) / 100, displaced_now
			]
			_push_forestry_notice(player_slot, "event.Flood", c_sid, e_msg, 0.88, true)
			_record_hazard(player_slot, compartment_id, "erosion_flood_risk", int(comp["erosion_flood_risk_bp"]), e_msg)

	var avail_tons := maxi(4, int(comp["stand_timber_tons"]))
	var felled_tons := mini(tons_requested, avail_tons)
	if mode == "coppice_replant":
		# Rotational coppicing regrows shoots continuously so stand stays renewable!
		comp["stand_timber_tons"] = maxi(80, avail_tons - (felled_tons / 4))
	else:
		comp["stand_timber_tons"] = maxi(0, avail_tons - felled_tons)

	# 2. Enforce ROYAL FOREST EYRE LAW on Unchartered Crown Reserves!
	if is_eyre_trespass:
		var fine_cp := EYRE_TRESPASS_FINE_CP
		var paid_now := mini(int(st["coin_cp"]), fine_cp)
		var unpaid_bounty := fine_cp - paid_now
		if paid_now > 0:
			st["coin_cp"] = int(st["coin_cp"]) - paid_now
			st["eyre_fines_paid_cp"] = int(st["eyre_fines_paid_cp"]) + paid_now
			crown_treasury_cp += paid_now
			_sync_ledger_coin_delta(p_ledger, player_slot, -paid_now)
		if unpaid_bounty > 0:
			st["eyre_bounty_owed_cp"] = int(st["eyre_bounty_owed_cp"]) + unpaid_bounty

		st["axe_confiscated"] = true
		st["confiscated_tons_total"] = int(st["confiscated_tons_total"]) + felled_tons
		st["eyre_trespass_count"] = int(st["eyre_trespass_count"]) + 1

		var trial_crime_id := 0
		if eff_trial != null:
			eff_trial.ensure_slot(player_slot, maxi(0, int(st["coin_cp"])), 0)
			var trec := eff_trial.record_crime(player_slot, {
				"deed_kind": "Trespass",
				"subtype": "forest_eyre_trespass",
				"faction_id": "crown_watch",
				"hops": 0,
				"confidence": 248,
				"bounty_delta": fine_cp,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [c_sid * 10 + 7],
			})
			if bool(trec.get("ok", false)):
				trial_crime_id = int((trec["crime"] as Dictionary).get("crime_id", 0))

		var w_msg := "ROYAL FOREST EYRE WARRANT (%s): Unchartered felling of Crown oaks! Fine %d cp assessed, axe & %dt timber confiscated!" % [
			String(comp["woodland_name"]), fine_cp, felled_tons
		]
		_push_forestry_notice(player_slot, "deed.Trespass", c_sid, w_msg, 0.94, true)
		_push_forestry_notice(player_slot, "event.BountyPosted", c_sid, w_msg, 0.92, true)
		eyre_docket.append({
			"seq": eyre_docket.size() + 1,
			"tick": current_tick,
			"year": current_year,
			"player_slot": player_slot,
			"compartment_id": compartment_id,
			"offense": "forest_eyre_trespass",
			"harvest_mode": mode,
			"fine_cp": fine_cp,
			"paid_cp": paid_now,
			"confiscated_tons": felled_tons,
			"axe_confiscated": true,
			"trial_crime_id": trial_crime_id,
			"canopy_after_bp": int(comp["canopy_bp"]),
			"fauna_displaced": displaced_now,
		})
		_log_command(player_slot, &"forestry_harvest_woodland", compartment_id,
			"EYRE TRESPASS (%s): fine=%d cp, seized=%dt, canopy=%d bp, fauna_displaced=%d" % [
				mode, fine_cp, felled_tons, int(comp["canopy_bp"]), displaced_now
			])
		return {
			"ok": false,
			"error": "forest_eyre_trespass",
			"eyre_trespass": true,
			"fine_cp": fine_cp,
			"paid_cp": paid_now,
			"axe_confiscated": true,
			"confiscated_tons": felled_tons,
			"trial_crime_id": trial_crime_id,
			"canopy_bp": int(comp["canopy_bp"]),
			"soil_stability_bp": int(comp["soil_stability_bp"]),
			"erosion_flood_risk_bp": int(comp["erosion_flood_risk_bp"]),
			"fauna_habitat_intact": bool(comp["fauna_habitat_intact"]),
			"fauna_displaced": displaced_now,
			"compartment": comp.duplicate(true),
		}

	# 3. Clean Authorized Harvest Credits into Slot-Isolated Timber & Brushwood Stocks!
	var oak_yield := maxi(2, (felled_tons * 60) / 100) if mode == "coppice_replant" else maxi(4, (felled_tons * 75) / 100)
	var cordwood_yield := maxi(2, felled_tons - oak_yield)
	var potash_brush := maxi(2, felled_tons / 3) if mode == "coppice_replant" else maxi(1, felled_tons / 6)

	st["oak_timber_tons"] = int(st["oak_timber_tons"]) + oak_yield
	st["pine_cordwood_tons"] = int(st["pine_cordwood_tons"]) + cordwood_yield
	st["potash_stock"] = int(st["potash_stock"]) + potash_brush

	_log_command(player_slot, &"forestry_harvest_woodland", compartment_id,
		"Harvested %dt (%s): +%dt oak, +%dt cordwood, canopy=%d bp, displaced=%d" % [
			felled_tons, mode, oak_yield, cordwood_yield, int(comp["canopy_bp"]), displaced_now
		])
	return {
		"ok": true,
		"eyre_trespass": false,
		"harvest_mode": mode,
		"felled_tons": felled_tons,
		"oak_yield_tons": oak_yield,
		"cordwood_yield_tons": cordwood_yield,
		"potash_brush_units": potash_brush,
		"canopy_bp": int(comp["canopy_bp"]),
		"soil_stability_bp": int(comp["soil_stability_bp"]),
		"erosion_flood_risk_bp": int(comp["erosion_flood_risk_bp"]),
		"fauna_habitat_intact": bool(comp["fauna_habitat_intact"]),
		"fauna_displaced": displaced_now,
		"compartment": comp.duplicate(true),
	}


func _displace_compartment_fauna(comp: Dictionary, fsim: FaunaEcologySim, reason_zone: String) -> int:
	if fsim == null:
		return 0
	var displaced := 0
	for hid_v in (comp.get("fauna_herd_ids", []) as Array):
		var hid := int(hid_v)
		if not fsim.herds.has(hid):
			continue
		var h: Dictionary = fsim.herds[hid]
		h["alert_bps"] = 9400
		h["behavior_state"] = "fleeing"
		h["sheltered"] = false
		h["habitat_zone"] = reason_zone
		h["flight_count"] = int(h["flight_count"]) + 1
		h["pos_x_m"] = int(h["home_x_m"]) + 420
		h["pos_z_m"] = int(h["home_z_m"]) + 310
		# Habitat collapse reduces carrying capacity and local foraging stock
		h["carrying_capacity"] = maxi(4, int(h["carrying_capacity"]) / 2)
		h["population"] = mini(int(h["population"]), int(h["carrying_capacity"]))
		displaced += 1
	return displaced


# ===================================================================== 4. Live C++ MatterSim Charcoal Pyrolysis & Glasshouse Probes

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a live C++ `MatterSim` Charcoal Clamp Slow-Pyrolysis vs Dry-Gale Wildfire Probe:
##   - Turf-sealed earthen clamp (or protected by timber windbreak): controlled oxygen-starved
##     slow pyrolysis strictly within `380..480°C` (`3800..4800 dc`), `0` fire breakout cells,
##     adjacent coppice stays safe (`< 45°C`), yields pure smelter charcoal!
##   - Unsealed clamp under a dry summer gale (`turf_sealed == false and dry_gale == true`):
##     oxygen rush triggers live `MatterSim` runaway **`charcoal_wildfire_breakout`** (`>= 850°C`
##     / `>= 8500 dc` flames engulfing the mound & scorching adjacent woodland coppice!).
static func run_charcoal_pyrolysis_matter_probe(
	turf_sealed: bool,
	windbreak_built: bool,
	dry_gale: bool
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("pyro_mound_wood") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["pyro_mound_wood"] = {
			"name": "pyro_mound_wood",
			"phase": "solid",
			"density": 0.65,
			"heat_capacity": 1.6,
			"conductivity": 0.25,
			"ignite": 540.0,
			"fuel": 6.0,
			"burn_temp": 440.0,
			"emit_temp": 435.0,
			"burn_into": "char",
			"flame": "smoke",
			"smoke": "smoke",
			"smoke_rate": 0.45,
		}
		reg.order.append("pyro_mound_wood")
		reg.meta["pyro_mound_wood"] = {
			"source": "forestry_probe", "school": "", "doc": "Oxygen-starved slow-pyrolysis billet stack",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 32.0 if dry_gale else 18.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_dirt := int(mids.get("dirt", 2))
	var id_wood := int(mids.get("wood", 4))
	var id_foliage := int(mids.get("foliage", 6))
	var id_fire := int(mids.get("fire", 15))
	var id_smoke := int(mids.get("smoke", 16))
	var id_char := int(mids.get("char", 17))
	var id_pyro := int(mids.get("pyro_mound_wood", id_char))

	# Ground earthen hearth bed (y = 0..1)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(13, 1, 13), id_dirt, true)
	# Adjacent woodland coppice edge trees (x = 1..2 & x = 11..12, y = 2..7) to measure radiant/ember scorch!
	msim.call(&"paint_box", Vector3i(1, 2, 4), Vector3i(1, 6, 9), id_wood, true)
	msim.call(&"paint_box", Vector3i(2, 4, 4), Vector3i(2, 7, 9), id_foliage, true)
	msim.call(&"paint_box", Vector3i(12, 2, 4), Vector3i(12, 6, 9), id_wood, true)
	msim.call(&"paint_box", Vector3i(11, 4, 4), Vector3i(11, 7, 9), id_foliage, true)

	var runaway := (not turf_sealed) and dry_gale and (not windbreak_built)

	if not runaway:
		# Managed Turf-Sealed Charcoal Clamp: earthen dome insulates slow pyrolysis core at 425–445°C!
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 4, 8), id_pyro, true)
		if turf_sealed:
			# Thick insulating earthen turf mantle around and over the billet dome
			msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 5, 9), id_dirt, false)
			msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 4, 8), id_pyro, true)
			# Narrow top central smoke flue (6..7, 5, 6..7) venting white-grey pyrolysis smoke
			msim.call(&"set_cell", Vector3i(6, 5, 6), id_smoke, false)
			msim.call(&"set_cell", Vector3i(7, 5, 7), id_smoke, false)
		for x in range(5, 9):
			for y in range(2, 5):
				for z in range(5, 9):
					msim.call(&"set_temperature", Vector3i(x, y, z), 435.0 if turf_sealed else 468.0)
	else:
		# Unsealed Clamp in Dry Summer Gale: ruptured side wall sucks in gale oxygen -> >= 940°C flame breakout!
		msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 4, 9), id_wood, true)
		for x in range(4, 10):
			for z in range(4, 10):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 920.0)
				msim.call(&"set_temperature", Vector3i(x, 3, z), 980.0)
				msim.call(&"set_cell", Vector3i(x, 5, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 5, z), 960.0)
		# Gale-blown flame tongue & ember bridge jumping straight to downwind adjacent coppice (x = 10..12)!
		for x in range(9, 12):
			for z in range(5, 9):
				msim.call(&"set_cell", Vector3i(x, 4, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 910.0)
				msim.call(&"set_temperature", Vector3i(11, 5, z), 780.0)

	var curve_dc: Array[int] = []
	var peak_c := 20.0
	var core_sum_c := 0.0
	var core_samples := 0
	var coppice_peak_c := 20.0
	var fire_cells := 0

	for _s in range(10):
		msim.call(&"step", 0.05)
		var step_peak := 20.0
		var step_fires := 0
		for x in range(1, 13):
			for y in range(2, 8):
				for z in range(3, 11):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc):
						if tc > step_peak:
							step_peak = tc
						if (x <= 2 or x >= 11) and tc > coppice_peak_c:
							coppice_peak_c = tc
						if x >= 5 and x <= 8 and y >= 2 and y <= 4 and z >= 5 and z <= 8:
							core_sum_c += tc
							core_samples += 1
					if int(msim.call(&"get_cell", p)) == id_fire:
						step_fires += 1
		if step_peak > peak_c:
			peak_c = step_peak
		if step_fires > fire_cells:
			fire_cells = step_fires
		curve_dc.append(int(round(step_peak * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var mean_core_dc := int(round((core_sum_c / float(maxi(1, core_samples))) * 10.0))
	var coppice_dc := int(round(coppice_peak_c * 10.0))
	var wildfire_breakout := runaway and peak_dc >= WILDFIRE_BREAKOUT_MIN_DC and fire_cells > 0
	var controlled_pyrolysis := (not wildfire_breakout) and peak_dc >= PYROLYSIS_MIN_DC and peak_dc <= PYROLYSIS_MAX_DC and fire_cells == 0

	return {
		"ok": true,
		"turf_sealed": turf_sealed,
		"windbreak_built": windbreak_built,
		"dry_gale": dry_gale,
		"peak_temp_dc": peak_dc,
		"mean_core_dc": mean_core_dc,
		"adjacent_coppice_dc": coppice_dc,
		"fire_cells": fire_cells,
		"controlled_pyrolysis": controlled_pyrolysis,
		"wildfire_breakout": wildfire_breakout,
		"thermal_curve_dc": curve_dc,
	}


## Runs a live C++ `MatterSim` Forest Glasshouse Potash Annealing Furnace Probe:
##   - Stoked charcoal + wood-ash potash + quartz sand crucible reaches `>= 1100.0°C` (`>= 11000 dc`),
##     melting clear potash-silica crown glass ready for jewel-toned stained-glass blowing!
##   - Unstoked / under-fuelled furnace stays `< 900°C` (`glass_melt_ready == false`).
static func run_glasshouse_furnace_matter_probe(
	charcoal_units: int,
	potash_units: int,
	quartz_sand_units: int,
	bellows_stoked: bool
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("glasshouse_charcoal") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["glasshouse_charcoal"] = {
			"name": "glasshouse_charcoal",
			"phase": "solid",
			"density": 0.9,
			"heat_capacity": 1.1,
			"conductivity": 2.2,
			"ignite": 310.0,
			"fuel": 15.0,
			"burn_temp": 1240.0,
			"emit_temp": 1210.0,
			"burn_into": "ash",
			"flame": "fire",
			"smoke": "smoke",
			"glow_temp": 600.0,
		}
		reg.order.append("glasshouse_charcoal")
		reg.meta["glasshouse_charcoal"] = {
			"source": "forestry_glass_probe", "school": "", "doc": "Stoked beechwood glasshouse charcoal",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 22.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_glass := int(mids.get("glass", 8))
	var id_sand := int(mids.get("sand", 14))
	var id_lava := int(mids.get("lava", 12))
	var id_fire := int(mids.get("fire", 15))
	var id_char := int(mids.get("char", 17))
	var id_fuel := int(mids.get("glasshouse_charcoal", id_char))

	# Thick vaulted brick-and-stone glasshouse melting dome (walls 2..11)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(11, 1, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(11, 10, 3), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 10), Vector3i(11, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(3, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(10, 2, 2), Vector3i(11, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 10, 2), Vector3i(11, 11, 11), id_stone, true)

	# Clay crucible pot holding potash-fluxed river quartz sand & molten glass charge (6..7, 4..5, 6..7)
	msim.call(&"paint_box", Vector3i(6, 4, 6), Vector3i(7, 4, 7), id_sand, true)
	msim.call(&"paint_box", Vector3i(6, 5, 6), Vector3i(7, 5, 7), id_glass, true)

	var can_reach_melt := bellows_stoked and charcoal_units >= 4 and potash_units >= 2 and quartz_sand_units >= 2
	var target_c := 24.0
	if can_reach_melt:
		target_c = clampf(1165.0 + float(mini(charcoal_units, 10)) * 12.0 + float(mini(potash_units, 6)) * 8.0, 1140.0, 1285.0)
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 3, 8), id_fuel, true)
		msim.call(&"paint_box", Vector3i(6, 2, 6), Vector3i(7, 2, 7), id_lava, false)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 2, z), target_c)
				msim.call(&"set_temperature", Vector3i(x, 3, z), target_c)
				msim.call(&"set_cell", Vector3i(x, 6, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 6, z), target_c - 35.0)
		for x in range(6, 8):
			for z in range(6, 8):
				msim.call(&"set_temperature", Vector3i(x, 4, z), target_c - 20.0)
				msim.call(&"set_temperature", Vector3i(x, 5, z), target_c - 30.0)
	elif charcoal_units > 0:
		# Weakly stoked hearth (< 750°C — glass batch stays unmelted sinter!)
		target_c = 690.0
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 2, 8), id_char, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 2, z), target_c)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 560.0)

	var curve_dc: Array[int] = []
	var peak_c := 22.0
	var pot_c := 22.0
	for _s in range(12):
		msim.call(&"step", 0.05)
		var step_peak := 22.0
		var pot_sum := 0.0
		var pot_n := 0
		for x in range(5, 9):
			for y in range(2, 7):
				for z in range(5, 9):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc) and tc > step_peak:
						step_peak = tc
					if x >= 6 and x <= 7 and z >= 6 and z <= 7 and (y == 4 or y == 5):
						if is_finite(tc):
							pot_sum += tc
							pot_n += 1
		if step_peak > peak_c:
			peak_c = step_peak
		if pot_n > 0:
			pot_c = maxf(pot_c, pot_sum / float(pot_n))
		curve_dc.append(int(round(step_peak * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var pot_dc := int(round(pot_c * 10.0))
	# Annealing lear chamber holds ~520°C controlled cooling slope once pot reaches >= 1100°C
	var lear_dc := 5200 if (peak_dc >= GLASSHOUSE_MELT_MIN_DC) else mini(pot_dc / 2, 3400)
	return {
		"ok": true,
		"charcoal_units": charcoal_units,
		"potash_units": potash_units,
		"quartz_sand_units": quartz_sand_units,
		"bellows_stoked": bellows_stoked,
		"peak_temp_dc": peak_dc,
		"pot_temp_dc": pot_dc,
		"annealing_lear_dc": lear_dc,
		"glass_melt_ready": peak_dc >= GLASSHOUSE_MELT_MIN_DC and pot_dc >= GLASSHOUSE_MELT_MIN_DC,
		"thermal_curve_dc": curve_dc,
	}


# ===================================================================== 5. Charcoal Clamp Pyrolysis Operation

@warning_ignore("integer_division")
func burn_charcoal_clamp(
	player_slot: int,
	compartment_id: int,
	cordwood_tons: int,
	turf_sealed: bool,
	windbreak_built: bool,
	p_weather: WeatherClimateSim = null,
	p_fauna: FaunaEcologySim = null,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not compartments.has(compartment_id):
		return {"ok": false, "error": "unknown_compartment"}
	if cordwood_tons <= 0:
		return {"ok": false, "error": "invalid_cordwood_tons"}

	var comp: Dictionary = compartments[compartment_id]
	var st: Dictionary = slots[player_slot]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_fauna := p_fauna if p_fauna != null else fauna_sim
	var c_sid := int(comp["chronicle_settlement_id"])

	# Verify cordwood fuel availability (allow drawing from pine_cordwood_tons, falling back to oak_timber_tons)
	var avail_cord := int(st["pine_cordwood_tons"]) + int(st["oak_timber_tons"])
	if avail_cord < cordwood_tons:
		return {"ok": false, "error": "insufficient_cordwood", "available": avail_cord, "requested": cordwood_tons}

	var take_pine := mini(cordwood_tons, int(st["pine_cordwood_tons"]))
	var take_oak := cordwood_tons - take_pine
	st["pine_cordwood_tons"] = int(st["pine_cordwood_tons"]) - take_pine
	st["oak_timber_tons"] = int(st["oak_timber_tons"]) - take_oak

	# Inspect live WeatherClimateSim for Dry Summer Gale conditions!
	var w_state := "clear"
	var season := "Spring"
	var wind_dkts := 80
	var precip_bps := 0
	var hum_bps := 5500
	if eff_weather != null:
		var wsnap := eff_weather.get_snapshot()
		w_state = String(wsnap.get("weather_state", "clear"))
		season = String(wsnap.get("season", "Spring"))
		wind_dkts = int(wsnap.get("wind_speed_dkts", 80))
		precip_bps = int(wsnap.get("precipitation_bps", 0))
		hum_bps = int(wsnap.get("humidity_bps", 5500))

	var dry_gale := (
		(w_state == "heatwave" and wind_dkts >= 120) or
		(precip_bps < 800 and wind_dkts >= 180) or
		(season == "Summer" and precip_bps < 500 and hum_bps <= 3800 and wind_dkts >= 140)
	)

	var probe := {}
	if run_live_matter:
		probe = run_charcoal_pyrolysis_matter_probe(turf_sealed, windbreak_built, dry_gale)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var runaway := (not turf_sealed) and dry_gale and (not windbreak_built)
		probe = {
			"ok": true,
			"peak_temp_dc": 9600 if runaway else 4350,
			"mean_core_dc": 9100 if runaway else 4250,
			"adjacent_coppice_dc": 7400 if runaway else 280,
			"fire_cells": 24 if runaway else 0,
			"controlled_pyrolysis": not runaway,
			"wildfire_breakout": runaway,
			"thermal_curve_dc": [9600] if runaway else [4350],
		}

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var clamp_id := _alloc_clamp_id(player_slot, compartment_id)

	if bool(probe.get("wildfire_breakout", false)):
		# Runaway Wildfire Breakout >= 850°C! Burns adjacent woodland canopy & alarms NoticeFeed!
		comp["canopy_bp"] = maxi(600, int(comp["canopy_bp"]) - 2800)
		comp["soil_stability_bp"] = maxi(1400, int(comp["soil_stability_bp"]) - 1800)
		comp["erosion_flood_risk_bp"] = mini(9600, int(comp["erosion_flood_risk_bp"]) + 2400)
		comp["wildfire_scars"] = int(comp["wildfire_scars"]) + 1
		st["wildfire_incidents"] = int(st["wildfire_incidents"]) + 1

		var displaced := 0
		if int(comp["canopy_bp"]) < CLEARCUT_COLLAPSE_CEILING_BP:
			comp["fauna_habitat_intact"] = false
			displaced = _displace_compartment_fauna(comp, eff_fauna, "wildfire_burn")
			comp["fauna_displaced_count"] = int(comp["fauna_displaced_count"]) + displaced

		var peak_dc := int(probe["peak_temp_dc"])
		var f_msg := "CHARCOAL WILDFIRE BREAKOUT (%d.%d°C) in %s! Unsealed clamp ruptured in dry %s gale (%d.%d kts) — adjacent coppice scorched!" % [
			peak_dc / 10, absi(peak_dc % 10), String(comp["woodland_name"]),
			season, wind_dkts / 10, absi(wind_dkts % 10)
		]
		_push_forestry_notice(player_slot, "event.FireStarted", c_sid, f_msg, 0.96, true)
		_push_forestry_notice(player_slot, "event.ThreatEscalated", c_sid, f_msg, 0.94, true)
		_record_hazard(player_slot, compartment_id, "charcoal_wildfire_breakout", peak_dc, f_msg)

		clamp_runs[clamp_id] = {
			"clamp_id": clamp_id,
			"compartment_id": compartment_id,
			"owner_slot": player_slot,
			"cordwood_tons": cordwood_tons,
			"turf_sealed": turf_sealed,
			"windbreak_built": windbreak_built,
			"dry_gale": dry_gale,
			"peak_temp_dc": peak_dc,
			"charcoal_produced": 0,
			"potash_produced": 0,
			"wildfire_breakout": true,
			"tick": current_tick,
		}
		_log_command(player_slot, &"forestry_burn_charcoal_clamp", compartment_id,
			"WILDFIRE BREAKOUT (%d.%d°C): 0 charcoal, canopy->%d bp" % [peak_dc / 10, absi(peak_dc % 10), int(comp["canopy_bp"])])
		return {
			"ok": false,
			"error": "charcoal_wildfire_breakout",
			"hazard": "charcoal_wildfire_breakout",
			"clamp_id": clamp_id,
			"wildfire_breakout": true,
			"charcoal_produced": 0,
			"canopy_bp": int(comp["canopy_bp"]),
			"fauna_displaced": displaced,
			"matter_probe": probe,
			"compartment": comp.duplicate(true),
		}

	# Controlled Slow Pyrolysis (380..480°C): pure high-grade smelter charcoal + white wood-ash potash!
	var charcoal_yield := cordwood_tons * 3 + (2 if turf_sealed else 0)
	var potash_yield := maxi(2, cordwood_tons)
	st["charcoal_stock"] = int(st["charcoal_stock"]) + charcoal_yield
	st["potash_stock"] = int(st["potash_stock"]) + potash_yield

	var rec := {
		"clamp_id": clamp_id,
		"compartment_id": compartment_id,
		"owner_slot": player_slot,
		"cordwood_tons": cordwood_tons,
		"turf_sealed": turf_sealed,
		"windbreak_built": windbreak_built,
		"dry_gale": dry_gale,
		"peak_temp_dc": int(probe["peak_temp_dc"]),
		"charcoal_produced": charcoal_yield,
		"potash_produced": potash_yield,
		"wildfire_breakout": false,
		"tick": current_tick,
	}
	clamp_runs[clamp_id] = rec
	_log_command(player_slot, &"forestry_burn_charcoal_clamp", compartment_id,
		"Controlled Pyrolysis (%d.%d°C): +%d smelter charcoal, +%d potash" % [
			int(probe["peak_temp_dc"]) / 10, absi(int(probe["peak_temp_dc"]) % 10), charcoal_yield, potash_yield
		])
	return {
		"ok": true,
		"clamp_id": clamp_id,
		"wildfire_breakout": false,
		"controlled_pyrolysis": bool(probe.get("controlled_pyrolysis", true)),
		"charcoal_produced": charcoal_yield,
		"potash_produced": potash_yield,
		"peak_temp_dc": int(probe["peak_temp_dc"]),
		"matter_probe": probe,
		"clamp": rec.duplicate(true),
	}


# ===================================================================== 6. Forest Glasshouse (`>= 1100°C`) & Promoted `$i64` Stained-Glass Rose Panels

@warning_ignore("integer_division")
func blow_stained_glass(
	player_slot: int,
	compartment_id: int,
	glass_color: String,
	charcoal_units: int,
	potash_units: int,
	quartz_sand_units: int,
	p_ledger: ItemLedger = null,
	bellows_stoked: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not compartments.has(compartment_id):
		return {"ok": false, "error": "unknown_compartment"}

	var col_id := glass_color.strip_edges().to_lower()
	if not GLASS_COLOR_SPECS.has(col_id):
		return {"ok": false, "error": "unknown_glass_color:%s" % col_id}

	var gdef: Dictionary = GLASS_COLOR_SPECS[col_id]
	var comp: Dictionary = compartments[compartment_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	# Live C++ MatterSim Potash Melting Furnace Probe (>= 1100.0°C / >= 11000 dc required!)
	var probe := run_glasshouse_furnace_matter_probe(charcoal_units, potash_units, quartz_sand_units, bellows_stoked)
	if not bool(probe.get("ok", false)):
		return probe
	if not bool(probe.get("glass_melt_ready", false)) \
			or charcoal_units < int(gdef["min_charcoal"]) \
			or potash_units < int(gdef["min_potash"]) \
			or quartz_sand_units < int(gdef["min_sand"]):
		return {
			"ok": false,
			"error": "furnace_below_glass_melt_temp",
			"peak_temp_dc": int(probe["peak_temp_dc"]),
			"min_required_dc": GLASSHOUSE_MELT_MIN_DC,
			"matter_probe": probe,
		}

	# Consume charcoal, potash & quartz sand (purchasing any reagent shortfall + mineral colorant cleanly!)
	var reagent_cost_cp := COLORANT_UNIT_CP
	if int(st["charcoal_stock"]) < charcoal_units:
		reagent_cost_cp += (charcoal_units - int(st["charcoal_stock"])) * CHARCOAL_MARKET_UNIT_CP
	if int(st["potash_stock"]) < potash_units:
		reagent_cost_cp += (potash_units - int(st["potash_stock"])) * POTASH_MARKET_UNIT_CP
	if int(st["quartz_sand_stock"]) < quartz_sand_units:
		reagent_cost_cp += (quartz_sand_units - int(st["quartz_sand_stock"])) * QUARTZ_SAND_UNIT_CP

	if int(st["coin_cp"]) < reagent_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_glass_batch", "required_cp": reagent_cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - reagent_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + reagent_cost_cp
	vendor_sink_cp += reagent_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -reagent_cost_cp)

	st["charcoal_stock"] = maxi(0, int(st["charcoal_stock"]) - charcoal_units)
	st["potash_stock"] = maxi(0, int(st["potash_stock"]) - potash_units)
	st["quartz_sand_stock"] = maxi(0, int(st["quartz_sand_stock"]) - quartz_sand_units)

	# Fixed-Point Quality & Cathedral Commission Accounting (0 cp drift!)
	var quality := clampi(212 + int(gdef["quality_bonus"]) + mini(18, (int(probe["peak_temp_dc"]) - GLASSHOUSE_MELT_MIN_DC) / 80), 210, 250)
	var base_val := int(gdef["base_value_cp"])
	var market_mult := clampi(int(comp["timber_index_bp"]), 8500, 15000)
	var gross_cp := (base_val * market_mult) / BPS_MAX
	var royalty_bp := int(comp["royalty_bp"])
	var crown_fee_cp := (gross_cp * royalty_bp) / BPS_MAX
	var net_cp := gross_cp - crown_fee_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["crown_fees_paid_cp"] = int(st["crown_fees_paid_cp"]) + crown_fee_cp
	crown_treasury_cp += crown_fee_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var glass_id := _alloc_glass_id(player_slot, compartment_id)
	var disp_name := "%s (%s Glasshouse, %d.%d°C)" % [
		String(gdef["title"]), String(comp["settlement_name"]),
		int(probe["peak_temp_dc"]) / 10, absi(int(probe["peak_temp_dc"]) % 10)
	]
	var ledger_item_id := _mint_promoted_forestry_item(
		eff_ledger,
		player_slot,
		"crown_stained_glass_rose_panel",
		disp_name,
		{
			"glass_id_hex": RealmRng.to_hex64(glass_id),
			"glass_color": col_id,
			"mineral_oxide": String(gdef["mineral_oxide"]),
			"furnace_temp_dc": int(probe["peak_temp_dc"]),
			"annealing_lear_dc": int(probe["annealing_lear_dc"]),
			"quality": quality,
			"downstream": String(gdef["downstream"]),
			"tags": ["forestry", "glasshouse", "stained_glass", "cathedral", "abbey", col_id],
			"uses": ["cathedral_rose_window", "abbey_glazing"],
			"doc": "Spun potash-silica Crown Stained-Glass Rose Panel blown at %d.%d°C in %s." % [
				int(probe["peak_temp_dc"]) / 10, absi(int(probe["peak_temp_dc"]) % 10), String(comp["woodland_name"])
			],
			"value": float(gross_cp),
		},
		"crown_stained_glass_rose_panel",
		String(comp["settlement_name"]),
		4.2,
		6.0
	)
	var item_promoted := ledger_item_id > 0

	var grec := {
		"glass_id": glass_id,
		"ledger_item_id": ledger_item_id,
		"owner_slot": player_slot,
		"compartment_id": compartment_id,
		"glass_color": col_id,
		"display_name": disp_name,
		"furnace_temp_dc": int(probe["peak_temp_dc"]),
		"annealing_lear_dc": int(probe["annealing_lear_dc"]),
		"quality": quality,
		"promoted": item_promoted,
		"gross_value_cp": gross_cp,
		"crown_fee_cp": crown_fee_cp,
		"net_owner_cp": net_cp,
		"downstream": String(gdef["downstream"]),
		"blown_tick": current_tick,
		"blown_year": current_year,
	}
	glass_ledger[glass_id] = grec
	(st["glass_panel_ids"] as Array).append(glass_id)

	_push_forestry_notice(
		player_slot,
		"event.Crafted",
		int(comp["chronicle_settlement_id"]),
		"Blew %s (q=%d) for %s — value %d cp, Crown glass excise %d cp." % [
			disp_name, quality, String(gdef["downstream"]), gross_cp, crown_fee_cp
		],
		0.78,
		false
	)
	_log_command(player_slot, &"forestry_blow_stained_glass", compartment_id,
		"Blew %s stained glass (q=%d, %d.%d°C, gross=%d cp)" % [
			col_id, quality, int(probe["peak_temp_dc"]) / 10, absi(int(probe["peak_temp_dc"]) % 10), gross_cp
		])
	return {
		"ok": true,
		"glass_id": glass_id,
		"ledger_item_id": ledger_item_id,
		"glass_color": col_id,
		"quality": quality,
		"promoted": item_promoted,
		"gross_value_cp": gross_cp,
		"crown_fee_cp": crown_fee_cp,
		"net_owner_cp": net_cp,
		"matter_probe": probe,
		"glass_panel": grec.duplicate(true),
	}


# ===================================================================== 7. River Timber Rafting & Promoted `$i64` Seasoned Shipwright Oak Knees

## Evaluates live `WeatherClimateSim` river stage (Spring freshet vs normal vs Summer drought).
static func evaluate_river_stage(p_weather: WeatherClimateSim) -> Dictionary:
	var season := "Spring"
	var w_state := "clear"
	var precip_bps := 0
	var hum_bps := 6000
	if p_weather != null:
		var snap := p_weather.get_snapshot()
		season = String(snap.get("season", "Spring"))
		w_state = String(snap.get("weather_state", "clear"))
		precip_bps = int(snap.get("precipitation_bps", 0))
		hum_bps = int(snap.get("humidity_bps", 6000))

	if w_state == "heatwave" or (season == "Summer" and precip_bps == 0 and hum_bps <= 3800):
		return {
			"stage": "drought_low_water",
			"river_depth_mm": DROUGHT_DEPTH_MM,
			"current_dkts": 14,
			"freight_cp_per_ton": WAGON_FREIGHT_CP_PER_TON,
			"travel_hours": 96,
			"raftable": false,
			"season": season,
			"weather_state": w_state,
		}
	if season == "Spring" or w_state == "rain" or w_state == "storm" or precip_bps >= 4000:
		return {
			"stage": "spring_freshet",
			"river_depth_mm": FRESHET_DEPTH_MM,
			"current_dkts": 68,
			"freight_cp_per_ton": RAFT_FRESHET_CP_PER_TON,
			"travel_hours": 18,
			"raftable": true,
			"season": season,
			"weather_state": w_state,
		}
	return {
		"stage": "steady_flow",
		"river_depth_mm": NORMAL_DEPTH_MM,
		"current_dkts": 38,
		"freight_cp_per_ton": RAFT_NORMAL_CP_PER_TON,
		"travel_hours": 34,
		"raftable": true,
		"season": season,
		"weather_state": w_state,
	}


@warning_ignore("integer_division")
func float_timber_raft(
	player_slot: int,
	compartment_id: int,
	timber_tons: int,
	season_oak_knees: bool = true,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not compartments.has(compartment_id):
		return {"ok": false, "error": "unknown_compartment"}
	if timber_tons <= 0:
		return {"ok": false, "error": "invalid_timber_tons"}

	var comp: Dictionary = compartments[compartment_id]
	var st: Dictionary = slots[player_slot]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	# 1. Check Live WeatherClimateSim River Depth — Drought Low-Water stalls heavy rafts (`river_too_shallow`)!
	var river := evaluate_river_stage(eff_weather)
	if not bool(river["raftable"]) or int(river["river_depth_mm"]) < RAFT_MIN_RIVER_DEPTH_MM:
		return {
			"ok": false,
			"error": "river_too_shallow",
			"stage": String(river["stage"]),
			"river_depth_mm": int(river["river_depth_mm"]),
			"min_depth_mm": RAFT_MIN_RIVER_DEPTH_MM,
			"river": river,
		}

	var avail_oak := int(st["oak_timber_tons"])
	var avail_total := avail_oak + int(st["pine_cordwood_tons"])
	if avail_total < timber_tons:
		return {"ok": false, "error": "insufficient_timber_for_raft", "available": avail_total, "requested": timber_tons}

	var freight_cp := timber_tons * int(river["freight_cp_per_ton"])
	var wagon_compare_cp := timber_tons * WAGON_FREIGHT_CP_PER_TON
	var savings_vs_wagon_cp := maxi(0, wagon_compare_cp - freight_cp)
	if int(st["coin_cp"]) < freight_cp:
		return {"ok": false, "error": "insufficient_coin_for_raft_tariff", "required_cp": freight_cp}

	# Consume rafted oak first (feeding shipwright dockyards!), then pine
	var raft_oak := mini(timber_tons, avail_oak)
	var raft_pine := timber_tons - raft_oak
	st["oak_timber_tons"] = avail_oak - raft_oak
	st["pine_cordwood_tons"] = int(st["pine_cordwood_tons"]) - raft_pine

	st["coin_cp"] = int(st["coin_cp"]) - freight_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + freight_cp
	vendor_sink_cp += freight_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -freight_cp)

	# Dockyard Timber & Seasoned Shipwright Oak Knees Sale Revenue (exact zero-drift conservation!)
	var price_per_ton := 34 if (season_oak_knees and raft_oak > 0) else 22
	var gross_cp := ((timber_tons * price_per_ton) * clampi(int(comp["timber_index_bp"]), 8500, 15000)) / BPS_MAX
	var royalty_bp := int(comp["royalty_bp"])
	var crown_fee_cp := (gross_cp * royalty_bp) / BPS_MAX
	var net_cp := gross_cp - crown_fee_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["crown_fees_paid_cp"] = int(st["crown_fees_paid_cp"]) + crown_fee_cp
	crown_treasury_cp += crown_fee_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

	current_tick += int(river["travel_hours"]) * 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var raft_id := _alloc_raft_id(player_slot, compartment_id)
	var knee_id := 0
	var knee_ledger_item_id := 0
	var knee_count := 0
	var knee_promoted := false

	if season_oak_knees and raft_oak > 0:
		knee_count = maxi(1, raft_oak / 2)
		st["seasoned_oak_knees"] = int(st["seasoned_oak_knees"]) + knee_count
		knee_id = _alloc_knee_id(player_slot, compartment_id)
		var k_name := "Seasoned Shipwright Oak Knees (%d Timber Lot — %s)" % [knee_count, String(comp["settlement_name"])]
		knee_ledger_item_id = _mint_promoted_forestry_item(
			eff_ledger,
			player_slot,
			"seasoned_shipwright_oak_knees",
			k_name,
			{
				"knee_id_hex": RealmRng.to_hex64(knee_id),
				"raft_id_hex": RealmRng.to_hex64(raft_id),
				"timber_grade": "seasoned_oak",
				"knee_count": knee_count,
				"oak_tons": raft_oak,
				"dockyard_target": String(comp["dockyard_target"]),
				"integrity_bonus_bp": 1500,
				"quality": 224,
				"tags": ["forestry", "shipyard", "seasoned_oak", "shipwright_oak_knees"],
				"uses": ["shipyard_lay_keel", "royal_carrack_ribs"],
				"doc": "Three-year air-seasoned curved heart-oak shipwright knees rafted down %s to %s (+1500 bp hull integrity)." % [
					String(comp["river_corridor_name"]), String(comp["dockyard_target"])
				],
				"value": float(gross_cp),
			},
			"seasoned_shipwright_oak_knees",
			String(comp["dockyard_target"]),
			18.5,
			24.0
		)
		knee_promoted = knee_ledger_item_id > 0
		oak_knee_ledger[knee_id] = {
			"knee_id": knee_id,
			"ledger_item_id": knee_ledger_item_id,
			"raft_id": raft_id,
			"owner_slot": player_slot,
			"compartment_id": compartment_id,
			"display_name": k_name,
			"timber_grade": "seasoned_oak",
			"knee_count": knee_count,
			"oak_tons": raft_oak,
			"dockyard_target": String(comp["dockyard_target"]),
			"promoted": knee_promoted,
			"gross_value_cp": gross_cp,
			"delivered_tick": current_tick,
		}
		(st["oak_knee_ids"] as Array).append(knee_id)

	var rrec := {
		"raft_id": raft_id,
		"knee_id": knee_id,
		"knee_ledger_item_id": knee_ledger_item_id,
		"owner_slot": player_slot,
		"compartment_id": compartment_id,
		"river_corridor_name": String(comp["river_corridor_name"]),
		"dockyard_target": String(comp["dockyard_target"]),
		"river_stage": String(river["stage"]),
		"river_depth_mm": int(river["river_depth_mm"]),
		"travel_hours": int(river["travel_hours"]),
		"timber_tons": timber_tons,
		"oak_tons": raft_oak,
		"pine_tons": raft_pine,
		"knee_count": knee_count,
		"freight_cp": freight_cp,
		"wagon_compare_cp": wagon_compare_cp,
		"savings_vs_wagon_cp": savings_vs_wagon_cp,
		"gross_value_cp": gross_cp,
		"crown_fee_cp": crown_fee_cp,
		"net_owner_cp": net_cp,
		"delivered_tick": current_tick,
	}
	raft_shipments[raft_id] = rrec
	(st["raft_shipment_ids"] as Array).append(raft_id)

	_push_forestry_notice(
		player_slot,
		"event.Crafted",
		int(comp["chronicle_settlement_id"]),
		"Timber raft (%dt) floated down %s on %s (%dh, saved %d cp vs wagons) -> %s!" % [
			timber_tons, String(comp["river_corridor_name"]), String(river["stage"]),
			int(river["travel_hours"]), savings_vs_wagon_cp, String(comp["dockyard_target"])
		],
		0.76,
		false
	)
	_log_command(player_slot, &"forestry_float_timber_raft", compartment_id,
		"Floated %dt raft (%s, %dh, saved=%d cp, knees=%d)" % [
			timber_tons, String(river["stage"]), int(river["travel_hours"]), savings_vs_wagon_cp, knee_count
		])
	return {
		"ok": true,
		"raft_id": raft_id,
		"knee_id": knee_id,
		"knee_ledger_item_id": knee_ledger_item_id,
		"knee_count": knee_count,
		"knee_promoted": knee_promoted,
		"river_stage": String(river["stage"]),
		"river_depth_mm": int(river["river_depth_mm"]),
		"travel_hours": int(river["travel_hours"]),
		"freight_cp": freight_cp,
		"wagon_compare_cp": wagon_compare_cp,
		"savings_vs_wagon_cp": savings_vs_wagon_cp,
		"gross_value_cp": gross_cp,
		"crown_fee_cp": crown_fee_cp,
		"net_owner_cp": net_cp,
		"raft": rrec.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_forestry_item(
	ledger: ItemLedger,
	slot_id: int,
	item_kind: String,
	disp_name: String,
	row: Dictionary,
	promotion_reason: String,
	origin_place: String,
	weight_kg: float,
	volume_l: float
) -> int:
	if ledger == null or not ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = ledger.slot_state(slot_id)
	var item_id := ledger._alloc_item_id(slot_id)
	var full_row := row.duplicate(true)
	full_row["display_name"] = disp_name
	var tick_now := maxi(current_tick, ledger.current_tick)
	var item := ItemModel.create_loot_unique(item_id, item_kind, full_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["name"]),
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": weight_kg,
		"volume_l": volume_l,
		"year": current_year,
		"tick": tick_now,
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": origin_place,
	})
	item.promote(promotion_reason, tick_now, current_year, int(sl["person_id"]), String(sl["name"]), origin_place)
	(ldst["items"] as Dictionary)[item_id] = item
	ledger._track_promotion(ldst, item_id)
	ledger._recompute_encumbrance(ldst)
	return item_id


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_forestry_notice(
	player_slot: int,
	kind: String,
	settlement_id: int,
	text: String,
	importance: float,
	immediate_toast: bool
) -> Dictionary:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "none"}
	var eid := next_event_seq
	next_event_seq += 1
	var ctx := {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000 + eid * 4000,
		"importance": importance,
		"player_caused": false,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(player_slot, kind, ctx)
	return notice_feed.push_event(player_slot, kind, ctx)


func _record_hazard(player_slot: int, compartment_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"compartment_id": compartment_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, compartment_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"compartment_id": compartment_id,
		"summary": summary,
	})


# ===================================================================== 8. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


static func _export_hex_table(tbl: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: int in _sorted_int_keys(tbl):
		out[RealmRng.to_hex64(k)] = (tbl[k] as Dictionary).duplicate(true)
	return out


static func _import_hex_table(raw_v: Variant, id_field: String, label: String) -> Dictionary:
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "corrupt_%s_table" % label}
	var out: Dictionary = {}
	for hk: String in _sorted_str_keys(raw_v as Dictionary):
		var ev: Variant = (raw_v as Dictionary)[hk]
		if not (ev is Dictionary):
			return {"ok": false, "error": "corrupt_%s_entry:%s" % [label, hk]}
		var ed: Dictionary = (ev as Dictionary).duplicate(true)
		var eid := int(ed.get(id_field, 0))
		if RealmRng.to_hex64(eid) != hk:
			return {"ok": false, "error": "%s_key_mismatch:%s" % [label, hk]}
		out[eid] = ed
	return {"ok": true, "table": out}


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var sl_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_comp_seq": next_comp_seq,
		"next_charter_seq": next_charter_seq,
		"next_clamp_seq": next_clamp_seq,
		"next_glass_seq": next_glass_seq,
		"next_raft_seq": next_raft_seq,
		"next_knee_seq": next_knee_seq,
		"next_event_seq": next_event_seq,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"compartment_order": compartment_order.duplicate(),
		"compartments": _export_hex_table(compartments),
		"charters": _export_hex_table(charters),
		"clamp_runs": _export_hex_table(clamp_runs),
		"glass_ledger": _export_hex_table(glass_ledger),
		"raft_shipments": _export_hex_table(raft_shipments),
		"oak_knee_ledger": _export_hex_table(oak_knee_ledger),
		"slots": sl_out,
		"eyre_docket": eyre_docket.duplicate(true),
		"hazard_log": hazard_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


## Strictly validates & restores lossless `$i64` state from an exported dictionary.
func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var r_comp := _import_hex_table(snap.get("compartments", {}), "compartment_id", "compartments")
	if not bool(r_comp["ok"]):
		return r_comp
	var r_ch := _import_hex_table(snap.get("charters", {}), "charter_id", "charters")
	if not bool(r_ch["ok"]):
		return r_ch
	var r_cl := _import_hex_table(snap.get("clamp_runs", {}), "clamp_id", "clamp_runs")
	if not bool(r_cl["ok"]):
		return r_cl
	var r_gl := _import_hex_table(snap.get("glass_ledger", {}), "glass_id", "glass_ledger")
	if not bool(r_gl["ok"]):
		return r_gl
	var r_rf := _import_hex_table(snap.get("raft_shipments", {}), "raft_id", "raft_shipments")
	if not bool(r_rf["ok"]):
		return r_rf
	var r_kn := _import_hex_table(snap.get("oak_knee_ledger", {}), "knee_id", "oak_knee_ledger")
	if not bool(r_kn["ok"]):
		return r_kn

	var new_slots: Dictionary = {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sl := sk.to_int()
		var sd_v: Variant = (sl_in as Dictionary)[sk]
		if not (sd_v is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sl] = (sd_v as Dictionary).duplicate(true)

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_year = int(snap.get("current_year", 1))
	current_day = int(snap.get("current_day", 1))
	next_comp_seq = int(snap.get("next_comp_seq", 1))
	next_charter_seq = int(snap.get("next_charter_seq", 1))
	next_clamp_seq = int(snap.get("next_clamp_seq", 1))
	next_glass_seq = int(snap.get("next_glass_seq", 1))
	next_raft_seq = int(snap.get("next_raft_seq", 1))
	next_knee_seq = int(snap.get("next_knee_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	compartment_order.clear()
	for cv in (snap.get("compartment_order", []) as Array):
		compartment_order.append(int(cv))

	compartments = r_comp["table"]
	charters = r_ch["table"]
	clamp_runs = r_cl["table"]
	glass_ledger = r_gl["table"]
	raft_shipments = r_rf["table"]
	oak_knee_ledger = r_kn["table"]
	slots = new_slots

	eyre_docket.clear()
	for ev in (snap.get("eyre_docket", []) as Array):
		if ev is Dictionary:
			eyre_docket.append((ev as Dictionary).duplicate(true))

	hazard_log.clear()
	for hv in (snap.get("hazard_log", []) as Array):
		if hv is Dictionary:
			hazard_log.append((hv as Dictionary).duplicate(true))

	command_history.clear()
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs ForestryGlassworksSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot forestry purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "forestry_glassworks_save") -> Dictionary:
	var slot_list: Array[int] = _sorted_int_keys(slots)
	if ledger != null:
		for lsl: int in ledger.active_slots():
			if not (lsl in slot_list):
				slot_list.append(lsl)
	slot_list.sort()
	var slot_count := maxi(1, (slot_list[slot_list.size() - 1] + 1) if not slot_list.is_empty() else 1)

	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string("forestry_glassworks_v1"),
		"game_build": "realmgdx-forestry-glassworks-1",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": slot_count,
		"label": label,
	}

	var chunks: Array = []
	chunks.append(SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0])))
	chunks.append(SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list)))

	if ledger != null:
		var l_secs := ledger.to_ldgr_sections()
		if not l_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", l_secs))

	var econ_sections: Array = []
	for sl: int in _sorted_int_keys(slots):
		econ_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-forestry-glassworks-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into ForestryGlassworksSim (+ optional ItemLedger).
static func unpack_format3_envelope(data: PackedByteArray, target_ledger: ItemLedger = null) -> Dictionary:
	var env_res := SaveGame.read_envelope(data)
	if not bool(env_res["ok"]):
		return {
			"ok": false,
			"code": String(env_res.get("code", "envelope_error")),
			"error": String(env_res.get("error", "envelope_read_failed")),
			"sim": null,
		}
	var env: Dictionary = env_res["envelope"]
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not chunks_by_tag.has("ECON"):
		return {"ok": false, "code": "missing_econ", "error": "ECON chunk missing", "sim": null}

	var econ_chunk: Dictionary = chunks_by_tag["ECON"]
	var dsecs: Dictionary = econ_chunk.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_key):
		return {"ok": false, "code": "missing_shared", "error": "ECON missing shared section 255", "sim": null}

	var sim := ForestryGlassworksSim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp["ok"]):
		return {"ok": false, "code": "import_failed", "error": String(imp["error"]), "sim": null}

	for sl: int in _sorted_int_keys(sim.slots):
		var sk := str(sl)
		if dsecs.has(sk):
			var ssec: Dictionary = dsecs[sk]
			if ssec.has("slot_state") and ssec["slot_state"] is Dictionary:
				sim.slots[sl] = (ssec["slot_state"] as Dictionary).duplicate(true)

	var ledger_restored := false
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res := target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res["ok"]):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res["error"]), "sim": null}
		ledger_restored = true

	return {
		"ok": true,
		"code": "",
		"error": "",
		"sim": sim,
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
