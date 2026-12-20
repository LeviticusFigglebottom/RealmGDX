class_name ReligionMythsSim
extends RefCounted
## Post-M14 Pillar 1: Religion as Doctrines & Generated Myths (`game/post_m14/religion_myths.gd`).
##
## Built strictly on canonical Step 0 `DataRoot`, `RealmRng`, `ChronicleFormat`, `NoticeFeed`,
## `CommandOps`, and live C++ `Chronicle` history:
##   - 5-axis integer doctrine profiles per faith (`asceticism`, `charity`, `zeal`, `iconoclasm`,
##     `afterlife`, each strictly clamped to `-100..+100`).
##   - Procedural creation myths (canonical `data/cultures/_myth.json` 7-beat chain), hero/martyr
##     legends, and miracle canons dynamically anchored to REAL `Chronicle` deeds, notable saints,
##     and settlements.
##   - Deterministic schism pressure computation (L1 doctrine divergence + local crises + zeal +
##     structure heresy rate) -> sectarian split creating a new rival faith ID and bridging
##     `event.GuildSchism` to `NoticeFeed`.
##   - Relic veneration bonuses modulated by `iconoclasm`, `afterlife`, and `charity` axes.
##   - Heresy accusations strictly keyed per `player_slot` (`slot 0` vs `slot 1` isolated) and
##     bridged to `NoticeFeed` (`deed.Accuse` + high-zeal `event.WitchTrial`).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` with SHA-256 checksum &
##     atomic rollback. ZERO raw RNG, ZERO `var_to_bytes`, ZERO player singletons.

const SCHEMA_FORMAT := "post_m14_religion_myths/1"
const MAX_SLOT := 254

const DOCTRINE_AXES: Array[String] = [
	"asceticism",
	"charity",
	"zeal",
	"iconoclasm",
	"afterlife",
]

const DOCTRINE_MIN := -100
const DOCTRINE_MAX := 100
const DEFAULT_SCHISM_THRESHOLD := 500
const MAX_SCHISM_PRESSURE := 1000

const FAITH_ID_TAG := 0x52 << 56  # > 2^53 to exercise lossless $i64 encoding
const MYTH_ID_TAG := 0x53 << 56
const RELIC_ID_TAG := 0x54 << 56
const ACCUSATION_ID_TAG := 0x55 << 56

const COMMAND_OPS := {
	&"pm14_found_faith": {
		"req": ["name", "culture_id", "doctrines"],
		"types": {"name": TYPE_STRING, "culture_id": TYPE_STRING, "doctrines": TYPE_DICTIONARY},
	},
	&"pm14_anchor_myth": {
		"req": ["faith_id", "kind", "title"],
		"types": {"faith_id": TYPE_INT, "kind": TYPE_STRING, "title": TYPE_STRING},
	},
	&"pm14_enshrine_relic": {
		"req": ["faith_id", "settlement_id", "relic_name"],
		"types": {"faith_id": TYPE_INT, "settlement_id": TYPE_INT, "relic_name": TYPE_STRING},
	},
	&"pm14_evaluate_schism": {
		"req": ["faith_id", "settlement_id", "local_doctrines"],
		"types": {"faith_id": TYPE_INT, "settlement_id": TYPE_INT, "local_doctrines": TYPE_DICTIONARY},
	},
	&"pm14_accuse_heresy": {
		"req": ["faith_id", "target_notable_id", "settlement_id", "charge"],
		"types": {"faith_id": TYPE_INT, "target_notable_id": TYPE_INT, "settlement_id": TYPE_INT, "charge": TYPE_STRING},
	},
}

const SECT_EPITHETS: Array[String] = [
	"Reformed", "Purist", "Ascetic", "Covenant", "Lantern",
	"Vigilant", "Unbroken", "Penitent", "Iconoclast", "Radiant",
]

const SECT_NOUNS: Array[String] = [
	"Remnant", "Synod", "Congregation", "Way", "Order",
	"Choir", "Witness", "Schism", "Fellowship", "Canon",
]

const BEAT_PROSE := {
	"before": {
		"grey_sea": "Before the first stones were set, only the Grey Sea rolled beneath an unlit sky",
		"great_silence": "In the beginning lay the Great Silence, when neither bell nor hammer spoke",
		"endless_night": "Before dawn was named, Endless Night shrouded the hollow valleys",
		"the_egg": "All realms slumbered within the Primordial Egg until its shell cracked",
		"the_dreamer": "The world began inside the Dreamer's vigil before waking eyes beheld it",
		"the_long_frost": "Before the hearth was kindled, the Long Frost held ridge and river still",
	},
	"maker": {
		"smith": "and the First Smith struck spark from iron",
		"weaver": "and the Great Weaver drew bright threads across the void",
		"singer": "and the Dawn Singer sang the valleys into shape",
		"twins": "and the Twin Powers divided sun from shadow",
		"great_beast": "and the Great Beast walked the ridges into being",
		"mother_tree": "and the Mother Tree broke the crust with living roots",
		"drowned_giant": "and the Drowned Giant rose from the fathomless tide",
		"fire_wyrm": "and the Fire Wyrm breathed ember over the ash",
	},
	"land": {
		"hammered": "hammering high peaks and valley floors upon the anvil",
		"giant_body": "raising long mountain spines like bones of stone",
		"sung": "pouring clear lakes wherever the chorus lingered",
		"fished_up": "drawing green islands up out of the deep",
		"spilled": "spilling bright rivers from an overturned cup",
		"fallen_sky": "shattering star-glass across the barrens",
		"grown": "spreading ancient timber across every slope",
	},
	"people": {
		"clay": "Mortal folk were shaped from river clay",
		"carved_wood": "Mortal folk were carved from living oak",
		"tears": "Mortal folk were born from sacred tears of mercy",
		"sparks": "Mortal folk leaped forth as bright sparks of the forge",
		"from_beasts": "Mortal folk stepped upright out of the wild herds",
		"dreamed": "Mortal folk were spoken into waking from dream",
		"washed_ashore": "Mortal folk came ashore upon the first tide",
	},
	"wound": {
		"theft_of_fire": "yet sorrow entered through the Theft of Fire",
		"kinslaying": "yet sorrow entered through the First Kinslaying",
		"broken_oath": "yet sorrow entered through a Broken Oath at the threshold",
		"great_hunger": "yet sorrow entered through the Great Hunger of a bitter winter",
		"sleeper_woke": "yet sorrow entered when the Sleeper stirred below",
		"sky_cracked": "yet sorrow entered when the Vault of Sky cracked",
		"first_lie": "yet sorrow entered with the First Lie whispered in court",
	},
	"sundering": {
		"gods_withdrew": "wherefore the Powers withdrew behind the veil of clouds",
		"gods_died": "wherefore the elder Powers fell and left their barrows in the hills",
		"gods_sleep_beneath": "wherefore the Powers sank into slumber beneath stone and root",
		"gods_walk_disguised": "wherefore the Powers walk the highroads disguised as wayfarers",
		"gods_imprisoned": "wherefore the old Powers lie bound in the deepest vaults",
	},
	"promise": {
		"return_at_omen": "promising return when the appointed omen crosses the firmament.",
		"chosen_one": "promising a Chosen Witness to renew the covenant in the hour of trial.",
		"endless_cycle": "promising that every age turns back into renewal through the endless cycle.",
		"final_fire": "promising a Final Fire to try every crown and cleanse the ash.",
		"debt_unpaid": "leaving an unpaid debt remembered in every seasonal offering.",
		"none": "leaving mortal hands to keep the lamps lit by their own steadfastness.",
	},
}

var world_seed: int = 1401
var current_tick: int = 0
var notice_feed: NoticeFeed = null
var systems_religion_enabled: bool = true
var knob_culture_lore_variety: float = 1.0

# Loaded canonical data from data/cultures/{_religion,_myth}.json
var religion_data: Dictionary = {}
var myth_data: Dictionary = {}
var culture_faith_defaults: Dictionary = {}

# Authoritative tables keyed by exact 64-bit int IDs
var faiths: Dictionary = {}          # int faith_id -> Dictionary
var myths: Dictionary = {}           # int myth_id -> Dictionary
var relics: Dictionary = {}          # int relic_id -> Dictionary
var accusations: Array[Dictionary] = []
var schism_log: Array[Dictionary] = []

# Per-slot religious state (strictly isolated: slot 0 vs slot 1)
var _slots: Dictionary = {}          # int slot -> Dictionary

# Monotonic 64-bit serial counters
var _next_faith_serial: int = 1
var _next_myth_serial: int = 1
var _next_relic_serial: int = 1
var _next_accusation_serial: int = 1
var _notice_seq: int = 1


func _init(p_world_seed: int = 1401, p_notice_feed: NoticeFeed = null) -> void:
	world_seed = p_world_seed
	notice_feed = p_notice_feed
	_load_canonical_data()
	register_command_ops()


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("systems.religion"):
		systems_religion_enabled = bool(overrides["systems.religion"])
	if overrides.has("culture.lore_variety"):
		var raw_lv: Variant = overrides["culture.lore_variety"]
		if (raw_lv is float or raw_lv is int) and not (raw_lv is bool) and is_finite(float(raw_lv)):
			knob_culture_lore_variety = clampf(float(raw_lv), 0.0, 2.0)


static func register_command_ops() -> bool:
	var all_ok := true
	for op_name: StringName in COMMAND_OPS.keys():
		var spec: Dictionary = COMMAND_OPS[op_name]
		if not CommandOps.register(op_name, CommandOps.Route.SIM, spec["req"], spec["types"]):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


func _load_canonical_data() -> void:
	religion_data.clear()
	myth_data.clear()
	culture_faith_defaults.clear()

	var rdoc: Variant = DataRoot.load_json("cultures/_religion.json")
	if rdoc is Dictionary:
		religion_data = (rdoc as Dictionary).duplicate(true)

	var mdoc: Variant = DataRoot.load_json("cultures/_myth.json")
	if mdoc is Dictionary:
		myth_data = (mdoc as Dictionary).duplicate(true)

	var idx_doc: Variant = DataRoot.load_json("cultures/_index.json")
	if idx_doc is Dictionary and (idx_doc as Dictionary).get("cultures") is Array:
		for c_v in ((idx_doc as Dictionary)["cultures"] as Array):
			if not (c_v is Dictionary):
				continue
			var cid := String((c_v as Dictionary).get("id", ""))
			if cid == "":
				continue
			var cdoc: Variant = DataRoot.load_json("cultures/%s.json" % cid)
			if cdoc is Dictionary and (cdoc as Dictionary).get("faith") is Dictionary:
				culture_faith_defaults[cid] = ((cdoc as Dictionary)["faith"] as Dictionary).duplicate(true)


# ==============================================================================
# SLOT LIFECYCLE (MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func register_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": true, "slot": slot, "already_registered": true}
	_slots[slot] = {
		"slot": slot,
		"devotion_by_faith": {},   # hex64(faith_id) -> int (-100..100)
		"heresies_accused": [],    # Array[int accusation_id]
		"relics_enshrined": [],    # Array[int relic_id]
		"myths_chronicled": [],    # Array[int myth_id]
		"piety_standing": 0,
	}
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> void:
	_slots.erase(slot)


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(_slots)


func get_slot_state(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	return RealmRng.hash_variant(_slots[slot])


# ==============================================================================
# DOCTRINES & FAITH FOUNDING (5-AXIS INTEGER PROFILE -100..+100)
# ==============================================================================

static func normalize_doctrines(raw: Dictionary) -> Dictionary:
	var out := {}
	for axis: String in DOCTRINE_AXES:
		var v: Variant = raw.get(axis, 0)
		var iv := 0
		if v is int and not (v is bool):
			iv = int(v)
		elif v is float and is_finite(float(v)):
			iv = int(round(float(v)))
		out[axis] = clampi(iv, DOCTRINE_MIN, DOCTRINE_MAX)
	return out


static func doctrine_distance(a: Dictionary, b: Dictionary) -> int:
	var da := normalize_doctrines(a)
	var db := normalize_doctrines(b)
	var dist := 0
	for axis: String in DOCTRINE_AXES:
		dist += absi(int(da[axis]) - int(db[axis]))
	return dist


func _structure_heresy_rate_bp(structure: String) -> int:
	var structs: Dictionary = religion_data.get("structures", {})
	if structs.has(structure) and structs[structure] is Dictionary:
		var hr := float((structs[structure] as Dictionary).get("heresy_rate", 1.0))
		return clampi(int(round(hr * 1000.0)), 100, 3000)
	return 1000


func found_faith(
	name: String,
	culture_id: String,
	doctrines_raw: Dictionary,
	opts: Dictionary = {}
) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled"}
	var clean_name := name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "error": "empty_faith_name"}
	var cid := culture_id.strip_edges().to_lower()
	if cid == "":
		cid = "hearthfolk"

	var docs := normalize_doctrines(doctrines_raw)
	var structure := String(opts.get("structure", ""))
	if structure == "":
		var cdef: Dictionary = culture_faith_defaults.get(cid, {})
		var st_weights: Dictionary = cdef.get("structure", {"pantheon": 1})
		var st_keys: Array[String] = []
		for k in st_weights.keys():
			st_keys.append(String(k))
		st_keys.sort()
		var w_arr: Array = []
		for k: String in st_keys:
			w_arr.append(float(st_weights[k]))
		var picked := RealmRng.pick_weighted(w_arr, world_seed, _next_faith_serial, RealmRng.STREAM_WG_FAITHS, RealmRng.hash_string(cid), 0)
		structure = st_keys[picked] if (picked >= 0 and picked < st_keys.size()) else "pantheon"

	var fid := FAITH_ID_TAG | _next_faith_serial
	_next_faith_serial += 1

	var domains: Array[String] = []
	if opts.get("domains") is Array:
		for dv in (opts["domains"] as Array):
			domains.append(String(dv))
	elif culture_faith_defaults.has(cid):
		var anchors: Array = (culture_faith_defaults[cid] as Dictionary).get("anchors", [])
		for a_v in anchors:
			if a_v is Dictionary and (a_v as Dictionary).get("domains") is Array:
				for d_v in ((a_v as Dictionary)["domains"] as Array):
					var ds := String(d_v)
					if not (ds in domains):
						domains.append(ds)
	if domains.is_empty():
		domains = ["hearth", "harvest", "justice"]

	var adh: Array[int] = []
	if opts.get("settlement_ids") is Array:
		for sv in (opts["settlement_ids"] as Array):
			var sid := int(sv)
			if not (sid in adh):
				adh.append(sid)
		adh.sort()

	var faith := {
		"faith_id": fid,
		"name": clean_name,
		"culture_id": cid,
		"structure": structure,
		"heresy_rate_bp": _structure_heresy_rate_bp(structure),
		"parent_faith_id": int(opts.get("parent_faith_id", 0)),
		"founded_year": int(opts.get("founded_year", current_tick / ChronicleFormat.TICKS_PER_YEAR)),
		"founded_tick": int(opts.get("founded_tick", current_tick)),
		"doctrines": docs,
		"deity_domains": domains,
		"adherent_settlements": adh,
		"schism_pressure": 0,
		"schism_threshold": clampi(int(opts.get("schism_threshold", DEFAULT_SCHISM_THRESHOLD)), 150, 950),
		"is_schism_sect": bool(opts.get("is_schism_sect", false)),
		"active": true,
	}
	faiths[fid] = faith
	return {"ok": true, "faith_id": fid, "faith": faith.duplicate(true)}


## Seeds orthodox faiths deterministically from a live C++ Chronicle world.
func seed_from_chronicle(chronicle_obj: Object, culture_cycle: Array[String] = []) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled", "faith_ids": [] as Array[int], "count": 0}
	if chronicle_obj == null or not chronicle_obj.has_method(&"get_realms"):
		return {"ok": false, "error": "invalid_chronicle"}
	var default_cycle: Array[String] = ["imperial", "hearthfolk", "fjordfolk", "clanfolk"]
	var cycle: Array[String] = culture_cycle if not culture_cycle.is_empty() else default_cycle
	var realms: Array = chronicle_obj.call(&"get_realms")
	var setls: Array = chronicle_obj.call(&"get_settlements")
	var year_now := int(chronicle_obj.call(&"get_year")) if chronicle_obj.has_method(&"get_year") else 0
	current_tick = int(chronicle_obj.call(&"get_tick")) if chronicle_obj.has_method(&"get_tick") else current_tick

	var alive_realms: Array[Dictionary] = []
	for rv in realms:
		if rv is Dictionary and bool((rv as Dictionary).get("alive", false)):
			alive_realms.append(rv as Dictionary)
	alive_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["id"]) < int(b["id"])
	)

	var created_ids: Array[int] = []
	for i in alive_realms.size():
		var r: Dictionary = alive_realms[i]
		var rid := int(r["id"])
		var rname := String(r.get("name", "Realm %d" % i))
		var cid := cycle[i % cycle.size()]
		var adh: Array[int] = []
		for sv in setls:
			if sv is Dictionary and int((sv as Dictionary).get("owner", 0)) == rid:
				adh.append(int((sv as Dictionary)["id"]))
		adh.sort()

		# Deterministic 5-axis doctrine profile grounded in culture + world_seed
		var docs := {}
		for ax_i in DOCTRINE_AXES.size():
			var ax := DOCTRINE_AXES[ax_i]
			var base_v := _culture_doctrine_bias(cid, ax)
			var jitter := RealmRng.draw_int_range(world_seed, rid, RealmRng.STREAM_WG_FAITHS, ax_i + 10, 0, -25, 25)
			if not is_equal_approx(knob_culture_lore_variety, 1.0):
				jitter = int(round(float(jitter) * knob_culture_lore_variety))
			docs[ax] = clampi(base_v + jitter, DOCTRINE_MIN, DOCTRINE_MAX)

		var faith_name := _derive_faith_name(cid, rname, rid)
		var f_res := found_faith(faith_name, cid, docs, {
			"founded_year": year_now,
			"founded_tick": current_tick,
			"settlement_ids": adh,
		})
		if bool(f_res["ok"]):
			var fid := int(f_res["faith_id"])
			created_ids.append(fid)
			generate_creation_myth(fid, chronicle_obj)
	return {"ok": true, "faith_ids": created_ids, "count": created_ids.size()}


static func _culture_doctrine_bias(cid: String, axis: String) -> int:
	match cid:
		"imperial":
			match axis:
				"asceticism": return -15
				"charity": return 10
				"zeal": return 45
				"iconoclasm": return -35
				"afterlife": return 30
		"hearthfolk":
			match axis:
				"asceticism": return -10
				"charity": return 55
				"zeal": return 15
				"iconoclasm": return -45
				"afterlife": return 20
		"fjordfolk":
			match axis:
				"asceticism": return 35
				"charity": return 0
				"zeal": return 40
				"iconoclasm": return 10
				"afterlife": return 65
		"clanfolk":
			match axis:
				"asceticism": return 40
				"charity": return 20
				"zeal": return 35
				"iconoclasm": return 25
				"afterlife": return 50
	return 0


static func _derive_faith_name(cid: String, realm_name: String, realm_id: int) -> String:
	var short_realm := realm_name.replace("The ", "").replace("Kingdom of ", "").replace("Empire of ", "").strip_edges()
	match cid:
		"imperial": return "Solar Canon of %s" % short_realm
		"hearthfolk": return "Hearth Court of %s" % short_realm
		"fjordfolk": return "Sky-Vigil of %s" % short_realm
		"clanfolk": return "Stone-Oath of %s" % short_realm
		_: return "Covenant of %s (%d)" % [short_realm, absi(realm_id) % 97]


# ==============================================================================
# PROCEDURAL CREATION MYTHS, HERO/MARTYR LEGENDS & MIRACLE CANONS
# ==============================================================================

## Generates a canonical 7-beat creation myth from data/cultures/_myth.json anchored to
## real Chronicle settlements and founders!
func generate_creation_myth(faith_id: int, chronicle_obj: Object = null, extra_ctx: Dictionary = {}) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled"}
	if not faiths.has(faith_id):
		return {"ok": false, "error": "unknown_faith_id"}
	var f: Dictionary = faiths[faith_id]
	var docs: Dictionary = f["doctrines"]
	var beats_spec: Array = myth_data.get("beats", [])
	var chosen_beats: Dictionary = {}
	var beat_order: Array[String] = []
	var sacred_hooks: Array[String] = []

	for b_i in beats_spec.size():
		var bdef: Dictionary = beats_spec[b_i]
		var bid := String(bdef.get("id", ""))
		beat_order.append(bid)
		var opts: Array = bdef.get("options", [])
		var valid_tags: Array[String] = []
		var valid_weights: Array = []
		var hook_by_tag: Dictionary = {}

		for o_v in opts:
			if not (o_v is Dictionary):
				continue
			var o: Dictionary = o_v
			var tag := String(o.get("tag", ""))
			if o.get("after") is Dictionary:
				var after_ok := true
				var after_d: Dictionary = o["after"]
				for req_b in after_d.keys():
					var allowed: Array = after_d[req_b]
					if not (String(chosen_beats.get(String(req_b), "")) in allowed):
						after_ok = false
						break
				if not after_ok:
					continue
			var w := float(o.get("w", 1.0))
			# Doctrine weighting gives faiths genuinely distinct mythic cosmologies
			if bid == "maker" and tag == "twins" and String(f["structure"]) == "dualist":
				w *= 2.5
			if bid == "promise" and tag == "final_fire" and int(docs["zeal"]) > 40:
				w *= 2.2
			if bid == "people" and tag == "tears" and int(docs["charity"]) > 35:
				w *= 2.0
			if bid == "sundering" and tag == "gods_died" and int(docs["afterlife"]) > 35:
				w *= 1.8
			valid_tags.append(tag)
			valid_weights.append(maxf(0.1, w))
			if o.has("hook"):
				hook_by_tag[tag] = String(o["hook"])

		if valid_tags.is_empty():
			chosen_beats[bid] = "none"
			continue
		var idx := 0
		if knob_culture_lore_variety <= 0.0:
			# Canonical anchor mode: strictly pick the highest-weight canonical beat option (0 divergence).
			var best_w := -1.0
			for wi in valid_weights.size():
				if float(valid_weights[wi]) > best_w:
					best_w = float(valid_weights[wi])
					idx = wi
		elif is_equal_approx(knob_culture_lore_variety, 1.0):
			idx = RealmRng.pick_weighted(valid_weights, world_seed, faith_id, RealmRng.STREAM_WG_MYTH, b_i, 0)
		else:
			var mod_weights: Array = []
			var exp_p := 1.0 / maxf(0.25, knob_culture_lore_variety)
			for wi in valid_weights.size():
				var wv := pow(maxf(0.1, float(valid_weights[wi])), exp_p)
				if knob_culture_lore_variety > 1.25 and wi == 0 and valid_weights.size() > 1:
					wv *= maxf(0.2, 1.6 - knob_culture_lore_variety * 0.6)
				mod_weights.append(maxf(0.05, wv))
			idx = RealmRng.pick_weighted(mod_weights, world_seed, faith_id, RealmRng.STREAM_WG_MYTH, b_i, int(round(knob_culture_lore_variety * 100.0)))
		var picked_tag := valid_tags[clampi(idx, 0, valid_tags.size() - 1)]
		chosen_beats[bid] = picked_tag
		if hook_by_tag.has(picked_tag):
			sacred_hooks.append("myth:%s.%s->%s" % [bid, picked_tag, String(hook_by_tag[picked_tag])])

	# Anchor to real Chronicle settlement & founding notable if available
	var anchor_setl_id := int(extra_ctx.get("settlement_id", 0))
	var anchor_setl_name := String(extra_ctx.get("settlement_name", ""))
	var anchor_notable_id := int(extra_ctx.get("notable_id", 0))
	var anchor_notable_name := String(extra_ctx.get("notable_name", ""))
	var anchor_event_id := int(extra_ctx.get("chronicle_event_id", 0))

	if chronicle_obj != null:
		if anchor_setl_id == 0 and chronicle_obj.has_method(&"get_settlements"):
			var setls: Array = chronicle_obj.call(&"get_settlements")
			var adh: Array = f["adherent_settlements"]
			for sv in setls:
				if sv is Dictionary:
					var sd: Dictionary = sv
					var sid := int(sd["id"])
					if adh.is_empty() or (sid in adh):
						anchor_setl_id = sid
						anchor_setl_name = String(sd.get("name", "the First Hearth"))
						break
			if anchor_setl_id == 0 and not setls.is_empty() and setls[0] is Dictionary:
				var first_s: Dictionary = setls[0]
				anchor_setl_id = int(first_s["id"])
				anchor_setl_name = String(first_s.get("name", "the First Hearth"))
		if anchor_notable_id == 0 and chronicle_obj.has_method(&"get_notables"):
			var nots: Array = chronicle_obj.call(&"get_notables", 12)
			if not nots.is_empty() and nots[0] is Dictionary:
				anchor_notable_id = int((nots[0] as Dictionary)["id"])
				anchor_notable_name = String((nots[0] as Dictionary).get("name", "the First Witness"))
		if anchor_event_id == 0 and chronicle_obj.has_method(&"events_since"):
			var evs: Array = chronicle_obj.call(&"events_since", 0, 0.0, false)
			if not evs.is_empty() and evs[0] is Dictionary:
				anchor_event_id = int((evs[0] as Dictionary)["id"])

	if anchor_setl_name == "":
		anchor_setl_name = "Highhaven"
	if anchor_notable_name == "":
		anchor_notable_name = "Elder Aldric"

	var prose_parts: Array[String] = []
	for bid: String in ["before", "maker", "land"]:
		var tag := String(chosen_beats.get(bid, ""))
		var line := String((BEAT_PROSE.get(bid, {}) as Dictionary).get(tag, ""))
		if line != "":
			prose_parts.append(line)
	var s1 := ", ".join(prose_parts) + "."
	var s2 := "%s, %s, %s, %s" % [
		String((BEAT_PROSE["people"] as Dictionary).get(String(chosen_beats.get("people", "clay")), "Mortal folk awoke")),
		String((BEAT_PROSE["wound"] as Dictionary).get(String(chosen_beats.get("wound", "broken_oath")), "yet sorrow entered")),
		String((BEAT_PROSE["sundering"] as Dictionary).get(String(chosen_beats.get("sundering", "gods_withdrew")), "so the Powers withdrew")),
		String((BEAT_PROSE["promise"] as Dictionary).get(String(chosen_beats.get("promise", "none")), "leaving hope to mortals.")),
	]
	var anchor_clause := "First inscribed at %s under the witness of %s (%s)." % [
		anchor_setl_name,
		anchor_notable_name,
		ChronicleFormat.format_tick_short(int(f["founded_tick"])),
	]
	var full_text := ChronicleFormat.capitalize_sentences("%s %s %s" % [s1, s2, anchor_clause])

	var mid := MYTH_ID_TAG | _next_myth_serial
	_next_myth_serial += 1
	var rec := {
		"myth_id": mid,
		"faith_id": faith_id,
		"kind": "creation_myth",
		"title": "Canticle of Origins — %s" % String(f["name"]),
		"beats": chosen_beats,
		"sacred_hooks": sacred_hooks,
		"chronicle_event_id": anchor_event_id,
		"notable_id": anchor_notable_id,
		"notable_name": anchor_notable_name,
		"settlement_id": anchor_setl_id,
		"settlement_name": anchor_setl_name,
		"year": int(f["founded_year"]),
		"tick": int(f["founded_tick"]),
		"chronicle_text": full_text,
	}
	myths[mid] = rec
	return {"ok": true, "myth_id": mid, "myth": rec.duplicate(true)}


## Anchors a Hero Legend, Martyr Legend, or Miracle Canon to a real Chronicle event, notable & settlement!
func anchor_historical_canon(
	faith_id: int,
	kind: String,
	title: String,
	event_dict: Dictionary,
	notable_dict: Dictionary,
	settlement_dict: Dictionary,
	slot: int = -1
) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled"}
	if not faiths.has(faith_id):
		return {"ok": false, "error": "unknown_faith_id"}
	if not (kind in ["hero_legend", "martyr_legend", "miracle_canon"]):
		return {"ok": false, "error": "invalid_canon_kind"}
	var clean_title := title.strip_edges()
	if clean_title.is_empty():
		return {"ok": false, "error": "empty_title"}

	var f: Dictionary = faiths[faith_id]
	var ev_id := int(event_dict.get("id", 0))
	var ev_tick := int(event_dict.get("tick", current_tick))
	var ev_year := ev_tick / ChronicleFormat.TICKS_PER_YEAR
	var raw_ev_text := String(event_dict.get("text", "a fateful deed came to pass"))
	var parsed := ChronicleFormat.parse_event_line(raw_ev_text, ev_tick)
	var deed_body := String(parsed["body"])
	if deed_body.is_empty():
		deed_body = raw_ev_text

	var nid := int(notable_dict.get("id", 0))
	var nname := String(notable_dict.get("name", "an unnamed saint"))
	var sid := int(settlement_dict.get("id", int(event_dict.get("place", 0))))
	var sname := String(settlement_dict.get("name", "the sanctum"))
	var date_lbl := ChronicleFormat.format_tick_short(ev_tick)

	var liturgy := ""
	match kind:
		"hero_legend":
			liturgy = "In %s at %s, %s stood unbroken when %s; the %s chants their valour upon feast nights." % [
				date_lbl, sname, nname, deed_body, String(f["name"])
			]
		"martyr_legend":
			liturgy = "Remember %s of %s (%s), who endured the trial of '%s' and sealed the %s in sacrifice." % [
				nname, sname, date_lbl, deed_body, String(f["name"])
			]
		"miracle_canon":
			liturgy = "Miracle attested at %s (%s): through the intercession of %s, '%s' turned to grace before the faithful of %s." % [
				sname, date_lbl, nname, deed_body, String(f["name"])
			]
	liturgy = ChronicleFormat.capitalize_sentences(liturgy)

	var mid := MYTH_ID_TAG | _next_myth_serial
	_next_myth_serial += 1
	var rec := {
		"myth_id": mid,
		"faith_id": faith_id,
		"kind": kind,
		"title": clean_title,
		"beats": {},
		"sacred_hooks": [],
		"chronicle_event_id": ev_id,
		"notable_id": nid,
		"notable_name": nname,
		"settlement_id": sid,
		"settlement_name": sname,
		"year": ev_year,
		"tick": ev_tick,
		"chronicle_text": liturgy,
	}
	myths[mid] = rec

	if slot >= 0 and _slots.has(slot):
		((_slots[slot] as Dictionary)["myths_chronicled"] as Array).append(mid)
		_adjust_slot_devotion(slot, faith_id, 6)

	return {"ok": true, "myth_id": mid, "myth": rec.duplicate(true)}


## Automatically scans live C++ Chronicle events & notables to canonize real historical
## Hero Legends, Martyr Legends, and Miracle Canons anchored to actual Chronicle IDs!
func ingest_chronicle_legends(chronicle_obj: Object, faith_id: int, max_entries: int = 3) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled", "myth_ids": [] as Array[int], "count": 0}
	if chronicle_obj == null or not faiths.has(faith_id):
		return {"ok": false, "error": "invalid_chronicle_or_faith"}
	var evs: Array = chronicle_obj.call(&"events_since", 0, 0.0, true)
	if evs.is_empty():
		evs = chronicle_obj.call(&"events_since", 0, 0.0, false)
	var nots: Array = chronicle_obj.call(&"get_notables", 24)
	var setls: Array = chronicle_obj.call(&"get_settlements")
	var setl_by_id: Dictionary = {}
	for sv in setls:
		if sv is Dictionary:
			setl_by_id[int((sv as Dictionary)["id"])] = sv

	var created: Array[int] = []
	var kinds: Array[String] = ["hero_legend", "martyr_legend", "miracle_canon"]
	var titles: Array[String] = ["Canticle of the Stalwart", "Passion of the Witness", "Miracle of the Preserved Hearth"]

	var picked_evs: Array[Dictionary] = []
	for ev_v in evs:
		if ev_v is Dictionary:
			picked_evs.append(ev_v as Dictionary)
		if picked_evs.size() >= maxi(1, max_entries) * 4:
			break

	for idx in mini(maxi(1, max_entries), kinds.size()):
		var ev_d: Dictionary = {}
		if not picked_evs.is_empty():
			var ev_pos := (idx * 3) % picked_evs.size()
			ev_d = picked_evs[ev_pos]
		var not_d: Dictionary = {}
		if not nots.is_empty():
			not_d = nots[idx % nots.size()] as Dictionary
		var place_id := int(ev_d.get("place", 0))
		var setl_d: Dictionary = setl_by_id.get(place_id, setls[idx % setls.size()] if not setls.is_empty() else {})
		var title_s := "%s (%s)" % [titles[idx], String(setl_d.get("name", "the Valley"))]
		var res := anchor_historical_canon(faith_id, kinds[idx], title_s, ev_d, not_d, setl_d)
		if bool(res["ok"]):
			created.append(int(res["myth_id"]))

	return {"ok": true, "myth_ids": created, "count": created.size()}


func get_myths_for_faith(faith_id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mid: int in _sorted_int_keys(myths):
		var m: Dictionary = myths[mid]
		if int(m["faith_id"]) == faith_id:
			out.append(m.duplicate(true))
	return out


## Produces a deterministic local myth retelling at `settlement_id` governed by `culture.lore_variety`
## (`0.0` = canonical faith anchor with 0 divergence variants; `2.0` = high heterodox retelling spread).
func retell_myth(myth_id: int, settlement_id: int, generation: int = 1) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled"}
	if not myths.has(myth_id):
		return {"ok": false, "error": "unknown_myth_id"}
	var src: Dictionary = myths[myth_id]
	var orig_beats: Dictionary = (src.get("beats", {}) as Dictionary).duplicate(true)
	var gen := maxi(1, generation)
	if knob_culture_lore_variety <= 0.0 or orig_beats.is_empty():
		return {
			"ok": true,
			"myth_id": myth_id,
			"settlement_id": settlement_id,
			"generation": gen,
			"lore_variety": knob_culture_lore_variety,
			"is_canonical": true,
			"divergence_count": 0,
			"divergence_score_bp": 0,
			"mutated_beats": [] as Array[String],
			"beats": orig_beats,
			"chronicle_text": String(src.get("chronicle_text", "")),
		}

	var retold_beats: Dictionary = orig_beats.duplicate(true)
	var mutated_beats: Array[String] = []
	var beat_order: Array[String] = ["before", "maker", "land", "people", "wound", "sundering", "promise"]
	var drift_prob := clampf(0.18 * knob_culture_lore_variety * (1.0 + 0.15 * float(gen - 1)), 0.0, 0.96)
	var min_variants := 0
	if knob_culture_lore_variety >= 1.5:
		min_variants = mini(beat_order.size(), 3 + mini(2, gen - 1))

	for bi in beat_order.size():
		var bid := beat_order[bi]
		if not retold_beats.has(bid) or not BEAT_PROSE.has(bid):
			continue
		var cur_tag := String(retold_beats[bid])
		var pool_d: Dictionary = BEAT_PROSE[bid]
		var alts: Array[String] = []
		for tk in pool_d.keys():
			var ts := String(tk)
			if ts != cur_tag:
				alts.append(ts)
		alts.sort()
		if alts.is_empty():
			continue
		var roll := RealmRng.draw_float01(world_seed, myth_id ^ settlement_id, RealmRng.STREAM_WG_MYTH, 500 + gen * 16 + bi, 0)
		var force_drift := mutated_beats.size() < min_variants and (beat_order.size() - bi) <= (min_variants - mutated_beats.size())
		if roll < drift_prob or force_drift:
			var pick := RealmRng.draw_int_range(world_seed, myth_id ^ settlement_id, RealmRng.STREAM_WG_MYTH, 600 + gen * 16 + bi, 1, 0, alts.size() - 1)
			retold_beats[bid] = alts[pick]
			mutated_beats.append(bid)

	var prose_parts: Array[String] = []
	for bid: String in ["before", "maker", "land"]:
		var line := String((BEAT_PROSE.get(bid, {}) as Dictionary).get(String(retold_beats.get(bid, "")), ""))
		if line != "":
			prose_parts.append(line)
	var s1 := ", ".join(prose_parts) + "."
	var s2 := "%s, %s, %s, %s" % [
		String((BEAT_PROSE["people"] as Dictionary).get(String(retold_beats.get("people", "clay")), "Mortal folk awoke")),
		String((BEAT_PROSE["wound"] as Dictionary).get(String(retold_beats.get("wound", "broken_oath")), "yet sorrow entered")),
		String((BEAT_PROSE["sundering"] as Dictionary).get(String(retold_beats.get("sundering", "gods_withdrew")), "so the Powers withdrew")),
		String((BEAT_PROSE["promise"] as Dictionary).get(String(retold_beats.get("promise", "none")), "leaving hope to mortals.")),
	]
	var retold_text := ChronicleFormat.capitalize_sentences("%s %s" % [s1, s2]) if not mutated_beats.is_empty() else String(src.get("chronicle_text", ""))
	@warning_ignore("integer_division")
	var div_bp := (mutated_beats.size() * 10000) / maxi(1, beat_order.size())
	return {
		"ok": true,
		"myth_id": myth_id,
		"settlement_id": settlement_id,
		"generation": gen,
		"lore_variety": knob_culture_lore_variety,
		"is_canonical": mutated_beats.is_empty(),
		"divergence_count": mutated_beats.size(),
		"divergence_score_bp": div_bp,
		"mutated_beats": mutated_beats,
		"beats": retold_beats,
		"chronicle_text": retold_text,
	}


# ==============================================================================
# RELIC VENERATION BONUSES (MODULATED BY ICONOCLASM / AFTERLIFE / CHARITY)
# ==============================================================================

func enshrine_relic(
	faith_id: int,
	settlement_id: int,
	relic_name: String,
	saint_notable_id: int = 0,
	myth_id: int = 0,
	tier: int = 2,
	slot: int = -1
) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled"}
	if not faiths.has(faith_id):
		return {"ok": false, "error": "unknown_faith_id"}
	var clean_name := relic_name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "error": "empty_relic_name"}
	var cl_tier := clampi(tier, 1, 3)

	var f: Dictionary = faiths[faith_id]
	var docs: Dictionary = f["doctrines"]
	var iconoclasm := int(docs["iconoclasm"])
	var afterlife := int(docs["afterlife"])
	var charity := int(docs["charity"])

	# High iconoclasm (> +40) suppresses graven relic veneration; negative iconoclasm amplifies it!
	var icon_factor_bp := clampi(10000 - iconoclasm * 75, 1500, 17500)
	var base_morale := 300 * cl_tier
	var base_unrest := 250 * cl_tier
	var base_ward := 200 * cl_tier

	var pilgrim_morale_bp := int((base_morale * icon_factor_bp) / 10000) + maxi(0, charity * 3)
	var unrest_dampen_bp := int((base_unrest * icon_factor_bp) / 10000) + maxi(0, afterlife * 2)
	var sanctity_ward_bp := int((base_ward * icon_factor_bp) / 10000) + maxi(0, afterlife * 4)
	var iconoclast_penalty := iconoclasm > 40

	var rid := RELIC_ID_TAG | _next_relic_serial
	_next_relic_serial += 1
	var rec := {
		"relic_id": rid,
		"faith_id": faith_id,
		"settlement_id": settlement_id,
		"name": clean_name,
		"saint_notable_id": saint_notable_id,
		"myth_id": myth_id,
		"tier": cl_tier,
		"pilgrim_morale_bp": pilgrim_morale_bp,
		"unrest_dampen_bp": unrest_dampen_bp,
		"sanctity_ward_bp": sanctity_ward_bp,
		"iconoclast_penalty_applied": iconoclast_penalty,
		"enshrined_tick": current_tick,
	}
	relics[rid] = rec

	if slot >= 0 and _slots.has(slot):
		((_slots[slot] as Dictionary)["relics_enshrined"] as Array).append(rid)
		_adjust_slot_devotion(slot, faith_id, 10 if not iconoclast_penalty else -4)
		_push_notice_deed(slot, "Consecrate", settlement_id, "Enshrined relic '%s' for %s." % [clean_name, String(f["name"])])

	return {"ok": true, "relic_id": rid, "relic": rec.duplicate(true)}


func compute_relic_veneration(settlement_id: int) -> Dictionary:
	if not systems_religion_enabled:
		return {
			"settlement_id": settlement_id,
			"relic_count": 0,
			"pilgrim_morale_bp": 0,
			"unrest_dampen_bp": 0,
			"sanctity_ward_bp": 0,
			"iconoclast_penalties": 0,
			"religion_disabled": true,
		}
	var morale_bp := 0
	var unrest_bp := 0
	var ward_bp := 0
	var count := 0
	var icon_penalties := 0
	for rid: int in _sorted_int_keys(relics):
		var r: Dictionary = relics[rid]
		if int(r["settlement_id"]) != settlement_id:
			continue
		count += 1
		morale_bp += int(r["pilgrim_morale_bp"])
		unrest_bp += int(r["unrest_dampen_bp"])
		ward_bp += int(r["sanctity_ward_bp"])
		if bool(r["iconoclast_penalty_applied"]):
			icon_penalties += 1
	return {
		"settlement_id": settlement_id,
		"relic_count": count,
		"pilgrim_morale_bp": morale_bp,
		"unrest_dampen_bp": unrest_bp,
		"sanctity_ward_bp": ward_bp,
		"iconoclast_penalties": icon_penalties,
	}


# ==============================================================================
# SCHISM PRESSURE & DETERMINISTIC SECTARIAN SPLIT
# ==============================================================================

## Pure integer computation of schism pressure from doctrine distance + local crises + zeal + structure rate.
func compute_schism_pressure(faith_id: int, local_doctrines: Dictionary, crisis_factors: Dictionary = {}) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled"}
	if not faiths.has(faith_id):
		return {"ok": false, "error": "unknown_faith_id"}
	var f: Dictionary = faiths[faith_id]
	var parent_docs: Dictionary = f["doctrines"]
	var dist := doctrine_distance(parent_docs, local_doctrines)  # 0..1000

	var famine_sev := clampi(int(crisis_factors.get("famine_severity", 0)), 0, 100)
	var war_sev := clampi(int(crisis_factors.get("war_exhaustion", 0)), 0, 100)
	var plague_sev := clampi(int(crisis_factors.get("plague_severity", 0)), 0, 100)
	var icon_dispute := clampi(int(crisis_factors.get("iconoclast_dispute", 0)), 0, 100)
	var corruption := clampi(int(crisis_factors.get("clergy_corruption", 0)), 0, 100)

	var crisis_total := int((famine_sev * 12 + war_sev * 10 + plague_sev * 14 + icon_dispute * 16 + corruption * 12) / 10)
	var zeal_amp_bp := 10000 + maxi(0, int(parent_docs["zeal"])) * 35  # high zeal turns disputes brittle!
	var struct_rate_bp := int(f.get("heresy_rate_bp", 1000))           # 300..1500 (1000 = 1.0x)

	var raw_pressure := int(((dist + crisis_total) * zeal_amp_bp) / 10000)
	var scaled_pressure := clampi(int((raw_pressure * struct_rate_bp) / 1000), 0, MAX_SCHISM_PRESSURE)
	var threshold := int(f.get("schism_threshold", DEFAULT_SCHISM_THRESHOLD))

	return {
		"ok": true,
		"faith_id": faith_id,
		"doctrine_distance": dist,
		"crisis_score": crisis_total,
		"pressure": scaled_pressure,
		"threshold": threshold,
		"would_schism": scaled_pressure >= threshold,
	}


## Evaluates schism pressure at a settlement; when pressure >= threshold, deterministically splits
## a new rival sectarian faith ID, transfers the settlement, and notifies NoticeFeed (`GuildSchism`).
func evaluate_and_trigger_schism(
	faith_id: int,
	settlement_id: int,
	local_doctrines: Dictionary,
	crisis_factors: Dictionary = {},
	slot: int = -1
) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled"}
	var calc := compute_schism_pressure(faith_id, local_doctrines, crisis_factors)
	if not bool(calc["ok"]):
		return calc

	var f: Dictionary = faiths[faith_id]
	var pressure := int(calc["pressure"])
	var threshold := int(calc["threshold"])
	f["schism_pressure"] = maxi(int(f["schism_pressure"]), pressure)

	if pressure < threshold:
		return {
			"ok": true,
			"schism_triggered": false,
			"parent_faith_id": faith_id,
			"rival_faith_id": 0,
			"pressure": pressure,
			"threshold": threshold,
			"doctrine_distance": int(calc["doctrine_distance"]),
			"crisis_score": int(calc["crisis_score"]),
		}

	# Deterministic sectarian split: generate new rival faith ID with shifted doctrines!
	var local_norm := normalize_doctrines(local_doctrines)
	var parent_docs: Dictionary = f["doctrines"]
	var new_docs := {}
	for axis: String in DOCTRINE_AXES:
		var pv := int(parent_docs[axis])
		var lv := int(local_norm[axis])
		# Schismatics crystallize 75% toward the local reform/divergence pole
		new_docs[axis] = clampi(int((pv + lv * 3) / 4), DOCTRINE_MIN, DOCTRINE_MAX)
	# Ensure schism sect has distinct zeal so sectarian rivalry stays legible
	new_docs["zeal"] = clampi(maxi(int(new_docs["zeal"]), int(parent_docs["zeal"]) + 15), DOCTRINE_MIN, DOCTRINE_MAX)

	var ep_idx := RealmRng.draw_int_range(world_seed, faith_id ^ settlement_id, RealmRng.STREAM_WG_FAITHS, _next_faith_serial, 0, 0, SECT_EPITHETS.size() - 1)
	var nn_idx := RealmRng.draw_int_range(world_seed, faith_id ^ settlement_id, RealmRng.STREAM_WG_FAITHS, _next_faith_serial, 1, 0, SECT_NOUNS.size() - 1)
	var base_short := String(f["name"]).get_slice(" of ", 1)
	if base_short == "":
		base_short = String(f["name"])
	var rival_name := "%s %s of %s" % [SECT_EPITHETS[ep_idx], SECT_NOUNS[nn_idx], base_short]

	var rival_res := found_faith(rival_name, String(f["culture_id"]), new_docs, {
		"structure": String(f["structure"]),
		"parent_faith_id": faith_id,
		"founded_year": current_tick / ChronicleFormat.TICKS_PER_YEAR,
		"founded_tick": current_tick,
		"settlement_ids": [settlement_id],
		"is_schism_sect": true,
		"domains": (f["deity_domains"] as Array).duplicate(),
	})
	if not bool(rival_res["ok"]):
		return rival_res
	var rival_id := int(rival_res["faith_id"])

	# Remove settlement from parent orthodoxy and vent parent schism pressure partially
	var adh: Array = f["adherent_settlements"]
	adh.erase(settlement_id)
	f["schism_pressure"] = maxi(0, pressure - int(threshold / 2))

	var entry := {
		"tick": current_tick,
		"year": current_tick / ChronicleFormat.TICKS_PER_YEAR,
		"parent_faith_id": faith_id,
		"parent_faith_name": String(f["name"]),
		"rival_faith_id": rival_id,
		"rival_faith_name": rival_name,
		"settlement_id": settlement_id,
		"pressure": pressure,
		"threshold": threshold,
		"doctrine_distance": int(calc["doctrine_distance"]),
		"crisis_score": int(calc["crisis_score"]),
	}
	schism_log.append(entry)

	# Bridge schism notification to NoticeFeed (strictly to slot if specified, else all registered slots)
	var summary := "Sectarian schism! %s has broken from %s (pressure %d/%d)." % [
		rival_name, String(f["name"]), pressure, threshold
	]
	if slot >= 0:
		_push_notice_event(slot, "GuildSchism", settlement_id, summary, true)
	else:
		for s: int in active_slots():
			_push_notice_event(s, "GuildSchism", settlement_id, summary, false)

	return {
		"ok": true,
		"schism_triggered": true,
		"parent_faith_id": faith_id,
		"rival_faith_id": rival_id,
		"rival_faith_name": rival_name,
		"rival_doctrines": new_docs,
		"pressure": pressure,
		"threshold": threshold,
		"doctrine_distance": int(calc["doctrine_distance"]),
		"crisis_score": int(calc["crisis_score"]),
	}


# ==============================================================================
# HERESY ACCUSATIONS BRIDGED TO NoticeFeed
# ==============================================================================

func accuse_heresy(
	slot: int,
	faith_id: int,
	target_notable_id: int,
	settlement_id: int,
	charge: String,
	target_name: String = "",
	evidence_strength: int = 50
) -> Dictionary:
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled"}
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not faiths.has(faith_id):
		return {"ok": false, "error": "unknown_faith_id"}
	var clean_charge := charge.strip_edges()
	if clean_charge.is_empty():
		return {"ok": false, "error": "empty_charge"}

	var f: Dictionary = faiths[faith_id]
	var docs: Dictionary = f["doctrines"]
	var zeal := int(docs["zeal"])
	var charity := int(docs["charity"])
	var ev_clamped := clampi(evidence_strength, 0, 100)

	# Inquisition verdict score: evidence + zeal - mercy/charity softening + deterministic roll
	var aid := ACCUSATION_ID_TAG | _next_accusation_serial
	_next_accusation_serial += 1
	var roll := RealmRng.draw_int_range(world_seed, target_notable_id, RealmRng.STREAM_POL_VERDICT, _next_accusation_serial, 0, -15, 15)
	var score := ev_clamped + int(zeal / 3) - int(maxi(0, charity) / 5) + roll
	var acted_on := score >= 45
	var trial_escalated := acted_on and (zeal >= 35 or score >= 75)
	var verdict := "inquisition_trial" if trial_escalated else ("censured" if acted_on else "dismissed")

	var tname := target_name.strip_edges()
	if tname == "":
		tname = "Notable #%d" % (absi(target_notable_id) % 10000)

	var rec := {
		"accusation_id": aid,
		"slot": slot,
		"faith_id": faith_id,
		"faith_name": String(f["name"]),
		"target_notable_id": target_notable_id,
		"target_name": tname,
		"settlement_id": settlement_id,
		"charge": clean_charge,
		"evidence_strength": ev_clamped,
		"score": score,
		"acted_on": acted_on,
		"trial_escalated": trial_escalated,
		"verdict": verdict,
		"tick": current_tick,
	}
	accusations.append(rec)

	var st: Dictionary = _slots[slot]
	(st["heresies_accused"] as Array).append(aid)
	if acted_on:
		_adjust_slot_devotion(slot, faith_id, 12)
		st["piety_standing"] = int(st["piety_standing"]) + 8
	else:
		_adjust_slot_devotion(slot, faith_id, -6)
		st["piety_standing"] = int(st["piety_standing"]) - 4

	var msg := "Heresy accusation against %s (%s): %s — %s." % [tname, String(f["name"]), clean_charge, verdict]
	var deed_routed := _push_notice_deed(slot, "Accuse", settlement_id, msg, {"acted_on": acted_on})
	var trial_routed := "none"
	if trial_escalated:
		trial_routed = _push_notice_event(slot, "WitchTrial", settlement_id, "Inquisition tribunal convened for %s on charge of %s." % [tname, clean_charge], true)

	return {
		"ok": true,
		"accusation_id": aid,
		"verdict": verdict,
		"acted_on": acted_on,
		"trial_escalated": trial_escalated,
		"score": score,
		"notice_deed_routed": deed_routed,
		"notice_trial_routed": trial_routed,
		"record": rec.duplicate(true),
	}


func _adjust_slot_devotion(slot: int, faith_id: int, delta: int) -> void:
	if not _slots.has(slot):
		return
	var dev: Dictionary = (_slots[slot] as Dictionary)["devotion_by_faith"]
	var fk := RealmRng.to_hex64(faith_id)
	dev[fk] = clampi(int(dev.get(fk, 0)) + delta, -100, 100)


func _push_notice_deed(slot: int, deed_kind: String, settlement_id: int, text: String, extra: Dictionary = {}) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var ctx := {
		"event_id": (0x56 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 5) * 1000,
		"importance": 0.78,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"acted_on": true,
		"text": text,
	}
	for k in extra.keys():
		ctx[k] = extra[k]
	var res := notice_feed.push_deed(slot, deed_kind, ctx)
	return String(res.get("routed", "failed"))


func _push_notice_event(slot: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot, event_kind, {
		"event_id": (0x57 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 5) * 1000,
		"importance": 0.85,
		"player_caused": player_caused,
		"text": text,
		"toast_when_override": true,
	})
	return String(res.get("routed", "failed"))


# ==============================================================================
# CommandOps DISPATCH
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	if not systems_religion_enabled:
		return {"ok": false, "error": "religion_disabled"}
	var args: Dictionary = cmd.args
	match cmd.op:
		&"pm14_found_faith":
			return found_faith(String(args["name"]), String(args["culture_id"]), args["doctrines"] as Dictionary, args.get("opts", {}) as Dictionary)
		&"pm14_anchor_myth":
			return anchor_historical_canon(
				int(args["faith_id"]),
				String(args["kind"]),
				String(args["title"]),
				args.get("event", {}) as Dictionary,
				args.get("notable", {}) as Dictionary,
				args.get("settlement", {}) as Dictionary,
				cmd.slot
			)
		&"pm14_enshrine_relic":
			return enshrine_relic(
				int(args["faith_id"]),
				int(args["settlement_id"]),
				String(args["relic_name"]),
				int(args.get("saint_notable_id", 0)),
				int(args.get("myth_id", 0)),
				int(args.get("tier", 2)),
				cmd.slot
			)
		&"pm14_evaluate_schism":
			return evaluate_and_trigger_schism(
				int(args["faith_id"]),
				int(args["settlement_id"]),
				args["local_doctrines"] as Dictionary,
				args.get("crisis_factors", {}) as Dictionary,
				cmd.slot
			)
		&"pm14_accuse_heresy":
			return accuse_heresy(
				cmd.slot,
				int(args["faith_id"]),
				int(args["target_notable_id"]),
				int(args["settlement_id"]),
				String(args["charge"]),
				String(args.get("target_name", "")),
				int(args.get("evidence_strength", 50))
			)
		_:
			return {"ok": false, "error": "unsupported_religion_op:%s" % String(cmd.op)}


# ==============================================================================
# DETERMINISTIC HASH & LOSSLESS $i64 PERSISTENCE (export_state_dict / import_state_dict)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var faiths_out: Array = []
	for fid: int in _sorted_int_keys(faiths):
		var f: Dictionary = faiths[fid]
		var adh_hex: Array = []
		for sid in (f["adherent_settlements"] as Array):
			adh_hex.append(RealmRng.to_hex64(int(sid)))
		faiths_out.append({
			"faith_id_i64": RealmRng.to_hex64(fid),
			"name": String(f["name"]),
			"culture_id": String(f["culture_id"]),
			"structure": String(f["structure"]),
			"heresy_rate_bp": int(f["heresy_rate_bp"]),
			"parent_faith_id_i64": RealmRng.to_hex64(int(f["parent_faith_id"])),
			"founded_year": int(f["founded_year"]),
			"founded_tick_i64": RealmRng.to_hex64(int(f["founded_tick"])),
			"doctrines": (f["doctrines"] as Dictionary).duplicate(true),
			"deity_domains": (f["deity_domains"] as Array).duplicate(),
			"adherent_settlements_i64": adh_hex,
			"schism_pressure": int(f["schism_pressure"]),
			"schism_threshold": int(f["schism_threshold"]),
			"is_schism_sect": bool(f["is_schism_sect"]),
			"active": bool(f["active"]),
		})

	var myths_out: Array = []
	for mid: int in _sorted_int_keys(myths):
		var m: Dictionary = myths[mid]
		myths_out.append({
			"myth_id_i64": RealmRng.to_hex64(mid),
			"faith_id_i64": RealmRng.to_hex64(int(m["faith_id"])),
			"kind": String(m["kind"]),
			"title": String(m["title"]),
			"beats": (m["beats"] as Dictionary).duplicate(true),
			"sacred_hooks": (m["sacred_hooks"] as Array).duplicate(),
			"chronicle_event_id_i64": RealmRng.to_hex64(int(m["chronicle_event_id"])),
			"notable_id_i64": RealmRng.to_hex64(int(m["notable_id"])),
			"notable_name": String(m["notable_name"]),
			"settlement_id_i64": RealmRng.to_hex64(int(m["settlement_id"])),
			"settlement_name": String(m["settlement_name"]),
			"year": int(m["year"]),
			"tick_i64": RealmRng.to_hex64(int(m["tick"])),
			"chronicle_text": String(m["chronicle_text"]),
		})

	var relics_out: Array = []
	for rid: int in _sorted_int_keys(relics):
		var r: Dictionary = relics[rid]
		relics_out.append({
			"relic_id_i64": RealmRng.to_hex64(rid),
			"faith_id_i64": RealmRng.to_hex64(int(r["faith_id"])),
			"settlement_id_i64": RealmRng.to_hex64(int(r["settlement_id"])),
			"name": String(r["name"]),
			"saint_notable_id_i64": RealmRng.to_hex64(int(r["saint_notable_id"])),
			"myth_id_i64": RealmRng.to_hex64(int(r["myth_id"])),
			"tier": int(r["tier"]),
			"pilgrim_morale_bp": int(r["pilgrim_morale_bp"]),
			"unrest_dampen_bp": int(r["unrest_dampen_bp"]),
			"sanctity_ward_bp": int(r["sanctity_ward_bp"]),
			"iconoclast_penalty_applied": bool(r["iconoclast_penalty_applied"]),
			"enshrined_tick_i64": RealmRng.to_hex64(int(r["enshrined_tick"])),
		})

	var acc_out: Array = []
	for a: Dictionary in accusations:
		acc_out.append({
			"accusation_id_i64": RealmRng.to_hex64(int(a["accusation_id"])),
			"slot": int(a["slot"]),
			"faith_id_i64": RealmRng.to_hex64(int(a["faith_id"])),
			"faith_name": String(a["faith_name"]),
			"target_notable_id_i64": RealmRng.to_hex64(int(a["target_notable_id"])),
			"target_name": String(a["target_name"]),
			"settlement_id_i64": RealmRng.to_hex64(int(a["settlement_id"])),
			"charge": String(a["charge"]),
			"evidence_strength": int(a["evidence_strength"]),
			"score": int(a["score"]),
			"acted_on": bool(a["acted_on"]),
			"trial_escalated": bool(a["trial_escalated"]),
			"verdict": String(a["verdict"]),
			"tick_i64": RealmRng.to_hex64(int(a["tick"])),
		})

	var schisms_out: Array = []
	for sc: Dictionary in schism_log:
		schisms_out.append({
			"tick_i64": RealmRng.to_hex64(int(sc["tick"])),
			"year": int(sc["year"]),
			"parent_faith_id_i64": RealmRng.to_hex64(int(sc["parent_faith_id"])),
			"parent_faith_name": String(sc["parent_faith_name"]),
			"rival_faith_id_i64": RealmRng.to_hex64(int(sc["rival_faith_id"])),
			"rival_faith_name": String(sc["rival_faith_name"]),
			"settlement_id_i64": RealmRng.to_hex64(int(sc["settlement_id"])),
			"pressure": int(sc["pressure"]),
			"threshold": int(sc["threshold"]),
			"doctrine_distance": int(sc["doctrine_distance"]),
			"crisis_score": int(sc["crisis_score"]),
		})

	var slots_out := {}
	for s: int in active_slots():
		var st: Dictionary = _slots[s]
		var ha: Array = []
		for x in (st["heresies_accused"] as Array):
			ha.append(RealmRng.to_hex64(int(x)))
		var re: Array = []
		for x in (st["relics_enshrined"] as Array):
			re.append(RealmRng.to_hex64(int(x)))
		var mc: Array = []
		for x in (st["myths_chronicled"] as Array):
			mc.append(RealmRng.to_hex64(int(x)))
		slots_out[str(s)] = {
			"slot": s,
			"devotion_by_faith": (st["devotion_by_faith"] as Dictionary).duplicate(true),
			"heresies_accused_i64": ha,
			"relics_enshrined_i64": re,
			"myths_chronicled_i64": mc,
			"piety_standing": int(st["piety_standing"]),
		}

	var body := {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"systems_religion_enabled": systems_religion_enabled,
		"next_faith_serial": _next_faith_serial,
		"next_myth_serial": _next_myth_serial,
		"next_relic_serial": _next_relic_serial,
		"next_accusation_serial": _next_accusation_serial,
		"notice_seq": _notice_seq,
		"faiths": faiths_out,
		"myths": myths_out,
		"relics": relics_out,
		"accusations": acc_out,
		"schism_log": schisms_out,
		"slots": slots_out,
	}
	if not is_equal_approx(knob_culture_lore_variety, 1.0):
		body["knob_culture_lore_variety_bps"] = clampi(int(round(knob_culture_lore_variety * 10000.0)), 0, 20000)
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_religion_format"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	if not bool(p_seed["ok"]) or not bool(p_tick["ok"]) or int(p_tick["value"]) < 0:
		return {"ok": false, "error": "invalid_header_hex64"}

	# Stage everything off-line for atomic commit/rollback
	var new_faiths: Dictionary = {}
	if not (d.get("faiths") is Array):
		return {"ok": false, "error": "missing_faiths"}
	for fv in (d["faiths"] as Array):
		if not (fv is Dictionary):
			return {"ok": false, "error": "invalid_faith_entry"}
		var fd: Dictionary = fv
		var pfid := RealmRng.from_hex64(fd.get("faith_id_i64", null))
		var ppid := RealmRng.from_hex64(fd.get("parent_faith_id_i64", null))
		var pft := RealmRng.from_hex64(fd.get("founded_tick_i64", null))
		if not (bool(pfid["ok"]) and bool(ppid["ok"]) and bool(pft["ok"])):
			return {"ok": false, "error": "invalid_faith_hex64"}
		var adh: Array[int] = []
		for sh in (fd.get("adherent_settlements_i64", []) as Array):
			var ps := RealmRng.from_hex64(sh)
			if not bool(ps["ok"]):
				return {"ok": false, "error": "invalid_adherent_hex64"}
			adh.append(int(ps["value"]))
		var doms: Array[String] = []
		for dv in (fd.get("deity_domains", []) as Array):
			doms.append(String(dv))
		var fid := int(pfid["value"])
		new_faiths[fid] = {
			"faith_id": fid,
			"name": String(fd.get("name", "")),
			"culture_id": String(fd.get("culture_id", "hearthfolk")),
			"structure": String(fd.get("structure", "pantheon")),
			"heresy_rate_bp": int(fd.get("heresy_rate_bp", 1000)),
			"parent_faith_id": int(ppid["value"]),
			"founded_year": int(fd.get("founded_year", 0)),
			"founded_tick": int(pft["value"]),
			"doctrines": normalize_doctrines(fd.get("doctrines", {}) as Dictionary),
			"deity_domains": doms,
			"adherent_settlements": adh,
			"schism_pressure": int(fd.get("schism_pressure", 0)),
			"schism_threshold": int(fd.get("schism_threshold", DEFAULT_SCHISM_THRESHOLD)),
			"is_schism_sect": bool(fd.get("is_schism_sect", false)),
			"active": bool(fd.get("active", true)),
		}

	var new_myths: Dictionary = {}
	if not (d.get("myths") is Array):
		return {"ok": false, "error": "missing_myths"}
	for mv in (d["myths"] as Array):
		if not (mv is Dictionary):
			return {"ok": false, "error": "invalid_myth_entry"}
		var md: Dictionary = mv
		var pmid := RealmRng.from_hex64(md.get("myth_id_i64", null))
		var pfid := RealmRng.from_hex64(md.get("faith_id_i64", null))
		var peid := RealmRng.from_hex64(md.get("chronicle_event_id_i64", null))
		var pnid := RealmRng.from_hex64(md.get("notable_id_i64", null))
		var psid := RealmRng.from_hex64(md.get("settlement_id_i64", null))
		var pt := RealmRng.from_hex64(md.get("tick_i64", null))
		if not (bool(pmid["ok"]) and bool(pfid["ok"]) and bool(peid["ok"]) and bool(pnid["ok"]) and bool(psid["ok"]) and bool(pt["ok"])):
			return {"ok": false, "error": "invalid_myth_hex64"}
		var hooks: Array[String] = []
		for hv in (md.get("sacred_hooks", []) as Array):
			hooks.append(String(hv))
		var mid := int(pmid["value"])
		new_myths[mid] = {
			"myth_id": mid,
			"faith_id": int(pfid["value"]),
			"kind": String(md.get("kind", "creation_myth")),
			"title": String(md.get("title", "")),
			"beats": (md.get("beats", {}) as Dictionary).duplicate(true),
			"sacred_hooks": hooks,
			"chronicle_event_id": int(peid["value"]),
			"notable_id": int(pnid["value"]),
			"notable_name": String(md.get("notable_name", "")),
			"settlement_id": int(psid["value"]),
			"settlement_name": String(md.get("settlement_name", "")),
			"year": int(md.get("year", 0)),
			"tick": int(pt["value"]),
			"chronicle_text": String(md.get("chronicle_text", "")),
		}

	var new_relics: Dictionary = {}
	if not (d.get("relics") is Array):
		return {"ok": false, "error": "missing_relics"}
	for rv in (d["relics"] as Array):
		if not (rv is Dictionary):
			return {"ok": false, "error": "invalid_relic_entry"}
		var rd: Dictionary = rv
		var prid := RealmRng.from_hex64(rd.get("relic_id_i64", null))
		var pfid := RealmRng.from_hex64(rd.get("faith_id_i64", null))
		var psid := RealmRng.from_hex64(rd.get("settlement_id_i64", null))
		var pnid := RealmRng.from_hex64(rd.get("saint_notable_id_i64", null))
		var pmid := RealmRng.from_hex64(rd.get("myth_id_i64", null))
		var pt := RealmRng.from_hex64(rd.get("enshrined_tick_i64", null))
		if not (bool(prid["ok"]) and bool(pfid["ok"]) and bool(psid["ok"]) and bool(pnid["ok"]) and bool(pmid["ok"]) and bool(pt["ok"])):
			return {"ok": false, "error": "invalid_relic_hex64"}
		var rid := int(prid["value"])
		new_relics[rid] = {
			"relic_id": rid,
			"faith_id": int(pfid["value"]),
			"settlement_id": int(psid["value"]),
			"name": String(rd.get("name", "")),
			"saint_notable_id": int(pnid["value"]),
			"myth_id": int(pmid["value"]),
			"tier": int(rd.get("tier", 1)),
			"pilgrim_morale_bp": int(rd.get("pilgrim_morale_bp", 0)),
			"unrest_dampen_bp": int(rd.get("unrest_dampen_bp", 0)),
			"sanctity_ward_bp": int(rd.get("sanctity_ward_bp", 0)),
			"iconoclast_penalty_applied": bool(rd.get("iconoclast_penalty_applied", false)),
			"enshrined_tick": int(pt["value"]),
		}

	var new_acc: Array[Dictionary] = []
	for av in (d.get("accusations", []) as Array):
		var ad: Dictionary = av
		var paid := RealmRng.from_hex64(ad.get("accusation_id_i64", null))
		var pfid := RealmRng.from_hex64(ad.get("faith_id_i64", null))
		var pnid := RealmRng.from_hex64(ad.get("target_notable_id_i64", null))
		var psid := RealmRng.from_hex64(ad.get("settlement_id_i64", null))
		var pt := RealmRng.from_hex64(ad.get("tick_i64", null))
		if not (bool(paid["ok"]) and bool(pfid["ok"]) and bool(pnid["ok"]) and bool(psid["ok"]) and bool(pt["ok"])):
			return {"ok": false, "error": "invalid_accusation_hex64"}
		new_acc.append({
			"accusation_id": int(paid["value"]),
			"slot": int(ad.get("slot", 0)),
			"faith_id": int(pfid["value"]),
			"faith_name": String(ad.get("faith_name", "")),
			"target_notable_id": int(pnid["value"]),
			"target_name": String(ad.get("target_name", "")),
			"settlement_id": int(psid["value"]),
			"charge": String(ad.get("charge", "")),
			"evidence_strength": int(ad.get("evidence_strength", 0)),
			"score": int(ad.get("score", 0)),
			"acted_on": bool(ad.get("acted_on", false)),
			"trial_escalated": bool(ad.get("trial_escalated", false)),
			"verdict": String(ad.get("verdict", "")),
			"tick": int(pt["value"]),
		})

	var new_schisms: Array[Dictionary] = []
	for sv in (d.get("schism_log", []) as Array):
		var sd: Dictionary = sv
		var pt := RealmRng.from_hex64(sd.get("tick_i64", null))
		var pp := RealmRng.from_hex64(sd.get("parent_faith_id_i64", null))
		var pr := RealmRng.from_hex64(sd.get("rival_faith_id_i64", null))
		var ps := RealmRng.from_hex64(sd.get("settlement_id_i64", null))
		if not (bool(pt["ok"]) and bool(pp["ok"]) and bool(pr["ok"]) and bool(ps["ok"])):
			return {"ok": false, "error": "invalid_schism_hex64"}
		new_schisms.append({
			"tick": int(pt["value"]),
			"year": int(sd.get("year", 0)),
			"parent_faith_id": int(pp["value"]),
			"parent_faith_name": String(sd.get("parent_faith_name", "")),
			"rival_faith_id": int(pr["value"]),
			"rival_faith_name": String(sd.get("rival_faith_name", "")),
			"settlement_id": int(ps["value"]),
			"pressure": int(sd.get("pressure", 0)),
			"threshold": int(sd.get("threshold", DEFAULT_SCHISM_THRESHOLD)),
			"doctrine_distance": int(sd.get("doctrine_distance", 0)),
			"crisis_score": int(sd.get("crisis_score", 0)),
		})

	var new_slots: Dictionary = {}
	if not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_slots"}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key"}
		var s := sks.to_int()
		if not is_valid_slot(s):
			return {"ok": false, "error": "slot_out_of_range"}
		var sd: Dictionary = (d["slots"] as Dictionary)[sk]
		var ha: Array[int] = []
		for x in (sd.get("heresies_accused_i64", []) as Array):
			var px := RealmRng.from_hex64(x)
			if not bool(px["ok"]):
				return {"ok": false, "error": "invalid_slot_heresy_hex64"}
			ha.append(int(px["value"]))
		var re: Array[int] = []
		for x in (sd.get("relics_enshrined_i64", []) as Array):
			var px := RealmRng.from_hex64(x)
			if not bool(px["ok"]):
				return {"ok": false, "error": "invalid_slot_relic_hex64"}
			re.append(int(px["value"]))
		var mc: Array[int] = []
		for x in (sd.get("myths_chronicled_i64", []) as Array):
			var px := RealmRng.from_hex64(x)
			if not bool(px["ok"]):
				return {"ok": false, "error": "invalid_slot_myth_hex64"}
			mc.append(int(px["value"]))
		new_slots[s] = {
			"slot": s,
			"devotion_by_faith": (sd.get("devotion_by_faith", {}) as Dictionary).duplicate(true),
			"heresies_accused": ha,
			"relics_enshrined": re,
			"myths_chronicled": mc,
			"piety_standing": int(sd.get("piety_standing", 0)),
		}

	# Atomic commit
	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	systems_religion_enabled = bool(d.get("systems_religion_enabled", true))
	knob_culture_lore_variety = clampf(float(int(d.get("knob_culture_lore_variety_bps", 10000))) / 10000.0, 0.0, 2.0)
	_next_faith_serial = maxi(1, int(d.get("next_faith_serial", 1)))
	_next_myth_serial = maxi(1, int(d.get("next_myth_serial", 1)))
	_next_relic_serial = maxi(1, int(d.get("next_relic_serial", 1)))
	_next_accusation_serial = maxi(1, int(d.get("next_accusation_serial", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	faiths = new_faiths
	myths = new_myths
	relics = new_relics
	accusations = new_acc
	schism_log = new_schisms
	_slots = new_slots
	return {"ok": true, "error": ""}
