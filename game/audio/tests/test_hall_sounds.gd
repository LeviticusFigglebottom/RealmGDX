extends SceneTree
## The Flagon's own hall, a bench, and blood in the town, as they are heard (lane AU, batch 12). A journey from New Journey, with
## the world's sound on; asked is what the bridge and the layers played, not what a file says.
##   HL1  in the hall he is INSIDE, a room of its own size round him; its one fire is the hearth, and none that burns behind its walls
##        (planted: the list of fires as the world keeps it holds none of the hall)
##   HL2  rain is on the roof in there and in the street it is not; the room answers in the echo (planted: the same hour in the open)
##   HL3  a step is on wood on the floor, the stair and in the loft, not before the door (planted: the ground under the floor is no wood)
##   HL4  the sit key: a bench takes him and lets him go, once each; the ground takes him; his knees are heard with no foe there
##   HL5  guests who sit down and get up near him; their mugs are the hands' already; a far one is not heard, nor two in one look
##   HL6  one of the town struck down cries out and falls; the cut that kills is heard with no second fall; somebody who saw it cries;
##        one kneels by the dead; the purse is taken (planted: a body laid down out of a save falls without a sound)
##   godot --headless --path game --script res://audio/tests/test_hall_sounds.gd

const ScreenWordsT := preload("res://ui/kit/screen_words.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var fails := 0
var checks := 0
var v: LivingValley = null
var ws: WorldSound = null
var tf: TownFighters = null
var res: ValleyResidents = null
var heard: Array[Dictionary] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_WORLD_SOUND", "1")
	_run.call_deferred()


func ok(id: String, good: bool, what: String, got: Variant = "") -> void:
	checks += 1
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(got).left(600)])


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _deeds(cue := "") -> Array:
	return heard.filter(func(r: Dictionary) -> bool: return r["category"] == &"deed" and (cue == "" or String(r["cue"]) == cue))


func _names() -> Array:
	return heard.map(func(r: Dictionary) -> String: return "%s:%s" % [r["category"], r.get("cue", "")])


func _key(act: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = act
		e.pressed = down
		Input.parse_input_event(e)
		await _physics(4)


## Set down at `p` with its own height (the loft, the stair), and a moment for the facts to settle.
func _put(p: Vector3, look := Vector3.INF, n := 90) -> void:
	v.world.teleport_player(v.player_actor, p)
	v.player_actor.velocity = Vector3.ZERO
	if look.is_finite():
		LJ.face(v, look)
	await _physics(n)


func _run() -> void:
	LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	var j: Dictionary = await LJ.begin(self, "hall_sounds")
	v = j.get("v")
	if not bool(j.ok):
		ok("HL0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _physics(20)
	ws = WorldSound.of(v)
	tf = v.town_fighters()
	res = v.ai_director.residents
	ok("HL0", ws != null and FlagonDoor.of(v).own_hall(), "the world's sound is on and the hall is the town's own")
	if ws == null:
		quit(1)
		return
	v.audio_bridge.bridge_event.connect(func(r: Dictionary) -> void: heard.append(r))
	(ws.layer(&"people") as Node).call(&"load_all")
	await _facts()
	await _rain()
	_steps()
	await _seat()
	_guests()
	await _blood()
	heard.clear()
	LJ.finish(self, j)
	await _physics(10)
	print("HALL SOUNDS: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _hall() -> Dictionary:
	return FlagonDoor.of(v).entry()


## A place on the hall's floor: metres from its middle to its right as one looks in at the door, and towards the door.
func _in(side: float, out: float) -> Vector3:
	var e := _hall()
	var od: Vector3 = e["out_dir"]
	return (e["room_center"] as Vector3) + Vector3(-od.z, 0.0, od.x) * side + od * out + Vector3.UP * 0.05


func _facts() -> void:
	var e := _hall()
	var f := ws.facts
	var bad: Array = []
	for at: Vector2 in [Vector2(0.0, 2.6), Vector2(1.6, 0.0), Vector2(-1.6, 0.6), Vector2(0.0, -2.4)]:
		await _put(_in(at.x, at.y))
		print("INFO HL1 at %s: %s fires %s hearth %s" % [at, f.row(), f.fires, f.hearth])
		if f.place != SoundFacts.INSIDE or f.room_m > 9.0 or f.fires.size() != 1 or not (f.fires[0] as Vector3).is_equal_approx(e["fire"]):
			bad.append([at, f.place, f.roof, f.walls, f.room_m, f.fires])
	ok("HL1", bad.is_empty(), "wherever he stands in the hall he is inside, and its fire is the one that burns", bad)
	var fire: Vector3 = e["fire"]
	ok("HL1", bool(v.world.landscape.in_tavern(fire)) and v.world.fire_sources.all(func(p: Vector3) -> bool: return p.distance_to(fire) > 6.0) and v.world.campfires.all(func(p: Vector3) -> bool: return p.distance_to(fire) > 6.0),
		"planted: in the world's own list, which is what the ear had, there is no fire in the hall", v.world.fire_sources.size())
	await _physics(60)
	var on: Array = (ws.layer(&"fires").get(&"burning") as Array).filter(func(b: Dictionary) -> bool: return float(b["lin"]) > 0.0 and (b["player"] as AudioStreamPlayer3D).playing)
	ok("HL1", on.size() == 1 and (on[0]["at"] as Vector3).is_equal_approx(fire), "and it is heard from its hearth", on.map(func(b: Dictionary) -> Array: return [b["at"], b["lin"]]))


## How loud a layer of the places stands, 0 when it does not sound.
func _layer(key: String) -> float:
	for l: Variant in ws.layer(&"places").get(&"loops"):
		if String((l as Object).get(&"layer")) == key:
			return float((l as Object).get(&"weight")) * float((l as Object).get(&"level"))
	return 0.0


func _rain() -> void:
	v.set_live_weather("rain")
	var e := _hall()
	var till := 0
	await _put(_in(0.0, 1.5), Vector3.INF, 60)
	till = Time.get_ticks_msec() + 45000           # (by the clock: the fades run in seconds, and frames may be short)
	while Time.get_ticks_msec() < till:
		await process_frame
		if _layer("rain_roof") > 0.3:
			break
	var room: PackedFloat64Array = ws.layer(&"places").get(&"_space")
	var inside := {"roof": _layer("rain_roof"), "wet": room[3], "rain": ws.facts.rain, "place": ws.facts.place}
	var hum := {}
	for l: Variant in ws.layer(&"places").get(&"loops"):
		hum[String((l as Object).get(&"layer"))] = snappedf(float((l as Object).get(&"weight")) * float((l as Object).get(&"level")), 0.01)
	print("INFO HL2 in the hall: %s, layers %s" % [inside, hum])
	await _put((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 14.0, Vector3.INF, 60)
	till = Time.get_ticks_msec() + 45000           # (by the clock: the fades run in seconds, and frames may be short)
	while Time.get_ticks_msec() < till:
		await process_frame
		if _layer("rain_roof") < 0.02:
			break
	room = ws.layer(&"places").get(&"_space")
	var outside := {"roof": _layer("rain_roof"), "wet": room[3], "rain": ws.facts.rain, "place": ws.facts.place}
	ok("HL2", float(inside["rain"]) > 0.05 and float(inside["roof"]) > 0.1 and float(inside["wet"]) > 0.02, "it rains and he hears it on the roof, in a room that answers", inside)
	ok("HL2", float(outside["rain"]) > 0.05 and float(outside["roof"]) < 0.02 and float(outside["wet"]) < float(inside["wet"]), "planted: the same rain in the open is on no roof", outside)
	v.set_live_weather("clear")
	await _physics(30)


func _steps() -> void:
	var pv := ws.layer(&"people")
	var e := _hall()
	var od: Vector3 = e["out_dir"]
	var floor_y := float(e["floor_y"])
	var on_stair := _in(-5.3, 0.0)
	var space := v.get_world_3d().direct_space_state
	var at: Dictionary = {"by the door": _in(0.0, 3.0), "by the tables": _in(-1.0, 0.0), "at the bar": _in(2.4, 1.0)}
	for side: float in [-5.3, 5.3]:                       # the stair stands along one of the side walls: where a foot meets it
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(_in(side, 0.0) + Vector3.UP * 3.0, _in(side, 0.0), 1))
		if not hit.is_empty() and (hit["position"] as Vector3).y > floor_y + 0.4:
			on_stair = hit["position"]
			at["raised, side %.0f" % side] = on_stair
	at["in the loft"] = Vector3(_in(0.0, 0.0).x, float(e["loft_y"]) + 0.05, _in(0.0, 0.0).z)
	var got: Dictionary = {}
	for k: String in at:
		got[k] = [String(pv.call(&"ground_at", at[k])), v._resolve_valley_surface(v.player_actor, at[k]) == int(VoxelPalette.Surface.WOOD)]
	ok("HL3", at.size() >= 5 and got.values().all(func(g: Array) -> bool: return g[0] == "wood" and g[1]), "wood on the floor, the stair and in the loft, to both who ask", got)
	var out := (e["door"] as Vector3) + od * 2.5
	out.y = v.world.ground_y_at(out.x, out.z) + 0.02
	ok("HL3", String(pv.call(&"ground_at", out)) != "wood", "not before the door", pv.call(&"ground_at", out))
	ok("HL3", ValleyGround.surface_at(v.world, at["by the tables"]) != VoxelPalette.Surface.WOOD, "planted: whoever asks for the ground there gets what lies under the boards", ValleyGround.surface_at(v.world, at["by the tables"]))


func _seat() -> void:
	var a := v.player_actor
	var places := v.ai_director.places
	var sat := false
	for sid: String in places.seat_order["inn_tables"]:
		var s: Dictionary = places.seats[sid]
		if String(s["holder"]) != "":
			continue
		var c := Vector3((s["pos"] as Vector2).x, float(_hall()["floor_y"]) + 0.05, (s["pos"] as Vector2).y)
		for k in 16:
			var o := Vector2.from_angle(k * TAU / 16.0) * 0.95
			await _put(c + Vector3(o.x, 0.0, o.y), c, 8)
			if not BenchSeat.jammed(a) and a.is_on_floor() and not ValleySeats.near(v).is_empty():
				sat = true
				break
		if sat:
			break
	ok("HL4", sat, "a free place on a bench of the hall")
	heard.clear()
	await _key(&"sit")
	for _i in 400:
		await _physics(1)
		if a.bench != null and a.bench.phase == BenchSeat.SITS:
			break
	await _physics(20)
	ok("HL4", a.on_seat() and _deeds().map(func(r: Dictionary) -> String: return r["cue"]) == ["bench_takes"], "the bench takes him", _names())
	await _key(&"sit")
	for _i in 400:
		await _physics(1)
		if a.bench == null:
			break
	ok("HL4", a.bench == null and _deeds().map(func(r: Dictionary) -> String: return r["cue"]) == ["bench_takes", "bench_lets_go"], "and lets him go, once each", _names())
	var e := _hall()
	await _put(LJ.ground(v, (e["door"] as Vector3) + (e["out_dir"] as Vector3) * 9.0), Vector3.INF, 30)
	heard.clear()
	a.command(&"sit", {"pose": &"sit_ground"})
	a.command(&"sit", {"pose": &"sit_ground"})
	await _physics(5)
	ok("HL4", _deeds("thud_cloth").size() == 1, "down on the ground: once, however often it is asked", _names())
	a.command(&"sit", {"pose": &""})
	await _physics(5)
	ok("HL4", _deeds("pe_gear_leather").size() == 1, "and up", _names())
	heard.clear()
	a.command(&"yield", {})
	await _physics(5)
	ok("HL4", a.yielded and _deeds("thud_cloth").size() == 1, "on his knees with no foe there", _names())
	a.command(&"yield", {"rise": true})
	await _physics(5)
	ok("HL4", not a.yielded and _deeds("pe_gear_leather").size() == 1, "and off them", _names())


class Guest extends RefCounted:
	var pos := Vector3.ZERO
	var eid := 0
	var seated := false


func _guests() -> void:
	var pv := ws.layer(&"people")
	var ears: PeopleEars = pv.get(&"ears")
	var was := ears.folk.duplicate()
	var row: Array = []
	for i in 3:
		var g := Guest.new()
		g.eid = 900001 + i
		g.pos = ws.facts.pos + Vector3([2.0, 4.0, 30.0][i], 0.0, 0.0)
		row.append(g)
	ears.folk = row
	pv.call(&"_seats")
	heard.clear()
	pv.call(&"_seats")
	ok("HL5", heard.is_empty(), "who sits as he sat is not heard", _names())
	for g: Guest in row:
		g.seated = true
	pv.call(&"_seats")
	ok("HL5", _names() == ["deed:bench_takes"] and (heard[0]["pos"] as Vector3).distance_to(row[0].pos) < 0.6, "planted: two near him and one far sit down in one look, and one bench is heard, the nearest", _names())
	(row[1] as Guest).seated = false
	pv.call(&"_seats")
	ok("HL5", _names() == ["deed:bench_takes", "deed:bench_lets_go"], "and one gets up", _names())
	ears.folk = was
	var st: Dictionary = (pv.get(&"cfg") as Dictionary)["strokes"]
	ok("HL5", ["sit_drink", "stand_drink"].all(func(k: String) -> bool: return String(st[k]["cue"]) == "pe_tool_mug" and bool(pv.call(&"has_base", "pe_tool_mug"))), "a guest's mug on the board is a stroke of his own hand already")
	ok("HL5", res.agents.all(func(a: ValleyResidents.Agent) -> bool: return a.get(&"seated") is bool), "a townsman says whether he sits")


func _before(at: Vector3, m := 1.1) -> void:
	for k in 8:
		LJ.stand(v, at + Vector3(sin(k * TAU / 8.0), 0.0, cos(k * TAU / 8.0)) * m, at)
		await _physics(3)
		var p := v.player_actor.global_position
		if Vector2(p.x - at.x, p.z - at.z).length() < m + 0.3:
			break
	LJ.face(v, at)
	var eye := v.player_actor.global_position + Vector3.UP * 1.5
	v.player_ctrl.cam_pitch = -atan2(eye.y - at.y, maxf(Vector2(at.x - eye.x, at.z - eye.z).length(), 0.2))
	await _physics(2)


func _blow() -> void:
	v.player_actor.vitals.stamina = v.player_actor.vitals.max_stamina
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	Input.action_press(&"attack")
	await _physics(3)
	Input.action_release(&"attack")
	for _i in 120:
		await _physics(1)
		if v.player_actor.fsm.state == ActionFSM.State.IDLE:
			break


func _state(a: ValleyResidents.Agent) -> String:
	return String((tf.row_of(a.key).get("f", {}) as Dictionary).get("state", ""))


func _blood() -> void:
	v.ai_director.set_hour(20.0)                # they sit in the hall
	await _physics(240)
	var a: ValleyResidents.Agent = null
	for key: String in ["mags", "tobble", "wendel_marsh", "tessa_road", "brannoc"]:
		var x := res.agent(key)
		if x != null and x.phase == ValleyResidents.PH_AT and x.age != "youth" and not x.hidden_as_duelist and not res.external_hold.has(x.eid) and v.world.landscape.in_tavern(x.pos) and tf.dead.needed_by(key) == "":
			a = x
			break
	ok("HL6", a != null, "one of the house sits in the hall", res.agents.filter(func(x: ValleyResidents.Agent) -> bool: return v.world.landscape.in_tavern(x.pos)).map(func(x: ValleyResidents.Agent) -> String: return x.key))
	if a == null:
		return
	if v.fight_archetype(0) == "unarmed":
		v.action_select_weapon_slot(1)
		await _physics(40)
	heard.clear()
	for _i in 14:
		if _state(a) == "floored":
			break
		await _before(a.pos)
		await _blow()
		var r := tf.row_of(a.key)
		if not r.is_empty() and _state(a) != "floored":
			r["f"]["hp"] = minf(float(r["f"]["hp"]), 6.0)
	await _physics(90)
	print("INFO HL6 struck down: %s" % [_names()])
	ok("HL6", _state(a) == "floored" and (_deeds("actor_humanoid_hurt").size() == 1 or _names().has("layer:actor_humanoid_hurt")), "struck down, they cry out", [_state(a), v.fight_archetype(0)])
	var till := Time.get_ticks_msec() + 15000           # (by the clock: the fall is drawn in its own time)
	while _deeds("pe_fall").is_empty() and Time.get_ticks_msec() < till:
		await _physics(5)
	var fell := _deeds("pe_fall")
	ok("HL6", fell.size() == 1 and (fell[0]["pos"] as Vector3).distance_to(a.pos) < 1.5, "and their body meets the floor", fell.map(func(r: Dictionary) -> float: return (r["pos"] as Vector3).distance_to(a.pos)))
	heard.clear()
	tf.said.clear()
	for _i in 20:                              # (the watch and their friends strike at him meanwhile, and a cut that is parried or reeled out of is none)
		if tf.dead.fallen().has(a.key):
			break
		for e: int in tf.rows.keys():
			if e != a.eid and is_instance_valid(tf.rows[e]["f"].get("actor")):
				tf.rows[e]["f"]["aggro"] = false
				tf.rows[e]["f"]["state"] = "idle"
		if _state(a) == "floored":
			tf.row_of(a.key)["f"]["state_t"] = 0.0           # (they would come to after 40 s)
		ValleyLaw.of(v.session).answer_all(0)
		if v._deeds_presenter() != null and v._deeds_presenter().is_card_open():
			v._deeds_presenter().close_card()
		var f: Dictionary = tf.row_of(a.key).get("f", {})
		if f.is_empty():
			break
		await _before(TownDead.middle(f))
		await _blow()
	print("INFO HL6 killed: %s" % [_names()])
	ok("HL6", tf.dead.fallen().has(a.key) and _names().has("layer:groan"), "the cut that kills is heard, and the last breath", _state(a))
	ok("HL6", _deeds("pe_fall").is_empty(), "who lies there falls no second time", _deeds("pe_fall").size())
	var keepers := range(1, 3).map(func(n: int) -> String: return ScreenWordsT.w("valley.town_fighters.keeper_%d" % n))
	ok("HL6", tf.said.any(func(w: String) -> bool: return w in keepers) and _deeds("pe_alarm_shout").is_empty(), "the keeper cries murder over her own floor, with her own voice, and nobody besides her", [tf.said, _deeds("pe_alarm_shout").size()])
	for _i in 900:
		if tf.runs.values().any(func(x: Dictionary) -> bool: return String(x["what"]) == "kneel" and (x["a"] as ValleyResidents.Agent).pose_kind == &"kneel"):
			break
		await _physics(1)
	ok("HL6", _deeds("thud_cloth").size() == 1, "one kneels by the dead: once", [tf.runs.values().map(func(x: Dictionary) -> String: return "%s %s" % [(x["a"] as ValleyResidents.Agent).key, x["what"]]), _names()])
	if not tf.dead.bodies.has(a.key):
		return
	heard.clear()
	tf.dead.search(a.key)
	tf.dead.search(a.key)
	ok("HL6", _deeds("hand_lift").size() == 1, "the purse is taken, once", _names())
	heard.clear()
	var lies: Dictionary = tf.dead.bodies[a.key]
	tf.dead.bodies.erase(a.key)
	tf._enc().remove_battle_fighter(String(lies["id"]))
	for _i in 240:
		await _physics(1)
		if tf.dead.bodies.has(a.key):
			break
	await _physics(90)
	ok("HL6", tf.dead.bodies.has(a.key) and _deeds("pe_fall").is_empty(), "planted: a body laid down out of the save is there and has made no sound", _names())
	# (the same event of the same body, once it counts among the fallen, is heard: it is the state that holds it back)
	(tf.dead.bodies[a.key]["actor"] as EncounterActor).anim_event.emit(&"body_fall", {})
	ok("HL6", _deeds("pe_fall").size() == 1, "and the ear was open for it", _names())
	await _in_the_street(a)


## Murder out of doors, where no keeper calls: told as TownDead tells it, with two who saw it and stand by.
func _in_the_street(victim: ValleyResidents.Agent) -> void:
	var out := LJ.ground(v, (_hall()["door"] as Vector3) + (_hall()["out_dir"] as Vector3) * 14.0)
	await _put(out, Vector3.INF, 20)
	for y: Dictionary in tf.runs.values():               # those who ran from the hall are done running
		res.external_hold.erase((y["a"] as ValleyResidents.Agent).eid)
	tf.runs.clear()
	var saw: Array = []
	for x: ValleyResidents.Agent in res.agents:
		if saw.size() < 2 and x != victim and x.age == "adult" and not tf.rows.has(x.eid) and not tf.runs.has(x.eid) and not x.hidden_as_duelist and not res.external_hold.has(x.eid) \
				and not tf._is_guard(x) and tf._pid(x) != 0 and x.key != "marta_quillfeather":
			x.phase = ValleyResidents.PH_AT
			x.pos = out + Vector3(3.0 + saw.size(), 0.0, 0.0)
			saw.append(x)
	var rec := {"event": 0, "witnesses": saw.map(func(x: ValleyResidents.Agent) -> int: return tf._pid(x))}
	var was := victim.pos
	victim.pos = out + Vector3(1.0, 0.0, 0.0)
	heard.clear()
	tf._alarm(rec, victim, false)
	ok("HL6", saw.size() == 2 and _deeds("pe_alarm_shout").is_empty() and saw.any(func(x: ValleyResidents.Agent) -> bool: return tf.runs.has(x.eid)), "planted: a blow and no murder makes them run without that cry",
		[saw.map(func(x: ValleyResidents.Agent) -> Array: return [x.key, tf.runs.has(x.eid), tf.rows.has(x.eid)]), _names()])
	for x: ValleyResidents.Agent in saw:
		tf.runs.erase(x.eid)
		res.external_hold.erase(x.eid)
		x.phase = ValleyResidents.PH_AT
	tf._alarm(rec, victim, true)
	victim.pos = was
	ok("HL6", _deeds("pe_alarm_shout").size() == 1, "murder in the street: one of the two who saw it cries out, the other only runs", _names())
