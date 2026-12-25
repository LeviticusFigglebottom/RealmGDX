class_name HorologyBellSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Clockmakers, Cathedral Astronomical Clocks,
## Precision Brass Astrolabes & Carillon Bell Foundries Engine natively inside
## `game/crafting/horology/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Cathedral City & Guild Bell-Tower Commission Anchoring.
##   - Cathedral Astronomical Clock Synchronization (`AstronomyOmensSim` live bridge):
##       * 3 escapement / gear-train tiers (`iron_verge_foliot`, `brass_anchor_train`,
##         `astronomical_epicycle_grand`) tracking live 28-day lunar phase, 12-house solar
##         zodiac, coastal tides & exact Eclipse countdown!
##       * High-precision brass epicycle trains stay within <= 30s cumulative drift over 28 days
##         and chime the exact Eclipse hour (`NoticeFeed` civic wonder + patronage bonus).
##       * Sloppy iron verge-foliot trains accumulate > 900s drift (`clock_desynced` penalty,
##         missed Eclipse chime, Chapter censure!).
##   - Live C++ `MatterSim` Reverberatory Bell-Bronze Metallurgy & Casting (`>= 1050°C`):
##       * Exact 78/22 Cu-Sn medieval Bell-Bronze melted >= 1050°C in live C++ `MatterSim`,
##         poured into clay-loam pit & slow-annealed -> promoted `$i64` `ItemLedger`
##         **Cathedral Bourdon Bell** (`<= 5 cents` harmonic pitch accuracy, `true_pitch_accepted`)
##         capable of ringing civic hours & pestilence/invasion tocsins across `NoticeFeed`!
##       * Cold pour (`< 980°C`), brittle high-tin alloy (`> 28% Sn`), or rapid water-quench
##         thermal shock -> `bell_casting_cracked` (discordant tone, Cathedral Chapter rejection!).
##   - Promoted `$i64` `ItemLedger` **Precision Mariner's Astrolabe & Pocket Chronometer**:
##       * Live bridge into `MaritimeShippingSim` & `CartographySim` cutting open-ocean & fog
##         navigation drift / hazard by `-55%` (`-5500 bp`)!
##   - Live `CraftGuildSim` Masterwork Horology Commissions & `$i64` Guild Hallmarking (`0 cp` drift!).
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op isolation (`PlayerSlots` keyed, ZERO bleed!),
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` & SaveGame Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-horology-bell-sim/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Fixed-point Astronomical Clock Synchronization Thresholds
const MAX_SYNCHRONIZED_DRIFT_S := 30        # <= 30s cumulative drift over 28d -> exact Eclipse chime!
const DESYNC_THRESHOLD_S := 900             # > 900s cumulative drift -> `clock_desynced` penalty!
const ECLIPSE_WONDER_BONUS_CP := 220        # Cathedral Chapter wonder bonus on exact Eclipse chime
const DESYNC_PENALTY_CP := 85               # Cathedral Chapter censure fine for desynced tower clock
const RECALIBRATE_FEE_CP := 35              # Belfry escapement regulation fee

## Fixed-point Bell-Bronze Metallurgy & Acoustic Tuning Constants (`78% Cu / 22% Sn`, `>= 1050°C`)
const IDEAL_COPPER_BP := 7800               # 78.00% Cu
const IDEAL_TIN_BP := 2200                  # 22.00% Sn
const MIN_TRUE_TIN_BP := 2000               # 20.00% Sn lower acoustic bell-bronze window
const MAX_TRUE_TIN_BP := 2400               # 24.00% Sn upper acoustic bell-bronze window
const BRITTLE_TIN_BP := 2800                # > 28.00% Sn -> brittle martensite fracture!
const DULL_TIN_BP := 1600                   # < 16.00% Sn -> dead dull unresonant copper thud!
const MIN_POUR_TEMP_DC := 10500             # 1050.0°C minimum clean reverberatory bronze pour!
const COLD_POUR_CRACK_DC := 9800            # < 980.0°C -> cold-shut / incomplete mould fill -> cracked!
const MAX_TRUE_PITCH_CENTS := 5             # <= 5 cents harmonic error -> `true_pitch_accepted`!

const BELL_CAST_COST_CP := 320
const BELL_ACCEPT_COMMISSION_CP := 540
const BELL_SCRAP_RECOVERY_CP := 90

## Fixed-point Navigation Drift Reduction Constants (`-55%` combined Astrolabe + Chronometer!)
const ASTROLABE_DRIFT_CUT_BP := 3500        # -35.00% latitude / fog sighting drift reduction
const CHRONOMETER_DRIFT_CUT_BP := 3000      # -30.00% longitude dead-reckoning drift reduction
const COMBINED_NAV_DRIFT_CUT_BP := 5500     # -55.00% combined Astrolabe + Chronometer drift cut!
const GUILD_HALLMARK_BONUS_CP := 160        # Masterwork horology guild hallmark commission award

## 12 Canonical Solar Zodiac Houses (30 days per house across the 360-day Chronicle year)
const SOLAR_ZODIAC_HOUSES: Array[String] = [
	"Aries (The Ram)",
	"Taurus (The Bull)",
	"Gemini (The Twins)",
	"Cancer (The Crab)",
	"Leo (The Lion)",
	"Virgo (The Maiden)",
	"Libra (The Scales)",
	"Scorpio (The Scorpion)",
	"Sagittarius (The Archer)",
	"Capricorn (The Goat)",
	"Aquarius (The Water-Bearer)",
	"Pisces (The Fishes)",
]

const VALID_COOLING_MODES: Array[String] = [
	"slow_loam_anneal",
	"water_quench",
	"forced_air_rapid",
]

const VALID_RING_REASONS: Array[String] = [
	"civic_hours",
	"eclipse_wonder",
	"pestilence_tocsin",
	"invasion_tocsin",
]

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const HOROLOGY_COMMANDS := [
	[&"horology_commission_clock",      CommandOps.Route.SIM, ["cathedral_index", "train_tier", "gear_precision_bp"]],
	[&"horology_regulate_sync_clock",   CommandOps.Route.SIM, ["clock_id", "days_to_run", "recalibrate"]],
	[&"horology_cast_bourdon_bell",     CommandOps.Route.SIM, ["cathedral_index", "copper_bp", "tin_bp", "pour_temp_dc", "cooling_mode"]],
	[&"horology_craft_nav_instrument",  CommandOps.Route.SIM, ["instrument_kind", "brass_purity_bp", "graduation_precision_bp"]],
	[&"horology_ring_tocsin_and_hallmark", CommandOps.Route.SIM, ["bell_id", "ring_reason", "submit_guild_hallmark"]],
]

## 3 Medieval Astronomical Clock Escapement / Gear-Train Tiers
const TRAIN_ORDER: Array[String] = [
	"iron_verge_foliot",
	"brass_anchor_train",
	"astronomical_epicycle_grand",
]

const TRAIN_SPECS := {
	"iron_verge_foliot": {
		"tier": "iron_verge_foliot",
		"label": "Iron Verge-and-Foliot Tower Train",
		"assembly_id": "cathedral_astronomical_clocktower",
		"build_cost_cp": 240,
		"commission_fee_cp": 310,
		"base_drift_spd_milli": 36000,   # 36.0 s/day baseline; sloppy cutting exceeds > 900s in 28d!
		"tracks_lunar_phase": false,
		"tracks_eclipse": false,
		"prestige_value": 15,
	},
	"brass_anchor_train": {
		"tier": "brass_anchor_train",
		"label": "Brass Anchor-Escapement Regulator",
		"assembly_id": "cathedral_astronomical_clocktower",
		"build_cost_cp": 400,
		"commission_fee_cp": 560,
		"base_drift_spd_milli": 2600,    # 2.6 s/day baseline
		"tracks_lunar_phase": true,
		"tracks_eclipse": false,
		"prestige_value": 45,
	},
	"astronomical_epicycle_grand": {
		"tier": "astronomical_epicycle_grand",
		"label": "Cathedral Astronomical Epicycle Grand Clock",
		"assembly_id": "cathedral_astronomical_clocktower",
		"build_cost_cp": 620,
		"commission_fee_cp": 920,
		"base_drift_spd_milli": 650,     # 0.65 s/day baseline -> <= 20s cumulative drift over 28d!
		"tracks_lunar_phase": true,
		"tracks_eclipse": true,
		"prestige_value": 110,
	},
}

## 2 Precision Horological Maritime / Cartographic Instruments (`$i64` `ItemLedger`)
const INSTRUMENT_SPECS := {
	"mariners_astrolabe": {
		"kind": "mariners_astrolabe",
		"title": "Precision Brass Mariner's Astrolabe",
		"assembly_id": "surveyors_brass_astrolabe_shop",
		"craft_cost_cp": 180,
		"drift_cut_bp": ASTROLABE_DRIFT_CUT_BP,
		"base_item": "arm.open_helm",
		"promotion_reason": "precision_brass_mariners_astrolabe",
	},
	"pocket_chronometer": {
		"kind": "pocket_chronometer",
		"title": "Spring-Driven Pocket Chronometer",
		"assembly_id": "horologists_gear_cutting_bench",
		"craft_cost_cp": 220,
		"drift_cut_bp": CHRONOMETER_DRIFT_CUT_BP,
		"base_item": "arm.bracers",
		"promotion_reason": "precision_spring_pocket_chronometer",
	},
}

# ---- Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict) ----
var world_seed: int = 7101
var current_tick: int = 1440
var current_year: int = 115
var current_day: int = 1

var next_clock_seq: int = 1
var next_bell_seq: int = 1
var next_instrument_seq: int = 1
var next_commission_seq: int = 1
var next_event_seq: int = 1

var guild_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_commission_gross_cp: int = 0
var total_scrap_recovery_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"cathedral_count": 0,
}
var cathedrals: Array[Dictionary] = []     # Live Chronicle cathedral cities & bell-tower commissions
var slots: Dictionary = {}                 # int player_slot -> strictly isolated horologer & founder state
var clocks: Dictionary = {}                # int clock_id ($i64) -> Cathedral Astronomical Clock record
var bells: Dictionary = {}                 # int bell_id ($i64) -> Cast Bourdon Bell record
var instruments: Dictionary = {}           # int instrument_id ($i64) -> Astrolabe / Chronometer record
var tocsin_log: Array[Dictionary] = []     # Civic hour chimes, Eclipse wonders & pestilence/invasion tocsins
var incident_log: Array[Dictionary] = []   # Desync penalties, cracked castings & guild hallmark certifications
var command_history: Array[Dictionary] = []

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 7101, p_tick: int = 1440, p_year: int = 115) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in HOROLOGY_COMMANDS:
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


@warning_ignore("integer_division")
static func solar_zodiac_for_day_of_year(day_of_year: int) -> String:
	var idx := posmod(day_of_year / 30, SOLAR_ZODIAC_HOUSES.size())
	return SOLAR_ZODIAC_HOUSES[idx]


func _alloc_clock_id(owner_slot: int, cathedral_sid: int) -> int:
	var seq := next_clock_seq
	next_clock_seq += 1
	var mix := RealmRng.draw_u64(world_seed, cathedral_sid ^ (owner_slot * 65537 + seq), RealmRng.STREAM_WG_CALENDAR, seq, current_tick)
	return (1 << 61) | (mix & 0x0FFFFFFFFFFFFFFF)


func _alloc_bell_id(owner_slot: int, cathedral_sid: int) -> int:
	var seq := next_bell_seq
	next_bell_seq += 1
	var mix := RealmRng.draw_u64(world_seed, cathedral_sid ^ (owner_slot * 131071 + seq), RealmRng.STREAM_CRF_PROFILE, seq, current_tick)
	return (1 << 60) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_instrument_id(owner_slot: int, kind: String) -> int:
	var seq := next_instrument_seq
	next_instrument_seq += 1
	var mix := RealmRng.draw_u64(world_seed, RealmRng.hash_string(kind) ^ (owner_slot * 99991 + seq), RealmRng.STREAM_CRF_VARIANCE, seq, current_tick)
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_commission_id(owner_slot: int, cathedral_sid: int) -> int:
	var seq := next_commission_seq
	next_commission_seq += 1
	var mix := RealmRng.draw_u64(world_seed, cathedral_sid ^ (owner_slot * 49999 + seq), RealmRng.STREAM_ECO_TRADE, seq, current_tick)
	return (1 << 58) | (mix & 0x01FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle (Strict 2P Isolation)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 4000,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Horologer_%d" % player_slot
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
		"owned_clock_ids": [],          # Array[int] ($i64)
		"owned_bell_ids": [],           # Array[int] ($i64)
		"owned_instrument_ids": [],     # Array[int] ($i64)
		"hallmarked_item_ids": [],      # Array[int] ($i64)
		"commission_gross_cp": 0,
		"scrap_recovery_cp": 0,
		"guild_tax_paid_cp": 0,
		"fines_paid_cp": 0,
		"vendor_spent_cp": 0,
		"civic_prestige": 0,
		"eclipse_chimes_hit": 0,
		"desync_incidents": 0,
		"cracked_bells_count": 0,
		"accepted_bells_count": 0,
		"tocsins_rung": 0,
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


func get_clock(clock_id: int) -> Dictionary:
	if not clocks.has(clock_id):
		return {}
	return (clocks[clock_id] as Dictionary).duplicate(true)


func get_bell(bell_id: int) -> Dictionary:
	if not bells.has(bell_id):
		return {}
	return (bells[bell_id] as Dictionary).duplicate(true)


func get_instrument(instrument_id: int) -> Dictionary:
	if not instruments.has(instrument_id):
		return {}
	return (instruments[instrument_id] as Dictionary).duplicate(true)


## Verifies exact copper-pence conservation across ALL slots + Guild Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_comm := 0
	var sum_scrap := 0
	var sum_tax := 0
	var sum_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_comm += int(st["commission_gross_cp"])
		sum_scrap += int(st["scrap_recovery_cp"])
		sum_tax += int(st["guild_tax_paid_cp"])
		sum_fines += int(st["fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + guild_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_commission_gross_cp + total_scrap_recovery_cp
	var drift_cp := lhs - rhs
	var ok := drift_cp == 0 \
		and (sum_tax + sum_fines) == guild_treasury_cp \
		and sum_vendor == vendor_sink_cp \
		and sum_comm == total_commission_gross_cp \
		and sum_scrap == total_scrap_recovery_cp
	return {
		"ok": ok,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_commission_gross_cp": total_commission_gross_cp,
		"total_scrap_recovery_cp": total_scrap_recovery_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	ledger: ItemLedger = null,
	astro_sim: AstronomyOmensSim = null,
	guild_sim: CraftGuildSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ledger, astro_sim, guild_sim)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null,
	astro_sim: AstronomyOmensSim = null,
	guild_sim: CraftGuildSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"horology_commission_clock":
			return commission_clock(
				player_slot,
				int(args["cathedral_index"]),
				String(args["train_tier"]),
				int(args["gear_precision_bp"]),
				astro_sim,
				ledger
			)
		&"horology_regulate_sync_clock":
			return regulate_and_sync_clock(
				player_slot,
				int(args["clock_id"]),
				int(args["days_to_run"]),
				bool(args["recalibrate"]),
				astro_sim,
				ledger
			)
		&"horology_cast_bourdon_bell":
			return cast_bourdon_bell(
				player_slot,
				int(args["cathedral_index"]),
				int(args["copper_bp"]),
				int(args["tin_bp"]),
				int(args["pour_temp_dc"]),
				String(args["cooling_mode"]),
				ledger,
				bool(args.get("run_live_matter", true))
			)
		&"horology_craft_nav_instrument":
			return craft_nav_instrument(
				player_slot,
				String(args["instrument_kind"]),
				int(args["brass_purity_bp"]),
				int(args["graduation_precision_bp"]),
				ledger
			)
		&"horology_ring_tocsin_and_hallmark":
			return ring_tocsin_and_hallmark(
				player_slot,
				int(args["bell_id"]),
				String(args["ring_reason"]),
				bool(args["submit_guild_hallmark"]),
				guild_sim,
				ledger,
				int(args.get("guild_id", 0)),
				int(args.get("override_item_id", 0))
			)
		_:
			return {"ok": false, "error": "unknown_horology_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Cathedral & Guild Tower Binding

## Binds to a live C++ `Chronicle` world, indexing real settlements into Cathedral Cities &
## Guild Bell-Tower Commissions with regional guild-hallmark tax (`guild_tax_bp`), patronage
## multipliers, and canonical cultures.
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

	const TITLES := [
		"Metropolitan Cathedral of %s",
		"Collegiate Belfry of %s",
		"Grand Guild Clocktower of %s",
		"Archdiocesan Minster of %s",
	]

	cathedrals.clear()
	for i in raw_setls.size():
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 7001 + i))
		var sname := String(sd.get("name", "Bellspire %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Bellspire %d" % (i + 1)
		var pop := maxi(60, int(sd.get("population", 240)))
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Crown Cathedral See"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var tax_var := RealmRng.draw_int_range(world_seed, sid ^ realm_id, RealmRng.STREAM_POL_ADMIN, 711, i, 0, 350)
		var guild_tax_bp := 650 + tax_var   # 6.50% .. 10.00% Guild Hallmark & Assay Levy
		var pat_var := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_TRADE, 712, i, 0, 2000)
		var patronage_bp := 10000 + pat_var # 100% .. 120% Cathedral Chapter Patronage Factor
		var tower_h_m := clampi(28 + (pop / 40) + (i % 3) * 4, 26, 68)

		cathedrals.append({
			"cathedral_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"cathedral_name": TITLES[i % TITLES.size()] % sname,
			"population": pop,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"tower_height_m": tower_h_m,
			"guild_tax_bp": guild_tax_bp,
			"patronage_bp": patronage_bp,
			"installed_clock_ids": [],
			"installed_bell_ids": [],
		})

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"cathedral_count": cathedrals.size(),
	}
	return {
		"ok": true,
		"cathedral_count": cathedrals.size(),
		"chronicle_state_hash": c_hash,
		"cathedrals": cathedrals.duplicate(true),
	}


# ===================================================================== 2. Cathedral Astronomical Clock Commissioning & Live AstronomyOmensSim Sync

## Pure fixed-point daily drift rate in milli-seconds per day (`spd_milli`, 1000 = 1.000 s/day).
## Higher gear-cutting precision (`gear_precision_bp` up to 10000) minimizes daily drift, while
## sloppy gear cutting (`< 5500 bp`) sharply magnifies escapement drift!
@warning_ignore("integer_division")
static func compute_daily_drift_spd_milli(train_tier: String, gear_precision_bp: int) -> int:
	var spec: Dictionary = TRAIN_SPECS.get(train_tier, TRAIN_SPECS["iron_verge_foliot"])
	var base_spd := int(spec["base_drift_spd_milli"])
	var prec := clampi(gear_precision_bp, 2500, BPS_MAX)
	# Precision error multiplier: at 10000 bp -> 0.65x base; at 8000 bp -> 1.00x; at 4000 bp -> 1.70x!
	var mult_bp := clampi(6500 + ((BPS_MAX - prec) * 175) / 100, 6500, 22000)
	return maxi(180, (base_spd * mult_bp) / BPS_MAX)


## Pure fixed-point 28-day drift curve sampler (for Panel 4 Astronomical Ephemeris Chart!).
@warning_ignore("integer_division")
static func sample_clock_drift_curve(train_tier: String, gear_precision_bp: int, days: int = 28) -> Array[Dictionary]:
	var spd := compute_daily_drift_spd_milli(train_tier, gear_precision_bp)
	var out: Array[Dictionary] = []
	for d in range(0, maxi(1, days) + 1):
		var cum_ms := spd * d
		var cum_s := cum_ms / 1000
		out.append({
			"day": d,
			"drift_ms": cum_ms,
			"drift_s": cum_s,
			"desynced": cum_s > DESYNC_THRESHOLD_S,
			"synchronized": cum_s <= MAX_SYNCHRONIZED_DRIFT_S,
		})
	return out


@warning_ignore("integer_division")
func commission_clock(
	player_slot: int,
	cathedral_index: int,
	train_tier: String,
	gear_precision_bp: int,
	astro_sim: AstronomyOmensSim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if cathedrals.is_empty():
		return {"ok": false, "error": "chronicle_not_bound"}
	if cathedral_index < 0 or cathedral_index >= cathedrals.size():
		return {"ok": false, "error": "invalid_cathedral_index"}
	var tier := train_tier.strip_edges().to_lower()
	if not TRAIN_SPECS.has(tier):
		return {"ok": false, "error": "unknown_train_tier"}
	var prec := clampi(gear_precision_bp, 2500, BPS_MAX)

	var spec: Dictionary = TRAIN_SPECS[tier]
	var st: Dictionary = slots[player_slot]
	var cost_cp := int(spec["build_cost_cp"])
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(st["coin_cp"])}

	var cath: Dictionary = cathedrals[cathedral_index]
	var c_sid := int(cath["chronicle_settlement_id"])
	var clk_id := _alloc_clock_id(player_slot, c_sid)
	var comm_id := _alloc_commission_id(player_slot, c_sid)

	# Pay brass/iron foundry material cost -> vendor sink, collect base installation commission -> slot + guild tax (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)

	var gross_comm_cp := (int(spec["commission_fee_cp"]) * int(cath["patronage_bp"])) / BPS_MAX
	var g_tax_cp := (gross_comm_cp * int(cath["guild_tax_bp"])) / BPS_MAX
	var net_comm_cp := gross_comm_cp - g_tax_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_comm_cp
	st["commission_gross_cp"] = int(st["commission_gross_cp"]) + gross_comm_cp
	st["guild_tax_paid_cp"] = int(st["guild_tax_paid_cp"]) + g_tax_cp
	guild_treasury_cp += g_tax_cp
	total_commission_gross_cp += gross_comm_cp
	_sync_ledger_coin_delta(ledger, player_slot, net_comm_cp)

	var spd_milli := compute_daily_drift_spd_milli(tier, prec)
	var sync_tick := astro_sim.current_tick if astro_sim != null else current_tick
	var eph := _read_astronomy_snapshot(astro_sim, sync_tick)

	var rec := {
		"clock_id": clk_id,
		"commission_id": comm_id,
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"cathedral_index": cathedral_index,
		"chronicle_settlement_id": c_sid,
		"settlement_name": String(cath["settlement_name"]),
		"cathedral_name": String(cath["cathedral_name"]),
		"train_tier": tier,
		"train_label": String(spec["label"]),
		"assembly_id": String(spec["assembly_id"]),
		"gear_precision_bp": prec,
		"daily_drift_spd_milli": spd_milli,
		"tracks_lunar_phase": bool(spec["tracks_lunar_phase"]),
		"tracks_eclipse": bool(spec["tracks_eclipse"]),
		"installed_tick": sync_tick,
		"last_sync_tick": sync_tick,
		"days_elapsed_since_reg": 0,
		"cumulative_drift_ms": 0,
		"cumulative_drift_s": 0,
		"clock_desynced": false,
		"sync_status": "synchronized",
		"last_lunar_day": int(eph["lunar_day"]),
		"last_lunar_phase": String(eph["lunar_phase"]),
		"last_lunar_illum_bps": int(eph["lunar_illumination_bps"]),
		"last_solar_zodiac": String(eph["solar_zodiac"]),
		"last_tide_regime": String(eph["tide_regime"]),
		"days_to_next_eclipse": int(eph["days_to_next_eclipse"]),
		"next_eclipse_kind": String(eph["next_eclipse_kind"]),
		"next_eclipse_day": int(eph["next_eclipse_day"]),
		"eclipse_chimes_hit": 0,
		"eclipse_chimes_missed": 0,
		"recalibrations": 0,
	}

	clocks[clk_id] = rec
	(st["owned_clock_ids"] as Array).append(clk_id)
	(cath["installed_clock_ids"] as Array).append(clk_id)
	st["civic_prestige"] = int(st["civic_prestige"]) + int(spec["prestige_value"])
	st["command_seq"] = int(st["command_seq"]) + 1

	_push_horology_notice(player_slot, "deed.Build", c_sid,
		"Installed %s in %s (drift %d.%03d s/day, Lunar %s, Zodiac %s)." % [
			String(spec["label"]), String(cath["cathedral_name"]),
			spd_milli / 1000, spd_milli % 1000, String(eph["lunar_phase"]), String(eph["solar_zodiac"])
		], 0.72, false)
	_log_command(player_slot, &"horology_commission_clock", clk_id,
		"Commissioned %s at %s (prec=%d bp, spd=%d ms/d)" % [tier, String(cath["settlement_name"]), prec, spd_milli])

	return {
		"ok": true,
		"clock_id": clk_id,
		"commission_id": comm_id,
		"cost_cp": cost_cp,
		"gross_commission_cp": gross_comm_cp,
		"guild_tax_cp": g_tax_cp,
		"net_commission_cp": net_comm_cp,
		"daily_drift_spd_milli": spd_milli,
		"clock": rec.duplicate(true),
	}


## Advances & synchronizes a cathedral astronomical clock against live `AstronomyOmensSim` over `days_to_run`!
## Verifies 28-day lunar phase tracking, solar zodiac progression, tide alignment & Eclipse chime!
@warning_ignore("integer_division")
func regulate_and_sync_clock(
	player_slot: int,
	clock_id: int,
	days_to_run: int,
	recalibrate: bool,
	astro_sim: AstronomyOmensSim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_clock_owner(player_slot, clock_id)
	if not bool(auth["ok"]):
		return auth
	if days_to_run < 0 or days_to_run > 365:
		return {"ok": false, "error": "invalid_days_to_run"}

	var clk: Dictionary = clocks[clock_id]
	var st: Dictionary = slots[player_slot]
	var c_sid := int(clk["chronicle_settlement_id"])
	var cath: Dictionary = cathedrals[int(clk["cathedral_index"])]

	var recal_fee := 0
	if recalibrate:
		recal_fee = RECALIBRATE_FEE_CP
		if int(st["coin_cp"]) < recal_fee:
			return {"ok": false, "error": "insufficient_coin", "required_cp": recal_fee}
		st["coin_cp"] = int(st["coin_cp"]) - recal_fee
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + recal_fee
		vendor_sink_cp += recal_fee
		_sync_ledger_coin_delta(ledger, player_slot, -recal_fee)
		clk["cumulative_drift_ms"] = 0
		clk["cumulative_drift_s"] = 0
		clk["days_elapsed_since_reg"] = 0
		clk["clock_desynced"] = false
		clk["sync_status"] = "synchronized"
		clk["recalibrations"] = int(clk["recalibrations"]) + 1

	var start_tick := int(clk["last_sync_tick"])
	var spd := int(clk["daily_drift_spd_milli"])
	var cum_ms := int(clk["cumulative_drift_ms"])
	var start_day := start_tick / TICKS_PER_DAY
	var lunar_phases_seen: Dictionary = {}
	var zodiacs_seen: Dictionary = {}
	var eclipses_in_window: Array[Dictionary] = []
	var eclipse_chimed_now := false
	var eclipse_missed_now := false
	var wonder_bonus_cp := 0
	var desync_penalty_cp := 0
	var daily_trace: Array[Dictionary] = []

	for d_off in range(1, days_to_run + 1):
		var cur_t := start_tick + d_off * TICKS_PER_DAY
		cum_ms += spd
		var cum_s := cum_ms / 1000
		var eph := _read_astronomy_snapshot(astro_sim, cur_t)
		lunar_phases_seen[String(eph["lunar_phase"])] = true
		zodiacs_seen[String(eph["solar_zodiac"])] = true

		var is_eclipse_day := bool(eph["is_solar_eclipse"]) or bool(eph["is_blood_moon"])
		if is_eclipse_day:
			var ekind := "omen_solar_eclipse" if bool(eph["is_solar_eclipse"]) else "omen_blood_moon"
			var hit := bool(clk["tracks_eclipse"]) and (cum_s <= MAX_SYNCHRONIZED_DRIFT_S)
			eclipses_in_window.append({
				"day": start_day + d_off,
				"eclipse_kind": ekind,
				"drift_s": cum_s,
				"chimed_on_time": hit,
			})
			if hit:
				eclipse_chimed_now = true
				clk["eclipse_chimes_hit"] = int(clk["eclipse_chimes_hit"]) + 1
				st["eclipse_chimes_hit"] = int(st["eclipse_chimes_hit"]) + 1
				st["civic_prestige"] = int(st["civic_prestige"]) + 50
				var b_gross := ECLIPSE_WONDER_BONUS_CP
				var b_tax := (b_gross * int(cath["guild_tax_bp"])) / BPS_MAX
				var b_net := b_gross - b_tax
				st["coin_cp"] = int(st["coin_cp"]) + b_net
				st["commission_gross_cp"] = int(st["commission_gross_cp"]) + b_gross
				st["guild_tax_paid_cp"] = int(st["guild_tax_paid_cp"]) + b_tax
				guild_treasury_cp += b_tax
				total_commission_gross_cp += b_gross
				wonder_bonus_cp += b_net
				_sync_ledger_coin_delta(ledger, player_slot, b_net)
				var wmsg := "ECLIPSE WONDER CHIMED! %s in %s struck the exact %s hour (drift %ds <= 30s) — crowds marvel in the square!" % [
					String(clk["train_label"]), String(clk["cathedral_name"]), ekind, cum_s
				]
				_push_horology_notice(player_slot, "event.SpellDiscovered", c_sid, wmsg, 0.95, true)
				tocsin_log.append({
					"seq": tocsin_log.size() + 1,
					"tick": cur_t,
					"player_slot": player_slot,
					"clock_id": clock_id,
					"reason": "eclipse_wonder",
					"summary": wmsg,
				})
			else:
				eclipse_missed_now = true
				clk["eclipse_chimes_missed"] = int(clk["eclipse_chimes_missed"]) + 1

		daily_trace.append({
			"day_offset": d_off,
			"lunar_day": int(eph["lunar_day"]),
			"lunar_phase": String(eph["lunar_phase"]),
			"drift_s": cum_s,
			"eclipse": is_eclipse_day,
		})

	var end_tick := start_tick + days_to_run * TICKS_PER_DAY
	var end_eph := _read_astronomy_snapshot(astro_sim, end_tick)
	var end_drift_s := cum_ms / 1000
	var was_desynced := bool(clk["clock_desynced"])
	var now_desynced := end_drift_s > DESYNC_THRESHOLD_S

	clk["last_sync_tick"] = end_tick
	clk["days_elapsed_since_reg"] = int(clk["days_elapsed_since_reg"]) + days_to_run
	clk["cumulative_drift_ms"] = cum_ms
	clk["cumulative_drift_s"] = end_drift_s
	clk["clock_desynced"] = now_desynced
	clk["sync_status"] = "clock_desynced" if now_desynced else ("synchronized" if end_drift_s <= MAX_SYNCHRONIZED_DRIFT_S else "drifting")
	clk["last_lunar_day"] = int(end_eph["lunar_day"])
	clk["last_lunar_phase"] = String(end_eph["lunar_phase"])
	clk["last_lunar_illum_bps"] = int(end_eph["lunar_illumination_bps"])
	clk["last_solar_zodiac"] = String(end_eph["solar_zodiac"])
	clk["last_tide_regime"] = String(end_eph["tide_regime"])
	clk["days_to_next_eclipse"] = int(end_eph["days_to_next_eclipse"])
	clk["next_eclipse_kind"] = String(end_eph["next_eclipse_kind"])
	clk["next_eclipse_day"] = int(end_eph["next_eclipse_day"])

	if now_desynced and not was_desynced:
		st["desync_incidents"] = int(st["desync_incidents"]) + 1
		desync_penalty_cp = mini(DESYNC_PENALTY_CP, int(st["coin_cp"]))
		st["coin_cp"] = int(st["coin_cp"]) - desync_penalty_cp
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + desync_penalty_cp
		guild_treasury_cp += desync_penalty_cp
		_sync_ledger_coin_delta(ledger, player_slot, -desync_penalty_cp)
		var dmsg := "CLOCK DESYNCED (%ds > 900s) at %s! Sloppy %s drifted off lunar phase & missed Eclipse alignment (-%d cp censure)." % [
			end_drift_s, String(clk["cathedral_name"]), String(clk["train_label"]), desync_penalty_cp
		]
		_push_horology_notice(player_slot, "deed.Accuse", c_sid, dmsg, 0.90, true)
		_record_incident(player_slot, clock_id, "clock_desynced", end_drift_s, dmsg)

	current_tick = maxi(current_tick, end_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if astro_sim != null and end_tick > astro_sim.current_tick:
		astro_sim.set_time(end_tick)
	st["command_seq"] = int(st["command_seq"]) + 1

	_log_command(player_slot, &"horology_regulate_sync_clock", clock_id,
		"Synced %dd (drift=%ds status=%s eclipses=%d)" % [days_to_run, end_drift_s, String(clk["sync_status"]), eclipses_in_window.size()])

	return {
		"ok": true,
		"clock_id": clock_id,
		"days_run": days_to_run,
		"recalibrated": recalibrate,
		"recalibrate_fee_cp": recal_fee,
		"cumulative_drift_ms": cum_ms,
		"cumulative_drift_s": end_drift_s,
		"clock_desynced": now_desynced,
		"sync_status": String(clk["sync_status"]),
		"lunar_phases_tracked_count": lunar_phases_seen.size(),
		"zodiacs_tracked_count": zodiacs_seen.size(),
		"eclipses_in_window": eclipses_in_window,
		"eclipse_chimed": eclipse_chimed_now,
		"eclipse_missed": eclipse_missed_now,
		"wonder_bonus_cp": wonder_bonus_cp,
		"desync_penalty_cp": desync_penalty_cp,
		"ephemeris": end_eph,
		"daily_trace": daily_trace,
		"clock": clk.duplicate(true),
	}


@warning_ignore("integer_division")
func _read_astronomy_snapshot(astro_sim: AstronomyOmensSim, tick: int) -> Dictionary:
	var total_days := tick / TICKS_PER_DAY
	if astro_sim != null:
		var eph := astro_sim.get_ephemeris_at_tick(tick)
		var ev: Dictionary = eph.get("events", {})
		var scan := astro_sim.scan_celestial_events(total_days, 240)
		var next_e_day := -1
		var next_e_kind := "none"
		for arr_key: String in ["solar_eclipses", "blood_moons"]:
			for rec_v in (scan.get(arr_key, []) as Array):
				var rd: Dictionary = rec_v
				var ed := int(rd.get("total_days", -1))
				if ed >= total_days and (next_e_day < 0 or ed < next_e_day):
					next_e_day = ed
					next_e_kind = String(rd.get("omen_kind", "omen_solar_eclipse"))
		var doy := int(eph.get("day_of_year", posmod(total_days, 360)))
		return {
			"tick": tick,
			"total_days": total_days,
			"day_of_year": doy,
			"lunar_day": int(eph.get("lunar_day", posmod(total_days, 28))),
			"lunar_phase": String(eph.get("lunar_phase", "new_moon")),
			"lunar_illumination_bps": int(eph.get("lunar_illumination_bps", 0)),
			"solar_zodiac": solar_zodiac_for_day_of_year(doy),
			"tide_regime": String(eph.get("tide_regime", "moderate_tide")),
			"tide_level_mm": int(eph.get("tide_level_mm", 1500)),
			"is_solar_eclipse": bool(ev.get("is_solar_eclipse", false)),
			"is_blood_moon": bool(ev.get("is_blood_moon", false)),
			"days_to_next_eclipse": maxi(0, next_e_day - total_days) if next_e_day >= 0 else 999,
			"next_eclipse_kind": next_e_kind,
			"next_eclipse_day": next_e_day,
		}
	# Deterministic fallback if called without an attached AstronomyOmensSim
	var ld := posmod(total_days, 28)
	var doy_f := posmod(total_days, 360)
	return {
		"tick": tick,
		"total_days": total_days,
		"day_of_year": doy_f,
		"lunar_day": ld,
		"lunar_phase": AstronomyOmensSim.phase_name_for_lunar_day(ld),
		"lunar_illumination_bps": AstronomyOmensSim.illumination_bps_for_day(total_days),
		"solar_zodiac": solar_zodiac_for_day_of_year(doy_f),
		"tide_regime": "moderate_tide",
		"tide_level_mm": 1500,
		"is_solar_eclipse": false,
		"is_blood_moon": false,
		"days_to_next_eclipse": 999,
		"next_eclipse_kind": "none",
		"next_eclipse_day": -1,
	}


# ===================================================================== 3. Live C++ MatterSim Bell-Bronze Metallurgy & Bourdon Casting

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Pure fixed-point Bell-Bronze Cu-Sn acoustic & crack-risk curve sampler (10%..34% Sn) for UI charts!
@warning_ignore("integer_division")
static func sample_bell_alloy_curve() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tin_pct in range(10, 35, 2):
		var tin_bp := tin_pct * 100
		var dev_bp := absi(tin_bp - IDEAL_TIN_BP)
		var pitch_cents := 1 + (dev_bp / 140)
		var resonance_bp := clampi(9800 - (dev_bp * 5) / 2, 2200, 9900)
		var crack_bp := 200
		var zone := "true_pitch"
		if tin_bp < DULL_TIN_BP:
			zone = "dull_low_tin"
			pitch_cents += 24
			resonance_bp = mini(resonance_bp, 4200)
			crack_bp = 1200
		elif tin_bp > BRITTLE_TIN_BP:
			zone = "brittle_cracked"
			pitch_cents += 52
			resonance_bp = mini(resonance_bp, 2800)
			crack_bp = clampi(7200 + (tin_bp - BRITTLE_TIN_BP) * 3, 7200, 9800)
		elif tin_bp < MIN_TRUE_TIN_BP or tin_bp > MAX_TRUE_TIN_BP:
			zone = "off_pitch"
			pitch_cents += 10
			crack_bp = 2800
		out.append({
			"tin_pct": tin_pct,
			"copper_pct": 100 - tin_pct,
			"tin_bp": tin_bp,
			"pitch_cents": pitch_cents,
			"resonance_bp": resonance_bp,
			"crack_risk_bp": crack_bp,
			"zone": zone,
		})
	return out


## Runs a LIVE C++ `MatterSim` Bell-Bronze Reverberatory Furnace & Loam Casting Pit Probe!
##   - Builds refractory `stone` reverberatory firebox, pouring launder & sunken loam bell mould.
##   - Melts & pours real C++ `MatterSim` molten bronze/lava channel at `pour_temp_dc / 10.0` °C:
##       * `pour_temp_dc >= 10500` (>= 1050°C): hot molten stream flows down launder into pit mould!
##       * `pour_temp_dc < 9800` (< 980°C): cold viscous charge freezes before filling mould (`cold_shut`)!
##       * `cooling_mode == "water_quench"`: pouring water onto 1000°C+ casting generates violent
##         live C++ `MatterSim` `steam` explosion & severe `thermal_shock_delta_dc` -> cracked bell!
##       * `cooling_mode == "slow_loam_anneal"`: controlled loam cooling (`0` steam cells, gentle gradient)!
@warning_ignore("integer_division")
static func run_bell_bronze_casting_matter_probe(
	copper_bp: int,
	tin_bp: int,
	pour_temp_dc: int,
	cooling_mode: String
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(18, 10, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	# Local foundry refractory & molten bell-bronze tuning (purely local to this MatterSim probe):
	#   - Refractory firebrick withstands 1120°C bronze (melt = 1480°C)
	#   - Molten 78/22 bell-bronze flows cleanly at >= 1050°C (viscosity 0.18, freeze 950°C)
	if reg.rows.has("stone"):
		(reg.rows["stone"] as Dictionary)["melt"] = 1480.0
	if reg.rows.has("lava"):
		var lr: Dictionary = reg.rows["lava"]
		lr["viscosity"] = 0.18
		lr["freeze"] = 950.0
		lr["spawn_temp"] = clampf(float(pour_temp_dc) / 10.0, 600.0, 1380.0)
		lr["emit_temp"] = clampf(float(pour_temp_dc) / 10.0, 600.0, 1380.0)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 22.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 18)
	msim.call(&"set_focus", Vector3(9.0, 5.0, 5.0), 36.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_bronze := int(mids.get("bronze", mids.get("copper", 7)))
	var id_lava := int(mids.get("lava", 12))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))
	var id_fire := int(mids.get("fire", 15))

	# 1. Refractory Stone Hearth, Sloped Launder Channel (x=1..9, z=4..5) & Sunken Clay-Loam Mould Pit (x=10..15, y=2..6, z=4..5)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(17, 1, 9), id_stone, true)
	# Stepped downhill refractory launder bed: furnace (x=1..5, y=4) -> chute (x=6..9, y=3) -> pit floor (x=10..15, y=1)
	msim.call(&"paint_box", Vector3i(0, 2, 2), Vector3i(5, 4, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(6, 2, 2), Vector3i(9, 3, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 4, 2), Vector3i(16, 7, 3), id_stone, true)   # North cheek wall
	msim.call(&"paint_box", Vector3i(0, 4, 6), Vector3i(16, 7, 7), id_stone, true)   # South cheek wall
	msim.call(&"paint_box", Vector3i(0, 4, 3), Vector3i(0, 7, 6), id_stone, true)    # West furnace backwall
	msim.call(&"paint_box", Vector3i(16, 2, 3), Vector3i(16, 7, 6), id_stone, true)  # East pit cheek wall
	# Hollow sunken bell pit cavity (x=10..15, y=2..7, z=4..5)
	msim.call(&"paint_box", Vector3i(10, 2, 4), Vector3i(15, 7, 5), 0, true)

	var pour_c := clampf(float(pour_temp_dc) / 10.0, 400.0, 1400.0)
	var is_hot_molten := pour_temp_dc >= MIN_POUR_TEMP_DC
	var is_cold_shut := pour_temp_dc < COLD_POUR_CRACK_DC

	# 2. Pre-bake refractory launder/pit walls & charge reverberatory hearth!
	if not is_cold_shut:
		for x in range(1, 16):
			for y in range(2, 6):
				for z in range(3, 7):
					msim.call(&"set_temperature", Vector3i(x, y, z), minf(pour_c - 60.0, 1020.0))

	if is_cold_shut:
		# Too cold (< 980°C) -> sluggish partially-frozen bronze solid blocks the launder throat!
		msim.call(&"paint_box", Vector3i(1, 5, 4), Vector3i(5, 6, 5), id_bronze, true)
		for x in range(1, 6):
			for y in range(5, 7):
				for z in range(4, 6):
					msim.call(&"set_temperature", Vector3i(x, y, z), pour_c)
	else:
		# Hot molten reverberatory charge (`>= 1050°C`) flows live through C++ MatterSim launder into sunken pit!
		msim.call(&"paint_box", Vector3i(1, 5, 4), Vector3i(9, 6, 5), id_lava, false)
		msim.call(&"paint_box", Vector3i(1, 7, 4), Vector3i(4, 7, 5), id_fire, false)
		for x in range(1, 10):
			for y in range(4, 7):
				for z in range(4, 6):
					msim.call(&"set_temperature", Vector3i(x, y, z), pour_c)

	var peak_c := pour_c
	var molten_in_mould := 0
	var steam_cells := 0
	var thermal_curve_dc: Array[int] = []
	var mould_pre_quench_c := 22.0
	var mould_post_quench_c := 22.0

	# Phase A: Molten Pouring Steps (18 ticks)
	for step_i in range(18):
		if not is_cold_shut and step_i < 12:
			msim.call(&"paint_box", Vector3i(2, 5, 4), Vector3i(7, 6, 5), id_lava, false)
			for x in range(2, 8):
				for z in range(4, 6):
					msim.call(&"set_temperature", Vector3i(x, 5, z), pour_c)
					msim.call(&"set_temperature", Vector3i(x, 6, z), pour_c)
		msim.call(&"step", 0.05)
		var step_max := 22.0
		var pit_molten := 0
		for x in range(1, 16):
			for y in range(2, 8):
				for z in range(4, 6):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc) and tc > step_max:
						step_max = tc
					if x >= 10:
						var mid := int(msim.call(&"get_cell", p))
						if mid == id_lava or mid == id_bronze:
							pit_molten += 1
						if tc > mould_pre_quench_c:
							mould_pre_quench_c = tc
		if step_max > peak_c:
			peak_c = step_max
		if pit_molten > molten_in_mould:
			molten_in_mould = pit_molten
		thermal_curve_dc.append(int(round(step_max * 10.0)))

	# Phase B: Cooling / Annealing vs Rapid Water-Quench Shock (10 ticks)
	var cmode := cooling_mode.strip_edges().to_lower()
	if cmode == "water_quench":
		# Flooding cold 18°C water onto superheated 1050°C+ bell cope generates live C++ MatterSim steam & thermal shock!
		for x in range(10, 16):
			for z in range(4, 6):
				msim.call(&"set_cell", Vector3i(x, 4, z), id_water, false)
				msim.call(&"set_cell", Vector3i(x, 5, z), id_water, false)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 95.0)
				msim.call(&"set_temperature", Vector3i(x, 5, z), 25.0)
	elif cmode == "forced_air_rapid":
		for x in range(10, 16):
			for y in range(2, 7):
				for z in range(4, 6):
					msim.call(&"set_temperature", Vector3i(x, y, z), 140.0)

	mould_post_quench_c = mould_pre_quench_c
	for _q in range(10):
		msim.call(&"step", 0.05)
		var q_min := 9999.0
		var q_steam := 0
		for x in range(9, 16):
			for y in range(2, 10):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_steam:
						q_steam += 1
					if x >= 10 and y <= 6 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc < q_min:
							q_min = tc
		if q_steam > steam_cells:
			steam_cells = q_steam
		if q_min < mould_post_quench_c:
			mould_post_quench_c = q_min

	var peak_dc := int(round(peak_c * 10.0))
	var shock_delta_dc := maxi(0, int(round((mould_pre_quench_c - mould_post_quench_c) * 10.0)))
	if cmode == "slow_loam_anneal":
		# Insulated baked clay loam prevents rapid thermal gradient (< 120°C shock)
		shock_delta_dc = mini(shock_delta_dc, 850)

	var alloy_ok := (copper_bp + tin_bp == BPS_MAX) and (tin_bp >= MIN_TRUE_TIN_BP and tin_bp <= MAX_TRUE_TIN_BP)
	var pour_ok := is_hot_molten and peak_dc >= MIN_POUR_TEMP_DC and molten_in_mould > 0
	var anneal_ok := (cmode == "slow_loam_anneal") and steam_cells == 0

	return {
		"ok": true,
		"copper_bp": copper_bp,
		"tin_bp": tin_bp,
		"pour_temp_dc": pour_temp_dc,
		"cooling_mode": cmode,
		"peak_temp_dc": peak_dc,
		"molten_cells_in_mould": molten_in_mould,
		"steam_cells": steam_cells,
		"thermal_shock_delta_dc": shock_delta_dc,
		"pour_ok": pour_ok,
		"alloy_ok": alloy_ok,
		"anneal_ok": anneal_ok,
		"clean_cast": pour_ok and alloy_ok and anneal_ok,
		"thermal_curve_dc": thermal_curve_dc,
	}


## Casts a Cathedral Bourdon Bell using live C++ `MatterSim` reverberatory metallurgy!
##   - True 78/22 Cu-Sn + `>= 1050°C` + `slow_loam_anneal` -> `true_pitch_accepted` + promoted `$i64`
##     `ItemLedger` **Cathedral Bourdon Bell** (`<= 5 cents` harmonic pitch accuracy, `0 cp` drift!).
##   - Cold pour (`< 980°C`), brittle tin (`> 28% Sn`), dull tin (`< 16%`), or rapid quench ->
##     `bell_casting_cracked` (rejected by Cathedral Chapter, partial scrap recovery only!).
@warning_ignore("integer_division")
func cast_bourdon_bell(
	player_slot: int,
	cathedral_index: int,
	copper_bp: int,
	tin_bp: int,
	pour_temp_dc: int,
	cooling_mode: String,
	ledger: ItemLedger = null,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if cathedrals.is_empty():
		return {"ok": false, "error": "chronicle_not_bound"}
	if cathedral_index < 0 or cathedral_index >= cathedrals.size():
		return {"ok": false, "error": "invalid_cathedral_index"}
	if copper_bp < 0 or tin_bp < 0 or (copper_bp + tin_bp) != BPS_MAX:
		return {"ok": false, "error": "invalid_alloy_sum_not_10000_bp"}
	var cmode := cooling_mode.strip_edges().to_lower()
	if not (cmode in VALID_COOLING_MODES):
		return {"ok": false, "error": "invalid_cooling_mode"}

	var st: Dictionary = slots[player_slot]
	if int(st["coin_cp"]) < BELL_CAST_COST_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": BELL_CAST_COST_CP, "available_cp": int(st["coin_cp"])}

	var cath: Dictionary = cathedrals[cathedral_index]
	var c_sid := int(cath["chronicle_settlement_id"])
	var bell_id := _alloc_bell_id(player_slot, c_sid)

	# Deduct foundry bronze charge & firewood cost -> vendor sink
	st["coin_cp"] = int(st["coin_cp"]) - BELL_CAST_COST_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + BELL_CAST_COST_CP
	vendor_sink_cp += BELL_CAST_COST_CP
	_sync_ledger_coin_delta(ledger, player_slot, -BELL_CAST_COST_CP)
	current_tick += 360
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Execute LIVE C++ MatterSim Bell-Bronze Pouring & Annealing/Quench Probe!
	var probe := {}
	if run_live_matter:
		probe = run_bell_bronze_casting_matter_probe(copper_bp, tin_bp, pour_temp_dc, cmode)

	# Diagnose metallurgical & thermal failure modes!
	var crack_reasons: Array[String] = []
	if pour_temp_dc < COLD_POUR_CRACK_DC:
		crack_reasons.append("cold_pour_below_980c")
	elif pour_temp_dc < MIN_POUR_TEMP_DC:
		crack_reasons.append("underheated_pour_below_1050c")
	if tin_bp > BRITTLE_TIN_BP:
		crack_reasons.append("brittle_high_tin_alloy")
	elif tin_bp < DULL_TIN_BP:
		crack_reasons.append("low_tin_dull_tone")
	elif tin_bp < MIN_TRUE_TIN_BP or tin_bp > MAX_TRUE_TIN_BP:
		crack_reasons.append("off_ratio_cu_sn_alloy")
	if cmode == "water_quench" or cmode == "forced_air_rapid":
		crack_reasons.append("thermal_shock_quench")
	if run_live_matter and bool(probe.get("ok", false)):
		if int(probe.get("molten_cells_in_mould", 0)) <= 0 and not ("cold_pour_below_980c" in crack_reasons):
			crack_reasons.append("mould_fill_failure")
		if int(probe.get("steam_cells", 0)) > 0 and not ("thermal_shock_quench" in crack_reasons):
			crack_reasons.append("steam_quench_fracture")

	var is_cracked := not crack_reasons.is_empty()
	var tin_dev := absi(tin_bp - IDEAL_TIN_BP)
	var temp_bonus := 0 if pour_temp_dc >= 11000 else 1
	var pitch_cents := (1 + (tin_dev / 120) + temp_bonus) if not is_cracked else (52 + (tin_dev / 60) + crack_reasons.size() * 14)
	var resonance_bp := clampi(9850 - tin_dev, 9200, 9900) if not is_cracked else clampi(2400 - crack_reasons.size() * 400, 800, 3200)
	var bell_name := "Great Bourdon of %s" % String(cath["settlement_name"])

	if is_cracked:
		# BELL CASTING CRACKED — Commission Rejected by Cathedral Chapter, Scrap Recovery Only!
		st["cracked_bells_count"] = int(st["cracked_bells_count"]) + 1
		st["coin_cp"] = int(st["coin_cp"]) + BELL_SCRAP_RECOVERY_CP
		st["scrap_recovery_cp"] = int(st["scrap_recovery_cp"]) + BELL_SCRAP_RECOVERY_CP
		total_scrap_recovery_cp += BELL_SCRAP_RECOVERY_CP
		_sync_ledger_coin_delta(ledger, player_slot, BELL_SCRAP_RECOVERY_CP)

		var c_rec := {
			"bell_id": bell_id,
			"ledger_item_id": 0,
			"hallmark_id": 0,
			"owner_slot": player_slot,
			"owner_name": String(st["name"]),
			"cathedral_index": cathedral_index,
			"chronicle_settlement_id": c_sid,
			"settlement_name": String(cath["settlement_name"]),
			"cathedral_name": String(cath["cathedral_name"]),
			"bell_name": bell_name + " [CRACKED]",
			"copper_bp": copper_bp,
			"tin_bp": tin_bp,
			"pour_temp_dc": pour_temp_dc,
			"peak_matter_temp_dc": int(probe.get("peak_temp_dc", pour_temp_dc)),
			"cooling_mode": cmode,
			"pitch_cents": pitch_cents,
			"resonance_bp": resonance_bp,
			"status": "bell_casting_cracked",
			"accepted": false,
			"cracked": true,
			"crack_reasons": crack_reasons,
			"commission_paid_cp": 0,
			"scrap_recovered_cp": BELL_SCRAP_RECOVERY_CP,
			"times_rung": 0,
			"cast_tick": current_tick,
			"cast_year": current_year,
		}
		bells[bell_id] = c_rec
		(st["owned_bell_ids"] as Array).append(bell_id)

		var fmsg := "BELL CASTING CRACKED (%s) at %s! Sour +%d cents discordant tone (%d/%d Cu-Sn, %d.%d°C, %s) — Chapter rejected commission; %d cp scrap recovered." % [
			", ".join(crack_reasons), String(cath["cathedral_name"]), pitch_cents,
			copper_bp / 100, tin_bp / 100, pour_temp_dc / 10, absi(pour_temp_dc % 10), cmode, BELL_SCRAP_RECOVERY_CP
		]
		_push_horology_notice(player_slot, "event.FireStarted", c_sid, fmsg, 0.90, true)
		_push_horology_notice(player_slot, "deed.BuildingDamaged", c_sid, fmsg, 0.85, false)
		_record_incident(player_slot, bell_id, "bell_casting_cracked", pitch_cents, fmsg)
		_log_command(player_slot, &"horology_cast_bourdon_bell", bell_id,
			"CRACKED bell (%s, +%d cents, scrap %d cp)" % [",".join(crack_reasons), pitch_cents, BELL_SCRAP_RECOVERY_CP])

		return {
			"ok": false,
			"error": "bell_casting_cracked",
			"status": "bell_casting_cracked",
			"bell_id": bell_id,
			"ledger_item_id": 0,
			"pitch_cents": pitch_cents,
			"resonance_bp": resonance_bp,
			"crack_reasons": crack_reasons,
			"scrap_recovered_cp": BELL_SCRAP_RECOVERY_CP,
			"matter_probe": probe,
			"bell": c_rec.duplicate(true),
		}

	# TRUE-PITCH ACCEPTED! Pay Cathedral Chapter Commission (`0 cp` drift!) & Mint Promoted `$i64` ItemLedger Bourdon Bell!
	var gross_cp := (BELL_ACCEPT_COMMISSION_CP * int(cath["patronage_bp"])) / BPS_MAX
	var g_tax_cp := (gross_cp * int(cath["guild_tax_bp"])) / BPS_MAX
	var net_cp := gross_cp - g_tax_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["commission_gross_cp"] = int(st["commission_gross_cp"]) + gross_cp
	st["guild_tax_paid_cp"] = int(st["guild_tax_paid_cp"]) + g_tax_cp
	guild_treasury_cp += g_tax_cp
	total_commission_gross_cp += gross_cp
	_sync_ledger_coin_delta(ledger, player_slot, net_cp)

	var ledger_item_id := 0
	var item_promoted := false
	var item_quality := 228
	if ledger != null and ledger.is_slot_active(player_slot):
		var m_res := _mint_horology_item_into_ledger(
			ledger, player_slot, st, String(cath["settlement_name"]),
			"arm.great_helm", bell_name, "cathedral_bourdon_bell_78_22_true_pitch",
			[
				{"material": "cuprous.bronze", "share": 0.75},
				{"material": "cuprous.copper", "share": 0.125},
				{"material": "noble.gold", "share": 0.125},
			],
			{
				"bell_id": bell_id,
				"alloy_cu_bp": copper_bp,
				"alloy_sn_bp": tin_bp,
				"pour_temp_dc": pour_temp_dc,
				"pitch_cents": pitch_cents,
				"resonance_bp": resonance_bp,
				"cooling_mode": cmode,
			}
		)
		if bool(m_res.get("ok", false)):
			ledger_item_id = int(m_res["item_id"])
			item_promoted = bool(m_res["promoted"])
			item_quality = int(m_res["quality"])

	var a_rec := {
		"bell_id": bell_id,
		"ledger_item_id": ledger_item_id,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"cathedral_index": cathedral_index,
		"chronicle_settlement_id": c_sid,
		"settlement_name": String(cath["settlement_name"]),
		"cathedral_name": String(cath["cathedral_name"]),
		"bell_name": bell_name,
		"copper_bp": copper_bp,
		"tin_bp": tin_bp,
		"pour_temp_dc": pour_temp_dc,
		"peak_matter_temp_dc": int(probe.get("peak_temp_dc", pour_temp_dc)),
		"cooling_mode": cmode,
		"pitch_cents": pitch_cents,
		"resonance_bp": resonance_bp,
		"quality": item_quality,
		"promoted": item_promoted,
		"status": "true_pitch_accepted",
		"accepted": true,
		"cracked": false,
		"crack_reasons": [],
		"commission_paid_cp": net_cp,
		"guild_tax_cp": g_tax_cp,
		"scrap_recovered_cp": 0,
		"times_rung": 0,
		"cast_tick": current_tick,
		"cast_year": current_year,
	}
	bells[bell_id] = a_rec
	(st["owned_bell_ids"] as Array).append(bell_id)
	(cath["installed_bell_ids"] as Array).append(bell_id)
	st["accepted_bells_count"] = int(st["accepted_bells_count"]) + 1
	st["civic_prestige"] = int(st["civic_prestige"]) + 95

	_push_horology_notice(player_slot, "deed.Build", c_sid,
		"TRUE-PITCH BOURDON BELL ACCEPTED! %s cast at %d.%d°C (78/22 Cu-Sn, ±%d cents) raised into %s (+%d cp)." % [
			bell_name, pour_temp_dc / 10, absi(pour_temp_dc % 10), pitch_cents, String(cath["cathedral_name"]), net_cp
		], 0.88, true)
	_log_command(player_slot, &"horology_cast_bourdon_bell", bell_id,
		"ACCEPTED %s (±%d cents, %d.%d°C, net %d cp)" % [bell_name, pitch_cents, pour_temp_dc / 10, absi(pour_temp_dc % 10), net_cp])

	return {
		"ok": true,
		"status": "true_pitch_accepted",
		"bell_id": bell_id,
		"ledger_item_id": ledger_item_id,
		"item_promoted": item_promoted,
		"pitch_cents": pitch_cents,
		"resonance_bp": resonance_bp,
		"gross_commission_cp": gross_cp,
		"guild_tax_cp": g_tax_cp,
		"net_commission_cp": net_cp,
		"matter_probe": probe,
		"bell": a_rec.duplicate(true),
	}


# ===================================================================== 4. Precision Mariner's Astrolabe & Pocket Chronometer (`-55%` Navigation Drift!)

@warning_ignore("integer_division")
func craft_nav_instrument(
	player_slot: int,
	instrument_kind: String,
	brass_purity_bp: int,
	graduation_precision_bp: int,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var kind := instrument_kind.strip_edges().to_lower()
	if not INSTRUMENT_SPECS.has(kind):
		return {"ok": false, "error": "unknown_instrument_kind"}

	var spec: Dictionary = INSTRUMENT_SPECS[kind]
	var st: Dictionary = slots[player_slot]
	var cost_cp := int(spec["craft_cost_cp"])
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(st["coin_cp"])}

	var purity := clampi(brass_purity_bp, 4000, BPS_MAX)
	var grad := clampi(graduation_precision_bp, 4000, BPS_MAX)
	if purity < 7000 or grad < 7000:
		return {"ok": false, "error": "instrument_below_navigational_grade", "purity_bp": purity, "graduation_bp": grad}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)
	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var iid := _alloc_instrument_id(player_slot, kind)
	var setl_name := String((cathedrals[0] as Dictionary)["settlement_name"]) if not cathedrals.is_empty() else "Guild Workshop"
	var disp_name := "%s (%s)" % [String(spec["title"]), setl_name]

	var ledger_item_id := 0
	var item_promoted := false
	var item_quality := 224
	if ledger != null and ledger.is_slot_active(player_slot):
		var m_res := _mint_horology_item_into_ledger(
			ledger, player_slot, st, setl_name,
			String(spec["base_item"]), disp_name, String(spec["promotion_reason"]),
			[
				{"material": "cuprous.bronze", "share": 0.75},
				{"material": "noble.gold", "share": 0.25},
			],
			{
				"horology_instrument_id": iid,
				"instrument_kind": kind,
				"brass_purity_bp": purity,
				"graduation_precision_bp": grad,
				"nav_drift_cut_bp": int(spec["drift_cut_bp"]),
			}
		)
		if bool(m_res.get("ok", false)):
			ledger_item_id = int(m_res["item_id"])
			item_promoted = bool(m_res["promoted"])
			item_quality = int(m_res["quality"])

	var irec := {
		"instrument_id": iid,
		"ledger_item_id": ledger_item_id,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"instrument_kind": kind,
		"display_name": disp_name,
		"brass_purity_bp": purity,
		"graduation_precision_bp": grad,
		"drift_cut_bp": int(spec["drift_cut_bp"]),
		"quality": item_quality,
		"promoted": item_promoted,
		"crafted_tick": current_tick,
		"crafted_year": current_year,
	}
	instruments[iid] = irec
	(st["owned_instrument_ids"] as Array).append(iid)
	st["civic_prestige"] = int(st["civic_prestige"]) + 40

	_log_command(player_slot, &"horology_craft_nav_instrument", iid,
		"Crafted %s (purity=%d bp, grad=%d bp, ledger=0x%s)" % [kind, purity, grad, RealmRng.to_hex64(ledger_item_id).substr(0, 10)])

	return {
		"ok": true,
		"instrument_id": iid,
		"ledger_item_id": ledger_item_id,
		"item_promoted": item_promoted,
		"instrument_kind": kind,
		"drift_cut_bp": int(spec["drift_cut_bp"]),
		"cost_cp": cost_cp,
		"instrument": irec.duplicate(true),
	}


## Computes exact fixed-point navigation drift cut (`0 bp`, `3000 bp`, `3500 bp`, or `5500 bp` = `-55%`!)
## for `player_slot`, verifying promoted `$i64` `ItemLedger` ownership when `ledger` is supplied!
func compute_slot_nav_drift_cut_bp(player_slot: int, ledger: ItemLedger = null) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"has_astrolabe": false, "has_chronometer": false, "drift_cut_bp": 0, "astrolabe_item_id": 0, "chronometer_item_id": 0}
	var st: Dictionary = slots[player_slot]
	var has_astro := false
	var has_chrono := false
	var astro_lid := 0
	var chrono_lid := 0
	for iid_v in (st["owned_instrument_ids"] as Array):
		var iid := int(iid_v)
		if not instruments.has(iid):
			continue
		var irec: Dictionary = instruments[iid]
		var lid := int(irec["ledger_item_id"])
		var verified_in_ledger := true
		if ledger != null and lid != 0:
			var obj: ItemModel = ledger.get_item(player_slot, lid)
			verified_in_ledger = (obj != null and obj.promoted)
		if not verified_in_ledger:
			continue
		if String(irec["instrument_kind"]) == "mariners_astrolabe":
			has_astro = true
			astro_lid = lid
		elif String(irec["instrument_kind"]) == "pocket_chronometer":
			has_chrono = true
			chrono_lid = lid

	var cut_bp := 0
	if has_astro and has_chrono:
		cut_bp = COMBINED_NAV_DRIFT_CUT_BP   # Exact -55.00% combined open-ocean / fog navigation drift cut!
	elif has_astro:
		cut_bp = ASTROLABE_DRIFT_CUT_BP      # -35.00%
	elif has_chrono:
		cut_bp = CHRONOMETER_DRIFT_CUT_BP    # -30.00%
	return {
		"has_astrolabe": has_astro,
		"has_chronometer": has_chrono,
		"drift_cut_bp": cut_bp,
		"astrolabe_item_id": astro_lid,
		"chronometer_item_id": chrono_lid,
	}


## Live Cross-System Bridge into BOTH `MaritimeShippingSim` & `CartographySim`!
## Demonstrates exact `-55%` reduction in open-ocean / fog navigation drift & hazard when `player_slot`
## carries promoted `$i64` Brass Mariner's Astrolabe & Pocket Spring Chronometer!
@warning_ignore("integer_division")
func evaluate_navigation_with_instruments(
	player_slot: int,
	maritime_sim: MaritimeShippingSim,
	origin_port_id: int,
	dest_port_id: int,
	carto_sim: CartographySim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if maritime_sim == null:
		return {"ok": false, "error": "null_maritime_sim"}

	var nav := maritime_sim.compute_lane_navigation(origin_port_id, dest_port_id, "cog")
	if not bool(nav.get("ok", false)):
		return nav

	var inst_info := compute_slot_nav_drift_cut_bp(player_slot, ledger)
	var cut_bp := int(inst_info["drift_cut_bp"])
	var residual_bp := BPS_MAX - cut_bp   # 4500 bp (= 45%) when cut_bp == 5500 bp (-55%!)

	# Maritime open-ocean / fog hazard & open-sea distance drift (meters)
	var base_hazard_bps := int(nav["effective_hazard_bps"])
	var mitigated_hazard_bps := (base_hazard_bps * residual_bp) / BPS_MAX
	var lane_dist_m := int(nav["distance_m"])
	var weather_s := String(nav.get("weather_state", "clear"))
	var fog_drift_factor_bp := 1800 if (weather_s == "fog" or weather_s == "storm" or weather_s == "blizzard") else 600
	var base_ocean_drift_m := maxi(100, (lane_dist_m * fog_drift_factor_bp) / BPS_MAX)
	var mitigated_ocean_drift_m := (base_ocean_drift_m * residual_bp) / BPS_MAX

	# Live CartographySim fog dead-reckoning & charting error coupling!
	var carto_vis_bps := BPS_MAX
	var carto_base_error_m := 240
	if carto_sim != null:
		carto_vis_bps = carto_sim.get_weather_visibility_mult_bps()
		# Fog halves sight radius (5000 bp) -> doubles base charting dead-reckoning drift (480 m)!
		carto_base_error_m = (240 * BPS_MAX) / maxi(2500, carto_vis_bps)
	var carto_mitigated_error_m := (carto_base_error_m * residual_bp) / BPS_MAX

	return {
		"ok": true,
		"player_slot": player_slot,
		"weather_state": weather_s,
		"has_astrolabe": bool(inst_info["has_astrolabe"]),
		"has_chronometer": bool(inst_info["has_chronometer"]),
		"astrolabe_item_id": int(inst_info["astrolabe_item_id"]),
		"chronometer_item_id": int(inst_info["chronometer_item_id"]),
		"drift_cut_bp": cut_bp,
		"maritime_base_hazard_bps": base_hazard_bps,
		"maritime_mitigated_hazard_bps": mitigated_hazard_bps,
		"maritime_base_drift_m": base_ocean_drift_m,
		"maritime_mitigated_drift_m": mitigated_ocean_drift_m,
		"cartography_weather_vis_bps": carto_vis_bps,
		"cartography_base_error_m": carto_base_error_m,
		"cartography_mitigated_error_m": carto_mitigated_error_m,
	}


# ===================================================================== 5. Cathedral Tocsins & Live CraftGuildSim Masterwork Hallmarking

## Rings an accepted Cathedral Bourdon Bell (`civic_hours`, `eclipse_wonder`, `pestilence_tocsin`,
## `invasion_tocsin`) across `NoticeFeed` and optionally stamps a real `$i64` `CraftGuildSim`
## Masterwork Hallmark onto the promoted Bourdon Bell (or `override_item_id` Astrolabe/Chronometer)!
@warning_ignore("integer_division")
func ring_tocsin_and_hallmark(
	player_slot: int,
	bell_id: int,
	ring_reason: String,
	submit_guild_hallmark: bool,
	guild_sim: CraftGuildSim = null,
	ledger: ItemLedger = null,
	guild_id: int = 0,
	override_item_id: int = 0
) -> Dictionary:
	var auth := _require_bell_owner(player_slot, bell_id)
	if not bool(auth["ok"]):
		return auth
	var reason := ring_reason.strip_edges().to_lower()
	if not (reason in VALID_RING_REASONS):
		return {"ok": false, "error": "invalid_ring_reason"}

	var b: Dictionary = bells[bell_id]
	if bool(b["cracked"]) or not bool(b["accepted"]):
		return {"ok": false, "error": "cannot_ring_cracked_bell", "status": String(b["status"])}

	var st: Dictionary = slots[player_slot]
	var cath: Dictionary = cathedrals[int(b["cathedral_index"])]
	var c_sid := int(b["chronicle_settlement_id"])

	b["times_rung"] = int(b["times_rung"]) + 1
	st["tocsins_rung"] = int(st["tocsins_rung"]) + 1
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 60

	var notice_kind := "event.SpellDiscovered"
	var msg := ""
	match reason:
		"civic_hours":
			notice_kind = "event.SpellDiscovered"
			msg = "BOURDON CIVIC HOURS: %s tolls the canonical hours over %s (±%d cents true pitch)." % [
				String(b["bell_name"]), String(b["settlement_name"]), int(b["pitch_cents"])
			]
		"eclipse_wonder":
			notice_kind = "event.SpellDiscovered"
			msg = "ECLIPSE CARILLON PEAL: %s chimes across %s in exact synchrony with the Cathedral Astronomical Clock!" % [
				String(b["bell_name"]), String(b["settlement_name"])
			]
		"pestilence_tocsin":
			notice_kind = "event.Plague"
			msg = "PESTILENCE TOCSIN! %s sounds the solemn quarantine warning across %s — gates & lazarettos alerted!" % [
				String(b["bell_name"]), String(b["settlement_name"])
			]
		"invasion_tocsin":
			notice_kind = "event.ThreatEscalated"
			msg = "INVASION TOCSIN! %s rings the urgent alarm peal across %s — militia rally to the walls!" % [
				String(b["bell_name"]), String(b["settlement_name"])
			]

	_push_horology_notice(player_slot, notice_kind, c_sid, msg, 0.92, true)
	tocsin_log.append({
		"seq": tocsin_log.size() + 1,
		"tick": current_tick,
		"player_slot": player_slot,
		"bell_id": bell_id,
		"reason": reason,
		"summary": msg,
	})

	# Optional Live CraftGuildSim Masterwork Hallmarking (`0 cp` drift!)
	var hallmark_res := {}
	var hallmark_bonus_net := 0
	if submit_guild_hallmark and guild_sim != null and ledger != null:
		var target_item_id := override_item_id if override_item_id != 0 else int(b["ledger_item_id"])
		var target_gid := guild_id
		if target_gid == 0:
			target_gid = guild_sim.get_guild_id_by_slug("goldsmiths")
			if target_gid == 0:
				target_gid = guild_sim.get_guild_id_by_slug("smiths")
		if target_item_id != 0 and target_gid != 0:
			hallmark_res = guild_sim.submit_command(player_slot, &"guild_submit_masterwork", {
				"guild_id": target_gid,
				"item_id": target_item_id,
			}, ledger)
			if bool(hallmark_res.get("ok", false)):
				var hm_id := int(hallmark_res["hallmark_id"])
				var hm_stamp := String(hallmark_res["hallmark_stamp"])
				if override_item_id == 0:
					b["hallmark_id"] = hm_id
					b["hallmark_stamp"] = hm_stamp
				else:
					for iid_v in (st["owned_instrument_ids"] as Array):
						var iid := int(iid_v)
						if instruments.has(iid) and int((instruments[iid] as Dictionary)["ledger_item_id"]) == target_item_id:
							(instruments[iid] as Dictionary)["hallmark_id"] = hm_id
							(instruments[iid] as Dictionary)["hallmark_stamp"] = hm_stamp
				(st["hallmarked_item_ids"] as Array).append(target_item_id)
				var hb_gross := GUILD_HALLMARK_BONUS_CP
				var hb_tax := (hb_gross * int(cath["guild_tax_bp"])) / BPS_MAX
				hallmark_bonus_net = hb_gross - hb_tax
				st["coin_cp"] = int(st["coin_cp"]) + hallmark_bonus_net
				st["commission_gross_cp"] = int(st["commission_gross_cp"]) + hb_gross
				st["guild_tax_paid_cp"] = int(st["guild_tax_paid_cp"]) + hb_tax
				guild_treasury_cp += hb_tax
				total_commission_gross_cp += hb_gross
				st["civic_prestige"] = int(st["civic_prestige"]) + 60
				_sync_ledger_coin_delta(ledger, player_slot, hallmark_bonus_net)
				_record_incident(player_slot, bell_id, "guild_hallmarked", int(hallmark_res.get("trial_score_bp", 0)),
					"Hallmarked %s via CraftGuildSim (%s)" % [String(hallmark_res.get("display_name", "")), hm_stamp])

	_log_command(player_slot, &"horology_ring_tocsin_and_hallmark", bell_id,
		"Rung %s (%s) hallmark=%s" % [String(b["bell_name"]), reason, str(bool(hallmark_res.get("ok", false)))])

	return {
		"ok": true,
		"bell_id": bell_id,
		"ring_reason": reason,
		"times_rung": int(b["times_rung"]),
		"notice_text": msg,
		"hallmark_ok": bool(hallmark_res.get("ok", false)),
		"hallmark_result": hallmark_res,
		"hallmark_bonus_net_cp": hallmark_bonus_net,
	}


# ===================================================================== Internal ItemLedger Minting, Ownership & Notice Helpers

func _mint_horology_item_into_ledger(
	ledger: ItemLedger,
	player_slot: int,
	st: Dictionary,
	settlement_name: String,
	base_item: String,
	display_name: String,
	promo_reason: String,
	inputs: Array,
	horology_meta: Dictionary
) -> Dictionary:
	var cult := String(st["culture_id"])
	var lres := ledger.submit_command(player_slot, "forge_item", {
		"base": base_item,
		"inputs": inputs,
		"process": {
			"hs": "hs.charcoal",
			"bellows": true,
			"quench": "q.air",
			"temper": "t.bronze",
			"folds": 2,
			"skill": 96,
			"tool_q": 0.98,
			"station": "st.guild_forge",
		},
		"culture": cult,
	})
	if not bool(lres.get("ok", false)):
		return {"ok": false, "error": String(lres.get("error", "ledger_mint_failed"))}

	var iid := int(lres["item_id"])
	var item_obj: ItemModel = ledger.get_item(player_slot, iid)
	var qual := 220
	var promoted := false
	if item_obj != null:
		var stats: Dictionary = item_obj.craft_profile.get("stats", {})
		qual = int(stats.get("quality", 220))
		item_obj.craft_profile["horology_meta"] = horology_meta.duplicate(true)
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


func _require_clock_owner(player_slot: int, clock_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not clocks.has(clock_id):
		return {"ok": false, "error": "unknown_clock_id"}
	var clk: Dictionary = clocks[clock_id]
	if int(clk["owner_slot"]) != player_slot:
		return {"ok": false, "error": "clock_not_owned", "owner_slot": int(clk["owner_slot"])}
	return {"ok": true}


func _require_bell_owner(player_slot: int, bell_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not bells.has(bell_id):
		return {"ok": false, "error": "unknown_bell_id"}
	var b: Dictionary = bells[bell_id]
	if int(b["owner_slot"]) != player_slot:
		return {"ok": false, "error": "bell_not_owned", "owner_slot": int(b["owner_slot"])}
	return {"ok": true}


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_horology_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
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


# ===================================================================== 6. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var clk_out: Dictionary = {}
	for cid: int in _sorted_int_keys(clocks):
		clk_out[RealmRng.to_hex64(cid)] = (clocks[cid] as Dictionary).duplicate(true)

	var bell_out: Dictionary = {}
	for bid: int in _sorted_int_keys(bells):
		bell_out[RealmRng.to_hex64(bid)] = (bells[bid] as Dictionary).duplicate(true)

	var inst_out: Dictionary = {}
	for iid: int in _sorted_int_keys(instruments):
		inst_out[RealmRng.to_hex64(iid)] = (instruments[iid] as Dictionary).duplicate(true)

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
		"next_clock_seq": next_clock_seq,
		"next_bell_seq": next_bell_seq,
		"next_instrument_seq": next_instrument_seq,
		"next_commission_seq": next_commission_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_commission_gross_cp": total_commission_gross_cp,
		"total_scrap_recovery_cp": total_scrap_recovery_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"cathedrals": cathedrals.duplicate(true),
		"slots": sl_out,
		"clocks": clk_out,
		"bells": bell_out,
		"instruments": inst_out,
		"tocsin_log": tocsin_log.duplicate(true),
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

	var new_clks: Dictionary = {}
	var clk_in: Variant = snap.get("clocks", {})
	if not (clk_in is Dictionary):
		return {"ok": false, "error": "corrupt_clocks_table"}
	for ck: String in _sorted_str_keys(clk_in as Dictionary):
		var cd_v: Variant = (clk_in as Dictionary)[ck]
		if not (cd_v is Dictionary):
			return {"ok": false, "error": "corrupt_clock_entry:%s" % ck}
		var cd: Dictionary = (cd_v as Dictionary).duplicate(true)
		var cid := int(cd.get("clock_id", 0))
		if RealmRng.to_hex64(cid) != ck:
			return {"ok": false, "error": "clock_id_key_mismatch:%s" % ck}
		new_clks[cid] = cd

	var new_bells: Dictionary = {}
	var bell_in: Variant = snap.get("bells", {})
	if not (bell_in is Dictionary):
		return {"ok": false, "error": "corrupt_bells_table"}
	for bk: String in _sorted_str_keys(bell_in as Dictionary):
		var bd_v: Variant = (bell_in as Dictionary)[bk]
		if not (bd_v is Dictionary):
			return {"ok": false, "error": "corrupt_bell_entry:%s" % bk}
		var bd: Dictionary = (bd_v as Dictionary).duplicate(true)
		var bid := int(bd.get("bell_id", 0))
		if RealmRng.to_hex64(bid) != bk:
			return {"ok": false, "error": "bell_id_key_mismatch:%s" % bk}
		new_bells[bid] = bd

	var new_insts: Dictionary = {}
	var inst_in: Variant = snap.get("instruments", {})
	if not (inst_in is Dictionary):
		return {"ok": false, "error": "corrupt_instruments_table"}
	for ik: String in _sorted_str_keys(inst_in as Dictionary):
		var id_v: Variant = (inst_in as Dictionary)[ik]
		if not (id_v is Dictionary):
			return {"ok": false, "error": "corrupt_instrument_entry:%s" % ik}
		var id_d: Dictionary = (id_v as Dictionary).duplicate(true)
		var iid := int(id_d.get("instrument_id", 0))
		if RealmRng.to_hex64(iid) != ik:
			return {"ok": false, "error": "instrument_id_key_mismatch:%s" % ik}
		new_insts[iid] = id_d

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
	next_clock_seq = int(snap.get("next_clock_seq", 1))
	next_bell_seq = int(snap.get("next_bell_seq", 1))
	next_instrument_seq = int(snap.get("next_instrument_seq", 1))
	next_commission_seq = int(snap.get("next_commission_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_commission_gross_cp = int(snap.get("total_commission_gross_cp", 0))
	total_scrap_recovery_cp = int(snap.get("total_scrap_recovery_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	cathedrals.clear()
	for cv in (snap.get("cathedrals", []) as Array):
		if cv is Dictionary:
			cathedrals.append((cv as Dictionary).duplicate(true))

	slots = new_slots
	clocks = new_clks
	bells = new_bells
	instruments = new_insts

	tocsin_log.clear()
	for tv in (snap.get("tocsin_log", []) as Array):
		if tv is Dictionary:
			tocsin_log.append((tv as Dictionary).duplicate(true))

	incident_log.clear()
	for iv in (snap.get("incident_log", []) as Array):
		if iv is Dictionary:
			incident_log.append((iv as Dictionary).duplicate(true))

	command_history.clear()
	for hv in (snap.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs HorologyBellSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot horology purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "horology_bells_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("horology_bells_v1"),
		"game_build": "realmgdx-horology-bells-1",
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
			"format": "realm-horology-bell-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into HorologyBellSim (+ optional ItemLedger).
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

	var sim := HorologyBellSim.new()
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
