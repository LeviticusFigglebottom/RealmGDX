extends SceneTree
## Out of the water by one's own hands (RigActor._seek_edge, SwimController.edge_over): no jump, no hop, in any armour.
##   CO1  a landing half a metre and one a metre over the water: he goes at it, pushes, and stands on it; so does a man in plate
##   CO2  the way there is one motion: no tick moves him further than MOST_M, and his hands lie on the edge while he pulls (until it is
##        lower than his arms are long)
##   CO3  with jump he begins at once
##   CO4  refused: an edge out of reach, a grating over it, a rail on it, somebody standing there, the underside of a jetty, diving
##   CO5  a man in plate on the bottom walks to the wall, hauls himself up it to the air and stands on the landing
##   CO6  staying down still drowns; in open water plate still sinks him
##   CO7  weight makes it slower and costs wind; an empty wind does not forbid it
##   CO8  from wading depth, and from a bank the water query calls dry though it lies under the water's level
##   CO10 from a shoal at the water's edge he reaches as high as a standing man, no higher
##   CO11 three seconds after it he stands as one who never swam: both hands where theirs are, his weapon in the hand again
##   CO12 what he puts away is drawn where it hangs, in every frame (planted: by the list of before, it is still in his hand)
##   CO9  planted: without the rule he stays in the water at the very same landing
##   godot --headless --path game --script res://surfaces/tests/test_climb_out.gd

const DT := 1.0 / 60.0
const WATER := 3.0
const MOST_M := 0.09
const KG := 45.0

var _fails := 0
var _n := 0
var _root3: Node3D
var _swim: SwimController
var _ids := 7000


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _box(lo: Vector3, hi: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = hi - lo
	s.shape = x
	b.add_child(s)
	_root3.add_child(b)
	b.global_position = (lo + hi) * 0.5
	return b


## A pond of its own at x: the bed at `bed`, a wall to the east whose top is `over` the water.
func _pond(at: float, over: float, bed := 0.0) -> void:
	_box(Vector3(at - 8, bed - 1, -4), Vector3(at, bed, 4))
	_box(Vector3(at, bed - 1, -4), Vector3(at + 6, WATER + over, 4))


func _man(at: float, kg: float, feet := WATER - 1.07, from := 1.5) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, Vector3(at - from, feet, 0), PI * 0.5, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.slot = _ids - 7000
	a.set_swim_controller(_swim)
	_swim.ensure_slot(a.slot)
	_swim.set_armour_mass(a.slot, kg)
	return a


## Holds the stick east for `s` seconds; what was seen on the way.
func _go(a: RigActor, s: float, jump := false, dive := false) -> Dictionary:
	var r := {most = 0.0, began = -1.0, ended = -1.0, hands = INF, wet = 0.0, breath = 100.0, touched = -1.0}
	for i in int(s / DT):
		var was := a.global_position
		a.move_dir = Vector3(1, 0, 0) if not (float(r.ended) >= 0.0) else Vector3.ZERO
		a.face_yaw = PI * 0.5
		a.swim_vertical = -1.0 if dive else (1.0 if jump and a.in_water else 0.0)
		a.tick(DT)
		var t := float(i) * DT
		if float(r.touched) < 0.0 and a.is_on_wall():
			r.touched = t
		if a.climbing():
			if float(r.began) < 0.0:
				r.began = t
				r.rise = a.climb.rise
			var u := float(a.climb.t) / float(a.climb.dur)
			if u > 0.15 and u < 0.42:
				var worst := 0.0
				for side: String in ["_l", "_r"]:
					var fist: Vector3 = (a.rig.bones[StringName("hand" + side)] as Node3D).global_transform * Vector3(0, -2.0 / 16.0, 0)
					worst = maxf(worst, absf(fist.y - (a.climb.edge as Vector3).y))
				r.hands = worst if float(r.hands) == INF else maxf(float(r.hands), worst)
			r.most = maxf(float(r.most), was.distance_to(a.global_position))
		elif float(r.began) >= 0.0 and float(r.ended) < 0.0:
			r.ended = t
		r.breath = minf(float(r.breath), float(_swim.state_of(a.slot).get("breath", 100.0)))
		await physics_frame
	return r


## Holds the stick east all the time, climb after climb, until he stands well over the water.
func _go_on(a: RigActor, s: float) -> void:
	for _i in int(s / DT):
		a.move_dir = Vector3(1, 0, 0) if a.climbing() or a.global_position.y < WATER + 0.5 else Vector3.ZERO
		a.face_yaw = PI * 0.5
		a.tick(DT)
		await physics_frame


## How many of the things in a TickSmooth list hang on another bone than it says.
func _astray(a: RigActor, list: Array) -> int:
	var n := 0
	for e: Array in list:
		if not is_instance_valid(e[0]):
			continue
		var at := e[0] as Node
		while at != null and at != a and a.rig._bone_list.find(at) < 0:
			at = at.get_parent()
		if (a.rig._bone_list.find(at) if at != null else -1) != int(e[1]):
			n += 1
	return n


func _stands(a: RigActor, y: float) -> bool:
	return a.is_on_floor() and absf(a.global_position.y - y) < 0.06


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_swim = SwimController.new(func(p: Vector3) -> float: return WATER if p.y < WATER and fposmod(p.x, 20.0) >= 12.0 and p.x < 379.0 else -INF)
	# ponds lie 20 m apart, their walls at x = 20, 40, ...; the water is the 8 m before each
	var x := 0.0
	for c: Array in [[0.5, 0.0], [0.5, KG], [1.0, 0.0], [1.0, KG], [0.1, 0.0], [0.1, KG]]:
		x += 20.0
		_pond(x, c[0])
		await physics_frame
		var a := _man(x, c[1])
		var r := await _go(a, 9.0)
		_ok("CO1", _stands(a, WATER + float(c[0])) and not a.in_water, "%.1f m over the water, %.0f kg: stands at %.2f after %.2f s" % [c[0], c[1], a.global_position.y - WATER, float(r.ended) - float(r.began)])
		_ok("CO2", float(r.most) <= MOST_M and (float(r.hands) < 0.12 or float(r.get("rise", 0.0)) < 0.8), "%.3f m in the longest tick, fists %.2f m from the edge's height" % [r.most, r.hands])
	x += 20.0
	_pond(x, 0.6)                                       # a jetty's lip hangs over his head: he leans back from it first
	_box(Vector3(x - 0.3, WATER + 0.4, -4), Vector3(x, WATER + 0.6, 4))
	await physics_frame
	var lip := _man(x, 0.0)
	await _go(lip, 5.0)
	_ok("CO1", _stands(lip, WATER + 0.6), "round a jetty's lip: stands at %.2f" % (lip.global_position.y - WATER))
	x += 20.0
	_pond(x, 0.7)
	await physics_frame
	var j := _man(x, 0.0)
	var rj := await _go(j, 5.0, true)
	_ok("CO3", _stands(j, WATER + 0.7) and float(rj.began) - float(rj.touched) < 0.1, "begins %.2f s after the wall" % (float(rj.began) - float(rj.touched)))

	for name: String in ["a metre and a half over the water", "a grating over the edge", "a rail on the edge", "somebody stands there", "under a jetty", "diving"]:
		x += 20.0
		_pond(x, 1.5 if name.begins_with("a metre") else (4.0 if name == "under a jetty" else 0.5))
		if name.begins_with("a grating"):
			_box(Vector3(x - 8, WATER + 1.0, -4), Vector3(x + 6, WATER + 1.1, 4))
		elif name.begins_with("a rail"):
			_box(Vector3(x + 0.05, WATER + 0.5, -4), Vector3(x + 0.15, WATER + 1.5, 4))
		elif name.begins_with("somebody"):
			for z: float in [-1.2, -0.6, 0.0, 0.6, 1.2]:
				for deep: float in [0.35, 0.95, 1.55]:
					var other := _man(x, 0.0, WATER + 0.5, -deep)
					other.global_position.z = z
					other.tick(DT)
		elif name.begins_with("under"):
			_box(Vector3(x - 3, WATER + 0.65, -4), Vector3(x, WATER + 0.8, 4))
		await physics_frame
		var a := _man(x, 0.0)
		var r := await _go(a, 6.0, false, name == "diving")
		_ok("CO4", float(r.began) < 0.0 and a.global_position.x < x, "%s: he does not climb (%.2f from the wall, %.2f over the water)" % [name, x - a.global_position.x, a.global_position.y - WATER])

	x += 20.0
	_pond(x, 0.8, -2.0)                                 # five metres of water
	await physics_frame
	var deep := _man(x, KG, -1.9, 3.0)
	var rd := await _go(deep, 20.0)
	_ok("CO5", _stands(deep, WATER + 0.8), "from the bottom, 5 m down, %.0f kg: stands at %.2f, the first hold after %.1f s, out after %.1f s, breath down to %.0f" % [KG, deep.global_position.y - WATER, rd.touched, rd.ended, rd.breath])

	x += 20.0
	_pond(x, 0.8, -2.0)
	await physics_frame
	var low := _man(x, KG, WATER - 1.07, 5.0)
	var drowned := [false]
	_swim.drowned.connect(func(sl: int) -> void: drowned[0] = drowned[0] or sl == low.slot)
	for _i in 480:
		low.tick(DT)
		await physics_frame
	_ok("CO6", low.global_position.y < -1.9 and drowned[0], "in open water %.0f kg take him to the bottom (%.2f), and staying there drowns him" % [KG, low.global_position.y])

	var took := {}
	for kg: float in [0.0, KG]:
		x += 20.0
		_pond(x, 0.6)
		await physics_frame
		var a := _man(x, kg)
		a.vitals.stamina = 100.0 if kg == 0.0 else 3.0
		var before := a.vitals.stamina
		var r := await _go(a, 8.0)
		took[kg] = float(r.ended) - float(r.began)
		_ok("CO7", _stands(a, WATER + 0.6), "%.0f kg with %.0f wind: out in %.2f s" % [kg, before, took[kg]])
	_ok("CO7", float(took[KG]) > float(took[0.0]) * 1.3, "plate makes it slower: %.2f s against %.2f s" % [took[KG], took[0.0]])

	for dry: bool in [false, true]:
		x += 20.0
		_pond(x, 0.5, WATER - 0.7)
		if dry:                                             # the last metre before the bank answers "dry"
			_swim.water_query = func(p: Vector3) -> float: return WATER if p.y < WATER and p.x < x - 1.0 else -INF
		await physics_frame
		var a := _man(x, 0.0, WATER - 0.7, 2.5)
		await _go(a, 5.0)
		_ok("CO8", _stands(a, WATER + 0.5), "wading%s: stands at %.2f over the water" % [", the shore called dry" if dry else "", a.global_position.y - WATER])

	# a shoal a hand over the water, a metre wide, and a bank behind it: 1.4 m can be climbed from there, 1.9 m cannot
	for high: float in [1.4, 1.9]:
		x += 20.0
		_swim.water_query = func(p: Vector3) -> float: return WATER if p.y < WATER and p.x < x - 1.0 else -INF
		_pond(x, 0.1 + high)
		_box(Vector3(x - 1.0, 0, -4), Vector3(x, WATER + 0.1, 4))
		await physics_frame
		var a := _man(x, 0.0, WATER - 1.07, 3.0)
		await _go_on(a, 8.0)
		_ok("CO10", _stands(a, WATER + 0.1 + high) == (high < 1.5), "from a shoal, a bank %.1f m over it: stands at %.2f over the water" % [high, a.global_position.y - WATER])

	x += 20.0
	_swim.water_query = func(p: Vector3) -> float: return WATER if p.y < WATER and p.x < x else -INF
	_pond(x, 0.5)
	await physics_frame
	var wet := _man(x, 0.0)
	var dry_man := _man(x, 0.0, WATER + 0.5, -4.0)
	for m: RigActor in [wet, dry_man]:
		m.weapon = WeaponMeshFactory.build_item("", "arming_sword", "steel")
		m.rig.hold(&"weapon_r", m.weapon)
	await _go(wet, 6.0)
	var off: Array[float] = [0.0, 0.0]
	for i in 480:
		for m: RigActor in [wet, dry_man]:
			m.move_dir = Vector3.ZERO
			m.face_yaw = PI * 0.5
			m.tick(DT)
		await physics_frame
		for k in 2:
			var b: StringName = [&"hand_l", &"hand_r"][k]
			var here: Array[Vector3] = []
			for m: RigActor in [wet, dry_man]:
				here.append(m.global_transform.affine_inverse() * (m.rig.bones[b] as Node3D).global_position)
			if i > 180:
				off[k] = maxf(off[k], here[0].distance_to(here[1]))
	_ok("CO11", _stands(wet, WATER + 0.5) and off[0] < 0.08 and off[1] < 0.08 and not wet.rig.stowed and not dry_man.rig.stowed,
		"three seconds after: the left hand %.3f m and the right %.3f m from where a dry man's is, the weapon %s" % [off[0], off[1], "put away" if wet.rig.stowed else "in his hand"])

	x += 20.0
	_swim.water_query = func(p: Vector3) -> float: return WATER if p.y < WATER and p.x < x else -INF
	_pond(x, 0.5)
	await physics_frame
	TickSmooth.on = true
	var bearer := _man(x, 0.0, WATER - 1.07, 3.0)
	bearer.weapon = WeaponMeshFactory.build_item("", "arming_sword", "steel")
	bearer.rig.hold(&"weapon_r", bearer.weapon)
	TickSmooth.ask(bearer)
	var seen: TickSmooth.Body = TickSmooth._me._bodies[bearer.get_instance_id()]
	TickSmooth._me._put(seen)
	var before := seen.list.duplicate()
	var astray := 0
	var hung := 0
	for i in 120:
		bearer.move_dir = Vector3.ZERO
		bearer.tick(DT)
		await physics_frame
		TickSmooth._me._put(seen)
		astray += _astray(bearer, seen.list)
		hung += 1 if bearer.rig.stowed else 0
	_ok("CO12", hung > 60 and astray == 0, "put away for %d of 120 frames, drawn on another bone than it hangs on in %d" % [hung, astray])
	_ok("CO12", _astray(bearer, before) > 0, "planted, by the list of before he swam: %d things on the wrong bone" % _astray(bearer, before))
	TickSmooth.on = false

	x += 20.0
	_swim.water_query = func(p: Vector3) -> float: return WATER if p.y < WATER and p.x < x else -INF
	_pond(x, 0.5)
	await physics_frame
	var p := _man(x, 0.0)
	p.climb_out = false
	await _go(p, 6.0)
	_ok("CO9", p.in_water, "planted, without the rule: still in the water")

	print("CLIMB OUT: %d checks, %d failed" % [_n, _fails])
	quit(_fails)
