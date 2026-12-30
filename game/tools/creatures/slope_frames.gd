extends SceneTree
## Lane creatures: beasts of the wild bestiary on a hillside, from the side: standing and running, up it, down it and across, and dead.
##   godot --path game --script res://tools/creatures/slope_frames.gd -- out=<dir> [only=wolf,dire_boar] [rise=.4] [flat=1]
## Each beast is a record of a WildBestiary on a plane that rises `rise` metres a metre toward -Z; its cell is moved as the rules
## would move it. flat=1: with the ground's lean taken out, as it was before. Writes <species>_slope.png.

const CELL := Vector2i(480, 360)
const WAYS := [["stands, up", 0.0, PI, false], ["stands, down", 0.0, 0.0, false], ["stands, across", 0.0, PI * 0.5, false], ["runs, up", 5.0, PI, false],
	["runs, down", 5.0, 0.0, false], ["runs, across", 5.0, PI * 0.5, false], ["dead, up", 0.0, PI, true], ["dead, across", 0.0, PI * 0.5, true]]


class Slope extends Node3D:
	var region: Variant = null
	var world_bounds := Rect2(-3000, -3000, 6000, 6000)
	var rise := 0.4
	func ground_y_at(_x: float, z: float) -> float:
		return -z * rise
	func is_walkable(_p: Vector3) -> bool:
		return true


class Flat extends WildBestiary:
	func _on_slope(_rec: Dictionary, _at: Vector3, _clip: String, _dt: float) -> Basis:
		return Basis.IDENTITY


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {"out": "user://", "only": "wolf,dire_boar", "rise": "0.4", "flat": "0"}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.substr(s.find("=") + 1)
	var vp := SubViewport.new()
	vp.size = CELL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var w := Slope.new()
	w.rise = float(a["rise"])
	vp.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0.0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.69, 0.76)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.75, 0.82)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var hill := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(80, 80)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.27, 0.36, 0.18)
	q.material = mat
	hill.mesh = q
	hill.rotation.x = atan(w.rise)
	vp.add_child(hill)
	var cam := Camera3D.new()
	cam.fov = 40.0
	vp.add_child(cam)
	var md := MonsterData.new()
	for sid: String in String(a["only"]).split(",", false):
		var sheet := Image.create_empty(CELL.x * 4, CELL.y * 2, false, Image.FORMAT_RGB8)
		for i in WAYS.size():
			var row: Array = WAYS[i]
			var b: WildBestiary = Flat.new() if a["flat"] == "1" else WildBestiary.new()
			w.add_child(b)
			b.setup_wild(w, "s_" + sid, [{"species": sid, "pos": Vector3.ZERO, "yaw": float(row[2]), "leads": false}], Vector3.ZERO, 7, true, md)
			var rec: Dictionary = b.occupants[0]
			rec.awake = true
			rec.yaw = float(row[2])
			rec.alive = not bool(row[3])
			if bool(row[3]):
				rec.corpse_t = 0.0
			var way := Vector3(sin(float(row[2])), 0.0, cos(float(row[2])))
			var at := Vector3.ZERO
			for f in 75:
				at += way * float(row[1]) / 30.0
				at.y = w.ground_y_at(at.x, at.z)
				rec.cell = b.world_to_cell(at)
				b._sync_visuals(1.0 / 30.0)
			# the camera stands level beside it, along the contour or, for one that goes across, below it
			var side := Vector3.RIGHT if absf(way.z) > 0.5 else Vector3(0.75, 0.0, 0.66)
			var drawn: Vector3 = b.world_base + (rec.drawn_at as Vector3)
			cam.position = drawn + side.normalized() * 4.0 + Vector3(0.0, 1.0, 0.0)
			cam.look_at(drawn + Vector3(0.0, 0.45, 0.0))
			for f in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * (i % 4), CELL.y * (i / 4)))
			print(sid, " ", row[0], " clip ", rec.get("clip", ""), " at ", drawn, " speed %.1f" % float(rec.get("gait_mps", 0.0)))
			w.remove_child(b)
			b.free()
		sheet.save_png(String(a["out"]).path_join("%s_slope%s.png" % [sid, "_before" if a["flat"] == "1" else ""]))
	quit(0)
