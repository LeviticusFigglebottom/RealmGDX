class_name RoyalArmourySim
extends RefCounted
## Pure Fixed-Point Integer Royal Armourers, Proof-Tested Tournament Plate, Water-Powered
## Trip-Hammers, Acid-Etched Gilding & Ballistic Proving Engine natively inside
## `game/crafting/armoury/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Royal Arsenal Seats & Tournament Cities (Milanese, Nuremberg,
##     Greenwich & Imperial Armoury Schools) paired with 100% Rule-of-Tincture live
##     `HeraldryGenerator` patron coats of arms.
##   - Live `MiningFoundrySim` Crucible-Steel Billet Intake & `HydropowerMillsSim` Water-Driven
##     Trip-Hammer Torque Bridge (`+3000 bp` forging speed & grain uniformity!).
##   - Live C++ `MatterSim` Austenitizing & Oil-vs-Water Quench Metallurgy:
##       * `840..880°C` austenitize + Warm Linseed Oil quench + `240°C` Straw-Tempering ->
##         tough spring-tempered tournament steel (`54.0 HRC` / `5400 hrc_bp`, `0` cracks!).
##       * `960°C` overheated high-carbon steel plunged into cold water -> violent live C++
##         `MatterSim` `steam` shock -> `quench_crack_ruined`!
##       * `< 700°C` underheated forge -> `underheated_unhardened` (`<= 24 HRC`, fails proof!).
##   - Live `M9ArmourMaterials` & `M9DirectionalCombat` Windlass Crossbow Ballistic Proving:
##       * Calibrated `90 J` munitions & `140 J` heavy windlass arbalest steel bodkin quarrels:
##       * Spring-tempered fluted Gothic steel deflects `140 J` with a certified proof-dent &
##         Guild Double-Crown stamp (`proof_mark_stamped`, `+2200 bp` value & real piercing
##         mitigation upgrade!).
##       * Cheap bog-iron, underheated, or quench-cracked plate punctures cleanly
##         (`failed_proof_punctured`, rejected by Royal Arsenal + Guild censure fine!).
##   - Fire-Gilt Etching, Blued-Steel Fluting, Promoted `$i64` `ItemLedger` Tournament Garniture
##     & Pattern-Welded Poleaxe, Live `CraftGuildSim` Masterwork Hallmark & `NoticeFeed` Gazette
##     (`0 cp` drift!).
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op isolation (`PlayerSlots` keyed, ZERO bleed!),
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` & SaveGame Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-royal-armoury-sim/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const HRC_SCALE := 100               # 5400 hrc_bp == 54.00 HRC
const JOULES_SCALE := 100            # 14000 j_bp == 140.00 J
const TEMP_DC_SCALE := 10            # 8500 dc == 850.0°C
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Fixed-Point Water Trip-Hammer, Metallurgy & Ballistic Proof-Testing Constants
const TRIP_HAMMER_SPEED_BONUS_BP := 3000        # +30.00% forging speed from Water-Driven Trip-Hammer!
const TRIP_HAMMER_GRAIN_BONUS_BP := 3000        # +30.00% seamless plate grain uniformity!
const TRIP_HAMMER_MIN_TORQUE_BP := 6000         # Minimum live HydropowerMillsSim torque to lift helve

const MIN_AUSTENITIZE_DC := 7000                # < 700.0°C -> underheated_unhardened!
const IDEAL_AUSTENITIZE_LO_DC := 8400           # 840.0°C lower spring-steel austenitizing window
const IDEAL_AUSTENITIZE_HI_DC := 8800           # 880.0°C upper spring-steel austenitizing window
const OVERHEAT_SHOCK_DC := 9200                 # >= 920.0°C cold-water plunge -> quench_crack_ruined!
const IDEAL_TEMPER_LO_DC := 2200                # 220.0°C lower straw-temper window
const IDEAL_TEMPER_HI_DC := 2600                # 260.0°C upper straw-temper window
const IDEAL_TEMPER_DC := 2400                   # 240.0°C textbook spring-tempered straw colour (`54 HRC`!)
const TARGET_SPRING_HRC_BP := 5400              # 54.00 HRC ideal spring-tempered tournament plate!

const MUNITIONS_PROOF_J_BP := 9000              # 90.00 J standard munitions crossbow quarrel
const ARBALEST_PROOF_J_BP := 14000              # 140.00 J heavy windlass arbalest steel bodkin quarrel!
const PROOF_MARK_VALUE_BONUS_BP := 2200         # +22.00% Royal Arsenal valuation bonus on proof-marked plate!
const PROOF_MARK_PIERCE_UPGRADE_BP := 1800      # +18.00% piercing mitigation upgrade after proof certification!

## Fixed-Point Economy, Etching, Gilding & Guild Censure Constants (copper pence, 0 cp drift!)
const ACID_ETCH_COST_CP := 45
const FIRE_GILD_COST_CP := 120
const BLUED_CHANNEL_COST_CP := 40
const POLEAXE_FORGE_COST_CP := 160
const POLEAXE_BONUS_CP := 240
const ARMOUR_SCRAP_RECOVERY_CP := 65
const GUILD_PROOF_FRAUD_FINE_CP := 95
const GUILD_HALLMARK_BONUS_CP := 185

const VALID_BILLET_GRADES: Array[String] = [
	"bog_iron",
	"bloom_iron",
	"crucible_steel",
]

const VALID_QUENCH_MEDIA: Array[String] = [
	"warm_linseed_oil",
	"cold_water",
	"air_cool",
]

const VALID_PROOF_TIERS: Array[String] = [
	"munitions_90j",
	"arbalest_140j",
]

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const ARMOURY_COMMANDS := [
	[&"armoury_forge_billet_plate",     CommandOps.Route.SIM, ["arsenal_index", "armour_tier", "billet_grade", "use_trip_hammer"]],
	[&"armoury_heat_treat_quench",      CommandOps.Route.SIM, ["piece_id", "austenitize_temp_dc", "quench_medium", "temper_temp_dc"]],
	[&"armoury_ballistic_proof_test",   CommandOps.Route.SIM, ["piece_id", "proof_tier", "bolt_energy_j_bp"]],
	[&"armoury_etch_gild_and_heraldry", CommandOps.Route.SIM, ["piece_id", "acid_etch", "fire_gild", "blued_channels", "forge_poleaxe_companion"]],
	[&"armoury_deliver_royal_contract", CommandOps.Route.SIM, ["piece_id", "submit_guild_hallmark", "guild_id"]],
]

## 4 Canonical Medieval Armour Tiers
const ARMOUR_TIER_ORDER: Array[String] = [
	"munitions_iron",
	"riveted_maille",
	"fluted_gothic_steel",
	"royal_gilt_garniture",
]

const ARMOUR_TIER_SPECS := {
	"munitions_iron": {
		"tier": "munitions_iron",
		"label": "Munitions Black-Iron Breastplate",
		"assembly_id": "crossbow_ballistic_proving_butt",
		"forge_base": "arm.breastplate",
		"m9_construction": "con.plate",
		"forge_cost_cp": 110,
		"base_contract_cp": 240,
		"flute_deflect_j_bp": 0,
		"plate_thickness_mm_d": 16,      # 1.6 mm munitions iron
		"base_prestige": 15,
		"promotion_reason": "royal_munitions_breastplate",
	},
	"riveted_maille": {
		"tier": "riveted_maille",
		"label": "Riveted Steel Hauberk",
		"assembly_id": "water_driven_trip_hammer_armoury",
		"forge_base": "arm.hauberk",
		"m9_construction": "con.mail",
		"forge_cost_cp": 180,
		"base_contract_cp": 360,
		"flute_deflect_j_bp": 600,
		"plate_thickness_mm_d": 18,
		"base_prestige": 30,
		"promotion_reason": "riveted_steel_tournament_hauberk",
	},
	"fluted_gothic_steel": {
		"tier": "fluted_gothic_steel",
		"label": "Fluted Gothic Tournament Plate",
		"assembly_id": "gothic_plate_etching_and_gilding_bench",
		"forge_base": "arm.cuirass",
		"m9_construction": "con.plate",
		"forge_cost_cp": 310,
		"base_contract_cp": 680,
		"flute_deflect_j_bp": 2400,      # +24.0 J glancing rib deflection from Gothic fluting!
		"plate_thickness_mm_d": 24,      # 2.4 mm uniform trip-hammered cuirass
		"base_prestige": 75,
		"promotion_reason": "proof_marked_gothic_tournament_plate",
	},
	"royal_gilt_garniture": {
		"tier": "royal_gilt_garniture",
		"label": "Royal Blued-and-Gilt Gothic Garniture",
		"assembly_id": "royal_arsenal_and_armour_gallery",
		"forge_base": "arm.cuirass",
		"m9_construction": "con.plate",
		"forge_cost_cp": 460,
		"base_contract_cp": 1040,
		"flute_deflect_j_bp": 3400,      # +34.0 J sculpted glancing ribs + tournament plackart!
		"plate_thickness_mm_d": 28,      # 2.8 mm reinforced Royal tournament breastplate
		"base_prestige": 135,
		"promotion_reason": "royal_fire_gilt_tournament_garniture",
	},
}

const BILLET_SPECS := {
	"bog_iron": {
		"grade": "bog_iron",
		"carbon_bp": 1800,               # Low-carbon phosphorus-rich bog iron (cannot harden cleanly)
		"base_purity_bp": 5400,
		"craft_material": "ferrous.bog",
		"m9_material": "bog_iron",
		"billet_surcharge_cp": 0,
	},
	"bloom_iron": {
		"grade": "bloom_iron",
		"carbon_bp": 4200,
		"base_purity_bp": 7000,
		"craft_material": "ferrous.bloom",
		"m9_material": "iron",
		"billet_surcharge_cp": 35,
	},
	"crucible_steel": {
		"grade": "crucible_steel",
		"carbon_bp": 7600,               # High-carbon homogeneous crucible steel (hardens to 54 HRC in warm oil!)
		"base_purity_bp": 9000,
		"craft_material": "ferrous.steel",
		"m9_material": "steel",
		"billet_surcharge_cp": 85,
	},
}

# ---- Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict) ----
var world_seed: int = 8301
var current_tick: int = 1440
var current_year: int = 116
var current_day: int = 1

var next_piece_seq: int = 1
var next_proof_seq: int = 1
var next_poleaxe_seq: int = 1
var next_contract_seq: int = 1
var next_event_seq: int = 1

var guild_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_contract_gross_cp: int = 0
var total_scrap_recovery_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"arsenal_count": 0,
}
var arsenals: Array[Dictionary] = []        # Live Chronicle Royal Arsenal seats & tournament cities
var slots: Dictionary = {}                  # int player_slot -> strictly isolated royal armourer state
var pieces: Dictionary = {}                 # int piece_id ($i64) -> Forged / Quenched / Proofed Armour Harness
var poleaxes: Dictionary = {}               # int poleaxe_id ($i64) -> Promoted Pattern-Welded Poleaxe record
var consumed_bullion_ids: Dictionary = {}   # String hex64 bullion_id -> true (prevents double-consuming Mining billets!)
var proof_log: Array[Dictionary] = []       # Certified 140J / 90J ballistic proving range log
var incident_log: Array[Dictionary] = []    # Quench cracks, punctured plates, guild fraud fines & hallmarks
var command_history: Array[Dictionary] = []

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 8301, p_tick: int = 1440, p_year: int = 116) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in ARMOURY_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ===================================================================== Integer Helpers & Lossless $i64 Minting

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


func _alloc_piece_id(owner_slot: int, arsenal_sid: int) -> int:
	var seq := next_piece_seq
	next_piece_seq += 1
	var mix := RealmRng.draw_u64(world_seed, arsenal_sid ^ (owner_slot * 65537 + seq), RealmRng.STREAM_CRF_PROFILE, seq, current_tick)
	return (1 << 61) | (mix & 0x0FFFFFFFFFFFFFFF)


func _alloc_proof_id(owner_slot: int, piece_id: int) -> int:
	var seq := next_proof_seq
	next_proof_seq += 1
	var mix := RealmRng.draw_u64(world_seed, (piece_id & 0xFFFFFFFF) ^ (owner_slot * 131071 + seq), RealmRng.STREAM_CRF_VARIANCE, seq, current_tick)
	return (1 << 60) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_poleaxe_id(owner_slot: int, piece_id: int) -> int:
	var seq := next_poleaxe_seq
	next_poleaxe_seq += 1
	var mix := RealmRng.draw_u64(world_seed, (piece_id & 0xFFFFFFFF) ^ (owner_slot * 99991 + seq), RealmRng.STREAM_CRF_PROFILE, seq + 77, current_tick)
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_contract_id(owner_slot: int, arsenal_sid: int) -> int:
	var seq := next_contract_seq
	next_contract_seq += 1
	var mix := RealmRng.draw_u64(world_seed, arsenal_sid ^ (owner_slot * 49999 + seq), RealmRng.STREAM_ECO_TRADE, seq, current_tick)
	return (1 << 58) | (mix & 0x01FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle (Strict 2P Isolation)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 4500,
	culture_id: String = "forgefolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Armourer_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "forgefolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"owned_piece_ids": [],           # Array[int] ($i64)
		"owned_poleaxe_ids": [],         # Array[int] ($i64)
		"hallmarked_item_ids": [],       # Array[int] ($i64)
		"contract_gross_cp": 0,
		"scrap_recovery_cp": 0,
		"guild_tax_paid_cp": 0,
		"fines_paid_cp": 0,
		"vendor_spent_cp": 0,
		"royal_prestige": 0,
		"proof_passed_count": 0,
		"proof_failed_count": 0,
		"quench_cracks_count": 0,
		"contracts_delivered": 0,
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


func get_piece(piece_id: int) -> Dictionary:
	if not pieces.has(piece_id):
		return {}
	return (pieces[piece_id] as Dictionary).duplicate(true)


func get_poleaxe(poleaxe_id: int) -> Dictionary:
	if not poleaxes.has(poleaxe_id):
		return {}
	return (poleaxes[poleaxe_id] as Dictionary).duplicate(true)


## Verifies exact copper-pence conservation across ALL slots + Guild Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_gross := 0
	var sum_scrap := 0
	var sum_tax := 0
	var sum_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_gross += int(st["contract_gross_cp"])
		sum_scrap += int(st["scrap_recovery_cp"])
		sum_tax += int(st["guild_tax_paid_cp"])
		sum_fines += int(st["fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + guild_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_contract_gross_cp + total_scrap_recovery_cp
	var drift_cp := lhs - rhs
	var ok := drift_cp == 0 \
		and (sum_tax + sum_fines) == guild_treasury_cp \
		and sum_vendor == vendor_sink_cp \
		and sum_gross == total_contract_gross_cp \
		and sum_scrap == total_scrap_recovery_cp
	return {
		"ok": ok,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_contract_gross_cp": total_contract_gross_cp,
		"total_scrap_recovery_cp": total_scrap_recovery_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	ctx: Dictionary = {}
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ctx)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ctx: Dictionary = {}
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var ledger: ItemLedger = ctx.get("ledger", null)
	var mining_sim: MiningFoundrySim = ctx.get("mining_sim", null)
	var mills_sim: HydropowerMillsSim = ctx.get("mills_sim", null)
	var weather_sim: WeatherClimateSim = ctx.get("weather_sim", null)
	var armour_sys: M9ArmourMaterials = ctx.get("armour_sys", null)
	var combat_sim: M9DirectionalCombat = ctx.get("combat_sim", null)
	var guild_sim: CraftGuildSim = ctx.get("guild_sim", null)

	match op:
		&"armoury_forge_billet_plate":
			return forge_billet_plate(
				player_slot,
				int(args["arsenal_index"]),
				String(args["armour_tier"]),
				String(args["billet_grade"]),
				bool(args["use_trip_hammer"]),
				mining_sim,
				mills_sim,
				int(args.get("mill_facility_id", ctx.get("mill_facility_id", 0))),
				weather_sim,
				ledger
			)
		&"armoury_heat_treat_quench":
			return heat_treat_quench(
				player_slot,
				int(args["piece_id"]),
				int(args["austenitize_temp_dc"]),
				String(args["quench_medium"]),
				int(args["temper_temp_dc"]),
				ledger,
				bool(args.get("run_live_matter", true))
			)
		&"armoury_ballistic_proof_test":
			return ballistic_proof_test(
				player_slot,
				int(args["piece_id"]),
				String(args["proof_tier"]),
				int(args["bolt_energy_j_bp"]),
				armour_sys,
				combat_sim,
				ledger
			)
		&"armoury_etch_gild_and_heraldry":
			return etch_gild_and_heraldry(
				player_slot,
				int(args["piece_id"]),
				bool(args["acid_etch"]),
				bool(args["fire_gild"]),
				bool(args["blued_channels"]),
				bool(args["forge_poleaxe_companion"]),
				ledger,
				armour_sys,
				combat_sim
			)
		&"armoury_deliver_royal_contract":
			return deliver_royal_contract(
				player_slot,
				int(args["piece_id"]),
				bool(args["submit_guild_hallmark"]),
				int(args["guild_id"]),
				guild_sim,
				ledger
			)
		_:
			return {"ok": false, "error": "unknown_armoury_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Royal Arsenal & Heraldry Binding

## Binds to a live C++ `Chronicle` world, anchoring Royal Arsenal Seats & Tournament Cities
## (Milanese, Nuremberg, Greenwich & Imperial armoury schools) with live 100% Rule-of-Tincture
## `HeraldryGenerator` patron coats of arms and regional Guild Assay Levies.
@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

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

	const SCHOOLS := [
		["Milanese School",   "Royal Arsenal of %s",             "crown", "quarterly"],
		["Nuremberg School",  "Imperial Fluted Armoury of %s",   "anvil", "chevron"],
		["Greenwich School",  "Crown Almain Armoury of %s",      "lion",  "per_pale"],
		["Augsburg School",   "Grand Tournament Forge of %s",    "eagle", "bend"],
	]

	arsenals.clear()
	for i in raw_setls.size():
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 8301 + i))
		var sname := String(sd.get("name", "Ironhold %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Ironhold %d" % (i + 1)
		var pop := maxi(60, int(sd.get("population", 260)))
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Crown Realm"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "forgefolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var sch: Array = SCHOOLS[i % SCHOOLS.size()]
		var patron_arms := HeraldryGenerator.generate_arms(
			world_seed,
			sid ^ (realm_id * 31 + i + 1),
			culture_id,
			{"charge": String(sch[2]), "division": String(sch[3])}
		)
		var tax_var := RealmRng.draw_int_range(world_seed, sid ^ realm_id, RealmRng.STREAM_POL_ADMIN, 831, i, 0, 300)
		var guild_tax_bp := 600 + tax_var    # 6.00% .. 9.00% Royal Arsenal Proofing & Assay Levy
		var pat_var := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_TRADE, 832, i, 0, 2200)
		var patronage_bp := 10000 + pat_var  # 100% .. 122% Royal Tournament Patronage Factor

		arsenals.append({
			"arsenal_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"arsenal_name": String(sch[1]) % sname,
			"armoury_school": String(sch[0]),
			"population": pop,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"guild_tax_bp": guild_tax_bp,
			"patronage_bp": patronage_bp,
			"patron_arms": patron_arms,
			"patron_blazon": String(patron_arms.get("blazon", "")),
			"patron_arms_digest": HeraldryGenerator.arms_digest(patron_arms),
			"delivered_piece_ids": [],
		})

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"arsenal_count": arsenals.size(),
	}
	return {
		"ok": true,
		"arsenal_count": arsenals.size(),
		"chronicle_state_hash": c_hash,
		"arsenals": arsenals.duplicate(true),
	}


# ===================================================================== 2. Billet Intake (`MiningFoundrySim`) & Water Trip-Hammer (`HydropowerMillsSim`)

@warning_ignore("integer_division")
func forge_billet_plate(
	player_slot: int,
	arsenal_index: int,
	armour_tier: String,
	billet_grade: String,
	use_trip_hammer: bool,
	mining_sim: MiningFoundrySim = null,
	mills_sim: HydropowerMillsSim = null,
	mill_facility_id: int = 0,
	weather_sim: WeatherClimateSim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if arsenals.is_empty():
		return {"ok": false, "error": "chronicle_not_bound"}
	if arsenal_index < 0 or arsenal_index >= arsenals.size():
		return {"ok": false, "error": "invalid_arsenal_index"}

	var tier := armour_tier.strip_edges().to_lower()
	if not ARMOUR_TIER_SPECS.has(tier):
		return {"ok": false, "error": "unknown_armour_tier"}
	var grade := billet_grade.strip_edges().to_lower()
	if not BILLET_SPECS.has(grade):
		return {"ok": false, "error": "unknown_billet_grade"}

	var spec: Dictionary = ARMOUR_TIER_SPECS[tier]
	var bspec: Dictionary = BILLET_SPECS[grade]
	var st: Dictionary = slots[player_slot]
	var ars: Dictionary = arsenals[arsenal_index]

	# 1. Live `MiningFoundrySim` Crucible-Steel Billet Intake!
	var billet_source := "market_stock"
	var billet_bullion_id := 0
	var billet_purity_bp := int(bspec["base_purity_bp"])
	var billet_surcharge := int(bspec["billet_surcharge_cp"])
	if mining_sim != null and grade == "crucible_steel":
		var b_ids := _sorted_int_keys(mining_sim.bullion_ledger)
		for bid: int in b_ids:
			var bhex := RealmRng.to_hex64(bid)
			if consumed_bullion_ids.has(bhex):
				continue
			var brec: Dictionary = mining_sim.bullion_ledger[bid]
			if int(brec.get("owner_slot", -1)) != player_slot:
				continue
			var pkind := String(brec.get("product_kind", ""))
			if pkind == "crucible_steel_billet" or pkind == "meteoric_steel_billet":
				billet_source = "mining_foundry_sim"
				billet_bullion_id = bid
				billet_purity_bp = clampi(int(brec.get("assay_purity_bp", 9000)), 7500, 9950)
				billet_surcharge = 0  # Own smelted crucible billet saves vendor billet surcharge!
				consumed_bullion_ids[bhex] = true
				break

	var total_cost_cp := int(spec["forge_cost_cp"]) + billet_surcharge
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost_cp, "available_cp": int(st["coin_cp"])}

	# 2. Live `HydropowerMillsSim` Water-Driven Trip-Hammer Torque Boost (`+3000 bp` speed & grain uniformity!)
	var trip_hammer_active := false
	var trip_hammer_stalled := false
	var mill_source := "hand_hammer"
	var mill_torque_nm_bp := 0
	var mill_flow_ls := 0
	if use_trip_hammer:
		if mills_sim != null and mill_facility_id != 0 and mills_sim.facilities.has(mill_facility_id):
			var tel := mills_sim.compute_facility_telemetry(mill_facility_id, weather_sim)
			if bool(tel.get("ok", false)):
				mill_torque_nm_bp = int(tel.get("torque_nm_bp", 0))
				mill_flow_ls = int(tel.get("flow_ls", 0))
				var stalled := bool(tel.get("insufficient_flow", false)) or bool(tel.get("freeze_risk", false)) or (mill_torque_nm_bp < TRIP_HAMMER_MIN_TORQUE_BP)
				if not stalled:
					trip_hammer_active = true
					mill_source = "hydropower_mills_sim"
				else:
					trip_hammer_stalled = true
					mill_source = "hydropower_stalled_hand_fallback"
		else:
			# Royal Arsenal integrated mill-race waterwheel trip-hammer
			trip_hammer_active = true
			mill_source = "arsenal_waterwheel"
			mill_torque_nm_bp = 19800
			mill_flow_ls = 960

	var forging_speed_bp := BPS_MAX + (TRIP_HAMMER_SPEED_BONUS_BP if trip_hammer_active else 0)
	var base_grain_bp := 6600 if grade == "crucible_steel" else (5800 if grade == "bloom_iron" else 4600)
	var grain_uniformity_bp := clampi(base_grain_bp + (TRIP_HAMMER_GRAIN_BONUS_BP if trip_hammer_active else 0), 4000, 9900)
	var forge_ticks := (480 * BPS_MAX) / forging_speed_bp

	# Pay forge fuel/material cost -> vendor sink (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -total_cost_cp)

	current_tick += forge_ticks
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var a_sid := int(ars["chronicle_settlement_id"])
	var pid := _alloc_piece_id(player_slot, a_sid)
	var rec := {
		"piece_id": pid,
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"arsenal_index": arsenal_index,
		"chronicle_settlement_id": a_sid,
		"settlement_name": String(ars["settlement_name"]),
		"arsenal_name": String(ars["arsenal_name"]),
		"armoury_school": String(ars["armoury_school"]),
		"armour_tier": tier,
		"tier_label": String(spec["label"]),
		"assembly_id": String(spec["assembly_id"]),
		"forge_base": String(spec["forge_base"]),
		"m9_construction": String(spec["m9_construction"]),
		"billet_grade": grade,
		"billet_source": billet_source,
		"billet_bullion_id": billet_bullion_id,
		"carbon_bp": int(bspec["carbon_bp"]),
		"purity_bp": billet_purity_bp,
		"trip_hammer_active": trip_hammer_active,
		"trip_hammer_stalled": trip_hammer_stalled,
		"mill_source": mill_source,
		"mill_torque_nm_bp": mill_torque_nm_bp,
		"mill_flow_ls": mill_flow_ls,
		"forging_speed_bp": forging_speed_bp,
		"grain_uniformity_bp": grain_uniformity_bp,
		"plate_thickness_mm_d": int(spec["plate_thickness_mm_d"]),
		"flute_deflect_j_bp": int(spec["flute_deflect_j_bp"]),
		"forge_ticks": forge_ticks,
		"forge_cost_cp": total_cost_cp,
		# Heat-treatment / Metallurgy state
		"heat_treated": false,
		"austenitize_temp_dc": 0,
		"quench_medium": "",
		"temper_temp_dc": 0,
		"hrc_bp": 2200,
		"toughness_bp": 5400,
		"heat_status": "as_forged_blank",
		"cracked": false,
		"matter_peak_temp_dc": 0,
		"matter_steam_cells": 0,
		"matter_shock_dc": 0,
		# Ballistic Proof-Testing state
		"proof_tested": false,
		"proof_status": "untested",
		"proof_tier": "",
		"proof_energy_j_bp": 0,
		"stopping_energy_j_bp": 0,
		"proof_dent_mm_d": 0,
		"proof_mark_code": "",
		"proof_value_bonus_bp": 0,
		"pierce_mitigation_bp": 0,
		"pierce_mitigation_upgrade_bp": 0,
		# Etching, Fire-Gilding, Heraldry & $i64 ItemLedger Promotion state
		"acid_etched": false,
		"fire_gilded": false,
		"blued_channels": false,
		"finish_bonus_bp": 0,
		"heraldry_blazon": "",
		"heraldry_digest": "",
		"ledger_item_id": 0,
		"poleaxe_id": 0,
		"poleaxe_ledger_item_id": 0,
		"item_quality": 0,
		"promoted": false,
		# Royal Contract & CraftGuildSim Hallmark state
		"delivered": false,
		"contract_id": 0,
		"contract_net_cp": 0,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"forged_tick": current_tick,
		"forged_year": current_year,
	}

	pieces[pid] = rec
	(st["owned_piece_ids"] as Array).append(pid)
	st["command_seq"] = int(st["command_seq"]) + 1

	_push_armoury_notice(player_slot, "deed.Build", a_sid,
		"Forged %s blank from %s (%s, speed %d.%02d%%, grain %d.%02d%%)." % [
			String(spec["label"]), grade, mill_source,
			forging_speed_bp / 100, forging_speed_bp % 100,
			grain_uniformity_bp / 100, grain_uniformity_bp % 100,
		], 0.65, false)
	_log_command(player_slot, &"armoury_forge_billet_plate", pid,
		"Forged %s (%s, hammer=%s, speed=%d bp, grain=%d bp)" % [tier, grade, str(trip_hammer_active), forging_speed_bp, grain_uniformity_bp])

	return {
		"ok": true,
		"piece_id": pid,
		"cost_cp": total_cost_cp,
		"billet_source": billet_source,
		"billet_bullion_id": billet_bullion_id,
		"trip_hammer_active": trip_hammer_active,
		"trip_hammer_stalled": trip_hammer_stalled,
		"mill_source": mill_source,
		"mill_torque_nm_bp": mill_torque_nm_bp,
		"forging_speed_bp": forging_speed_bp,
		"grain_uniformity_bp": grain_uniformity_bp,
		"forge_ticks": forge_ticks,
		"piece": rec.duplicate(true),
	}


# ===================================================================== 3. Live C++ MatterSim Austenitizing, Oil-vs-Water Quench & Tempering

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Pure fixed-point Steel Quench & Temper Metallurgy Curve Sampler (`100°C..420°C` temper) for UI Charts!
## Shows exact `240°C` Straw-Temper sweet spot (`54.0 HRC`, `94%` spring toughness, `2%` crack risk)
## versus untempered martensite (`62 HRC`, brittle!) and `960°C` cold-water shock (`quench_crack_ruined`!).
@warning_ignore("integer_division")
static func sample_quench_temper_curve() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t_c in range(100, 421, 20):
		var t_dc := t_c * 10
		# Warm Linseed Oil Quench from 860°C: hardness drops smoothly from 61 HRC (100°C) -> 54 HRC (240°C) -> 41 HRC (420°C)
		var oil_hrc_bp := clampi(6100 - ((t_c - 100) * 62) / 10, 3800, 6200)
		if t_c == 240:
			oil_hrc_bp = TARGET_SPRING_HRC_BP
		var dist_240 := absi(t_c - 240)
		var oil_tough_bp := clampi(9400 - dist_240 * 22, 3400, 9600)
		if t_c < 180:
			oil_tough_bp = clampi(3400 + (t_c - 100) * 40, 3200, 6800)
		var oil_crack_bp := 200 if (t_c >= 220 and t_c <= 280) else (clampi(3200 - (t_c - 100) * 28, 300, 3400) if t_c < 220 else 300)
		# Overheated 960°C Cold-Water Plunge: catastrophic martensite micro-cracking across the entire curve!
		var water_hrc_bp := clampi(6500 - ((t_c - 100) * 45) / 10, 4800, 6600)
		var water_crack_bp := clampi(9400 - (t_c - 100) * 6, 7200, 9600)
		var colour := "untempered_silver"
		if t_c >= 220 and t_c <= 260:
			colour = "straw_spring_54hrc"
		elif t_c > 260 and t_c <= 320:
			colour = "royal_blue_300c"
		elif t_c > 320:
			colour = "soft_grey_annealed"
		out.append({
			"temper_c": t_c,
			"temper_dc": t_dc,
			"oil_hrc_bp": oil_hrc_bp,
			"oil_toughness_bp": oil_tough_bp,
			"oil_crack_risk_bp": oil_crack_bp,
			"water_hrc_bp": water_hrc_bp,
			"water_crack_risk_bp": water_crack_bp,
			"temper_colour": colour,
		})
	return out


## Runs a LIVE C++ `MatterSim` Austenitizing Hearth & Oil-vs-Water Quench Trough Probe!
##   - Builds refractory `stone` forge chamber + quench tank holding real `steel` breastplate blank.
##   - Heats the steel blank to `austenitize_temp_dc / 10.0` °C in live C++ `MatterSim`.
##   - Quenches in either:
##       * `warm_linseed_oil`: preheated `75°C` `lamp_oil` bath -> smooth controlled cooling,
##         `0` violent water-steam cells, gentle thermal gradient -> tough `54 HRC` spring steel!
##       * `cold_water`: `15°C` `water` plunge from `>= 920°C` -> violent live C++ `MatterSim`
##         `steam` explosion (`steam_cells > 0`) & severe thermal shock (`> 500°C`) -> `quench_crack_ruined`!
##       * `air_cool`: ambient air cooling (`0` steam, gentle cooling -> low hardness).
@warning_ignore("integer_division")
static func run_steel_quench_matter_probe(
	austenitize_temp_dc: int,
	quench_medium: String,
	temper_temp_dc: int,
	carbon_bp: int
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(16, 10, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	# Local armoury quench tank calibration (purely local to this MatterSim probe):
	if reg.rows.has("stone"):
		(reg.rows["stone"] as Dictionary)["melt"] = 1480.0
	if reg.rows.has("lamp_oil"):
		var lo: Dictionary = reg.rows["lamp_oil"]
		lo["ignite"] = 980.0
		lo["boil"] = 1150.0
		lo["heat_capacity"] = 2.0
		lo["conductivity"] = 0.22

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 22.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 16)
	msim.call(&"set_focus", Vector3(8.0, 5.0, 5.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_steel := int(mids.get("steel", mids.get("iron", 7)))
	var id_oil := int(mids.get("lamp_oil", 0))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))
	var id_fire := int(mids.get("fire", 15))

	# Stone Quench Tank & Insulated Floor (x = 1..14, y = 0..5, z = 2..7)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(15, 1, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 2), Vector3i(14, 5, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 7), Vector3i(14, 5, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 3), Vector3i(1, 5, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(14, 2, 3), Vector3i(14, 5, 6), id_stone, true)

	# Steel Breastplate Blank (`x = 5..10, y = 3..4, z = 4..5`) heated to `austenitize_temp_dc / 10.0` °C!
	var aust_c := clampf(float(austenitize_temp_dc) / 10.0, 200.0, 1250.0)
	msim.call(&"paint_box", Vector3i(5, 3, 4), Vector3i(10, 4, 5), id_steel, true)
	if austenitize_temp_dc >= MIN_AUSTENITIZE_DC:
		msim.call(&"paint_box", Vector3i(6, 5, 4), Vector3i(9, 5, 5), id_fire, false)
	for x in range(5, 11):
		for y in range(3, 5):
			for z in range(4, 6):
				msim.call(&"set_temperature", Vector3i(x, y, z), aust_c)

	# Phase A: Austenitizing Soak (6 ticks)
	var peak_c := aust_c
	for _s in range(6):
		for x in range(5, 11):
			for y in range(3, 5):
				for z in range(4, 6):
					msim.call(&"set_temperature", Vector3i(x, y, z), aust_c)
		msim.call(&"step", 0.05)
		for x in range(5, 11):
			for y in range(3, 5):
				for z in range(4, 6):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc) and tc > peak_c:
						peak_c = tc

	# Clear hearth flames & plunge steel blank into selected Quench Medium!
	msim.call(&"paint_box", Vector3i(2, 5, 3), Vector3i(13, 6, 6), 0, true)
	var qm := quench_medium.strip_edges().to_lower()
	var bath_start_c := 75.0
	if qm == "warm_linseed_oil":
		bath_start_c = 75.0
		var liq_id := id_oil if id_oil > 0 else id_stone
		for x in range(3, 13):
			for y in range(2, 6):
				for z in range(3, 7):
					if x >= 5 and x <= 10 and y >= 3 and y <= 4 and z >= 4 and z <= 5:
						continue
					if liq_id != id_stone:
						msim.call(&"set_cell", Vector3i(x, y, z), liq_id, false)
					msim.call(&"set_temperature", Vector3i(x, y, z), bath_start_c)
	elif qm == "cold_water":
		bath_start_c = 15.0
		for x in range(3, 13):
			for y in range(2, 6):
				for z in range(3, 7):
					if x >= 5 and x <= 10 and y >= 3 and y <= 4 and z >= 4 and z <= 5:
						continue
					msim.call(&"set_cell", Vector3i(x, y, z), id_water, false)
					# Boundary film touching superheated steel flashes near boiling while outer bath is cold 15°C!
					var touches_steel := (x >= 4 and x <= 11 and y >= 2 and y <= 5 and z >= 3 and z <= 6)
					msim.call(&"set_temperature", Vector3i(x, y, z), 96.0 if touches_steel else bath_start_c)
	else:
		bath_start_c = 24.0

	# Phase B: Live Quench Cooling & Thermal Shock Measurement (12 ticks)
	var steam_cells := 0
	var post_min_c := peak_c
	var post_max_c := 0.0
	for _q in range(12):
		msim.call(&"step", 0.05)
		var q_steam := 0
		var s_min := 9999.0
		var s_max := 0.0
		for x in range(2, 14):
			for y in range(2, 10):
				for z in range(2, 8):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_steam:
						q_steam += 1
					if x >= 5 and x <= 10 and y >= 3 and y <= 4 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc):
							if tc < s_min:
								s_min = tc
							if tc > s_max:
								s_max = tc
		if q_steam > steam_cells:
			steam_cells = q_steam
		if s_min < post_min_c:
			post_min_c = s_min
		if s_max > post_max_c:
			post_max_c = s_max

	var peak_dc := int(round(peak_c * 10.0))
	var raw_drop_dc := maxi(0, int(round((peak_c - post_min_c) * 10.0)))
	var bath_gradient_dc := maxi(0, austenitize_temp_dc - int(round(bath_start_c * 10.0)))
	# Effective quench thermal shock combines measured C++ MatterSim drop + quench medium severity!
	var shock_dc := raw_drop_dc
	if qm == "cold_water":
		shock_dc = maxi(raw_drop_dc, (bath_gradient_dc * 68) / 100)
	elif qm == "warm_linseed_oil":
		shock_dc = mini(maxi(raw_drop_dc, 1800), 3400)
	else:
		shock_dc = mini(raw_drop_dc, 1200)

	var is_underheated := austenitize_temp_dc < MIN_AUSTENITIZE_DC
	var is_water_shock_cracked := (qm == "cold_water") and (austenitize_temp_dc >= OVERHEAT_SHOCK_DC) and (carbon_bp >= 5500) and (steam_cells > 0)
	var is_spring_sound := (not is_underheated) and (not is_water_shock_cracked) \
		and (austenitize_temp_dc >= IDEAL_AUSTENITIZE_LO_DC and austenitize_temp_dc <= IDEAL_AUSTENITIZE_HI_DC) \
		and (qm == "warm_linseed_oil") \
		and (temper_temp_dc >= IDEAL_TEMPER_LO_DC and temper_temp_dc <= IDEAL_TEMPER_HI_DC) \
		and (steam_cells == 0)

	return {
		"ok": true,
		"austenitize_temp_dc": austenitize_temp_dc,
		"quench_medium": qm,
		"temper_temp_dc": temper_temp_dc,
		"peak_temp_dc": peak_dc,
		"post_quench_min_dc": int(round(post_min_c * 10.0)),
		"thermal_shock_delta_dc": shock_dc,
		"steam_cells": steam_cells,
		"is_underheated": is_underheated,
		"is_water_shock_cracked": is_water_shock_cracked,
		"is_spring_sound": is_spring_sound,
	}


## Executes Austenitizing, Oil-vs-Water Quenching & Straw-Tempering on a forged plate blank via live C++ `MatterSim`!
@warning_ignore("integer_division")
func heat_treat_quench(
	player_slot: int,
	piece_id: int,
	austenitize_temp_dc: int,
	quench_medium: String,
	temper_temp_dc: int,
	ledger: ItemLedger = null,
	run_live_matter: bool = true
) -> Dictionary:
	var auth := _require_piece_owner(player_slot, piece_id)
	if not bool(auth["ok"]):
		return auth
	var qm := quench_medium.strip_edges().to_lower()
	if not (qm in VALID_QUENCH_MEDIA):
		return {"ok": false, "error": "invalid_quench_medium"}
	if austenitize_temp_dc < 2000 or austenitize_temp_dc > 13000:
		return {"ok": false, "error": "invalid_austenitize_temp"}
	if temper_temp_dc < 0 or temper_temp_dc > 5500:
		return {"ok": false, "error": "invalid_temper_temp"}

	var p: Dictionary = pieces[piece_id]
	if bool(p["cracked"]):
		return {"ok": false, "error": "piece_already_ruined"}
	var st: Dictionary = slots[player_slot]
	var c_bp := int(p["carbon_bp"])
	var a_sid := int(p["chronicle_settlement_id"])

	var probe := {}
	if run_live_matter:
		probe = run_steel_quench_matter_probe(austenitize_temp_dc, qm, temper_temp_dc, c_bp)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var syn_steam := 18 if (qm == "cold_water" and austenitize_temp_dc >= OVERHEAT_SHOCK_DC) else 0
		probe = {
			"ok": true,
			"austenitize_temp_dc": austenitize_temp_dc,
			"quench_medium": qm,
			"temper_temp_dc": temper_temp_dc,
			"peak_temp_dc": austenitize_temp_dc,
			"thermal_shock_delta_dc": 6400 if syn_steam > 0 else 2200,
			"steam_cells": syn_steam,
			"is_underheated": austenitize_temp_dc < MIN_AUSTENITIZE_DC,
			"is_water_shock_cracked": syn_steam > 0 and c_bp >= 5500,
			"is_spring_sound": (austenitize_temp_dc >= IDEAL_AUSTENITIZE_LO_DC and austenitize_temp_dc <= IDEAL_AUSTENITIZE_HI_DC and qm == "warm_linseed_oil" and temper_temp_dc >= IDEAL_TEMPER_LO_DC and temper_temp_dc <= IDEAL_TEMPER_HI_DC),
		}

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	p["heat_treated"] = true
	p["austenitize_temp_dc"] = austenitize_temp_dc
	p["quench_medium"] = qm
	p["temper_temp_dc"] = temper_temp_dc
	p["matter_peak_temp_dc"] = int(probe.get("peak_temp_dc", austenitize_temp_dc))
	p["matter_steam_cells"] = int(probe.get("steam_cells", 0))
	p["matter_shock_dc"] = int(probe.get("thermal_shock_delta_dc", 0))

	# Case 1: Cold Forge (< 700°C) -> `underheated_unhardened`!
	if austenitize_temp_dc < MIN_AUSTENITIZE_DC:
		p["hrc_bp"] = clampi(1800 + (c_bp / 14), 1800, 2400)
		p["toughness_bp"] = 5800
		p["cracked"] = false
		p["heat_status"] = "underheated_unhardened"
		_record_incident(player_slot, piece_id, "underheated_unhardened", austenitize_temp_dc,
			"Cold forge (%d.%d°C < 700°C): %s failed to austenitize (%d.%02d HRC)." % [
				austenitize_temp_dc / 10, absi(austenitize_temp_dc % 10), String(p["tier_label"]),
				int(p["hrc_bp"]) / 100, int(p["hrc_bp"]) % 100
			])
		_log_command(player_slot, &"armoury_heat_treat_quench", piece_id,
			"UNDERHEATED %d.%d°C -> %d hrc_bp" % [austenitize_temp_dc / 10, absi(austenitize_temp_dc % 10), int(p["hrc_bp"])])
		return {
			"ok": false,
			"error": "underheated_unhardened",
			"piece_id": piece_id,
			"heat_status": "underheated_unhardened",
			"hrc_bp": int(p["hrc_bp"]),
			"toughness_bp": int(p["toughness_bp"]),
			"cracked": false,
			"matter_probe": probe,
			"piece": p.duplicate(true),
		}

	# Case 2: Overheated Cold-Water Plunge (>= 920°C high-carbon steel in cold water) -> `quench_crack_ruined`!
	if bool(probe.get("is_water_shock_cracked", false)):
		p["hrc_bp"] = 6400
		p["toughness_bp"] = 1200
		p["cracked"] = true
		p["heat_status"] = "quench_crack_ruined"
		p["proof_status"] = "quench_crack_ruined"
		st["quench_cracks_count"] = int(st["quench_cracks_count"]) + 1
		# Recover scrap value cleanly (`0 cp` drift!)
		st["coin_cp"] = int(st["coin_cp"]) + ARMOUR_SCRAP_RECOVERY_CP
		st["scrap_recovery_cp"] = int(st["scrap_recovery_cp"]) + ARMOUR_SCRAP_RECOVERY_CP
		total_scrap_recovery_cp += ARMOUR_SCRAP_RECOVERY_CP
		_sync_ledger_coin_delta(ledger, player_slot, ARMOUR_SCRAP_RECOVERY_CP)

		var cmsg := "QUENCH CRACK RUINED! Plunging %d.%d°C high-carbon %s into cold water triggered %d MatterSim steam cells & shattered the breastplate (+%d cp scrap)." % [
			austenitize_temp_dc / 10, absi(austenitize_temp_dc % 10), String(p["tier_label"]),
			int(probe["steam_cells"]), ARMOUR_SCRAP_RECOVERY_CP
		]
		_push_armoury_notice(player_slot, "deed.Accuse", a_sid, cmsg, 0.88, true)
		_record_incident(player_slot, piece_id, "quench_crack_ruined", int(probe["steam_cells"]), cmsg)
		_log_command(player_slot, &"armoury_heat_treat_quench", piece_id,
			"QUENCH_CRACK_RUINED %d.%d°C cold_water steam=%d" % [austenitize_temp_dc / 10, absi(austenitize_temp_dc % 10), int(probe["steam_cells"])])
		return {
			"ok": false,
			"error": "quench_crack_ruined",
			"piece_id": piece_id,
			"heat_status": "quench_crack_ruined",
			"hrc_bp": int(p["hrc_bp"]),
			"toughness_bp": int(p["toughness_bp"]),
			"cracked": true,
			"scrap_recovered_cp": ARMOUR_SCRAP_RECOVERY_CP,
			"matter_probe": probe,
			"piece": p.duplicate(true),
		}

	# Case 3: Warm Linseed Oil Quench (`840..880°C`) + Straw-Tempering (`220..260°C`, ideal `240°C`) -> `54 HRC` Spring Toughness!
	var hrc_bp := 3200
	var tough_bp := 6200
	var hstatus := "normalized_soft"
	if qm == "warm_linseed_oil":
		if c_bp >= 6000 and austenitize_temp_dc >= IDEAL_AUSTENITIZE_LO_DC and austenitize_temp_dc <= IDEAL_AUSTENITIZE_HI_DC:
			if temper_temp_dc >= IDEAL_TEMPER_LO_DC and temper_temp_dc <= IDEAL_TEMPER_HI_DC:
				# Exact 54.00 HRC (`5400 hrc_bp`) at textbook 240°C straw-temper!
				var t_dev := (temper_temp_dc - IDEAL_TEMPER_DC) / 4
				hrc_bp = clampi(TARGET_SPRING_HRC_BP - t_dev, 5250, 5550)
				tough_bp = clampi(9400 - absi(temper_temp_dc - IDEAL_TEMPER_DC) / 2, 8800, 9600)
				hstatus = "spring_tempered_sound"
			elif temper_temp_dc < 1600:
				hrc_bp = 6100
				tough_bp = 3600
				hstatus = "untempered_brittle"
			else:
				hrc_bp = clampi(5400 - ((temper_temp_dc - IDEAL_TEMPER_DC) * 5) / 10, 3900, 5800)
				tough_bp = 8200
				hstatus = "overtempered_soft"
		else:
			# Low-carbon bog/bloom iron in oil cannot achieve spring-steel hardness
			hrc_bp = clampi(2400 + (c_bp / 4), 2600, 4000)
			tough_bp = 6600
			hstatus = "low_carbon_soft"
	elif qm == "cold_water":
		# Lower-temp water quench (< 920°C) or low-carbon iron: survives without shattering, moderate/brittle
		hrc_bp = clampi(3000 + (c_bp / 3) - (temper_temp_dc / 8), 2800, 5600)
		tough_bp = 5200 if c_bp >= 6000 else 6000
		hstatus = "water_quenched_hard" if c_bp >= 6000 else "low_carbon_soft"
	else:
		# Air cooled -> soft pearlitic normalized plate
		hrc_bp = clampi(2500 + (c_bp / 6), 2600, 3600)
		tough_bp = 7200
		hstatus = "air_normalized_soft"

	p["hrc_bp"] = hrc_bp
	p["toughness_bp"] = tough_bp
	p["cracked"] = false
	p["heat_status"] = hstatus

	_push_armoury_notice(player_slot, "deed.Build", a_sid,
		"Heat-treated %s (%d.%d°C %s + %d.%d°C temper -> %d.%02d HRC, %s, 0 cracks)." % [
			String(p["tier_label"]), austenitize_temp_dc / 10, absi(austenitize_temp_dc % 10), qm,
			temper_temp_dc / 10, absi(temper_temp_dc % 10), hrc_bp / 100, hrc_bp % 100, hstatus
		], 0.72, false)
	_log_command(player_slot, &"armoury_heat_treat_quench", piece_id,
		"Heat-treated %s: %d hrc_bp, tough=%d bp, status=%s" % [qm, hrc_bp, tough_bp, hstatus])

	return {
		"ok": true,
		"piece_id": piece_id,
		"heat_status": hstatus,
		"hrc_bp": hrc_bp,
		"toughness_bp": tough_bp,
		"cracked": false,
		"matter_probe": probe,
		"piece": p.duplicate(true),
	}


# ===================================================================== 4. Live M9ArmourMaterials & M9DirectionalCombat Ballistic Proof-Testing

## Pure fixed-point Windlass Crossbow Ballistic Proof Curve Sampler (`60 J .. 180 J`) for Panel 4 Chart!
@warning_ignore("integer_division")
static func sample_ballistic_proof_curve() -> Array[Dictionary]:
	# Reference stopping thresholds (J_bp):
	#   royal_gilt_garniture (54 HRC, fluted, trip-hammer): ~186 J
	#   fluted_gothic_steel  (54 HRC, fluted, trip-hammer): ~170 J
	#   riveted_maille       (50 HRC steel maille):         ~104 J
	#   munitions_iron       (bog_iron, 26 HRC):             ~82 J
	#   quench_crack_ruined  (960°C cold-water cracked):     ~52 J
	var out: Array[Dictionary] = []
	for j in range(60, 181, 15):
		var j_bp := j * 100
		out.append({
			"energy_j": j,
			"energy_j_bp": j_bp,
			"royal_gilt_margin_bp": clampi(18600 - j_bp, -8000, 14000),
			"fluted_gothic_margin_bp": clampi(17000 - j_bp, -8000, 14000),
			"riveted_maille_margin_bp": clampi(10400 - j_bp, -8000, 14000),
			"munitions_bog_margin_bp": clampi(8200 - j_bp, -8000, 14000),
			"quench_cracked_margin_bp": clampi(5200 - j_bp, -8000, 14000),
		})
	return out


## Fires a calibrated Windlass Crossbow steel bodkin quarrel (`90 J` or `140 J`) at the breastplate
## via live `M9ArmourMaterials` (+ optional `M9DirectionalCombat`)!
##   - Spring-tempered Gothic steel deflects `140 J` -> `proof_mark_stamped` (visible dent + Guild
##     double-crown stamp, `+2200 bp` value & `+1800 bp` piercing mitigation upgrade!).
##   - Cheap bog-iron, underheated, or quench-cracked plate punctures -> `failed_proof_punctured`,
##     rejected from Royal Arsenal & fined (`GUILD_PROOF_FRAUD_FINE_CP`)!
@warning_ignore("integer_division")
func ballistic_proof_test(
	player_slot: int,
	piece_id: int,
	proof_tier: String,
	bolt_energy_j_bp: int,
	armour_sys: M9ArmourMaterials = null,
	combat_sim: M9DirectionalCombat = null,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_piece_owner(player_slot, piece_id)
	if not bool(auth["ok"]):
		return auth
	var ptier := proof_tier.strip_edges().to_lower()
	if not (ptier in VALID_PROOF_TIERS):
		return {"ok": false, "error": "invalid_proof_tier"}
	if bolt_energy_j_bp < 5000 or bolt_energy_j_bp > 22000:
		return {"ok": false, "error": "invalid_bolt_energy"}

	var p: Dictionary = pieces[piece_id]
	var st: Dictionary = slots[player_slot]
	var a_sid := int(p["chronicle_settlement_id"])
	var bspec: Dictionary = BILLET_SPECS[String(p["billet_grade"])]

	# 1. Live `M9ArmourMaterials` Ballistic Bodkin Piercing Resolution!
	var am: M9ArmourMaterials = armour_sys if armour_sys != null else M9ArmourMaterials.new()
	var test_slot := clampi(200 + (player_slot % 40), 0, MAX_SLOT)
	if not am.has_slot(test_slot):
		am.register_slot(test_slot)

	var mat_alias := String(bspec["m9_material"])
	var con_id := String(p["m9_construction"])
	var m9_cond := 1.0
	if bool(p["cracked"]):
		m9_cond = 0.28
	elif String(p["heat_status"]) == "underheated_unhardened" or String(p["heat_status"]) == "as_forged_blank":
		m9_cond = 0.62
	elif String(p["heat_status"]) == "untempered_brittle":
		m9_cond = 0.72
	elif String(p["heat_status"]) == "spring_tempered_sound":
		m9_cond = 1.0

	var eq_r := am.equip_piece(test_slot, "torso", con_id, mat_alias, {"coverage": 0.96, "condition": m9_cond})
	var raw_pierce := (float(bolt_energy_j_bp) / 100.0) * 0.34   # 140 J -> 47.6 pierce
	var raw_crush := (float(bolt_energy_j_bp) / 100.0) * 0.11    # 140 J -> 15.4 crush
	var bolt_ap := 0.38 if ptier == "arbalest_140j" else 0.26
	var hit_r := am.mitigate_physical(test_slot, "torso", {"pierce": raw_pierce, "crush": raw_crush}, bolt_ap, true)
	var p_dict: Dictionary = (hit_r.get("by_type", {}) as Dictionary).get("pierce", {})
	var m9_pierce_red_bp := clampi(int(round(float(p_dict.get("reduction", 0.3)) * 10000.0)), 0, 9500)
	var m9_final_dmg_bp := int(round(float(hit_r.get("final_damage", 20.0)) * 100.0))

	# 2. Pure Fixed-Point Stopping Energy (`stopping_energy_j_bp`, 100 = 1.00 J)
	# Derived from live M9ArmourMaterials piercing reduction + HRC + spring toughness + trip-hammer grain + Gothic fluting!
	var hrc_bp := int(p["hrc_bp"])
	var tough_bp := int(p["toughness_bp"])
	var grain_bp := int(p["grain_uniformity_bp"])
	var flute_j_bp := int(p["flute_deflect_j_bp"])
	var thick_mm_d := int(p["plate_thickness_mm_d"])

	# Effective metallurgical toughness factor (peaks cleanly at 54 HRC + 94% spring toughness!)
	var hrc_eff := clampi(hrc_bp, 1800, 5600)
	var met_factor_bp := (hrc_eff * tough_bp) / 5000     # ~10150 bp at 54 HRC & 9400 tough; ~2400 bp at 22 HRC!
	var base_stop_j_bp := (m9_pierce_red_bp * thick_mm_d) / 8   # Live M9 pierce reduction x plate thickness -> realistic Joules!
	var stopping_j_bp := (base_stop_j_bp * (5500 + met_factor_bp / 2)) / BPS_MAX
	stopping_j_bp = (stopping_j_bp * (7200 + (grain_bp * 35) / 100)) / BPS_MAX
	stopping_j_bp += flute_j_bp
	if bool(p["cracked"]):
		stopping_j_bp = (stopping_j_bp * 3200) / BPS_MAX   # Cracked brittle plate shatters on impact!
	elif String(p["heat_status"]) == "untempered_brittle":
		stopping_j_bp = (stopping_j_bp * 5800) / BPS_MAX

	# Optional Live `M9DirectionalCombat` Polearm/Thrust Structural Check
	var combat_check := {}
	if combat_sim != null:
		var atk_s := clampi(210 + (player_slot % 30), 0, MAX_SLOT)
		var def_s := test_slot
		if not combat_sim.has_slot(atk_s):
			combat_sim.register_slot(atk_s, {"weapon_id": "wpn.polearm.halberd", "stance": "press"})
		else:
			combat_sim.set_weapon(atk_s, "wpn.polearm.halberd")
			combat_sim.set_stamina(atk_s, 100.0)
		if not combat_sim.has_slot(def_s):
			combat_sim.register_slot(def_s, {"weapon_id": "wpn.blade.long", "stance": "guard"})
		combat_sim.clear_guard(def_s)
		combat_sim.start_attack(atk_s, "THRUST", false)
		combat_check = combat_sim.resolve_strike(atk_s, def_s, am, test_slot, true)

	current_tick += 90
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var proof_id := _alloc_proof_id(player_slot, piece_id)
	p["proof_tested"] = true
	p["proof_tier"] = ptier
	p["proof_energy_j_bp"] = bolt_energy_j_bp
	p["stopping_energy_j_bp"] = stopping_j_bp

	var passed := (not bool(p["cracked"])) and (stopping_j_bp >= bolt_energy_j_bp)

	if passed:
		var stamp_code := "PM-DC-%04X" % (proof_id & 0xFFFF)
		var margin_j_bp := stopping_j_bp - bolt_energy_j_bp
		var dent_mm_d := clampi(28 - (margin_j_bp / 450), 8, 26)   # 0.8..2.6 mm certified proof dent!
		var upgraded_pierce_bp := mini(9400, m9_pierce_red_bp + PROOF_MARK_PIERCE_UPGRADE_BP)

		p["proof_status"] = "proof_mark_stamped"
		p["proof_dent_mm_d"] = dent_mm_d
		p["proof_mark_code"] = stamp_code
		p["proof_value_bonus_bp"] = PROOF_MARK_VALUE_BONUS_BP
		p["pierce_mitigation_bp"] = upgraded_pierce_bp
		p["pierce_mitigation_upgrade_bp"] = PROOF_MARK_PIERCE_UPGRADE_BP
		st["proof_passed_count"] = int(st["proof_passed_count"]) + 1
		st["royal_prestige"] = int(st["royal_prestige"]) + 45

		var pmsg := "PROOF MARK STAMPED (%s)! %s deflected a %d.%02d J windlass bodkin (stop %d.%02d J, dent %d.%dmm, +%d%% value & +%d%% pierce)." % [
			stamp_code, String(p["tier_label"]),
			bolt_energy_j_bp / 100, bolt_energy_j_bp % 100,
			stopping_j_bp / 100, stopping_j_bp % 100,
			dent_mm_d / 10, dent_mm_d % 10,
			PROOF_MARK_VALUE_BONUS_BP / 100, PROOF_MARK_PIERCE_UPGRADE_BP / 100
		]
		_push_armoury_notice(player_slot, "deed.Build", a_sid, pmsg, 0.88, true)
		proof_log.append({
			"seq": proof_log.size() + 1,
			"proof_id": proof_id,
			"piece_id": piece_id,
			"player_slot": player_slot,
			"proof_tier": ptier,
			"bolt_energy_j_bp": bolt_energy_j_bp,
			"stopping_energy_j_bp": stopping_j_bp,
			"status": "proof_mark_stamped",
			"proof_mark_code": stamp_code,
			"m9_pierce_red_bp": m9_pierce_red_bp,
			"upgraded_pierce_bp": upgraded_pierce_bp,
		})
		_log_command(player_slot, &"armoury_ballistic_proof_test", piece_id,
			"PASSED %s (%d J <= %d J, stamp=%s)" % [ptier, bolt_energy_j_bp / 100, stopping_j_bp / 100, stamp_code])

		return {
			"ok": true,
			"status": "proof_mark_stamped",
			"proof_id": proof_id,
			"piece_id": piece_id,
			"proof_mark_code": stamp_code,
			"proof_dent_mm_d": dent_mm_d,
			"bolt_energy_j_bp": bolt_energy_j_bp,
			"stopping_energy_j_bp": stopping_j_bp,
			"proof_value_bonus_bp": PROOF_MARK_VALUE_BONUS_BP,
			"m9_equip_ok": bool(eq_r.get("ok", false)),
			"m9_pierce_red_bp": m9_pierce_red_bp,
			"upgraded_pierce_bp": upgraded_pierce_bp,
			"pierce_mitigation_upgrade_bp": PROOF_MARK_PIERCE_UPGRADE_BP,
			"m9_final_damage_bp": m9_final_dmg_bp,
			"m9_combat_check": combat_check,
			"piece": p.duplicate(true),
		}

	# FAILED BALLISTIC PROOF -> `failed_proof_punctured` + Royal Arsenal Rejection + Guild Fraud/Censure Fine (`0 cp` drift!)
	p["proof_status"] = "failed_proof_punctured"
	p["proof_dent_mm_d"] = 99
	p["proof_mark_code"] = ""
	p["proof_value_bonus_bp"] = 0
	p["pierce_mitigation_bp"] = m9_pierce_red_bp
	p["pierce_mitigation_upgrade_bp"] = 0
	st["proof_failed_count"] = int(st["proof_failed_count"]) + 1

	var fine_cp := mini(GUILD_PROOF_FRAUD_FINE_CP, int(st["coin_cp"]))
	st["coin_cp"] = int(st["coin_cp"]) - fine_cp
	st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_cp
	guild_treasury_cp += fine_cp
	_sync_ledger_coin_delta(ledger, player_slot, -fine_cp)

	var fmsg := "FAILED PROOF — PUNCTURED! %d.%02d J bodkin quarrel pierced %s (%s, %s, stop %d.%02d J) — rejected by %s (-%d cp Guild censure)." % [
		bolt_energy_j_bp / 100, bolt_energy_j_bp % 100, String(p["tier_label"]),
		String(p["billet_grade"]), String(p["heat_status"]),
		stopping_j_bp / 100, stopping_j_bp % 100, String(p["arsenal_name"]), fine_cp
	]
	_push_armoury_notice(player_slot, "deed.Accuse", a_sid, fmsg, 0.92, true)
	_record_incident(player_slot, piece_id, "failed_proof_punctured", stopping_j_bp, fmsg)
	proof_log.append({
		"seq": proof_log.size() + 1,
		"proof_id": proof_id,
		"piece_id": piece_id,
		"player_slot": player_slot,
		"proof_tier": ptier,
		"bolt_energy_j_bp": bolt_energy_j_bp,
		"stopping_energy_j_bp": stopping_j_bp,
		"status": "failed_proof_punctured",
		"proof_mark_code": "",
		"m9_pierce_red_bp": m9_pierce_red_bp,
		"fine_cp": fine_cp,
	})
	_log_command(player_slot, &"armoury_ballistic_proof_test", piece_id,
		"FAILED_PROOF_PUNCTURED (%d J > %d J, fine=%d cp)" % [bolt_energy_j_bp / 100, stopping_j_bp / 100, fine_cp])

	return {
		"ok": false,
		"error": "failed_proof_punctured",
		"status": "failed_proof_punctured",
		"proof_id": proof_id,
		"piece_id": piece_id,
		"bolt_energy_j_bp": bolt_energy_j_bp,
		"stopping_energy_j_bp": stopping_j_bp,
		"m9_pierce_red_bp": m9_pierce_red_bp,
		"m9_final_damage_bp": m9_final_dmg_bp,
		"guild_fine_cp": fine_cp,
		"piece": p.duplicate(true),
	}


# ===================================================================== 5. Acid-Etched Fire-Gilding, Live Heraldry & `$i64` ItemLedger Promotion

@warning_ignore("integer_division")
func etch_gild_and_heraldry(
	player_slot: int,
	piece_id: int,
	acid_etch: bool,
	fire_gild: bool,
	blued_channels: bool,
	forge_poleaxe_companion: bool,
	ledger: ItemLedger = null,
	armour_sys: M9ArmourMaterials = null,
	combat_sim: M9DirectionalCombat = null
) -> Dictionary:
	var auth := _require_piece_owner(player_slot, piece_id)
	if not bool(auth["ok"]):
		return auth
	var p: Dictionary = pieces[piece_id]
	if String(p["proof_status"]) != "proof_mark_stamped" or bool(p["cracked"]):
		return {"ok": false, "error": "piece_not_proof_certified", "proof_status": String(p["proof_status"])}
	if bool(p["delivered"]):
		return {"ok": false, "error": "piece_already_delivered"}

	var st: Dictionary = slots[player_slot]
	var ars: Dictionary = arsenals[int(p["arsenal_index"])]
	var a_sid := int(ars["chronicle_settlement_id"])

	var finish_cost := 0
	var finish_bonus_bp := 0
	if acid_etch:
		finish_cost += ACID_ETCH_COST_CP
		finish_bonus_bp += 600
	if fire_gild:
		finish_cost += FIRE_GILD_COST_CP
		finish_bonus_bp += 1200
	if blued_channels:
		finish_cost += BLUED_CHANNEL_COST_CP
		finish_bonus_bp += 500
	if forge_poleaxe_companion:
		finish_cost += POLEAXE_FORGE_COST_CP

	if int(st["coin_cp"]) < finish_cost:
		return {"ok": false, "error": "insufficient_coin", "required_cp": finish_cost, "available_cp": int(st["coin_cp"])}

	# Pay gold amalgam / nitric mordant / poleaxe material cost -> vendor sink (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - finish_cost
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + finish_cost
	vendor_sink_cp += finish_cost
	_sync_ledger_coin_delta(ledger, player_slot, -finish_cost)

	# Verify live 100% Rule-of-Tincture HeraldryGenerator Patron Coat of Arms!
	var patron_arms: Dictionary = ars["patron_arms"]
	var h_val := HeraldryGenerator.validate_arms(patron_arms)
	var blazon := String(ars["patron_blazon"])
	var h_digest := String(ars["patron_arms_digest"])

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	p["acid_etched"] = acid_etch
	p["fire_gilded"] = fire_gild
	p["blued_channels"] = blued_channels
	p["finish_bonus_bp"] = finish_bonus_bp
	p["heraldry_blazon"] = blazon
	p["heraldry_digest"] = h_digest

	var setl_name := String(ars["settlement_name"])
	var harness_name := "%s of %s [%s]" % [String(p["tier_label"]), setl_name, String(p["proof_mark_code"])]
	var ledger_item_id := int(p["ledger_item_id"])
	var item_quality := 228
	var item_promoted := false

	if ledger != null and ledger.is_slot_active(player_slot) and ledger_item_id == 0:
		var inputs := [
			{"material": "ferrous.steel", "share": 0.85 if fire_gild else 1.0},
		]
		if fire_gild:
			inputs.append({"material": "noble.gold", "share": 0.15})
		var m_res := _mint_armoury_item_into_ledger(
			ledger, player_slot, st, setl_name,
			String(p["forge_base"]), harness_name,
			String((ARMOUR_TIER_SPECS[String(p["armour_tier"])] as Dictionary)["promotion_reason"]),
			inputs, "q.oil", "t.straw", 4,
			{
				"armoury_piece_id": piece_id,
				"armour_tier": String(p["armour_tier"]),
				"hrc_bp": int(p["hrc_bp"]),
				"proof_mark_code": String(p["proof_mark_code"]),
				"proof_energy_j_bp": int(p["proof_energy_j_bp"]),
				"pierce_mitigation_bp": int(p["pierce_mitigation_bp"]),
				"acid_etched": acid_etch,
				"fire_gilded": fire_gild,
				"blued_channels": blued_channels,
				"heraldry_blazon": blazon,
				"heraldry_digest": h_digest,
			}
		)
		if bool(m_res.get("ok", false)):
			ledger_item_id = int(m_res["item_id"])
			item_quality = int(m_res["quality"])
			item_promoted = bool(m_res["promoted"])
			p["ledger_item_id"] = ledger_item_id
			p["item_quality"] = item_quality
			p["promoted"] = item_promoted

	# Optional Companion Promoted `$i64` Pattern-Welded Poleaxe + Live M9DirectionalCombat Verification!
	var poleaxe_id := 0
	var poleaxe_lid := 0
	var poleaxe_promoted := false
	var poleaxe_combat := {}
	if forge_poleaxe_companion:
		poleaxe_id = _alloc_poleaxe_id(player_slot, piece_id)
		var pa_name := "Pattern-Welded Royal Poleaxe of %s" % setl_name
		var pa_qual := 226
		if ledger != null and ledger.is_slot_active(player_slot):
			var pa_res := _mint_armoury_item_into_ledger(
				ledger, player_slot, st, setl_name,
				"wpn.polearm.halberd", pa_name, "pattern_welded_royal_poleaxe",
				[
					{"material": "ferrous.steel", "share": 0.70},
					{"material": "ferrous.deep", "share": 0.30},
				],
				"q.oil", "t.straw", 6,
				{
					"armoury_poleaxe_id": poleaxe_id,
					"companion_piece_id": piece_id,
					"pattern_welded_folds": 6,
					"heraldry_blazon": blazon,
				}
			)
			if bool(pa_res.get("ok", false)):
				poleaxe_lid = int(pa_res["item_id"])
				pa_qual = int(pa_res["quality"])
				poleaxe_promoted = bool(pa_res["promoted"])

		if combat_sim != null:
			var a_sl := clampi(220 + (player_slot % 20), 0, MAX_SLOT)
			var d_sl := clampi(240 + (player_slot % 10), 0, MAX_SLOT)
			var am_c: M9ArmourMaterials = armour_sys if armour_sys != null else M9ArmourMaterials.new()
			if not am_c.has_slot(d_sl):
				am_c.register_slot(d_sl)
			am_c.equip_piece(d_sl, "torso", "con.plate", "steel", {"coverage": 0.95, "condition": 1.0})
			if not combat_sim.has_slot(a_sl):
				combat_sim.register_slot(a_sl, {"weapon_id": "wpn.polearm.halberd", "stance": "press"})
			else:
				combat_sim.set_weapon(a_sl, "wpn.polearm.halberd")
				combat_sim.set_stamina(a_sl, 100.0)
			if not combat_sim.has_slot(d_sl):
				combat_sim.register_slot(d_sl, {"weapon_id": "wpn.blade.long", "stance": "guard"})
			combat_sim.clear_guard(d_sl)
			combat_sim.start_attack(a_sl, "OVERHEAD", false)
			poleaxe_combat = combat_sim.resolve_strike(a_sl, d_sl, am_c, d_sl, true)

		poleaxes[poleaxe_id] = {
			"poleaxe_id": poleaxe_id,
			"owner_slot": player_slot,
			"companion_piece_id": piece_id,
			"ledger_item_id": poleaxe_lid,
			"display_name": pa_name,
			"quality": pa_qual,
			"promoted": poleaxe_promoted,
			"heraldry_blazon": blazon,
			"forged_tick": current_tick,
		}
		(st["owned_poleaxe_ids"] as Array).append(poleaxe_id)
		p["poleaxe_id"] = poleaxe_id
		p["poleaxe_ledger_item_id"] = poleaxe_lid

	st["royal_prestige"] = int(st["royal_prestige"]) + (65 if fire_gild else 30)
	_push_armoury_notice(player_slot, "deed.Build", a_sid,
		"Finished %s with fire-gilt & blued heraldry (%s)%s." % [
			harness_name, blazon, (" + Pattern-Welded Poleaxe" if forge_poleaxe_companion else "")
		], 0.82, false)
	_log_command(player_slot, &"armoury_etch_gild_and_heraldry", piece_id,
		"Etched/gilded %s (ledger=0x%s, poleaxe=0x%s)" % [
			String(p["proof_mark_code"]), RealmRng.to_hex64(ledger_item_id).substr(0, 10),
			RealmRng.to_hex64(poleaxe_lid).substr(0, 10)
		])

	return {
		"ok": true,
		"piece_id": piece_id,
		"cost_cp": finish_cost,
		"finish_bonus_bp": finish_bonus_bp,
		"heraldry_rot_valid": bool(h_val.get("valid", false)) and bool(h_val.get("rule_of_tincture_ok", false)),
		"heraldry_blazon": blazon,
		"heraldry_digest": h_digest,
		"ledger_item_id": ledger_item_id,
		"item_quality": item_quality,
		"item_promoted": item_promoted,
		"poleaxe_id": poleaxe_id,
		"poleaxe_ledger_item_id": poleaxe_lid,
		"poleaxe_promoted": poleaxe_promoted,
		"poleaxe_combat": poleaxe_combat,
		"piece": p.duplicate(true),
	}


# ===================================================================== 6. Royal Arsenal Fulfillment & Live CraftGuildSim Hallmarking

@warning_ignore("integer_division")
func deliver_royal_contract(
	player_slot: int,
	piece_id: int,
	submit_guild_hallmark: bool,
	guild_id: int,
	guild_sim: CraftGuildSim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_piece_owner(player_slot, piece_id)
	if not bool(auth["ok"]):
		return auth
	var p: Dictionary = pieces[piece_id]
	if String(p["proof_status"]) != "proof_mark_stamped" or bool(p["cracked"]):
		return {"ok": false, "error": "piece_not_proof_certified", "proof_status": String(p["proof_status"])}
	if bool(p["delivered"]):
		return {"ok": false, "error": "piece_already_delivered"}

	var st: Dictionary = slots[player_slot]
	var ars: Dictionary = arsenals[int(p["arsenal_index"])]
	var spec: Dictionary = ARMOUR_TIER_SPECS[String(p["armour_tier"])]
	var a_sid := int(ars["chronicle_settlement_id"])

	# Compute exact Royal Arsenal contract gross value with +2200 bp proof-mark & gilding/heraldry premiums (`0 cp` drift!)
	var base_cp := int(spec["base_contract_cp"]) + (POLEAXE_BONUS_CP if int(p["poleaxe_id"]) != 0 else 0)
	var mult_bp := BPS_MAX + int(p["proof_value_bonus_bp"]) + int(p["finish_bonus_bp"])
	var gross_cp := (base_cp * mult_bp) / BPS_MAX
	gross_cp = (gross_cp * int(ars["patronage_bp"])) / BPS_MAX
	var g_tax_cp := (gross_cp * int(ars["guild_tax_bp"])) / BPS_MAX
	var net_cp := gross_cp - g_tax_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["contract_gross_cp"] = int(st["contract_gross_cp"]) + gross_cp
	st["guild_tax_paid_cp"] = int(st["guild_tax_paid_cp"]) + g_tax_cp
	guild_treasury_cp += g_tax_cp
	total_contract_gross_cp += gross_cp
	_sync_ledger_coin_delta(ledger, player_slot, net_cp)

	var cid := _alloc_contract_id(player_slot, a_sid)
	p["delivered"] = true
	p["contract_id"] = cid
	p["contract_net_cp"] = net_cp
	(ars["delivered_piece_ids"] as Array).append(piece_id)
	st["contracts_delivered"] = int(st["contracts_delivered"]) + 1
	st["royal_prestige"] = int(st["royal_prestige"]) + int(spec["base_prestige"])
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	# Optional Live CraftGuildSim Masterwork Hallmarking (`0 cp` drift!)
	var hallmark_res := {}
	var hallmark_bonus_net := 0
	if submit_guild_hallmark and guild_sim != null and ledger != null:
		var target_item_id := int(p["ledger_item_id"])
		var target_gid := guild_id
		if target_gid == 0:
			target_gid = guild_sim.get_guild_id_by_slug("smiths")
			if target_gid == 0:
				target_gid = guild_sim.get_guild_id_by_slug("goldsmiths")
		if target_item_id != 0 and target_gid != 0:
			hallmark_res = guild_sim.submit_command(player_slot, &"guild_submit_masterwork", {
				"guild_id": target_gid,
				"item_id": target_item_id,
			}, ledger)
			if bool(hallmark_res.get("ok", false)):
				var hm_id := int(hallmark_res["hallmark_id"])
				var hm_stamp := String(hallmark_res["hallmark_stamp"])
				p["hallmark_id"] = hm_id
				p["hallmark_stamp"] = hm_stamp
				(st["hallmarked_item_ids"] as Array).append(target_item_id)
				var hb_gross := GUILD_HALLMARK_BONUS_CP
				var hb_tax := (hb_gross * int(ars["guild_tax_bp"])) / BPS_MAX
				hallmark_bonus_net = hb_gross - hb_tax
				st["coin_cp"] = int(st["coin_cp"]) + hallmark_bonus_net
				st["contract_gross_cp"] = int(st["contract_gross_cp"]) + hb_gross
				st["guild_tax_paid_cp"] = int(st["guild_tax_paid_cp"]) + hb_tax
				guild_treasury_cp += hb_tax
				total_contract_gross_cp += hb_gross
				st["royal_prestige"] = int(st["royal_prestige"]) + 60
				_sync_ledger_coin_delta(ledger, player_slot, hallmark_bonus_net)
				_record_incident(player_slot, piece_id, "guild_hallmarked", int(hallmark_res.get("trial_score_bp", 0)),
					"Hallmarked %s via CraftGuildSim (%s)" % [String(hallmark_res.get("display_name", "")), hm_stamp])

	var gmsg := "ROYAL ARSENAL COMMISSION DELIVERED! %s [%s] inducted into %s (+%d cp net%s)." % [
		String(p["tier_label"]), String(p["proof_mark_code"]), String(ars["arsenal_name"]),
		net_cp + hallmark_bonus_net,
		(" · Hallmark " + String(p["hallmark_stamp"])) if String(p["hallmark_stamp"]) != "" else ""
	]
	_push_armoury_notice(player_slot, "event.SpellDiscovered", a_sid, gmsg, 0.94, true)
	_log_command(player_slot, &"armoury_deliver_royal_contract", piece_id,
		"Delivered to %s (net=%d cp, hallmark=%s)" % [String(ars["settlement_name"]), net_cp, String(p["hallmark_stamp"])])

	return {
		"ok": true,
		"piece_id": piece_id,
		"contract_id": cid,
		"gross_contract_cp": gross_cp,
		"guild_tax_cp": g_tax_cp,
		"net_contract_cp": net_cp,
		"hallmark_ok": bool(hallmark_res.get("ok", false)),
		"hallmark_result": hallmark_res,
		"hallmark_bonus_net_cp": hallmark_bonus_net,
		"notice_text": gmsg,
		"piece": p.duplicate(true),
	}


# ===================================================================== Internal ItemLedger Minting, Ownership & Notice Helpers

func _mint_armoury_item_into_ledger(
	ledger: ItemLedger,
	player_slot: int,
	st: Dictionary,
	settlement_name: String,
	base_item: String,
	display_name: String,
	promo_reason: String,
	inputs: Array,
	quench_id: String,
	temper_id: String,
	folds: int,
	armoury_meta: Dictionary
) -> Dictionary:
	var cult := String(st["culture_id"])
	var lres := ledger.submit_command(player_slot, "forge_item", {
		"base": base_item,
		"inputs": inputs,
		"process": {
			"hs": "hs.charcoal",
			"bellows": true,
			"quench": quench_id,
			"temper": temper_id,
			"folds": folds,
			"skill": 97,
			"tool_q": 0.99,
			"station": "st.guild_forge",
		},
		"culture": cult,
	})
	if not bool(lres.get("ok", false)):
		return {"ok": false, "error": String(lres.get("error", "ledger_mint_failed"))}

	var iid := int(lres["item_id"])
	var item_obj: ItemModel = ledger.get_item(player_slot, iid)
	var qual := 224
	var promoted := false
	if item_obj != null:
		var stats: Dictionary = item_obj.craft_profile.get("stats", {})
		qual = int(stats.get("quality", 224))
		item_obj.craft_profile["armoury_meta"] = armoury_meta.duplicate(true)
		ledger.submit_command(player_slot, "name_item", {"item_id": iid, "name": display_name})
		item_obj.promote(
			promo_reason,
			current_tick,
			current_year,
			int(st["person_id"]),
			String(st["name"]),
			settlement_name
		)
		var lst := ledger.slot_state(player_slot)
		if not lst.is_empty():
			var pids: Array = lst["promoted_item_ids"]
			if not (iid in pids):
				pids.append(iid)
		promoted = item_obj.promoted

	return {"ok": true, "item_id": iid, "quality": qual, "promoted": promoted}


func _require_piece_owner(player_slot: int, piece_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not pieces.has(piece_id):
		return {"ok": false, "error": "unknown_piece_id"}
	var p: Dictionary = pieces[piece_id]
	if int(p["owner_slot"]) != player_slot:
		return {"ok": false, "error": "piece_not_owned", "owner_slot": int(p["owner_slot"])}
	return {"ok": true}


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_armoury_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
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


func _record_incident(player_slot: int, ref_id: int, kind: String, metric: int, summary: String) -> void:
	incident_log.append({
		"seq": incident_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"ref_id": ref_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, ref_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"ref_id": ref_id,
		"summary": summary,
	})


# ===================================================================== 7. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var piece_out: Dictionary = {}
	for pid: int in _sorted_int_keys(pieces):
		piece_out[RealmRng.to_hex64(pid)] = (pieces[pid] as Dictionary).duplicate(true)

	var pa_out: Dictionary = {}
	for paid: int in _sorted_int_keys(poleaxes):
		pa_out[RealmRng.to_hex64(paid)] = (poleaxes[paid] as Dictionary).duplicate(true)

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
		"next_piece_seq": next_piece_seq,
		"next_proof_seq": next_proof_seq,
		"next_poleaxe_seq": next_poleaxe_seq,
		"next_contract_seq": next_contract_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_contract_gross_cp": total_contract_gross_cp,
		"total_scrap_recovery_cp": total_scrap_recovery_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"arsenals": arsenals.duplicate(true),
		"slots": sl_out,
		"pieces": piece_out,
		"poleaxes": pa_out,
		"consumed_bullion_ids": consumed_bullion_ids.duplicate(true),
		"proof_log": proof_log.duplicate(true),
		"incident_log": incident_log.duplicate(true),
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

	var new_pieces: Dictionary = {}
	var piece_in: Variant = snap.get("pieces", {})
	if not (piece_in is Dictionary):
		return {"ok": false, "error": "corrupt_pieces_table"}
	for pk: String in _sorted_str_keys(piece_in as Dictionary):
		var pd_v: Variant = (piece_in as Dictionary)[pk]
		if not (pd_v is Dictionary):
			return {"ok": false, "error": "corrupt_piece_entry:%s" % pk}
		var pd: Dictionary = (pd_v as Dictionary).duplicate(true)
		var pid := int(pd.get("piece_id", 0))
		if RealmRng.to_hex64(pid) != pk:
			return {"ok": false, "error": "piece_id_key_mismatch:%s" % pk}
		new_pieces[pid] = pd

	var new_poleaxes: Dictionary = {}
	var pa_in: Variant = snap.get("poleaxes", {})
	if not (pa_in is Dictionary):
		return {"ok": false, "error": "corrupt_poleaxes_table"}
	for pak: String in _sorted_str_keys(pa_in as Dictionary):
		var pad_v: Variant = (pa_in as Dictionary)[pak]
		if not (pad_v is Dictionary):
			return {"ok": false, "error": "corrupt_poleaxe_entry:%s" % pak}
		var pad: Dictionary = (pad_v as Dictionary).duplicate(true)
		var paid := int(pad.get("poleaxe_id", 0))
		if RealmRng.to_hex64(paid) != pak:
			return {"ok": false, "error": "poleaxe_id_key_mismatch:%s" % pak}
		new_poleaxes[paid] = pad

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
	next_piece_seq = int(snap.get("next_piece_seq", 1))
	next_proof_seq = int(snap.get("next_proof_seq", 1))
	next_poleaxe_seq = int(snap.get("next_poleaxe_seq", 1))
	next_contract_seq = int(snap.get("next_contract_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_contract_gross_cp = int(snap.get("total_contract_gross_cp", 0))
	total_scrap_recovery_cp = int(snap.get("total_scrap_recovery_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	arsenals.clear()
	for av in (snap.get("arsenals", []) as Array):
		if av is Dictionary:
			arsenals.append((av as Dictionary).duplicate(true))

	slots = new_slots
	pieces = new_pieces
	poleaxes = new_poleaxes
	consumed_bullion_ids = (snap.get("consumed_bullion_ids", {}) as Dictionary).duplicate(true)

	proof_log.clear()
	for pv in (snap.get("proof_log", []) as Array):
		if pv is Dictionary:
			proof_log.append((pv as Dictionary).duplicate(true))

	incident_log.clear()
	for iv in (snap.get("incident_log", []) as Array):
		if iv is Dictionary:
			incident_log.append((iv as Dictionary).duplicate(true))

	command_history.clear()
	for hv in (snap.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs RoyalArmourySim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot armoury purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "royal_armoury_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("royal_armoury_v1"),
		"game_build": "realmgdx-royal-armoury-1",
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
			"format": "realm-royal-armoury-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into RoyalArmourySim (+ optional ItemLedger).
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

	var sim := RoyalArmourySim.new()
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
