extends SceneTree
## Cloud T, KNOBS: the Chronicle half of knob_pairs.gd, without the valley (small memory, a second or two a case).
## Each case is a world grown as New Journey grows it (the menu's own rule sets: politics and economy living, the
## prologue's years), slot 0 joined to its first town, then read on arrival and after 3, 30 and 360 days and 20 years.
##   KNOB_CASES=<json: [{"id", "rows": {key: value}, "preset"?, "seed"?}]>  KNOB_OUT=<file.json>
##   godot --headless --path game --script res://tests/config_live/tools/knob_chronicle.gd
## Writes {id: {"arrive": {part: sha}, "d3": ..., "d30": ..., "d360": ..., "y20": ...}}.

const JK := preload("res://core/journey_knobs.gd")
const MARKS := [["arrive", 0], ["d3", 3], ["d30", 27], ["d360", 330], ["y20", 6840]]


func _initialize() -> void:
	var cases: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("KNOB_CASES")))
	var path := OS.get_environment("KNOB_OUT")
	var out := {}
	if FileAccess.file_exists(path):
		out = JSON.parse_string(FileAccess.get_file_as_string(path))
	var cfg := M6SchemaConfig.new()
	cfg.load_all()
	var n := 0
	for c: Dictionary in cases:
		if out.has(String(c["id"])):
			continue
		out[String(c["id"])] = grow(cfg, c)
		n += 1
		if n % 20 == 0:
			_write(path, out)
			print("KNOB_CHRONICLE %d %s" % [n, String(c["id"])])
	_write(path, out)
	print("KNOB_CHRONICLE done %d" % n)
	quit(0)


func _write(path: String, out: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "", true))
	f.close()


static func grow(cfg: M6SchemaConfig, c: Dictionary) -> Dictionary:
	cfg.apply_preset(String(c.get("preset", "old_empire")))
	var rows: Dictionary = c.get("rows", {})
	for k: String in rows:
		var r := cfg.set_knob(k, rows[k], true)
		if not bool(r["ok"]):
			return {"refused": String(r["error"])}
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(1)
	if not bool(ch.create_with(cfg.get_preset_path(), int(c.get("seed", 11)), DataRoot.schema_path(), cfg.build_chronicle_sets())):
		return {"refused": str(ch.get_error())}
	var years := JK.prologue_years(cfg)
	if years > 0:
		ch.run_years(years)
	var setl: Array = ch.get_settlements()
	if setl.is_empty():
		return {"refused": "no settlement"}
	ch.player_join(0, int((setl[0] as Dictionary)["id"]), 0)
	var out := {}
	for m: Array in MARKS:
		if int(m[1]) > 0:
			ch.advance_days(int(m[1]))
		out[m[0]] = read(ch)
	return out


## What a player can read of a world, part by part, each as a short hash (and the counts plain).
static func read(ch: Object) -> Dictionary:
	var s: Array = ch.get_settlements()
	var names: Array = s.map(func(r: Dictionary) -> Array: return [r.get("name"), r.get("x"), r.get("z"), r.get("culture")])
	var size: Array = s.map(func(r: Dictionary) -> Array: return [r.get("pop"), r.get("tier")])
	var anim: Array = []
	for pv: Dictionary in ch.get_provinces():
		for aid: int in ch.animals_at(int(pv["id"])):
			anim.append([aid, int((ch.animal(aid) as Dictionary).get("count", 0))])
	# The town the journey stands in: its own row (people, stores, prices, unrest, who holds it), apart from the rest.
	return {"home": _h(s[0] if not s.is_empty() else {}), "towns": s.size(), "places": _h(names), "people": _h(size), "town_rows": _h(s), "realms": _h(ch.get_realms()),
		"realm_count": (ch.get_realms() as Array).size(), "notables": _h(ch.get_notables(0)), "caravans": _h(ch.get_active_caravans()),
		"events": int(ch.event_count()), "news": _h(ch.events_since(0, 0.0, false)), "summary": _h(ch.get_summary()),
		"provinces": _h(ch.get_provinces()), "beasts": _h(anim), "date": String(ch.get_date())}


static func _h(v: Variant) -> String:
	return JSON.stringify(v, "", true).sha256_text().left(12)
