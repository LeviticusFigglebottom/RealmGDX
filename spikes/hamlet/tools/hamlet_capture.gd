extends SceneTree
## Windowed visual captures for the M3 Integrated Hamlet (GRAMMAR + VILLAGERS + NAV + STAMP):
##   overview_ctl.png            Elevated 3/4 overview of Belorgard CTL (CottageGrammar + 31 unstaged residents)
##   overview_ign.png            Exact same camera on Belorgard IGN (year-20 fire + 18 surviving unstaged residents)
##   overview_compare.png        Side-by-side CTL | IGN overview comparison sheet
##   fire_routes_ctl.png         Elevated 3/4 overview with road-following VoxelNav Leg-0 route ribbons (CTL)
##   fire_routes_ign.png         Exact same camera showing fire-rerouted road-following ribbons (IGN)
##   fire_routes_compare.png     Side-by-side CTL | IGN fire-route contrast sheet
##   street_level_green.png      UNSTAGED eye-level market hour (day_t=0.72) on village green (well, stalls, benches, 0 stacks)
##   street_level_lane.png       UNSTAGED eye-level east lane commute (IGN) beside rebuilt slot 8 & charred ruin slot 7
##   interior_fp_lit.png         In-world 1st-person eye-level view inside slot 8 CTL lit by HamletWorld.build_lighting()
##   interior_family.png         Dual-floor dollhouse cutaway of slot 8 CTL with non-duplicated Ground | Upper residents
##   contrast_closeup_ctl.png    Close-up on slots 7 & 8 before fire (CTL)
##   contrast_closeup_ign.png    Exact same camera on slots 7 & 8 after fire (IGN: charred barn + CottageGrammar rebuild)
##   contrast_burned_rebuilt.png Side-by-side CTL | IGN close-up comparison sheet
##   biome_alpine_bramaias.png   Elevated view of alpine mountain settlement Bramaias (GrammarAdapter, 0 red tile roofs)
##   cleared_plot.png            Close-up of a cleared plot (robbed stone footings, hearth base, rubble & weeds)
##
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path spikes/hamlet --fixed-fps 30 --script res://tools/hamlet_capture.gd

const S := 1.0 / 16.0
const W := 1440
const H := 900

var _out_dir := ""
var _mat: StandardMaterial3D
var _glow: StandardMaterial3D
var _npc_mat: ShaderMaterial
var _npc_glow: ShaderMaterial
var _style: RigStyle
var _scene: Node3D
var _cam: Camera3D
var _env: Environment
var _npc_root: Node3D


func _initialize() -> void:
	_out_dir = ProjectSettings.globalize_path("res://results")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	DisplayServer.window_set_size(Vector2i(W, H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.96
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_npc_mat = ShaderMaterial.new()
	_npc_mat.shader = load("res://shaders/voxel.gdshader")
	_npc_mat.set_shader_parameter(&"conditions", 0.0)
	_npc_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	_npc_glow = ShaderMaterial.new()
	_npc_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_style = load("res://rig/styles/default.tres")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var t0 := Time.get_ticks_msec()
	print("=== M3 INTEGRATED HAMLET WINDOWED CAPTURES (UNSTAGED + LIT INTERIORS) ===")
	var site_ctl := SiteSource.from_chronicle({preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = -1})
	var site_ign := SiteSource.from_chronicle({preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = 20, intensity = 200, delay_h = 6})

	# ---- Build CTL end-to-end (GrammarAdapter + Residents + VoxelNav + Schedule) ----
	var res_ctl := HamletStamper.new().stamp(site_ctl)
	var pop_ctl := HamletResidents.populate(res_ctl)
	var nav_ctl := HamletNav.build_for_hamlet(res_ctl, 4)
	var sch_ctl := HamletSchedule.plan_day(res_ctl, pop_ctl, nav_ctl, 4)
	print("CTL ready: stamp=%dms nav=%dms sch=%dms (pop=%d, legs=%d/%d, seated=%d)" % [
		res_ctl.elapsed_ms, nav_ctl.build_ms, sch_ctl.elapsed_ms,
		pop_ctl.residents.size(), sch_ctl.legs_ok, sch_ctl.legs_total, int(sch_ctl.seated_count)
	])

	await _load_hamlet_scene(res_ctl, pop_ctl, sch_ctl, 0.16)
	var cams := _cameras_for(res_ctl)

	await _capture("overview_ctl.png", cams.overview_eye, cams.overview_tgt, 46.0, 0.0005)
	await _capture("contrast_closeup_ctl.png", cams.close_eye, cams.close_tgt, 50.0, 0.0007)

	# UNSTAGED market hour (day_t = 0.72) on the village green: live scheduled notables & families,
	# spaced stands (0 stacks), detailed stall wares, pointed signpost, and bench-seated residents!
	_populate_residents_at(res_ctl, pop_ctl, sch_ctl, 0.72)
	var green_cam := _pick_clear_green_camera(res_ctl, sch_ctl, 0.72)
	await _capture("street_level_green.png", green_cam.eye, green_cam.tgt, 58.0, 0.0009)

	# In-world 1st-person eye-level lit interior shot inside slot 8 CTL (morning home hour 0.05) using real HamletWorld lighting!
	_populate_residents_at(res_ctl, pop_ctl, sch_ctl, 0.05)
	await _capture("interior_fp_lit.png", cams.s8_int_eye, cams.s8_int_tgt, 66.0, 0.0)

	# Fire-route visualization overlay on CTL (road-following Leg-0 ribbons for hh244_m0, hh5082_m0, Guard Brana).
	_populate_residents_at(res_ctl, pop_ctl, sch_ctl, 0.16)
	var rib_ctl := _add_route_ribbons(res_ctl, sch_ctl, false)
	await _capture("fire_routes_ctl.png", cams.routes_eye, cams.routes_tgt, 44.0, 0.0003)
	if rib_ctl != null:
		rib_ctl.queue_free()

	# Furnished CottageGrammar dual-floor cutaway with NON-DUPLICATED Ground | Upper Chronicle family (slot 8 CTL)!
	await _capture_interior_family(res_ctl, pop_ctl, sch_ctl, 8)

	# ---- Build IGN end-to-end (exact same camera coordinates for overview, routes & close-up!) ----
	var res_ign := HamletStamper.new().stamp(site_ign)
	var pop_ign := HamletResidents.populate(res_ign)
	var nav_ign := HamletNav.build_for_hamlet(res_ign, 4)
	var sch_ign := HamletSchedule.plan_day(res_ign, pop_ign, nav_ign, 4)
	print("IGN ready: stamp=%dms nav=%dms sch=%dms (pop=%d, legs=%d/%d, seated=%d)" % [
		res_ign.elapsed_ms, nav_ign.build_ms, sch_ign.elapsed_ms,
		pop_ign.residents.size(), sch_ign.legs_ok, sch_ign.legs_total, int(sch_ign.seated_count)
	])

	await _load_hamlet_scene(res_ign, pop_ign, sch_ign, 0.16)
	await _capture("overview_ign.png", cams.overview_eye, cams.overview_tgt, 46.0, 0.0005)
	await _capture("contrast_closeup_ign.png", cams.close_eye, cams.close_tgt, 50.0, 0.0007)

	# UNSTAGED east lane commute in IGN (sample at morning commute when rebuilt slot 8 & 19 residents walk the east lane!).
	var lane_t := _pick_east_lane_commute_t(res_ign, sch_ign)
	_populate_residents_at(res_ign, pop_ign, sch_ign, lane_t)
	await _capture("street_level_lane.png", cams.lane_eye, cams.lane_tgt, 60.0, 0.0011)

	_populate_residents_at(res_ign, pop_ign, sch_ign, 0.16)
	var rib_ign := _add_route_ribbons(res_ign, sch_ign, true)
	await _capture("fire_routes_ign.png", cams.routes_eye, cams.routes_tgt, 44.0, 0.0003)
	if rib_ign != null:
		rib_ign.queue_free()

	# ---- Side-by-side comparison sheets ----
	_stitch_side_by_side("overview_ctl.png", "overview_ign.png", "overview_compare.png")
	_stitch_side_by_side("fire_routes_ctl.png", "fire_routes_ign.png", "fire_routes_compare.png")
	_stitch_side_by_side("contrast_closeup_ctl.png", "contrast_closeup_ign.png", "contrast_burned_rebuilt.png")

	# ---- Alpine mountain biome shot (Bramaias, shattered_provinces s30, GrammarAdapter -> 0 terracotta tile!) ----
	var site_alp := SiteSource.from_chronicle({preset = "shattered_provinces", seed = 21, settlement = 30, years = 40, ignite_year = -1})
	var res_alp := HamletStamper.new().stamp(site_alp)
	print("Stamped Alpine Bramaias in %d ms" % res_alp.elapsed_ms)
	await _load_hamlet_scene(res_alp, {}, {}, 0.0)
	var alp_off := Vector3(-float(res_alp.nx) * 0.5, 0.0, -float(res_alp.nz) * 0.5)
	var alp_c: Vector2i = res_alp.centre_local
	var alp_gh := float(res_alp.ground[alp_c.y * int(res_alp.nx) + alp_c.x])
	var alp_eye := (Vector3(float(alp_c.x) - 240.0, alp_gh + 560.0, float(alp_c.y) + 860.0) + alp_off) * S
	var alp_tgt := (Vector3(float(alp_c.x) + 40.0, alp_gh + 20.0, float(alp_c.y) - 60.0) + alp_off) * S
	await _capture("biome_alpine_bramaias.png", alp_eye, alp_tgt, 46.0, 0.0004)

	# ---- Cleared plot close-up ----
	var site_clr := {
		centre = [0, 0], footprint = [-256, -256, 256, 256], biome = "temperate_meadow", biome_class = "meadow",
		culture = 0, wealth_tier = 1, name_seed = 77,
		roads = [{from = [0, 0], end = [0, 256]}],
		buildings = [
			{slot = 0, type = "well", lot = [-24, -24, 24, 24], storeys = 1, plan_seed = 1},
			{slot = 1, type = "cottage", lot = [144, -112, 368, 112], storeys = 1, plan_seed = 42,
			 flags = ["cleared"], history = [{tick = 0, change = "founded"}, {tick = 500, change = "cleared"}],
			 facing = "west"},
		],
	}
	var res_clr := HamletStamper.new().stamp(site_clr)
	await _load_hamlet_scene(res_clr, {}, {}, 0.0)
	var clr_off := Vector3(-float(res_clr.nx) * 0.5, 0.0, -float(res_clr.nz) * 0.5)
	var clr_lot: Rect2i = res_clr.placed[1].lot
	var clr_c := clr_lot.get_center()
	var clr_h := float(res_clr.placed[1].pad_h)
	var clr_eye := (Vector3(float(clr_c.x) - 115.0, clr_h + 72.0, float(clr_c.y) + 95.0) + clr_off) * S
	var clr_tgt := (Vector3(float(clr_c.x) + 8.0, clr_h + 4.0, float(clr_c.y) - 4.0) + clr_off) * S
	await _capture("cleared_plot.png", clr_eye, clr_tgt, 50.0, 0.0005)

	print("=== CAPTURES DONE (%.1fs) ===" % (float(Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)


func _pick_clear_green_camera(res: Dictionary, sch: Dictionary, day_t: float) -> Dictionary:
	var off := Vector3(-float(res.nx) * 0.5, 0.0, -float(res.nz) * 0.5)
	var to_w := func(v: Vector3) -> Vector3: return (v + off) * S
	var c: Vector2i = res.centre_local
	var ground: PackedInt32Array = res.ground
	var nx: int = int(res.nx)
	var nz: int = int(res.nz)
	var gh := func(x: int, z: int) -> float:
		return float(ground[clampi(z, 0, nz - 1) * nx + clampi(x, 0, nx - 1)])
	var npc_pts: Array[Vector2] = []
	for pl: Dictionary in sch.schedules:
		var s := HamletSchedule.sample_at(pl, day_t)
		var p: Vector3 = s.pos
		npc_pts.append(Vector2(p.x, p.z))
	# Candidate eye-level photographer spots along the open west/SW green road approach looking across the well, stalls & benches.
	var cands: Array[Vector2i] = [
		Vector2i(c.x - 94, c.y + 82),
		Vector2i(c.x - 118, c.y + 56),
		Vector2i(c.x - 86, c.y - 72),
		Vector2i(c.x - 112, c.y - 36),
		Vector2i(c.x - 76, c.y + 92),
		Vector2i(c.x + 16, c.y + 104),
		Vector2i(c.x - 124, c.y + 24),
	]
	var best_p := cands[0]
	var best_min_d := -1.0
	for cp: Vector2i in cands:
		var min_d := 1e9
		for np: Vector2 in npc_pts:
			min_d = minf(min_d, Vector2(cp).distance_to(np))
		if min_d > best_min_d:
			best_min_d = min_d
			best_p = cp
	var gc_h: float = gh.call(c.x, c.y)
	var eye: Vector3 = to_w.call(Vector3(float(best_p.x), gh.call(best_p.x, best_p.y) + 28.0, float(best_p.y)))
	var tgt: Vector3 = to_w.call(Vector3(float(c.x + 18), gc_h + 15.0, float(c.y + 6)))
	return {eye = eye, tgt = tgt}


func _pick_east_lane_commute_t(res: Dictionary, sch: Dictionary) -> float:
	var c: Vector2i = res.centre_local
	var lane_x := float(c.x + 384)
	var best_t := 0.16
	var best_n := -1
	for k in 24:
		var tt := 0.10 + float(k) * 0.008
		var near_lane := 0
		for pl: Dictionary in sch.schedules:
			var s := HamletSchedule.sample_at(pl, tt)
			if not bool(s.moving):
				continue
			var p: Vector3 = s.pos
			if absf(p.x - lane_x) <= 44.0 and p.z >= float(c.y - 40) and p.z <= float(c.y + 340):
				near_lane += 1
		if near_lane > best_n:
			best_n = near_lane
			best_t = tt
	return best_t


func _cameras_for(res: Dictionary) -> Dictionary:
	var off := Vector3(-float(res.nx) * 0.5, 0.0, -float(res.nz) * 0.5)
	var to_w := func(v: Vector3) -> Vector3: return (v + off) * S
	var c: Vector2i = res.centre_local
	var ground: PackedInt32Array = res.ground
	var nx: int = int(res.nx)
	var nz: int = int(res.nz)
	var gh := func(x: int, z: int) -> float:
		return float(ground[clampi(z, 0, nz - 1) * nx + clampi(x, 0, nx - 1)])

	var gc_h: float = gh.call(c.x, c.y)
	var ov_eye: Vector3 = to_w.call(Vector3(float(c.x) - 220.0, gc_h + 760.0, float(c.y) + 980.0))
	var ov_tgt: Vector3 = to_w.call(Vector3(float(c.x) + 80.0, gc_h + 15.0, float(c.y) - 40.0))

	var rt_eye: Vector3 = to_w.call(Vector3(float(c.x) + 120.0, gc_h + 920.0, float(c.y) + 960.0))
	var rt_tgt: Vector3 = to_w.call(Vector3(float(c.x) + 140.0, gc_h + 15.0, float(c.y) + 20.0))

	var gx := c.x - 104
	var gz := c.y + 42
	var green_eye: Vector3 = to_w.call(Vector3(float(gx), gh.call(gx, gz) + 24.0, float(gz)))
	var green_tgt: Vector3 = to_w.call(Vector3(float(c.x + 75), gc_h + 16.0, float(c.y - 6)))

	var s7: Dictionary = {}
	var s8: Dictionary = {}
	for rec: Dictionary in res.placed:
		if int(rec.slot) == 7:
			s7 = rec
		elif int(rec.slot) == 8:
			s8 = rec
	var p7 := Vector2((s7.lot as Rect2i).get_center()) if not s7.is_empty() else Vector2(c.x + 512, c.y)
	var p8 := Vector2((s8.lot as Rect2i).get_center()) if not s8.is_empty() else Vector2(c.x + 512, c.y + 256)
	var h7: float = float(s7.get("pad_h", gc_h))
	var h8: float = float(s8.get("pad_h", gc_h))
	var mid := (p7 + p8) * 0.5
	var mid_h := (h7 + h8) * 0.5

	var close_eye: Vector3 = to_w.call(Vector3(mid.x - 190.0, mid_h + 115.0, mid.y + 130.0))
	var close_tgt: Vector3 = to_w.call(Vector3(mid.x + 20.0, mid_h + 24.0, mid.y - 20.0))

	var lx := c.x + 384
	var lz := int(p8.y) + 95
	var lane_eye: Vector3 = to_w.call(Vector3(float(lx), gh.call(lx, lz) + 23.0, float(lz)))
	var lane_tgt: Vector3 = to_w.call(Vector3(float(p7.x - 10), h7 + 24.0, float(p7.y + 10)))

	# In-world 1st-person eye-level camera inside slot 8 CTL ground floor looking across hearth, table & stairs!
	var s8_eye: Vector3 = to_w.call(Vector3(p8.x, h8 + 25.0, p8.y))
	var s8_tgt: Vector3 = to_w.call(Vector3(p8.x + 24.0, h8 + 20.0, p8.y))
	if not s8.is_empty():
		var fls: Array = s8.info.get("floors", [])
		var dw: Vector3i = s8.info.get("door_world_pos", Vector3i(roundi(p8.x), roundi(h8) + 7, roundi(p8.y)))
		var df: Vector3i = s8.info.get("door_facing", Vector3i(-1, 0, 0))
		if not fls.is_empty():
			var fy := float(int(fls[0].y))
			var bbox: Rect2i = fls[0].walkable_cells_bbox
			var bc := bbox.get_center()
			# Place FP camera just inside the front door looking straight into the room center/hearth.
			var inside_p := Vector3(float(dw.x - df.x * 12) + 0.5, fy + 22.0, float(dw.z - df.z * 12) + 0.5)
			inside_p.x = clampf(inside_p.x, float(bbox.position.x + 8), float(bbox.end.x - 8))
			inside_p.z = clampf(inside_p.z, float(bbox.position.y + 8), float(bbox.end.y - 8))
			s8_eye = to_w.call(inside_p)
			s8_tgt = to_w.call(Vector3(float(bc.x) + 0.5, fy + 17.0, float(bc.y) + 0.5))

	return {
		overview_eye = ov_eye, overview_tgt = ov_tgt,
		routes_eye = rt_eye, routes_tgt = rt_tgt,
		green_eye = green_eye, green_tgt = green_tgt,
		close_eye = close_eye, close_tgt = close_tgt,
		lane_eye = lane_eye, lane_tgt = lane_tgt,
		s8_int_eye = s8_eye, s8_int_tgt = s8_tgt,
	}


func _load_hamlet_scene(res: Dictionary, pop: Dictionary, sch: Dictionary, day_t: float) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
		await process_frame
	_npc_root = null
	var world := HamletWorld.new().setup(res, true, false)
	# Use HamletWorld's shared visuals, warm interior/exterior lighting, and atmosphere directly!
	_scene = Node3D.new()
	root.add_child(_scene)

	var env_info := world.build_environment(0.0014)
	_env = env_info.env
	var atm: Node3D = env_info.root
	world.remove_child(atm)
	_scene.add_child(atm)

	_cam = Camera3D.new()
	_cam.near = 0.06
	_cam.far = 420.0
	_scene.add_child(_cam)
	_cam.make_current()

	world.build_visuals(_mat, _glow)
	var vis := world.get_node_or_null("Visuals")
	if vis != null:
		world.remove_child(vis)
		_scene.add_child(vis)

	var lights := world.build_lighting(20)
	if lights != null:
		world.remove_child(lights)
		_scene.add_child(lights)
	world.free()

	if not pop.is_empty() and not sch.is_empty():
		_populate_residents_at(res, pop, sch, day_t)


## Spawn ALL unstaged Chronicle residents strictly at their true HamletSchedule.sample_at(pl, day_t) positions
## (with walking & seated-on-bench postures — ZERO showcase mannequins and ZERO clearing!).
func _populate_residents_at(res: Dictionary, pop: Dictionary, sch: Dictionary, day_t: float) -> void:
	if _npc_root != null:
		_npc_root.queue_free()
		_npc_root = null
	_npc_root = Node3D.new()
	_npc_root.name = "ChronicleResidents"
	_scene.add_child(_npc_root)
	var off := Vector3(-float(res.nx) * 0.5, 0.0, -float(res.nz) * 0.5)
	var res_by_id := {}
	for r: Dictionary in pop.residents:
		res_by_id[String(r.resident_id)] = r
	for idx in (sch.schedules as Array).size():
		var pl: Dictionary = sch.schedules[idx]
		var r: Dictionary = res_by_id.get(String(pl.resident_id), {})
		if r.is_empty():
			continue
		var smp := HamletSchedule.sample_at(pl, day_t)
		var pv: Vector3 = smp.pos
		var wp := (pv + off) * S
		var rig := HamletResidents.spawn_resident(r, _npc_root, wp, float(smp.yaw), {mat = _npc_mat, glow = _npc_glow})
		if bool(smp.get("sitting", false)):
			_pose_sit(rig, r.look, float(smp.get("seat_h", 7.0)))
		elif bool(smp.moving):
			_pose_walk(rig, r.look, idx % 6)


func _pose_walk(rig: Node3D, look: NpcLook, phase_idx: int) -> void:
	if _style == null or not rig.has_method("set_pose"):
		return
	var anim := RigAnimator.new(_style)
	anim.speed = 1.7
	var pose := {}
	var steps := 7 + (phase_idx % 5)
	for _k in steps:
		pose = anim.evaluate(0.11)
	rig.call("set_pose", NpcAssembler.apply_posture(pose, look, false))


func _pose_sit(rig: Node3D, look: NpcLook, seat_h := 7.0) -> void:
	if _style == null or not rig.has_method("set_pose"):
		return
	var anim := RigAnimator.new(_style)
	anim.sit = &"sit"
	var pose := {}
	for _k in 20:
		pose = anim.evaluate(0.1)
	rig.call("set_pose", NpcAssembler.apply_posture(pose, look, true, seat_h))


## Draw glowing road-following VoxelNav route ribbons showing fire-driven route changes between CTL and IGN!
func _add_route_ribbons(res: Dictionary, sch: Dictionary, is_ign: bool) -> Node3D:
	var root_n := Node3D.new()
	root_n.name = "NavRouteRibbons"
	_scene.add_child(root_n)
	var off := Vector3(-float(res.nx) * 0.5, 0.0, -float(res.nz) * 0.5)

	var specs := [
		{id = "hh244_m0", color = Color(0.12, 0.92, 1.0), lift = 6.0},                    # Cyan: slot 8 commuter
		{id = "hh5082_m0", color = Color(1.0, 0.82, 0.14), lift = 9.0},                   # Gold: slot 19 commuter
		{id = "notable_122202531152029808", color = Color(1.0, 0.32, 0.18), lift = 12.0}, # Coral: Brana guard -> ruin 7 (IGN)
	]
	for sp: Dictionary in specs:
		for pl: Dictionary in sch.schedules:
			if String(pl.resident_id) != String(sp.id):
				continue
			var pts_raw: PackedVector3Array = pl.legs[0].points
			var pts := PackedVector3Array()
			pts.resize(pts_raw.size())
			for i in pts_raw.size():
				pts[i] = pts_raw[i] + off
			var node := NavHelpers.make_path_node(pts, sp.color, 0.42, float(sp.lift), true)
			root_n.add_child(node)
			break

	if is_ign:
		for rec: Dictionary in res.placed:
			if int(rec.slot) == 7:
				var fp: Rect2i = rec.info.footprint
				var py := int(rec.pad_h) + 1
				var f_v := Vector3i(fp.position.x + int(off.x), py, fp.position.y + int(off.z))
				var t_v := Vector3i(fp.end.x + int(off.x), py + 44, fp.end.y + int(off.z))
				var mk := NavHelpers.make_box_marker(f_v, t_v, Color(1.0, 0.25, 0.08, 0.24))
				root_n.add_child(mk)
				break
	return root_n


## Clean dual-floor dollhouse cutaway (Ground Floor | Upper Floor) of a furnished CottageGrammar 2-storey home
## with NON-DUPLICATED Chronicle residents partitioned strictly by their actual ground vs upper floor!
func _make_clean_cutaway(pf: Dictionary, cut_top: int, cut_bot: int, lower_south: bool) -> VoxelVolume:
	var src: VoxelVolume = pf.vol
	var c: CottageBuilder = pf.c
	var sz: Vector3i = pf.size
	var v := VoxelVolume.new()
	v.create(sz)
	(pf.pal as VoxelPalette).apply_to(v)
	v.set_data(src.get_data())
	if cut_top < sz.y:
		v.fill_box(Vector3i(0, cut_top, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	if cut_bot > 0:
		v.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, cut_bot - 1, sz.z - 1), 0)
	if not lower_south:
		if c.rz1 + 2 < sz.z:
			v.fill_box(Vector3i(0, 0, c.rz1 + 2), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
		if c.rz0 - 2 > 0:
			v.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, sz.y - 1, c.rz0 - 3), 0)
		if c.x0 - 2 > 0:
			v.fill_box(Vector3i(0, 0, 0), Vector3i(c.x0 - 3, sz.y - 1, sz.z - 1), 0)
		if c.x1 + 2 < sz.x:
			v.fill_box(Vector3i(c.x1 + 3, 0, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	var front_z := c.z1 if lower_south else c.rz1
	var trim_y := (c.y0 + 16) if lower_south else (c._y_up + 8)
	if trim_y < cut_top:
		v.fill_box(Vector3i(c.x0 + 2, trim_y, front_z - 1), Vector3i(c.x1 - 2, cut_top - 1, front_z + 2), 0)
		if lower_south and not c.plan.wing.is_empty():
			var wl: int = int(c.plan.wing.bays) * c.plan.bay
			var wx0 := c.x0 + c.plan.wing_bay0() * c.plan.bay
			var wz1 := c.z1 + int(c.plan.wing.depth) * c.plan.bay
			v.fill_box(Vector3i(wx0 + 2, trim_y, wz1 - 1), Vector3i(wx0 + wl - 2, cut_top - 1, wz1 + 2), 0)
	return v


func _capture_interior_floor(pf: Dictionary, cut_vol: VoxelVolume, floor_y: int, cut_top: int,
		upper: bool, members: Array, out_name: String, split_panel := false) -> Image:
	var c: CottageBuilder = pf.c
	var plan: BuildingPlan = pf.c.plan
	var pal: VoxelPalette = pf.pal
	var sz: Vector3i = pf.size

	if _scene != null:
		_scene.queue_free()
		await process_frame
		await process_frame
	_npc_root = null
	_scene = Node3D.new()
	root.add_child(_scene)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.14, 0.16, 0.20)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.92, 0.89, 0.84)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.06
	_env = env
	env_node.environment = env
	_scene.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56.0, -28.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.90)
	sun.light_energy = 1.12
	sun.shadow_enabled = true
	_scene.add_child(sun)

	var x0 := c.x0 - (int(plan.lean_to.depth) if not upper and not plan.lean_to.is_empty() and plan.lean_to.side == &"west" else 0)
	var x1 := c.x1 + (int(plan.lean_to.depth) if not upper and not plan.lean_to.is_empty() and plan.lean_to.side == &"east" else 0)
	var z0 := c.rz0 if upper else c.z0
	var z1 := (c.rz1 if upper else c.z1) + (int(plan.wing.depth) * plan.bay if not upper and not plan.wing.is_empty() else 0)
	var cx := float(x0 + x1) * 0.5
	var cz := float(z0 + z1) * 0.5

	var fill := OmniLight3D.new()
	fill.position = Vector3(cx, float(floor_y + 24), cz + 4.0) * S
	fill.light_color = Color(1.0, 0.84, 0.60)
	fill.light_energy = 1.55
	fill.omni_range = 10.0
	_scene.add_child(fill)

	var mesh := cut_vol.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for si in mesh.get_surface_count():
		mi.set_surface_override_material(si, _glow if mesh.surface_get_name(si) == "glow" else _mat)
	_scene.add_child(mi)

	var solid_tab := PackedByteArray()
	solid_tab.resize(256)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		solid_tab[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	var src_vol: VoxelVolume = pf.vol
	var is_clear_stand := func(vx: int, vy: int, vz: int) -> bool:
		if vx < c.x0 + 6 or vx > c.x1 - 6 or vz < z0 + 6 or vz > z1 - 6:
			return false
		if solid_tab[src_vol.get_voxel(vx, vy - 1, vz)] == 0:
			return false
		for oz in range(-4, 5):
			for ox in range(-4, 5):
				if ox * ox + oz * oz > 18:
					continue
				for oy in range(0, 26):
					if solid_tab[src_vol.get_voxel(vx + ox, vy + oy, vz + oz)] == 1:
						return false
		return true

	var open_spots: Array[Vector3] = []
	for r_off in range(0, 48, 3):
		for dz_i in range(-r_off, r_off + 1, 3):
			for dx_i in range(-r_off, r_off + 1, 3):
				var tx := int(cx) + dx_i
				var tz := int(cz) + dz_i
				if not is_clear_stand.call(tx, floor_y, tz):
					continue
				var too_close := false
				for ep: Vector3 in open_spots:
					if Vector2(float(tx) - ep.x, float(tz) - ep.z).length() < 13.0:
						too_close = true
						break
				if not too_close:
					open_spots.append(Vector3(float(tx) + 0.5, float(floor_y), float(tz) + 0.5))
					if open_spots.size() >= members.size():
						break
			if open_spots.size() >= members.size():
				break
		if open_spots.size() >= members.size():
			break

	var cam_dir := Vector3(sin(deg_to_rad(20.0)) * cos(deg_to_rad(46.0)), sin(deg_to_rad(46.0)), cos(deg_to_rad(20.0)) * cos(deg_to_rad(46.0))).normalized()
	var fam_yaw := atan2(cam_dir.x, cam_dir.z)
	for i in mini(members.size(), open_spots.size()):
		var p: Vector3 = open_spots[i]
		var yw := fam_yaw + (float(i) - 0.5 * float(members.size() - 1)) * 0.22
		HamletResidents.spawn_resident(members[i], _scene, p * S, yw, {mat = _npc_mat, glow = _npc_glow})

	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 200.0
	_cam.fov = 34.0
	_scene.add_child(_cam)
	_cam.make_current()
	var centre := Vector3(cx, float(floor_y + cut_top) * 0.5 - 2.0, cz)
	var span := maxf(float(x1 - x0), float(z1 - z0))
	var dist := (span * 2.55 + 24.0) if split_panel else (span * 1.38 + 24.0)
	var eye := (centre + cam_dir * dist) * S
	var tgt := centre * S
	await _capture(out_name, eye, tgt, 34.0, 0.0)
	return Image.load_from_file(_out_dir.path_join(out_name))


func _capture_interior_family(res: Dictionary, pop: Dictionary, _sch: Dictionary, target_slot: int) -> void:
	var rec: Dictionary = {}
	for r: Dictionary in res.placed:
		if int(r.slot) == target_slot:
			rec = r
			break
	if rec.is_empty():
		return
	# Collect ALL actual residents homed in target_slot and partition strictly by floor (ZERO duplicated people!).
	var ground_members: Array = []
	var upper_members: Array = []
	for r: Dictionary in pop.residents:
		if int(r.home_slot) != target_slot:
			continue
		if int(r.home_floor) >= 1:
			upper_members.append(r)
		else:
			ground_members.append(r)

	var plan: BuildingPlan = rec.plan
	var pf := CottageGrammar.prefab(plan)
	var c: CottageBuilder = pf.c
	var G := c.y0 + 7
	var U := c._y_up
	var has_up := c._up_h > 0

	var g_vol := _make_clean_cutaway(pf, G + 28, c.y0, true)
	if not has_up:
		await _capture_interior_floor(pf, g_vol, G, G + 28, false, ground_members + upper_members, "interior_family.png")
		return

	var g_img := await _capture_interior_floor(pf, g_vol, G, G + 28, false, ground_members, "_tmp_int_g.png", true)
	var u_vol := _make_clean_cutaway(pf, U + 24, U - 2, false)
	var u_img := await _capture_interior_floor(pf, u_vol, U, U + 24, true, upper_members, "_tmp_int_u.png", true)
	if g_img != null and u_img != null:
		var half_w := W / 2 - 4
		var crop_x := (W - half_w) / 2
		var crop_h := 760
		var crop_y := (H - crop_h) / 2
		var sheet := Image.create(W, crop_h, false, Image.FORMAT_RGB8)
		sheet.fill(Color(0.08, 0.09, 0.12))
		sheet.blit_rect(g_img, Rect2i(crop_x, crop_y, half_w, crop_h), Vector2i(0, 0))
		sheet.blit_rect(u_img, Rect2i(crop_x, crop_y, half_w, crop_h), Vector2i(half_w + 8, 0))
		var out_path := _out_dir.path_join("interior_family.png")
		sheet.save_png(out_path)
		print("SHEET ", out_path)
	DirAccess.remove_absolute(_out_dir.path_join("_tmp_int_g.png"))
	DirAccess.remove_absolute(_out_dir.path_join("_tmp_int_u.png"))


func _capture(filename: String, eye: Vector3, target: Vector3, fov: float, fog_d := 0.0010) -> void:
	if _env != null:
		_env.fog_enabled = fog_d > 0.0
		_env.fog_density = fog_d
	_cam.fov = fov
	_cam.position = eye
	_cam.look_at(target, Vector3.UP)
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := _out_dir.path_join(filename)
	img.save_png(path)
	print("SHOT ", path)


func _stitch_side_by_side(left_name: String, right_name: String, out_name: String) -> void:
	var a := Image.load_from_file(_out_dir.path_join(left_name))
	var b := Image.load_from_file(_out_dir.path_join(right_name))
	if a == null or b == null:
		return
	var tw := a.get_width() / 2
	var th := a.get_height() / 2
	a.resize(tw, th, Image.INTERPOLATE_LANCZOS)
	b.resize(tw, th, Image.INTERPOLATE_LANCZOS)
	var gap := 8
	var sheet := Image.create(tw * 2 + gap, th, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.08, 0.08, 0.10))
	sheet.blit_rect(a, Rect2i(0, 0, tw, th), Vector2i(0, 0))
	sheet.blit_rect(b, Rect2i(0, 0, tw, th), Vector2i(tw + gap, 0))
	var out_path := _out_dir.path_join(out_name)
	sheet.save_png(out_path)
	print("SHEET ", out_path)
