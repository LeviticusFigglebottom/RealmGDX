extends SceneTree
## Lane creatures: frames of the animals as the game shows them, from the real Living Valley (seed 1). Run it with
## --fixed-fps 30, so that a strip's frames are a thirtieth of a second apart however long each takes to draw.
##   godot --path game --fixed-fps 30 --script res://tools/creatures/creature_frames.gd -- out=<dir> only=turn,gaits,feet,ride,herd,wolf,yard,pens,road,pack,barrow,draws,lie,root,dead,canopy

const KEYS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"crouch"]
const SIZE := Vector2i(960, 540)

var _out := ""
var _only: PackedStringArray = []
var _seed := 0                     # 0: the valley's own
var lv: LivingValley = null
var cam: Camera3D = null


var _height := ""


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a.begins_with("height="):        # the rider: short, average or tall
			_height = a.substr(7)
			var ap := HeroLook.default_appearance()
			ap["height"] = _height
			HeroLook.set_creator_for_slot(0, {"appearance": ap})
		elif a.begins_with("seed="):
			_seed = int(a.substr(5))
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, lv.world.ground_y_at(x, z), z)


func _stand(p: Vector3, yaw := 0.0) -> void:
	lv.world.teleport_player(lv.player_actor, _ground(p.x, p.z) + Vector3(0, 0.05, 0))
	lv.player_actor.face_yaw = yaw


func _look(at: Vector3, yaw: float, dist: float, up: float, fov := 45.0) -> void:
	cam.make_current()
	cam.fov = fov
	var p := at + Vector3(sin(yaw), 0.0, cos(yaw)) * dist
	p.y = maxf(at.y + up, lv.world.ground_y_at(p.x, p.z) + 0.35)
	cam.global_position = p
	cam.look_at(at)


## The yaw nearest `yaw` from which nothing (a tree, a wall, a cart) stands between the camera and `at`.
func _clear(at: Vector3, yaw: float, dist: float, up: float) -> float:
	var space := lv.get_world_3d().direct_space_state
	var trunks: Array[Vector3] = []
	for cells: Dictionary in (lv.world.overworld.get(&"_tree_hash") as Dictionary).values():
		for list: Array in cells.values():
			for xf: Transform3D in list:
				if xf.origin.distance_to(at) < dist + 6.0:
					trunks.append(xf.origin)
	for i in 24:
		var y := yaw + 0.13 * ((i + 1) >> 1) * (1 if i & 1 else -1)
		var p := at + Vector3(sin(y), 0.0, cos(y)) * dist
		p.y = maxf(at.y + up, lv.world.ground_y_at(p.x, p.z) + 0.35)
		var ok := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, at.lerp(p, 0.4), 1)).is_empty()
		for t in trunks:
			var q := Geometry3D.get_closest_point_to_segment(Vector3(t.x, 0, t.z), Vector3(p.x, 0, p.z), Vector3(at.x, 0, at.z))
			if Vector2(q.x - t.x, q.z - t.z).length() < 1.3:
				ok = false
				break
		if ok:
			return y
	return yaw


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))


func _keys(down: Array) -> void:
	for k in KEYS:
		if InputMap.has_action(k):
			if k in down:
				Input.action_press(k)
			else:
				Input.action_release(k)


func _wants(s: String) -> bool:
	return _only.is_empty() or s in _only


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(SIZE)
	root.size = SIZE
	var tmp := OS.get_user_data_dir().path_join("creature_frames_valley")
	DirAccess.make_dir_recursive_absolute(tmp)
	DirAccess.make_dir_recursive_absolute(_out)
	lv = (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	if _seed != 0:
		lv.valley_seed = _seed
	root.add_child(lv)
	await _frames(150)
	lv.session.weather_sim.weather_state = "clear"
	lv.session.weather_sim.precipitation_bps = 0
	lv.ai_director.set_hour(10.5)
	lv.atmosphere_rig.set_hour(10.5, true)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.far = 600.0
	lv.add_child(cam)
	cam.make_current()
	for part: String in ["turn", "gaits", "feet", "ride", "herd", "wolf", "yard", "pens", "road", "pack", "barrow", "draws", "lie", "root", "dead", "canopy", "swing", "change", "geton", "cloak"]:
		if _wants(part) and has_method("_" + part):
			print("-- %s" % part)
			await call(StringName("_" + part))
			_keys([])
	print("CREATURE_FRAMES done")
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	quit(0)


func _bramble() -> HorseBody:
	var vm := ValleyMounts.of(lv)
	if not vm.owns_horse(lv.local_slot):
		vm.grant_horse(lv.local_slot, "bramble", "earned")
		vm.saddle_horse(lv.local_slot, "bramble")
	return vm.body(lv.local_slot)


func _mount(hb: HorseBody) -> bool:
	_stand(hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
	await _frames(4)
	var r: Dictionary = ValleyMounts.of(lv).mount(lv.local_slot, "bramble")
	print("mount %s" % str(r))
	return bool(r.get("ok", false))


## Bramble with her rider in the square, from eight sides.
func _turn() -> void:
	var hb := _bramble()
	hb.place(_ground(0.0, 14.0), 0.6)
	await _mount(hb)
	await _frames(50)
	var at := hb.global_position + Vector3(0, 1.25, 0)
	for i in 8:
		_look(at, hb.heading + TAU * float(i) / 8.0, 5.0, 0.55, 45.0)
		await _frames(3)
		await _shot("turn_%d" % i)
	_look(at + Vector3(0, 0.35, 0) + hb.forward() * 0.5, hb.heading + 0.75, 2.9, 0.35, 45.0)
	await _frames(3)
	await _shot("turn_close")
	_look(at + Vector3(0, -0.1, 0), hb.heading + PI * 0.5, 2.0, 0.1, 45.0)
	await _frames(3)
	await _shot("turn_tack")
	ValleyMounts.of(lv).dismount(lv.local_slot, true)      # on foot for whatever part comes next
	await _frames(10)


## Every gait, ridden with the real keys along the south road, from a camera that keeps beside her.
func _gaits() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	for g: Array in [["walk", [&"move_forward", &"crouch"], 1.6], ["trot", [&"move_forward"], 4.2], ["canter", [&"move_forward", &"sprint"], 6.6], ["gallop", [&"move_forward", &"sprint"], 10.0], ["rein_back", [&"move_back"], -1.0], ["turn", [&"move_right"], 0.0]]:
		if vm.is_mounted(lv.local_slot):
			vm.dismount(lv.local_slot, true)
		hb.stamina = 100.0
		hb.place(_ground(0.0, 14.0) if String(g[0]) == "turn" else _ground(4.0, 24.0), 0.6 if String(g[0]) == "turn" else 0.0)
		await _mount(hb)
		_keys(g[1])
		var want := float(g[2])
		for i in 200:
			lv.player_ctrl.cam_yaw = hb.heading + PI
			await process_frame
			if (want > 0.0 and String(hb.gait) == String(g[0]) and i > 20) or (want <= 0.0 and i > 24):
				break
		await _frames(6)
		print("%s: gait %s speed %.2f at %s" % [g[0], hb.gait, hb.speed, hb.global_position])
		for i in 8:
			lv.player_ctrl.cam_yaw = hb.heading + PI
			_look(hb.global_position + Vector3(0, 1.2, 0), hb.heading + PI * 0.5 - 0.25, 5.4, 0.3, 45.0)
			await process_frame
			await _shot("gait_%s_%d" % [g[0], i])
			for _k in (2 if String(g[0]) in ["walk", "rein_back", "turn"] else 1):
				lv.player_ctrl.cam_yaw = hb.heading + PI
				await process_frame
	_keys([])
	vm.dismount(lv.local_slot, true)
	await _frames(20)
	# At her ease, and called.
	hb.place(_ground(2.0, 16.0), 0.4)
	_stand(_ground(9.0, 20.0))
	for c: String in ["graze", "rest", "nuzzle", "shake", "neigh"]:
		hb._idle_clip = c
		hb._idle_left = 60.0
		hb.rig.play(c, 0.1, -1.0, true)
		await _frames(14 if c in ["shake", "neigh", "nuzzle"] else 45)
		_look(hb.global_position + Vector3(0, 1.1, 0), hb.heading + 0.9, 4.6, 0.5, 45.0)
		await _shot("ease_" + c)


func _herd() -> void:
	var w := lv.ai_director.wildlife
	var seen := {}
	for a in w.animals:
		if a.species != "deer" or seen.has(a.herd) or seen.size() >= 5:
			continue
		seen[a.herd] = true
		_stand(Vector3(a.home.x + 14.0, 0, a.home.y))
		await _frames(20)
		for k in 3:
			var da := _ground(a.pos.x, a.pos.y) + Vector3(0, 0.7, 0)
			_look(da, _clear(da, 1.1 + 2.1 * k, 8.5, 1.3), 8.5, 1.3, 45.0)
			await _frames(2)
			await _shot("deer_%d_%d" % [seen.size(), k])
	for sp: String in ["deer", "boar", "fox", "rabbit", "crow", "birds"]:
		var a := w.nearest(sp, Vector3(120, 0, -60))
		if a == null:
			continue
		var r: float = w.flee_radius(sp, "sneak")
		var home := a.home
		_stand(Vector3(home.x + r * 1.7 + 4.0, 0, home.y))
		await _frames(40)
		var c := Vector2.ZERO
		var n := 0
		for o in w.animals:
			if o.herd == a.herd:
				c += o.pos
				n += 1
		c /= maxf(1.0, n)
		var big := sp in ["deer", "boar"]
		var ca := _ground(c.x, c.y) + Vector3(0, 0.6 if big else 0.2, 0)
		_look(ca, _clear(ca, 1.2, 10.0 if big else 4.2, 1.6), 10.0 if big else 4.2, 1.6 if big else 0.7, 42.0)
		await _frames(2)
		await _shot("herd_" + sp)
		if sp in ["deer", "rabbit", "crow"]:
			w.notify_arrow_impact(_ground(a.pos.x + 1.5, a.pos.y))
			await _frames(6)
			for i in 6:
				_look(_ground(a.pos.x, a.pos.y) + Vector3(0, a.lift + (0.7 if big else 0.15), 0), a.yaw + PI * 0.5, 5.5 if big else 2.6, 0.5, 42.0)
				await process_frame
				await _shot("bolt_%s_%d" % [sp, i])
				await process_frame


## The pack from the howl to the lunge, the player standing still with his back to nothing.
func _wolf() -> void:
	var c: Variant = lv.ai_director.combat
	var wolves: Array = c._wolves
	var w0: Dictionary = wolves[0]
	var den: Vector3 = w0["home_pos"]
	_stand(den + Vector3(9, 0, 9), -PI * 0.75)
	await _frames(10)
	var seen := {}
	var shots := 0
	for i in 900:
		await process_frame
		var pp := lv.player_actor.global_position
		for w: Dictionary in wolves:
			var st := String(w["state"])
			if st == "howl" and not seen.has("howl") and float(w["state_t"]) > 0.6 and String(w["role"]) == "alpha":
				seen["howl"] = true
				var ha := (w["pos"] as Vector3) + Vector3(0, 0.8, 0)
				_look(ha, _clear(ha, float(w["yaw"]) + 1.0, 3.6, 0.6), 3.6, 0.6, 45.0)
				await process_frame
				await _shot("wolf_howl")
			elif st == "circle" and i > 60 and int(seen.get("circle", 0)) < 3 and (i % 20) == 0:
				seen["circle"] = int(seen.get("circle", 0)) + 1
				_look(pp + Vector3(0, 0.7, 0), _clear(pp + Vector3(0, 0.7, 0), 1.6 * float(seen["circle"]), 7.0, 2.2), 7.0, 2.2, 50.0)
				await process_frame
				await _shot("wolf_circle_%d" % int(seen["circle"]))
			elif st == "windup" and shots < 2:
				var mid := (w["pos"] as Vector3).lerp(pp, 0.45) + Vector3(0, 0.6, 0)
				var from := _clear(mid, float(w["yaw"]) + PI * (0.5 if shots == 0 else -0.5), 4.4, 0.9)
				for k in 18:
					_look(mid, from, 4.4, 0.9, 45.0)
					await process_frame
					await _shot("wolf_attack%d_%02d_%s" % [shots, k, String(w["state"])])
					await process_frame
				shots += 1
		if shots >= 2:
			break
	print("wolf: seen %s attacks %d" % [str(seen), shots])


func _yard() -> void:
	var y := lv.ai_director.yard
	for want: Array in [["cow", 9.0, 2.0], ["sheep", 6.5, 1.5], ["goat", 4.5, 1.0], ["pig", 5.0, 1.2], ["hen", 3.2, 0.8], ["cockerel", 2.6, 0.5], ["dog", 3.4, 0.7], ["cat", 2.4, 0.5]]:
		for b: YardAnimals.Beast in y.beasts:
			if b.species != String(want[0]):
				continue
			var away := (b.home - Vector2.ZERO).normalized() if b.home.length() > 1.0 else Vector2.RIGHT
			_stand(Vector3(b.home.x - away.x * 6.0, 0, b.home.y - away.y * 6.0))
			await _frames(45)
			var ba := _ground(b.pos.x, b.pos.y) + Vector3(0, 0.6 if b.species == "cow" else 0.25, 0)
			_look(ba, _clear(ba, b.yaw + (0.45 if b.species == "sheep" else 0.9), float(want[1]) * 0.75, float(want[2])), float(want[1]) * 0.75, float(want[2]), 45.0)
			await _frames(2)
			await _shot("yard_" + b.species)
			if b.species == "dog":
				_stand(Vector3(b.pos.x + 4.0, 0, b.pos.y + 1.0))
				await _frames(130)
				print("dog: mode %d greetings %d" % [b.mode, y.greetings])
				_look(_ground(b.pos.x, b.pos.y) + Vector3(0, 0.7, 0), b.yaw + 1.4, 4.2, 0.6, 45.0)
				await _shot("yard_dog_greets")
			break
	print("yard %s" % str(y.counts))


func _road() -> void:
	var t := lv.ai_director.traffic
	for g: RoadTraffic.Group in t.groups:
		if g.mules <= 0 or not g.moving:
			continue
		var kind := "wagon" if g.wagon else ("cart" if g.is_cart else "pack")
		if FileAccess.file_exists(_out.path_join("road_%s.png" % kind)):
			continue
		var side := Vector3(cos(g.yaw), 0.0, -sin(g.yaw)) * 12.0
		_stand(g.pos + side)
		await _frames(70)
		_stand(g.pos + side)
		await _frames(20)
		_look(g.pos + Vector3(0, 1.0, 0) - Vector3(sin(g.yaw), 0, cos(g.yaw)) * 1.2, g.yaw + 1.1, 7.0, 1.2, 45.0)
		await _frames(2)
		await _shot("road_" + kind)


## The rider's feet in the irons from both sides, at the halt and each gait at two moments of the stride; then the
## hooves' dust on the road at the gallop, from beside and behind.
func _feet() -> void:
	var hb := _bramble()
	var vm := ValleyMounts.of(lv)
	if not vm.is_mounted(lv.local_slot):
		await _mount(hb)
	for g: Array in [["halt", []], ["walk", [&"move_forward", &"crouch"]], ["trot", [&"move_forward"]], ["gallop", [&"move_forward", &"sprint"]]]:
		hb.stamina = 100.0
		hb.place(_ground(4.0, 24.0), 0.0)
		_keys(g[1])
		for i in 220:
			lv.player_ctrl.cam_yaw = hb.heading + PI
			await process_frame
			if i > 30 and String(hb.gait) == String(g[0]):
				break
		await _frames(8)
		for side: int in [1, -1]:
			for k in 2:
				for _w in 7:
					lv.player_ctrl.cam_yaw = hb.heading + PI
					await process_frame
				var tread := hb.rig.global_transform * hb.rig.point("stirrup_l" if side > 0 else "stirrup_r")
				_look(tread + Vector3(0, 0.12, 0), hb.heading + (PI * 0.5 - 0.35) * side, 1.15, 0.12, 45.0)
				await _shot("feet_%s_%s_%d" % [g[0], "left" if side > 0 else "right", k])
		print("feet %s: gait %s" % [g[0], hb.gait])
		if String(g[0]) == "gallop":
			for k in 6:
				lv.player_ctrl.cam_yaw = hb.heading + PI
				hb.stamina = 100.0
				await _frames(3)
				_look(hb.global_position + Vector3(0, 0.5, 0) - hb.forward() * 1.2, hb.heading + (PI * 0.5 if k < 3 else PI - 0.35), 4.2, 0.5, 50.0)
				await _shot("dust_%d" % k)
	_keys([])
	vm.dismount(lv.local_slot, true)
	await _frames(20)


## The rider's seat and his stirrup leathers at walk, trot and gallop: from his left side and from behind, the lens
## going with them, at three moments of the stride (ride_<gait>_<left|right|behind>_<k>).
func _ride() -> void:
	var hb := _bramble()
	var vm := ValleyMounts.of(lv)
	if not vm.is_mounted(lv.local_slot):
		hb.place(_ground(4.0, 24.0), 0.0)
		await _mount(hb)
	for g: Array in [["walk", [&"move_forward", &"crouch"]], ["trot", [&"move_forward"]], ["gallop", [&"move_forward", &"sprint"]]]:
		hb.stamina = 100.0
		hb.place(_ground(4.0, 24.0), 0.0)
		_keys(g[1])
		for i in 220:
			lv.player_ctrl.cam_yaw = hb.heading + PI
			await process_frame
			if i > 30 and String(hb.gait) == String(g[0]):
				break
		await _frames(10)
		for view: String in ["left", "right", "behind"]:
			for k in 3:
				for _w in (4 if k > 0 else 1):
					lv.player_ctrl.cam_yaw = hb.heading + PI
					hb.stamina = 100.0
					await process_frame
				var at := hb.global_position + Vector3(0, 1.45, 0)
				var yaw := hb.heading + ({"left": PI * 0.5, "right": -PI * 0.5}.get(view, PI) as float)
				_look(at, yaw, 4.2 if view != "behind" else 3.8, 0.1 if view != "behind" else 0.35, 45.0)
				await _shot("ride_%s_%s_%d" % [g[0], view, k])
				if view == "behind":
					_ride_measure("%s_%d" % [g[0], k], hb)
		# The irons up close from behind, at their own height.
		await process_frame
		for side: float in [-1.0, 1.0]:      # three-quarter from behind each side, level with the irons, past the rump
			var foot := hb.rider.rig.bones.get(StringName("foot_" + ("l" if side > 0.0 else "r"))) as Node3D if hb.rider != null and hb.rider.rig != null else null
			var at2 := foot.global_position if foot != null else hb.global_position + Vector3(0, 1.4, 0)
			var out := at2 - hb.global_position
			out.y = 0.0
			var fw := Vector3(sin(hb.heading), 0.0, cos(hb.heading))
			out = (out - fw * out.dot(fw)).normalized()
			var dir2 := (out - fw * 1.2).normalized()
			_look(at2, atan2(dir2.x, dir2.z), 1.6, 0.1, 45.0)
			await _shot("ride_%s_irons_%s" % [g[0], "l" if side > 0.0 else "r"])
		print("ride %s: gait %s" % [g[0], hb.gait])
	_keys([])
	vm.dismount(lv.local_slot, true)
	await _frames(20)


## Where the irons hang against the rider's boots, in her frame (voxels; x to her left, y up from her hooves' plane):
## the boot's sole (the ball of his foot), the iron's tread, and the leather's foot on the saddle.
func _ride_measure(tag: String, hb: HorseBody) -> void:
	if hb.rider == null or hb.rider.rig == null:
		return
	var inv := hb.rig.global_transform.affine_inverse()
	var line := "ride_measure %s:" % tag
	for sd: String in ["l", "r"]:
		var f := hb.rider.rig.bones.get(StringName("foot_" + sd)) as Node3D
		var kn := hb.rider.rig.bones.get(StringName("lower_leg_" + sd)) as Node3D
		if f == null:
			continue
		var ball := inv * (f.global_transform * hb._ball_of(sd)) / HorseBody.S
		var iron := hb.rig.point("stirrup_" + sd) / HorseBody.S
		var top := hb.rig.point("leather_" + sd) / HorseBody.S
		var knee := (inv * kn.global_position / HorseBody.S) if kn != null else Vector3.ZERO
		line += " %s: sole %s iron %s (off %s) leather top %s knee %s;" % [sd, str(ball.snapped(Vector3.ONE * 0.1)),
			str(iron.snapped(Vector3.ONE * 0.1)), str((iron - ball).snapped(Vector3.ONE * 0.1)), str(top.snapped(Vector3.ONE * 0.1)),
			str(knee.snapped(Vector3.ONE * 0.1))]
	print(line)


## A mule train on the road, from three sides and a step apart. Which groups walk is the world seed's: if this one has
## no train it says so (try seed=N).
func _pack() -> void:
	var t := lv.ai_director.traffic
	for hour: float in [10.5, 8.5, 12.5, 14.5, 16.0, 9.5, 11.5]:
		lv.ai_director.set_hour(hour)
		await _frames(3)
		for g: RoadTraffic.Group in t.groups:
			if g.mules <= 0 or g.is_cart or not g.moving:
				continue
			print("pack: hour %.1f, %s, %d mules, %d people" % [hour, g.type, g.mules, g.people])
			for k in 4:
				var fwd := Vector3(sin(g.yaw), 0.0, cos(g.yaw))
				_stand(g.pos + Vector3(fwd.z, 0.0, -fwd.x) * 14.0)
				await _frames(30 if k == 0 else 4)
				fwd = Vector3(sin(g.yaw), 0.0, cos(g.yaw))
				var at := g.pos - fwd * 2.4 + Vector3(0, 0.9, 0)
				_look(at, _clear(at, g.yaw + [1.3, 0.5, 2.4, -1.3][k], 4.6, 0.7), 4.6, 0.7, 45.0)
				await _frames(2)
				await _shot("pack_%d" % k)
			return
	var kinds := {}
	for g: RoadTraffic.Group in t.groups:
		kinds[g.type] = int(kinds.get(g.type, 0)) + 1
	print("pack: no mule train in this valley: ", kinds)


## Every pen and its stock: from a hero's eye outside the gate side, and from above.
func _pens() -> void:
	var pn := lv.ai_director.yard.pens
	if pn == null:
		return
	lv.ai_director.set_hour(10.5)
	for id: String in pn.pens:
		var c: Vector2 = pn.pens[id]["centre"]
		var h: Vector2 = pn.pens[id]["half"]
		var at := _ground(c.x, c.y)
		_stand(at + Vector3(h.x + 4.0, 0.0, h.y + 4.0))
		await _frames(20)
		_look(at + Vector3(0, 0.8, 0), _clear(at + Vector3(0, 0.8, 0), 0.7, h.length() + 5.0, 1.2), h.length() + 5.0, 1.2, 60.0)
		await _frames(2)
		await _shot("pen_%s_eye" % id)
		_look(at, 0.4, h.length() + 4.0, h.length() + 4.0, 60.0)
		await _frames(2)
		await _shot("pen_%s_above" % id)


## The barrow spider: watching, rearing (its tell), striking, dead; with a lamp, for the barrow is dark.
func _barrow() -> void:
	lv.action_toggle_dungeon()
	await _frames(30)
	var best: DungeonBestiary = lv.world.dungeon_bestiary
	var sp: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if String(rec.species) == "giant_spider":
			sp = rec
	if sp.is_empty():
		return
	sp.lurk = false
	var at := best.cell_to_world(sp.cell)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.86, 0.66)
	lamp.light_energy = 2.2
	lamp.omni_range = 9.0
	lv.add_child(lamp)
	lv.player_actor.global_position = at + Vector3(0.0, 0.05, 6.0)
	for k in 4:
		var yaw := float(sp.yaw) + 0.7 + TAU * float(k) / 4.0
		lamp.global_position = at + Vector3(sin(yaw), 0.0, cos(yaw)) * 1.8 + Vector3(0, 1.9, 0)
		cam.make_current()
		cam.fov = 45.0
		cam.global_position = at + Vector3(sin(yaw), 0.0, cos(yaw)) * 2.6 + Vector3(0, 1.0, 0)
		cam.look_at(at + Vector3(0, 0.35, 0))
		await _frames(2)
		await _shot("barrow_stand_%d" % k)
	var yaw2 := float(sp.yaw) + 0.9
	for act: String in ["rear", "strike", "dead"]:
		for i in 4:
			sp.hold_t = best._cur_windup(sp) * (1.0 - float(i + 1) / 4.0) + 0.001 if act == "rear" else 0.0
			sp.attack_t = -1.0
			if act == "strike":                # the last of the wind-up is the drop; the blow lands between 1 and 2
				sp.hold_t = [0.10, 0.04, 0.0, 0.0][i]
				sp.attack_t = [-1.0, -1.0, 0.0, 0.2][i]
			if act == "dead":
				sp.alive = false
				sp.corpse_t = 0.25 * float(i)
			best._sync_visuals(0.12)
			at = best.cell_to_world(sp.cell)
			lamp.global_position = at + Vector3(sin(yaw2), 0.0, cos(yaw2)) * 1.8 + Vector3(0, 1.9, 0)
			cam.global_position = at + Vector3(sin(yaw2), 0.0, cos(yaw2)) * 2.6 + Vector3(0, 0.8, 0)
			cam.look_at(at + Vector3(0, 0.4, 0))
			await _shot("barrow_%s_%d" % [act, i])


## Draw calls from eye height, eight headings a place: with the tame animals and their pens, and with them hidden.
func _draws() -> void:
	var yard := lv.ai_director.yard
	for id: String in ["village_well", "harrows_paddock", "cow_field", "sheep_fold"]:
		var at: Vector3 = lv.world.get_landmarks()[id] if not yard.pens.pens.has(id) else Vector3.ZERO
		if yard.pens.pens.has(id):
			var pen: Dictionary = yard.pens.pens[id]
			at = Vector3((pen["centre"] as Vector2).x, 0.0, (pen["centre"] as Vector2).y + (pen["half"] as Vector2).y + 5.0)
		_stand(at)
		await _frames(40)
		var sum := [0, 0]
		var worst := [0, 0]
		for i in 8:
			var yaw := TAU * i / 8.0
			cam.global_position = _ground(at.x, at.z) + Vector3(0.0, 1.7, 0.0)
			cam.look_at(cam.global_position + Vector3(sin(yaw), -0.08, cos(yaw)))
			for k in 2:
				yard.visible = k == 0
				await _frames(4)
				var n := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				sum[k] += n
				worst[k] = maxi(worst[k], n)
		yard.visible = true
		print("draws %s: mean %.0f worst %d; without the stock and pens %.0f, %d" % [id, sum[0] / 8.0, worst[0], sum[1] / 8.0, worst[1]])


## A close look at one animal from two sides, low, so that where it meets the ground is seen.
func _on_ground(name: String, at: Vector3, yaw: float, dist: float) -> void:
	for k in 3:
		_look(at, _clear(at, yaw + [0.9, -2.2, PI * 0.5][k], dist, 0.25), dist, 0.25, 40.0)
		await _frames(3)
		await _shot("%s_%d" % [name, k])


## Night on the farm: the cows and the pigs lie down. On the grass, not in it.
func _lie() -> void:
	var y := lv.ai_director.yard
	lv.ai_director.set_hour(23.0)
	lv.atmosphere_rig.set_hour(11.0, true)             # the animals' clock says night; the light stays, to see them by
	for sp: String in ["cow", "pig", "sheep", "goat", "dog"]:
		var who: YardAnimals.Beast = null
		for b in y.beasts:
			if b.species == sp:
				who = b
				break
		if who == null:
			continue
		_stand(Vector3(who.pos.x + 9.0, 0.0, who.pos.y + 9.0))
		for _i in 1500:
			await process_frame
			if who.clip == String(who.habit.get("sleep", "")) and who.mode == YardAnimals.Mode.DO:
				break
		await _frames(110)
		print("lie %s: clip %s" % [sp, who.clip])
		await _on_ground("lie_" + sp, Vector3(who.pos.x, who.y + 0.3, who.pos.y), who.yaw, 3.2 if sp != "dog" else 2.2)
	lv.ai_director.set_hour(10.5)
	lv.atmosphere_rig.set_hour(10.5, true)


## A wild boar rooting: its snout on the ground.
func _root() -> void:
	var w := lv.ai_director.wildlife
	var a := w.nearest("boar", Vector3(120, 0, -60))
	if a == null:
		print("root: no boar")
		return
	_stand(Vector3(a.home.x + w.flee_radius("boar", "sneak") * 1.7 + 6.0, 0, a.home.y))
	for _i in 1800:
		await process_frame
		if WildlifeHerds.clip_of(a) == "root":
			break
	await _frames(20)
	print("root: clip %s" % WildlifeHerds.clip_of(a))
	await _on_ground("root_boar", Vector3(a.pos.x, a.y + 0.35, a.pos.y), a.yaw, 3.0)


## The dead poses the valley can show: a wolf of the pack and the stag (deer, boar and the farm's animals cannot die).
func _dead() -> void:
	var c: Variant = lv.ai_director.combat
	for kind: String in ["_wolves", "_stags"]:
		var list: Array = c.get(kind)
		if list.is_empty():
			continue
		var b: Dictionary = list[0]
		var p: Vector3 = b["pos"]
		_stand(p + Vector3(16.0, 0.0, 16.0))
		await _frames(30)
		b["alive"] = false
		b["corpse_t"] = 60.0                         # the fight leaves the body lying this long
		await _frames(70)
		p = b["pos"]
		print("dead %s at %s" % [kind, p])
		await _on_ground("dead" + kind, p + Vector3(0, 0.3, 0), float(b.get("yaw", 0.0)), 3.2 if kind == "_wolves" else 4.2)


## CanopyFade in the valley: a tree between the lens and the hero, and Bramble standing where a foe would. The crowns
## get the material the patch for VoxelOverworld gives them (the same edits, made here to a copy of the shader).
func _canopy() -> void:
	var ow: Object = lv.world.overworld
	var src := (load("res://shaders/voxel.gdshader") as Shader).code
	var a := "void vertex() {\n\tfloat sway = UV.x;"
	var b := "void fragment() {\n\tvec3 alb = COLOR.rgb * albedo_gain;"
	if not (src.contains(a) and src.contains(b)):
		print("canopy: voxel.gdshader has changed; the patch no longer fits")
		return
	src = src.replace(a, "#include \"res://shaders/canopy_cut.gdshaderinc\"\n\nvoid vertex() {\n\tcanopy_foot_y = canopy_foot(MODEL_MATRIX);\n\tfloat sway = UV.x;")
	src = src.replace(b, "void fragment() {\n\tif (canopy_cut_test(world_pos, FRAGCOORD.xy, CAMERA_POSITION_WORLD, IN_SHADOW_PASS)) {\n\t\tdiscard;\n\t}\n\tvec3 alb = COLOR.rgb * albedo_gain;")
	var sh := Shader.new()
	sh.code = src
	var mat := (ow.call(&"material") as ShaderMaterial).duplicate() as ShaderMaterial
	mat.shader = sh
	var given := 0
	for n: Node in (ow as Node).find_children("*", "MultiMeshInstance3D", true, false):
		var nm := String(n.name)
		if nm.contains("_far_"):
			continue
		for t: String in ["oak_a", "oak_b", "birch_a", "pine_a", "pine_b"]:
			if nm.begins_with(t + "_"):
				(n as MultiMeshInstance3D).material_override = mat
				given += 1
	# An oak in the deer wood with open ground behind it.
	var oak := Vector3.INF
	var want := Vector3(120, 0, -60)
	for cells: Dictionary in [(ow.get(&"_tree_hash") as Dictionary).get("oak_a", {})]:
		for list: Array in cells.values():
			for xf: Transform3D in list:
				if oak == Vector3.INF or xf.origin.distance_to(want) < oak.distance_to(want):
					oak = xf.origin
	if oak == Vector3.INF:
		print("canopy: no oak")
		return
	var hero := _ground(oak.x + 0.5, oak.z - 4.5)
	var foe := _ground(oak.x + 4.5, oak.z - 3.0)
	_stand(hero, 0.0)
	_bramble().place(foe, 1.2)
	await _frames(30)
	var fade := CanopyFade.new()
	var lens := oak + Vector3(0.0, 10.5, 8.0)
	var shots: Array[Image] = []
	for on: bool in [false, true]:
		fade.follow([mat], lv.player_actor.global_position, [foe], on, -1.0)
		cam.make_current()
		cam.fov = 50.0
		cam.global_position = lens
		cam.look_at(hero.lerp(foe, 0.4) + Vector3(0, 1.0, 0))
		await _frames(4)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(_out.path_join("canopy_%s.png" % ("cut" if on else "whole")))
		shots.append(img)
	var changed := 0
	for x in range(0, SIZE.x, 4):
		for yy in range(0, SIZE.y, 4):
			var d := shots[0].get_pixel(x, yy) - shots[1].get_pixel(x, yy)
			changed += 1 if absf(d.r) + absf(d.g) + absf(d.b) > 0.08 else 0
	fade.follow([mat], lv.player_actor.global_position, [foe], false, -1.0)
	print("canopy: %d tree batches given the material, oak at %s, %.1f %% of the picture changes with the cut (cut %.0f, foes %d)" % [given, oak, 100.0 * changed / (SIZE.x / 4 * SIZE.y / 4), fade.cut, fade.foes.size()])
