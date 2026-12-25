extends "res://world/settlement/tools/dump_settlements.gd"
## Towns and cities on a classic plan (SETTLEMENTS.md 20): the region plan's outlying hamlets raised to the tiers
## given, then planned and drawn as dump_settlements draws them (walls, district frames and anchors included).
## Headless:
##
##   godot --headless --path game --script res://world/settlement/tools/town_plans.gd -- out=/abs/dir \
##       [seed=1] [tiers=2,3,4] [m=0.5] [span=360] [pics=1]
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
