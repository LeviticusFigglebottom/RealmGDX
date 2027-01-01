extends PlaceMoment
## The frozen ship: the oars (GREAT_SIX.md 6). By day he warms the first man's hand till it lets go of the oar, and finds the drum under the
## steering oar. From dusk on he sits down with it at the helm and beats: slow, and evenly. With every good beat more of them pull; the ice
## speaks; at the ninth she goes. She goes where he looks, more or less: there is a hunters' tent in the way. Where the ice ends there is
## open water, and they ask him whether he is coming.
## A place's body cannot move. From the third beat on the body is told to leave the ship out (`up`), and the ship is this moment's own; it
## bears him by RigActor.carrier, as a boat does, so that he never stands on what is only drawn.
## Her course is one straight way over land that is even, dry and empty, planned once from the ground; where there is little of it she stops
## the sooner. Kept: `oar`, `drum`; `way`, `long` the course she took for good (heading in 24ths and one, metres); `up` while she is out.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
const Body := preload("res://world/pois/bodies/dg/frozen_ship.gd")
const WAYS := 24
const SIDE := 15                          # men to a side
const BENCH := 0.56
const CLEAR_M := 14.0                     # the body's own ground: no course is asked there
const FAR_M := 78.0
const STEP := 3.0

var _beats := 0
var _last := -1.0                         # the last beat, of this moment's time
var _gap := 0.0                           # ... and how long after the one before it
var _seat: Helm = null                    # he sits at the helm
var _out := -1.0                          # since when she is under way (-1: she lies)
var _at := Vector3.ZERO                   # the ship: her middle, the way she looks, how fast, how far she has come
var _yaw := 0.0
var _home_at := Vector3.ZERO
var _home_yaw := 0.0
var _mps := 0.0
var _gone_m := 0.0
var _long := 16.4                         # her length, as the body has it
var _big := false                         # the great ship of a newer country (she tells her bow and her stern), or the small one
var _way := 0.0                           # her course and how long it is
var _way_m := 0.0
var _there := false
var _asked := 0                           # the word on the way: 0 not yet, 1 asked, 2 answered
var _asked_at := 0.0
var _row := false                         # he has taken the empty bench: she steers herself
var _phase := 0.0
var _track := 0
var _drum_t := 0.0
var _warned := false


## What bears him: RigActor hands his body to it every physics step.
class Helm extends Node:
	var at := Vector3.ZERO
	var turn := 0.0

	func carry(a: Node3D, _dt: float) -> void:
		a.global_transform = Transform3D(Basis(Vector3.UP, turn), at)
		if a is CharacterBody3D:
			(a as CharacterBody3D).velocity = Vector3.ZERO

	func rider_pose(_pose: Dictionary) -> void:
		pass


func ready() -> void:
	_rise()
	_beats = 0
	_last = -1.0
	_gap = 0.0
	_out = -1.0
	_mps = 0.0
	_gone_m = 0.0
	_there = false
	_asked = 0
	_row = false
	_warned = false
	_track = 0
	if num("up") != 0:                    # broken off by a load, or over
		put("up", 0)
	_berth()
	match String(end_row().get("id", "")):
		"went":
			_channel(true)
		"home":
			var row: Array[Transform3D] = []
			for q in 30:
				var p := at(-13.5 + float(q % 15) * 1.93 + 0.4 * sin(float(q) * 2.3), 14.0 + 2.6 * float(q / 15) + 0.4 * cos(float(q) * 1.7))
				row.append(Transform3D(Basis(Vector3.UP, float(q) * 1.9), p))
			many("cairns", row, Vector2(0.5, 0.5), 1.2, func(c: PoiCanvas) -> void:
				for s in 5:
					lump(c, "stone" if s % 2 == 0 else "stone2", Vector3(0.05 * sin(float(s) * 2.0), 0.08 + 0.17 * float(s), 0.05 * cos(float(s) * 2.0)), Vector3(0.33 - 0.05 * float(s), 0.11, 0.3 - 0.05 * float(s)), 0.1))


## Where the body's ship lies: her bow and her stern tell it; of the small ship two hooks on her deck, aft and amidships.
func _berth() -> void:
	var bow := hook("bow")
	var stern := hook("stern")
	_big = not bow.is_empty() and not stern.is_empty()
	if _big:
		var to: Vector3 = (bow["pos"] as Vector3) - (stern["pos"] as Vector3)
		to.y = 0.0
		_long = to.length()
		_home_yaw = atan2(to.x, to.z)
		_home_at = ((bow["pos"] as Vector3) + (stern["pos"] as Vector3)) * 0.5
		_home_at.y = floor_y - 0.22
		_at = _home_at
		_yaw = _home_yaw
		return
	var a: Vector3 = hook("way").get("pos", over(0.0, 1.0, -1.6))
	var b: Vector3 = hook("inside").get("pos", over(3.0, 1.0, -1.6))
	var f := Vector3(b.x - a.x, 0.0, b.z - a.z)
	_long = clampf((f.length() + 0.7) / (-Body.ABOARD * 0.5), 15.0, 17.6)
	f = f.normalized() if f.length() > 0.1 else Vector3.RIGHT
	_home_yaw = atan2(f.x, f.z)
	_home_at = Vector3(b.x, floor_y - 0.22, b.z) + f * 0.6
	_at = _home_at
	_yaw = _home_yaw


func _ways() -> Vector3:                  # by the steering oar, where the drum is: on the small ship that is the sill where he comes aboard
	return hook("act:search" if _big else "way").get("pos", over(0.0, 1.0, -1.6))


func _amid() -> Vector3:
	return hook("inside").get("pos", over(3.0, 1.0, -1.6))


func bank() -> Vector3:                   # the ice before the drift, wherever the place's own spot has been moved to
	var s := PoiBody.spot_of(kind)
	return at(s.x, s.y)


## His seat by the steering oar, on the ship as she lies now.
func helm() -> Vector3:
	if _row:
		return _on_ship(Vector3(-_out_m() + 0.05, Body.ICE + 0.06, bench(7) - 0.1 if _big else 2.4))
	return _on_ship(Vector3(0.0, Body.ICE + 0.06, -0.37 * _long + 1.25 if _big else Body.ABOARD * _long * 0.5 + 0.1))


func _out_m() -> float:                   # how far from her keel her men sit
	return 1.6 if _big else 1.25


func _on_ship(p: Vector3) -> Vector3:
	return _at + p.rotated(Vector3.UP, _yaw)


# ------------------------------------------------------------------ her course

func _ground(p: Vector3) -> float:
	return PlaceMoments.ground(lv, p)


## Can she pass over `p`, going along `f`: even ground, dry, off the roads, nobody's.
func _clear(p: Vector3, f: Vector3) -> bool:
	var t: WildPlaces.Terrain = pm.pl.bodies.terrain
	if t.road_edge(p.x, p.z) < 4.0 or t.river_edge(p.x, p.z) < 4.0 or not t.building_clear(p.x, p.z) or t.taken(Vector2(p.x, p.z), Vector2(3.0, 3.0), 0.0):
		return false
	var w: Variant = lv.get(&"world")
	var y := _ground(p)
	if w is Object and (w as Object).has_method(&"natural_water_y") and float((w as Object).call(&"natural_water_y", Vector3(p.x, y, p.z))) > y - 0.1:
		return false
	var s := Vector3(f.z, 0.0, -f.x) * 2.6
	return absf(_ground(p + s) - y) < 1.2 and absf(_ground(p - s) - y) < 1.2 and absf(_ground(p + f * STEP) - y) < 1.1


## The longest straight way from the berth, not too far round from where she looks; its length ends before the first thing that bars it.
func _plan() -> void:
	var best := -INF
	for q in WAYS:
		var a := TAU * float(q) / float(WAYS)
		var f := Vector3(sin(a), 0.0, cos(a))
		var m := CLEAR_M
		var wood := 0.0
		while m < FAR_M and _clear(_home_at + f * m, f):
			wood += pm.pl.bodies.terrain.forest((_home_at + f * m).x, (_home_at + f * m).z)
			m += STEP
		var s := m - 9.0 * absf(angle_difference(a, _home_yaw)) - 1.5 * wood
		if s > best:
			best = s
			_way = a
			_way_m = m
			put("way", q + 1)
	put("long", roundi(_way_m))


func goal() -> Vector3:
	var p := _home_at + Vector3(sin(_way), 0.0, cos(_way)) * maxf(_way_m - 4.0, 0.0)
	return Vector3(p.x, _ground(p), p.z)


func _tent_at() -> Vector3:               # half way, right before her bow; none where the way is short
	return _home_at.lerp(goal(), 0.55) if _way_m >= 44.0 else Vector3.INF


## The dark water she leaves in the ice: `whole` for good from the berth to the end, else as far as she has come.
func _channel(whole: bool) -> void:
	if whole and num("way") == 0:
		_plan()
	if whole:
		_way = TAU * float(num("way") - 1) / float(WAYS)
		_way_m = float(num("long"))
	var rows: Array[Transform3D] = []
	var f := Vector3(sin(_way), 0.0, cos(_way))
	for q in 32:
		var p := _home_at + f * (9.0 + 2.2 * float(q))
		var on := whole and 9.0 + 2.2 * float(q) < _way_m
		p.y = _ground(p) + 0.02 if on else floor_y - 30.0
		rows.append(Transform3D(Basis(Vector3.UP, _way + PI * float(q % 2)), p))
	many("channel", rows, Vector2(2.9, 1.5), 0.6, func(c: PoiCanvas) -> void:
		for k in range(c.vk(-1.2), c.vk(1.2)):
			for i in range(c.vi(-1.9) + int(c.h(k, 2) * 3.0), c.vi(1.9) - int(c.h(k, 3) * 3.0) + 1):      # in patches: by whole rows it was a railway
				c.fill("dark" if VoxelVolume.value_noise(float(i) / 5.0, float(k) / 7.0, 11) < 0.62 else "water", i, c.gy, k, i, c.gy, k)
		for s: float in [-1.0, 1.0]:
			for q2 in 3:
				lump(c, "snow", Vector3(s * (2.1 + 0.2 * float(q2 % 2)), 0.08, -0.9 + 0.9 * float(q2)), Vector3(0.45, 0.14 + 0.08 * float(q2 % 2), 0.5), 0.3))
	if whole:
		_open_water()


func _open_water() -> void:
	thing("lead", goal() + Vector3(0.0, 0.03, 0.0), _way, Vector2(7.5, 7.5), 0.5, func(c: PoiCanvas) -> void:
		c.disc("water", c.cx, c.cz, 52.0, c.gy, c.gy)
		for q in 22:
			var a := TAU * float(q) / 22.0
			lump(c, "snow", Vector3(sin(a) * 6.7, 0.05, cos(a) * 6.7), Vector3(0.5, 0.18, 0.5), 0.3))


# ------------------------------------------------------------------ the ship and her men

func _launch() -> void:
	put("up", 1)
	_plan()
	thing("ship", _at, _yaw, Vector2(3.8, 12.8) if _big else Vector2(3.4, 10.8), 8.8, _draw_ship.bind(_long, _big), false, roundi(_long * 10.0))
	var men: Array[Transform3D] = []
	for q in SIDE * 2:
		men.append(Transform3D.IDENTITY)
	many("men", men, Vector2(0.5, 0.6), 1.4, _draw_man)
	many("oars", men, Vector2(3.6, 0.4), 0.7, func(c: PoiCanvas) -> void:
		bar(c, "timber", Vector3(-1.2, 0.3, 0.0), Vector3(2.6, 0.3, 0.0), 1)
		box(c, "plank", Vector3(2.3, 0.3, -0.12), Vector3(3.1, 0.38, 0.12)))
	_channel(false)
	_pose()


## Her hull and what stands on it, of the body's own pieces, upright: once she is afloat she does not heel.
static func _draw_ship(c: PoiCanvas, long: float, big := false) -> void:
	D.role(c, "ice", ["glacierice"], false, Body.ICE_OF)
	D.role(c, "shield", ["paint", "madder"])
	D.role(c, "cold", ["bluecrystal", "arcane"], true)
	var l := D.Lines.new()
	l.ln = long
	l.beam = 5.2 if big else 4.4
	l.depth = 1.95 if big else 1.75
	l.sheer = 2.2 if big else 1.8
	l.full = 3.0 if big else 2.6
	l.rake = 1.4
	l.flat = 0.5
	var f := D.Frame.new(c, Vector3.ZERO)
	var none := func(_u: float, _x: float) -> bool: return false
	D.skin(f, l, "plank", -0.985, 0.985, func(_u: float, _h: float, _s: float) -> bool: return false, 1.6)
	D.deck(f, l, "ice", Body.ICE, -0.93, 0.93, none)
	for side: float in [-1.0, 1.0]:
		for q in SIDE:
			var z := bench_at(q, big)
			f.box("timber", Vector3(minf(side * 1.75, side * 0.75), Body.ICE + 0.28, z - 0.1), Vector3(maxf(side * 1.75, side * 0.75), Body.ICE + 0.4, z + 0.1))
			if q % 2 == 0:
				var sh := l.at(z / (long * 0.5), 1.0, side) + Vector3(side * 0.12, -0.05, 0.28)
				f.box("shield" if q % 4 == 0 else "cloth", sh + Vector3(-0.06, -0.32, -0.3), sh + Vector3(0.06, 0.32, 0.3))
	Body._ends(f, l, 0.0)
	f.bar("timber", Vector3(0.0, 0.2, 1.0), Vector3(0.0, 7.4, 1.0), 0.3)
	f.bar("timber", Vector3(-2.7, 6.5, 1.22), Vector3(2.7, 6.5, 1.22), 0.2)
	D.rag(c, "canvas", Vector3(-2.6, 6.5, 1.22), Vector3(2.6, 6.5, 1.22), 2.6, 0.35, Vector3(0.0, 0.0, 0.3))


func bench(q: int) -> float:
	return bench_at(q, _big)


static func bench_at(q: int, big: bool) -> float:      # metres forward of her middle
	return Body.benches()[q] if big else (float(q) - float(SIDE - 1) * 0.5) * BENCH + 0.9


## A man on his bench, his front +z: he looks aft, at whoever beats the drum.
static func _draw_man(c: PoiCanvas) -> void:
	box(c, "hide", Vector3(-0.22, 0.0, -0.16), Vector3(0.22, 0.6, 0.14))
	box(c, "snow", Vector3(-0.24, 0.52, -0.18), Vector3(0.24, 0.62, 0.16))
	box(c, "canvas", Vector3(-0.12, 0.64, -0.12), Vector3(0.12, 0.88, 0.12))
	box(c, "snow", Vector3(-0.1, 0.6, 0.1), Vector3(0.1, 0.72, 0.18))
	box(c, PoiCanvas.METAL, Vector3(-0.15, 0.86, -0.15), Vector3(0.15, 1.02, 0.13))
	for s: float in [-1.0, 1.0]:
		bar(c, "hide", Vector3(s * 0.24, 0.5, 0.05), Vector3(s * 0.12, 0.55, 0.48), 1)


## How many pull: with the beats more of them, under way all.
func pulling() -> int:
	return SIDE * 2 if _out >= 0.0 else mini(_beats * 4, SIDE * 2)


## Every man and oar where the stroke has them. They are thirty small moves a frame each, and only while he is aboard.
func _pose() -> void:
	var s := get_thing("ship")
	if s == null:
		return
	s.global_transform = Transform3D(Basis(Vector3.UP, _yaw), _at)
	var base := s.global_transform
	var n := pulling()
	var a := sin(_phase)
	var dip := cos(_phase)
	for q in SIDE * 2:
		var side := 1.0 if q % 2 == 0 else -1.0
		var on := q < n
		var z := bench(q / 2)
		put_one("men", q, base * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.3 * a if on else 0.38), Vector3(side * _out_m(), Body.ICE + 0.4, z)))
		var o := Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.UP, side * 0.38 * a if on else 0.0) * Basis(Vector3.BACK, -0.2 + (0.1 * dip if on else 0.0))
		put_one("oars", q, base * Transform3D(o, Vector3(side * (_out_m() + 0.9), 1.75 if _big else 1.55, z)))


# ------------------------------------------------------------------ what he does

func spots() -> Array:
	if ended() != 0:
		return []
	if _seat != null:
		if _there:
			return [{"key": "answer", "at": helm(), "text": word("answer")}]
		if _out < 0.0:
			return [{"key": "beat", "at": helm(), "text": word("beat_on")}]
		return [{"key": "stop", "at": helm(), "text": word("stop")}]
	var out: Array = []
	if num("oar") == 0:
		out.append({"key": "oar", "at": _amid(), "text": word("oar")})
	if num("drum") == 0:
		out.append({"key": "drum", "at": _ways(), "text": word("drum")})
	if out.is_empty():
		out.append({"key": "beat", "at": _ways(), "text": word("beat")})
	return out


func use(key: String) -> void:
	match key:
		"oar":
			put("oar", 1)
			sound("pl_ice_crack_1", _amid(), -4.0)
			say("oar_down" if num("drum") == 0 else "oar_last")
		"drum":
			put("drum", 1)
			sound("pl_drum_soft_1", _ways(), 0.0)
			say("drum_up" if num("oar") == 0 else "drum_last")
		"beat":
			if not in_hours() and _seat == null:
				sound("pl_drum_soft_1", _ways(), -4.0)
				say("by_day")
				return
			_beat()
		"stop":
			say("stopped")
			_ashore()
		"answer":
			_ask_end()


func _beat() -> void:
	var gap := time - _last if _last >= 0.0 else 0.0
	sound("pe_drum_skin_1", helm(), 2.0, 0.8, 60.0)
	_last = time
	if _seat == null:
		_sit()
		_beats = 1
		_gap = 0.0
		say("one")
		return
	if _beats > 0 and gap < rule("quick_s") or _beats > 1 and absf(gap - _gap) > rule("uneven_s") and gap <= rule("slow_s"):
		_beats = 0
		_gap = 0.0
		sound("hand_wood_2", _on_ship(Vector3(0.0, 1.5, 1.0)), 4.0, 0.8)
		say("foul" if gap < rule("quick_s") else "uneven")
		return
	if gap > rule("slow_s") and _beats > 0:
		_beats = 1
		_gap = 0.0
		say("asleep")
		return
	_beats += 1
	_gap = gap if _beats > 1 else 0.0
	match _beats:
		3:
			_launch()
			sound("ice_booms", _at, 4.0, 1.0, 90.0)
			say("three")
		6:
			sound("ice_breaks", _at, 4.0, 1.0, 90.0)
			say("six")
		9:
			_go()


## He sits down at the helm, the drum between his knees.
func _sit() -> void:
	_seat = Helm.new()
	_seat.name = "Helm"      # theme-lint: ok (where she is steered from)
	node.add_child(_seat)
	_seat.at = helm()
	_seat.turn = _yaw
	var a := lv.get(&"player_actor") as Node3D
	if a is RigActor:
		(a as RigActor).carrier = _seat


func _rise() -> void:
	if _seat == null:
		return
	var a := lv.get(&"player_actor") as Node3D
	if a is RigActor and (a as RigActor).carrier == _seat:
		(a as RigActor).carrier = null
	if is_instance_valid(_seat):
		_seat.queue_free()
	_seat = null


## He is set down on the ground beside her, wherever she is; she is in her bed again.
func _ashore() -> void:
	var p := me()
	var best := foot(_on_ship(Vector3(4.0, 1.0, 0.0)))
	for s: float in [-4.0, 5.0, -5.0]:                   # the side that is more level with her
		var q := foot(_on_ship(Vector3(s, 1.0, 0.0)))
		if absf(q.y - _at.y) + 0.2 < absf(best.y - _at.y):
			best = q
	_rise()
	if flat(best, _home_at) < CLEAR_M:                    # not among the slabs round her bed
		best = bank()
	bear(best + Vector3(0.0, 0.05, 0.0) - p)
	put("up", 0)
	again()


func _go() -> void:
	_out = time
	_drum_t = time
	sound("hull_lift", _at, 6.0, 0.9, 90.0)
	sound("ice_breaks", _at, 6.0, 0.8, 120.0)
	_open_water()
	var t := _tent_at()
	if t != Vector3.INF:
		t.y = _ground(t)
		thing("tent", t, _way + 1.2, Vector2(1.8, 1.8), 2.8, func(c: PoiCanvas) -> void:
			c.cone("hide", c.cx, c.cz, c.gy, c.vn(2.2), 11.0, 1.0)
			box(c, "lamp", Vector3(-0.3, 0.1, 1.05), Vector3(0.3, 1.0, 1.3))
			for q in 4:
				bar(c, "timber", Vector3(0.0, 2.0, 0.0), Vector3(0.35 * cos(float(q) * 1.57), 2.6, 0.35 * sin(float(q) * 1.57)), 1))
		lamp("tent_light", t + Vector3(0.0, 1.2, 0.0), "ember", 2.2, 10.0)
		folk("hunter", {"role": "hunter", "sex": "f", "age_band": "adult", "wealth": "poor"}, t + Vector3(sin(_way + 1.2), 0.0, cos(_way + 1.2)) * 2.2, _way + PI, "idle_look", "spear")
	say("goes")


# ------------------------------------------------------------------ under way

func near(dt: float, p: Vector3) -> void:
	if _seat == null:
		if num("up") != 0 and ended() == 0:              # he is not aboard any more, whoever took him off
			put("up", 0)
			again()
		return
	var a := lv.get(&"player_actor") as Node3D
	if a is RigActor and (a as RigActor).carrier != _seat:   # struck down, or a horse has him
		_seat.queue_free()
		_seat = null
		put("up", 0)
		again()
		return
	if _out < 0.0:
		if a is RigActor and (a as RigActor).move_dir.length() > 0.3 and time - _last > 0.4:      # he gets up
			say("got_up")
			var lay := num("up") != 0
			_rise()
			if lay:
				put("up", 0)
				again()
			return
		if _beats > 0:
			var turn := TAU / maxf(_gap if _gap > 0.1 else 2.2, 1.2)
			_phase = move_toward(_phase, (float(_beats) + 0.5) * TAU, dt * turn)
	else:
		_sail(dt)
		if _seat == null:                                  # she has stopped, and he stands on the ground
			return
	_pose()
	_seat.at = helm()
	_seat.turn = _yaw
	if not a is RigActor:
		bear(_seat.at - p)


func _sail(dt: float) -> void:
	var most := rule("mps") * (0.0 if _there else (0.35 if _asked == 1 else 1.0))
	_mps = move_toward(_mps, most, dt * 0.7)
	_phase += dt * TAU / 2.4
	if time - _drum_t > 2.4 and not _there:
		_drum_t = time
		sound("pe_drum_skin_2", helm(), 0.0, 0.8, 60.0)
		sound("oars_beat_%d" % (1 + int(time / 2.4) % 3), _at, 2.0, 1.0, 60.0)
	if _there:
		return
	var g := goal()
	var home := atan2(g.x - _at.x, g.z - _at.z)
	var look := looks()
	var want := atan2(look.x, look.y)
	if _row or _gone_m < 3.0:
		want = home
		var t0 := _tent_at()
		if t0 != Vector3.INF and _row and _along(_at) < _along(t0) + 6.0:      # they know what they do: round it by the left
			want += 0.45 if _along(_at) < _along(t0) - 6.0 else 0.0
	want = home + clampf(angle_difference(home, want), -1.0, 1.0)      # she will not turn her stern to the sea
	var ahead := _at + Vector3(sin(want), 0.0, cos(want)) * 9.0
	if _gone_m > CLEAR_M and not _clear(ahead, Vector3(sin(want), 0.0, cos(want))):
		want = home
	_yaw = rotate_toward(_yaw, want, dt * 0.45)
	var f := Vector3(sin(_yaw), 0.0, cos(_yaw))
	_at += f * _mps * dt
	_gone_m += _mps * dt
	var y := -INF                                         # she lies on the ground as on a swell: on the highest of it under her keel
	for m: float in [-0.37 * _long, -0.18 * _long, 0.0, 0.18 * _long, 0.37 * _long]:
		y = maxf(y, _ground(_at + f * m))
	_at.y = move_toward(_at.y, y - 0.22, dt * 1.6)
	if _gone_m > 9.0 + 2.2 * float(_track) and _track < 32:
		var back := _at - f * 0.3 * _long
		put_one("channel", _track, Transform3D(Basis(Vector3.UP, _yaw), Vector3(back.x, _ground(back) + 0.02, back.z)))
		_track += 1
		if _track % 4 == 1:
			sound("pl_ice_crack_%d" % (1 + _track % 3), _at + f * 9.0, 2.0, 0.9, 60.0)
	var t := _tent_at()
	if t != Vector3.INF:
		var d := flat(_at + f * clampf(_along(t) - _along(_at), -0.43 * _long, 0.49 * _long), t)
		if d < 3.6:
			sound("actor_humanoid_hurt", t, 0.0)
			say("tent")
			_ashore()
			return
		if not _row and not _warned and _along(t) - _along(_at) < 26.0:
			_warned = true
			say("tent_ahead")
	if _asked == 0 and word("mid_text") != "" and _gone_m > minf(8.0, _way_m * 0.3):
		_asked = 1
		_asked_at = time
		ask(word("mid_title"), word("mid_text"), [{"id": "mid_a", "text": word("mid_a")}, {"id": "mid_b", "text": word("mid_b")}])
	elif _asked == 1 and time - _asked_at > 25.0:         # he has shut the card and said nothing
		_asked = 2
	if flat(_at + f * 0.37 * _long, g) < 5.0 or _along(_at) > _way_m - 9.0 or _gone_m > 150.0:
		_arrive()


## So far along her course lies a point.
func _along(p: Vector3) -> float:
	return (p.x - _home_at.x) * sin(_way) + (p.z - _home_at.z) * cos(_way)


func _arrive() -> void:
	_there = true
	put("long", roundi(_way_m))
	sound("water_lap", _at, 6.0, 0.8, 60.0)
	_ask_end()


func _ask_end() -> void:
	ask(word("end_title"), word("end_text"), [{"id": "went", "text": word("went")}, {"id": "home", "text": word("home")}, {"id": "sit", "text": word("sit")}])


func chose(c: String) -> void:
	if _seat == null:
		return
	match c:
		"mid_a", "mid_b":
			_asked = 2
			if c == "mid_b" and rule("mid_b_wakes") > 0.0:
				say("mid_b_a")
				_ashore()
				return
			_row = c == "mid_a" and rule("mid_a_rows") > 0.0
			say("mid_a_a" if c == "mid_a" else "mid_b_a")
		"went", "home", "sit":
			if not _there:
				return
			var p := me()
			var to := bank()
			if c == "went":                               # on the ice's edge, beside where she lay
				to = foot(_on_ship(Vector3(5.0, 1.0, -3.0)))
				sound("hull_lift", _at, 4.0, 0.8, 90.0)
			_rise()
			bear(to + Vector3(0.0, 0.05, 0.0) - p)
			put("up", 0)
			end(c)
