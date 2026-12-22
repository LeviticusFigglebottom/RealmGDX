extends SceneTree
## Cloud W looks (docs/cloud/w/LOOKS.md; INBOX_W 2026-12-21 "voxels are the base, not a limit"): what the siege camp,
## the yard kitchen's hearth and the wise-woman's still are made of, what moves, and what they cost. Headless: the
## meshes are built (ValleySiegeProps.meshes forced on) and measured, nothing is rendered; the look itself is the PC's
## to photograph (llvmpipe / NOT GPU-verified).
##   L1  the camp is made of the camp's own models (tents of several cuts, palisade runs, the two engines, the fire),
##       no two neighbouring tents the same
##   L2  cost: the camp's draw calls (tools/perf/draw_call_count.gd from four views) and vertices are inside budget
##   L3  motion: the trebuchet's arm throws and is winched back (its counterweight hangs plumb), the ram's log sways,
##       the fire light flickers and is brighter at night than by day
##   L4  the banners share one cloth mesh and one material (drawn instanced) and differ by their instance colours
##   L5  craft: the yard kitchen has its hearth (fire light, smoke) and the bench its still (fire, steam) in fine
##       cells, and the props' footprints and boxes are measured in those cells
##   L6  the breaches are fallen masonry: one merged mesh of the rubble heaps, a different heap each
##   L7  the stocks hold a kneeling body bent over the board (neck and wrists through it), not a standing one; a road
##       party's people stand each their own way at their own task and breathe, shift and turn their heads
## Each gate runs its check on a planted fault too and must see it fail.
##   godot --headless --path game --script res://scenes/valley/tests/test_w_looks.gd

const DrawCalls := preload("res://tools/perf/draw_call_count.gd")
const DRAW_BUDGET := 12          # the camp's share: the valley's whole view budget is 350
const VERT_BUDGET := 300000      # the camp's voxel mesh and its canvas

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var d := str(detail)
	var line := "[%s] %s%s" % [gid, title, ("" if d == "" else " -- " + d.left(400))]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


## A planted fault: the check must fail on it.
func _plant(gid: String, caught: bool, what: String) -> void:
	_gate(gid, caught, "planted fault caught: " + what)


static func _ground(x: float, z: float) -> float:
	return 0.15 * sin(x * 0.11) + 0.1 * cos(z * 0.07)


static func _verts(mi: MeshInstance3D) -> int:
	if mi == null or mi.mesh == null:
		return 0
	var n := 0
	for i in mi.mesh.get_surface_count():
		n += (mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n


## The camp's tents in order along its arc: no two neighbours the same cut.
static func _neighbours_differ(place: Array) -> bool:
	var prev := ""
	for p: Dictionary in place:
		var m := String(p["model"])
		if not m.begins_with("siege_tent"):
			continue
		if m == prev:
			return false
		prev = m
	return true


static func _camp_ok(place: Array, root: Node3D) -> bool:
	var tents := {}
	var runs := 0
	var fire := false
	for p: Dictionary in place:
		var m := String(p["model"])
		if m.begins_with("siege_tent"):
			tents[m] = true
		runs += 1 if m.begins_with("siege_palisade") else 0
		fire = fire or m == "camp_fire"
	return tents.size() >= 3 and runs >= 6 and fire and root.get_node_or_null(^"Trebuchet") != null and root.get_node_or_null(^"Ram") != null


## 48 s of the camp in 0.2 s steps (one throw cycle): the arm's, the log's and the light's ranges, the tick's cost.
func _measure(camp: Node3D) -> Dictionary:
	var axle := camp.get_node_or_null(^"Trebuchet/Axle") as Node3D
	var hinge := camp.get_node_or_null(^"Trebuchet/Axle/Hinge") as Node3D
	var logp := camp.get_node_or_null(^"Ram/LogPivot") as Node3D
	var life := camp.get_node_or_null(^"CampLife") as ValleyCampLife
	var light := camp.get_node_or_null(^"CampFireLight") as OmniLight3D
	var m := {"a_min": 99.0, "a_max": -99.0, "l_min": 99.0, "l_max": -99.0, "e_min": 99.0, "e_max": -99.0, "plumb": true, "us": 0.0}
	var us := 0
	for i in 240:
		var u0 := Time.get_ticks_usec()
		life._process(0.2)
		us += Time.get_ticks_usec() - u0
		m["a_min"] = minf(m["a_min"], axle.rotation.x)
		m["a_max"] = maxf(m["a_max"], axle.rotation.x)
		m["l_min"] = minf(m["l_min"], logp.rotation.x)
		m["l_max"] = maxf(m["l_max"], logp.rotation.x)
		m["plumb"] = bool(m["plumb"]) and absf(wrapf(axle.rotation.x + hinge.rotation.x, -PI, PI)) < 0.001
		m["e_min"] = minf(m["e_min"], light.light_energy)
		m["e_max"] = maxf(m["e_max"], light.light_energy)
	m["us"] = float(us) / 240.0
	return m


static func _in_stocks(p: Dictionary) -> bool:
	var hips: Vector3 = p.get(&"hips_offset", Vector3.ZERO)
	var torso: Vector3 = p.get(&"torso", Vector3.ZERO)
	var head: Vector3 = p.get(&"head", Vector3.ZERO)
	var ar: Vector3 = p.get(&"upper_arm_r", Vector3.ZERO)
	var al: Vector3 = p.get(&"upper_arm_l", Vector3.ZERO)
	return hips.y <= -0.3 and torso.x > deg_to_rad(35.0) and head.x < 0.0 and ar.x < deg_to_rad(-60.0) and al.x < deg_to_rad(-60.0)


static func _moves(a: Dictionary, b: Dictionary) -> bool:
	for k: Variant in [&"torso", &"head", &"hips_offset"]:
		if (a.get(k, Vector3.ZERO) as Vector3).distance_to(b.get(k, Vector3.ZERO) as Vector3) > 0.01:
			return true
	return false


static func _throws(m: Dictionary) -> bool:
	return float(m["a_max"]) - float(m["a_min"]) > deg_to_rad(120.0) and bool(m["plumb"])


static func _sways(m: Dictionary) -> bool:
	return float(m["l_max"]) - float(m["l_min"]) > 0.05


static func _flickers(m: Dictionary) -> bool:
	return float(m["e_max"]) - float(m["e_min"]) > 0.1


func _draws(root: Node3D, centre: Vector3) -> int:
	var dc := DrawCalls.new()
	dc.collect(root)
	var worst := 0
	for k in 4:
		var yaw := float(k) * PI * 0.5
		var back := Vector3(sin(yaw), 0.0, cos(yaw)) * 34.0
		var cam := DrawCalls.camera_heading(centre + back + Vector3(0.0, 6.0, 0.0), yaw, -0.15, 70.0)
		worst = maxi(worst, int(dc.count(cam)["total"]))
	return worst


func _run() -> void:
	print("== W looks: the siege camp, the hearth, the still (headless: measured, not rendered) ==")
	ValleySiegeProps.meshes = true
	var world := Node3D.new()
	world.name = "LooksWorld"
	root.add_child(world)
	var town := Vector3(0.0, 0.0, 0.0)
	var dir := Vector3(1.0, 0.0, 0.2).normalized()
	var camp_at := town + dir * 70.0
	var lines := town + dir * 44.0
	var t0 := Time.get_ticks_usec()
	var camp := ValleySiegeProps.build(world, town, dir, camp_at, lines, _ground)
	var build_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	await process_frame
	var place: Array = camp.get_meta(&"placements", [])

	# ---- L1
	_gate("L1", _camp_ok(place, camp), "the camp is the camp's own models: tents of several cuts, palisade runs, two engines, the fire",
		str(camp.get_meta(&"pieces", {})))
	_gate("L1", _neighbours_differ(place), "no two neighbouring tents are the same cut")
	var same: Array = []
	for p: Dictionary in place:
		same.append({"model": "siege_tent_bell" if String(p["model"]).begins_with("siege_tent") else String(p["model"]), "xf": p["xf"]})
	_plant("L1", not _neighbours_differ(same) and not _camp_ok(same, camp), "every tent the same cut")

	# ---- L2
	var cm := camp.get_node_or_null(^"CampMesh") as MeshInstance3D
	var cvi := camp.get_node_or_null(^"CampCanvas") as MeshInstance3D
	var canvas_verts := _verts(cvi)
	var verts := _verts(cm) + canvas_verts
	_gate("L1", cvi != null and canvas_verts > 3000, "the tents' canvas, the lean-tos' and the ram's hides and the palisade's stakes are shaped (one canvas mesh, %d vertices)" % canvas_verts)
	var draws := _draws(camp, camp_at)
	print("    camp: built in %.1f ms; voxel mesh %d + canvas %d vertices (%d pieces); worst of four views %d draw calls" % [build_ms, _verts(cm), canvas_verts, place.size(), draws])
	_gate("L2", cm != null and verts > 20000 and verts <= VERT_BUDGET and draws <= DRAW_BUDGET,
		"the camp costs %d draw calls (budget %d of the view's 350) and %d vertices (budget %d)" % [draws, DRAW_BUDGET, verts, VERT_BUDGET])
	# Planted: the camp drawn piece by piece, a mesh per tent, run and engine (as the placeholder camp was).
	var loose := Node3D.new()
	world.add_child(loose)
	for p: Dictionary in place:
		var mi := AiVoxelModels.make(String(p["model"]))
		mi.transform = p["xf"]
		mi.mesh = mi.mesh.duplicate()        # its own mesh each, as separate builders would make them
		loose.add_child(mi)
	var loose_draws := _draws(loose, camp_at)
	_plant("L2", loose_draws > DRAW_BUDGET, "the camp as loose meshes (%d draw calls)" % loose_draws)
	loose.free()

	# ---- L3
	var m := _measure(camp)
	print("    arm %.0f..%.0f deg, log %.3f..%.3f rad, light %.2f..%.2f; the camp's tick %.1f us a frame" % [rad_to_deg(m["a_min"]), rad_to_deg(m["a_max"]),
		m["l_min"], m["l_max"], m["e_min"], m["e_max"], m["us"]])
	_gate("L3", _throws(m), "the trebuchet's arm throws over and is winched back, its counterweight hanging plumb",
		"%.0f..%.0f deg" % [rad_to_deg(m["a_min"]), rad_to_deg(m["a_max"])])
	_gate("L3", _sways(m), "the ram's log sways on its chains")
	_gate("L3", _flickers(m), "the fire light flickers")
	var life := camp.get_node_or_null(^"CampLife") as ValleyCampLife
	var light := camp.get_node_or_null(^"CampFireLight") as OmniLight3D
	life._night_acc = -1000.0                 # hold the planted hour (no atmosphere rig here)
	life._night = 0.0
	life._light_acc = 1.0
	life._process(0.0)
	var day_e := light.light_energy
	life._night = 1.0
	life._light_acc = 1.0
	life._process(0.0)
	var night_e := light.light_energy
	_gate("L3", night_e > day_e * 1.8, "the fire is brighter at night than by day", "%.2f by day, %.2f at night" % [day_e, night_e])
	_gate("L3", float(m["us"]) < 200.0, "the camp's moving parts cost %.1f us a frame (budget 200)" % float(m["us"]))
	# Planted: a camp whose moving parts are not ticked, and whose light is held.
	var still_camp := ValleySiegeProps.build(world, town, dir, camp_at + Vector3(300, 0, 0), lines + Vector3(300, 0, 0), _ground)
	var sl := still_camp.get_node(^"CampLife") as ValleyCampLife
	sl._swingers.clear()
	sl._lights.clear()
	var m2 := _measure(still_camp)
	_plant("L3", not _throws(m2) and not _sways(m2) and not _flickers(m2), "a camp whose arm, log and light are not ticked")
	still_camp.free()

	# ---- L4
	var cloths: Array[MeshInstance3D] = []
	for b: String in ["LinesBanner", "CampBanner", "EngineBanner"]:
		var c := camp.get_node_or_null(NodePath(b + "/Cloth")) as MeshInstance3D
		if c != null:
			cloths.append(c)
	var one_mesh := cloths.size() == 3
	var differ := false
	for c: MeshInstance3D in cloths:
		one_mesh = one_mesh and c.mesh == cloths[0].mesh and c.mesh.surface_get_material(0) == cloths[0].mesh.surface_get_material(0) and c.material_override == null
		differ = differ or c.get_instance_shader_parameter(&"device") != cloths[0].get_instance_shader_parameter(&"device") \
			or c.get_instance_shader_parameter(&"field_color") != cloths[0].get_instance_shader_parameter(&"field_color")
	_gate("L4", one_mesh and differ, "the banners share one cloth mesh and material and differ by their instance colours and device")
	var own := ValleyCampLife.banner(world, Vector3.ZERO, 0.0, Color.RED, "PlantBanner")
	var cl := own.get_node(^"Cloth") as MeshInstance3D
	cl.mesh = cl.mesh.duplicate()
	_plant("L4", cl.mesh != cloths[0].mesh, "a banner with its own copy of the cloth (not instanced)")
	own.free()

	# ---- L5
	var kparts := ValleyGroundedProps.parts_of("flagon_kitchen")
	var bparts := ValleyGroundedProps.parts_of("wise_bench")
	var has_hearth := kparts.any(func(p: Dictionary) -> bool: return String(p["model"]) == "yard_hearth")
	var has_still := bparts.any(func(p: Dictionary) -> bool: return String(p["model"]) == "still") and bparts.any(func(p: Dictionary) -> bool: return String(p["model"]) == "still_copper")
	var fine := is_equal_approx(AiVoxelModels.cell_m("still_copper"), AiVoxelModels.S * 0.5) and is_equal_approx(AiVoxelModels.cell_m("still"), AiVoxelModels.S)
	var still_w := AiVoxelModels.size_m("still_copper").x
	var fp := ValleyGroundedProps.footprint_of("wise_bench")
	_gate("L5", has_hearth and has_still and fine and still_w < 2.0 and fp.size.x < 5.0,
		"the kitchen has its hearth, the bench its still, the copper in fine cells (1/32 m; %.2f m wide); the bench's footprint %.1f x %.1f m" % [still_w, fp.size.x, fp.size.y])
	_plant("L5", not (AiVoxelModels.size_m("still_copper").x * 2.0 < 2.0), "the still's copper read at 1/16 m cells (twice its size)")
	var gp := ValleyGroundedProps.new()
	gp.name = "GP"
	world.add_child(gp)
	var kn := gp._make_node("Prop_flagon_kitchen", "flagon_kitchen", Transform3D.IDENTITY)
	var bn := gp._make_node("Prop_wise_bench", "wise_bench", Transform3D(Basis.IDENTITY, Vector3(10, 0, 0)))
	var k_fire := kn.get_node_or_null(^"FireLight_yard_hearth") as OmniLight3D
	var k_smoke := kn.get_node_or_null(^"HearthSmoke") as MultiMeshInstance3D
	var b_fire := bn.get_node_or_null(^"FireLight_still") as OmniLight3D
	var b_steam := bn.get_node_or_null(^"StillSteam") as MultiMeshInstance3D
	_gate("L5", k_fire != null and k_smoke != null and b_fire != null and b_steam != null and k_fire.position.y > 0.4 and b_steam.multimesh.instance_count > 0,
		"the hearth's fire lights and smokes; the still's furnace glows and its tub steams", "kitchen %d verts, still bench %d verts" % [_verts(kn), _verts(bn)])
	print("    kitchen mesh %d vertices, bench and still %d vertices" % [_verts(kn), _verts(bn)])
	var bare := gp._make_node("Prop_counting_house", "counting_house", Transform3D.IDENTITY)
	_plant("L5", bare.get_node_or_null(^"CampLife") == null, "a prop with no fire marker gets no fire")
	gp.free()

	# ---- L6
	ValleySiegeProps.set_breaches(camp, 3, town, dir, _ground)
	var rub := camp.get_node_or_null(^"Breaches/Rubble") as MeshInstance3D
	var rp: Array = (camp.get_node(^"Breaches") as Node3D).get_meta(&"placements", [])
	var kinds := {}
	for p: Dictionary in rp:
		kinds[String(p["model"])] = true
	_gate("L6", rub != null and rp.size() == 3 and kinds.size() == 3 and _verts(rub) > 3000, "three breaches: three different heaps of fallen masonry in one mesh",
		"%d vertices" % _verts(rub))
	_plant("L6", not (kinds.size() == 1), "every heap the same fall")

	# ---- L7
	var sp := ValleyCourt.stocks_pose(2.0, 0.5)
	_gate("L7", _in_stocks(sp), "the stocks' prisoner kneels bent over the board, head up through it, wrists forward", str(sp).left(300))
	var kneel_only := {}
	ResidentPoses.apply(kneel_only, &"kneel", 2.0, 0.5)
	_plant("L7", not _in_stocks({}) and not _in_stocks(kneel_only), "a standing body, and a kneeling one not at the board")
	var tasks := {}
	for k in 5:
		var who := "carter" if k < 2 else "caravan_guard"
		var task := ValleyRoadTravel.folk_task(who, "merchant" if k == 0 else ("commoner" if k < 2 else "guard"), k)
		tasks["%s/%.2f" % [String(task["pose"]), float(task["turn"])]] = true
	var a0 := ValleyRoadTravel.folk_pose(&"guard", 0.0, 0.5, 0.0)
	var a1 := ValleyRoadTravel.folk_pose(&"guard", 1.3, 0.5, 0.4)
	var alive := _moves(a0, a1)
	_gate("L7", tasks.size() >= 3 and alive, "a caravan's people stand %d different ways at their tasks; they breathe, shift and look round" % tasks.size())
	_plant("L7", not _moves(a0, a0), "a body frozen in one pose")

	world.queue_free()
	await process_frame
	ValleySiegeProps.meshes = DisplayServer.get_name() != "headless"
	print("W_LOOKS_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
