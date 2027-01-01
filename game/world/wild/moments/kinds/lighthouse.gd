extends PlaceMoment
## The lighthouse, the night the lamp fails (GREAT_SIX.md 3). By day a can of oil goes up the stair, at a walk. Between nine and three the
## light goes out; the crank is turned by hand, in its own time: the pawl says when. By that light he sees a ship standing in, and the beam
## lies where he looks when he sets the shutter: on the reef, on the wreckers' fire, on her bows. She comes on while he works.
## Kept: `oil` 1 when the can is up; `dark` 1 from the hour the lamp fails (the body has no fire then). The ship is not kept: after a load, or
## when he has gone away, she is still out there, and it begins again.

const HULL := Vector2(2.6, 9.0)
const DECK_R := 2.375                     # where one walks round the lamp, from its middle

var carries := false
var glim := 0.0                           # how bright the lamp is: 1 when it was just turned
var turns := 0                            # good turns since the lamp failed
var turned_at := -99.0
var beam := Vector2.ZERO                  # where the light lies (ZERO: it is not set yet), a direction over the ground
var ship := -1.0                          # how far she has come, 0 .. 1 (-1: nobody has seen her)
var fled := -1.0                          # since when she has been turning away (-1: she stands in)
var rests: Dictionary = {}                # target -> seconds the light has lain on it
var over_at := -1.0
var _how := ""
var _fast := 0.0
var _clicked := false
var _told: Dictionary = {}
var _out := Vector2(0, -1)                # out to sea
var _wet := false
var _to_fire := Vector2.ZERO
var _toll := 0.0


func ready() -> void:
	carries = false
	glim = 0.0
	turns = 0
	turned_at = -99.0
	beam = Vector2.ZERO
	ship = -1.0
	fled = -1.0
	rests = {}
	over_at = -1.0
	_told = {}
	_seaward()
	_after()


# ------------------------------------------------------------------ where things are

func lamp_mid() -> Vector3:               # the middle of the lamp room's floor
	return _by_body(hook("stand:lamp"), Vector3(-2.25, 0.0, 0.0), over(-2.25, 13.0, 0.0))


func _by_body(h: Dictionary, by: Vector3, dflt: Vector3) -> Vector3:
	return (h["pos"] as Vector3) + by.rotated(Vector3.UP, yaw) if not h.is_empty() else dflt


func crank_at() -> Vector3:
	return lamp_mid() + Vector3(DECK_R, 0.0, 0.0).rotated(Vector3.UP, yaw)


## Where he stands to set the shutter: on the gallery toward the sea, clear of the crank and of the keeper.
func swing_at() -> Vector3:
	var want := local_way(_out)
	var a := atan2(want.y, want.x)        # 0 the crank's side, half a turn of the sun the keeper's
	var best := a
	var least := INF
	for q in 24:
		var b := float(q) * TAU / 24.0
		if absf(angle_difference(b, 0.0)) < 1.35 or absf(angle_difference(b, PI * 0.5)) < 0.7:
			continue
		if absf(angle_difference(b, a)) < least:
			least = absf(angle_difference(b, a))
			best = b
	return lamp_mid() + Vector3(cos(best), 0.0, sin(best)).rotated(Vector3.UP, yaw) * DECK_R


func local_way(v: Vector2) -> Vector2:
	return PoiBody.turn(v, -yaw)


func can_at() -> Vector3:
	return hook_at("act:oil", 1.0, 5.5)


static func on_ground(from: Vector3, way: Vector2, m: float) -> Vector3:
	return from + Vector3(way.x, 0.0, way.y) * m


func _water(p: Vector3) -> float:         # the water's face there, -INF where it is dry
	var w: Variant = lv.get(&"world")
	var reg: Variant = (w as Object).get(&"region") if w is Object else null
	if reg is Object and is_instance_valid(reg) and (reg as Object).has_method(&"water_y"):
		var y := float((reg as Object).call(&"water_y", p.x, p.z))
		if y > -1000.0:
			return y
	return -INF


## The sea: over the side where most water lies out there, else where the land lies lowest. And the shore the false light burns on.
func _seaward() -> void:
	var from := Vector3(mid.x, floor_y, mid.y)
	var best := -INF
	for q in 16:
		var a := float(q) * TAU / 16.0
		var way := Vector2(sin(a), cos(a))
		var wet := 0
		var low := 0.0
		for m: float in [70.0, 110.0, 160.0, 220.0, 280.0]:
			var p := on_ground(from, way, m)
			wet += int(_water(p) > -INF)
			low += floor_y - PlaceMoments.ground(lv, p)
		var k := float(wet) * 1000.0 + low - 0.01 * float(q)
		if k > best:
			best = k
			_out = way
			_wet = wet >= 3
	for a2: float in [0.8, -0.8, 1.1, -1.1, 0.65, -0.65]:
		var way2 := _out.rotated(a2)
		if _to_fire == Vector2.ZERO or _water(on_ground(from, _to_fire, rule("fire_m"))) > -INF and _water(on_ground(from, way2, rule("fire_m"))) == -INF:
			_to_fire = way2


func reef() -> Vector3:
	return _face(on_ground(Vector3(mid.x, floor_y, mid.y), _out, rule("reef_m")))


func fire() -> Vector3:
	return _face(on_ground(Vector3(mid.x, floor_y, mid.y), _to_fire, rule("fire_m")))


func _face(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(PlaceMoments.ground(lv, p), _water(p)), p.z)


## Where she is, and which way her bows look: in from far out on the side the false light draws her to, over the reef; or round, and away.
func ship_pos() -> Vector3:
	var from := Vector3(mid.x, floor_y, mid.y)
	var side := signf(_out.angle_to(_to_fire))
	var far := on_ground(from, _out.rotated(-0.42 * side), rule("ship_m"))
	var p := far.lerp(reef(), clampf(ship, 0.0, 1.0))
	if fled >= 0.0:
		p += Vector3(_out.x, 0.0, _out.y).rotated(Vector3.UP, 0.5 * side) * minf(fled * 5.0, 120.0)
	return _face(p)


func target(name: String) -> Vector3:
	return {"reef": reef(), "fire": fire(), "bow": ship_pos()}[name]


## What the light lies on: the nearest of the three within a few degrees, "" the dark water.
func lit_thing() -> String:
	if beam == Vector2.ZERO or glim < rule("dim"):
		return ""
	var best := ""
	var least := deg_to_rad(rule("aim_deg"))
	for t: String in ["reef", "fire", "bow"]:
		var d := target(t) - lamp_mid()
		var off := absf(beam.angle_to(Vector2(d.x, d.z)))
		if off < least:
			least = off
			best = t
	return best


## What has been settled (tests ask): the end that is on its way, or has come.
func how_it_goes() -> String:
	return _how if over_at >= 0.0 else String(end_row().get("id", ""))


# ------------------------------------------------------------------ the key

func failing() -> bool:
	return ended() == 0 and num("dark") == 1


func spots() -> Array:
	if ended() != 0 or over_at >= 0.0:
		return []
	var out: Array = []
	if num("oil") == 0:
		if carries:
			out.append({"key": "pour", "at": crank_at(), "text": word("pour")})
		else:
			out.append({"key": "oil", "at": can_at(), "text": word("oil")})
	elif not failing():
		out.append({"key": "wait", "at": can_at(), "text": word("wait")})
		out.append({"key": "try", "at": crank_at(), "text": word("crank")})
	else:
		out.append({"key": "crank", "at": crank_at(), "text": word("crank" if turns == 0 else "crank_on")})
		if turns >= int(rule("wake")):
			out.append({"key": "swing", "at": swing_at(), "text": word("swing")})
		out.append({"key": "wait", "at": can_at(), "text": word("wait")})
	return out


func use(key: String) -> void:
	match key:
		"oil":
			carries = true
			_fast = 0.0
			sound("hand_lift_1", can_at())
			show(word("keeper_title"), word("keeper"))
		"pour":
			carries = false
			gone("can")
			put("oil", 1)
			sound("pe_tool_pour_1", lamp_mid())
			show(word("up_title"), word("up"))
		"wait":
			say("called" if failing() else "not_yet")
		"try":
			sound("hand_wheel_1", crank_at(), -4.0)
			say("runs")
		"crank":
			_turn()
		"swing":
			beam = looks()
			sound("hand_metal_1", lamp_mid())
			if ship < 0.0:
				say("sweep")
			else:
				var t := lit_thing()
				say("on_" + t if t != "" else ("on_dark" if glim >= rule("dim") else "too_dim"))


## Is it the moment to turn again: the pawl has fallen, and the weight has not yet run down on it?
func due() -> bool:
	return time - turned_at >= rule("turn_s")


func _turn() -> void:
	if turns > 0 and not due():
		glim *= 0.4
		turned_at = time
		_clicked = false
		sound("pl_chain_2", crank_at(), 2.0, 1.3)
		say("slips")
		return
	turns += 1
	turned_at = time
	_clicked = false
	glim = minf(glim + rule("gives"), 1.0)
	sound("hand_wheel_%d" % (1 + turns % 2), crank_at(), 2.0)
	if turns == 1:
		sound("lamp_wakes_1", lamp_mid(), 2.0)
		say("wakes")
	elif turns == int(rule("wake")):
		ship = 0.0
		sound("pe_bell_small_1", lamp_mid() + (ship_pos() - lamp_mid()).normalized() * 20.0, -8.0, 0.8, 80.0)
		say("ship")


# ------------------------------------------------------------------ what goes on by itself

func near(dt: float, p: Vector3) -> void:
	if carries:
		_carry(dt, p)
	if ended() != 0:
		_lasting(dt, p)
		return
	if over_at >= 0.0:
		if time >= over_at:
			put("dark", 0)
			end(_how)
		return
	if num("oil") == 1:
		var night := in_hours()
		if night and num("dark") == 0:
			put("dark", 1)
			sound("torch_dies", lamp_mid(), 4.0, 0.7, 60.0)
			sound("pl_wind_high", lamp_mid(), 0.0, 1.0, 60.0)
			say("fails")
		elif not night and num("dark") == 1 and ship < 0.0:
			put("dark", 0)                  # by morning it has thought better of it; tomorrow is another night
	if not failing():
		return
	if flat(p, lamp_mid()) > rule("leaves_m") and turns > 0:       # he has gone down and away: she stands off, and it is all still to do
		again()
		return
	glim = move_toward(glim, 0.0, dt / rule("burns_s"))
	if turns > 0 and due() and not _clicked:
		_clicked = true
		sound("crank_click_%d" % (1 + turns % 3), crank_at(), 7.0, 1.0, 20.0)
	if ship >= 0.0:
		_stand_in(dt)
	_show_light()
	_show_sea()


func _stand_in(dt: float) -> void:
	var does: Dictionary = tale_row().get("beam", doc["beam"])
	var t := lit_thing()
	ship += dt / rule("comes_s") * (rule("blind_k") if _told.has("blind") else 1.0)
	if t != "":
		rests[t] = float(rests.get(t, 0.0)) + dt
		var what := String(does[t])
		if float(rests[t]) >= rule("rests_s") * (0.5 if what in ["", "blind"] else 1.0) and not _told.has(t):
			_told[t] = 1
			if what == "blind":
				_told["blind"] = 1
				say("blinds")
			elif what == "":
				say(t + "_no")
			else:
				_ends(what)
				return
	if ship >= 0.55 and not _told.has("half"):
		_told["half"] = 1
		sound("pl_surf", reef(), 4.0, 1.0, 150.0)
		say("closer")
	if ship >= 1.0:
		_ends("lost")


func _ends(how: String) -> void:
	_how = how
	over_at = time + rule("end_s")
	if how == "lost":
		sound("hull_rock", lamp_mid() + (reef() - lamp_mid()).normalized() * 25.0, 8.0, 1.0, 160.0)
	else:
		fled = 0.0
		sound("pe_cheer_1", lamp_mid() + (ship_pos() - lamp_mid()).normalized() * 25.0, -8.0, 0.9, 120.0)
	say("then_" + how)


func _carry(dt: float, p: Vector3) -> void:
	_fast = _fast + dt if legs() > rule("fast_mps") else maxf(_fast - dt, 0.0)
	if _fast > rule("fast_s") or flat(p, lamp_mid()) > rule("leaves_m"):
		carries = false
		gone("can")
		sound("pe_tool_pour_2", p, 2.0)
		say("spilt")
		return
	var f := looks()
	var q := p + Vector3(0.0, 0.55, 0.0) + Vector3(-f.y, 0.0, f.x) * 0.36
	thing("can", q, atan2(f.x, f.y), Vector2(0.35, 0.35), 0.7, func(c: PoiCanvas) -> void:
		c.disc("rust", c.cx, c.cz, 1.5, c.gy, c.gy + 3)
		c.fill("dark", c.cx - 1, c.gy + 4, c.cz, c.cx + 1, c.gy + 4, c.cz))


# ------------------------------------------------------------------ what is seen

func _show_light() -> void:
	if glim <= 0.02:
		gone("glim")
		_drop_beam()
		return
	lamp("glim", lamp_mid() + Vector3(0.0, 1.3, 0.0), "lamp", 3.2 * glim, 18.0)
	if beam == Vector2.ZERO:
		beam = Vector2(_out.x, _out.y)
	_show_beam()


func _drop_beam() -> void:
	gone("beam")


## The beam itself: a light that reaches the ship, and a pale cone one can see in the wet air.
func _show_beam() -> void:
	if not pm.pl.bodies.visuals:
		return
	var n := get_thing("beam")
	var col := pm.colour(self, "lamp")
	if n == null:
		n = Node3D.new()
		n.name = "beam"
		var s := SpotLight3D.new()
		s.name = "Spot"
		s.light_color = col
		s.shadow_enabled = false
		s.spot_range = rule("ship_m") * 1.2
		s.spot_angle = 5.0
		s.spot_attenuation = 0.4
		n.add_child(s)
		n.add_child(cone_node())
		node.add_child(n)
		_things["beam"] = n
	var from := lamp_mid() + Vector3(0.0, 1.35, 0.0)
	n.look_at_from_position(from, from + Vector3(beam.x * 170.0, -11.0, beam.y * 170.0), Vector3.UP)
	(n.get_node(^"Spot") as SpotLight3D).light_energy = 30.0 * glim
	((n.get_node(^"Cone") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(col, 0.07 * glim)


func _show_sea() -> void:
	if ship < 0.0:
		return
	var at_s := ship_pos()
	var was := get_thing("ship")
	var go := at_s - was.global_position if was != null else reef() - at_s
	var y := atan2(go.x, go.z) if Vector2(go.x, go.z).length() > 0.0005 else (was.global_rotation.y if was != null else 0.0)
	_ship("ship", at_s + Vector3(0.0, 0.25 * sin(time * 0.7), 0.0), y)
	if not has_thing("false_fire"):
		thing("false_fire", fire(), 0.0, Vector2(0.8, 0.8), 2.4, func(c: PoiCanvas) -> void:
			c.fill("timber", c.cx, c.gy, c.cz, c.cx, c.gy + 11, c.cz)
			lump(c, "ember", Vector3(0.0, 1.6, 0.0), Vector3(0.35, 0.3, 0.35))
			c.flame(Vector3(0.0, 1.8, 0.0), 0.9))
	lamp("false_glow", fire() + Vector3(0.0, 2.2, 0.0), "ember", 2.6, 14.0)


## Whole where there is water under her; over dry land only her lantern, as one sees a ship by night.
func _ship(name: String, p: Vector3, turn_y: float) -> void:
	var pale := bool(tale_row().get("pale", false))
	var dark := bool(tale_row().get("no_light", false))
	if not _wet:
		thing(name, p + Vector3(0.0, 6.0, 0.0), turn_y, Vector2(0.4, 0.4), 0.8, func(c: PoiCanvas) -> void:
			c.fill("dark" if dark else ("glow" if pale else "lamp"), c.cx - 1, c.gy, c.cz - 1, c.cx, c.gy + 2, c.cz))
		return
	thing(name, p, turn_y, HULL, 13.0, func(c: PoiCanvas) -> void:
		draw_ship(c, pale, dark), false, 1)


static func draw_ship(c: PoiCanvas, pale: bool, dark: bool) -> void:
	var wood := "bone" if pale else "timber"
	var skin := "bone" if pale else "plank"
	for k in range(-62, 63):               # a round-bellied ship: full before the mast, drawn in aft, bows and stern standing up
		var t := float(k) / 62.0
		var w := 2.1 * sqrt(maxf(1.0 - pow(absf(t), 2.6), 0.0)) * (0.92 if t < 0.0 else 1.0)
		var hw := c.vn(w)
		var top := 1.5 + 1.5 * t * t + (0.5 if t < -0.7 else 0.0)
		for y in range(-3, c.vn(top) + 1):
			var in_ := int(maxf(3.0 - float(y + 3), 0.0) * 1.6)
			if hw - in_ < 1:
				continue
			c.fill(skin if (y / 2) % 2 == 0 else wood, c.cx - hw + in_, c.gy + maxi(y, 0), c.cz + k, c.cx - hw + in_ + 1, c.gy + maxi(y, 0), c.cz + k)
			c.fill(skin if (y / 2) % 2 == 0 else wood, c.cx + hw - in_ - 1, c.gy + maxi(y, 0), c.cz + k, c.cx + hw - in_, c.gy + maxi(y, 0), c.cz + k)
		if hw > 2:
			c.fill(skin, c.cx - hw + 2, c.gy + 8, c.cz + k, c.cx + hw - 2, c.gy + 8, c.cz + k)
	for m: Vector2 in [Vector2(1.6, 11.5), Vector2(-4.2, 8.6)]:       # two masts, a square sail on each, bellied by the wind from astern
		var z := c.vk(m.x)
		c.fill(wood, c.cx - 1, c.gy + 8, z - 1, c.cx, c.gy + c.vn(m.y), z)
		var hw2 := c.vn(m.y * 0.17)
		for y2 in range(c.vn(m.y * 0.38), c.vn(m.y * 0.88)):
			var u := (float(y2) / float(c.vn(m.y)) - 0.38) / 0.5
			var belly := int(5.0 * sin(u * PI))
			if pale and c.h(y2 / 5, int(m.x) + 9, 3) < 0.25:
				continue
			c.fill("canvas" if not pale else "bone", c.cx - hw2, c.gy + y2, z + 1 + belly, c.cx + hw2, c.gy + y2, z + 1 + belly)
		c.fill(wood, c.cx - hw2 - 1, c.gy + c.vn(m.y * 0.89), z, c.cx + hw2 + 1, c.gy + c.vn(m.y * 0.89), z)
	bar(c, wood, Vector3(0.0, 2.8, 7.4), Vector3(0.0, 4.3, 8.8))
	if not dark:
		c.fill("glow" if pale else "lamp", c.cx - 1, c.gy + 27, c.cz - 60, c.cx + 1, c.gy + 30, c.cz - 58)


# ------------------------------------------------------------------ what is there for good

## Over the tower's door hangs what came of it; and where there is water, she lies in the bay, or on the reef.
func _after() -> void:
	if ended() == 0:
		return
	var how := String(end_row()["id"])
	var door := hook("way:1")
	if door.is_empty():
		return
	var out := Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, yaw)
	var pale := bool(tale_row().get("pale", false))
	thing("board", (door["pos"] as Vector3) + out * 0.62 + Vector3(0.0, 2.75, 0.0), yaw, Vector2(1.1, 0.25), 0.7, func(c: PoiCanvas) -> void:
		c.fill("bone" if pale else "plank", c.cx - 7, c.gy, c.cz, c.cx + 7, c.gy + 3, c.cz)
		for q in 9:                        # her name, in paint that has seen weather
			if c.h(q, 3, 5) < 0.85:
				c.fill("dark", c.cx - 5 + q + q / 4, c.gy + 1, c.cz + 1, c.cx - 5 + q + q / 4, c.gy + 1 + int(c.h(q, 4) * 1.9), c.cz + 1), false, 1)
	var by := (hook("way:0")["pos"] as Vector3) + Vector3(1.9, 0.0, -0.6).rotated(Vector3.UP, yaw)
	if how == "seen":                     # their basket, brought up from the shore and never lit again
		thing("basket", foot(by), yaw, Vector2(0.6, 0.6), 1.4, func(c: PoiCanvas) -> void:
			c.ring("rust", c.cx, c.cz, 3.4, 2.4, c.gy, c.gy + 1)
			c.ring("rust", c.cx, c.cz, 3.4, 2.4, c.gy + 5, c.gy + 5)
			for q in 6:
				var a := float(q) * TAU / 6.0
				c.fill("rust", c.cx + roundi(sin(a) * 3.0), c.gy, c.cz + roundi(cos(a) * 3.0), c.cx + roundi(sin(a) * 3.0), c.gy + 6, c.cz + roundi(cos(a) * 3.0)))
	elif how == "lost":                   # her bell, on a post of her own oak
		thing("bell", foot(by), yaw, Vector2(0.7, 0.4), 2.2, func(c: PoiCanvas) -> void:
			c.fill("timber", c.cx - 4, c.gy, c.cz, c.cx - 3, c.gy + 15, c.cz + 1)
			c.fill("timber", c.cx - 4, c.gy + 14, c.cz, c.cx + 3, c.gy + 15, c.cz)
			c.cone("rust", c.cx + 1, c.cz, c.gy + 9, 4, 2.4, 1.0))
	if not _wet:
		return
	if how == "lost":
		var y := atan2(_out.x, _out.y) + 0.7
		thing("wreck", reef() + Vector3(0.0, -0.6, 0.0), y, Vector2(2.8, 7.0), 5.0, _draw_wreck, false, 1)
	elif bool(end_row().get("anchors", false)):
		_ship("anchored", _face(on_ground(Vector3(mid.x, floor_y, mid.y), _out.rotated(0.35), rule("anchor_m"))), atan2(_out.x, _out.y) + 1.3)


static func _draw_wreck(c: PoiCanvas) -> void:
	bar(c, "timber", Vector3(-0.8, 0.2, -6.4), Vector3(0.6, 0.9, 6.2), 3)
	for q in 9:                            # her ribs, those on the weather side longer
		var z := -5.4 + 1.3 * float(q)
		var h := 1.4 + 2.2 * c.h(q, 7)
		bar(c, "timber", Vector3(-0.4, 0.4, z), Vector3(-2.0, h * 0.7, z), 2)
		bar(c, "timber", Vector3(-2.0, h * 0.7, z), Vector3(-2.2, h, z), 2)
		if q % 3 != 1:
			bar(c, "deadwood", Vector3(0.2, 0.5, z), Vector3(1.9, h * 0.5, z), 2)
	bar(c, "timber", Vector3(0.0, 0.8, 1.2), Vector3(1.6, 4.6, -1.4), 2)


func _lasting(dt: float, p: Vector3) -> void:
	var a := get_thing("anchored")
	if a != null:
		a.global_position.y = _face(a.global_position).y + 0.12 * sin(time * 0.6)
	if has_thing("bell") and flat(p, mid3()) < 45.0:
		_toll -= dt
		if _toll <= 0.0:                   # the wind has it
			_toll = 9.0 + 14.0 * absf(sin(time))
			sound("pe_bell_small_2", get_thing("bell").global_position + Vector3(0.0, 1.4, 0.0), -8.0, 0.85, 45.0)


func mid3() -> Vector3:
	return Vector3(mid.x, floor_y, mid.y)


## The light one sees in the air. (FirstLooks draws one behind the loading card.)
static func cone_node() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Cone"
	var cone := CylinderMesh.new()
	cone.top_radius = 9.0
	cone.bottom_radius = 0.25
	cone.height = 170.0
	cone.radial_segments = 16
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	mi.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	mi.position = Vector3(0.0, 0.0, -87.0)
	return mi
