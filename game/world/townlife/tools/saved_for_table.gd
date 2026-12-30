extends SceneTree
## Cloud W: what one can save for in each country, as a table to read (docs/cloud/w/WORTH_WANTING.md). The countries are laid with their houses
## and businesses, nobody walks in them.
##   godot --headless --path game --script res://world/townlife/tools/saved_for_table.gd -- [from=1] [to=5] [preset=old_empire] [rev=3]
const D := preload("res://world/region/region_design.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var presets: Array = Array(String(a.get("preset", "old_empire")).split(","))
	var seen := {}
	print("| Seed | Place | Lives by | One saves for | Hangs at | Price | Houses |\n| --- | --- | --- | --- | --- | --- | --- |")
	for sd in range(int(a.get("from", "1")), int(a.get("to", "5")) + 1):
		var rows: Array = []
		for e: Dictionary in country(sd, String(presets[sd % presets.size()]), int(a.get("rev", str(RegionSwitch.MOUTHS)))):
			var rec: Dictionary = e["rec"]
			rows.append({"sid": e["town"]["sid"], "niches": [String(rec.get("niche", ""))] + (rec.get("niche_more", []) as Array), "tier": e["town"]["tier"], "pos": rec["pos"], "name": e["town"]["name"],
				"biz": e["businesses"], "kinds": (e["businesses"] as Array).map(func(b: Dictionary) -> String: return String(b["kind"]))})
		var got := SavedFor.of_country(rows)
		for r: Dictionary in rows:
			if (got[r["sid"]] as Array).is_empty():
				print("| %d | %s | %s | **nothing** | | | %s |" % [sd, r["name"], ", ".join(PackedStringArray(r["niches"])), ", ".join(PackedStringArray(r["kinds"]))])
			for id: String in got[r["sid"]]:
				seen[id] = int(seen.get(id, 0)) + 1
				var t := SavedFor.thing(id)
				print("| %d | %s, %s | %s | %s | %s | %d | |" % [sd, r["name"], r["tier"], ", ".join(PackedStringArray(r["niches"])), TownModel.fill(String(t["a"]), {"town": r["name"]}), SavedFor.house_in(r["kinds"], t), t["price"]])
	print(str(seen))
	quit(0)


static func country(sd: int, preset: String, rev: int) -> Array:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if not ch.call(&"create", DataRoot.preset_path(preset), sd, DataRoot.schema_path()):
		return []
	var rows: Array = ch.call(&"get_settlements")
	var plan := D.make_plan(sd, rows, int((rows[0] as Dictionary)["id"]) if not rows.is_empty() else 0, {}, "?", rev)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var d := RegionDesign.new()
	d.country_rev = rev
	d.settlement_facts = SettlementPlanner.facts_from(ch, plan)
	d.setup(bel, sd, plan, true)
	var out: Array = []
	for rec: Dictionary in d.settlement_recs:
		var fx: Variant = d.settlement_facts.get(int(rec.get("settlement_id", 0)), {})
		var t := TownSizes.from_record(rec, fx if fx is Dictionary else {})
		out.append({"rec": rec, "town": t, "businesses": TownModel.plan_town(sd, t)})
	return out
