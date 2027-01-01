extends SceneTree
## Cloud WE gate: the woods of the open country by night (HungryNight, the data's `wood`), New Journey, The Old Empire, the country
## on. He walks and runs by his keys; where he begins a stretch he is set down, and that is written.
##   WN1  who is awake is the land's: by its biome, by the rules (none where the wild is off, the hungry night's own in Dark Age)
##   WN2  over ten nights on the roads of this country: some nights nothing, never more than one a night
##   WN3  the first night he is told; then a sign, heard and said while it is far off, never where he is looking near by, never in
##        a town, in the trees and not on the road
##   WN4  he keeps to the road: he is watched from beside it, not touched, and let go by
##   WN5  F5 and F9 with it there: the same one, once
##   WN6  he goes in under the trees to it: it comes for him, and hurts
##   WN7  E lights what he carries: it stands off, nobody hurts him; and the light is not used up in a world whose night is not hungry
##   WN8  a gallop leaves it behind
##   WN10 a look round, four a second, costs little
##   WN9  (planted) as it was: the same walk meets nothing
## godot --headless --fixed-fps 60 --path game --script res://tests/we/test_we_wood_night.gd

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const QP := preload("res://tests/qa/qa_play_lib.gd")
const JK := preload("res://core/journey_knobs.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var wild: WildEncounters = null
var said: Array[String] = []
var way: Array[Vector2] = []            # a stretch of road through a wood, no town near


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(600)])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _hn() -> HungryNight:
	return HungryNight.of(v)


func _rec() -> Dictionary:
	var st := WildEncounterLog.of(v.session).slot(v.local_slot)
	return st["night"] if st.get("night") is Dictionary else {}


func _pack() -> HungryNight.Pack:
	return _hn()._packs.get(v.local_slot) as HungryNight.Pack


func _said(part: String) -> bool:
	return part != "" and said.any(func(t: String) -> bool: return t.contains(part.left(40)))


func _hour(h: float) -> void:
	ValleyOrientation.pass_minutes(v, int(fposmod(h - WildEncounters.hour_of(v), 24.0) * 60.0))
	await _frames(30)


## The longest stretch of any road that lies in a wood, away from every town.
func _find_way() -> void:
	for id: String in wild.roads(v):
		var r: Dictionary = wild.roads(v)[id]
		var run: Array[Vector2] = []
		var s := float(r["s0"]) + 4.0
		while s < float(r["s1"]) - 4.0:
			var q := WildEncounters._road_xz(r, s)
			var p := Vector3(q.x, v.world.ground_y_at(q.x, q.y), q.y)
			if HungryNight.woods_at(v, p) >= 0.4 and float(WildEncounters.town_at(v, p)["town_m"]) > 90.0:
				run.append(q)
				if run.size() > way.size():
					way = run.duplicate()
			else:
				run = []
			s += 2.0


func _held() -> void:
	var until := Time.get_ticks_msec() + 120000
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() < until:
		await process_frame


## Set down on the way at `i`, looking along it.
func _put(i: int) -> void:
	LJ.stand(v, Vector3(way[i].x, 0, way[i].y), Vector3(way[i + 2].x, 0, way[i + 2].y))
	await _frames(5)
	await _held()
	await _frames(20)


## Along the way by the keys, until `done`, its end, or `secs`.
func _go(i: int, secs: float, done: Callable, run := true) -> int:
	Input.action_press(&"move_forward")
	if run:
		Input.action_press(&"sprint")
	for _f in int(secs * 60.0):
		if done.call() or i >= way.size() - 2:
			break
		var a := v.player_actor.global_position
		while i < way.size() - 2 and Vector2(a.x, a.z).distance_to(way[i]) < 4.0:
			i += 1
		v.player_ctrl.cam_yaw = atan2(-(way[i].x - a.x), -(way[i].y - a.z))
		await physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	return i


## A new night at eleven in which something is due at once; `bold` as the seed would have drawn it.
func _night(bold: bool) -> void:
	await _hour(12.0)
	await _hour(23.0)
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	said.clear()
	var n := HungryNight.record(v.session, v.local_slot)
	var now := roundi(WildEncounters.now_min(v))
	if int(n["told"]) < 0:
		n["told"] = now - 60
	var night := floori(float(now - 720) / 1440.0)
	while HungryNight.quiet_night(v.session, v.local_slot, night):       # HARNESS: a night on which something is awake
		await _hour(12.0)
		await _hour(23.0)
		now = roundi(WildEncounters.now_min(v))
		night = floori(float(now - 720) / 1440.0)
	n.merge({"night": night, "walked_mm": 0, "n": 0, "out": false, "next_mm": 20000}, true)
	_bold = bold


var _bold := false


func _until_sign(i: int) -> int:
	i = await _go(i, 60.0, func() -> bool: return _pack() != null)
	if _pack() != null:
		_rec()["live"]["bold"] = _bold
	return i


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var lands := {"deepwood": ["wood_boar", "wood_wolves"], "taiga": ["wood_bear", "wood_wolves"], "witchwood": ["wood_dog"]}
	var right := true
	for b: String in lands:
		right = right and HungryNight.wood_kinds({}, b) == lands[b]
	_ok("WN1", right and HungryNight.wood_kinds({"monsters.pressure": "none"}).is_empty() and HungryNight.wood_kinds(JK.preset_rules("dark_age")).is_empty()
		and not HungryNight.wood_kinds(JK.preset_rules("old_empire")).is_empty() and HungryNight.kinds_for(JK.preset_rules("old_empire")).is_empty(), "the land and the rules say who is awake", lands)
	var p := QP.new(self, "we_wood_night")
	p.j = await ZJ.begin(self, "we_wood_night", "old_empire", 1, "market_craft", {"travel.encounter_rate": 0.0})
	p.v = p.j.get("v")
	v = p.v
	if not bool(p.j.get("ok", false)) or v == null or v.world.region == null:
		_ok("WN0", false, "New Journey boots with the country on", p.j.get("error", ""))
		quit(1)
		return
	await _frames(90)
	var hook := v.hud.shown_hook
	v.hud.shown_hook = func(t: String) -> void:
		said.append(t)
		if hook.is_valid():
			hook.call(t)
	wild = ValleyLife.of(v).provider("wild") as WildEncounters
	LJ.dry_sky(v)
	_find_way()
	print("     the wood's road: %d m from %s, woods %.2f" % [way.size() * 2, way[0] if not way.is_empty() else "-", HungryNight.woods_at(v, Vector3(way[0].x, 0, way[0].y)) if not way.is_empty() else -1.0])
	_counts()
	if way.size() < 90:
		_ok("WN3", false, "a wood with a road through it", way.size())
		quit(1)
		return
	# the first night: told, nothing before it
	await _hour(23.0)
	await _put(0)
	await _go(0, 4.0, func() -> bool: return int(_rec().get("told", -1)) >= 0)
	_ok("WN3", _said(HungryNight._w("told_wood_far")) and _pack() == null, "he is told first", said)
	await _the_watch(p)
	await _the_hunt(p)
	await _the_light(p)
	await _the_gallop(p)
	_hn().wood_on = false
	await _night(true)
	await _put(0)
	await _go(0, 40.0, func() -> bool: return _pack() != null)
	_ok("WN9", _pack() == null and not said.any(func(t: String) -> bool: return t == HungryNight._kw("wood_wolves", "sign")), "(planted) as it was, the same walk meets nothing")
	_hn().wood_on = true
	await _cost()
	_ok("WN0", p.trap.count == 0, "no SCRIPT ERROR", str(p.trap.lines.slice(0, 3)))
	print("WE WOOD NIGHT: %d/%d passed" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)


## Ten nights of a rider who goes every road of this country once in each (the seed's own draws; no body is moved).
func _counts() -> void:
	var under := 0.0
	for id: String in wild.roads(v):
		var r: Dictionary = wild.roads(v)[id]
		var s := float(r["s0"])
		while s < float(r["s1"]):
			var q := WildEncounters._road_xz(r, s)
			var p := Vector3(q.x, 0.0, q.y)
			under += 5.0 if HungryNight.woods_at(v, p) >= HungryNight.wood("woods_from", 0.35) and not HungryNight.in_the_lamps(v, p) else 0.0
			s += 5.0
	var ride := minf(under, 1500.0)                      # the wooded part of a long ride of some 4 km
	var by: Array = []
	for night in 10:
		var n := {"night": night, "n": 0, "walked_mm": 0}
		by.append(int(not HungryNight.quiet_night(v.session, v.local_slot, night) and _hn()._gap(v.session, v.local_slot, n, JK.overrides_of(v.session)) <= int(ride * 1000.0)))
	var sum := 0
	for x: int in by:
		sum += x
	_ok("WN2", sum >= 3 and sum <= 8 and int(HungryNight.wood("night_max", 0)) == 1, "over ten nights: some with one, some with none, never two", "%s, %.0f m of road under trees" % [by, under])


## What a look round costs while he walks under the trees at night (four a second; the worst of them, and the common one).
func _cost() -> void:
	await _night(false)
	await _put(0)
	var us: Array[int] = []
	for i in 60:
		_rec()["next_mm"] = 1 << 30
		_hn()._wait = 0.0
		var a := v.player_actor
		a.global_position.x += 0.3
		var t0 := Time.get_ticks_usec()
		_hn().on_valley_tick(v, 0.25)
		us.append(Time.get_ticks_usec() - t0)
	us.sort()
	_ok("WN10", us[30] < 4000, "a look round costs little", "common %d us, worst %d us, on a full box" % [us[30], us[59]])


func _the_watch(p: Object) -> void:
	await _night(false)
	await _put(0)
	var i := await _until_sign(0)
	var b := _pack()
	if b == null:
		_ok("WN3", false, "something is there", _rec())
		return
	var a := v.player_actor
	var kind := String(_rec()["live"]["kind"])
	var fwd := Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	var off := INF
	var fair := true
	for r: Dictionary in b.occupants:
		var q := b.cell_to_world(r.cell as Vector3)
		var to := Vector3(q.x - a.global_position.x, 0, q.z - a.global_position.z)
		fair = fair and not HungryNight.in_the_lamps(v, q) and (to.length() >= 50.0 or fwd.dot(to.normalized()) < 0.35)
		off = minf(off, float(wild.place_info(v, q)["dist"]))
	await _frames(3)
	_ok("WN3", _said(HungryNight._kw(kind, "sign")) and fair and off > 6.0, "a sign, and it is far off among the trees", "%s x%d, %.0f m off, %.0f m from the road" % [kind, b.occupants.size(), b.nearest_m(a.global_position), off])
	# F5 and F9 with it there
	var before := b.rows()
	await LJ.press(self, v, &"quick_save")
	await _frames(30)
	await _go(i, 2.0, func() -> bool: return false)
	await LJ.press(self, v, &"quick_load")
	await _frames(60)
	await _held()
	var c := _pack()
	var moved := 0.0
	if c != null:
		for k in mini(c.rows().size(), before.size()):
			moved = maxf(moved, HungryNight._at(before[k]["at"]).distance_to(HungryNight._at(c.rows()[k]["at"])))
	_ok("WN5", c != null and c != b and c.rows().size() == before.size() and moved < 12.0 and v.world.wild_monsters.visitors.size() == 1, "a load brings the same one, once", "moved %.1f m" % moved)
	a = v.player_actor
	a.vitals.hp = a.vitals.max_hp
	var near := INF
	var t := 0
	while _pack() != null and t < 60 * 60 and i < way.size() - 3:
		var from := t
		i = await _go(i, 0.5, func() -> bool: return _pack() == null)
		t = from + 30
		if _pack() != null:
			near = minf(near, _pack().nearest_m(a.global_position))
	_ok("WN4", a.vitals.hp >= a.vitals.max_hp - 0.01 and near > 6.0 and near < 32.0 and _said(HungryNight._kw(kind, "watch")) and _said(HungryNight._kw(kind, "passed")), "on the road he is watched, and let go by", "nearest %.1f m, %s, %s" % [near, _hn().met, said])


func _the_hunt(_p: Object) -> void:
	await _night(false)
	await _put(0)
	await _until_sign(0)
	var b := _pack()
	var a := v.player_actor
	if b == null:
		_ok("WN6", false, "something is there")
		return
	Input.action_press(&"move_forward")
	var took := 0
	while took < 60 * 60 and _pack() == b and a.vitals.hp >= a.vitals.max_hp:
		took += 1
		var best := Vector3.INF
		for r: Dictionary in b.occupants:
			var q := b.cell_to_world(r.cell as Vector3)
			if not best.is_finite() or q.distance_to(a.global_position) < best.distance_to(a.global_position):
				best = q
		v.player_ctrl.cam_yaw = atan2(-(best.x - a.global_position.x), -(best.z - a.global_position.z))
		await physics_frame
	Input.action_release(&"move_forward")
	_ok("WN6", a.vitals.hp < a.vitals.max_hp and bool(_rec().get("live", {}).get("bold", false)), "off the road, at them: they come, and hurt", "%.0f of %.0f after %.0f s" % [a.vitals.hp, a.vitals.max_hp, took / 60.0])
	a.vitals.hp = a.vitals.max_hp
	_hn()._drop(v, v.local_slot)
	_rec().erase("live")


func _the_light(_p: Object) -> void:
	await _night(true)
	var g := v.valley_gear.gear
	g.take_new(GearMaker.make(g.ledger.data, "torch", GearMaker.context(v.session, 1, "poor", 7), {}), false)      # HARNESS: a torch in his pack
	await _put(0)
	await _until_sign(0)
	var b := _pack()
	var a := v.player_actor
	if b == null:
		_ok("WN7", false, "something is there")
		return
	await _frames(20)
	var prompt := v.interact_prompt()
	await LJ.press(self, v, &"interact")
	await _frames(20)
	var near := INF
	for _i in 60 * 25:
		await physics_frame
		if _pack() == b:
			near = minf(near, b.nearest_m(a.global_position))
	_ok("WN7", prompt.to_lower().contains("torch") and WeHandLight.burning(v) and a.vitals.hp >= a.vitals.max_hp - 0.01 and near > 3.0 and near < 26.0 and int(_rec()["lit"]["until"]) == HungryNight.BURNS_ON,
		"a light keeps them off, and is not used up", [prompt, near, a.vitals.hp, _rec().get("lit")])
	WeHandLight.of(v).put_out()
	_hn()._drop(v, v.local_slot)
	_rec().erase("live")


func _the_gallop(_p: Object) -> void:
	await _night(true)
	var m := ValleyMounts.of(v)
	m.grant_horse(v.local_slot, "bramble", "earned")      # HARNESS: she is his, and here
	await _put(0)
	var up := {}
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		m.body(v.local_slot).mode = &"idle"
		m.body(v.local_slot).place(LJ.ground(v, v.player_actor.global_position + side), 0.0)
		await _frames(30)
		up = m.mount(v.local_slot)
		if bool(up["ok"]):
			break
	await _frames(60)
	if not m.is_mounted(v.local_slot):
		_ok("WN8", false, "in the saddle", up)
		return
	var i := await _until_sign(0)
	var b := _pack()
	var a := v.player_actor
	await _go(i, 40.0, func() -> bool: return _pack() == null or _rec().get("live", {}).has("end"))
	var how := String((_hn().met[-1] as Dictionary)["how"]) if not _hn().met.is_empty() else ""
	_ok("WN8", b != null and how in ["fled", "passed"] and a.vitals.hp > a.vitals.max_hp * 0.6, "a good horse leaves it behind", "%s, %.0f of %.0f" % [how, a.vitals.hp, a.vitals.max_hp])
	m.dismount(v.local_slot, true)
