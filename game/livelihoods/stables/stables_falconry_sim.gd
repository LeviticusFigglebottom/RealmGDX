class_name StablesFalconrySim
extends RefCounted
## Pure Fixed-Point Integer Warhorse Stud Farms, Falconry Mews, Hunting Hound Kennels &
## Companion Steed Bonding Engine natively inside `game/livelihoods/stables/` for REALM: Living World.
##
## Features:
##   - 6 medieval companion breeds across 3 husbandry guilds:
##       * Equines: `destrier`, `courser`, `palfrey`
##       * Raptors: `gyrfalcon`, `peregrine`
##       * Hounds:  `scent_hound`
##   - Mendelian / Fixed-Point Bloodline Genetics & Breeding (`cp` & `bp` 0..10000):
##       * 4 heritable traits (`speed_bp`, `stamina_bp`, `courage_bp`, `temperament_bp`),
##         dominant/recessive coat/plumage morph alleles, full pedigree tree (`sire_id`, `dam_id`,
##         `generation`, `bloodline_name`), strict inbreeding depression guard (`inbred_penalty_bp`),
##         cross-slot stud fee accounting, and promoted `$i64` `ItemLedger` Registered Pedigree Deeds!
##   - Companion Bonding, Training & Care Loop:
##       * Grooming, Farrier shoeing, hawking jesses & lure drills, scent-hound drills, Masterwork
##         Caparison Barding crafting (promoted `$i64` `ItemLedger` + live `HeraldryGenerator` blazon),
##         and daily/winter fodder & blanket upkeep coupled to live `WeatherClimateSim` & `FullNeedsDiseaseSim`.
##       * Winter blizzard surges upkeep 2x; neglect or riding lame in blizzards triggers `hoof_rot` /
##         `frounce` (blocking charges/races/hawking until cured by the Farrier/Falconer) + `NoticeFeed` alerts.
##   - Live Subsystem Couplings:
##       * C++ `Chronicle` GDExtension (noble stud estates, borderlands breeding settlements, royal
##         tournament circuit & noble Derby rivals)
##       * `HeraldryGenerator` (100% Rule-of-Tincture stud crests, caparisons & falcon hood crests)
##       * `MountedCombatSim` (steed `speed_bp`, `courage_bp`, `stamina_bp` & steel caparison barding
##         directly scale real couched lance charge power & unhorsing resistance)
##       * `FaunaEcologySim` (trained Gyrfalcons/Peregrines boost upland game yields up to +40%,
##         scent hounds boost `red_stag`/`wild_boar` tracking accuracy & warn of `timber_wolf` packs)
##   - 5 Slot-Scoped `CommandOps` with strict 2-player (`slot 0` vs `slot 1`) isolation and lossless
##     `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-stables-falconry/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-bit positive 64-bit ID tags (> 2^53) exercising lossless `$i64` JSON encoding in Format-3 `.rlmsav`.
const COMPANION_ID_TAG := 0x21 << 56
const DERBY_ID_TAG     := 0x22 << 56
const HUNT_ID_TAG      := 0x23 << 56
const STUD_TX_TAG      := 0x24 << 56

const INBRED_PENALTY_BP := 1800
const HYBRID_VIGOR_BP := 260
const BREED_STABLE_FEE_CP := 90
const PEDIGREE_DEED_MIN_MEAN_BP := 6200
const CAPARISON_CRAFT_COST_CP := 420
const FARRIER_SHOE_COST_CP := 45
const FARRIER_CURE_COST_CP := 85
const FODDER_UNIT_PRICE_CP := 6
const WINTER_BLANKET_COST_CP := 35
const DERBY_ENTRY_FEE_CP := 120

const STABLES_COMMANDS := [
	[&"stables_breed_companion",    CommandOps.Route.SIM, ["sire_id", "dam_id", "name"],      {"sire_id": TYPE_INT, "dam_id": TYPE_INT, "name": TYPE_STRING}],
	[&"stables_train_and_bond",     CommandOps.Route.SIM, ["companion_id", "activity"],       {"companion_id": TYPE_INT, "activity": TYPE_STRING}],
	[&"stables_deploy_companion",   CommandOps.Route.SIM, ["companion_id", "mission"],        {"companion_id": TYPE_INT, "mission": TYPE_STRING}],
	[&"stables_enter_derby",        CommandOps.Route.SIM, ["companion_id", "event_kind"],     {"companion_id": TYPE_INT, "event_kind": TYPE_STRING}],
	[&"stables_manage_stud_listing",CommandOps.Route.SIM, ["companion_id", "stud_fee_cp"],    {"companion_id": TYPE_INT, "stud_fee_cp": TYPE_INT}],
]

const VALID_SPECIES: Array[String] = [
	"destrier",
	"courser",
	"palfrey",
	"gyrfalcon",
	"peregrine",
	"scent_hound",
]

const VALID_ACTIVITIES: Array[String] = [
	"groom_bond",
	"farrier_shoe",
	"jesses_lure",
	"scent_drill",
	"craft_caparison",
	"feed_rations",
	"treat_ailment",
]

const VALID_MISSIONS: Array[String] = [
	"mounted_charge",
	"upland_hawking",
	"hound_track",
	"wolf_watch",
]

const VALID_DERBY_EVENTS: Array[String] = [
	"steeplechase",
	"hawking_trial",
	"hound_trial",
]

const COMPANION_SPECS := {
	"destrier": {
		"species": "destrier",
		"label": "Royal Destrier Warhorse",
		"category": "equine",
		"travel_breed": "warhorse",
		"daily_fodder": 2,
		"winter_ailment": "hoof_rot",
		"base_traits": {"speed_bp": 6400, "stamina_bp": 7800, "courage_bp": 8400, "temperament_bp": 6800},
		"base_value_cp": 1400,
		"morph_pool": ["dapple_grey", "ebony_black", "blood_bay", "iron_roan"],
		"diorama_id": "royal_warhorse_stable_bay",
	},
	"courser": {
		"species": "courser",
		"label": "Highland Courser Charger",
		"category": "equine",
		"travel_breed": "road_courser",
		"daily_fodder": 2,
		"winter_ailment": "hoof_rot",
		"base_traits": {"speed_bp": 8400, "stamina_bp": 7400, "courage_bp": 7000, "temperament_bp": 6600},
		"base_value_cp": 1050,
		"morph_pool": ["golden_chestnut", "blood_bay", "dapple_grey", "silver_dun"],
		"diorama_id": "royal_warhorse_stable_bay",
	},
	"palfrey": {
		"species": "palfrey",
		"label": "Noble Ambling Palfrey",
		"category": "equine",
		"travel_breed": "road_courser",
		"daily_fodder": 1,
		"winter_ailment": "hoof_rot",
		"base_traits": {"speed_bp": 6800, "stamina_bp": 7600, "courage_bp": 6200, "temperament_bp": 8600},
		"base_value_cp": 880,
		"morph_pool": ["ivory_cream", "dapple_grey", "golden_chestnut", "silver_dun"],
		"diorama_id": "royal_warhorse_stable_bay",
	},
	"gyrfalcon": {
		"species": "gyrfalcon",
		"label": "Royal Arctic Gyrfalcon",
		"category": "raptor",
		"travel_breed": "",
		"daily_fodder": 1,
		"winter_ailment": "frounce",
		"base_traits": {"speed_bp": 8200, "stamina_bp": 7800, "courage_bp": 8600, "temperament_bp": 7000},
		"base_value_cp": 1250,
		"morph_pool": ["arctic_white", "silver_flecked", "slate_barred"],
		"diorama_id": "falconry_mews_and_cadge",
	},
	"peregrine": {
		"species": "peregrine",
		"label": "High-Stoop Peregrine Falcon",
		"category": "raptor",
		"travel_breed": "",
		"daily_fodder": 1,
		"winter_ailment": "frounce",
		"base_traits": {"speed_bp": 9000, "stamina_bp": 7000, "courage_bp": 7800, "temperament_bp": 7400},
		"base_value_cp": 920,
		"morph_pool": ["slate_barred", "blue_hooded", "rust_crowned"],
		"diorama_id": "falconry_mews_and_cadge",
	},
	"scent_hound": {
		"species": "scent_hound",
		"label": "Talbot Hunting Scent Hound",
		"category": "hound",
		"travel_breed": "",
		"daily_fodder": 1,
		"winter_ailment": "hoof_rot",
		"base_traits": {"speed_bp": 7200, "stamina_bp": 8200, "courage_bp": 7600, "temperament_bp": 8200},
		"base_value_cp": 460,
		"morph_pool": ["tricolor_tan", "sable_mantle", "pied_russet", "white_talbot"],
		"diorama_id": "hunting_hound_kennel_yard",
	},
}

## Mendelian allele dominance rank (lower number = dominant phenotype when heterozygous!).
const COAT_DOMINANCE_RANK := {
	"ebony_black": 1,
	"blood_bay": 2,
	"dapple_grey": 3,
	"iron_roan": 4,
	"golden_chestnut": 5,
	"silver_dun": 6,
	"ivory_cream": 7,
	"arctic_white": 1,
	"silver_flecked": 2,
	"slate_barred": 3,
	"blue_hooded": 4,
	"rust_crowned": 5,
	"tricolor_tan": 1,
	"sable_mantle": 2,
	"pied_russet": 3,
	"white_talbot": 4,
}

const FALLBACK_SETTLEMENTS := [
	{"id": 1001, "name": "Harrow Ford",  "owner": 101, "population": 1480, "role": "royal_stud_estate"},
	{"id": 1002, "name": "Ashcombe",     "owner": 101, "population": 1020, "role": "tournament_circuit"},
	{"id": 1003, "name": "Oakhaven",     "owner": 102, "population": 1240, "role": "borderlands_breeding"},
	{"id": 1004, "name": "Brinewatch",   "owner": 102, "population": 890,  "role": "royal_stud_estate"},
	{"id": 1005, "name": "Cinderkeep",   "owner": 103, "population": 1160, "role": "borderlands_breeding"},
	{"id": 1006, "name": "Alderbridge",  "owner": 103, "population": 820,  "role": "tournament_circuit"},
]

const FALLBACK_NOTABLES := [
	{"id": 6001, "name": "Lord Edmund of Harrow", "realm": 101, "place": 1001},
	{"id": 6002, "name": "Lady Beatrix of Ashcombe", "realm": 101, "place": 1002},
	{"id": 6003, "name": "Margrave Ulric of Oakhaven", "realm": 102, "place": 1003},
	{"id": 6004, "name": "Countess Ysabel of Cinderkeep", "realm": 103, "place": 1005},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted)
# ==============================================================================

var world_seed: int = 1
var current_tick: int = 1440
var current_day: int = 1
var current_year: int = 104
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var next_companion_seq: int = 1
var next_derby_seq: int = 1
var next_hunt_seq: int = 1
var next_stud_tx_seq: int = 1
var _notice_seq: int = 1

var stud_estates: Dictionary = {}       # int settlement_id -> Dictionary (noble stud / borderlands / circuit)
var realms: Dictionary = {}             # int realm_id -> Dictionary
var noble_rivals: Array[Dictionary] = [] # Chronicle notables w/ HeraldryGenerator stud crests
var slots: Dictionary = {}              # int slot (0..254) -> Dictionary
var companions: Dictionary = {}         # int companion_id ($i64) -> Dictionary

var breeding_log: Array[Dictionary] = []
var derby_log: Array[Dictionary] = []
var hunting_log: Array[Dictionary] = []
var charge_log: Array[Dictionary] = []
var welfare_log: Array[Dictionary] = []
var stud_fee_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Live optional subsystem bridges (re-attachable at runtime; never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var mounted_combat: MountedCombatSim = null
var fauna_sim: FaunaEcologySim = null
var weather_sim: WeatherClimateSim = null
var disease_sim: FullNeedsDiseaseSim = null


func _init(p_world_seed: int = 7272727272727272, p_start_tick: int = 1440 * 14, p_year: int = 104) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_estates()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in STABLES_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


func _alloc_id64(tag: int, slot: int, seq: int) -> int:
	var salt := RealmRng.draw_u64(world_seed, (slot + 1) * 149 + seq, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (salt & 0x00FFFFFFFFFFFFFF)


func _seed_fallback_estates() -> void:
	stud_estates.clear()
	realms.clear()
	noble_rivals.clear()
	realms[101] = {"id": 101, "name": "Kingdom of Valenmere", "alive": true}
	realms[102] = {"id": 102, "name": "High March of Brinewatch", "alive": true}
	realms[103] = {"id": 103, "name": "Duchy of Cinderkeep", "alive": true}

	for s: Dictionary in FALLBACK_SETTLEMENTS:
		var sid := int(s["id"])
		var cult := "imperial" if String(s["role"]) == "royal_stud_estate" else ("steppe_riders" if String(s["role"]) == "borderlands_breeding" else "hearthfolk")
		var arms := HeraldryGenerator.generate_arms(world_seed, sid * 17 + 31, cult, {
			"entity_kind": "stud_estate",
			"entity_name": String(s["name"]),
			"banner_shape": "swallowtail",
		})
		stud_estates[sid] = {
			"id": sid,
			"name": String(s["name"]),
			"owner": int(s["owner"]),
			"population": int(s["population"]),
			"role": String(s["role"]),
			"culture_id": cult,
			"arms": arms,
			"tournament_purse_cp": 650 if String(s["role"]) == "tournament_circuit" else 480,
		}
	for n: Dictionary in FALLBACK_NOTABLES:
		var nid := int(n["id"])
		var arms := HeraldryGenerator.generate_arms(world_seed, nid * 23 + 11, "imperial", {
			"entity_kind": "noble_stud",
			"entity_name": String(n["name"]),
			"banner_shape": "swallowtail",
		})
		noble_rivals.append({
			"id": nid,
			"name": String(n["name"]),
			"realm": int(n["realm"]),
			"place": int(n["place"]),
			"arms": arms,
			"steed_score_bp": 6900 + (nid % 4) * 320,
			"hawk_score_bp": 6800 + (nid % 3) * 350,
			"hound_score_bp": 6700 + (nid % 3) * 300,
		})


# ==============================================================================
# Live Subsystem Bridges (Chronicle, MountedCombat, Fauna, Weather, Disease, Ledger, NoticeFeed)
# ==============================================================================

func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_mounted_combat: MountedCombatSim = null,
	p_fauna_sim: FaunaEcologySim = null,
	p_weather_sim: WeatherClimateSim = null,
	p_disease_sim: FullNeedsDiseaseSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in active_slots():
			if not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_mounted_combat != null:
		mounted_combat = p_mounted_combat
		for sl: int in active_slots():
			if not mounted_combat.has_slot(sl):
				mounted_combat.register_slot(sl, {"riding_skill": 72.0})
	if p_fauna_sim != null:
		fauna_sim = p_fauna_sim
		for sl: int in active_slots():
			if not fauna_sim.is_slot_active(sl):
				var srec: Dictionary = slots[sl]
				fauna_sim.join_slot(sl, int(srec["person_id"]), String(srec["display_name"]), int(srec["coin_cp"]))
	if p_weather_sim != null:
		weather_sim = p_weather_sim
	if p_disease_sim != null:
		disease_sim = p_disease_sim
		for sl: int in active_slots():
			if not disease_sim.has_slot(sl):
				disease_sim.register_slot(sl)


## Synchronizes real noble stud estates, borderlands breeding settlements & royal tournament circuit
## venues + noble Derby rivals directly from live C++ `Chronicle` GDExtension!
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}

	var raw_setls: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls is Array) or (raw_setls as Array).is_empty():
		return {"ok": false, "error": "empty_chronicle_settlements", "chronicle_bound": false}

	chronicle_bound = true
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = String(chronicle.call(&"state_hash"))

	realms.clear()
	if chronicle.has_method(&"get_realms"):
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			for rv in (raw_r as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					var rid := int(rd.get("id", 0))
					realms[rid] = {
						"id": rid,
						"name": String(rd.get("name", "Realm %d" % rid)),
						"alive": bool(rd.get("alive", true)),
					}

	stud_estates.clear()
	var sorted_setls: Array[Dictionary] = []
	for sv in (raw_setls as Array):
		if sv is Dictionary:
			sorted_setls.append((sv as Dictionary).duplicate(true))
	sorted_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var roles := ["royal_stud_estate", "borderlands_breeding", "tournament_circuit"]
	var cultures := ["imperial", "steppe_riders", "hearthfolk"]
	for i in sorted_setls.size():
		var sd: Dictionary = sorted_setls[i]
		var sid := int(sd.get("id", 0))
		var role_s: String = roles[i % roles.size()]
		var cult_s: String = cultures[i % cultures.size()]
		var sname := String(sd.get("name", "Settlement %d" % sid))
		var pop := maxi(150, int(sd.get("pop", sd.get("population", 600))))
		var arms := HeraldryGenerator.generate_arms(world_seed, sid * 37 + 19, cult_s, {
			"entity_kind": role_s,
			"entity_name": sname,
			"banner_shape": "swallowtail",
		})
		stud_estates[sid] = {
			"id": sid,
			"name": sname,
			"owner": int(sd.get("owner", 0)),
			"population": pop,
			"role": role_s,
			"culture_id": cult_s,
			"arms": arms,
			"tournament_purse_cp": 720 if role_s == "tournament_circuit" else 540,
		}

	noble_rivals.clear()
	if chronicle.has_method(&"get_notables"):
		var raw_n: Variant = chronicle.call(&"get_notables", 24)
		if raw_n is Array:
			var nlist: Array[Dictionary] = []
			for nv in (raw_n as Array):
				if nv is Dictionary:
					nlist.append((nv as Dictionary).duplicate(true))
			nlist.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return int(a.get("id", 0)) < int(b.get("id", 0))
			)
			for i in mini(8, nlist.size()):
				var nd: Dictionary = nlist[i]
				var nid := int(nd.get("id", 6100 + i))
				var nname := String(nd.get("name", "Noble Rival %d" % (i + 1)))
				var rcult := "imperial" if (i % 2 == 0) else "hearthfolk"
				var arms := HeraldryGenerator.generate_arms(world_seed, nid * 41 + 7, rcult, {
					"entity_kind": "noble_rival",
					"entity_name": nname,
					"banner_shape": "swallowtail",
				})
				var j_s := RealmRng.draw_int_range(world_seed, nid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 11, i, -260, 420)
				var j_h := RealmRng.draw_int_range(world_seed, nid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 12, i, -260, 420)
				var j_d := RealmRng.draw_int_range(world_seed, nid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 13, i, -260, 420)
				noble_rivals.append({
					"id": nid,
					"name": nname,
					"realm": int(nd.get("realm", 0)),
					"place": int(nd.get("place", _default_estate_id())),
					"arms": arms,
					"steed_score_bp": 6950 + j_s,
					"hawk_score_bp": 6850 + j_h,
					"hound_score_bp": 6750 + j_d,
				})
	if noble_rivals.is_empty():
		_seed_fallback_estates()

	return {
		"ok": true,
		"chronicle_bound": true,
		"estate_count": stud_estates.size(),
		"realm_count": realms.size(),
		"rival_count": noble_rivals.size(),
		"year": current_year,
		"tick": current_tick,
	}


func _default_estate_id(preferred_role: String = "") -> int:
	var sids := _sorted_int_keys(stud_estates)
	if preferred_role != "":
		for sid: int in sids:
			if String((stud_estates[sid] as Dictionary).get("role", "")) == preferred_role:
				return sid
	return sids[0] if not sids.is_empty() else 1001


# ==============================================================================
# Slot Lifecycle (Strict 2-Player Multiplayer Isolation: slot 0 vs slot 1)
# ==============================================================================

func register_slot(
	slot: int,
	display_name: String = "",
	stud_title: String = "",
	culture_id: String = "imperial",
	start_coin_cp: int = 4000,
	person_id: int = 0,
	home_estate_id: int = 0,
	arms_override: Dictionary = {}
) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if slots.has(slot):
		return {"ok": true, "slot": slot, "already_registered": true}
	var cname := display_name.strip_edges()
	if cname == "":
		cname = "Master of Horse" if slot == 0 else ("Master of Hounds" if slot == 1 else "Breeder Slot %d" % slot)
	var sname := stud_title.strip_edges()
	if sname == "":
		sname = "Royal Valenmere Stud" if slot == 0 else ("Borderlands Talbot Kennels" if slot == 1 else "House Stud %d" % slot)
	var eid := home_estate_id if (home_estate_id > 0 and stud_estates.has(home_estate_id)) else _default_estate_id("royal_stud_estate" if slot == 0 else "borderlands_breeding")
	var pid := person_id if person_id != 0 else ((0x25 << 56) | (slot + 1))

	var arms: Dictionary
	if not arms_override.is_empty() and bool(HeraldryGenerator.validate_arms(arms_override)["rule_of_tincture_ok"]):
		arms = arms_override.duplicate(true)
	else:
		var aopts := {
			"entity_kind": "stud_house",
			"entity_name": sname,
			"banner_shape": "swallowtail",
		}
		if slot == 0:
			aopts["division"] = "per_pale"
			aopts["field_primary"] = "azure"
			aopts["field_secondary"] = "gules"
			aopts["charge"] = "lion"
			aopts["charge_tincture"] = "or"
		elif slot == 1:
			aopts["division"] = "chevron"
			aopts["field_primary"] = "vert"
			aopts["field_secondary"] = "or"
			aopts["charge"] = "stag"
			aopts["charge_tincture"] = "sable"
		arms = HeraldryGenerator.generate_arms(world_seed, (slot + 1) * 997 + 17, culture_id, aopts)

	slots[slot] = {
		"slot": slot,
		"person_id": pid,
		"display_name": cname,
		"stud_name": sname,
		"culture_id": culture_id,
		"home_estate_id": eid,
		"home_estate_name": String((stud_estates.get(eid, {"name": "Harrow Ford"}) as Dictionary)["name"]),
		"coin_cp": maxi(0, start_coin_cp),
		"fodder_stock": 28,
		"winter_blankets": 4,
		"sheltered_stable": true,
		"stud_revenue_cp": 0,
		"stud_fees_paid_cp": 0,
		"derby_winnings_cp": 0,
		"derby_wins": 0,
		"prestige_bp": 1000,
		"companions_bred": 0,
		"welfare_warnings": 0,
		"farrier_cures": 0,
		"hawking_bonus_yield_total": 0,
		"hound_tracks_completed": 0,
		"wolf_warnings_issued": 0,
		"command_seq": 0,
		"arms": arms,
		"companion_ids": [],
		"pedigree_deed_ids": [],
		"caparison_item_ids": [],
	}

	if notice_feed != null and not notice_feed.has_slot(slot):
		notice_feed.register_slot(slot)
	if mounted_combat != null and not mounted_combat.has_slot(slot):
		mounted_combat.register_slot(slot, {"riding_skill": 75.0})
	if fauna_sim != null and not fauna_sim.is_slot_active(slot):
		fauna_sim.join_slot(slot, pid, cname, start_coin_cp)
	if disease_sim != null and not disease_sim.has_slot(slot):
		disease_sim.register_slot(slot)

	return {"ok": true, "slot": slot, "stud_name": sname, "home_estate_id": eid, "arms": arms.duplicate(true)}


func has_slot(slot: int) -> bool:
	return is_valid_slot(slot) and slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot: int) -> Dictionary:
	if not has_slot(slot):
		return {}
	return (slots[slot] as Dictionary).duplicate(true)


func get_companion(companion_id: int) -> Dictionary:
	if not companions.has(companion_id):
		return {}
	return (companions[companion_id] as Dictionary).duplicate(true)


func list_companions_for_slot(slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid: int in _sorted_int_keys(companions):
		var c: Dictionary = companions[cid]
		if int(c["owner_slot"]) == slot:
			out.append(c.duplicate(true))
	return out


func list_all_companions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid: int in _sorted_int_keys(companions):
		out.append((companions[cid] as Dictionary).duplicate(true))
	return out


# ==============================================================================
# Foundation Stock Registration & Mendelian / Fixed-Point Genetics
# ==============================================================================

static func resolve_coat_phenotype(allele_a: String, allele_b: String) -> String:
	var ra := int(COAT_DOMINANCE_RANK.get(allele_a, 99))
	var rb := int(COAT_DOMINANCE_RANK.get(allele_b, 99))
	return allele_a if ra <= rb else allele_b


static func companion_mean_trait_bp(c: Dictionary) -> int:
	var tr: Dictionary = c.get("traits", {})
	@warning_ignore("integer_division")
	return (int(tr.get("speed_bp", 5000)) + int(tr.get("stamina_bp", 5000)) + int(tr.get("courage_bp", 5000)) + int(tr.get("temperament_bp", 5000))) / 4


## Registers foundation breeding stock (stallion, mare, gyrfalcon tiercel/falcon, scent hound sire/dam).
func acquire_foundation_companion(
	slot: int,
	species: String,
	sex: String,
	companion_name: String,
	trait_overrides: Dictionary = {},
	opts: Dictionary = {}
) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var sp_id := species.strip_edges().to_lower()
	if not COMPANION_SPECS.has(sp_id):
		return {"ok": false, "error": "unknown_species:%s" % sp_id}
	var sx := sex.strip_edges().to_lower()
	if sx != "male" and sx != "female":
		return {"ok": false, "error": "invalid_sex:%s" % sx}
	var cname := companion_name.strip_edges()
	if cname == "":
		return {"ok": false, "error": "empty_companion_name"}

	var spec: Dictionary = COMPANION_SPECS[sp_id]
	var sl: Dictionary = slots[slot]
	var cid := _alloc_id64(COMPANION_ID_TAG, slot, next_companion_seq)
	next_companion_seq += 1

	var base_tr: Dictionary = spec["base_traits"]
	var traits := {}
	for i in 4:
		var tk: String = ["speed_bp", "stamina_bp", "courage_bp", "temperament_bp"][i]
		if trait_overrides.has(tk):
			traits[tk] = clampi(int(trait_overrides[tk]), 1000, BPS_SCALE)
		else:
			var jit := RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, i + 1, 0, -450, 450)
			traits[tk] = clampi(int(base_tr[tk]) + jit, 1000, BPS_SCALE)

	var mpool: Array = spec["morph_pool"]
	var a1 := String(opts.get("allele_a", ""))
	var a2 := String(opts.get("allele_b", ""))
	if a1 == "":
		var m_idx := RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 21, 0, 0, mpool.size() - 1)
		a1 = String(mpool[m_idx])
	if a2 == "":
		var m_idx2 := RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 22, 0, 0, mpool.size() - 1)
		a2 = String(mpool[m_idx2])
	var morph := resolve_coat_phenotype(a1, a2)

	var bloodline := String(opts.get("bloodline_name", String(sl["stud_name"])))
	var rec := {
		"companion_id": cid,
		"owner_slot": slot,
		"species": sp_id,
		"species_label": String(spec["label"]),
		"category": String(spec["category"]),
		"sex": sx,
		"name": cname,
		"coat_alleles": [a1, a2],
		"coat_morph": morph,
		"bloodline_name": bloodline,
		"generation": int(opts.get("generation", 1)),
		"sire_id": int(opts.get("sire_id", 0)),
		"dam_id": int(opts.get("dam_id", 0)),
		"sire_name": String(opts.get("sire_name", "Foundation Stock")),
		"dam_name": String(opts.get("dam_name", "Foundation Stock")),
		"ancestor_ids": [],
		"inbred": false,
		"inbred_penalty_bp": 0,
		"traits": traits,
		"bond_bp": clampi(int(opts.get("bond_bp", 2200)), 0, BPS_SCALE),
		"shod_quality_bp": 6500 if String(spec["category"]) == "equine" else 7000,
		"blanket_warmth_bp": 8000,
		"barding_tier": "none",
		"barding_item_id": 0,
		"pedigree_deed_item_id": 0,
		"mounted_combat_id": 0,
		"ailment": "",
		"lame": false,
		"ailment_severity_bp": 0,
		"stud_fee_cp": maxi(0, int(opts.get("stud_fee_cp", 0))),
		"stud_covers": 0,
		"derby_wins": 0,
		"born_day": current_day,
		"home_estate_id": int(sl["home_estate_id"]),
		"arms": (sl["arms"] as Dictionary).duplicate(true),
		"progeny_ids": [],
	}
	companions[cid] = rec
	(sl["companion_ids"] as Array).append(cid)
	return {"ok": true, "companion_id": cid, "companion": rec.duplicate(true)}


## Checks whether two companions are closely related (identical, parent-child, or shared parent!).
static func is_inbred_pair(sire: Dictionary, dam: Dictionary) -> bool:
	var sid := int(sire["companion_id"])
	var did := int(dam["companion_id"])
	if sid == did:
		return true
	var s_sire := int(sire["sire_id"])
	var s_dam := int(sire["dam_id"])
	var d_sire := int(dam["sire_id"])
	var d_dam := int(dam["dam_id"])
	# Direct parent-child cross
	if d_sire == sid or d_dam == sid or s_sire == did or s_dam == did:
		return true
	# Full or half siblings (share either known sire or known dam!)
	if s_sire != 0 and s_sire == d_sire:
		return true
	if s_dam != 0 and s_dam == d_dam:
		return true
	return false


## 1. `stables_breed_companion` — Mendelian/fixed-point breeding with inbreeding depression & $i64 Pedigree Deed!
func breed_companion(slot: int, sire_id: int, dam_id: int, offspring_name: String, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not companions.has(sire_id) or not companions.has(dam_id):
		return {"ok": false, "error": "unknown_parent_companion"}
	var clean_name := offspring_name.strip_edges()
	if clean_name == "":
		return {"ok": false, "error": "empty_offspring_name"}

	var sire: Dictionary = companions[sire_id]
	var dam: Dictionary = companions[dam_id]
	if String(sire["sex"]) != "male" or String(dam["sex"]) != "female":
		return {"ok": false, "error": "invalid_parent_sex_pair"}
	if String(sire["category"]) != String(dam["category"]):
		return {"ok": false, "error": "incompatible_species_category"}
	if String(sire["species"]) != String(dam["species"]) and String(sire["category"]) != "equine":
		return {"ok": false, "error": "incompatible_species"}
	if bool(sire["lame"]) or bool(dam["lame"]):
		return {"ok": false, "error": "parent_unfit_ailment"}

	# Ownership & cross-slot stud fee verification!
	var dam_owner := int(dam["owner_slot"])
	var sire_owner := int(sire["owner_slot"])
	if dam_owner != slot:
		return {"ok": false, "error": "dam_not_owned_by_slot"}

	var stud_fee_cp := 0
	if sire_owner != slot:
		stud_fee_cp = int(sire["stud_fee_cp"])
		if stud_fee_cp <= 0:
			return {"ok": false, "error": "sire_not_listed_at_stud"}

	var sl: Dictionary = slots[slot]
	var total_cost_cp := BREED_STABLE_FEE_CP + stud_fee_cp
	if int(sl["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "needed_cp": total_cost_cp, "have_cp": int(sl["coin_cp"])}

	# Deduct breeding cost & settle cross-slot stud fee cleanly!
	sl["coin_cp"] = int(sl["coin_cp"]) - total_cost_cp
	if stud_fee_cp > 0 and slots.has(sire_owner):
		var sire_sl: Dictionary = slots[sire_owner]
		sire_sl["coin_cp"] = int(sire_sl["coin_cp"]) + stud_fee_cp
		sire_sl["stud_revenue_cp"] = int(sire_sl["stud_revenue_cp"]) + stud_fee_cp
		sl["stud_fees_paid_cp"] = int(sl["stud_fees_paid_cp"]) + stud_fee_cp
		sire["stud_covers"] = int(sire["stud_covers"]) + 1
		var tx_id := _alloc_id64(STUD_TX_TAG, slot, next_stud_tx_seq)
		next_stud_tx_seq += 1
		stud_fee_log.append({
			"tx_id": tx_id,
			"from_slot": slot,
			"to_slot": sire_owner,
			"sire_id": sire_id,
			"dam_id": dam_id,
			"fee_cp": stud_fee_cp,
			"day": current_day,
		})

	var cid := _alloc_id64(COMPANION_ID_TAG, slot, next_companion_seq)
	next_companion_seq += 1

	var inbred := is_inbred_pair(sire, dam)
	var inbred_pen := INBRED_PENALTY_BP if inbred else 0
	var outbred_vigor := 0 if inbred else (HYBRID_VIGOR_BP if String(sire["bloodline_name"]) != String(dam["bloodline_name"]) else 120)

	# Pure fixed-point integer 4-trait inheritance!
	var s_tr: Dictionary = sire["traits"]
	var d_tr: Dictionary = dam["traits"]
	var child_traits := {}
	for i in 4:
		var tk: String = ["speed_bp", "stamina_bp", "courage_bp", "temperament_bp"][i]
		@warning_ignore("integer_division")
		var mid := (int(s_tr[tk]) + int(d_tr[tk])) / 2
		var mendelian_var := RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, i + 40, next_companion_seq, -280, 380)
		child_traits[tk] = clampi(mid + outbred_vigor + mendelian_var - inbred_pen, 1000, BPS_SCALE)

	# Mendelian coat/plumage allele inheritance (one allele from sire, one from dam!)
	var sa: Array = sire["coat_alleles"]
	var da: Array = dam["coat_alleles"]
	var pick_s := RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 51, 0, 0, maxi(0, sa.size() - 1))
	var pick_d := RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 52, 0, 0, maxi(0, da.size() - 1))
	var ca1 := String(sa[pick_s]) if not sa.is_empty() else String(sire["coat_morph"])
	var ca2 := String(da[pick_d]) if not da.is_empty() else String(dam["coat_morph"])
	var morph := resolve_coat_phenotype(ca1, ca2)

	var child_sex := String(opts.get("force_sex", ""))
	if child_sex != "male" and child_sex != "female":
		child_sex = "male" if (RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 55, 0, 0, 1) == 0) else "female"

	var child_species := String(sire["species"])
	var spec: Dictionary = COMPANION_SPECS[child_species]
	var gen := maxi(int(sire["generation"]), int(dam["generation"])) + 1
	var anc: Array[int] = [sire_id, dam_id]
	for aid_v in (sire["ancestor_ids"] as Array):
		var aid := int(aid_v)
		if aid != 0 and not (aid in anc) and anc.size() < 14:
			anc.append(aid)
	for aid_v in (dam["ancestor_ids"] as Array):
		var aid := int(aid_v)
		if aid != 0 and not (aid in anc) and anc.size() < 14:
			anc.append(aid)

	var rec := {
		"companion_id": cid,
		"owner_slot": slot,
		"species": child_species,
		"species_label": String(spec["label"]),
		"category": String(spec["category"]),
		"sex": child_sex,
		"name": clean_name,
		"coat_alleles": [ca1, ca2],
		"coat_morph": morph,
		"bloodline_name": String(sl["stud_name"]),
		"generation": gen,
		"sire_id": sire_id,
		"dam_id": dam_id,
		"sire_name": String(sire["name"]),
		"dam_name": String(dam["name"]),
		"ancestor_ids": anc,
		"inbred": inbred,
		"inbred_penalty_bp": inbred_pen,
		"traits": child_traits,
		"bond_bp": 3400 if not inbred else 2200,
		"shod_quality_bp": 7000,
		"blanket_warmth_bp": 8800,
		"barding_tier": "none",
		"barding_item_id": 0,
		"pedigree_deed_item_id": 0,
		"mounted_combat_id": 0,
		"ailment": "",
		"lame": false,
		"ailment_severity_bp": 0,
		"stud_fee_cp": 0,
		"stud_covers": 0,
		"derby_wins": 0,
		"born_day": current_day,
		"home_estate_id": int(sl["home_estate_id"]),
		"arms": (sl["arms"] as Dictionary).duplicate(true),
		"progeny_ids": [],
	}
	companions[cid] = rec
	(sl["companion_ids"] as Array).append(cid)
	(sire["progeny_ids"] as Array).append(cid)
	(dam["progeny_ids"] as Array).append(cid)
	sl["companions_bred"] = int(sl["companions_bred"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Mint promoted `$i64` Registered Pedigree Deed in ItemLedger when outbred & high-grade!
	var mean_bp := companion_mean_trait_bp(rec)
	var deed_item_id := 0
	if (not inbred) and mean_bp >= PEDIGREE_DEED_MIN_MEAN_BP:
		deed_item_id = _mint_pedigree_deed(slot, rec, mean_bp)
		rec["pedigree_deed_item_id"] = deed_item_id
		if deed_item_id != 0:
			(sl["pedigree_deed_ids"] as Array).append(deed_item_id)

	var home_sid := int(sl["home_estate_id"])
	var birth_txt := "%s (%s, Gen %d, %s) born at %s — Sire: %s × Dam: %s (Mean %d bp%s)." % [
		clean_name, String(spec["label"]), gen, morph, String(sl["home_estate_name"]),
		String(sire["name"]), String(dam["name"]), mean_bp,
		" · INBRED -%d bp!" % inbred_pen if inbred else " · Purebred"]
	_emit_notice_event(slot, "event.Birth", home_sid, birth_txt, true)
	if deed_item_id != 0:
		var deed_txt := "Registered Pedigree Deed sealed for %s (0x%s) under arms %s." % [
			clean_name, RealmRng.to_hex64(deed_item_id), String((sl["arms"] as Dictionary).get("blazon", ""))]
		_emit_notice_event(slot, "event.Crafted", home_sid, deed_txt, true)
		_emit_notice_event(slot, "event.TechniqueLearned", home_sid, deed_txt, true)

	breeding_log.append({
		"companion_id": cid,
		"slot": slot,
		"species": child_species,
		"name": clean_name,
		"sire_id": sire_id,
		"dam_id": dam_id,
		"generation": gen,
		"inbred": inbred,
		"inbred_penalty_bp": inbred_pen,
		"mean_trait_bp": mean_bp,
		"stud_fee_cp": stud_fee_cp,
		"pedigree_deed_item_id": deed_item_id,
		"day": current_day,
	})
	command_history.append({
		"op": "stables_breed_companion",
		"slot": slot,
		"companion_id": cid,
		"sire_id": sire_id,
		"dam_id": dam_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"companion_id": cid,
		"companion": rec.duplicate(true),
		"mean_trait_bp": mean_bp,
		"inbred": inbred,
		"inbred_penalty_bp": inbred_pen,
		"stud_fee_cp": stud_fee_cp,
		"pedigree_deed_item_id": deed_item_id,
	}


# ==============================================================================
# Bonding, Training, Farrier Shoeing, Caparison Crafting & Veterinary Care
# ==============================================================================

## Pure fixed-point combat/hunting/tracking perk calculators driven by traits + bond + gear!
static func compute_companion_perks(c: Dictionary) -> Dictionary:
	var tr: Dictionary = c["traits"]
	var speed_bp := int(tr["speed_bp"])
	var stam_bp := int(tr["stamina_bp"])
	var cour_bp := int(tr["courage_bp"])
	var temp_bp := int(tr["temperament_bp"])
	var bond_bp := int(c["bond_bp"])
	var shod_bp := int(c["shod_quality_bp"])
	var lame := bool(c["lame"])
	var has_caparison := String(c.get("barding_tier", "none")) == "masterwork_steel_caparison"

	if lame:
		return {
			"warhorse_charge_bonus_bp": 0,
			"unhorsing_resist_bonus_bp": 0,
			"hawking_yield_bonus_bp": 0,
			"hound_track_bonus_bp": 0,
			"wolf_warning_range_m": 0,
			"ready": false,
		}

	@warning_ignore("integer_division")
	var charge_bp := ((speed_bp * 20 + cour_bp * 35 + bond_bp * 30 + shod_bp * 15) / 100) / 2 + (1400 if has_caparison else 0)
	@warning_ignore("integer_division")
	var unhorse_bp := ((cour_bp * 45 + stam_bp * 25 + bond_bp * 30) / 100) / 2 + (1800 if has_caparison else 0)
	# Trained Gyrfalcons/Peregrines scale up to +40% (+4000 bp) upland hawking game yields!
	@warning_ignore("integer_division")
	var hawk_bp := clampi(((speed_bp * 30 + cour_bp * 30 + bond_bp * 40) / 100) * 42 / 100 + (400 if String(c["species"]) == "gyrfalcon" else 200), 1200, 4000)
	# Trained scent hounds boost red_stag/wild_boar tracking accuracy up to +4500 bp & detect wolves early!
	@warning_ignore("integer_division")
	var track_bp := clampi(((stam_bp * 35 + temp_bp * 30 + bond_bp * 35) / 100) * 46 / 100 + 300, 1400, 4500)
	@warning_ignore("integer_division")
	var wolf_range_m := 260 + (cour_bp + bond_bp) / 40

	return {
		"warhorse_charge_bonus_bp": charge_bp if String(c["category"]) == "equine" else 0,
		"unhorsing_resist_bonus_bp": unhorse_bp if String(c["category"]) == "equine" else 0,
		"hawking_yield_bonus_bp": hawk_bp if String(c["category"]) == "raptor" else 0,
		"hound_track_bonus_bp": track_bp if String(c["category"]) == "hound" else 0,
		"wolf_warning_range_m": wolf_range_m if String(c["category"]) == "hound" else 0,
		"ready": true,
	}


## 2. `stables_train_and_bond` — Grooming, Farrier shoeing, jesses/scent drills, Caparison crafting, feeding & cures!
func train_and_bond(slot: int, companion_id: int, activity: String, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not companions.has(companion_id):
		return {"ok": false, "error": "unknown_companion"}
	var act := activity.strip_edges().to_lower()
	if not (act in VALID_ACTIVITIES):
		return {"ok": false, "error": "unknown_activity:%s" % act}

	var c: Dictionary = companions[companion_id]
	if int(c["owner_slot"]) != slot:
		return {"ok": false, "error": "companion_not_owned_by_slot"}

	var sl: Dictionary = slots[slot]
	var tr: Dictionary = c["traits"]
	var home_sid := int(sl["home_estate_id"])
	var cost_cp := 0
	var minted_item_id := 0
	var note := ""

	match act:
		"groom_bond":
			c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 1150)
			tr["temperament_bp"] = mini(BPS_SCALE, int(tr["temperament_bp"]) + 140)
			c["blanket_warmth_bp"] = mini(BPS_SCALE, int(c["blanket_warmth_bp"]) + 600)
			note = "Groomed & bonded (+1150 bp bond)"
		"farrier_shoe":
			cost_cp = FARRIER_SHOE_COST_CP
			if int(sl["coin_cp"]) < cost_cp:
				return {"ok": false, "error": "insufficient_coin", "needed_cp": cost_cp}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
			c["shod_quality_bp"] = 9600
			c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 650)
			tr["speed_bp"] = mini(BPS_SCALE, int(tr["speed_bp"]) + 160)
			tr["stamina_bp"] = mini(BPS_SCALE, int(tr["stamina_bp"]) + 180)
			note = "Farrier hand-forged horseshoes fitted (shod 9600 bp)"
		"jesses_lure":
			if String(c["category"]) != "raptor":
				return {"ok": false, "error": "activity_requires_raptor"}
			c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 1350)
			tr["speed_bp"] = mini(BPS_SCALE, int(tr["speed_bp"]) + 240)
			tr["courage_bp"] = mini(BPS_SCALE, int(tr["courage_bp"]) + 220)
			note = "Hawking jesses & feathered lure stoop drills (+1350 bp bond)"
		"scent_drill":
			if String(c["category"]) != "hound":
				return {"ok": false, "error": "activity_requires_hound"}
			c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 1350)
			tr["stamina_bp"] = mini(BPS_SCALE, int(tr["stamina_bp"]) + 240)
			tr["courage_bp"] = mini(BPS_SCALE, int(tr["courage_bp"]) + 220)
			note = "Hunting-horn recall & stag-scent drill (+1350 bp bond)"
		"craft_caparison":
			if String(c["category"]) != "equine":
				return {"ok": false, "error": "caparison_requires_equine"}
			cost_cp = CAPARISON_CRAFT_COST_CP
			if int(sl["coin_cp"]) < cost_cp:
				return {"ok": false, "error": "insufficient_coin", "needed_cp": cost_cp}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
			c["barding_tier"] = "masterwork_steel_caparison"
			c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 750)
			c["blanket_warmth_bp"] = 9800
			minted_item_id = _mint_caparison_barding(slot, c)
			c["barding_item_id"] = minted_item_id
			if minted_item_id != 0:
				(sl["caparison_item_ids"] as Array).append(minted_item_id)
			var cap_txt := "Masterwork Steel & Heraldic Caparison fitted to %s (%s)." % [
				String(c["name"]), String((c["arms"] as Dictionary).get("blazon", ""))]
			_emit_notice_event(slot, "event.Crafted", home_sid, cap_txt, true)
			_emit_notice_event(slot, "event.TechniqueLearned", home_sid, cap_txt, true)
			note = "Fitted Masterwork Steel & Heraldic Caparison Barding"
		"feed_rations":
			var bags := clampi(int(opts.get("rations", 16)), 1, 100)
			var buy_blanket := bool(opts.get("buy_blanket", true))
			cost_cp = bags * FODDER_UNIT_PRICE_CP + (WINTER_BLANKET_COST_CP if buy_blanket else 0)
			if int(sl["coin_cp"]) < cost_cp:
				return {"ok": false, "error": "insufficient_coin", "needed_cp": cost_cp}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
			sl["fodder_stock"] = int(sl["fodder_stock"]) + bags
			if buy_blanket:
				sl["winter_blankets"] = int(sl["winter_blankets"]) + 1
				c["blanket_warmth_bp"] = 9800
			c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 450)
			note = "Stocked +%d fodder rations & warm winter blanket" % bags
		"treat_ailment":
			if String(c["ailment"]) == "" and not bool(c["lame"]):
				return {"ok": false, "error": "companion_healthy"}
			cost_cp = FARRIER_CURE_COST_CP
			if int(sl["coin_cp"]) < cost_cp:
				return {"ok": false, "error": "insufficient_coin", "needed_cp": cost_cp}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
			var old_ail := String(c["ailment"])
			c["ailment"] = ""
			c["lame"] = false
			c["ailment_severity_bp"] = 0
			c["shod_quality_bp"] = maxi(int(c["shod_quality_bp"]), 8800)
			c["blanket_warmth_bp"] = maxi(int(c["blanket_warmth_bp"]), 9000)
			c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 600)
			sl["farrier_cures"] = int(sl["farrier_cures"]) + 1
			var cure_txt := "Farrier & Falconer cured %s's %s — restored to full charge & trial readiness!" % [String(c["name"]), old_ail]
			_emit_notice_deed(slot, "Heal", home_sid, cure_txt)
			_emit_notice_deed(slot, "Rescue", home_sid, cure_txt)
			welfare_log.append({
				"kind": "ailment_cured",
				"slot": slot,
				"companion_id": companion_id,
				"ailment": old_ail,
				"cost_cp": cost_cp,
				"day": current_day,
			})
			note = "Farrier cured %s" % old_ail

	sl["command_seq"] = int(sl["command_seq"]) + 1
	command_history.append({
		"op": "stables_train_and_bond",
		"slot": slot,
		"companion_id": companion_id,
		"activity": act,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"companion_id": companion_id,
		"activity": act,
		"cost_cp": cost_cp,
		"bond_bp": int(c["bond_bp"]),
		"lame": bool(c["lame"]),
		"ailment": String(c["ailment"]),
		"barding_tier": String(c["barding_tier"]),
		"minted_item_id": minted_item_id,
		"perks": compute_companion_perks(c),
		"note": note,
	}


# ==============================================================================
# WeatherClimateSim & FullNeedsDiseaseSim Daily Upkeep, Winter Blizzard & Ailment Loop
# ==============================================================================

## Advances husbandry days, consuming fodder (2x during winter/blizzard via live `WeatherClimateSim`),
## triggering `hoof_rot`/`frounce` on neglect or riding lame in blizzards, and syncing `FullNeedsDiseaseSim`!
func advance_days(days: int = 1, opts: Dictionary = {}) -> Dictionary:
	if days <= 0:
		return {"ok": false, "error": "invalid_days"}
	var target_slot := int(opts.get("only_slot", -1))
	var forced_riding_in_storm := bool(opts.get("forced_riding_in_storm", false))

	var weather_state := "clear"
	var season_s := "Spring"
	var ambient_dc := 140
	if weather_sim != null:
		var snap := weather_sim.get_snapshot()
		weather_state = String(snap.get("weather_state", "clear"))
		season_s = String(snap.get("season", "Spring"))
		ambient_dc = int(snap.get("ambient_temp_dc", 140))

	var is_winter_blizzard := (weather_state == "blizzard" or weather_state == "snow" or season_s == "Winter" or ambient_dc <= 0)
	var is_severe_blizzard := (weather_state == "blizzard" or ambient_dc <= -50)
	var fodder_mult := 2 if is_winter_blizzard else 1

	var total_fodder_burned := 0
	var new_ailments: Array[Dictionary] = []

	for _d in range(days):
		current_day += 1
		current_tick += TICKS_PER_DAY
		for sl_id: int in active_slots():
			if target_slot >= 0 and sl_id != target_slot:
				continue
			var sl: Dictionary = slots[sl_id]
			var home_sid := int(sl["home_estate_id"])
			var owned_ids: Array = sl["companion_ids"]

			for cid_v in owned_ids:
				var cid := int(cid_v)
				if not companions.has(cid):
					continue
				var c: Dictionary = companions[cid]
				var spec: Dictionary = COMPANION_SPECS[String(c["species"])]
				var daily_need := int(spec["daily_fodder"]) * fodder_mult
				var have_fodder := int(sl["fodder_stock"])
				var starved := false
				if have_fodder >= daily_need:
					sl["fodder_stock"] = have_fodder - daily_need
					total_fodder_burned += daily_need
				else:
					total_fodder_burned += have_fodder
					sl["fodder_stock"] = 0
					starved = true

				if is_winter_blizzard:
					var drain := 1600 if is_severe_blizzard else 800
					if int(sl["winter_blankets"]) > 0 and bool(sl["sheltered_stable"]):
						drain = drain / 3
					c["blanket_warmth_bp"] = maxi(0, int(c["blanket_warmth_bp"]) - drain)

				# Neglect (0 fodder) OR riding hard during winter blizzard triggers hoof_rot / frounce!
				var exposure_crisis := starved or (is_severe_blizzard and (forced_riding_in_storm or not bool(sl["sheltered_stable"]) or int(c["blanket_warmth_bp"]) < 2500))
				if exposure_crisis:
					c["bond_bp"] = maxi(0, int(c["bond_bp"]) - (750 if starved else 500))
					var ail := String(spec["winter_ailment"])
					if String(c["ailment"]) == "":
						c["ailment"] = ail
						c["lame"] = true
						c["ailment_severity_bp"] = 4500 if is_severe_blizzard else 3000
						sl["welfare_warnings"] = int(sl["welfare_warnings"]) + 1
						var warn_txt := "Animal Welfare Alert: %s contracted %s during %s (%s) — grounded until Farrier/Falconer treatment!" % [
							String(c["name"]), ail, weather_state, "starved/unblanketed" if starved else "blizzard exposure"]
						_emit_notice_event(sl_id, "event.ThreatEscalated", home_sid, warn_txt, false)
						var rec_a := {
							"kind": "ailment_contracted",
							"slot": sl_id,
							"companion_id": cid,
							"companion_name": String(c["name"]),
							"ailment": ail,
							"weather_state": weather_state,
							"starved": starved,
							"day": current_day,
						}
						welfare_log.append(rec_a)
						new_ailments.append(rec_a)
					else:
						c["ailment_severity_bp"] = mini(BPS_SCALE, int(c["ailment_severity_bp"]) + 1200)

			# Couple winter blizzard exposure directly to live FullNeedsDiseaseSim for the handler!
			if disease_sim != null and disease_sim.has_slot(sl_id) and is_severe_blizzard and (forced_riding_in_storm or not bool(sl["sheltered_stable"])):
				disease_sim.tick_hours(sl_id, 6.0, {
					"ambient_temp_c": float(ambient_dc) / 10.0,
					"rain": 0.85,
					"wind_chill": 0.90,
					"near_hearth": false,
					"insulation": 0.20,
					"tick": current_tick,
					"settlement_id": home_sid,
				})

	return {
		"ok": true,
		"days_advanced": days,
		"current_day": current_day,
		"weather_state": weather_state,
		"season": season_s,
		"fodder_mult": fodder_mult,
		"total_fodder_burned": total_fodder_burned,
		"new_ailments": new_ailments,
	}


# ==============================================================================
# Live Couplings: MountedCombatSim Charge & FaunaEcologySim Hawking / Hound Tracking
# ==============================================================================

## Exports a bred steed's live genetics, bond & steel caparison barding directly into `MountedCombatSim`!
func export_steed_to_mounted_combat(slot: int, companion_id: int) -> Dictionary:
	if mounted_combat == null:
		return {"ok": false, "error": "mounted_combat_not_attached"}
	if not has_slot(slot) or not companions.has(companion_id):
		return {"ok": false, "error": "invalid_slot_or_companion"}
	var c: Dictionary = companions[companion_id]
	if int(c["owner_slot"]) != slot or String(c["category"]) != "equine":
		return {"ok": false, "error": "equine_not_owned_by_slot"}
	if bool(c["lame"]):
		return {"ok": false, "error": "companion_lame_%s" % String(c["ailment"])}

	if not mounted_combat.has_slot(slot):
		mounted_combat.register_slot(slot, {"riding_skill": 75.0})

	var tr: Dictionary = c["traits"]
	var spec: Dictionary = COMPANION_SPECS[String(c["species"])]
	var mc_id := int(c["mounted_combat_id"])
	var mc_slot_st: Dictionary = mounted_combat._slots[slot]
	var mc_mounts: Dictionary = mc_slot_st["mounts"]
	if mc_id == 0 or not mc_mounts.has(mc_id):
		var reg := mounted_combat.register_mount(slot, String(spec["travel_breed"]), String(c["name"]))
		if not bool(reg["ok"]):
			return reg
		mc_id = int(reg["mount_id"])
		c["mounted_combat_id"] = mc_id

	# Inject real bred steed genetics + bond directly into live MountedCombatSim mount stats!
	var m: Dictionary = mc_mounts[mc_id]
	var speed_bp := int(tr["speed_bp"])
	var stam_bp := int(tr["stamina_bp"])
	var cour_bp := int(tr["courage_bp"])
	var bond_bp := int(c["bond_bp"])
	var shod_bp := int(c["shod_quality_bp"])

	# Pure deterministic projection into MountedCombatSim fields
	m["base_speed_mult"] = snappedf(1.55 + float(speed_bp) / 9500.0 + float(shod_bp) / 40000.0, 0.01)
	m["boldness"] = clampi(int(round(float(cour_bp) / 100.0 * 0.78 + float(bond_bp) / 100.0 * 0.25)), 25, 100)
	var max_st := snappedf(80.0 + float(stam_bp) / 110.0 + float(bond_bp) / 400.0, 0.1)
	m["max_stamina"] = max_st
	m["stamina"] = max_st
	var max_p := snappedf(42.0 + float(cour_bp) / 145.0 + float(bond_bp) / 280.0, 0.1)
	m["max_poise"] = max_p
	m["poise"] = max_p
	m["hp"] = 185.0 if String(c["species"]) == "destrier" else 145.0
	m["max_hp"] = float(m["hp"])

	var has_caparison := String(c["barding_tier"]) == "masterwork_steel_caparison"
	if has_caparison:
		mounted_combat.equip_barding(slot, mc_id, "con.plate", "steel", {"coverage": 0.92, "condition": 1.0})
		mounted_combat.equip_mount_gear(slot, mc_id, "stirrups", "high_cantle_war")
		mounted_combat.equip_mount_gear(slot, mc_id, "spurs", "gilded_masterwork")
	else:
		m["barding"] = {}
		mounted_combat.equip_mount_gear(slot, mc_id, "stirrups", "none")
		mounted_combat.equip_mount_gear(slot, mc_id, "spurs", "none")

	return {
		"ok": true,
		"mount_id": mc_id,
		"base_speed_mult": float(m["base_speed_mult"]),
		"boldness": int(m["boldness"]),
		"max_stamina": float(m["max_stamina"]),
		"max_poise": float(m["max_poise"]),
		"barding_equipped": has_caparison,
	}


## 3. `stables_deploy_companion` — Live MountedCombatSim charge OR FaunaEcologySim hawking / hound-tracking!
func deploy_companion(slot: int, companion_id: int, mission: String, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not companions.has(companion_id):
		return {"ok": false, "error": "unknown_companion"}
	var mis := mission.strip_edges().to_lower()
	if not (mis in VALID_MISSIONS):
		return {"ok": false, "error": "unknown_mission:%s" % mis}

	var c: Dictionary = companions[companion_id]
	if int(c["owner_slot"]) != slot:
		return {"ok": false, "error": "companion_not_owned_by_slot"}
	if bool(c["lame"]) or String(c["ailment"]) != "":
		return {
			"ok": false,
			"error": "companion_unfit_%s" % String(c["ailment"]),
			"companion_id": companion_id,
			"ailment": String(c["ailment"]),
		}

	var sl: Dictionary = slots[slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	var perks := compute_companion_perks(c)

	if mis == "mounted_charge":
		if String(c["category"]) != "equine":
			return {"ok": false, "error": "mounted_charge_requires_equine"}
		var exp := export_steed_to_mounted_combat(slot, companion_id)
		if not bool(exp["ok"]):
			return exp
		var mc_id := int(exp["mount_id"])
		mounted_combat.mount_up(slot, mc_id)
		# Accelerate cleanly to full gallop, couch lance, strike target & test unhorsing resistance!
		mounted_combat.accelerate_mount(slot, "gallop", 2.6)
		var acc2 := mounted_combat.accelerate_mount(slot, "gallop", 2.0)
		var couch := mounted_combat.couch_lance(slot, "wpn.pole.spear")
		var strike := mounted_combat.resolve_couched_lance(slot, -1)
		# Test real unhorsing resistance against a heavy incoming braced counter-blow!
		var resist := mounted_combat.apply_incoming_hit_to_mount(slot, {"pierce": 26.0, "crush": 14.0}, 44.0, {"spear_brace": true})
		var charge_dmg_x100 := int(round(float(strike.get("final_damage", 0.0)) * 100.0))
		var seat_stab_x10 := int(round(float(resist.get("seat_stability", 0.0)) * 10.0))
		var barding_mit_x100 := int(round(float(resist.get("barding_mitigated", 0.0)) * 100.0))
		var rec := {
			"companion_id": companion_id,
			"slot": slot,
			"mount_id": mc_id,
			"speed_mps_x100": int(round(float(acc2.get("speed_mps", 0.0)) * 100.0)),
			"lance_damage_x100": charge_dmg_x100,
			"seat_stability_x10": seat_stab_x10,
			"barding_mitigated_x100": barding_mit_x100,
			"unhorsed": bool(resist.get("unhorsed", false)),
			"reared": bool(resist.get("reared", false)),
			"warhorse_charge_bonus_bp": int(perks["warhorse_charge_bonus_bp"]),
			"day": current_day,
		}
		charge_log.append(rec)
		command_history.append({"op": "stables_deploy_companion", "slot": slot, "companion_id": companion_id, "mission": mis, "tick": current_tick})
		return {
			"ok": true,
			"mission": mis,
			"companion_id": companion_id,
			"mount_id": mc_id,
			"couched": bool(couch.get("ok", false)),
			"impact_speed_mps": float(strike.get("impact_speed_mps", 0.0)),
			"lance_final_damage": float(strike.get("final_damage", 0.0)),
			"lance_damage_x100": charge_dmg_x100,
			"seat_stability": float(resist.get("seat_stability", 0.0)),
			"barding_mitigated": float(resist.get("barding_mitigated", 0.0)),
			"unhorsed": bool(resist.get("unhorsed", false)),
			"reared": bool(resist.get("reared", false)),
			"perks": perks,
		}

	if mis == "upland_hawking":
		if String(c["category"]) != "raptor":
			return {"ok": false, "error": "upland_hawking_requires_raptor"}
		if fauna_sim == null:
			return {"ok": false, "error": "fauna_sim_not_attached"}
		var herd_id := int(opts.get("herd_id", 0))
		if herd_id == 0:
			herd_id = _find_fauna_herd(fauna_sim, ["marsh_heron", "red_stag", "wild_boar"])
		if herd_id == 0:
			return {"ok": false, "error": "no_hawking_quarry_herd"}

		fauna_sim.track_herd(slot, herd_id)
		var hres := fauna_sim.hunt_harvest(slot, herd_id, 1, item_ledger)
		if not bool(hres["ok"]):
			return hres

		# Apply trained Gyrfalcon/Peregrine hawking yield boost (up to +40% = +4000 bp) on pheasant/hare/heron!
		var base_meat := 0
		for dr: Dictionary in (hres["drops"] as Array):
			if String(dr["item_id"]).begins_with("meat."):
				base_meat += int(dr["qty"])
		var yield_bp := int(perks["hawking_yield_bonus_bp"])
		@warning_ignore("integer_division")
		var bonus_fowl := maxi(1, (maxi(3, base_meat) * yield_bp + 5000) / BPS_SCALE)
		if item_ledger != null and item_ledger.is_slot_active(slot):
			fauna_sim._credit_ledger_commodity(item_ledger, slot, "meat.fowl", bonus_fowl, "fresh", "prime", 0.35)
		sl["hawking_bonus_yield_total"] = int(sl["hawking_bonus_yield_total"]) + bonus_fowl
		c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 320)

		var hunt_id := _alloc_id64(HUNT_ID_TAG, slot, next_hunt_seq)
		next_hunt_seq += 1
		hunting_log.append({
			"hunt_id": hunt_id,
			"kind": "upland_hawking",
			"slot": slot,
			"companion_id": companion_id,
			"herd_id": herd_id,
			"base_meat": base_meat,
			"hawking_bonus_fowl": bonus_fowl,
			"hawking_yield_bonus_bp": yield_bp,
			"day": current_day,
		})
		command_history.append({"op": "stables_deploy_companion", "slot": slot, "companion_id": companion_id, "mission": mis, "tick": current_tick})
		return {
			"ok": true,
			"mission": mis,
			"hunt_id": hunt_id,
			"herd_id": herd_id,
			"base_meat_qty": base_meat,
			"hawking_bonus_fowl": bonus_fowl,
			"total_game_yield": base_meat + bonus_fowl,
			"hawking_yield_bonus_bp": yield_bp,
		}

	# Scent Hound missions: `hound_track` (boosts red_stag/wild_boar tracking accuracy) & `wolf_watch`!
	if String(c["category"]) != "hound":
		return {"ok": false, "error": "mission_requires_scent_hound"}
	if fauna_sim == null:
		return {"ok": false, "error": "fauna_sim_not_attached"}

	var target_herd := int(opts.get("herd_id", 0))
	if target_herd == 0:
		target_herd = _find_fauna_herd(fauna_sim, ["red_stag", "wild_boar"])
	if target_herd == 0:
		return {"ok": false, "error": "no_trackable_game_herd"}

	var tr_res := fauna_sim.track_herd(slot, target_herd)
	if not bool(tr_res["ok"]):
		return tr_res
	var base_acc_bp := int(tr_res["accuracy_bonus_bps"])
	var hound_boost_bp := int(perks["hound_track_bonus_bp"])
	var boosted_acc_bp := mini(9500, base_acc_bp + hound_boost_bp)
	# Write boosted tracking accuracy back onto live FaunaEcologySim slot tracking table!
	if fauna_sim.slots.has(slot):
		var f_tr: Dictionary = (fauna_sim.slots[slot] as Dictionary)["tracked_herds"]
		if f_tr.has(str(target_herd)):
			(f_tr[str(target_herd)] as Dictionary)["accuracy_bonus_bps"] = boosted_acc_bp
			(f_tr[str(target_herd)] as Dictionary)["hound_companion_id"] = companion_id

	# Scan live FaunaEcologySim herds for nearby timber_wolf packs and emit early warning!
	var wolf_packs_detected: Array[int] = []
	var warn_range_m := int(perks["wolf_warning_range_m"])
	for hid: int in fauna_sim.herd_ids():
		var h: Dictionary = fauna_sim.herds[hid]
		if String(h["species_id"]) == "timber_wolf" and int(h["population"]) > 0:
			var dist_m := int(h.get("settlement_dist_m", 350))
			if dist_m <= warn_range_m + 180:
				wolf_packs_detected.append(hid)
	if not wolf_packs_detected.is_empty():
		sl["wolf_warnings_issued"] = int(sl["wolf_warnings_issued"]) + 1
		var home_sid := int(sl["home_estate_id"])
		_emit_notice_event(slot, "event.MonsterRaid", home_sid,
			"Hound Warning: %s bayed at %d timber wolf pack(s) prowling within %dm!" % [
				String(c["name"]), wolf_packs_detected.size(), warn_range_m], false)

	sl["hound_tracks_completed"] = int(sl["hound_tracks_completed"]) + 1
	c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 340)
	var hunt_id := _alloc_id64(HUNT_ID_TAG, slot, next_hunt_seq)
	next_hunt_seq += 1
	hunting_log.append({
		"hunt_id": hunt_id,
		"kind": mis,
		"slot": slot,
		"companion_id": companion_id,
		"herd_id": target_herd,
		"species_id": String(tr_res["species_id"]),
		"base_accuracy_bp": base_acc_bp,
		"boosted_accuracy_bp": boosted_acc_bp,
		"wolf_packs_detected": wolf_packs_detected,
		"day": current_day,
	})
	command_history.append({"op": "stables_deploy_companion", "slot": slot, "companion_id": companion_id, "mission": mis, "tick": current_tick})
	return {
		"ok": true,
		"mission": mis,
		"hunt_id": hunt_id,
		"herd_id": target_herd,
		"species_id": String(tr_res["species_id"]),
		"base_accuracy_bp": base_acc_bp,
		"hound_boost_bp": hound_boost_bp,
		"boosted_accuracy_bp": boosted_acc_bp,
		"wolf_packs_detected": wolf_packs_detected,
		"wolf_warning_issued": not wolf_packs_detected.is_empty(),
	}


static func _find_fauna_herd(fsim: FaunaEcologySim, species_pref: Array[String]) -> int:
	var hids := fsim.herd_ids()
	for sp: String in species_pref:
		for hid: int in hids:
			var h: Dictionary = fsim.herds[hid]
			if String(h["species_id"]) == sp and int(h["population"]) > 2 and not bool(h["depleted"]):
				return hid
	return 0


# ==============================================================================
# Seasonal Shire Steeplechase, Royal Hawking Trial & Stud Listing
# ==============================================================================

## 4. `stables_enter_derby` — Competes against real Chronicle noble rivals for purse & glory!
func enter_derby(slot: int, companion_id: int, event_kind: String, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not companions.has(companion_id):
		return {"ok": false, "error": "unknown_companion"}
	var evk := event_kind.strip_edges().to_lower()
	if not (evk in VALID_DERBY_EVENTS):
		return {"ok": false, "error": "unknown_derby_event:%s" % evk}

	var c: Dictionary = companions[companion_id]
	if int(c["owner_slot"]) != slot:
		return {"ok": false, "error": "companion_not_owned_by_slot"}
	if bool(c["lame"]) or String(c["ailment"]) != "":
		return {
			"ok": false,
			"error": "companion_unfit_for_trial_%s" % String(c["ailment"]),
			"ailment": String(c["ailment"]),
		}
	if evk == "steeplechase" and String(c["category"]) != "equine":
		return {"ok": false, "error": "steeplechase_requires_equine"}
	if evk == "hawking_trial" and String(c["category"]) != "raptor":
		return {"ok": false, "error": "hawking_trial_requires_raptor"}
	if evk == "hound_trial" and String(c["category"]) != "hound":
		return {"ok": false, "error": "hound_trial_requires_hound"}

	var sl: Dictionary = slots[slot]
	if int(sl["coin_cp"]) < DERBY_ENTRY_FEE_CP:
		return {"ok": false, "error": "insufficient_coin", "needed_cp": DERBY_ENTRY_FEE_CP}
	sl["coin_cp"] = int(sl["coin_cp"]) - DERBY_ENTRY_FEE_CP
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var derby_id := _alloc_id64(DERBY_ID_TAG, slot, next_derby_seq)
	next_derby_seq += 1

	var venue_sid := int(opts.get("venue_id", _default_estate_id("tournament_circuit")))
	if not stud_estates.has(venue_sid):
		venue_sid = _default_estate_id("tournament_circuit")
	var venue: Dictionary = stud_estates[venue_sid]
	var purse_cp := int(venue.get("tournament_purse_cp", 680))

	# Pure fixed-point integer trial score from bred traits + bond + shoeing/barding + pedigree generation!
	var tr: Dictionary = c["traits"]
	var bond_bp := int(c["bond_bp"])
	var shod_bp := int(c["shod_quality_bp"])
	var player_score_bp := 0
	@warning_ignore("integer_division")
	if evk == "steeplechase":
		player_score_bp = (int(tr["speed_bp"]) * 36 + int(tr["stamina_bp"]) * 28 + int(tr["courage_bp"]) * 16 + bond_bp * 12 + shod_bp * 8) / 100
		if String(c["barding_tier"]) == "masterwork_steel_caparison":
			player_score_bp += 280
	elif evk == "hawking_trial":
		player_score_bp = (int(tr["speed_bp"]) * 34 + int(tr["courage_bp"]) * 28 + int(tr["temperament_bp"]) * 16 + bond_bp * 22) / 100
	else:
		player_score_bp = (int(tr["stamina_bp"]) * 34 + int(tr["temperament_bp"]) * 24 + int(tr["courage_bp"]) * 20 + bond_bp * 22) / 100

	if not bool(c["inbred"]) and int(c["generation"]) >= 2:
		player_score_bp += 220
	var race_jit := RealmRng.draw_int_range(world_seed, derby_id, RealmRng.STREAM_POL_BATTLE, current_day, slot, -140, 220)
	player_score_bp = clampi(player_score_bp + race_jit, 1000, 11500)

	# Build standings against 3 live Chronicle noble rivals!
	var standings: Array[Dictionary] = [{
		"entry_name": "%s (%s)" % [String(c["name"]), String(sl["stud_name"])],
		"owner_name": String(sl["display_name"]),
		"is_player": true,
		"score_bp": player_score_bp,
		"arms": (c["arms"] as Dictionary).duplicate(true),
	}]
	var score_field := "steed_score_bp" if evk == "steeplechase" else ("hawk_score_bp" if evk == "hawking_trial" else "hound_score_bp")
	for i in mini(3, noble_rivals.size()):
		var rv: Dictionary = noble_rivals[i]
		var r_jit := RealmRng.draw_int_range(world_seed, derby_id, RealmRng.STREAM_POL_BATTLE, current_day, 10 + i, -220, 180)
		var r_score := int(rv[score_field]) + r_jit
		standings.append({
			"entry_name": "%s's Entry" % String(rv["name"]),
			"owner_name": String(rv["name"]),
			"is_player": false,
			"score_bp": r_score,
			"arms": (rv["arms"] as Dictionary).duplicate(true),
		})
	standings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score_bp"]) != int(b["score_bp"]):
			return int(a["score_bp"]) > int(b["score_bp"])
		return String(a["entry_name"]) < String(b["entry_name"])
	)

	var place := 1
	for idx in standings.size():
		if bool((standings[idx] as Dictionary)["is_player"]):
			place = idx + 1
			break

	var payout_cp := 0
	if place == 1:
		payout_cp = purse_cp
		c["derby_wins"] = int(c["derby_wins"]) + 1
		sl["derby_wins"] = int(sl["derby_wins"]) + 1
		sl["prestige_bp"] = mini(BPS_SCALE, int(sl["prestige_bp"]) + 1400)
		c["bond_bp"] = mini(BPS_SCALE, int(c["bond_bp"]) + 500)
		var win_txt := "Derby Champion at %s! %s won the %s (Score %d bp) claiming the %d cp Royal Purse!" % [
			String(venue["name"]), String(c["name"]), evk.replace("_", " ").capitalize(), player_score_bp, payout_cp]
		_emit_notice_event(slot, "event.ContestWon", venue_sid, win_txt, true)
		_emit_notice_event(slot, "event.Duel", venue_sid, win_txt, true)
	elif place == 2:
		@warning_ignore("integer_division")
		payout_cp = purse_cp / 3
		sl["prestige_bp"] = mini(BPS_SCALE, int(sl["prestige_bp"]) + 450)

	sl["coin_cp"] = int(sl["coin_cp"]) + payout_cp
	sl["derby_winnings_cp"] = int(sl["derby_winnings_cp"]) + payout_cp
	if item_ledger != null and item_ledger.is_slot_active(slot) and payout_cp > 0:
		var ldst: Dictionary = item_ledger.slot_state(slot)
		ldst["coin"] = int(ldst["coin"]) + payout_cp

	var drec := {
		"derby_id": derby_id,
		"slot": slot,
		"companion_id": companion_id,
		"companion_name": String(c["name"]),
		"event_kind": evk,
		"venue_id": venue_sid,
		"venue_name": String(venue["name"]),
		"place": place,
		"won": place == 1,
		"player_score_bp": player_score_bp,
		"payout_cp": payout_cp,
		"standings": standings,
		"day": current_day,
	}
	derby_log.append(drec)
	command_history.append({"op": "stables_enter_derby", "slot": slot, "companion_id": companion_id, "event_kind": evk, "place": place, "tick": current_tick})
	return {
		"ok": true,
		"derby_id": derby_id,
		"venue_name": String(venue["name"]),
		"event_kind": evk,
		"place": place,
		"won": place == 1,
		"player_score_bp": player_score_bp,
		"payout_cp": payout_cp,
		"standings": standings,
	}


## 5. `stables_manage_stud_listing` — Lists/unlists a male companion at stud for cross-slot breeding fees!
func manage_stud_listing(slot: int, companion_id: int, stud_fee_cp: int) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not companions.has(companion_id):
		return {"ok": false, "error": "unknown_companion"}
	if stud_fee_cp < 0 or stud_fee_cp > 50000:
		return {"ok": false, "error": "invalid_stud_fee"}
	var c: Dictionary = companions[companion_id]
	if int(c["owner_slot"]) != slot:
		return {"ok": false, "error": "companion_not_owned_by_slot"}
	if String(c["sex"]) != "male":
		return {"ok": false, "error": "only_male_can_stand_at_stud"}
	if bool(c["lame"]):
		return {"ok": false, "error": "companion_unfit_ailment"}

	c["stud_fee_cp"] = stud_fee_cp
	var sl: Dictionary = slots[slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	command_history.append({"op": "stables_manage_stud_listing", "slot": slot, "companion_id": companion_id, "stud_fee_cp": stud_fee_cp, "tick": current_tick})
	return {"ok": true, "companion_id": companion_id, "stud_fee_cp": stud_fee_cp, "listed": stud_fee_cp > 0}


# ==============================================================================
# CommandOps / CommandBus Dispatch
# ==============================================================================

func submit_command(slot: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var err := CommandOps.check_args(op, args)
	if err != "":
		return {"ok": false, "error": err}
	match op:
		&"stables_breed_companion":
			return breed_companion(slot, int(args["sire_id"]), int(args["dam_id"]), String(args["name"]), args.get("opts", {}) as Dictionary)
		&"stables_train_and_bond":
			return train_and_bond(slot, int(args["companion_id"]), String(args["activity"]), args.get("opts", {}) as Dictionary)
		&"stables_deploy_companion":
			return deploy_companion(slot, int(args["companion_id"]), String(args["mission"]), args.get("opts", {}) as Dictionary)
		&"stables_enter_derby":
			return enter_derby(slot, int(args["companion_id"]), String(args["event_kind"]), args.get("opts", {}) as Dictionary)
		&"stables_manage_stud_listing":
			return manage_stud_listing(slot, int(args["companion_id"]), int(args["stud_fee_cp"]))
		_:
			return {"ok": false, "error": "unsupported_stables_op:%s" % String(op)}


func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


# ==============================================================================
# Internal Helpers: Promoted `$i64` ItemLedger Minting & NoticeFeed Bridging
# ==============================================================================

func _mint_pedigree_deed(slot: int, comp: Dictionary, mean_bp: int) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot):
		return 0
	var sl: Dictionary = slots[slot]
	var ldst: Dictionary = item_ledger.slot_state(slot)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot)
	var cname := String(comp["name"])
	var blazon := String((comp["arms"] as Dictionary).get("blazon", ""))
	var display_name := "Registered Pedigree Deed: %s (Gen %d)" % [cname, int(comp["generation"])]
	var spec: Dictionary = COMPANION_SPECS[String(comp["species"])]
	@warning_ignore("integer_division")
	var val_cp := (int(spec["base_value_cp"]) * mean_bp) / 6500
	var loot_row := {
		"display_name": display_name,
		"companion_id": int(comp["companion_id"]),
		"species": String(comp["species"]),
		"generation": int(comp["generation"]),
		"sire_name": String(comp["sire_name"]),
		"dam_name": String(comp["dam_name"]),
		"coat_morph": String(comp["coat_morph"]),
		"mean_trait_bp": mean_bp,
		"blazon": blazon,
		"tags": ["stables", "pedigree_deed", String(comp["species"])],
		"uses": ["pedigree", "stud_registry", "trade"],
		"doc": "%s — %s × %s (%s, %d bp). Arms: %s" % [
			cname, String(comp["sire_name"]), String(comp["dam_name"]),
			String(comp["coat_morph"]), mean_bp, blazon],
		"value": float(val_cp),
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, "stables_pedigree_deed", loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": String(sl["home_estate_name"]),
		"display_name": display_name,
		"weight_kg": 0.15,
		"volume_l": 0.10,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(sl["home_estate_name"]),
	})
	item.promote(
		"royal_stud_pedigree_deed",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(sl["home_estate_name"])
	)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _mint_caparison_barding(slot: int, comp: Dictionary) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot):
		return 0
	var sl: Dictionary = slots[slot]
	var ldst: Dictionary = item_ledger.slot_state(slot)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot)
	var blazon := String((comp["arms"] as Dictionary).get("blazon", ""))
	var display_name := "Masterwork Caparison Barding of %s" % String(sl["stud_name"])
	var loot_row := {
		"display_name": display_name,
		"companion_id": int(comp["companion_id"]),
		"construction": "con.plate",
		"material": "steel",
		"blazon": blazon,
		"tags": ["stables", "barding", "caparison", "masterwork"],
		"uses": ["mounted_combat", "tournament"],
		"doc": "Tempered steel chanfron & peytral draped in matte heraldic wool: %s." % blazon,
		"value": float(CAPARISON_CRAFT_COST_CP * 2),
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, "stables_masterwork_caparison", loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": String(sl["home_estate_name"]),
		"display_name": display_name,
		"weight_kg": 18.0,
		"volume_l": 12.0,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(sl["home_estate_name"]),
	})
	item.promote(
		"masterwork_heraldic_caparison",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(sl["home_estate_name"])
	)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _emit_notice_event(slot: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot, event_kind, {
		"event_id": (0x26 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.85,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot: int, deed_kind: String, settlement_id: int, text: String) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_deed(slot, deed_kind, {
		"event_id": (0x27 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.80,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"acted_on": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


# ==============================================================================
# Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var estates_out: Array = []
	for sid: int in _sorted_int_keys(stud_estates):
		estates_out.append((stud_estates[sid] as Dictionary).duplicate(true))

	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var comps_out: Array = []
	for cid: int in _sorted_int_keys(companions):
		comps_out.append((companions[cid] as Dictionary).duplicate(true))

	var slots_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"next_companion_seq": next_companion_seq,
		"next_derby_seq": next_derby_seq,
		"next_hunt_seq": next_hunt_seq,
		"next_stud_tx_seq": next_stud_tx_seq,
		"notice_seq": _notice_seq,
		"stud_estates": estates_out,
		"realms": realms_out,
		"noble_rivals": noble_rivals.duplicate(true),
		"slots": slots_out,
		"companions": comps_out,
		"breeding_log": breeding_log.duplicate(true),
		"derby_log": derby_log.duplicate(true),
		"hunting_log": hunting_log.duplicate(true),
		"charge_log": charge_log.duplicate(true),
		"welfare_log": welfare_log.duplicate(true),
		"stud_fee_log": stud_fee_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `StablesFalconrySim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_stables_format"}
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

	if not (d.get("stud_estates") is Array) or not (d.get("companions") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_estates: Dictionary = {}
	for ev in (d["stud_estates"] as Array):
		if not (ev is Dictionary):
			return {"ok": false, "error": "invalid_estate_row"}
		var ed: Dictionary = (ev as Dictionary).duplicate(true)
		new_estates[int(ed["id"])] = ed

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_comps: Dictionary = {}
	for cv in (d["companions"] as Array):
		if not (cv is Dictionary):
			return {"ok": false, "error": "invalid_companion_row"}
		var cd: Dictionary = (cv as Dictionary).duplicate(true)
		new_comps[int(cd["companion_id"])] = cd

	var new_slots: Dictionary = {}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk).strip_edges()
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sks}
		var sl_i := sks.to_int()
		if not is_valid_slot(sl_i):
			return {"ok": false, "error": "slot_out_of_range:%d" % sl_i}
		var sv: Variant = (d["slots"] as Dictionary)[sk]
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_slot_record:%d" % sl_i}
		new_slots[sl_i] = (sv as Dictionary).duplicate(true)

	# Atomic commit
	world_seed = int(d.get("world_seed", 1))
	current_tick = maxi(0, int(d.get("current_tick", 0)))
	current_day = maxi(1, int(d.get("current_day", 1)))
	current_year = maxi(1, int(d.get("current_year", 104)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_companion_seq = maxi(1, int(d.get("next_companion_seq", 1)))
	next_derby_seq = maxi(1, int(d.get("next_derby_seq", 1)))
	next_hunt_seq = maxi(1, int(d.get("next_hunt_seq", 1)))
	next_stud_tx_seq = maxi(1, int(d.get("next_stud_tx_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	stud_estates = new_estates
	realms = new_realms
	noble_rivals = _copy_dict_array(d.get("noble_rivals", []))
	slots = new_slots
	companions = new_comps
	breeding_log = _copy_dict_array(d.get("breeding_log", []))
	derby_log = _copy_dict_array(d.get("derby_log", []))
	hunting_log = _copy_dict_array(d.get("hunting_log", []))
	charge_log = _copy_dict_array(d.get("charge_log", []))
	welfare_log = _copy_dict_array(d.get("welfare_log", []))
	stud_fee_log = _copy_dict_array(d.get("stud_fee_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `StablesFalconrySim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `GATH` mixed sectioned chunk with shared section 255 + per-slot sections, `END_`).
func pack_format3_envelope(slot_list: Array = [0, 1]) -> Dictionary:
	var slots_clean: Array[int] = []
	var src: Array = slot_list if not slot_list.is_empty() else active_slots()
	for sv: Variant in src:
		var si := int(sv)
		if is_valid_slot(si) and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-stables-falconry",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "stables_falconry_state",
	}

	var gath_sections: Array = []
	gath_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		gath_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("GATH", gath_sections, 1, SaveGame.F_OPTIONAL),
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `StablesFalconrySim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"error": String(read_res.get("error", "read_envelope_failed")),
			"code": String(read_res.get("code", "")),
		}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("GATH"):
		return {"ok": false, "error": "missing_GATH_chunk"}
	var gath_ch: Dictionary = by_tag["GATH"]
	var decoded: Dictionary = gath_ch.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_GATH_shared_section_255"}

	var shared_dict: Variant = decoded[shared_key]
	var wseed := int((shared_dict as Dictionary).get("world_seed", 1)) if (shared_dict is Dictionary) else 1
	var sim := StablesFalconrySim.new(wseed)
	var imp := sim.import_state_dict(shared_dict, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
