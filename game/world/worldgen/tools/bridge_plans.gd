extends "res://world/settlement/tools/dump_settlements.gd"
## Worldgen lane, the bridge (docs/prod/worldgen/RECORDS.md section 5): the region a journey jumps into, cut from a
## world.generator=v2 Chronicle at two points in time, with each outlying settlement planned from its Chronicle plan
## (kind, tier, households, structures, walls, districts, history). Headless; plan pictures as dump_settlements makes:
##
##   godot --headless --path game --script res://world/worldgen/tools/bridge_plans.gd -- out=/abs/dir \
##       [seed=1] [preset=old_empire] [years=40,100] [focus=0] [m=0.25] [span=260] [pics=0]
##
## `focus` is the index of the settlement the journey jumps into (Chronicle order). Per year: settlement_y<Y>_<hamlet>.png,
## valley_y<Y>.png, and BRIDGE lines (kind, tier, homes, the plan's structures raised and refused, walls, history).


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		var eq := a.find("=")
		if eq > 0:
			args[a.substr(0, eq)] = a.substr(eq + 1)
	var out_dir := String(args.get("out", ""))
	if out_dir == "":
		print("bridge_plans: out=<absolute directory> is required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var seed_v := String(args.get("seed", "1")).to_int()
	var preset := String(args.get("preset", "old_empire"))
	var m := String(args.get("m", "0.25")).to_float()
	var span := String(args.get("span", "260")).to_float()
	var pics := String(args.get("pics", "1")) != "0"
	var years: Array[int] = []
	for y: String in String(args.get("years", "40,100")).split(",", false):
		years.append(y.to_int())
	var ch: Object = ClassDB.instantiate("Chronicle")
	if not bool(ch.call("create_with", DataRoot.preset_path(preset), seed_v, DataRoot.schema_path(), {"world.generator": "v2"})):
		print("bridge_plans: create failed: %s" % str(ch.call("get_error")))
		quit(1)
		return
	var sts: Array = ch.call("get_settlements")
	var focus_id := int((sts[clampi(String(args.get("focus", "0")).to_int(), 0, sts.size() - 1)] as Dictionary)["id"])
	var at := 0
	for y in years:
		if y > at:
			ch.call("run_years", y - at)
			at = y
		var settlements: Array = ch.call("get_settlements")
		var plan := D.make_plan(seed_v, settlements, focus_id, {})
		if plan.has("error"):
			print("bridge_plans: plan failed: %s" % str(plan["error"]))
			quit(1)
			return
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(seed_v)
		design = RegionDesign.new()
		design.settlement_facts = SettlementPlanner.facts_from(ch, plan)
		var t0 := Time.get_ticks_msec()
		design.setup(bel, seed_v, plan, true)
		print("BRIDGE year %d: focus %d, design %d ms, %d settlements" % [int(ch.call("get_year")), focus_id, Time.get_ticks_msec() - t0, design.settlement_recs.size()])
		for rec: Dictionary in design.settlement_recs:
			_summary(rec)
			_bridge_line(y, rec)
			if pics:
				_picture(rec, out_dir.path_join("settlement_y%d_%s.png" % [y, String(rec["hamlet_id"])]), m, span)
		if pics:
			_valley(out_dir.path_join("valley_y%d.png" % y))
	quit(0)


func _bridge_line(year: int, rec: Dictionary) -> void:
	var pl: Dictionary = rec.get("plan", {})
	var fx: Dictionary = design.settlement_facts.get(int(rec["settlement_id"]), {})
	var full: Dictionary = fx.get("plan", {})
	var homes := 0
	var raised := {}
	var dated := 0
	for b: Dictionary in rec["buildings"]:
		if String(b["role"]) == "home":
			homes += 1
		else:
			raised[String(b["type"])] = int(raised.get(String(b["type"]), 0)) + 1
		if b.has("since"):
			dated += 1
	for cp: Dictionary in rec.get("centre_pieces", []):
		if (SettlementPlanner.rules()["footprints"] as Dictionary).has(String(cp["type"])):
			raised[String(cp["type"])] = int(raised.get(String(cp["type"]), 0)) + 1
	var refused: Array = []
	for st: Variant in full.get("structures", []):
		var t := String((st as Dictionary).get("type", ""))
		if not raised.has(t) and not SettlementPlanner.PLAN_SKIP.has(t) and not refused.has(t):
			refused.append(t)
	print("BRIDGE y%d %s %s: kind %s tier %s households %d -> homes %d, raised %s, dated %d, not raised %s, walls %s, captured %s, quarters %d" % [
		year, String(rec["hamlet_id"]), String(rec["name"]), String(pl.get("kind_id", "?")), String(pl.get("tier_name", "?")),
		int(full.get("households", 0)), homes, str(raised), dated, str(refused), str(pl.get("walls", {})), str(pl.get("captured", [])),
		(pl.get("quarters", []) as Array).size()])
	var back := 0
	var slen := 0.0
	for st: Dictionary in rec.get("streets", []):
		slen += SettlementPlanner.poly_len(st["points"])
		if bool(st.get("back", false)):
			back += 1
	var ws: Array = rec.get("walls", [])
	var gates := ws.filter(func(w: Dictionary) -> bool: return bool(w["gate"])).size()
	var towers := ws.filter(func(w: Dictionary) -> bool: return String(w["side"]) == "corner").size()
	print("BRIDGE   streets %d (back lanes %d, %.0f m), misses %s, walls %d runs, %d gates, %d towers" % [(rec.get("streets", []) as Array).size(), back, slen,
		str(rec.get("misses", {})), ws.size() - gates - towers, gates, towers])
