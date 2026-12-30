extends PlaceMoment
## The slot canyon: the flood. On the sand before the first bend lies a door that the last water brought. He lays his hand on the rock, and it
## hums: somewhere it has rained. He hears it come; whoever stands on the door then rides out of the canyon on it, over the land, and whoever
## stands anywhere else in there leaves on his back. Two things come up alongside out there, one on either hand, and he has one hand free.
## Kept: `floods` (how many he has called), `wet` (how often it had him). A ride that a load cuts off begins again at the door.

const LONG := 2.0                         # the door
const TOP := 0.25
const STEP := 1.3                         # from slab to slab of the water
const START := -1.4

enum {QUIET, COMES, RUNS, DRAINS}

var mode := QUIET
var t_ := 0.0                             # seconds in this mode
var bend := 3.6                           # metres before the middle: where the way turns
var way: Array[Vector3] = []              # from the door to the mouth and out over the land, a point each STEP
var long_m := 1.0
var door_m := 0.0                         # how far the door has come
var got := -1                             # what he has caught hold of: 0 on the left, 1 on the right
var _front := -3.0
var _out_t := -1.0                        # seconds since the door was out of the mouth
var _seat: Raft = null
var _on := ""                             # "door", "water": what bears him
var _by := 0.0                            # washed: how far along the way he is, and how far beside it
var _side := 0.0
var _hums := 0
var _saw := 0
var _seen := false                        # the water has passed him where he stands
var _floor := INF


## What bears him: RigActor hands his body to it every physics step.
class Raft extends Node:
	var at := Vector3.ZERO
	var turn := 0.0

	func carry(a: Node3D, _dt: float) -> void:
		a.global_transform = Transform3D(Basis(Vector3.UP, turn), at)
		if a is CharacterBody3D:
			(a as CharacterBody3D).velocity = Vector3.ZERO

	func rider_pose(_pose: Dictionary) -> void:
		pass


func ready() -> void:
	_let_go()
	mode = QUIET
	t_ = 0.0
	door_m = 0.0
	got = -1
	_front = -3.0
	_out_t = -1.0
	_hums = 0
	_saw = 0
	_seen = false
	if way.is_empty() or _floor != floor_y:            # (its ground has come)
		_floor = floor_y
		_lay_way()
	if ended() != 0:
		var by := _keep()
		thing("door_up", by + _across() * 1.3 * _lee(), yaw, Vector2(0.8, 0.6), 2.4, _draw_door_up, true)
		thing("kept", by, yaw, Vector2(1.1, 1.1), 2.0, _draw_load.bind(_what(int(String(end_row()["id"]) == "right")), true), true, num(END))
		if String(end_row().get("beast", "")) != "":
			beast(String(end_row()["beast"]), by - _across() * 0.9 * _lee() + _outward() * 0.4, yaw, "stand")
		return
	thing("door", door_at(), _turn_at(0.0), Vector2(0.7, LONG * 0.5 + 0.2), 0.6, _draw_door, true)


static func _draw_door(c: PoiCanvas) -> void:
	for q in 5:
		box(c, "plank" if q % 2 == 0 else "timber", Vector3(-0.55 + 0.22 * float(q), 0.0, -LONG * 0.5), Vector3(-0.36 + 0.22 * float(q), 0.12, LONG * 0.5))
	for z: float in [-0.7, 0.6]:
		box(c, "timber", Vector3(-0.55, 0.13, z), Vector3(0.5, 0.2, z + 0.16))
	box(c, "gold", Vector3(0.3, 0.13, -0.1), Vector3(0.4, 0.2, 0.0))      # theme-lint: ok (a palette role)


static func _draw_door_up(c: PoiCanvas) -> void:
	for q in 5:
		box(c, "plank" if q % 2 == 0 else "timber", Vector3(-0.55 + 0.22 * float(q), 0.0, -0.1), Vector3(-0.36 + 0.22 * float(q), 2.0, 0.05))
	for y: float in [0.3, 1.5]:
		box(c, "timber", Vector3(-0.55, y, 0.1), Vector3(0.5, y + 0.16, 0.2))
	box(c, "gold", Vector3(0.3, 0.95, 0.1), Vector3(0.42, 1.07, 0.22))      # theme-lint: ok (a palette role)
	bar(c, "timber", Vector3(0.0, 1.4, -0.1), Vector3(0.0, 0.0, -0.45), 2)


## The two things of each tale, as they float (and as one of them stands there for good).
static func _draw_load(c: PoiCanvas, what: String, kept: bool) -> void:
	match what:
		"cradle":
			box(c, "plank", Vector3(-0.35, 0.12, -0.55), Vector3(0.35, 0.25, 0.55))
			for x: float in [-0.42, 0.3]:
				box(c, "plank", Vector3(x, 0.12, -0.55), Vector3(x + 0.12, 0.6, 0.55))
			box(c, "timber", Vector3(-0.42, 0.12, -0.62), Vector3(0.42, 1.0, -0.5))
			box(c, "timber", Vector3(-0.42, 0.12, 0.5), Vector3(0.42, 0.7, 0.62))
			box(c, "cloth", Vector3(-0.28, 0.25, -0.45), Vector3(0.28, 0.5, 0.45))
			for z: float in [-0.5, 0.4]:
				box(c, "timber", Vector3(-0.55, 0.0, z), Vector3(0.55, 0.1, z + 0.1))
		"chest":
			box(c, "timber", Vector3(-0.6, 0.0, -0.35), Vector3(0.6, 0.6, 0.35))
			box(c, "plank", Vector3(-0.65, 0.6, -0.4), Vector3(0.65, 0.8, 0.4))
			for x: float in [-0.4, 0.3]:
				box(c, "rope", Vector3(x, 0.0, -0.42), Vector3(x + 0.1, 0.86, 0.42))
			box(c, "gold", Vector3(-0.08, 0.45, 0.35), Vector3(0.08, 0.6, 0.45))      # theme-lint: ok (a palette role)
		"tub":
			c.ring("plank", c.cx, c.cz, 5.6, 4.2, c.gy, c.vy(0.6))
			c.disc("timber", c.cx, c.cz, 4.4, c.gy, c.gy)
			c.ring("rope", c.cx, c.cz, 6.0, 5.0, c.vy(0.35), c.vy(0.35))
			if not kept:                                  # and she, sitting up in it
				lump(c, "bone", Vector3(0.0, 0.6, -0.05), Vector3(0.36, 0.42, 0.42), 0.05)
				lump(c, "bone", Vector3(0.0, 1.0, 0.25), Vector3(0.24, 0.24, 0.24), 0.05)
				box(c, "flesh", Vector3(-0.1, 0.92, 0.46), Vector3(0.1, 1.08, 0.58))
				for x: float in [-0.24, 0.14]:
					box(c, "bone", Vector3(x, 1.2, 0.2), Vector3(x + 0.1, 1.36, 0.3))
			else:
				lump(c, "crop", Vector3(0.0, 0.4, 0.0), Vector3(0.42, 0.25, 0.42), 0.2)
		"hat":
			var up := 1.35 if kept else 0.0
			if kept:
				box(c, "timber", Vector3(-0.06, 0.0, -0.06), Vector3(0.06, 1.4, 0.06))
			c.disc("dark", c.cx, c.cz, 4.0, c.vy(up), c.vy(up))
			c.disc("dark", c.cx, c.cz, 2.4, c.vy(up) + 1, c.vy(up) + 3)
			c.ring("cloth", c.cx, c.cz, 2.9, 2.0, c.vy(up) + 1, c.vy(up) + 1)
		"coffin":
			if kept:                                      # he lies here now
				lump(c, "soil", Vector3(0.0, 0.0, 0.0), Vector3(0.5, 0.4, 1.0), 0.12)
				box(c, "plank", Vector3(-0.25, 0.0, -1.0), Vector3(0.25, 0.95, -0.88))
				return
			for q in 16:
				var z := -1.0 + 0.125 * float(q)
				var w := 0.24 + 0.16 * (1.0 - absf(z + 0.4) / 1.4)
				box(c, "timber", Vector3(-w, 0.0, z), Vector3(w, 0.45, z + 0.13))
				box(c, "plank", Vector3(-w + 0.06, 0.45, z), Vector3(w - 0.06, 0.55, z + 0.13))
		"board":
			var stands := 0.0 if kept else -0.15
			box(c, "timber", Vector3(-0.07, 0.0, -0.06), Vector3(0.07, 1.5 + stands, 0.06))
			box(c, "timber", Vector3(-0.45, 0.95 + stands, -0.06), Vector3(0.45, 1.12 + stands, 0.06))
			box(c, "bone", Vector3(-0.32, 1.0 + stands, 0.07), Vector3(0.32, 1.07 + stands, 0.13))
			if kept:
				for q in 5:
					box(c, "accent" if q % 2 == 0 else "crop", Vector3(-0.4 + 0.18 * float(q), 0.0, 0.25), Vector3(-0.3 + 0.18 * float(q), 0.25, 0.35))


# ------------------------------------------------------------------ where the water goes

func _outward() -> Vector3:
	var q := PoiBody.turn(Vector2(0.0, 1.0), yaw)
	return Vector3(q.x, 0.0, q.y)


func _across() -> Vector3:
	var q := PoiBody.turn(Vector2(1.0, 0.0), yaw)
	return Vector3(q.x, 0.0, q.y)


## The side of the mouth where no drift log lies.
func _lee() -> float:
	var h := hook("act:rest")
	return -signf(local(h["pos"]).x + 0.01) if not h.is_empty() else 1.0


func _keep() -> Vector3:
	return at(_lee() * 3.2, half.y + 1.2)


## Its bed: straight from the door to the mouth, then the way the land lets it. A point every STEP, on what is there.
func _lay_way() -> void:
	var h := hook("act:ritual")
	if not h.is_empty():
		bend = local(h["pos"]).y
	var a := at(0.0, bend + 1.9)
	var b := at(0.0, half.y + 0.4)
	var out := way_out(b, doc["out_m"], [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9])
	var first := flat(a, b)
	long_m = first + flat(b, out)
	way.clear()
	var m := START
	while m < long_m + 3.0:
		var q := a + (b - a).normalized() * m if m < first else b + Vector3(out.x - b.x, 0.0, out.z - b.z).normalized() * (m - first)
		var land := PlaceMoments.ground(lv, q)
		var y := foot(Vector3(q.x, land, q.z)).y
		way.append(Vector3(q.x, y if y < land + 0.6 else land, q.z))      # (a log over his head is no ground)
		m += STEP
	long_m = minf(long_m, float(way.size() - 1) * STEP + START - 0.2)


func door_at() -> Vector3:
	return _way_at(0.0)


func mouth_m() -> float:                  # from the door to where the rock ends
	return maxf(10.4 - bend - 1.9, 1.0)


func _way_at(m: float) -> Vector3:
	var f := clampf((m - START) / STEP, 0.0, float(way.size()) - 1.001)
	return way[int(f)].lerp(way[int(f) + 1], f - floorf(f))


func _turn_at(m: float) -> float:
	var d := _way_at(m + 0.8) - _way_at(m - 0.8)
	return atan2(d.x, d.z)


## The point of the way next to `p`: {m, off (metres beside it)}.
func _by_way(p: Vector3) -> Dictionary:
	var best := 0
	for i in way.size():
		if flat(way[i], p) < flat(way[best], p):
			best = i
	var turn := _turn_at(START + STEP * float(best))
	var d := p - way[best]
	return {"m": START + STEP * float(best) + d.x * sin(turn) + d.z * cos(turn), "off": d.x * cos(turn) - d.z * sin(turn)}


func _what(n: int) -> String:
	return String((tale_row()["loads"] as Array)[n])


# ------------------------------------------------------------------ the key

func on_door(p: Vector3) -> bool:
	var d := p - _way_at(door_m)
	var turn := _turn_at(door_m)
	return absf(d.x * cos(turn) - d.z * sin(turn)) < 0.85 and absf(d.x * sin(turn) + d.z * cos(turn)) < LONG * 0.5 + 0.2


## Where the thing on the left (0) or the right (1) floats now; INF while it does not.
func load_at(n: int) -> Vector3:
	if _out_t < 0.0 or got == n:
		return Vector3.INF
	var ts := _out_t - float((doc["load_s"] as Array)[n])
	var ahead := -4.5 + rule("by_mps") * ts
	if ts < 0.0 or ahead > 7.0 or door_m + ahead > long_m + 2.0:
		return Vector3.INF
	var turn := _turn_at(door_m)
	return _way_at(door_m + ahead) + Vector3(cos(turn), 0.1, -sin(turn)) * (1.4 if n == 0 else -1.4)


func spots() -> Array:
	if ended() != 0:
		return []
	if mode == QUIET:
		return [{"key": "listen", "at": door_at() + Vector3(0.0, TOP, 0.0), "reach": 1.3, "text": word("listen")}]
	if mode == COMES:
		return [{"key": "hark", "at": door_at() + Vector3(0.0, TOP, 0.0), "reach": 1.3, "text": word("hark")}]
	if mode == RUNS and _on == "door" and got < 0:
		for n in 2:
			var q := load_at(n)
			if q != Vector3.INF and flat(q, me()) < rule("arm_m"):
				return [{"key": ["left", "right"][n], "at": Vector3(q.x, me().y, q.z), "reach": rule("arm_m") * 1.6, "text": word("take_left" if n == 0 else "take_right")}]
	return []


func use(key: String) -> void:
	match key:
		"listen":
			mode = COMES
			t_ = 0.0
			_hums = 0
			put("floods", mini(num("floods") + 1, 99))
			sound("pl_quake_1", door_at() - _outward() * 6.0, -4.0, 0.7, 60.0)
			say("hums" if num("floods") == 1 else "hums_again")
		"hark":
			sound("pl_quake_1", door_at() - _outward() * 6.0, lerpf(-8.0, 4.0, clampf(t_ / comes_s(), 0.0, 1.0)), 0.8, 60.0)
		"left", "right":
			got = 0 if key == "left" else 1
			gone("load%d" % got)
			_carry_load()
			sound("hand_strain_1", me(), 0.0)
			sound("water_splash_2", me(), 0.0)
			say("got")


## How long it takes from the hum to the water: another time each time, and he has to hear it.
func comes_s() -> float:
	return rule("comes_s") + rule("comes_more_s") * draw01("flood%d" % num("floods"))


func _carry_load() -> void:
	var turn := _turn_at(door_m)
	thing("held", _raft() + Vector3(sin(turn), 0.0, cos(turn)) * 0.75, turn, Vector2(1.1, 1.1), 1.6, _draw_load.bind(_what(got), false), false, 9)


# ------------------------------------------------------------------ the water

func near(dt: float, p: Vector3) -> void:
	if ended() != 0 or mode == QUIET:
		return
	dt = minf(dt, 0.1)                      # (a frame that hangs is not to carry him past everything)
	t_ += dt
	match mode:
		COMES:
			_hear()
		RUNS:
			_run(dt, p)
		DRAINS:
			_water(1.0 - t_ / rule("drains_s"))
			if t_ > rule("drains_s"):
				_over()


func _hear() -> void:
	var left := comes_s() - t_
	var back := door_at() - _outward() * 5.0
	if _hums == 0 and left < comes_s() * 0.55:
		_hums = 1
		sound("pl_rockfall_1", back, 2.0, 1.0, 60.0)
		sound("bats_takeoff", back, 0.0)
		say("air")
	elif _hums == 1 and left < 3.4:
		_hums = 2
		sound("fall_surges", back, 8.0, 0.9, 120.0)
		sound("pl_quake_2", back, 4.0, 1.0, 80.0)
	if left <= 0.0:
		mode = RUNS
		t_ = 0.0
		sound("tide_rise", door_at(), 8.0, 1.2, 120.0)
		for b: CollisionObject3D in get_thing("door").find_children("*", "CollisionObject3D", true, false):
			b.collision_layer = 0                    # afloat it is no wall: it pushed whoever stood before it out over the land
		for n in 2:
			_slabs(n)


func _slabs(n: int) -> void:
	var out: Array[Transform3D] = []
	for i in way.size():
		var m := START + STEP * float(i)
		if (m < mouth_m()) == (n == 0):
			var turned := Basis(Vector3.UP, _turn_at(m) + PI * float(i % 2)) * Basis.from_scale(Vector3(0.88 + 0.06 * float((i * 5) % 4), 1.0, 1.0))
			out.append(Transform3D(turned, way[i] - Vector3(0.0, 1.2, 0.0)))
	many("water%d" % n, out, Vector2(0.95 if n == 0 else 3.0, STEP * 0.5 + 0.3), 0.7, _draw_water.bind(0.8 if n == 0 else 2.7), n)


## Brown water: swells, a ragged edge, and foam where it is thrown. The slabs lie turned about, so that no two neighbours are alike.
static func _draw_water(c: PoiCanvas, w: float) -> void:
	var sea := [c.shade("water", 0), c.shade("water", 1), c.shade("soil", 0)]
	for i in range(c.vi(-w), c.vi(w)):
		var x := float(i - c.cx) * 0.125
		for k in range(c.vk(-STEP * 0.5 - 0.2), c.vk(STEP * 0.5 + 0.2)):
			var z := float(k - c.cz) * 0.125
			var n := VoxelVolume.value_noise(x * 0.9 + 3.0, z * 0.8, 71)
			var e := absf(x) / w + (n - 0.5) * 0.3
			if e > 0.95:
				continue
			var hv := 1 + int(n + 0.45) if e < 0.8 else 0
			var f := VoxelVolume.value_noise(x * 5.0 + sin(z * 3.0) * 0.6, z * 0.9 + 9.0, 72)      # it lies in streaks, the way the water goes
			var id_v: int = sea[2] if VoxelVolume.value_noise(x * 1.4 + 5.0, z * 0.5, 73) > 0.55 else (sea[0] if n < 0.5 else sea[1])
			c.fill_id(id_v, i, c.gy, k, i, c.gy + hv, k)
			if f > (0.8 if e < 0.75 else 0.6):
				c.fill("snow", i, c.gy + hv, k, i, c.gy + hv, k)


## The water as far as it has come, `k` of its height.
func _water(k: float) -> void:
	var at0 := 0
	for n in 2:
		var row := lies("water%d" % n)
		for i in row.size():
			var m := START + STEP * float(at0 + i)
			var up := clampf((_front - m) / 1.8, 0.0, 1.0) * clampf(k, 0.0, 1.0)
			var x: Transform3D = row[i]
			var y := way[at0 + i].y - 1.2 + up * (1.1 + 0.05 * sin(time * 5.0 + m))
			if absf(x.origin.y - y) > 0.004:
				x.origin.y = y
				put_one("water%d" % n, i, x)
		at0 += row.size()


func _raft() -> Vector3:
	var y := maxf(_way_at(door_m).y, maxf(_way_at(door_m - 0.9).y, _way_at(door_m + 0.9).y))
	var lift := smoothstep(0.0, 1.0, door_m)
	return Vector3(_way_at(door_m).x, y + (0.22 + 0.06 * sin(time * 3.1)) * lift, _way_at(door_m).z)


func _run(dt: float, p: Vector3) -> void:
	_front += rule("front_mps") * dt
	if _front > 0.0 and door_m == 0.0 and _on == "" and on_door(p) and not _seen:
		_bear("door", p)
		say("rides")
	if _front > 0.0:
		if door_m < mouth_m() + 1.5:
			door_m += 4.6 * dt
		else:
			_out_t = maxf(_out_t, 0.0) + dt
			door_m += (long_m - mouth_m() - 1.5) / rule("ride_s") * dt
	_water(1.0)
	var turn := _turn_at(door_m)
	var raft := _raft()
	var d := get_thing("door")
	if d != null:
		d.global_transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.05 * sin(time * 2.3)), raft)
	for n in 2:
		var q := load_at(n)
		var name := "load%d" % n
		if q == Vector3.INF:
			gone(name)
			continue
		if not has_thing(name):
			thing(name, q, turn, Vector2(1.1, 1.1), 1.6, _draw_load.bind(_what(n), false), false, n)
			if _saw == n and _on == "door" and got < 0:
				say("see_left" if n == 0 else "see_right")
			_saw = n + 1
			sound("water_splash_1", q, -4.0)
		get_thing(name).global_transform = Transform3D(Basis(Vector3.UP, turn + 0.3 * sin(time * 0.9 + float(n))) * Basis(Vector3.BACK, 0.08 * sin(time * 2.9)), q + Vector3(0.0, 0.06 * sin(time * 2.1), 0.0))
	if got >= 0:
		var held := get_thing("held")
		if held != null:
			held.global_transform = Transform3D(Basis(Vector3.UP, turn), raft + Vector3(0.0, 0.1, 0.0) + Vector3(sin(turn), 0.0, cos(turn)) * 0.75)
	_him(dt, p, turn, raft)
	if door_m >= long_m:
		mode = DRAINS
		t_ = 0.0
		sound("water_stream", raft, -2.0, 0.8)
		if _on != "":
			_let_go()


## What the water does with him.
func _him(dt: float, p: Vector3, turn: float, raft: Vector3) -> void:
	var a := lv.get(&"player_actor") as Node3D
	if _seat != null and a is RigActor and (a as RigActor).carrier != _seat:      # something else has him now
		_seat.queue_free()
		_seat = null
		_on = ""
		got = -1
		gone("held")
	if _on == "door":
		_seat.at = raft + Vector3(0.0, TOP, 0.0)
		_seat.turn = turn
	elif _on == "water":
		_by = minf(_by + rule("washed_mps") * dt, _front)
		_side = move_toward(_side, 1.7 * _lee() if _by > mouth_m() else 0.0, dt * 2.0)
		var w := _turn_at(_by)
		var q := _way_at(_by) + Vector3(cos(w), 0.0, -sin(w)) * _side
		_seat.at = (foot(q) if _by > mouth_m() + 1.0 else q) + Vector3(0.0, 0.05, 0.0)      # (out there the land beside its bed is another height)
		_seat.turn = w + PI
		if _by > mouth_m() + 7.0:
			_let_go()
			sound("cough", p, 0.0)
			return
	elif not _seen:
		var by := _by_way(p)
		if _front < float(by["m"]) - 0.2:
			return
		_seen = true
		var l := local(p)
		if l.y < 10.0 and absf(l.x) < 8.0 and absf(float(by["off"])) < (1.4 if l.y > bend else 9.0):
			_by = maxf(float(by["m"]), START)
			_side = clampf(float(by["off"]), -0.4, 0.4)
			_bear("water", p)
			put("wet", mini(num("wet") + 1, 99))
			sound("water_submerge_1", p, 4.0)
			give({"hurt": 0.05})
			say("washed")
			return
		say("watched")
	if _seat != null and not a is RigActor:
		bear(_seat.at - p)


func _bear(how: String, p: Vector3) -> void:
	_on = how
	_seat = Raft.new()
	_seat.name = "Raft"
	node.add_child(_seat)
	_seat.at = p
	var a := lv.get(&"player_actor") as Node3D
	if a is RigActor:
		(a as RigActor).carrier = _seat


## He stands on the ground again, wherever that is.
func _let_go() -> void:
	_on = ""
	if _seat == null:
		return
	var a := lv.get(&"player_actor") as Node3D
	if a is RigActor and (a as RigActor).carrier == _seat:
		(a as RigActor).carrier = null
	if is_instance_valid(_seat):
		_seat.queue_free()
	_seat = null
	if mode == DRAINS:                                      # the door has set him down: beside it, not in it
		var turn := _turn_at(door_m)
		bear(foot(_way_at(door_m) + Vector3(cos(turn), 0.0, -sin(turn)) * 1.4) + Vector3(0.0, 0.05, 0.0) - me())
	else:
		bear(foot(me()) + Vector3(0.0, 0.08, 0.0) - me())


## It has run off, as if it had only wanted to look.
func _over() -> void:
	if got >= 0:
		end("left" if got == 0 else "right")
		return
	var rode := _saw > 0 and not _seen
	again()
	say("empty" if rode else "door_back")
