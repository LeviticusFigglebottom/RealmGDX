class_name WalkRound
extends RefCounted
## Whoever walks without physics goes round what stands in the way, as the player must (lane prod-motion): the war band,
## the encounters' fighters, wolves and deer, and through the town's own TownNav the residents and the watch in pursuit.
## Every PropSolids body tells this register where it stands while it is in the tree; the town's route finder takes the
## register's boxes in beside its houses (sync). For a walker a tent or a lock-up is one block: they go round, not in.
##
## One of these per walker: `next()` bends one step of theirs. It costs a few comparisons while the way is clear.

const BODY_M := 0.38               # a walker's middle never comes nearer to a box than this
const AHEAD_M := 2.5               # how far on the way is looked at when no goal is known
const LOOK_S := 0.2                # the way is looked at again this often
const WARM_US := 60
const OUT_MPS := 3.0               # somebody caught inside when a thing is put up comes out at this pace

static var on := true                            # tests: false = as it was, straight through
static var _standing: Dictionary = {}            # op_lint: static ok, body instance id -> [centre, half x, half z, axis x, axis z]; main thread only: a body comes into the tree and leaves it there (a worker reaches the name alone)
static var _doors: Dictionary = {}               # op_lint: static ok, body instance id -> the ground before its way in; as _standing
static var _version := 0                         # op_lint: static ok, as _standing
static var _town: WeakRef = null                 # the walked town's TownNav, once there is one
static var _bare: TownNav = null                 # the register alone, where there is no town
static var _seen: Dictionary = {}                # nav instance id -> the version it holds

var path := PackedVector2Array()
var bent := false                  # the last step was turned from its straight way
var hands := true                  # false: a beast, which opens no door and climbs no fence (lane DG, HandBars)
var _over := false                 # the way they are on leads over a fence, or up out of a pit
var _wait := 0.0
var _goal := Vector2.INF


# ------------------------------------------------------------------ what stands where

## `rect`: the footprint in the body's own frame (metres). Called when the body comes into the tree.
## `way_in`: it has one, in the middle of its front (+z): whoever hunts somebody inside goes there (door_of).
static func stand(b: Node3D, rect: Rect2, way_in := false) -> void:
	var _qt := ValleyLife.QB()
	stand_q32(b, rect, way_in)
	ValleyLife.QE("walk_round.stand", _qt)


static func stand_q32(b: Node3D, rect: Rect2, way_in := false) -> void:
	var xf := b.global_transform
	var c := xf * Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	_standing[b.get_instance_id()] = [Vector2(c.x, c.z), rect.size.x * 0.5, rect.size.y * 0.5,
		Vector2(xf.basis.x.x, xf.basis.x.z), Vector2(xf.basis.z.x, xf.basis.z.z)]
	if way_in:
		var m := xf * Vector3(0.0, 0.0, rect.end.y + TownNav.INFLATE_M + 0.02)
		_doors[b.get_instance_id()] = Vector2(m.x, m.z)
	_version += 1


static func gone(id: int) -> void:
	var _qt := ValleyLife.QB()
	gone_q32(id)
	ValleyLife.QE("walk_round.gone", _qt)


static func gone_q32(id: int) -> void:
	_doors.erase(id)
	if _standing.erase(id):
		_version += 1


static func town(nav: TownNav) -> void:
	var _qt := ValleyLife.QB()
	town_q32(nav)
	ValleyLife.QE("walk_round.town", _qt)


static func town_q32(nav: TownNav) -> void:
	_town = weakref(nav)


## The route finder that knows houses and props alike. Its corners are asked a little at a time (AiDirector each frame,
## and here); until all are, the props alone: a wall one cannot yet find a way round must not stop anybody.
static func nav() -> TownNav:
	var _qt := ValleyLife.QB()
	var _qr: TownNav = nav_q32()
	ValleyLife.QE("walk_round.nav", _qt)
	return _qr


static func nav_q32() -> TownNav:
	var n: TownNav = _town.get_ref() as TownNav if _town != null else null
	if n != null:
		sync(n)
		if n.is_warm() or not n.warm(WARM_US):
			return n
	if _bare == null:
		_bare = TownNav.new()
	sync(_bare)
	return _bare


## Gives `n` the register as it is now. True when that changed something.
static func sync(n: TownNav) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = sync_q32(n)
	ValleyLife.QE("walk_round.sync", _qt)
	return _qr


static func sync_q32(n: TownNav) -> bool:
	var id := n.get_instance_id()
	var v := _version if on else -1
	if int(_seen.get(id, 0)) == v:
		return false
	if _seen.size() > 8:
		_seen.clear()
	_seen[id] = v
	n.set_props(_standing.values() if on else [])
	return true


## The ground before the way in of the tent (or mound) that `p` is inside of, or INF: where a hunter waits for him.
static func door_of(p: Vector2) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = door_of_q32(p)
	ValleyLife.QE("walk_round.door_of", _qt)
	return _qr


static func door_of_q32(p: Vector2) -> Vector2:
	if not on:
		return Vector2.INF
	for id: int in _doors:
		var s: Array = _standing[id]
		var d := p - (s[0] as Vector2)
		if absf(d.dot((s[3] as Vector2).normalized())) < float(s[1]) and absf(d.dot((s[4] as Vector2).normalized())) < float(s[2]) + 0.1:
			return _doors[id]
	return Vector2.INF


## `p`, or the nearest place clear of whatever stands there: where somebody is told to stand.
static func outside(p: Vector2) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = outside_q32(p)
	ValleyLife.QE("walk_round.outside", _qt)
	return _qr


static func outside_q32(p: Vector2) -> Vector2:
	var n := nav()
	for _i in 3:
		var i := n.box_index_at(p, BODY_M)
		if not on or i < 0:
			break
		p = n.exit_point(i, p)
	return HandBars.outside(p) if on else p


## `p`, or a place near it that is clear of what stands there and of `taken` (each further than `apart` off): nobody is
## sent to where somebody else already stands.
static func room(p: Vector2, taken: Array[Vector2], apart: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = room_q32(p, taken, apart)
	ValleyLife.QE("walk_round.room", _qt)
	return _qr


static func room_q32(p: Vector2, taken: Array[Vector2], apart: float) -> Vector2:
	var q := outside(p)
	if q.distance_to(p) < 0.01:
		return p
	var best := q
	for k in 25:
		var c := q if k == 0 else q + Vector2.from_angle(float(k) * 2.4) * (0.45 * sqrt(float(k)))
		var free := nav().box_index_at(c, BODY_M) < 0 and not HandBars.barred(c)
		for t: Vector2 in taken:
			free = free and t.distance_to(c) >= apart
		if free:
			best = c
			break
	return best


## Which way a way in looks (from door_of).
static func facing_out(door: Vector2) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = facing_out_q32(door)
	ValleyLife.QE("walk_round.facing_out", _qt)
	return _qr


static func facing_out_q32(door: Vector2) -> Vector2:
	for id: int in _doors:
		if (_doors[id] as Vector2).distance_to(door) < 0.01:
			return ((_standing[id] as Array)[4] as Vector2).normalized()
	return Vector2(0, 1)


static func outside3(p: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = outside3_q32(p)
	ValleyLife.QE("walk_round.outside3", _qt)
	return _qr


static func outside3_q32(p: Vector3) -> Vector3:
	var q := outside(Vector2(p.x, p.z))
	return Vector3(q.x, p.y, q.y)


# ------------------------------------------------------------------ a walker

## The walker's own register entry in a record that has one (a fighter's or a member's dictionary).
static func of(rec: Dictionary, with_hands := true) -> WalkRound:
	var _qt := ValleyLife.QB()
	var _qr: WalkRound = of_q32(rec, with_hands)
	ValleyLife.QE("walk_round.of", _qt)
	return _qr


static func of_q32(rec: Dictionary, with_hands := true) -> WalkRound:
	var w: Variant = rec.get("walk_round")
	if w == null:
		w = WalkRound.new()
		(w as WalkRound).hands = with_hands
		rec["walk_round"] = w
	return w as WalkRound


## Where to walk toward now, on the way from `from` to `goal`: the goal itself while nothing is between.
func aim(from: Vector2, goal: Vector2, dt: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = aim_q32(from, goal, dt)
	ValleyLife.QE("walk_round.aim", _qt)
	return _qr


func aim_q32(from: Vector2, goal: Vector2, dt: float) -> Vector2:
	bent = false
	if not on or _nothing():
		return goal
	var n := nav()
	_wait -= dt
	if _wait <= 0.0 or (_goal != Vector2.INF and _goal.distance_to(goal) > 1.5):
		_wait = LOOK_S
		_goal = goal
		var to := door_of(goal)
		if to == Vector2.INF:
			to = outside(goal)
		var made := HandBars.crosses(from, to, hands) or HandBars.barred(from, hands)
		if n.box_index_at(from, BODY_M) < 0 and n.is_clear(from, to) and to.distance_to(goal) < 0.01 and not made:
			path.clear()
			_over = false
		else:
			path = n.find_path(from, to, hands)
			_over = made and _climbs(from)
			if made:
				_wait = LOOK_S * 4.0          # a way through a hamlet is dearer than one round a tent
	while path.size() > 1 and from.distance_to(path[0]) < 0.3:
		path.remove_at(0)
	if path.is_empty():
		return goal
	bent = path.size() > 1 or path[0].distance_to(goal) > 0.01
	return path[0]


## Whether the way they found leads over a fence or a pit's side (there was no other).
func _climbs(from: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _climbs_q32(from)
	ValleyLife.QE("walk_round._climbs", _qt)
	return _qr


func _climbs_q32(from: Vector2) -> bool:
	var p := from
	for q: Vector2 in path:
		if HandBars.crosses(p, q, hands):
			return true
		p = q
	return false


## One step from `from` to `to` (world, y left as given), bent round what stands there. `goal`: where they are bound, if
## that is where the step leads; a step that leads elsewhere (a side step, a flight) is bent by what is just ahead.
func next(from: Vector3, to: Vector3, dt: float, goal := Vector3.INF) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = next_q32(from, to, dt, goal)
	ValleyLife.QE("walk_round.next", _qt)
	return _qr


func next_q32(from: Vector3, to: Vector3, dt: float, goal := Vector3.INF) -> Vector3:
	bent = false
	if not on or _nothing():
		return to
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var d := b - a
	var len := d.length()
	if len > 1.5:                             # set down elsewhere, not walked
		b = outside(b)
		return Vector3(b.x, to.y, b.y)
	if len > 1e-5:
		var g := a + d / len * AHEAD_M
		if goal != Vector3.INF:
			var gl := Vector2(goal.x, goal.z)
			if (gl - a).length() > 0.05 and (gl - a).normalized().dot(d / len) > 0.7:
				g = gl
		var way := aim(a, g, dt) - a
		if bent and way.length() > 0.01:
			b = a + way.normalized() * len
	b = _clear_of(a, b, dt)
	if hands and b != a and HandBars.about(b):
		HandBars.knock(b, (b - a).normalized())
	return Vector3(b.x, to.y, b.y)


## Nobody ends a step inside a box: along its side if the step led in, out of it if they already were.
func _clear_of(a: Vector2, b: Vector2, dt: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _clear_of_q32(a, b, dt)
	ValleyLife.QE("walk_round._clear_of", _qt)
	return _qr


func _clear_of_q32(a: Vector2, b: Vector2, dt: float) -> Vector2:
	return HandBars.slide(a, _clear_of_boxes(a, b, dt), dt, hands, _over)


func _clear_of_boxes(a: Vector2, b: Vector2, dt: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _clear_of_boxes_q32(a, b, dt)
	ValleyLife.QE("walk_round._clear_of_boxes", _qt)
	return _qr


func _clear_of_boxes_q32(a: Vector2, b: Vector2, dt: float) -> Vector2:
	var n := nav()
	for _i in 3:
		var i := n.box_index_at(b, BODY_M)
		if i < 0:
			return b
		var box: Dictionary = n.boxes[i]
		var l := TownNav._local(box, b)
		var was := TownNav._local(box, a)
		var hx := float(box["hx"]) + BODY_M + 0.002
		var hz := float(box["hz"]) + BODY_M + 0.002
		if absf(was.x) >= hx - 0.004:
			l.x = hx * signf(was.x)
		elif absf(was.y) >= hz - 0.004:
			l.y = hz * signf(was.y)
		elif hx - absf(was.x) < hz - absf(was.y):
			l = Vector2(move_toward(was.x, hx * (signf(was.x) if was.x != 0.0 else 1.0), OUT_MPS * dt), was.y)
			return (box["c"] as Vector2) + (box["ax"] as Vector2) * l.x + (box["az"] as Vector2) * l.y
		else:
			l = Vector2(was.x, move_toward(was.y, hz * (signf(was.y) if was.y != 0.0 else 1.0), OUT_MPS * dt))
			return (box["c"] as Vector2) + (box["ax"] as Vector2) * l.x + (box["az"] as Vector2) * l.y
		b = (box["c"] as Vector2) + (box["ax"] as Vector2) * l.x + (box["az"] as Vector2) * l.y
	return a if n.box_index_at(b, BODY_M) >= 0 else b


static func _nothing() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _nothing_q32()
	ValleyLife.QE("walk_round._nothing", _qt)
	return _qr


static func _nothing_q32() -> bool:
	return _standing.is_empty() and (_town == null or _town.get_ref() == null) and HandBars.nothing()
