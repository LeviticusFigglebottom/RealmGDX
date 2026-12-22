class_name RegionLay
extends RefCounted
## What the country round Belorgard was laid from, kept with the save (docs/SAVES.md, chunk `TRVL`, subsystem "region_lay").
## The region's plan and every town in it are made from the Chronicle's settlements and their facts (RegionDesign.plan_for,
## SettlementPlanner.journey_inputs). The Chronicle goes on: people are born, a town grows richer, a village dies. A journey
## loaded a year later would be laid from other numbers: another street plan, other houses, other ids. So the first time a
## journey builds its country, the rows and facts it reads are written down here, and read from here ever after.
## And what came of it: the plan of roads and rivers, and the ground as it was laid (every site, house, wall, street, thing and pad:
## RegionSites.snapshot). A later version of the game plans towns another way; a country a player has opened stays as they found it,
## because nothing is planned again where a laid ground is kept. (How a house is grown from its seed is the builders', not kept.)
## One record a (world seed, focus settlement). Held as text (JSON with every digit), and read back from that text the first
## time too, so that the first day and every later one see the very same numbers.

const SUB_NAME := "region_lay"
const SCHEMA_VERSION := 2                # 1: rows and facts only; such a country is laid once more, and kept from then on

var records: Dictionary = {}          # "seed:focus" -> {"rows": String, "facts": String, "plan": String, "laid": String}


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


## The region's plan (RegionDesign.plan_for): the record's, or `make`'s written down. A refused plan ("error") is not kept.
func plan(key: String, make: Callable) -> Dictionary:
	var rec: Dictionary = records.get_or_add(key, {})
	var got: Variant = unpack(String(rec.get("plan", "")))
	if got is Dictionary and not (got as Dictionary).is_empty():
		return got
	var now: Dictionary = make.call()
	if not now.has("error"):
		rec["plan"] = pack(now)
	return now


## The ground as it was laid ({} when it never was, or cannot be read), and the way to keep one.
func laid(key: String) -> Dictionary:
	var got: Variant = unpack(String((records.get(key, {}) as Dictionary).get("laid", "")))
	return got if got is Dictionary and int((got as Dictionary).get("v", 0)) == RegionSites.LAID_VERSION else {}


func keep_laid(key: String, ground: Dictionary) -> void:
	(records.get_or_add(key, {}) as Dictionary)["laid"] = pack(ground)


## Any plain value as text and back, every bit of it: "size:base64 of the squeezed bytes".
static func pack(v: Variant) -> String:
	var raw := var_to_bytes(v)
	return "%d:%s" % [raw.size(), Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_ZSTD))]


static func unpack(t: String) -> Variant:
	var n := t.get_slice(":", 0).to_int()
	if n <= 0 or n > 1 << 28:
		return null
	var raw := Marshalls.base64_to_raw(t.get_slice(":", 1)).decompress(n, FileAccess.COMPRESSION_ZSTD)
	return bytes_to_var(raw) if raw.size() == n else null      # plain data only: no objects are read from a save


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
		out[String(k)] = _row(records[k])
	return {"schema_version": SCHEMA_VERSION, "records": out}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "TRVL[255].region_lay is not a Dictionary"}
	var dd: Dictionary = d
	records = {}
	if dd.is_empty():
		return {"ok": true, "error": ""}                 # a save from before this record: the next build writes it
	if not range(1, SCHEMA_VERSION + 1).has(int(dd.get("schema_version", 0))) or not (dd.get("records") is Dictionary):
		return {"ok": false, "error": "TRVL[255].region_lay schema_version %s" % str(dd.get("schema_version", "?"))}
	for k: Variant in dd["records"]:
		var r: Variant = dd["records"][k]
		if r is Dictionary:
			records[String(k)] = _row(r)
	return {"ok": true, "error": ""}


static func _row(r: Dictionary) -> Dictionary:
	var out := {}
	for part: String in ["rows", "facts", "plan", "laid"]:
		out[part] = String(r.get(part, ""))
	return out


func to_dict(_player_slot: int) -> Dictionary:
	return {}


func from_dict(_player_slot: int, _d: Variant) -> Dictionary:
	return {"ok": true, "error": ""}
