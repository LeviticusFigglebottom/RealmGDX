extends PlaceMoment
## The cave mouth: the shadow on the wall. Out before the cave leans a smooth slab with the outlines of three people on it in red earth, and
## opposite lies a hearth. By night, when that burns, whoever stands between them throws his shadow on the stone: the nearer the fire the larger,
## a step aside and it wanders off by more than a step. Where it fits an outline, and he stands still, the outline takes it over and moves. One of
## them has its arm up, and there he has to lift his. The shadow is reckoned here and lies on the stone as a dark form of its own; nothing hangs on
## what the renderer makes of a light.
## Kept: `met`, `got` (which outlines are filled, one bit each), `off` (how often he stood where nothing fitted), `won`.

const Room := preload("res://world/wild/moments/moment_room.gd")
const WALL := -2.3                        # the stone's face, in the field's metres (its front is the y of it)
const FIRE := 2.2
const FIRE_H := 0.35                      # so high over the ground is the light
const REACH_X := 2.8                      # half the stone's breadth a shadow can lie on, and how high
const TOP := 3.85
const PIC := Vector2(1.6, 2.24)           # the metres a picture of somebody covers at his true size, feet below
const PX := 54.0                          # its dots a metre

enum {DARK, BURNS, DONE}

static var _pictures: Dictionary = {}     # "pose|frame|line" -> ImageTexture

var mid_ := Vector3.INF
var mode := DARK
var shade := Vector3.ZERO                 # his shadow: where across the stone, 0, how many times as large (0: none)
var fit := -1                             # which outline he would fill just now
var _hold := 0.0
var _idle := 0.0
var _told_at := Vector2.INF               # where he stood when he was last told something
var _foot := 0.0                          # the ground at the stone's foot
var _floor := INF
var _done_at := 0.0
var _look := 0.0
var _hot := false                         # does it burn?
var _pull := 0.0                          # how far his shadow has slipped into the outline


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, rule("room_m"))
		_foot = here(Vector2(0.0, WALL + 0.5)).y
	mode = DARK
	fit = -1
	shade = Vector3.ZERO
	_hold = 0.0
	_look = 0.0
	gone("mine")
	_hot = _should_burn()
	_lay()


func here(q: Vector2) -> Vector3:
	var w := PoiBody.turn(q, yaw)
	return foot(mid_ + Vector3(w.x, 0.0, w.y))


func field(p: Vector3) -> Vector2:
	return PoiBody.turn(Vector2(p.x - mid_.x, p.z - mid_.z), -yaw)


func figures() -> Array:
	return tale_row().get("figures", doc["figures"])


func has(i: int) -> bool:
	return (num("got") >> i) & 1 == 1


func _should_burn() -> bool:              # without his doing
	if not in_hours():
		return false
	return num("won") != 0 if ended() == 0 else String(end_row()["id"]) == "hand"


# ------------------------------------------------------------------ the rule

## A shadow on the stone of somebody who stands at `q`: (where across it, how many times as large as he); (0, 0) behind the fire or the stone.
static func cast(q: Vector2) -> Vector2:
	var d := FIRE - q.y
	if d < 0.4 or q.y < WALL + 0.1:
		return Vector2.ZERO
	var k := (FIRE - WALL) / d
	return Vector2(q.x * k, k)


## Where one has to stand for a figure of that size there.
static func stand_for(fig: Dictionary) -> Vector2:
	var k := float(fig["size"])
	return Vector2(float(fig["x"]) / k, FIRE - (FIRE - WALL) / k)


## The open outline that a shadow fills, -1 none.
func fits(c: Vector2) -> int:
	for i in figures().size():
		var f: Dictionary = figures()[i]
		if not has(i) and c.y > 0.0 and absf(c.y / float(f["size"]) - 1.0) <= rule("size_off") and absf(c.x - float(f["x"])) <= rule("place_off"):
			return i
	return -1


## The open outline that a shadow comes nearest to.
func nearest(c: Vector2) -> int:
	var best := -1
	var least := INF
	for i in figures().size():
		var f: Dictionary = figures()[i]
		var bad := absf(c.y / float(f["size"]) - 1.0) * 3.0 + absf(c.x - float(f["x"]))
		if not has(i) and bad < least:
			least = bad
			best = i
	return best


# ------------------------------------------------------------------ what is there

func _lay() -> void:
	var slab := here(Vector2(0.0, WALL - 0.3))
	slab.y = _foot
	carved("slab", slab, yaw, Vector2(3.5, 1.1), 4.6, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "slab", Vector3.ZERO, Basis.IDENTITY, {"draw": _draw_slab, "stops": [[Vector3(0.0, 1.9, -0.1), Vector3(5.9, 4.4, 0.6)]]}), true)
	_hearth()
	carved("earth", here(Vector2(-2.5, WALL + 0.75)), yaw, Vector2(0.6, 0.6), 0.5, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "earth", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_earth}))
	for i in figures().size():
		var f: Dictionary = figures()[i]
		_quad("line%d" % i, String(f["pose"]), 0, true, float(f["x"]), float(f["size"]), 0.012)
	var how := String(end_row().get("id", ""))
	for i in (tale_row().get("prints", []) as Array).size():
		_hand("print%d" % i, tale_row()["prints"][i])
	if how == "hand":
		_hand("mine_hand", tale_row().get("hand", doc["hand"]))
		var f: Dictionary = tale_row().get("fourth", doc["fourth"])
		_quad("line3", String(f["pose"]), 0, true, float(f["x"]), float(f["size"]), 0.012)
	if ended() == 0:
		var who: Dictionary = tale_row().get("who", doc["who"])
		var w := here(_v(doc["stands"]))
		folk("asks", who, w, StandIns.yaw_to(w, here(Vector2(0.0, 0.4))), String(who.get("does", "idle_look")), String(who.get("holds", "")))
		if tale_row().has("with"):
			w = here(_v(doc["stands"]) + Vector2(-0.55, 0.75))
			folk("with", tale_row()["with"], w, StandIns.yaw_to(w, here(Vector2(0.0, WALL))))
	_move_them()
	_worn()


func _hearth() -> void:
	var n := 2 if _hot else (1 if String(end_row().get("id", "")) == "left" else 0)
	carved("hearth", here(Vector2(0.0, FIRE)), yaw, Vector2(0.9, 0.9), 1.0, func(c: PoiCanvas) -> void:
		if n == 2:
			c.flame(Vector3(0.0, 0.3, 0.0), 0.6)
		PoiFine.put(c, "hearth", Vector3.ZERO, Basis.IDENTITY, {"state": n, "draw": _draw_hearth, "solid": false}), false, n)
	if _hot:
		lamp("fire", here(Vector2(0.0, FIRE - 0.1)) + Vector3(0.0, 0.75, 0.0), "lamp", 4.2, 12.0)
	else:
		gone("fire")


## From the third time on the ground shows where somebody stood before him, often.
func _worn() -> void:
	var at_all: Array[Transform3D] = []
	if ended() == 0 and num("won") == 0 and num("off") >= int(rule("worn_from")):
		for i in figures().size():
			if not has(i):
				at_all.append(Transform3D(Basis(Vector3.UP, yaw), here(stand_for(figures()[i])) + Vector3(0.0, 0.01, 0.0)))
	if at_all.is_empty():
		gone("worn")
		return
	many("worn", at_all, Vector2(0.4, 0.4), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "worn", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_worn}), at_all.size(), true)


static func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


# ------------------------------------------------------------------ what lies on the stone

## A picture of somebody on the stone, `k` times as large as he is, his feet where a light so low throws them.
func _quad(name: String, pose: String, frame: int, line: bool, x: float, k: float, out_m: float) -> void:
	var n := get_thing(name) as MeshInstance3D
	if n == null:
		n = _flat(name)
	if not pm.pl.bodies.visuals:
		return
	var w := PIC * k
	var lo := Vector2(x - w.x * 0.5, FIRE_H * (1.0 - k) - 0.04 * k)
	var a := Vector2(maxf(lo.x, -REACH_X), maxf(lo.y, -0.3))
	var b := Vector2(minf(lo.x + w.x, REACH_X), minf(lo.y + w.y, TOP))
	n.visible = b.x - a.x > 0.05 and b.y - a.y > 0.05
	if not n.visible:
		return
	var mat := n.material_override as StandardMaterial3D
	mat.albedo_texture = _picture(pose, frame, line)
	mat.uv1_scale = Vector3((b.x - a.x) / w.x, (b.y - a.y) / w.y, 1.0)
	mat.uv1_offset = Vector3((a.x - lo.x) / w.x, (lo.y + w.y - b.y) / w.y, 0.0)
	_on_stone(n, (a + b) * 0.5, b - a, out_m)


func _on_stone(n: MeshInstance3D, at_: Vector2, size: Vector2, out_m: float) -> void:
	var q := PoiBody.turn(Vector2(at_.x, WALL + out_m), yaw)
	n.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(size.x, size.y, 1.0)), Vector3(mid_.x + q.x, _foot + at_.y, mid_.z + q.y))


func _flat(name: String) -> MeshInstance3D:
	var n := look_node(null) if pm.pl.bodies.visuals else MeshInstance3D.new()
	n.name = name
	node.add_child(n)
	_things[name] = n
	_made[name] = 1
	return n


## A hand that somebody blew red earth over: `r` {x, y, size}.
func _hand(name: String, r: Dictionary) -> void:
	var n := get_thing(name) as MeshInstance3D
	if n == null:
		n = _flat(name)
	if not pm.pl.bodies.visuals:
		return
	(n.material_override as StandardMaterial3D).albedo_texture = _hand_picture()
	_on_stone(n, _v([r["x"], r["y"]]), Vector2.ONE * float(r["size"]) * 2.1, 0.016)


func _colours() -> Array[Color]:           # the red earth, the dark of a shadow
	var c := PoiCanvas.new(pm._style(self), Vector2(0.5, 0.5), 0.5, 0.5, 1, "intact", "low")
	return [c.pal.color_of(c.ids("blood")[1]).lerp(c.pal.color_of(c.ids("ember")[1]), 0.35), c.pal.color_of(c.ids("char")[0]).darkened(0.5)]


func _picture(pose: String, frame: int, line: bool) -> ImageTexture:
	var key := "%s|%d|%s" % [pose, frame, line]
	if not _pictures.has(key):
		_pictures[key] = ImageTexture.create_from_image(_drawn(body(pose, frame), line, _colours()[0 if line else 1]))
	return _pictures[key]


static func _away(q: Vector2, bars: Array) -> float:      # how far outside the form a point lies
	var d := INF
	for b: Array in bars:
		var a: Vector2 = b[0]
		var along: Vector2 = (b[1] as Vector2) - a
		var t := clampf((q - a).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
		d = minf(d, q.distance_to(a + along * t) - lerpf(float(b[2]), float(b[3]), t))
		if d < -0.05:
			break
	return d


static func _drawn(bars: Array, line: bool, col: Color) -> Image:
	var w := int(PIC.x * PX)
	var h := int(PIC.y * PX)
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var d := _away(Vector2((float(x) + 0.5) / PX - PIC.x * 0.5, PIC.y - 0.04 - (float(y) + 0.5) / PX), bars)
			var a := clampf(0.5 - d * PX * 0.6, 0.0, 1.0) * 0.8
			if line:
				var grain := VoxelVolume.value_noise(float(x) * 0.5, float(y) * 0.5, 9)
				a = clampf(1.5 - absf(d - 0.012) * PX * 1.1, 0.0, 1.0) * clampf(0.45 + grain, 0.0, 1.0)
			im.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return im


func _hand_picture() -> ImageTexture:
	if not _pictures.has("hand"):
		var bars: Array = [[Vector2(0.0, -0.1), Vector2(0.0, 0.02), 0.15, 0.17], [Vector2(0.0, -0.42), Vector2(0.0, -0.1), 0.09, 0.11]]
		var long_: Array[float] = [0.25, 0.31, 0.29, 0.2]
		for q in 4:
			var a := Vector2(-0.13 + 0.087 * float(q), 0.1)
			bars.append([a, a + Vector2(-0.07 + 0.05 * float(q), long_[q]), 0.042, 0.034])
		bars.append([Vector2(0.12, -0.08), Vector2(0.31, 0.08), 0.05, 0.036])
		var col := _colours()[0]
		var im := Image.create(72, 72, false, Image.FORMAT_RGBA8)
		for y in 72:
			for x in 72:
				var q := Vector2((float(x) + 0.5) / 36.0 - 1.0, 1.0 - (float(y) + 0.5) / 36.0) * 0.52
				var dust := VoxelVolume.value_noise(float(x) * 0.8, float(y) * 0.8, 5)
				im.set_pixel(x, y, Color(col.r, col.g, col.b, clampf(_away(q, bars) * 40.0, 0.0, 1.0) * clampf(1.5 - q.length() * 2.9 + 0.5 * dust, 0.0, 1.0)))
		_pictures["hand"] = ImageTexture.create_from_image(im)
	return _pictures["hand"]


## Somebody as his shadow has him, a grown man's height whoever he is: [from, to, half as thick there, and there], metres, y up. `frame` 1: the
## other half of what he does.
static func body(pose: String, frame: int) -> Array:
	var o := float(frame)
	var e := 1.0 - 2.0 * o
	if pose in ["child", "girl"]:
		return _small(o, pose == "girl")
	var arms: Array[Vector2] = [Vector2(-0.26, 1.12), Vector2(-0.25, 0.85), Vector2(0.26, 1.12), Vector2(0.25, 0.85)]
	var legs: Array[Vector2] = [Vector2(-0.1, 0.5), Vector2(-0.11, 0.06), Vector2(0.1, 0.5), Vector2(0.11, 0.06)]
	var more: Array = []
	var head := Vector2(0.0, 1.62)
	match pose:
		"walk":
			legs = [Vector2(-0.14 * e, 0.5), Vector2(-0.24 * e, 0.07), Vector2(0.12 * e, 0.53), Vector2(0.2 * e, 0.07)]
		"hat":
			legs = [Vector2(-0.12 * e, 0.5), Vector2(-0.18 * e, 0.07), Vector2(0.12 * e, 0.53), Vector2(0.18 * e, 0.07)]
			arms[2] = Vector2(0.32, 1.2)
			arms[3] = Vector2(0.39, 1.12)
			more = [[Vector2(-0.24, 1.72), Vector2(0.24, 1.7), 0.018, 0.018], [Vector2(0.0, 1.74), Vector2(0.01, 1.84), 0.12, 0.09], [Vector2(-0.24, 1.1), Vector2(-0.22, 1.36), 0.13, 0.11], [Vector2(0.4, 0.04), Vector2(0.38, 1.5), 0.016, 0.02]]
		"horns":
			arms = [Vector2(-0.36, 1.5), Vector2(-0.25, 1.78), Vector2(0.36, 1.5), Vector2(0.25, 1.78)]
			legs = [Vector2(-0.18, 0.52), Vector2(-0.2, 0.06 + 0.14 * o), Vector2(0.18, 0.52), Vector2(0.2, 0.2 - 0.14 * o)]
			for s: float in [-1.0, 1.0]:
				more.append_array([[Vector2(0.16 * s, 1.72), Vector2(0.44 * s, 1.95), 0.028, 0.022], [Vector2(0.44 * s, 1.95), Vector2(0.4 * s, 2.15), 0.022, 0.008],
					[Vector2(0.36 * s, 1.88), Vector2(0.56 * s, 1.84), 0.014, 0.022], [Vector2(0.45 * s, 2.0), Vector2(0.58 * s, 2.04), 0.01, 0.026]])
			more.append([Vector2(0.0, 1.25), Vector2(0.0, 0.85), 0.2, 0.26])
		"spear":
			arms = [Vector2(-0.4, 1.34), Vector2(-0.62 - 0.04 * o, 1.42), Vector2(0.36 - 0.2 * o, 1.56), Vector2(0.28 - 0.3 * o, 1.82)]
			legs = [Vector2(-0.24, 0.52), Vector2(-0.3, 0.06), Vector2(0.16, 0.5), Vector2(0.32, 0.07)]
			more = [[Vector2(-0.6 - 0.14 * o, 2.0 - 0.12 * o), Vector2(0.74 - 0.3 * o, 1.72), 0.013, 0.013], [Vector2(-0.74 - 0.04 * o, 2.03 - 0.12 * o), Vector2(-0.6 - 0.1 * o, 2.0 - 0.12 * o), 0.004, 0.034]]
		"run":
			arms = [Vector2(-0.34, 1.2), Vector2(-0.44, 1.4 - 0.3 * o), Vector2(0.34, 1.24), Vector2(0.4, 1.0 + 0.3 * o)]
			legs = [Vector2(-0.24 * e, 0.58), Vector2(-0.52 * e, 0.42), Vector2(0.2 * e, 0.52), Vector2(0.42 * e, 0.1)]
			more = [[Vector2(0.02, 1.7), Vector2(0.24, 1.78), 0.05, 0.01]]
		"lift":
			arms = [Vector2(-0.3, 1.58), Vector2(-0.2, 1.88 + 0.08 * o), Vector2(0.3, 1.58), Vector2(0.2, 1.88 + 0.08 * o)]
			more = [[Vector2(0.0, 1.0), Vector2(0.0, 0.3), 0.15, 0.29], [Vector2(0.0, 1.74), Vector2(0.03, 1.77), 0.07, 0.07]]
		"stick":
			head = Vector2(0.17, 1.5 - 0.03 * o)
			arms = [Vector2(-0.2, 1.12), Vector2(0.02, 1.0), Vector2(0.32, 1.16), Vector2(0.44 + 0.03 * o, 1.1)]
			more = [[Vector2(0.0, 1.0), Vector2(-0.03, 0.25), 0.17, 0.28], [Vector2(0.45 + 0.12 * o, 0.03), Vector2(0.44 + 0.03 * o, 1.22), 0.016, 0.022], [Vector2(-0.04, 1.28), Vector2(0.08, 1.4), 0.17, 0.13], [Vector2(0.1, 1.5), Vector2(0.05, 1.44), 0.11, 0.11]]
		"load":
			arms = [Vector2(-0.34, 1.34), Vector2(-0.28, 1.62), Vector2(0.34, 1.34), Vector2(0.28, 1.62)]
			legs = [Vector2(-0.16, 0.5), Vector2(-0.18, 0.06 + 0.07 * o), Vector2(0.16, 0.5), Vector2(0.2, 0.13 - 0.07 * o)]
			more = [[Vector2(-0.34, 1.86), Vector2(0.34, 1.9), 0.15, 0.13], [Vector2(-0.1, 1.95), Vector2(0.14, 1.96), 0.15, 0.13], [Vector2(0.0, 1.25), Vector2(0.0, 0.95), 0.2, 0.18]]
		"wave":
			arms[2] = Vector2(0.36, 1.58)
			arms[3] = Vector2(0.46 - 0.22 * o, 1.88)
			more = [[Vector2(0.0, 1.0), Vector2(0.0, 0.35), 0.15, 0.25], [Vector2(-0.08, 1.66), Vector2(-0.17, 1.38), 0.09, 0.04]]
		"pipe":
			arms = [Vector2(0.06, 1.24), Vector2(0.24, 1.47), Vector2(0.38, 1.28), Vector2(0.36, 1.44)]
			more = [[Vector2(0.08, 1.56), Vector2(0.5, 1.4 + 0.05 * o), 0.014, 0.022]]
			legs[2] = Vector2(0.14, 0.52)
			legs[3] = Vector2(0.16, 0.06 + 0.1 * o)
		"brush":
			arms = [Vector2(-0.24, 1.14), Vector2(-0.12, 1.02), Vector2(0.36, 1.36), Vector2(0.52, 1.52 - 0.14 * o)]
			more = [[Vector2(0.5, 1.5 - 0.14 * o), Vector2(0.7, 1.62 - 0.16 * o), 0.012, 0.01], [Vector2(0.69, 1.61 - 0.16 * o), Vector2(0.76, 1.66 - 0.16 * o), 0.028, 0.008], [Vector2(-0.13, 1.0), Vector2(-0.07, 1.0), 0.06, 0.06]]
	var out: Array = [[head, head + Vector2(0.0, 0.03), 0.115, 0.105], [Vector2(head.x * 0.7, 1.44), head, 0.055, 0.05], [Vector2(0.0, 1.3), Vector2(0.0, 1.0), 0.165, 0.14],
		[Vector2(-0.16, 1.37), Vector2(0.16, 1.37), 0.075, 0.075], [Vector2(-0.06, 0.93), Vector2(0.06, 0.93), 0.1, 0.1]]
	for s in 2:
		var side := -1.0 if s == 0 else 1.0
		out.append([Vector2(0.19 * side, 1.37), arms[s * 2], 0.06, 0.05])
		out.append([arms[s * 2], arms[s * 2 + 1], 0.048, 0.036])
		out.append([Vector2(0.08 * side, 0.92), legs[s * 2], 0.085, 0.062])
		out.append([legs[s * 2], legs[s * 2 + 1], 0.058, 0.042])
		out.append([legs[s * 2 + 1], legs[s * 2 + 1] + Vector2(0.07 * side, -0.02), 0.04, 0.032])
	return out + more


## A child that stood so near the fire that its shadow is as large as anybody's: mostly head, a smock, plaits.
static func _small(o: float, up: bool) -> Array:
	var elbow := Vector2(0.34, 1.7) if up else Vector2(0.38, 1.16 - 0.16 * o)
	return [[Vector2(0.0, 1.5), Vector2(0.0, 1.54), 0.19, 0.18], [Vector2(0.0, 1.28), Vector2(0.0, 0.62), 0.13, 0.27], [Vector2(-0.12, 0.6), Vector2(-0.14 - 0.05 * o, 0.06 + 0.06 * o), 0.08, 0.055],
		[Vector2(0.12, 0.6), Vector2(0.14, 0.12 - 0.06 * o), 0.08, 0.055], [Vector2(-0.14, 1.2), Vector2(-0.38, 1.0 + 0.16 * o), 0.06, 0.045],
		[Vector2(0.14, 1.2), elbow, 0.06, 0.045], [elbow, elbow + (Vector2(-0.01, 0.25) if up else Vector2(0.05, 0.02)), 0.045, 0.05],
		[Vector2(-0.15, 1.52), Vector2(-0.3, 1.34 + 0.06 * o), 0.05, 0.03], [Vector2(0.15, 1.52), Vector2(0.3, 1.34 + 0.06 * o), 0.05, 0.03]]


## Those who are in their outlines go on with what they were at, as long as the fire burns.
func _move_them() -> void:
	var how := String(end_row().get("id", ""))
	for i in figures().size() + 1:
		var fourth := i == figures().size()
		if not _hot or (fourth and how != "hand") or (not fourth and not has(i) and num("won") == 0 and how != "hand"):
			gone("shade%d" % i)
			continue
		var f: Dictionary = figures()[i] if not fourth else tale_row().get("fourth", doc["fourth"])
		var beat := time * (1.5 + 0.25 * float(i)) + float(i) * 0.7
		_quad("shade%d" % i, String(f["pose"]), int(beat) % 2, false, float(f["x"]) + 0.09 * float(f["size"]) * sin(beat * 0.9), float(f["size"]) * (1.0 + 0.015 * sin(beat * PI)), 0.02 + 0.003 * float(i))


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or mode == DONE:
		return []
	if num("met") == 0:
		return [{"key": "look", "at": here(_v(doc["hears"])), "reach": 1.7, "text": word("look")}]
	if num("won") != 0:
		return [{"key": "tell", "at": here(Vector2(0.0, -0.2)), "reach": 1.9, "text": word("tell")}]
	if mode == DARK:
		return [{"key": "light", "at": here(Vector2(0.0, FIRE + 0.7)), "reach": 1.6, "text": word("light" if in_hours() else "by_day_key")}]
	if fit >= 0 and bool(figures()[fit].get("lift", false)):
		return [{"key": "lift", "at": me(), "reach": 1.5, "text": word("lift")}]
	return []


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"light":
			if in_hours():
				_light()
			else:
				say("by_day")
		"lift":
			_take(fit)
		"tell":
			_ask()


func chose(c: String) -> void:
	if num("won") != 0 and c in ["hand", "left"]:
		end(c)


func _light() -> void:
	mode = BURNS
	_hot = true
	_told_at = field(me())
	_idle = 0.0
	cue("light", here(Vector2(0.0, FIRE)), 0.0)
	_hearth()
	_move_them()
	say("lit" if num("got") == 0 else "lit_again")


func _ask() -> void:
	ask(word("won_title"), word("won_text"), [{"id": "hand", "text": word("hand")}, {"id": "left", "text": word("left")}])


func near(dt: float, p: Vector3) -> void:
	_look -= dt
	if _look <= 0.0:
		_look = 0.5
		if mode == DARK and _hot != _should_burn():
			_hot = not _hot
			_hearth()
			_move_them()
		elif mode == BURNS and not in_hours():                # it got light over it
			mode = DARK
			_hot = false
			gone("mine")
			_hearth()
			_move_them()
			say("by_day")
	if not _hot:
		return
	var l := get_thing("fire") as OmniLight3D
	if l != null:
		l.light_energy = 4.2 + 0.35 * sin(time * 11.0) + 0.25 * sin(time * 17.3)
	if pm.pl.bodies.visuals:
		_move_them()
	if mode == DONE:
		if time > _done_at:
			mode = DARK
			_ask()
		return
	if mode == BURNS or num("won") != 0 or ended() != 0:
		_cast_mine(dt, field(p))


func _cast_mine(dt: float, q: Vector2) -> void:
	var c := cast(q)
	if c.y <= 0.0 or absf(c.x) > REACH_X + 0.8 * c.y or q.length() > 7.0:
		shade = Vector3.ZERO
		fit = -1
		gone("mine")
		return
	var was := fit
	fit = fits(c) if mode == BURNS and num("won") == 0 else -1
	_pull = move_toward(_pull, 1.0 if fit >= 0 else 0.0, dt * 2.5) if fit == was else 0.0
	if fit >= 0:                                             # it slips into the line, as a foot into an old shoe
		var f: Dictionary = figures()[fit]
		c = c.lerp(Vector2(float(f["x"]), float(f["size"])), _pull * 0.9)
	shade = Vector3(c.x, 0.0, c.y)
	var goes := pace() > 0.4
	_quad("mine", "walk" if goes else "stand", int(time * 3.5) % 2 if goes else 0, false, c.x, c.y, 0.035)
	if mode != BURNS:
		return
	_hold = _hold + dt if fit >= 0 and fit == was and not goes else 0.0
	if fit >= 0:
		if not bool(figures()[fit].get("lift", false)):
			if _hold >= rule("hold_s"):
				_take(fit)
		elif _hold > 2.5 and _told_at.distance_to(q) > 0.3:
			_told_at = q
			say("arm")
		return
	_idle = _idle + dt if not goes else 0.0
	if _idle > rule("idle_s") and _told_at.distance_to(q) > 0.45:
		_told_at = q
		_idle = 0.0
		_off(cast(q))


## He has stood still where nothing fits.
func _off(c: Vector2) -> void:
	put("off", mini(num("off") + 1, 99))
	var f: Dictionary = figures()[nearest(c)]
	var with := {"who": String(f["name"])}
	if num("off") == 1:
		say("off")
	elif absf(c.y / float(f["size"]) - 1.0) > rule("size_off"):
		say("too_large" if c.y > float(f["size"]) else "too_small", with)
	else:
		say("to_left" if c.x > float(f["x"]) else "to_right", with)
	if num("off") == int(rule("worn_from")):
		_worn()
		say("worn")


func _take(i: int) -> void:
	if i < 0 or has(i):
		return
	put("got", num("got") | (1 << i))
	_hold = 0.0
	fit = -1
	_told_at = field(me())
	_move_them()
	_worn()
	cue("fits", here(Vector2(float(figures()[i]["x"]), WALL + 0.4)), 0.0)
	if num("got") == (1 << figures().size()) - 1:
		put("won", 1)
		mode = DONE
		_done_at = time + rule("watch_s")
		gone("mine")
		say("all")
	else:
		say("took%d" % i)


# ------------------------------------------------------------------ how it is drawn (true metres)

static func _slab_at(u: float, v: float, back: bool) -> Vector3:
	var top := 4.12 + 0.16 * sin(u * 7.0 + 1.0) - 1.1 * pow(absf(u * 2.0 - 1.0), 9.0)
	var half_ := 3.12 - 0.16 * v + 0.05 * sin(v * 9.0)
	var p := Vector3((u * 2.0 - 1.0) * half_, lerpf(-0.6, top, v), 0.3 - 0.02 * absf(sin(u * 5.0 + v * 3.0)))
	return p if not back else Vector3(p.x * 0.93, p.y * 0.97 - 0.02, -0.25 - 0.2 * (1.0 - v) - 0.12 * sin(u * 8.0) * sin(v * 6.0))


## A wall of one stone, its face worn as smooth as a table.
static func _draw_slab(f: PoiFine, _more: Dictionary) -> void:
	const NU := 14
	const NV := 10
	for v in NV:
		var v0 := float(v) / float(NV)
		var v1 := float(v + 1) / float(NV)
		for u in NU:
			var u0 := float(u) / float(NU)
			var u1 := float(u + 1) / float(NU)
			for back: bool in [false, true]:
				var p: Array[Vector3] = [_slab_at(u0, v0, back), _slab_at(u1, v0, back), _slab_at(u0, v1, back), _slab_at(u1, v1, back)]
				_four(f, p, Vector3(p[0].x, p[0].y, 0.0), 1.25 if not back else 0.8)
		for s: float in [0.0, 1.0]:
			var p: Array[Vector3] = [_slab_at(s, v0, false), _slab_at(s, v0, true), _slab_at(s, v1, false), _slab_at(s, v1, true)]
			_four(f, p, Vector3(0.0, p[0].y, 0.0), 0.95)
	for u in NU:
		var u0 := float(u) / float(NU)
		var u1 := float(u + 1) / float(NU)
		var p: Array[Vector3] = [_slab_at(u0, 1.0, false), _slab_at(u1, 1.0, false), _slab_at(u0, 1.0, true), _slab_at(u1, 1.0, true)]
		_four(f, p, Vector3(p[0].x, 0.0, 0.0), 1.1)
	for q in 9:                                              # what has come down from it, and lies at its foot
		var x := -2.9 + 0.72 * float(q) + f.rr(-0.1, 0.1)
		f.box(Vector3(x, 0.0, 0.25 if q in [0, 8] else -0.55), Vector3(f.rr(0.25, 0.5), f.rr(0.2, 0.4), f.rr(0.25, 0.4)), "stone", f.rr(0.8, 1.05), Basis(Vector3.UP, float(q)), 0.75)


static func _four(f: PoiFine, p: Array[Vector3], core: Vector3, tone: float) -> void:
	var cl: Array[Color] = []
	for q in 4:
		cl.append(f.shade("stone", p[q] * 0.35, tone * (0.72 + 0.28 * clampf(p[q].y * 1.2, 0.0, 1.0))))
	f.tri(p[0], p[1], p[2], core, cl[0], cl[1], cl[2], f._uv("stone"))
	f.tri(p[1], p[3], p[2], core, cl[1], cl[3], cl[2], f._uv("stone"))


static func _draw_hearth(f: PoiFine, more: Dictionary) -> void:
	var state := int(more["state"])
	for q in 11:
		var a := TAU * float(q) / 11.0
		f.box(Vector3(sin(a), 0.0, cos(a)) * 0.56 + Vector3(0.0, 0.06, 0.0), Vector3(f.rr(0.22, 0.3), f.rr(0.18, 0.28), f.rr(0.17, 0.22)), "stone", f.rr(0.6, 1.0), Basis(Vector3.UP, a + f.rr(-0.2, 0.2)), 0.78)
	f.lathe(PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.3, 0.035), Vector2(0.0, 0.05)]), 14, "ash", 0.9)
	if state == 1:                                           # pulled apart, and cold
		for q in 5:
			var a := float(q) * 1.4
			f.pole(Vector3(sin(a) * 0.14, 0.05, cos(a) * 0.14), Vector3(sin(a) * 0.5, 0.09, cos(a) * 0.5), 0.045, 0.05, "char", 1.0, 7)
		return
	for q in 7:                                              # laid as one lays it who has done it often
		var a := TAU * float(q) / 7.0
		var lo := Vector3(sin(a) * 0.36, 0.03, cos(a) * 0.36)
		f.pole(lo, Vector3(-sin(a) * 0.04, 0.42 if state != 2 else 0.24, -cos(a) * 0.04), 0.045, 0.035, "char" if state == 2 and q % 2 == 0 else "bark", 1.3, 7)
	for q in 9:
		var a := float(q) * 2.4
		f.pole(Vector3(sin(a) * 0.2, 0.03, cos(a) * 0.2), Vector3(-sin(a + 0.5) * 0.15, 0.2, -cos(a + 0.5) * 0.15), 0.008, 0.005, "straw", 1.1, 4)
	if state == 2:
		f.lathe(PackedVector2Array([Vector2(0.26, 0.04), Vector2(0.16, 0.1), Vector2(0.0, 0.13)]), 10, "ember", 1.0)


static func _draw_earth(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.3, -0.06), Vector2(0.34, 0.08), Vector2(0.27, 0.17), Vector2(0.19, 0.16), Vector2(0.12, 0.08), Vector2(0.0, 0.07)]), 12, "stone", 0.9, 0.8)
	f.lathe(PackedVector2Array([Vector2(0.18, 0.125), Vector2(0.1, 0.135), Vector2(0.0, 0.15)]), 12, "blood", 1.3, 0.8)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.08, 0.02), Vector2(0.1, 0.07), Vector2(0.07, 0.06), Vector2(0.0, 0.03)]), 9, "bone", 1.0, 0.6, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(0.44, 0.0, 0.1)))


## Two hollows such as feet make that have stood somewhere for a long time.
static func _draw_worn(f: PoiFine, _more: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		f.lathe(PackedVector2Array([Vector2(0.1, 0.02), Vector2(0.08, 0.055), Vector2(0.055, 0.035), Vector2(0.0, 0.035)]), 12, "path", 1.3, 2.0, Transform3D(Basis(Vector3.UP, -0.12 * s), Vector3(0.14 * s, -0.01, 0.0)))


## What lies on the stone: a picture, lit by the fire. (FirstLooks draws one behind the loading card.)
static func look_node(picture: Texture2D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = picture
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mat.texture_repeat = false
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
