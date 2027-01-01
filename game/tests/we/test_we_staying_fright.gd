extends SceneTree
## Cloud WE: those who have a spot and no road, and a beast of the wild (docs/cloud/we/fear.md), from New Journey with the country on. The beast is
## raised beside them (HARNESS: WildMonsters.raise_at); he is set down 30 m off; all else is the game's own.
##   SF1  a scene beside the road: startled, then off, and the beast is no nearer to any of them for it; SF1p planted: when nobody asks they sit on
##   SF2  while they are away the key finds nobody there
##   SF3  it is gone: they walk back, each to the spot he left, and the key finds them again; SF3p planted: who never comes back is caught
##   SF4  the person a place is kept by, the same (PoiPeopleView)
##   SF5  who works at a place, the same (PoiBodyStand)
##   SF6  the watch at a hanging stands and looks at it, the crowd runs
##   SF7  what it costs: microseconds a frame with nobody afraid
## godot --headless --fixed-fps 60 --path game --script res://tests/we/test_we_staying_fright.gd

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
var checks := 0
var fails := 0
var p: Variant = null
var v: LivingValley = null
var _key := 9000


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(700)])


func _way() -> WaysideLife:
	return ValleyLife.of(v).provider(WaysideLife.PROVIDER) as WaysideLife


func _beast(at: Vector3) -> WildBestiary:
	for _try in 120:
		for turn: float in [0.0, 1.5, -1.5, 3.0, -3.0]:
			_key += 3
			var b := v.world.wild_monsters.raise_at("wolf", 1, LJ.ground(v, at + Vector3(turn, 0.0, turn)), _key)
			if b != null and not b.occupants.is_empty():
				b.occupants[0].awake = true
				return b
		await process_frame
		OS.delay_msec(20)
	return null


func _gone(b: WildBestiary) -> void:
	if b != null and is_instance_valid(b):
		v.world.wild_monsters.send_away(b)


func _by(at: Vector3) -> void:
	for turn: float in [0.0, 1.6, 3.1, 4.7]:
		var q := LJ.ground(v, at + Vector3(0.0, 0.0, 30.0).rotated(Vector3.UP, turn))
		if v.world.is_walkable(q):
			LJ.stand(v, q, at)
			break
	await p.frames(60)
	await p.set_down()
	await p.frames(60)


## Where a beast can be seen from `at`, ten metres off.
func _side(at: Vector3) -> Vector3:
	for i in 8:
		var q := LJ.ground(v, at + Vector3(10.0, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 8.0))
		if v.world.is_walkable(q) and BeastFear._seen(v, at, q):
			return q
	return Vector3.INF


## The whole of it for one group: `fr` its keeper's fright, `id` the group, `spot` its first one's place, `n` how many, `asked` whether the key finds them.
func _round(tag: String, fr: StayingFright, id: String, spot: Vector3, n: int, asked: Callable) -> void:
	var at := _side(spot)
	if not at.is_finite():
		_gate(tag, false, "a spot a beast can be seen from")
		return
	_gate(tag + "a", bool(asked.call()), "before: somebody is there", id)
	BeastFear.off = true
	var b := await _beast(at)
	await p.frames(180)
	_gate(tag + "p", b != null and fr.phase(id) == "", "planted: nobody asks, they stay as they are beside it", fr.phase(id))
	BeastFear.off = false
	_gone(b)
	await p.frames(30)
	b = await _beast(at)
	var it := b.cell_to_world(b.occupants[0].cell) if b != null else Vector3.INF
	var startled := INF
	var off := INF
	for f in 150:
		await physics_frame
		if fr.phase(id) == "startled":
			startled = minf(startled, f / 60.0)
		if fr.phase(id) == "off":
			off = minf(off, f / 60.0)
	await p.frames(240)
	var ran := 0
	var worst := INF
	for i in n:
		var w := fr.at(id, i)
		if not w.is_empty() and (w["pos"] as Vector3).distance_to(w["home"]) > 8.0:
			ran += 1
		if not w.is_empty():
			worst = minf(worst, (w["pos"] as Vector3).distance_to(it) - (w["home"] as Vector3).distance_to(it))
	_gate(tag + "b", startled < 1.5 and off < 3.0 and startled < off and ran >= ceili(n * 0.5) and worst > -1.0, "startled, then off from it", "startled %.1f s, off %.1f s, %d of %d ran, the least %.1f m farther" % [startled, off, ran, n, worst])
	_gate(tag + "c", not bool(asked.call()), "the key finds nobody")
	_gone(b)
	StayingFright.planted_stay_away = true
	await p.frames(60 * 15)
	_gate(tag + "q", fr.phase(id) == "off", "planted: who never comes back is caught", fr.phase(id))
	StayingFright.planted_stay_away = false
	var last: Array = []
	var leap := 0.0
	for _f in 60 * 60:
		await physics_frame
		var now: Array = range(n).map(func(i: int) -> Vector3: return fr.at(id, i).get("pos", Vector3.INF))
		for i in last.size():
			if (now[i] as Vector3).is_finite() and (last[i] as Vector3).is_finite():
				leap = maxf(leap, Vector2(now[i].x - last[i].x, now[i].z - last[i].z).length())
		last = now
		if fr.phase(id) == "":
			break
	_gate(tag + "d", fr.phase(id) == "" and bool(asked.call()) and leap < 0.3, "it is gone: they walk back and are found again", "%s, the longest step in a frame %.2f m" % [fr.phase(id), leap])


func _run() -> void:
	p = QP.new(self, "we_staying_fright")
	var ok: bool = await p.boot(false, "old_empire", 5, {"travel.encounter_rate": 0.0})
	v = p.v if ok else null
	if v == null or v.world == null or v.world.region == null or v.world.wild_monsters == null:
		_gate("SF0", false, "New Journey boots with the country on")
	else:
		ValleyOrientation.pass_minutes(v, int(fposmod(10.0 - WildEncounters.hour_of(v), 24.0) * 60.0))
		v.set_live_weather("clear")
		await p.frames(30)
		await _scene()
		await _keeper()
		await _worker()
		await _watch()
	print("STAYING FRIGHT: %d checks, %d failed" % [checks, fails])
	await p.finish()
	quit(1 if fails > 0 else 0)


func _scene() -> void:
	var w := _way()
	for sc: Dictionary in w.scenes_now(v):
		var at := w._ground_v3(v, sc["pos"])
		if int(sc["people"]) < 2 or String(sc["kind"]) == "hanging" or float(WildEncounters.town_at(v, at)["town_m"]) < 60.0:
			continue
		await _by(at)
		if not BeastFear.near(v, at, 60.0, true).is_empty() or not _side(at).is_finite():
			continue
		var id := String(sc["id"])
		print("  the scene: %s, %d people" % [id, int(sc["people"])])
		await _round("SF1", w.fright, id, at, int(sc["people"]), func() -> bool:
			return w.interact_candidates(v, at, Vector3.FORWARD).any(func(c: Dictionary) -> bool: return String(c["id"]) == id))
		var t0 := Time.get_ticks_usec()
		for _i in 200:
			w._tick_fright(v, at, 0.0)
		_gate("SF7", (Time.get_ticks_usec() - t0) / 200.0 < 300.0, "a frame of it costs little", "%.0f us" % ((Time.get_ticks_usec() - t0) / 200.0))
		return
	_gate("SF1", false, "a scene with people out of town")


func _keeper() -> void:
	var view: PoiPeopleView = v.ai_director.poi_people
	for st: Dictionary in view._sites if view != null else []:
		var hp: Vector2 = st["poi"]["hook_pos"]
		var at := LJ.ground(v, Vector3(hp.x, 0.0, hp.y))
		if BeastFear.answer(String(st["poi"].get("hook_detail", ""))) == BeastFear.STAND:
			continue
		await _by(at)
		if not _side(at).is_finite() or not BeastFear.near(v, at, 60.0, true).is_empty():
			continue
		print("  the place's person: %s, %s" % [st["id"], st["poi"].get("hook_detail")])
		await _round("SF4", view.fright, String(st["id"]), at, 1, func() -> bool:
			return v._cands_near(at).any(func(c: Dictionary) -> bool: return String(c["id"]) == "poi:" + String(st["id"])))
		return
	print("  SF4 not played: this country has no place with a person, of %d" % (view._sites.size() if view != null else -1))


func _worker() -> void:
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	for id: String in pl.bodies.rows:
		var r: Dictionary = pl.bodies.rows[id]
		if (PoiBody.row(String(r["kind"])).get("people", []) as Array).is_empty() or not pl.nest_by_id(id).is_empty():
			continue
		await _by(r["pos"])
		for _i in 600:
			if not pl.bodies.people_of(id).is_empty():
				break
			await process_frame
		for pid: String in pl.bodies.people_of(id):
			var s: Dictionary = pl.bodies._up[id]["spots"][pid]
			if BeastFear.answer(String(s["role"]), String(s["age"])) != BeastFear.RUN or not _side(s["pos"]).is_finite() or not BeastFear.near(v, s["pos"], 60.0, true).is_empty():
				continue
			print("  who works at a place: %s" % pid)
			await _round("SF5", pl.bodies.fright, pid, s["pos"], 1, func() -> bool: return not pl.bodies.deserted(id))
			return
	_gate("SF5", false, "somebody works at a place of this country")


func _watch() -> void:
	var w := _way()
	var some: Dictionary = {}
	for sc: Dictionary in w.scenes_now(v):
		if int(sc["people"]) >= 2 and _side(w._ground_v3(v, sc["pos"])).is_finite() and float(WildEncounters.town_at(v, w._ground_v3(v, sc["pos"]))["town_m"]) > 60.0:
			some = sc.duplicate(true)
			break
	if some.is_empty():
		_gate("SF6", false, "a scene to make a hanging of")
		return
	var at := w._ground_v3(v, some["pos"])
	await _by(at)
	(some["cast"] as Array).resize(2)                   # HARNESS: its people as a hanging has them, one of the watch and one of the crowd
	some["cast"][0].merge({"role": "guard", "pose": "guard", "child": false}, true)
	some["cast"][1].merge({"role": "guard", "pose": "idle_look", "child": false}, true)
	var fr := StayingFright.new()
	fr.lv = v
	var b := await _beast(_side(at))
	var who := w._people_of(v, some)
	for _f in 360:
		await physics_frame
		fr.tick(1.0 / 60.0)
		fr.mind("x", who)
	var g := fr.at("x", 0)
	var c := fr.at("x", 1)
	var it := b.cell_to_world(b.occupants[0].cell) if b != null else Vector3.ZERO
	_gate("SF6", not g.is_empty() and bool(g["stands"]) and (g["pos"] as Vector3).distance_to(g["home"]) < 0.1 and absf(angle_difference(float(g["yaw"]), atan2(it.x - g["pos"].x, it.z - g["pos"].z))) < 0.6 and (c["pos"] as Vector3).distance_to(c["home"]) > 8.0,
		"the watch stands and looks at it, the crowd runs", "%s | %s" % [g, c])
	_gone(b)
