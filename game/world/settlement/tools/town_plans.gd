extends "res://world/settlement/tools/dump_settlements.gd"
## Towns and cities on a classic plan (SETTLEMENTS.md 20): the region plan's outlying hamlets raised to the tiers
## given, then planned and drawn as dump_settlements draws them (walls, district frames and anchors included).
## Headless:
##
##   godot --headless --path game --script res://world/settlement/tools/town_plans.gd -- out=/abs/dir \
##       [seed=1] [tiers=2,3,4] [m=0.5] [span=360] [pics=1] [shapes=green,quay] | [sheet=8 [climate=cold]]
##
## `tiers`: the tier index (0 hamlet, 1 village, 2 town, 3 city, 4 metropolis) of hamlet_1, hamlet_2, ... in turn.
## Prints the summary lines (TOWN: tier, layout, net, streets, districts, walls), the design time and the draw.


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		var eq := a.find("=")
		if eq > 0:
			args[a.substr(0, eq)] = a.substr(eq + 1)
	var out_dir := String(args.get("out", ""))
	if out_dir == "":
		print("town_plans: out=<absolute directory> is required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var seed_v := String(args.get("seed", "1")).to_int()
	var m := String(args.get("m", "0.5")).to_float()
	var span := String(args.get("span", "360")).to_float()
	var pics := String(args.get("pics", "1")) != "0"
	var tiers: Array[int] = []
	for t: String in String(args.get("tiers", "2,3,4")).split(",", false):
		tiers.append(t.to_int())
	if args.has("sheet"):
		_sheet(int(args["sheet"]), args, out_dir)
		quit(0)
		return
	SettlementPlanner.tool_shapes = Array(String(args.get("shapes", "")).split(",", false))      # shapes=green,quay: of hamlet_1, hamlet_2 ...
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed_v)
	var plan := D.make_plan(seed_v, [], 0, {})
	var k := 0
	for h: Dictionary in plan.get("hamlets", []):
		if String(h.get("id", "")) == "hub" or bool(h.get("hub", false)) or String(h.get("node", "")) == "hub":
			continue
		if k < tiers.size():
			h["tier"] = tiers[k]
		k += 1
	design = RegionDesign.new()
	var t0 := Time.get_ticks_msec()
	design.setup(bel, seed_v, plan, true)
	print("TOWNS seed %d: design %d ms, %d sites, %d settlements" % [seed_v, Time.get_ticks_msec() - t0, design.sites.size(), design.settlement_recs.size()])
	for rec: Dictionary in design.settlement_recs:
		_summary(rec)
		if pics:
			_picture(rec, out_dir.path_join("town_s%d_%s.png" % [seed_v, String(rec["hamlet_id"])]), m, span)
	quit(0)


## sheet=N: every shape a village may have (rules "village_shapes"), each at the first place of worlds 1 to N whose ground offers it.
func _sheet(worlds: int, args: Dictionary, out_dir: String) -> void:
	var shapes: Dictionary = SettlementPlanner.shaped_rules()["village_shapes"]["shapes"]
	var left: Array = shapes.keys()
	preload("res://world/region/region_planner.gd").tool_villages = range(8)
	if args.has("shapes"):
		left = Array(String(args["shapes"]).split(",", false))
	for sv in range(1, worlds + 1):
		if left.is_empty():
			break
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sv)
		var ov := {"world.climate": String(args.get("climate", ["temperate", "cold", "warm", "hot"][sv % 4]))}
		var d := RegionDesign.new()
		d.setup(bel, sv, D.make_plan(sv, [], 0, ov), true)
		var plan := D.make_plan(sv, [], 0, ov)
		var given := {}
		for i in d.hamlets.size():
			var hm: Dictionary = d.hamlets[i]
			var li := VillageShape.lie(d, hm["pos"])
			var may: Array = shapes.keys().filter(func(k: String) -> bool: return VillageShape.can(shapes[k], li))
			var pick := ""
			for k2: String in left:                 # a shape few places can have goes first
				if may.has(k2) and (pick == "" or (shapes[k2] as Dictionary).get("when", {}).size() > (shapes[pick] as Dictionary).get("when", {}).size()):
					pick = k2
			print("LIE %d %s at %s: water %.0f slope %.3f knoll %.1f: %s -> %s" % [sv, hm["id"], hm["pos"], li["water"], li["slope"], li["knoll"], may, pick])
			if pick != "":
				left.erase(pick)
				given[String(hm["id"])] = pick
		if given.is_empty():
			continue
		for h: Dictionary in plan["hamlets"]:
			if given.has(String(h["id"])):
				h["tier"] = 1
				h["shape"] = given[String(h["id"])]
		design = RegionDesign.new()
		design.setup(bel, sv, plan, true)
		for rec: Dictionary in design.settlement_recs:
			if given.has(String(rec["hamlet_id"])):
				_summary(rec)
				print("SHAPE %s seed %d %s %s: %d houses of %d, %s" % [rec.get("shape", ""), sv, rec["hamlet_id"], rec["culture"], (rec["buildings"] as Array).size(), int(rec.get("target", 0)), rec.get("misses", {})])
				_picture(rec, out_dir.path_join("shape_%s_s%d.png" % [rec.get("shape", ""), sv]), 0.5, 220.0)
	print("SHAPES left without a place: %s" % [left])
