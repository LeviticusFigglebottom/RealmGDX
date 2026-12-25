extends SceneTree
## Cloud W: what the places of a country live by, as a table to read (docs/cloud/w/NICHES.md). Only the towns' profiles are made, no house.
##   godot --headless --path game --script res://world/settlement/tools/niche_table.gd -- [from=1] [to=20] [preset=old_empire,free_cities] [rev=4] [why=1] [dump=/abs/stem | read=/abs/stem]

const D := preload("res://world/region/region_design.gd")


static var took_us: Array = []
static var _world: Object = null
static var _world_key := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		if s.contains("="):
			a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var presets: Array = Array(String(a.get("preset", "old_empire")).split(","))
	var dup_n := 0
	var dup_t := 0
	var n_all := 0
	var counts := {}
	for sd in range(int(a.get("from", "1")), int(a.get("to", "20")) + 1):
		var preset := String(presets[sd % presets.size()])
		var kept := "%s_%d.txt" % [String(a.get("read", a.get("dump", ""))), sd]
		var got: Array = []
		if a.has("read"):                         # places written down before: only the niches are thought out anew
			for row: Array in str_to_var(FileAccess.get_file_as_string(kept)):
				got.append([row[0], {}, {"culture": row[1]}])
			var recs := TownNiches.plan(got.map(func(g0: Array) -> Dictionary: return g0[0]), sd)
			for i0 in got.size():
				got[i0][1] = recs[i0]
			preset = got[0][2].get("preset", preset)
		else:
			got = country(sd, preset, int(a.get("rev", "4")))
			if a.has("dump"):
				FileAccess.open(kept, FileAccess.WRITE).store_string(var_to_str(got.map(func(g1: Array) -> Array: return [g1[0], g1[2]["culture"]])))
		var seen := {}
		var trades := {}
		print("\n**Seed %d, %s**\n" % [sd, preset])
		print("| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |\n| --- | --- | --- | --- | --- | --- | --- | --- | --- |")
		var names := {}
		for r: Array in got:
			names[r[0]["key"]] = r[0]["name"]
		for r2: Array in got:
			var p: Dictionary = r2[0]
			var n: Dictionary = r2[1]
			n_all += 1
			dup_n += int(seen.has(n["id"]))
			dup_t += int(trades.has(n["trade"]))
			seen[n["id"]] = true
			trades[n["trade"]] = true
			counts[n["id"]] = int(counts.get(n["id"], 0)) + 1
			print("| %s | %s, %s | %s | **%s** | %d | %s | %s (%s) | %s | %s |" % [p["name"], p["tier"], r2[2]["culture"], String(p["biome"]).replace("_", " "), TownNiches.label(n["id"], p["tier"]), n["sure"],
				", ".join(PackedStringArray((n["also"] as Array).map(func(x: String) -> String: return TownNiches.label(x, p["tier"])))), ", ".join(PackedStringArray((n["goods"] as Array).map(func(g: String) -> String: return TownNiches.good(g)))),
				", ".join(PackedStringArray(n["wares"])), ", ".join(PackedStringArray((n["lacks"] as Array).map(func(l: Dictionary) -> String: return "%s%s" % [TownNiches.good(l["good"]), (" (%s, %.1f km)" % [names[l["from"]], int(l["m"]) / 1000.0]) if l["from"] != "" else ""]))),
				"; ".join(PackedStringArray(TownNiches.reasons(n)))])
			if a.has("why"):
				print("    %s reason %s kind %s sites %s" % [str(p["ground"]), TownNiches.reason_of(p), p["kind"], str(p["sites"])])
				var sc := TownNiches.scores(p, sd)
				var row: Array = []
				for i in sc.size():
					row.append("%s %d" % [TownNiches.doc()["niches"][i]["id"], sc[i]["score"]])
				print("    " + ", ".join(PackedStringArray(row)))
	print("\nplaces %d, the same niche twice in a country %d, the same trade twice %d; planned in %d us a country at most\n%s" % [n_all, dup_n, dup_t, took_us.max() if not took_us.is_empty() else 0, str(counts)])
	quit(0)


## [[place, niche record, profile], ...] of a country as New Journey lays it.
static func country(sd: int, preset: String, rev: int) -> Array:
	var key := "%s:%d" % [preset, sd]
	if _world_key != key:                    # the world's years take longest: the same one is asked for two numbers of country
		_world = ClassDB.instantiate(&"Chronicle")
		_world_key = key
		_world.call(&"set_threads", 2)
		if not _world.call(&"create", DataRoot.preset_path(preset), sd, DataRoot.schema_path()):
			push_error("niche_table: Chronicle.create failed: %s" % str(_world.call(&"get_error")))
			return []
	var ch := _world
	var rows: Array = ch.call(&"get_settlements")
	var focus := int((rows[0] as Dictionary)["id"]) if not rows.is_empty() else 0
	var t1 := Time.get_ticks_msec()
	var plan := D.make_plan(sd, rows, focus, {}, "?", rev)
	var t2 := Time.get_ticks_msec()
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var d := RegionDesign.new()
	d.country_rev = rev
	d.settlement_facts = SettlementPlanner.facts_from(ch, plan)
	RegionDesign.tool_no_sites = true
	d.setup(bel, sd, plan, true)
	RegionDesign.tool_no_sites = false
	print("<!-- seed %d: plan %d ms, land %d ms -->" % [sd, t2 - t1, Time.get_ticks_msec() - t2])
	var out := SettlementPlanner.profiles(d, d.settlement_facts, {})
	var places := TownNiches.places_of(d, out, rev < TownNiches.FROM)
	if OS.get_cmdline_user_args().has("raw=1"):      # what the ground's shares are made of, for whoever sets their scale
		for p: Dictionary in places:
			var raw := {}
			for r: float in [80.0, 160.0, 240.0, 320.0, 400.0, 500.0]:
				var hs: Array = SettlementPlanner.dodecagon().map(func(o: Vector2) -> float: return d.sample_height(p["pos"].x + o.x * r, p["pos"].y + o.y * r) - d.sample_height(p["pos"].x, p["pos"].y))
				raw["up%d" % int(r)] = snappedf(hs.max(), 0.1)
			raw["roads"] = (d.plan["roads"] as Array).map(func(rd: Dictionary) -> Array: return [rd["kind"], int(TownNiches.RegionPlan.polyline_distance(rd["points"], p["pos"].x, p["pos"].y))])
			p["raw"] = raw
	var t0 := Time.get_ticks_usec()
	var recs := TownNiches.plan(places, sd)
	took_us.append(Time.get_ticks_usec() - t0)
	var got: Array = []
	for i in out.size():
		got.append([places[i], recs[i], out[i]])
	return got
