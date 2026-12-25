extends SceneTree
## Cloud WE, rain and wind on burning buildings (docs/cloud/we/fire.md), on the valley's own matter sites.
## Rain, on the cottage of valley_magic_rig (the same heat put to it dry, in rain, in a storm):
##   R1  a fire set on the thatch under open sky dies back in a storm; the dry one has spread. PLANTED: with the drops
##       taken away the storm's fire is as big as the dry one's
##   R2  a fire in a room under the roof burns on in the same storm
##   R3  what the rain costs a step (reported; median gated)
## Wind, on the granary and cottage_e next to it (valley_site_plan.gd):
##   F1  which buildings a site can wake for lie in each other's reach (reported), and the granary's lee roof is known
##   F2  sparks warn first, then the next roof burns, 40 s and more after; the blame is the first fire's lighter's
##   F3  still air, and the wind the other way: nothing gathers. PLANTED: blown at it, it does
##   F4  water on the roof sets it back, and a Bold resident with a butt fetches it unasked
##   F5  while two buildings burn, a third gathers no heat (MAX_SITES)
##   F6  the same world, the same fire: the same second
##   godot --headless --path game --script res://scenes/valley/we/tests/test_we_fire_weather.gd

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
const LIGHTER := 7
const STEPS := 600

var checks := 0
var fails := 0
var reg: MatterRegistry
var data: MagicData


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func _initialize() -> void:
	reg = MatterRegistry.new().load_all()
	data = MagicData.new().load_all()
	_rain()
	_wind()
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


## Burning cells after STEPS under rain of strength `damp`, lit on the thatch, or in the room (`indoors`).
func _burn(damp: float, indoors: bool, drops := true) -> Dictionary:
	var r: RefCounted = Rig.new()
	r.setup({}, reg, data)
	var s: ValleyMatterSite = r.site
	var top := s.region.cell_to_world(Vector3(ValleySiteRain.roof_cell(s.region, Vector3(0.6, 0.0, 0.6))))
	s.region.add_heat(0, _in_room(s.region) if indoors else top, 4.0, 1200.0)
	s.rain_now = damp if drops else 0.0
	var us := PackedInt32Array()
	for k in STEPS:
		s.region.step_once()
		var t0 := Time.get_ticks_usec()
		s.rain.fall(s.region, s.rain_now)
		us.append(Time.get_ticks_usec() - t0)
	us.sort()
	var out := {"burning": s.burning_estimate(), "median_us": us[us.size() / 2], "p95_us": us[int(us.size() * 0.95)], "put_out": s.rain.put_out}
	print("  damp %.2f indoors %s drops %s: %s" % [damp, indoors, drops, out])
	r.free_all()
	return out


## Something of wood that stands under the roof with a metre of air over it.
func _in_room(r: MatterRegion) -> Vector3:
	for k in 200:
		var x := r.size.x / 2 + (k % 20) * 2 - 20
		var z := 40 + (k / 20) * 5
		var air := -1
		for y in range(r.size.y - 1, 8, -1):
			var m: int = r.sim.get_cell(Vector3i(x, y, z))
			if m == 0 or r.phase_of[m] > MatterRegion.PHASE_POWDER:
				air = air + 1 if air >= 0 else -1
			else:
				if air > 16 and r.fuel_of[m] > 0.0:
					return r.cell_to_world(Vector3(x + 0.5, y + 0.5, z + 0.5))
				air = 0                              # under something now
	return Vector3.ZERO


func _rain() -> void:
	var dry := _burn(0.0, false)
	var storm := _burn(0.85, false)
	var rain := _burn(0.55, false)
	var no_drops := _burn(0.85, false, false)
	_ok(float(storm.burning) < 0.1 * float(dry.burning) and float(rain.burning) < 0.35 * float(dry.burning),
		"R1 on the open thatch: %d burning dry, %d in rain, %d in a storm after 20 s" % [dry.burning, rain.burning, storm.burning])
	_ok(not float(no_drops.burning) < 0.1 * float(dry.burning), "R1 PLANTED: without the drops the storm's fire burns like the dry one (%d)" % no_drops.burning)
	var room := _burn(0.85, true)
	_ok(float(room.burning) > 200.0, "R2 lit in the room under the roof it burns on in the same storm (%d)" % room.burning)
	_ok(int(storm.median_us) < 1500, "R3 the rain on a burning house: median %d us, p95 %d us a step, inside the worker's step" % [storm.median_us, storm.p95_us])


func _caster(near: Vector3) -> ValleySpellCaster:
	var c := ValleySpellCaster.new().setup({registry = reg, data = data, knobs = {"sim.fire_response_delay_s": 1.0}})
	c.sync_build = true
	c.plan_sites = _plan()
	c.ground_fn = func(_x: float, _z: float) -> float: return 2.0
	c.register_player(0, LIGHTER, 0, func() -> Vector3: return near)
	return c


## The buildings of the walked valley's plan a site can be built for (the plan itself needs the whole land).
func _plan() -> Array:
	return [
		{id = "granary", kind = "structure", type = "granary", pos = Vector2(24.25, -19.75), rot = 3, seed = 13, half = Vector2(3.75, 3.9)},
		{id = "cottage_flagon", kind = "structure", type = "cottage", pos = Vector2(-32.0, -11.5), rot = 1, seed = 22, half = Vector2(3.1, 3.5)},
		{id = "cottage_nw", kind = "structure", type = "cottage", pos = Vector2(-27.0, 11.5), rot = 1, seed = 21, half = Vector2(3.1, 3.5)},
		{id = "cottage_n", kind = "structure", type = "cottage", pos = Vector2(-10.5, -33.0), rot = 0, seed = 22, half = Vector2(3.5, 3.1)},
		{id = "cottage_ne", kind = "structure", type = "cottage", pos = Vector2(10.5, -31.5), rot = 0, seed = 23, half = Vector2(3.5, 3.1)},
		{id = "cottage_e", kind = "structure", type = "cottage", pos = Vector2(32.75, -11.75), rot = 3, seed = 26, half = Vector2(3.1, 3.5)},
		{id = "cottage_s", kind = "structure", type = "cottage", pos = Vector2(-17.0, 21.5), rot = 2, seed = 23, half = Vector2(3.5, 3.1)},
		{id = "cottage_sw", kind = "structure", type = "cottage", pos = Vector2(-4.5, 25.5), rot = 1, seed = 21, half = Vector2(3.1, 3.5)},
	]


func _st(c: ValleySpellCaster, id: String) -> Dictionary:
	for st: Dictionary in c.plan_sites:
		if String(st.id) == id:
			return st
	return {}


## Seconds of sparks until the next roof takes fire, up to `max_s` (-1: it never did), with `reach`.
func _until(c: ValleySpellCaster, reach: Vector3, max_s: int) -> int:
	var got := [-1]
	var f := func(_r: Dictionary) -> void: got[0] = 0
	c.fire_wind.caught.connect(f)
	var at := -1
	for k in max_s:
		c.fire_wind.second(c, 1.0, reach)
		if got[0] == 0:
			at = k + 1
			break
	c.fire_wind.caught.disconnect(f)
	return at


func _wind() -> void:
	var plan := _plan()
	var pairs := []
	for a: Dictionary in plan:
		for b: Dictionary in plan:
			if String(a.id) < String(b.id):
				var g := ValleyFireWind.nearest_on(b, ValleyFireWind.nearest_on(a, b.pos)).distance_to(ValleyFireWind.nearest_on(a, b.pos))
				if g <= 14.0:
					pairs.append("%s-%s %.1f m" % [a.id, b.id, g])
	print("  roofs within the longest reach of each other: ", pairs)
	var toward := Vector3(8.5, 0.0, 8.0).normalized()            # from the granary to cottage_e
	_ok(ValleyFireWind.lee_of(plan, "granary", toward * 4.0) == PackedStringArray(["cottage_e"]), "F1 in a wind from the north-west the granary's sparks reach cottage_e")

	var c := _caster(Vector3(24.0, 2.0, -10.0))
	c.fire_wind.note_blaze("granary", Vector3(24.25, 6.0, -19.75), LIGHTER)
	_ok(_until(c, Vector3.ZERO, 60) < 0 and c.fire_wind.heat.is_empty() and c.sites.is_empty(), "F3 in still air nothing gathers, and no building is woken")
	c.fire_wind.blazes.clear()
	c.fire_wind.note_blaze("granary", Vector3(24.25, 6.0, -19.75), LIGHTER)
	_ok(_until(c, -toward * 10.0, 60) < 0 and c.fire_wind.heat.is_empty(), "F3 with the wind the other way nothing gathers")
	c.fire_wind.blazes.clear()
	c.fire_wind.note_blaze("granary", Vector3(24.25, 6.0, -19.75), LIGHTER)
	var told := []
	c.fire_wind.warned.connect(func(r: Dictionary) -> void: told.append(r))
	var t1 := _until(c, toward * 12.0, 119)
	_ok(t1 >= 40 and told.size() == 1 and String(told[0].id) == "cottage_e", "F3 PLANTED, F2: blown at it, the next roof takes fire after %d s, told once before (%s)" % [t1, told])
	var e: ValleyMatterSite = c.site_near(Vector3(32.75, 2.0, -11.75))
	_ok(e != null and e.site_id == "cottage_e", "F2 cottage_e woke as matter for it")
	for k in 240:
		c.step_once()
	var agents := e.watch.fires.values().map(func(f: Dictionary) -> int: return int(f.agent))
	_ok(not agents.is_empty() and agents.all(func(x: int) -> bool: return x == LIGHTER), "F2 the fire on it is blamed on whoever lit the first %s" % [agents])
	c.free()

	var c2 := _caster(Vector3(24.0, 2.0, -10.0))
	c2.fire_wind.note_blaze("granary", Vector3(24.25, 6.0, -19.75), LIGHTER)
	_ok(_until(c2, toward * 12.0, 119) == t1, "F6 the same world and fire: the same second")
	c2.free()

	# F4: a resident at the butt wets the roof while the sparks land on it.
	var c3 := _caster(Vector3(24.0, 2.0, -10.0))
	var s3 := c3.add_site({id = "cottage_e", kind = "cottage", seed = 26, xf = c3.site_xf(_st(c3, "cottage_e"))})
	c3.fire_wind.note_blaze("granary", Vector3(24.25, 6.0, -19.75), LIGHTER)
	c3.fire_wind.blazes[0].left = 1000.0
	c3.add_resident(31, s3.to_world(s3.butt + Vector3(0.0, -0.2, -1.0)), {bold = 80})
	var lit := [false]
	c3.fire_wind.caught.connect(func(_r: Dictionary) -> void: lit[0] = true)
	for k in 90 * 30:
		if k % 30 == 0:
			c3.fire_wind.second(c3, 1.0, toward * 12.0)
		c3.fire_wind._k = 0                       # this test keeps the seconds itself
		c3.step_once()
	_ok(s3.fire.wettings > 0 and not lit[0], "F4 a Bold resident wets the roof (%d times) and in 90 s it does not catch" % s3.fire.wettings)
	c3.free()

	# F5: two buildings burning, the third is left alone.
	var c4 := _caster(Vector3(24.0, 2.0, -10.0))
	for id: String in ["cottage_n", "cottage_ne"]:
		var st := _st(c4, id)
		var s4 := c4.add_site({id = id, kind = "cottage", seed = int(st.seed), xf = c4.site_xf(st)})
		s4.watch.fires[1] = {id = 1, pos = Vector3(0.0, 4.0, 0.0), w = 9.0, started = 0, agent = LIGHTER, act = &"spell.x", out_ticks = 0, instruments = [], detected = true, fought_by = {}}
	c4.fire_wind.note_blaze("granary", Vector3(24.25, 6.0, -19.75), LIGHTER)
	_ok(_until(c4, toward * 12.0, 100) < 0 and c4.fire_wind.heat.is_empty() and c4.sites.size() == ValleySpellCaster.MAX_SITES, "F5 with two buildings burning a third is spared")
	c4.free()
