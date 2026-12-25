class_name LostPeople
extends RefCounted
## Whom the world cannot find: the people an open "missing person" matter of the Chronicle is about. The Chronicle keeps them
## alive and at their old address, so whoever puts one of its people into the world by residence asks here first (QA AUDIT_9
## no. 2: "missing: Bertha of Evimar" on the board, and she stood outside the Flagon). Nobody lost is in a square, on a post or
## asks for anybody; they are back the hour the matter is closed. The dead are in no list of the Chronicle's to begin with
## (`of_cast` leaves them out too: a town's cast is made once a journey). Pure reads; nothing of it is saved.

const KIND := "missing_person"

static var planted_found := false          # planted fault for test_lost_people: nobody is ever lost

static var _ch := 0
static var _at := [-1, -1]
static var _ids := {}


## {person id: settlement id they are missed in} of the whole world.
static func ids(ch: Object) -> Dictionary:
	if ch == null or planted_found or not ch.has_method(&"get_active_situations"):
		return {}
	var at := [int(ch.call(&"get_tick")), int(ch.call(&"event_count"))]
	if ch.get_instance_id() == _ch and at == _at:
		return _ids
	var out := {}
	for s: Dictionary in ch.call(&"get_active_situations", 0):
		var subjects: Variant = s.get("subjects")
		if String(s.get("kind_token", "")) == KIND and subjects is PackedInt64Array and not (subjects as PackedInt64Array).is_empty():
			out[int(subjects[0])] = int(s.get("place", 0))
	_ch = ch.get_instance_id()
	_at = at
	_ids = out
	return out


static func is_lost(ch: Object, person: int) -> bool:
	return person != 0 and ids(ch).has(person)


## `rows` (each with its person under `key`) without whoever is lost.
static func without(ch: Object, rows: Array, key := "id") -> Array:
	var gone := ids(ch)
	return rows if gone.is_empty() else rows.filter(func(r: Dictionary) -> bool: return not gone.has(int(r.get(key, 0))))


## {resident key: true} of a settlement's cast who is not to be met there: lost, or dead since the cast was made.
static func of_cast(ch: Object, residents: Array) -> Dictionary:
	var out := {}
	var mine := residents.filter(func(r: Dictionary) -> bool: return int(r.get("person", 0)) != 0)
	if ch == null or planted_found or mine.is_empty() or not ch.has_method(&"get_notables"):
		return out
	var gone := ids(ch)
	var alive := {}
	for n: Dictionary in ch.call(&"get_notables", 0):
		alive[int(n["id"])] = true
	for r: Dictionary in mine:
		if gone.has(int(r["person"])) or not alive.has(int(r["person"])):
			out[String(r["id"])] = true
	return out
