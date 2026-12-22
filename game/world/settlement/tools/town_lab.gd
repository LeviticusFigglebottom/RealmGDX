extends SceneTree
## Town plans as numbers for tools/worldgen/town_plan_draw.py: real Chronicle plans (site_plans.json, made by
## world/worldgen/tools/site_plans_dump.gd) laid on a region's hamlets, any culture, headless and quick:
##
##   godot --headless --path game --script res://world/settlement/tools/town_lab.gd -- out=/abs/file.json \
##       [seed=1] [places=town:hearthfolk,city:imperial,capital:fjordfolk] [warm=1]
##
## A place is <tier or tier/kind>:<culture>[:<layout>]. Prints a line a place: buildings, homes, streets, walls, misses, ms.

const D := preload("res://world/region/region_design.gd")
const PLANS := "res://world/settlement/tests/site_plans.json"


## The facts of "tier[/kind]:culture[:layout]" from the exemplars; {} when none fits.
static func facts_of(place: String) -> Dictionary:
	var f := place.split(":")
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLANS))
	if not (doc is Dictionary):
		return {}
	var kind := {"capital": "capital/capital", "city": "city/city", "town": "town/market_town", "village": "village/village"}
	var row: Dictionary = (doc as Dictionary).get(String(kind.get(f[0], f[0])), {})
	if row.is_empty():
		return {}
	var plan: Dictionary = (row["plan"] as Dictionary).duplicate(true)
	if f.size() > 2 and f[2] != "":
		plan["layout"] = f[2]
	else:
		plan.erase("layout")                  # another culture than the exemplar's: its own layout is drawn
	return {"culture": f[1], "prosperity": float(row["prosperity"]), "plan": plan}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var seed_v := String(args.get("seed", "1")).to_int()
	if args.has("parts"):
		var pf := FileAccess.open(String(args["parts"]), FileAccess.READ)      # a list tier_frames.gd wrote (dump=)
		await _warm_parts(pf.get_var())
		quit(0)
		return
	var facts: Array = []
	for p: String in String(args.get("places", "town:hearthfolk,city:imperial,capital:fjordfolk")).split(",", false):
		facts.append(facts_of(p))
	SettlementPlanner.tool_facts = facts
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed_v)
	var d := RegionDesign.new()
	d.settlement_knobs = {}
	var t0 := Time.get_ticks_msec()
	d.setup(bel, seed_v, D.make_plan(seed_v, [], 0, {}), true)
	print("LAB design %d ms" % (Time.get_ticks_msec() - t0))
	var recs: Array = d.settlement_recs
	if String(args.get("warm", "0")) == "1":
		await _warm(d)
	var out: Array = []
	for rec: Dictionary in recs:
		if not rec.has("tier"):
			continue
		var homes := 0
		var types := {}
		for b: Dictionary in rec["buildings"]:
			homes += 1 if String(b["role"]) == "home" else 0
			types[String(b["type"])] = int(types.get(String(b["type"]), 0)) + 1
		var keys := {}
		for st: Dictionary in d.sites:
			if String(st.get("settlement", "")) == String(rec["id"]):
				for p2: Dictionary in st["parts"]:
					if String(p2["kind"]) == "structure":
						keys[RegionSites.part_key(p2)] = true
		print("LAB %s %s %s %s/%s: %d buildings, %d homes, %d streets, %d walls, %d prefabs, misses %s" % [rec["hamlet_id"], rec["culture"], rec["tier"], rec["layout"], rec["net"],
			(rec["buildings"] as Array).size(), homes, (rec["streets"] as Array).size(), (rec["walls"] as Array).size(), keys.size(), str(rec["misses"])])
		print("LAB   types %s; compounds %s" % [str(types), str((rec["compounds"] as Array).map(func(x: Dictionary) -> String: return String(x["id"])))])
		out.append(_plain(rec))
	var roads: Array = []
	for rd: Dictionary in d.plan.get("roads", []):
		roads.append(_plain({"points": rd["points"], "half_width": rd["half_width"]}))
	var f2 := FileAccess.open(String(args.get("out", "user://town_lab.json")), FileAccess.WRITE)
	f2.store_string(JSON.stringify({"seed": seed_v, "places": out, "roads": roads}))
	f2.close()
	quit(0)


## Grows every prefab of the towns into the craft cache (user://cache), so a windowed run after this finds them.
func _warm(d: RegionDesign) -> void:
	var by := {}
	for st: Dictionary in d.sites:
		if String(st.get("kind", "")) == "settlement":
			for p: Dictionary in st["parts"]:
				if String(p["kind"]) == "structure":
					by[RegionSites.part_key(p)] = p
	await _warm_parts(by.values())


func _warm_parts(parts: Array) -> void:
	var kit := RegionSites.new()
	var t0 := Time.get_ticks_msec()
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void: kit.prefab(parts[i]), parts.size(), 10, true, "town warm")
	var told := 0
	while not WorkerThreadPool.is_group_task_completed(grp):      # frames go on: a growth reads its meshes back through the main thread
		await process_frame
		var got := WorkerThreadPool.get_group_processed_element_count(grp)
		if got >= told + 20:
			told = got
			print("LAB warming: %d of %d, %d ms" % [got, parts.size(), Time.get_ticks_msec() - t0])
	WorkerThreadPool.wait_for_group_task_completion(grp)
	print("LAB warmed %d prefabs in %d ms" % [parts.size(), Time.get_ticks_msec() - t0])


## Vectors and rectangles as arrays, for JSON.
static func _plain(v: Variant) -> Variant:
	if v is Vector2:
		return [v.x, v.y]
	if v is Rect2:
		return [v.position.x, v.position.y, v.size.x, v.size.y]
	if v is PackedVector2Array or v is Array:
		var a: Array = []
		for x: Variant in v:
			a.append(_plain(x))
		return a
	if v is Dictionary:
		var o := {}
		for k: Variant in v:
			if not ["path", "fit", "signature", "dress"].has(String(k)):
				o[String(k)] = _plain(v[k])
		return o
	return v
