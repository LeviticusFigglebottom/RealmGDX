extends SceneTree
## A shot beside a beast is meant for the beast's distance, not for the sky behind it (ShotDepth). In the living valley, with
## his own attack button; the deer is one of the valley's own, stood, or run, where the test wants it.
##   ND1 the crosshair just over the back of a deer that stands: it passes just over the back
##   ND2 it runs across, ND3 it runs away: the crosshair laid where it will be hits it
##   ND4 as the crosshair goes from beside it out into the open the shot follows without a leap, and ends as it always was
##   ND5 the crosshair on a far deer past a near one: at the far one; of two, the one nearest the crosshair counts
##   ND6 behind a wall it does not count, before one it does, and nobody who is no beast or foe does
##   ND8 whoever answers for a beast an arrow meets (projectile_sweep) names it among the marks (shot_marks) too
##   ND9 the price: what stands far behind, close beside a beast, is struck lower than the crosshair by the arrow's own fall
##   ND10 a townsman beside the line has no say
##   ND7 planted: the old rule passes far over, and misses what runs; a zone with a hard edge leaps
##   godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_near_miss.gd

const OVER := 0.35             # the crosshair stands this far over the back
const UPPER := -0.2           # ... and here when it is to be hit: in the upper part of the body, where the sky begins close over it
const HALF := 0.5              # the most a near miss may pass over it
const LEAP := 0.7              # degrees the shot may rise for a tenth of a degree of the crosshair

var lv: LivingValley
var a: RigActor
var hunt: ValleyHunt
var deer: WildlifeHerds.Animal
var tall := 1.25
var ahead := Vector3.FORWARD
var stand := Vector3.ZERO
var fails := 0
var checks := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	checks += 1
	fails += int(not ok)
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])


func _middle(at: Vector3) -> Vector3:
	return at + Vector3(0.0, tall * 0.5, 0.0)


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, lv.world.ground_y_at(p.x, p.z), p.z)


func _put(d: WildlifeHerds.Animal, at: Vector3) -> void:
	hunt.hp.erase(d.id)                      # (one hit a moment ago bleeds, and fell in the middle of the next row)
	d.pos = Vector2(at.x, at.z)
	d.y = at.y
	d.lift = 0.0
	d.state = WildlifeHerds.GRAZE
	d.t = 0.0
	d.walk_to = Vector2.INF


## Turns the crosshair toward `to`; the lens goes round him with it, so it takes a few frames.
func _look(to: Vector3) -> void:
	var ray := lv._player_aim_ray()
	var f: Vector3 = (ray["forward"] as Vector3).normalized()
	var w := (to - (ray["origin"] as Vector3)).normalized()
	lv.player_ctrl.cam_yaw += wrapf(atan2(-w.x, -w.z) - atan2(-f.x, -f.z), -PI, PI)
	lv.player_ctrl.cam_pitch += asin(w.y) - asin(f.y)


## Draws with the button, the crosshair kept `over` its back or where the running beast will be; looses; follows the shot.
## `run`: its way (m/s), it comes by `at` as the button goes up. {over, hit, sent, behind}
func _shoot(at: Vector3, run: Vector3, over: float, frames := 80) -> Dictionary:
	var out := {"over": INF, "beside": INF, "hit": false, "sent": Vector3.ZERO, "last": Vector3.INF}
	a.vitals.reset()
	hunt.hp.clear()
	hunt.last_hit = {}
	lv.last_projectile_fired = {}
	var speed := 50.0
	Input.action_press(&"attack")
	for i in frames + 200:
		var now := _ground(at + run * ((i - frames) / 60.0))
		_put(deer, now)
		if i <= frames + (12 if Throwing.model(lv._equipped_world_weapon) == "" else 0) and lv.last_projectile_fired.is_empty():
			var held := lv._shot_in_hand(true, "recurve_bow" if Throwing.model(lv._equipped_world_weapon) == "" else "")
			speed = float(held.get("speed", speed))
			var chest := a.global_position + Vector3.UP * 1.3
			var then := now
			for k in 4:
				then = _ground(now + run * (then.distance_to(chest) / speed))
			_look(then + Vector3.UP * (tall + over))
		if i == frames:
			Input.action_release(&"attack")
		var p: Variant = lv.last_projectile_fired.get("projectile")
		var was := (p as Node3D).global_position if is_instance_valid(p) else Vector3.INF
		await physics_frame
		await process_frame
		p = lv.last_projectile_fired.get("projectile")
		if out.sent == Vector3.ZERO and lv.last_projectile_fired.has("velocity"):
			out.sent = lv.last_projectile_fired["velocity"]
		if hunt.last_hit.get("id", -1) == deer.id or not hunt.herds().animals.has(deer):
			out.hit = true
			break
		if was != Vector3.INF and is_instance_valid(p):
			var is_at := (p as Node3D).global_position
			out.last = is_at
			var way := Vector3(is_at.x - was.x, 0.0, is_at.z - was.z)
			var to_go := (now - was) * Vector3(1, 0, 1)
			if way.length() > 0.01 and to_go.dot(way.normalized()) >= 0.0 and to_go.dot(way.normalized()) <= way.length():
				var q := was.lerp(is_at, to_go.dot(way.normalized()) / way.length())
				out.over = q.y - (now.y + tall)
				out.beside = Vector2(q.x - now.x, q.z - now.z).length()
				break
		elif was != Vector3.INF:
			break                                    # it came down before the beast
	Input.action_release(&"attack")
	for i in 40:
		await physics_frame
	if out.hit and not hunt.herds().animals.has(deer):
		await _another()
	return out


func _another() -> void:
	deer = null
	for d: WildlifeHerds.Animal in hunt.herds().animals:
		if d.species == "deer":
			deer = d
			return


## A place, and a way to look, where a deer 24 m off stands before the sky and the ground runs on to both sides. Trunks far from
## him have no bodies yet, so he is set down there and it is asked again, from both lenses: of 25 spots the one with the fewest trunks beside the deer is taken.
func _find() -> bool:
	var from := a.global_position
	var tries := 0
	var least := 999
	for ring in 9:
		for k in 24:
			var p := _ground(from + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 24.0) * (60.0 + ring * 25.0))
			if not lv.world.is_walkable(p):
				continue
			var there := false
			for t in 12:
				var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * t / 12.0)
				if not _sky(p, way):
					continue
				if not there:
					there = true
					tries += 1
					lv.world.teleport_player(a, p + Vector3.UP * 0.2)
					for i in 60:
						await physics_frame
				var n := _trunks(p, way) if _sky(p, way) else 999
				if n < least:
					least = n
					stand = p
					ahead = way
			if least == 0 or tries >= 25:
				break
		if least == 0 or tries >= 25:
			break
	print("  the place: %s, looking %s, %d trunks, %d tried" % [stand, ahead, least, tries])
	return least < 999


## How many looks of ND4's sweep of ten degrees meet a trunk on the side that has fewer, from his eye and from the lens behind his
## shoulder; 999 where the far deer of ND5 is not seen past the near one.
func _trunks(p: Vector3, way: Vector3) -> int:
	var side := way.cross(Vector3.UP)
	var far := _ground(p + way * 38.0 + side * 2.4)
	var met := [0, 0]
	for lens: Vector3 in [p + Vector3.UP * 1.62, p + Vector3.UP * 1.9 - way * 2.6 + side * 0.6]:
		if not _clear(lens, far + Vector3.UP * 0.6) or not _clear(lens, far + Vector3.UP * (tall + 0.2)):
			return 999
		for near: float in [12.0, 24.0]:
			var line := (_ground(p + way * near) + Vector3.UP * (tall + 0.15) - lens).normalized()
			for k in 42:
				var d := line.rotated(Vector3.UP, deg_to_rad(0.5 * (k % 21)) * (1.0 if k < 21 else -1.0))
				met[int(k >= 21)] += int(not a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(lens, lens + d * 118.0,
					AimSolver.AIM_MASK, lv._player_shot_exclude())).is_empty())
	return mini(met[0], met[1])


func _sky(p: Vector3, way: Vector3) -> bool:
	var eye := p + Vector3.UP * 1.62
	var side := way.cross(Vector3.UP)
	for s: float in [-7.0, 0.0, 7.0]:
		var there := _ground(p + way * 24.0 + side * s)
		if not _clear(eye, there + Vector3.UP * 0.6) or absf(there.y - p.y) > 5.0:
			return false
		var line := there + Vector3.UP * (tall + OVER) - eye
		if not _clear(eye, eye + line.normalized() * 118.0) or not _clear(eye + side * 1.2, eye + side * 1.2 + line.normalized() * 118.0):
			return false
	return _clear(eye, _ground(p + way * 40.0) + Vector3.UP * 0.7)


func _clear(from: Vector3, to: Vector3) -> bool:
	# (the ground by its height, further off than the colliders stand)
	var n := int(from.distance_to(to) / 2.0)
	for i in range(1, n):
		var q := from.lerp(to, float(i) / n)
		if q.y < lv.world.ground_y_at(q.x, q.z) + 0.1:
			return false
	return a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, AimSolver.AIM_MASK, lv._player_shot_exclude())).is_empty()


## How the shot would leave now, in degrees over the crosshair's line.
func _rise(speed := 50.0) -> float:
	var s := lv._solve_shot(speed, RangedArrowProjectile.GRAVITY, 0.55, false)
	return rad_to_deg(asin((s["velocity"] as Vector3).normalized().y) - asin((s["look"] as Vector3).y))


func _hold(base: String) -> void:
	lv.action_equip_weapon_in_slot(1, base, "steel")
	lv.action_select_weapon_slot(1)
	for i in 50:
		await physics_frame


## The largest leap of the shot as the crosshair goes from over its back out to the side; [leap, first, last, where, steps
## not counted]. Where the shot leaps without the rule too (a trunk comes under the crosshair), that is the trunk's.
func _sweep(at: Vector3) -> Array:
	var most := 0.0
	var first := 0.0
	var was := INF
	var was_bare := INF
	var at_deg := 0.0
	var trunks := 0
	var rule := ShotDepth.by_the_beast
	_look(at + Vector3.UP * (tall + 0.15))
	await physics_frame
	var yaw := lv.player_ctrl.cam_yaw
	# to the side where fewer trunks stand far behind
	var stands := [0, 0]
	for k in 2:
		var old := INF
		ShotDepth.by_the_beast = false
		for i in 100:
			_put(deer, at)
			lv.player_ctrl.cam_yaw = yaw + deg_to_rad(0.1 * i) * (1.0 if k == 0 else -1.0)
			await physics_frame
			await process_frame
			var b := _rise()
			stands[k] += int(old != INF and absf(b - old) > LEAP)
			old = b
		ShotDepth.by_the_beast = rule
	var to := 1.0 if stands[0] <= stands[1] else -1.0
	lv.player_ctrl.cam_yaw = yaw
	for i in 10:
		await physics_frame
	for i in 100:
		_put(deer, at)
		lv.player_ctrl.cam_yaw = yaw + deg_to_rad(0.1 * i) * to
		await physics_frame
		await process_frame
		var r := _rise()
		ShotDepth.by_the_beast = false
		var bare := _rise()
		ShotDepth.by_the_beast = rule
		if was == INF:
			first = r
		elif absf(bare - was_bare) > LEAP and 0.1 * i > ShotDepth.FULL_DEG:       # (close to the beast what stands behind has no say)
			trunks += 1
		elif absf(r - was) > most:
			most = absf(r - was)
			at_deg = 0.1 * i
		was = r
		was_bare = bare
	if not hunt.herds().animals.has(deer):
		most = INF
	return [most, first, was, at_deg, trunks]


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("near_miss")
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	a = lv.player_actor
	for i in 30:
		await physics_frame
	lv.set_live_weather("clear")
	lv.session.weather_sim.wind_speed_dkts = 0
	lv.session.weather_sim._recompute_wind_vector()
	hunt = ValleyLand.of(lv).hunt
	await _another()
	if deer == null or not await _find():
		_ok("ND0", false, "a deer (%s) and a place where one stands before the sky" % [deer != null])
		_end()
		return
	tall = float(ValleyHunt.kind("deer")["tall"])
	# the others are elsewhere
	for d: WildlifeHerds.Animal in hunt.herds().animals.duplicate():
		if d != deer and d.pos.distance_to(Vector2(stand.x, stand.z)) < 120.0 and d.species != "deer":
			hunt.herds().animals.erase(d)
	lv.world.teleport_player(a, stand + Vector3.UP * 0.2)
	for i in 60:
		await physics_frame
	var side := ahead.cross(Vector3.UP)
	var at := _ground(stand + ahead * 24.0)
	for view: StringName in [&"fp", &"tp"]:
		lv.player_ctrl.set_view(view)
		await _hold("wpn.ranged.longbow")
		_put(deer, at)
		_look(at + Vector3.UP * (tall + OVER))
		for i in 10:
			await physics_frame
		_look(at + Vector3.UP * (tall + OVER))
		var ray := lv._player_aim_ray()
		var bg := AimSolver.aim_point(a.get_world_3d().direct_space_state, ray["origin"], ray["forward"], lv._player_shot_exclude())
		_ok("ND0", float(bg["distance"]) > 60.0, "%s: over the back of a deer at 24 m the crosshair rests on what is %.0f m off" % [view, bg["distance"]])
		var r := await _shoot(at, Vector3.ZERO, OVER)
		_ok("ND1", not r.hit and float(r.over) > 0.0 and float(r.over) <= HALF, "%s: the crosshair %.2f m over its back, the arrow passes %.2f m over it" % [view, OVER, r.over])
		r = await _shoot(at, side * 12.0, UPPER)
		_ok("ND2", r.hit, "%s: it runs across at 12 m/s, the crosshair where it will be: hit (else %.2f m over, %.2f beside)" % [view, r.over, r.beside])
		r = await _shoot(at, (ahead * 0.96 + side * 0.28) * 10.0, UPPER)
		_ok("ND3", r.hit, "%s: it runs away at 10 m/s: hit (else %.2f m over, %.2f beside)" % [view, r.over, r.beside])
		var close := _ground(stand + ahead * 12.0)
		r = await _shoot(close, Vector3.ZERO, OVER)
		_ok("ND1", not r.hit and float(r.over) > 0.0 and float(r.over) <= HALF, "%s: at 12 m it passes %.2f m over its back" % [view, r.over])
		r = await _shoot(close, side * 12.0, UPPER)
		_ok("ND2", r.hit, "%s: at 12 m it runs across at 12 m/s: hit (else %.2f m over, %.2f beside)" % [view, r.over, r.beside])
		r = await _shoot(close, (ahead * 0.96 + side * 0.28) * 10.0, UPPER)
		_ok("ND3", r.hit, "%s: at 12 m it runs away at 10 m/s: hit (else %.2f m over, %.2f beside)" % [view, r.over, r.beside])
		var near := await _sweep(close)
		_ok("ND4", float(near[0]) <= LEAP and int(near[4]) <= 4, "%s: at 12 m, from its back out to the open the shot rises from %.1f to %.1f degrees, by no more than %.2f for a tenth of a degree (at %.1f; %d steps are trunks')" % [view, near[1], near[2], near[0], near[3], near[4]])
		var sw := await _sweep(at)
		_ok("ND4", float(sw[0]) <= LEAP and int(sw[4]) <= 4 and float(sw[1]) < float(sw[2]) - 4.0, "%s: from its back out to the open the shot rises from %.1f to %.1f degrees over the look, by no more than %.2f for a tenth of a degree (at %.1f; %d steps are trunks')" % [view, sw[1], sw[2], sw[0], sw[3], sw[4]])
		ShotDepth.by_the_beast = false
		var bare := _rise()
		ShotDepth.by_the_beast = true
		_ok("ND4", absf(bare - float(sw[2])) < 0.05, "%s: ten degrees off it is the shot it always was (%.2f, %.2f)" % [view, sw[2], bare])
		if view == &"tp":
			ShotDepth.fades = false
			sw = await _sweep(at)
			ShotDepth.fades = true
			_ok("ND7", float(sw[0]) > LEAP, "planted, a hard edge: it leaps %.2f degrees" % float(sw[0]))
		ShotDepth.by_the_beast = false
		r = await _shoot(at, Vector3.ZERO, OVER)
		_ok("ND7", not r.hit and float(r.over) > HALF, "%s: planted, the old rule: the arrow passes %.2f m over its back" % [view, r.over])
		r = await _shoot(at, side * 12.0, UPPER)
		_ok("ND7", not r.hit, "%s: planted, the old rule: the one that runs across is missed, %.2f m over it" % [view, r.over])
		ShotDepth.by_the_beast = true

		# a second one, further off
		var far_one: WildlifeHerds.Animal = null
		for d: WildlifeHerds.Animal in hunt.herds().animals:
			if d.species == "deer" and d != deer:
				far_one = d
				break
		if far_one == null:
			_ok("ND5", false, "no second deer")
			continue
		var there := _ground(stand + ahead * 38.0 + side * 2.4)
		var lens: Vector3 = lv._player_aim_ray()["origin"]
		var shots: Array = []
		for how: Array in [[_middle(there), true], [_middle(there), false], [there + Vector3.UP * (tall + 0.2), true]]:
			ShotDepth.by_the_beast = how[1]
			for i in 6:
				_put(deer, at)
				_put(far_one, there)
				_look(how[0])
				await physics_frame
			shots.append(lv._solve_shot(50.0, RangedArrowProjectile.GRAVITY, 0.55, false))
			lens = lv._player_aim_ray()["origin"]
		ShotDepth.by_the_beast = true
		_ok("ND5", bool(shots[0]["on_body"]) and (shots[0]["velocity"] as Vector3).distance_to(shots[1]["velocity"]) < 0.02, "%s: the crosshair on the far one, past the near one: shot at the far one, as it was" % view)
		var d_far := lens.distance_to(there)
		_ok("ND5", absf(lens.distance_to(shots[2]["aim_point"]) - d_far) < 1.5, "%s: over the far one's back, 3 degrees from the near one: meant for %.0f m, the far one stands at %.0f" % [view, lens.distance_to(shots[2]["aim_point"]), d_far])
		_put(far_one, stand - ahead * 200.0)

		# a wall before it; the crosshair goes over both
		var wall := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(4.0, 1.3, 4.0)
		cs.shape = box
		wall.add_child(cs)
		lv.add_child(wall)
		wall.global_position = _ground(stand + ahead * 20.0) + Vector3.UP * 0.6
		var seen_far: Array = []
		for on: bool in [true, false]:
			wall.collision_layer = 1 if on else 0
			for i in 40:                          # (for a moment it still counts, as one that runs by behind a trunk does)
				_put(deer, at)
				_look(at + Vector3.UP * (tall + 0.6))
				await physics_frame
			seen_far.append(lens.distance_to(lv._solve_shot(50.0, RangedArrowProjectile.GRAVITY, 0.55, false)["aim_point"]))
		# ... and one far behind it, as a trunk or a cliff would stand there, is not what he means
		wall.collision_layer = 1
		box.size = Vector3(14.0, 14.0, 1.0)
		wall.global_position = _ground(stand + ahead * 70.0)
		for i in 6:
			_put(deer, at)
			_look(at + Vector3.UP * (tall + 0.6))
			await physics_frame
		var behind := lens.distance_to(lv._solve_shot(50.0, RangedArrowProjectile.GRAVITY, 0.55, false)["aim_point"])
		ShotDepth.by_the_beast = false
		var was_behind := lens.distance_to(lv._solve_shot(50.0, RangedArrowProjectile.GRAVITY, 0.55, false)["aim_point"])
		ShotDepth.by_the_beast = true
		_ok("ND6", behind < 35.0 and was_behind > 45.0, "%s: before a wall far behind it, it still does (meant for %.0f m; the old rule %.0f)" % [view, behind, was_behind])
		# ... and the price of it: who means that wall, close beside a beast in plain sight, strikes it lower than his crosshair. How
		# much is the arrow's own fall past the beast, no more.
		var s1 := lv._solve_shot(50.0, RangedArrowProjectile.GRAVITY, 0.55, false)
		var here: Vector3 = lv._player_aim_ray()["origin"]
		var look: Vector3 = s1["look"]
		var from: Vector3 = s1["muzzle"]
		var v0: Vector3 = s1["velocity"]
		var to_wall := (wall.global_position - ahead * 0.5 - from).dot(ahead) / v0.dot(ahead)
		var lands := from + v0 * to_wall + Vector3.DOWN * (0.5 * RangedArrowProjectile.GRAVITY * to_wall * to_wall)
		var crosshair := here + look * ((wall.global_position - ahead * 0.5 - here).dot(ahead) / look.dot(ahead))
		# the same shot without its fall goes straight on from the hand through the mark: what is left then is the parallax
		var flat := Vector2(v0.x, v0.z).length()
		var d_mark := Vector2(s1["aim_point"].x - from.x, s1["aim_point"].z - from.z).length()
		var d_wall := Vector2(lands.x - from.x, lands.z - from.z).length()
		var falls := RangedArrowProjectile.GRAVITY * d_wall * (d_wall - d_mark) / (2.0 * flat * flat)
		var straight := from + ((s1["aim_point"] as Vector3) - from) * (d_wall / d_mark)
		var beside := straight.distance_to(crosshair)
		_ok("ND9", lands.distance_to(crosshair) <= falls + beside + 0.05 and lands.y < crosshair.y + 0.05, "%s: a wall %.0f m off with a beast at %.0f beside the crosshair: struck %.2f m from it (%.2f is the arrow's fall past the beast, %.2f the hand beside the eye)" % [view, d_wall, d_mark, lands.distance_to(crosshair), falls, beside])
		wall.queue_free()

		# a townsman beside the line has no say, whether a beast stands under the crosshair or nobody does
		var man: RigActor = null
		for n: Node in get_nodes_in_group(&"rig_actors"):
			if n is RigActor and n != a and (n as RigActor).is_inside_tree() and (n as RigActor).visible:
				man = n
				break
		if man == null:
			_ok("ND10", false, "%s: a townsman to stand there" % view)
		else:
			var home := man.global_position
			var sent: Array = []
			for how: Array in [[true, true], [false, true], [true, false], [false, false]]:      # [he stands there, a beast is under the crosshair]
				for i in 40:
					_put(deer, at if how[1] else stand - ahead * 200.0)
					man.global_position = _ground(stand + ahead * 12.0 + side * 0.9) if how[0] else home
					_look(_middle(at) if how[1] else at + Vector3.UP * (tall + 0.9))
					await physics_frame
				sent.append(lv._solve_shot(50.0, RangedArrowProjectile.GRAVITY, 0.55, false))
			man.global_position = home
			_ok("ND10", bool(sent[0]["on_body"]) and (sent[0]["velocity"] as Vector3).distance_to(sent[1]["velocity"]) < 0.05, "%s: a townsman 0.9 m beside the line, the crosshair on the deer: the same shot (%.3f m/s apart)" % [view, (sent[0]["velocity"] as Vector3).distance_to(sent[1]["velocity"])])
			_ok("ND10", (sent[2]["velocity"] as Vector3).distance_to(sent[3]["velocity"]) < 0.05, "%s: ... and with nobody under the crosshair he gives it no distance (%.3f m/s apart)" % [view, (sent[2]["velocity"] as Vector3).distance_to(sent[3]["velocity"])])
			_put(deer, at)
		_ok("ND6", float(seen_far[0]) > 60.0 and float(seen_far[1]) < 35.0, "%s: behind a wall it does not count (meant for %.0f m; without the wall %.0f)" % [view, seen_far[0], seen_far[1]])

	# Whoever has the beasts: an arrow down through the deer finds it, so the rule has to know of it as well.
	var answers := 0
	for i in 3:
		_put(deer, at)
		await physics_frame
	for n: Node in get_nodes_in_group(RangedArrowProjectile.TARGET_GROUP):
		if not n.has_method(&"projectile_sweep"):
			continue
		var met: Dictionary = n.call(&"projectile_sweep", at + Vector3.UP * 4.0, at, null)
		if not String(met.get("target_id", "")).begins_with("beast:"):
			continue
		answers += 1
		var named := n.has_method(&"shot_marks") and (n.call(&"shot_marks", a.global_position, ShotDepth.REACH_M) as Array).any(func(m: Dictionary) -> bool: return (m["mid"] as Vector3).distance_to(_middle(at)) < 1.0)
		_ok("ND8", named, "%s, whose beast the arrow meets, names it among the marks (shot_marks)" % n.name)
	_ok("ND8", answers > 0, "somebody answers for the beast (%d)" % answers)

	var no := []
	for row: Array in [["wolf", false, false, true, true], ["stag", false, false, true, true], ["bandit", false, false, true, true], ["soldier", true, false, true, true], ["soldier", true, true, true, false],
			["sparring_duelist", false, false, true, false], ["dummy", false, false, true, false], ["wolf", true, false, false, false]]:
		if LivingValley._is_shot_mark({"kind": row[0], "hostile": row[1], "friendly": row[2], "valid": row[3]}) != row[4]:
			no.append(row)
	_ok("ND6", no.is_empty(), "beasts and foes count; friends, townsfolk, straw men and the dead do not %s" % [no])

	lv.player_ctrl.set_view(&"tp")
	for arm: Array in [["wpn.ranged.crossbow", 24.0], ["wpn.ranged.sling", 20.0], ["wpn.thrown.javelin", 13.0]]:
		await _hold(arm[0])
		var place := _ground(stand + ahead * float(arm[1]))
		var r := await _shoot(place, Vector3.ZERO, OVER)
		_ok("ND1", not r.hit and float(r.over) > 0.0 and float(r.over) <= HALF, "%s, a deer at %.0f m: passes %.2f m over its back (sent %s, last seen %.1f m off)" % [arm[0], arm[1], r.over, r.sent, a.global_position.distance_to(r.last)])
	_end()


func _end() -> void:
	print("NEAR MISS: %d checks, %d failed" % [checks, fails])
	quit(mini(fails, 1))
