extends SceneTree
## The draw-call calculator's rules on small scenes, then a smoke run on the real valley (region off).
##   godot --headless --path game --script res://tools/perf/tests/test_draw_call_count.gd
## DRAW_CALL_TEST_SYNTHETIC_ONLY=1 skips the valley.

const DC := preload("res://tools/perf/draw_call_count.gd")

var fails := 0
var passes := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _box(parent: Node, at: Vector3, nm: String, mesh: Mesh = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh if mesh != null else BoxMesh.new()
	mi.position = at
	parent.add_child(mi)
	return mi


func _mm(parent: Node, at: Vector3, nm: String, n: int, mesh: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var buf := PackedFloat32Array()
	for i in n:
		buf.append_array([1, 0, 0, float(i) * 2.0, 0, 1, 0, 0, 0, 0, 1, 0])
	if n > 0:
		mm.buffer = buf
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.position = at
	parent.add_child(mmi)
	return mmi


## Draws of one fresh scene built by `build` (it adds to the given root), seen from the origin looking down -Z.
func _draws(build: Callable, opts := {}) -> Dictionary:
	var sc := Node3D.new()
	root.add_child(sc)
	build.call(sc)
	var dc := DC.new()
	dc.collect(sc)
	var cam := DC.camera(Vector3.ZERO, Basis.IDENTITY, 60.0, 16.0 / 9.0, 0.05, 100.0)
	var r := dc.count(cam, opts)
	sc.free()
	return r


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var shared := BoxMesh.new()
	shared.material = StandardMaterial3D.new()
	_ok(int(_draws(func(s: Node) -> void: _box(s, Vector3(0, 0, -10), "front"))["total"]) == 1, "a mesh in front: 1 draw")
	_ok(int(_draws(func(s: Node) -> void: _box(s, Vector3(0, 0, 10), "behind"))["total"]) == 0, "a mesh behind the camera: 0")
	_ok(int(_draws(func(s: Node) -> void: _box(s, Vector3(0, 0, -150), "far"))["total"]) == 0, "a mesh beyond the far plane: 0")
	_ok(int(_draws(func(s: Node) -> void: _box(s, Vector3(80, 0, -10), "side"))["total"]) == 0, "a mesh outside the side planes: 0")
	_ok(int(_draws(func(s: Node) -> void: _box(s, Vector3(0, 0, -100.4), "straddles far"))["total"]) == 1, "a mesh straddling the far plane: 1")
	_ok(int(_draws(func(s: Node) -> void: _mm(s, Vector3(0, 0, -10), "mm0", 0, shared))["total"]) == 0, "a MultiMesh with no instances: 0")
	_ok(int(_draws(func(s: Node) -> void:
		var m := _mm(s, Vector3(0, 0, -10), "mmv0", 4, shared)
		m.multimesh.visible_instance_count = 0)["total"]) == 0, "a MultiMesh with visible_instance_count 0: 0")
	_ok(int(_draws(func(s: Node) -> void: _mm(s, Vector3(0, 0, -10), "mm4", 4, shared))["total"]) == 1, "a MultiMesh of 4 in front: 1 draw")
	_ok(int(_draws(func(s: Node) -> void: _mm(s, Vector3(-60, 0, -10), "mm_reach", 40, shared))["total"]) == 1, "a MultiMesh whose instances reach into the frustum: 1 (its box is all its instances)")
	_ok(int(_draws(func(s: Node) -> void:
		var h := Node3D.new()
		h.visible = false
		s.add_child(h)
		_box(h, Vector3(0, 0, -10), "child of hidden"))["total"]) == 0, "a mesh under a hidden parent: 0")
	_ok(int(_draws(func(s: Node) -> void:
		var m := _box(s, Vector3(0, 0, -10), "range end 5")
		m.visibility_range_end = 5.0)["total"]) == 0, "visibility_range_end 5 at 10 m: 0")
	_ok(int(_draws(func(s: Node) -> void:
		var m := _box(s, Vector3(0, 0, -10), "range begin 20")
		m.visibility_range_begin = 20.0)["total"]) == 0, "visibility_range_begin 20 at 10 m: 0")
	_ok(int(_draws(func(s: Node) -> void:
		var m := _box(s, Vector3(0, 0, -10), "range 5..15")
		m.visibility_range_begin = 5.0
		m.visibility_range_end = 15.0)["total"]) == 1, "visibility range 5..15 at 10 m: 1")
	_ok(int(_draws(func(s: Node) -> void:
		var m := _box(s, Vector3(0, 0, -10), "fading out")
		m.visibility_range_end = 8.0
		m.visibility_range_end_margin = 3.0
		m.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF)["total"]) == 1, "end 8 + margin 3, fade self, at 10 m: 1 (drawn while it fades)")
	_ok(int(_draws(func(s: Node) -> void:
		var m := _box(s, Vector3(0, 0, -10), "no fade")
		m.visibility_range_end = 8.0
		m.visibility_range_end_margin = 3.0)["total"]) == 0, "end 8 + margin 3, fade disabled, at 10 m: 0")
	var two := ArrayMesh.new()
	for k in 2:
		two.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
	_ok(int(_draws(func(s: Node) -> void: _box(s, Vector3(0, 0, -10), "two surfaces", two))["total"]) == 2, "a mesh of two surfaces: 2")
	_ok(int(_draws(func(s: Node) -> void: _mm(s, Vector3(0, 0, -10), "mm two", 3, two))["total"]) == 2, "a MultiMesh of a two-surface mesh: 2")
	_ok(int(_draws(func(s: Node) -> void:
		var m := _box(s, Vector3(0, 0, -10), "layer 2")
		m.layers = 2, {})["total"]) == 1, "layer 2 with the default cull mask: 1")
	var r_layer := _draws(func(s: Node) -> void:
		var m := _box(s, Vector3(0, 0, -10), "layer 2 masked")
		m.layers = 2)
	var sc2 := Node3D.new()
	root.add_child(sc2)
	var lm := _box(sc2, Vector3(0, 0, -10), "layer 2 cull 1")
	lm.layers = 2
	var dcl := DC.new()
	dcl.collect(sc2)
	_ok(int(dcl.count(DC.camera(Vector3.ZERO, Basis.IDENTITY, 60.0, 16.0 / 9.0, 0.05, 100.0, 1))["total"]) == 0 and int(r_layer["total"]) == 1, "layer 2 against cull mask 1: 0")
	sc2.free()
	var r_m := _draws(func(s: Node) -> void:
		for k in 3:
			_box(s, Vector3(k * 2 - 2, 0, -10), "same %d" % k, shared))
	_ok(int(r_m["total"]) == 1 and int(r_m["merged"]) == 2, "three meshes sharing a mesh and material: drawn instanced as 1 (%d, merged %d)" % [int(r_m["total"]), int(r_m["merged"])])
	var r_mm2 := _draws(func(s: Node) -> void:
		for k in 3:
			_mm(s, Vector3(k * 2 - 2, 0, -10), "mm same %d" % k, 2, shared))
	_ok(int(r_mm2["total"]) == 3, "three MultiMeshes of one mesh: 3 (a MultiMesh never merges)")
	var np := StandardMaterial3D.new()
	np.next_pass = StandardMaterial3D.new()
	var npm := BoxMesh.new()
	npm.material = np
	_ok(int(_draws(func(s: Node) -> void: _box(s, Vector3(0, 0, -10), "next pass", npm))["total"]) == 2, "a material with a next pass: 2")
	_ok(int(_draws(func(s: Node) -> void:
		var m := _box(s, Vector3(0, 0, -10), "overlay")
		m.material_overlay = StandardMaterial3D.new())["total"]) == 2, "a material overlay: 2")
	_ok(int(_draws(func(s: Node) -> void:
		var m := _box(s, Vector3(0, 0, -10), "shadow only")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)["total"]) == 0, "a shadows-only mesh: 0 in the colour pass")
	# Shadows: a sun straight down, 4 cascades over the camera's 100 m (split at 10, 20, 50): a caster 5 m ahead is in
	# the first cascade only, one 35 m ahead in the third; a mesh with shadows off in none.
	var r_sh := _draws(func(s: Node) -> void:
		var sun := DirectionalLight3D.new()
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 150.0
		sun.rotation_degrees = Vector3(-90, 0, 0)
		s.add_child(sun)
		_box(s, Vector3(0, 0, -5), "near caster")
		_box(s, Vector3(0, 0, -35), "mid caster")
		var off := _box(s, Vector3(0, 0, -20), "no shadow")
		off.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_ok(str(r_sh.get("shadow", [])) == "[1, 0, 1, 0]", "shadow draws per cascade %s (want [1, 0, 1, 0])" % str(r_sh.get("shadow", [])))
	# The pager's nodes by name (region_pager.gd): a page's far ground is far ring and is no stand-in (drawn whatever
	# live_m says); a quad's far trees are far trees by species; a block's instanced undergrowth is undergrowth.
	var pager_src := GDScript.new()
	pager_src.source_code = "extends Node3D\nfunc ground_live(_x: float, _z: float) -> bool:\n\treturn false\nfunc page_field(_x: float, _z: float) -> Object:\n\treturn null\n"
	pager_src.reload()
	var sc3 := Node3D.new()
	root.add_child(sc3)
	var pager := Node3D.new()
	pager.set_script(pager_src)
	sc3.add_child(pager)
	_box(pager, Vector3(0, 0, -30), "FarGround_1_0")
	var quad := Node3D.new()
	quad.name = "FarTrees_1_0_0_0"
	pager.add_child(quad)
	_mm(quad, Vector3(0, 0, -20), "oak_a_far", 3, shared)
	_mm(quad, Vector3(0, 0, -20), "oak_a_far_b2", 2, shared)
	_mm(quad, Vector3(0, 0, -20), "pine_b_far_b0", 2, shared)
	var blk := Node3D.new()
	blk.name = "Block_1_0_0_0"
	pager.add_child(blk)
	_mm(blk, Vector3(0, 0, -15), "Under_rocks", 2, shared)
	_mm(blk, Vector3(0, 0, -15), "Under_thicket", 2, shared)
	_mm(blk, Vector3(0, 0, -15), "oak_a", 2, shared)
	var dcp := DC.new()
	dcp.collect(sc3)
	var camp := DC.camera(Vector3.ZERO, Basis.IDENTITY, 60.0, 16.0 / 9.0, 0.05, 100.0)
	var rp := dcp.count(camp)
	_ok(int(rp["by_cat"]["far_ring"]) == 1 and int(rp["by_cat"]["far_trees"]) == 3 and int(rp["by_cat"]["undergrowth"]) == 2 and int(rp["by_cat"]["flora_near"]) == 1,
		"the pager's far ground, a quad's far trees, instanced undergrowth and near trees by name: %s" % str(rp["by_cat"]))
	var rp2 := dcp.count(camp, {"live_m": 1.0})
	_ok(int(rp2["by_cat"]["far_ring"]) == 1 and int(rp2["by_cat"]["far_trees"]) == 3, "the far ground and the quads' trees are drawn whether or not a block is live (%s)" % str(rp2["by_cat"]))
	_ok(int(dcp.count(camp, {"hide_region": true})["total"]) == 0, "hiding the pager hides all of it")
	sc3.free()
	# Region sites (PADS.md section 9): a live site's meshes under its block are buildings, a page's stand-ins far ring
	# (no stand-in for a block: drawn whatever live_m says, folded by its own shader), a page's smoke buildings.
	var sc4 := Node3D.new()
	root.add_child(sc4)
	var pager4 := Node3D.new()
	pager4.set_script(pager_src)
	sc4.add_child(pager4)
	var blk4 := Node3D.new()
	blk4.name = "Block_1_0_3_3"
	pager4.add_child(blk4)
	var site4 := Node3D.new()
	site4.name = "Site_farmstead_1_2"
	blk4.add_child(site4)
	_box(site4, Vector3(0, 0, -15), "SiteMesh", BoxMesh.new())
	var glow4 := _box(site4, Vector3(0, 0, -15), "SiteGlow", BoxMesh.new())
	glow4.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(pager4, Vector3(0, 0, -40), "FarSites_1_0", BoxMesh.new())
	_mm(pager4, Vector3(0, 0, -15), "SiteSmoke_1_0", 26, shared)
	var dc4 := DC.new()
	dc4.collect(sc4)
	var r4 := dc4.count(camp)
	var s4: Dictionary = r4.get("sites", {})
	_ok(int(s4.get("live", -1)) == 2 and int(s4.get("far", -1)) == 1 and int(s4.get("smoke", -1)) == 1 and int(r4["by_cat"]["buildings"]) == 3 and int(r4["by_cat"]["far_ring"]) == 1 and int(r4["total"]) == 4,
		"a live site's two meshes, a page's stand-ins and its smoke: sites %s, by category %s" % [str(s4), str(r4["by_cat"])])
	var r4b := dc4.count(camp, {"live_m": 1.0})
	_ok(int((r4b["sites"] as Dictionary)["far"]) == 1, "a page's stand-ins are no block's proxy: drawn whatever live_m says (%s)" % str(r4b["sites"]))
	sc4.free()
	# The engine's HLOD rule (RegionPager.far_tree_parent): a node with a visibility parent is drawn only while the
	# camera is nearer the parent's centre than the parent's begin; a parent drawn hides it.
	var sc5 := Node3D.new()
	root.add_child(sc5)
	var quad5 := Node3D.new()
	quad5.name = "FarTrees_1_0_0_0"
	sc5.add_child(quad5)
	var whole5 := _mm(quad5, Vector3(0, 0, -20), "oak_a_far", 3, shared)
	whole5.visibility_range_begin = 30.0
	var mid5 := _mm(quad5, Vector3(0, 0, -20), "oak_a_far_b2", 2, shared)
	mid5.visibility_parent = NodePath("../oak_a_far")
	var dc5 := DC.new()
	dc5.collect(sc5)
	var r5 := dc5.count(camp)
	whole5.visibility_range_begin = 10.0
	dc5.collect(sc5)
	var r5b := dc5.count(camp)
	_ok(int(r5["total"]) == 1 and int(r5b["total"]) == 1 and dc5.vparent[dc5.names.find("oak_a_far_b2")] == dc5.names.find("oak_a_far"),
		"a visibility parent nearer than its begin: its child draws (%d); beyond it the parent draws and its child does not (%d)" % [int(r5["total"]), int(r5b["total"])])
	sc5.free()
	# The pager's far_shadows casters: a caster casts only within the pager's CASTER_M of the camera, whatever its
	# cast_shadow says when collected.
	var pager6_src := GDScript.new()
	pager6_src.source_code = pager_src.source_code + "const CASTER_M := 240.0\nvar _casters: Array = []\nfunc _caster_shadows(_f: Array) -> void:\n\tpass\n"
	pager6_src.reload()
	var shadow_of := func(centre_x: float) -> int:
		var sc6 := Node3D.new()
		root.add_child(sc6)
		var sun6 := DirectionalLight3D.new()
		sun6.shadow_enabled = true
		sun6.directional_shadow_max_distance = 150.0
		sun6.rotation_degrees = Vector3(-90, 0, 0)
		sc6.add_child(sun6)
		var pager6 := Node3D.new()
		pager6.set_script(pager6_src)
		sc6.add_child(pager6)
		var blk6 := Node3D.new()
		blk6.name = "Block_1_0_3_3"
		pager6.add_child(blk6)
		var bridge6 := _box(blk6, Vector3(0, 0, -5), "Deck", BoxMesh.new())
		(pager6.get(&"_casters") as Array).append({"mi": bridge6, "centre": Vector3(centre_x, 0, -5), "half": 1.0})
		var dc6 := DC.new()
		dc6.collect(sc6)
		var n6 := int(dc6.count(camp)["shadow_total"])
		sc6.free()
		return n6
	var sh_near: int = shadow_of.call(0.0)
	var sh_far: int = shadow_of.call(300.0)
	_ok(sh_near == 1 and sh_far == 0, "a pager caster within CASTER_M casts (%d), its box 300 m off does not (%d)" % [sh_near, sh_far])
	print("     synthetic checks took %d ms" % (Time.get_ticks_msec() - t0))
	if OS.get_environment("DRAW_CALL_TEST_SYNTHETIC_ONLY") != "1":
		await _valley_smoke()
		if OS.get_environment("DRAW_CALL_TEST_SETTLEMENTS") != "0":
			await _settlement_views()
	print("%s: %d passed, %d failed" % ["PASS" if fails == 0 else "FAIL", passes, fails])
	quit(1 if fails > 0 else 0)


## The report's own views on the real valley, region off: they must finish and give a sane total.
func _valley_smoke() -> void:
	var t0 := Time.get_ticks_msec()
	var runner: Object = (load("res://tools/perf/draw_call_report.gd") as GDScript).get(&"Runner").new(self)
	var res: Dictionary = await runner.call(&"smoke")
	var tot: Array = res.get("crossroads", [])
	print("     valley built and counted in %d ms; crossroads totals %s" % [Time.get_ticks_msec() - t0, str(tot)])
	_ok(tot.size() == 8, "eight crossroads views counted")
	var sane := not tot.is_empty()
	for v: int in tot:
		# 30: the near and middle flora and the ground plants are whole-world MultiMeshes filled round a player's lens
		# (FloraField, GroundCarpet: some 15 to 40 more calls), and this count has no player in it.
		sane = sane and v >= 30 and v <= 2000
	_ok(sane, "every crossroads total is between 30 and 2000")
	_ok(int(res.get("unknown_aabb", -1)) == 0, "every MultiMesh of the valley has a box (%d without: %s)" % [int(res.get("unknown_aabb", -1)), str(res.get("unknown_names", []))])
	# Over 100 while every region held its own trees and tufts; since world/nature they are a few whole-world MultiMeshes.
	_ok(int(res.get("instances", 0)) > 70, "the valley has %d drawable instances" % int(res.get("instances", 0)))


## Every plan settlement's views with the region on (seed 1, High; tools/perf/settlement_draw_calls.gd: entrance,
## square, inn and four facings from the centre; the sun's cascades at 12:00 and 21:00; far planes 1,200 and
## 1,900 m): each under the 350-call budget, by calculation (the world's part: no HUD, hero or people).
## DRAW_CALL_TEST_SETTLEMENTS=0 skips it (about 10 minutes).
func _settlement_views() -> void:
	var t0 := Time.get_ticks_msec()
	var SDC: GDScript = load("res://tools/perf/settlement_draw_calls.gd")
	var sv: Object = (SDC.get(&"Views") as GDScript).new(self)
	var res: Dictionary = await sv.call(&"run_config", "after", "", true, false)
	var rows: Array = res["rows"]
	var worst := 0
	var worst_name := ""
	var over: Array[String] = []
	var places := {}
	for rw: Dictionary in rows:
		places[rw["place"]] = true
		if int(rw["worst"]) > worst:
			worst = int(rw["worst"])
			worst_name = String(rw["name"])
		if int(rw["worst"]) >= int(SDC.get(&"BUDGET")):
			over.append("%s %d" % [rw["name"], int(rw["worst"])])
	print("     %d settlement views of %d settlements counted in %d ms" % [rows.size(), places.size(), Time.get_ticks_msec() - t0])
	_ok(rows.size() >= 3 * places.size() and places.size() >= 3, "every plan settlement's views counted (%d views, %d settlements)" % [rows.size(), places.size()])
	_ok(over.is_empty(), "every settlement view is under 350 calls, colour and both hours' cascades (worst %d: %s)%s" % [worst, worst_name, "" if over.is_empty() else "; over: " + ", ".join(over)])
