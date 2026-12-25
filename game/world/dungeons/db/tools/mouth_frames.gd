extends SceneTree
## Real frames of the dungeon mouths as they stand in the country (SiteMouths, docs/cloud/db/MOUTHS.md): builds the valley with
## the region on, goes from mouth to mouth and takes each from its road and from `far` metres.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game --script
##     res://world/dungeons/db/tools/mouth_frames.gd -- seed=1 out=<folder> [pois=crypt,lava_tube,...] [far=80] [n=3]
## `pois`: what the plan's sites are taken to be, in turn. Without a GPU the pictures are software rendered: NOT GPU-verified.

var seed_v := 1
var pois: PackedStringArray = []
var out := ""
var far := 80.0
var most := 12
var vw: ValleyWorld
var cam: Camera3D
var _at := Vector3.ZERO


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"seed": seed_v = int(kv[1])
			"pois": pois = kv[1].split(",")
			"out": out = kv[1]
			"far": far = float(kv[1])
			"n": most = int(kv[1])
	_go.call_deferred()


func _shot(eye: Vector3, at: Vector3, name: String) -> void:
	var d: RegionDesign = vw.region.design
	eye.y = maxf(eye.y, d.pads_height(eye.x, eye.z, d.sample_height(eye.x, eye.z)) + 1.6)
	cam.look_at_from_position(eye, at)
	_at = Vector3(eye.x, eye.y, eye.z)
	var t0 := Time.get_ticks_msec()
	var still := 0
	RenderingServer.render_loop_enabled = false        # nothing is drawn while the land comes in: without a GPU a picture takes seconds
	while Time.get_ticks_msec() - t0 < 240000 and still < 40:
		await process_frame
		var ready := int(vw.region.stats.get("blocks_live", 0)) > 0 and vw.region.collision_live(at.x, at.z)
		still = still + 1 if ready else 0
	print("  %d blocks live, the ground there %s" % [int(vw.region.stats.get("blocks_live", 0)), "stands" if vw.region.collision_live(at.x, at.z) else "is still far"])
	RenderingServer.render_loop_enabled = true
	for _i in 4:
		await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("FRAME %s after %d ms" % [name, Time.get_ticks_msec() - t0])


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var plan := RegionDesign.make_plan(seed_v, [], 0, {})
	var i := 0
	for st: Dictionary in plan.get("sites", []):
		if not pois.is_empty():
			st["poi"] = pois[i % pois.size()]
		i += 1
	vw = ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "region_plan": plan, "build_dungeon": false, "build_nav": false})
	cam = Camera3D.new()
	cam.far = 3000.0
	cam.fov = 60.0
	root.add_child(cam)
	cam.current = true
	vw.region.focus_fn = func() -> Array[Vector3]: return [_at]
	var n := 0
	for e: Dictionary in vw.region.design.entrances:
		if n >= most:
			break
		n += 1
		var o: Vector2 = e["out"]
		var side := Vector2(-o.y, o.x)
		var c: Vector2 = e["pos"]
		var y := float(e["y"])
		var tag := "%s_%s" % [String(e["poi"]), String(e["piece"]).get_slice("/", 0)]
		var p := c + o * 13.0 + side * 6.0
		await _shot(Vector3(p.x, y + 3.2, p.y), Vector3(c.x, y + 1.6, c.y), "s%d_%s_near" % [seed_v, tag])
		if far > 0.0:
			var f := c + o * far + side * far * 0.2
			await _shot(Vector3(f.x, y + 4.0, f.y), Vector3(c.x, y + 2.5, c.y), "s%d_%s_far" % [seed_v, tag])
	quit()
