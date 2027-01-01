extends PlaceMoment
## The hanging tree: which rope belongs to that shadow? Before the tree stands what is left of another, with one long crooked bough, and from
## that hang six ropes, all of them empty, and stir. A pale light falls slantwise from behind them, so that their shadows lie out on the grass, none under its own rope; and
## one of the shadows is not empty. Each rope swings in its own time, and so does its shadow: by that he finds the one to cut. A wrong one, and
## all the shadows stand still for a moment, and lie otherwise. Nobody is ever drawn here, whatever the measure of blood: only a shadow.
## Kept: `here` (the tree's own ropes are empty as well from then on), `met` (it has spoken to him), `missed` (wrong ropes cut), `cut` (one more
## than the number of the rope that is down).

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const Room := preload("res://world/wild/moments/moment_room.gd")
const N := 6
const THIN := 0.13                        # the ropes are drawn wider than they are, to be as thin as this makes them
const SHADE_M := 2.6                      # so long is the ground a shadow lies on
## The bough: along it (x), how high, how far it bends to him, how thick.
const BOUGH := [[-4.9, 2.5, 0.0, 0.34], [-4.1, 3.35, 0.05, 0.29], [-2.9, 3.6, 0.3, 0.24], [-1.7, 3.3, 0.2, 0.21], [-0.5, 3.45, -0.1, 0.18], [0.9, 3.15, -0.2, 0.15], [2.2, 3.3, 0.05, 0.12], [3.4, 3.0, 0.2, 0.09], [4.5, 3.1, 0.1, 0.05]]

static var _pictures: Dictionary = {}    # 0 a rope's shadow, 1 his, 2 his with the hat on

var mid_ := Vector3.INF
var across := Vector3.RIGHT               # along the bough
var out_ := Vector3.BACK                  # the way the shadows fall
var his := 0                              # whose shadow is not empty
var place: Array[int] = []                # rope -> where along the bough its shadow lies
var _lies: Array[Vector2] = []            # rope -> how high the grass is under the near end of its shadow, and under the far one
var still := 0.0                          # so long yet the shadows do not stir
var _floor := INF
var _on := false


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.even(self, doc["out_m"], 5.4)
		across = Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, yaw)
		out_ = Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, yaw)
	if num("here") == 0:
		put("here", 1)
	still = 0.0
	_on = in_hours()
	_deal()
	_lay()


## Where the shadows lie this time: his not under the ropes next to his own.
func _deal() -> void:
	for k in 24:
		var tag := "%d|%d" % [num("missed"), k]
		his = mini(int(draw01("his" + tag) * float(N)), N - 1)
		place = [0, 1, 2, 3, 4, 5]
		for i in range(N - 1, 0, -1):
			var j := mini(int(draw01("p%d" % i + tag) * float(i + 1)), i)
			var was := place[i]
			place[i] = place[j]
			place[j] = was
		if absi(place[his] - his) >= 2:
			break
	_lies.clear()
	for i in N:
		var a := shade(i)
		var half_ := foot(a + out_ * 1.1).y
		var near_ := foot(a).y
		var far_ := foot(a + out_ * 2.2).y
		var up := maxf(half_ - (near_ + far_) * 0.5, 0.0)      # over a hump it lies on the hump
		_lies.append(Vector2(near_ + up, far_ + up))


func rope_x(i: int) -> float:
	return (float(i) - 2.5) * rule("apart_m")


func under(i: int) -> Vector3:            # where one stands to cut it
	return foot(mid_ + across * rope_x(i))


func shade(i: int) -> Vector3:            # the near end of its shadow
	return mid_ + across * rope_x(place[i]) + out_ * (rule("falls_m") + 0.45 * float(i % 2))


func his_shade() -> Vector3:              # where one crouches down to him
	return foot(shade(his) + out_ * 0.9)


## How a rope leans just now, and its shadow with it: each in its own time.
func leans(i: int) -> float:
	var t: Array = doc["period_s"]
	return sin(TAU * time / float(t[i]) + float(i) * 1.9)


# ------------------------------------------------------------------ what is there

func _down() -> int:                      # the rope that is gone
	return num("cut") - 1 if num("cut") != 0 else (3 if ended() != 0 else -1)


func _lay() -> void:
	thing("bough", mid_, yaw, Vector2(6.6, 1.8), 6.2, func(c: PoiCanvas) -> void:
		_draw_bough(c), true)
	for i in N:
		if i == _down():
			gone("rope%d" % i)
		else:
			thing("rope%d" % i, _top(i) - Vector3(0.0, _long(i), 0.0), yaw, Vector2(0.9, 0.9), 2.4, func(c: PoiCanvas) -> void:
				_draw_rope(c, _long(i)), false, i)
			_swing_rope(i)
	var dark := _on and ended() == 0 and num("cut") == 0
	for i in N:
		if not dark:
			gone("shade%d" % i)
			continue
		_flat("shade%d" % i, 0 if i != his else (2 if bool(tale_row().get("hat_on", false)) else 1))
		_swing_shade(i)
	if _on:
		lamp("pale", mid_ + out_ * (-4.5 if ended() == 0 else 6.0) + Vector3(0.0, 5.0, 0.0), "crystal", 2.2, 17.0)
	else:
		gone("pale")
	if ended() != 0:
		var what := String(end_row().get("stays", "grass"))
		var grows := foot(mid_ + across * rope_x(_down()) + out_ * rule("falls_m"))
		var n := thing("grass", grows, yaw, Vector2(6.4, 6.4), 1.8, func(c: PoiCanvas) -> void:
			_draw_grass(c))
		n.scale = Vector3(0.17, 0.36, 0.17)
		if what in ["lime", "rose", "names"]:
			n = thing("stays", grows, yaw, Vector2(2.4, 2.4), 3.0, func(c: PoiCanvas) -> void:
				_draw_stays(c, what), false, hash(what))
			n.scale = Vector3.ONE * 0.45
		if what == "hat":                      # where the sixth one hung
			n = thing("hat", _top(_down()) - Vector3(0.1, 0.36, 0.0), yaw + 0.5, Vector2(1.2, 1.2), 2.4, func(c: PoiCanvas) -> void:
				_draw_hat(c))
			n.scale = Vector3.ONE * 0.28


## A shadow is no thing: a soft dark place on the grass, and nothing of it stands up.
func _flat(name: String, which: int) -> void:
	if _made.get(name) == which + 1 and has_thing(name):
		return
	gone(name)
	if pm.pl.bodies.visuals and not _pictures.has(which):
		_pictures[which] = ImageTexture.create_from_image(_picture(which))
	var n := shade_node(_pictures.get(which) as Texture2D, pm.pl.bodies.visuals)
	n.name = name
	node.add_child(n)
	_things[name] = n
	_made[name] = which + 1


## The dark place itself, lying along +z from its foot. (FirstLooks draws one behind the loading card.)
static func shade_node(picture: Texture2D, seen := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	if seen:
		var pl_ := PlaneMesh.new()
		pl_.size = Vector2(SHADE_M * 0.5, SHADE_M)
		pl_.center_offset = Vector3(0.0, 0.0, SHADE_M * 0.5)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = picture
		pl_.material = mat
		n.mesh = pl_
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## The picture of a shadow, its near end above: where it is dark, with a soft edge, softer the farther it falls. His has shoulders and a bowed
## head, and no more face than any shadow has.
static func _picture(which: int) -> Image:
	var bars: Array = []                       # [from, to, half as thick there, and there], in metres, y along the shadow
	if which == 0:
		bars = [[Vector2(0.0, 0.0), Vector2(0.02, 1.5), 0.02, 0.022], [Vector2(0.02, 1.5), Vector2(-0.05, 1.64), 0.014, 0.008], [Vector2(0.02, 1.5), Vector2(0.02, 1.7), 0.014, 0.008], [Vector2(0.02, 1.5), Vector2(0.09, 1.62), 0.014, 0.008]]
	else:
		bars = [[Vector2(0.03, 0.5), Vector2(0.03, 0.55), 0.115, 0.1], [Vector2(0.01, 0.62), Vector2(0.0, 0.8), 0.06, 0.09],
			[Vector2(-0.2, 0.84), Vector2(0.2, 0.84), 0.085, 0.085], [Vector2(0.0, 0.88), Vector2(0.0, 1.3), 0.21, 0.17], [Vector2(0.0, 1.3), Vector2(0.0, 1.62), 0.17, 0.215],
			[Vector2(-0.25, 0.88), Vector2(-0.27, 1.12), 0.06, 0.05], [Vector2(0.25, 0.88), Vector2(0.27, 1.12), 0.06, 0.05],
			[Vector2(-0.09, 1.6), Vector2(-0.085, 2.12), 0.08, 0.052], [Vector2(0.09, 1.6), Vector2(0.1, 2.12), 0.08, 0.052], [Vector2(-0.085, 2.14), Vector2(-0.12, 2.22), 0.05, 0.04], [Vector2(0.1, 2.14), Vector2(0.14, 2.22), 0.05, 0.04]]
		if which == 2:
			bars.append_array([[Vector2(-0.22, 0.44), Vector2(0.28, 0.42), 0.03, 0.03], [Vector2(0.03, 0.33), Vector2(0.03, 0.4), 0.1, 0.12],
				[Vector2(0.15, 0.36), Vector2(0.24, 0.2), 0.014, 0.018], [Vector2(0.24, 0.2), Vector2(0.36, 0.26), 0.018, 0.01]])
			bars.append_array([[Vector2(-0.27, 1.12), Vector2(-0.24, 1.36), 0.05, 0.04], [Vector2(0.27, 1.12), Vector2(0.24, 1.36), 0.05, 0.04]])
		else:                                  # the hat, held before him in both hands
			bars.append_array([[Vector2(-0.27, 1.12), Vector2(-0.12, 1.26), 0.05, 0.04], [Vector2(0.27, 1.12), Vector2(0.12, 1.26), 0.05, 0.04],
				[Vector2(-0.27, 1.3), Vector2(0.27, 1.3), 0.03, 0.03], [Vector2(0.0, 1.36), Vector2(0.0, 1.4), 0.12, 0.1]])
	var w := 96
	var h := 192
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var soft := 0.02 + 0.02 * float(y) / float(h)
		for x in w:
			var q := Vector2((float(x) + 0.5) / float(w) - 0.5, (float(y) + 0.5) / float(h)) * Vector2(SHADE_M * 0.5, SHADE_M)
			var d := INF
			for b: Array in bars:
				var along: Vector2 = (b[1] as Vector2) - (b[0] as Vector2)
				var t := clampf((q - (b[0] as Vector2)).dot(along) / along.length_squared(), 0.0, 1.0)
				d = minf(d, q.distance_to((b[0] as Vector2) + along * t) - lerpf(float(b[2]), float(b[3]), t))
			im.set_pixel(x, y, Color(0.02, 0.025, 0.05, 0.74 * (1.0 - smoothstep(-soft, soft, d))))      # theme-lint: ok (a shadow)
	return im


func _swing_rope(i: int) -> void:
	var rope := get_thing("rope%d" % i)
	if rope != null:
		var turned := Basis(out_, deg_to_rad(rule("rope_deg")) * leans(i)) * Basis(Vector3.UP, yaw)
		rope.global_transform = Transform3D(turned.scaled_local(Vector3(THIN, 1.0, THIN)), _top(i) - turned.y * _long(i))


func _swing_shade(i: int) -> void:
	var dark := get_thing("shade%d" % i)
	if dark != null:
		var tilt := Basis(across, atan2(_lies[i].x - _lies[i].y, SHADE_M * 0.85))      # it lies as the grass does
		dark.global_transform = Transform3D(tilt * Basis(Vector3.UP, yaw + deg_to_rad(rule("shade_deg")) * (leans(i) if still <= 0.0 else 0.0)), Vector3(shade(i).x, _lies[i].x + 0.05, shade(i).z))


func _long(i: int) -> float:
	return 0.95 + 0.14 * float((i * 5) % 4)


## Where on the bough it is tied.
func _top(i: int) -> Vector3:
	var p := _on_bough(rope_x(i))
	return mid_ + across * p.x + out_ * p.z + Vector3(0.0, p.y, 0.0)


static func _on_bough(x: float) -> Vector3:
	for q in BOUGH.size() - 1:
		var a: Array = BOUGH[q]
		var b: Array = BOUGH[q + 1]
		if x <= float(b[0]):
			var t := (x - float(a[0])) / (float(b[0]) - float(a[0]))
			return Vector3(x, lerpf(float(a[1]), float(b[1]), t) - lerpf(float(a[3]), float(b[3]), t) + 0.06, lerpf(float(a[2]), float(b[2]), t))
	return Vector3(x, 3.0, 0.0)


static func _limb(c: PoiCanvas, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	c.taper("deadwood", _vox(c, a), _vox(c, b), ra / S, rb / S)


## What is left of a tree: a leaning bole, broken off above, and the one bough that is longer than it should be.
static func _draw_bough(c: PoiCanvas) -> void:
	for q in 6:
		var a := TAU * float(q) / 6.0 + 0.3
		_limb(c, Vector3(-5.2, 0.35, 0.0), Vector3(-5.2 + cos(a) * 1.05, -0.1, sin(a) * 1.05), 0.26, 0.1)
	_limb(c, Vector3(-5.2, 0.0, 0.0), Vector3(-5.35, 1.5, -0.05), 0.48, 0.4)
	_limb(c, Vector3(-5.35, 1.5, -0.05), Vector3(-4.9, 2.5, 0.0), 0.4, 0.36)
	_limb(c, Vector3(-4.95, 2.4, 0.0), Vector3(-5.6, 4.2, -0.3), 0.3, 0.2)
	_limb(c, Vector3(-5.6, 4.2, -0.3), Vector3(-5.3, 5.3, -0.1), 0.2, 0.07)
	_limb(c, Vector3(-5.5, 3.9, -0.3), Vector3(-6.2, 4.9, 0.4), 0.13, 0.05)
	for q in BOUGH.size() - 1:
		var a: Array = BOUGH[q]
		var b: Array = BOUGH[q + 1]
		_limb(c, Vector3(a[0], a[1], a[2]), Vector3(b[0], b[1], b[2]), a[3], b[3])
	for t: Array in [[-2.9, 3.6, 0.3, -3.3, 4.6, 0.7], [-3.3, 4.6, 0.7, -2.9, 5.2, 0.5], [-0.5, 3.45, -0.1, 0.1, 4.4, -0.6], [0.1, 4.4, -0.6, -0.1, 5.0, -0.8], [0.1, 4.4, -0.6, 0.8, 4.7, -0.4],
			[2.2, 3.3, 0.05, 2.9, 4.0, 0.5], [2.9, 4.0, 0.5, 3.5, 4.1, 0.4], [3.4, 3.0, 0.2, 4.1, 3.5, -0.3], [-1.7, 3.3, 0.2, -1.5, 3.9, 0.8]]:
		_limb(c, Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[5]), 0.12, 0.09)


## Eight times as wide as it is, and just as long: three strands wound round one another, and at the end each goes its own way.
static func _draw_rope(c: PoiCanvas, long: float) -> void:
	for y in range(c.vy(0.24), c.vy(long) + 1):
		var a := float(y) * 0.9
		c.fill("rope", c.cx, y, c.cz, c.cx, y, c.cz)
		for q in 2:
			var i := c.cx + roundi(sin(a + PI * float(q)))
			var k := c.cz + roundi(cos(a + PI * float(q)))
			c.fill("rope", i, y, k, i, y, k)
	for q in 4:
		var a := TAU * float(q) / 4.0
		bar(c, "rope", Vector3(0.0, 0.24, 0.0), Vector3(sin(a) * (0.3 + 0.1 * float(q % 3)), 0.07 * float(q * 2 % 5), cos(a) * (0.3 + 0.1 * float(q % 3))))
	c.fill("rope", c.cx - 2, c.vy(long) - 1, c.cz - 2, c.cx + 2, c.vy(long), c.cz + 2)      # tied


static func _draw_hat(c: PoiCanvas) -> void:
	c.disc("hide", c.cx, c.cz, 7.6, c.gy + 2, c.gy + 2)
	c.cone("hide", c.cx, c.cz, c.gy + 3, 6, 4.4, 3.4)
	c.disc("dark", c.cx, c.cz, 4.8, c.gy + 3, c.gy + 3)
	for q in 6:                                # up, and then down again
		var t := float(q) / 5.0
		lump(c, "feather", Vector3(0.55, 0.5 + 1.0 * minf(t * 1.8, 1.0) - 0.7 * maxf(t - 0.55, 0.0), -0.1 - 0.75 * maxf(t - 0.4, 0.0)), Vector3(0.07, 0.2, 0.14), 0.05)


## Grass, where nothing grew, drawn as fine as grass is.
static func _draw_grass(c: PoiCanvas) -> void:
	Kit.role(c, "blade", "tuft")
	for q in 190:
		var a := float(q) * 2.4
		var r := 0.42 * sqrt(float(q)) + 0.5 * sin(float(q) * 5.1)
		var tall := 0.12 + 0.75 * maxf(0.0, 1.0 - absf(r) / 6.5) * (0.4 + 0.3 * float(q * 7 % 4))
		var at_ := Vector3(sin(a) * r, 0.0, cos(a) * r)
		var tip := at_ + Vector3(0.5 * sin(float(q)), tall, 0.5 * cos(float(q)))
		bar(c, "blade" if q % 3 else "moss", at_, tip)
		if q % 9 == 4:                         # daisies
			box(c, "bone", tip + Vector3(-0.1, 0.0, -0.1), tip + Vector3(0.1, 0.02, 0.1))


## Twice as large as it is.
static func _draw_stays(c: PoiCanvas, what: String) -> void:
	Kit.role(c, "blade", "tuft")
	Kit.role(c, "red", "madder")
	match what:
		"lime":
			bar(c, "bark", Vector3.ZERO, Vector3(0.1, 1.5, 0.0))
			for q in 9:
				var a := float(q) * 2.4
				var y := 0.9 + 0.13 * float(q)
				bar(c, "bark", Vector3(0.05, y - 0.15, 0.0), Vector3(sin(a) * 0.4, y, cos(a) * 0.4))
				lump(c, "blade", Vector3(sin(a) * 0.5, y + 0.05, cos(a) * 0.5), Vector3(0.24, 0.14, 0.24), 0.2)
			lump(c, "blade", Vector3(0.1, 2.15, 0.0), Vector3(0.2, 0.26, 0.2), 0.2)
		"rose":
			for q in 11:
				var a := float(q) * 2.4
				var r := 0.35 + 0.07 * float(q)
				var y := 1.1 + 0.13 * float(q * 5 % 7)
				bar(c, "bark", Vector3.ZERO, Vector3(sin(a) * r * 0.7, y * 0.6, cos(a) * r * 0.7))
				bar(c, "bark", Vector3(sin(a) * r * 0.7, y * 0.6, cos(a) * r * 0.7), Vector3(sin(a) * r, y, cos(a) * r))
				lump(c, "leaf", Vector3(sin(a) * r * 0.85, y * 0.72, cos(a) * r * 0.85), Vector3(0.2, 0.14, 0.2), 0.3)
				if q % 4 != 3:
					lump(c, "red", Vector3(sin(a) * r, y + 0.12, cos(a) * r), Vector3(0.17, 0.15, 0.17), 0.05)
		"names":                               # a board with a great many small notches
			for x: float in [-0.85, 0.75]:
				box(c, "timber", Vector3(x, 0.0, -0.1), Vector3(x + 0.12, 2.5, 0.0))
			box(c, "plank", Vector3(-1.0, 0.9, 0.05), Vector3(1.0, 2.6, 0.12))
			for q in 45:
				var x := -0.85 + 0.62 * float(q % 3)
				var y := 1.0 + 0.1 * float(q / 3)
				if (q / 3) % 2 == 0:
					box(c, "bone", Vector3(x, y, 0.2), Vector3(x + 0.3 + 0.06 * float(q * 5 % 4), y + 0.02, 0.21))


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("cut") != 0:
		return [{"key": "last", "at": foot(mid_ + out_ * 2.6), "reach": 2.4, "text": word("last")}]
	if not _on or num("met") == 0:
		return [{"key": "look", "at": foot(mid_ + out_ * 2.6), "reach": 2.6, "text": word("look" if _on else "look_day")}]
	if still > 0.0:
		return []
	var out: Array = [{"key": "speak", "at": his_shade(), "reach": 1.2, "text": word("speak")}]
	for i in N:
		out.append({"key": "rope%d" % i, "at": under(i), "reach": 0.8, "text": word("rope")})
	return out


func use(key: String) -> void:
	match key:
		"look":
			if not _on:
				say("by_day")
				return
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"speak":
			say("speaks")
		"last":
			_offer()
		_:
			if key.begins_with("rope"):
				_cut(int(key.trim_prefix("rope")))


func _cut(i: int) -> void:
	cue("cut", under(i), 0.0)
	if i == his:
		put("cut", i + 1)
		_lay()
		_offer()
		return
	put("missed", mini(num("missed") + 1, 99))
	still = rule("still_s")
	cue("still", mid_, -2.0)
	say("wrong" if num("missed") == 1 else "wrong_more")


func _offer() -> void:
	var dear := int((PlaceMoments.end_of(doc, PlaceMoments.end_no(doc, "other"), tale).get("win", {}) as Dictionary).get("cost_cp", 0))
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other"), "enabled": can_pay(dear)}])


func chose(id_c: String) -> void:
	if id_c in ["one", "other"] and num("cut") != 0:
		end(id_c)


# ------------------------------------------------------------------ they stir

func near(dt: float, p: Vector3) -> void:
	var on := in_hours()
	if on != _on:
		_on = on
		_lay()
	if flat(p, mid_) > 60.0:
		return
	if still > 0.0:
		still -= dt
		if still <= 0.0:                         # and now they lie otherwise
			_deal()
			for i in N:
				gone("shade%d" % i)
			_lay()
	for i in N:
		_swing_rope(i)
		_swing_shade(i)
