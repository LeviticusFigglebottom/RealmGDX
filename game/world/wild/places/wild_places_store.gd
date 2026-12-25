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
var lies: Array = []             # the hunt: what lies killed and undressed, [{id, species, x, z, yaw, at}] (WildHunt)
var hides: Dictionary = {}       # the hunt: how many hides and pieces of game the buyer took lately, {day, n}
var gen := 0                     # one more with every load: what stands on the ground is set down again (not saved)


static func register(p_session: Object) -> WildPlacesStore:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd register:26")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd register:28")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd register:29")
	if cur is WildPlacesStore:
		return cur as WildPlacesStore
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd register:31")
	var s := WildPlacesStore.new()
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd register:32")
	gs.register_subsystem(SUB_NAME, s)
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd register:33")
	return s


static func of(p_session: Object) -> WildPlacesStore:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd of:38")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd of:40")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd of:41")
	return cur as WildPlacesStore if cur is WildPlacesStore else register(p_session)


func place(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not places.has(id):
		places[id] = {}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd place:47")
	return places[id]


func slot(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(s):
		slots[s] = {"discovered": {}, "used": {}, "boons": {}, "snares": {}, "hunts": {}, "tracked": {}}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd slot:53")
	return slots[s]


func add_log(day: int, kind: String, id: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	log.append({"day": day, "kind": kind, "id": id, "text": text})
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd add_log:58")
	while log.size() > LOG_MAX:
		log.remove_at(0)


# ------------------------------------------------------------------ GameSession subsystem (LAIR, mixed)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "LAIR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(_slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"schema_version": SCHEMA_VERSION, "places": places.duplicate(true), "nests": nests.duplicate(true),
		"last_day": last_day, "log": log.duplicate(true)}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd save_shared_dict:83")
	if not lies.is_empty():                             # (a save without a hunt keeps its old shape)
		out["lies"] = lies.duplicate(true)
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd save_shared_dict:85")
	if not hides.is_empty():
		out["hides"] = hides.duplicate()
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd save_shared_dict:87")
	return out


func load_shared_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "wild_places shared section: bad schema"}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:93")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:94")
	places = _ints(dd.get("places", {}))
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:95")
	nests = {}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:96")
	for k: Variant in (dd.get("nests", {}) as Dictionary).keys():
		var src: Dictionary = (dd["nests"] as Dictionary)[k]
		var st := _ints(src)
		st["n"] = float(src.get("n", 0.0))
		nests[String(k)] = st
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:101")
	last_day = int(dd.get("last_day", -1))
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:102")
	log = (dd.get("log", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:103")
	lies = []
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:104")
	for l: Variant in (dd["lies"] as Array if dd.get("lies") is Array else []):
		if l is Dictionary and (l as Dictionary).has_all(["id", "species", "x", "z", "yaw", "at"]):
			var e: Dictionary = l
			lies.append({"id": int(e["id"]), "species": String(e["species"]), "x": float(e["x"]), "z": float(e["z"]), "yaw": float(e["yaw"]), "at": int(e["at"])})
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:108")
	hides = _ints(dd.get("hides", {}))
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:109")
	gen += 1
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:110")
	slots.clear()
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd load_shared_dict:111")
	return {"ok": true, "error": ""}


func to_dict(s: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if s < 0 or not slots.has(s):
		return {}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd to_dict:117")
	var out: Dictionary = (slots[s] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd to_dict:118")
	out["schema_version"] = SCHEMA_VERSION
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd to_dict:119")
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "LAIR.wild_places needs a slot"}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:125")
	if not (d is Dictionary):
		return {"ok": false, "error": "LAIR[%d].wild_places is not a Dictionary" % int(s)}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:127")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:128")
	if dd.is_empty():
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:130")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR[%d].wild_places: bad schema" % int(s)}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:132")
	var st := slot(int(s))
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:133")
	for k: String in ["discovered", "used", "boons", "snares", "tracked"]:
		st[k] = _ints(dd.get(k, {}))
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:135")
	var hunts: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:136")
	for k: Variant in (dd.get("hunts", {}) as Dictionary).keys():
		var a: Array = (dd["hunts"] as Dictionary)[k]
		hunts[String(k)] = [int(a[0]), int(a[1])] if a.size() >= 2 else [-1, 0]
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:139")
	st["hunts"] = hunts
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:140")
	if dd.get("hunting") is Dictionary:
		st["hunting"] = _ints(dd["hunting"])      # cloud WE: licence, bribe, the last unlicensed kill (ValleyHuntingLaw)
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd from_dict:142")
	return {"ok": true, "error": ""}


## JSON brings numbers back as floats: the day fields are whole days.
static func _ints(v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd _ints:148")
	if not (v is Dictionary):
		return out
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd _ints:150")
	for k: Variant in (v as Dictionary).keys():
		var x: Variant = (v as Dictionary)[k]
		if x is Dictionary:
			out[String(k)] = _ints(x)
		elif x is float or x is int:
			out[String(k)] = int(x)
		else:
			out[String(k)] = x
	zzt = LoadTrace.zz(zzt, "wild_places_store.gd _ints:158")
	return out


func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant({"shared": save_shared_dict(), "slots": slots})
