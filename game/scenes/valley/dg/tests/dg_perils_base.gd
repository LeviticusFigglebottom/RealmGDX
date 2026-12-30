extends "res://scenes/valley/dg/tests/dg_alive_base.gd"
## Lane DG perils: what its end-to-end suites share. A place of three houses and a hearth raised by the works' own rules,
## named and fed (as in test_dg_alive_raid_e2e), and the days that go by.

const NAME := "Thornwick"

var hm: ValleyHamlet = null
var fire := Vector3.ZERO
var costs := {"come": 0, "body": 0, "run": 0, "answer": 0}      # the raid's dearest frame on the main thread, microseconds: they are planned; one body made; else


## Three houses of 4 x 4 m round a hearth in the open, a bed in each, with a name and food in the store.
func found() -> bool:
	hm = ValleyHamlet.of(lv)
	var o := await clear_ground(20.0, 16.0, 0.5, 66, 70.0)
	if not o.is_finite():
		ok("PLACE", "there is ground for a place", false, false)
		return false
	await stand(o + Vector3(10.0, 0.0, 14.0))
	stock(900)
	var all := raise(o, 2) and raise(o + Vector3(8.0, 0.0, 0.0), 2) and raise(o + Vector3(16.0, 0.0, 0.0), 2)
	for k in 3:
		all = put("bed", o + Vector3(8.0 * k + 3.0, 0.0, 1.0), 0) != 0 and all
	all = put("hearth", o + Vector3(11.0, 0.0, 11.0), 0) != 0 and all
	hm._kept_slot = -1
	fire = hm.survey(slot).get("hearth", Vector3.ZERO)
	var f := hm.found(slot, NAME)
	hm.act(slot, ValleyHamlet.ACT_GIVE, PackedInt64Array([0, 1500]))
	var p := hm.place(slot)
	ok("PLACE", "three houses and a hearth are a place with a name", all and bool(f["ok"]) and String(p.get("name", "")) == NAME, p.is_empty(), str(f))
	return bool(f["ok"])


func at_home() -> void:
	lv.player_actor.global_position = fire + Vector3(6.0, 0.2, 4.0)


## Out on the land, `m` metres from the hearth, where one can stand.
func far(m: float) -> void:
	for a in 24:
		var q := Vector2(fire.x, fire.z) + Vector2.from_angle(TAU * a / 24.0) * m
		var y := lv.world.ground_y_at(q.x, q.y)
		if lv.world.is_walkable(Vector3(q.x, y, q.y)):
			lv.player_actor.global_position = Vector3(q.x, y + 0.1, q.y)
			return


func pass_time(minutes: int) -> void:
	ValleyOrientation.pass_minutes(lv, minutes)
	await told_all()


## Until the place's news has been told.
func told_all() -> void:
	await frames(2)
	for _i in 600:
		if not hm._dirty:
			break
		await process_frame


## A day goes by, until six in the morning: as for one who sleeps the night.
func day() -> void:
	var m := posmod(6 * 60 - posmod(ValleyOrientation.visible_minute(lv), 1440), 1440)
	await pass_time(m if m > 0 else 1440)


func feed() -> void:
	if float(hm.place(slot)["food_days"]) < 30.0 or float(hm.place(slot)["food"]) < 400.0:
		hm.act(slot, ValleyHamlet.ACT_GIVE, PackedInt64Array([0, 600]))


## Days pass until `n` households live there. False when they have not come in `most` days.
func settle(n: int, most: int) -> bool:
	at_home()
	for d in most:
		if int(hm.place(slot)["households"]) >= n:
			print("  %d households after %d days, %d people" % [n, d, int(hm.place(slot)["population"])])
			return true
		feed()
		await day()
	return false


## The Chronicle's events of the place of one kind, newest last, among the last `back`.
func events(kind: int, back := 200) -> Array:
	var ch: Object = lv.session.chronicle
	return (ch.call(&"events_since", maxi(0, int(ch.call(&"event_count")) - back), 0.0, false) as Array).filter(func(e: Dictionary) -> bool:
		return int(e["kind"]) == kind and int(e["place"]) == int(hm.place(slot)["id"]))


## Whether `key`'s line about the place was told, among the last `back`.
func was_told(key: String, args: Dictionary = {}, back := 4) -> bool:
	args = args.duplicate()
	args["place"] = NAME
	var line := ValleyHamlet.word(key, args)
	return hm.told.slice(-back).any(func(r: Dictionary) -> bool: return String(r["text"]) == line)


func hold_still(on: bool) -> void:
	lv.set_process(not on)
	lv.set_physics_process(not on)
	hm.set_process(not on)


func _day() -> String:
	var t := int(lv.session.chronicle.call(&"get_tick"))
	return "day %d, minute %d" % [t / 1440, t % 1440]


var _still: StaticBody3D = null


## The engine's own arrears, outside the clock. A raid runs here frame after frame with no physics frame between, which no
## game does, and the first thing that touches a body's layer then pays for all that waited (42 ms at a wolf's death; with
## frames between 0.02 to 0.07 ms).
func _settle() -> void:
	if not is_instance_valid(_still):
		_still = StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		_still.add_child(c)
		_still.position = Vector3(0.0, -400.0, 0.0)
		lv.add_child(_still)
	var t := Clock.usec()
	_still.collision_layer = 2 if _still.collision_layer == 1 else 1
	t = Clock.usec() - t
	if t > 2000:
		print("  (info) the engine's bodies settled in %d us" % t)


## One frame of the raid's own, and what it costs.
func raid_tick(dt: float) -> void:
	var had := hm.raid.live.is_empty()
	var due := hm.raid._due.size() + hm.raid.stand._due.size()
	var day0 := _day()
	var kept0 := str(hm.raid.live.get("kept", "-"))
	HandBars.stats = {"ways": 0, "way_us_max": 0, "grids": 0, "grid_us_max": 0}
	_settle()
	WalkRound.own_frame = maxi(WalkRound.own_frame, 0) + 1
	var t := Clock.usec()
	hm.raid.tick(dt)
	t = Clock.usec() - t
	var what := "come" if had else ("body" if due > 0 else "run")
	if what == "run" and hm.raid.live.is_empty() and _day() != day0:
		what = "answer"                       # the raid's last frame: the Chronicle takes the answer, and a minute of the realm runs for it
	costs[what] = maxi(int(costs[what]), t)
	if t > 4000 and what != "body":
		print("  (info) a dear frame, %d us (%s): the Chronicle from %s to %s, kept %s, over %s; %s; %s" % [t, what, day0, _day(), kept0, hm.raid.live.is_empty(), str((hm.raid.live.get("men", []) as Array).map(func(m: Dictionary) -> String: return "%s:%s" % [m["job"], m["state"]])), str(HandBars.stats)])


## They come: found on the next look, and a body a frame.
func call_up() -> void:
	for _i in 8:
		raid_tick(2.0 if hm.raid.live.is_empty() else 0.0)


## Main thread, whoever else is on the box: nothing of the raid's own holds a frame up. The answer runs a minute of the
## realm in the frame it is given, as every deed does, so it may cost what a bare minute costs here on top.
func cost_row() -> void:
	var ch: Object = lv.session.chronicle
	var minute := 0
	for _i in 5:
		var t := Clock.usec()
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1)
		minute = maxi(minute, Clock.usec() - t)
	ok("COST", "a raid's own frames stay under 4 ms, its last one under that and a minute of the realm",
		int(costs["come"]) < 4000 and int(costs["run"]) < 4000 and int(costs["answer"]) < 4000 + minute, int(costs["run"]) <= 0,
		"us at most: planned %d, a body %d, the answer %d (a bare minute %d), else %d" % [costs["come"], costs["body"], costs["answer"], minute, costs["run"]])
