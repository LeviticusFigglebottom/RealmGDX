extends PlaceMoment
## The upward falls: ballast (MOMENTS_4.md 18). With four stones in his arms he stands on the floor of the pool; with each that he lets go he
## rises a stage and hangs there, up to under the isle. On one of the stages, on one side, is what he wants: at that height, and looking at it,
## he can reach it. Stones float up past him the whole time; one that he looks at he can catch, and sinks a stage. With what he came for he is
## let down slowly.
## What bears him is `Lift`, by RigActor.carrier. It hangs under the valley and not under this moment, so that it outlives it: whatever takes
## the moment away (a load, a fight, a body grown anew) it lets him down to the bank, never drops him, and goes. A save made up there puts him on
## the bank (RigActor.stand_place asks it).
## Kept: `met`, `got` (he has it: he owes an answer).

const Body := preload("res://world/pois/bodies/sk/inverted_waterfall.gd")
const K := preload("res://world/pois/bodies/sk/shapes.gd")
const FULL := 4
const OUT_M := 1.9                        # so far from the pool's middle he hangs
const IN_AT := 0.87                       # he goes in from the side, so far round from the front: before it lies the place's own spot
const ARM_M := 1.45                       # ... and so far from him what he wants
const RISE_MPS := 1.1

var stones := FULL
var _seat: Lift = null
var _aloft := false                       # (a stage without a body of flesh has no Lift)
var _y := 0.0                             # his feet over the pool's floor
var _base := Vector3.ZERO
var _stage_m := 1.4
var _high := 9.0
var _pr := 3.4
var _side := 1.0
var _letting := false                     # he has it, or was struck: down he goes
var _struck := false
var _acted := -9.0                        # when he last let go or caught one
var _told := -1                           # the stage he was last told of
var _air := -99.0
var _hit: Variant = null
var _float := -1.0                        # since when a stone is passing (-1: none)
var _next := 0.0                          # when the next one comes
var _float_a := 0.0
var _missed := 0


## What bears him: his body is handed to it every physics step.
class Lift extends Node:
	var at := Vector3.ZERO
	var turn := 0.0
	var home := Vector3.ZERO              # dry ground beside the pool
	var owner_node: Node = null           # the moment's; when that is gone he is let down
	var rider: Node3D = null
	var alone := false
	var _put := Vector3.INF

	func carry(a: Node3D, dt: float) -> void:
		if _put.is_finite() and a.global_position.distance_to(_put) > 1.5:      # somebody has set him down elsewhere: a load, a way through the land
			let_go()
			return
		if not alone and (not is_instance_valid(owner_node) or owner_node.is_queued_for_deletion() or a is RigActor and ((a as RigActor).is_down() or (a as RigActor).dead)):
			alone = true
		if alone:
			at = at.move_toward(home, dt * 2.6)
		a.global_transform = Transform3D(Basis(Vector3.UP, turn), at)
		_put = at
		if a is CharacterBody3D:
			(a as CharacterBody3D).velocity = Vector3.ZERO
		if alone and at.distance_to(home) < 0.02:
			let_go()

	func let_go() -> void:
		if is_instance_valid(rider) and rider is RigActor and (rider as RigActor).carrier == self:
			(rider as RigActor).carrier = null
			(rider as RigActor).velocity = Vector3.ZERO
		queue_free()

	func _process(_dt: float) -> void:    # another body, or a horse, has him: nothing to bear
		if not is_instance_valid(rider) or rider is RigActor and (rider as RigActor).carrier != self:
			queue_free()

	func rider_pose(_pose: Dictionary) -> void:
		pass

	func stand_place() -> Vector3:
		return home


func ready() -> void:
	_leave()
	var spec: Dictionary = pm.pl.bodies.spec_for(id)
	var w := Body.measures(spec)
	_side = K.side(spec)
	_high = float(w["high"])
	_pr = float(w["pr"])
	_base = by_pool(OUT_M)
	_stage_m = (_high - 2.2 - 1.9) / float(FULL)
	stones = FULL
	_letting = false
	_struck = false
	_float = -1.0
	gone("float")
	gone("arms")
	var row := end_row()
	if ended() == 0:
		fine("pile", by_pool(_pr + 1.3, -0.24), yaw, 3.0, Vector2(0.8, 0.6), 0.8, func(c: PoiCanvas) -> void:
			for q in 9:
				_draw_stone(c, Vector3(-1.4 + 0.92 * float(q % 4) + 0.5 * float(q / 4), 0.34 + 0.62 * float(q / 4), 0.5 * sin(float(q) * 2.1)), q))
	else:
		var by := _base.lerp(at(0.0, 0.0), 0.45) + Vector3(0.0, 1.0, 0.0)
		fine("basket", by, yaw, 3.0, Vector2(0.45, 0.45), 0.8, func(c: PoiCanvas) -> void:
			for j in 9:
				c.ring("straw" if j % 3 != 2 else "bark", c.cx, c.cz, 7.4 + 0.25 * float(j), 5.8 + 0.25 * float(j), c.gy + j, c.gy + j)
			c.disc("straw", c.cx, c.cz, 7.0, c.gy, c.gy)
			for x: float in [-1.1, 1.1]:
				bar(c, "rope", Vector3(x, 1.0, 0.0), Vector3(0.0, 2.3, 0.0), 1))
		thing("rope", by + Vector3(0.0, 0.72, 0.0), yaw, Vector2(0.3, 0.3), _high - 3.6, func(c: PoiCanvas) -> void:
			bar(c, "rope", Vector3.ZERO, Vector3(0.0, _high - 3.8, 0.0), 1), false, roundi(_high * 10.0)).scale = Vector3(0.35, 1.0, 0.35)
	if ended() == 0 and num("got") == 0 or String(row.get("hangs", "")) != "":
		_hang(String(tale_row().get("prize", doc["prize"])))
	if ended() == 0 or String(row.get("stays", "")) != "":
		folk("teller", tale_row().get("who", doc["who"]), _who_at(), in_yaw() + 0.5 * _side, "idle_look", String(tale_row().get("holds", "")))
	if row.has("second"):                    # somebody who was not down here before
		folk("second", tale_row()["who_up"], _who_at() + Vector3(0.85, 0.0, 0.0).rotated(Vector3.UP, in_yaw()), in_yaw() + 0.5 * _side, "idle_look")


func _who_at() -> Vector3:
	return by_pool(_pr + 1.9, 0.4)


func bank() -> Vector3:
	return by_pool(_pr + 1.6)


## A point round the pool, so far from its middle and so far round from where he goes in.
func by_pool(r: float, more := 0.0) -> Vector3:
	return at(-sin(IN_AT + more) * r * _side, cos(IN_AT + more) * r)


func in_yaw() -> float:                   # the way he looks as he walks in
	return atan2(_mid().x - bank().x, _mid().z - bank().z)


func _mid() -> Vector3:
	return over(0.0, 0.0, 0.0)


# ------------------------------------------------------------------ what hangs there

func goal_stage() -> int:
	return int(rule("stage"))


## The way he has to look for it, out of the water: to one side, never right before him as he walks in.
func goal_yaw() -> float:
	var s := 1.0 if draw01("side", false) < 0.5 else -1.0
	return in_yaw() + s * (1.0 + 1.1 * draw01("turn", false))


func goal_at() -> Vector3:
	var a := goal_yaw()
	return _base + Vector3(sin(a) * ARM_M, float(goal_stage()) * _stage_m + 1.25, cos(a) * ARM_M)


## It hangs on a root of the isle's, that reaches down so far.
func _hang(what: String) -> void:
	var p := goal_at()
	var up := maxf(_high - 1.2 - (p.y - floor_y), 1.0)
	thing("root", p, goal_yaw() + PI, Vector2(0.7, 0.6) * 2.0, (up + 0.3) * 2.0, func(c: PoiCanvas) -> void:      # (twice as large, set down half)
		var from := Vector3(0.05, 0.5, -0.3)
		for q in 6:
			var t := float(q + 1) / 6.0
			var to := Vector3(0.05 + 0.16 * sin(t * 5.0), 0.5 + (up - 0.5) * t, -0.3 + 0.1 * sin(t * 7.0))
			bar(c, "bark", from * 2.0, to * 2.0, 2 + q / 2)
			if q % 2 == 1:
				lump(c, "leaf", to * 2.0 + Vector3(0.2, 0.0, 0.1), Vector3(0.4, 0.26, 0.4), 0.5)
			from = to
		bar(c, "bark", Vector3(0.05, 0.5, -0.3) * 2.0, Vector3(-0.28, 0.3, -0.12) * 2.0, 1)
		bar(c, "bark", Vector3(0.05, 0.5, -0.3) * 2.0, Vector3(0.3, 0.34, -0.1) * 2.0, 1), false, roundi(up * 8.0)).scale = Vector3.ONE * 0.5
	if what == "man":
		folk("up", tale_row()["who_up"], p - Vector3(0.0, 1.15, 0.0) - Vector3(sin(goal_yaw()), 0.0, cos(goal_yaw())) * -0.35, goal_yaw() + PI, "sit")
		thing("perch", p + Vector3(sin(goal_yaw()) * 0.45, -0.98, cos(goal_yaw()) * 0.45), goal_yaw() + PI, Vector2(0.9, 0.4) * 2.0, 0.8, func(c: PoiCanvas) -> void:
			bar(c, "bark", Vector3(-0.8, 0.1, 0.1) * 2.0, Vector3(0.1, 0.02, 0.0) * 2.0, 2)
			bar(c, "bark", Vector3(0.1, 0.02, 0.0) * 2.0, Vector3(0.8, 0.12, -0.1) * 2.0, 2)).scale = Vector3.ONE * 0.5
		return
	fine("prize", p, goal_yaw() + PI, 5.0, Vector2(0.34, 0.34), 0.6, func(c: PoiCanvas) -> void:
		_draw_prize(c, what))


func _draw_prize(c: PoiCanvas, what: String) -> void:      # five times as large as it is
	match what:
		"bottle":
			c.disc("glow", c.cx, c.cz, 4.0, c.gy, c.gy + 10)
			c.disc("glow", c.cx, c.cz, 3.0, c.gy + 11, c.gy + 11)
			c.disc("glow", c.cx, c.cz, 1.8, c.gy + 12, c.gy + 16)
			c.disc("bark", c.cx, c.cz, 1.6, c.gy + 17, c.gy + 18)
			box(c, "bone", Vector3(-0.25, 0.25, 0.48), Vector3(0.25, 1.05, 0.56))
			for y: float in [0.45, 0.65, 0.85]:
				box(c, "dark", Vector3(-0.18, y, 0.6), Vector3(0.18, y, 0.62))
		"hat":
			K.role(c, "grey", ["tombstone", "drystone"])
			c.disc("grey", c.cx, c.cz, 9.6, c.gy, c.gy)
			c.ring("grey", c.cx, c.cz, 10.6, 8.8, c.gy + 1, c.gy + 1)
			c.disc("grey", c.cx, c.cz, 5.6, c.gy + 1, c.gy + 8)
			c.disc("grey", c.cx, c.cz, 4.6, c.gy + 9, c.gy + 9)
			c.ring("dark", c.cx, c.cz, 6.1, 4.8, c.gy + 1, c.gy + 3)
			bar(c, "accent", Vector3(0.75, 0.3, 0.1), Vector3(1.05, 1.9, -0.4), 1)
			bar(c, "bone", Vector3(0.75, 0.3, 0.0), Vector3(1.0, 1.7, -0.6), 1)


# ------------------------------------------------------------------ the key

func stage() -> int:
	return FULL - stones


func settled() -> bool:
	return absf(_y - float(stage()) * _stage_m) < 0.3


## Does he look that way (flat, within `deg`)?
func _faces(a: float, deg: float) -> bool:
	var l := looks()
	return absf(angle_difference(atan2(l.x, l.y), a)) < deg_to_rad(deg)


func can_reach() -> bool:
	return _aloft and not _letting and settled() and stage() == goal_stage() and _faces(goal_yaw(), rule("look_deg"))


func float_at() -> Vector3:
	return _base + Vector3(sin(_float_a) * 1.15, _y + rule("float_mps") * (time - _float) - 0.9, cos(_float_a) * 1.15)


func can_catch() -> bool:
	if _float < 0.0 or stones >= FULL or _letting or time - _acted < 0.5:
		return false
	var h := float_at().y - _base.y - _y
	return h > 0.1 and h < 2.5 and _faces(_float_a, rule("look_deg"))


func spots() -> Array:
	if ended() != 0:
		return []
	if num("got") != 0 and not _aloft:
		return [{"key": "answer", "at": _who_at().lerp(bank(), 0.4), "reach": 2.2, "text": word("answer")}]
	if not _aloft:
		if num("met") == 0:
			return [{"key": "look", "at": _who_at().lerp(bank(), 0.4), "reach": 2.2, "text": word("look")}]
		return [{"key": "take", "at": by_pool(_pr + 1.1), "reach": 1.8, "text": word("take")}]
	var here := _base + Vector3(0.0, _y, 0.0)
	if _letting:
		return []
	if can_reach():
		return [{"key": "reach", "at": here, "text": word("reach")}]
	if can_catch():
		return [{"key": "catch", "at": here, "text": word("catch")}]
	if stones > 0 and time - _acted > 0.5:
		return [{"key": "drop", "at": here, "text": word("drop")}]
	return []


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"take":
			_go_in()
		"drop":
			stones -= 1
			_acted = time
			_carry_stones()
			cue("drop", _base + Vector3(0.0, _y, 0.0), -2.0)
		"catch":
			stones += 1
			_acted = time
			_float = -1.0
			_missed = 0
			_next = time + rule("every_s")
			gone("float")
			_carry_stones()
			cue("catch", _base + Vector3(0.0, _y, 0.0), -2.0)
			say("caught")
		"reach":
			put("got", 1)
			_letting = true
			gone("prize")
			no_folk("up")
			cue("got", goal_at(), 0.0)
			say("got")
		"answer":
			_ask()


func _ask() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(c: String) -> void:
	if num("got") != 0 and not _aloft and c in ["one", "other"]:
		end(c)


# ------------------------------------------------------------------ up and down

func _go_in() -> void:
	stones = FULL
	_y = 0.0
	_told = 0
	_aloft = true
	_letting = false
	_struck = false
	_acted = time
	_float = -1.0
	_next = time + 1.0
	_missed = 0
	var a := lv.get(&"player_actor") as Node3D
	if a is RigActor:
		_hit = (a as RigActor).last_hit
		_seat = Lift.new()
		_seat.name = "Lift"
		_seat.owner_node = node
		_seat.rider = a
		_seat.home = bank() + Vector3(0.0, 0.05, 0.0)
		_seat.at = _base + Vector3(0.0, 0.03, 0.0)
		_seat.turn = atan2(looks().x, looks().y)
		lv.add_child(_seat)
		(a as RigActor).carrier = _seat
	else:
		bear(_base - me())
	_carry_stones()
	cue("in", _base, 0.0)
	say("in")


## Off he gets: the Lift sets him on the bank and goes.
func _leave() -> void:
	if is_instance_valid(_seat):
		_seat.alone = true
	elif _aloft:
		bear(bank() + Vector3(0.0, 0.05, 0.0) - me())
	_seat = null
	_aloft = false
	_y = 0.0


func _carry_stones() -> void:
	gone("arms")
	if stones > 0:
		fine("arms", _arms_at(), 0.0, 3.0, Vector2(0.4, 0.4), 0.7, func(c: PoiCanvas) -> void:
			for q in stones:
				_draw_stone(c, Vector3(-0.42 + 0.84 * float(q % 2), 0.4 + 0.66 * float(q / 2), 0.0), q), stones)


## A grey stone out of the river, three times as large as it is: smooth, with a white band.
static func _draw_stone(c: PoiCanvas, p: Vector3, q: int) -> void:
	lump(c, "stone2" if q % 2 == 0 else "grey", p, Vector3(0.5, 0.36, 0.42), 0.0)
	lump(c, "bone", p + Vector3(0.12, 0.0, 0.0), Vector3(0.07, 0.38, 0.44), 0.0)


func _arms_at() -> Vector3:
	var l := looks()
	return _base + Vector3(l.x * 0.38, _y + 0.95, l.y * 0.38)


func near(dt: float, p: Vector3) -> void:
	if not _aloft:
		return
	var a := lv.get(&"player_actor") as Node3D
	if a is RigActor:
		if not is_instance_valid(_seat) or (a as RigActor).carrier != _seat or _seat.alone:      # struck down, or set down elsewhere
			_leave()
			again()
			return
		var walks := (a as RigActor).move_dir.length() > 0.3
		if walks and stage() == 0 and _y < 0.1 and not _letting and time - _acted > 0.8:
			_leave()
			again()
			say("out")
			return
		if walks and stage() > 0 and time - _air > 9.0:
			_air = time
			say("air")
		if not is_same(_hit, (a as RigActor).last_hit) and not _letting:
			_hit = (a as RigActor).last_hit
			_letting = true
			_struck = true
			say("struck")
	var want := 0.0 if _letting else float(stage()) * _stage_m
	_y = move_toward(_y, want, dt * RISE_MPS * (0.55 if absf(_y - want) < 0.25 else 1.0))
	var here := _base + Vector3(0.0, _y + 0.05 * sin(time * 1.6) * minf(_y, 1.0), 0.0)
	var l := looks()
	if is_instance_valid(_seat):
		_seat.at = here + Vector3(0.0, 0.03, 0.0)
		_seat.turn = atan2(l.x, l.y)
	else:
		bear(here - p)
	if has_thing("arms"):
		get_thing("arms").global_transform = Transform3D(Basis(Vector3.UP, atan2(l.x, l.y)).scaled(Vector3.ONE / 3.0), _arms_at())
	if _letting:
		if _y <= 0.02:
			var had := num("got") != 0
			_leave()
			again()
			if had:
				_ask()
		return
	if settled() and _told != stage():
		_told = stage()
		_where_he_is()
	_pass_by()


## What he sees at this height: the thing is over him, under him, or here.
func _where_he_is() -> void:
	if stage() == 0:
		say("four")
	elif stage() < goal_stage():
		say("low")
	elif stage() == goal_stage():
		say("here")
	elif stones == 0:
		say("empty")
	else:
		say("high")


## The stones that float up past him: now on the one side, now on the other, and if he sees none of them, right before his eyes.
func _pass_by() -> void:
	if stage() == 0:
		_float = -1.0
		gone("float")
		return
	if _float < 0.0:
		if time < _next:
			return
		_float = time
		var l := looks()
		_float_a = atan2(l.x, l.y) + ([0.75, -0.75][_missed % 2] as float if _missed < 2 else 0.0)
		fine("float", float_at(), 0.0, 3.0, Vector2(0.3, 0.3), 0.5, func(c: PoiCanvas) -> void:
			_draw_stone(c, Vector3(0.0, 0.6, 0.0), 0))
	var f := get_thing("float")
	f.global_position = float_at()
	f.rotation.y = time * 0.7
	if float_at().y - _base.y - _y > 3.4:
		_float = -1.0
		_missed += 1
		_next = time + rule("every_s")
		gone("float")
