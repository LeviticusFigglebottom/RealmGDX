extends SceneTree
## What a country costs, near (rev=0) or wide (rev=1): time to plan it, to design it and its places, its far ground, memory.
##   godot --headless --path game --script res://world/region/tools/wide_cost.gd -- seed=1 preset=old_empire rev=1 [far=24] [say=1]

const D := preload("res://world/region/region_design.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")
const Timed := preload("res://world/region/tools/timed_planner.gd")


class Host extends RefCounted:
	var chronicle: Object
	var game_session: Object = null


func _initialize() -> void:
	_run.call_deferred()


## A design as a journey lays it: {design, plan, plan_ms, split, chronicle}.
static func lay(preset: String, seed_v: int, rev: int, over: Dictionary = {}) -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create", DataRoot.preset_path(preset), seed_v, DataRoot.schema_path())
	ch.call(&"run_years", 2)
	var h := Host.new()
	h.chronicle = ch
	var rows: Array = ch.call(&"get_settlements")
	var inputs := Inputs.build(seed_v, rows, int(rows[0]["id"]), over, "?", rev)
	var t0 := Time.get_ticks_msec()
	var pl := Timed.new()
	var plan := pl.run(inputs)
	var plan_ms := Time.get_ticks_msec() - t0
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed_v)
	var st := SettlementPlanner.journey_inputs(h, plan)
	var d := RegionDesign.new()
	d.settlement_facts = st["facts"]
	d.settlement_knobs = st["knobs"]
	for k: String in ["poi_knobs", "poi_events", "poi_sites"]:
		d.set_meta(StringName(k), st[k])
	d.setup(bel, seed_v, plan, true)
	return {"design": d, "plan": plan, "plan_ms": plan_ms, "split": pl.split, "chronicle": ch}


func _run() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var m0 := OS.get_static_memory_usage()
	var got := lay(String(a.get("preset", "old_empire")), int(a.get("seed", "1")), int(a.get("rev", "1")))
	var d: RegionDesign = got["design"]
	var parts := 0
	for st: Dictionary in d.sites:
		parts += (st["parts"] as Array).size()
	print("COST rev=%s %.1f km: plan %d ms %s; design %d ms %s; places of interest %.0f ms; memory +%.0f MB; %d sites, %d parts, %d pads; %d open pages" % [a.get("rev", "1"),
		float(got["plan"]["bounds"]["size_m"]) / 1000.0, got["plan_ms"], str(got["split"]), d.setup_ms, str(d.setup_split), float(d.get_meta(&"poi_plan_ms", 0.0)),
		(OS.get_static_memory_usage() - m0) / 1048576.0, d.sites.size(), parts, d.site_pads.size() / RegionPageField.PAD_N, d.open_pages().size()])
	print("  why %s" % str(d.get_meta(&"poi_why", {})))
	for rec: Dictionary in d.settlement_recs:
		var reach := 0.0
		var types := {}
		for b: Dictionary in rec["buildings"]:
			reach = maxf(reach, (b["pos"] as Vector2).distance_to(rec["pos"]))
			types[String(b["type"])] = true
		var gates := (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return bool(w["gate"]) and String(w["side"]) == "gate").size()
		print("  %s %s tier=%s %s: %d buildings of %d types, reach %.0f m, %s, gates %d, roads %d" % [rec["hamlet_id"], rec["name"], rec.get("tier", ""), str(rec["pos"]), (rec["buildings"] as Array).size(), types.size(), reach,
			rec["culture"], gates, SettlementPlanner.road_arms(d, RegionPlanFind.by_id(got["plan"], String(rec["hamlet_id"]))).size()])
		if a.has("say"):
			for f: Variant in SettlementAudit.faults(d, rec):
				print("      fault %s" % str(f))
	var n := int(a.get("far", "0"))
	if n > 0:
		var cols := PackedColorArray()
		for hx in VoxelOverworld.RING_COLS:
			cols.append(Color(hx).srgb_to_linear())
		var verts := 0
		var t1 := Time.get_ticks_msec()
		var pages := d.open_pages()
		for k in n:
			var arr := RegionPager.far_ground_arrays(d, pages[k * pages.size() / n], cols)
			verts += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		print("  far ground: %d pages asked, %.0f ms and %d vertices a page" % [n, float(Time.get_ticks_msec() - t1) / n, verts / n])
	quit(0)


class RegionPlanFind:
	static func by_id(plan: Dictionary, id: String) -> Dictionary:
		for h: Dictionary in plan["hamlets"]:
			if String(h["id"]) == id:
				return h
		return {}
