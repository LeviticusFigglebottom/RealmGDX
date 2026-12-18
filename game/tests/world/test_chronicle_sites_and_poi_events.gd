extends SceneTree
## Headless integration test for Chronicle.get_sites(kind := "") & Chronicle.get_poi_events()
## (docs/prod/worldgen/RECORDS.md section 4 — unblocking Cloud K SiteDungeonRoster & Cloud L PoiSetpiecePlan).
##   godot --headless --path game --script res://tests/world/test_chronicle_sites_and_poi_events.gd

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/rng.gd")

var fails := 0
var checks := 0


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _make_world(seed_val: int, gen_mode: String, years: int) -> Chronicle:
	var ch := Chronicle.new()
	ch.set_threads(2)
	var preset := _DataRoot.preset_path("old_empire")
	var schema := _DataRoot.schema_path()
	var ok: bool = ch.create_with(preset, seed_val, schema, {"world.generator": gen_mode, "world.size": "small"})
	_ok(ok, "create %s world seed=%d err=%s" % [gen_mode, seed_val, ch.get_error()])
	if ok and years > 0:
		ch.run_years(years)
	return ch


func _verify_sites(ch: Chronicle, label: String) -> String:
	var h_before: String = ch.state_hash()
	var all_sites: Array = ch.get_sites()
	var dungeons: Array = ch.get_sites("dungeon")
	var lairs: Array = ch.get_sites("lair")
	var poi_events: Array = ch.get_poi_events()
	var view: ChronicleView = ch.view()
	var v_sites: Array = view.get_sites()
	var v_dungeons: Array = view.get_sites("dungeon")
	var v_events: Array = view.get_poi_events()
	var h_after: String = ch.state_hash()

	_ok(h_before == h_after, "%s: state_hash byte-identical before/after get_sites + get_poi_events (%s)" % [label, h_before])
	_ok(all_sites.size() >= 8, "%s: get_sites() returns rich non-settlement sites (%d)" % [label, all_sites.size()])
	_ok(dungeons.size() >= 4, "%s: get_sites('dungeon') returns dungeon sites (%d)" % [label, dungeons.size()])
	_ok(v_sites.size() == all_sites.size() and v_dungeons.size() == dungeons.size() and v_events.size() == poi_events.size(),
		"%s: ChronicleView mirrors Chronicle get_sites/get_poi_events" % label)

	var prev_id := -1
	var sorted_ok := true
	var schema_ok := true
	var dungeon_fields_ok := true
	var wet_non_wreck := 0
	var valid_origins := ["ruin_keep", "mine", "cave", "crypt"]
	var kinds_seen := {}
	for row_v: Variant in all_sites:
		if not (row_v is Dictionary):
			schema_ok = false
			continue
		var row: Dictionary = row_v
		var rid := int(row.get("id", 0))
		if rid <= prev_id:
			sorted_ok = false
		prev_id = rid
		var kind := String(row.get("kind", ""))
		kinds_seen[kind] = int(kinds_seen.get(kind, 0)) + 1
		if String(row.get("schema", "")) != "realm-poi-site/1":
			schema_ok = false
		if String(row.get("poi", "")) != "shipwreck" and int(row.get("biome_class", 0)) == 0:
			wet_non_wreck += 1
		for req: String in ["id", "kind", "poi", "x", "z", "biome", "biome_class", "realm", "near", "near_m",
				"year", "since", "threat", "dark", "occupant", "hoard_value", "sanctity", "story", "history", "source", "plan_seed"]:
			if not row.has(req):
				schema_ok = false
		if kind == "dungeon":
			var origin := String(row.get("origin", ""))
			var dt := int(row.get("depth_tier", 0))
			if not (origin in valid_origins) or dt < 1 or dt > 6:
				dungeon_fields_ok = false
		elif kind == "lair":
			var dt := int(row.get("depth_tier", 0))
			if dt < 1 or dt > 6:
				dungeon_fields_ok = false
		for ev_v: Variant in row.get("history", []):
			if ev_v is Dictionary:
				var ev: Dictionary = ev_v
				if not ev.has("year") or not ev.has("change") or not ev.has("event_kind") or not ev.has("kind_token"):
					schema_ok = false

	_ok(sorted_ok, "%s: get_sites() rows strictly sorted ascending by id" % label)
	_ok(schema_ok, "%s: every site conforms to realm-poi-site/1 schema (%s)" % [label, str(kinds_seen)])
	_ok(wet_non_wreck == 0, "%s: zero non-shipwreck sites sit on water cells (wet=%d)" % [label, wet_non_wreck])
	_ok(dungeon_fields_ok, "%s: dungeon origin & depth_tier 1..6 valid (dungeons=%d lairs=%d)" % [label, dungeons.size(), lairs.size()])

	var filter_ok := true
	for d: Variant in dungeons:
		if not (d is Dictionary) or String((d as Dictionary).get("kind", "")) != "dungeon":
			filter_ok = false
	for l: Variant in lairs:
		if not (l is Dictionary) or String((l as Dictionary).get("kind", "")) != "lair":
			filter_ok = false
	_ok(filter_ok, "%s: kind filter returns strictly matching roles" % label)

	var ev_ok := true
	for pe_v: Variant in poi_events:
		if not (pe_v is Dictionary):
			ev_ok = false
			continue
		var pe: Dictionary = pe_v
		for req: String in ["event_id", "tick", "year", "kind", "event_kind", "kind_token", "place", "x", "z", "realm", "biome", "biome_class"]:
			if not pe.has(req):
				ev_ok = false
	_ok(ev_ok and poi_events.size() > 0, "%s: get_poi_events() returns positioned historical events (%d)" % [label, poi_events.size()])
	return _Rng.hash_variant({"sites": all_sites, "events": poi_events})


func _run() -> void:
	var ch_classic_a := _make_world(1, "classic", 25)
	var d_classic_a := _verify_sites(ch_classic_a, "classic_a")
	var ch_classic_b := _make_world(1, "classic", 25)
	var d_classic_b := _verify_sites(ch_classic_b, "classic_b")
	_ok(d_classic_a == d_classic_b, "classic: get_sites + get_poi_events deterministic across runs (%s)" % d_classic_a.substr(0, 16))

	var ch_v2_a := _make_world(1, "v2", 25)
	var d_v2_a := _verify_sites(ch_v2_a, "v2_a")
	var ch_v2_b := _make_world(1, "v2", 25)
	var d_v2_b := _verify_sites(ch_v2_b, "v2_b")
	_ok(d_v2_a == d_v2_b, "v2: get_sites + get_poi_events deterministic across runs (%s)" % d_v2_a.substr(0, 16))

	print("CHRONICLE SITES & POI EVENTS: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
