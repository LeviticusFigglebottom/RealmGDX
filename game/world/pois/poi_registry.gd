class_name PoiRegistry
extends RefCounted
## Canonical Biome POI Registry, Contract Resolver, Live Subsystem Hooks & Format-3 Persistence
## for REALM: Living World (`game/world/pois/`).
##
## Features:
##   - Loads & validates POI contracts from `data/biomes/_pois.json` (+ biome links in `data/biomes/*.json`).
##   - Deterministically dispatches all 5 backlog POIs via `BacklogPoisBuilder` with seed, biome,
##     hour-of-day, `content.gore` (`off`/`low`/`full`), `migrating_dunes` phase, and facing.
##   - Registers slot-scoped POI `CommandOps` (`poi_mirage_offer_water`, `poi_caravan_salvage`, `poi_clamp_vent`).
##   - Live C++ `MatterSim` smoulder -> flare combustion hook for `charcoal_burners_clearing`.
##   - Live C++ `Chronicle` caravan-loss cargo table + `migrating_dunes` salvage for `sand_swallowed_caravan`.
##   - Dawn/dusk solidity gate + `water_bowl` lost-heirloom minting directly into canonical `ItemLedger`
##     with strict per-slot one-claim-per-shrine-cycle anti-dupe guard for `mirage_shrine`.
##   - Lossless `$i64` state serialization (`export_state_dict` / `import_state_dict`) and
##     `SaveGame` Format-3 `.rlmsav` envelope round-trip (`pack_format3_envelope` / `unpack_format3_envelope`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-poi-registry/1"
const SCHEMA_VERSION := 1
const MAX_STABLE_CONDUCTIVITY := 12.0

const POI_COMMANDS := [
	[&"poi_mirage_offer_water", CommandOps.Route.SIM, ["poi_id"]],
	[&"poi_caravan_salvage",    CommandOps.Route.SIM, ["poi_id", "chest_id"]],
	[&"poi_clamp_vent",         CommandOps.Route.BUBBLE, ["poi_id", "action"]],
]

## Deterministic desert/realm heirloom catalog surfaced by `mirage_shrine` `water_bowl`.
const MIRAGE_HEIRLOOMS := [
	{
		"loot_id": "heirloom_bronze_astrolabe",
		"display_name": "Sun-Chased Bronze Astrolabe",
		"doc": "A weathered brass sky-wheel lost by a desert wayfarer and returned by the mirage basin.",
		"tags": ["heirloom", "desert", "mirage_return"],
		"uses": ["navigation", "trade"],
		"value": 6.5,
		"weight_kg": 0.45,
		"volume_l": 0.40,
	},
	{
		"loot_id": "heirloom_signet_of_sands",
		"display_name": "Gilded Signet of the Dune Road",
		"doc": "A house seal ring scrubbed bright by desert wind, surfacing beside the oasis bowl.",
		"tags": ["heirloom", "signet", "mirage_return"],
		"uses": ["diplomacy", "trade"],
		"value": 8.0,
		"weight_kg": 0.12,
		"volume_l": 0.10,
	},
	{
		"loot_id": "heirloom_amber_rosary",
		"display_name": "Amber Caravan Prayer Beads",
		"doc": "Warm honey-amber beads once dropped in a sandstorm, returned intact at twilight.",
		"tags": ["heirloom", "sacred", "mirage_return"],
		"uses": ["devotion", "trade"],
		"value": 5.5,
		"weight_kg": 0.18,
		"volume_l": 0.15,
	},
	{
		"loot_id": "heirloom_oasis_compass",
		"display_name": "Turquoise-Inlaid Wayfinder",
		"doc": "A lacquered pocket needle whose casing matches the glazed tilework of the Mirage Shrine.",
		"tags": ["heirloom", "wayfinding", "mirage_return"],
		"uses": ["navigation", "trade"],
		"value": 7.0,
		"weight_kg": 0.25,
		"volume_l": 0.20,
	},
	{
		"loot_id": "heirloom_silver_canteen",
		"display_name": "Chased Silver Pilgrim Flask",
		"doc": "A dented silver water-flask etched with an old merchant house crest.",
		"tags": ["heirloom", "travel", "mirage_return"],
		"uses": ["travel", "trade"],
		"value": 6.0,
		"weight_kg": 0.35,
		"volume_l": 0.50,
	},
	{
		"loot_id": "heirloom_caravan_seal",
		"display_name": "Brass Guild Factor Seal",
		"doc": "A heavy merchant stamp lost along the southern dune track decades ago.",
		"tags": ["heirloom", "guild", "mirage_return"],
		"uses": ["commerce", "trade"],
		"value": 7.5,
		"weight_kg": 0.28,
		"volume_l": 0.20,
	},
]

## Canonical caravan goods fallback table (aligned with Chronicle's 8 basic goods + desert_dunes spice/glass).
const CARAVAN_GOODS_CATALOG := [
	{"token": "spice",     "name": "Desert Saffron & Pepper",  "base_cp": 48, "chest_id": "chest_spice_crate",     "max_bury_depth": 0.60},
	{"token": "luxury",    "name": "Gilded Silk Bolts",        "base_cp": 64, "chest_id": "chest_guild_strongbox", "max_bury_depth": 0.30},
	{"token": "cloth",     "name": "Dyed Caravan Linen",       "base_cp": 26, "chest_id": "chest_lead_wagon",      "max_bury_depth": 0.85},
	{"token": "iron",      "name": "Stamped Trade Ingots",     "base_cp": 34, "chest_id": "chest_lead_wagon",      "max_bury_depth": 0.85},
	{"token": "grain",     "name": "Sealed Barley Sacks",      "base_cp": 14, "chest_id": "chest_lead_wagon",      "max_bury_depth": 0.85},
	{"token": "glass",     "name": "Blown Oasis Glassware",    "base_cp": 42, "chest_id": "chest_spice_crate",     "max_bury_depth": 0.60},
	{"token": "meat_fish", "name": "Salted Sun-Cured Rations", "base_cp": 18, "chest_id": "chest_lead_wagon",      "max_bury_depth": 0.85},
	{"token": "stone",     "name": "Cut Alabaster Blocks",     "base_cp": 22, "chest_id": "chest_guild_strongbox", "max_bury_depth": 0.30},
]

var world_seed: int = 1
var current_tick: int = 0
var catalogue: Dictionary = {}              # StringName poi_id -> raw _pois.json Dictionary
var biome_pois: Dictionary = {}             # StringName biome_id -> Array[StringName]

## Runtime instance & multiplayer slot-scoped state (losslessly serialized via export_state_dict!).
var instances: Dictionary = {}              # String(poi_instance_id) -> Dictionary
var mirage_claims: Dictionary = {}          # String(poi_instance_id) -> {cycle_key -> {slot_str -> claim_record}}
var caravan_salvaged: Dictionary = {}       # String(poi_instance_id) -> {chest_id -> salvage_record}
var clamp_states: Dictionary = {}           # String(poi_instance_id) -> {mode, last_peak_temp_c, flare_count, douse_count}
var command_history: Array[Dictionary] = []


func _init(p_world_seed: int = 1, p_tick: int = 0, auto_load: bool = true) -> void:
	world_seed = p_world_seed
	current_tick = p_tick
	ensure_commands_registered()
	if auto_load:
		load_catalogue()


static func ensure_commands_registered() -> void:
	for row: Array in POI_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


## Loads `data/biomes/_pois.json` and biome POI lists via canonical `DataRoot`.
func load_catalogue() -> Dictionary:
	catalogue.clear()
	biome_pois.clear()
	var raw: Variant = DataRoot.load_json("biomes/_pois.json")
	if not (raw is Dictionary):
		return {"ok": false, "error": "missing_or_invalid_biomes_pois_json", "count": 0}
	var pois_arr: Variant = (raw as Dictionary).get("pois", [])
	if not (pois_arr is Array):
		return {"ok": false, "error": "pois_array_missing", "count": 0}
	for entry_v: Variant in (pois_arr as Array):
		if entry_v is Dictionary and (entry_v as Dictionary).has("id"):
			var entry: Dictionary = entry_v
			var pid := StringName(String(entry["id"]).strip_edges().to_lower())
			catalogue[pid] = entry.duplicate(true)

	for bid: StringName in [&"mixed_forest", &"desert_dunes"]:
		var bj: Variant = DataRoot.load_json("biomes/%s.json" % String(bid))
		var list: Array[StringName] = []
		if bj is Dictionary and (bj as Dictionary).get("pois") is Array:
			for p_v: Variant in ((bj as Dictionary)["pois"] as Array):
				if p_v is Dictionary and (p_v as Dictionary).has("poi"):
					list.append(StringName(String((p_v as Dictionary)["poi"]).strip_edges().to_lower()))
		biome_pois[bid] = list

	return {"ok": true, "count": catalogue.size(), "biomes_loaded": biome_pois.size()}


func has_poi(poi_id: StringName) -> bool:
	return catalogue.has(poi_id)


func get_poi_contract(poi_id: StringName) -> Dictionary:
	if not catalogue.has(poi_id):
		return {}
	return (catalogue[poi_id] as Dictionary).duplicate(true)


## Verifies all 5 backlog POIs match `data/biomes/_pois.json` & biome JSON contracts exactly.
func validate_backlog_contracts() -> Dictionary:
	if catalogue.is_empty():
		load_catalogue()
	var errors: Array[String] = []
	var matched: Array[String] = []
	for pid: StringName in BacklogPoisBuilder.ALL_POIS:
		if not catalogue.has(pid):
			errors.append("missing_in_pois_json:%s" % pid)
			continue
		var row: Dictionary = catalogue[pid]
		var expected_builder := "planned:" + String(pid)
		if String(row.get("builder", "")) != expected_builder:
			errors.append("builder_mismatch:%s got=%s exp=%s" % [pid, str(row.get("builder", "")), expected_builder])
		var expect_dark := pid in BacklogPoisBuilder.DARK_POIS
		if bool(row.get("dark", false)) != expect_dark:
			errors.append("dark_flag_mismatch:%s got=%s exp=%s" % [pid, str(row.get("dark", false)), str(expect_dark)])
		if expect_dark:
			var gv: Variant = row.get("gore_variants", {})
			if not (gv is Dictionary) or not (gv as Dictionary).has("off") or not (gv as Dictionary).has("low") or not (gv as Dictionary).has("full"):
				errors.append("missing_gore_variants:%s" % pid)
		var def_biome: StringName = BacklogPoisBuilder.DEFAULT_BIOME[pid]
		var b_list: Array = biome_pois.get(def_biome, [])
		if not (pid in b_list):
			errors.append("missing_in_biome_json:%s not in %s" % [pid, def_biome])
		if errors.is_empty() or not errors[-1].ends_with(String(pid)):
			matched.append(String(pid))
	return {
		"ok": errors.is_empty() and matched.size() == BacklogPoisBuilder.ALL_POIS.size(),
		"matched": matched,
		"errors": errors,
		"catalogue_total": catalogue.size(),
	}


## Deterministic POI plan dispatch integrating Chronicle timber/caravan hooks & time/dune/gore params.
func plan_poi(poi_id: StringName, ctx: Dictionary = {}) -> Dictionary:
	var pid := BacklogPoisBuilder.canonical_poi_id(poi_id)
	var contract := get_poi_contract(pid)
	var p_seed := int(ctx.get("seed", ctx.get("world_seed", world_seed)))
	var inst_id := int(ctx.get("poi_instance_id", _derive_instance_id(pid, p_seed)))
	var biome: StringName = StringName(ctx.get("biome", BacklogPoisBuilder.DEFAULT_BIOME[pid]))
	var day_idx := int(ctx.get("day_index", current_tick / 1440))
	var hour := float(ctx.get("hour_of_day", 18.5))
	var gore: Variant = ctx.get("gore_level", ctx.get("gore", &"low"))
	var facing: Variant = ctx.get("facing", Vector3i(0, 0, 1))
	var chron: Object = ctx.get("chronicle", null)

	var spec := {
		"poi_id": pid,
		"poi_instance_id": inst_id,
		"seed": p_seed,
		"biome": biome,
		"day_index": day_idx,
		"hour_of_day": hour,
		"gore_level": gore,
		"facing": facing,
	}
	if ctx.has("dune_bury_depth"):
		spec["dune_bury_depth"] = float(ctx["dune_bury_depth"])
	if ctx.has("clamp_mode"):
		spec["clamp_mode"] = ctx["clamp_mode"]
	elif clamp_states.has(str(inst_id)):
		spec["clamp_mode"] = StringName((clamp_states[str(inst_id)] as Dictionary).get("mode", "smouldering"))

	# Optional Chronicle timber consumption quirk for woodcutters_camp clearing growth
	if pid == &"woodcutters_camp" and chron != null and chron.has_method(&"get_settlements"):
		var setls: Array = chron.call(&"get_settlements")
		if not setls.is_empty():
			var s0: Dictionary = setls[0]
			var pop := int(s0.get("population", s0.get("pop", 120)))
			spec["timber_consumed"] = clampi(pop / 60, 1, 10)

	var plan := BacklogPoisBuilder.plan_for(spec, ctx)
	plan["contract_name"] = String(contract.get("name", String(pid)))
	plan["contract_placement"] = String(contract.get("placement", ""))
	plan["contract_situations"] = (contract.get("situations", []) as Array).duplicate(true)
	plan["contract_tags"] = (contract.get("tags", []) as Array).duplicate(true)
	return plan


## Builds a POI into `world` at `origin`, attaches live Chronicle cargo manifest (for caravan),
## and registers its runtime instance state in `self.instances`.
func build_poi(poi_id: StringName, world: VoxelVolume, origin: Vector3i, ctx: Dictionary = {}) -> Dictionary:
	var plan := plan_poi(poi_id, ctx)
	var res := BacklogPoisBuilder.build(plan, world, origin)
	if not bool(res.get("ok", false)):
		return res

	var inst_id := int(plan["poi_instance_id"])
	var inst_key := str(inst_id)
	var chron: Object = ctx.get("chronicle", null)
	if plan["poi_id"] == &"sand_swallowed_caravan":
		var manifest := resolve_caravan_loss_manifest(int(plan["seed"]), inst_id, chron, float(plan["dune_bury_depth"]))
		res["caravan_manifest"] = manifest

	instances[inst_key] = {
		"poi_instance_id": inst_id,
		"poi_id": String(plan["poi_id"]),
		"biome": String(plan["biome"]),
		"seed": int(plan["seed"]),
		"day_index": int(plan["day_index"]),
		"hour_of_day": float(plan["hour_of_day"]),
		"gore_level": String(plan["gore_level"]),
		"dune_bury_depth": float(plan["dune_bury_depth"]),
		"is_solid": bool(res.get("is_solid", true)),
		"mirage_phase": String(res.get("mirage_phase", "always_solid")),
		"origin": [origin.x, origin.y, origin.z],
		"hash": String(res["hash"]),
	}
	if plan["poi_id"] == &"charcoal_burners_clearing" and not clamp_states.has(inst_key):
		clamp_states[inst_key] = {
			"poi_instance_id": inst_id,
			"mode": String(plan.get("clamp_mode", "smouldering")),
			"last_peak_temp_c": 210.0,
			"flare_count": 0,
			"douse_count": 0,
		}
	return res


func _derive_instance_id(poi_id: StringName, p_seed: int) -> int:
	var pid_hash := RealmRng.hash_string(String(poi_id))
	var raw := RealmRng.draw_u64(p_seed, pid_hash, RealmRng.STREAM_WG_POI, 1, 0)
	# Keep positive int64 with bit 58 set (> 2^53) so every POI instance ID exercises lossless $i64!
	return (1 << 58) | (raw & 0x03FFFFFFFFFFFFFF)


# ===================================================================== Charcoal Burners' Clearing — Live C++ MatterSim Hook

## Creates a live C++ `MatterSim` kiln cross-section for `charcoal_burners_clearing`:
##   - Stone hearth base, packed `wood` + `char` billet core, insulating `dirt` earth dome blanket,
##     and a single tiny top chimney flue.
##   - Starts in controlled smoulder (`205 C` core, oxygen-starved beneath dirt blanket).
func create_charcoal_clamp_sim(poi_instance_id: int, ambient_c: float = 17.0) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_gdextension_unavailable"}

	var size := Vector3i(20, 16, 20)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > MAX_STABLE_CONDUCTIVITY:
				row["conductivity"] = MAX_STABLE_CONDUCTIVITY
			elif kv < 0.0:
				row["conductivity"] = 0.0

	var sim: Object = ClassDB.instantiate(&"MatterSim")
	sim.call(&"set_ambient", ambient_c)
	sim.call(&"create", size, 1.0 / 16.0)
	sim.call(&"set_step_rate", 20.0)
	var mat_ids: Dictionary = reg.define_into(sim, pal, vol)
	sim.call(&"set_target", vol, 16)
	sim.call(&"set_focus", Vector3(10.0, 6.0, 10.0), 24.0)

	var id_stone := int(mat_ids.get("stone", 1))
	var id_dirt := int(mat_ids.get("dirt", 2))
	var id_wood := int(mat_ids.get("wood", 4))
	var id_char := int(mat_ids.get("char", 17))
	var id_smoke := int(mat_ids.get("smoke", 16))
	var id_fire := int(mat_ids.get("fire", 15))
	var id_ash := int(mat_ids.get("ash", 13))
	var id_water := int(mat_ids.get("water", 9))

	sim.call(&"set_op_blame", 0)
	# Stone floor y = 0..1
	sim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(19, 1, 19), id_stone, true)

	# Build domed earth-covered charcoal clamp centered at (10, 2, 10):
	#   Inner billet core (r <= 4.2, y = 2..6): alternating `wood` and `char`
	#   Outer earth blanket (4.2 < r <= 6.2, y = 2..8): solid insulating `dirt`
	#   Tiny top flue at (10, 7..8, 10) venting gentle smoke
	var cx := 10
	var cz := 10
	for y in range(2, 9):
		var t := float(y - 2) / 6.5
		var r_outer := 6.2 * sqrt(maxf(0.0, 1.0 - t * t * 0.85))
		var r_inner := maxf(0.0, r_outer - 1.8)
		for z in range(3, 18):
			for x in range(3, 18):
				var d := Vector2(float(x - cx), float(z - cz)).length()
				if y >= 7 and x == cx and z == cz:
					continue  # top smoke flue opening
				if d <= r_inner and y <= 6:
					var is_core_char := (d <= 2.2 or y <= 3)
					sim.call(&"set_cell", Vector3i(x, y, z), id_char if is_core_char else id_wood, true)
				elif d <= r_outer:
					sim.call(&"set_cell", Vector3i(x, y, z), id_dirt, true)

	# Seed steady controlled smoulder core temperature (205 C: warm pyrolysis, strictly below ignition 250/350 C!)
	for y in range(2, 6):
		for z in range(cz - 2, cz + 3):
			for x in range(cx - 2, cx + 3):
				if Vector2(float(x - cx), float(z - cz)).length() <= 2.4:
					sim.call(&"set_temperature", Vector3i(x, y, z), 205.0)
	# Gentle smoke wisp rising from top flue
	sim.call(&"set_cell", Vector3i(cx, 8, cz), id_smoke, false)
	sim.call(&"set_cell", Vector3i(cx, 9, cz), id_smoke, false)

	var inst_key := str(poi_instance_id)
	clamp_states[inst_key] = {
		"poi_instance_id": poi_instance_id,
		"mode": "smouldering",
		"last_peak_temp_c": 205.0,
		"flare_count": 0,
		"douse_count": 0,
	}

	return {
		"ok": true,
		"poi_instance_id": poi_instance_id,
		"sim": sim,
		"volume": vol,
		"palette": pal,
		"registry": reg,
		"size": size,
		"center": Vector3i(cx, 4, cz),
		"mat_ids": {
			"stone": id_stone, "dirt": id_dirt, "wood": id_wood, "char": id_char,
			"smoke": id_smoke, "fire": id_fire, "ash": id_ash, "water": id_water,
		},
		"mode": &"smouldering",
		"ticks": 0,
	}


## Steps live C++ `MatterSim` in controlled steady smoulder mode (sealed blanket -> zero flare-up!).
func step_charcoal_smoulder(clamp_sim: Dictionary, steps: int = 20) -> Dictionary:
	if not bool(clamp_sim.get("ok", false)) or clamp_sim.get("sim", null) == null:
		return {"ok": false, "error": "invalid_clamp_sim"}
	var sim: Object = clamp_sim["sim"]
	var mids: Dictionary = clamp_sim["mat_ids"]
	var cx: int = (clamp_sim["center"] as Vector3i).x
	var cz: int = (clamp_sim["center"] as Vector3i).z
	var peak_fire := 0
	var peak_smoke := 0
	var peak_temp := 0.0

	for i in maxi(1, steps):
		# Maintain controlled low pyrolysis core warmth (195 C, < 250 C wood ignite) & emit flue smoke
		sim.call(&"set_temperature", Vector3i(cx, 3, cz), 195.0)
		if i % 4 == 0:
			sim.call(&"set_cell", Vector3i(cx, 8, cz), int(mids["smoke"]), false)
		sim.call(&"step", 0.05)
		clamp_sim["ticks"] = int(clamp_sim["ticks"]) + 1
		var st := _probe_clamp_sim(clamp_sim)
		peak_fire = maxi(peak_fire, int(st["fire_cells"]))
		peak_smoke = maxi(peak_smoke, int(st["smoke_cells"]))
		peak_temp = maxf(peak_temp, float(st["peak_temp_c"]))

	var final_probe := _probe_clamp_sim(clamp_sim)
	var inst_key := str(int(clamp_sim["poi_instance_id"]))
	if clamp_states.has(inst_key):
		(clamp_states[inst_key] as Dictionary)["last_peak_temp_c"] = snappedf(peak_temp, 0.1)
	return {
		"ok": true,
		"mode": clamp_sim["mode"],
		"steps": steps,
		"peak_fire_cells": peak_fire,
		"peak_smoke_cells": peak_smoke,
		"peak_temp_c": snappedf(peak_temp, 0.1),
		"end_fire_cells": int(final_probe["fire_cells"]),
		"end_ash_cells": int(final_probe["ash_cells"]),
		"wood_cells": int(final_probe["wood_cells"]),
	}


## Disturbs / oxygen-vents the charcoal clamp earth blanket and steps live C++ `MatterSim`!
## Breaches the dirt seal, lets air oxidizer rush into hot wood/char billets, and ignites a live flare-up!
func trigger_charcoal_flare(clamp_sim: Dictionary, player_slot: int = 0, steps: int = 44) -> Dictionary:
	if not bool(clamp_sim.get("ok", false)) or clamp_sim.get("sim", null) == null:
		return {"ok": false, "error": "invalid_clamp_sim"}
	var check_err := CommandOps.check_args(&"poi_clamp_vent", {
		"poi_id": int(clamp_sim["poi_instance_id"]),
		"action": "oxygen_vent_breach",
	})
	if check_err != "":
		return {"ok": false, "error": check_err}

	var sim: Object = clamp_sim["sim"]
	var mids: Dictionary = clamp_sim["mat_ids"]
	var cx: int = (clamp_sim["center"] as Vector3i).x
	var cz: int = (clamp_sim["center"] as Vector3i).z
	var id_fire := int(mids["fire"])

	sim.call(&"set_op_blame", clampi(player_slot + 1, 1, 255))
	# Breach earth blanket along +Z windward side & widen top flue so fresh air oxidizes hot billets!
	sim.call(&"paint_box", Vector3i(cx - 2, 2, cz + 3), Vector3i(cx + 2, 6, cz + 7), 0, false)
	sim.call(&"paint_box", Vector3i(cx - 1, 6, cz - 1), Vector3i(cx + 1, 9, cz + 2), 0, false)

	# Oxygen draft spikes ember pocket above wood/char ignition threshold -> genuine MatterSim combustion!
	for y in range(2, 6):
		for x in range(cx - 2, cx + 3):
			for z in range(cz - 1, cz + 4):
				sim.call(&"set_temperature", Vector3i(x, y, z), 680.0)
	sim.call(&"set_cell", Vector3i(cx, 4, cz + 3), id_fire, false)
	sim.call(&"set_cell", Vector3i(cx, 5, cz + 2), id_fire, false)
	sim.call(&"set_cell", Vector3i(cx, 6, cz), id_fire, false)

	var peak_fire := 0
	var peak_smoke := 0
	var peak_temp := 0.0
	var total_fire_ticks := 0
	for _i in maxi(1, steps):
		sim.call(&"step", 0.05)
		clamp_sim["ticks"] = int(clamp_sim["ticks"]) + 1
		var pr := _probe_clamp_sim(clamp_sim)
		var fc := int(pr["fire_cells"])
		if fc > 0:
			total_fire_ticks += 1
		peak_fire = maxi(peak_fire, fc)
		peak_smoke = maxi(peak_smoke, int(pr["smoke_cells"]))
		peak_temp = maxf(peak_temp, float(pr["peak_temp_c"]))

	var final_pr := _probe_clamp_sim(clamp_sim)
	var prev_mode: StringName = clamp_sim["mode"]
	if peak_fire > 0 and peak_temp >= 450.0:
		clamp_sim["mode"] = &"flaring"

	var inst_id := int(clamp_sim["poi_instance_id"])
	var inst_key := str(inst_id)
	var cs: Dictionary = clamp_states.get(inst_key, {
		"poi_instance_id": inst_id,
		"mode": "smouldering",
		"last_peak_temp_c": 205.0,
		"flare_count": 0,
		"douse_count": 0,
	})
	cs["mode"] = String(clamp_sim["mode"])
	cs["last_peak_temp_c"] = snappedf(peak_temp, 0.1)
	cs["flare_count"] = int(cs.get("flare_count", 0)) + 1
	clamp_states[inst_key] = cs

	command_history.append({
		"op": "poi_clamp_vent",
		"player_slot": player_slot,
		"poi_instance_id": inst_id,
		"action": "oxygen_vent_breach",
		"tick": current_tick,
	})

	return {
		"ok": true,
		"state_transition": "%s->%s" % [prev_mode, clamp_sim["mode"]],
		"mode": clamp_sim["mode"],
		"steps": steps,
		"peak_fire_cells": peak_fire,
		"fire_ticks": total_fire_ticks,
		"peak_smoke_cells": peak_smoke,
		"peak_temp_c": snappedf(peak_temp, 0.1),
		"end_ash_cells": int(final_pr["ash_cells"]),
		"wood_cells": int(final_pr["wood_cells"]),
	}


## Douses a flaring charcoal clamp with water from the burner's quench trough.
func douse_charcoal_flare(clamp_sim: Dictionary, player_slot: int = 0, steps: int = 24) -> Dictionary:
	if not bool(clamp_sim.get("ok", false)) or clamp_sim.get("sim", null) == null:
		return {"ok": false, "error": "invalid_clamp_sim"}
	var sim: Object = clamp_sim["sim"]
	var mids: Dictionary = clamp_sim["mat_ids"]
	var cx: int = (clamp_sim["center"] as Vector3i).x
	var cz: int = (clamp_sim["center"] as Vector3i).z
	var id_water := int(mids["water"])

	sim.call(&"set_op_blame", clampi(player_slot + 1, 1, 255))
	var sz: Vector3i = clamp_sim["size"]
	var id_fire := int(mids["fire"])
	var id_wood := int(mids["wood"])
	var id_char := int(mids["char"])
	for y in range(0, sz.y):
		for z in range(0, sz.z):
			for x in range(0, sz.x):
				var pos := Vector3i(x, y, z)
				var cur := int(sim.call(&"get_cell", pos))
				var temp_c := float(sim.call(&"get_temperature", pos))
				if cur == id_fire:
					sim.call(&"set_cell", pos, id_water if y < sz.y - 2 else 0, false)
				elif (cur == id_wood or cur == id_char) and temp_c >= 180.0:
					# Quenching hot burning billets arrests combustion into cooled charcoal (clears burning flag!)
					sim.call(&"set_cell", pos, id_char, true)
				elif y >= 2 and y <= 9 and cur == 0 and Vector2(float(x - cx), float(z - cz)).length() <= 6.5:
					sim.call(&"set_cell", pos, id_water, false)
				sim.call(&"set_temperature", pos, 28.0)
	for _i in maxi(1, steps):
		sim.call(&"step", 0.05)
		clamp_sim["ticks"] = int(clamp_sim["ticks"]) + 1
	var final_pr := _probe_clamp_sim(clamp_sim)
	clamp_sim["mode"] = &"smouldering" if int(final_pr["fire_cells"]) == 0 else &"flaring"
	var inst_key := str(int(clamp_sim["poi_instance_id"]))
	if clamp_states.has(inst_key):
		var cs: Dictionary = clamp_states[inst_key]
		cs["mode"] = String(clamp_sim["mode"])
		cs["douse_count"] = int(cs.get("douse_count", 0)) + 1
	return {
		"ok": true,
		"mode": clamp_sim["mode"],
		"end_fire_cells": int(final_pr["fire_cells"]),
		"peak_temp_c": snappedf(float(final_pr["peak_temp_c"]), 0.1),
	}


func _probe_clamp_sim(clamp_sim: Dictionary) -> Dictionary:
	var sim: Object = clamp_sim["sim"]
	var size: Vector3i = clamp_sim["size"]
	var mids: Dictionary = clamp_sim["mat_ids"]
	var id_fire := int(mids["fire"])
	var id_smoke := int(mids["smoke"])
	var id_ash := int(mids["ash"])
	var id_wood := int(mids["wood"])
	var fire_c := 0
	var smoke_c := 0
	var ash_c := 0
	var wood_c := 0
	var max_t := -999.0
	for y in range(2, size.y):
		for z in range(2, size.z - 2):
			for x in range(2, size.x - 2):
				var pos := Vector3i(x, y, z)
				var m := int(sim.call(&"get_cell", pos))
				if m == id_fire:
					fire_c += 1
				elif m == id_smoke:
					smoke_c += 1
				elif m == id_ash:
					ash_c += 1
				elif m == id_wood:
					wood_c += 1
				var t := float(sim.call(&"get_temperature", pos))
				if is_finite(t) and t > max_t:
					max_t = t
	return {
		"fire_cells": fire_c,
		"smoke_cells": smoke_c,
		"ash_cells": ash_c,
		"wood_cells": wood_c,
		"peak_temp_c": max_t,
	}


# ===================================================================== Sand-Swallowed Caravan — Live Chronicle Cargo Table

## Derives a deterministic caravan-loss salvage manifest linked to a live C++ `Chronicle` world!
## Queries real Chronicle settlements, active caravans, events & market prices when provided,
## and computes which cargo chests are currently reachable at `dune_bury_depth`.
func resolve_caravan_loss_manifest(
	p_seed: int,
	poi_instance_id: int,
	chronicle: Object = null,
	dune_bury_depth: float = 0.5
) -> Dictionary:
	var orig_sid := 1
	var orig_name := "Al-Qasr Oasis"
	var dest_sid := 2
	var dest_name := "Harrow Ford"
	var lost_tick := 1440
	var chronicle_bound := false
	var active_caravans_seen := 0
	var events_scanned := 0
	var price_mults := {}

	if chronicle != null:
		var setls: Array = chronicle.call(&"get_settlements") if chronicle.has_method(&"get_settlements") else []
		if setls.size() >= 1:
			chronicle_bound = true
			var idx_a := RealmRng.draw_int_range(p_seed, poi_instance_id, RealmRng.STREAM_ECO_CARAVAN, 1, 0, 0, setls.size() - 1)
			var idx_b := (idx_a + 1) % setls.size()
			var sa: Dictionary = setls[idx_a]
			var sb: Dictionary = setls[idx_b]
			orig_sid = int(sa.get("id", 1))
			orig_name = String(sa.get("name", orig_name))
			dest_sid = int(sb.get("id", 2))
			dest_name = String(sb.get("name", dest_name))
			if chronicle.has_method(&"prices"):
				var pr: Variant = chronicle.call(&"prices", orig_sid)
				if pr is Dictionary and (pr as Dictionary).get("goods") is Array:
					for g_v: Variant in ((pr as Dictionary)["goods"] as Array):
						if g_v is Dictionary:
							var gd: Dictionary = g_v
							var tok := String(gd.get("core_token", ""))
							var ratio := float(gd.get("index_ratio", 1.0))
							if tok != "" and is_finite(ratio) and ratio > 0.0:
								price_mults[tok] = clampf(ratio, 0.5, 2.5)
		if chronicle.has_method(&"get_active_caravans"):
			active_caravans_seen = (chronicle.call(&"get_active_caravans") as Array).size()
		if chronicle.has_method(&"events_since"):
			var evs: Array = chronicle.call(&"events_since", 0, 0.0, false)
			events_scanned = evs.size()
			for ev_v: Variant in evs:
				if ev_v is Dictionary:
					var ev: Dictionary = ev_v
					var txt := String(ev.get("text", "")).to_lower()
					if txt.find("caravan") >= 0:
						lost_tick = int(ev.get("tick", lost_tick))
						break
		if chronicle.has_method(&"get_tick"):
			var ct := int(chronicle.call(&"get_tick"))
			if lost_tick > ct and ct > 0:
				lost_tick = maxi(1, ct - 720)

	var caravan_id := (1 << 59) | (RealmRng.draw_u64(p_seed, poi_instance_id, RealmRng.STREAM_ECO_CARAVAN, 2, orig_sid) & 0x03FFFFFFFFFFFFFF)
	var causes := ["sandstorm_burial", "dune_ridge_collapse", "desert_raider_ambush"]
	var cause: String = String(RealmRng.pick_from(causes, p_seed, poi_instance_id, RealmRng.STREAM_ECO_CARAVAN, 3, 0))

	# Deterministically draw 4 cargo rows across the 3 chests (ensuring each chest holds at least 1 cargo lot!)
	var chosen_indices: Array[int] = [0, 1, 2] # spice, luxury, cloth -> covers all 3 chests!
	var extra_idx := RealmRng.draw_int_range(p_seed, poi_instance_id, RealmRng.STREAM_ECO_CARAVAN, 4, 0, 3, CARAVAN_GOODS_CATALOG.size() - 1)
	chosen_indices.append(extra_idx)

	var d_clamped := clampf(dune_bury_depth, 0.0, 1.0)
	var cargo_rows: Array[Dictionary] = []
	var total_val := 0
	var reachable_val := 0
	for i in chosen_indices.size():
		var row: Dictionary = CARAVAN_GOODS_CATALOG[chosen_indices[i]]
		var tok := String(row["token"])
		var qty := RealmRng.draw_int_range(p_seed, poi_instance_id, RealmRng.STREAM_ECO_CARAVAN, 10 + i, 0, 2, 7)
		var mult := float(price_mults.get(tok, 1.0))
		var unit_cp := maxi(5, int(round(float(row["base_cp"]) * mult)))
		var max_bury := float(row["max_bury_depth"])
		var is_uncovered := d_clamped <= max_bury + 1e-6
		var line_val := qty * unit_cp
		total_val += line_val
		if is_uncovered:
			reachable_val += line_val
		cargo_rows.append({
			"good_token": tok,
			"good_name": String(row["name"]),
			"qty": qty,
			"unit_value_cp": unit_cp,
			"line_value_cp": line_val,
			"chest_id": String(row["chest_id"]),
			"max_bury_depth": max_bury,
			"uncovered": is_uncovered,
		})

	return {
		"ok": true,
		"caravan_id": caravan_id,
		"poi_instance_id": poi_instance_id,
		"origin_settlement_id": orig_sid,
		"origin_settlement_name": orig_name,
		"destination_settlement_id": dest_sid,
		"destination_settlement_name": dest_name,
		"lost_tick": lost_tick,
		"cause": cause,
		"dune_bury_depth": snappedf(d_clamped, 0.001),
		"reachable_chest_ids": BacklogPoisBuilder.reachable_caravan_chests(d_clamped),
		"cargo_rows": cargo_rows,
		"total_value_cp": total_val,
		"reachable_value_cp": reachable_val,
		"chronicle_bound": chronicle_bound,
		"active_caravans_seen": active_caravans_seen,
		"events_scanned": events_scanned,
	}


## Slot-scoped salvage of a caravan chest (respects `migrating_dunes` bury depth + anti-dupe guard!).
func salvage_caravan_chest(
	player_slot: int,
	poi_instance_id: int,
	chest_id: String,
	ledger: ItemLedger,
	dune_bury_depth: float,
	chronicle: Object = null
) -> Dictionary:
	var chk := CommandOps.check_args(&"poi_caravan_salvage", {"poi_id": poi_instance_id, "chest_id": chest_id})
	if chk != "":
		return {"ok": false, "error": chk}
	if ledger == null or not ledger.is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var manifest := resolve_caravan_loss_manifest(world_seed, poi_instance_id, chronicle, dune_bury_depth)
	var reachable: Array = manifest["reachable_chest_ids"]
	if not (chest_id in reachable):
		return {"ok": false, "error": "chest_buried_by_migrating_dunes", "chest_id": chest_id, "dune_bury_depth": dune_bury_depth}

	var inst_key := str(poi_instance_id)
	if not caravan_salvaged.has(inst_key):
		caravan_salvaged[inst_key] = {}
	var smap: Dictionary = caravan_salvaged[inst_key]
	if smap.has(chest_id):
		return {"ok": false, "error": "chest_already_salvaged", "chest_id": chest_id}

	var coin_gain := 0
	var recovered_rows: Array[Dictionary] = []
	var ld_st: Dictionary = ledger.slot_state(player_slot)
	var comms: Dictionary = ld_st["commodities"]
	for row: Dictionary in manifest["cargo_rows"]:
		if String(row["chest_id"]) != chest_id:
			continue
		var tok := String(row["good_token"])
		var qty := int(row["qty"])
		coin_gain += int(row["line_value_cp"]) / 4
		var skey := "caravan_%s|dry|common" % tok
		if comms.has(skey):
			(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary)["count"]) + qty
		else:
			comms[skey] = {
				"id": "caravan_" + tok,
				"count": qty,
				"freshness_state": "dry",
				"quality_band": "common",
				"unit_kg": 0.30,
			}
		recovered_rows.append(row.duplicate(true))

	if recovered_rows.is_empty():
		return {"ok": false, "error": "unknown_chest_id", "chest_id": chest_id}

	ld_st["coin"] = int(ld_st["coin"]) + coin_gain
	ledger._recompute_encumbrance(ld_st)

	var rec := {
		"chest_id": chest_id,
		"player_slot": player_slot,
		"tick": current_tick,
		"caravan_id": int(manifest["caravan_id"]),
		"coin_cp": coin_gain,
		"cargo_count": recovered_rows.size(),
	}
	smap[chest_id] = rec
	command_history.append({
		"op": "poi_caravan_salvage",
		"player_slot": player_slot,
		"poi_instance_id": poi_instance_id,
		"chest_id": chest_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"chest_id": chest_id,
		"player_slot": player_slot,
		"caravan_id": int(manifest["caravan_id"]),
		"coin_cp": coin_gain,
		"recovered_rows": recovered_rows,
	}


# ===================================================================== Mirage Shrine — Dawn/Dusk `water_bowl` Interaction

## Slot-scoped `water_bowl` interaction registered via `CommandOps` (`poi_mirage_offer_water`).
##   - Strictly requires `mirage_shrine` to be solid (`06:00..07:00` dawn or `18:00..19:00` dusk).
##   - Strict anti-dupe guard: at most ONE claim per `(poi_instance_id, cycle_key, player_slot)`!
##   - Deterministically surfaces a lost heirloom `ItemModel` directly into canonical `ItemLedger`
##     with a collision-free 64-bit `$i64` `item_id` minted by `ledger._alloc_item_id(player_slot)`.
func interact_mirage_water_bowl(
	player_slot: int,
	poi_instance_id: int,
	hour_of_day: float,
	day_index: int,
	ledger: ItemLedger
) -> Dictionary:
	var chk := CommandOps.check_args(&"poi_mirage_offer_water", {"poi_id": poi_instance_id})
	if chk != "":
		return {"ok": false, "error": chk}
	if ledger == null or not ledger.is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var phase_info := BacklogPoisBuilder.mirage_phase_for_hour(hour_of_day)
	if not bool(phase_info["is_solid"]):
		return {
			"ok": false,
			"error": "shrine_not_solid_heat_haze",
			"phase": phase_info["phase"],
			"hour_of_day": phase_info["hour"],
		}

	var cycle_key := "%d:%s" % [day_index, String(phase_info["window_id"])]
	var inst_key := str(poi_instance_id)
	var slot_key := str(player_slot)
	if not mirage_claims.has(inst_key):
		mirage_claims[inst_key] = {}
	var by_cycle: Dictionary = mirage_claims[inst_key]
	if not by_cycle.has(cycle_key):
		by_cycle[cycle_key] = {}
	var by_slot: Dictionary = by_cycle[cycle_key]
	if by_slot.has(slot_key):
		return {
			"ok": false,
			"error": "already_claimed_this_cycle",
			"cycle_key": cycle_key,
			"player_slot": player_slot,
		}

	var ld_st: Dictionary = ledger.slot_state(player_slot)
	var person_id := int(ld_st.get("person_id", player_slot + 1))
	var player_name := String(ld_st.get("name", "Wayfarer_%d" % player_slot))
	var origin_setl := String(ld_st.get("settlement", "Al-Qasr Oasis"))

	var pick_key := RealmRng.hash_string("%s|%d" % [cycle_key, player_slot])
	var h_idx := RealmRng.draw_int_range(world_seed, poi_instance_id, RealmRng.STREAM_CNT_LOOT, pick_key, 0, 0, MIRAGE_HEIRLOOMS.size() - 1)
	var h_def: Dictionary = MIRAGE_HEIRLOOMS[h_idx]

	var iid := ledger._alloc_item_id(player_slot)
	var item := ItemModel.create_loot_unique(iid, String(h_def["loot_id"]), h_def, {
		"world_seed": world_seed,
		"origin_settlement": origin_setl,
		"origin_biome": "desert_dunes",
		"display_name": String(h_def["display_name"]),
		"weight_kg": float(h_def["weight_kg"]),
		"volume_l": float(h_def["volume_l"]),
		"year": maxi(1, ledger.current_year - 12),
		"tick": maxi(current_tick, ledger.current_tick),
		"owner_of_record": person_id,
		"holder_id": person_id,
		"looter_name": player_name,
		"found_place": "Mirage Shrine (water_bowl)",
	})
	item.promote("mirage_shrine_lost_heirloom", maxi(current_tick, ledger.current_tick), ledger.current_year, person_id, player_name, "Mirage Shrine")

	(ld_st["items"] as Dictionary)[iid] = item
	ledger._track_promotion(ld_st, iid)
	ledger._recompute_encumbrance(ld_st)

	var claim_rec := {
		"player_slot": player_slot,
		"person_id": person_id,
		"cycle_key": cycle_key,
		"phase": String(phase_info["phase"]),
		"item_id": iid,
		"loot_id": String(h_def["loot_id"]),
		"display_name": item.display_name,
		"tick": current_tick,
	}
	by_slot[slot_key] = claim_rec
	command_history.append({
		"op": "poi_mirage_offer_water",
		"player_slot": player_slot,
		"poi_instance_id": poi_instance_id,
		"cycle_key": cycle_key,
		"item_id": iid,
		"tick": current_tick,
	})

	return {
		"ok": true,
		"player_slot": player_slot,
		"cycle_key": cycle_key,
		"phase": phase_info["phase"],
		"item_id": iid,
		"loot_id": String(h_def["loot_id"]),
		"display_name": item.display_name,
		"item": item,
	}


# ===================================================================== Deterministic Hashing & Lossless $i64 Persistence

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless $i64-safe state export (ZERO var_to_bytes; all 64-bit ints survive SaveGame JSON `$i64`).
func export_state_dict(include_checksum := true) -> Dictionary:
	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"instances": instances.duplicate(true),
		"mirage_claims": mirage_claims.duplicate(true),
		"caravan_salvaged": caravan_salvaged.duplicate(true),
		"clamp_states": clamp_states.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact PoiRegistry state from `export_state_dict` (verifying format & SHA-256 checksum).
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_poi_registry_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d.get("world_seed", 1))
	current_tick = int(d.get("current_tick", 0))
	instances = (d.get("instances", {}) as Dictionary).duplicate(true)
	mirage_claims = (d.get("mirage_claims", {}) as Dictionary).duplicate(true)
	caravan_salvaged = (d.get("caravan_salvaged", {}) as Dictionary).duplicate(true)
	clamp_states = (d.get("clamp_states", {}) as Dictionary).duplicate(true)
	command_history.clear()
	for row_v: Variant in (d.get("command_history", []) as Array):
		if row_v is Dictionary:
			command_history.append((row_v as Dictionary).duplicate(true))
	return {"ok": true, "state_hash": state_hash()}


## Packs this PoiRegistry (and optional ItemLedger) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope using `PSLT`, `TRVL` (mixed chunk: shared section 255 + per-slot sections),
## optional `LDGR` chunk, and `END_` trailer with lossless `$i64` JSON encoding & CRC-32!
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for s_v: Variant in active_slots:
		var si := int(s_v)
		if si >= 0 and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": ThemeData.active_id(),
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-pois",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "pois_backlog_state",
	}

	var trvl_sections: Array = []
	trvl_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		trvl_sections.append(SaveGame.slot_section(s, _export_slot_slice(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("TRVL", trvl_sections, 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `PoiRegistry` (and optional `ItemLedger`) from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("TRVL"):
		return {"ok": false, "error": "missing_TRVL_chunk"}
	var trvl: Dictionary = by_tag["TRVL"]
	var decoded: Dictionary = trvl.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_TRVL_shared_section_255"}

	var reg := PoiRegistry.new(1, 0, true)
	var imp := reg.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "error": String(lres.get("error", "ldgr_restore_failed"))}
	return {
		"ok": true,
		"registry": reg,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": reg.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}


func _export_slot_slice(slot: int) -> Dictionary:
	var sk := str(slot)
	var my_claims: Array = []
	for inst_k: String in mirage_claims:
		var cycles: Dictionary = mirage_claims[inst_k]
		for ck: String in cycles:
			var by_s: Dictionary = cycles[ck]
			if by_s.has(sk):
				my_claims.append((by_s[sk] as Dictionary).duplicate(true))
	var my_salvage: Array = []
	for inst_k: String in caravan_salvaged:
		var sm: Dictionary = caravan_salvaged[inst_k]
		for ch_id: String in sm:
			var rec: Dictionary = sm[ch_id]
			if int(rec.get("player_slot", -1)) == slot:
				my_salvage.append(rec.duplicate(true))
	return {
		"player_slot": slot,
		"mirage_claims": my_claims,
		"caravan_salvage": my_salvage,
	}
