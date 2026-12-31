extends PlaceMoment
## The smugglers' cove: while he looks away. By night something has to go from the path before the cleft up to a cart. An excise man walks to
## and fro beside that way with a lantern of pierced tin, and sees what its light falls on, and nothing else. Three stones stand there to be
## behind when it comes round. Seen, he is wished a good evening, and the thing goes back to where it was; run with, it is heard, and the
## light turns to him. In one tale the thing says something by itself every ten steps, unless it can say it behind a stone; in another the
## man has begun to look away on purpose.
## Kept: `met`, `tries` (how often he has been seen), `over` (it is up at the cart). A load on his back is on the path again after a load.

enum {WALKS, RESTS, TURNS, COUGHS, WAITS}

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")      # (its `role`: a dye by its own name)
const FLECKS := 26
const FINE := 0.5                         # what is carried is drawn twice as large and set down small

var carries := false
var from := Vector3.INF                   # the path before the cleft
var to := Vector3.ZERO                    # the cart
var stones: Array[Vector3] = []
var man := Vector3.ZERO                   # the excise man, the way he looks, where he is going
var man_yaw := 0.0
var man_way := 1.0
var man_does := WALKS
var _long := 0.0
var _way := Vector3.ZERO                  # from the path to the cart, flat; and to the right of it
var _right := Vector3.ZERO
var _beat := 1.0                          # on which side of the way he walks
var _t := 0.0
var _look_to := 0.0                       # what he turns to when he has heard something
var _seen := 0.0                          # so long the light has lain on him
var _walked := 0.0                        # metres since the thing last said something
var _warned := false
var _was := Vector3.INF
var _told: Dictionary = {}                # lines of the stones, once on each way up
var _night := true
var _floor := INF


func ready() -> void:
	if from == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		var z := half.y - 1.0                  # on the path, clear of where the place's own card is opened
		from = at(0.0, z)
		while flat(from, spot()) < 4.2 and z < half.y + 9.0:
			z += 0.5
			from = at(0.0, z)
		to = way_out(from, doc["up_m"], [0.0, 0.3, -0.3, 0.6, -0.6])
		_long = flat(from, to)
		_way = Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
		_right = _way.cross(Vector3.UP)
		var a := _land(from + _way * 3.0 + _right * rule("beat_m"))
		var b := _land(from + _way * 3.0 - _right * rule("beat_m"))
		_beat = 1.0 if way_cost(a, _way, _long - 6.0) <= way_cost(b, _way, _long - 6.0) else -1.0
		stones = []
		for i in 3:
			stones.append(_land(from + _way * _long * 0.25 * float(i + 1) + _right * _beat * (1.9 if i % 2 == 0 else -1.9)))
	carries = false
	_seen = 0.0
	_night = in_hours()
	man = beat(0.12)
	man_way = 1.0
	man_yaw = atan2(_way.x, _way.z)
	man_does = WALKS
	_put_things()


func _land(q: Vector3) -> Vector3:
	return Vector3(q.x, PlaceMoments.ground(lv, q), q.z)


func beat(k: float) -> Vector3:           # a point of his round
	return _land(from + _way * _long * k + _right * _beat * rule("beat_m"))


func behind(i: int) -> Vector3:           # where one is behind a stone, coming from the path
	return _land(stones[i] - _way * 1.45)


func along(p: Vector3) -> float:
	return (p - from).dot(_way)


# ------------------------------------------------------------------ what stands there

func _put_things() -> void:
	for n: String in ["man", "bet", "sits"]:
		no_folk(n)
	for n: String in ["load", "beam", "tin", "cone", "up_light", "path_light", "path_tin"]:
		gone(n)
	no_host("hens")
	var face := atan2(_way.x, _way.z)
	for i in stones.size():
		thing("stone%d" % i, stones[i] - Vector3(0.0, 0.08, 0.0), face + 0.5 * float(i), Vector2(1.0, 0.9), 1.9, func(c: PoiCanvas) -> void:
			D.role(c, "pale", ["drystone"])
			lump(c, "pale", Vector3(0.0, 0.6, 0.0), Vector3(0.72, 0.95, 0.55), 0.12)
			lump(c, "moss", Vector3(0.1, 1.3, 0.05), Vector3(0.4, 0.22, 0.36), 0.3), true)
	if ended() != 0:
		_kept()
		return
	thing("ride", _land(to + _way * 2.0), face, Vector2(1.6, 2.2), 1.9, func(c: PoiCanvas) -> void: _draw_cart(c), true)
	if num("over") == 0:
		_load(from, face)
	else:
		_load(_land(to + _right * 1.5), face)
	if not _night:
		return
	lamp("up_light", _land(to + _way * 1.0) + Vector3(0.0, 1.5, 0.0), "lamp", 1.0, 6.0)
	if num("over") == 0:
		var p := _land(from + _right * -_beat * 1.7)
		folk("bet", doc["bet"], p, StandIns.yaw_to(p, from))
		var l := _land(from + _right * _beat * 0.8 - _way * 1.0)      # a small lantern in the grass, turned to the thing
		thing("path_tin", l, face, Vector2(0.4, 0.4), 0.8, func(c: PoiCanvas) -> void: _tin(c, 0.0, 0.0, 0.0)).scale = Vector3.ONE * 0.65
		lamp("path_light", l + Vector3(0.0, 0.5, 0.0) - _way * 0.35, "lamp", 1.6, 6.0)
	else:
		man = _land(to - _way * 2.4 + _right * _beat * 1.2)
		man_yaw = atan2(_way.x, _way.z)
		man_does = WAITS
	folk("man", doc["man"], man, man_yaw, "idle_look", "lantern")
	_light()


func _load(p: Vector3, turn: float) -> void:
	thing("load", p, turn + PI, Vector2(2.6, 1.7), 3.4, _draw_load.bind(String(tale_row().get("load", doc["load"])))).scale = Vector3.ONE * FINE


## Drawn twice as large (FINE): a barrel of staves with hoops round it, somebody looking out of it; a harpsichord; a crate.
static func _draw_load(c: PoiCanvas, what: String) -> void:
	match what:
		"barrel":
			for y in 19:
				var band := y == 2 or y == 3 or y == 9 or y == 15 or y == 16
				var rad := 6.6 + 1.2 * sin(PI * (float(y) + 0.5) / 19.0) + (0.5 if band else 0.0)
				for k in range(-9, 10):
					for i in range(-9, 10):
						var d := Vector2(i, k).length()
						if d > rad or y > 15 and d < rad - 1.6:
							continue
						var stave := int(floorf((atan2(float(i), float(k)) + PI) / TAU * 16.0))
						var with := "plank" if stave % 2 == 0 else "hide"
						if d > rad - 1.3 and band:
							with = "iron"      # theme-lint: ok (a palette role)
						elif d < rad - 1.1:
							with = "dark"
						c.fill(with, c.cx + i, c.gy + y, c.cz + k, c.cx + i, c.gy + y, c.cz + k)
			lump(c, "bone", Vector3(0.0, 2.35, 0.0), Vector3(0.3, 0.28, 0.3), 0.0)                 # her cap, and her face under it
			lump(c, "hide", Vector3(0.0, 2.2, 0.14), Vector3(0.24, 0.22, 0.22), 0.0)
			for x: float in [-0.12, 0.1]:
				box(c, "dark", Vector3(x, 2.25, 0.34), Vector3(x + 0.02, 2.27, 0.38))
			bar(c, "bark", Vector3(0.55, 1.9, 0.1), Vector3(0.95, 3.0, 0.3), 1)                    # her stick
		"harpsichord":
			for i in range(-15, 16):               # the long wing of it, narrower to one end
				var z1 := 5.0 if i < -3 else 5.0 - 0.42 * float(i + 3)
				c.fill("plank", c.cx + i, c.gy + 9, c.cz - 6, c.cx + i, c.gy + 12, c.cz + int(z1))
				c.fill("dark", c.cx + i, c.gy + 12, c.cz - 5, c.cx + i, c.gy + 12, c.cz + int(z1) - 1)
				if i % 2 == 0:
					c.fill("web", c.cx + i, c.gy + 13, c.cz - 5, c.cx + i, c.gy + 13, c.cz + int(z1) - 1)
			box(c, "straw", Vector3(-1.98, 1.1, -0.8), Vector3(-1.9, 1.62, 0.7))
			for k in range(-6, 6):                 # the keys, at the broad end
				c.fill("bone" if k % 3 != 0 else "dark", c.cx - 18, c.gy + 10, c.cz + k, c.cx - 16, c.gy + 10, c.cz + k)
			for p: Vector2 in [Vector2(-1.8, -0.7), Vector2(-1.8, 0.55), Vector2(1.6, -0.7)]:
				box(c, "timber", Vector3(p.x, 0.0, p.y), Vector3(p.x + 0.16, 1.12, p.y + 0.16))
				lump(c, "timber", Vector3(p.x + 0.08, 0.7, p.y + 0.08), Vector3(0.16, 0.16, 0.16), 0.0)
			for i in range(-12, 13):               # its lid, half up
				bar(c, "plank", Vector3(0.125 * float(i), 1.62, -0.75), Vector3(0.125 * float(i), 2.6, -1.05), 1)
			lump(c, "canvas", Vector3(1.2, 1.6, -0.3), Vector3(0.75, 0.16, 0.6), 0.3)
		_:
			for y in 4:
				for s: float in [-0.68, 0.62]:
					box(c, "plank" if y % 2 == 0 else "hide", Vector3(-1.0, 0.27 * float(y), s), Vector3(1.0, 0.27 * float(y) + 0.13, s + 0.06))
				for s: float in [-1.06, 1.0]:
					box(c, "plank" if y % 2 == 0 else "hide", Vector3(s, 0.27 * float(y), -0.62), Vector3(s + 0.06, 0.27 * float(y) + 0.13, 0.62))
			for x: float in [-1.06, 0.94]:
				for z: float in [-0.68, 0.56]:
					box(c, "timber", Vector3(x, 0.0, z), Vector3(x + 0.12, 1.08, z + 0.12))
			lump(c, "straw", Vector3(0.0, 0.78, 0.0), Vector3(0.95, 0.3, 0.58), 0.3)
			for q in 8:
				var at_ := Vector3(-0.72 + 0.48 * float(q % 4), 1.0, -0.26 + 0.5 * float(q / 4))
				lump(c, "rust", at_, Vector3(0.15, 0.24, 0.15), 0.0)
				bar(c, "rust", at_, at_ + Vector3(0.0, 0.36, 0.0), 1)
				box(c, "bone", at_ + Vector3(0.0, 0.4, 0.0), at_ + Vector3(0.02, 0.42, 0.02))


static func _draw_cart(c: PoiCanvas) -> void:
	box(c, "plank", Vector3(-0.7, 0.65, -1.1), Vector3(0.7, 0.77, 1.1))
	for s: float in [-0.7, 0.62]:
		box(c, "plank", Vector3(s, 0.77, -1.1), Vector3(s + 0.08, 1.1, 1.1))
	for s: float in [-0.85, 0.85]:
		for q in 12:
			var a := TAU * float(q) / 12.0
			var b := TAU * float(q + 1) / 12.0
			bar(c, "timber", Vector3(s, 0.55 + sin(a) * 0.5, cos(a) * 0.5), Vector3(s, 0.55 + sin(b) * 0.5, cos(b) * 0.5), 1)
		bar(c, "timber", Vector3(s, 0.55, -0.5), Vector3(s, 0.55, 0.5), 1)
	for s: float in [-0.4, 0.4]:
		bar(c, "timber", Vector3(s, 0.7, 1.1), Vector3(s, 0.4, 2.0), 1)


# ------------------------------------------------------------------ his lantern

## His light on the ground before him, as wide as he sees and as far; points of it run along its two sides and close it at the end.
func _light() -> void:
	var rows: Array[Transform3D] = []
	for i in FLECKS:
		rows.append(Transform3D(Basis.IDENTITY, man))
	many("beam", rows, Vector2(0.4, 0.4), 0.5, func(c: PoiCanvas) -> void:
		c.disc("lamp", c.cx, c.cz, 1.6, c.gy, c.gy))
	var s := SpotLight3D.new()                # the light itself, as wide as he sees
	s.name = "cone"
	s.light_color = pm.colour(self, "lamp")
	s.light_energy = 7.0
	s.spot_range = rule("beam_m") + 3.0
	s.spot_angle = rule("beam_deg") * 0.5
	s.spot_angle_attenuation = 0.35
	s.spot_attenuation = 0.7
	s.shadow_enabled = false
	node.add_child(s)
	_things["cone"] = s
	_lay_light()


func _lay_light() -> void:
	if not has_thing("beam"):
		return
	var f := Vector3(sin(man_yaw), 0.0, cos(man_yaw))
	var r := f.cross(Vector3.UP)
	var wide := tan(deg_to_rad(rule("beam_deg") * 0.5))
	for i in FLECKS:
		var far := rule("beam_m")
		var q := man
		if i < 18:                             # the two sides
			var m := 1.8 + (far * 0.87 - 1.8) * float(i / 2) / 8.0
			q += (f + r * wide * (1.0 if i % 2 == 0 else -1.0)) * m
		else:                                  # the end, an arc
			q += f.rotated(Vector3.UP, deg_to_rad(rule("beam_deg")) * ((float(i) - 17.5) / 8.0 - 0.5)) * far
		put_one("beam", i, Transform3D(Basis.IDENTITY.scaled(Vector3(0.8, 0.2, 0.8)), _land(q) + Vector3(0.0, 0.02, 0.0)))
	var s := get_thing("cone") as SpotLight3D
	if s != null:
		s.look_at_from_position(man + f * 0.5 + Vector3(0.0, 1.5, 0.0), man + f * rule("beam_m") * 0.62 + Vector3(0.0, 0.1, 0.0))
	lamp("tin", man + f * 1.1 + Vector3(0.0, 1.1, 0.0), "lamp", 1.7, 8.0)


## Does his light fall on that point?
func lit(p: Vector3) -> bool:
	if not _night or man_does == WAITS:
		return false
	var d := Vector3(p.x - man.x, 0.0, p.z - man.z)
	var m := d.length()
	if m > rule("beam_m"):
		return false
	return m < 1.0 or d.normalized().dot(Vector3(sin(man_yaw), 0.0, cos(man_yaw))) > cos(deg_to_rad(rule("beam_deg") * 0.5))


## At which stone he is (-1: at none).
func at_stone(p: Vector3) -> int:
	for i in stones.size():
		if flat(p, stones[i]) < rule("hide_m"):
			return i
	return -1


## Behind a stone, seen from the man: it stands between them.
func hidden(p: Vector3) -> bool:
	var i := at_stone(p)
	if i < 0:
		return false
	var a := Vector2(p.x - stones[i].x, p.z - stones[i].z).normalized()
	var b := Vector2(man.x - stones[i].x, man.z - stones[i].z).normalized()
	return a.dot(b) < 0.35


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("over") != 0:
		return [{"key": "ride", "at": _land(to - _way * 0.4), "reach": 2.6, "text": word("ride")}]
	if carries:
		return [{"key": "give", "at": _land(to - _way * 0.4), "reach": 2.6, "text": word("give")}]
	return [{"key": "take", "at": from, "reach": 2.0, "text": word("take" if num("met") == 0 else "take_on")}]


func use(key: String) -> void:
	match key:
		"take":
			if not in_hours():
				say("by_day")
			elif num("met") == 0:
				ask(word("met_title"), word("met_text"), [{"id": "go", "text": word("go")}, {"id": "leave", "text": word("not_now")}])
			else:
				_take()
		"give":
			carries = false
			put("over", 1)
			cue("give", to, 0.0)
			_put_things()
			_question()
		"ride":
			if in_hours():
				_question()
			else:
				say("by_day")


func chose(id_c: String) -> void:
	if id_c == "go" and num("over") == 0:
		put("met", 1)
		_take()
	elif id_c in ["one", "other"] and num("over") != 0:
		end(id_c)


func _question() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func _take() -> void:
	carries = true
	_seen = 0.0
	_walked = 0.0
	_warned = false
	_told = {}
	_was = me()
	cue("take", me(), 0.0)
	say("taken" if num("tries") == 0 else "taken_on", {"dir": pm.pl._dir_word(from, to)})


func _put_back() -> void:
	carries = false
	_seen = 0.0
	_load(from, atan2(_way.x, _way.z))


# ------------------------------------------------------------------ his round

func near(dt: float, p: Vector3) -> void:
	if _night != in_hours():
		_night = not _night
		if carries:
			_put_back()
		_put_things()
		return
	if ended() != 0 or not _night or num("over") != 0:
		return
	var t := minf(dt, 0.1)
	if pm._asking != self:
		_round(t)
		_lay_light()
	if carries:
		_carry(t, p)


func _round(t: float) -> void:
	_t -= t
	var want := atan2(_way.x * man_way, _way.z * man_way)
	var goes := false
	match man_does:
		WALKS:
			var end_at := beat(0.93 if man_way > 0.0 else 0.12)
			var left := flat(man, end_at)
			var turned := absf(angle_difference(man_yaw, want)) < 0.3
			if left < 0.1:
				man_does = RESTS
				_t = rule("rests_s")
			elif turned:
				goes = true
				var q := man + Vector3(end_at.x - man.x, 0.0, end_at.z - man.z).normalized() * minf(rule("man_mps") * t, left)
				man = _land(q)
		RESTS:                                 # at the end he stands, and looks where he has been looking
			if _t <= 0.0:
				man_way = -man_way
				man_does = WALKS
		TURNS, COUGHS:
			want = _look_to
			if _t <= 0.0:
				man_does = WALKS
	man_yaw += clampf(angle_difference(man_yaw, want), -2.4 * t, 2.4 * t)
	folks.move_person("man", man, man_yaw, rule("man_mps") if goes else 0.0)


func _hears(p: Vector3) -> void:
	man_does = TURNS
	_look_to = StandIns.yaw_to(man, p)
	_t = 3.0


func _carry(t: float, p: Vector3) -> void:
	var n := get_thing("load")
	var back := Vector3(looks().x, 0.0, looks().y)
	n.global_transform = Transform3D(Basis(Vector3.UP, atan2(back.x, back.z)).scaled(Vector3.ONE * FINE), p - back * 0.55 + Vector3(0.0, 0.62, 0.0))
	var step := flat(p, _was)
	_was = p
	_walked += minf(step, 1.0)
	if flat(p, _land(from + _way * _long * 0.5)) > _long * 0.5 + rule("lost_m"):
		_put_back()
		say("left")
		return
	if legs() > rule("run_mps") and flat(p, man) < rule("hears_m") and man_does != TURNS:
		_hears(p)
		cue("man", man, 0.0)
		say("ran")
	var i := at_stone(p)
	if i >= 0 and not _told.has(i):
		_told[i] = true
		say("stone%d" % _told.size())
	if int(rule("notes")) != 0:
		_note(p, i)
	if int(rule("kind")) != 0 and i >= 0 and man_does == WALKS and flat(p, man) < 9.0 and not _told.has("c%d" % i):
		_told["c%d" % i] = true
		man_does = COUGHS                      # he turns his lantern to the sea
		_look_to = atan2(-_way.x, -_way.z) + _beat * 0.6
		_t = 5.0
		cue("coughs", man, 2.0)
		say("cough%d" % (i + 1))
	_seen = _seen + t if lit(p) and not hidden(p) else maxf(_seen - t, 0.0)
	if _seen < rule("sees_s"):
		return
	put("tries", mini(num("tries") + 1, 99))
	_put_back()
	_hears(p)
	cue("man", man, 2.0)
	say("seen%d" % mini(num("tries"), 3))


## It says something every ten steps or so; behind a stone it says it into his coat.
func _note(p: Vector3, i: int) -> void:
	if i >= 0 and _walked > 3.0:
		_walked = 0.0
		_warned = false
		cue("note", p, -14.0, 1.0, 12.0)
		if not _told.has("hush"):
			_told["hush"] = true
			say("hushed")
	elif _walked > rule("note_m") - 2.5 and not _warned:
		_warned = true
		say("hums")
	elif _walked > rule("note_m"):
		_walked = 0.0
		_warned = false
		_hears(p)
		cue("note", p, 4.0)
		say("note")


# ------------------------------------------------------------------ for good

func _kept() -> void:
	var stays := String(end_row().get("stays", "bench"))
	var face := atan2(-_way.x, -_way.z)
	thing("stays", _land(to + _way * 1.4), face, Vector2(2.6, 1.3), 2.2, _draw_stays.bind(stays), false, hash(stays))
	if stays in ["lantern", "gate", "board"] and _night:
		lamp("up_light", _land(to + _way * 1.4) + Vector3(0.0, 1.5, 0.0), "lamp", 1.3, 7.0)
	if stays.begins_with("bench") and end_row().has("sits") and not _night:
		folk("sits", doc[String(end_row()["sits"])], _land(to + _way * 0.7 + _right * 1.9), face, "idle_look")
	if stays == "board":
		var rows: Array = []
		for q in 5:
			rows.append({"pos": _land(to + _right * (-1.8 + 0.9 * float(q)) + _way * (0.2 - 0.6 * float(q % 2))), "yaw": float(q) * 1.4, "clip": "stand", "coat": q})
		host_of("hens", "hen", rows, 50.0)


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	D.role(c, "stalk", ["tuft"])
	D.role(c, "bloom", ["madder"])
	match what:
		"bench", "bench_paper":
			box(c, "plank", Vector3(-0.9, 0.4, -0.2), Vector3(0.9, 0.5, 0.2))
			for x: float in [-0.75, 0.65]:
				box(c, "timber", Vector3(x, 0.0, -0.15), Vector3(x + 0.12, 0.4, 0.15))
			bar(c, "bark", Vector3(0.35, 0.55, -0.1), Vector3(0.6, 0.0, 0.5), 1)                 # her stick
			for q in 8:                                                                          # beans
				var x2 := -2.2 + 0.6 * float(q)
				bar(c, "timber", Vector3(x2, 0.0, -0.9), Vector3(x2, 1.3, -0.9), 1)
				for b in 5:
					lump(c, "stalk", Vector3(x2 + 0.08 * sin(float(b * 3 + q)), 0.2 + 0.24 * float(b), -0.9 + 0.1 * cos(float(b * 2 + q))), Vector3(0.2, 0.13, 0.2), 0.4)
				lump(c, "bloom", Vector3(x2 + 0.12, 0.45 + 0.2 * float(q % 4), -0.72), Vector3(0.08, 0.08, 0.08), 0.0)
			if what == "bench_paper":
				box(c, "timber", Vector3(-0.06, 0.5, -0.5), Vector3(0.06, 1.5, -0.4))
				box(c, "timber", Vector3(-0.4, 1.3, -0.4), Vector3(0.4, 1.9, -0.32))
				box(c, "bone", Vector3(-0.3, 1.38, -0.32), Vector3(0.3, 1.82, -0.24))
				box(c, "cloth", Vector3(0.08, 1.42, -0.24), Vector3(0.24, 1.56, -0.18))
		"lantern", "hat":                                                                        # on the milestone
			D.role(c, "pale", ["drystone"])
			box(c, "pale", Vector3(-0.28, 0.0, -0.2), Vector3(0.27, 0.95, 0.19))
			box(c, "pale", Vector3(-0.2, 0.95, -0.14), Vector3(0.19, 1.05, 0.13))
			if what == "hat":
				c.disc("hide", c.cx, c.cz, 3.0, c.vy(1.1), c.vy(1.1))
				c.disc("hide", c.cx, c.cz, 1.8, c.vy(1.1) + 1, c.vy(1.1) + 2)
			else:
				_tin(c, 0.0, 1.1, 0.0)
		_:
			for x: float in [-1.5, 1.4]:
				box(c, "timber", Vector3(x, 0.0, -0.07), Vector3(x + 0.14, 1.6, 0.07))
			for y: float in [0.45, 0.9, 1.3]:                                                      # the gate, open
				box(c, "plank", Vector3(1.45, y, 0.0), Vector3(1.55, y + 0.12, 1.1))
			_tin(c, -1.42, 1.62, 0.0)
			if what == "board":
				box(c, "plank", Vector3(-1.85, 0.85, 0.08), Vector3(-0.95, 1.4, 0.16))
				for y2: float in [1.0, 1.2]:
					box(c, "bone", Vector3(-1.75, y2, 0.16), Vector3(-1.05, y2 + 0.05, 0.22))


static func _tin(c: PoiCanvas, x: float, y: float, z: float) -> void:
	box(c, "iron", Vector3(x - 0.16, y, z - 0.16), Vector3(x + 0.16, y + 0.06, z + 0.16))        # theme-lint: ok (a palette role)
	box(c, "lamp", Vector3(x - 0.1, y + 0.06, z - 0.1), Vector3(x + 0.1, y + 0.34, z + 0.1))
	box(c, "iron", Vector3(x - 0.16, y + 0.34, z - 0.16), Vector3(x + 0.16, y + 0.42, z + 0.16))      # theme-lint: ok (a palette role)
