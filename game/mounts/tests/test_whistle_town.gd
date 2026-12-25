extends SceneTree
## The whistle in the town, from many places: he stands somewhere, she stands somewhere else 15 to 60 m off, he whistles, and she
## comes to him wherever a horse has a way at all (looked for on a grid of a metre, with her own feelers).
##   BOOT     New Journey boots
##   COMES    every whistle with a way brings her within MOST_M of him in MOST_S seconds; each that does not is told with where she stood
##   ROUND    from the three places where she gave up before: she comes; planted without her search for a way round she does not
##   PLANTED  held where she stands, she is told as one who does not come
## Exit code = failures. args after `--`: n=<whistles> seed=<n>
## Run: godot --headless --fixed-fps 60 --path game --script res://mounts/tests/test_whistle_town.gd

const LJ := preload("res://tests/life/life_journey.gd")
const MOST_M := 4.0
const MOST_S := 40.0
const NEAR := 15.0
const FAR := 60.0
const TOWN_M := 55.0

var fails := 0
var checks := 0
var v: LivingValley = null
var hb: HorseBody = null
var vm: ValleyMounts = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, what: String, ok: bool, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("  [%s] %s :: %s%s" % ["PASS" if ok else "FAIL", gate, what, (" -- " + detail) if detail != "" else ""])


func _at(x: float, z: float) -> Vector3:
	return Vector3(x, vm.terrain.ground_y(x, z), z)


## Whether a horse can walk from `a` to within `MOST_M` of `b`.
func _way(a: Vector3, b: Vector3) -> bool:
	var from := Vector2i(roundi(a.x), roundi(a.z))
	var seen := {from: true}
	var open: Array[Vector2i] = [from]
	var i := 0
	while i < open.size() and i < 24000:
		var c := open[i]
		i += 1
		if Vector2(c).distance_to(Vector2(b.x, b.z)) < MOST_M - 1.0:
			return true
		for k in 8:
			var d := Vector2i(roundi(cos(TAU * k / 8.0)), roundi(sin(TAU * k / 8.0)))
			var n := c + d
			if seen.has(n) or Vector2(n).distance_to(Vector2(b.x, b.z)) > FAR + 25.0:
				continue
			var yaw := atan2(float(d.x), float(d.y))
			if hb.refuses_at(_at(c.x, c.y), yaw, true) or hb._blocked_along(Vector3(sin(yaw), 0.0, cos(yaw)), 1.0, _at(c.x, c.y)) != &"" or hb.refuses_at(_at(n.x, n.y), yaw, true):
				continue
			seen[n] = true
			open.append(n)
	return false


## he, she, where she looks (seed 7 on 9eb311342: 17.7, 4.5 and 26.7 m off after 40 s)
const GAVE_UP := [[Vector2(23.2, -3.3), Vector2(3.0, 38.9), -1.8], [Vector2(26.0, 11.0), Vector2(5.3, 3.6), -2.2], [Vector2(7.3, 69.1), Vector2(39.9, 26.6), 1.8]]


## {s, m, at, refused}
func _call(held := false) -> Dictionary:
	hb.refusals = {}
	var got := vm.call_horse(0)
	if not bool(got["ok"]):
		return {"s": INF, "m": INF, "why": str(got)}
	var here := hb.global_position
	var t := 0.0
	var m := INF
	while t < MOST_S:
		await physics_frame
		if held:
			hb.global_position = here
		t += 1.0 / 60.0
		var d := hb.global_position - v.player_actor.global_position
		m = Vector2(d.x, d.z).length()
		if hb.mode != &"called" and t > 0.5:
			break
	return {"s": t, "m": m, "why": "she stands at %s looking (%.2f, %.2f), refused %s" % [hb.global_position.snapped(Vector3.ONE * 0.1), hb.forward().x, hb.forward().z, hb.refusals]}


func _run() -> void:
	var n := 60
	var sd := 7
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("n="):
			n = int(s.trim_prefix("n="))
		elif s.begins_with("seed="):
			sd = int(s.trim_prefix("seed="))
	var j := await LJ.begin(self, "whistle_town")
	v = j.get("v")
	_ok("BOOT", "New Journey boots", bool(j.get("ok", false)), String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	LJ.dry_sky(v)
	vm = ValleyMounts.of(v)
	vm.grant_horse(0, "bramble", "earned")
	hb = vm.body(0)
	var a := v.player_actor
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var mid := vm.stable_anchor()
	var done := 0
	var shut := 0
	var slow := 0.0
	var late := 0
	for _try in n * 30:
		if done >= n:
			break
		var r := TOWN_M * sqrt(rng.randf())
		var g := rng.randf() * TAU
		var him := _at(mid.x + cos(g) * r, mid.z + sin(g) * r)
		var q := rng.randf() * TAU
		var far := rng.randf_range(NEAR, FAR)
		var her := _at(him.x + cos(q) * far, him.z + sin(q) * far)
		var yaw := rng.randf_range(-PI, PI)
		if not v.world.is_walkable(him) or not v.world.is_walkable(her) or not vm._room_at(him, hb):
			continue
		hb.mode = &"idle"
		hb.place(her, yaw)
		LJ.stand(v, him, her)
		for _k in 12:
			await physics_frame
		if hb.refuses_at(her, yaw, true) or absf(a.global_position.y - him.y) > 0.5:
			continue
		done += 1
		if not _way(her, him):
			shut += 1
			continue
		var c := await _call()
		if float(c["m"]) <= MOST_M and float(c["s"]) < MOST_S:
			slow = maxf(slow, float(c["s"]))
		else:
			late += 1
			print("    NOT COME: he at %s, she from %s (%.0f m) looking %.1f: %.1f m off after %.1f s; %s" % [him.snapped(Vector3.ONE * 0.1), her.snapped(Vector3.ONE * 0.1), far, yaw, float(c["m"]), float(c["s"]), c["why"]])
	_ok("COMES", "every whistle with a way brings her", late == 0 and done - shut >= n / 2, "%d whistles, %d without any way for a horse, %d she did not come to, the longest of the others %.1f s" % [done, shut, late, slow])
	var came := 0
	var before := 0
	var said := ""
	for look: bool in [true, false]:
		HorseComes.seeks = look
		for g: Array in GAVE_UP:
			var h2: Vector2 = g[0]
			var s2: Vector2 = g[1]
			hb.mode = &"idle"
			hb.place(_at(s2.x, s2.y), g[2])
			LJ.stand(v, _at(h2.x, h2.y), _at(s2.x, s2.y))
			for _k in 12:
				await physics_frame
			var c := await _call()
			said += "%s: he at %s, she from %s: %.1f m off after %.1f s; " % ["now" if look else "before", h2, s2, float(c["m"]), float(c["s"])]
			if float(c["m"]) <= MOST_M and float(c["s"]) < MOST_S:
				came += int(look)
				before += int(not look)
	HorseComes.seeks = true
	_ok("ROUND", "from where she gave up before she comes now", came == GAVE_UP.size(), said)
	_ok("ROUND", "planted: without the search she still gives up at one of them at least", before < GAVE_UP.size(), "%d of %d came" % [before, GAVE_UP.size()])
	hb.mode = &"idle"
	hb.place(_at(a.global_position.x + 20.0, a.global_position.z), 0.0)
	var p := await _call(true)
	_ok("PLANTED", "held where she is she counts as one who does not come", float(p["m"]) > MOST_M or float(p["s"]) >= MOST_S, "%.1f m, %.1f s" % [float(p["m"]), float(p["s"])])
	await _end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("WHISTLE IN THE TOWN: %d checks, %d failed" % [checks, fails])
	quit(fails)
