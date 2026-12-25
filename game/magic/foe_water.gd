class_name FoeWater
extends RefCounted
## Cloud SK magic (docs/cloud/sk/reach/magic_river.md): what the encounters' foes make of water. They used to walk along
## the river's bed under it. Now one who hunts goes in as far as he can wade (walked.json ice.foes.wade_m) and no
## further: he looks for ice that leads across (RiverIce) or the stone bridge, and with neither he stands at the bank,
## and after give_up_s turns for home. One whose ice has gone is in the water: he strikes at nobody, makes for the bank
## he came from, and comes out of it wet and chilled (SpellField.dunk). One who only goes home or walks his rounds
## swims, at half his pace. Soldiers of a fought battle are left to their orders: they swim too.
##
## One of these per encounter host; on the record: in_water, bank (his last dry ground), fw_cut (how long cut off).

const LOOK_S := 0.4
const STEP_M := 1.0
const FLOAT_M := 1.05                  # how far a swimmer's feet hang under the water's face
const KEPT := 20000
const REACH_M := 3.0                   # an arm and a blade over the edge
const SHOOT_M := 22.0                  # an arrow or a spell over the water

var world: ValleyWorld
var on := true                         # tests: false = as it was, along the bed
var _depth: Dictionary = {}            # Vector2i -> open water's depth (m) with no ice on it, 0 on land


func _init(w: ValleyWorld) -> void:
	world = w


static func num(k: String, d: float) -> float:
	return float((RiverIce.rules().get("foes", {}) as Dictionary).get(k, d))


## The depth of open water over a square metre, 0 on land, on a deck and on ice.
func depth(x: float, z: float) -> float:
	var c := RiverIce.cell_of(x, z)
	if world.ice != null and world.ice.top_at(x, z) > -INF:
		return 0.0
	if _depth.has(c):
		return _depth[c]
	if _depth.size() > KEPT:
		_depth.clear()
	var m := RiverIce.mid(c)
	var y := world.query_water_y(Vector3(m.x, 0.0, m.y))
	var d := maxf(0.0, y - world.ground_y_at(m.x, m.y)) if is_finite(y) else 0.0
	_depth[c] = d
	return d


func deep(x: float, z: float) -> bool:
	return depth(x, z) > num("wade_m", 0.85)


## Whether one can walk straight from a to b (ground plan) without a swim.
func clear(a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / STEP_M))
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / float(n))
		if deep(p.x, p.y):
			return false
	return true


## Where to walk now to come from `a` to `b` dry: `b` itself, a place on the ice or the bridge, or INF, there is no way.
func way(a: Vector2, b: Vector2) -> Vector2:
	if clear(a, b):
		return b
	if world.ice != null:
		var over := _over_ice(a, b)
		if over != Vector2.INF:
			return over
	return _over_bridge(a, b)


## Over connected ice, metre by metre, from the first he can walk to, to the first the goal can be walked to from.
func _over_ice(a: Vector2, b: Vector2) -> Vector2:
	var ice := world.ice.cells()
	var left := ice.duplicate()
	var here := RiverIce.cell_of(a.x, a.y)
	while not left.is_empty():
		# the patch (all that hangs together) with its nearest metre to him
		var start := here
		if not left.has(here):
			var bd := INF
			for c: Vector2i in left:
				var d := RiverIce.mid(c).distance_squared_to(a)
				if d < bd:
					bd = d
					start = c
		var from := {start: start}
		var q: Array[Vector2i] = [start]
		var h := 0
		while h < q.size():
			var c := q[h]
			h += 1
			left.erase(c)
			for dz in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var n := Vector2i(c.x + dx, c.y + dz)
					if ice.has(n) and not from.has(n):
						from[n] = c
						q.append(n)
		if clear(a, RiverIce.mid(start)):
			q.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return RiverIce.mid(x).distance_squared_to(b) < RiverIce.mid(y).distance_squared_to(b))
			for c: Vector2i in q.slice(0, 6):
				if not clear(RiverIce.mid(c), b):
					continue
				var path: Array[Vector2i] = [c]
				while from[path[-1]] != path[-1]:
					path.append(from[path[-1]])
				for k: Vector2i in path:               # the furthest along it that he can walk straight to
					if clear(a, RiverIce.mid(k)):
						return b if k == c and a.distance_to(RiverIce.mid(c)) < 0.7 else RiverIce.mid(k)
	return Vector2.INF


func _over_bridge(a: Vector2, b: Vector2) -> Vector2:
	var c := ValleyLandscapeBuilder.BRIDGE_CENTER
	var far := Vector2(ValleyLandscapeBuilder.BRIDGE_HALF_LEN + 1.0, 0.0)
	var near := c - far if a.distance_to(c - far) < a.distance_to(c + far) else c + far
	var other := c * 2.0 - near
	if a.distance_to(near) + near.distance_to(other) + other.distance_to(b) > num("round_m", 0.0):
		return Vector2.INF
	if not clear(other, b):
		return Vector2.INF
	if clear(a, other) and a.distance_to(near) < 3.0:
		return other
	return near if clear(a, near) else Vector2.INF


## One step of `rec` from `was` to `pos`, as the water lets him. `goal`: whom he hunts, or INF. `speed`: his pace. Returns
## where he is; `rec.in_water` and the height are set for whoever is in it.
func step(enc: ValleyCombatEncounters, rec: Dictionary, was: Vector3, pos: Vector3, goal: Vector3, speed: float, dt: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if not on or dt <= 0.0:
		return pos
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:134")
	var hunts := goal != Vector3.INF
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:135")
	if deep(was.x, was.z):
		return _swim(enc, rec, was, pos, hunts, dt)
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:137")
	rec.erase("in_water")
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:138")
	if world.ice == null or world.ice.top_at(was.x, was.z) == -INF:
		rec["ashore"] = was
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:140")
	if not hunts:
		rec.erase("fw_cut")
		return pos
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:143")
	rec["fw_look"] = float(rec.get("fw_look", 0.0)) - dt
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:144")
	if float(rec.fw_look) <= 0.0 or int(rec.get("fw_ice", -1)) != (world.ice.version if world.ice != null else 0):
		rec["fw_look"] = LOOK_S
		rec["fw_ice"] = world.ice.version if world.ice != null else 0
		rec["fw_way"] = way(Vector2(was.x, was.z), Vector2(goal.x, goal.z))
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:148")
	var to: Vector2 = rec.fw_way
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:149")
	var far := Vector2(goal.x - was.x, goal.z - was.z).length()
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:150")
	var shoots := bool(rec.get("ranged", false)) or rec.has("caster")
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:151")
	if to == Vector2.INF:
		if far > (SHOOT_M if shoots else REACH_M):   # (who can still reach him from the bank is not cut off)
			rec["fw_cut"] = float(rec.get("fw_cut", 0.0)) + dt
	else:
		rec.erase("fw_cut")
		if to != Vector2(goal.x, goal.z) and to.distance_to(Vector2(goal.x, goal.z)) > 0.01 and _went(rec) and not (shoots and far < SHOOT_M):
			var d := to - Vector2(was.x, was.z)
			if d.length() > 0.3:
				var s := d.normalized() * minf(d.length(), speed * dt)
				pos = Vector3(was.x + s.x, pos.y, was.z + s.y)
				rec["yaw"] = lerp_angle(float(rec.yaw), atan2(s.x, s.y), minf(1.0, 8.0 * dt))
	zzt = LoadTrace.zz(zzt, "foe_water.gd step:162")
	return _hold(was, pos)


## A blow under way is finished where he stands; otherwise he goes.
static func _went(rec: Dictionary) -> bool:
	return String(rec.get("state", "")) in ["chase", "circle"] and float(rec.get("relocate_t", 0.0)) <= 0.0


## He does not step in deeper than he can wade: along the bank instead, or not at all.
func _hold(was: Vector3, pos: Vector3) -> Vector3:
	if not deep(pos.x, pos.z):
		return pos
	if not deep(pos.x, was.z):
		return Vector3(pos.x, pos.y, was.z)
	if not deep(was.x, pos.z):
		return Vector3(was.x, pos.y, pos.z)
	return Vector3(was.x, pos.y, was.z)


func _swim(enc: ValleyCombatEncounters, rec: Dictionary, was: Vector3, pos: Vector3, hunts: bool, dt: float) -> Vector3:
	var in_before := bool(rec.get("in_water", false))
	rec["in_water"] = true
	if hunts or String(rec.get("state", "")) == "staggered":
		if not in_before and world.ice != null:       # he never walks in this deep: he was thrown
			world.ice.went_in.emit(enc, rec)
		var bank: Vector3 = rec.get("ashore", Vector3.INF)
		if bank == Vector3.INF or RiverIce.cell_of(bank.x, bank.z) == RiverIce.cell_of(was.x, was.z):
			bank = _nearest_bank(was)
			rec["ashore"] = bank
		enc.keep_reeling(rec, 0.25)
		var d := Vector3(bank.x - was.x, 0.0, bank.z - was.z)
		pos = was + d.normalized() * minf(d.length(), num("swim_mps", 1.5) * dt)
		rec["yaw"] = lerp_angle(float(rec.yaw), atan2(d.x, d.z), minf(1.0, 6.0 * dt))
	else:
		pos = was.lerp(pos, 0.5)
	return pos


func _nearest_bank(p: Vector3) -> Vector3:
	for r in range(1, 40):
		for k in 16:
			var a := TAU * float(k) / 16.0
			var q := Vector3(p.x + cos(a) * r, p.y, p.z + sin(a) * r)
			if depth(q.x, q.z) < num("wade_m", 0.85) * 0.6 and (world.ice == null or world.ice.top_at(q.x, q.z) == -INF):
				return q
	return p


## The height of his feet: the ground's, the ice's, or hanging in the water he swims in.
func feet_y(p: Vector3, ground: float) -> float:
	if not on or not deep(p.x, p.z):
		return ground
	return maxf(ground, world.query_water_y(Vector3(p.x, 0.0, p.z)) - FLOAT_M)


## Cut off so long that he turns for home.
func gives_up(rec: Dictionary) -> bool:
	return float(rec.get("fw_cut", 0.0)) >= num("give_up_s", INF)
