extends "res://tests/wild/test_place_moments_stage.gd"
## Pictures of the places' moments (docs/cloud/y/MOMENTS.md), on the stage: before anybody came, half way through and after its end, from
## three quarters and from a man's eyes at the first thing to do. Needs a display.
##   xvfb-run -a -s "-screen 0 960x540x24" godot --rendering-driver opengl3 --fixed-fps 60 --path game --script res://tests/wild/tools/moment_shots.gd \
##     -- kinds=tor [tale=0] [seed=101] [hour=] [last=<hour of the third pictures>] [noload=1: half way as it stands, not after a load] [ends=a,b] [out=<dir>]
##        [views=1: the walkthrough's own pictures, `static func views(t, p, m)`, which stands him somewhere and calls t.view(m, name, from, to)]
##        (ends: also what the walkthrough's `lasting(m)` points at)
##        (with views, tale= takes several: 0,1,2 or a people's name, own, all; the pictures are named by the tale's number)
##        [play=1: only what the walkthrough's own `pictures(t, p, m, name)` shows of it while it goes on; it calls `snap`]
## A picture from Mesa's llvmpipe is NOT GPU-verified: say so where you show it.

var cam: Camera3D = null
var rig: AtmosphereRig = null
var out_dir := ""


## What StandIns asks for a person's body: the director's own factory, without a director.
class Rigs extends RefCounted:
	var rigs := CrowdRigFactory.new(false)


func _run() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(a.get("out", ProjectSettings.globalize_path("user://moments")))
	DirAccess.make_dir_recursive_absolute(out)
	out_dir = out
	root.size = Vector2i(960, 540)
	rig = AtmosphereRig.new()
	root.add_child(rig)
	rig.apply_snapshot({"weather_state": "clear", "season": "Summer", "hour": 10, "minute": 0, "cloud_coverage_bps": 1200, "visibility_m": 2000, "world_seed": 1})
	cam = Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	shows = true
	RenderingServer.render_loop_enabled = false      # drawn only for a picture (run it with --fixed-fps 60; there are no GPU particles here)
	_stage()
	lv.world.overworld = VoxelOverworld.new()
	lv.ai_director = Rigs.new()
	_floor()
	for kind: String in String(a.get("kinds", "tor")).split(","):
		if a.has("ends"):
			await _ends_shown(kind, a, out)
			continue
		var how: GDScript = load("res://tests/wild/moments/%s.gd" % kind)
		if a.has("play"):
			for ts: String in String(a.get("tale", "0,1,2")).split(","):
				var mp := await _set_up(kind, int(ts), int(a.get("seed", 101)))
				await to_hour(p, float(a.get("hour", how.get_script_constant_map().get("HOUR", 10.0))))
				await _shots_of_people(mp)
				await how.call(&"pictures", self, p, mp, out.path_join("%s_t%s" % [kind, ts]))
			continue
		if a.has("views") and a.has("tale"):                # several tales one after another: numbers, peoples' names, own, all
			for t: int in _tales(kind, String(a["tale"])):
				var mv := await _set_up(kind, t, int(a.get("seed", 101)))
				await to_hour(p, float(a.get("hour", how.get_script_constant_map().get("HOUR", 10.0))))
				await how.call(&"views", self, p, mv)
			continue
		var m := await _set_up(kind, int(a.get("tale", 0)), int(a.get("seed", 101)))
		if m == null:
			print("FAIL no moment lives at ", kind)
			continue
		await to_hour(p, float(a.get("hour", how.get_script_constant_map().get("HOUR", 10.0))))
		if a.has("views"):
			await how.call(&"views", self, p, m)
			continue
		await _shots(m, out.path_join(kind + "_1"))
		await how.call(&"wrong", self, p, m)
		pl.card = {}
		if _has(how, "half"):
			await how.call(&"half", self, p, m)
			if not a.has("noload"):
				m = await _reload()                      # the walkthroughs go on from a load, as in the test
		await _shots(m, out.path_join(kind + "_2"))
		await how.call(&"right", self, p, m)
		pl.card = {}
		if a.has("last"):
			await to_hour(p, float(a["last"]))
		await _shots(m, out.path_join(kind + "_3"))
	quit()


## `ends=a,b`: only what stands there for good after each of these ends, seen by somebody who comes back.
func _ends_shown(kind: String, a: Dictionary, out: String) -> void:
	for e: String in String(a["ends"]).split(","):
		var m := await _set_up(kind, int(a.get("tale", 0)), int(a.get("seed", 101)))
		await to_hour(p, float(a.get("hour", 10.0)))
		m.end(e)
		pl.card = {}
		m = await _reload()
		await _shots(m, out.path_join("%s_%s" % [kind, e]))
		var how: GDScript = load("res://tests/wild/moments/%s.gd" % kind)
		if _has(how, "lasting"):                                   # (what stays lies aside from the body: the walkthrough says where)
			var to: Vector3 = how.call(&"lasting", m)
			await _shot(60.0, to + Vector3(1.5, 3.0, 6.0).rotated(Vector3.UP, m.yaw), to + Vector3(0.0, 0.5, 0.0), out.path_join("%s_%s_lasting.jpg" % [kind, e]))


func _floor() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	mi.mesh = pm
	var fm := StandardMaterial3D.new()
	var hx := PoiStyle.group_hexes("grass", PoiStyle.biome_json("temperate_meadow"))      # land: ok, the stage's own meadow
	var col := Color.html(String(hx[0])).srgb_to_linear() * VoxelOverworld.ALBEDO_GAIN * 0.4
	col.a = 1.0
	fm.albedo_color = col.linear_to_srgb()
	fm.roughness = 1.0
	mi.material_override = fm
	lv.add_child(mi)


## A picture of a walkthrough's own: `name` with its kind and tale before it.
func view(m: PlaceMoment, name: String, from: Vector3, to: Vector3, fov := 65.0) -> void:
	await _stands(m)
	await _shot(fov, from, to, out_dir.path_join("%s_t%d_%s.jpg" % [m.kind, m.told, name]))


func _shots(m: PlaceMoment, name: String) -> void:
	await _stands(m)
	var tall := PoiBody.tall_m(m.kind) if PoiBody.has_body(m.kind) else 5.0
	var r := maxf(m.half.length(), tall * 0.8)
	var mid3 := m.over(0.0, tall * 0.35, 0.0)
	await _shot(45.0, mid3 + (Vector3(0.6, 0.4, 1.0).normalized() * r * 1.9).rotated(Vector3.UP, m.yaw), mid3, name + "_whole.jpg")
	var ss := m.spots()
	var at_: Vector3 = ss[0]["at"] if not ss.is_empty() else lv.player_actor.global_position
	var back := Vector3(1.2, 0.0, 3.2).rotated(Vector3.UP, m.yaw)
	await _shot(65.0, at_ + back + Vector3(0, 1.75, 0), at_ + Vector3(0, 0.9, 0), name + "_eye.jpg")


## The hour in the sky, the body and the people grown.
func _stands(m: PlaceMoment) -> void:
	var h := ValleyPlaces.hour(lv)
	rig.set_hour(h, true)
	lv.world.overworld.set_night(rig.get_night_factor(), true)
	pl.bodies.tend([lv.player_actor.global_position] as Array[Vector3], h, ValleyPlaces.darkness(h))
	for i in 3000:                                   # what its moment changed on the body is grown on a worker: until that stands
		pl.bodies.tend([lv.player_actor.global_position] as Array[Vector3], h, ValleyPlaces.darkness(h))
		pl.moments.tick(lv, FRAME)
		(lv.ai_director as Rigs).rigs.begin_frame()
		await process_frame
		if i >= 40 and (pl.moments.built.has("p1") or pl.bodies.is_settled("p1")) and pl.bodies._busy.is_empty():
			break
		OS.delay_msec(4)


## The hour's light, and the people who stand there built; the moment's own time stands still.
func _shots_of_people(_m: PlaceMoment) -> void:
	var h := ValleyPlaces.hour(lv)
	rig.set_hour(h, true)
	lv.world.overworld.set_night(rig.get_night_factor(), true)
	for i in 60:
		(lv.ai_director as Rigs).rigs.begin_frame()
		await process_frame
		OS.delay_msec(4)


## One picture out of the middle of it, as it is just now; without `from` over the shoulder of whoever stands there, the way he looks.
func snap(m: PlaceMoment, file: String, from := Vector3.INF, to := Vector3.INF, fov := 65.0) -> void:
	await _shots_of_people(m)
	var l := m.looks()
	var eye := m.me() + Vector3(-l.x * 1.9, 2.1, -l.y * 1.9)
	await _shot(fov, from if from.is_finite() else eye, to if to.is_finite() else eye + Vector3(l.x * 5.0, -1.6, l.y * 5.0), file + ".jpg")


func _shot(fov: float, at: Vector3, to: Vector3, path: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(at, to, Vector3.UP)
	RenderingServer.render_loop_enabled = true
	for _f in 5:
		await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_jpg(path, 0.88)
	RenderingServer.render_loop_enabled = false
	print("SHOT ", path.get_file())
