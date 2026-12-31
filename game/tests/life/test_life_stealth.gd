extends "res://tests/life/test_fix_crime.gd"
## Seen or not, lived in the walked valley from New Journey (docs/cloud/x/stealth.md; ledger A28): one watchman, and the
## player goes past him by the real keys (forward, crouch, the lantern's quick key), by day and by night. STAGED: a clear sky, the
## hour (the valley's one way of passing time), where the watchman stands and looks (a clear place outside the town), and
## where the player begins; the lantern is put in the pack and on the quick bar.
##   SL0  New Journey boots; the night watchman is somebody the witness rule knows
##   SL1  eight paces before him by day he is seen, upright and crouched
##   SL2  by night upright he is seen; by night crouched he is not: he comes past
##   SL3  by night crouched with a lantern in his hand, lit by its key, he is seen
##   SL4  the eye never lies: at every step it said SEEN when a deed would have had a witness, and only then
##   SL5  the eye is on the HUD only while he crouches, and is explained once
##   SL6  a fire undoes the dark: beside one he is seen from as far as by day
##   SL7  creeping is heard from less far than walking, running from farther, and he really goes; PLANTED: a run no louder
##   SL8  PLANTED FAULT: with the dark ignored he does not come past; with the crouch ignored neither
##   SL9  the crag's men too: crouched by night they let him nearer than upright
##   CR12 zero script errors, zero orphan nodes
##   godot --headless --path game --script res://tests/life/test_life_stealth.gd

const OFF_M := 8.0
const HALF_WAY_M := 7.0

var _g := Vector3.ZERO           # where the watchman stands
var _n := Vector3.ZERO           # the way he looks
var _lies := 0
var _looks := 0


func _hour(h: float) -> void:
	await _esc()
	ValleyLawLife.pass_minutes(v, posmod(int(h * 60.0) - posmod(tick(), 1440), 1440))
	v.set_live_weather("clear")          # a day may have passed (SL8): in fog, crouched, nobody sees him with or without the dark
	await _frames(70)


func _eyes() -> ValleyStealth:
	return ValleyLife.of(v).provider("stealth") as ValleyStealth


func _watchman() -> ValleyResidents.Agent:
	return v.ai_director.residents.agent("night_watch")


## He stands at `_g` and looks along `_n`, whatever his round would have him do.
func _post() -> void:
	var a := _watchman()
	v.ai_director.residents.external_hold[a.eid] = true
	a.phase = ValleyResidents.PH_AT
	a.seated = false
	a.act = {}                    # off his round: no lantern in his hand
	a.pos = LJ.ground(v, _g)
	a.yaw = atan2(_n.x, _n.z)


## A clear place away from everybody and every light, with the line he will be passed on in full view.
## The first such place along whose line he can really walk (nothing in his way), upright, by the keys.
func _find_place() -> bool:
	for pl: Array in _places():
		_g = pl[0]
		_n = pl[1]
		var w := await _past(false)
		if float(w.m) > 2.0 * HALF_WAY_M - 1.0:
			return true
	return false


func _places() -> Array:
	var pr := dp()
	var out: Array = []
	for r in range(40, 110, 5):
		for t in 24:
			var c := Vector3(cos(TAU * t / 24.0), 0.0, sin(TAU * t / 24.0)) * float(r)
			for k in 4:
				var n := Vector3(cos(TAU * k / 4.0), 0.0, sin(TAU * k / 4.0))
				var side := Vector3(-n.z, 0.0, n.x)
				var ok := true
				var y := v.world.ground_y_at(c.x, c.z)
				for s in range(-8, 9, 2):
					var p := LJ.ground(v, c + n * OFF_M + side * float(s))
					if absf(p.y - y) > 0.8 or not ValleyStealth.lights(v, p).is_empty() or not pr._los(LJ.ground(v, c) + Vector3(0, 1.55, 0), p):
						ok = false
						break
				if not ok:
					continue
				for a: ValleyResidents.Agent in v.ai_director.residents.agents:
					if a.key != "night_watch" and Vector2(a.pos.x - c.x, a.pos.z - c.z).length() < 32.0:
						ok = false
				for f: Dictionary in v.combat_encounters._fighters:
					if Vector2((f["pos"] as Vector3).x - c.x, (f["pos"] as Vector3).z - c.z).length() < 60.0:
						ok = false
				if ok and out.size() < 12:
					out.append([c, n])
	return out


## The HUD's eye as it is drawn now, in three steps; -1: not on the screen.
func _eye_shown() -> int:
	var e := v.hud.awareness_eye
	return ValleyStealth.step_of(e.level) if e != null and e.is_visible_in_tree() else -1


## Past him by the keys, eight metres before his face. {worst: the widest the eye was, witnessed, steps, m}.
func _past(crouch: bool) -> Dictionary:
	await _esc()
	_post()
	var side := Vector3(-_n.z, 0.0, _n.x)
	LJ.stand(v, _g + _n * OFF_M - side * HALF_WAY_M, _g + _n * OFF_M + side * HALF_WAY_M)
	v.player_ctrl.cam_yaw = atan2(-side.x, -side.z)
	if crouch:
		Input.action_press(&"crouch")
	await _frames(20)
	Input.action_press(&"move_forward")
	var from := v.player_actor.global_position
	var last := from
	var out := {"worst": -1, "witnessed": 0, "steps": 0, "crouched": true, "shown": -1}
	for _i in 260:
		await _frames(4)
		_post()
		var p := v.player_actor.global_position
		var dl: ValleyDeeds = v.session.deeds
		var wit := CrimeWitness.witnesses(dl.store, dl.person_of(slot), 0, p, dp().observers(), dp()._los)
		var said := ValleyStealth.look(v)
		if crouch:          # upright there is no eye
			var pm := int(Awareness.people(dl.store, dl.person_of(slot), 0, p, dp().observers(), dp()._los).pm)
			_looks += 1
			_lies += int((pm <= 0 and not wit.is_empty()) or (pm >= 1000 and wit.is_empty()) or (said == ValleyStealth.UNSEEN and pm > 0))
		out.steps += 1
		out.witnessed += int(not wit.is_empty())
		out.worst = maxi(out.worst, said)
		out.crouched = out.crouched and v.player_actor.crouched
		out.shown = maxi(int(out.shown), _eye_shown())
		if (p - from).dot(side) >= 2.0 * HALF_WAY_M or (int(out.steps) % 30 == 0 and p.distance_to(last) < 0.5):
			break
		last = p if int(out.steps) % 30 == 0 else last
	Input.action_release(&"move_forward")
	Input.action_release(&"crouch")
	await _frames(20)
	out["m"] = snappedf((v.player_actor.global_position - from).dot(side), 0.1)
	return out


## The quick bar's seventh key, as the keyboard sends it.
func _press_7() -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_7
		e.physical_keycode = KEY_7
		e.pressed = down
		root.push_input(e)
		await _frames(2)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_stealth")
	v = j.get("v")
	if bool(j.get("ok", false)) and law() != null:
		slot = v.local_slot
		await _frames(30)
		await _live()
	else:
		_gate("SL0", false, "New Journey boots", String(j.get("error", "")))
	await _end(j, base)


func _live() -> void:
	v.set_live_weather("clear")
	dp().observers()
	var dl: ValleyDeeds = v.session.deeds
	var who := int(dl.store.person_by_key(&"night_watch"))
	_gate("SL0", who != 0 and dl.store.token(int(dl.store.persons[who].role)) == &"role.guard", "New Journey boots; the night watchman is one of the town's people",
		"%s" % (dl.store.display_name(who) if who != 0 else "nobody"))
	await _hour(12.0)
	if not _gate("SL0b", await _find_place(), "a clear place to pass him", str(_g)):
		return
	var ds := await _past(false)
	var shown_up: int = ds.shown
	var dc := await _past(true)
	_gate("SL1", int(ds.witnessed) > 0 and int(dc.witnessed) > 0 and bool(dc.crouched) and float(ds.m) > 12.0 and float(dc.m) > 12.0,
		"by day he is seen eight metres off, upright and crouched", "upright %s crouched %s" % [str(ds), str(dc)])
	_gate("SL5", shown_up == -1 and int(dc.shown) >= ValleyStealth.HALF_SEEN and _eye_shown() == -1 and bool(law().thief(slot)["eye_told"]),
		"the eye shows only while he crouches, and was explained once", "upright %d crouched %d after %d" % [shown_up, dc.shown, _eye_shown()])
	await _hour(23.5)
	var ns := await _past(false)
	var nc := await _past(true)
	_gate("SL2", int(ns.witnessed) > 0 and int(nc.witnessed) == 0 and int(nc.worst) < ValleyStealth.SEEN and float(nc.m) > 12.0,
		"by night upright he is seen; crouched he comes past unseen", "upright %s crouched %s" % [str(ns), str(nc)])
	var g := v.valley_gear.gear
	var it := GearMaker.make(g.ledger.data, "lantern", {"seed": 1, "person": 1, "year": 100, "tick": 0, "place": ""}, {})
	g.set_quick(7, {"kind": "item", "item_id": int(g.ledger.add_item(slot, it).get("item_id", 0))})
	await _press_7()
	await _frames(40)
	var burning := WeHandLight.burning(v)
	var nl := await _past(true)
	await _press_7()
	await _frames(40)
	_gate("SL3", burning and int(nl.witnessed) > 0 and not WeHandLight.burning(v), "by night crouched with a light in his hand he is seen", str(nl))
	_gate("SL4", _looks > 100 and _lies == 0, "the eye never lies", "%d looks, %d lies" % [_looks, _lies])

	await _hour(23.5)
	ValleyStealth.planted_no_dark = true
	var pd := await _past(true)
	ValleyStealth.planted_no_dark = false
	ValleyStealth.planted_no_crouch = true
	var pc := await _past(true)
	ValleyStealth.planted_no_crouch = false
	_gate("SL8", int(pd.witnessed) > 0 and int(pc.witnessed) > 0, "PLANTED FAULT: the dark ignored, or the crouch, he does not come past",
		"dark ignored: seen at %d of %d; crouch ignored: %d of %d" % [pd.witnessed, pd.steps, pc.witnessed, pc.steps])

	# A fire beside him.
	await _hour(23.5)
	var we := WeWeatherLife.on(v)
	var dark := we.eyes()
	var spots: Array = v.world.campfires.duplicate()
	var by_fire := 0.0
	for f: Vector3 in spots:
		for t in 8:
			LJ.stand(v, f + Vector3(cos(TAU * t / 8.0), 0.0, sin(TAU * t / 8.0)) * 2.5)
			await _frames(20)
			by_fire = maxf(by_fire, we.eyes())
		if by_fire >= 1.0:
			break
	_gate("SL6", dark < 0.7 and by_fire == 1.0, "beside a fire the dark hides him no more", "%.2f in the dark, %.2f by a fire (%d fires)" % [dark, by_fire, spots.size()])

	var low := await _heard([&"crouch"])
	var up := await _heard([])
	var run := await _heard([&"sprint"])
	ValleyStealth.planted_soft_run = true
	var soft := await _heard([&"sprint"])
	ValleyStealth.planted_soft_run = false
	_gate("SL7", low[0] < up[0] and up[0] < run[0] and low[1] > 0.5 and up[1] > low[1] and run[1] > up[1] and soft[0] == up[0],
		"creeping he is heard from less far than walking, at a run from farther, and he really goes; PLANTED: a soft run is caught",
		"heard %.1f %.1f %.1f, gone %.1f %.1f %.1f m, planted %.1f" % [low[0], up[0], run[0], low[1], up[1], run[1], soft[0]])
	v.ai_director.residents.external_hold.erase(_watchman().eid)
	await _crag()


## How far he is heard, going forward for a second with `keys` held, along the line before the watchman that he has walked by the keys
## already (SL1). He was set down facing a house once, ran against it and was no louder than a walk: so how far he goes is asked too.
func _heard(keys: Array) -> Array:
	var side := Vector3(-_n.z, 0.0, _n.x)
	LJ.stand(v, _g + _n * OFF_M - side * HALF_WAY_M, _g + _n * OFF_M + side * HALF_WAY_M)
	v.player_ctrl.cam_yaw = atan2(-side.x, -side.z)
	for k: StringName in keys:
		Input.action_press(k)
	await _frames(20)
	var from := v.player_actor.global_position
	Input.action_press(&"move_forward")
	await _frames(60)
	var out := [ValleyStealth.noise(v), Vector2(v.player_actor.global_position.x - from.x, v.player_actor.global_position.z - from.z).length()]
	Input.action_release(&"move_forward")
	for k: StringName in keys:
		Input.action_release(k)
	await _frames(20)
	return out


## The nearest the crag's men let him come before one notices, by night: walked in from thirty metres.
func _nearest(crouch: bool) -> float:
	v.combat_encounters.stand_down()
	var home: Vector3 = v.combat_encounters._bandit_home
	LJ.stand(v, home + Vector3(60, 0, 0), home)
	await _frames(60)
	if crouch:
		Input.action_press(&"crouch")
	var out := 0.0
	for i in 60:
		LJ.stand(v, home + Vector3(maxf(2.0, 40.0 - i * 1.0), 0, 0), home)
		await _frames(4)
		var near := INF
		var woke := false
		for f: Dictionary in v.combat_encounters._fighters:
			if String(f["kind"]) == "bandit" and bool(f["alive"]):
				near = minf(near, Vector2((f["pos"] as Vector3).x - v.player_actor.global_position.x, (f["pos"] as Vector3).z - v.player_actor.global_position.z).length())
				woke = woke or bool(f["aggro"])
		if woke:
			out = near
			break
	Input.action_release(&"crouch")
	return out


func _crag() -> void:
	var up := await _nearest(false)
	var low := await _nearest(true)
	_gate("SL9", up > 0.0 and low < up - 2.0, "the crag's men let him nearer crouched than upright", "upright %.1f m, crouched %.1f m" % [up, low])
	LJ.stand(v, Vector3(0, 0, 12))
	v.combat_encounters.stand_down()
	await _frames(20)
