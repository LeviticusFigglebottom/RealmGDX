extends SceneTree
## Real frames of a forced-biome region (xvfb + opengl3 here; the PC's GPU for the real look): builds the valley with
## the region on and one biome everywhere, streams the pages round the camera, saves a frame.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game --script
##   res://world/region/tools/landform_frames.gd -- biome=badlands cam=560,25,-120 at=650,-238 out=<png>
## cam: x, height over the ground, z; at: x, z looked at (its ground).

const Probe := preload("res://world/region/tools/landform_probe.gd")

var biome := "badlands"
var cam := Vector3(560, 25, -120)
var at := Vector2(650, -238)
var out := ""
var vw: ValleyWorld
var frames := 0
var t0 := 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		var v := kv[1].split(",")
		match kv[0]:
			"biome": biome = kv[1]
			"cam": cam = Vector3(float(v[0]), float(v[1]), float(v[2]))
			"at": at = Vector2(float(v[0]), float(v[1]))
			"out": out = kv[1]
	if out == "":
		out = ProjectSettings.globalize_path("res://").path_join("../docs/cloud/l/landforms/frame_%s.png" % biome)
	_go.call_deferred()


func _go() -> void:
	var plan := Probe.forced_plan(RegionDesign.make_plan(1), [biome])
	vw = ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "region_plan": plan, "build_dungeon": false, "build_nav": false})
	var d: RegionDesign = vw.region.design
	var gy := d.design_height(cam.x, cam.z)
	var ty := d.design_height(at.x, at.y)
	var c := Camera3D.new()
	c.far = 3000.0
	root.add_child(c)
	c.look_at_from_position(Vector3(cam.x, gy + cam.y, cam.z), Vector3(at.x, ty + 2.0, at.y))
	c.current = true
	var p := Vector3(cam.x, gy, cam.z)
	vw.region.focus_fn = func() -> Array[Vector3]: return [p]
	print("FRAME camera (%.1f, %.1f, %.1f) looking at (%.1f, %.1f, %.1f), biome %s" % [cam.x, gy + cam.y, cam.z, at.x, ty + 2.0, at.y, biome])
	t0 = Time.get_ticks_msec()


func _process(_dt: float) -> bool:
	if vw == null or t0 == 0:
		return false
	frames += 1
	var settled := int(vw.region.stats.get("blocks_live", 0)) > 0 and vw.region.far_ready()
	if (settled and frames > 400) or Time.get_ticks_msec() - t0 > 240000:
		var img := root.get_viewport().get_texture().get_image()
		img.resize(img.get_width() / 2, img.get_height() / 2)
		img.save_png(out)
		print("SAVED ", out, " after ", frames, " frames, blocks ", vw.region.stats.get("blocks_live", 0))
		return true
	return false
