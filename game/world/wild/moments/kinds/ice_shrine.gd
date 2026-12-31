extends PlaceMoment
## The ice shrine: in the middle of a sentence. Her words froze as she spoke them, outward, and stand before her in the snow, the first the
## nearest. He takes them up, three at a time and not for too long, and lays them on a step in the order in which they were said: the right
## one freezes fast, a wrong one slides off and stands where it was. The seventh he may lay down, or keep.
## Kept: `met`, `laid` (how many lie fast: always the first so many), `slid` (how many slid off). What he carries is water after a load.

const Shades := preload("res://world/pois/bodies/sk/shapes.gd")
const Ice := preload("res://world/pois/bodies/y/water_kit.gd")
const K := 0.19                           # how finely it is drawn
const N := 7

var at_word: Array[Vector3] = []          # where each stands
var hand: Array = []                      # {i, left}: what he carries, the first taken first
var _step := Vector3.INF
var _floor := INF
var _drip := false


func ready() -> void:
	if at_word.is_empty() or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_step = clear_of_spot([at(1.35, half.y + 2.3), at(-3.4, half.y + 1.2), at(3.8, half.y + 1.2), at(0.6, half.y + 4.8), at(5.2, half.y + 3.4), at(-5.2, half.y + 3.4), at(0.0, half.y + 7.5)])
		_strew()
	hand.clear()
	_drip = false
	_lay()


# ------------------------------------------------------------------ where they are

func step_m() -> Vector3:                 # the step, beside the way in
	return _step


func beside() -> Vector3:                 # where somebody has been sitting the whole time
	return foot(step_m() + _out(1.35) * 2.6)


func _out(turn: float) -> Vector3:
	return Vector3(sin(yaw + turn), 0.0, cos(yaw + turn))


## Outwards from the step, each farther than the one before, and never two in one line: over the driest and evenest of a few ways.
func _strew() -> void:
	at_word.clear()
	var from := step_m()
	var turns: Array[float] = [-0.95, -0.55, -0.2, 0.15, 0.5, 0.85]
	var was := 9.0
	for i in N:
		var far := rule("first_m") + rule("apart_m") * float(i)
		var best := from + _out(0.0) * far
		var least := INF
		var took := 0.0
		for q in turns.size():
			var a := turns[(q + int(draw01("word%d" % i, false) * 6.0)) % turns.size()]
			if absf(a - was) < 0.3:
				continue
			var c := from + _out(a) * far
			var bad := way_cost(from, _out(a), far) + 0.05 * float(q)
			for o in at_word:
				bad += 6.0 if flat(o, c) < 1.9 else 0.0
			if bad < least:
				least = bad
				best = c
				took = a
		was = took
		at_word.append(foot(Vector3(best.x, PlaceMoments.ground(lv, best), best.z)))


func part(i: int) -> String:
	return String((tale_row().get("parts", doc["parts"]) as Array)[i])


## The first n of them as one sentence, with dots where it breaks off.
func row(n: int) -> String:
	var out := ""
	for i in n:
		out += ("" if i == 0 else " ") + part(i)
	return out if n >= N else out + (" ..." if n > 0 else "")


func in_hand(i: int) -> bool:
	return hand.any(func(h: Dictionary) -> bool: return int(h["i"]) == i)


func laid() -> int:
	return num("laid") if ended() == 0 else (N if String(end_row()["id"]) == "lay" else N - 1)


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	var n := laid()
	_fine("step", step_m(), yaw, Vector2(1.45, 0.5), 0.8, func(c: PoiCanvas) -> void:
		_ice(c)
		_box(c, "ice", Vector3(-1.2, 0.0, -0.26), Vector3(1.2, 0.2, 0.26))
		_box(c, "rime", Vector3(-1.24, 0.0, -0.3), Vector3(1.24, 0.09, 0.3))
		for q in N:
			var x := -0.99 + 0.33 * float(q)
			if q < n:
				_shard(c, Vector3(x, 0.17, 0.0), 0.5, q)
			else:                          # its notch
				c.clear(c.vi((x - 0.08) / K), c.vy(0.13 / K), c.vk(-0.1 / K), c.vi((x + 0.08) / K), c.vy(0.24 / K), c.vk(0.3 / K))
				_box(c, "deep", Vector3(x - 0.08, 0.1, -0.1), Vector3(x + 0.08, 0.12, 0.26)), n)
	for i in N:
		if i < n or in_hand(i):
			gone("word%d" % i)
		else:
			var q := i
			_fine("word%d" % i, at_word[i], yaw + float(i) * 1.1, Vector2(0.45, 0.45), 1.1, func(c: PoiCanvas) -> void:
				_ice(c)
				_shard(c, Vector3.ZERO, 1.0, q)
				_lump(c, "snow", Vector3(0.0, 0.0, 0.0), Vector3(0.36, 0.09, 0.32), 0.3), i)
	var hollows: Array[Transform3D] = []      # where each stood: too small to be seen while it is there
	for i in N:
		hollows.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * K if i < n or in_hand(i) else Vector3.ONE * 0.001), at_word[i]))
	many("hollows", hollows, Vector2(0.5, 0.5) / K, 0.4 / K, func(c: PoiCanvas) -> void:
		c.disc("snow", c.cx, c.cz, 0.4 / K * PoiCanvas.INV, c.gy, c.gy)
		c.ring("snow", c.cx, c.cz, 0.34 / K * PoiCanvas.INV, 0.2 / K * PoiCanvas.INV, c.gy + 1, c.gy + 1)
		c.disc("water", c.cx, c.cz, 0.13 / K * PoiCanvas.INV, c.gy, c.gy))
	if tale == 2:
		_his_things(n)


static func _ice(c: PoiCanvas) -> void:
	c.roles = c.roles.duplicate()
	Ice.role(c, "ice", "glacierice", "glacier", false, VoxelPalette.Surface.GLASS)
	Ice.role(c, "rime", "iceblock", "", false, VoxelPalette.Surface.GLASS)
	Ice.role(c, "deep", "deepice", "glacier", false, VoxelPalette.Surface.GLASS)
	c.pal.register_group(&"mo_breath", ((PoiStyle._json(Shades.SHADES)["groups"] as Dictionary)["foam"] as Array), 0.0, true)
	c.roles["breath"] = &"mo_breath"
	c.pal.apply_to(c.vol)


## A splinter `k` of its size, each of its own growth, with something white and lit in the thick of it.
static func _shard(c: PoiCanvas, p: Vector3, k: float, n: int) -> void:
	var lean := Vector3(0.1 * sin(float(n) * 2.3), 0.0, 0.08 * cos(float(n) * 1.7)) * k
	var tall := (0.82 + 0.05 * float((n * 3) % 4)) * k
	Shades.taper(c, "ice", p / K, (p + lean + Vector3(0.0, tall, 0.0)) / K, 0.1 * k / K, 0.015 * k / K)
	for q in 5:                              # the breath: wisps that shine through its sides
		var w := float(q) * 1.9 + float(n)
		var at_y := 0.2 + 0.09 * float(q)
		var r := 0.1 * k * (1.0 - at_y)
		var on_it := p + lean * at_y + Vector3(sin(w) * r, tall * at_y, cos(w) * r)
		Shades.taper(c, "breath", on_it / K, (on_it + Vector3(0.0, tall * 0.15, 0.0)) / K, 0.035 * k / K, 0.02 * k / K)
	for q in 2:
		var a := float(n) * 1.3 + 2.4 * float(q)
		var out := Vector3(sin(a), 0.0, cos(a)) * k
		Shades.taper(c, "rime" if q == 0 else "ice", (p + out * 0.06) / K, (p + out * 0.2 + Vector3(0.0, tall * (0.5 - 0.14 * float(q)), 0.0)) / K, 0.06 * k / K, 0.012 * k / K)


## Who sits by the way when six of them lie there; and what he leaves behind.
func _his_things(n: int) -> void:
	var over_ := ended() != 0
	var sits := int(end_row().get("sits", 0)) == 1 if over_ else (n >= N - 1 and int(rule("sitter")) == 1)
	var turned := StandIns.yaw_to(beside(), step_m())
	if sits:
		if not folks.has_person("sitter"):
			folk("sitter", doc["sitter_look"], beside(), turned, "sit")
		_fine("stone", beside() - Vector3(sin(turned), 0.0, cos(turned)) * 0.08, turned, Vector2(0.5, 0.5), 0.7, func(c: PoiCanvas) -> void:
			_lump(c, "stone", Vector3(0.0, 0.16, 0.0), Vector3(0.36, 0.28, 0.3), 0.2)
			_lump(c, "snow", Vector3(0.0, 0.03, 0.0), Vector3(0.46, 0.1, 0.42), 0.3))
	else:
		no_folk("sitter")
		gone("stone")
	if sits or int(end_row().get("scythe", 0)) == 1:
		var p := foot(beside() + _out(-0.4) * 0.75) if sits else foot(step_m() + _out(1.57) * 1.35)
		_fine("scythe", p, turned + 0.3, Vector2(0.9, 0.4), 2.2, func(c: PoiCanvas) -> void:
			_bar(c, "timber", Vector3(0.12, 0.0, 0.18), Vector3(-0.08, 1.95, -0.14), 1)
			_bar(c, "timber", Vector3(0.05, 0.8, 0.05), Vector3(0.05, 0.85, 0.28), 1)
			_bar(c, "timber", Vector3(0.0, 1.3, -0.04), Vector3(0.0, 1.35, 0.2), 1)
			for q in 22:                       # the blade: broad at the heel, bowed, down to a point
				var t := float(q) / 21.0
				var top := 2.0 + 0.1 * sin(PI * t) - 0.42 * t * t
				_box(c, "stone" if q % 5 != 0 else "rust", Vector3(-0.1 + 0.86 * t, top - 0.13 * (1.0 - t) - 0.02, -0.14), Vector3(-0.06 + 0.86 * t, top, -0.14)))
	else:
		gone("scythe")


## Drawn at 1/K of its size and set down K times as large: a voxel is then a finger, not a hand. In metres of the thing itself.
static func _box(c: PoiCanvas, role: String, a: Vector3, b: Vector3) -> void:
	box(c, role, a / K, b / K)


static func _bar(c: PoiCanvas, role: String, a: Vector3, b: Vector3, thick := 1) -> void:
	bar(c, role, a / K, b / K, thick)


static func _lump(c: PoiCanvas, role: String, p: Vector3, r: Vector3, rough := 0.1) -> void:
	lump(c, role, p / K, r / K, rough)


func _fine(name: String, p: Vector3, turn_yaw: float, half_m: Vector2, high: float, draw: Callable, sig := 0) -> Node3D:
	var n := thing(name, p, turn_yaw, half_m / K, high / K, draw, false, sig)
	n.scale = Vector3.ONE * K
	return n



# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "look", "at": step_m(), "reach": 1.9, "text": word("look")}]
	var out: Array = []
	if not hand.is_empty():
		out.append({"key": "lay", "at": step_m(), "reach": 1.6, "text": word("lay", {"w": part(int(hand[0]["i"]))})})
	for i in range(num("laid"), N):
		if not in_hand(i):
			out.append({"key": "take%d" % i, "at": at_word[i], "reach": 1.1, "text": word("take")})
	return out


func use(key: String) -> void:
	if key == "look":
		put("met", 1)
		show(word("met_title"), word("met_text"))
	elif key == "lay":
		_lay_down()
	else:
		var i := int(key.right(1))
		if hand.size() >= int(rule("hands")):
			say("full")
			return
		hand.append({"i": i, "left": rule("melt_s")})
		cue("take", at_word[i])
		say("says", {"w": part(i)})
		_lay()


func _lay_down() -> void:
	var i := int(hand[0]["i"])
	if i != num("laid"):
		hand.pop_front()
		put("slid", mini(num("slid") + 1, 99))
		cue("slides", step_m())
		_lay()
		say("slides" if num("slid") < 2 else "slides2")
		return
	if i == N - 1:
		ask(word("ask_title"), word("ask_text", {"row": row(N - 1)}), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])
		return
	hand.pop_front()
	put("laid", i + 1)
	cue("fits", step_m())
	_lay()
	say("fits", {"row": row(i + 1)})


func chose(id_c: String) -> void:
	if num("laid") != N - 1 or not id_c in ["one", "other"]:
		return
	hand.clear()
	cue("whole" if id_c == "one" else "melts", step_m())
	end("lay" if id_c == "one" else "keep", {"all": row(N), "row": row(N - 1)})


# ------------------------------------------------------------------ what he carries

func near(dt: float, p: Vector3) -> void:
	if ended() != 0 or hand.is_empty():
		return
	var far := flat(p, step_m()) > rule("gone_m")
	for h: Dictionary in hand:
		h["left"] = float(h["left"]) - dt
	var first: Dictionary = hand[0]
	if float(first["left"]) <= 0.0 or far:
		hand.pop_front()
		_drip = false
		cue("melts", p)
		_lay()
		say("melts", {"w": part(int(first["i"]))})
	elif float(first["left"]) < rule("drips_s") and not _drip:
		_drip = true
		say("drips")
	elif float(first["left"]) >= rule("drips_s"):
		_drip = false
