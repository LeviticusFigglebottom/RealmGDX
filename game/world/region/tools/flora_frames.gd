extends SceneTree
## Real frames of the biome flora (docs/cloud/l/FLORA.md), for a machine without a GPU: run under xvfb with the
## OpenGL 3 driver (Mesa llvmpipe, Compatibility renderer, so colours and light differ from the PC's Forward+).
##   lineup_trees.png, lineup_small.png   every variant in a row on a grey ground, sun from the south-west;
##   vista_<biome>.png                    a 96 m plot where the biome rules, scattered with RegionFlora as a page is,
##                                        on flat ground of the biome's colour, seen from eye height.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game
##   --script res://world/region/tools/flora_frames.gd -- out=/abs/dir [biomes=taiga,jungle]

const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const RegionFloraT := preload("res://world/region/region_flora.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const Pics := preload("res://world/region/tools/flora_pictures.gd")

var out_dir := ""
var shots: Array = []                 # [name, Node3D scene, Camera3D]
var frame := 0
var cur := -1
var holder: Node3D
var fs: RefCounted
var bank: Bank
var mat: Material


func _initialize() -> void:
	_setup.call_deferred()


func _setup() -> void:
	var only: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
		elif a.begins_with("biomes="):
			only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var ow := VoxelOverworld.new()
	mat = ow.material()
	bank = Bank.new()
	bank.build(mat)
	fs = FloraSet.new()
	var names: Array = fs.variants.keys()
	names.sort()
	fs.call(&"start", names, mat, 0)
	fs.call(&"ensure")
	# Lineups.
	var trees: Array = []
	var small: Array = []
	for v: String in Bank.TREES:
		trees.append(v)
	for v2: String in ["thicket", "rocks", "deadfall"]:
		small.append(v2)
	for v3: String in names:
		if fs.is_tree(v3):
			trees.append(v3)
		else:
			small.append(v3)
	var part := 0
	for k in range(0, trees.size(), 9):
		shots.append(_lineup("lineup_trees_%d" % part, trees.slice(k, k + 9), 9.0, Bank.TREE_SCALE))
		part += 1
	part = 0
	for k2 in range(0, small.size(), 12):
		shots.append(_lineup("lineup_small_%d" % part, small.slice(k2, k2 + 12), 3.6, 1.0))
		part += 1
	# Vistas.
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1, &"temperate_meadow", false)
	var want: Array = (fs.data.get("biomes", {}) as Dictionary).keys()
	want.sort()
	var plan := RegionDesign.make_plan(1, [], 0, {"biomes.enabled": want, "biomes.target_count": want.size(), "world.size": "large"})
	var design := RegionDesign.new()
	design.setup(bel, 1, plan, true)
	var ch: RefCounted = RegionFloraT.new(design, fs.data)
	for bi in design.biome_ids.size():
		var id := String(design.biome_ids[bi])
		if not only.is_empty() and not only.has(id):
			continue
		var spot: Vector3 = Pics._spot(design, bi)
		if spot.z < 0.45:
			continue
		shots.append(_vista(id, design, ch, Vector2(spot.x, spot.y), Pics._ground_hex(id)))
	holder = Node3D.new()
	root.add_child(holder)
	_next()


func _mesh(v: String) -> Mesh:
	return bank.meshes[v] if bank.meshes.has(v) else (fs.get(&"meshes") as Dictionary)[v]


func _env(scene: Node3D, ground: Color, size: float, fog := true) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	scene.add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#b8c8d4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a8b4bc")
	env.ambient_light_energy = 0.7
	env.fog_enabled = fog
	env.fog_light_color = Color("#b8c8d4")
	env.fog_density = 0.006
	we.environment = env
	scene.add_child(we)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = ground.lerp(Color(0.45, 0.45, 0.42), 0.3) * 0.75
	gm.roughness = 1.0
	g.material_override = gm
	scene.add_child(g)


func _lineup(nm: String, list: Array, step: float, sc: float) -> Array:
	var scene := Node3D.new()
	_env(scene, Color("#8a8a80"), 600.0, false)
	var x := 0.0
	for v: String in list:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh(v)
		mi.scale = Vector3.ONE * sc
		mi.position = Vector3(x, 0, 0)
		scene.add_child(mi)
		x += step * (1.6 if v == "jungle_giant" else 1.0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(x * 0.5625, 10.0)
	cam.position = Vector3(x * 0.5 - step * 0.5, cam.size * 0.42, 60.0)
	cam.look_at_from_position(cam.position, cam.position + Vector3(0, -0.12, -1.0))
	scene.add_child(cam)
	return [nm, scene, cam]


func _vista(id: String, design: RegionDesign, ch: RefCounted, at: Vector2, ground: Color) -> Array:
	var scene := Node3D.new()
	_env(scene, ground, 400.0)
	var per := {}
	var s := 1
	var half := 48.0
	var g0 := int(floor((at.x - half + 256.0) / 3.0))
	var g1 := int(ceil((at.x + half + 256.0) / 3.0))
	var j0 := int(floor((at.y - half + 256.0) / 3.0))
	var j1 := int(ceil((at.y + half + 256.0) / 3.0))
	for gj in range(j0, j1):
		for gi in range(g0, g1):
			var x := -256.0 + (float(gi) + 0.15 + 0.7 * VoxelOverworld._h2(gi, gj, s + 1)) * 3.0
			var z := -256.0 + (float(gj) + 0.15 + 0.7 * VoxelOverworld._h2(gi, gj, s + 2)) * 3.0
			if absf(x - at.x) > half or absf(z - at.y) > half:
				continue
			var b := design.sample_biome(x, z)
			var clump := ValleyLandscapeBuilder._vnoise(x * 0.028 + 9.0, z * 0.028 - 4.0, s + 211)
			var copse := ValleyLandscapeBuilder._vnoise(x * 0.06 - 2.0, z * 0.06 + 6.0, s + 223)
			var r: Array = ch.call(&"choose", x, z, gi, gj, s, b, 30.0, clump, copse)
			if r.is_empty() or String(r[0]) == "":
				continue
			var v: String = r[0]
			var tree := bank.is_tree(v) or bool(fs.call(&"is_tree", v))
			var xf := Transform3D(Basis(Vector3.UP, float(int(VoxelOverworld._h2(gi, gj, s + 7) * 4.0)) * PI * 0.5), Vector3(x - at.x, 0, z - at.y))
			if tree:
				xf.basis = xf.basis.scaled(Vector3.ONE * Bank.TREE_SCALE)
			if not per.has(v):
				per[v] = []
			(per[v] as Array).append(xf)
	for v2: String in per:
		var mmi := RegionPager._mmi(scene, v2, _mesh(v2), per[v2])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.look_at_from_position(Vector3(0, 1.7, half + 6.0), Vector3(0, 4.0, 0))
	scene.add_child(cam)
	print("vista %s at (%.0f, %.0f): %s" % [id, at.x, at.y, str(per.keys())])
	return ["vista_" + id, scene, cam]


func _next() -> void:
	cur += 1
	frame = 0
	for c in holder.get_children():
		holder.remove_child(c)
		c.queue_free()
	if cur >= shots.size():
		print("done")
		quit(0)
		return
	holder.add_child(shots[cur][1])
	(shots[cur][2] as Camera3D).make_current()


func _process(_dt: float) -> bool:
	if cur < 0 or cur >= shots.size():
		return false
	frame += 1
	if frame == 12:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_dir.path_join(String(shots[cur][0]) + ".png"))
		print("saved %s %s" % [shots[cur][0], img.get_size()])
		_next()
	return false
