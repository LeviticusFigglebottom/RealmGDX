extends SceneTree
## Every small building from the front and from behind, one picture: a row a building, three seeds of each.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##     --script res://world/pois/bodies/ct/tools/outbuilding_look.gd -- out=<dir> [only=shed,privy] [n=3] [land=temperate_meadow:hearthfolk]
## llvmpipe is NOT GPU-verified: say so where it is shown.

const One := preload("res://world/pois/bodies/ct/tools/one_outbuilding.gd")
const TILE := Vector2i(640, 360)
const WORKS: Array[String] = ["lambing", "herbs", "oil", "saddles", "spades", "apples", "sacks", ""]

var _a := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		_a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var dir := String(_a.get("out", ProjectSettings.globalize_path("user://outbuildings")))
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = TILE
	RenderingServer.render_loop_enabled = false            # only what is saved is drawn (force_draw)
	var rig := AtmosphereRig.new()
	root.add_child(rig)
	rig.apply_snapshot({"weather_state": "clear", "season": "Summer", "hour": 10, "minute": 0, "cloud_coverage_bps": 1200, "visibility_m": 2000, "world_seed": 1})
	rig.set_hour(float(_a.get("hour", "10")), true)
	var cam := Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	cam.make_current()
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#5d6b3c")
	floor_mi.material_override = fm
	floor_mi.position.y = -0.01
	root.add_child(floor_mi)
	var ow := VoxelOverworld.new()
	One.enlist()
	var n := int(_a.get("n", "3"))
	var land := String(_a.get("land", "temperate_meadow:hearthfolk"))
	var only := String(_a.get("only", ",".join(One.ALL))).split(",", false)
	for what: String in only:
		var sheet := Image.create(TILE.x * n, TILE.y * 2, false, Image.FORMAT_RGB8)
		for s in n:
			var more := {"seen": true, "biome": land.get_slice(":", 0), "culture": land.get_slice(":", 1), "old": _a.has("old")}
			if what == "shed":
				more["work"] = WORKS[(s + int(_a.get("from", "0"))) % WORKS.size()]
			var made := One.make(what, s + 1, more)
			var u := PoiBodyStand.build(made, true, ow.material(), ow.glow_material(), 90.0, ow.tree_material())
			var node: Node3D = u["node"]
			root.add_child(node)
			node.position.y = PoiBodyStand.LIFT_M
			for side in 2:
				cam.look_at_from_position(Vector3(2.0, 1.9, 4.6 if side == 0 else -4.6), Vector3(0, 0.95, 0), Vector3.UP)
				for _f in 3:
					await process_frame
				for _d in 2:
					RenderingServer.force_draw()
				var im := root.get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(im, Rect2i(Vector2i.ZERO, TILE), Vector2i(TILE.x * s, TILE.y * side))
			node.queue_free()
			await process_frame
		sheet.save_jpg(dir.path_join(what + ".jpg"), 0.9)
		print("LOOK ", what)
	ow.free()
	quit()
