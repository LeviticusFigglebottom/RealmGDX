class_name WaysBook
extends RefCounted
## Cloud SK (docs/cloud/sk/reach/ways.md): the three first lessons, of magic, of the bow and of the light hand. What of each is done,
## per player slot. Rules only: the scene's half is ValleyWays, the words are the talks data/quests/talks/way_*.json and "quest.ways.*".
## A fact is the Chronicle minute it became so; it is set once and not taken back. Where a way stands is read from its facts.
##
## GameSession subsystem `ways` (PLYR, per slot).

const SUB_NAME := "ways"
const META := &"ways_book"              # theme-lint: ok (a meta name)
const SCHEMA_VERSION := 1
const WAYS: Array[String] = ["magic", "bow", "hand"]
const TEACHER := {"magic": "edyth_barrow", "bow": "lyra_fenwick", "hand": "dain_copper"}   # theme-lint: ok (residents' keys)
## told: somebody has told him who it is; taken: he said that he would do it; did: it is done by his own hand; done: he has heard what
## it was worth; lent: he had no arm of that kind and was given one.
const FACTS: Array[String] = ["told", "taken", "did", "done", "lent"]
const QUEST := "way:"
const KIND := "way"                  # the journal entry's quest_kind

var _slots: Dictionary = {}          # slot -> {way: {fact: minute, "x_cm", "z_cm"}}


static func register(session: Object) -> WaysBook:
	var gs: GameSession = session.get(&"game_session") as GameSession if session != null else null
	if gs == null:
		return null
	var cur := session.get_meta(META) as WaysBook if session.has_meta(META) else null
	if cur == null:
		cur = WaysBook.new()
		session.set_meta(META, cur)
	if gs.get_subsystem(SUB_NAME) != cur:
		gs.register_subsystem(SUB_NAME, cur)
	return cur


func facts(slot: int, way: String) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {}
	var st: Dictionary = _slots[slot]
	if not st.has(way):
		st[way] = {}
	return st[way]


func has(slot: int, way: String, fact: String) -> bool:
	return ((_slots.get(slot, {}) as Dictionary).get(way, {}) as Dictionary).has(fact)


## False when it was so already.
func put(slot: int, way: String, fact: String, minute: int) -> bool:
	if has(slot, way, fact) or not way in WAYS or not fact in FACTS:
		return false
	facts(slot, way)[fact] = maxi(0, minute)
	return true


## "" (he knows nothing of it) | "told" | "taken" | "did" | "done"
func stage(slot: int, way: String) -> String:
	for f: String in ["done", "did", "taken", "told"]:
		if has(slot, way, f):
			return f
	return ""


func set_spot(slot: int, way: String, p: Vector2) -> void:
	facts(slot, way)["x_cm"] = roundi(p.x * 100.0)
	facts(slot, way)["z_cm"] = roundi(p.y * 100.0)


## Where the thing to be done is; INF when it has no place of its own.
func spot(slot: int, way: String) -> Vector2:
	var f: Dictionary = (_slots.get(slot, {}) as Dictionary).get(way, {})
	return Vector2(float(f["x_cm"]), float(f["z_cm"])) * 0.01 if f.has("x_cm") and f.has("z_cm") else Vector2.INF


# ------------------------------------------------------------------ the save

func save_chunk_tag() -> String:
	return "PLYR"  # l10n: ok (a tag of the save file)


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(slot: int) -> void:
	_slots.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	var ways := {}
	for w: String in WAYS:
		var f: Dictionary = (_slots.get(slot, {}) as Dictionary).get(w, {})
		if not f.is_empty():
			ways[w] = f.duplicate()
	return {"schema_version": SCHEMA_VERSION, "ways": ways} if not ways.is_empty() else {}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PLYR.ways needs a slot"}
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].ways is not a Dictionary" % int(slot)}
	_slots.erase(int(slot))
	var dd: Dictionary = d
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("ways") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].ways: bad schema" % int(slot)}
	for w: String in WAYS:
		var f: Variant = (dd["ways"] as Dictionary).get(w)
		if f is Dictionary:
			for k: String in FACTS + ["x_cm", "z_cm"]:
				if (f as Dictionary).get(k) is int or (f as Dictionary).get(k) is float:
					facts(int(slot), w)[k] = int(f[k])
	return {"ok": true, "error": ""}
