extends SceneTree
## Cloud W: what the places of a country live by, as a table to read (docs/cloud/w/NICHES.md). Only the towns' profiles are made, no house.
##   godot --headless --path game --script res://world/settlement/tools/niche_table.gd -- [from=1] [to=20] [preset=old_empire,free_cities] [rev=3] [md=1] [why=1]

const D := preload("res://world/region/region_design.gd")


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
		var got := country(sd, preset, int(a.get("rev", "3")))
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
			print("| %s | %s, %s | %s | **%s** | %d | %s | %s (%s) | %s | %s |" % [p["name"], p["tier"], r2[2]["culture"], String(p["biome"]).replace("_", " "), TownNiches.label(n["id"]), n["sure"],
				", ".join(PackedStringArray((n["also"] as Array).map(func(x: String) -> String: return TownNiches.label(x)))), ", ".join(PackedStringArray((n["goods"] as Array).map(func(g: String) -> String: return TownNiches.good(g)))),
				", ".join(PackedStringArray(n["wares"])), ", ".join(PackedStringArray((n["lacks"] as Array).map(func(l: Dictionary) -> String: return "%s%s" % [TownNiches.good(l["good"]), (" (%s, %.1f km)" % [names[l["from"]], int(l["m"]) / 1000.0]) if l["from"] != "" else ""]))),
				"; ".join(PackedStringArray(TownNiches.reasons(n)))])
			if a.has("why"):
				print("    %s reason %s kind %s sites %s" % [str(p["ground"]), TownNiches.reason_of(p), p["kind"], str(p["sites"])])
				var sc := TownNiches.scores(p, sd)
				var row: Array = []
				for i in sc.size():
					row.append("%s %d" % [TownNiches.doc()["niches"][i]["id"], sc[i]["score"]])
				print("    " + ", ".join(PackedStringArray(row)))
	print("\nplaces %d, the same niche twice in a country %d, the same trade twice %d\n%s" % [n_all, dup_n, dup_t, str(counts)])
	quit(0)


## [[place, niche record, profile], ...] of a country as New Journey lays it.
static func country(sd: int, preset: String, rev: int) -> Array:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if not ch.call(&"create", DataRoot.preset_path(preset), sd, DataRoot.schema_path()):
		push_error("niche_table: Chronicle.create failed: %s" % str(ch.call(&"get_error")))
		return []
	var rows: Array = ch.call(&"get_settlements")
	var focus := int((rows[0] as Dictionary)["id"]) if not rows.is_empty() else 0
	var plan := D.make_plan(sd, rows, focus, {}, "?", rev)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var d := RegionDesign.new()
	d.country_rev = rev
	d.settlement_facts = SettlementPlanner.facts_from(ch, plan)
	d.setup(bel, sd, plan, true)
	var out := SettlementPlanner.profiles(d, d.settlement_facts, {})
	var places := TownNiches.places_of(d, out, rev <= RegionSwitch.MOUTHS)
	var got: Array = []
	for i in out.size():
		got.append([places[i], out[i]["niche"], out[i]])
	return got
