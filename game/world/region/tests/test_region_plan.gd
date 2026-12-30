extends SceneTree
## Region plan (docs/slice/region/PLAN_FORMAT.md): format, validity, the untouched basin, determinism with
## Linux-measured golden digests, every honoured knob, real Chronicle settlements, purity of the sources.

const RegionPlan := preload("res://world/region/region_plan.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const RegionPlanValidator := preload("res://world/region/region_plan_validator.gd")

## Golden digests, measured on Linux (Godot 4.8-beta5, x86_64). The planner uses only IEEE-exact arithmetic, so
## Windows must print the same. If data/biomes, data/world/region_rules.json or region_basin.json change on
## purpose, re-measure: the test prints the digests it got.
## planner_rev 3 (format version 1 unchanged): the river's surface covers Belorgard's own bed above its falls (cloud
## D's request, PLAN_WORLD.md 8a), which moves the river's levels and the elevation, hamlet heights and bridges
## that follow them. Also depends on Belorgard's design ground (valley_landscape_builder.gd sample_height), which
## the inputs sample for the seed. planner_rev 3 at 493e7cc4 (reach keys still in region_rules.json, so another
## data_digest): seed1 38f2c583..., seed7 4ac182b2..., seed424242_tiny_cold 7b210d7e.... planner_rev 2 goldens (2d900ce6 to the fifth session's merge): seed1 56768f31...,
## seed7 edf9d108..., seed424242_tiny_cold b8d57b97...; planner_rev 1 (ad0d6ad7): seed1 8c6d114a..., seed7
## 008b52e2..., seed424242_tiny_cold a61f8718...; README "Changes for consumers" says what moved.
## Re-measured for the cloud-L registry lane (3 new biomes, widened envelopes; docs/cloud/l/REGISTRY.md): the two
## default plans have the same content as before (seed1 56768f31..., seed7 edf9d108...); only inputs.data_digest
## moved. The tiny cold plan (b8d57b97...) now takes tundra instead of lakeland.
## Re-measured on claude/duet-l-all-wired (cloud L's registry and biomes merged onto integration b0a01e7b, whose
## goldens were seed1 6855936a..., seed7 eb49321d..., seed424242_tiny_cold 092a3b07...): L's data moves the digests.
## Re-measured for the lands by climate and seed (was seed1 0b16e02d..., seed7 101ba099..., seed424242_tiny_cold 11388b11...): the
## lands are chosen by the ground each seed and climate has, worn back where one took too much, and the home wears one of them.
const GOLDENS := {
	# By the country's number: a journey keeps the number it was begun under, so what an older number gives never moves again.
	RegionSwitch.MOUTHS: {
		# (24 December 2026: twelve dungeon sites where there were three, eight more kinds of place among them, by the owner's order; measured on the join with
		# next6 b9bcc4de7, whose lands by climate and seed had moved them to bca86000..., 62c6e637..., be1ebb4b...)
		# (25 December 2026, batch 7: only inputs.data_digest moved. WE took the words `ice_line` out of region_basin.json and changed its doc line; with
		# that file as it was at b9bcc4de7 this very tree still gives 8ca0ceaf..., 1f04dbb3..., b5543912..., 76 of 76: no plan is another.)
		# (25 December 2026: the blight's heart is offered by fen, witchwood and deep wood, for countries laid out from now on; a journey
		# already begun keeps its plan in its save, test_country_kept)
		"seed1_default": "921b47e2abc3111f00558c515090503b68b3cec232bcd6ccc97273ddd1d472a0",
		"seed7_default": "d87bde7a83472970f8756cd7a0a48cbf00c3c45578191d4f84968c2562f2ee17",
		"seed424242_tiny_cold": "b9f6cf7dc7be973a83898ba1ef796fcdee45d1a85528152bfab29d6e6e4561a2",
	},
	# (29 December 2026: new rows, no moved ones; number 3 is in no released build. Measured on Linux at f0a1d85b.)
	RegionSwitch.GROUNDED: {
		"seed1_default": "966df167936ee57e104df4694004c549ba1a49846eb8a6ec9af7fded42fd0daf",
		"seed7_default": "00fc6d32fb26d9bcc6cd6dfc03934c0c7a771308fa7b67805d9f38e72d19a4b9",
		"seed424242_tiny_cold": "5646cf2bffa9975dbb30c3d988872611409d36eca7b0b6409238d665e8d2111a",
	},
}

var _passed := 0
var _failed := 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		print("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	call_deferred("_run")


const REV := RegionSwitch.GROUNDED      # the country every row below asks for, but those that name another
const GROUND := 3                       # the ground under Belorgard its rows were measured on (ValleySession.home_land_rev)


func _plan(seed_v: int, overrides: Dictionary = {}, rev := REV) -> Array:
	var inputs := RegionPlanInputs.build(seed_v, RegionPlanInputs.demo_settlements(), 0, overrides, "?", rev, GROUND)
	return [RegionPlanner.plan(inputs), inputs]


func _valid(plan: Dictionary, inputs: Dictionary) -> Dictionary:
	return RegionPlanValidator.validate(plan, inputs, {})


func _outlying(plan: Dictionary) -> int:
	var c := 0
	for h: Dictionary in plan["hamlets"]:
		if not bool(h["hub"]):
			c += 1
	return c


func _run() -> void:
	var baseline_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	print("==========================================================================")
	print("REGION PLAN SUITE (format %s v%d)" % [RegionPlan.FORMAT, RegionPlan.VERSION])
	print("==========================================================================")
	var t0 := Time.get_ticks_msec()
	var made := _plan(1)
	var plan: Dictionary = made[0]
	var inputs: Dictionary = made[1]
	var plan_ms := Time.get_ticks_msec() - t0

	# ---------------------------------------------------------------- A. format
	_check(not inputs.has("error"), "[RGN-A1] inputs build from data/", String(inputs.get("error", "")))
	_check(not plan.has("error") and String(plan.get("format", "")) == RegionPlan.FORMAT and int(plan.get("version", 0)) == RegionPlan.VERSION,
			"[RGN-A2] planner returns a version %d plan" % RegionPlan.VERSION, "%d ms, %s" % [plan_ms, String(plan.get("error", ""))])
	if plan.has("error") or inputs.has("error"):
		print("REGION_PLAN: %d passed, %d failed" % [_passed, _failed + 1])
		quit(1)
		return
	_check(RegionPlan.verify_digest(plan), "[RGN-A3] digest verifies", String(plan["digest"]))
	_check(float(plan["bounds"]["size_m"]) == 2000.0, "[RGN-A4] default knobs give a 2 x 2 km valley", str(plan["bounds"]))
	var back := RegionPlan.from_json_text(RegionPlan.to_json_text(plan))
	_check(RegionPlan.compute_digest(back) == String(plan["digest"]) and bool(_valid(back, inputs)["ok"]),
			"[RGN-A5] JSON round trip keeps the plan and its digest")

	# ---------------------------------------------------------------- B. validity
	var res := _valid(plan, inputs)
	_check(bool(res["ok"]), "[RGN-B1] default plan passes the validator", str(res["errors"]))
	var outl := _outlying(plan)
	_check(outl >= 3 and outl <= 4 and (plan["hamlets"] as Array).size() >= 4 and (plan["hamlets"] as Array).size() <= 5,
			"[RGN-B2] 3 or 4 outlying hamlets, 4 or 5 with the hub", "%d outlying" % outl)
	var ids: Array = plan["biomes"]["ids"]
	var min_share := 1.0
	for s: float in plan["biomes"]["share"]:
		min_share = minf(min_share, s)
	_check(ids.size() >= 6 and min_share >= 0.02, "[RGN-B3] at least 6 biomes, each leading on 2 % of the valley or more",
			"%s shares %s" % [str(ids), str(plan["biomes"]["share"])])
	var chron_ok := true
	var demo_ids := {}
	for s: Dictionary in RegionPlanInputs.demo_settlements():
		demo_ids[int(s["id"])] = String(s["name"])
	for h: Dictionary in plan["hamlets"]:
		chron_ok = chron_ok and demo_ids.has(int(h["settlement_id"])) and String(demo_ids[int(h["settlement_id"])]) == String(h["name"]) and not bool(h["synthetic"])
	_check(chron_ok, "[RGN-B4] every hamlet is one of the given settlements, by id and name")
	var region_bridges := 0
	for b: Dictionary in plan["bridges"]:
		if not bool(b["basin"]):
			region_bridges += 1
	var region_roads := 0
	for r: Dictionary in plan["roads"]:
		if not bool(r["basin"]):
			region_roads += 1
	_check(region_roads >= 5, "[RGN-B5] region roads exist beyond the basin's six", "%d region roads, %d region bridges" % [region_roads, region_bridges])
	# (three until 24 December 2026: G014 asks for a country with dungeons in it, region_rules.json dungeons.per_km2 3.0)
	_check((plan["sites"] as Array).size() == 12, "[RGN-B6] default density gives 12 dungeon sites on 4 km2", str((plan["sites"] as Array).size()))
	var w := RegionPlan.biome_weights_at(plan, 333.3, -712.25)
	var wsum := 0.0
	for v: float in w:
		wsum += v
	_check(w.size() == ids.size() and absf(wsum - 1.0) < 1.0e-4, "[RGN-B7] biome_weights_at returns K weights that add up to 1", "%f" % wsum)
	var el: Dictionary = plan["elevation"]
	var probe := 37 * int(el["n"]) + 61
	_check(absf(RegionPlan.elevation_at(plan, float(el["origin"]) + 61.0 * float(el["cell_m"]), float(el["origin"]) + 37.0 * float(el["cell_m"]))
			- float((el["data"] as PackedFloat32Array)[probe])) < 1.0e-4, "[RGN-B8] elevation_at returns the sample at a lattice point")

	# The validator must bite: each of these broken copies has to be refused.
	var broken := plan.duplicate(true)
	(broken["sites"] as Array)[0]["pos"] = Vector2(40.0, 40.0)
	broken["digest"] = RegionPlan.compute_digest(broken)
	_check(not bool(_valid(broken, inputs)["ok"]), "[RGN-B9] a site moved into the basin is refused")
	broken = plan.duplicate(true)
	var cut := -1
	for i in (broken["roads"] as Array).size():
		var r: Dictionary = broken["roads"][i]
		if not bool(r["basin"]) and (String(r["from"]).begins_with("hamlet") or String(r["to"]).begins_with("hamlet")):
			cut = i
			break
	(broken["roads"] as Array).remove_at(cut)
	broken["digest"] = RegionPlan.compute_digest(broken)
	_check(cut >= 0 and not bool(_valid(broken, inputs)["ok"]), "[RGN-B10] a hamlet cut off from the roads is refused")
	broken = plan.duplicate(true)
	broken["bridges"] = []
	for r: Dictionary in broken["roads"]:
		r["bridges"] = []
	broken["digest"] = RegionPlan.compute_digest(broken)
	_check(not bool(_valid(broken, inputs)["ok"]), "[RGN-B11] a river crossing without a bridge is refused")
	broken = plan.duplicate(true)
	(broken["hamlets"] as Array)[1]["radius_m"] = 99.0
	_check(not bool(_valid(broken, inputs)["ok"]), "[RGN-B12] an edited plan with a stale digest is refused")
	broken = plan.duplicate(true)
	var rp: PackedVector2Array = broken["river"]["points"]
	rp[int(broken["river"]["basin_range"][0]) + 3] += Vector2(1.0, 0.0)
	broken["river"]["points"] = rp
	broken["digest"] = RegionPlan.compute_digest(broken)
	_check(not bool(_valid(broken, inputs)["ok"]), "[RGN-B13] a moved basin river point is refused")
	# B14: a region road laid across another without a shared node.
	broken = plan.duplicate(true)
	var victim: Dictionary = {}
	for r: Dictionary in broken["roads"]:
		if not bool(r["basin"]) and (r["points"] as PackedVector2Array).size() >= 6:
			victim = r
			break
	var vp: PackedVector2Array = victim.get("points", PackedVector2Array())
	if vp.size() >= 6:
		var mid := (vp[2] + vp[3]) * 0.5
		var along := (vp[3] - vp[2]).normalized()
		var across := Vector2(-along.y, along.x) * 15.0
		(broken["roads"] as Array).append({"id": "road_x", "kind": String(victim["kind"]), "half_width": 2.5,
				"points": PackedVector2Array([RegionPlan.qv(mid - across), RegionPlan.qv(mid + across)]), "length_m": 30.0,
				"from": String(victim["from"]), "to": String(victim["from"]), "basin": false, "bridges": []})
	broken["digest"] = RegionPlan.compute_digest(broken)
	var cross_errs: Array = _valid(broken, inputs)["errors"]
	var cross_hit := false
	for e: Variant in cross_errs:
		cross_hit = cross_hit or String(e).contains("without a shared node")
	_check(vp.size() >= 6 and cross_hit, "[RGN-B14] two roads crossing without a shared node are refused", str(cross_errs))
	_check(int(plan.get("planner_rev", 0)) == RegionPlan.PLANNER_REV and RegionPlan.VERSION == 1,
			"[RGN-B15] the plan carries planner_rev %d and format version 1" % RegionPlan.PLANNER_REV, str(plan.get("planner_rev")))

	# ---------------------------------------------------------------- C. the basin is untouched
	var builder := ValleyLandscapeBuilder.new()
	builder.call("_build_splines_and_buckets")
	var br: Array = plan["river"]["basin_range"]
	var live_river: PackedVector2Array = builder.river_spline
	var same := live_river.size() == int(br[1]) - int(br[0]) + 1
	if same:
		for i in live_river.size():
			same = same and live_river[i] == (plan["river"]["points"] as PackedVector2Array)[int(br[0]) + i]
	_check(same, "[RGN-C1] the plan's basin river is ValleyLandscapeBuilder.river_spline, point for point", "%d points" % live_river.size())
	var roads_same := (builder.road_splines as Dictionary).size() == 6
	for rid: String in (builder.road_splines as Dictionary).keys():
		var mine := RegionPlan.find_by_id(plan["roads"], rid)
		roads_same = roads_same and not mine.is_empty() and bool(mine["basin"]) \
				and (mine["points"] as PackedVector2Array) == (builder.road_splines[rid] as PackedVector2Array)
	_check(roads_same, "[RGN-C2] the basin's six roads are in the plan unchanged")
	var basin_bridge := RegionPlan.find_by_id(plan["bridges"], "basin_bridge")
	_check(float(plan["basin"]["half_m"]) == ValleyLandscapeBuilder.PLAYABLE_HALF_EXTENT
			and not basin_bridge.is_empty() and (basin_bridge["pos"] as Vector2) == ValleyLandscapeBuilder.BRIDGE_CENTER,
			"[RGN-C3] basin extent and bridge match the builder's constants")
	var joins := true
	var join_detail := ""
	for ex: Dictionary in plan["basin"]["exits"]:
		if String(ex["kind"]) != "road":
			continue
		var live: PackedVector2Array = builder.road_splines[String(ex["ref"])]
		var found := false
		for r: Dictionary in plan["roads"]:
			if bool(r["basin"]):
				continue
			var pts: PackedVector2Array = r["points"]
			for end: Array in [["from", 0, 1], ["to", pts.size() - 1, pts.size() - 2]]:
				if String(r[end[0]]) == String(ex["id"]):
					var out_dir := (pts[int(end[2])] - pts[int(end[1])]).normalized()
					found = pts[int(end[1])] == live[live.size() - 1] and out_dir.dot(ex["dir"] as Vector2) > 0.9
					join_detail += "%s:%s dot=%.3f " % [String(ex["id"]), String(r["id"]), out_dir.dot(ex["dir"] as Vector2)]
		joins = joins and found
	_check(joins, "[RGN-C4] a region road leaves each basin road exit from its last point, along its heading", join_detail)
	var rpts: PackedVector2Array = plan["river"]["points"]
	var b0 := int(br[0])
	var b1 := int(br[1])
	var up_dir := (rpts[b0] - rpts[b0 - 1]).normalized()
	var in_dir := (rpts[b0 + 1] - rpts[b0]).normalized()
	var out_dir2 := (rpts[b1] - rpts[b1 - 1]).normalized()
	var dn_dir := (rpts[b1 + 1] - rpts[b1]).normalized()
	_check(up_dir.dot(in_dir) > 0.97 and out_dir2.dot(dn_dir) > 0.97 and rpts[b0].distance_to(rpts[b0 - 1]) < 20.0 and rpts[b1].distance_to(rpts[b1 + 1]) < 20.0,
			"[RGN-C5] the region river meets the basin's river ends without a gap or a kink",
			"dots %.3f %.3f gaps %.2f %.2f" % [up_dir.dot(in_dir), out_dir2.dot(dn_dir), rpts[b0].distance_to(rpts[b0 - 1]), rpts[b1].distance_to(rpts[b1 + 1])])
	var sy: PackedFloat32Array = plan["river"]["surface_y"]
	_check(sy[0] > sy[b0] and sy[b0] > sy[b1] and sy[b1] > sy[sy.size() - 1], "[RGN-C6] the river falls all the way: north edge > basin in > basin out > south edge",
			"%.2f %.2f %.2f %.2f" % [sy[0], sy[b0], sy[b1], sy[sy.size() - 1]])
	# planner_rev 3: the water covers Belorgard's own bed along its reach above the falls (cloud D, PLAN_WORLD.md 8a).
	var reach: Dictionary = inputs.get("basin_reach", {})
	var rz := PackedFloat64Array(reach.get("z", []))
	var rbed := PackedFloat64Array(reach.get("bed", []))
	var steps0: Dictionary = (inputs["basin"]["river"]["surface_steps"] as Array)[0]
	_check(rz.size() > 100 and rz.size() == rbed.size() and rz[0] < -250.0 and rz[rz.size() - 1] < float(steps0["z_below"]),
			"[RGN-C7] the inputs carry Belorgard's bed from its north border down to the falls",
			"%d stations, %s to %s" % [rz.size(), str(rz[0]) if rz.size() > 0 else "-", str(rz[rz.size() - 1]) if rz.size() > 0 else "-"])
	var depth_r := float((inputs["rules"]["river"] as Dictionary).get("reach_depth_m", RegionPlan.REACH_DEPTH_M))
	var top_bed := -INF
	for v: float in rbed:
		top_bed = maxf(top_bed, v)
	# Seed 1: cloud D measured Belorgard's built field at the border, highest cell by the river's middle 18.0 m.
	_check(int(plan["seed"]) == 1 and is_equal_approx(top_bed, 18.0) and float(sy[b0]) == 19.0,
			"[RGN-C8] seed 1: the river comes into Belorgard at 19.0 m, its bed at the border (18.0 m, as D measured) + 0.95 m rounded up to 1/16 m",
			"bed %.2f surface %.2f" % [top_bed, sy[b0]])
	var covered := true
	var cover_detail := ""
	for i in range(b0, b1 + 1):
		var need := -INF
		for k in rz.size():
			if rz[k] >= rpts[i].y:
				need = maxf(need, rbed[k] + depth_r)
		if sy[i] < need - 1.0 / 32.0 or (i > 0 and sy[i] > sy[i - 1]):
			covered = false
			cover_detail = "point %d z %.1f surface %.2f needs %.2f" % [i, rpts[i].y, sy[i], need]
			break
	_check(covered,
			"[RGN-C9] along the reach the surface covers every bed below it by the depth and never rises downstream", cover_detail)
	var made42 := _plan(42)
	var p42: Dictionary = made42[0]
	var bed42 := PackedFloat64Array((made42[1] as Dictionary)["basin_reach"]["bed"])
	var top42 := -INF
	for v: float in bed42:
		top42 = maxf(top42, v)
	var sy42: PackedFloat32Array = p42["river"]["surface_y"]
	var b42 := int(p42["river"]["basin_range"][0])
	_check(float(sy42[b42]) == ceilf((top42 + depth_r) * 16.0) / 16.0 and top42 != top_bed and _valid(p42, made42[1])["ok"],
			"[RGN-C10] the level follows the seed's own ground (seed 42 has another bed, and its plan is valid)",
			"seed 42 bed %.2f surface %.2f (seed 1 bed %.2f)" % [top42, sy42[b42], top_bed])
	var low := plan.duplicate(true)
	var low_sy: PackedFloat32Array = (low["river"]["surface_y"] as PackedFloat32Array).duplicate()
	for i in range(0, b0 + 1):
		low_sy[i] = minf(low_sy[i], RegionPlan.q16(float(steps0["surface_y"])) + float(b0 - i) * 0.0625)
	for i in range(b0 + 1, b1 + 1):
		low_sy[i] = minf(low_sy[i], RegionPlan.q16(float(steps0["surface_y"])))
	low["river"]["surface_y"] = low_sy
	low["digest"] = RegionPlan.compute_digest(low)
	var low_errs: Array = _valid(low, inputs)["errors"]
	var low_hit := false
	for e: Variant in low_errs:
		low_hit = low_hit or String(e).contains("does not cover Belorgard's bed")
	_check(low_hit, "[RGN-C11] a plan whose river enters at Belorgard's upper water level (under the bed) is refused",
			str(low_errs.slice(0, 3)))
	builder = null

	# ---------------------------------------------------------------- D. determinism
	var again: Dictionary = _plan(1)[0]
	_check(String(again["digest"]) == String(plan["digest"]) and RegionPlan.canonical_text(again) == RegionPlan.canonical_text(plan),
			"[RGN-D1] same inputs give the same plan, byte for byte")
	var p7: Dictionary = _plan(7)[0]
	var p_tiny: Dictionary = _plan(424242, {"world.size": "tiny", "world.climate": "cold"})[0]
	_check(String(p7["digest"]) != String(plan["digest"]), "[RGN-D2] another seed gives another plan")
	for rev: int in GOLDENS:
		var got := {"seed1_default": plan, "seed7_default": p7, "seed424242_tiny_cold": p_tiny}
		if rev != REV:
			got = {"seed1_default": _plan(1, {}, rev)[0], "seed7_default": _plan(7, {}, rev)[0],
				"seed424242_tiny_cold": _plan(424242, {"world.size": "tiny", "world.climate": "cold"}, rev)[0]}
		for name: String in GOLDENS[rev]:
			var digest := String(got[name]["digest"])
			print("  GOLDEN country %d %s %s" % [rev, name, digest])
			_check(String(GOLDENS[rev][name]) == digest, "[RGN-D3] golden digest of country number %d, %s (Linux-measured)" % [rev, name],
					"expected %s got %s" % [String(GOLDENS[rev][name]), digest])
	var shuffled: Array = RegionPlanInputs.demo_settlements()
	shuffled.reverse()
	var p_shuf := RegionPlanner.plan(RegionPlanInputs.build(1, shuffled, 0, {}, "?", REV, GROUND))
	_check(String(p_shuf["digest"]) == String(plan["digest"]), "[RGN-D4] the order of the settlement records does not matter")

	# ---------------------------------------------------------------- E. seeds
	var swept: Array = [["seed1", plan], ["seed7", p7], ["seed424242 tiny cold", p_tiny]]
	var seeds_ok := true
	var seed_detail := ""
	var untrailed := ""
	for sv: int in [2, 3, 4, 5, 6, 7, 8, 99, 123456789, 0x7FFFFFFFFFFF]:
		var mp := _plan(sv)
		var r2 := _valid(mp[0], mp[1])
		swept.append(["seed %d" % sv, mp[0]])
		if not bool(r2["ok"]):
			seeds_ok = false
			seed_detail += "seed %d: %s " % [sv, str(r2["errors"])]
		for st: Dictionary in mp[0]["sites"]:
			if String(st["node"]) == "":
				untrailed += "seed %d %s; " % [sv, String(st["id"])]
	_check(seeds_ok, "[RGN-E1] ten more seeds all give valid plans", seed_detail)
	_check(untrailed == "", "[RGN-E2] every dungeon site on those seeds has a trail to the roads", untrailed)

	# ---------------------------------------------------------------- F. knobs
	var knob_cases := [
		["world.size tiny", {"world.size": "tiny"}],
		["world.size huge", {"world.size": "huge"}],
		["world.size custom 3.5 km", {"world.size": "custom", "world.size_km": 3.5}],
		["world.mountainousness 2", {"world.mountainousness": 2.0}],
		["world.climate cold", {"world.climate": "cold"}],
		["world.climate warm", {"world.climate": "warm"}],
		["world.climate_spread 2", {"world.climate_spread": 2.0}],
		["world.climate_axis radial", {"world.climate_axis": "radial"}],
		["world.rainfall 0.5", {"world.rainfall": 0.5}],
		["world.dungeon_density 0", {"world.dungeon_density": 0.0}],
		["world.dungeon_density 2", {"world.dungeon_density": 2.0}],
		["settlement.density 2", {"settlement.density": 2.0}],
		["biomes.target_count 8", {"biomes.target_count": 8}],
		["biomes.target_count 3", {"biomes.target_count": 3}],
		["biomes.enabled six", {"biomes.enabled": ["birch_hills", "chalk_downs", "fen", "highland_moor", "steppe", "taiga"]}],
		["biomes.weights", {"biomes.weights": {String(ids[0]): 0.0}}],
		["biomes.patch_scale_km 0.5", {"biomes.patch_scale_km": 0.5}],
		["biomes.climate_fidelity 0.1", {"biomes.climate_fidelity": 0.1}],
		["biomes.edge_blend_m 160", {"biomes.edge_blend_m": 160.0}],
	]
	var by_name := {}
	var digests := {String(plan["digest"]): "default"}
	for kc: Array in knob_cases:
		var mk := _plan(1, kc[1])
		var kp: Dictionary = mk[0]
		var kr := _valid(kp, mk[1])
		var fresh := not digests.has(String(kp.get("digest", "")))
		digests[String(kp.get("digest", ""))] = String(kc[0])
		by_name[String(kc[0])] = kp
		swept.append([String(kc[0]), kp])
		_check(bool(kr["ok"]) and fresh, "[RGN-F1] %s: a valid plan that differs from the others" % String(kc[0]),
				"" if bool(kr["ok"]) else str(kr["errors"]))
	_check(float(by_name["world.size tiny"]["bounds"]["size_m"]) == 1600.0 and float(by_name["world.size huge"]["bounds"]["size_m"]) == 2800.0
			and float(by_name["world.size custom 3.5 km"]["bounds"]["size_m"]) == 1920.0, "[RGN-F2] world.size sets the valley's extent")
	_check(float(by_name["world.mountainousness 2"]["elevation"]["max_y"]) > float(plan["elevation"]["max_y"]) + 10.0,
			"[RGN-F3] world.mountainousness raises the relief", "%.1f vs %.1f" % [float(by_name["world.mountainousness 2"]["elevation"]["max_y"]), float(plan["elevation"]["max_y"])])
	_check(by_name["world.climate cold"]["biomes"]["ids"] != ids and by_name["world.climate warm"]["biomes"]["ids"] != ids
			and by_name["world.climate cold"]["biomes"]["ids"] != by_name["world.climate warm"]["biomes"]["ids"],
			"[RGN-F4] world.climate changes which biomes the valley has",
			"cold %s warm %s" % [str(by_name["world.climate cold"]["biomes"]["ids"]), str(by_name["world.climate warm"]["biomes"]["ids"])])
	_check((by_name["world.dungeon_density 0"]["sites"] as Array).is_empty()
			and (by_name["world.dungeon_density 2"]["sites"] as Array).size() + int(by_name["world.dungeon_density 2"]["stats"].get("sites_unplaced", 0)) == 24
			and (by_name["world.dungeon_density 2"]["sites"] as Array).size() >= 16,
			"[RGN-F5] world.dungeon_density sets the number of dungeon sites", "%d at density 2" % (by_name["world.dungeon_density 2"]["sites"] as Array).size())
	_check(_outlying(by_name["settlement.density 2"]) == 4 and _outlying(plan) == 3, "[RGN-F6] settlement.density gives 3 or 4 outlying hamlets")
	_check((by_name["biomes.target_count 8"]["biomes"]["ids"] as Array).size() == 8 and (by_name["biomes.target_count 3"]["biomes"]["ids"] as Array).size() == 3,
			"[RGN-F7] biomes.target_count sets the number of biomes")
	var allowed := ["birch_hills", "chalk_downs", "fen", "highland_moor", "steppe", "taiga", String(plan["basin"]["biome"])]
	var only_allowed := true
	for id: String in by_name["biomes.enabled six"]["biomes"]["ids"]:
		only_allowed = only_allowed and allowed.has(id)
	_check(only_allowed, "[RGN-F8] biomes.enabled limits the biomes (the basin's own biome stays)", str(by_name["biomes.enabled six"]["biomes"]["ids"]))
	_check(not (by_name["biomes.weights"]["biomes"]["ids"] as Array).has(String(ids[0])) or String(ids[0]) == String(plan["basin"]["biome"]),
			"[RGN-F9] a biome weighted 0 leaves the valley", str(by_name["biomes.weights"]["biomes"]["ids"]))
	_check(_mixed_samples(by_name["biomes.edge_blend_m 160"]) > _mixed_samples(plan) * 2, "[RGN-F10] biomes.edge_blend_m widens the blend",
			"%d vs %d mixed samples" % [_mixed_samples(by_name["biomes.edge_blend_m 160"]), _mixed_samples(plan)])

	# ---------------------------------------------------------------- G. a real Chronicle
	if ClassDB.class_exists(&"Chronicle"):
		var ch: Object = ClassDB.instantiate(&"Chronicle")
		ch.call(&"set_threads", 2)
		var created: bool = ch.call(&"create", DataRoot.preset_path("old_empire"), 1, DataRoot.schema_path())
		_check(created, "[RGN-G1] Chronicle old_empire seed 1 is created")
		if created:
			ch.call(&"run_years", 2)
			var setls: Array = ch.call(&"get_settlements")
			var focus := int((setls[0] as Dictionary)["id"])
			var ci := RegionPlanInputs.build(1, setls, focus, {}, "?", REV, GROUND)
			var cp := RegionPlanner.plan(ci)
			swept.append(["chronicle old_empire", cp])
			var cr := _valid(cp, ci)
			_check(bool(cr["ok"]), "[RGN-G2] a plan from the Chronicle's own settlements is valid", str(cr["errors"]))
			var names := {}
			for s: Dictionary in setls:
				names[int(s["id"])] = String(s["name"])
			var all_real := true
			var listing := ""
			for h: Dictionary in cp["hamlets"]:
				all_real = all_real and names.has(int(h["settlement_id"])) and String(names[int(h["settlement_id"])]) == String(h["name"])
				listing += "%s=%s " % [String(h["id"]), String(h["name"])]
			_check(all_real and int(cp["hamlets"][0]["settlement_id"]) == focus, "[RGN-G3] hub and hamlets are the Chronicle's settlements", listing)
			var cp2 := RegionPlanner.plan(RegionPlanInputs.build(1, ch.call(&"get_settlements"), focus, {}, "?", REV, GROUND))
			_check(String(cp2["digest"]) == String(cp["digest"]), "[RGN-G4] the Chronicle-fed plan is deterministic", String(cp["digest"]))
		ch = null
	else:
		_check(false, "[RGN-G1] class Chronicle is registered")
	var empty := RegionPlanner.plan(RegionPlanInputs.build(5, [], 0, {}, "?", REV, GROUND))
	var er := RegionPlanValidator.validate(empty, RegionPlanInputs.build(5, [], 0, {}, "?", REV, GROUND), {})
	_check(bool(er["ok"]) and bool(empty["hamlets"][1]["synthetic"]) and int(empty["hamlets"][1]["settlement_id"]) == 0,
			"[RGN-G5] with no settlements the hamlets are marked synthetic and the plan is still valid", str(er["errors"]))

	swept.append(["no settlements", empty])

	# ---------------------------------------------------------------- I. what the paged world (cloud D) relies on
	var contract := ""
	for sw: Array in swept:
		var why := _consumer_contract(sw[1], inputs["rules"])
		if why != "":
			contract += "%s: %s; " % [String(sw[0]), why]
	var cut_hr := plan.duplicate(true)
	for rd: Dictionary in cut_hr["roads"]:
		if not bool(rd["basin"]) and String(rd["kind"]) == String(inputs["rules"]["kinds"]["road"]["trunk"]):
			rd["kind"] = String(inputs["rules"]["kinds"]["road"]["link"])
	cut_hr["digest"] = RegionPlan.compute_digest(cut_hr)
	var hr_errs: Array = _valid(cut_hr, inputs)["errors"]
	var hr_hit := false
	for e: Variant in hr_errs:
		hr_hit = hr_hit or String(e).contains("not on the valley's edge")
	_check(_consumer_contract(cut_hr, inputs["rules"]) != "" and hr_hit, "[RGN-I2] the check and validator rule 6c bite: highroads turned to lanes are refused", str(hr_errs))
	_check(contract == "", "[RGN-I1] on %d plans: a road at a basin gate is a highroad, the highroads from each gate run on to their own edge node on the bounds, node ids match their kinds, synthetic hamlets have settlement_id 0; hamlet ids are hub then hamlet_1.. without a gap, 3 or 4 outlying, none unplaced (start.place)" % swept.size(), contract)

	# ---------------------------------------------------------------- H. purity of the sources
	var forbidden := RegEx.new()
	forbidden.compile("\\b(randf|randi|randf_range|randi_range|randomize|sin|cos|tan|asin|acos|atan|atan2|pow|exp|log|var_to_bytes|store_var|get_tree)\\s*\\(|\\b(add_child|get_node|instantiate)\\s*\\(|\\b(RandomNumberGenerator|Time|OS|Engine|FileAccess|DirAccess|Input|ResourceLoader|ClassDB)\\.")
	var nouns: Array = []
	for b: Dictionary in inputs["biomes"]:
		nouns.append(String(b["id"]))
	for p: Dictionary in inputs["pois"]:
		nouns.append(String(p["id"]))
	var hits := ""
	for file: String in ["region_plan.gd", "region_planner.gd", "region_plan_validator.gd", "great_water.gd"]:
		var src := FileAccess.get_file_as_string("res://world/region/" + file)
		var code := ""
		for line: String in src.split("\n"):
			var hash_at := line.find("#")
			code += (line.substr(0, hash_at) if hash_at >= 0 else line) + "\n"
		for m: RegExMatch in forbidden.search_all(code):
			hits += "%s:%s " % [file, m.get_string()]
		for noun: String in nouns:
			if code.contains("\"" + noun + "\""):
				hits += "%s:noun '%s' " % [file, noun]
	_check(hits == "", "[RGN-H1] planner sources: no raw RNG, clock, OS, files, scene tree, C-library maths or registry nouns", hits)

	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) - baseline_orphans
	_check(orphans == 0, "[RGN-H2] zero orphan nodes", str(orphans))
	print("REGION_PLAN: %d passed, %d failed, %d ms" % [_passed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)


## The parts of the plan the paged world reads beyond the validator's rules (PLAN_FORMAT section 8, "Guarantees
## consumers use"). "" when they hold, else what broke.
func _consumer_contract(plan: Dictionary, rules: Dictionary) -> String:
	var kinds: Dictionary = rules["kinds"]
	var trunk := String(kinds["road"]["trunk"])
	var edge_kind := String(kinds["node"]["edge"])
	var gate_kind := String(kinds["node"]["gate"])
	var out := ""
	var gates := {}
	for ex: Dictionary in plan["basin"]["exits"]:
		if String(ex["kind"]) == "road":
			gates[String(ex["id"])] = true
	var edges := {}
	var half := float(plan["bounds"]["half_m"])
	for nd: Dictionary in plan["nodes"]:
		var id := String(nd["id"])
		var k := String(nd["kind"])
		if (k == edge_kind) != id.begins_with("edge_"):
			out += "node %s kind %s; " % [id, k]
		if k == edge_kind:
			edges[id] = true
			# RegionDesign runs a highroad on out of the valley square to the side its edge node lies on (within 1 m).
			var p: Vector2 = nd["pos"]
			if absf(absf(p.x) - half) > 0.01 and absf(absf(p.y) - half) > 0.01:
				out += "edge node %s at %s is not on the bounds; " % [id, str(p)]
		if k == gate_kind and not gates.has(id):
			out += "gate node %s is no road exit; " % id
	for rd: Dictionary in plan["roads"]:
		if not bool(rd["basin"]) and (gates.has(String(rd["from"])) or gates.has(String(rd["to"]))) and String(rd["kind"]) != trunk:
			out += "road %s at a gate is a %s; " % [String(rd["id"]), String(rd["kind"])]
	# Walk the highroads from each gate as the paged world does (RegionDesign.highroad_from): it must end on an
	# edge node, and each gate on its own one.
	var reached := {}
	for g: String in gates.keys():
		var node := g
		var used := {}
		for _hop in 64:
			var nxt := ""
			for rd: Dictionary in plan["roads"]:
				if bool(rd["basin"]) or used.has(String(rd["id"])) or String(rd["kind"]) != trunk:
					continue
				if String(rd["from"]) == node:
					nxt = String(rd["to"])
				elif String(rd["to"]) == node:
					nxt = String(rd["from"])
				else:
					continue
				used[String(rd["id"])] = true
				break
			if nxt == "":
				break
			node = nxt
			if edges.has(node):
				break
		if not edges.has(node):
			out += "highroad from %s ends at %s, not on the edge; " % [g, node]
		elif reached.has(node):
			out += "highroads from %s and %s share edge %s; " % [g, String(reached[node]), node]
		else:
			reached[node] = g
	if edges.size() != gates.size():
		out += "%d edge nodes for %d gates; " % [edges.size(), gates.size()]
	for h: Dictionary in plan["hamlets"]:
		if bool(h["synthetic"]) != (int(h["settlement_id"]) == 0):
			out += "hamlet %s synthetic %s with settlement_id %d; " % [String(h["id"]), str(h["synthetic"]), int(h["settlement_id"])]
	# start.place (data/config/schema.json enum hub, hamlet_1..hamlet_4): the hub first as "hub", then the outlying
	# hamlets as hamlet_1.. in order with no gap, each its own node, never more than rules.hamlets.max_outlying (4),
	# and none left unplaced (so hamlet_k is always the k-th nearest settlement given).
	var hl: Array = plan["hamlets"]
	var hr: Dictionary = rules["hamlets"]
	if hl.is_empty() or String((hl[0] as Dictionary)["id"]) != "hub" or not bool((hl[0] as Dictionary)["hub"]):
		out += "hamlets[0] is not the hub; "
	for k in range(1, hl.size()):
		var h: Dictionary = hl[k]
		if String(h["id"]) != "hamlet_%d" % k or String(h["node"]) != String(h["id"]) or bool(h["hub"]):
			out += "hamlets[%d] is %s (node %s), not hamlet_%d; " % [k, String(h["id"]), String(h["node"]), k]
	if hl.size() - 1 < int(hr["min_outlying"]) or hl.size() - 1 > int(hr["max_outlying"]) or int(hr["max_outlying"]) != 4:
		out += "%d outlying hamlets (rules %d..%d, start.place offers 4); " % [hl.size() - 1, int(hr["min_outlying"]), int(hr["max_outlying"])]
	if (plan.get("stats", {}) as Dictionary).has("hamlets_unplaced"):
		out += "%d hamlet(s) unplaced; " % int(plan["stats"]["hamlets_unplaced"])
	return out


## Number of biome samples that are a blend (no single weight is 255).
func _mixed_samples(plan: Dictionary) -> int:
	var data: PackedByteArray = plan["biomes"]["data"]
	var k := (plan["biomes"]["ids"] as Array).size()
	var mixed := 0
	for s in data.size() / k:
		var pure := false
		for b in k:
			if data[s * k + b] == 255:
				pure = true
		if not pure:
			mixed += 1
	return mixed
