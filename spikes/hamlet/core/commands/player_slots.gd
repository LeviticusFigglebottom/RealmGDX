class_name PlayerSlots
extends RefCounted
## The PlayerSlot table (SIM_CONTRACT §20.1) as seen by GDScript before / alongside Chronicle:
## `{slot, person, joined, focus_province, last_client_seq, flags}`. There is no player singleton: every
## system asks this table (or Chronicle.players()) for the set of players. Slot 0 = host.
##
## When a Chronicle instance is attached (`bind_chronicle`), players() mirrors Chronicle.players(); without
## one (tests, the arena) the table is authoritative locally.

const ACTIVE := 1

var _rows: Dictionary = {}       # slot -> Dictionary row
var chronicle: Object = null     # optional Chronicle (RefCounted) with players()/local_slot()
var local: int = 0               # the slot this client controls (0 single-player)


func bind_chronicle(c: Object) -> void:
	chronicle = c


## Creates (or re-activates) a slot for a person. Returns the slot number.
func join(person: int, tick: int = 0, want_slot: int = -1) -> int:
	var s := want_slot
	if s < 0:
		s = 0
		while _rows.has(s) and (int(_rows[s]["flags"]) & ACTIVE) != 0:
			s += 1
	_rows[s] = {"slot": s, "person": person, "joined": tick, "focus_province": 0,
		"last_client_seq": 0, "flags": ACTIVE}
	return s


func leave(s: int) -> void:
	if _rows.has(s):
		_rows[s]["flags"] = int(_rows[s]["flags"]) & ~ACTIVE


func is_active(s: int) -> bool:
	return _rows.has(s) and (int(_rows[s]["flags"]) & ACTIVE) != 0


func person_of(s: int) -> int:
	return int(_rows[s]["person"]) if _rows.has(s) else 0


func slot_of(person: int) -> int:
	for s: int in _rows:
		if int(_rows[s]["person"]) == person and is_active(s):
			return s
	return -1


func row(s: int) -> Dictionary:
	return _rows.get(s, {})


func set_focus(s: int, province: int) -> void:
	if _rows.has(s):
		_rows[s]["focus_province"] = province


## Every active slot's row, sorted by slot (same shape as Chronicle.players()).
func players() -> Array:
	if chronicle != null and chronicle.has_method(&"players"):
		return chronicle.call(&"players")
	var out: Array = []
	var keys := _rows.keys()
	keys.sort()
	for s: int in keys:
		if is_active(s):
			out.append((_rows[s] as Dictionary).duplicate())
	return out


func count() -> int:
	return players().size()


## Validates and advances a slot's client_seq (+1 exactly; duplicates and gaps rejected, never reordered).
func accept_seq(s: int, seq: int) -> String:
	if not is_active(s):
		return "slot %d not active" % s
	var last := int(_rows[s]["last_client_seq"])
	if seq != last + 1:
		return "slot %d seq %d, expected %d" % [s, seq, last + 1]
	_rows[s]["last_client_seq"] = seq
	return ""
