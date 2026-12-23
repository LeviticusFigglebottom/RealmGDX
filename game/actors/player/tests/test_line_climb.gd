extends SceneTree
## A ladder and a rope under a body (ClimbLine, LineClimb, RigActor._line_step).
##   LC1  walking at a ladder he takes it, goes up it and stands on the floor at its top; in plate too, slower
##   LC2  a hand that holds stays on its rung, and holds rungs only
##   LC3  no limb jumps, no shoulder leaves its socket
##   LC4  from the floor above he goes over the edge, down it and walks away from its foot
##   LC5  jump lets go; a blow that staggers makes him fall; crouch slides
##   LC6  a rope costs wind; without wind he does not go up it
##   LC7  a rope cut over his head drops him, one cut below him keeps him; burning it parts it in its time; its state is kept
##   LC8  in the air beside it (a save loaded there) he has it again without a key
##   LC9  a floor closed over the ladder keeps him under it
##   LC11 the hero's own blade cuts it, a spell of fire beside it lights it
##   LC10 planted: without the rule he stands before the ladder
##   godot --headless --path game --script res://actors/player/tests/test_line_climb.gd

const DT := 1.0 / 60.0
const MOST_M := 0.10
const SOCKET := 0.0635

var _fails := 0
var _n := 0
var _root3: Node3D
var _swim: SwimController
var _ids := 7900
var _at := 0.0
var _slip := 0.0
var _off := 0.0
var _most := 0.0
var _what := ""


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _box(lo: Vector3, hi: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = hi - lo
	s.shape = x
	b.add_child(s)
	_root3.add_child(b)
	b.global_position = (lo + hi) * 0.5


## Ground, a wall `high` to the east with a floor on it, a ladder (or rope) up its face.
func _yard(high: float, kind := &"ladder") -> ClimbLine:
	_at += 30.0
	_box(Vector3(_at - 8, -1, -4), Vector3(_at + 6, 0, 4))
	_box(Vector3(_at, 0, -4), Vector3(_at + 6, high, 4))
	return ClimbLine.put(_root3, Vector3(_at - 0.06, 0, 0), Vector3(_at - 0.06, high, 0), Vector3(-1, 0, 0), kind)


func _man(at: Vector3, kg := 0.0) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, at, PI * 0.5, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.slot = _ids - 7900
	a.set_swim_controller(_swim)
	_swim.ensure_slot(a.slot)
	(_swim._states[a.slot] as Dictionary)["armour_mass_kg"] = kg
	return a


## `s` seconds with the stick at `dir`; ends when `until` is true.
func _go(a: RigActor, s: float, dir: Vector3, until := Callable()) -> float:
	var was := {}
	for i in int(s / DT + 0.5):
		a.move_dir = dir
		a.tick(DT)
		await physics_frame
		for b: StringName in [&"hand_l", &"hand_r", &"foot_l", &"foot_r", &"head"]:
			var p := (a.rig.bones[b] as Node3D).global_position
			if was.has(b) and a.on_line != null and p.distance_to(was[b] as Vector3) > _most:
				_most = p.distance_to(was[b] as Vector3)
				_what = "%s at %.2f m up" % [b, a.on_line.s]
			was[b] = p
		for b: StringName in [&"upper_arm_l", &"upper_arm_r"]:
			_slip = maxf(_slip, ((a.rig.bones[b] as Node3D).position - (a.rig.rest[b] as Vector3)).length())
		if a.on_line != null and a.on_line.t > 0.7:
			for side: StringName in [&"_l", &"_r"]:
				var turn := 0.5 if side == &"_l" else 0.0
				if a.on_line.lifted(turn) > 0.0:
					continue
				var h := a.on_line.line.of((a.rig.bones[StringName("hand" + side)] as Node3D).global_transform * Vector3(0, -2.0 / 16.0, 0))
				var k := h.x / a.on_line.line.rung
				if a.on_line.line.kind == &"ladder":
					_off = maxf(_off, maxf(absf(k - roundf(k)) * a.on_line.line.rung, absf(h.z - 0.03)))
		if until.is_valid() and bool(until.call()):
			return float(i) * DT
	return -1.0


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_swim = SwimController.new(func(_p: Vector3) -> float: return -INF)
	var east := Vector3(1, 0, 0)
	var took: Array[float] = []
	for kg: float in [0.0, 45.0]:
		_yard(3.0)
		var a := _man(Vector3(_at - 1.2, 0.02, 0), kg)
		var up := func() -> bool: return a.global_position.y > 2.98 and not a.climbing()
		took.append(await _go(a, 16.0, east, up))
		_ok("LC1", took[-1] > 0.0 and a.global_position.x > _at, "3 m, %.0f kg: on the floor above after %.1f s, at %.2f" % [kg, took[-1], a.global_position.y])
		if kg == 0.0:
			await _go(a, 0.4, Vector3.ZERO)
			var down := func() -> bool: return a.global_position.y < 0.05 and a.on_line == null and a.global_position.x < _at - 0.8
			var t := await _go(a, 14.0, -east, down)
			_ok("LC4", t > 0.0, "from above: over the edge, down, and off from its foot after %.1f s (y %.2f)" % [t, a.global_position.y])
		a.queue_free()
	_ok("LC1", took[1] > took[0] * 1.1, "plate is slower: %.1f and %.1f s" % [took[0], took[1]])
	_ok("LC2", _off < 0.03, "a holding hand is %.3f m from its rung at most" % _off)
	_ok("LC3", _most < MOST_M and _slip <= SOCKET, "the furthest in a tick %.3f m (%s), a shoulder %.3f m out" % [_most, _what, _slip])

	_yard(6.0)
	var b := _man(Vector3(_at - 1.0, 0.02, 0))
	await _go(b, 3.5, east)
	var high := b.global_position.y
	await _go(b, 0.6, Vector3.ZERO)
	_ok("LC5", b.on_line != null and high > 1.0 and absf(b.global_position.y - high) < 0.31, "he hangs there (his feet settle on the next rung) with the stick let go (%.2f, %.2f)" % [high, b.global_position.y])
	b.want_crouch = true
	await _go(b, 0.4, Vector3.ZERO)
	b.want_crouch = false
	_ok("LC5", b.global_position.y < high - 0.4, "crouch slides him down to %.2f" % b.global_position.y)
	await _go(b, 2.0, east)
	b.command(&"jump", {})
	await _go(b, 0.1, Vector3.ZERO)
	var free := b.on_line == null
	await _go(b, 1.2, Vector3.ZERO)
	_ok("LC5", free and b.global_position.y < 0.1, "jump lets go: he is at %.2f" % b.global_position.y)
	b.global_position = Vector3(_at - 1.0, 0.02, 0)
	await _go(b, 3.0, east)
	b.fsm.stagger(0.8)
	await _go(b, 1.4, Vector3.ZERO)
	_ok("LC5", b.on_line == null and b.global_position.y < 0.1, "a blow that staggers him brings him down (%.2f)" % b.global_position.y)
	b.global_position = Vector3(_at - 0.42, 2.0, 0)
	await _go(b, 0.3, Vector3.ZERO)
	_ok("LC8", b.on_line != null and b.global_position.y > 1.5, "set down beside it in the air he has it (%.2f)" % b.global_position.y)
	b.queue_free()

	var rope := _yard(6.0, &"rope")
	var c := _man(Vector3(_at - 1.0, 0.02, 0))
	var wind := c.vitals.stamina
	await _go(c, 5.0, east)
	_ok("LC6", c.on_line != null and c.vitals.stamina < wind - 6.0 and c.global_position.y > 1.2, "the rope: %.2f m up, wind %.0f to %.0f" % [c.global_position.y, wind, c.vitals.stamina])
	var at := c.global_position.y
	for i in 60:
		c.vitals.stamina = 0.0
		c.vitals.spend(1.0)
		await _go(c, DT, east)
	_ok("LC6", c.global_position.y < at + 0.05, "without wind he goes up no more: %.2f, then %.2f" % [at, c.global_position.y])
	var low := rope.cut(c.global_position.y - 0.3)
	await _go(c, 0.3, Vector3.ZERO)
	var stays := c.on_line != null
	rope.cut(c.global_position.y + 1.6)
	await _go(c, 1.5, Vector3.ZERO)
	_ok("LC7", low and stays and c.on_line == null and c.global_position.y < 0.1, "cut under him he stays (%s), cut over him he falls (%.2f)" % [stays, c.global_position.y])
	var lit := rope.burn(5.0)
	for i in int(ClimbLine.BURN_S / 0.1) + 2:
		rope._process(0.1)
	var kept := ClimbLine.put(_root3, Vector3(_at, 0, 40), Vector3(_at, 6, 40), Vector3(-1, 0, 0), &"rope")
	kept.put_state(rope.state())
	_ok("LC7", lit and not rope.burns() and absf(rope.hangs_from - 5.0) < 0.01 and absf(kept.hangs_from - 5.0) < 0.01, "burned through at %.2f m; kept: %.2f" % [rope.hangs_from, kept.hangs_from])
	c.queue_free()

	_yard(3.0)
	_box(Vector3(_at - 1.5, 3.0, -4), Vector3(_at + 6, 3.2, 4))
	var d := _man(Vector3(_at - 1.0, 0.02, 0))
	await _go(d, 7.0, east)
	_ok("LC9", d.global_position.y < 2.2 and d.global_position.y > 1.0, "a floor over it: he stops at %.2f" % d.global_position.y)
	d.queue_free()

	_yard(3.0)
	LineClimb.on = false
	var e := _man(Vector3(_at - 1.0, 0.02, 0))
	await _go(e, 3.0, east)
	LineClimb.on = true
	_ok("LC10", e.global_position.y < 0.2, "planted, without the rule he is at %.2f" % e.global_position.y)
	var hung := _yard(6.0, &"rope")
	var k := _man(Vector3(_at - 1.05, 0.02, 0))
	k.anim.ready = true
	await _go(k, 0.6, Vector3.ZERO)
	k.command(&"attack_press", {"dir": &"right"})
	k.command(&"attack_release", {})
	await _go(k, 0.9, Vector3.ZERO)
	_ok("LC11", hung.hangs_from > 0.4 and hung.hangs_from < 2.2, "a cut across it parts it at %.2f m" % hung.hangs_from)
	k.queue_free()
	hung = _yard(6.0, &"rope")
	var took_fire := ClimbLine.fire_at(self, hung.at(3.0, 0.3), 0.6)
	var far := ClimbLine.fire_at(self, hung.at(3.0, 2.0), 0.6)
	_ok("LC11", took_fire == 1 and far == 0 and hung.burns(), "fire beside it lights it, fire 2 m off does not")
	print("LINE CLIMB: %s (%d of %d)" % ["PASS" if _fails == 0 else "FAIL", _n - _fails, _n])
	quit(_fails)
