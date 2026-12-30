class_name WeShelter
extends RefCounted
## Cloud WE: what keeps the weather off somebody (docs/cloud/we/shelter.md). One rule for every roof there is, a mill's, a cave's or one he built
## himself: something solid over his head and round it, and walls in the way of the wind. It is asked in two ways that say the same:
##   here    of the world as it stands (rays), for whoever stands there now
##   cover   of a place's body as it is grown (its voxels, on a worker): where in it one can walk in and stand dry, for whoever looks for a roof
## No list of kinds anywhere. A tree's crown is no roof: rain and snow come through it. Numbers: data/world/weather_acts.json `shelter_body`.

const ROOF_M := 9.0                  # a roof higher than this keeps nothing off
const WALL_M := 4.0                  # a wall farther than this keeps no wind off
const HEAD_M := 1.72                 # just over his head (RigActor.HEIGHT)
const CHEST_M := 1.1
const RIM_M := 0.35                  # a roof covers his shoulders too: a beam or a branch over his head is none
const ROOM_WALLS := 6                # of the eight ways round him so many walled: he is in a room
const OPEN := {"roof": false, "lee": false, "walls": 0, "kind": &""}
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]


static func rules() -> Dictionary:
	return WeatherActs.rules().get("shelter_body", {})


static func num(key: String, d: float) -> float:
	return float(rules().get(key, d))


## Does an open fire burn under this sky, with nothing over it? The one rule for his own, a camp's by the road and a place's. `state`: a weather.
static func fire_burns(state: String, strength := 1.0) -> bool:
	return float((WeatherActs.rules().get("damp", {}) as Dictionary).get(state, 0.0)) * strength < num("fire_damp", 0.35)


# ------------------------------------------------------------------ as the world stands

## Whether something keeps the rain off one who stands at `p` (his feet).
static func over(space: PhysicsDirectSpaceState3D, p: Vector3, not_these: Array[RID] = []) -> bool:
	if space == null or not _above(space, p, not_these):
		return false
	var n := 0
	for o: Vector3 in [Vector3(RIM_M, 0, 0), Vector3(-RIM_M, 0, 0), Vector3(0, 0, RIM_M), Vector3(0, 0, -RIM_M)]:
		n += 1 if _above(space, p + o, not_these) else 0
	return n >= 3


static func _above(space: PhysicsDirectSpaceState3D, p: Vector3, not_these: Array[RID]) -> bool:
	var from := p + Vector3(0.0, HEAD_M, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, ROOF_M, 0.0), 1, not_these)
	for _i in 8:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return false
		var over_him := hit["collider"] as Node
		if over_him == null or not (SoundFacts._is_crown(over_him) or over_him.get_parent() is HorseBody):
			return true                          # (nor is a horse he stands against)
		q.exclude = q.exclude + [hit["rid"]]
	return false


## Which of DIRS are walled round `p`, a bit each.
static func walls_at(space: PhysicsDirectSpaceState3D, p: Vector3, not_these: Array[RID] = []) -> int:
	var out := 0
	var from := p + Vector3(0.0, CHEST_M, 0.0)
	for i in DIRS.size():
		var d := Vector3(DIRS[i].x, 0.0, DIRS[i].y).normalized()
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * WALL_M, 1, not_these)).is_empty():
			out |= 1 << i
	return out


## Does what stands round him (bits of DIRS) keep off a wind that blows toward `wind`? The wall it comes over, and one beside that.
static func in_lee(bits: int, wind: Vector3) -> bool:
	if Vector2(wind.x, wind.z).length() < 0.1:
		return bits != 0
	var i := posmod(roundi(atan2(-wind.z, -wind.x) / (TAU / 8.0)), 8)
	return bits & (1 << i) != 0 and bits & ((1 << posmod(i + 1, 8)) | (1 << posmod(i - 1, 8))) != 0


static func count(bits: int) -> int:
	var n := 0
	for i in 8:
		n += 1 if bits & (1 << i) != 0 else 0
	return n


## {roof, lee, walls, kind}: &"room" (a roof, and walls round him), &"roof", &"lee" (no roof, but the wind passes him), &"".
static func made(roof: bool, bits: int, wind: Vector3) -> Dictionary:
	var n := count(bits)
	var room := roof and n >= ROOM_WALLS
	var lee := room or in_lee(bits, wind)
	return {"roof": roof, "lee": lee, "walls": n, "kind": &"room" if room else (&"roof" if roof else (&"lee" if lee else &""))}


static func here(space: PhysicsDirectSpaceState3D, p: Vector3, wind: Vector3, not_these: Array[RID] = []) -> Dictionary:
	return made(over(space, p, not_these), walls_at(space, p, not_these), wind) if space != null else OPEN


# ------------------------------------------------------------------ as a body is grown (any thread)

const STEP := 4                      # half a metre: he is walked through a body on this grid ...
const RISE := 1                      # ... gets up so many voxels at one (two hold him in the living physics)
const FALL := 2                      # ... and down so many
const TALL := 14                     # voxels he needs over his feet
const SIDE := 2                      # ... and to either side
const MOST := 40                     # so many spots of a body are kept, the best of them

## Where in a grown body one can walk in from outside and stand under its roof: [{pos (metres, as a hook's), bits (DIRS walled)}], the
## best walled first; that one has `way` too, the points by which it is walked to from outside. `land`: the first free voxel of each column round it (empty: its floor).
static func cover(c: PoiCanvas, land: PackedInt32Array) -> Array:
	if not _any_roof(c, land):
		return []
	var soft := {}                               # what grows is a crown
	for v: int in c.ids("leaf"):
		soft[v] = true
	var bough := {}                              # ... and a bough is a roof only where the trunk stands round him, in a hollow tree
	for role: String in ["bark", "deadwood"]:
		for v: int in c.ids(role):
			bough[v] = true
	var seen := {}
	var line: Array[Vector3i] = []
	var from := PackedInt32Array()               # where each cell was come to from
	var last := Vector2i((c.sx - 5) / STEP, (c.sz - 5) / STEP)       # his shoulders stay on the canvas
	for a in range(1, last.x + 1):
		for b in range(1, last.y + 1):
			if a > 1 and b > 1 and a < last.x and b < last.y:
				continue
			var y := _ground(c, land, a * STEP, b * STEP)
			if _free(c, a * STEP, b * STEP, y):
				seen[Vector3i(a, b, y / 6)] = true
				line.append(Vector3i(a, b, y))
				from.append(-1)
	var out: Array = []
	var at := 0
	while at < line.size():
		var q := line[at]
		at += 1
		var over := _roofed(c, q.x * STEP, q.y * STEP, q.z, soft, bough) if c.vol.get_column_top(q.x * STEP, q.y * STEP) >= q.z + TALL else -1
		if over == 1 or over == 0 and count(_walls(c, q.x * STEP, q.y * STEP, q.z)) >= ROOM_WALLS:
			out.append({"pos": _m(c, q), "at": at - 1, "bits": _walls(c, q.x * STEP, q.y * STEP, q.z)})
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := Vector2i(q.x + d.x, q.y + d.y)
			if n.x < 1 or n.y < 1 or n.x > last.x or n.y > last.y or seen.has(Vector3i(n.x, n.y, q.z / 6)):
				continue
			var y := _walk(c, land, q, d)
			if y >= 0 and not seen.has(Vector3i(n.x, n.y, y / 6)):
				seen[Vector3i(n.x, n.y, y / 6)] = true
				line.append(Vector3i(n.x, n.y, y))
				from.append(at - 1)
	out.sort_custom(func(p: Dictionary, r: Dictionary) -> bool:
		var x := count(int(p["bits"]))
		var z := count(int(r["bits"]))
		return x > z if x != z else (p["pos"] as Vector3).length_squared() < (r["pos"] as Vector3).length_squared())
	out = out.slice(0, MOST)
	if not out.is_empty():
		var way := PackedVector3Array()
		var k := int(out[0]["at"])
		while k >= 0:
			way.append(_m(c, line[k]))
			k = from[k]
		way.reverse()
		out[0]["way"] = way
	return out


static func _m(c: PoiCanvas, q: Vector3i) -> Vector3:
	return Vector3(float(q.x * STEP - c.cx), float(q.z - c.gy), float(q.y * STEP - c.cz)) * PoiCanvas.S


## Is there anything in it that stands over a man's height with air under it? (Most kinds have nothing: a glance is enough.)
static func _any_roof(c: PoiCanvas, land: PackedInt32Array) -> bool:
	for k in range(STEP, c.sz - STEP, STEP * 2):
		for i in range(STEP, c.sx - STEP, STEP * 2):
			var top := c.vol.get_column_top(i, k)
			var l := _ground(c, land, i, k)
			if top >= l + TALL:
				for y in range(l, top):
					if c.vol.get_voxel(i, y, k) == 0:
						return true
	return false


static func _ground(c: PoiCanvas, land: PackedInt32Array, i: int, k: int) -> int:
	var y := land[i + k * c.sx] if not land.is_empty() else c.gy
	for t in 3:                                  # what lies on it no higher than a step
		if c.vol.get_voxel(i, y, k) == 0:
			break
		y += 1
	return y


static func _free(c: PoiCanvas, i: int, k: int, y: int) -> bool:
	if y < 1 or y + 1 >= c.sy:
		return false
	if c.vol.get_column_top(i, k) < y + 2 and c.vol.get_column_top(i + SIDE, k) < y + 2 and c.vol.get_column_top(i - SIDE, k) < y + 2 \
			and c.vol.get_column_top(i, k + SIDE) < y + 2 and c.vol.get_column_top(i, k - SIDE) < y + 2:
		return true                              # open ground: nothing stands there at all
	for t: int in [2, 5, 8, 11, TALL - 1]:
		if y + t >= c.sy:
			break
		for o: Vector2i in [Vector2i.ZERO, Vector2i(SIDE, 0), Vector2i(-SIDE, 0), Vector2i(0, SIDE), Vector2i(0, -SIDE)]:
			if c.vol.get_voxel(i + o.x, y + t, k + o.y) != 0:
				return false
	return true


## His feet after one cell of the grid toward `d` from `q`, voxel by voxel; -1 where he does not get through.
static func _walk(c: PoiCanvas, land: PackedInt32Array, q: Vector3i, d: Vector2i) -> int:
	var y := q.z
	for t in range(1, STEP + 1):
		var i := q.x * STEP + d.x * t
		var k := q.y * STEP + d.y * t
		var l := land[i + k * c.sx] if not land.is_empty() else c.gy
		var f := y + RISE
		while f > 0 and f > y - FALL - 1 and f > l and c.vol.get_voxel(i, f - 1, k) == 0:
			f -= 1
		if f < y - FALL or c.vol.get_voxel(i, f, k) != 0 and f >= y + RISE:
			return -1
		y = f
		if not _free(c, i, k, y):
			return -1
	return y


## What lies over his head and shoulders: 1 a roof, 0 only boughs, -1 nothing, or not all over him.
static func _roofed(c: PoiCanvas, i: int, k: int, y: int, soft: Dictionary, bough: Dictionary) -> int:
	var out := 0
	for o: Vector2i in [Vector2i.ZERO, Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
		var hit := false
		var x := clampi(i + o.x, 0, c.sx - 1)
		var z := clampi(k + o.y, 0, c.sz - 1)
		for t in range(y + TALL, mini(c.vol.get_column_top(x, z), y + int((HEAD_M + ROOF_M) * PoiCanvas.INV)) + 1):
			var v := c.vol.get_voxel(x, t, z)
			if v != 0 and not soft.has(v):
				hit = true
				if not bough.has(v):
					out = 1
				break
		if not hit:
			return -1                              # a hand's breadth within the eaves: he is dry there for certain
	return out


static func _walls(c: PoiCanvas, i: int, k: int, y: int) -> int:
	var out := 0
	var h := y + roundi(CHEST_M * PoiCanvas.INV)
	if h >= c.sy:
		return 0
	for n in DIRS.size():
		var d := Vector2(DIRS[n]).normalized()
		for t in range(1, int(WALL_M * PoiCanvas.INV) + 1):
			var x := i + roundi(d.x * float(t))
			var z := k + roundi(d.y * float(t))
			if x < 0 or z < 0 or x >= c.sx or z >= c.sz:
				break
			if c.vol.get_voxel(x, h, z) != 0:
				out |= 1 << n
				break
	return out
