extends PlaceMoment
## The termite cathedral: a warm stone. Out in the land, farther than its watchers look, the hill has a small back door, and a road goes from
## it to a dead branch. Those who live there do one thing at a time, all of them the same, and carry in what is warm, for what is warm is
## alive and belongs indoors. There is only so much room: for each thing that goes in, one comes out of the upper hole, and what went in last
## comes out first. So he holds a stone until it has his warmth, lays it on the road just before they come home, and hears a story backwards.
## Kept: `met` (he has seen how they do it), `out` (how many things lie there), `cold` (how many stones they have thrown on the heap).

enum {NONE, HAND, LIES, BORNE}

var door := Vector3.INF
var stone := NONE
var heat := 0.0                           # in the hand: seconds that it has been there; on the road: seconds that it stays warm
var warm := false
var stone_x := 0.0                        # where it lies on the road, metres from the door
var file: Array = []                      # those who are on the road
var head := 0.0                           # how far the first of them has gone on the round
var _along := Vector3.ZERO                # the road's way, from the door
var _back := Vector3.ZERO                 # home to the great hill
var _floor := INF
var _ys: Array[float] = []
var _bearer := -1
var _hold := 0.0                          # so long yet they all stand
var _patience := 5.0
var _comes := 0.0                         # so long yet until something comes out
var _tick := 0.0
var _said_feel := false


func ready() -> void:
	if door == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		door = foot(way_out(at(0.0, half.y + 0.5), doc["out_m"], [0.0, 0.35, -0.35, 0.7, -0.7]))
		var b := at(0.0, 0.0) - door
		_back = Vector3(b.x, 0.0, b.z).normalized()
		_along = _back.cross(Vector3.UP)
		if way_cost(door, -_along, rule("road_m")) + 0.5 < way_cost(door, _along, rule("road_m")):
			_along = -_along
		_ys.clear()
		for q in int(rule("road_m")) + 2:
			_ys.append(PlaceMoments.ground(lv, door + _along * float(q)))
	stone = NONE
	heat = 0.0
	warm = false
	_bearer = -1
	_hold = 0.0
	_comes = 0.0
	_said_feel = false
	_lay()


# ------------------------------------------------------------------ where things are

## A point of the road, x metres from the door and z beside it (towards the great hill).
func road(x: float, z := 0.0) -> Vector3:
	var p := door + _along * x + _back * z
	var k := clampf(x, 0.0, float(_ys.size()) - 1.01)
	p.y = lerpf(_ys[int(k)], _ys[int(k) + 1], k - floorf(k))
	return p


func pile() -> Vector3:                   # the pebbles, on the side away from the hill
	return foot(road(rule("road_m") * 0.55, -2.4))


func heap() -> Vector3:                   # where they throw what they have no use for
	return foot(road(2.2, 1.9))


func row_at(i: int) -> Vector3:           # what has come out lies under the upper hole, one beside the other
	return foot(road(0.4 + 0.75 * float(i), -1.75))


## How far along the road he is.
func along_m(p: Vector3) -> float:
	return clampf((p - door).dot(_along), 1.2, rule("road_m") - 1.0)


func round_m() -> float:                  # out, home, and some way about inside
	return rule("road_m") * 2.0 + rule("inside_m")


## Where the nth of them is: {x, home, out} (metres from the door, on the way home, to be seen).
func where(k: int) -> Dictionary:
	var s := fposmod(head - rule("gap_m") * float(k), round_m())
	var l := rule("road_m")
	return {"x": s if s <= l else maxf(l * 2.0 - s, 0.0), "home": s > l, "out": s <= l * 2.0}


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	var over_ := ended() != 0
	var face := atan2(_along.x, _along.z)
	var side := 1.0 if _along.cross(Vector3.UP).dot(_back) < 0.0 else -1.0      # on which hand of the road the great hill lies
	thing("mound", door - _along * 0.9, face, Vector2(1.6, 1.6), 3.0, func(c: PoiCanvas) -> void:
		_draw_mound(c, -side), true)
	var slabs: Array[Transform3D] = []
	for q in int(rule("road_m") * 2.0):
		slabs.append(Transform3D(Basis(Vector3.UP, face + 0.3 * sin(float(q) * 1.7)).scaled(Vector3(1.0, 0.35, 1.0)), road(0.3 + 0.5 * float(q)) - Vector3(0.0, 0.01, 0.0)))
	many("road", slabs, Vector2(0.5, 0.4), 0.3, func(c: PoiCanvas) -> void:
		c.disc("path", c.cx, c.cz, 2.6, c.gy, c.gy))
	thing("branch", road(rule("road_m") + 0.9), face + 0.5, Vector2(1.2, 1.2), 1.2, func(c: PoiCanvas) -> void:
		bar(c, "deadwood", Vector3(-1.0, 0.1, 0.1), Vector3(1.0, 0.25, -0.1), 2)
		bar(c, "deadwood", Vector3(0.2, 0.2, 0.0), Vector3(0.6, 0.85, 0.5), 1))
	var heaped := thing("pile", pile(), face, Vector2(1.3, 1.3), 0.8, func(c: PoiCanvas) -> void:
		_draw_pebbles(c, 16))
	heaped.scale = Vector3.ONE * 0.55
	var n := mini(num("cold"), 9)
	if n > 0:
		var thrown := thing("heap", heap(), face, Vector2(1.3, 1.3), 0.8, func(c: PoiCanvas) -> void:
			_draw_pebbles(c, n), false, n)
		thrown.scale = Vector3.ONE * 0.55
	if over_:
		var stays := String(end_row().get("stays", "stones"))
		_small("stays", row_at(1), stays, 1.0 if stays in ["coats", "seats", "pole"] else 0.6)
	else:
		for i in num("out"):
			_small("find%d" % i, row_at(i), String((tale_row().get("finds", doc.get("finds", [])) as Array)[i]), 0.5)
	if file.is_empty():
		for k in int(rule("file")):
			file.append({"pos": door, "yaw": face, "clip": "walk", "coat": 1, "scale": rule("size")})
	host_of("file", String(doc["species"]), file, 60.0)
	_step_all()


func _small(name: String, p: Vector3, what: String, k: float) -> void:
	var n := thing(name, p, atan2(-_back.x, -_back.z), Vector2(0.9, 0.9), 2.2, func(c: PoiCanvas) -> void:
		_draw_find(c, what), false, hash(what))
	n.scale = Vector3.ONE * k


static func _draw_mound(c: PoiCanvas, up_x: float) -> void:
	lump(c, "rust", Vector3(0.0, 0.3, -0.1), Vector3(1.25, 0.8, 1.1), 0.2)
	lump(c, "rust", Vector3(0.1, 1.2, -0.2), Vector3(0.6, 1.1, 0.55), 0.2)
	lump(c, "rust", Vector3(0.0, 2.2, -0.25), Vector3(0.28, 0.65, 0.26), 0.15)
	lump(c, "rust", Vector3(-0.75, 0.8, -0.45), Vector3(0.26, 0.7, 0.26), 0.15)
	lump(c, "dark", Vector3(0.0, 0.2, 0.92), Vector3(0.36, 0.34, 0.2), 0.0)      # the door
	lump(c, "dark", Vector3(up_x * 1.02, 0.55, -0.05), Vector3(0.16, 0.2, 0.22), 0.0)      # the upper hole


static func _draw_pebbles(c: PoiCanvas, n: int) -> void:
	for q in n:
		var a := float(q) * 2.4
		var r := 0.26 * sqrt(float(q))
		var up := 0.2 if n > 9 and q < 7 else 0.0
		lump(c, "bone" if q % 3 != 0 else "stone", Vector3(sin(a) * r, 0.08 + up, cos(a) * r), Vector3(0.17, 0.13, 0.14), 0.0)


static func _draw_find(c: PoiCanvas, what: String) -> void:
	match what:
		"knife":
			box(c, "stone", Vector3(-0.06, 0.0, -0.1), Vector3(0.06, 0.05, 0.6))
			box(c, "timber", Vector3(-0.1, 0.0, -0.5), Vector3(0.1, 0.12, -0.12))
			box(c, "rust", Vector3(-0.06, 0.06, 0.3), Vector3(0.06, 0.1, 0.55))
		"strips":
			for q in 4:
				box(c, "canvas" if q % 2 == 0 else "rust", Vector3(-0.5 + 0.26 * float(q), 0.0, -0.5 + 0.1 * float(q % 3)), Vector3(-0.38 + 0.26 * float(q), 0.06, 0.5))
		"pouch":
			lump(c, "hide", Vector3(0.0, 0.2, 0.0), Vector3(0.36, 0.26, 0.3), 0.05)
			box(c, "rope", Vector3(-0.14, 0.42, -0.1), Vector3(0.14, 0.5, 0.1))
		"lantern":
			box(c, "dark", Vector3(-0.26, 0.0, -0.26), Vector3(0.26, 0.08, 0.26))
			for x: float in [-0.26, 0.18]:
				for z: float in [-0.26, 0.18]:
					box(c, "dark", Vector3(x, 0.0, z), Vector3(x + 0.08, 0.7, z + 0.08))
			box(c, "dark", Vector3(-0.3, 0.7, -0.3), Vector3(0.3, 0.8, 0.3))
			box(c, "dark", Vector3(-0.1, 0.8, -0.03), Vector3(0.1, 1.0, 0.03))
		"cap", "cap_stone":
			var y := 0.0
			if what == "cap_stone":
				lump(c, "stone", Vector3(0.0, 0.35, 0.0), Vector3(0.6, 0.45, 0.45), 0.1)
				y = 0.75
			lump(c, "canvas", Vector3(0.0, y + 0.1, 0.0), Vector3(0.34, 0.36, 0.34), 0.0)
			c.ring("bone", c.cx, c.cz, 3.0, 2.0, c.vy(y), c.vy(y))
			lump(c, "bone", Vector3(0.0, y + 0.52, 0.0), Vector3(0.1, 0.1, 0.1), 0.0)
		"flower":
			box(c, "straw", Vector3(-0.04, 0.0, -0.6), Vector3(0.04, 0.05, 0.3))
			lump(c, "accent", Vector3(0.0, 0.08, 0.42), Vector3(0.2, 0.1, 0.2), 0.0)
			box(c, "cloth", Vector3(-0.16, 0.05, -0.1), Vector3(0.16, 0.12, 0.02))
		"bark", "bark_two":
			box(c, "bone", Vector3(-0.5, 0.0, -0.32), Vector3(0.5, 0.05, 0.32))
			for q in 3 if what == "bark" else 4:
				box(c, "dark", Vector3(-0.4, 0.06, -0.24 + 0.15 * float(q)), Vector3(0.36 - 0.18 * float(q % 2), 0.08, -0.2 + 0.15 * float(q)))
		"shell":
			lump(c, "bone", Vector3(0.0, 0.18, 0.0), Vector3(0.34, 0.24, 0.3), 0.0)
			for x: float in [-0.12, 0.14]:
				lump(c, "timber", Vector3(x, 0.36, 0.06), Vector3(0.12, 0.13, 0.12), 0.0)
		"white", "stones":
			lump(c, "bone", Vector3(0.0, 0.14, 0.0), Vector3(0.28, 0.2, 0.24), 0.0)
			if what == "stones":
				for q in 7:
					lump(c, "bone", Vector3(sin(float(q) * TAU / 7.0) * 0.7, 0.05, cos(float(q) * TAU / 7.0) * 0.7), Vector3(0.12, 0.1, 0.12), 0.0)
		"button":
			c.disc("bone", c.cx, c.cz, 2.6, c.gy, c.gy)
			for q: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0)]:
				c.fill("dark", c.cx + q.x, c.gy, c.cz, c.cx + q.x, c.gy, c.cz)
		"button_stone":
			lump(c, "stone", Vector3(0.0, 0.1, 0.0), Vector3(0.6, 0.3, 0.5), 0.05)
			c.disc("bone", c.cx, c.cz, 1.6, c.gy + 3, c.gy + 3)
		"glove":
			box(c, "hide", Vector3(-0.22, 0.0, -0.5), Vector3(0.22, 0.12, 0.1))
			for q in 4:
				box(c, "hide", Vector3(-0.24 + 0.13 * float(q), 0.0, 0.1), Vector3(-0.17 + 0.13 * float(q), 0.1, 0.5))
			box(c, "hide", Vector3(0.24, 0.0, -0.2), Vector3(0.44, 0.1, -0.08))
		"spoon":
			box(c, "timber", Vector3(-0.04, 0.0, -0.6), Vector3(0.04, 0.06, 0.2))
			lump(c, "timber", Vector3(0.0, 0.04, 0.36), Vector3(0.18, 0.07, 0.24), 0.0)
		"specs":
			for x: int in [-3, 3]:
				c.ring("dark", c.cx + x, c.cz, 2.4, 1.3, c.gy, c.gy)
			c.fill("dark", c.cx - 1, c.gy, c.cz, c.cx + 1, c.gy, c.cz)
		"stick":
			bar(c, "timber", Vector3(-0.8, 0.05, 0.0), Vector3(0.7, 0.05, 0.1), 1)
			lump(c, "timber", Vector3(0.75, 0.08, 0.1), Vector3(0.14, 0.12, 0.14), 0.0)
		"pole":                                # the stick, on end, out of the clay
			lump(c, "rust", Vector3(0.0, 0.05, 0.0), Vector3(0.4, 0.3, 0.4), 0.15)
			bar(c, "timber", Vector3(0.0, 0.1, 0.0), Vector3(0.12, 1.0, 0.0), 1)
			lump(c, "timber", Vector3(0.12, 1.05, 0.0), Vector3(0.12, 0.1, 0.12), 0.0)
		"coats":                               # two, folded, side by side
			box(c, "hide", Vector3(-0.7, 0.0, -0.25), Vector3(-0.08, 0.16, 0.25))
			box(c, "cloth", Vector3(0.02, 0.0, -0.25), Vector3(0.64, 0.16, 0.25))
			lump(c, "accent", Vector3(-0.02, 0.24, 0.0), Vector3(0.1, 0.08, 0.1), 0.0)
		"seats":                               # one, and the place worn by whoever sits there
			c.disc("path", c.cx, c.cz, 5.0, c.gy, c.gy)
			lump(c, "bone", Vector3(0.3, 0.14, 0.2), Vector3(0.14, 0.12, 0.12), 0.0)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "see", "at": road(rule("road_m") * 0.5, -0.8), "reach": 2.0, "text": word("see")}]
	if num("out") >= int(rule("wants")):
		return [{"key": "last", "at": row_at(int(rule("wants")) - 1), "reach": 1.7, "text": word("last")}]
	match stone:
		NONE:
			return [{"key": "stone", "at": pile(), "text": word("stone")}]
		HAND:
			return [{"key": "lay", "at": road(along_m(me()), -0.5), "reach": 1.4, "text": word("lay")}]
	return []


func use(key: String) -> void:
	match key:
		"see":
			put("met", 1)
			show(word("see_title"), word("see_text"))
		"stone":
			stone = HAND
			heat = 0.0
			warm = false
			cue("stone", pile(), -4.0, 1.4)
			say("in_hand" if num("out") + num("cold") == 0 else "in_hand_again")
		"lay":
			stone = LIES
			stone_x = along_m(me())
			heat = rule("cool_s") if warm else 0.0
			cue("stone", road(stone_x), -2.0, 1.2)
			_show_stone(road(stone_x))
			if not warm:
				say("laid_cold")
		"last":
			ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if id_c in ["one", "other"] and num("out") >= int(rule("wants")):
		end(id_c)


# ------------------------------------------------------------------ one thing at a time

func near(dt: float, p: Vector3) -> void:
	var d := flat(p, door)
	if d > 50.0:
		return
	_ticks(dt, d)
	match stone:
		HAND:
			heat += dt
			if not warm and heat >= rule("warms_s"):
				warm = true
				say("warm")
			if d > rule("lost_m"):
				stone = NONE
				say("dropped")
		LIES:
			if heat > 0.0:
				heat -= dt
				if heat <= 0.0 and warm:
					warm = false
					say("cooled")
	if _comes > 0.0:
		_comes -= dt
		if _comes <= 0.0:
			_gives()
	_hold = maxf(_hold - dt, 0.0)
	if _hold > 0.0 or _in_the_way(dt, p):
		for r: Dictionary in file:
			r["clip"] = "stand"
		return
	head += rule("mps") * dt
	_step_all()
	if stone == LIES:
		_find()
	elif stone == BORNE:
		var w := where(_bearer)
		var n := get_thing("stone")
		if n != null:
			n.global_position = (file[_bearer]["pos"] as Vector3) + Vector3(0.0, 0.3, 0.0)
		if float(w["x"]) < 0.35 or not bool(w["out"]):
			gone("stone")
			stone = NONE
			_bearer = -1
			_comes = rule("gives_s")
			cue("ticks", door, 0.0, 1.3)


func _step_all() -> void:
	var out := Vector3(_along.x, 0.0, _along.z)
	for k in file.size():
		var w := where(k)
		var home := bool(w["home"])
		var r: Dictionary = file[k]
		r["pos"] = road(float(w["x"]), 0.2 if home else -0.2)
		r["yaw"] = atan2(-out.x, -out.z) if home else atan2(out.x, out.z)
		r["shown"] = bool(w["out"]) and float(w["x"]) > 0.2
		r["clip"] = "walk"


## His boot in the road: the first who comes to it stands, and so they all stand, for a while.
func _in_the_way(dt: float, p: Vector3) -> bool:
	for r: Dictionary in file:
		if bool(r.get("shown", true)) and flat(p, r["pos"]) < 0.5:
			if _patience <= 0.0:
				return false                       # over it, then
			_patience -= dt
			if not _said_feel:
				_said_feel = true
				say("boot")
			return true
	_patience = minf(_patience + dt * 0.5, 5.0)
	return false


## Whoever comes home over the stone feels it: warm, and it goes in; cold, and it goes on the heap.
func _find() -> void:
	for k in file.size():
		var w := where(k)
		if not bool(w["home"]) or not bool(w["out"]) or absf(float(w["x"]) - stone_x) > 0.25:
			continue
		_hold = rule("hold_s")
		if heat > 0.0:
			_bearer = k
			stone = BORNE
			cue("lift", road(stone_x), 0.0, 1.2)
			say("taken")
		else:
			stone = NONE
			gone("stone")
			put("cold", mini(num("cold") + 1, 99))
			cue("stone", heap(), 0.0, 1.0)
			say("thrown")
			_lay()
		return


func _gives() -> void:
	if ended() != 0 or num("out") >= int(rule("wants")):
		return
	put("out", num("out") + 1)
	cue("gives", row_at(num("out") - 1), 0.0)
	_lay()
	say("out" + str(num("out")))


func _show_stone(p: Vector3) -> void:
	_small("stone", p, "white", 0.5)


## The hill ticks: slowly while nothing is to be done, quickly when something is on its way out.
func _ticks(dt: float, d: float) -> void:
	_tick -= dt
	if _tick <= 0.0 and d < 24.0:
		_tick = 0.35 if _comes > 0.0 else 1.7
		cue("tick", door, -8.0, 1.6, 22.0)
