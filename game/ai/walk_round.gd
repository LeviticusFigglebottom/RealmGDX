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
const TURNS := 6                   # so many times at most somebody lets another go first with a dear search (below)
const OUT_MPS := 3.0               # somebody caught inside when a thing is put up comes out at this pace

static var rock_fn := Callable()                 # op_lint: static ok, main thread only; (x, z) -> bool: rock stands over the ground (RegionPager.rock_at)
static var country_fn := Callable()              # op_lint: static ok, main thread only; (Rect2) -> [[centre, half x, half z, axis x, axis z], ..]: the houses of the country's places there (RegionSites.houses_in)
static var _places: Dictionary = {}              # op_lint: static ok, main thread only; a square of the country -> the TownNav of its houses, null where there is none
static var on := true                            # tests: false = as it was, straight through
static var _standing: Dictionary = {}            # op_lint: static ok, body instance id -> [centre, half x, half z, axis x, axis z]; main thread only: a body comes into the tree and leaves it there (a worker reaches the name alone)
static var _doors: Dictionary = {}               # op_lint: static ok, body instance id -> the ground before its way in; as _standing
static var _version := 0                         # op_lint: static ok, as _standing
static var _town: WeakRef = null                 # the walked town's TownNav, once there is one
static var _bare: TownNav = null                 # the register alone, where there is no town
static var _seen: Dictionary = {}                # nav instance id -> the version it holds
static var turns := true                         # tests: false = all search in the same frame, as it was
static var own_frame := -1                       # tests that tick many frames in one of the engine's: the frame it is now
static var _dear_at := -1                        # op_lint: static ok, the frame of the last dear search; main thread only

var path := PackedVector2Array()
var bent := false                  # the last step was turned from its straight way
var hands := true                  # false: a beast, which opens no door and climbs no fence (lane DG, HandBars)
var up_at := Vector2.INF            # where his quarry stands on a thing low enough to climb: near it, it is no wall to him (whoever walks him sets it)
var through := Vector2.INF          # the middle of a house he is going in or out of by its open door (DoorWay): no block to him now
var _over := false                 # the way they are on leads over a fence, or up out of a pit
var _wait := 0.0
var _late := 0                     # how often they have let another go first with a search
var _goal := Vector2.INF


# ------------------------------------------------------------------ what stands where

## `rect`: the footprint in the body's own frame (metres). Called when the body comes into the tree.
## `way_in`: it has one, in the middle of its front (+z): whoever hunts somebody inside goes there (door_of).
static func stand(b: Node3D, rect: Rect2, way_in := false) -> void:
	var xf := b.global_transform
	var c := xf * Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	_standing[b.get_instance_id()] = [Vector2(c.x, c.z), rect.size.x * 0.5, rect.size.y * 0.5,
		Vector2(xf.basis.x.x, xf.basis.x.z), Vector2(xf.basis.z.x, xf.basis.z.z)]
	if way_in:
		var m := xf * Vector3(0.0, 0.0, rect.end.y + TownNav.INFLATE_M + 0.02)
		_doors[b.get_instance_id()] = Vector2(m.x, m.z)
	_version += 1


static func gone(id: int) -> void:
	_doors.erase(id)
	if _standing.erase(id):
		_version += 1


static func town(nav: TownNav) -> void:
	_town = weakref(nav)


## The route finder that knows houses and props alike. Its corners are asked a little at a time (AiDirector each frame,
## and here); until all are, the props alone: a wall one cannot yet find a way round must not stop anybody.
## `at`: where the walker is. Out in the country it is the props alone too: the town's finder knows only those about the town.
static func nav(at := Vector2.INF) -> TownNav:
	var n: TownNav = _town.get_ref() as TownNav if _town != null else null
	if n != null:
		sync(n)
		if (at == Vector2.INF or n.is_home(at)) and (n.is_warm() or not n.warm(WARM_US)):
			return n
	var c := _country(at)
	if c != null and (c.is_warm() or not c.warm(WARM_US)):
		return c
	if _bare == null:
		_bare = TownNav.new()
	sync(_bare)
	return _bare


const SQUARE_M := 48.0              # the country's houses are taken a square at a time, when somebody walks there ...
const SQUARE_MORE_M := 40.0         # ... with those so far round it
const SQUARES := 24                 # and so many squares are kept

## The finder of the country's houses about `at`, or null. Any town of any world: the home town's own finder knows its houses alone.
static func _country(at: Vector2) -> TownNav:
	if not at.is_finite() or not country_fn.is_valid() or not on:
		return null
	var k := Vector2i((at / SQUARE_M).floor())
	if not _places.has(k):
		if _places.size() >= SQUARES:
			_places.erase(_places.keys()[0])
		var n: TownNav = null
		for h: Array in country_fn.call(Rect2(Vector2(k) * SQUARE_M, Vector2.ONE * SQUARE_M).grow(SQUARE_MORE_M)):
			if n == null:
				n = TownNav.new()
			n.add_box(h[0], h[1], h[2], h[3], h[4])
		_places[k] = n
	var got: TownNav = _places[k]
	if got != null:
		sync(got)
	return got


## Another country (RegionPager.setup): what was known of the last one's houses goes.
static func country(houses: Callable) -> void:
	country_fn = houses
	_places.clear()


## Where the houses stand at `at`, asked also while the corners of the town are still being looked through: a way is found only with those,
## but a wall is a wall before that (a man walked into the tower's side while the town was not warm, 1 January).
static func walls(at: Vector2) -> TownNav:
	var n: TownNav = _town.get_ref() as TownNav if _town != null else null
	if n != null:
		sync(n)
		if n.is_home(at):
			return n
	var c := _country(at)
	return c if c != null else nav(at)


## Gives `n` the register as it is now. True when that changed something.
static func sync(n: TownNav) -> bool:
	var id := n.get_instance_id()
	var v := _version if on else -1
	if int(_seen.get(id, 0)) == v:
		return false
	if _seen.size() > SQUARES * 2:
		_seen.clear()
	_seen[id] = v
	return n.set_props(_standing.values() if on else [])


## The ground before the way in of the tent (or mound) that `p` is inside of, or INF: where a hunter waits for him.
static func door_of(p: Vector2) -> Vector2:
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
	var n := nav(p)
	for _i in 3:
		var i := n.box_index_at(p, BODY_M)
		if not on or i < 0:
			break
		p = n.exit_point(i, p)
	return HandBars.outside(p) if on else p


## `p`, or a place near it that is clear of what stands there and of `taken` (each further than `apart` off): nobody is
## sent to where somebody else already stands.
static func room(p: Vector2, taken: Array[Vector2], apart: float) -> Vector2:
	var q := outside(p)
	if q.distance_to(p) < 0.01:
		return p
	var best := q
	for k in 25:
		var c := q if k == 0 else q + Vector2.from_angle(float(k) * 2.4) * (0.45 * sqrt(float(k)))
		var free := nav(c).box_index_at(c, BODY_M) < 0 and not HandBars.barred(c)
		for t: Vector2 in taken:
			free = free and t.distance_to(c) >= apart
		if free:
			best = c
			break
	return best


## Which way a way in looks (from door_of).
static func facing_out(door: Vector2) -> Vector2:
	for id: int in _doors:
		if (_doors[id] as Vector2).distance_to(door) < 0.01:
			return ((_standing[id] as Array)[4] as Vector2).normalized()
	return Vector2(0, 1)


static func outside3(p: Vector3) -> Vector3:
	var q := outside(Vector2(p.x, p.z))
	return Vector3(q.x, p.y, q.y)


## The middle of the thing that stands under `p` (no house, and none with a way in), or INF.
static func thing_at(p: Vector2) -> Vector2:
	for id: int in _standing:
		var s: Array = _standing[id]
		var d := p - (s[0] as Vector2)
		if absf(d.dot((s[3] as Vector2).normalized())) < float(s[1]) and absf(d.dot((s[4] as Vector2).normalized())) < float(s[2]) and not _doors.has(id):
			return s[0]
	return Vector2.INF


# ------------------------------------------------------------------ a walker

const UP_NEAR_M := 4.0              # so near him the thing he stands on is no wall

## The walker's own register entry in a record that has one (a fighter's or a member's dictionary).
static func of(rec: Dictionary, with_hands := true) -> WalkRound:
	var w: Variant = rec.get("walk_round")
	if w == null:
		w = WalkRound.new()
		(w as WalkRound).hands = with_hands
		rec["walk_round"] = w
	return w as WalkRound


## Where to walk toward now, on the way from `from` to `goal`: the goal itself while nothing is between.
func aim(from: Vector2, goal: Vector2, dt: float) -> Vector2:
	bent = false
	if not on or _nothing():
		return goal
	var n := nav(from)
	_wait -= dt
	if _wait <= 0.0 or (_goal != Vector2.INF and _goal.distance_to(goal) > 1.5):
		var to := door_of(goal)
		if to == Vector2.INF:
			to = outside(goal)
		var made := HandBars.crosses(from, to, hands) or HandBars.barred(from, hands)
		if not (made and (_lets_another_first() or _makes_ready(from, to))):
			_wait = LOOK_S
			_late = 0
			_goal = goal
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


## A way through a hamlet costs a millisecond and more, and a band that comes together looks for it together: one such
## search a frame. Whoever waits walks on along the way he has, or straight on (no wall lets him in),
## and nobody waits more than TURNS times.
func _lets_another_first() -> bool:
	var now := own_frame if own_frame >= 0 else Engine.get_process_frames()
	if turns and _dear_at == now and _late < TURNS:
		_late += 1
		return true
	_dear_at = now
	return false


## The grid of that ground made anew is work for a frame by itself: the way is looked for in the next one.
func _makes_ready(from: Vector2, to: Vector2) -> bool:
	if not turns or _late >= TURNS or not HandBars.made_ready(from, to, hands):
		return false
	_late += 1
	return true


## Whether the way they found leads over a fence or a pit's side (there was no other).
func _climbs(from: Vector2) -> bool:
	var p := from
	for q: Vector2 in path:
		if HandBars.crosses(p, q, hands):
			return true
		p = q
	return false


## One step from `from` to `to` (world, y left as given), bent round what stands there. `goal`: where they are bound, if
## that is where the step leads; a step that leads elsewhere (a side step, a flight) is bent by what is just ahead.
func next(from: Vector3, to: Vector3, dt: float, goal := Vector3.INF) -> Vector3:
	bent = false
	if not on:
		return to
	var climbs := through != Vector2.INF or (up_at != Vector2.INF and up_at.distance_to(Vector2(from.x, from.z)) < UP_NEAR_M)
	if rock_fn.is_valid() and not climbs:
		var past := by_rock(Vector2(from.x, from.z), Vector2(to.x, to.z))
		if past != Vector2(to.x, to.z):
			bent = true
			return Vector3(past.x, to.y, past.y)
	if _nothing():
		return to
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var d := b - a
	var len := d.length()
	if len > 1.5:                             # set down elsewhere, not walked
		b = outside(b)
		return Vector3(b.x, to.y, b.y)
	if len > 1e-5 and not climbs:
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


const ROCK_AHEAD_M := 0.8                  # a walker looks so far ahead for a wall of rock ...
const ROCK_TURNS: Array[float] = [0.6, -0.6, 1.2, -1.2, 1.7, -1.7]      # ... and turns off so far


## Where a step from `a` to `b` ends beside the country's rock: along it, on the side that leads on; `a` where none is open. Whom rock stands
## round already is let out.
static func by_rock(a: Vector2, b: Vector2) -> Vector2:
	if not rock_fn.is_valid() or a == b or a.distance_to(b) > 1.5 or not _rock_on(a, b - a) or bool(rock_fn.call(a.x, a.y)):
		return b
	for off: float in ROCK_TURNS:
		var side := (b - a).rotated(off)
		if not _rock_on(a, side):
			return a + side
	return a


## Rock where `step` leads from `p`, or a little beyond, for a body half a metre broad.
static func _rock_on(p: Vector2, step: Vector2) -> bool:
	var d := step.normalized() * ROCK_AHEAD_M
	var side := d.orthogonal() * 0.35
	for q: Vector2 in [p + step, p + d * 0.5, p + d, p + step + side, p + step - side]:
		if bool(rock_fn.call(q.x, q.y)):
			return true
	return false


## Nobody ends a step inside a box: along its side if the step led in, out of it if they already were.
func _clear_of(a: Vector2, b: Vector2, dt: float) -> Vector2:
	return HandBars.slide(a, _clear_of_boxes(a, b, dt), dt, hands, _over)


func _clear_of_boxes(a: Vector2, b: Vector2, dt: float) -> Vector2:
	var n := walls(a)
	var but := thing_at(up_at) if up_at != Vector2.INF and up_at.distance_to(a) < UP_NEAR_M else Vector2.INF
	if through != Vector2.INF:
		but = through
	for _i in 3:
		var i := n.box_index_at(b, BODY_M, but)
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
	return a if n.box_index_at(b, BODY_M, but) >= 0 else b


static func _nothing() -> bool:
	return _standing.is_empty() and (_town == null or _town.get_ref() == null) and HandBars.nothing()
