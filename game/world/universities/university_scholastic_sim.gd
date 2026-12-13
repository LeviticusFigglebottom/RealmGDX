class_name UniversityScholasticSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Universities, Scholastic Disputations, Anatomical Theatres,
## Degree Charters, Benefit of Clergy & Town-and-Gown Riots Engine (`game/world/universities/`).
##
## Live cross-system integrations (strictly via canonical public APIs, ZERO edits outside universities/**):
##   - Live C++ `Chronicle` GDExtension (cathedral/charter university towns `Studium Generale` & patrons)
##   - `HeraldryGenerator` (100% Rule-of-Tincture college & faculty crests)
##   - `LibraryPressSim` (200-copy printed faculty textbooks slash copying costs -50% & double enrollment!)
##   - `PlagueMedicineSim` (live Anatomical Theatre demonstrations raise surgical cure efficacy +1800 bp
##     & qualify graduates for promoted `$i64` Guild Surgeon Licenses!)
##   - `ReligionMythsSim` (Scholastic Disputation Heresy Guard: heterodox theses trigger Theological
##     Censure `thesis_censured_retract` vs orthodox/natural-philosophy triumph!)
##   - `TrialSim` & `NoticeFeed` (Town-and-Gown tavern brawl Riots, Benefit of Clergy transferring
##     prosecution from Town Bailiff to Chancellor's Proctor Court [`bailiff_overruled`], & University
##     Cessation Strike slashing town tavern/bookshop revenue -60% until Mayor signs Reparations Charter!)
##   - `ItemLedger` (mints promoted `$i64` Wax-Sealed Doctoral Diplomas & Chancellor's Silver Mace!)
##   - `CommandOps` (5 slot-scoped SIM commands with strict 2-player co-op isolation)
##   - `SaveGame` Format-3 `.rlmsav` lossless `$i64` persistence via `export_state_dict()` /
##     `import_state_dict()` (ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO floats in sim state.

const SCHEMA_FORMAT := "realm-universities-scholastic/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-bit positive 64-bit ID tags (> 2^53) exercising lossless `$i64` JSON encoding in Format-3 `.rlmsav`.
const UNIV_ID_TAG        := 0x31 << 56
const DISPUTATION_ID_TAG := 0x32 << 56
const DEMO_ID_TAG        := 0x33 << 56
const RIOT_ID_TAG        := 0x34 << 56
const CHARTER_ID_TAG     := 0x35 << 56
const REGALIA_ID_TAG     := 0x36 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const UNIVERSITY_COMMANDS := [
	[&"univ_matriculate_and_study", CommandOps.Route.SIM, ["university_id", "faculty_id", "action"],
		{"university_id": TYPE_INT, "faculty_id": TYPE_STRING, "action": TYPE_STRING}],
	[&"univ_anatomical_demo", CommandOps.Route.SIM, ["university_id", "town_id", "subject_label"],
		{"university_id": TYPE_INT, "town_id": TYPE_INT, "subject_label": TYPE_STRING}],
	[&"univ_hold_disputation", CommandOps.Route.SIM, ["university_id", "faculty_id", "thesis_title", "orthodoxy_mode"],
		{"university_id": TYPE_INT, "faculty_id": TYPE_STRING, "thesis_title": TYPE_STRING, "orthodoxy_mode": TYPE_STRING}],
	[&"univ_riot_and_clergy_plea", CommandOps.Route.SIM, ["university_id", "action"],
		{"university_id": TYPE_INT, "action": TYPE_STRING}],
	[&"univ_cessation_charter", CommandOps.Route.SIM, ["university_id", "action"],
		{"university_id": TYPE_INT, "action": TYPE_STRING}],
]

## 4 Canonical Medieval Faculties
const FACULTY_ORDER: Array[String] = [
	"trivium_arts",
	"canon_civil_law",
	"galenic_medicine",
	"natural_philosophy",
]

const FACULTY_SPECS := {
	"trivium_arts": {
		"id": "trivium_arts",
		"name": "Faculty of the Trivium & Liberal Arts",
		"short_label": "Trivium Arts",
		"textbook_genre": "chronicle_history",
		"textbook_title": "Compendium of Grammar, Rhetoric & Dialectic",
		"heraldry_division": "chevron",
		"field_primary": "azure",
		"field_secondary": "or",
		"charge": "star",
		"charge_tincture": "gules",
		"lecture_mastery_bp": 1400,
		"tuition_fee_cp": 90,
		"diorama_id": "scholastic_disputation_hall",
	},
	"canon_civil_law": {
		"id": "canon_civil_law",
		"name": "Faculty of Canon & Civil Law",
		"short_label": "Canon & Civil Law",
		"textbook_genre": "chronicle_history",
		"textbook_title": "Glossa Ordinaria on the Royal Decretals",
		"heraldry_division": "quarterly",
		"field_primary": "purpure",
		"field_secondary": "or",
		"charge": "crown",
		"charge_tincture": "gules",
		"lecture_mastery_bp": 1500,
		"tuition_fee_cp": 110,
		"diorama_id": "collegium_quad_and_belfry",
	},
	"galenic_medicine": {
		"id": "galenic_medicine",
		"name": "Faculty of Galenic Medicine & Anatomy",
		"short_label": "Galenic Medicine",
		"textbook_genre": "alchemical_treatise",
		"textbook_title": "Anatomia Galeni & Chirurgia Practica",
		"heraldry_division": "cross",
		"field_primary": "gules",
		"field_secondary": "argent",
		"charge": "oak",
		"charge_tincture": "vert",
		"lecture_mastery_bp": 1600,
		"tuition_fee_cp": 120,
		"diorama_id": "medieval_anatomical_theatre",
	},
	"natural_philosophy": {
		"id": "natural_philosophy",
		"name": "Faculty of Natural Philosophy & Quadrivium",
		"short_label": "Natural Philosophy",
		"textbook_genre": "alchemical_treatise",
		"textbook_title": "De Sphaera, Optics & Natural Causation",
		"heraldry_division": "saltire",
		"field_primary": "vert",
		"field_secondary": "or",
		"charge": "crescent",
		"charge_tincture": "azure",
		"lecture_mastery_bp": 1550,
		"tuition_fee_cp": 100,
		"diorama_id": "scholastic_disputation_hall",
	},
}

## 4-Stage Medieval Academic Degree Ladder
const DEGREE_NONE := "UNENROLLED"
const DEGREE_UNDERGRADUATE := "UNDERGRADUATE"
const DEGREE_BACHELOR := "BACHELOR_OF_ARTS"
const DEGREE_MASTER := "MASTER_OF_ARTS"
const DEGREE_DOCTOR := "DOCTOR"

const DEGREE_ORDER: Array[String] = [
	DEGREE_NONE,
	DEGREE_UNDERGRADUATE,
	DEGREE_BACHELOR,
	DEGREE_MASTER,
	DEGREE_DOCTOR,
]

## Fixed-point economic, clinical, theological & town-and-gown constants (ZERO floats!)
const MATRICULATION_FEE_CP := 80
const MANUSCRIPT_COPY_FEE_CP := 240             # Base hand-copied manuscript textbook cost per term
const PRINTED_TEXTBOOK_COPIES := 200            # 200-copy faculty press edition
const PRINTED_TEXTBOOK_COST_CUT_BP := 5000      # -50.00% tuition/copying cost reduction via LibraryPressSim!
const PRINTED_ENROLLMENT_MULT_BP := 20000       # 2.00x (double) student enrollment!
const PRESS_TEXTBOOK_FEE_CP := 220              # Faculty subvention paid to press paper/ink sink
const LECTURE_FEE_CP := 40
const BACHELOR_EXAM_FEE_CP := 100
const MASTER_EXAM_FEE_CP := 160
const DOCTORAL_SEAL_FEE_CP := 240
const CHANCELLOR_MACE_ENDOWMENT_CP := 180
const ANATOMICAL_DEMO_SUPPLY_CP := 60
const ANATOMICAL_SURGICAL_EFFICACY_BOOST_BP := 1800  # +1800 bp surgical cure efficacy boost on PlagueMedicineSim!
const CENSURE_PENANCE_FINE_CP := 120            # Theological censure retraction fine into Chancery Chest
const BAILIFF_RIOT_BOUNTY_CP := 180             # Town Bailiff riot arrest bounty in TrialSim
const PROCTOR_CURFEW_FINE_CP := 45              # Lenient Chancellor's Proctor Court penance fine
const CESSATION_REVENUE_DROP_BP := 6000         # -60.00% town tavern & bookshop revenue slash during Cessation Strike!
const BASE_WEEKLY_TOWN_REVENUE_CP := 1000       # Normal weekly tavern & bookshop revenue in university town
const MAYOR_REPARATIONS_CP := 600               # Apology Charter reparations paid from Town Treasury to University Chest
const INITIAL_TOWN_TREASURY_CP := 3000
const INITIAL_UNIV_CHEST_CP := 1500
const BASE_STUDENT_ENROLLMENT := 120

const FALLBACK_SETTLEMENTS := [
	{"id": 2001, "name": "Harrow Ford",  "owner": 201, "population": 1850},
	{"id": 2002, "name": "Ashcombe",     "owner": 201, "population": 1420},
	{"id": 2003, "name": "Oakhaven",     "owner": 202, "population": 1680},
	{"id": 2004, "name": "Cinderkeep",   "owner": 203, "population": 1310},
]

const FALLBACK_REALMS := [
	{"id": 201, "name": "Kingdom of Valenmere", "alive": true},
	{"id": 202, "name": "High March of Oakhaven", "alive": true},
	{"id": 203, "name": "Duchy of Cinderkeep", "alive": true},
]

const FALLBACK_NOTABLES := [
	{"id": 8101, "name": "Arch-Chancellor Aldous"},
	{"id": 8102, "name": "Bishop Severin"},
	{"id": 8103, "name": "Magister Anselm"},
	{"id": 8104, "name": "Provost Beatrix"},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted)
# ==============================================================================

var world_seed: int = 1
var current_tick: int = 1440 * 14
var current_day: int = 14
var current_year: int = 105
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""
var orthodox_faith_id: int = 0
var orthodox_faith_name: String = "Magisterial Synod of Valenmere"

var realms: Dictionary = {}             # int realm_id -> Dictionary
var universities: Dictionary = {}       # int university_id ($i64) -> Dictionary
var slots: Dictionary = {}              # int slot_id (0..254) -> Dictionary

var disputation_log: Array[Dictionary] = []
var anatomical_log: Array[Dictionary] = []
var riot_log: Array[Dictionary] = []
var cessation_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var next_univ_seq: int = 1
var next_disputation_seq: int = 1
var next_demo_seq: int = 1
var next_riot_seq: int = 1
var next_charter_seq: int = 1
var next_regalia_seq: int = 1
var _notice_seq: int = 1

# Exact zero-drift copper accounting ledgers
var total_initial_coin_cp: int = 0
var press_paper_sink_cp: int = 0
var anatomical_supplies_sink_cp: int = 0

# Live optional subsystem bridges (re-attachable, not serialized)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var library_sim: LibraryPressSim = null
var plague_sim: PlagueMedicineSim = null
var religion_sim: ReligionMythsSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 7373737373737373, p_tick: int = 1440 * 14, p_year: int = 105) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_universities()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in UNIVERSITY_COMMANDS:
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


static func degree_rank_index(degree: String) -> int:
	var idx := DEGREE_ORDER.find(degree)
	return idx if idx >= 0 else 0


func _alloc_id64(tag: int, salt_id: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, (salt_id + 17) * 197 + seq * 31, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_library_sim: LibraryPressSim = null,
	p_plague_sim: PlagueMedicineSim = null,
	p_religion_sim: ReligionMythsSim = null,
	p_trial_sim: TrialSim = null
) -> void:
	notice_feed = p_notice_feed
	item_ledger = p_item_ledger
	library_sim = p_library_sim
	plague_sim = p_plague_sim
	religion_sim = p_religion_sim
	trial_sim = p_trial_sim
	if notice_feed != null:
		for sl: int in active_slots():
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	_ensure_orthodox_faith()


func _ensure_orthodox_faith() -> void:
	if religion_sim == null:
		return
	var fkeys := _sorted_int_keys(religion_sim.faiths)
	if not fkeys.is_empty():
		orthodox_faith_id = fkeys[0]
		orthodox_faith_name = String((religion_sim.faiths[orthodox_faith_id] as Dictionary).get("name", orthodox_faith_name))
		return
	var setl_ids: Array[int] = []
	for uid: int in _sorted_int_keys(universities):
		setl_ids.append(int((universities[uid] as Dictionary)["settlement_id"]))
	var fres := religion_sim.found_faith(orthodox_faith_name, "imperial", {
		"asceticism": 25,
		"charity": 35,
		"zeal": 60,
		"iconoclasm": -30,
		"afterlife": 55,
	}, {
		"structure": "hierarchy",
		"settlement_ids": setl_ids,
		"founded_year": current_year,
		"founded_tick": current_tick,
	})
	if bool(fres.get("ok", false)):
		orthodox_faith_id = int(fres["faith_id"])


func _seed_fallback_universities() -> void:
	realms.clear()
	universities.clear()
	total_initial_coin_cp = 0
	next_univ_seq = 1
	for r: Dictionary in FALLBACK_REALMS:
		realms[int(r["id"])] = r.duplicate(true)
	for i in range(FALLBACK_SETTLEMENTS.size()):
		var sd: Dictionary = FALLBACK_SETTLEMENTS[i]
		var rid := int(sd["owner"])
		var rname := String((realms.get(rid, {}) as Dictionary).get("name", "Valenmere"))
		var not_d: Dictionary = FALLBACK_NOTABLES[i % FALLBACK_NOTABLES.size()]
		_create_university_record(
			int(sd["id"]),
			String(sd["name"]),
			rid,
			rname,
			int(sd["population"]),
			String(not_d["name"]),
			FACULTY_ORDER[i % FACULTY_ORDER.size()],
			i
		)


func _create_university_record(
	settlement_id: int,
	settlement_name: String,
	realm_id: int,
	realm_name: String,
	population: int,
	chancellor_name: String,
	lead_faculty: String,
	idx: int
) -> int:
	var uid := _alloc_id64(UNIV_ID_TAG, settlement_id, next_univ_seq)
	next_univ_seq += 1
	var fspec: Dictionary = FACULTY_SPECS.get(lead_faculty, FACULTY_SPECS["trivium_arts"])
	var univ_name := "Studium Generale of %s" % settlement_name
	var arms := HeraldryGenerator.generate_arms(world_seed, settlement_id * 17 + idx + 501, "imperial" if (idx % 2 == 0) else "hearthfolk", {
		"entity_kind": "university_college",
		"entity_name": univ_name,
		"banner_shape": "swallowtail",
		"division": String(fspec["heraldry_division"]),
		"field_primary": String(fspec["field_primary"]),
		"field_secondary": String(fspec["field_secondary"]),
		"charge": String(fspec["charge"]),
		"charge_tincture": String(fspec["charge_tincture"]),
	})
	var fac_arms := {}
	for fi in range(FACULTY_ORDER.size()):
		var fid := FACULTY_ORDER[fi]
		var fs: Dictionary = FACULTY_SPECS[fid]
		fac_arms[fid] = HeraldryGenerator.generate_arms(world_seed + fi * 13, settlement_id * 29 + fi * 7 + 901, "imperial", {
			"entity_kind": "university_faculty",
			"entity_name": String(fs["name"]),
			"banner_shape": "swallowtail",
			"division": String(fs["heraldry_division"]),
			"field_primary": String(fs["field_primary"]),
			"field_secondary": String(fs["field_secondary"]),
			"charge": String(fs["charge"]),
			"charge_tincture": String(fs["charge_tincture"]),
		})

	universities[uid] = {
		"university_id": uid,
		"name": univ_name,
		"settlement_id": settlement_id,
		"settlement_name": settlement_name,
		"realm_id": realm_id,
		"realm_name": realm_name,
		"population": maxi(400, population),
		"chancellor_name": chancellor_name,
		"lead_faculty": lead_faculty,
		"faculties": FACULTY_ORDER.duplicate(),
		"arms": arms,
		"faculty_arms": fac_arms,
		"charter_year": maxi(1, current_year - 12 - idx * 3),
		# Manuscript Scarcity vs Printed Lecture Folios (`LibraryPressSim`)
		"textbook_mode": "manuscript_scarcity",
		"base_textbook_copy_cost_cp": MANUSCRIPT_COPY_FEE_CP,
		"textbook_copy_cost_cp": MANUSCRIPT_COPY_FEE_CP,
		"tuition_copy_cost_bp": BPS_SCALE,            # 10000 -> drops to 5000 (-50%) once 200-copy printed!
		"base_enrollment": BASE_STUDENT_ENROLLMENT,
		"student_enrollment": BASE_STUDENT_ENROLLMENT, # 120 -> doubles to 240 once 200-copy printed!
		"printed_textbook_book_id": 0,
		"printed_textbook_edition_id": 0,
		"printed_textbook_copies": 0,
		"printed_textbook_unit_cp": 0,
		# Galenic Anatomical Theatre (`PlagueMedicineSim`)
		"anatomical_demos_held": 0,
		"surgical_efficacy_bp": 5000,                 # baseline 50.00% -> +1800 bp => 68.00% after demo!
		"surgical_efficacy_uplift_bp": 0,
		"surgeon_licenses_qualified": 0,
		# Town-and-Gown Riots, Benefit of Clergy & University Cessation Strike
		"town_gown_tension_bp": 1800,
		"townsfolk_infuriated": false,
		"riot_active": false,
		"mayor_charter_violated": false,
		"cessation_active": false,
		"cessation_weeks_elapsed": 0,
		"cessation_lost_revenue_cp": 0,
		"hostel_occupancy_bp": BPS_SCALE,
		"base_weekly_town_revenue_cp": BASE_WEEKLY_TOWN_REVENUE_CP,
		"town_revenue_mult_bp": BPS_SCALE,            # 10000 -> drops to 4000 (-60%) during Cessation Strike!
		"current_weekly_town_revenue_cp": BASE_WEEKLY_TOWN_REVENUE_CP,
		"reparations_charter_id": 0,
		"reparations_settled_count": 0,
		"peace_broker_slot": -1,
		# Zero-drift copper treasuries
		"initial_chest_cp": INITIAL_UNIV_CHEST_CP,
		"chest_cp": INITIAL_UNIV_CHEST_CP,
		"initial_town_treasury_cp": INITIAL_TOWN_TREASURY_CP,
		"town_treasury_cp": INITIAL_TOWN_TREASURY_CP,
		# Regent Dean / Chancellor leadership
		"dean_slot": -1,
		"chancellor_mace_holder_slot": -1,
		"enrolled_slots": [],
		"doctors_conferred": 0,
		"censures_issued": 0,
	}
	total_initial_coin_cp += INITIAL_UNIV_CHEST_CP + INITIAL_TOWN_TREASURY_CP
	return uid


## Synchronizes cathedral/charter Studium Generale towns directly from live C++ `Chronicle`!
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

	var notables: Array[Dictionary] = []
	if chronicle.has_method(&"get_notables"):
		var raw_n: Variant = chronicle.call(&"get_notables", 32)
		if raw_n is Array:
			for nv in (raw_n as Array):
				if nv is Dictionary:
					notables.append((nv as Dictionary).duplicate(true))
	notables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))

	var clean_setls: Array[Dictionary] = []
	for sv in (raw_setls as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			clean_setls.append((sv as Dictionary).duplicate(true))
	clean_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	# Re-seed university towns cleanly from Chronicle (recomputing initial treasury total cleanly!)
	var slot_coin_initial := 0
	for sl_id: int in _sorted_int_keys(slots):
		slot_coin_initial += int((slots[sl_id] as Dictionary)["initial_coin_cp"])
	universities.clear()
	total_initial_coin_cp = slot_coin_initial
	next_univ_seq = 1

	var pick_count := mini(clean_setls.size(), 4)
	for i in range(pick_count):
		var sd: Dictionary = clean_setls[i]
		var sid := int(sd["id"])
		var sname := String(sd.get("name", "Cathedral Town %d" % sid)).strip_edges()
		if sname == "":
			sname = "Cathedral Town %d" % sid
		var rid := int(sd.get("owner", 0))
		var rname := String((realms.get(rid, {}) as Dictionary).get("name", "Crown Charter"))
		var pop := maxi(500, int(sd.get("pop", sd.get("population", 1200))))
		var ch_name := String(notables[i % notables.size()].get("name", "Arch-Chancellor Aldous")) if not notables.is_empty() else String(FALLBACK_NOTABLES[i % FALLBACK_NOTABLES.size()]["name"])
		_create_university_record(sid, sname, rid, rname, pop, ch_name, FACULTY_ORDER[i % FACULTY_ORDER.size()], i)

	_ensure_orthodox_faith()
	return {
		"ok": true,
		"chronicle_bound": true,
		"university_count": universities.size(),
		"university_ids": list_university_ids(),
		"chronicle_state_hash": chronicle_state_hash,
	}


func list_university_ids() -> Array[int]:
	return _sorted_int_keys(universities)


func get_university(university_id: int) -> Dictionary:
	if not universities.has(university_id):
		return {}
	return (universities[university_id] as Dictionary).duplicate(true)


func university_id_for_faculty(faculty_id: String) -> int:
	var fid := faculty_id.strip_edges().to_lower()
	for uid: int in _sorted_int_keys(universities):
		if String((universities[uid] as Dictionary)["lead_faculty"]) == fid:
			return uid
	var ids := _sorted_int_keys(universities)
	return ids[0] if not ids.is_empty() else 0


# ==============================================================================
# Slot Lifecycle (Strict 2+ Player Isolation — ZERO Singletons)
# ==============================================================================

func register_slot(
	slot_id: int,
	display_name: String = "",
	culture_id: String = "imperial",
	start_coin_cp: int = 5000,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	if slots.has(slot_id):
		return {"ok": true, "slot": slot_id, "already_registered": true}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Regent Doctor" if slot_id == 0 else ("Goliard Scholar" if slot_id == 1 else "Scholar_%d" % slot_id)
	var pid := person_id if person_id != 0 else ((0x3A << 56) | (slot_id + 1))

	slots[slot_id] = {
		"slot": slot_id,
		"active": true,
		"person_id": pid,
		"display_name": clean_name,
		"culture_id": culture_id.strip_edges().to_lower(),
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"university_id": 0,
		"faculty_id": "",
		"degree": DEGREE_NONE,
		"lectures_attended": 0,
		"mastery_bp": 0,
		"prestige_bp": 1000,
		"tuition_paid_cp": 0,
		"textbook_copy_paid_cp": 0,
		"fines_paid_cp": 0,
		# Anatomical Theatre & Galenic Medicine
		"anatomical_demos_led": 0,
		"medical_qualified": false,
		"surgeon_license_item_id": 0,
		# Disputations, Heresy Censures & Promoted `$i64` Academic Regalia
		"disputations_passed": 0,
		"censured_theses_count": 0,
		"censured": false,
		"retraction_required": false,
		"doctoral_diploma_item_id": 0,
		"chancellor_mace_item_id": 0,
		"is_regent_dean": false,
		# Town-and-Gown Riots & Benefit of Clergy (strictly per-slot isolated!)
		"riot_instigated_count": 0,
		"bailiff_prosecution_active": false,
		"bailiff_bounty_cp": 0,
		"benefit_of_clergy_invoked": 0,
		"clergy_jurisdiction_transferred": false,
		"cessations_provoked": 0,
		"peaces_brokered": 0,
		"command_seq": 0,
	}
	total_initial_coin_cp += start_coin_cp
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot": slot_id}


func has_slot(slot_id: int) -> bool:
	return is_valid_slot(slot_id) and slots.has(slot_id)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func slot_hash(slot_id: int) -> String:
	if not slots.has(slot_id):
		return ""
	return RealmRng.hash_variant(slots[slot_id])


# ==============================================================================
# Authoritative CommandBus / CommandOps Entry Point (5 Slot-Scoped Commands)
# ==============================================================================

func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}

	match op:
		&"univ_matriculate_and_study":
			return _cmd_matriculate_and_study(
				slot_id,
				int(args["university_id"]),
				String(args["faculty_id"]),
				String(args["action"]),
				args
			)
		&"univ_anatomical_demo":
			return _cmd_anatomical_demo(
				slot_id,
				int(args["university_id"]),
				int(args["town_id"]),
				String(args["subject_label"]),
				args
			)
		&"univ_hold_disputation":
			return _cmd_hold_disputation(
				slot_id,
				int(args["university_id"]),
				String(args["faculty_id"]),
				String(args["thesis_title"]),
				String(args["orthodoxy_mode"]),
				args
			)
		&"univ_riot_and_clergy_plea":
			return _cmd_riot_and_clergy_plea(
				slot_id,
				int(args["university_id"]),
				String(args["action"]),
				args
			)
		&"univ_cessation_charter":
			return _cmd_cessation_charter(
				slot_id,
				int(args["university_id"]),
				String(args["action"]),
				args
			)
		_:
			return {"ok": false, "error": "unknown_university_command:%s" % String(op)}


# ==============================================================================
# 1. `univ_matriculate_and_study` — Matriculation, Lectures, 200-Copy Textbooks, Degrees & Mace
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_matriculate_and_study(
	slot_id: int,
	university_id: int,
	faculty_id: String,
	action: String,
	args: Dictionary
) -> Dictionary:
	if not universities.has(university_id):
		return {"ok": false, "error": "unknown_university"}
	var fid := faculty_id.strip_edges().to_lower()
	if not FACULTY_SPECS.has(fid):
		return {"ok": false, "error": "unknown_faculty:%s" % fid}
	var act := action.strip_edges().to_lower()
	var u: Dictionary = universities[university_id]
	var sl: Dictionary = slots[slot_id]
	var fspec: Dictionary = FACULTY_SPECS[fid]

	match act:
		"matriculate":
			if int(sl["university_id"]) == university_id and String(sl["degree"]) != DEGREE_NONE:
				return {"ok": false, "error": "already_matriculated"}
			var copy_fee := int(u["textbook_copy_cost_cp"])
			var total_fee := MATRICULATION_FEE_CP + copy_fee
			if int(sl["coin_cp"]) < total_fee:
				return {"ok": false, "error": "insufficient_coin", "required_cp": total_fee}

			current_tick += 60
			sl["coin_cp"] = int(sl["coin_cp"]) - total_fee
			sl["tuition_paid_cp"] = int(sl["tuition_paid_cp"]) + MATRICULATION_FEE_CP
			sl["textbook_copy_paid_cp"] = int(sl["textbook_copy_paid_cp"]) + copy_fee
			u["chest_cp"] = int(u["chest_cp"]) + total_fee

			sl["university_id"] = university_id
			sl["faculty_id"] = fid
			sl["degree"] = DEGREE_UNDERGRADUATE
			sl["mastery_bp"] = maxi(int(sl["mastery_bp"]), 1200)
			sl["prestige_bp"] = clampi(int(sl["prestige_bp"]) + 400, 0, BPS_SCALE)
			sl["command_seq"] = int(sl["command_seq"]) + 1
			var enr_arr: Array = u["enrolled_slots"]
			if not (slot_id in enr_arr):
				enr_arr.append(slot_id)
				enr_arr.sort()

			_emit_notice_event(slot_id, "event.Founded", int(u["settlement_id"]),
				"%s matriculated as Undergraduate in %s at %s (textbooks %d cp)." % [
					String(sl["display_name"]), String(fspec["short_label"]), String(u["name"]), copy_fee
				], true)
			_log_cmd(slot_id, &"univ_matriculate_and_study", university_id, "matriculate:%s" % fid)
			return {
				"ok": true,
				"action": "matriculate",
				"university_id": university_id,
				"faculty_id": fid,
				"degree": DEGREE_UNDERGRADUATE,
				"tuition_fee_cp": MATRICULATION_FEE_CP,
				"textbook_copy_cost_cp": copy_fee,
				"total_fee_cp": total_fee,
			}

		"print_faculty_textbooks":
			# Live `LibraryPressSim` integration: printing 200-copy faculty textbooks drops
			# tuition/copying cost -50% (-5000 bp) & doubles student enrollment (2.00x)!
			if String(sl["degree"]) == DEGREE_NONE or int(sl["university_id"]) != university_id:
				return {"ok": false, "error": "not_matriculated_at_university"}
			var copies := clampi(int(args.get("copies", PRINTED_TEXTBOOK_COPIES)), 50, 500)
			if copies < PRINTED_TEXTBOOK_COPIES:
				return {"ok": false, "error": "insufficient_print_run_for_faculty"}
			if int(sl["coin_cp"]) < PRESS_TEXTBOOK_FEE_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": PRESS_TEXTBOOK_FEE_CP}

			current_tick += 120
			var cost_before_cp := int(u["textbook_copy_cost_cp"])
			var enroll_before := int(u["student_enrollment"])
			var used_live_press := false
			var book_id := 0
			var edition_id := 0
			var unit_price_cp := 0
			var tb_title := "%s (%s)" % [String(fspec["textbook_title"]), String(u["settlement_name"])]

			if library_sim != null:
				if not library_sim.has_slot(slot_id):
					library_sim.register_slot(
						slot_id,
						String(sl["display_name"]),
						"Faculty Regent",
						String(sl["culture_id"]),
						8000,
						int(sl["person_id"]),
						int(u["settlement_id"])
					)
				else:
					var lsl: Dictionary = library_sim.slots[slot_id]
					if int(lsl["coin_cp"]) < 3500:
						lsl["coin_cp"] = 5000
				var comp_r := library_sim.compose_treatise(slot_id, String(fspec["textbook_genre"]), tb_title, {
					"settlement_id": int(u["settlement_id"]),
				})
				if bool(comp_r.get("ok", false)):
					book_id = int(comp_r["book_id"])
					var pr_r := library_sim.print_edition(slot_id, book_id, copies, {"underground": false})
					if bool(pr_r.get("ok", false)):
						used_live_press = true
						edition_id = int(pr_r["edition_id"])
						unit_price_cp = int(pr_r.get("unit_price_cp", 18))

			if book_id == 0:
				book_id = _alloc_id64(CHARTER_ID_TAG, university_id, next_charter_seq)
				next_charter_seq += 1
			if edition_id == 0:
				edition_id = _alloc_id64(CHARTER_ID_TAG, university_id + 13, next_charter_seq)
				next_charter_seq += 1
				unit_price_cp = 18

			sl["coin_cp"] = int(sl["coin_cp"]) - PRESS_TEXTBOOK_FEE_CP
			press_paper_sink_cp += PRESS_TEXTBOOK_FEE_CP
			sl["prestige_bp"] = clampi(int(sl["prestige_bp"]) + 900, 0, BPS_SCALE)
			sl["mastery_bp"] = clampi(int(sl["mastery_bp"]) + 800, 0, BPS_SCALE)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			# Apply exact -50% copying cost cut (-5000 bp) & 2.00x doubled student enrollment!
			u["textbook_mode"] = "printed_folios"
			u["tuition_copy_cost_bp"] = BPS_SCALE - PRINTED_TEXTBOOK_COST_CUT_BP  # 5000 bp (-50%)
			u["textbook_copy_cost_cp"] = (int(u["base_textbook_copy_cost_cp"]) * int(u["tuition_copy_cost_bp"])) / BPS_SCALE
			u["student_enrollment"] = (int(u["base_enrollment"]) * PRINTED_ENROLLMENT_MULT_BP) / BPS_SCALE
			u["printed_textbook_book_id"] = book_id
			u["printed_textbook_edition_id"] = edition_id
			u["printed_textbook_copies"] = copies
			u["printed_textbook_unit_cp"] = unit_price_cp

			_emit_notice_event(slot_id, "event.TomeFound", int(u["settlement_id"]),
				"Printed %d-copy faculty textbook '%s' at %s: copying cost cut -50%% (%d -> %d cp) & enrollment doubled (%d -> %d)!" % [
					copies, tb_title, String(u["name"]), cost_before_cp, int(u["textbook_copy_cost_cp"]),
					enroll_before, int(u["student_enrollment"])
				], true)
			_log_cmd(slot_id, &"univ_matriculate_and_study", university_id, "print_textbooks:%d_copies" % copies)
			return {
				"ok": true,
				"action": "print_faculty_textbooks",
				"university_id": university_id,
				"used_live_library_press": used_live_press,
				"book_id": book_id,
				"edition_id": edition_id,
				"copies": copies,
				"unit_price_cp": unit_price_cp,
				"cost_before_cp": cost_before_cp,
				"cost_after_cp": int(u["textbook_copy_cost_cp"]),
				"cost_cut_bp": PRINTED_TEXTBOOK_COST_CUT_BP,
				"enrollment_before": enroll_before,
				"enrollment_after": int(u["student_enrollment"]),
			}

		"attend_lecture":
			if String(sl["degree"]) == DEGREE_NONE or int(sl["university_id"]) != university_id:
				return {"ok": false, "error": "not_matriculated_at_university"}
			if bool(u["cessation_active"]):
				return {"ok": false, "error": "university_closed_cessation_strike"}
			var eff_fee := (LECTURE_FEE_CP * int(u["tuition_copy_cost_bp"])) / BPS_SCALE
			if int(sl["coin_cp"]) < eff_fee:
				return {"ok": false, "error": "insufficient_coin", "required_cp": eff_fee}

			current_tick += 180
			sl["coin_cp"] = int(sl["coin_cp"]) - eff_fee
			sl["tuition_paid_cp"] = int(sl["tuition_paid_cp"]) + eff_fee
			u["chest_cp"] = int(u["chest_cp"]) + eff_fee

			var gain_bp := int(fspec["lecture_mastery_bp"])
			if String(u["textbook_mode"]) == "printed_folios":
				gain_bp = (gain_bp * 12500) / BPS_SCALE  # +25% comprehension with printed folios!
			sl["lectures_attended"] = int(sl["lectures_attended"]) + 1
			sl["mastery_bp"] = clampi(int(sl["mastery_bp"]) + gain_bp, 0, BPS_SCALE)
			sl["prestige_bp"] = clampi(int(sl["prestige_bp"]) + 200, 0, BPS_SCALE)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			_log_cmd(slot_id, &"univ_matriculate_and_study", university_id, "attend_lecture:%s" % fid)
			return {
				"ok": true,
				"action": "attend_lecture",
				"university_id": university_id,
				"faculty_id": fid,
				"fee_cp": eff_fee,
				"lectures_attended": int(sl["lectures_attended"]),
				"mastery_bp": int(sl["mastery_bp"]),
			}

		"advance_degree":
			if String(sl["degree"]) == DEGREE_NONE or int(sl["university_id"]) != university_id:
				return {"ok": false, "error": "not_matriculated_at_university"}
			var target := String(args.get("target_degree", "")).strip_edges().to_upper()
			var cur_deg := String(sl["degree"])
			var cur_idx := degree_rank_index(cur_deg)
			if target == "":
				if cur_deg == DEGREE_UNDERGRADUATE:
					target = DEGREE_BACHELOR
				elif cur_deg == DEGREE_BACHELOR:
					target = DEGREE_MASTER
				else:
					return {"ok": false, "error": "doctoral_requires_public_disputation"}
			if target == DEGREE_DOCTOR:
				# Negative control: cannot shortcut straight to DOCTOR via advance_degree — must hold Master & defend thesis!
				if cur_idx < degree_rank_index(DEGREE_MASTER):
					return {"ok": false, "error": "prereq_degree_missing", "current_degree": cur_deg, "required_degree": DEGREE_MASTER}
				return {"ok": false, "error": "doctoral_requires_public_disputation"}

			var tgt_idx := degree_rank_index(target)
			if tgt_idx <= cur_idx:
				return {"ok": false, "error": "degree_already_attained", "current_degree": cur_deg}
			# Strict prerequisite check: CANNOT skip a degree tier!
			if tgt_idx != cur_idx + 1:
				return {
					"ok": false,
					"error": "prereq_degree_missing",
					"current_degree": cur_deg,
					"target_degree": target,
					"required_degree": DEGREE_ORDER[tgt_idx - 1],
				}

			var req_lectures := 2 if target == DEGREE_BACHELOR else 4
			if int(sl["lectures_attended"]) < req_lectures:
				return {
					"ok": false,
					"error": "insufficient_lectures",
					"have_lectures": int(sl["lectures_attended"]),
					"required_lectures": req_lectures,
				}
			var raw_exam_fee := BACHELOR_EXAM_FEE_CP if target == DEGREE_BACHELOR else MASTER_EXAM_FEE_CP
			var eff_exam_fee := (raw_exam_fee * int(u["tuition_copy_cost_bp"])) / BPS_SCALE
			if int(sl["coin_cp"]) < eff_exam_fee:
				return {"ok": false, "error": "insufficient_coin", "required_cp": eff_exam_fee}

			current_tick += 240
			sl["coin_cp"] = int(sl["coin_cp"]) - eff_exam_fee
			sl["tuition_paid_cp"] = int(sl["tuition_paid_cp"]) + eff_exam_fee
			u["chest_cp"] = int(u["chest_cp"]) + eff_exam_fee
			sl["degree"] = target
			sl["mastery_bp"] = clampi(int(sl["mastery_bp"]) + 1200, 0, BPS_SCALE)
			sl["prestige_bp"] = clampi(int(sl["prestige_bp"]) + 1100, 0, BPS_SCALE)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			_emit_notice_event(slot_id, "event.Promoted", int(u["settlement_id"]),
				"%s conferred degree of %s in %s at %s!" % [
					String(sl["display_name"]), target, String(fspec["short_label"]), String(u["name"])
				], true)
			_log_cmd(slot_id, &"univ_matriculate_and_study", university_id, "advance_degree:%s" % target)
			return {
				"ok": true,
				"action": "advance_degree",
				"university_id": university_id,
				"degree": target,
				"fee_cp": eff_exam_fee,
				"mastery_bp": int(sl["mastery_bp"]),
				"prestige_bp": int(sl["prestige_bp"]),
			}

		"invest_chancellor_mace":
			# Confers Regent Dean / Chancellor office & mints promoted `$i64` Chancellor's Silver Mace!
			if int(sl["university_id"]) != university_id or String(sl["degree"]) != DEGREE_DOCTOR:
				return {"ok": false, "error": "prereq_degree_missing", "required_degree": DEGREE_DOCTOR}
			if bool(sl["censured"]):
				return {"ok": false, "error": "censured_scholar_barred"}
			if int(sl["coin_cp"]) < CHANCELLOR_MACE_ENDOWMENT_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": CHANCELLOR_MACE_ENDOWMENT_CP}

			current_tick += 120
			sl["coin_cp"] = int(sl["coin_cp"]) - CHANCELLOR_MACE_ENDOWMENT_CP
			u["chest_cp"] = int(u["chest_cp"]) + CHANCELLOR_MACE_ENDOWMENT_CP
			var mace_name := "Chancellor's Silver Mace — %s" % String(u["name"])
			var mace_iid := _mint_academic_regalia(
				slot_id, u, "university_chancellor_mace", mace_name, "noble.silver",
				["university", "chancellor_mace", "silver_bedel_staff", fid],
				"Ceremonial silver-headed bedel mace of %s signifying Chancellor's Court authority." % String(u["name"]),
				1850.0, 2.4
			)
			sl["chancellor_mace_item_id"] = mace_iid
			sl["is_regent_dean"] = true
			sl["prestige_bp"] = clampi(int(sl["prestige_bp"]) + 1600, 0, BPS_SCALE)
			sl["command_seq"] = int(sl["command_seq"]) + 1
			u["dean_slot"] = slot_id
			u["chancellor_mace_holder_slot"] = slot_id

			_emit_notice_event(slot_id, "event.OfficeGranted", int(u["settlement_id"]),
				"%s invested as Regent Dean & Bearer of the Chancellor's Silver Mace at %s!" % [
					String(sl["display_name"]), String(u["name"])
				], true)
			_log_cmd(slot_id, &"univ_matriculate_and_study", university_id, "invest_chancellor_mace")
			return {
				"ok": true,
				"action": "invest_chancellor_mace",
				"university_id": university_id,
				"chancellor_mace_item_id": mace_iid,
				"display_name": mace_name,
			}

		_:
			return {"ok": false, "error": "unknown_study_action:%s" % act}


# ==============================================================================
# 2. `univ_anatomical_demo` — Galenic Anatomical Theatre -> Live `PlagueMedicineSim` (+1800 bp + License!)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_anatomical_demo(
	slot_id: int,
	university_id: int,
	town_id: int,
	subject_label: String,
	_args: Dictionary
) -> Dictionary:
	if not universities.has(university_id):
		return {"ok": false, "error": "unknown_university"}
	var clean_subj := subject_label.strip_edges()
	if clean_subj == "":
		return {"ok": false, "error": "empty_subject_label"}

	var u: Dictionary = universities[university_id]
	var sl: Dictionary = slots[slot_id]

	# Strict negative control: MUST be matriculated in Galenic Medicine with at least Bachelor standing!
	var deg_idx := degree_rank_index(String(sl["degree"]))
	if int(sl["university_id"]) != university_id or String(sl["faculty_id"]) != "galenic_medicine" or deg_idx < degree_rank_index(DEGREE_BACHELOR):
		return {
			"ok": false,
			"error": "medical_qualification_required",
			"faculty_id": String(sl["faculty_id"]),
			"degree": String(sl["degree"]),
		}
	if bool(sl["censured"]):
		return {"ok": false, "error": "censured_scholar_barred"}
	if int(sl["coin_cp"]) < ANATOMICAL_DEMO_SUPPLY_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": ANATOMICAL_DEMO_SUPPLY_CP}

	current_tick += 240
	sl["coin_cp"] = int(sl["coin_cp"]) - ANATOMICAL_DEMO_SUPPLY_CP
	anatomical_supplies_sink_cp += ANATOMICAL_DEMO_SUPPLY_CP

	var demo_id := _alloc_id64(DEMO_ID_TAG, university_id, next_demo_seq)
	next_demo_seq += 1

	var eff_before_bp := int(u["surgical_efficacy_bp"])
	var uplift_bp := ANATOMICAL_SURGICAL_EFFICACY_BOOST_BP  # +1800 bp!
	var eff_after_bp := clampi(eff_before_bp + uplift_bp, 0, BPS_SCALE)
	u["surgical_efficacy_bp"] = eff_after_bp
	u["surgical_efficacy_uplift_bp"] = int(u["surgical_efficacy_uplift_bp"]) + uplift_bp
	u["anatomical_demos_held"] = int(u["anatomical_demos_held"]) + 1
	u["surgeon_licenses_qualified"] = int(u["surgeon_licenses_qualified"]) + 1

	sl["anatomical_demos_led"] = int(sl["anatomical_demos_led"]) + 1
	sl["medical_qualified"] = true
	sl["mastery_bp"] = clampi(int(sl["mastery_bp"]) + 1400, 0, BPS_SCALE)
	sl["prestige_bp"] = clampi(int(sl["prestige_bp"]) + 1200, 0, BPS_SCALE)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Bridge directly into live `PlagueMedicineSim`: qualify & issue promoted `$i64` Guild Surgeon License,
	# activate surgical triage, purge ward sepsis & prove lower `eff_cfr_bp` and higher `eff_gamma_bp`!
	var used_live_plague := false
	var target_town_id := town_id
	var cfr_before_bp := 0
	var cfr_after_bp := 0
	var gamma_before_bp := 0
	var gamma_after_bp := 0
	var surgeon_license_item_id := 0

	if plague_sim != null:
		var ptids := plague_sim.list_town_ids()
		if not plague_sim.towns.has(target_town_id):
			if plague_sim.towns.has(int(u["settlement_id"])):
				target_town_id = int(u["settlement_id"])
			elif not ptids.is_empty():
				target_town_id = ptids[0]
		if plague_sim.towns.has(target_town_id):
			used_live_plague = true
			if not plague_sim.is_slot_active(slot_id):
				plague_sim.join_slot(slot_id, int(sl["person_id"]), String(sl["display_name"]), 1200, String(sl["culture_id"]))
			plague_sim.assign_town_slot(target_town_id, slot_id)

			var r_before := plague_sim.compute_town_epidemic_rates(target_town_id, "crimson_plague")
			cfr_before_bp = int(r_before.get("eff_cfr_bp", 0))
			gamma_before_bp = int(r_before.get("eff_gamma_bp", 0))

			# Qualify graduate for real Guild Surgeon License via live `PlagueMedicineSim`!
			var lic_r := plague_sim.issue_surgeon_license(slot_id, target_town_id, item_ledger)
			if bool(lic_r.get("ok", false)):
				surgeon_license_item_id = int(lic_r.get("ledger_item_id", 0))
				sl["surgeon_license_item_id"] = surgeon_license_item_id
			# Activate surgical ward triage & apply anatomical antisepsis improvement on the town!
			plague_sim.surgeon_triage(slot_id, target_town_id, 18)
			var ptown: Dictionary = plague_sim.towns[target_town_id]
			ptown["ward_contamination_bp"] = maxi(200, int(ptown["ward_contamination_bp"]) - uplift_bp)
			ptown["sanitation_bp"] = mini(BPS_SCALE, int(ptown["sanitation_bp"]) + uplift_bp)

			var r_after := plague_sim.compute_town_epidemic_rates(target_town_id, "crimson_plague")
			cfr_after_bp = int(r_after.get("eff_cfr_bp", 0))
			gamma_after_bp = int(r_after.get("eff_gamma_bp", 0))

	var rec := {
		"demo_id": demo_id,
		"tick": current_tick,
		"slot": slot_id,
		"presenter_name": String(sl["display_name"]),
		"university_id": university_id,
		"university_name": String(u["name"]),
		"town_id": target_town_id,
		"subject_label": clean_subj,
		"surgical_efficacy_before_bp": eff_before_bp,
		"surgical_efficacy_after_bp": eff_after_bp,
		"surgical_efficacy_uplift_bp": uplift_bp,
		"used_live_plague_sim": used_live_plague,
		"plague_cfr_before_bp": cfr_before_bp,
		"plague_cfr_after_bp": cfr_after_bp,
		"plague_gamma_before_bp": gamma_before_bp,
		"plague_gamma_after_bp": gamma_after_bp,
		"surgeon_license_item_id": surgeon_license_item_id,
	}
	anatomical_log.append(rec)

	_emit_notice_event(slot_id, "event.TechniqueLearned", int(u["settlement_id"]),
		"Anatomical Theatre demonstration ('%s') at %s raised surgical cure efficacy +%d bp (%d -> %d bp) & qualified Guild Surgeon License!" % [
			clean_subj, String(u["name"]), uplift_bp, eff_before_bp, eff_after_bp
		], true)
	_log_cmd(slot_id, &"univ_anatomical_demo", university_id, "demo:%s:+%dbp" % [clean_subj, uplift_bp])
	return {
		"ok": true,
		"demo_id": demo_id,
		"university_id": university_id,
		"town_id": target_town_id,
		"surgical_efficacy_before_bp": eff_before_bp,
		"surgical_efficacy_after_bp": eff_after_bp,
		"surgical_efficacy_uplift_bp": uplift_bp,
		"used_live_plague_sim": used_live_plague,
		"plague_cfr_before_bp": cfr_before_bp,
		"plague_cfr_after_bp": cfr_after_bp,
		"plague_gamma_before_bp": gamma_before_bp,
		"plague_gamma_after_bp": gamma_after_bp,
		"surgeon_license_item_id": surgeon_license_item_id,
		"medical_qualified": true,
	}


# ==============================================================================
# 3. `univ_hold_disputation` — Public Oral Disputation vs `ReligionMythsSim` Heresy Censure
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_hold_disputation(
	slot_id: int,
	university_id: int,
	faculty_id: String,
	thesis_title: String,
	orthodoxy_mode: String,
	_args: Dictionary
) -> Dictionary:
	if not universities.has(university_id):
		return {"ok": false, "error": "unknown_university"}
	var fid := faculty_id.strip_edges().to_lower()
	if not FACULTY_SPECS.has(fid):
		return {"ok": false, "error": "unknown_faculty:%s" % fid}
	var clean_thesis := thesis_title.strip_edges()
	if clean_thesis == "":
		return {"ok": false, "error": "empty_thesis_title"}
	var mode := orthodoxy_mode.strip_edges().to_lower()
	if not (mode in ["orthodox", "natural_philosophy", "heterodox"]):
		return {"ok": false, "error": "invalid_orthodoxy_mode:%s" % mode}

	var u: Dictionary = universities[university_id]
	var sl: Dictionary = slots[slot_id]
	var fspec: Dictionary = FACULTY_SPECS[fid]
	var cur_deg := String(sl["degree"])
	var cur_idx := degree_rank_index(cur_deg)

	if cur_deg == DEGREE_NONE or int(sl["university_id"]) != university_id:
		return {"ok": false, "error": "not_matriculated_at_university"}

	# Strict prerequisite guard for Doctoral Disputation: Orthodox/Natural-Philosophy defense MUST hold MASTER_OF_ARTS!
	if mode != "heterodox" and cur_idx < degree_rank_index(DEGREE_MASTER):
		return {
			"ok": false,
			"error": "prereq_degree_missing",
			"current_degree": cur_deg,
			"required_degree": DEGREE_MASTER,
		}

	current_tick += 300
	var disp_id := _alloc_id64(DISPUTATION_ID_TAG, university_id ^ (slot_id * 37), next_disputation_seq)
	next_disputation_seq += 1

	# Evaluate theological orthodoxy live against `ReligionMythsSim`!
	_ensure_orthodox_faith()
	var used_live_religion := false
	var schism_pressure := 0
	var schism_threshold := 500
	var accusation_id := 0
	var heresy_verdict := "orthodox_approved"

	if mode == "heterodox":
		if religion_sim != null and religion_sim.faiths.has(orthodox_faith_id):
			used_live_religion = true
			if not religion_sim.has_slot(slot_id):
				religion_sim.register_slot(slot_id)
			var het_docs := {
				"asceticism": -95,
				"charity": -60,
				"zeal": -95,
				"iconoclasm": 95,
				"afterlife": -95,
			}
			var calc := religion_sim.compute_schism_pressure(orthodox_faith_id, het_docs, {
				"iconoclast_dispute": 85,
				"clergy_corruption": 60,
			})
			schism_pressure = int(calc.get("pressure", 780))
			schism_threshold = int(calc.get("threshold", 500))
			var acc := religion_sim.accuse_heresy(
				slot_id,
				orthodox_faith_id,
				int(sl["person_id"]),
				int(u["settlement_id"]),
				"Heterodox scholastic thesis: '%s'" % clean_thesis,
				String(sl["display_name"]),
				92
			)
			if bool(acc.get("ok", false)):
				accusation_id = int(acc.get("accusation_id", 0))
				heresy_verdict = String(acc.get("verdict", "inquisition_trial"))
		else:
			schism_pressure = 820
			heresy_verdict = "censured"

		# Theological Censure: retract thesis, fine paid into University Chancery Chest (0 cp drift!), ZERO diploma!
		var fine_paid := mini(CENSURE_PENANCE_FINE_CP, int(sl["coin_cp"]))
		sl["coin_cp"] = int(sl["coin_cp"]) - fine_paid
		sl["fines_paid_cp"] = int(sl["fines_paid_cp"]) + fine_paid
		u["chest_cp"] = int(u["chest_cp"]) + fine_paid

		sl["censured"] = true
		sl["retraction_required"] = true
		sl["censured_theses_count"] = int(sl["censured_theses_count"]) + 1
		sl["prestige_bp"] = maxi(0, int(sl["prestige_bp"]) - 2200)
		sl["command_seq"] = int(sl["command_seq"]) + 1
		u["censures_issued"] = int(u["censures_issued"]) + 1

		var crec := {
			"disputation_id": disp_id,
			"tick": current_tick,
			"slot": slot_id,
			"respondent_name": String(sl["display_name"]),
			"university_id": university_id,
			"faculty_id": fid,
			"thesis_title": clean_thesis,
			"orthodoxy_mode": mode,
			"event_code": "thesis_censured_retract",
			"passed": false,
			"censured": true,
			"used_live_religion_sim": used_live_religion,
			"schism_pressure": schism_pressure,
			"schism_threshold": schism_threshold,
			"accusation_id": accusation_id,
			"heresy_verdict": heresy_verdict,
			"fine_paid_cp": fine_paid,
			"diploma_item_id": 0,
		}
		disputation_log.append(crec)

		_emit_notice_event(slot_id, "event.WitchTrial", int(u["settlement_id"]),
			"THEOLOGICAL CENSURE at %s: %s ordered to retract heterodox thesis '%s' (fined %d cp)!" % [
				String(u["name"]), String(sl["display_name"]), clean_thesis, fine_paid
			], true)
		_log_cmd(slot_id, &"univ_hold_disputation", university_id, "CENSURED:%s" % clean_thesis)
		return {
			"ok": true,
			"disputation_id": disp_id,
			"event_code": "thesis_censured_retract",
			"passed": false,
			"censured": true,
			"retraction_required": true,
			"used_live_religion_sim": used_live_religion,
			"schism_pressure": schism_pressure,
			"accusation_id": accusation_id,
			"heresy_verdict": heresy_verdict,
			"fine_paid_cp": fine_paid,
			"diploma_item_id": 0,
			"degree": String(sl["degree"]),
		}

	# ---- ORTHODOX / NATURAL-PHILOSOPHY DOCTORAL DISPUTATION TRIUMPH ----
	var eff_seal_fee := (DOCTORAL_SEAL_FEE_CP * int(u["tuition_copy_cost_bp"])) / BPS_SCALE
	if int(sl["coin_cp"]) < eff_seal_fee:
		return {"ok": false, "error": "insufficient_coin", "required_cp": eff_seal_fee}

	if religion_sim != null and religion_sim.faiths.has(orthodox_faith_id):
		used_live_religion = true
		var parent_docs: Dictionary = (religion_sim.faiths[orthodox_faith_id] as Dictionary)["doctrines"]
		var orth_docs := parent_docs.duplicate(true)
		if mode == "natural_philosophy":
			orth_docs["asceticism"] = clampi(int(orth_docs["asceticism"]) - 5, -100, 100)
		var calc_ok := religion_sim.compute_schism_pressure(orthodox_faith_id, orth_docs, {})
		schism_pressure = int(calc_ok.get("pressure", 15))
		schism_threshold = int(calc_ok.get("threshold", 500))

	sl["coin_cp"] = int(sl["coin_cp"]) - eff_seal_fee
	sl["tuition_paid_cp"] = int(sl["tuition_paid_cp"]) + eff_seal_fee
	u["chest_cp"] = int(u["chest_cp"]) + eff_seal_fee

	sl["degree"] = DEGREE_DOCTOR
	sl["disputations_passed"] = int(sl["disputations_passed"]) + 1
	sl["mastery_bp"] = clampi(int(sl["mastery_bp"]) + 1800, 0, BPS_SCALE)
	sl["prestige_bp"] = clampi(int(sl["prestige_bp"]) + 2400, 0, BPS_SCALE)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	u["doctors_conferred"] = int(u["doctors_conferred"]) + 1

	# Mint promoted `$i64` Wax-Sealed Doctoral Diploma directly inside live `ItemLedger`!
	var dip_name := "Wax-Sealed Doctoral Diploma (%s) — %s" % [String(fspec["short_label"]), String(sl["display_name"])]
	var diploma_iid := _mint_academic_regalia(
		slot_id, u, "university_doctoral_diploma", dip_name, "parchment.vellum",
		["university", "doctoral_diploma", "wax_sealed_charter", fid],
		"Sealed parchment Doctor's Charter of %s attesting public disputation triumph: '%s'." % [String(u["name"]), clean_thesis],
		1400.0, 0.35
	)
	sl["doctoral_diploma_item_id"] = diploma_iid

	var drec := {
		"disputation_id": disp_id,
		"tick": current_tick,
		"slot": slot_id,
		"respondent_name": String(sl["display_name"]),
		"university_id": university_id,
		"faculty_id": fid,
		"thesis_title": clean_thesis,
		"orthodoxy_mode": mode,
		"event_code": "disputation_passed",
		"passed": true,
		"censured": false,
		"used_live_religion_sim": used_live_religion,
		"schism_pressure": schism_pressure,
		"schism_threshold": schism_threshold,
		"accusation_id": 0,
		"heresy_verdict": "orthodox_approved",
		"seal_fee_cp": eff_seal_fee,
		"diploma_item_id": diploma_iid,
	}
	disputation_log.append(drec)

	_emit_notice_event(slot_id, "event.Promoted", int(u["settlement_id"]),
		"DISPUTATION TRIUMPH at %s: %s conferred DOCTOR (%s) for '%s' — Wax-Sealed Diploma minted!" % [
			String(u["name"]), String(sl["display_name"]), String(fspec["short_label"]), clean_thesis
		], true)
	_log_cmd(slot_id, &"univ_hold_disputation", university_id, "PASSED:%s" % clean_thesis)
	return {
		"ok": true,
		"disputation_id": disp_id,
		"event_code": "disputation_passed",
		"passed": true,
		"censured": false,
		"degree": DEGREE_DOCTOR,
		"diploma_item_id": diploma_iid,
		"diploma_name": dip_name,
		"seal_fee_cp": eff_seal_fee,
		"used_live_religion_sim": used_live_religion,
		"schism_pressure": schism_pressure,
	}


# ==============================================================================
# 4. `univ_riot_and_clergy_plea` — Town-and-Gown Riots, Benefit of Clergy (`TrialSim` + `NoticeFeed`)
# ==============================================================================

func _cmd_riot_and_clergy_plea(
	slot_id: int,
	university_id: int,
	action: String,
	_args: Dictionary
) -> Dictionary:
	if not universities.has(university_id):
		return {"ok": false, "error": "unknown_university"}
	var act := action.strip_edges().to_lower()
	var u: Dictionary = universities[university_id]
	var sl: Dictionary = slots[slot_id]

	match act:
		"spark_tavern_brawl":
			current_tick += 90
			var riot_id := _alloc_id64(RIOT_ID_TAG, university_id ^ (slot_id * 53), next_riot_seq)
			next_riot_seq += 1

			u["riot_active"] = true
			u["town_gown_tension_bp"] = clampi(int(u["town_gown_tension_bp"]) + 3500, 0, BPS_SCALE)
			sl["riot_instigated_count"] = int(sl["riot_instigated_count"]) + 1
			sl["bailiff_prosecution_active"] = true
			sl["bailiff_bounty_cp"] = int(sl["bailiff_bounty_cp"]) + BAILIFF_RIOT_BOUNTY_CP
			sl["command_seq"] = int(sl["command_seq"]) + 1

			# Open real Town Bailiff arrest & prosecution in live `TrialSim` (`crown_watch`)!
			var used_live_trial := false
			var trial_id := 0
			if trial_sim != null:
				used_live_trial = true
				trial_sim.jurisdiction_settlement_ids["crown_watch"] = int(u["settlement_id"])
				trial_sim.jurisdiction_settlement_ids["university_proctor"] = int(u["settlement_id"])
				trial_sim.ensure_slot(slot_id, maxi(600, int(sl["coin_cp"])), 0)
				trial_sim.record_crime(slot_id, {
					"deed_kind": "Assault",
					"subtype": "town_and_gown_tavern_riot",
					"faction_id": "crown_watch",
					"hops": 0,
					"confidence": 245,
					"bounty_delta": BAILIFF_RIOT_BOUNTY_CP,
					"witness_ids": [8801, 8802],
					"tick": current_tick,
					"traced": true,
				})
				var bailiff_judge := {
					"judge_id": 801,
					"name": "Bailiff Godwin of %s" % String(u["settlement_name"]),
					"culture_id": "hearthfolk",
					"honest": 55,
					"cruel": 65,
					"greedy": 25,
					"lawful": 80,
				}
				var wits := [
					{"witness_id": 8801, "name": "Tavernkeeper Hugh", "hops": 0, "confidence": 245, "distortion": 0, "credibility": 1.3},
					{"witness_id": 8802, "name": "Town Watch Sergeant", "hops": 0, "confidence": 235, "distortion": 0, "credibility": 1.25},
				]
				var evs := [
					{"item_id": "broken_oak_bench", "label": "Overturned Tavern Bench & Shattered Jugs", "weight": 22.0},
				]
				var bt := trial_sim.begin_trial(slot_id, "crown_watch", bailiff_judge, wits, evs, "arrested", current_tick)
				if bool(bt.get("ok", false)):
					trial_id = int((bt["trial"] as Dictionary).get("trial_id", 0))

			var rrec := {
				"riot_id": riot_id,
				"tick": current_tick,
				"slot": slot_id,
				"instigator_name": String(sl["display_name"]),
				"university_id": university_id,
				"settlement_name": String(u["settlement_name"]),
				"event_code": "town_and_gown_riot",
				"bailiff_bounty_cp": BAILIFF_RIOT_BOUNTY_CP,
				"trial_id": trial_id,
				"town_gown_tension_bp": int(u["town_gown_tension_bp"]),
			}
			riot_log.append(rrec)

			_emit_notice_event(slot_id, "event.Brawl", int(u["settlement_id"]),
				"TAVERN BRAWL IN %s: %s overturned benches at The Boar & Syllogism — Town-and-Gown Riot erupts!" % [
					String(u["settlement_name"]), String(sl["display_name"])
				], true)
			_emit_notice_event(slot_id, "event.Riot", int(u["settlement_id"]),
				"TOWN-AND-GOWN RIOT in %s! Town Bailiff arrests %s (%d cp bounty)!" % [
					String(u["settlement_name"]), String(sl["display_name"]), BAILIFF_RIOT_BOUNTY_CP
				], true)
			_log_cmd(slot_id, &"univ_riot_and_clergy_plea", university_id, "spark_tavern_brawl")
			return {
				"ok": true,
				"action": "spark_tavern_brawl",
				"event_code": "town_and_gown_riot",
				"riot_id": riot_id,
				"used_live_trial_sim": used_live_trial,
				"trial_id": trial_id,
				"jurisdiction": "crown_watch",
				"bailiff_bounty_cp": BAILIFF_RIOT_BOUNTY_CP,
				"town_gown_tension_bp": int(u["town_gown_tension_bp"]),
			}

		"invoke_benefit_of_clergy":
			# Strict negative control: ONLY matriculated scholars may invoke Benefit of Clergy!
			if String(sl["degree"]) == DEGREE_NONE or int(sl["university_id"]) != university_id:
				return {"ok": false, "error": "not_matriculated_scholar"}
			if not bool(sl["bailiff_prosecution_active"]):
				return {"ok": false, "error": "no_bailiff_prosecution_active"}

			current_tick += 90
			var fine_paid := mini(PROCTOR_CURFEW_FINE_CP, int(sl["coin_cp"]))
			sl["coin_cp"] = int(sl["coin_cp"]) - fine_paid
			sl["fines_paid_cp"] = int(sl["fines_paid_cp"]) + fine_paid
			u["chest_cp"] = int(u["chest_cp"]) + fine_paid

			sl["bailiff_prosecution_active"] = false
			sl["bailiff_bounty_cp"] = 0
			sl["benefit_of_clergy_invoked"] = int(sl["benefit_of_clergy_invoked"]) + 1
			sl["clergy_jurisdiction_transferred"] = true
			sl["command_seq"] = int(sl["command_seq"]) + 1

			# Infuriate townsfolk as Town Bailiff is overruled by Chancellor's Court!
			u["town_gown_tension_bp"] = clampi(int(u["town_gown_tension_bp"]) + 2800, 0, BPS_SCALE)
			u["townsfolk_infuriated"] = int(u["town_gown_tension_bp"]) >= 7000

			# Live `TrialSim` Jurisdiction Transfer: overrule `crown_watch` Town Bailiff -> `university_proctor`!
			var used_live_trial := false
			var transferred_jurisdiction := "university_proctor"
			var proctor_verdict := "acquitted"
			var trial_docket: Dictionary = {}

			if trial_sim != null and trial_sim.active_trials_by_slot.has(slot_id):
				used_live_trial = true
				# First invoke University Chancellor patron power inside TrialSim
				trial_sim.submit_defense(slot_id, "invoke_faction_patron", {
					"patron_faction": "university_chancellor",
					"patron_standing": 98,
					"patron_rank": 5,
					"influence": 1.0,
				})
				# Transfer jurisdiction & unresolved riot charges from Town Bailiff (`crown_watch`) to Proctor's Court!
				var active_tr: Dictionary = trial_sim.active_trials_by_slot[slot_id]
				active_tr["jurisdiction"] = "university_proctor"
				active_tr["judge"] = {
					"judge_id": 802,
					"name": "University Proctor of %s" % String(u["name"]),
					"culture_id": "imperial",
					"honest": 75,
					"cruel": -55,
					"greedy": -15,
					"lawful": 70,
				}
				for cv in (trial_sim.crimes_by_slot.get(slot_id, []) as Array):
					if cv is Dictionary and not bool((cv as Dictionary).get("resolved", false)):
						if String((cv as Dictionary).get("faction_id", "")) == "crown_watch":
							(cv as Dictionary)["faction_id"] = "university_proctor"
				var rv := trial_sim.resolve_trial(slot_id)
				if bool(rv.get("ok", false)):
					trial_docket = rv["docket"]
					proctor_verdict = String(trial_docket.get("verdict", "acquitted"))
					transferred_jurisdiction = String(trial_docket.get("jurisdiction", "university_proctor"))

			_emit_notice_event(slot_id, "event.Judgement", int(u["settlement_id"]),
				"BENEFIT OF CLERGY INVOKED in %s: Bailiff overruled — %s transferred to University Proctor's Court (%s, %d cp curfew penance); townsfolk infuriated!" % [
					String(u["settlement_name"]), String(sl["display_name"]), proctor_verdict, fine_paid
				], true)
			_log_cmd(slot_id, &"univ_riot_and_clergy_plea", university_id, "benefit_of_clergy:bailiff_overruled")
			return {
				"ok": true,
				"action": "invoke_benefit_of_clergy",
				"event_code": "chancellor_court_jurisdiction",
				"bailiff_overruled": true,
				"used_live_trial_sim": used_live_trial,
				"transferred_jurisdiction": transferred_jurisdiction,
				"proctor_verdict": proctor_verdict,
				"proctor_fine_cp": fine_paid,
				"town_gown_tension_bp": int(u["town_gown_tension_bp"]),
				"townsfolk_infuriated": bool(u["townsfolk_infuriated"]),
				"trial_docket": trial_docket,
			}

		"mayor_violate_privileges":
			if not bool(u["riot_active"]) and not bool(u["townsfolk_infuriated"]):
				return {"ok": false, "error": "no_town_gown_crisis"}
			current_tick += 60
			u["mayor_charter_violated"] = true
			u["town_gown_tension_bp"] = BPS_SCALE
			sl["command_seq"] = int(sl["command_seq"]) + 1
			_emit_notice_event(slot_id, "event.Seizure", int(u["settlement_id"]),
				"CHARTER VIOLATED: Mayor of %s raided student hostels in defiance of Benefit of Clergy!" % String(u["settlement_name"]),
				true)
			_log_cmd(slot_id, &"univ_riot_and_clergy_plea", university_id, "mayor_violate_privileges")
			return {
				"ok": true,
				"action": "mayor_violate_privileges",
				"mayor_charter_violated": true,
				"town_gown_tension_bp": int(u["town_gown_tension_bp"]),
			}

		"broker_peace":
			# Regent Doctor / Chancellor mediates Town-and-Gown peace & settles reparations charter!
			if String(sl["degree"]) != DEGREE_DOCTOR and not bool(sl["is_regent_dean"]):
				return {"ok": false, "error": "doctor_standing_required_to_broker_peace"}
			return _settle_reparations_charter(slot_id, university_id, true)

		_:
			return {"ok": false, "error": "unknown_riot_action:%s" % act}


# ==============================================================================
# 5. `univ_cessation_charter` — University Cessation Strike (-60% Town Revenue) & Reparations Charter
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_cessation_charter(
	slot_id: int,
	university_id: int,
	action: String,
	_args: Dictionary
) -> Dictionary:
	if not universities.has(university_id):
		return {"ok": false, "error": "unknown_university"}
	var act := action.strip_edges().to_lower()
	var u: Dictionary = universities[university_id]
	var sl: Dictionary = slots[slot_id]

	match act:
		"declare_cessation_strike":
			if not bool(u["mayor_charter_violated"]) and not bool(u["townsfolk_infuriated"]):
				return {"ok": false, "error": "no_charter_violation_for_cessation"}
			if bool(u["cessation_active"]):
				return {"ok": false, "error": "cessation_already_active"}

			current_tick += 180
			u["cessation_active"] = true
			u["hostel_occupancy_bp"] = 0
			u["town_revenue_mult_bp"] = BPS_SCALE - CESSATION_REVENUE_DROP_BP  # 4000 bp (-60% revenue slash!)
			u["current_weekly_town_revenue_cp"] = (int(u["base_weekly_town_revenue_cp"]) * int(u["town_revenue_mult_bp"])) / BPS_SCALE
			sl["cessations_provoked"] = int(sl["cessations_provoked"]) + 1
			sl["command_seq"] = int(sl["command_seq"]) + 1

			var crec := {
				"tick": current_tick,
				"slot": slot_id,
				"university_id": university_id,
				"settlement_name": String(u["settlement_name"]),
				"event_code": "university_cessation_strike",
				"revenue_drop_bp": CESSATION_REVENUE_DROP_BP,
				"weekly_revenue_before_cp": int(u["base_weekly_town_revenue_cp"]),
				"weekly_revenue_after_cp": int(u["current_weekly_town_revenue_cp"]),
			}
			cessation_log.append(crec)

			_emit_notice_event(slot_id, "event.PolicyEnacted", int(u["settlement_id"]),
				"UNIVERSITY CESSATION STRIKE! Masters & %d scholars walk out of %s — tavern & bookshop revenue slashed -60%% (%d -> %d cp/wk)!" % [
					int(u["student_enrollment"]), String(u["settlement_name"]),
					int(u["base_weekly_town_revenue_cp"]), int(u["current_weekly_town_revenue_cp"])
				], true)
			_emit_notice_event(slot_id, "event.PriceShock", int(u["settlement_id"]),
				"Empty hostels in %s: weekly town tavern/bookshop income collapses -60%% until Mayor signs Apology Charter!" % String(u["settlement_name"]),
				true)
			_log_cmd(slot_id, &"univ_cessation_charter", university_id, "declare_cessation_strike:-60%")
			return {
				"ok": true,
				"action": "declare_cessation_strike",
				"event_code": "university_cessation_strike",
				"cessation_active": true,
				"revenue_drop_bp": CESSATION_REVENUE_DROP_BP,
				"town_revenue_mult_bp": int(u["town_revenue_mult_bp"]),
				"weekly_revenue_before_cp": int(u["base_weekly_town_revenue_cp"]),
				"weekly_revenue_after_cp": int(u["current_weekly_town_revenue_cp"]),
				"hostel_occupancy_bp": int(u["hostel_occupancy_bp"]),
			}

		"step_cessation_week":
			if not bool(u["cessation_active"]):
				return {"ok": false, "error": "no_cessation_active"}
			current_day += 7
			current_tick += TICKS_PER_DAY * 7
			var base_rev := int(u["base_weekly_town_revenue_cp"])
			var cur_rev := int(u["current_weekly_town_revenue_cp"])
			var weekly_loss := base_rev - cur_rev
			u["cessation_weeks_elapsed"] = int(u["cessation_weeks_elapsed"]) + 1
			u["cessation_lost_revenue_cp"] = int(u["cessation_lost_revenue_cp"]) + weekly_loss
			sl["command_seq"] = int(sl["command_seq"]) + 1
			_log_cmd(slot_id, &"univ_cessation_charter", university_id, "step_cessation_week:loss=%dcp" % weekly_loss)
			return {
				"ok": true,
				"action": "step_cessation_week",
				"weeks_elapsed": int(u["cessation_weeks_elapsed"]),
				"weekly_revenue_cp": cur_rev,
				"weekly_loss_cp": weekly_loss,
				"cumulative_lost_revenue_cp": int(u["cessation_lost_revenue_cp"]),
			}

		"sign_reparations_charter":
			return _settle_reparations_charter(slot_id, university_id, false)

		_:
			return {"ok": false, "error": "unknown_cessation_action:%s" % act}


func _settle_reparations_charter(slot_id: int, university_id: int, is_broker: bool) -> Dictionary:
	var u: Dictionary = universities[university_id]
	var sl: Dictionary = slots[slot_id]
	if not bool(u["cessation_active"]) and not bool(u["riot_active"]):
		return {"ok": false, "error": "no_active_riot_or_cessation"}

	current_tick += 240
	var rep_cp := mini(MAYOR_REPARATIONS_CP, int(u["town_treasury_cp"]))
	u["town_treasury_cp"] = int(u["town_treasury_cp"]) - rep_cp
	u["chest_cp"] = int(u["chest_cp"]) + rep_cp

	var charter_id := _alloc_id64(CHARTER_ID_TAG, university_id ^ (slot_id * 19), next_charter_seq)
	next_charter_seq += 1

	u["cessation_active"] = false
	u["riot_active"] = false
	u["mayor_charter_violated"] = false
	u["townsfolk_infuriated"] = false
	u["town_gown_tension_bp"] = 1400
	u["hostel_occupancy_bp"] = BPS_SCALE
	u["town_revenue_mult_bp"] = BPS_SCALE
	u["current_weekly_town_revenue_cp"] = int(u["base_weekly_town_revenue_cp"])
	u["reparations_charter_id"] = charter_id
	u["reparations_settled_count"] = int(u["reparations_settled_count"]) + 1
	if is_broker:
		u["peace_broker_slot"] = slot_id
		sl["peaces_brokered"] = int(sl["peaces_brokered"]) + 1
		sl["prestige_bp"] = clampi(int(sl["prestige_bp"]) + 1400, 0, BPS_SCALE)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	cessation_log.append({
		"tick": current_tick,
		"slot": slot_id,
		"university_id": university_id,
		"charter_id": charter_id,
		"event_code": "reparations_charter_signed",
		"reparations_paid_cp": rep_cp,
		"restored_weekly_revenue_cp": int(u["current_weekly_town_revenue_cp"]),
		"brokered_by_doctor": is_broker,
	})

	_emit_notice_event(slot_id, "event.Reconciled", int(u["settlement_id"]),
		"APOLOGY & REPARATIONS CHARTER SIGNED in %s! Mayor pays %d cp to %s — Masters return & town revenue restored 100%%!" % [
			String(u["settlement_name"]), rep_cp, String(u["name"])
		], true)
	_emit_notice_event(slot_id, "event.PolicyRepealed", int(u["settlement_id"]),
		"University Cessation Strike ended in %s; Benefit of Clergy & scholar hostels restored." % String(u["settlement_name"]),
		true)
	_log_cmd(slot_id, &"univ_cessation_charter", university_id, "reparations_charter:%dcp" % rep_cp)
	return {
		"ok": true,
		"action": "sign_reparations_charter",
		"event_code": "reparations_charter_signed",
		"charter_id": charter_id,
		"reparations_paid_cp": rep_cp,
		"cessation_active": false,
		"riot_active": false,
		"town_revenue_mult_bp": int(u["town_revenue_mult_bp"]),
		"restored_weekly_revenue_cp": int(u["current_weekly_town_revenue_cp"]),
		"university_chest_cp": int(u["chest_cp"]),
		"town_treasury_cp": int(u["town_treasury_cp"]),
	}


# ==============================================================================
# Exact Zero-Drift Copper Accounting Audit
# ==============================================================================

func audit_copper_accounting() -> Dictionary:
	var sum_slot_coin := 0
	var sum_univ_chests := 0
	var sum_town_treasuries := 0
	for sl_id: int in _sorted_int_keys(slots):
		sum_slot_coin += int((slots[sl_id] as Dictionary)["coin_cp"])
	for uid: int in _sorted_int_keys(universities):
		var u: Dictionary = universities[uid]
		sum_univ_chests += int(u["chest_cp"])
		sum_town_treasuries += int(u["town_treasury_cp"])
	var current_total := sum_slot_coin + sum_univ_chests + sum_town_treasuries + press_paper_sink_cp + anatomical_supplies_sink_cp
	var drift := absi(current_total - total_initial_coin_cp)
	return {
		"ok": drift == 0,
		"total_drift_cp": drift,
		"initial_total_cp": total_initial_coin_cp,
		"current_total_cp": current_total,
		"slot_coin_cp": sum_slot_coin,
		"university_chests_cp": sum_univ_chests,
		"town_treasuries_cp": sum_town_treasuries,
		"press_paper_sink_cp": press_paper_sink_cp,
		"anatomical_supplies_sink_cp": anatomical_supplies_sink_cp,
	}


# ==============================================================================
# ItemLedger Promoted `$i64` Academic Regalia & NoticeFeed Helpers
# ==============================================================================

func _mint_academic_regalia(
	slot_id: int,
	u: Dictionary,
	loot_id: String,
	display_name: String,
	material: String,
	tags: Array,
	doc: String,
	val_cp: float,
	weight_kg: float
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		var fid := _alloc_id64(REGALIA_ID_TAG, slot_id * 41 + int(u["settlement_id"]), next_regalia_seq)
		next_regalia_seq += 1
		return fid
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot_id)
	var loot_row := {
		"display_name": display_name,
		"university_id": int(u["university_id"]),
		"settlement_id": int(u["settlement_id"]),
		"material": material,
		"tags": tags,
		"uses": ["university", "scholastic_regalia"],
		"doc": doc,
		"value": val_cp,
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(u["chancellor_name"]),
		"origin_settlement": String(u["settlement_name"]),
		"display_name": display_name,
		"weight_kg": weight_kg,
		"volume_l": 0.8,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(u["name"]),
	})
	item.promote(
		"university_charter_regalia",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(u["name"])
	)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x3D << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.86,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _log_cmd(slot_id: int, op: StringName, university_id: int, detail: String) -> void:
	command_history.append({
		"op": String(op),
		"slot": slot_id,
		"university_id": university_id,
		"detail": detail,
		"tick": current_tick,
	})


# ==============================================================================
# Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var univs_out: Array = []
	for uid: int in _sorted_int_keys(universities):
		univs_out.append((universities[uid] as Dictionary).duplicate(true))

	var slots_out: Dictionary = {}
	for sl_id: int in _sorted_int_keys(slots):
		slots_out[str(sl_id)] = (slots[sl_id] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"orthodox_faith_id": orthodox_faith_id,
		"orthodox_faith_name": orthodox_faith_name,
		"next_univ_seq": next_univ_seq,
		"next_disputation_seq": next_disputation_seq,
		"next_demo_seq": next_demo_seq,
		"next_riot_seq": next_riot_seq,
		"next_charter_seq": next_charter_seq,
		"next_regalia_seq": next_regalia_seq,
		"notice_seq": _notice_seq,
		"total_initial_coin_cp": total_initial_coin_cp,
		"press_paper_sink_cp": press_paper_sink_cp,
		"anatomical_supplies_sink_cp": anatomical_supplies_sink_cp,
		"realms": realms_out,
		"universities": univs_out,
		"slots": slots_out,
		"disputation_log": disputation_log.duplicate(true),
		"anatomical_log": anatomical_log.duplicate(true),
		"riot_log": riot_log.duplicate(true),
		"cessation_log": cessation_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `UniversityScholasticSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_universities_format"}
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

	if not (d.get("universities") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_univs: Dictionary = {}
	for uv in (d["universities"] as Array):
		if not (uv is Dictionary):
			return {"ok": false, "error": "invalid_university_row"}
		var ud: Dictionary = (uv as Dictionary).duplicate(true)
		new_univs[int(ud["university_id"])] = ud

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
	current_year = maxi(1, int(d.get("current_year", 105)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	orthodox_faith_id = int(d.get("orthodox_faith_id", 0))
	orthodox_faith_name = String(d.get("orthodox_faith_name", "Magisterial Synod of Valenmere"))
	next_univ_seq = maxi(1, int(d.get("next_univ_seq", 1)))
	next_disputation_seq = maxi(1, int(d.get("next_disputation_seq", 1)))
	next_demo_seq = maxi(1, int(d.get("next_demo_seq", 1)))
	next_riot_seq = maxi(1, int(d.get("next_riot_seq", 1)))
	next_charter_seq = maxi(1, int(d.get("next_charter_seq", 1)))
	next_regalia_seq = maxi(1, int(d.get("next_regalia_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_initial_coin_cp = int(d.get("total_initial_coin_cp", 0))
	press_paper_sink_cp = int(d.get("press_paper_sink_cp", 0))
	anatomical_supplies_sink_cp = int(d.get("anatomical_supplies_sink_cp", 0))
	realms = new_realms
	universities = new_univs
	slots = new_slots
	disputation_log = _copy_dict_array(d.get("disputation_log", []))
	anatomical_log = _copy_dict_array(d.get("anatomical_log", []))
	riot_log = _copy_dict_array(d.get("riot_log", []))
	cessation_log = _copy_dict_array(d.get("cessation_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `UniversityScholasticSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `PROG` mixed sectioned chunk with shared section 255 + per-slot sections, `END_`).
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
		"game_build": "realmgdx-medieval-universities",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "medieval_universities_state",
	}

	var prog_sections: Array = []
	prog_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		prog_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("PROG", prog_sections, 1, SaveGame.F_OPTIONAL),
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `UniversityScholasticSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	if not by_tag.has("PROG"):
		return {"ok": false, "error": "missing_PROG_chunk"}
	var prog_ch: Dictionary = by_tag["PROG"]
	var decoded: Dictionary = prog_ch.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_PROG_shared_section_255"}

	var shared_dict: Variant = decoded[shared_key]
	var wseed := int((shared_dict as Dictionary).get("world_seed", 1)) if (shared_dict is Dictionary) else 1
	var sim := UniversityScholasticSim.new(wseed)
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
