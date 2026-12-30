extends SceneTree
## Cloud SK magic, part river (docs/cloud/sk/reach/magic_river.md): the rules of ice on open water, of foes at the
## water, and of rot on the lock-up's bars, each at its consumer and without a valley: a made-up straight river 14 m wide
## (a ValleyWorld whose ground and water are two lines of code; its own ice questions are the real ones), the real
## SpellField, ValleyCombatEncounters, bridge and ValleyLaw. Lived from New Journey: test_sk_river, test_sk_bars.
##   RK1  a Frost Dart freezes a tongue of the river, water only; the ice bears (stand_y_at, water and foes' depth agree)
##   RK2  the other shapes: touch, fan, line and mantle take their own ground; a dart that meets no water freezes nothing
##   RK3  bounded: the sixth patch takes the first one's place, no patch past max_cells
##   RK4  it stays open over a foe who swims there and round a boat, and does not lie on a bank or in a dungeon
##   RK5  it goes by itself after lasts_s, and twice as long in the frost
##   RK6  heat takes the patch it touches, whole, and leaves the other; whoever stood on it is wet, chilled and in the water
##   RK7  a foe who hunts stops at the bank; over ice he comes across; round by the bridge where that is near
##   RK8  thawed under him: he strikes at nobody, swims back to the bank he came from, stands there, and gives up
##   RK8b a blow throws him over the ice's edge: he is as wet and as chilled as one it went from under
##   RK9  one who only goes home swims it at half his pace, and nobody walks on the bed
##   RK10 ice through the bridge's save and back, with the time it had left; a save without it is open water
##   RK11 the guard's hours: the same again for the same hour, all three by night, never dozing by day, at the rail when set to
##   RK12 the breakout in ValleyLaw: the rest and the watch's hold are owed, survive a save, and are served with the next time
## Planted faults: SK_MAGIC_FAULT=<path in walked.json>[=<json>] (sk_magic_journey.gd plant); the gate named must fail:
##   ice.shapes.bolt RK1, ice.shapes.wave RK2, ice.keep=9 RK3, ice.clear_m=0 RK4, ice.cold_mult=1 RK5, ice.melt.bolt=0 RK6,
##   ice.foes.wade_m=9 RK7, ice.foes.give_up_s RK8, bars.night.doze=0 or bars.back_pct=0 RK11. SK_RIVER_FAULT=save RK10 and RK12, =bed RK9, =edge RK8b
## Run: godot --headless --path game --script res://tests/sk/test_sk_river_keys.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const WIDE := 14.0

var checks := 0
var fails := 0


class MadeWorld:
	extends ValleyWorld

	func stand_y_at(x: float, z: float) -> float:
		var top: float = ice.top_at(x, z) if ice != null else -INF
		return top if top > -INF else ground_y_at(x, z)      # (the real one asks the landscape itself; this river is only here)

	func ground_y_at(x: float, z: float) -> float:
		if z > 100.0 and x < 0.0 and x >= -2.0:
			return -0.5                              # a low strand, where the water is not asked for
		if x < 0.0 or x >= WIDE:
			return 0.3
		return -0.7 if x < 1.0 or x >= WIDE - 1.0 else -2.6

	func query_water_y(p: Vector3) -> float:
		if ice != null and ice.covers(p):
			return super(p)
		return 0.0 if p.x >= 0.0 and p.x < WIDE else -INF


class FakeLive:
	extends RefCounted
	var rowboats := RowboatSim.new()


class FakeSession:
	extends RefCounted
	var game_session: GameSession = null
	var m9_spell_bridge: ValleyM9SpellBridge = null
	var active_settlement_id := 0
	var chronicle: Object = null
	var weather_sim := WeatherClimateSim.new()
	var livelihoods := FakeLive.new()


class FakeLv:
	extends Node3D
	var session: FakeSession = null
	var local_slot := 0
	var player_actor: RigActor = null
	var combat_encounters: ValleyCombatEncounters = null
	var world: ValleyWorld = null
	var _spells: ValleySpellCaster = null
	var _in_dungeon := false

	func fight_actor(_slot: int) -> RigActor:
		return player_actor


var lv: FakeLv
var field: SpellField
var ice: RiverIce
var enc: ValleyCombatEncounters
var hero: RigActor
var _n := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _foe(pos: Vector3) -> Dictionary:
	_n += 1
	var id := "river_foe_%d" % _n
	var f := {"id": id, "display_name": "Foe", "kind": "wolf", "hostile": true, "alive": true, "present": true, "hp": 500.0, "max_hp": 500.0,
		"poise": 50.0, "max_poise": 50.0, "armor_dr": 0.0, "blocking": false, "pos": pos, "radius": 0.45, "height": 1.6, "head_y": 1.4,
		"state": "chase", "stagger_t": 0.0, "loot_dropped": true, "hits_taken": 0, "aggro": true, "yaw": 0.0}
	enc._wolves.append(f)
	enc._targets_by_id[id] = f
	return f


func _clean() -> void:
	ice.clear()
	enc._wolves.clear()
	enc._targets_by_id.clear()
	field._st.clear()
	field._flights.clear()
	field._auras.clear()
	field._cast_due.clear()
	hero.global_position = Vector3(-2.0, 0.3, 0.5)
	lv.session.weather_sim.ambient_temp_dc = 160


func _cast(school: String, form: String, from: Vector3, to: Vector3) -> Dictionary:
	var log := field.strike(0, {"ok": true, "substance": school, "form": form, "modifiers": [], "intensity_mult": 1.0, "lifetime_mult": 1.0}, from, to)
	if form == "bolt":
		_time(2.0)
	return log


func _time(s: float, dt := 0.1) -> void:
	for _i in roundi(s / dt):
		field.tick(dt)


## A dart from the west bank into the water at x (z 0.5).
func _dart(x: float, school := "cold") -> Dictionary:
	return _cast(school, "bolt", Vector3(-2.0, 1.6, 0.5), Vector3(x, 0.0, 0.5))


## Steps one who hunts `goal` for `s` seconds at `v` m/s, as the encounters' tick does it (his own step, then the water).
func _hunt(f: Dictionary, goal: Vector3, s: float, v := 4.0, seen := Callable()) -> void:
	var fw := enc.water()
	for _i in roundi(s / 0.05):
		var was: Vector3 = f.pos
		var d := Vector3(goal.x - was.x, 0.0, goal.z - was.z) if goal != Vector3.INF else Vector3(-1, 0, 0)
		var pos := was
		if String(f.state) == "chase" and d.length() > 1.2:
			pos = was + d.normalized() * v * 0.05
		if String(f.state) == "return":
			pos = was + Vector3(-1, 0, 0) * v * 0.05
		pos = fw.step(enc, f, was, pos, goal if String(f.state) != "return" else Vector3.INF, v, 0.05)
		pos.y = fw.feet_y(pos, lv.world.stand_y_at(pos.x, pos.z))
		f.pos = pos
		if String(f.state) == "staggered" and not bool(f.get("in_water", false)):
			f.stagger_t = float(f.stagger_t) - 0.05
			if float(f.stagger_t) <= 0.0:
				f.state = "chase"
		if seen.is_valid():
			seen.call(f)


func _run() -> void:
	J.plant()
	lv = FakeLv.new()
	root.add_child(lv)
	var sess := FakeSession.new()
	sess.game_session = GameSession.new(7)
	sess.m9_spell_bridge = ValleyM9SpellBridge.new(7)
	lv.session = sess
	lv.world = MadeWorld.new()
	enc = ValleyCombatEncounters.new()
	enc.set_process(false)
	enc.set_physics_process(false)
	lv.add_child(enc)
	enc._world = lv.world
	lv.combat_encounters = enc
	hero = Rig.hero(lv, 0, 2201)
	hero.set_physics_process(false)
	lv.player_actor = hero
	field = SpellField.of(lv)
	ice = field.ice
	field.tick(0.01)
	await physics_frame
	_laid()
	_shapes()
	_bounds()
	_open_places()
	_clock()
	_heat()
	_hunted()
	_dunked()
	_thrown()
	_home()
	_saved()
	_guard()
	_owed()
	print("sk_river_keys: %d checks, %d failed" % [checks, fails])
	lv.world.free()
	lv.queue_free()
	await process_frame
	quit(1 if fails > 0 or checks < 13 else 0)


func _laid() -> void:
	_clean()
	var w := lv.world
	_dart(4.0)
	var cs := ice.cells().duplicate()
	var dry := cs.keys().filter(func(c: Vector2i) -> bool: return c.x < 0 or c.x >= int(WIDE))
	var body: Variant = ice.patches[0].get("body") if not ice.patches.is_empty() else null
	_cast("cold", "bolt", Vector3(-3.0, 1.9, 120.5), Vector3(1.6, 0.0, 120.5))
	var strand := ice.top_at(-0.5, 120.5) > -INF and ice.top_at(-1.5, 120.5) > -INF and ice.top_at(-2.5, 120.5) == -INF
	_gate("RK1", strand and cs.size() >= 12 and cs.size() <= 24 and dry.is_empty() and w.ice == ice and w.stand_y_at(4.0, 0.5) > 0.0 and w.query_water_y(Vector3(4.0, 0.05, 0.5)) == -INF \
		and w.query_water_y(Vector3(4.0, -1.5, 0.5)) == 0.0 and not enc.water().deep(4.0, 0.5) and enc.water().deep(9.0, 0.5) and body is StaticBody3D,
		"a dart of frost lays a tongue of ice that bears", "%d m2, top %.2f, under it still water %s" % [cs.size(), w.stand_y_at(4.0, 0.5), w.query_water_y(Vector3(4.0, -1.5, 0.5))])


func _shapes() -> void:
	var got := {}
	for form: String in ["touch", "cone", "wave", "aura"]:
		_clean()
		hero.global_position = Vector3(-0.5, 0.3, 0.5)
		hero.face_yaw = PI * 0.5
		var from := hero.global_position + Vector3(0.4, 1.2 if form != "wave" else 0.0, 0.0)
		_cast("cold", form, from, from + Vector3(4.0, -0.4 if form != "aura" else 0.0, 0.0))
		_time(0.5)
		var far := -1
		for c: Vector2i in ice.cells():
			far = maxi(far, c.x)
		got[form] = [ice.cells().size(), far]
	_clean()
	_cast("cold", "bolt", Vector3(-2.0, 1.6, 0.5), Vector3(-12.0, 0.3, 0.5))
	var none := ice.is_empty()
	_cast("charge", "bolt", Vector3(-2.0, 1.6, 0.5), Vector3(4.0, 0.0, 0.5))
	_gate("RK2", int(got.touch[0]) >= 2 and int(got.touch[1]) <= 3 and int(got.cone[1]) >= 3 and int(got.cone[0]) > int(got.touch[0]) and int(got.wave[1]) >= 7 and int(got.aura[0]) >= 4 and none and ice.is_empty(),
		"each shape its own ground, and nothing where there is no water or no cold", str(got))


func _bounds() -> void:
	_clean()
	for i in 6:
		var z := float(i) * 5.0
		_cast("cold", "bolt", Vector3(-2.0, 1.6, z + 0.5), Vector3(4.0, 0.0, z + 0.5))
	var first := ice.top_at(4.0, 0.5) > -INF
	var last := ice.top_at(4.0, 25.5) > -INF
	var big := {}
	for x in 14:
		for z in range(40, 60):
			big[Vector2i(x, z)] = true
	var p := ice.freeze(1, big, 0.0)
	_gate("RK3", ice.patches.size() == 6 and not first and last and (p.cells as Dictionary).size() == int(RiverIce.rules().get("max_cells", 0)),
		"five patches a caster, the oldest goes; a patch has its size", "%d patches, first %s, last %s, big %d" % [ice.patches.size(), first, last, (p.cells as Dictionary).size()])


func _open_places() -> void:
	_clean()
	var f := _foe(Vector3(4.5, -1.0, 0.5))
	f["in_water"] = true
	var b := (lv.session.livelihoods as FakeLive).rowboats
	b.spawn_boat(3, 0, Vector3(4.5, 0.0, 12.5))
	_dart(4.0)
	_cast("cold", "bolt", Vector3(-2.0, 1.6, 12.5), Vector3(4.0, 0.0, 12.5))
	var hole := ice.top_at(4.5, 0.5) == -INF
	var round_boat := b.boat_ids().size() == 1 and ice.top_at(4.5, 12.5) == -INF
	var beside := ice.top_at(2.5, 0.5) > -INF
	var under := ice.freeze(0, RiverIce.disc(Vector3(ValleyWorld.DUNGEON_WORLD_OFFSET.x, 0, 0), 3.0), 0.0)
	_gate("RK4", hole and round_boat and beside and under.is_empty(), "open over a swimmer and round a boat", "hole %s, boat %s, beside him ice %s" % [hole, round_boat, beside])
	for id: int in b.boat_ids():
		b.remove_boat(id)


func _clock() -> void:
	_clean()
	_dart(4.0)
	var lasts := float(ice.patches[0].left) + 2.0 if not ice.patches.is_empty() else 0.0
	_time(lasts - 4.0)
	var still := not ice.is_empty()
	_time(5.0)
	var gone := ice.is_empty() and lv.world.ice == null
	lv.session.weather_sim.ambient_temp_dc = -50
	_dart(4.0)
	var frost := float(ice.patches[0].left) + 2.0 if not ice.patches.is_empty() else 0.0
	_gate("RK5", still and gone and lasts > 40.0 and frost > lasts * 1.8, "it goes by itself, later in the frost", "%.0f s, in frost %.0f s" % [lasts, frost])


func _heat() -> void:
	_clean()
	_dart(4.0)
	_dart(10.5)
	var two := ice.patches.size() == 2
	var f := _foe(Vector3(4.2, lv.world.stand_y_at(4.2, 0.5), 0.5))
	var wind := hero.vitals.stamina
	var log := _dart(4.0, "heat")
	var st := field.statuses(String(f.id))
	var left_other := ice.patches.size() == 1 and ice.top_at(10.5, 0.5) > -INF
	var foe_fell := ice.fell.has(String(f.id))
	hero.global_position = Vector3(10.5, lv.world.stand_y_at(10.5, 0.5), 0.5)
	hero.vitals.limp = 0.0
	_cast("heat", "touch", hero.global_position + Vector3(0.3, 1.2, 0.0), hero.global_position + Vector3(1.4, 0.2, 0.0))
	_gate("RK6", two and int(log.get("thawed", 0)) == 1 and left_other and foe_fell and st.has("wet") and st.has("chilled") and String(f.state) == "staggered" \
		and ice.is_empty() and hero.vitals.limp > 1.0 and hero.vitals.stamina < wind, "heat takes what it touches, and whoever is on it",
		"two %s, thawed %s, he has %s; the hero limps %.0f s, wind %.0f -> %.0f" % [two, log.get("thawed", 0), st.keys(), hero.vitals.limp, wind, hero.vitals.stamina])


func _hunted() -> void:
	_clean()
	var goal := Vector3(16.0, 0.3, 0.5)
	var f := _foe(Vector3(-3.0, 0.3, 2.6))        # beside the line of the darts, or they would strike him
	_hunt(f, goal + Vector3(0.0, 0.0, 2.1), 4.0)
	var held: Vector3 = f.pos
	var wet := bool(f.get("in_water", false))
	for x: float in [3.0, 8.5, 12.5]:
		_dart(x)
	var on_ice := [false, false]
	_hunt(f, goal, 6.0, 4.0, func(r: Dictionary) -> void:
		if ice.top_at(r.pos.x, r.pos.z) > -INF:
			on_ice[0] = true
		if bool(r.get("in_water", false)):
			on_ice[1] = true)
	var over: Vector3 = f.pos
	var c := ValleyLandscapeBuilder.BRIDGE_CENTER
	_gate("RK7", held.x < 1.1 and not wet and on_ice[0] and not on_ice[1] and over.x > 13.0, "he stops at the bank, and comes over the ice",
		"held at %.1f, then over the ice to %.1f (bridge at %s is %.0f m off)" % [held.x, over.x, c, c.length()])


func _dunked() -> void:
	_clean()
	var goal := Vector3(16.0, 0.3, 0.5)
	var f := _foe(Vector3(-3.0, 0.3, 0.5))
	for x: float in [3.0, 8.5, 12.5]:
		_dart(x)
	for _i in 60:
		_hunt(f, goal, 0.05)
		if (f.pos as Vector3).x > 7.0:
			break
	var mid: Vector3 = f.pos
	var on := ice.top_at(mid.x, mid.z) > -INF
	_dart(mid.x, "heat")
	_dart(3.0, "heat")
	_dart(12.5, "heat")
	var swam := [false, true]
	_hunt(f, goal, 0.5, 4.0, func(r: Dictionary) -> void:
		swam[0] = swam[0] or bool(r.get("in_water", false))
		swam[1] = swam[1] and String(r.state) == "staggered")
	_hunt(f, goal, 7.0)
	var back: Vector3 = f.pos
	var before := enc.water().gives_up(f)
	_hunt(f, goal, 9.0)
	_gate("RK8", on and swam[0] and swam[1] and not bool(f.get("in_water", false)) and back.x < 1.1 and not before and enc.water().gives_up(f), "thawed under him he swims back, stands and gives up",
		"at %.1f on ice %s, swam %s; back at %.1f; cut off %.1f s" % [mid.x, on, swam, back.x, float(f.get("fw_cut", 0.0))])


func _thrown() -> void:
	_clean()
	if OS.get_environment("SK_RIVER_FAULT") == "edge":
		for c: Dictionary in ice.went_in.get_connections():
			ice.went_in.disconnect(c.callable)
	var goal := Vector3(16.0, 0.3, 0.5)
	var f := _foe(Vector3(-3.0, 0.3, 0.5))
	for x: float in [3.0, 8.5, 12.5]:
		_dart(x)
	for _i in 60:
		_hunt(f, goal, 0.05)
		if (f.pos as Vector3).x > 7.0:
			break
	var dry := field.statuses(String(f.id)).duplicate()
	enc.nudge_target(String(f.id), Vector3(0.0, 0.0, 3.0))
	_hunt(f, goal, 0.1)
	var st := field.statuses(String(f.id))
	var swims := bool(f.get("in_water", false))
	_hunt(f, goal, 9.0)
	_gate("RK8b", dry.is_empty() and swims and st.has("wet") and st.has("chilled") and not bool(f.get("in_water", false)) and ice.patches.size() == 3, "thrown over the edge he is in the water, wet and chilled, and swims out",
		"before %s, then %s, swims %s, out at %s, %d patches" % [dry.keys(), st.keys(), swims, f.pos, ice.patches.size()])


func _home() -> void:
	_clean()
	enc.water().on = OS.get_environment("SK_RIVER_FAULT") != "bed"
	var f := _foe(Vector3(16.0, 0.3, 0.5))
	f.state = "return"
	var low := [0.0]
	_hunt(f, Vector3.INF, 9.0, 4.0, func(r: Dictionary) -> void: low[0] = minf(low[0], r.pos.y))
	enc.water().on = true
	_gate("RK9", (f.pos as Vector3).x < 0.0 and low[0] > -1.2 and low[0] < -0.5, "one on his way home swims it", "at %.1f, lowest %.2f (the bed is at -2.6)" % [(f.pos as Vector3).x, low[0]])


func _saved() -> void:
	_clean()
	_dart(4.0)
	_time(20.0)
	var br := lv.session.m9_spell_bridge
	var was := ice.pack()
	var d: Dictionary = JSON.parse_string(JSON.stringify(br.export_state_dict()))
	if OS.get_environment("SK_RIVER_FAULT") == "save":
		d.erase("ice")
	var top := ice.top_at(4.0, 0.5)
	ice.clear()
	var none := br.export_state_dict().has("ice")
	var br2 := ValleyM9SpellBridge.new(7)
	var r := br2.import_state_dict(d)
	hero.global_position = Vector3(4.5, -0.3, 0.5)
	ice.restore(br2.world_ice)
	var now := ice.pack()
	var stands := hero.global_position.y >= top
	d.erase("ice")
	br2.import_state_dict(d)
	_gate("RK10", bool(r.ok) and was.size() == 1 and now.size() == 1 and now[0].cells == was[0].cells and absi(int(now[0].left_ms) - int(was[0].left_ms)) < 1500 \
		and is_equal_approx(ice.top_at(4.0, 0.5), top) and stands and not none and br2.world_ice.is_empty(), "ice is saved, and whoever stood on it stands on it",
		"%s -> %s ms, stands %s" % [was[0].left_ms if not was.is_empty() else "-", now[0].left_ms if not now.is_empty() else "-", stands])


func _guard() -> void:
	var by := {"day": {}, "night": {}}
	var same := true
	for h in 24 * 60:
		var g := PrisonBars.guard_does(11, h * 60 + 3)
		same = same and g == PrisonBars.guard_does(11, h * 60 + 55)
		var k := "night" if posmod(h, 24) >= 21 or posmod(h, 24) < 5 else "day"
		by[k][g] = int(by[k].get(g, 0)) + 1
	var other := 0
	for h in 200:
		other += 1 if PrisonBars.guard_does(12, h * 60) != PrisonBars.guard_does(11, h * 60) else 0
	var rates := {"round": 0, "doze": 0, "first": 0}
	for h in 1000:
		rates.round += 1 if PrisonBars.finds(11, 0, h * 60, "round", false) == "back" else 0
		rates.doze += 1 if PrisonBars.finds(11, 0, h * 60, "doze", true) == "heard" else 0
		rates.first += 1 if PrisonBars.finds(11, 0, h * 60, "doze", false) != "" else 0
	var chance := absi(int(rates.round) - 200) < 60 and absi(int(rates.doze) - 400) < 70 and int(rates.first) == 0 and PrisonBars.finds(11, 0, 0, "rail", false) == "seen"
	_gate("RK11", chance and same and not (by.day as Dictionary).has("doze") and int(by.day.get("round", 0)) > 300 and int(by.night.get("doze", 0)) > 120 and int(by.night.get("rail", 0)) > 30 and other > 40 \
		and PrisonBars.guard_does(11, 700, 701) == "rail", "the guard's hours, and what he finds", "%s, found out in a thousand: %s, another journey differs in %d of 200" % [by, rates, other])


func _owed() -> void:
	var lw := ValleyLaw.new()
	lw.start_sentence(0, 6, "taken up")
	(lw._st(0)["sentence"] as Dictionary)["held_inv"] = {"grain": 3}
	lw.eat_bar(0)
	lw.caught_at_bars(0, 4, 6)
	var caught := lw.minutes_left(0) == 600 and int(lw.bars(0).eaten) == 0 and int(lw.bars(0).watched) == 360
	lw.eat_bar(0)
	var d1: Dictionary = JSON.parse_string(JSON.stringify(lw.to_dict(0)))
	var b := ValleyLaw.new()
	b.from_dict(0, d1)
	var kept := int(b.bars(0).eaten) == 1 and int(b.bars(0).watched) == 360
	b.break_out(0, Vector3.ZERO)
	var out := not b.serving(0) and b.owed_hours(0) == 10
	var d2: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict(0)))
	if OS.get_environment("SK_RIVER_FAULT") == "save":
		d2.erase("owed")
	var c := ValleyLaw.new()
	c.from_dict(0, d2)
	c.start_sentence(0, 5, "taken again")
	var sn := c.sentence(0)
	_gate("RK12", caught and kept and out and int(sn.get("hours", 0)) == 15 and int((sn.get("held_inv", {}) as Dictionary).get("grain", 0)) == 3 and c.owed_hours(0) == 0 \
		and ValleyLaw._crime_word("Vandalism", ValleyLaw.ESCAPE_SUBKIND) == PrisonBars.word("crime") and PrisonBars.word("crime") != "", "what he broke out of is owed and served with the next time",
		"caught %s, kept %s, out %s, then %s h with %s" % [caught, kept, out, sn.get("hours", 0), sn.get("held_inv", {})])
