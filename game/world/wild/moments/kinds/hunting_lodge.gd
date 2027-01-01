extends PlaceMoment
## The hunting lodge: whoever wants a place at the long table is the stag first. On a post hangs a cap with antlers. He puts it on and runs;
## three ribbons hang out in the land, and the young hounds are let go after him. They do not run at him: they go where he went, to the foot.
## So they can be held up. Where his track lies across itself they have two, and must think. Back at the post with all three he has won.
## Kept: `caught` (how often they had him), `won` (three ribbons and home), `cut` (the first tale: the cage by the gate is empty). A run that
## a load cuts off begins again.

enum {HANGS, RUNS}

const HOUNDS := 5

var mode := HANGS
var ribbons: Array = []                   # where the three hang
var got := [false, false, false]
var dog_s := 0.0                          # how far along his track the first hound is, in metres; under 0: on the way from the kennel
var thinks := 0.0                         # seconds they still stand at a crossing
var crossed := 0                          # crossings they have fallen for in this run
var held_up := 0                          # ... in the last one, when it is over
var _clock := 0.0
var _track: PackedVector3Array = []
var _far: PackedFloat32Array = []         # metres from the start, for each point of the track
var _cuts: Array = []                     # where along the track it lies across itself
var _last_cut := -99.0
var _pack: Array = []
var _second := {}
var _bark := 0.0
var _floor := INF
var _post := Vector3.ZERO


func ready() -> void:
	if ribbons.is_empty() or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_post = _find_post()
		var from := at(0.0, half.y + 1.0)
		ribbons = []
		for t: Array in [[0.95, 0.7, 1.2], [0.05, -0.2, 0.3], [-0.95, -0.7, -1.2]]:
			ribbons.append(way_out(from, doc["ribbon_m"], t))
	_stop()
	if ended() != 0:
		_kept()


func _find_post() -> Vector3:
	var best := at(1.4, 7.6)
	var least := INF
	for i in 13:
		for k in 7:
			var x := -4.5 + 0.75 * float(i)
			var z := 5.6 + 0.6 * float(k)
			var off := Vector2(x - 1.6, z - 7.2).length()
			if off < least and absf(x) > 0.9 and _even(x, z):
				least = off
				best = at(x, z)
	return best


func _even(x: float, z: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(0.7, 0.0), Vector2(-0.7, 0.0), Vector2(0.0, 0.9), Vector2(0.0, -0.5)]:
		if absf(at(x + o.x, z + o.y).y - floor_y) > 0.25:
			return false
	return true


func post() -> Vector3:
	return _post


## Where one stands before the post.
func before() -> Vector3:
	var q := local(_post)
	return at(q.x, q.y + 0.8)


func kennel() -> Vector3:
	return hook_at("act:hounds", 7.0, 2.0)


func _stop() -> void:
	mode = HANGS
	held_up = crossed
	got = [false, false, false]
	_track = PackedVector3Array()
	_far = PackedFloat32Array()
	_cuts = []
	_last_cut = -99.0
	crossed = 0
	thinks = 0.0
	no_host("pack")
	no_host("second")
	for i in 3:
		gone("ribbon%d" % i)
	if ended() == 0:
		_hang(num("won") == 0)
		if bool(tale_row().get("old_one", false)):
			host_of("old", "dog", [{"pos": foot(_post + _side() * 1.1), "yaw": StandIns.yaw_to(_post, ribbons[2]), "clip": "lie", "coat": 1}])


func _side() -> Vector3:
	var q := PoiBody.turn(Vector2(1.0, 0.0), yaw)
	return Vector3(q.x, 0.0, q.y)


func _hang(cap: bool) -> void:
	thing("post", _post, yaw, Vector2(0.9, 0.5), 2.6, func(c: PoiCanvas) -> void: _draw_post(c, cap), true, int(cap))


static func _draw_post(c: PoiCanvas, cap: bool) -> void:
	c.fill("timber", c.cx, c.gy, c.cz, c.cx + 1, c.gy + 12, c.cz + 1)
	c.fill("timber", c.cx, c.gy + 11, c.cz + 1, c.cx + 1, c.gy + 11, c.cz + 2)
	if cap:
		_draw_cap(c, c.gy + 12)


## A leather cap with antlers on it, and strings to tie it under one's chin.
static func _draw_cap(c: PoiCanvas, y: int) -> void:
	c.disc("hide", c.cx, c.cz + 1, 2.0, y, y + 1)
	c.fill("rope", c.cx - 2, y - 2, c.cz + 1, c.cx - 2, y - 1, c.cz + 1)
	c.fill("rope", c.cx + 3, y - 3, c.cz + 1, c.cx + 3, y - 1, c.cz + 1)
	for s: int in [-1, 1]:
		var p := Vector3(c.cx + s * 2, y + 1, c.cz + 1)
		c.beam("bone", p, p + Vector3(s * 3, 3, 0), 1)
		c.beam("bone", p + Vector3(s * 3, 3, 0), p + Vector3(s * 4, 7, 0), 1)
		c.beam("bone", p + Vector3(s * 2, 2, 0), p + Vector3(s * 1, 6, 0), 1)


## A tall stick and a pale ribbon, to be seen over grass.
static func _draw_ribbon(c: PoiCanvas) -> void:
	c.fill("timber", c.cx, c.gy - 2, c.cz, c.cx, c.gy + 19, c.cz)
	c.fill("canvas", c.cx - 1, c.gy + 17, c.cz - 1, c.cx + 1, c.gy + 18, c.cz + 1)
	c.fill("canvas", c.cx + 2, c.gy + 15, c.cz + 1, c.cx + 3, c.gy + 18, c.cz + 1)
	c.fill("canvas", c.cx + 4, c.gy + 11, c.cz + 1, c.cx + 5, c.gy + 16, c.cz + 1)
	c.fill("canvas", c.cx - 2, c.gy + 9, c.cz + 1, c.cx - 2, c.gy + 16, c.cz + 1)


## How long they are held: whoever has been had is counted for more slowly the next time (on fenced land nobody gets home in five).
func lead_s() -> float:
	return rule("lead_s") + 2.5 * float(mini(num("caught"), 4))


func spots() -> Array:
	if ended() != 0 or mode == RUNS:
		return []
	if num("won") != 0:
		return [{"key": "sit", "at": before(), "text": word("sit")}]
	return [{"key": "cap", "at": before(), "text": word("cap" if num("caught") == 0 else "cap_again")}]


func use(key: String) -> void:
	if key == "sit":
		_question()
	elif not in_hours():
		say("by_night")
	else:
		ask(word("cap_title"), word("cap_text"), [{"id": "go", "text": word("go")}, {"id": "leave", "text": word("not_now")}])


func chose(id_c: String) -> void:
	if id_c == "go" and num("won") == 0:
		_go()
	elif id_c in ["one", "other"]:
		if id_c == "one" and String(tale_row().get("leaves", doc["leaves"])) == "grave":
			put("cut", 1)
		end(id_c)


func _question() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


# ------------------------------------------------------------------ the run

func _go() -> void:
	_stop()
	mode = RUNS
	_hang(false)
	no_host("old")
	_clock = 0.0
	_bark = 0.0
	var p := me()
	_track = PackedVector3Array([p])
	_far = PackedFloat32Array([0.0])
	dog_s = -flat(kennel(), p)
	_pack = []
	for i in HOUNDS:
		_pack.append({"pos": kennel() + _side() * 0.4 * float(i), "yaw": yaw, "clip": "bark", "coat": i % 3, "scale": 0.92})
	host_of("pack", "dog", _pack, 140.0)
	for i in 3:
		var r: Vector3 = ribbons[i]
		thing("ribbon%d" % i, r, yaw + 0.4 * float(i), Vector2(0.9, 0.5), 2.8, func(c: PoiCanvas) -> void: _draw_ribbon(c))
	if bool(tale_row().get("old_one", false)):      # she has gone ahead to the last one, and sits there
		host_of("old", "dog", [{"pos": _by(ribbons[2], 1.2), "yaw": yaw, "clip": "sit", "coat": 1}])
	cue("horn", post(), 3.0, 1.0, 160.0)
	var d: Array = ribbons.map(func(r: Vector3) -> String: return pm.pl._dir_word(post(), r))
	say("off" if num("caught") == 0 else "off_again", {"a": d[0], "b": d[1], "c": d[2]})


func _by(p: Vector3, m: float) -> Vector3:
	var q := p + _side() * m
	return Vector3(q.x, PlaceMoments.ground(lv, q), q.z)


func near(dt: float, p: Vector3) -> void:
	if mode != RUNS or pm._asking == self:
		return
	var t := minf(dt, 0.13)               # (where the machine is slower than the game his legs are, too)
	_clock += t
	_tread(p)
	for i in 3:
		if not got[i] and flat(p, ribbons[i]) < rule("take_m"):
			got[i] = true
			gone("ribbon%d" % i)
			cue("ribbon", p, 0.0)
			say("ribbon%d" % got.count(true))
	_with_him(t, p)
	if flat(p, mid3()) > rule("lost_m"):
		say("lost")
		_stop()
		return
	if _clock > lead_s():
		_hunt(t)
		if dog_s >= _far[-1] - 1.2:
			_have_him(p)
			return
	if got.count(true) == 3 and flat(p, before()) < rule("home_m"):
		put("won", 1)
		cue("horn", post(), 3.0, 1.15, 160.0)
		_stop()
		_question()


func mid3() -> Vector3:
	return Vector3(mid.x, floor_y, mid.y)


## His track, a point every half metre; and whether it has just gone over itself.
func _tread(p: Vector3) -> void:
	var step := flat(p, _track[-1])
	if step < 0.5:
		return
	var s := _far[-1] + step
	if s - _last_cut > 6.0:
		for j in _track.size():
			if s - _far[j] <= rule("loop_m"):
				break
			if flat(_track[j], p) < 1.3:
				_last_cut = s
				_cuts.append(_far[j] if _far[j] > dog_s + 0.5 else s)
				break
	_track.append(p)
	_far.append(s)


## The pack goes along the track; where it is two they stand, and think, and quarrel.
func _hunt(t: float) -> void:
	_bark -= t
	var head: Vector3 = _pack[0]["pos"]
	if _bark <= 0.0:
		_bark = 0.7 if thinks <= 0.0 else 1.9
		cue("bark" if thinks <= 0.0 else "whine", head, 4.0, 1.1, 180.0)
	if thinks > 0.0:
		thinks -= t
		for i in HOUNDS:
			var a := _clock * 1.7 * (1.0 if i % 2 == 0 else -1.0) + float(i) * 1.3
			_put_hound(i, _along(dog_s) + Vector3(cos(a), 0.0, sin(a)) * (0.7 + 0.35 * float(i)), t)
		return
	var was := dog_s
	dog_s += rule("hound_mps") * t
	for k: float in _cuts.duplicate():
		if k > was and k <= dog_s:
			_cuts.erase(k)
			dog_s = k
			thinks = rule("think_s")
			crossed += 1
			say("puzzled" if crossed == 1 else "puzzled_again")
			break
		if k <= was:
			_cuts.erase(k)
	for i in HOUNDS:
		var q := _along(dog_s - 1.1 * float(i))
		_put_hound(i, q + _side() * (0.35 if i % 2 == 0 else -0.35) * float(mini(i, 1)), t)


func _put_hound(i: int, q: Vector3, t: float) -> void:
	var r: Dictionary = _pack[i]
	var d: Vector3 = q - (r["pos"] as Vector3)
	if Vector2(d.x, d.z).length() > 0.01:
		r["yaw"] = lerp_angle(float(r["yaw"]), atan2(d.x, d.z), minf(1.0, t * 9.0))
	r["pos"] = q
	r["clip"] = "alert"


## The place `s` metres along his track.
func _along(s: float) -> Vector3:
	if s < 0.0:
		var k := kennel()
		return k.lerp(_track[0], clampf(1.0 + s / maxf(flat(k, _track[0]), 0.1), 0.0, 1.0))
	var i := clampi(_far.bsearch(s), 1, _far.size() - 1) if _far.size() > 1 else 0
	if i == 0:
		return _track[0]
	return _track[i - 1].lerp(_track[i], clampf((s - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.01), 0.0, 1.0))


func _have_him(p: Vector3) -> void:
	put("caught", mini(num("caught") + 1, 99))
	cue("have", p, 4.0)
	give({"hurt": 0.02})
	say("caught%d" % ((num("caught") - 1) % 3 + 1))
	_stop()


## Third tale: from the second ribbon on somebody runs beside him.
func _with_him(t: float, p: Vector3) -> void:
	if not bool(tale_row().get("beside", false)) or got.count(true) < 2:
		return
	var across := Vector3(looks().y, 0.0, -looks().x)
	if _second.is_empty() or host_rows("second").is_empty():
		_second = {"pos": _on_land(p + across * 9.0), "yaw": yaw, "clip": "alert", "coat": 0}
		host_of("second", String(doc["hind"]), [_second], 140.0)
		say("beside")
	var at_: Vector3 = _second["pos"]
	var to := _on_land(p + across * 3.2)
	var d := Vector3(to.x - at_.x, 0.0, to.z - at_.z)
	var by := minf(rule("hind_mps") * t, d.length())
	if d.length() > 0.3:
		_second["yaw"] = lerp_angle(float(_second["yaw"]), atan2(d.x, d.z), minf(1.0, t * 7.0))
		_second["pos"] = _on_land(at_ + d.normalized() * by)


func _on_land(q: Vector3) -> Vector3:
	return Vector3(q.x, PlaceMoments.ground(lv, q), q.z)


# ------------------------------------------------------------------ for good

func _kept() -> void:
	var one := String(end_row()["id"]) == "one"
	thing("post", _post, yaw, Vector2(0.9, 0.5), 2.6, func(c: PoiCanvas) -> void: _trophy(c), true, 7)
	match String(tale_row().get("leaves", doc["leaves"])):
		"grave":
			if one:
				thing("grave", hook_at("look:law", 3.0, 9.0) + Vector3(0.0, -0.05, 0.0), yaw, Vector2(0.7, 1.3), 1.1, func(c: PoiCanvas) -> void: _grave(c))
			else:
				host_of("doe", String(doc["hind"]), [{"pos": _on_land(at(-3.0, half.y + 5.0)), "yaw": yaw + 1.2, "clip": "graze"}, {"pos": _on_land(at(-5.4, half.y + 6.6)), "yaw": yaw - 0.7, "clip": "alert"}])
		"old":
			var by := foot(_post + _side() * 1.0) if one else foot(hook_at("act:gift", 0.0, 0.5))
			host_of("old", "dog", [{"pos": by, "yaw": yaw, "clip": "lie", "coat": 1}])
			thing("bed", by + Vector3(0.0, -0.05, 0.0), yaw, Vector2(0.7, 0.6), 0.5, func(c: PoiCanvas) -> void: _bed(c, one), false, int(one))
		"plates":
			thing("plates", foot(_post + _side() * 0.9), yaw, Vector2(0.6, 0.6), 0.6, func(c: PoiCanvas) -> void: _plates(c, one), false, int(one))


## The board with his antlers, and the plate under them.
static func _trophy(c: PoiCanvas) -> void:
	c.fill("timber", c.cx, c.gy, c.cz, c.cx + 1, c.gy + 13, c.cz + 1)
	c.fill("plank", c.cx - 2, c.gy + 9, c.cz + 2, c.cx + 3, c.gy + 13, c.cz + 2)
	c.fill(PoiCanvas.BRIGHT, c.cx - 1, c.gy + 9, c.cz + 3, c.cx + 2, c.gy + 9, c.cz + 3)
	c.fill("hide", c.cx - 1, c.gy + 11, c.cz + 3, c.cx + 2, c.gy + 12, c.cz + 3)
	for s: int in [-1, 1]:
		var p := Vector3(c.cx + (2 if s > 0 else -1), c.gy + 12, c.cz + 3)
		c.beam("bone", p, p + Vector3(s * 3, 3, 0), 1)
		c.beam("bone", p + Vector3(s * 3, 3, 0), p + Vector3(s * 3, 6, 0), 1)
		c.beam("bone", p + Vector3(s * 2, 2, 0), p + Vector3(s * 1, 5, 0), 1)


static func _grave(c: PoiCanvas) -> void:
	c.blob("soil", Vector3(c.cx, c.gy, c.cz), Vector3(3.4, 2.4, 7.4), 0.15)
	c.fill("timber", c.cx, c.gy, c.cz - 8, c.cx, c.gy + 6, c.cz - 8)
	c.fill("timber", c.cx - 2, c.gy + 4, c.cz - 8, c.cx + 2, c.gy + 4, c.cz - 8)
	c.fill("leaf", c.cx - 1, c.gy + 2, c.cz + 1, c.cx + 1, c.gy + 3, c.cz + 3)


static func _bed(c: PoiCanvas, cap: bool) -> void:
	c.disc("hide", c.cx, c.cz, 4.4, c.gy, c.gy)
	if cap:
		c.disc("hide", c.cx + 3, c.cz + 2, 1.4, c.gy + 1, c.gy + 1)
		c.fill("bone", c.cx + 4, c.gy + 1, c.cz + 2, c.cx + 4, c.gy + 3, c.cz + 2)


static func _plates(c: PoiCanvas, whole: bool) -> void:
	if whole:                             # a plate for somebody who does not come in
		c.disc("plank", c.cx, c.cz, 3.0, c.gy, c.gy)
		for q: Vector2i in [Vector2i(-1, 0), Vector2i(1, 1), Vector2i(0, -1)]:
			c.fill("bone", c.cx + q.x, c.gy + 1, c.cz + q.y, c.cx + q.x, c.gy + 1, c.cz + q.y)
			c.fill("leaf", c.cx + q.x, c.gy + 2, c.cz + q.y, c.cx + q.x, c.gy + 2, c.cz + q.y)
		return
	for q in 11:
		var a := float(q) * 2.4
		var r := 3.6 * sqrt(float(q) / 11.0)
		c.fill("bone", c.cx + roundi(cos(a) * r), c.gy, c.cz + roundi(sin(a) * r), c.cx + roundi(cos(a) * r) + q % 2, c.gy + (1 if q < 4 else 0), c.cz + roundi(sin(a) * r))
