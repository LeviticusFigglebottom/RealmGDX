extends PlaceMoment
## The sulphur vent: three mouths, each of which breathes in its own time (MOMENTS_4.md 5). One of them has a rag on a stick beside it. What
## he throws into that one comes up as high as there are mouths breathing out: before his feet, over his head; and when all three breathe at once
## what has lain at the bottom comes up with it. In the third tale the rule is turned round: something has to go down, on the breath in.
## Their times go into one another (`periods`), so that all three meet every `joint_s` seconds. Each draws its breath in (dark, the smoke goes
## down) for breath_s before it lets it out (light, the smoke goes up) for breath_s; so one sees it coming.
## Kept: `met`, `threw` (how often it was not the time), `up` (it has happened: he owes an answer).

const Body := preload("res://world/pois/bodies/sk/sulfur_vent.gd")
const K := preload("res://world/pois/bodies/sk/shapes.gd")
const QUICK := 0
const RAG := 1
const SLOW := 2
const GO_S := 0.6                         # the hat on its way there

var _mouths: Array[Vector3] = []          # the lip of each: the quick one, the one with the rag, the slow one
var _lips: Array[float] = []             # ... and how wide it is, half
var _flies := -1.0                        # since when his hat is in the air
var _n := 0                               # ... with so many mouths
var _from := Vector3.ZERO
var _stands := 0.0                        # so long he has only watched
var _side := 1.0
var _told := 0                            # what watching has told him


func ready() -> void:
	_flies = -1.0
	_stands = 0.0
	_told = 0
	_find()
	for k in 3:
		thing("puff%d" % k, _mouths[k], 0.0, Vector2(2.0, 2.0), 3.4, func(c: PoiCanvas) -> void:      # (drawn twice as large)
			var white: int = c.ids("snow")[0]
			for q in 9:
				var a := float(q) * 2.4
				var y := 0.7 + 0.24 * float(q)
				var r := 0.95 - 0.07 * float(q)
				c.vol.fill_blob(_vox(c, Vector3(0.55 * cos(a), y, 0.55 * sin(a))), Vector3(r, r * 0.85, r) / S, PackedInt32Array([white]), 0.12, c.seed_v + q, false)).scale = Vector3.ONE * 0.001
		var wide := maxf(_lips[k], 0.3)
		for lit in 2:                           # what one sees in the throat: black, or bright
			thing(("light%d" if lit == 1 else "dark%d") % k, _mouths[k] - Vector3(0.0, 0.12 - 0.02 * float(lit), 0.0), 0.0, Vector2(wide + 0.1, wide + 0.1), 0.3, func(c: PoiCanvas) -> void:
				c.disc("ember" if lit == 1 else "dark", c.cx, c.cz, wide * 8.0, c.gy, c.gy), false, lit)
	var rag := _mouths[RAG]
	var to := stand() - rag                  # on its very lip, on his side of it: nobody is to ask which one is meant
	to = Vector3(to.x, 0.0, to.z).normalized()
	fine("rag", foot(rag + to * (_lips[RAG] + 0.3)) - Vector3(0.0, 0.15, 0.0), atan2(to.x, to.z), 3.0, Vector2(0.8, 0.3), 2.3, func(c: PoiCanvas) -> void:
		K.role(c, "red", ["madder", "redpaint"])
		bar(c, "timber", Vector3.ZERO, Vector3(0.0, 6.4, 0.0), 2)
		for q in 16:
			var z := int(1.5 * sin(float(q) * 0.5))
			c.fill("red", c.cx + 1 + q, c.vy(4.6) + q / 5, c.cz + z, c.cx + 1 + q, c.vy(6.2) - q / 6 - (q % 3), c.cz + z))
	if String(end_row().get("id", "")) == "hush":
		thing("pebble", _mouths[RAG] - Vector3(0.0, 0.15, 0.0), yaw, Vector2(0.9, 0.9), 0.9, func(c: PoiCanvas) -> void:
			lump(c, "stone", Vector3(0.0, 0.25, 0.0), Vector3(0.6, 0.26, 0.5), 0.1))
	folk("scraper", tale_row().get("who", doc["who"]), _who_at(), yaw + PI - 0.7 * _side, "idle_look", "basket")


func _who_at() -> Vector3:
	return at(-5.6 * _side, 3.5)


## Beside the crust, a good way from the place's own spot: there the key is the place's.
func stand() -> Vector3:
	return at(-4.4 * _side, 2.9)


## The three that breathe, as the body has them: every other one of a crack, all of three chimneys; a crater has two small ones set beside it.
func _find() -> void:
	var spec: Dictionary = pm.pl.bodies.spec_for(id)
	_side = K.side(spec)
	var big := Body.big_of(spec)
	var all: Array[Vector3] = Body.mouths_of(spec)
	var hv: float = [0.75, 1.75, 0.65][Body.plan_of(spec)]
	var pick: Array[Vector3] = []
	match all.size():
		1:
			pick = [Vector3.ZERO, all[0], Vector3.ZERO]
		3:                                 # the rag stands by the one in front
			var front := 1 if all[1].y > all[2].y else 2
			pick = [all[0], all[front], all[3 - front]]
		_:
			pick = [all[5], all[3], all[1]]
	_mouths.clear()
	_lips.clear()
	for k in 3:
		var m := pick[k]
		if m == Vector3.ZERO:
			var p := at(-5.3 if k == QUICK else 5.3, -0.3)
			thing("own%d" % k, p, yaw, Vector2(1.3, 1.3), 1.2, func(c: PoiCanvas) -> void:
				K.role(c, "sulfur", ["sulfur"])
				for q in 5:
					c.disc("sulfur", c.cx, c.cz, 8.0 - float(q), c.gy + q, c.gy + q)
				c.disc("ember", c.cx, c.cz, 2.6, c.gy + 4, c.gy + 4), true)
			_mouths.append(p + Vector3(0.0, 0.72, 0.0))
			_lips.append(0.36)
		else:
			_lips.append(m.z * big * float([0.42, 0.34, 0.62][Body.plan_of(spec)]))
			_mouths.append(over(m.x * _side, m.z * big * hv + 0.1, m.y))


# ------------------------------------------------------------------ their breath

func _period(k: int) -> float:
	return rule("after_s") if ended() != 0 else float((doc["periods"] as Array)[k])


func clock() -> float:
	return time + rule("start_s")


## 1 while it breathes out, -1 while it draws its breath, 0 between; and how far it is with that.
func breath(k: int) -> Vector2:
	if ended() != 0 and k == RAG and has_thing("pebble"):
		return Vector2.ZERO
	var t := fposmod(clock(), _period(k))
	var b := rule("breath_s")
	if t < b:
		return Vector2(1.0, t / b)
	if t > _period(k) - b:
		return Vector2(-1.0, (t - _period(k) + b) / b)
	return Vector2.ZERO


func turned() -> bool:                    # it has to go down
	return rule("turned") > 0.0


## How many do just now what is wanted of them.
func count() -> int:
	var n := 0
	for k in 3:
		if breath(k).x == (-1.0 if turned() else 1.0):
			n += 1
	return n


## So long till all three do.
func to_joint() -> float:
	var j := rule("joint_s")
	return fposmod(-clock() - (rule("breath_s") if turned() else 0.0), j)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or _flies >= 0.0:
		return []
	if num("up") != 0:
		return [{"key": "answer", "at": stand(), "reach": 1.9, "text": word("answer")}]
	if num("met") == 0:
		return [{"key": "look", "at": stand(), "reach": 1.9, "text": word("look")}]
	return [{"key": "throw", "at": stand(), "reach": 1.9, "text": word("throw")}]


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			_stands = 0.0
			show(word("met_title"), word("met_text"))
		"throw":
			_n = count()
			_flies = time
			_from = me() + Vector3(0.0, 1.3, 0.0)
			cue("throw", _from, -4.0, 1.2)
			fine("hat", _from, yaw, 5.0, Vector2(0.34, 0.34), 0.4, func(c: PoiCanvas) -> void:
				_draw_hat(c))
		"answer":
			_ask()


func _draw_hat(c: PoiCanvas) -> void:      # five times as large as it is
	c.disc("hide", c.cx, c.cz, 9.4, c.gy, c.gy)
	c.ring("hide", c.cx, c.cz, 10.4, 8.6, c.gy + 1, c.gy + 1)
	c.disc("hide", c.cx, c.cz, 5.4, c.gy + 1, c.gy + 6)
	c.disc("hide", c.cx, c.cz, 4.4, c.gy + 7, c.gy + 7)
	c.ring("cloth", c.cx, c.cz, 5.9, 4.6, c.gy + 1, c.gy + 2)
	if turned():                              # the small one sits on it: black, with orange on its back
		lump(c, "char", Vector3(0.0, 1.15, 0.0), Vector3(0.2, 0.16, 0.55), 0.0)
		lump(c, "char", Vector3(0.0, 1.25, 0.65), Vector3(0.2, 0.16, 0.2), 0.0)
		bar(c, "char", Vector3(0.0, 1.05, -0.5), Vector3(0.35, 1.05, -1.0), 1)
		for q in 4:
			box(c, "ember", Vector3(-0.1, 1.26, -0.4 + 0.28 * float(q)), Vector3(0.1, 1.38, -0.3 + 0.28 * float(q)))
		for x: float in [-0.35, 0.35]:
			for z: float in [-0.3, 0.35]:
				box(c, "char", Vector3(minf(0.0, x), 0.98, z), Vector3(maxf(0.0, x), 1.04, z + 0.1))


func _ask() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "hush", "text": word("hush")}, {"id": "all", "text": word("all")}])


func chose(c: String) -> void:
	if num("up") != 0 and c in ["hush", "all"]:
		end(c)


# ------------------------------------------------------------------ every frame

func near(_dt: float, p: Vector3) -> void:
	if ended() == 0:
		pm.pl.bodies.elsewhere["%s/person:scraper" % id] = Time.get_ticks_msec() + 1500
	if _mouths.is_empty() or flat(p, _mouths[RAG]) > 60.0:
		return
	var up: Node3D = pm.pl.bodies.node_of(id)      # the body's own steam never stops: with it nobody could tell a breath
	var steam := up.find_child("Part_breath", true, false) as Node3D if up != null else null
	if steam != null:
		steam.visible = false
	for k in 3:
		_breathe(k)
	if _flies >= 0.0:
		_fly(time - _flies)
	elif ended() == 0 and num("met") != 0 and num("up") == 0 and flat(p, stand()) < 4.0:
		_watch(_dt)


func _breathe(k: int) -> void:
	var b := breath(k)
	var n := get_thing("puff%d" % k)
	var m := _mouths[k]
	if b.x > 0.0:
		n.global_position = m + Vector3(0.0, 0.1 + 2.3 * b.y, 0.0)
		n.scale = Vector3.ONE * (0.25 + 0.6 * sin(minf(b.y * 1.25, 1.0) * PI * 0.5) if b.y < 0.85 else 0.85 * (1.0 - b.y) / 0.15 + 0.001)
		if b.y < 0.1 and not n.has_meta(&"puffed"):
			n.set_meta(&"puffed", true)
			cue("puff", m, -6.0, [1.35, 1.1, 0.8][k], 25.0)
	elif b.x < 0.0:
		n.global_position = m + Vector3(0.0, 1.3 * (1.0 - b.y) - 0.1, 0.0)
		n.scale = Vector3(0.18, 0.4 * (1.0 - b.y) + 0.02, 0.18) * (1.0 - 0.5 * b.y)
	else:
		n.scale = Vector3.ONE * 0.001
		n.remove_meta(&"puffed")
	get_thing("light%d" % k).visible = b.x > 0.0
	get_thing("dark%d" % k).visible = b.x <= 0.0
	var glow := 0.5
	if b.x > 0.0:
		glow = 4.5 * (1.0 - 0.5 * b.y)
	elif b.x < 0.0:
		glow = 0.0
	lamp("throat%d" % k, m + Vector3(0.0, 0.25, 0.0), "ember", glow, 5.0)


func _watch(dt: float) -> void:
	_stands += dt
	if _told == 0 and _stands > rule("watch_s"):
		_told = 1
		say("watch")
	elif to_joint() < 7.5 and to_joint() > 5.0 and _told < 2 and (_told == 1 or num("threw") >= 2):
		_told = 2
		say("near")
	elif _told == 2 and to_joint() > rule("joint_s") - 4.0:      # let it go by: the next time it is told again
		_told = 1


func _fly(t: float) -> void:
	var h := get_thing("hat")
	var m := _mouths[RAG]
	var back := stand() + Vector3(0.0, 0.1, 0.0) + (m - stand()) * Vector3(0.25, 0.0, 0.25)
	if t < GO_S:
		var k := t / GO_S
		h.global_position = _from.lerp(m, k) + Vector3(0.0, 1.6 * sin(k * PI), 0.0)
		return
	t -= GO_S
	var wait: float = 1.4 if _n == 0 or turned() else 0.0        # it stays below for a while
	if t < wait:
		h.global_position = m - Vector3(0.0, 1.5, 0.0)
		return
	t -= wait
	var high: float = [1.4, 1.4, 4.6, 13.0][_n] if not turned() else ([4.6, 1.4, 2.2, 1.6][_n] as float)
	var long := 0.7 + 0.42 * sqrt(high)
	if t < long:
		var k2 := t / long
		h.global_position = m.lerp(back, k2) + Vector3(0.0, high * 4.0 * k2 * (1.0 - k2), 0.0)
		h.rotation.y = t * 5.0
		return
	_flies = -1.0
	gone("hat")
	if _n >= 3:
		put("up", 1)
		cue("find", stand(), 0.0)
		_ask()
		return
	put("threw", mini(num("threw") + 1, 99))
	_stands = 0.0
	_told = mini(_told, 1)
	say(["none", "one", "two"][_n])
	if num("threw") == 2 or num("threw") > 2 and num("threw") % 3 == 0:
		say("more")
