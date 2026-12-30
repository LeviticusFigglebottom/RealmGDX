class_name WildPlacesStore
extends RefCounted
## Cloud Y parts 3/4: what players and the world did to the valley's wild places, nests and hunting grounds
## (WildPlaces, WildNests). A GameSession subsystem ("wild_places", chunk LAIR, scope mixed):
##   shared (section 255)  each place's state (tended / laid / looted / cleared until a day), each nest's and
##                         ground's population (WildNests state) and the day they were last lived to, a short log;
##   per slot              discoveries, what was used today, boons and their last day, snares, hunts, tracking.
## Canonical JSON only (no var_to_bytes); per slot (MULTIPLAYER_READY), no player singletons.

const SUB_NAME := "wild_places"
const SCHEMA_VERSION := 1
const LOG_MAX := 32

var places: Dictionary = {}      # place id -> {tended_until, laid_until, looted_until, cleared_until, did_<choice>: the day (kinds with a body)}
var nests: Dictionary = {}       # nest/ground id -> WildNests state
var last_day := -1               # the last day the nests were lived to
var log: Array = []              # [{day, kind, id, text}], newest last, LOG_MAX
var slots: Dictionary = {}       # slot -> slot state (see slot())
var lies: Array = []             # the hunt: what lies killed and undressed, [{id, species, x, z, yaw, at, kept: 1 (somebody's own)}] (WildHunt)
var hides: Dictionary = {}       # the hunt: how many hides and pieces of game the buyer took lately, {day, n}
var gen := 0                     # one more with every load: what stands on the ground is set down again (not saved)


static func register(p_session: Object) -> WildPlacesStore:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is WildPlacesStore:
		return cur as WildPlacesStore
	var s := WildPlacesStore.new()
	gs.register_subsystem(SUB_NAME, s)
	return s


static func of(p_session: Object) -> WildPlacesStore:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	return cur as WildPlacesStore if cur is WildPlacesStore else register(p_session)


func place(id: String) -> Dictionary:
	if not places.has(id):
		places[id] = {}
	return places[id]


func slot(s: int) -> Dictionary:
	if not slots.has(s):
		slots[s] = {"discovered": {}, "used": {}, "boons": {}, "snares": {}, "hunts": {}, "tracked": {}}
	return slots[s]


func add_log(day: int, kind: String, id: String, text: String) -> void:
	log.append({"day": day, "kind": kind, "id": id, "text": text})
	while log.size() > LOG_MAX:
		log.remove_at(0)


# ------------------------------------------------------------------ GameSession subsystem (LAIR, mixed)

func save_chunk_tag() -> String:
	return "LAIR"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(_slot: int) -> void:
	pass


func save_shared_dict() -> Dictionary:
	var out := {"schema_version": SCHEMA_VERSION, "places": places.duplicate(true), "nests": nests.duplicate(true),
		"last_day": last_day, "log": log.duplicate(true)}
	if not lies.is_empty():                             # (a save without a hunt keeps its old shape)
		out["lies"] = lies.duplicate(true)
	if not hides.is_empty():
		out["hides"] = hides.duplicate()
	return out


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "wild_places shared section: bad schema"}
	var dd: Dictionary = d
	places = _ints(dd.get("places", {}))
	nests = {}
	for k: Variant in (dd.get("nests", {}) as Dictionary).keys():
		var src: Dictionary = (dd["nests"] as Dictionary)[k]
		var st := _ints(src)
		st["n"] = float(src.get("n", 0.0))
		nests[String(k)] = st
	last_day = int(dd.get("last_day", -1))
	log = (dd.get("log", []) as Array).duplicate(true)
	lies = []
	for l: Variant in (dd["lies"] as Array if dd.get("lies") is Array else []):
		if l is Dictionary and (l as Dictionary).has_all(["id", "species", "x", "z", "yaw", "at"]):
			var e: Dictionary = l
			lies.append({"id": int(e["id"]), "species": String(e["species"]), "x": float(e["x"]), "z": float(e["z"]), "yaw": float(e["yaw"]), "at": int(e["at"])})
			if int(e.get("kept", 0)) == 1:
				lies[-1]["kept"] = 1
	hides = _ints(dd.get("hides", {}))
	gen += 1
	slots.clear()
	return {"ok": true, "error": ""}


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not slots.has(s):
		return {}
	var out: Dictionary = (slots[s] as Dictionary).duplicate(true)
	out["schema_version"] = SCHEMA_VERSION
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "LAIR.wild_places needs a slot"}
	if not (d is Dictionary):
		return {"ok": false, "error": "LAIR[%d].wild_places is not a Dictionary" % int(s)}
	var dd: Dictionary = d
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR[%d].wild_places: bad schema" % int(s)}
	var st := slot(int(s))
	for k: String in ["discovered", "used", "boons", "snares", "tracked"]:
		st[k] = _ints(dd.get(k, {}))
	var hunts: Dictionary = {}
	for k: Variant in (dd.get("hunts", {}) as Dictionary).keys():
		var a: Array = (dd["hunts"] as Dictionary)[k]
		hunts[String(k)] = [int(a[0]), int(a[1])] if a.size() >= 2 else [-1, 0]
	st["hunts"] = hunts
	if dd.get("hunting") is Dictionary:
		st["hunting"] = _ints(dd["hunting"])      # cloud WE: licence, bribe, the last unlicensed kill (ValleyHuntingLaw)
	return {"ok": true, "error": ""}


## JSON brings numbers back as floats: the day fields are whole days.
static func _ints(v: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (v is Dictionary):
		return out
	for k: Variant in (v as Dictionary).keys():
		var x: Variant = (v as Dictionary)[k]
		if x is Dictionary:
			out[String(k)] = _ints(x)
		elif x is float or x is int:
			out[String(k)] = int(x)
		else:
			out[String(k)] = x
	return out


func state_hash() -> String:
	return RealmRng.hash_variant({"shared": save_shared_dict(), "slots": slots})
