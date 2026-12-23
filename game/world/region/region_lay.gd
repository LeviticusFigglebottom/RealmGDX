class_name RegionLay
extends RefCounted
## What the country round Belorgard was laid from, kept with the save (docs/SAVES.md, chunk `TRVL`, subsystem "region_lay").
## The region's plan and every town in it are made from the Chronicle's settlements and their facts (RegionDesign.plan_for,
## SettlementPlanner.journey_inputs). The Chronicle goes on: people are born, a town grows richer, a village dies. A journey
## loaded a year later would be laid from other numbers: another street plan, other houses, other ids. So the first time a
## journey builds its country, the rows and facts it reads are written down here, and read from here ever after.
## One record a (world seed, focus settlement). Held as text (JSON with every digit), and read back from that text the first
## time too, so that the first day and every later one see the very same numbers.

const RegionPlan := preload("res://world/region/region_plan.gd")
const SUB_NAME := "region_lay"
const SCHEMA_VERSION := 1

const FIRST_LAND := 3                  # the planner's revision of every record that does not name one

var records: Dictionary = {}          # "seed:focus" -> {"rows": String, "facts": String, "land": int}
var _begun_before := false             # read from a save that had no record: its land is the first one


static func register(session: Object) -> RegionLay:
	var gs: Variant = session.get("game_session") if session != null else null
	if not (gs is Object) or not (gs as Object).has_method(&"register_subsystem"):
		return null
	var cur: Variant = (gs as Object).call(&"get_subsystem", SUB_NAME)
	if cur is RegionLay:
		return cur
	var a := RegionLay.new()
	(gs as Object).call(&"register_subsystem", SUB_NAME, a)
	return a


static func key_of(seed_v: int, focus: int) -> String:
	return "%d:%d" % [seed_v, focus]


## The planner's revision this journey's land was made by (RegionPlan.PLANNER_REV): a later one lays other water and other
## roads, so a journey stays with the one it began in. Ask before `rows`: a record without it is an old one.
func land(key: String) -> int:
	var rec: Dictionary = records.get_or_add(key, {})
	if not rec.has("land"):
		rec["land"] = FIRST_LAND if _begun_before or String(rec.get("rows", "")) != "" else RegionPlan.PLANNER_REV
	return int(rec["land"])


## The settlement rows this journey's region is planned from: the record's, or `now` reduced and written down.
func rows(key: String, now: Array) -> Array:
	var made := func() -> Variant:
		var out: Array = preload("res://world/region/region_plan_inputs.gd").reduce_settlements(now)
		for r: Dictionary in out:
			r["id"] = str(int(r["id"]))        # sixty-four bits: a JSON number would lose its last digits
		return out
	var got: Array = _kept(key, "rows", made)
	for r2: Dictionary in got:
		r2["id"] = String(r2["id"]).to_int()
	return got


## The facts its towns are laid from (SettlementPlanner.facts_from): the record's, or `make`'s written down.
func facts(key: String, make: Callable) -> Dictionary:
	var out := {}
	var got: Dictionary = _kept(key, "facts", make)
	for id: Variant in got:
		out[String(id).to_int()] = got[id]
	return out


func _kept(key: String, part: String, make: Callable) -> Variant:
	var rec: Dictionary = records.get_or_add(key, {})
	if String(rec.get(part, "")) == "":
		rec[part] = JSON.stringify(make.call(), "", true, true)
	return JSON.parse_string(String(rec[part]))


# ------------------------------------------------------------------ the save

func save_chunk_tag() -> String:
	return "TRVL"


func save_chunk_scope() -> String:
	return "mixed"


func save_shared_dict() -> Dictionary:
	var out := {}
	var keys: Array = records.keys()
	keys.sort()
	for k: Variant in keys:
		out[String(k)] = {"rows": String(records[k].get("rows", "")), "facts": String(records[k].get("facts", ""))}
		if (records[k] as Dictionary).has("land"):
			out[String(k)]["land"] = int(records[k]["land"])
	return {"schema_version": SCHEMA_VERSION, "records": out}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "TRVL[255].region_lay is not a Dictionary"}
	var dd: Dictionary = d
	records = {}
	_begun_before = dd.is_empty()
	if dd.is_empty():
		return {"ok": true, "error": ""}                 # a save from before this record: the next build writes it
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("records") is Dictionary):
		return {"ok": false, "error": "TRVL[255].region_lay schema_version %s" % str(dd.get("schema_version", "?"))}
	for k: Variant in dd["records"]:
		var r: Variant = dd["records"][k]
		if r is Dictionary:
			records[String(k)] = {"rows": String((r as Dictionary).get("rows", "")), "facts": String((r as Dictionary).get("facts", ""))}
			if (r as Dictionary).has("land"):
				records[String(k)]["land"] = int(r["land"])
	return {"ok": true, "error": ""}


func to_dict(_player_slot: int) -> Dictionary:
	return {}


func from_dict(_player_slot: int, _d: Variant) -> Dictionary:
	return {"ok": true, "error": ""}
