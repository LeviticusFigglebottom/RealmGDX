class_name TreeFellingSave
extends RefCounted
## Which trees of the open country lie felled, for everyone and in the save: a GameSession subsystem ("felled_trees", chunk
## LAIR, all of it shared). felled: tree id (TreeStock) -> {yaw: the way it fell in tenths of a degree, left: lengths of
## timber still lying there, day: the day it came down}. Changed only over the CommandBus (op `tree_felling`: action "fell"
## with yaw and lengths, action "take"). Who grows it again erases the row and calls TreeStock.give_back.

const SUB_NAME := "felled_trees"
const SCHEMA_VERSION := 1
const GOOD := &"timber"
const MOST_LENGTHS := 8

var felled: Dictionary = {}
var load_seq := 0


static func of(session: Object) -> TreeFellingSave:
	var gs := session.get(&"game_session") as GameSession if session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is TreeFellingSave:
		return cur as TreeFellingSave
	var s := TreeFellingSave.new()
	gs.register_subsystem(SUB_NAME, s)
	return s


static func command(session: Object, cmd: GameCommand) -> Dictionary:
	var s := of(session)
	var id := String(cmd.args.get("tree", ""))
	if s == null or not id.contains("@"):
		return {"ok": false, "error": "no such tree"}
	match String(cmd.args.get("action", "")):
		"fell":
			if s.felled.has(id):
				return {"ok": false, "error": "it is down already"}
			var ch: Variant = session.get(&"chronicle")
			var tick := int((ch as Object).call(&"get_tick")) if ch is Object and (ch as Object).has_method(&"get_tick") else 0
			s.felled[id] = {"yaw": posmod(int(cmd.args.get("yaw", 0)), 3600), "left": clampi(int(cmd.args.get("lengths", 1)), 1, MOST_LENGTHS),
				"day": tick / 1440}
			return {"ok": true, "error": ""}
		"take":
			var row: Dictionary = s.felled.get(id, {})
			if int(row.get("left", 0)) < 1:
				return {"ok": false, "error": "nothing left of it"}
			row["left"] = int(row["left"]) - 1
			var surfaces: Variant = session.get(&"surfaces")
			if surfaces is ValleySurfaces:
				(surfaces as ValleySurfaces).credit_goods(cmd.slot, GOOD, 1)
			return {"ok": true, "error": "", "left": int(row["left"])}
	return {"ok": false, "error": "unknown action"}


# ------------------------------------------------------------------ GameSession subsystem

func save_chunk_tag() -> String:
	return "LAIR"


func save_chunk_scope() -> String:
	return "mixed"


func save_shared_dict() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "felled": felled.duplicate(true)}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION or not ((d as Dictionary).get("felled", {}) is Dictionary):
		return {"ok": false, "error": "felled_trees: bad section"}
	var got := {}
	var rows: Dictionary = (d as Dictionary).get("felled", {})
	for id: Variant in rows:
		var r: Variant = rows[id]
		if not (r is Dictionary) or not String(id).contains("@"):
			return {"ok": false, "error": "felled_trees: bad row %s" % id}
		got[String(id)] = {"yaw": posmod(int((r as Dictionary).get("yaw", 0)), 3600), "left": clampi(int((r as Dictionary).get("left", 0)), 0, MOST_LENGTHS),
			"day": int((r as Dictionary).get("day", 0))}
	felled = got
	load_seq += 1
	return {"ok": true, "error": ""}


## A load begins: a save from before felled trees has no section, and then every tree stands.
func begin_staged_load() -> void:
	felled = {}
	load_seq += 1


func to_dict(_slot: int = -1) -> Dictionary:
	return {}


func from_dict(_slot: Variant, _d: Variant = null) -> Dictionary:
	return {"ok": true, "error": ""}
