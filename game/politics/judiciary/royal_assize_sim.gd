class_name RoyalAssizeSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Royal Assize Courts, Travelling Justices, 12-Man Sworn Juries,
## Legal Precedent Writs & Jury Embracery natively inside `game/politics/judiciary/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Seasonal Travelling Royal Assize Circuit (`bind_chronicle`, `advance_assize_circuit`):
##       Routes a Royal Justice in Eyre & Clerk of Assize across live C++ `Chronicle` shire towns,
##       realms, local magistrates & freeholder jury pools across 4 case classes (`felony_larceny`,
##       `land_disseisin`, `slander_defamation`, `high_treason`), strictly enforcing venue
##       (`assize_not_in_session` negative control when Justice sits elsewhere!).
##   - 12-Man Sworn Jury Empaneling, Voir Dire & Evidence Weighing:
##       Empanels 12 named local Chronicle jurors with distinct impartiality/bias/corruptibility traits;
##       supports `voir_dire` bias challenges (strictly capped at 3 per side -> `voir_dire_limit_reached`),
##       imports authentic criminal indictments, witness clues & alibis from live `RumourContractEngine`,
##       weighs fixed-point Prosecution vs Defense `bp` exhibits, and renders `verdict_not_guilty` vs
##       `verdict_guilty_convicted` synced directly with live `TrialSim` & `NoticeFeed`!
##   - Jury Embracery (`embracery_caught`), Witness Intimidation & Mistrial Protection (`IntrigueNetworkSim`):
##       Attempting to bribe sworn jurors (`bribe_juror`) triggers Sheriff/Bailiff audit ->
##       `embracery_caught` declares immediate Mistrial, disqualifies corrupted jurors, levies heavy
##       `TrialSim` Embracery Fine & pillory sentence (`0 cp` drift!) and broadcasts a `NoticeFeed` Scandal!
##   - Procedural Handoffs:
##       * Live `MonasticAbbeySim` 40-Day Sanctuary Asylum strictly blocks criminal arraignment
##         (`blocked_by_sanctuary_asylum`) while accused shelters inside Abbey nave!
##       * Live `ChivalricOrderSim` Noble Trial-by-Combat procedural handoff stays Assize jury &
##         transfers eligible knights to judicial Lists duel!
##   - Chancery Writs (`novel_disseisin`, `royal_pardon`, `habeas_corpus`) & `$i64` `ItemLedger` Provenance:
##       Issues promoted `$i64` Great-Seal writs restoring wrongfully seized escrow/fiefs, quashing
##       wrongful convictions with full fine restitution & public exoneration, or compelling gaol
##       production — all with exact `0 cp` copper accounting drift!
##   - 5 Slot-Scoped `CommandOps`, Strict 2P Co-op Isolation, Lossless `$i64` `export_state_dict()` /
##     `import_state_dict()` & SaveGame Format-3 `.rlmsav` (`CRIM` + `LDGR`) round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-royal-assize-judiciary/1"
const SCHEMA_VERSION := 1

const TICKS_PER_DAY := 1440
const BPS_SCALE := 10000
const MAX_SLOT := 254
const JURY_SIZE := 12
const MAX_VOIR_DIRE_PER_SIDE := 3

# Strictly positive 64-bit domain tags (> 2^53 - 1 -> exercises lossless `$i64` canonical JSON!)
const CIRCUIT_ID_TAG := 0x51 << 56
const CASE_ID_TAG := 0x52 << 56
const WRIT_ID_TAG := 0x53 << 56
const PRECEDENT_ID_TAG := 0x54 << 56
const EMBRACERY_ID_TAG := 0x55 << 56
const JUROR_ID_TAG := 0x56 << 56

# Pure fixed-point copper pence (cp) & basis point (bp) judicial schedule
const INITIAL_CROWN_FINES_VAULT_CP := 10000
const INITIAL_ESCROW_VAULT_CP := 10000
const INITIAL_COURT_FEES_VAULT_CP := 2000

const WRIT_SEAL_FEE_CP := 25
const EMBRACERY_FINE_CP := 320
const EMBRACERY_PILLORY_DAYS := 3
const FELONY_FINE_CP := 240
const TREASON_FINE_CP := 480
const DISSEISIN_DAMAGES_CP := 180
const SLANDER_DAMAGES_CP := 140
const DEFAULT_SEIZED_ESCROW_CP := 360

const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]

const CASE_CLASSES := {
	"felony_larceny": {
		"id": "felony_larceny",
		"label": "Crown Felony of Grand Larceny",
		"category": "criminal",
		"crime_deed": "Theft",
		"conviction_votes_req": 9,
		"base_fine_cp": FELONY_FINE_CP,
		"gaol_days": 5,
		"pillory_days": 2,
		"base_prosecution_bp": 2400,
	},
	"land_disseisin": {
		"id": "land_disseisin",
		"label": "Assize of Novel Disseisin (Land & Escrow)",
		"category": "civil",
		"crime_deed": "Theft",
		"conviction_votes_req": 8,
		"base_fine_cp": DISSEISIN_DAMAGES_CP,
		"gaol_days": 0,
		"pillory_days": 0,
		"base_prosecution_bp": 2100,
	},
	"slander_defamation": {
		"id": "slander_defamation",
		"label": "Shire Plea of Slander & Defamation",
		"category": "civil",
		"crime_deed": "Lie",
		"conviction_votes_req": 8,
		"base_fine_cp": SLANDER_DAMAGES_CP,
		"gaol_days": 0,
		"pillory_days": 1,
		"base_prosecution_bp": 2000,
	},
	"high_treason": {
		"id": "high_treason",
		"label": "King's Bench Indictment of High Treason",
		"category": "criminal",
		"crime_deed": "Betray",
		"conviction_votes_req": 10,
		"base_fine_cp": TREASON_FINE_CP,
		"gaol_days": 14,
		"pillory_days": 3,
		"base_prosecution_bp": 2700,
	},
}

const VALID_EXHIBIT_KINDS: Array[String] = [
	"physical_exhibit",
	"sworn_witness",
	"rumour_clue",
	"alibi_deposition",
	"legal_precedent",
]

const VALID_WRIT_KINDS: Array[String] = [
	"novel_disseisin",
	"royal_pardon",
	"habeas_corpus",
]

const FALLBACK_JUROR_SURNAMES: Array[String] = [
	"Ashford", "Bramwell", "Crompton", "Dunstable", "Elden", "Fairfax",
	"Gresham", "Harrow", "Ingram", "Kenwick", "Langley", "Marston",
	"Northam", "Oakhurst", "Pendleton", "Radcliffe", "Stanton", "Thornhill",
	"Upton", "Waverley", "Yardley", "Bracton", "Glanvill", "Fortescue",
]

const FALLBACK_JUROR_FORENAMES: Array[String] = [
	"Alden", "Beatrice", "Cedric", "Dorothea", "Edmund", "Fulk",
	"Gilbert", "Hugh", "Isobel", "Jocelyn", "Laurence", "Margery",
	"Nicholas", "Osbert", "Piers", "Ralf", "Simon", "Thomasin",
	"Walter", "Wymond", "Anselm", "Eleanor", "Geoffrey", "Humphrey",
]

const JUROR_OCCUPATIONS: Array[String] = [
	"Shire Freeholder", "Mill-Reeve", "Wool-Stapler", "Guild Burgess",
	"Manor Yeoman", "Parish Bailiff", "Timber-Warden", "Chandler-Master",
	"Bridge-Warden", "Corn-Factor", "Maltster", "Tanner-Elder",
]

const FALLBACK_TOWNS := [
	{"id": 6101, "name": "Alderford Shire-Hall", "owner": 301, "realm": "Crown of Valenmere", "pop": 2150},
	{"id": 6102, "name": "Blackbridge Market",   "owner": 301, "realm": "Crown of Valenmere", "pop": 1680},
	{"id": 6103, "name": "Harrowgate Moot",      "owner": 302, "realm": "March of Silvercrest", "pop": 1490},
	{"id": 6104, "name": "Oakhaven Assize-Burgh","owner": 303, "realm": "Duchy of Highminster", "pop": 1320},
]

## Exact 5 Slot-Scoped CommandOps (Route.SIM)
const ASSIZE_COMMANDS := [
	[&"assize_open_case",           CommandOps.Route.SIM, ["settlement_id", "case_class"],             {"settlement_id": TYPE_INT, "case_class": TYPE_STRING}],
	[&"assize_voir_dire_challenge", CommandOps.Route.SIM, ["case_id", "juror_seat"],                   {"case_id": TYPE_INT, "juror_seat": TYPE_INT}],
	[&"assize_present_evidence",    CommandOps.Route.SIM, ["case_id", "side", "exhibit_kind"],         {"case_id": TYPE_INT, "side": TYPE_STRING, "exhibit_kind": TYPE_STRING}],
	[&"assize_jury_action",         CommandOps.Route.SIM, ["case_id", "action"],                       {"case_id": TYPE_INT, "action": TYPE_STRING}],
	[&"assize_issue_chancery_writ", CommandOps.Route.SIM, ["case_id", "writ_kind"],                    {"case_id": TYPE_INT, "writ_kind": TYPE_STRING}],
]

# ===================================================================== Authoritative Pure-Integer State

var world_seed: int = 8787878787878787
var current_tick: int = 1440 * 18
var current_day: int = 18
var current_year: int = 117
var current_season: String = "Spring"

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""
var circuit_id: int = 0
var royal_justice_name: String = "Justice Sir Aldous de Bracton"
var assize_clerk_name: String = "Master Godfrey of Lincoln"
var current_circuit_index: int = 0
var active_settlement_id: int = 0

# Circuit & World Anchors
var realms: Dictionary = {}                    # int realm_id -> Dictionary
var settlements: Dictionary = {}               # int settlement_id -> Dictionary
var notables: Dictionary = {}                  # int notable_id -> Dictionary
var circuit_stops: Array[Dictionary] = []      # Ordered seasonal assize itinerary (4..6 shire towns)

# Registries ($i64 int IDs -> Dictionary)
var cases: Dictionary = {}                     # int case_id -> Dictionary
var writs: Dictionary = {}                     # int writ_id -> Dictionary
var legal_precedents: Dictionary = {}          # int precedent_id -> Dictionary
var embracery_docket: Array[Dictionary] = []   # Caught jury bribery & mistrial records
var verdict_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Strictly isolated per-slot judicial ledgers (int slot 0..254 -> Dictionary)
var slots: Dictionary = {}

# Zero-drift copper conservation vaults
var initial_vaults_cp: int = INITIAL_CROWN_FINES_VAULT_CP + INITIAL_ESCROW_VAULT_CP + INITIAL_COURT_FEES_VAULT_CP
var crown_fines_treasury_cp: int = INITIAL_CROWN_FINES_VAULT_CP
var disputed_escrow_vault_cp: int = INITIAL_ESCROW_VAULT_CP
var court_fees_vault_cp: int = INITIAL_COURT_FEES_VAULT_CP

# Monotonic deterministic counters
var next_case_seq: int = 1
var next_writ_seq: int = 1
var next_precedent_seq: int = 1
var next_embracery_seq: int = 1
var next_juror_seq: int = 1
var next_event_seq: int = 1

# Live optional cross-system hooks (attached at runtime; never serialized directly)
var trial_sim: TrialSim = null
var rumour_engine: RumourContractEngine = null
var intrigue_sim: IntrigueNetworkSim = null
var chivalry_sim: ChivalricOrderSim = null
var abbey_sim: MonasticAbbeySim = null
var item_ledger: ItemLedger = null
var notice_feed: NoticeFeed = null


@warning_ignore("integer_division")
func _init(p_world_seed: int = 8787878787878787, p_start_tick: int = 1440 * 18, p_start_year: int = 117) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_start_year)
	ensure_commands_registered()
	_seed_fallback_circuit()


static func ensure_commands_registered() -> bool:
	var ok := true
	for row: Array in ASSIZE_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			ok = false
	return ok


static func is_valid_slot(v: Variant) -> bool:
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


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


func _alloc_id64(tag: int, slot_id: int, seq: int) -> int:
	var salt := RealmRng.draw_u64(world_seed, (slot_id + 1) * 257 + seq * 53, RealmRng.STREAM_POL_VERDICT, seq, (tag >> 56) & 0xFF) & 0x0000FFFFFFFFFFFF
	return tag | (salt & 0x00FFFFFFFFFFFFFF)


# ===================================================================== Live Cross-System Attachments

func attach_trial_sim(ts: TrialSim) -> void:
	trial_sim = ts


func attach_rumour_engine(re: RumourContractEngine) -> void:
	rumour_engine = re


func attach_intrigue_sim(isim: IntrigueNetworkSim) -> void:
	intrigue_sim = isim


func attach_chivalry_sim(csim: ChivalricOrderSim) -> void:
	chivalry_sim = csim


func attach_abbey_sim(asim: MonasticAbbeySim) -> void:
	abbey_sim = asim


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_notice_feed(nf: NoticeFeed) -> void:
	notice_feed = nf
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ===================================================================== Per-Slot Lifecycle & Copper Accounting

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 1200,
	role_title: String = "King's Serjeant-at-Law",
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean := display_name.strip_edges()
	if clean == "":
		clean = "Litigant_%d" % slot_id
	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"name": clean,
		"role_title": role_title,
		"culture_id": culture_id,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"legal_standing_bp": 5500,
		"reputation": 15,
		"cases_opened": 0,
		"acquittals_won": 0,
		"convictions_suffered": 0,
		"convictions_prosecuted": 0,
		"mistrials_caused": 0,
		"embracery_offenses": 0,
		"embracery_fines_paid_cp": 0,
		"conviction_fines_paid_cp": 0,
		"writ_fees_paid_cp": 0,
		"restitution_received_cp": 0,
		"pillory_days_sentenced": 0,
		"gaol_days_sentenced": 0,
		"habeas_releases": 0,
		"pardons_granted": 0,
		"wanted_for_embracery": false,
		"case_ids": [],
		"writ_ids": [],
		"writ_ledger_item_ids": [],
		"precedent_ids": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "name": clean}


func leave_slot(slot_id: int) -> void:
	if slots.has(slot_id):
		(slots[slot_id] as Dictionary)["active"] = false


func is_slot_active(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func get_case(case_id: int) -> Dictionary:
	if not cases.has(case_id):
		return {}
	return (cases[case_id] as Dictionary).duplicate(true)


func get_writ(writ_id: int) -> Dictionary:
	if not writs.has(writ_id):
		return {}
	return (writs[writ_id] as Dictionary).duplicate(true)


func get_active_circuit_stop() -> Dictionary:
	if circuit_stops.is_empty():
		return {}
	var idx := clampi(current_circuit_index, 0, circuit_stops.size() - 1)
	return (circuit_stops[idx] as Dictionary).duplicate(true)


func list_circuit_stops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for st: Dictionary in circuit_stops:
		out.append(st.duplicate(true))
	return out


## Verifies exact zero-drift copper-pence conservation across ALL player slots + Crown Fines Treasury
## + Disputed Escrow Vault + Chancery Court Fees Vault (`drift_cp == 0` ALWAYS!).
func verify_accounting_balance() -> Dictionary:
	var sum_init := 0
	var sum_cur := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_init += int(st["initial_coin_cp"])
		sum_cur += int(st["coin_cp"])
	var current_total := sum_cur + crown_fines_treasury_cp + disputed_escrow_vault_cp + court_fees_vault_cp
	var expected_total := sum_init + initial_vaults_cp
	var drift := current_total - expected_total
	return {
		"ok": drift == 0,
		"drift_cp": drift,
		"current_total_cp": current_total,
		"expected_total_cp": expected_total,
		"slot_coin_cp": sum_cur,
		"crown_fines_treasury_cp": crown_fines_treasury_cp,
		"disputed_escrow_vault_cp": disputed_escrow_vault_cp,
		"court_fees_vault_cp": court_fees_vault_cp,
	}


# ===================================================================== 1. Live Chronicle Assize Circuit

func _seed_fallback_circuit() -> void:
	realms.clear()
	settlements.clear()
	notables.clear()
	circuit_stops.clear()
	circuit_id = _alloc_id64(CIRCUIT_ID_TAG, 0, 1)

	for i in FALLBACK_TOWNS.size():
		var td: Dictionary = FALLBACK_TOWNS[i]
		var rid := int(td["owner"])
		var sid := int(td["id"])
		var rname := String(td["realm"])
		var sname := String(td["name"])
		if not realms.has(rid):
			realms[rid] = {"id": rid, "name": rname, "alive": true}
		settlements[sid] = {
			"id": sid,
			"name": sname,
			"owner_realm_id": rid,
			"realm_name": rname,
			"population": int(td["pop"]),
			"culture_id": "imperial" if i % 2 == 0 else "hearthfolk",
		}
		var mag_name := "Shire Reeve %s %s" % [
			FALLBACK_JUROR_FORENAMES[(i * 5) % FALLBACK_JUROR_FORENAMES.size()],
			FALLBACK_JUROR_SURNAMES[(i * 3) % FALLBACK_JUROR_SURNAMES.size()],
		]
		var arms := HeraldryGenerator.generate_arms(world_seed, sid * 31 + i, String((settlements[sid] as Dictionary)["culture_id"]), {
			"entity_kind": "assize_shire",
			"entity_name": sname,
			"banner_shape": "swallowtail",
		})
		circuit_stops.append({
			"stop_index": i,
			"settlement_id": sid,
			"settlement_name": sname,
			"realm_id": rid,
			"realm_name": rname,
			"season": SEASONS[i % SEASONS.size()],
			"magistrate_name": mag_name,
			"magistrate_id": 0,
			"population": int(td["pop"]),
			"cases_heard": 0,
			"cases_cleared": 0,
			"heraldry_arms": arms,
		})
	current_circuit_index = 0
	active_settlement_id = int((circuit_stops[0] as Dictionary)["settlement_id"])
	current_season = String((circuit_stops[0] as Dictionary)["season"])


## Binds directly to a live C++ `Chronicle` GDExtension world, anchoring the seasonal Travelling
## Royal Assize Circuit to real Chronicle shire towns, realms, magistrates & landowners!
@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}

	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	realms.clear()
	settlements.clear()
	notables.clear()
	circuit_stops.clear()

	if chronicle.has_method(&"get_realms"):
		var raw_realms: Variant = chronicle.call(&"get_realms")
		if raw_realms is Array:
			for rv in (raw_realms as Array):
				if rv is Dictionary and (rv as Dictionary).has("id"):
					var rd: Dictionary = rv
					var rid := int(rd["id"])
					realms[rid] = {
						"id": rid,
						"name": String(rd.get("name", "Realm %d" % rid)),
						"alive": bool(rd.get("alive", true)),
						"leader_id": int(rd.get("leader", 0)),
						"leader_name": String(rd.get("leader_name", "")),
					}

	var sorted_setls: Array[Dictionary] = []
	for sv in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			sorted_setls.append(sv as Dictionary)
	sorted_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	for sd: Dictionary in sorted_setls:
		var sid := int(sd["id"])
		var owner_rid := int(sd.get("owner", 0))
		var rname := String((realms.get(owner_rid, {}) as Dictionary).get("name", "Royal Demesne"))
		var cid := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		settlements[sid] = {
			"id": sid,
			"name": String(sd.get("name", "Shire Town %d" % sid)),
			"owner_realm_id": owner_rid,
			"realm_name": rname,
			"population": maxi(80, int(sd.get("population", 250))),
			"culture_id": cid,
		}

	if chronicle.has_method(&"get_notables"):
		var raw_nots: Variant = chronicle.call(&"get_notables", 64)
		if raw_nots is Array:
			for nv in (raw_nots as Array):
				if nv is Dictionary and (nv as Dictionary).has("id"):
					var nd: Dictionary = nv
					var nid := int(nd["id"])
					var traits_arr: Array[int] = []
					var raw_t: Variant = nd.get("traits", [])
					if raw_t is PackedInt32Array or raw_t is Array:
						for tv in raw_t:
							traits_arr.append(clampi(int(tv), -100, 100))
					while traits_arr.size() < 8:
						traits_arr.append(0)
					notables[nid] = {
						"id": nid,
						"name": String(nd.get("name", "Freeholder %d" % (nid & 0xFFFF))),
						"role": String(nd.get("role", "landowner")),
						"residence": int(nd.get("residence", 0)),
						"liege": int(nd.get("liege", 0)),
						"traits": traits_arr,
					}

	# Select 4..6 real Chronicle shire towns for the Seasonal Travelling Royal Assize Circuit!
	var stop_count := mini(6, maxi(4, sorted_setls.size()))
	stop_count = mini(stop_count, sorted_setls.size())
	var not_ids := _sorted_int_keys(notables)

	for i in range(stop_count):
		var sd: Dictionary = sorted_setls[i]
		var sid := int(sd["id"])
		var srec: Dictionary = settlements[sid]
		var mag_id := 0
		var mag_name := ""
		for nid: int in not_ids:
			var nd: Dictionary = notables[nid]
			if int(nd["residence"]) == sid:
				mag_id = nid
				mag_name = "Magistrate %s" % String(nd["name"])
				break
		if mag_name == "" and not not_ids.is_empty():
			mag_id = not_ids[i % not_ids.size()]
			mag_name = "Magistrate %s" % String((notables[mag_id] as Dictionary)["name"])
		if mag_name == "":
			mag_name = "Shire Reeve of %s" % String(srec["name"])

		var arms := HeraldryGenerator.generate_arms(world_seed, sid * 47 + i * 13, String(srec["culture_id"]), {
			"data_dir": data_dir,
			"entity_kind": "assize_shire",
			"entity_name": String(srec["name"]),
			"banner_shape": "swallowtail",
		})
		circuit_stops.append({
			"stop_index": i,
			"settlement_id": sid,
			"settlement_name": String(srec["name"]),
			"realm_id": int(srec["owner_realm_id"]),
			"realm_name": String(srec["realm_name"]),
			"season": SEASONS[i % SEASONS.size()],
			"magistrate_name": mag_name,
			"magistrate_id": mag_id,
			"population": int(srec["population"]),
			"cases_heard": 0,
			"cases_cleared": 0,
			"heraldry_arms": arms,
		})

	chronicle_bound = true
	chronicle_state_hash = c_hash
	circuit_id = _alloc_id64(CIRCUIT_ID_TAG, 0, stop_count + 1)
	current_circuit_index = 0
	active_settlement_id = int((circuit_stops[0] as Dictionary)["settlement_id"])
	current_season = String((circuit_stops[0] as Dictionary)["season"])

	return {
		"ok": true,
		"chronicle_hash": c_hash,
		"circuit_id": circuit_id,
		"stops_count": circuit_stops.size(),
		"active_settlement_id": active_settlement_id,
		"active_settlement_name": String((circuit_stops[0] as Dictionary)["settlement_name"]),
		"notables_loaded": notables.size(),
	}


## Moves the Travelling Royal Justice in Eyre & Clerk of Assize to the next shire town on the seasonal circuit.
@warning_ignore("integer_division")
func advance_assize_circuit(steps: int = 1) -> Dictionary:
	if circuit_stops.is_empty():
		return {"ok": false, "error": "empty_assize_circuit"}
	if steps <= 0:
		return {"ok": false, "error": "steps_must_be_positive"}
	current_circuit_index = (current_circuit_index + steps) % circuit_stops.size()
	current_tick += TICKS_PER_DAY * 14 * steps
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var stop: Dictionary = circuit_stops[current_circuit_index]
	active_settlement_id = int(stop["settlement_id"])
	current_season = String(stop["season"])
	return {
		"ok": true,
		"circuit_index": current_circuit_index,
		"active_settlement_id": active_settlement_id,
		"active_settlement_name": String(stop["settlement_name"]),
		"season": current_season,
		"magistrate_name": String(stop["magistrate_name"]),
		"royal_justice": royal_justice_name,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"assize_open_case":
			return _cmd_open_case(slot_id, args)
		&"assize_voir_dire_challenge":
			return _cmd_voir_dire_challenge(slot_id, args)
		&"assize_present_evidence":
			return _cmd_present_evidence(slot_id, args)
		&"assize_jury_action":
			return _cmd_jury_action(slot_id, args)
		&"assize_issue_chancery_writ":
			return _cmd_issue_chancery_writ(slot_id, args)
		_:
			return {"ok": false, "error": "unknown_assize_command:%s" % String(op)}


# ===================================================================== Command 1: Open Case & Empanel 12-Man Sworn Jury

@warning_ignore("integer_division")
func _cmd_open_case(slot_id: int, args: Dictionary) -> Dictionary:
	var sid := int(args["settlement_id"])
	var cclass := String(args["case_class"]).strip_edges().to_lower()
	if not CASE_CLASSES.has(cclass):
		return {"ok": false, "error": "unknown_case_class:%s" % cclass}
	if not settlements.has(sid):
		return {"ok": false, "error": "unknown_settlement_id"}

	# STRICT VENUE NEGATIVE CONTROL: Travelling Royal Justice MUST be in session at `settlement_id`!
	if sid != active_settlement_id:
		return {
			"ok": false,
			"error": "assize_not_in_session",
			"requested_settlement_id": sid,
			"active_settlement_id": active_settlement_id,
			"active_settlement_name": String(get_active_circuit_stop().get("settlement_name", "")),
			"royal_justice": royal_justice_name,
		}

	var cspec: Dictionary = CASE_CLASSES[cclass]
	var accused_slot := int(args.get("accused_slot", slot_id))
	var juris := String(args.get("jurisdiction", "crown_watch"))

	# LIVE MONASTIC ABBEY SANCTUARY ASYLUM HANDOFF:
	# Criminal arraignment is strictly blocked while the accused shelters inside valid 40-day Abbey Sanctuary!
	if String(cspec["category"]) == "criminal" and abbey_sim != null and accused_slot >= 0 and abbey_sim.sanctuaries.has(accused_slot):
		var srec: Dictionary = abbey_sim.sanctuaries[accused_slot]
		if String(srec.get("status", "")) == "sanctuary_granted" and bool(srec.get("inside_nave", false)) and int(srec.get("days_remaining", 0)) > 0:
			return {
				"ok": false,
				"error": "blocked_by_sanctuary_asylum",
				"handoff": "monastic_sanctuary",
				"accused_slot": accused_slot,
				"abbey_id": int(srec.get("abbey_id", 0)),
				"abbey_name": String(srec.get("abbey_name", "")),
				"days_remaining": int(srec.get("days_remaining", 0)),
			}

	var sl: Dictionary = slots[slot_id]
	var srec_town: Dictionary = settlements[sid]
	var cseq := next_case_seq
	next_case_seq += 1
	var cid := _alloc_id64(CASE_ID_TAG, slot_id, cseq)

	var accused_name := String(args.get("accused_name", "")).strip_edges()
	var accused_person_id := int(args.get("accused_person_id", 0))
	if accused_name == "":
		if accused_slot >= 0 and slots.has(accused_slot):
			accused_name = String((slots[accused_slot] as Dictionary)["name"])
			accused_person_id = int((slots[accused_slot] as Dictionary)["person_id"])
		else:
			accused_name = "Accused Freeholder #%d" % cseq

	# Determine disputed land/escrow coin held by Shire Sheriff (for Novel Disseisin restitution!)
	var seized_escrow_cp := maxi(0, int(args.get("seized_escrow_cp", DEFAULT_SEIZED_ESCROW_CP if cclass == "land_disseisin" else 0)))
	seized_escrow_cp = mini(seized_escrow_cp, disputed_escrow_vault_cp)
	var disputed_fief := String(args.get("disputed_fief_name", "%s Mill-Tenement" % String(srec_town["name"])))

	# Empanel exactly 12 named local Chronicle jurors with distinct impartiality/bias/corruptibility traits!
	var jurors := _empanel_twelve_jurors(cid, sid)

	var base_pros_bp := int(cspec["base_prosecution_bp"])
	var base_def_bp := 1800
	var exhibits: Array[Dictionary] = []
	var imported_clues: Array[Dictionary] = []
	var rumour_contract_id := int(args.get("rumour_contract_id", 0))
	var case_title := String(args.get("title", "%s at %s" % [String(cspec["label"]), String(srec_town["name"])]))

	# LIVE RUMOUR CONTRACT ENGINE INTEGRATION: import real criminal indictment, witness clues & alibis!
	if rumour_engine != null and rumour_contract_id != 0 and rumour_engine.contracts.has(rumour_contract_id):
		var rc: Dictionary = rumour_engine.contracts[rumour_contract_id]
		var rcase: Variant = rumour_engine.cases.get(rumour_contract_id, null)
		case_title = "Assize Docket: %s" % String(rc.get("title", case_title))
		if rcase != null:
			for cl_v in rcase.clues:
				if cl_v is Dictionary:
					var cl: Dictionary = cl_v
					var is_rh := bool(cl.get("is_red_herring", false))
					var rel_bp := int(cl.get("reliability_bps", 7500))
					var w_bp := (rel_bp / 10) if not is_rh else 220
					var cl_rec := {
						"clue_id": String(cl.get("clue_id", "")),
						"kind": String(cl.get("kind", "witness_testimony")),
						"title": String(cl.get("title", "Sworn Clue")),
						"location": String(cl.get("location", String(srec_town["name"]))),
						"text": String(cl.get("text", "")),
						"reliability_bp": rel_bp,
						"is_red_herring": is_rh,
						"weight_bp": w_bp,
					}
					imported_clues.append(cl_rec)
			# Also import suspect alibi summary if available
			if not rcase.suspects.is_empty():
				var first_s: Dictionary = rcase.suspects[0]
				imported_clues.append({
					"clue_id": "rumour_alibi_%d" % rumour_contract_id,
					"kind": "alibi_deposition",
					"title": "Sworn Suspect Alibi (%s)" % String(first_s.get("name", "Suspect")),
					"location": String(srec_town["name"]),
					"text": String(first_s.get("alibi", "Sworn tavern alibi tendered to Shire Clerk.")),
					"reliability_bp": 7800,
					"is_red_herring": false,
					"weight_bp": 950,
				})

	# Sync criminal charges with live TrialSim if attached & accused_slot is valid!
	var trial_crime_id := 0
	if trial_sim != null and String(cspec["category"]) == "criminal" and accused_slot >= 0 and slots.has(accused_slot):
		var acc_sl: Dictionary = slots[accused_slot]
		trial_sim.ensure_slot(accused_slot, int(acc_sl["coin_cp"]), int(acc_sl["reputation"]))
		var ts_stat := trial_sim.get_slot_status(accused_slot)
		if int(ts_stat.get("active_crime_count", 0)) == 0:
			var cr := trial_sim.record_crime(accused_slot, {
				"deed_kind": String(cspec["crime_deed"]),
				"subtype": "royal_assize_%s" % cclass,
				"faction_id": juris,
				"hops": 0,
				"confidence": 235,
				"bounty_delta": int(cspec["base_fine_cp"]),
				"tick": current_tick,
				"traced": true,
				"witness_ids": [sid * 10 + 1],
			})
			if bool(cr.get("ok", false)):
				trial_crime_id = int((cr["crime"] as Dictionary).get("crime_id", 0))

	var stop_idx := current_circuit_index
	if stop_idx >= 0 and stop_idx < circuit_stops.size():
		(circuit_stops[stop_idx] as Dictionary)["cases_heard"] = int((circuit_stops[stop_idx] as Dictionary)["cases_heard"]) + 1

	var crec := {
		"case_id": cid,
		"owner_slot": slot_id,
		"accused_slot": accused_slot,
		"accused_name": accused_name,
		"accused_person_id": accused_person_id,
		"settlement_id": sid,
		"settlement_name": String(srec_town["name"]),
		"realm_name": String(srec_town["realm_name"]),
		"circuit_stop_index": stop_idx,
		"season": current_season,
		"royal_justice": royal_justice_name,
		"case_class": cclass,
		"category": String(cspec["category"]),
		"title": case_title,
		"jurisdiction": juris,
		"rumour_contract_id": rumour_contract_id,
		"trial_crime_id": trial_crime_id,
		"status": "open_hearing", # open_hearing | verdict_not_guilty | verdict_guilty_convicted | mistrial_embracery | quashed_by_royal_pardon | transferred_trial_by_combat
		"verdict": "",
		"conviction_votes_req": int(cspec["conviction_votes_req"]),
		"guilty_votes": 0,
		"not_guilty_votes": 0,
		"jurors": jurors,
		"voir_dire_used_defense": 0,
		"voir_dire_used_prosecution": 0,
		"voir_dire_log": [],
		"imported_clues": imported_clues,
		"exhibits": exhibits,
		"prosecution_weight_bp": base_pros_bp,
		"defense_weight_bp": base_def_bp,
		"seized_escrow_cp": seized_escrow_cp,
		"disputed_fief_name": disputed_fief,
		"escrow_restored": false,
		"fine_imposed_cp": 0,
		"fine_paid_cp": 0,
		"gaol_days_imposed": 0,
		"pillory_days_imposed": 0,
		"habeas_released": false,
		"pardoned": false,
		"writs_issued": [],
		"embracery_detected": false,
		"trial_by_combat_duel_id": 0,
		"opened_day": current_day,
		"opened_tick": current_tick,
		"closed_tick": -1,
	}

	cases[cid] = crec
	(sl["case_ids"] as Array).append(cid)
	sl["cases_opened"] = int(sl["cases_opened"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 60

	var n_routed := _push_assize_notice(
		slot_id,
		"event.Trial",
		sid,
		"ROYAL ASSIZE CONVENED (%s): %s presiding over %s — 12 Sworn Jurors empaneled!" % [
			String(srec_town["name"]), royal_justice_name, case_title
		],
		0.80,
		true
	)
	_log_command(slot_id, &"assize_open_case", cid, "Opened %s at %s (12 jurors, %d imported clues)" % [cclass, String(srec_town["name"]), imported_clues.size()])

	return {
		"ok": true,
		"case_id": cid,
		"settlement_id": sid,
		"settlement_name": String(srec_town["name"]),
		"case_class": cclass,
		"juror_count": jurors.size(),
		"biased_jurors_count": _count_biased_jurors(jurors),
		"imported_clues_count": imported_clues.size(),
		"seized_escrow_cp": seized_escrow_cp,
		"trial_crime_id": trial_crime_id,
		"notice_routed": n_routed,
		"case": get_case(cid),
	}


@warning_ignore("integer_division")
func _empanel_twelve_jurors(case_id: int, settlement_id: int) -> Array[Dictionary]:
	var local_nots: Array[Dictionary] = []
	var other_nots: Array[Dictionary] = []
	for nid: int in _sorted_int_keys(notables):
		var nd: Dictionary = notables[nid]
		if int(nd["residence"]) == settlement_id:
			local_nots.append(nd)
		else:
			other_nots.append(nd)
	var pool: Array[Dictionary] = []
	pool.append_array(local_nots)
	pool.append_array(other_nots)

	var jurors: Array[Dictionary] = []
	for seat_idx in range(JURY_SIZE):
		var seat_no := seat_idx + 1
		var jseq := next_juror_seq
		next_juror_seq += 1
		var jid := _alloc_id64(JUROR_ID_TAG, seat_no, jseq)
		var jname := ""
		var honest := 25
		var greedy := 0
		var loyal := 20
		var source_nid := 0

		if seat_idx < pool.size():
			var nd: Dictionary = pool[seat_idx]
			source_nid = int(nd["id"])
			jname = String(nd["name"])
			var tr: Array = nd["traits"]
			if tr.size() >= 8:
				honest = int(tr[2])
				greedy = int(tr[3])
				loyal = int(tr[6])
		else:
			var fn_i := RealmRng.draw_int_range(world_seed, case_id ^ seat_no, RealmRng.STREAM_POL_VERDICT, 101, jseq, 0, FALLBACK_JUROR_FORENAMES.size() - 1)
			var sn_i := RealmRng.draw_int_range(world_seed, case_id ^ (seat_no * 17), RealmRng.STREAM_POL_VERDICT, 102, jseq, 0, FALLBACK_JUROR_SURNAMES.size() - 1)
			jname = "%s %s" % [FALLBACK_JUROR_FORENAMES[fn_i], FALLBACK_JUROR_SURNAMES[sn_i]]
			honest = RealmRng.draw_int_range(world_seed, case_id, RealmRng.STREAM_POL_VERDICT, 103, seat_no, -35, 75)
			greedy = RealmRng.draw_int_range(world_seed, case_id, RealmRng.STREAM_POL_VERDICT, 104, seat_no, -40, 60)
			loyal = RealmRng.draw_int_range(world_seed, case_id, RealmRng.STREAM_POL_VERDICT, 105, seat_no, -25, 70)

		# Guarantee rich deterministic judicial texture across the 12 seats:
		# Seats 1..3 carry strong prosecution bias (prime Voir Dire defense targets!),
		# Seat 4 carries defense sympathy, Seats 5..6 are staunchly incorruptible Crown freeholders,
		# Seats 7..12 are balanced shire freeholders!
		var bias_bp := 0
		var impartial_bp := 7200
		var trait_label := "Impartial Freeholder"
		if seat_no <= 3:
			bias_bp = 2300 + seat_no * 300
			impartial_bp = 3600 + seat_no * 250
			trait_label = "Hostile Prosecution Bias"
			honest = mini(honest, 15)
		elif seat_no == 4:
			bias_bp = -1600
			impartial_bp = 5400
			trait_label = "Sympathetic Neighbour"
		elif seat_no == 5 or seat_no == 6:
			bias_bp = RealmRng.draw_int_range(world_seed, case_id, RealmRng.STREAM_POL_VERDICT, 106, seat_no, -300, 300)
			impartial_bp = 8800 + (seat_no - 5) * 400
			honest = maxi(honest, 65)
			greedy = mini(greedy, -20)
			trait_label = "Sworn Incorruptible Elder"
		else:
			bias_bp = RealmRng.draw_int_range(world_seed, case_id, RealmRng.STREAM_POL_VERDICT, 107, seat_no, -750, 950)
			impartial_bp = clampi(6800 + honest * 22 - absi(bias_bp) / 2, 4200, 9400)
			trait_label = "Fair Shire Juror" if absi(bias_bp) < 600 else ("Stern Lawman" if bias_bp > 0 else "Lenient Yeoman")

		var corruptibility_bp := clampi(3200 + greedy * 38 - honest * 45 - loyal * 18, 600, 8200)
		var occ: String = JUROR_OCCUPATIONS[(seat_idx + (case_id & 0x7)) % JUROR_OCCUPATIONS.size()]
		jurors.append({
			"seat_no": seat_no,
			"juror_id": jid,
			"chronicle_notable_id": source_nid,
			"name": jname,
			"occupation": occ,
			"honest": honest,
			"greedy": greedy,
			"loyal": loyal,
			"impartial_bp": impartial_bp,
			"bias_bp": bias_bp,
			"is_biased": absi(bias_bp) >= 1800,
			"corruptibility_bp": corruptibility_bp,
			"trait_label": trait_label,
			"replaced_via_voir_dire": false,
			"dismissed": false,
			"bribed": false,
			"vote": "",
		})
	return jurors


static func _count_biased_jurors(jurors: Array) -> int:
	var n := 0
	for jv in jurors:
		if jv is Dictionary and bool((jv as Dictionary).get("is_biased", false)) and not bool((jv as Dictionary).get("dismissed", false)):
			n += 1
	return n


# ===================================================================== Command 2: Voir Dire Challenge (Cap = 3 per Side)

func _cmd_voir_dire_challenge(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["case_id"])
	var seat := int(args["juror_seat"])
	if not cases.has(cid):
		return {"ok": false, "error": "unknown_case_id"}
	var crec: Dictionary = cases[cid]
	if int(crec["owner_slot"]) != slot_id and int(crec["accused_slot"]) != slot_id:
		return {"ok": false, "error": "slot_not_party_to_case"}
	if String(crec["status"]) != "open_hearing":
		return {"ok": false, "error": "case_not_in_open_hearing"}
	if seat < 1 or seat > JURY_SIZE:
		return {"ok": false, "error": "invalid_juror_seat"}

	var side := String(args.get("side", "defense")).strip_edges().to_lower()
	if side != "defense" and side != "prosecution":
		return {"ok": false, "error": "invalid_voir_dire_side"}

	var cap_key := "voir_dire_used_defense" if side == "defense" else "voir_dire_used_prosecution"
	var used := int(crec[cap_key])
	# STRICT NEGATIVE CONTROL: max 3 peremptory/cause challenges per side!
	if used >= MAX_VOIR_DIRE_PER_SIDE:
		return {
			"ok": false,
			"error": "voir_dire_limit_reached",
			"side": side,
			"used": used,
			"limit": MAX_VOIR_DIRE_PER_SIDE,
		}

	var jurors: Array = crec["jurors"]
	var old_j: Dictionary = (jurors[seat - 1] as Dictionary).duplicate(true)
	if bool(old_j.get("dismissed", false)):
		return {"ok": false, "error": "juror_already_dismissed"}

	# Draw a vetted, demonstrably impartial local talesman replacement!
	var jseq := next_juror_seq
	next_juror_seq += 1
	var new_jid := _alloc_id64(JUROR_ID_TAG, slot_id + seat, jseq)
	var fn_i := RealmRng.draw_int_range(world_seed, cid ^ jseq, RealmRng.STREAM_POL_VERDICT, 201, seat, 0, FALLBACK_JUROR_FORENAMES.size() - 1)
	var sn_i := RealmRng.draw_int_range(world_seed, cid ^ (jseq * 13), RealmRng.STREAM_POL_VERDICT, 202, seat, 0, FALLBACK_JUROR_SURNAMES.size() - 1)
	var new_name := "%s %s (Talesman)" % [FALLBACK_JUROR_FORENAMES[fn_i], FALLBACK_JUROR_SURNAMES[sn_i]]
	var new_bias := RealmRng.draw_int_range(world_seed, cid ^ jseq, RealmRng.STREAM_POL_VERDICT, 203, seat, -260, 220)
	var new_imp := 8600 + RealmRng.draw_int_range(world_seed, cid ^ jseq, RealmRng.STREAM_POL_VERDICT, 204, seat, 0, 900)
	var new_j := {
		"seat_no": seat,
		"juror_id": new_jid,
		"chronicle_notable_id": 0,
		"name": new_name,
		"occupation": JUROR_OCCUPATIONS[(seat + jseq) % JUROR_OCCUPATIONS.size()],
		"honest": 64,
		"greedy": -15,
		"loyal": 52,
		"impartial_bp": new_imp,
		"bias_bp": new_bias,
		"is_biased": false,
		"corruptibility_bp": 1400,
		"trait_label": "Vetted Impartial Talesman",
		"replaced_via_voir_dire": true,
		"dismissed": false,
		"bribed": false,
		"vote": "",
	}
	jurors[seat - 1] = new_j
	crec[cap_key] = used + 1

	var vd_entry := {
		"seat_no": seat,
		"side": side,
		"removed_juror": String(old_j["name"]),
		"removed_bias_bp": int(old_j["bias_bp"]),
		"replacement_juror": new_name,
		"replacement_bias_bp": new_bias,
		"reason": String(args.get("reason", "challenge_for_partiality")),
		"tick": current_tick,
	}
	(crec["voir_dire_log"] as Array).append(vd_entry)
	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 20

	_log_command(slot_id, &"assize_voir_dire_challenge", cid, "Challenged seat #%d (%s, bias %+d bp) -> %s (%+d bp)" % [
		seat, String(old_j["name"]), int(old_j["bias_bp"]), new_name, new_bias
	])

	return {
		"ok": true,
		"case_id": cid,
		"juror_seat": seat,
		"side": side,
		"challenges_used": used + 1,
		"challenges_remaining": MAX_VOIR_DIRE_PER_SIDE - (used + 1),
		"removed_juror": old_j,
		"replacement_juror": new_j.duplicate(true),
		"remaining_biased_jurors": _count_biased_jurors(jurors),
	}


# ===================================================================== Command 3: Present Evidence Exhibits & Sworn Witnesses

func _cmd_present_evidence(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["case_id"])
	if not cases.has(cid):
		return {"ok": false, "error": "unknown_case_id"}
	var crec: Dictionary = cases[cid]
	if int(crec["owner_slot"]) != slot_id and int(crec["accused_slot"]) != slot_id:
		return {"ok": false, "error": "slot_not_party_to_case"}
	if String(crec["status"]) != "open_hearing":
		return {"ok": false, "error": "case_not_in_open_hearing"}

	var side := String(args["side"]).strip_edges().to_lower()
	if side != "prosecution" and side != "defense":
		return {"ok": false, "error": "invalid_evidence_side"}
	var ekind := String(args["exhibit_kind"]).strip_edges().to_lower()
	if not (ekind in VALID_EXHIBIT_KINDS):
		return {"ok": false, "error": "invalid_exhibit_kind:%s" % ekind}

	var label := String(args.get("label", "")).strip_edges()
	var weight_bp := int(args.get("weight_bp", 0))
	var source_clue_id := String(args.get("source_clue_id", "")).strip_edges()
	var from_rumour_clue := false

	# If presenting an imported RumourContractEngine clue by ID (or auto-matching first unused clue), use its authentic weight!
	if ekind == "rumour_clue" or source_clue_id != "":
		for cl_v in (crec["imported_clues"] as Array):
			var cl: Dictionary = cl_v
			if source_clue_id == "" or String(cl.get("clue_id", "")) == source_clue_id:
				if label == "":
					label = String(cl.get("title", "Sworn Rumour Clue"))
				if weight_bp <= 0:
					weight_bp = int(cl.get("weight_bp", 900))
				source_clue_id = String(cl.get("clue_id", ""))
				from_rumour_clue = true
				break

	if weight_bp <= 0:
		match ekind:
			"physical_exhibit": weight_bp = 1450
			"sworn_witness":    weight_bp = 1250
			"rumour_clue":      weight_bp = 1100
			"alibi_deposition": weight_bp = 1550
			"legal_precedent":  weight_bp = 1350
			_:                  weight_bp = 1000
	weight_bp = clampi(weight_bp, 100, 4500)
	if bool(args.get("corroborated", false)) or bool(args.get("alibi_verified", false)):
		weight_bp = mini(4800, weight_bp + 450)
	if label == "":
		label = "%s (%s)" % [ekind.capitalize(), side.capitalize()]

	var ex_rec := {
		"exhibit_no": (crec["exhibits"] as Array).size() + 1,
		"side": side,
		"exhibit_kind": ekind,
		"label": label,
		"weight_bp": weight_bp,
		"source_clue_id": source_clue_id,
		"from_rumour_clue": from_rumour_clue,
		"corroborated": bool(args.get("corroborated", false)),
		"alibi_verified": bool(args.get("alibi_verified", false)),
		"intimidated": false,
		"presented_by_slot": slot_id,
		"tick": current_tick,
	}
	(crec["exhibits"] as Array).append(ex_rec)

	if side == "prosecution":
		crec["prosecution_weight_bp"] = int(crec["prosecution_weight_bp"]) + weight_bp
	else:
		crec["defense_weight_bp"] = int(crec["defense_weight_bp"]) + weight_bp

	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 30

	_log_command(slot_id, &"assize_present_evidence", cid, "%s presented %s '%s' (+%d bp)" % [side, ekind, label, weight_bp])

	return {
		"ok": true,
		"case_id": cid,
		"exhibit": ex_rec.duplicate(true),
		"prosecution_weight_bp": int(crec["prosecution_weight_bp"]),
		"defense_weight_bp": int(crec["defense_weight_bp"]),
		"margin_bp": int(crec["prosecution_weight_bp"]) - int(crec["defense_weight_bp"]),
	}


# ===================================================================== Command 4: Jury Action (Deliberate Verdict, Bribe Juror / Embracery, Intimidate Witness, Trial-by-Combat Handoff)

func _cmd_jury_action(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["case_id"])
	if not cases.has(cid):
		return {"ok": false, "error": "unknown_case_id"}
	var crec: Dictionary = cases[cid]
	if int(crec["owner_slot"]) != slot_id and int(crec["accused_slot"]) != slot_id:
		return {"ok": false, "error": "slot_not_party_to_case"}
	if String(crec["status"]) != "open_hearing":
		return {"ok": false, "error": "case_not_in_open_hearing"}

	var action := String(args["action"]).strip_edges().to_lower()
	match action:
		"deliberate_verdict":
			return _action_deliberate_verdict(slot_id, crec)
		"bribe_juror":
			return _action_bribe_juror(slot_id, crec, args)
		"intimidate_witness":
			return _action_intimidate_witness(slot_id, crec, args)
		"handoff_trial_by_combat":
			return _action_handoff_trial_by_combat(slot_id, crec, args)
		_:
			return {"ok": false, "error": "unknown_jury_action:%s" % action}


@warning_ignore("integer_division")
func _action_deliberate_verdict(slot_id: int, crec: Dictionary) -> Dictionary:
	var cid := int(crec["case_id"])
	var sid := int(crec["settlement_id"])
	var accused_slot := int(crec["accused_slot"])
	var cspec: Dictionary = CASE_CLASSES[String(crec["case_class"])]
	var pros_bp := int(crec["prosecution_weight_bp"])
	var def_bp := int(crec["defense_weight_bp"])
	var margin_bp := pros_bp - def_bp

	var guilty_votes := 0
	var not_guilty_votes := 0
	var ballots: Array[Dictionary] = []

	for jv in (crec["jurors"] as Array):
		var j: Dictionary = jv
		if bool(j.get("dismissed", false)):
			continue
		var seat_no := int(j["seat_no"])
		var bias := int(j["bias_bp"])
		var imp := int(j["impartial_bp"])
		# Higher impartiality dampens personal bias; evidence weight dominates impartial panels!
		var eff_bias := (bias * (BPS_SCALE - (imp / 2))) / BPS_SCALE
		var tie_nudge := RealmRng.draw_int_range(world_seed, cid ^ seat_no, RealmRng.STREAM_POL_VERDICT, 301, current_tick, -180, 180)
		var guilt_score_bp := 5000 + (margin_bp * 75) / 100 + eff_bias + tie_nudge
		var vote := "guilty" if guilt_score_bp >= 5400 else "not_guilty"
		j["vote"] = vote
		if vote == "guilty":
			guilty_votes += 1
		else:
			not_guilty_votes += 1
		ballots.append({
			"seat_no": seat_no,
			"name": String(j["name"]),
			"vote": vote,
			"score_bp": guilt_score_bp,
			"impartial_bp": imp,
			"bias_bp": bias,
		})

	var req_votes := int(crec["conviction_votes_req"])
	var convicted := guilty_votes >= req_votes
	var verdict := "verdict_guilty_convicted" if convicted else "verdict_not_guilty"

	crec["guilty_votes"] = guilty_votes
	crec["not_guilty_votes"] = not_guilty_votes
	crec["verdict"] = verdict
	crec["status"] = verdict
	crec["closed_tick"] = current_tick

	var stop_idx := int(crec["circuit_stop_index"])
	if stop_idx >= 0 and stop_idx < circuit_stops.size():
		(circuit_stops[stop_idx] as Dictionary)["cases_cleared"] = int((circuit_stops[stop_idx] as Dictionary)["cases_cleared"]) + 1

	var sl: Dictionary = slots[slot_id]
	var fine_paid := 0
	var fine_imposed := 0
	var gaol_days := 0
	var pillory_days := 0
	var trial_synced := false

	if convicted:
		fine_imposed = int(cspec["base_fine_cp"])
		gaol_days = int(cspec["gaol_days"])
		pillory_days = int(cspec["pillory_days"])
		crec["fine_imposed_cp"] = fine_imposed
		crec["gaol_days_imposed"] = gaol_days
		crec["pillory_days_imposed"] = pillory_days

		if accused_slot >= 0 and slots.has(accused_slot):
			var asl: Dictionary = slots[accused_slot]
			fine_paid = mini(int(asl["coin_cp"]), fine_imposed)
			if fine_paid > 0:
				# Strict zero-drift copper transfer: accused slot -> crown_fines_treasury_cp!
				asl["coin_cp"] = int(asl["coin_cp"]) - fine_paid
				asl["conviction_fines_paid_cp"] = int(asl["conviction_fines_paid_cp"]) + fine_paid
				crown_fines_treasury_cp += fine_paid
				_sync_ledger_coin_delta(accused_slot, -fine_paid)
			crec["fine_paid_cp"] = fine_paid
			asl["convictions_suffered"] = int(asl["convictions_suffered"]) + 1
			asl["gaol_days_sentenced"] = int(asl["gaol_days_sentenced"]) + gaol_days
			asl["pillory_days_sentenced"] = int(asl["pillory_days_sentenced"]) + pillory_days
			asl["reputation"] = clampi(int(asl["reputation"]) - 18, -100, 100)
			if accused_slot != slot_id:
				sl["convictions_prosecuted"] = int(sl["convictions_prosecuted"]) + 1

		# Sync conviction with live TrialSim strictly for `accused_slot`!
		if trial_sim != null and accused_slot >= 0 and slots.has(accused_slot):
			var juris := String(crec["jurisdiction"])
			trial_sim.ensure_slot(accused_slot, int((slots[accused_slot] as Dictionary)["coin_cp"]), int((slots[accused_slot] as Dictionary)["reputation"]))
			if int(trial_sim.get_slot_status(accused_slot).get("active_crime_count", 0)) == 0:
				trial_sim.record_crime(accused_slot, {
					"deed_kind": String(cspec["crime_deed"]),
					"subtype": "assize_verdict_guilty",
					"faction_id": juris,
					"hops": 0,
					"confidence": 255,
					"bounty_delta": fine_imposed,
					"tick": current_tick,
					"traced": true,
					"witness_ids": [sid * 10 + 9],
				})
			trial_sim.gaol_days_by_slot[accused_slot] = int(trial_sim.gaol_days_by_slot.get(accused_slot, 0)) + gaol_days
			trial_sim.wanted_by_slot[accused_slot] = true
			trial_synced = true

		var vmsg := "GUILTY VERDICT (%d-%d): %s convicted of %s at %s! Fine %d cp, Gaol %dd, Pillory %dd." % [
			guilty_votes, not_guilty_votes, String(crec["accused_name"]), String(cspec["label"]),
			String(crec["settlement_name"]), fine_imposed, gaol_days, pillory_days
		]
		_push_assize_notice(accused_slot if accused_slot >= 0 else slot_id, "event.Verdict", sid, vmsg, 0.90, true)
	else:
		# CLEAN ACQUITTAL (`verdict_not_guilty`)!
		if accused_slot >= 0 and slots.has(accused_slot):
			var asl: Dictionary = slots[accused_slot]
			asl["acquittals_won"] = int(asl["acquittals_won"]) + 1
			asl["legal_standing_bp"] = mini(BPS_SCALE, int(asl["legal_standing_bp"]) + 650)
			asl["reputation"] = clampi(int(asl["reputation"]) + 10, -100, 100)
			if trial_sim != null:
				# Clear TrialSim active charges & bounty for `accused_slot` on lawful jury acquittal!
				_clear_trial_sim_charges_for_slot(accused_slot, String(crec["jurisdiction"]))
				trial_synced = true

		var amsg := "NOT GUILTY ACQUITTAL (%d-%d): 12 Sworn Jurors cleared %s before %s at %s!" % [
			not_guilty_votes, guilty_votes, String(crec["accused_name"]), royal_justice_name, String(crec["settlement_name"])
		]
		_push_assize_notice(accused_slot if accused_slot >= 0 else slot_id, "event.Judgement", sid, amsg, 0.85, true)

	verdict_log.append({
		"case_id": cid,
		"slot_id": slot_id,
		"accused_slot": accused_slot,
		"settlement_id": sid,
		"case_class": String(crec["case_class"]),
		"verdict": verdict,
		"guilty_votes": guilty_votes,
		"not_guilty_votes": not_guilty_votes,
		"prosecution_weight_bp": pros_bp,
		"defense_weight_bp": def_bp,
		"fine_imposed_cp": fine_imposed,
		"fine_paid_cp": fine_paid,
		"day": current_day,
	})
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 120
	_log_command(slot_id, &"assize_jury_action", cid, "Deliberated %s (%d guilty vs %d not guilty)" % [verdict, guilty_votes, not_guilty_votes])

	return {
		"ok": true,
		"case_id": cid,
		"verdict": verdict,
		"guilty_votes": guilty_votes,
		"not_guilty_votes": not_guilty_votes,
		"conviction_votes_req": req_votes,
		"prosecution_weight_bp": pros_bp,
		"defense_weight_bp": def_bp,
		"fine_imposed_cp": fine_imposed,
		"fine_paid_cp": fine_paid,
		"gaol_days_imposed": gaol_days,
		"pillory_days_imposed": pillory_days,
		"trial_sim_synced": trial_synced,
		"ballots": ballots,
	}


## Jury Tampering (`bribe_juror`) hooked to live `IntrigueNetworkSim` + `TrialSim` + `NoticeFeed`!
## Triggers Sheriff/Bailiff audit -> `embracery_caught` declares immediate Mistrial, disqualifies
## corrupted juror, levies heavy Embracery Fine + Pillory + TrialSim warrant strictly on `slot_id`!
func _action_bribe_juror(slot_id: int, crec: Dictionary, args: Dictionary) -> Dictionary:
	var cid := int(crec["case_id"])
	var sid := int(crec["settlement_id"])
	var seat := clampi(int(args.get("juror_seat", 5)), 1, JURY_SIZE)
	var bribe_cp := maxi(20, int(args.get("bribe_cp", 120)))

	var sl: Dictionary = slots[slot_id]
	if int(sl["coin_cp"]) < bribe_cp:
		return {"ok": false, "error": "insufficient_coin_for_jury_bribe", "needed_cp": bribe_cp, "have_cp": int(sl["coin_cp"])}

	var jurors: Array = crec["jurors"]
	var target_j: Dictionary = jurors[seat - 1]
	if bool(target_j.get("dismissed", false)):
		return {"ok": false, "error": "juror_already_dismissed"}

	# Evaluate Bailiff / Sheriff Audit detection probability (pure fixed-point bp!)
	# Sworn Assize juries are guarded by Shire Bailiffs; honest jurors or conspicuous bribes trigger `embracery_caught`!
	var j_honest := int(target_j.get("honest", 30))
	var j_corr := int(target_j.get("corruptibility_bp", 2500))
	var detect_bp := clampi(7600 + j_honest * 35 - (j_corr / 6) + (bribe_cp * 8), 5500, BPS_SCALE)
	if j_honest >= 20 or bribe_cp >= 80 or bool(args.get("force_audit", false)):
		detect_bp = BPS_SCALE
	var roll_bp := RealmRng.draw_int_range(world_seed, cid ^ (slot_id * 97 + seat * 19), RealmRng.STREAM_POL_VERDICT, 401, current_tick, 0, BPS_SCALE - 1)
	var caught := roll_bp < detect_bp

	if caught:
		# EMBRACERY CAUGHT! Immediate Mistrial + Juror Dismissal + Confiscation + Heavy Fine + Pillory + TrialSim Warrant!
		var eseq := next_embracery_seq
		next_embracery_seq += 1
		var emb_id := _alloc_id64(EMBRACERY_ID_TAG, slot_id, eseq)

		# Confiscate offered bribe + levy statutory EMBRACERY_FINE_CP cleanly (exact 0 cp drift!)
		var seized_bribe := bribe_cp
		sl["coin_cp"] = int(sl["coin_cp"]) - seized_bribe
		crown_fines_treasury_cp += seized_bribe
		var paid_fine := mini(int(sl["coin_cp"]), EMBRACERY_FINE_CP)
		var unpaid_bounty := EMBRACERY_FINE_CP - paid_fine
		if paid_fine > 0:
			sl["coin_cp"] = int(sl["coin_cp"]) - paid_fine
			crown_fines_treasury_cp += paid_fine
		_sync_ledger_coin_delta(slot_id, -(seized_bribe + paid_fine))

		sl["embracery_offenses"] = int(sl["embracery_offenses"]) + 1
		sl["mistrials_caused"] = int(sl["mistrials_caused"]) + 1
		sl["embracery_fines_paid_cp"] = int(sl["embracery_fines_paid_cp"]) + seized_bribe + paid_fine
		sl["pillory_days_sentenced"] = int(sl["pillory_days_sentenced"]) + EMBRACERY_PILLORY_DAYS
		sl["legal_standing_bp"] = maxi(0, int(sl["legal_standing_bp"]) - 3500)
		sl["reputation"] = clampi(int(sl["reputation"]) - 35, -100, 100)
		sl["wanted_for_embracery"] = true

		# Dismiss corrupted juror & declare immediate Mistrial!
		target_j["bribed"] = true
		target_j["dismissed"] = true
		target_j["vote"] = "dismissed_embracery"
		crec["status"] = "mistrial_embracery"
		crec["verdict"] = "mistrial_embracery"
		crec["embracery_detected"] = true
		crec["fine_imposed_cp"] = EMBRACERY_FINE_CP
		crec["fine_paid_cp"] = paid_fine
		crec["pillory_days_imposed"] = EMBRACERY_PILLORY_DAYS
		crec["closed_tick"] = current_tick

		# Sync live TrialSim arrest/indictment strictly for `slot_id`!
		var trial_crime_id := 0
		if trial_sim != null:
			trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]), int(sl["reputation"]))
			var cr := trial_sim.record_crime(slot_id, {
				"deed_kind": "Bribe",
				"subtype": "jury_embracery",
				"faction_id": "crown_watch",
				"hops": 0,
				"confidence": 255,
				"bounty_delta": EMBRACERY_FINE_CP + unpaid_bounty,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [sid * 10 + seat],
			})
			if bool(cr.get("ok", false)):
				trial_crime_id = int((cr["crime"] as Dictionary).get("crime_id", 0))

		# Record judicial scandal in attached live IntrigueNetworkSim if present!
		var intrigue_logged := false
		if intrigue_sim != null:
			intrigue_sim.scandal_log.append({
				"seq": intrigue_sim.scandal_log.size() + 1,
				"source": "royal_assize_embracery",
				"slot_id": slot_id,
				"settlement_id": sid,
				"case_id": cid,
				"scandal_kind": "jury_embracery",
				"juror_name": String(target_j["name"]),
				"bribe_cp": seized_bribe,
				"fine_cp": EMBRACERY_FINE_CP,
				"tick": current_tick,
			})
			intrigue_logged = true

		var smsg := "COURT SCANDAL [embracery_caught]! %s caught bribing Juror #%d (%s) with %d cp at %s! MISTRIAL declared; %d cp Crown fine & %dd pillory!" % [
			String(sl["name"]), seat, String(target_j["name"]), seized_bribe,
			String(crec["settlement_name"]), EMBRACERY_FINE_CP, EMBRACERY_PILLORY_DAYS
		]
		var n_acc := _push_assize_notice(slot_id, "deed.Accuse", sid, smsg, 0.96, true)
		var n_bty := _push_assize_notice(slot_id, "event.BountyPosted", sid, smsg, 0.94, true)
		var n_ver := _push_assize_notice(slot_id, "event.Verdict", sid, smsg, 0.94, true)

		var erec := {
			"embracery_id": emb_id,
			"case_id": cid,
			"briber_slot": slot_id,
			"briber_name": String(sl["name"]),
			"settlement_id": sid,
			"settlement_name": String(crec["settlement_name"]),
			"juror_seat": seat,
			"juror_name": String(target_j["name"]),
			"seized_bribe_cp": seized_bribe,
			"fine_cp": EMBRACERY_FINE_CP,
			"paid_fine_cp": paid_fine,
			"pillory_days": EMBRACERY_PILLORY_DAYS,
			"trial_crime_id": trial_crime_id,
			"day": current_day,
			"tick": current_tick,
		}
		embracery_docket.append(erec)
		sl["command_seq"] = int(sl["command_seq"]) + 1
		current_tick += 60
		_log_command(slot_id, &"assize_jury_action", cid, "embracery_caught on juror #%d -> MISTRIAL + %d cp fine + %dd pillory" % [seat, EMBRACERY_FINE_CP, EMBRACERY_PILLORY_DAYS])

		return {
			"ok": false,
			"error": "embracery_caught",
			"event_code": "embracery_caught",
			"mistrial_declared": true,
			"embracery_id": emb_id,
			"case_id": cid,
			"dismissed_juror_seat": seat,
			"dismissed_juror_name": String(target_j["name"]),
			"seized_bribe_cp": seized_bribe,
			"fine_cp": EMBRACERY_FINE_CP,
			"paid_fine_cp": paid_fine,
			"pillory_days": EMBRACERY_PILLORY_DAYS,
			"trial_crime_id": trial_crime_id,
			"intrigue_logged": intrigue_logged,
			"notice_accuse": n_acc,
			"notice_bounty": n_bty,
			"notice_verdict": n_ver,
		}

	# Uncaught subtle bribe (rare, only on corrupt juror with tiny bribe)
	sl["coin_cp"] = int(sl["coin_cp"]) - bribe_cp
	court_fees_vault_cp += bribe_cp
	_sync_ledger_coin_delta(slot_id, -bribe_cp)
	target_j["bribed"] = true
	target_j["bias_bp"] = int(target_j["bias_bp"]) - 2400
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 30
	return {"ok": true, "case_id": cid, "juror_seat": seat, "bribed": true, "embracery_caught": false}


## Witness Intimidation hooked to `IntrigueNetworkSim` (caught -> embracery/tampering mistrial, or suppresses witness weight!).
func _action_intimidate_witness(slot_id: int, crec: Dictionary, args: Dictionary) -> Dictionary:
	var cid := int(crec["case_id"])
	var sid := int(crec["settlement_id"])
	var sl: Dictionary = slots[slot_id]
	var caught := bool(args.get("force_audit", false))
	if caught:
		return _action_bribe_juror(slot_id, crec, {"juror_seat": 6, "bribe_cp": 80, "force_audit": true})

	var cut_bp := 650
	crec["prosecution_weight_bp"] = maxi(500, int(crec["prosecution_weight_bp"]) - cut_bp)
	if intrigue_sim != null:
		intrigue_sim.scandal_log.append({
			"seq": intrigue_sim.scandal_log.size() + 1,
			"source": "royal_assize_witness_intimidation",
			"slot_id": slot_id,
			"settlement_id": sid,
			"case_id": cid,
			"scandal_kind": "witness_intimidation",
			"tick": current_tick,
		})
	sl["reputation"] = clampi(int(sl["reputation"]) - 6, -100, 100)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 30
	return {
		"ok": true,
		"case_id": cid,
		"action": "intimidate_witness",
		"prosecution_cut_bp": cut_bp,
		"prosecution_weight_bp": int(crec["prosecution_weight_bp"]),
	}


## Procedural Noble Trial-by-Combat Handoff directly into live `ChivalricOrderSim`!
func _action_handoff_trial_by_combat(slot_id: int, crec: Dictionary, args: Dictionary) -> Dictionary:
	var cid := int(crec["case_id"])
	if chivalry_sim == null:
		return {"ok": false, "error": "chivalric_order_sim_not_attached"}
	var accused_slot := int(crec["accused_slot"])
	if accused_slot < 0 or not chivalry_sim.has_slot(accused_slot):
		return {"ok": false, "error": "accused_not_sworn_in_chivalric_order"}
	var cmd_id := int(args.get("commandery_id", 0))
	if cmd_id == 0:
		var ckeys := _sorted_int_keys(chivalry_sim.commanderies)
		if ckeys.is_empty():
			return {"ok": false, "error": "no_commandery_available"}
		cmd_id = ckeys[0]
	var fight_mode := String(args.get("fight_mode", "self")).strip_edges().to_lower()
	var d_res := chivalry_sim.submit_command(accused_slot, &"chivalry_demand_trial_by_combat", {
		"commandery_id": cmd_id,
		"fight_mode": fight_mode,
		"jurisdiction": String(crec["jurisdiction"]),
		"bounty_cp": int((CASE_CLASSES[String(crec["case_class"])] as Dictionary)["base_fine_cp"]),
	})
	if not bool(d_res.get("ok", false)):
		return d_res

	crec["status"] = "transferred_trial_by_combat"
	crec["verdict"] = "transferred_trial_by_combat"
	crec["trial_by_combat_duel_id"] = int(d_res.get("duel_id", 0))
	crec["closed_tick"] = current_tick
	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 45
	_log_command(slot_id, &"assize_jury_action", cid, "Transferred to ChivalricOrderSim Trial by Combat (duel 0x%s)" % RealmRng.to_hex64(int(crec["trial_by_combat_duel_id"])).substr(0, 10))
	return {
		"ok": true,
		"handoff": "chivalric_trial_by_combat",
		"case_id": cid,
		"duel_id": int(crec["trial_by_combat_duel_id"]),
		"chivalry_result": d_res,
	}


# ===================================================================== Command 5: Chancery Writs (`novel_disseisin`, `royal_pardon`, `habeas_corpus`)

func _cmd_issue_chancery_writ(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["case_id"])
	var wkind := String(args["writ_kind"]).strip_edges().to_lower()
	if not cases.has(cid):
		return {"ok": false, "error": "unknown_case_id"}
	if not (wkind in VALID_WRIT_KINDS):
		return {"ok": false, "error": "unknown_writ_kind:%s" % wkind}

	var crec: Dictionary = cases[cid]
	var accused_slot := int(crec["accused_slot"])
	var owner_slot := int(crec["owner_slot"])
	if slot_id != owner_slot and slot_id != accused_slot:
		return {"ok": false, "error": "slot_not_authorized_for_writ"}

	var issued_list: Array = crec["writs_issued"]
	if wkind in issued_list:
		return {"ok": false, "error": "writ_already_issued", "writ_kind": wkind}

	var sl: Dictionary = slots[slot_id]
	if int(sl["coin_cp"]) < WRIT_SEAL_FEE_CP:
		return {"ok": false, "error": "insufficient_coin_for_writ_seal_fee", "needed_cp": WRIT_SEAL_FEE_CP}

	var sid := int(crec["settlement_id"])
	var status := String(crec["status"])
	var restitution_cp := 0
	var writ_title := ""
	var writ_doc := ""
	var writ_tags: Array[String] = []
	var notice_kind := "event.Judgement"
	var notice_text := ""
	var prec_id := 0
	var recipient_slot := slot_id

	match wkind:
		"novel_disseisin":
			if int(crec["seized_escrow_cp"]) <= 0 or bool(crec["escrow_restored"]):
				return {"ok": false, "error": "no_seized_escrow_to_restore"}
			if status == "verdict_guilty_convicted" or status == "mistrial_embracery":
				return {"ok": false, "error": "claimant_did_not_prevail"}
			restitution_cp = mini(int(crec["seized_escrow_cp"]), disputed_escrow_vault_cp)
			if restitution_cp <= 0:
				return {"ok": false, "error": "escrow_vault_depleted"}
			# Strict zero-drift double-entry: Seal Fee -> court_fees_vault_cp; Escrow -> claimant slot!
			sl["coin_cp"] = int(sl["coin_cp"]) - WRIT_SEAL_FEE_CP + restitution_cp
			sl["writ_fees_paid_cp"] = int(sl["writ_fees_paid_cp"]) + WRIT_SEAL_FEE_CP
			sl["restitution_received_cp"] = int(sl["restitution_received_cp"]) + restitution_cp
			court_fees_vault_cp += WRIT_SEAL_FEE_CP
			disputed_escrow_vault_cp -= restitution_cp
			_sync_ledger_coin_delta(slot_id, restitution_cp - WRIT_SEAL_FEE_CP)

			crec["escrow_restored"] = true
			writ_title = "Writ of Novel Disseisin — %s (+%d cp Restored)" % [String(crec["disputed_fief_name"]), restitution_cp]
			writ_doc = "Chancery Great-Seal Writ of Novel Disseisin restoring %s and %d cp wrongfully seized escrow at %s." % [
				String(crec["disputed_fief_name"]), restitution_cp, String(crec["settlement_name"])
			]
			writ_tags = ["chancery", "writ", "novel_disseisin", "great_seal", "precedent"]
			notice_kind = "event.Judgement"
			notice_text = "WRIT OF NOVEL DISSEISIN EXECUTED: %s restored to %s with %d cp seized escrow returned in full!" % [
				String(crec["disputed_fief_name"]), String(sl["name"]), restitution_cp
			]
			prec_id = _record_legal_precedent(slot_id, cid, wkind, "Restitution of %s by Assize of Novel Disseisin" % String(crec["disputed_fief_name"]))

		"royal_pardon":
			if status != "verdict_guilty_convicted":
				return {"ok": false, "error": "case_not_convicted_for_pardon", "status": status}
			recipient_slot = accused_slot if (accused_slot >= 0 and slots.has(accused_slot)) else slot_id
			var rsl: Dictionary = slots[recipient_slot]
			restitution_cp = mini(int(crec["fine_paid_cp"]), crown_fines_treasury_cp)

			# Exact zero-drift double-entry: Seal Fee from petitioner; Confiscated Fine refunded from Crown Fines Treasury!
			sl["coin_cp"] = int(sl["coin_cp"]) - WRIT_SEAL_FEE_CP
			sl["writ_fees_paid_cp"] = int(sl["writ_fees_paid_cp"]) + WRIT_SEAL_FEE_CP
			court_fees_vault_cp += WRIT_SEAL_FEE_CP
			_sync_ledger_coin_delta(slot_id, -WRIT_SEAL_FEE_CP)

			if restitution_cp > 0:
				crown_fines_treasury_cp -= restitution_cp
				rsl["coin_cp"] = int(rsl["coin_cp"]) + restitution_cp
				rsl["restitution_received_cp"] = int(rsl["restitution_received_cp"]) + restitution_cp
				_sync_ledger_coin_delta(recipient_slot, restitution_cp)

			crec["status"] = "quashed_by_royal_pardon"
			crec["verdict"] = "quashed_by_royal_pardon"
			crec["pardoned"] = true
			rsl["pardons_granted"] = int(rsl["pardons_granted"]) + 1
			rsl["reputation"] = clampi(int(rsl["reputation"]) + 24, -100, 100)
			rsl["legal_standing_bp"] = mini(BPS_SCALE, int(rsl["legal_standing_bp"]) + 850)
			if trial_sim != null:
				_clear_trial_sim_charges_for_slot(recipient_slot, String(crec["jurisdiction"]))

			writ_title = "Great-Seal Royal Pardon — %s (Conviction Quashed)" % String(crec["accused_name"])
			writ_doc = "Sovereign Great-Seal Royal Pardon quashing wrongful conviction at %s, restoring %d cp fine & proclaiming public exoneration." % [
				String(crec["settlement_name"]), restitution_cp
			]
			writ_tags = ["chancery", "writ", "royal_pardon", "great_seal", "exoneration"]
			notice_kind = "event.Pardon"
			notice_text = "GREAT-SEAL ROYAL PARDON PROCLAIMED! Conviction of %s at %s QUASHED; %d cp fine restored & charges wiped clean!" % [
				String(crec["accused_name"]), String(crec["settlement_name"]), restitution_cp
			]
			prec_id = _record_legal_precedent(slot_id, cid, wkind, "Crown Exoneration & Restitution for %s" % String(crec["accused_name"]))

		"habeas_corpus":
			recipient_slot = accused_slot if (accused_slot >= 0 and slots.has(accused_slot)) else slot_id
			var hsl: Dictionary = slots[recipient_slot]
			sl["coin_cp"] = int(sl["coin_cp"]) - WRIT_SEAL_FEE_CP
			sl["writ_fees_paid_cp"] = int(sl["writ_fees_paid_cp"]) + WRIT_SEAL_FEE_CP
			court_fees_vault_cp += WRIT_SEAL_FEE_CP
			_sync_ledger_coin_delta(slot_id, -WRIT_SEAL_FEE_CP)

			crec["habeas_released"] = true
			hsl["habeas_releases"] = int(hsl["habeas_releases"]) + 1
			hsl["gaol_days_sentenced"] = 0
			if trial_sim != null and trial_sim.gaol_days_by_slot.has(recipient_slot):
				trial_sim.gaol_days_by_slot[recipient_slot] = 0
			writ_title = "Writ of Habeas Corpus — %s (Gaol Release)" % String(crec["accused_name"])
			writ_doc = "King's Bench Writ of Habeas Corpus commanding the Shire Gaoler of %s to produce %s immediately and halt unlawful detention." % [
				String(crec["settlement_name"]), String(crec["accused_name"])
			]
			writ_tags = ["chancery", "writ", "habeas_corpus", "great_seal", "liberty"]
			notice_kind = "event.LicenceIssued"
			notice_text = "WRIT OF HABEAS CORPUS SERVED AT %s! County Gaoler ordered to release %s immediately before the Royal Bench!" % [
				String(crec["settlement_name"]), String(crec["accused_name"])
			]
			prec_id = _record_legal_precedent(slot_id, cid, wkind, "Habeas Corpus Release at %s" % String(crec["settlement_name"]))

	var wseq := next_writ_seq
	next_writ_seq += 1
	var wid := _alloc_id64(WRIT_ID_TAG, slot_id, wseq)
	issued_list.append(wkind)

	# Mint promoted `$i64` Great-Seal Chancery Writ directly in live `ItemLedger`!
	var ledger_item_id := _mint_promoted_writ_item(
		slot_id,
		"chancery_writ_%s" % wkind,
		writ_title,
		{
			"writ_id_hex": RealmRng.to_hex64(wid),
			"case_id_hex": RealmRng.to_hex64(cid),
			"writ_kind": wkind,
			"settlement_name": String(crec["settlement_name"]),
			"royal_justice": royal_justice_name,
			"restitution_cp": restitution_cp,
			"quality": 248,
			"tags": writ_tags,
			"uses": ["legal_precedent", "chancery_seal", "court_archive"],
			"doc": writ_doc,
			"value": float(maxi(120, restitution_cp)),
		},
		"chancery_great_seal_%s" % wkind,
		String(crec["settlement_name"])
	)

	var wrec := {
		"writ_id": wid,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"case_id": cid,
		"petitioner_slot": slot_id,
		"recipient_slot": recipient_slot,
		"writ_kind": wkind,
		"title": writ_title,
		"settlement_id": sid,
		"settlement_name": String(crec["settlement_name"]),
		"seal_fee_cp": WRIT_SEAL_FEE_CP,
		"restitution_cp": restitution_cp,
		"precedent_id": prec_id,
		"issued_day": current_day,
		"issued_tick": current_tick,
	}
	writs[wid] = wrec
	(sl["writ_ids"] as Array).append(wid)
	if ledger_item_id > 0:
		(sl["writ_ledger_item_ids"] as Array).append(ledger_item_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 60

	var n_routed := _push_assize_notice(recipient_slot, notice_kind, sid, notice_text, 0.92, true)
	_log_command(slot_id, &"assize_issue_chancery_writ", cid, "Issued %s (restitution=%d cp, ledger=0x%s)" % [
		wkind, restitution_cp, RealmRng.to_hex64(ledger_item_id).substr(0, 10)
	])

	return {
		"ok": true,
		"writ_id": wid,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"case_id": cid,
		"writ_kind": wkind,
		"title": writ_title,
		"seal_fee_cp": WRIT_SEAL_FEE_CP,
		"restitution_cp": restitution_cp,
		"precedent_id": prec_id,
		"case_status": String(crec["status"]),
		"notice_routed": n_routed,
	}


func _record_legal_precedent(slot_id: int, case_id: int, writ_kind: String, summary: String) -> int:
	var pseq := next_precedent_seq
	next_precedent_seq += 1
	var pid := _alloc_id64(PRECEDENT_ID_TAG, slot_id, pseq)
	legal_precedents[pid] = {
		"precedent_id": pid,
		"case_id": case_id,
		"slot_id": slot_id,
		"writ_kind": writ_kind,
		"citation": "Assize Roll %d Y.%d (%s)" % [pseq, current_year, writ_kind.to_upper()],
		"summary": summary,
		"year": current_year,
		"day": current_day,
	}
	if slots.has(slot_id):
		((slots[slot_id] as Dictionary)["precedent_ids"] as Array).append(pid)
	return pid


# ===================================================================== Internal TrialSim, ItemLedger & NoticeFeed Helpers

func _clear_trial_sim_charges_for_slot(slot_id: int, jurisdiction: String) -> void:
	if trial_sim == null:
		return
	trial_sim.ensure_slot(slot_id)
	for c_v in (trial_sim.crimes_by_slot.get(slot_id, []) as Array):
		var c: Dictionary = c_v
		if jurisdiction == "" or String(c.get("faction_id", "")) == jurisdiction:
			c["resolved"] = true
	trial_sim.bounty_by_slot[slot_id] = 0
	trial_sim.wanted_by_slot[slot_id] = false
	trial_sim.gaol_days_by_slot[slot_id] = 0
	trial_sim.active_trials_by_slot.erase(slot_id)


func _mint_promoted_writ_item(
	slot_id: int,
	item_kind: String,
	disp_name: String,
	row: Dictionary,
	promotion_reason: String,
	origin_place: String
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var item_id := item_ledger._alloc_item_id(slot_id)
	var full_row := row.duplicate(true)
	full_row["display_name"] = disp_name
	var tick_now := maxi(current_tick, item_ledger.current_tick)
	var item := ItemModel.create_loot_unique(item_id, item_kind, full_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": royal_justice_name,
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": 0.25,
		"volume_l": 0.15,
		"year": current_year,
		"tick": tick_now,
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": origin_place,
	})
	item.promote(promotion_reason, tick_now, current_year, int(sl["person_id"]), String(sl["name"]), origin_place)
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


func _sync_ledger_coin_delta(slot_id: int, delta_cp: int) -> void:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return
	var lst := item_ledger.slot_state(slot_id)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_assize_notice(
	slot_id: int,
	kind: String,
	settlement_id: int,
	text: String,
	importance: float,
	immediate_toast: bool
) -> Dictionary:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return {"ok": false, "routed": "none"}
	var eid := next_event_seq
	next_event_seq += 1
	var ctx := {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000 + eid * 12000,
		"importance": importance,
		"player_caused": false,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(slot_id, kind, ctx)
	return notice_feed.push_event(slot_id, kind, ctx)


func _log_command(slot_id: int, op: StringName, case_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"slot_id": slot_id,
		"op": String(op),
		"case_id": case_id,
		"summary": summary,
	})


# ===================================================================== Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`/`store_var`!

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


static func _export_int_keyed_table(tbl: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: int in _sorted_int_keys(tbl):
		out[str(k)] = (tbl[k] as Dictionary).duplicate(true)
	return out


static func _import_int_keyed_table(raw_v: Variant, label: String) -> Dictionary:
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "corrupt_%s_table" % label}
	var out: Dictionary = {}
	for sk: String in _sorted_str_keys(raw_v as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_%s_key:%s" % [label, sk]}
		var ev: Variant = (raw_v as Dictionary)[sk]
		if not (ev is Dictionary):
			return {"ok": false, "error": "corrupt_%s_entry:%s" % [label, sk]}
		out[sk.to_int()] = (ev as Dictionary).duplicate(true)
	return {"ok": true, "table": out}


## Exports complete pure-integer lossless `$i64` state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"current_season": current_season,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"circuit_id": circuit_id,
		"royal_justice_name": royal_justice_name,
		"assize_clerk_name": assize_clerk_name,
		"current_circuit_index": current_circuit_index,
		"active_settlement_id": active_settlement_id,
		"initial_vaults_cp": initial_vaults_cp,
		"crown_fines_treasury_cp": crown_fines_treasury_cp,
		"disputed_escrow_vault_cp": disputed_escrow_vault_cp,
		"court_fees_vault_cp": court_fees_vault_cp,
		"next_case_seq": next_case_seq,
		"next_writ_seq": next_writ_seq,
		"next_precedent_seq": next_precedent_seq,
		"next_embracery_seq": next_embracery_seq,
		"next_juror_seq": next_juror_seq,
		"next_event_seq": next_event_seq,
		"realms": _export_int_keyed_table(realms),
		"settlements": _export_int_keyed_table(settlements),
		"notables": _export_int_keyed_table(notables),
		"circuit_stops": circuit_stops.duplicate(true),
		"cases": _export_hex_table(cases),
		"writs": _export_hex_table(writs),
		"legal_precedents": _export_hex_table(legal_precedents),
		"slots": _export_int_keyed_table(slots),
		"embracery_docket": embracery_docket.duplicate(true),
		"verdict_log": verdict_log.duplicate(true),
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

	var r_rlm := _import_int_keyed_table(snap.get("realms", {}), "realms")
	if not bool(r_rlm["ok"]):
		return r_rlm
	var r_stl := _import_int_keyed_table(snap.get("settlements", {}), "settlements")
	if not bool(r_stl["ok"]):
		return r_stl
	var r_not := _import_int_keyed_table(snap.get("notables", {}), "notables")
	if not bool(r_not["ok"]):
		return r_not
	var r_sl := _import_int_keyed_table(snap.get("slots", {}), "slots")
	if not bool(r_sl["ok"]):
		return r_sl
	var r_cas := _import_hex_table(snap.get("cases", {}), "case_id", "cases")
	if not bool(r_cas["ok"]):
		return r_cas
	var r_wrt := _import_hex_table(snap.get("writs", {}), "writ_id", "writs")
	if not bool(r_wrt["ok"]):
		return r_wrt
	var r_prc := _import_hex_table(snap.get("legal_precedents", {}), "precedent_id", "legal_precedents")
	if not bool(r_prc["ok"]):
		return r_prc

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_day = int(snap.get("current_day", 1))
	current_year = int(snap.get("current_year", 1))
	current_season = String(snap.get("current_season", "Spring"))
	chronicle_bound = bool(snap.get("chronicle_bound", false))
	chronicle_state_hash = String(snap.get("chronicle_state_hash", ""))
	circuit_id = int(snap.get("circuit_id", 0))
	royal_justice_name = String(snap.get("royal_justice_name", royal_justice_name))
	assize_clerk_name = String(snap.get("assize_clerk_name", assize_clerk_name))
	current_circuit_index = int(snap.get("current_circuit_index", 0))
	active_settlement_id = int(snap.get("active_settlement_id", 0))
	initial_vaults_cp = int(snap.get("initial_vaults_cp", initial_vaults_cp))
	crown_fines_treasury_cp = int(snap.get("crown_fines_treasury_cp", 0))
	disputed_escrow_vault_cp = int(snap.get("disputed_escrow_vault_cp", 0))
	court_fees_vault_cp = int(snap.get("court_fees_vault_cp", 0))
	next_case_seq = int(snap.get("next_case_seq", 1))
	next_writ_seq = int(snap.get("next_writ_seq", 1))
	next_precedent_seq = int(snap.get("next_precedent_seq", 1))
	next_embracery_seq = int(snap.get("next_embracery_seq", 1))
	next_juror_seq = int(snap.get("next_juror_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))

	realms = r_rlm["table"]
	settlements = r_stl["table"]
	notables = r_not["table"]
	slots = r_sl["table"]
	cases = r_cas["table"]
	writs = r_wrt["table"]
	legal_precedents = r_prc["table"]

	circuit_stops.clear()
	for cv in (snap.get("circuit_stops", []) as Array):
		if cv is Dictionary:
			circuit_stops.append((cv as Dictionary).duplicate(true))

	embracery_docket.clear()
	for ev in (snap.get("embracery_docket", []) as Array):
		if ev is Dictionary:
			embracery_docket.append((ev as Dictionary).duplicate(true))

	verdict_log.clear()
	for vv in (snap.get("verdict_log", []) as Array):
		if vv is Dictionary:
			verdict_log.append((vv as Dictionary).duplicate(true))

	command_history.clear()
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs RoyalAssizeSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> CRIM (per-slot judicial records + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "royal_assize_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("royal_assize_v1"),
		"game_build": "realmgdx-royal-assize-1",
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

	var crim_sections: Array = []
	for sl: int in _sorted_int_keys(slots):
		crim_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-royal-assize-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	crim_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("CRIM", crim_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into RoyalAssizeSim (+ optional ItemLedger).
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
	if not chunks_by_tag.has("CRIM"):
		return {"ok": false, "code": "missing_crim", "error": "CRIM chunk missing", "sim": null}

	var crim_chunk: Dictionary = chunks_by_tag["CRIM"]
	var dsecs: Dictionary = crim_chunk.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_key):
		return {"ok": false, "code": "missing_shared", "error": "CRIM missing shared section 255", "sim": null}

	var sim := RoyalAssizeSim.new()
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
