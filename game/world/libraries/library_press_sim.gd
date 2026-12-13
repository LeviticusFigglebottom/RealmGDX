class_name LibraryPressSim
extends RefCounted
## Pure Fixed-Point Integer Great Library, Chronicle Printing Press, Illuminated Manuscripts,
## Scholarly Study & State Censorship Engine (`game/world/libraries/`).
##
## Integrates strictly read-only / via canonical public APIs with:
##   - Live C++ `Chronicle` GDExtension (wars, monarchs, notables, realms & settlements)
##   - `ReligionMythsSim` (printed religious tracts drive zeal, schism pressure & sectarian splits)
##   - `ProgressionWorld` (`weapon_skills` real skill XP gains from studying owned treatises)
##   - `WorldCodexModel` (studying books deterministically unlocks matching Codex lore entries)
##   - `ItemLedger` (mints named promoted `$i64` gold-leaf Illuminated Manuscripts & Printed Folios)
##   - `NoticeFeed` (broadside debates, royal censorship edicts, sedition warrants & watch raids)
##   - `CommandOps` (5 slot-scoped SIM commands with strict 2-player isolation)
##   - `SaveGame` Format-3 `.rlmsav` lossless `$i64` persistence via `export_state_dict()` /
##     `import_state_dict()` (ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO floats in core sim state.

const SCHEMA_FORMAT := "realm-libraries-printing-press-sim/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const MAX_SLOT := 254

const MIN_PRINT_COPIES := 50
const MAX_PRINT_COPIES := 500
const DEFAULT_PRINT_COPIES := 250

const MANUSCRIPT_STUDY_XP_BONUS_BPS := 2500   # +25% study XP bonus for gold-leaf illuminated folios
const UNDERGROUND_MARGIN_MULT_BPS := 30000    # 3.00x black-market price/margin for banned underground prints
const PRESS_SETUP_COST_CP := 1800
const PRESS_UNIT_PAPER_COST_CP := 5
const MANUSCRIPT_BIND_COST_CP := 240

## High-bit positive 64-bit ID tags (> 2^53) exercising lossless `$i64` JSON encoding in Format-3 `.rlmsav`.
const BOOK_ID_TAG    := 0x11 << 56
const EDITION_ID_TAG := 0x12 << 56
const EDICT_ID_TAG   := 0x13 << 56
const RAID_ID_TAG    := 0x14 << 56

const LIB_COMMANDS := [
	[&"lib_compose_treatise", CommandOps.Route.SIM, ["genre", "title"], {"genre": TYPE_STRING, "title": TYPE_STRING}],
	[&"lib_bind_manuscript",  CommandOps.Route.SIM, ["book_id"],        {"book_id": TYPE_INT}],
	[&"lib_print_edition",    CommandOps.Route.SIM, ["book_id", "copies"], {"book_id": TYPE_INT, "copies": TYPE_INT}],
	[&"lib_study_book",       CommandOps.Route.SIM, ["book_id"],        {"book_id": TYPE_INT}],
	[&"lib_ban_pamphlet",     CommandOps.Route.SIM, ["book_id", "reason"], {"book_id": TYPE_INT, "reason": TYPE_STRING}],
]

const VALID_GENRES: Array[String] = [
	"chronicle_history",
	"martial_manual",
	"alchemical_treatise",
	"religious_tract",
	"satirical_pamphlet",
]

## Fixed-point integer genre specifications across all 5 canonical literary genres.
const GENRE_SPECS := {
	"chronicle_history": {
		"label": "Chronicle History",
		"skill_family": "polearm",
		"skill_action": "brace_stop",
		"base_study_xp": 80,
		"manuscript_value_cp": 1800,
		"literacy_per_100_bps": 420,
		"order_delta_per_100_bps": 240,
		"unrest_per_100_bps": 0,
		"schism_per_100_bps": 0,
		"provocation_bps": 1000,
		"codex_chapters": ["heraldry", "landmarks", "architecture"],
		"fallback_codex_slug": "keep",
		"diorama_id": "chained_great_library_alcove",
	},
	"martial_manual": {
		"label": "Martial Manual",
		"skill_family": "blade",
		"skill_action": "riposte",
		"base_study_xp": 120,
		"manuscript_value_cp": 1560,
		"literacy_per_100_bps": 260,
		"order_delta_per_100_bps": 180,
		"unrest_per_100_bps": 40,
		"schism_per_100_bps": 0,
		"provocation_bps": 2000,
		"codex_chapters": ["architecture", "wildlife"],
		"fallback_codex_slug": "barracks",
		"diorama_id": "chained_great_library_alcove",
	},
	"alchemical_treatise": {
		"label": "Alchemical Treatise",
		"skill_family": "short",
		"skill_action": "light_hit",
		"base_study_xp": 100,
		"manuscript_value_cp": 2160,
		"literacy_per_100_bps": 360,
		"order_delta_per_100_bps": 120,
		"unrest_per_100_bps": 60,
		"schism_per_100_bps": 80,
		"provocation_bps": 2800,
		"codex_chapters": ["arcana", "biomes"],
		"fallback_codex_slug": "temperate_meadow",
		"diorama_id": "illuminated_scriptorium_desk",
	},
	"religious_tract": {
		"label": "Religious Tract",
		"skill_family": "heavy",
		"skill_action": "guard_break",
		"base_study_xp": 96,
		"manuscript_value_cp": 1680,
		"literacy_per_100_bps": 300,
		"order_delta_per_100_bps": -180,
		"unrest_per_100_bps": 320,
		"schism_per_100_bps": 580,
		"provocation_bps": 7200,
		"codex_chapters": ["landmarks", "heraldry"],
		"fallback_codex_slug": "chapel",
		"diorama_id": "gutenberg_wooden_press",
	},
	"satirical_pamphlet": {
		"label": "Satirical Pamphlet",
		"skill_family": "unarmed",
		"skill_action": "grapple",
		"base_study_xp": 72,
		"manuscript_value_cp": 1120,
		"literacy_per_100_bps": 340,
		"order_delta_per_100_bps": -420,
		"unrest_per_100_bps": 640,
		"schism_per_100_bps": 160,
		"provocation_bps": 8800,
		"codex_chapters": ["architecture", "landmarks"],
		"fallback_codex_slug": "tavern",
		"diorama_id": "pamphlet_broadside_kiosk",
	},
}

const FALLBACK_SETTLEMENTS := [
	{"id": 1001, "name": "Harrow Ford",  "owner": 101, "population": 1400},
	{"id": 1002, "name": "Ashcombe",     "owner": 101, "population": 980},
	{"id": 1003, "name": "Oakhaven",     "owner": 102, "population": 1220},
	{"id": 1004, "name": "Brinewatch",   "owner": 102, "population": 860},
	{"id": 1005, "name": "Cinderkeep",   "owner": 103, "population": 1150},
	{"id": 1006, "name": "Alderbridge",  "owner": 103, "population": 790},
]

const FALLBACK_REALMS := [
	{"id": 101, "name": "Kingdom of Valenmere", "alive": true},
	{"id": 102, "name": "High March of Brinewatch", "alive": true},
	{"id": 103, "name": "Duchy of Cinderkeep", "alive": true},
]

const FALLBACK_NOTABLES := [
	{"id": 5001, "name": "King Aldric IV"},
	{"id": 5002, "name": "Arch-Abbess Rowena"},
	{"id": 5003, "name": "Marshal Torvald"},
	{"id": 5004, "name": "Magister Corvus"},
]

const FALLBACK_EVENTS := [
	{"id": 9001, "tick": 1440, "place": 1001, "text": "The Treaty of Harrow Ford ended the Salt-Road War."},
	{"id": 9002, "tick": 2880, "place": 1003, "text": "The Siege of Oakhaven broke beneath the Northern Gate."},
	{"id": 9003, "tick": 4320, "place": 1005, "text": "The Charter of Cinderkeep doubled the crown hearth-tax."},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted)
# ==============================================================================

var world_seed: int = 1
var current_tick: int = 0
var current_year: int = 100
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var settlements: Dictionary = {}        # int settlement_id -> Dictionary
var realms: Dictionary = {}             # int realm_id -> Dictionary
var notables: Array[Dictionary] = []    # sorted Chronicle notables
var chronicle_events: Array[Dictionary] = []
var myth_anchors: Array[Dictionary] = []

var books: Dictionary = {}              # int book_id ($i64) -> Dictionary
var editions: Dictionary = {}           # int edition_id ($i64) -> Dictionary
var forbidden_index: Dictionary = {}    # int book_id ($i64) -> Dictionary (Censorship Edict)
var raid_log: Array[Dictionary] = []    # Underground press watch raids & warrants
var broadside_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var slots: Dictionary = {}              # int player_slot (0..254) -> Dictionary

var next_book_seq: int = 1
var next_edition_seq: int = 1
var next_edict_seq: int = 1
var next_raid_seq: int = 1
var _notice_seq: int = 1

# Live optional subsystem bridges (re-attachable, not serialized)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var progression_world: ProgressionWorld = null
var codex_model: WorldCodexModel = null
var religion_sim: ReligionMythsSim = null


func _init(p_world_seed: int = 5151515151515151, p_tick: int = 1440 * 12, p_year: int = 104) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_world()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in LIB_COMMANDS:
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
	var salt := RealmRng.draw_u64(world_seed, (slot + 1) * 131 + seq, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (salt & 0x00FFFFFFFFFFFFFF)


func _seed_fallback_world() -> void:
	settlements.clear()
	realms.clear()
	notables.clear()
	chronicle_events.clear()
	myth_anchors.clear()
	for r: Dictionary in FALLBACK_REALMS:
		realms[int(r["id"])] = r.duplicate(true)
	for s: Dictionary in FALLBACK_SETTLEMENTS:
		var sid := int(s["id"])
		settlements[sid] = {
			"id": sid,
			"name": String(s["name"]),
			"owner": int(s["owner"]),
			"population": int(s["population"]),
			"literacy_bps": 1800,
			"civic_order_bps": 7200,
			"unrest_bps": 1200,
			"schism_ferment_bps": 800,
			"printed_editions_reached": 0,
			"banned_copies_circulating": 0,
		}
	for n: Dictionary in FALLBACK_NOTABLES:
		notables.append(n.duplicate(true))
	for e: Dictionary in FALLBACK_EVENTS:
		chronicle_events.append(e.duplicate(true))


# ==============================================================================
# Live Canonical Subsystem Bridges (Read-Only / Public API Integration)
# ==============================================================================

func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in active_slots():
			notice_feed.register_slot(sl)


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_progression_world(prog: ProgressionWorld) -> void:
	progression_world = prog


func attach_codex_model(codex: WorldCodexModel) -> void:
	codex_model = codex
	if codex_model != null:
		for sl: int in active_slots():
			if not codex_model.has_slot(sl):
				codex_model.register_slot(sl)


func attach_religion_sim(rel: ReligionMythsSim) -> void:
	religion_sim = rel
	_sync_myths_from_religion()


func _sync_myths_from_religion() -> void:
	myth_anchors.clear()
	if religion_sim == null:
		return
	for fid: int in _sorted_int_keys(religion_sim.faiths):
		var f: Dictionary = religion_sim.faiths[fid]
		var fmyths := religion_sim.get_myths_for_faith(fid)
		var m_title := String((fmyths[0] as Dictionary).get("title", "Canon of %s" % String(f["name"]))) if not fmyths.is_empty() else ("Canon of %s" % String(f["name"]))
		var m_id := int((fmyths[0] as Dictionary).get("myth_id", 0)) if not fmyths.is_empty() else 0
		var adh: Array = f.get("adherent_settlements", [])
		var first_sid := int(adh[0]) if not adh.is_empty() else _default_settlement_id()
		myth_anchors.append({
			"faith_id": fid,
			"faith_name": String(f["name"]),
			"culture_id": String(f.get("culture_id", "imperial")),
			"myth_id": m_id,
			"myth_title": m_title,
			"settlement_id": first_sid,
		})


## Synchronizes live settlements, realms, notables, historical events & faiths from C++ Chronicle!
func sync_from_chronicle(chronicle: Object, rel_sim: ReligionMythsSim = null) -> Dictionary:
	if rel_sim != null:
		religion_sim = rel_sim
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		_sync_myths_from_religion()
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}

	var raw_setls: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls is Array) or (raw_setls as Array).is_empty():
		_sync_myths_from_religion()
		return {"ok": false, "error": "empty_chronicle_settlements", "chronicle_bound": false}

	chronicle_bound = true
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = String(chronicle.call(&"state_hash"))

	# Realms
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

	# Settlements (preserve existing literacy/unrest metrics if re-syncing)
	var prev_setls := settlements.duplicate(true)
	settlements.clear()
	for sv in (raw_setls as Array):
		if not (sv is Dictionary):
			continue
		var sd: Dictionary = sv
		var sid := int(sd.get("id", 0))
		var prev: Dictionary = prev_setls.get(sid, {})
		settlements[sid] = {
			"id": sid,
			"name": String(sd.get("name", "Settlement %d" % sid)),
			"owner": int(sd.get("owner", 0)),
			"population": maxi(100, int(sd.get("pop", sd.get("population", 600)))),
			"literacy_bps": int(prev.get("literacy_bps", 1800)),
			"civic_order_bps": int(prev.get("civic_order_bps", 7200)),
			"unrest_bps": int(prev.get("unrest_bps", 1200)),
			"schism_ferment_bps": int(prev.get("schism_ferment_bps", 800)),
			"printed_editions_reached": int(prev.get("printed_editions_reached", 0)),
			"banned_copies_circulating": int(prev.get("banned_copies_circulating", 0)),
		}

	# Notables (monarchs, scholars, marshals)
	notables.clear()
	if chronicle.has_method(&"get_notables"):
		var raw_n: Variant = chronicle.call(&"get_notables", 48)
		if raw_n is Array:
			for nv in (raw_n as Array):
				if nv is Dictionary:
					var nd: Dictionary = nv
					notables.append({
						"id": int(nd.get("id", 0)),
						"name": String(nd.get("name", "Notable")),
						"realm": int(nd.get("realm", 0)),
						"place": int(nd.get("place", 0)),
					})
	notables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["id"]) < int(b["id"])
	)
	if notables.is_empty():
		for fn: Dictionary in FALLBACK_NOTABLES:
			notables.append(fn.duplicate(true))

	# Historical Events (wars, battles, treaties, foundings)
	chronicle_events.clear()
	if chronicle.has_method(&"events_since"):
		var raw_e: Variant = chronicle.call(&"events_since", 0, 0.0, false)
		if raw_e is Array:
			for ev in (raw_e as Array):
				if ev is Dictionary:
					var ed: Dictionary = ev
					chronicle_events.append({
						"id": int(ed.get("id", 0)),
						"tick": int(ed.get("tick", 0)),
						"place": int(ed.get("place", 0)),
						"text": String(ed.get("text", "")),
					})
	chronicle_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["id"]) < int(b["id"])
	)
	if chronicle_events.is_empty():
		for fe: Dictionary in FALLBACK_EVENTS:
			chronicle_events.append(fe.duplicate(true))

	_sync_myths_from_religion()
	return {
		"ok": true,
		"chronicle_bound": true,
		"settlement_count": settlements.size(),
		"realm_count": realms.size(),
		"notable_count": notables.size(),
		"event_count": chronicle_events.size(),
		"myth_anchor_count": myth_anchors.size(),
		"year": current_year,
		"tick": current_tick,
	}


func _default_settlement_id() -> int:
	var sids := _sorted_int_keys(settlements)
	return sids[0] if not sids.is_empty() else 1001


# ==============================================================================
# Slot Lifecycle (Strict Multiplayer Isolation: slot 0 vs slot 1)
# ==============================================================================

func register_slot(
	slot: int,
	display_name: String = "",
	role_title: String = "Scholar",
	culture_id: String = "hearthfolk",
	start_coin_cp: int = 5000,
	person_id: int = 0,
	home_settlement_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if slots.has(slot):
		return {"ok": true, "slot": slot, "already_registered": true}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Royal Scholar" if slot == 0 else ("Dissident Pamphleteer" if slot == 1 else "Scholar Slot %d" % slot)
	var home_sid := home_settlement_id if (home_settlement_id > 0 and settlements.has(home_settlement_id)) else _default_settlement_id()
	var pid := person_id if person_id != 0 else ((0x15 << 56) | (slot + 1))

	slots[slot] = {
		"slot": slot,
		"person_id": pid,
		"display_name": clean_name,
		"role_title": role_title.strip_edges(),
		"culture_id": culture_id.strip_edges().to_lower(),
		"home_settlement_id": home_sid,
		"coin_cp": maxi(0, start_coin_cp),
		"black_market_revenue_cp": 0,
		"legal_press_revenue_cp": 0,
		"scholarly_xp": 0,
		"scholarly_prestige": 0,
		"sedition_heat_bps": 0,
		"warrants_issued": 0,
		"authored_book_ids": [],       # Array[int] ($i64)
		"owned_edition_ids": [],       # Array[int] ($i64)
		"owned_book_ids": [],          # Array[int] ($i64)
		"studied_book_ids": [],        # Array[int] ($i64) — anti-grind per-slot guard!
		"unlocked_codex_ids": [],      # Array[String]
		"bans_decreed_ids": [],        # Array[int] ($i64)
		"study_log": [],               # Array[Dictionary]
		"manuscripts_bound": 0,
		"legal_runs": 0,
		"underground_runs": 0,
		"command_seq": 0,
	}
	if notice_feed != null:
		notice_feed.register_slot(slot)
	if codex_model != null and not codex_model.has_slot(slot):
		codex_model.register_slot(slot)
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> void:
	slots.erase(slot)


func has_slot(slot: int) -> bool:
	return slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot: int) -> Dictionary:
	if not slots.has(slot):
		return {}
	return (slots[slot] as Dictionary).duplicate(true)


func slot_hash(slot: int) -> String:
	if not slots.has(slot):
		return ""
	return RealmRng.hash_variant(slots[slot])


# ==============================================================================
# Pure Fixed-Point Economics & Spread Curves
# ==============================================================================

## Pure integer economy-of-scale pricing & spread model comparing Illuminated Manuscript (1 copy)
## vs Movable-Type Printing Press (50..500 copies) & Underground Press (3x black-market margin!).
@warning_ignore("integer_division")
static func compute_edition_economics(genre: String, copies: int, underground: bool = false) -> Dictionary:
	var gspec: Dictionary = GENRE_SPECS.get(genre, GENRE_SPECS["chronicle_history"])
	var ms_val := int(gspec["manuscript_value_cp"])
	if copies <= 1:
		return {
			"edition_kind": "illuminated_manuscript",
			"copies": 1,
			"setup_cost_cp": MANUSCRIPT_BIND_COST_CP,
			"total_cost_cp": MANUSCRIPT_BIND_COST_CP,
			"legal_unit_price_cp": ms_val,
			"unit_price_cp": ms_val,
			"black_market_mult_bps": BPS_SCALE,
			"gross_revenue_cp": ms_val,
			"net_margin_cp": ms_val - MANUSCRIPT_BIND_COST_CP,
			"study_xp_mult_bps": BPS_SCALE + MANUSCRIPT_STUDY_XP_BONUS_BPS,
			"target_settlement_reach": 1,
		}

	var cl_copies := clampi(copies, MIN_PRINT_COPIES, MAX_PRINT_COPIES)
	var total_cost := PRESS_SETUP_COST_CP + cl_copies * PRESS_UNIT_PAPER_COST_CP
	var amortized_unit := (total_cost + cl_copies - 1) / cl_copies
	var legal_unit := maxi(4, (amortized_unit * 135) / 100)
	var mult_bps := UNDERGROUND_MARGIN_MULT_BPS if underground else BPS_SCALE
	var eff_unit := (legal_unit * mult_bps) / BPS_SCALE
	var gross := eff_unit * cl_copies
	var net := gross - total_cost
	var reach := clampi(2 + (cl_copies / 40), 2, 16)
	return {
		"edition_kind": "underground_print" if underground else "printed_edition",
		"copies": cl_copies,
		"setup_cost_cp": PRESS_SETUP_COST_CP,
		"total_cost_cp": total_cost,
		"legal_unit_price_cp": legal_unit,
		"unit_price_cp": eff_unit,
		"black_market_mult_bps": mult_bps,
		"gross_revenue_cp": gross,
		"net_margin_cp": net,
		"study_xp_mult_bps": BPS_SCALE,
		"target_settlement_reach": reach,
	}


func _resolve_codex_entry_for_book(genre: String, book_id: int, preferred_entry_id: String = "") -> String:
	var gspec: Dictionary = GENRE_SPECS[genre]
	if codex_model != null:
		if preferred_entry_id.strip_edges() != "":
			var exact := codex_model.resolve_entry_id(preferred_entry_id)
			if exact != "":
				return exact
		var chapters: Array = gspec["codex_chapters"]
		for ch_v in chapters:
			var ids := codex_model.get_chapter_entry_ids(String(ch_v))
			if not ids.is_empty():
				var idx := RealmRng.draw_int_range(world_seed, book_id, RealmRng.STREAM_CNT_TEXT, 41, 0, 0, ids.size() - 1)
				return ids[idx]
	return String(gspec["fallback_codex_slug"])


func _select_chronicle_anchor(genre: String, book_id: int, opts: Dictionary) -> Dictionary:
	var sids := _sorted_int_keys(settlements)
	var rids := _sorted_int_keys(realms)

	var setl_id := int(opts.get("settlement_id", 0))
	if not settlements.has(setl_id) and not sids.is_empty():
		var si := RealmRng.draw_int_range(world_seed, book_id, RealmRng.STREAM_CNT_TEXT, 11, 0, 0, sids.size() - 1)
		setl_id = sids[si]
	var setl_name := String((settlements.get(setl_id, {}) as Dictionary).get("name", "Harrow Ford"))

	var realm_id := int(opts.get("realm_id", 0))
	if not realms.has(realm_id):
		var owner_id := int((settlements.get(setl_id, {}) as Dictionary).get("owner", 0))
		if realms.has(owner_id):
			realm_id = owner_id
		elif not rids.is_empty():
			var ri := RealmRng.draw_int_range(world_seed, book_id, RealmRng.STREAM_CNT_TEXT, 12, 0, 0, rids.size() - 1)
			realm_id = rids[ri]
	var realm_name := String((realms.get(realm_id, {}) as Dictionary).get("name", "the Crown"))

	var notable_id := 0
	var notable_name := "Elder Aldric"
	if not notables.is_empty():
		var ni := RealmRng.draw_int_range(world_seed, book_id, RealmRng.STREAM_CNT_TEXT, 13, 0, 0, notables.size() - 1)
		notable_id = int(notables[ni]["id"])
		notable_name = String(notables[ni]["name"])

	var event_id := 0
	var event_text := "the annals of %s" % realm_name
	if not chronicle_events.is_empty():
		var ei := RealmRng.draw_int_range(world_seed, book_id, RealmRng.STREAM_CNT_TEXT, 14, 0, 0, chronicle_events.size() - 1)
		event_id = int(chronicle_events[ei]["id"])
		var raw_txt := String(chronicle_events[ei]["text"]).strip_edges()
		if raw_txt != "":
			event_text = raw_txt

	var faith_id := int(opts.get("faith_id", 0))
	var faith_name := ""
	var myth_id := 0
	var myth_title := ""
	if genre == "religious_tract" and not myth_anchors.is_empty():
		var chosen_m: Dictionary = myth_anchors[0]
		if faith_id != 0:
			for ma: Dictionary in myth_anchors:
				if int(ma["faith_id"]) == faith_id:
					chosen_m = ma
					break
		else:
			var mi := RealmRng.draw_int_range(world_seed, book_id, RealmRng.STREAM_WG_MYTH, 15, 0, 0, myth_anchors.size() - 1)
			chosen_m = myth_anchors[mi]
		faith_id = int(chosen_m["faith_id"])
		faith_name = String(chosen_m["faith_name"])
		myth_id = int(chosen_m["myth_id"])
		myth_title = String(chosen_m["myth_title"])
		if int(chosen_m["settlement_id"]) > 0 and settlements.has(int(chosen_m["settlement_id"])):
			setl_id = int(chosen_m["settlement_id"])
			setl_name = String((settlements[setl_id] as Dictionary)["name"])

	var epigraph := ""
	match genre:
		"chronicle_history":
			epigraph = "Chronicled at %s concerning %s under %s: %s" % [setl_name, realm_name, notable_name, event_text]
		"martial_manual":
			epigraph = "Field treatise compiled at %s from the campaigns of %s (%s)." % [setl_name, notable_name, realm_name]
		"alchemical_treatise":
			epigraph = "Natural philosophy and distillation tables inscribed at %s (%s, Year %d)." % [setl_name, realm_name, current_year]
		"religious_tract":
			var f_lbl := faith_name if faith_name != "" else ("the Synod of %s" % realm_name)
			var m_lbl := myth_title if myth_title != "" else ("the Old Covenant")
			epigraph = "Reformation disputation on %s and %s, circulated from %s." % [f_lbl, m_lbl, setl_name]
		"satirical_pamphlet":
			epigraph = "Biting broadside lampooning %s and the councillors of %s across %s!" % [notable_name, realm_name, setl_name]

	return {
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"realm_id": realm_id,
		"realm_name": realm_name,
		"notable_id": notable_id,
		"notable_name": notable_name,
		"chronicle_event_id": event_id,
		"chronicle_event_text": event_text,
		"faith_id": faith_id,
		"faith_name": faith_name,
		"myth_id": myth_id,
		"myth_title": myth_title,
		"epigraph": epigraph,
	}


# ==============================================================================
# Core Command Operations (All 5 Slot-Scoped CommandOps)
# ==============================================================================

## 1. `lib_compose_treatise`: Author a deterministic work anchored to live C++ Chronicle history!
func compose_treatise(slot: int, genre: String, title: String, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var clean_genre := genre.strip_edges().to_lower()
	if not (clean_genre in VALID_GENRES):
		return {"ok": false, "error": "invalid_genre:%s" % clean_genre}
	var clean_title := title.strip_edges()
	if clean_title == "":
		return {"ok": false, "error": "empty_title"}

	var check_err := CommandOps.check_args(&"lib_compose_treatise", {"genre": clean_genre, "title": clean_title})
	if check_err != "":
		return {"ok": false, "error": check_err}

	current_tick += 1
	var sl: Dictionary = slots[slot]
	var book_id := _alloc_id64(BOOK_ID_TAG, slot, next_book_seq)
	next_book_seq += 1

	var gspec: Dictionary = GENRE_SPECS[clean_genre]
	var anchor := _select_chronicle_anchor(clean_genre, book_id, opts)
	var codex_entry_id := _resolve_codex_entry_for_book(clean_genre, book_id, String(opts.get("codex_entry_id", "")))
	var skill_fam := String(opts.get("skill_family", gspec["skill_family"])).strip_edges().to_lower()
	if not (skill_fam in WeaponSkills.CANONICAL_FAMILIES):
		skill_fam = String(gspec["skill_family"])

	var book := {
		"book_id": book_id,
		"genre": clean_genre,
		"genre_label": String(gspec["label"]),
		"title": clean_title,
		"author_slot": slot,
		"author_name": String(sl["display_name"]),
		"author_culture": String(sl["culture_id"]),
		"composed_tick": current_tick,
		"composed_year": current_year,
		"anchor": anchor,
		"codex_entry_id": codex_entry_id,
		"skill_family": skill_fam,
		"skill_action": String(gspec["skill_action"]),
		"base_study_xp": int(gspec["base_study_xp"]),
		"manuscript_value_cp": int(gspec["manuscript_value_cp"]),
		"provocation_bps": int(gspec["provocation_bps"]),
		"edition_ids": [],
		"total_copies_circulating": 0,
		"manuscript_count": 0,
		"print_run_count": 0,
		"banned": false,
		"ban_edict_id": 0,
	}
	books[book_id] = book
	(sl["authored_book_ids"] as Array).append(book_id)
	sl["scholarly_prestige"] = int(sl["scholarly_prestige"]) + 15
	sl["command_seq"] = int(sl["command_seq"]) + 1

	command_history.append({
		"op": "lib_compose_treatise",
		"slot": slot,
		"book_id": book_id,
		"genre": clean_genre,
		"title": clean_title,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"book_id": book_id,
		"book": book.duplicate(true),
	}


## 2. `lib_bind_manuscript`: Hand-illuminate a unique gold-leaf `$i64` Folio into ItemLedger!
func bind_manuscript(slot: int, book_id: int, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not books.has(book_id):
		return {"ok": false, "error": "unknown_book_id"}

	var check_err := CommandOps.check_args(&"lib_bind_manuscript", {"book_id": book_id})
	if check_err != "":
		return {"ok": false, "error": check_err}

	var book: Dictionary = books[book_id]
	var underground := bool(opts.get("underground", false))
	if bool(book["banned"]) and not underground:
		return {
			"ok": false,
			"error": "title_censored_banned",
			"book_id": book_id,
			"edict_id": int(book["ban_edict_id"]),
		}

	var sl: Dictionary = slots[slot]
	var econ := compute_edition_economics(String(book["genre"]), 1, false)
	var bind_cost := int(econ["total_cost_cp"])
	if int(sl["coin_cp"]) < bind_cost:
		return {"ok": false, "error": "insufficient_coin", "required_cp": bind_cost, "have_cp": int(sl["coin_cp"])}

	current_tick += 1
	sl["coin_cp"] = int(sl["coin_cp"]) - bind_cost
	var edition_id := _alloc_id64(EDITION_ID_TAG, slot, next_edition_seq)
	next_edition_seq += 1

	var anchor: Dictionary = book["anchor"]
	var home_sid := int(sl["home_settlement_id"])
	if not settlements.has(home_sid):
		home_sid = int(anchor["settlement_id"])
	var home_name := String((settlements.get(home_sid, {}) as Dictionary).get("name", "Great Scriptorium"))
	var display_name := "Illuminated Folio: %s (Gold-Leaf Codex)" % String(book["title"])

	# Mint promoted unique gold-leaf `$i64` Illuminated Manuscript directly into canonical ItemLedger!
	var ledger_item_id := _mint_book_into_ledger(
		slot, edition_id, book, "illuminated_manuscript", display_name,
		int(econ["unit_price_cp"]), home_name, true
	)

	var ed := {
		"edition_id": edition_id,
		"book_id": book_id,
		"genre": String(book["genre"]),
		"title": String(book["title"]),
		"display_name": display_name,
		"edition_kind": "illuminated_manuscript",
		"producer_slot": slot,
		"producer_name": String(sl["display_name"]),
		"copies": 1,
		"underground": underground,
		"unit_price_cp": int(econ["unit_price_cp"]),
		"legal_unit_price_cp": int(econ["legal_unit_price_cp"]),
		"black_market_mult_bps": BPS_SCALE,
		"total_cost_cp": bind_cost,
		"gross_revenue_cp": 0,
		"net_margin_cp": int(econ["net_margin_cp"]),
		"study_xp_mult_bps": int(econ["study_xp_mult_bps"]),
		"ledger_item_id": ledger_item_id,
		"spread_settlement_ids": [home_sid],
		"schism_triggered": false,
		"rival_faith_id": 0,
		"watch_raided": false,
		"produced_tick": current_tick,
		"produced_year": current_year,
	}
	editions[edition_id] = ed
	(book["edition_ids"] as Array).append(edition_id)
	book["manuscript_count"] = int(book["manuscript_count"]) + 1
	book["total_copies_circulating"] = int(book["total_copies_circulating"]) + 1

	_grant_edition_ownership(sl, edition_id, book_id)
	sl["manuscripts_bound"] = int(sl["manuscripts_bound"]) + 1
	sl["scholarly_prestige"] = int(sl["scholarly_prestige"]) + 45
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Small dignified literacy boost at home library settlement
	if settlements.has(home_sid):
		var st_home: Dictionary = settlements[home_sid]
		st_home["literacy_bps"] = clampi(int(st_home["literacy_bps"]) + 120, 0, BPS_SCALE)
		st_home["civic_order_bps"] = clampi(int(st_home["civic_order_bps"]) + 80, 0, BPS_SCALE)

	_emit_notice_event(slot, "event.SpellDiscovered", home_sid,
		"Gold-leaf Illuminated Manuscript bound: '%s' (appraised %d cp, +25%% study XP)." % [
			String(book["title"]), int(econ["unit_price_cp"])
		], true)

	command_history.append({
		"op": "lib_bind_manuscript",
		"slot": slot,
		"book_id": book_id,
		"edition_id": edition_id,
		"ledger_item_id": ledger_item_id,
		"value_cp": int(econ["unit_price_cp"]),
		"tick": current_tick,
	})
	return {
		"ok": true,
		"edition_id": edition_id,
		"book_id": book_id,
		"ledger_item_id": ledger_item_id,
		"unit_price_cp": int(econ["unit_price_cp"]),
		"study_xp_mult_bps": int(econ["study_xp_mult_bps"]),
		"edition": ed.duplicate(true),
	}


## 3. `lib_print_edition`: Runs a 50..500 copy movable-type batch, crashing unit price,
##    spreading ideas across Chronicle settlements, coupling to ReligionMythsSim & Censorship!
@warning_ignore("integer_division")
func print_edition(slot: int, book_id: int, copies: int = DEFAULT_PRINT_COPIES, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not books.has(book_id):
		return {"ok": false, "error": "unknown_book_id"}
	if copies < MIN_PRINT_COPIES or copies > MAX_PRINT_COPIES:
		return {
			"ok": false,
			"error": "copies_out_of_range",
			"min_copies": MIN_PRINT_COPIES,
			"max_copies": MAX_PRINT_COPIES,
		}

	var check_err := CommandOps.check_args(&"lib_print_edition", {"book_id": book_id, "copies": copies})
	if check_err != "":
		return {"ok": false, "error": check_err}

	var book: Dictionary = books[book_id]
	var is_banned := bool(book["banned"])
	var underground := bool(opts.get("underground", false))

	# Legal printing houses STRICTLY REFUSE banned titles on the Index of Forbidden Books!
	if is_banned and not underground:
		return {
			"ok": false,
			"error": "title_censored_banned",
			"book_id": book_id,
			"title": String(book["title"]),
			"edict_id": int(book["ban_edict_id"]),
		}

	var sl: Dictionary = slots[slot]
	var genre := String(book["genre"])
	var gspec: Dictionary = GENRE_SPECS[genre]
	var econ := compute_edition_economics(genre, copies, is_banned and underground)
	var total_cost := int(econ["total_cost_cp"])
	if int(sl["coin_cp"]) < total_cost:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost, "have_cp": int(sl["coin_cp"])}

	current_tick += 1
	var edition_id := _alloc_id64(EDITION_ID_TAG, slot, next_edition_seq)
	next_edition_seq += 1

	# Select deterministic spread settlements across live Chronicle world
	var all_sids := _sorted_int_keys(settlements)
	var home_sid := int(sl["home_settlement_id"])
	if not settlements.has(home_sid) and not all_sids.is_empty():
		home_sid = all_sids[0]
	var reach_count := mini(all_sids.size(), int(econ["target_settlement_reach"]))
	var spread_sids: Array[int] = []
	if settlements.has(home_sid):
		spread_sids.append(home_sid)
	var start_off := RealmRng.draw_int_range(world_seed, edition_id, RealmRng.STREAM_ECO_TRADE, 21, 0, 0, maxi(0, all_sids.size() - 1))
	for i in all_sids.size():
		if spread_sids.size() >= reach_count:
			break
		var cand := all_sids[(start_off + i) % all_sids.size()]
		if not (cand in spread_sids):
			spread_sids.append(cand)
	spread_sids.sort()

	# Apply fixed-point intellectual & civic spread effects across all reached Chronicle settlements!
	var lit_delta := (int(gspec["literacy_per_100_bps"]) * copies) / 100
	var ord_delta := (int(gspec["order_delta_per_100_bps"]) * copies) / 100
	var unr_delta := (int(gspec["unrest_per_100_bps"]) * copies) / 100
	var sch_delta := (int(gspec["schism_per_100_bps"]) * copies) / 100
	if is_banned and underground:
		# Clandestine banned pamphlets ignite extra civic uproar & Streisand effect!
		unr_delta = (unr_delta * 150) / 100 + 250

	for sid: int in spread_sids:
		var sd: Dictionary = settlements[sid]
		sd["literacy_bps"] = clampi(int(sd["literacy_bps"]) + lit_delta, 0, BPS_SCALE)
		sd["civic_order_bps"] = clampi(int(sd["civic_order_bps"]) + ord_delta, 0, BPS_SCALE)
		sd["unrest_bps"] = clampi(int(sd["unrest_bps"]) + unr_delta, 0, BPS_SCALE)
		sd["schism_ferment_bps"] = clampi(int(sd["schism_ferment_bps"]) + sch_delta, 0, BPS_SCALE)
		sd["printed_editions_reached"] = int(sd["printed_editions_reached"]) + 1
		if is_banned and underground:
			sd["banned_copies_circulating"] = int(sd["banned_copies_circulating"]) + (copies / maxi(1, spread_sids.size()))

	# Live ReligionMythsSim coupling for printed `religious_tract`: spreads zeal & sparks real schism!
	var schism_triggered := false
	var rival_faith_id := 0
	var religion_zeal_delta := 0
	var religion_schism_pressure := 0
	if genre == "religious_tract" and religion_sim != null:
		var anchor: Dictionary = book["anchor"]
		var target_fid := int(anchor.get("faith_id", 0))
		if not religion_sim.faiths.has(target_fid):
			var fkeys := _sorted_int_keys(religion_sim.faiths)
			if not fkeys.is_empty():
				target_fid = fkeys[0]
		if religion_sim.faiths.has(target_fid):
			var f_rec: Dictionary = religion_sim.faiths[target_fid]
			var docs: Dictionary = f_rec["doctrines"]
			religion_zeal_delta = clampi(copies / 25, 4, 24)
			docs["zeal"] = clampi(int(docs["zeal"]) + religion_zeal_delta, ReligionMythsSim.DOCTRINE_MIN, ReligionMythsSim.DOCTRINE_MAX)
			# Construct reforming tract doctrinal divergence pole scaled by print-run reach
			var shift := clampi(45 + copies / 4, 55, 165)
			var reform_docs := {
				"asceticism": clampi(int(docs["asceticism"]) + (shift if int(docs["asceticism"]) <= 0 else -shift), ReligionMythsSim.DOCTRINE_MIN, ReligionMythsSim.DOCTRINE_MAX),
				"charity": clampi(int(docs["charity"]) + (shift if int(docs["charity"]) <= 0 else -shift), ReligionMythsSim.DOCTRINE_MIN, ReligionMythsSim.DOCTRINE_MAX),
				"zeal": clampi(int(docs["zeal"]) + clampi(shift / 2, 25, 70), ReligionMythsSim.DOCTRINE_MIN, ReligionMythsSim.DOCTRINE_MAX),
				"iconoclasm": clampi(int(docs["iconoclasm"]) + (shift if int(docs["iconoclasm"]) <= 0 else -shift), ReligionMythsSim.DOCTRINE_MIN, ReligionMythsSim.DOCTRINE_MAX),
				"afterlife": clampi(int(docs["afterlife"]) + (shift if int(docs["afterlife"]) <= 0 else -shift), ReligionMythsSim.DOCTRINE_MIN, ReligionMythsSim.DOCTRINE_MAX),
			}
			var crisis_sev := clampi(20 + copies / 3, 25, 100)
			var sch_res := religion_sim.evaluate_and_trigger_schism(
				target_fid,
				spread_sids[0] if not spread_sids.is_empty() else home_sid,
				reform_docs,
				{"iconoclast_dispute": crisis_sev, "clergy_corruption": crisis_sev, "war_exhaustion": crisis_sev / 2},
				slot
			)
			if bool(sch_res.get("ok", false)):
				religion_schism_pressure = int(sch_res.get("pressure", 0))
				schism_triggered = bool(sch_res.get("schism_triggered", false))
				rival_faith_id = int(sch_res.get("rival_faith_id", 0))

	# Underground Press: 3x black-market margin, sedition heat, Watch Raid risk & NoticeFeed warrant!
	var sedition_heat_delta_bps := 0
	var watch_raid_risk_bps := 0
	var watch_raided := false
	var confiscated_copies := 0
	var raid_id := 0
	var gross_revenue := int(econ["gross_revenue_cp"])

	if is_banned and underground:
		sedition_heat_delta_bps = clampi(1800 + copies * 12, 2000, 7500)
		sl["sedition_heat_bps"] = clampi(int(sl["sedition_heat_bps"]) + sedition_heat_delta_bps, 0, BPS_SCALE)
		watch_raid_risk_bps = clampi((int(sl["sedition_heat_bps"]) * 65) / 100 + copies * 8, 1200, 9500)
		var raid_roll := RealmRng.draw_int_range(world_seed, edition_id, RealmRng.STREAM_POL_JUSTICE, next_raid_seq, 0, 0, BPS_SCALE - 1)
		watch_raided = raid_roll < watch_raid_risk_bps
		if watch_raided:
			confiscated_copies = maxi(10, copies / 5)  # 20% seized by the watch; 80% still sells at 3x!
			gross_revenue = int(econ["unit_price_cp"]) * (copies - confiscated_copies)
		raid_id = _alloc_id64(RAID_ID_TAG, slot, next_raid_seq)
		next_raid_seq += 1
		sl["warrants_issued"] = int(sl["warrants_issued"]) + 1
		var warrant_rec := {
			"raid_id": raid_id,
			"slot": slot,
			"edition_id": edition_id,
			"book_id": book_id,
			"title": String(book["title"]),
			"settlement_id": home_sid,
			"copies_printed": copies,
			"confiscated_copies": confiscated_copies,
			"watch_raid_risk_bps": watch_raid_risk_bps,
			"watch_raided": watch_raided,
			"sedition_heat_bps": int(sl["sedition_heat_bps"]),
			"tick": current_tick,
		}
		raid_log.append(warrant_rec)
		# Surface sedition warrant & watch raid alert via NoticeFeed!
		var warrant_txt := "SEDITION WARRANT: Clandestine underground press printed %d banned copies of '%s' (%s)!" % [
			copies, String(book["title"]),
			("WATCH RAID seized %d copies" % confiscated_copies) if watch_raided else ("raid risk %d%%" % (watch_raid_risk_bps / 100))
		]
		_emit_notice_deed(slot, "Accuse", home_sid, warrant_txt, {"acted_on": true})
		_emit_notice_event(slot, "event.ThreatEscalated", home_sid, warrant_txt, true)
		_emit_notice_event(slot, "event.BountyPosted", home_sid, warrant_txt, true)
		if watch_raided:
			_emit_notice_event(slot, "event.Seizure", home_sid,
				"Watch raided clandestine press at %s, seizing %d copies of '%s'!" % [
					String((settlements.get(home_sid, {}) as Dictionary).get("name", "the Quarter")),
					confiscated_copies, String(book["title"])
				], true)
		sl["underground_runs"] = int(sl["underground_runs"]) + 1
		sl["black_market_revenue_cp"] = int(sl["black_market_revenue_cp"]) + gross_revenue
	else:
		sl["legal_runs"] = int(sl["legal_runs"]) + 1
		sl["legal_press_revenue_cp"] = int(sl["legal_press_revenue_cp"]) + gross_revenue

	# Net cash settlement for the edition batch
	var net_margin := gross_revenue - total_cost
	sl["coin_cp"] = maxi(0, int(sl["coin_cp"]) + net_margin)

	# Mint named `$i64` specimen Printed Edition into ItemLedger so slot holds a real item!
	var home_name := String((settlements.get(home_sid, {}) as Dictionary).get("name", "Press Quarter"))
	var edition_tag := "Underground Broadside" if (is_banned and underground) else "Printed Edition"
	var display_name := "%s (%d Copies): %s" % [edition_tag, copies, String(book["title"])]
	var ledger_item_id := _mint_book_into_ledger(
		slot, edition_id, book,
		"underground_print" if (is_banned and underground) else "printed_edition",
		display_name, int(econ["unit_price_cp"]), home_name, false
	)

	var ed := {
		"edition_id": edition_id,
		"book_id": book_id,
		"genre": genre,
		"title": String(book["title"]),
		"display_name": display_name,
		"edition_kind": String(econ["edition_kind"]),
		"producer_slot": slot,
		"producer_name": String(sl["display_name"]),
		"copies": copies,
		"confiscated_copies": confiscated_copies,
		"underground": is_banned and underground,
		"unit_price_cp": int(econ["unit_price_cp"]),
		"legal_unit_price_cp": int(econ["legal_unit_price_cp"]),
		"black_market_mult_bps": int(econ["black_market_mult_bps"]),
		"total_cost_cp": total_cost,
		"gross_revenue_cp": gross_revenue,
		"net_margin_cp": net_margin,
		"study_xp_mult_bps": int(econ["study_xp_mult_bps"]),
		"ledger_item_id": ledger_item_id,
		"spread_settlement_ids": spread_sids,
		"literacy_delta_bps": lit_delta,
		"order_delta_bps": ord_delta,
		"unrest_delta_bps": unr_delta,
		"schism_delta_bps": sch_delta,
		"religion_zeal_delta": religion_zeal_delta,
		"religion_schism_pressure": religion_schism_pressure,
		"schism_triggered": schism_triggered,
		"rival_faith_id": rival_faith_id,
		"watch_raid_risk_bps": watch_raid_risk_bps,
		"watch_raided": watch_raided,
		"raid_id": raid_id,
		"produced_tick": current_tick,
		"produced_year": current_year,
	}
	editions[edition_id] = ed
	(book["edition_ids"] as Array).append(edition_id)
	book["print_run_count"] = int(book["print_run_count"]) + 1
	book["total_copies_circulating"] = int(book["total_copies_circulating"]) + (copies - confiscated_copies)

	_grant_edition_ownership(sl, edition_id, book_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Broadside debate NoticeFeed surfacing for religious tracts & satirical pamphlets!
	if genre == "religious_tract" or genre == "satirical_pamphlet":
		var b_msg := "Broadside debate sweeps %d settlements: %d copies of '%s' (%s) posted at every corner!" % [
			spread_sids.size(), copies, String(book["title"]), String(gspec["label"])
		]
		broadside_log.append({
			"tick": current_tick,
			"edition_id": edition_id,
			"book_id": book_id,
			"genre": genre,
			"copies": copies,
			"underground": is_banned and underground,
			"settlements_reached": spread_sids.size(),
			"message": b_msg,
		})
		_emit_notice_event(slot, "event.Riot", home_sid, b_msg, true)
		if genre == "religious_tract":
			_emit_notice_event(slot, "event.GuildSchism", home_sid, b_msg, true)

	command_history.append({
		"op": "lib_print_edition",
		"slot": slot,
		"book_id": book_id,
		"edition_id": edition_id,
		"copies": copies,
		"underground": is_banned and underground,
		"unit_price_cp": int(econ["unit_price_cp"]),
		"spread_count": spread_sids.size(),
		"tick": current_tick,
	})
	return {
		"ok": true,
		"edition_id": edition_id,
		"book_id": book_id,
		"ledger_item_id": ledger_item_id,
		"copies": copies,
		"unit_price_cp": int(econ["unit_price_cp"]),
		"legal_unit_price_cp": int(econ["legal_unit_price_cp"]),
		"black_market_mult_bps": int(econ["black_market_mult_bps"]),
		"net_margin_cp": net_margin,
		"spread_settlement_ids": spread_sids,
		"schism_triggered": schism_triggered,
		"rival_faith_id": rival_faith_id,
		"watch_raid_risk_bps": watch_raid_risk_bps,
		"watch_raided": watch_raided,
		"sedition_heat_bps": int(sl["sedition_heat_bps"]),
		"edition": ed.duplicate(true),
	}


## Grants another player slot a copy of an existing printed/bound edition (e.g., bought at kiosk/bookstall).
func grant_copy_to_slot(slot: int, edition_id: int) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not editions.has(edition_id):
		return {"ok": false, "error": "unknown_edition_id"}
	var ed: Dictionary = editions[edition_id]
	var sl: Dictionary = slots[slot]
	_grant_edition_ownership(sl, edition_id, int(ed["book_id"]))
	return {"ok": true, "slot": slot, "edition_id": edition_id, "book_id": int(ed["book_id"])}


## 4. `lib_study_book`: Read an owned book -> grants deterministic skill XP into ProgressionWorld
##    and unlocks matching lore in WorldCodexModel! Strictly blocks infinite repeat-read XP grinding!
@warning_ignore("integer_division")
func study_book(slot: int, book_id: int, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not books.has(book_id):
		return {"ok": false, "error": "unknown_book_id"}

	var check_err := CommandOps.check_args(&"lib_study_book", {"book_id": book_id})
	if check_err != "":
		return {"ok": false, "error": check_err}

	var sl: Dictionary = slots[slot]
	# Anti-grind repeat-read guard: same book cannot be studied infinitely for XP by the same slot!
	if book_id in (sl["studied_book_ids"] as Array):
		return {
			"ok": false,
			"error": "already_studied_by_slot",
			"slot": slot,
			"book_id": book_id,
		}

	# Verify slot owns at least one edition copy of this book (prefer illuminated manuscript if held!)
	var chosen_ed_id := int(opts.get("edition_id", 0))
	var chosen_ed: Dictionary = {}
	if chosen_ed_id != 0:
		if not (chosen_ed_id in (sl["owned_edition_ids"] as Array)) or not editions.has(chosen_ed_id):
			return {"ok": false, "error": "edition_not_owned_by_slot"}
		if int((editions[chosen_ed_id] as Dictionary)["book_id"]) != book_id:
			return {"ok": false, "error": "edition_book_mismatch"}
		chosen_ed = editions[chosen_ed_id]
	else:
		for eid_v in (sl["owned_edition_ids"] as Array):
			var eid := int(eid_v)
			if not editions.has(eid):
				continue
			var cand: Dictionary = editions[eid]
			if int(cand["book_id"]) != book_id:
				continue
			if chosen_ed.is_empty() or int(cand["study_xp_mult_bps"]) > int(chosen_ed["study_xp_mult_bps"]):
				chosen_ed = cand
				chosen_ed_id = eid

	if chosen_ed.is_empty():
		return {"ok": false, "error": "book_not_owned_by_slot", "slot": slot, "book_id": book_id}

	current_tick += 1
	var book: Dictionary = books[book_id]
	var base_xp := int(book["base_study_xp"])
	var xp_mult_bps := int(chosen_ed["study_xp_mult_bps"])
	var granted_xp := maxi(1, (base_xp * xp_mult_bps) / BPS_SCALE)
	var is_illuminated := String(chosen_ed["edition_kind"]) == "illuminated_manuscript"
	var skill_fam := String(book["skill_family"])
	var skill_act := String(book["skill_action"])

	# 1. Real ProgressionWorld weapon skill XP bridge!
	var prog_xp_gained := 0
	var prog_new_level := 0
	if progression_world != null and progression_world.has_slot(slot):
		var pres := progression_world.weapon_skills.record_combat_use(slot, skill_fam, skill_act, {
			"xp_override": granted_xp,
			"target_kind": "live_foe",
			"tick": current_tick,
		})
		if bool(pres.get("ok", false)):
			prog_xp_gained = int(pres.get("xp_gained", 0))
			prog_new_level = int(pres.get("level", 0))

	# Optional ItemLedger alchemy/craft knowledge bump for alchemical treatises
	if String(book["genre"]) == "alchemical_treatise" and item_ledger != null and item_ledger.is_slot_active(slot):
		var ldst: Dictionary = item_ledger.slot_state(slot)
		var kn: Dictionary = ldst.get("knowledge", {})
		var sks: Dictionary = kn.get("skills", {})
		sks["alchemy"] = minf(100.0, float(sks.get("alchemy", 35.0)) + (5.0 if is_illuminated else 4.0))

	# 2. Real WorldCodexModel lore unlock bridge!
	var codex_entry_id := String(book["codex_entry_id"])
	var codex_unlocked := false
	var codex_already := false
	if codex_model != null and codex_entry_id != "":
		var cres := codex_model.discover_entry(slot, codex_entry_id, "scholarly_treatise", current_tick)
		if bool(cres.get("ok", false)):
			codex_entry_id = String(cres.get("entry_id", codex_entry_id))
			codex_already = bool(cres.get("already_discovered", false))
			codex_unlocked = true

	# Record permanent per-slot study completion (locks repeat-read XP anti-grind!)
	(sl["studied_book_ids"] as Array).append(book_id)
	sl["scholarly_xp"] = int(sl["scholarly_xp"]) + granted_xp
	sl["scholarly_prestige"] = int(sl["scholarly_prestige"]) + (20 if is_illuminated else 10)
	if codex_entry_id != "" and not (codex_entry_id in (sl["unlocked_codex_ids"] as Array)):
		(sl["unlocked_codex_ids"] as Array).append(codex_entry_id)

	var srec := {
		"tick": current_tick,
		"slot": slot,
		"book_id": book_id,
		"edition_id": chosen_ed_id,
		"edition_kind": String(chosen_ed["edition_kind"]),
		"title": String(book["title"]),
		"genre": String(book["genre"]),
		"skill_family": skill_fam,
		"xp_gained": granted_xp,
		"progression_xp_gained": prog_xp_gained,
		"progression_level": prog_new_level,
		"illuminated_bonus_applied": is_illuminated,
		"codex_entry_id": codex_entry_id,
		"codex_unlocked": codex_unlocked,
	}
	(sl["study_log"] as Array).append(srec)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	_emit_notice_event(slot, "event.TechniqueLearned", int(sl["home_settlement_id"]),
		"Studied '%s' (%s): +%d %s XP & unlocked Codex '%s'." % [
			String(book["title"]),
			"Illuminated +25%" if is_illuminated else "Printed",
			granted_xp, skill_fam, codex_entry_id
		], true)

	command_history.append({
		"op": "lib_study_book",
		"slot": slot,
		"book_id": book_id,
		"edition_id": chosen_ed_id,
		"xp_gained": granted_xp,
		"codex_entry_id": codex_entry_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"slot": slot,
		"book_id": book_id,
		"edition_id": chosen_ed_id,
		"xp_gained": granted_xp,
		"progression_xp_gained": prog_xp_gained,
		"progression_level": prog_new_level,
		"skill_family": skill_fam,
		"illuminated_bonus_applied": is_illuminated,
		"codex_entry_id": codex_entry_id,
		"codex_unlocked": codex_unlocked,
		"codex_already_discovered": codex_already,
		"record": srec,
	}


## 5. `lib_ban_pamphlet`: Authorities add a title to the Index of Forbidden Books!
func ban_pamphlet(slot: int, book_id: int, reason: String, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not books.has(book_id):
		return {"ok": false, "error": "unknown_book_id"}
	var clean_reason := reason.strip_edges()
	if clean_reason == "":
		return {"ok": false, "error": "empty_ban_reason"}

	var check_err := CommandOps.check_args(&"lib_ban_pamphlet", {"book_id": book_id, "reason": clean_reason})
	if check_err != "":
		return {"ok": false, "error": check_err}

	var book: Dictionary = books[book_id]
	if bool(book["banned"]) or forbidden_index.has(book_id):
		return {"ok": false, "error": "already_banned", "book_id": book_id, "edict_id": int(book["ban_edict_id"])}

	current_tick += 1
	var sl: Dictionary = slots[slot]
	var edict_id := _alloc_id64(EDICT_ID_TAG, slot, next_edict_seq)
	next_edict_seq += 1

	var anchor: Dictionary = book["anchor"]
	var realm_id := int(opts.get("realm_id", anchor.get("realm_id", 0)))
	var realm_name := String((realms.get(realm_id, {}) as Dictionary).get("name", String(anchor.get("realm_name", "the Crown"))))
	var home_sid := int(sl["home_settlement_id"])

	var edict := {
		"edict_id": edict_id,
		"book_id": book_id,
		"title": String(book["title"]),
		"genre": String(book["genre"]),
		"banned_by_slot": slot,
		"banned_by_name": String(sl["display_name"]),
		"authority_realm_id": realm_id,
		"authority_realm_name": realm_name,
		"reason": clean_reason,
		"ban_tick": current_tick,
		"ban_year": current_year,
		"active": true,
	}
	forbidden_index[book_id] = edict
	book["banned"] = true
	book["ban_edict_id"] = edict_id
	(sl["bans_decreed_ids"] as Array).append(edict_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var ban_txt := "INDEX OF FORBIDDEN BOOKS: '%s' banned by %s (%s) — %s." % [
		String(book["title"]), realm_name, String(sl["display_name"]), clean_reason
	]
	_emit_notice_event(slot, "event.PolicyEnacted", home_sid, ban_txt, true)
	_emit_notice_deed(slot, "Accuse", home_sid, ban_txt, {"acted_on": true})

	command_history.append({
		"op": "lib_ban_pamphlet",
		"slot": slot,
		"book_id": book_id,
		"edict_id": edict_id,
		"reason": clean_reason,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"edict_id": edict_id,
		"book_id": book_id,
		"edict": edict.duplicate(true),
	}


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
		&"lib_compose_treatise":
			return compose_treatise(slot, String(args["genre"]), String(args["title"]), args.get("opts", {}) as Dictionary)
		&"lib_bind_manuscript":
			return bind_manuscript(slot, int(args["book_id"]), args.get("opts", {}) as Dictionary)
		&"lib_print_edition":
			var popts: Dictionary = (args.get("opts", {}) as Dictionary).duplicate(true)
			if args.has("underground"):
				popts["underground"] = bool(args["underground"])
			return print_edition(slot, int(args["book_id"]), int(args["copies"]), popts)
		&"lib_study_book":
			var sopts: Dictionary = (args.get("opts", {}) as Dictionary).duplicate(true)
			if args.has("edition_id"):
				sopts["edition_id"] = int(args["edition_id"])
			return study_book(slot, int(args["book_id"]), sopts)
		&"lib_ban_pamphlet":
			return ban_pamphlet(slot, int(args["book_id"]), String(args["reason"]), args.get("opts", {}) as Dictionary)
		_:
			return {"ok": false, "error": "unsupported_library_op:%s" % String(op)}


func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


# ==============================================================================
# Read-Only Inspection & Query Helpers
# ==============================================================================

func list_books() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bid: int in _sorted_int_keys(books):
		out.append((books[bid] as Dictionary).duplicate(true))
	return out


func list_editions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for eid: int in _sorted_int_keys(editions):
		out.append((editions[eid] as Dictionary).duplicate(true))
	return out


func list_forbidden_books() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bid: int in _sorted_int_keys(forbidden_index):
		out.append((forbidden_index[bid] as Dictionary).duplicate(true))
	return out


func get_settlement_state(settlement_id: int) -> Dictionary:
	if not settlements.has(settlement_id):
		return {}
	return (settlements[settlement_id] as Dictionary).duplicate(true)


# ==============================================================================
# Internal Helpers (ItemLedger Minting & NoticeFeed Bridging)
# ==============================================================================

func _grant_edition_ownership(sl: Dictionary, edition_id: int, book_id: int) -> void:
	if not (edition_id in (sl["owned_edition_ids"] as Array)):
		(sl["owned_edition_ids"] as Array).append(edition_id)
	if not (book_id in (sl["owned_book_ids"] as Array)):
		(sl["owned_book_ids"] as Array).append(book_id)


func _mint_book_into_ledger(
	slot: int,
	edition_id: int,
	book: Dictionary,
	edition_kind: String,
	display_name: String,
	value_cp: int,
	place_name: String,
	promote_item: bool
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot):
		return 0
	var sl: Dictionary = slots[slot]
	var ldst: Dictionary = item_ledger.slot_state(slot)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot)
	var is_ms := edition_kind == "illuminated_manuscript"
	var loot_id := "lib_illuminated_manuscript" if is_ms else "lib_printed_volume"
	var loot_row := {
		"display_name": display_name,
		"book_id": int(book["book_id"]),
		"edition_id": edition_id,
		"genre": String(book["genre"]),
		"edition_kind": edition_kind,
		"codex_entry_id": String(book["codex_entry_id"]),
		"skill_family": String(book["skill_family"]),
		"study_xp_bonus_bps": MANUSCRIPT_STUDY_XP_BONUS_BPS if is_ms else 0,
		"tags": ["library", "book", String(book["genre"]), edition_kind],
		"uses": ["study", "archive", "trade"],
		"doc": "%s — %s" % [display_name, String((book["anchor"] as Dictionary).get("epigraph", ""))],
		"value": float(value_cp),
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": place_name,
		"display_name": display_name,
		"weight_kg": 1.15 if is_ms else 0.35,
		"volume_l": 0.90 if is_ms else 0.30,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": place_name,
	})
	item.record_event(
		"named",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		place_name,
		"%s (%s, appraised %d cp)" % [display_name, String(book["genre_label"]), value_cp]
	)
	if promote_item:
		item.promote(
			"illuminated_gold_leaf_manuscript",
			maxi(current_tick, item_ledger.current_tick),
			current_year,
			int(sl["person_id"]),
			String(sl["display_name"]),
			place_name
		)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	if promote_item:
		item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _emit_notice_event(slot: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot, event_kind, {
		"event_id": (0x16 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.82,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot: int, deed_kind: String, settlement_id: int, text: String, extra: Dictionary = {}) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var ctx := {
		"event_id": (0x17 << 56) | _notice_seq,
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
	}
	for k in extra.keys():
		ctx[k] = extra[k]
	var res := notice_feed.push_deed(slot, deed_kind, ctx)
	return String(res.get("routed", "failed"))


# ==============================================================================
# Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var setl_out: Array = []
	for sid: int in _sorted_int_keys(settlements):
		setl_out.append((settlements[sid] as Dictionary).duplicate(true))

	var realm_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realm_out.append((realms[rid] as Dictionary).duplicate(true))

	var books_out: Array = []
	for bid: int in _sorted_int_keys(books):
		books_out.append((books[bid] as Dictionary).duplicate(true))

	var editions_out: Array = []
	for eid: int in _sorted_int_keys(editions):
		editions_out.append((editions[eid] as Dictionary).duplicate(true))

	var forbid_out: Array = []
	for bid: int in _sorted_int_keys(forbidden_index):
		forbid_out.append((forbidden_index[bid] as Dictionary).duplicate(true))

	var slots_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"next_book_seq": next_book_seq,
		"next_edition_seq": next_edition_seq,
		"next_edict_seq": next_edict_seq,
		"next_raid_seq": next_raid_seq,
		"notice_seq": _notice_seq,
		"settlements": setl_out,
		"realms": realm_out,
		"notables": notables.duplicate(true),
		"chronicle_events": chronicle_events.duplicate(true),
		"myth_anchors": myth_anchors.duplicate(true),
		"books": books_out,
		"editions": editions_out,
		"forbidden_index": forbid_out,
		"raid_log": raid_log.duplicate(true),
		"broadside_log": broadside_log.duplicate(true),
		"command_history": command_history.duplicate(true),
		"slots": slots_out,
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `LibraryPressSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_libraries_sim_format"}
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

	if not (d.get("settlements") is Array) or not (d.get("books") is Array) or not (d.get("editions") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_setls: Dictionary = {}
	for sv in (d["settlements"] as Array):
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_settlement_row"}
		var sd: Dictionary = (sv as Dictionary).duplicate(true)
		new_setls[int(sd["id"])] = sd

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_books: Dictionary = {}
	for bv in (d["books"] as Array):
		if not (bv is Dictionary):
			return {"ok": false, "error": "invalid_book_row"}
		var bd: Dictionary = (bv as Dictionary).duplicate(true)
		new_books[int(bd["book_id"])] = bd

	var new_editions: Dictionary = {}
	for ev in (d["editions"] as Array):
		if not (ev is Dictionary):
			return {"ok": false, "error": "invalid_edition_row"}
		var ed: Dictionary = (ev as Dictionary).duplicate(true)
		new_editions[int(ed["edition_id"])] = ed

	var new_forbid: Dictionary = {}
	for fv in (d.get("forbidden_index", []) as Array):
		if not (fv is Dictionary):
			return {"ok": false, "error": "invalid_edict_row"}
		var fd: Dictionary = (fv as Dictionary).duplicate(true)
		new_forbid[int(fd["book_id"])] = fd

	var new_slots: Dictionary = {}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk).strip_edges()
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sks}
		var sl := sks.to_int()
		if not is_valid_slot(sl):
			return {"ok": false, "error": "slot_out_of_range:%d" % sl}
		var sv: Variant = (d["slots"] as Dictionary)[sk]
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_slot_record:%d" % sl}
		new_slots[sl] = (sv as Dictionary).duplicate(true)

	var new_nots: Array[Dictionary] = []
	for nv in (d.get("notables", []) as Array):
		if nv is Dictionary:
			new_nots.append((nv as Dictionary).duplicate(true))

	var new_cevs: Array[Dictionary] = []
	for cv in (d.get("chronicle_events", []) as Array):
		if cv is Dictionary:
			new_cevs.append((cv as Dictionary).duplicate(true))

	var new_myths: Array[Dictionary] = []
	for mv in (d.get("myth_anchors", []) as Array):
		if mv is Dictionary:
			new_myths.append((mv as Dictionary).duplicate(true))

	var new_raids: Array[Dictionary] = []
	for rv in (d.get("raid_log", []) as Array):
		if rv is Dictionary:
			new_raids.append((rv as Dictionary).duplicate(true))

	var new_broads: Array[Dictionary] = []
	for brv in (d.get("broadside_log", []) as Array):
		if brv is Dictionary:
			new_broads.append((brv as Dictionary).duplicate(true))

	var new_hist: Array[Dictionary] = []
	for hv in (d.get("command_history", []) as Array):
		if hv is Dictionary:
			new_hist.append((hv as Dictionary).duplicate(true))

	# Atomic commit
	world_seed = int(d.get("world_seed", 1))
	current_tick = maxi(0, int(d.get("current_tick", 0)))
	current_year = maxi(1, int(d.get("current_year", 100)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_book_seq = maxi(1, int(d.get("next_book_seq", 1)))
	next_edition_seq = maxi(1, int(d.get("next_edition_seq", 1)))
	next_edict_seq = maxi(1, int(d.get("next_edict_seq", 1)))
	next_raid_seq = maxi(1, int(d.get("next_raid_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	settlements = new_setls
	realms = new_realms
	notables = new_nots
	chronicle_events = new_cevs
	myth_anchors = new_myths
	books = new_books
	editions = new_editions
	forbidden_index = new_forbid
	raid_log = new_raids
	broadside_log = new_broads
	command_history = new_hist
	slots = new_slots
	return {"ok": true, "state_hash": state_hash()}


## Packs this `LibraryPressSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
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
		"game_build": "realmgdx-libraries-press",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "libraries_printing_press_state",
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


## Unpacks & restores a `LibraryPressSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	var sim := LibraryPressSim.new(wseed)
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
