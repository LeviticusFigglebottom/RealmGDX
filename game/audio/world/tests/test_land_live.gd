extends SceneTree
## The living valley, its sound on: New Journey, then the home valley's fall and wet ground as they are really asked for.
##   LL1  the fall is read where the water is drawn; from the meadow he hears its roar, at its foot the crash, on the way no jump
##   LL2  the hero, a hoof and the weather say the same of the ground at the same places, in all five states
##   LL4  every other fall of this country (the river's step, each grotto) is found when he is near it, with its height and width, and heard: the
##        crash beside it, the roar from farther off, never more than two at once (planted: a place with no fall gives none)
##   LL3  walking with W in mud he treads mud and is held; on the dried ground he is not (planted)
## godot --headless --path game --script res://audio/world/tests/test_land_live.gd

const CHECKS := 16                      # so many there are: one that an error swallowed is missed
const LJ := preload("res://tests/life/life_journey.gd")

var _pass := 0
var _fail := 0
var v: LivingValley = null
var ws: WorldSound = null
var _at_home := false


func _initialize() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog: past 900 s")
		quit(2))
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String, got: Variant = "") -> void:
	print("  [%s] %s %s%s" % ["PASS" if cond else "FAIL", id, what, "" if str(got) == "" else ": " + str(got).left(700)])
	_pass += int(cond)
	_fail += int(not cond)


func _run() -> void:
	var j := await LJ.begin(self, "land_live", "old_empire", 15)
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_ok("LL1", false, "New Journey boots", j.get("error", ""))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		ws = WorldSound.of(v)
		_ok("LL1", ws != null and ws.layer(&"places") != null and ws.layer(&"people") != null, "the world's sound is on")
		await _fall()
		await _ground()
		await _walk()
		await _others()
	await LJ.finish(self, j)
	print("LAND LIVE: %d of %d" % [_pass, _pass + _fail])
	quit(1 if _fail > 0 or _pass < CHECKS else 0)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


## Until the voice of the fall has come to rest: seconds of the game's own clock.
func _hear(p: Vector3, s := 9.0) -> Array:
	LJ.stand(v, p, Vector3(-84.0, 0.0, -166.0))
	await _frames(int(s * 60.0))
	return (ws.layer(&"places").falls.row() as Dictionary).get("home", [-80.0, -80.0, 0.0])


func _fall() -> void:
	LJ.dry_sky(v)
	var far := await _hear(Vector3(-60.0, 0.0, -60.0))
	var rows := ws.facts.falls
	var home: Array = rows.filter(func(r: Dictionary) -> bool: return r["id"] == "home")
	_ok("LL1", home.size() == 1, "the home valley's fall is read", rows)
	if home.is_empty():
		return
	var foot: Vector3 = home[0]["foot"]
	_ok("LL1", v.world.ground_y_at(foot.x, foot.z) < foot.y and v.world.ground_y_at(foot.x, foot.z - 14.0) > foot.y + 6.0, "there is water at its foot, and rock over it", [foot, v.world.ground_y_at(foot.x, foot.z), v.world.ground_y_at(foot.x, foot.z - 14.0)])
	var near := await _hear(Vector3(-75.5, 0.0, -157.5))        # the dry spit before it (ValleySitePlan.FALLS_SPIT)
	_ok("LL1", float(far[1]) > float(far[0]) + 6.0 and float(far[1]) > -34.0, "from the meadow, 100 m off, the roar", far)
	_ok("LL1", float(near[0]) > float(near[1]) + 10.0 and float(near[0]) > -6.0, "from the spit before it the crash", near)
	_ok("LL1", ws.layer(&"places").falls.heard().size() <= 2, "one or two at once", ws.layer(&"places").falls.heard())


func _set_ground(kind: StringName) -> void:
	var w := v.session.weather_sim
	w.set_weather_override("clear", null, -1, -1, -1, -60 if kind == &"snow" else 80)
	w.ground_ice_bps = 0
	w.ground_snow_bps = 6000 if kind in [&"snow", &"slush"] else 0
	w.ground_soak_bps = {&"damp": 6000, &"mud": 9500}.get(kind, 0)


func _ground() -> void:
	var vm := ValleyMounts.of(v)
	var pv := ws.layer(&"people")
	var spots: Array[Vector3] = []
	var kinds := {}
	for i in 400:
		var p := LJ.ground(v, Vector3(-90.0 + 11.0 * (i % 20), 0.0, -90.0 + 11.0 * (i / 20)))
		var u := int(ValleyGround.surface_at(v.world, p))
		if int(kinds.get(u, 0)) < 12:
			kinds[u] = int(kinds.get(u, 0)) + 1
			spots.append(p)
	_ok("LL2", kinds.has(int(VoxelPalette.Surface.SOIL)) and kinds.has(int(VoxelPalette.Surface.GRASS)) and kinds.has(int(VoxelPalette.Surface.STONE)), "earth, turf and laid stone to stand on", kinds)
	var bad: Array = []
	var mud := {}
	for k: StringName in [&"", &"damp", &"mud", &"snow", &"slush"]:
		_set_ground(k)
		if WeatherActs.lies(v.session) != k:
			bad.append(["the sky did not lay", k, WeatherActs.lies(v.session)])
		pv.facts.lies = WeatherActs.lies(v.session)
		for p: Vector3 in spots:
			var foot := v._resolve_valley_surface(null, p)
			var hoof := vm.hoof_ground(p - Vector3(0, 0.05, 0))
			var ear: String = pv.ground_at(p)
			var is_mud := foot == int(VoxelPalette.Surface.MUD)
			mud[k] = int(mud.get(k, 0)) + int(is_mud)
			# Under sand and gravel the ear asks the ground itself, and so does a hoof in the wet; the bridge's old cue behind them does not.
			var drains := v.world.ground_mat_at(p.x, p.z) in ValleyMounts.DRAINS
			if (hoof == &"mud") != (ear == "mud") and not (drains and k == &"slush") or is_mud != (hoof == &"mud") and not drains:
				bad.append([k, p, foot, hoof, ear, v.world.ground_mat_at(p.x, p.z)])
	_ok("LL2", bad.is_empty(), "foot, hoof and ear agree at %d places in five states" % spots.size(), bad)
	_ok("LL2", int(mud[&"mud"]) > 0 and int(mud[&"slush"]) > int(mud[&"mud"]) and int(mud[&""]) == 0 and int(mud[&"damp"]) == 0, "(planted) damp earth is mud to nobody", mud)


## Bare earth he can walk over for a few strides: where the ground says so, and where he then really comes along (carts and people stand about).
func _earth() -> Array:
	var tried := 0
	for r in range(6, 150, 4):
		for k in 24:
			var c := LJ.ground(v, Vector3(sin(TAU * k / 24.0) * r, 0.0, cos(TAU * k / 24.0) * r))
			for q in 8:
				var d := Vector3(sin(TAU * q / 8.0), 0.0, cos(TAU * q / 8.0))
				var fine := true
				for m in range(0, 7):
					var p := LJ.ground(v, c + d * m)
					fine = fine and absf(p.y - c.y) < 0.8 and ValleyGround.surface_at(v.world, p) == int(VoxelPalette.Surface.SOIL)
				if not fine:
					continue
				LJ.stand(v, c, c + d * 30.0)
				await _frames(30)
				var from := v.player_actor.global_position
				Input.action_press(&"move_forward")
				await _frames(100)
				Input.action_release(&"move_forward")
				tried += 1
				if v.player_actor.is_on_floor() and from.distance_to(v.player_actor.global_position) > 2.5:
					return [c, c + d * 30.0]
				if tried >= 12:
					return []
				break
	return []


func _walk() -> void:
	var way := await _earth()
	_ok("LL3", not way.is_empty(), "a few strides of bare earth", way)
	if way.is_empty():
		return
	var pv := ws.layer(&"people")
	pv.load_all()                               # (headless the threads are not through yet, and what is not read is not played)
	var got := {}
	var how := {}
	for k: StringName in [&"mud", &""]:
		LJ.stand(v, way[0], way[1])
		_set_ground(k)
		await _frames(30)
		pv.said.clear()
		var from := v.player_actor.global_position
		Input.action_press(&"move_forward")
		await _frames(100)
		Input.action_release(&"move_forward")
		await _frames(20)
		how[k] = [v.player_actor.global_position.distance_to(from), v.player_actor.anim != null, v.player_actor.is_on_floor(), pv.said.map(func(r: Dictionary) -> String: return r["base"])]
		var own: Array = pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] in [&"hero_step", &"pull"])
		got[k] = own.map(func(r: Dictionary) -> String: return r["base"])
	_ok("LL3", (got[&"mud"] as Array).any(func(b: String) -> bool: return b.begins_with("pe_step_mud") or b == "pe_run_mud") and (got[&"mud"] as Array).has("pe_pull_mud"), "with W held in mud: the step and the pull", [got[&"mud"], how])
	_ok("LL3", not (got[&""] as Array).is_empty() and not (got[&""] as Array).any(func(b: String) -> bool: return b.contains("mud")), "(planted) on the same way, dried, neither", got[&""])


## Everything FallsNear knows of in this world, whatever the distance, against what the world itself holds.
func _others() -> void:
	LJ.dry_sky(v)
	var all := FallsNear.read(v, Vector3.ZERO, INF)
	var design: Object = v.world.region.design if v.world.region != null else null
	var steps: int = (design.get(&"falls") as Array).size() if design != null else 0
	var places := (v.get_meta(ValleyLife.META) as ValleyLife).provider("places") as ValleyPlaces
	var grottos := 0
	for p: Dictionary in places.plan_list:
		if String(p["poi"]) == FallsNear.GROTTO:
			if bool(p.get("anchor", false)):               # the valley's own grotto is its fall: no body of its own stands there
				_at_home = (p["pos"] as Vector3).distance_to(all[0]["foot"]) < 40.0
			else:
				grottos += 1
	for r: Dictionary in all:
		print("       %s: foot %s, %.1f m high, %.1f m wide, heard to %.0f m" % [r["id"], r["foot"], r["height"], 2.0 * (r["across"] as Vector3).length(), ws.layer(&"places").falls.reach_of(r)])
	_ok("LL4", _at_home and all.size() == 1 + steps + grottos and all.size() > 1, "all the falls of this world are found: the valley's own, the river's steps, the grottos", [all.size(), steps, grottos, _at_home])
	var bad: Array = []
	var most := 0
	var heard := {}
	for r: Dictionary in all:
		var id := String(r["id"])
		if id == "home":
			continue
		var foot: Vector3 = r["foot"]
		var out := (r["across"] as Vector3).cross(Vector3.UP).normalized()
		var row := []
		for d: float in [5.0, 45.0]:
			LJ.stand(v, foot + out * d, foot)
			ws.facts.pos = v.player_actor.global_position
			await _frames(420)
			row.append((ws.layer(&"places").falls.row() as Dictionary).get(id, []))
			most = maxi(most, ws.layer(&"places").falls.heard().size())
		heard[id] = row
		if (row[0] as Array).is_empty() or (row[1] as Array).is_empty() or float(row[0][0]) < float(row[0][1]) or float(row[1][1]) < float(row[1][0]):
			bad.append([id, row])
	_ok("LL4", bad.is_empty() and heard.size() == steps + grottos, "beside each the crash, 45 m off the roar", [heard, bad])
	_ok("LL4", most in [1, 2], "one or two at once", most)
	var bare := FallsNear.read(v, Vector3(-60.0, 0.0, 200.0), 40.0)
	_ok("LL4", bare.is_empty(), "(planted) where no water falls there is none", bare)
