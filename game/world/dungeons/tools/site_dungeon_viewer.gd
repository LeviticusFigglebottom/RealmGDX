extends SceneTree
## Site dungeon viewer for the PC lead: builds one level of a site dungeon plan in a real scene (the merged voxel mesh
## with the interior material the barrow uses, collision, torch / brazier / candle / lamp / lava / shaft lights from
## the level's anchors, the occupants as coloured stand-ins with their species over them, mission points as small
## markers) and photographs it from the room-frame cameras (docs/slice/site-dungeons/frames/cameras.json, CAMERAS.md)
## or from one eye. Not wired into the game: the region (and with it every site dungeon) is off by default.
##
## On a GPU (no --headless), photograph every camera of every kind, 1920x1080 PNGs into --out:
##   godot --path game --script res://world/dungeons/tools/site_dungeon_viewer.gd -- --shots [--kinds a,b] [--out DIR]
## One level, one eye (voxel coordinates of the level, as in cameras.json `eye_vox` / `look_vox`):
##   godot --path game --script res://world/dungeons/tools/site_dungeon_viewer.gd -- --kind barrow --seed 4242 \
##       --tier 4 --level 0 --eye 120,40,96 --look 160,30,140 [--out DIR]
## Headless (--headless): builds every kind's shot levels and prints the budget numbers of each (surfaces, vertices,
## lights in the level and the most lights within 8 m of any room centre, occupants); exits 1 over budget:
##   godot --headless --path game --script res://world/dungeons/tools/site_dungeon_viewer.gd -- --budget

const S := 1.0 / 16.0
const CAMS_REL := "../docs/slice/site-dungeons/frames/cameras.json"
## Budgets per built level (docs/slice/site-dungeons/REALIZER.md "Budgets"): the merged level is a handful of draw calls;
## lights are the cost that grows with rooms, so they are capped where they meet.
## Measured on the Hollowbone Barrow (seed 4001): build_mesh_merged 2 643 343 vertices, 27 torches, 11 at most within
## 8 m of a room centre. A site level stays inside that.
const MAX_SURFACES := 4
const MAX_VERTS := 2700000

var _args := {}
var _out := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var k := String(a[i])
		if k.begins_with("--"):
			var v := "1"
			if i + 1 < a.size() and not String(a[i + 1]).begins_with("--"):
				v = String(a[i + 1])
				i += 1
			_args[k.substr(2)] = v
		i += 1
	_out = String(_args.get("out", ProjectSettings.globalize_path("res://").path_join("../docs/slice/site-dungeons/gpu_frames").simplify_path()))
	call_deferred("_run")


func _run() -> void:
	if _args.has("budget"):
		quit(_budget())
		return
	DirAccess.make_dir_recursive_absolute(_out)
	if _args.has("shots"):
		await _shots()
	else:
		var p := _plan(String(_args.get("kind", "barrow")), int(_args.get("seed", 4242)), int(_args.get("tier", 4)))
		var lv := int(_args.get("level", 0))
		var root := await _stage(p, lv)
		var eye := _v3(String(_args.get("eye", "")))
		var look := _v3(String(_args.get("look", "")))
		if eye == Vector3.INF:
			var b: Dictionary = root.get_meta("built")
			var c: Vector3i = b.entrance_pos
			eye = Vector3(c) + Vector3(0, 26, 0)
			look = Vector3((b.hero_room_pos as Vector3i))
		await _shoot(root, eye, look, _out.path_join("%s_s%d_t%d_L%d.png" % [String(p.kind), int(p.seed), int(p.tier), lv]))
		root.queue_free()
	quit(0)


func _plan(kind: String, seed: int, tier: int) -> Dictionary:
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	return SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "frames", seed = seed, kind = kind, tier = tier,
		biome = String(_args.get("biome", "mixed_forest"))}), knobs)


## Builds `level` of `p` on a worker, then puts it in the scene. Returns the stage root (meta "built").
func _stage(p: Dictionary, level: int) -> Node3D:
	var out: Array = [null, null, null]
	var task := WorkerThreadPool.add_task(func() -> void:
		var b := SiteDungeonBuilder.build_level(p, level)
		var vol: VoxelVolume = b.volume
		var sz := vol.get_size()
		var w := SiteDungeonWalk.lint(b, p, level, {keep_reach = true})
		out[0] = b
		out[1] = vol.build_mesh_merged(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO)
		out[2] = SiteDungeonOccupants.plan(p, level, b, w.get("reach", {})),
		true, "site dungeon viewer build")
	while not WorkerThreadPool.is_task_completed(task):
		await process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	var b: Dictionary = out[0]
	var root := Node3D.new()
	root.name = "SiteDungeon"
	root.set_meta("built", b)
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.01, 0.012)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.16, 0.17, 0.20)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.05, 0.06)
	e.fog_density = 0.03
	env.environment = e
	root.add_child(env)
	var view := InteriorView.new()
	var mesh: ArrayMesh = out[1]
	if mesh != null and mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for si in mesh.get_surface_count():
			mi.set_surface_override_material(si, view.glow_material() if mesh.surface_get_name(si) == "glow" else view.material())
		root.add_child(mi)
	for l: Dictionary in lights(b):
		var o := OmniLight3D.new()
		o.position = (l.pos as Vector3) * S
		o.light_color = l.color
		o.light_energy = float(l.energy)
		o.omni_range = float(l.range)
		o.omni_attenuation = 1.6
		root.add_child(o)
	var occ: Dictionary = out[2]
	var origin: Vector3i = b.get("origin", Vector3i.ZERO)
	for oc: Dictionary in occ.get("occupants", []):
		var col := {"boss": Color(0.85, 0.15, 0.12), "guard": Color(0.9, 0.55, 0.15), "lair": Color(0.55, 0.3, 0.75)}.get(String(oc.role), Color(0.85, 0.8, 0.3)) as Color
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.28 * (1.6 if bool(oc.boss) else 1.0)
		cap.height = 1.6 * (1.6 if bool(oc.boss) else 1.0)
		body.mesh = cap
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = col * 0.25
		body.material_override = m
		body.position = (Vector3((oc.cell as Vector3i) + origin) + Vector3(0.5, 0, 0.5)) * S + Vector3(0, cap.height * 0.5, 0)
		root.add_child(body)
		var lab := Label3D.new()
		lab.text = String(oc.species)
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.pixel_size = 0.004
		lab.position = body.position + Vector3(0, cap.height * 0.5 + 0.2, 0)
		root.add_child(lab)
	for k: String in (b.mission_points as Dictionary).keys():
		var mp: Dictionary = b.mission_points[k]
		var mk := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.18, 0.18, 0.18)
		mk.mesh = bx
		var mm := StandardMaterial3D.new()
		mm.albedo_color = {"key": Color(1, 0.85, 0.2), "lock": Color(0.9, 0.2, 0.2), "lever": Color(0.3, 0.8, 0.9), "reward": Color(0.95, 0.75, 0.3), "secret": Color(0.7, 0.4, 0.9)}.get(String(mp.get("kind", "")), Color(0.8, 0.8, 0.8))
		mm.emission_enabled = true
		mm.emission = mm.albedo_color * 0.6
		mk.material_override = mm
		mk.position = Vector3(mp.pos as Vector3i) * S + Vector3(0.03, 1.6, 0.03)
		root.add_child(mk)
	return root


## The level's lights (SiteDungeonLights: the barrow's envelope).
static func lights(b: Dictionary) -> Array:
	return SiteDungeonLights.plan(b)


func _shots() -> void:
	var f := FileAccess.open(ProjectSettings.globalize_path("res://").path_join(CAMS_REL).simplify_path(), FileAccess.READ)
	if f == null:
		push_error("no cameras.json: run world/dungeons/tools/site_room_frames.gd first")
		return
	var cams: Dictionary = JSON.parse_string(f.get_as_text())
	var kinds: Array = cams.keys()
	kinds.sort()
	if _args.has("kinds"):
		kinds = Array(String(_args.kinds).split(","))
	for kind: String in kinds:
		var c: Dictionary = cams[kind]
		var p := _plan(kind, int(c.seed), int(c.tier))
		var by_level := {}
		for sh: Dictionary in c.shots:
			var lv := int(sh.level)
			if not by_level.has(lv):
				by_level[lv] = []
			(by_level[lv] as Array).append(sh)
		for lv: int in by_level:
			var root := await _stage(p, lv)
			for sh: Dictionary in by_level[lv]:
				var e: Array = sh.eye_vox
				var l: Array = sh.look_vox
				await _shoot(root, Vector3(e[0], e[1], e[2]), Vector3(l[0], l[1], l[2]), _out.path_join("%s_%d.png" % [kind, int(sh.n)]))
			root.queue_free()
			await process_frame


func _shoot(root: Node3D, eye_vox: Vector3, look_vox: Vector3, path: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	root.add_child(cam)
	cam.position = eye_vox * S
	if eye_vox.distance_to(look_vox) > 0.5:
		cam.look_at(look_vox * S, Vector3.UP)
	cam.make_current()
	get_root().size = Vector2i(int(_args.get("w", 1920)), int(_args.get("h", 1080)))
	for i in 6:
		await process_frame
	var img := get_root().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("shot ", path)
	cam.queue_free()


## Headless budget pass: every kind's camera levels (seed 4242 tier 4 unless cameras.json says otherwise).
func _budget() -> int:
	var kinds: Array = SiteDungeonPlanner.theme_kinds().kinds.keys()
	kinds.sort()
	if _args.has("kinds"):
		kinds = Array(String(_args.kinds).split(","))
	var bad := 0
	for kind: String in kinds:
		var p := _plan(kind, int(_args.get("seed", 4242)), int(_args.get("tier", 4)))
		for lv in (p.levels as Array).size():
			var b := SiteDungeonBuilder.build_level(p, lv)
			var vol: VoxelVolume = b.volume
			var sz := vol.get_size()
			var mesh := vol.build_mesh_merged(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO)
			var verts := 0
			for si in mesh.get_surface_count():
				verts += (mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var ls := lights(b)
			var dn := SiteDungeonLights.densest(b, ls)
			var near_max := int(dn.most)
			var near_room := String(dn.room)
			var ok := mesh.get_surface_count() <= MAX_SURFACES and verts <= MAX_VERTS and near_max <= SiteDungeonLights.MAX_NEAR and ls.size() <= SiteDungeonLights.MAX_LEVEL
			if not ok:
				bad += 1
			print("[%s] %s L%d rooms %d surfaces %d verts %d lights %d (most near one room %d at %s)" % ["PASS" if ok else "FAIL", kind, lv,
				(b.rooms as Dictionary).size(), mesh.get_surface_count(), verts, ls.size(), near_max, near_room])
	print("BUDGET: %d level(s) over" % bad)
	return 1 if bad > 0 else 0


static func _v3(s: String) -> Vector3:
	var parts := s.split(",")
	if parts.size() != 3:
		return Vector3.INF
	return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
