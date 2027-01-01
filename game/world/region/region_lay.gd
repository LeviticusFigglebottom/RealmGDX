class_name RegionLay
extends RefCounted
## What the country round Belorgard was laid from, kept with the save (docs/SAVES.md, chunk `TRVL`, subsystem "region_lay").
## The region's plan and every town in it are made from the Chronicle's settlements and their facts (RegionDesign.plan_for,
## SettlementPlanner.journey_inputs). The Chronicle goes on: people are born, a town grows richer, a village dies. A journey
## loaded a year later would be laid from other numbers: another street plan, other houses, other ids. So the first time a
## journey builds its country, the rows and facts it reads are written down here, and read from here ever after.
## One record a (world seed, focus settlement). Held as text (JSON with every digit), and read back from that text the first
## time too, so that the first day and every later one see the very same numbers.
##
## The country's wild places and dens (WildCountry, WildCountryNests) are found on its ground by rules that get better. What a journey
## has found, opened or emptied has to be there when it is opened by a later game, so the rows themselves are kept as well, from the
## first time they are found: "places" and "nests". A record without them (the game of 24 December) is given them the next time its
## country is laid, by the rule its own number says (RegionSwitch).

const SUB_NAME := "region_lay"
const SCHEMA_VERSION := 1
const Shelf := preload("res://world/region/region_plan_shelf.gd")

const PARTS: Array[String] = ["rows", "facts", "places", "nests", "plan", "valley", "grown", "toll"]      # "toll": whether Belorgard's stands across the road; "grown": new places were laid in a journey of the first country, and how many

var records: Dictionary = {}          # "seed:focus" -> {part: String}, of PARTS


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


## Before a save is read: one without a record (every journey of the old valley) must not keep the record of the journey left behind.
static func begin_load(session: Object) -> void:
	var lay := register(session)
	if lay != null:
		lay.records = {}


static func key_of(seed_v: int, focus: int) -> String:
	return "%d:%d" % [seed_v, focus]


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


## Writes down `now` as the rows of a journey just begun; one that has rows keeps them.
func give_rows(key: String, now: Array) -> void:
	if not now.is_empty():
		rows(key, now)


## The facts its towns are laid from (SettlementPlanner.facts_from): the record's, or `make`'s written down.
func facts(key: String, make: Callable) -> Dictionary:
	var out := {}
	var got: Dictionary = _kept(key, "facts", make)
	for id: Variant in got:
		out[String(id).to_int()] = got[id]
	return out


## The text of a part, "" while the record has none.
func said(key: String, part: String) -> String:
	return String((records.get(key, {}) as Dictionary).get(part, ""))


## Rows of the game's own values (vectors, whole numbers) as text and back: nothing is lost on the way, and a text holds no objects.
func say(key: String, part: String, list: Array) -> String:
	var text := JSON.stringify(JSON.from_native(list), "", true, true)
	(records.get_or_add(key, {}) as Dictionary)[part] = text
	return text


static func rows_of(text: String) -> Array:
	var v: Variant = JSON.to_native(JSON.parse_string(text))
	return v if v is Array else []


## The plan itself, for every country: the record's, or `make`'s written down. So a planner
## that has changed since never moves a journey already begun. About 200 KB. A record that cannot be read is made anew.
func plan(key: String, make: Callable) -> Dictionary:
	var rec: Dictionary = records.get_or_add(key, {})
	if String(rec.get("plan", "")) != "":
		var got := Shelf.unpack(Marshalls.base64_to_raw(String(rec["plan"])))
		if not got.is_empty():
			return got
		push_warning("RegionLay: the country kept with this journey cannot be read; it is planned again")
	var made: Dictionary = make.call()
	if not made.has("error"):
		rec["plan"] = Marshalls.raw_to_base64(Shelf.pack(made))
	return made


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
		out[String(k)] = _parts(records[k])
	return {"schema_version": SCHEMA_VERSION, "records": out}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "TRVL[255].region_lay is not a Dictionary"}
	var dd: Dictionary = d
	records = {}
	if dd.is_empty():
		return {"ok": true, "error": ""}                 # a save from before this record: the next build writes it
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("records") is Dictionary):
		return {"ok": false, "error": "TRVL[255].region_lay schema_version %s" % str(dd.get("schema_version", "?"))}
	for k: Variant in dd["records"]:
		var r: Variant = dd["records"][k]
		if r is Dictionary:
			records[String(k)] = _parts(r)
	return {"ok": true, "error": ""}


static func _parts(r: Dictionary) -> Dictionary:
	var out := {"rows": String(r.get("rows", "")), "facts": String(r.get("facts", ""))}
	for p: String in PARTS:
		if String(r.get(p, "")) != "":
			out[p] = String(r[p])
	return out


func to_dict(_player_slot: int) -> Dictionary:
	return {}


func from_dict(_player_slot: int, _d: Variant) -> Dictionary:
	return {"ok": true, "error": ""}
