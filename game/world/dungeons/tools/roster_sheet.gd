extends SceneTree
## Combat-feel round six: pictures of roster dungeons (DungeonRoster) as a player meets them. Each run boots the real
## Living Valley with one spec in place of the Hollowbone Barrow's seed, biome profile and theme
## (ValleyWorld.dungeon_spec), walks in, and saves one frame at the entrance and one in the largest hall.
##   godot --path game --script res://world/dungeons/tools/roster_sheet.gd -- out=<dir> pick=3 [list=1]
##   ... -- out=<dir> rooms=1     the Hollowbone Barrow itself: one frame in every room, his back 1 m from a wall, and
##                               a check that the lens stands inside the room with nothing between it and him
##   ... -- out=<dir> rooms=1 foes=1    the same with the occupants drawn where they stand (held still)
##   ... -- out=<dir> handover=1  his own view, step by step: in each of four rooms he backs from 3.6 m to 0.45 m off a
##                               wall and out again, a frame every 0.1 s (the hand-over to first person and back)
##   ... -- out=<dir> handover=1 sit=1   and in the larder he sits on the floor in his own view and stands again
##   ... -- out=<dir> handover=1 sit=1 foes=1   and also in the guardroom, its goblins standing by (the rest with a foe near)
##   ... -- out=<dir> orbit=1    (round eleven) locked on the cistern's spider and a guardroom goblin, he circles it at
##                               2.5 m and 4 m and dodges; a frame every 10 steps: both in frame, the lens behind him
##   ... -- share=1             (windowed: headless has no InteriorView) in every room, a standing spot every 1.5 m and eight ways to face:
##                               the share of spots whose view settles in his own view, the rest over the shoulder
## The twelve sites are named here (biome and POI); everything else is the roster's own choice for world seed 42.

const RES := Vector2i(1280, 720)
const SITES: Array = [
	["desert_dunes", "buried_city"], ["desert_dunes", "sunken_temple"], ["obsidian_fields", "lava_tube"], ["ashlands", "abandoned_mine"],
	["alpine", "ice_cave"], ["fen", "sunken_temple"], ["jungle", "overgrown_ziggurat"], ["birch_hills", "haunted_manor"],
	["chalk_downs", "ruined_tower"], ["karst", "cave_mouth"], ["taiga", "abandoned_mine"], ["steppe", "monster_lair"],
]

var _out := "user://roster_sheet"
var _pick: Array[int] = []
var _list := false
var _rooms := false
var _foes := false
var _handover := false
var _sit := false
var _share := false
var _orbit := false
var _bad := 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"out": _out = kv[1]
			"pick":
				for s: String in kv[1].split(","):
					_pick.append(int(s))
			"list": _list = true
			"rooms": _rooms = true
			"foes": _foes = true
			"handover": _handover = true; _rooms = true
			"sit": _sit = true
			"share": _share = true; _rooms = true
			"orbit": _orbit = true; _rooms = true; _foes = true
	_main.call_deferred()


func _process(_d: float) -> bool:
	if Time.get_ticks_msec() > (2400000 if _share else 400000):
		printerr("roster_sheet: wall clock limit")
		quit(3)
	return false


func _specs() -> Array:
	var sites: Array = []
	for i in SITES.size():
		sites.append({id = "site_%d" % (i + 1), seed = 9100 + i * 37, poi = SITES[i][1], biome = SITES[i][0], pos = Vector2.ZERO, ground_y = 0.0})
	var roster: Dictionary = DungeonRoster.plan(sites, 42, DungeonRoster.resolve_knobs(), DungeonRoster.load_kinds())
	if not (roster.errors as Array).is_empty():
		print("roster_sheet: roster errors ", str(roster.errors))
	return roster.specs


func _main() -> void:
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(_out)
	var specs := _specs()
	var rows: Array = []
	for s: Dictionary in specs:
		rows.append({id = s.id, biome = s.biome, poi = s.poi, origin = s.origin_story, profile = s.grammar_biome, theme = s.grammar_theme,
			builder = s.builder_era, occupant = s.occupant_era, seed = s.seed})
		print("roster_sheet: SPEC %s" % JSON.stringify(rows[-1]))
	if _list or (_pick.is_empty() and not _rooms):
		quit(0)
		return
	var idx := -1 if _rooms else _pick[0]          # one dungeon a boot: the valley holds one
	var spec: Dictionary = {} if _rooms else specs[idx]
	ValleyWorld.dungeon_spec = spec
	var tmp := OS.get_user_data_dir().path_join("roster_sheet_%d" % Time.get_ticks_msec())
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	lv.set("valley_seed", 42)
	lv.set("autosave_root", tmp.path_join("saves"))
	lv.set("prefs_dir", tmp.path_join("prefs"))
	lv.set("enable_autosave", false)
	root.add_child(lv)
	while lv.get("player_actor") == null or not bool(lv.get("_ready_done")):
		await process_frame
	for i in 30:
		await process_frame
	var pc: Variant = lv.get("player_ctrl")
	pc.set("input_enabled", false)
	if not _share:
		load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(RES)
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	lv.call("action_toggle_dungeon")
	var world: ValleyWorld = lv.get("world")
	if world.dungeon_bestiary != null:
		world.dungeon_bestiary.process_mode = Node.PROCESS_MODE_DISABLED     # the dressing is judged; the occupants are not the spec's yet
		world.dungeon_bestiary.hold_still = true                             # (the valley ticks them too: this is what holds them)
		world.dungeon_bestiary.visible = _foes
	var plan: DungeonGrammar.Plan = world.dungeon_built["plan"]
	var a: Node3D = lv.get("player_actor")
	# Round eleven: the hero went down with every occupant frozen. Say what hurts him, and when.
	a.connect(&"hit_taken", func(info: Dictionary) -> void:
		print("roster_sheet: HURT %s" % str(info).left(400)))
	a.connect(&"downed", func(info: Dictionary) -> void:
		print("roster_sheet: DOWNED %s" % str(info).left(300)))
	a.connect(&"landed", func(impact: float, fall_speed: float) -> void:
		if fall_speed > 6.0:
			print("roster_sheet: LANDED impact %.2f fall %.2f" % [impact, fall_speed]))
	if _rooms:
		var ids := plan.rooms.keys()
		ids.sort_custom(func(x: StringName, y: StringName) -> bool: return String(x) < String(y))
		var lair_of := {}
		for sp: Variant in plan.lairs:
			lair_of[plan.lairs[sp]] = String(sp)
		for rid: StringName in ids:
			if _handover and not String(rid) in ["alcove_1", "hero_room", "room_3", "room_4"] \
					and not (_sit and _foes and String(rid) == "room_2"):
				continue
			var r: Dictionary = plan.rooms[rid]
			var rlo := world.dungeon_world_pos(Vector3(r.lo))
			var rhi := world.dungeon_world_pos(Vector3(r.hi))
			var x_long := (rhi.x - rlo.x) >= (rhi.z - rlo.z)
			var ax := Vector3(1.0, 0.0, 0.0) if x_long else Vector3(0.0, 0.0, 1.0)
			var at := (rlo + rhi) * 0.5 - ax * (maxf(rhi.x - rlo.x, rhi.z - rlo.z) * 0.5 - 1.0)
			var fl := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, rlo.y + 2.0, at.z), Vector3(at.x, rlo.y - 3.0, at.z), 1))
			at.y = (fl["position"] as Vector3).y + 0.1 if not fl.is_empty() else rlo.y + 0.3
			var tag := "%s%s" % [String(r.get("kind", rid)), ("_" + String(lair_of[rid])) if lair_of.has(rid) else ""]
			if _orbit:
				if String(rid) in ["room_1", "room_2"]:
					await _orbit_strip(lv, a, pc, rlo, rhi, "orbit_%s" % String(r.get("kind", rid)))
				continue
			if _share:
				await _view_share(lv, a, pc, rlo, rhi, "%s (%s)" % [String(rid), tag])
				continue
			if _handover:
				var room_len := maxf(rhi.x - rlo.x, rhi.z - rlo.z)
				# (the small rooms' doors are in the middle of the wall behind him: a step to one side, so it is stone)
				var aside := ax.cross(Vector3.UP) * (1.1 if String(rid) in ["room_3", "room_4"] else 0.0)
				await _handover_strip(lv, a, pc, at + aside, ax, minf(2.6, room_len - 1.6), "handover_%s" % String(rid),
					_sit and String(rid) in ["room_3", "room_2"])
				continue
			await _shot(lv, a, pc, at, ax, "room_%s_%s" % [String(rid), tag])
			var lens: Vector3 = (pc.get("cam") as Camera3D).global_position
			var chest := a.global_position + Vector3(0.0, 1.2, 0.0)
			var wall := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(chest, lens, 1, [(a as CollisionObject3D).get_rid()]))
			var box := AABB(rlo, rhi - rlo).abs().grow(0.05)
			var inside := box.has_point(Vector3(lens.x, clampf(lens.y, box.position.y, box.end.y), lens.z))
			if not wall.is_empty():      # a wall between them: the lens is outside. In a small room it may stand in the doorway behind him.
				_bad += 1
			print("roster_sheet: ROOM %s (%s) %s x %s m: lens %.2f m from him, in this room %s, nothing between them %s" % [String(rid), tag,
				snappedf(rhi.x - rlo.x, 0.1), snappedf(rhi.z - rlo.z, 0.1), lens.distance_to(chest), str(inside), str(wall.is_empty())])
		print("roster_sheet: ROOMS %d, a wall between lens and hero in %d" % [ids.size(), _bad])
		lv.queue_free()
		await process_frame
		quit(1 if _bad > 0 else 0)
		return
	# 1. The entrance: he looks into the room he stands in.
	var ep: Vector3 = world.dungeon_entrance_world()
	var look := Vector3(0.0, 0.0, 1.0)
	var far := 0.0
	for k in 16:                             # the way the room opens before him
		var d := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
		var h := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ep + Vector3(0.0, 1.4, 0.0), ep + Vector3(0.0, 1.4, 0.0) + d * 30.0, 1, [(a as CollisionObject3D).get_rid()]))
		var open := 30.0 if h.is_empty() else (h["position"] as Vector3).distance_to(ep + Vector3(0.0, 1.4, 0.0))
		if open > far:
			far = open
			look = d
	await _shot(lv, a, pc, ep, look, "%02d_entrance" % idx)
	# 2. The largest hall: from a third of the way in, along its long side.
	var best := {}
	var area := 0
	for r: Dictionary in plan.rooms.values():
		var sz: Vector3i = r.hi - r.lo
		if sz.x * sz.z > area:
			area = sz.x * sz.z
			best = r
	var lo := world.dungeon_world_pos(Vector3(best.lo))
	var hi := world.dungeon_world_pos(Vector3(best.hi))
	var mid := (lo + hi) * 0.5
	var along := Vector3(1.0, 0.0, 0.0) if (hi.x - lo.x) >= (hi.z - lo.z) else Vector3(0.0, 0.0, 1.0)
	var half := maxf(hi.x - lo.x, hi.z - lo.z) * 0.5
	var stand := mid - along * maxf(0.0, half - 4.5)      # far enough in that the lens stands its full boom behind him
	var hit := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(stand.x, lo.y + 2.0, stand.z), Vector3(stand.x, lo.y - 3.0, stand.z), 1))
	stand.y = (hit["position"] as Vector3).y + 0.1 if not hit.is_empty() else lo.y + 0.3
	await _shot(lv, a, pc, stand, along, "%02d_hall" % idx)
	print("roster_sheet: DONE %d %s hall %s m, rooms %d" % [idx, spec.id, str(Vector2(hi.x - lo.x, hi.z - lo.z).snappedf(0.1)), plan.rooms.size()])
	ValleyWorld.dungeon_spec = {}
	lv.queue_free()
	await process_frame
	quit(0)


func _shot(lv: Node, a: Node3D, pc: Variant, at: Vector3, look: Vector3, name: String) -> void:
	var world: ValleyWorld = lv.get("world")
	world.teleport_player(a, at)
	a.set("velocity", Vector3.ZERO)
	a.set("face_yaw", atan2(look.x, look.z))
	pc.set("cam_yaw", atan2(look.x, look.z) + PI)
	pc.set("cam_pitch", -0.22)
	var ov_lo := 1.0
	var ov_hi := 0.0
	var flips := 0
	var was_own := false
	for i in 90:
		a.call("command", &"look", {"yaw": atan2(look.x, look.z)})
		await process_frame
		if i >= 60:
			ov_lo = minf(ov_lo, float(pc.get("own_view_t")))
			ov_hi = maxf(ov_hi, float(pc.get("own_view_t")))
			var own := float(pc.get("own_view_t")) > 0.5
			if i > 60 and own != was_own:
				flips += 1
			was_own = own
	print("roster_sheet: OWN_VIEW %s over the last 30 frames %.2f .. %.2f, %d flips" % [name, ov_lo, ov_hi, flips])
	for k: String in ["hud", "hud_orchestrator", "caption_strip", "caption_layer"]:      # the dressing is judged, not the HUD
		var layer: Variant = lv.get(k)
		if layer is CanvasLayer or layer is CanvasItem:
			layer.set("visible", false)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join(name + ".png"))
	if OS.get_cmdline_user_args().has("probe=1"):
		_probe(a, a)
		for l: Node in lv.find_children("*", "Light3D", true, false):
			var l3 := l as Light3D
			if l3.is_visible_in_tree() and l3.global_position.distance_to(a.global_position) < 14.0:
				print("roster_sheet: LIGHT %s %s energy %.2f mask %x at %.1f m %s" % [l3.name, l3.get_class(), l3.light_energy, l3.light_cull_mask, l3.global_position.distance_to(a.global_position), str(l3.light_color)])
	print("roster_sheet: saved %s at %s" % [name, str(at.snappedf(0.1))])


## He stands `at` (his back to the wall behind, `look` the way he faces), is put `out_m` further into the room, and backs
## to the wall and out again in even steps: 30 steps each way, one frame every third step at 30 frames a second, so the
## camera's own blend is what is seen. Each frame's line says the lens's distance, own_view_t and whether the hands show.
## With `sit`, against the wall he sits on the floor for 1.5 s and stands (round nine: his own view hands back first).
func _handover_strip(lv: Node, a: Node3D, pc: Variant, at: Vector3, look: Vector3, out_m: float, name: String, sit := false) -> void:
	var world: ValleyWorld = lv.get("world")
	var start := at + look * out_m
	world.teleport_player(a, start)
	a.set("velocity", Vector3.ZERO)
	a.set("face_yaw", atan2(look.x, look.z))
	pc.set("cam_yaw", atan2(look.x, look.z) + PI)
	pc.set("cam_pitch", -0.12)
	for i in 60:
		a.call("command", &"look", {"yaw": atan2(look.x, look.z)})
		await process_frame
	for k: String in ["hud", "hud_orchestrator", "caption_layer"]:
		var layer: Variant = lv.get(k)
		if layer is CanvasLayer or layer is CanvasItem:
			layer.set("visible", false)
	Engine.max_fps = 30
	var n := 0
	var path: Array[Vector3] = []
	for i in 31:
		path.append(start.lerp(at - look * 0.55, float(i) / 30.0))
	var hold := 66 if sit else 12
	for i in hold:
		path.append(path[-1])                     # a moment against the wall
	for i in 31:
		path.append((at - look * 0.55).lerp(start, float(i) / 30.0))
	for i in path.size():
		var p := path[i]
		var fl := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 1.5, 0.0), p - Vector3(0.0, 2.0, 0.0), 1, [(a as CollisionObject3D).get_rid()]))
		if not fl.is_empty():
			p.y = (fl["position"] as Vector3).y + 0.02
		a.global_position = p
		a.set("velocity", Vector3.ZERO)
		a.call("command", &"look", {"yaw": atan2(look.x, look.z)})
		if sit and i == 40:
			a.call("command", &"sit", {"pose": &"sit_ground"})
		elif sit and i == 85:
			a.call("command", &"sit", {"pose": &""})
		await process_frame
		if i % 3 != 0:
			continue
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(_out.path_join("%s_%02d.png" % [name, n]))
		var cam: Camera3D = pc.get("cam")
		var vm: Variant = pc.get("vm")
		print("roster_sheet: HANDOVER %s %02d lens %.2f m from his head, own_view %.2f, hands %s, near %.3f, sitting %s" % [name, n,
			cam.global_position.distance_to(a.global_position + Vector3(0.0, 1.5, 0.0)), float(pc.get("own_view_t")),
			str(vm != null and bool(vm.get("visible"))), cam.near, String(a.get("sitting"))])
		n += 1
	Engine.max_fps = 0


## Every 1.5 m of the room's floor (0.6 m in from its walls), eight ways to face, the lens behind him as the game puts it
## after 0.4 s (run with --fixed-fps 60): how many settle in his own view.
func _view_share(lv: Node, a: Node3D, pc: Variant, rlo: Vector3, rhi: Vector3, name: String) -> void:
	var world: ValleyWorld = lv.get("world")
	var lo := rlo.min(rhi) + Vector3(0.6, 0.0, 0.6)
	var hi := rlo.max(rhi) - Vector3(0.6, 0.0, 0.6)
	var own := 0
	var all := 0
	var x := lo.x
	while x <= hi.x + 0.01:
		var z := lo.z
		while z <= hi.z + 0.01:
			var fl := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, rlo.y + 2.0, z), Vector3(x, rlo.y - 3.0, z), 1))
			if not fl.is_empty():
				var p := (fl["position"] as Vector3) + Vector3(0.0, 0.1, 0.0)
				for k in 8:
					var yaw := TAU * k / 8.0
					world.teleport_player(a, p)
					a.set("velocity", Vector3.ZERO)
					a.set("face_yaw", yaw)
					pc.set("cam_yaw", yaw + PI)
					pc.set("cam_pitch", -0.12)
					for i in 24:
						a.call("command", &"look", {"yaw": yaw})
						await process_frame
					all += 1
					if float(pc.get("own_view_t")) > 0.5:
						own += 1
			z += 1.5
		x += 1.5
	print("roster_sheet: SHARE %s: own view %d of %d (%.0f%%), over the shoulder %.0f%%" % [name, own, all,
		100.0 * own / maxf(1.0, all), 100.0 - 100.0 * own / maxf(1.0, all)])


func _probe(n: Node, root: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var m: Material = mi.get_active_material(0) if mi.mesh != null and mi.mesh.get_surface_count() > 0 else null
		var d := ""
		if m is BaseMaterial3D:
			var b := m as BaseMaterial3D
			d = "albedo %s vc %s shading %d rough %.2f metal %.2f spec %.2f emis %s tex %s" % [str(b.albedo_color), str(b.vertex_color_use_as_albedo), b.shading_mode, b.roughness, b.metallic, b.metallic_specular, str(b.emission_enabled), str(b.albedo_texture)]
		elif m is ShaderMaterial:
			d = "shader %s" % (m as ShaderMaterial).shader.resource_path
		print("roster_sheet: MESH %s layers %x overlay %s override %s %s" % [str(root.get_path_to(mi)), mi.layers, str(mi.material_overlay), str(mi.material_override), d])
	for c in n.get_children(true):
		_probe(c, root)


## Round eleven (lead: Dark Souls lock-on): locked on the room's nearest occupant he circles it, at 2.5 m and then 4 m,
## three quarters of the way round each, at a walk (a step every frame, 30 fps), then dodges to one side. Every 10th
## step a frame and a line: both in the frame, how far round behind him the lens is (0 = right behind him, on the
## line from the foe), the boom.
func _orbit_strip(lv: Node, a: Node3D, pc: Variant, rlo: Vector3, rhi: Vector3, name: String) -> void:
	var world: ValleyWorld = lv.get("world")
	var box := AABB(rlo, rhi - rlo).abs()
	var foe_at := Vector3.INF
	var lk: Variant = pc.get("lock")
	for r: Dictionary in lk.call("candidates", self):
		var pt: Vector3 = r.get("point", Vector3.INF)
		if pt.is_finite() and box.grow(0.6).has_point(Vector3(pt.x, clampf(pt.y, box.position.y + 0.1, box.end.y - 0.1), pt.z)):
			if not foe_at.is_finite() or pt.distance_to(box.get_center()) < foe_at.distance_to(box.get_center()):
				foe_at = pt
	if not foe_at.is_finite():
		print("roster_sheet: ORBIT %s no occupant in the room %s" % [name, str(box)])
		for r: Dictionary in lk.call("candidates", self):
			print("roster_sheet: ORBIT   candidate %s at %s valid %s" % [str(r.get("id")), str((r.get("point", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.01)), str(r.get("valid"))])
		return
	for k: String in ["hud", "hud_orchestrator", "caption_layer"]:
		var layer: Variant = lv.get(k)
		if layer is CanvasLayer or layer is CanvasItem:
			layer.set("visible", false)
	var floor_at := func(p: Vector3) -> Vector3:
		var fl := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 1.5, 0.0), p - Vector3(0.0, 2.5, 0.0), 1, [(a as CollisionObject3D).get_rid()]))
		return Vector3(p.x, (fl["position"] as Vector3).y + 0.02, p.z) if not fl.is_empty() else p
	var inset := box.grow(-0.7)
	var on_ring := func(ang: float, rad: float) -> Vector3:
		var p := foe_at + Vector3(sin(ang), 0.0, cos(ang)) * rad
		p.x = clampf(p.x, inset.position.x, inset.end.x)
		p.z = clampf(p.z, inset.position.z, inset.end.z)
		return floor_at.call(Vector3(p.x, foe_at.y, p.z))
	var start_ang := atan2(box.get_center().x - foe_at.x, box.get_center().z - foe_at.z)
	var p0: Vector3 = on_ring.call(start_ang, 2.5)
	world.teleport_player(a, p0)
	var face := func(p: Vector3) -> float: return atan2(foe_at.x - p.x, foe_at.z - p.z)
	a.set("face_yaw", face.call(p0))
	pc.set("cam_yaw", float(face.call(p0)) + PI)
	pc.set("cam_pitch", -0.15)
	for i in 30:
		a.call("command", &"look", {"yaw": face.call(p0)})
		await process_frame
	if bool(pc.call("is_locked")):
		pc.call("press_lock_on")
	pc.call("press_lock_on")
	print("roster_sheet: ORBIT %s foe at %s, locked %s on %s" % [name, str(foe_at.snapped(Vector3.ONE * 0.01)), str(pc.call("is_locked")), str(lk.get("target_id"))])
	Engine.max_fps = 30
	var cam: Camera3D = pc.get("cam")
	var n := 0
	var both := 0
	var shots := 0
	var step := 0
	var dodge_at := -1
	var plan: Array = []        # [angle, radius] per step
	for rad: float in [2.5, 4.0]:
		var steps := int(TAU * 0.75 * rad / 0.05)      # 1.5 m/s at 30 fps
		for i in steps:
			plan.append([start_ang + TAU * 0.75 * float(i) / float(steps), rad])
	dodge_at = plan.size()
	for i in 45:
		plan.append(null)
	for e: Variant in plan:
		var p: Vector3
		if e == null:
			if step == dodge_at:
				var side := Vector3(cos(float(a.get("face_yaw"))), 0.0, -sin(float(a.get("face_yaw"))))
				a.call("command", &"dodge", {"dir": side})
			p = a.global_position
		else:
			p = on_ring.call(float(e[0]), float(e[1]))
			a.global_position = p
			a.set("velocity", Vector3.ZERO)
		a.call("command", &"look", {"yaw": face.call(a.global_position)})
		await process_frame
		var every := 3 if e == null else 10
		if step % every == 0:
			await RenderingServer.frame_post_draw
			var vp := root.get_visible_rect().size
			var seen := func(q: Vector3) -> bool:
				if cam.is_position_behind(q):
					return false
				var s2 := cam.unproject_position(q)
				return s2.x > 0.0 and s2.y > 0.0 and s2.x < vp.x and s2.y < vp.y
			var hero_c := a.global_position + Vector3(0.0, 1.0, 0.0)
			var in_both: bool = seen.call(hero_c) and seen.call(foe_at)
			var lens := cam.global_position
			var to_hero := Vector2(a.global_position.x - lens.x, a.global_position.z - lens.z)
			var to_foe := Vector2(foe_at.x - a.global_position.x, foe_at.z - a.global_position.z)
			var round_deg := rad_to_deg(absf(to_hero.angle_to(to_foe)))
			shots += 1
			both += 1 if in_both else 0
			root.get_texture().get_image().save_png(_out.path_join("%s_%03d.png" % [name, n]))
			print("roster_sheet: ORBIT %s %03d %s r %.1f both in frame %s, lens %.0f deg round from behind him, boom %.2f, own_view %.2f, locked %s" % [name, n,
				"dodge" if e == null else "circle", a.global_position.distance_to(Vector3(foe_at.x, a.global_position.y, foe_at.z)),
				str(in_both), round_deg, float(pc.get("cam_hit_distance")), float(pc.get("own_view_t")), str(pc.call("is_locked"))])
			n += 1
		step += 1
	Engine.max_fps = 0
	if bool(pc.call("is_locked")):
		pc.call("press_lock_on")
	print("roster_sheet: ORBIT %s both in frame %d of %d" % [name, both, shots])
