class_name LightHere
extends RefCounted
## How bright it is at a place of the world, for the rules: who sees whom, which beast shuns a flame or seeks it. One of
## them to a world (`ValleyWorld.light_here`). It knows the lights by what the rules say of them, never by the renderer, so
## it is the same without a screen, on any setting of the picture and for every player.
##
##   light_at(world_pos)                0 pitch dark .. 1 beside a torch or in daylight
##   brightest_near(world_pos, metres)  the light that shines most on that place from within so far:
##                                      {pos, light, carrier_slot} (-1: nobody carries it); {} when there is none
##
## Standing lights come in groups (a dungeon's level, a house): `set_group`, `dim`, `drop_group`. A carried one belongs to a
## player's slot: `carry`, `put_out`. A wall between hides a light (`solid`); it does not bounce off walls. Two lights
## together shine more than either and never more than 1.

const STEP_M := 0.22                   # how finely the way to a light is felt for walls
const SKIP_M := 0.45                   # beside the light and beside the place: a torch sits in its bracket, a man at a wall
const CELL := 0.5                      # what a standing light gives is remembered by half metres
const MEMO_MAX := 20000

var daylight := Callable()             # (Vector3) -> float: what the sky gives there
var solid := Callable()                # (Vector3) -> bool: whether a wall stands there

var _groups: Dictionary = {}           # key -> {lights: [[pos, reach_m, strength, k]], lo, hi}
var _carried: Dictionary = {}          # slot -> [pos, reach_m, strength]
var _memo: Dictionary = {}             # key -> {cell -> light}


# ------------------------------------------------------------------ what shines

## `lights`: [{pos (world), reach_m, strength (0..1, 1 a torch)}]. A group put again replaces the one before.
func set_group(key: String, lights: Array) -> void:
	var rows: Array = []
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for l: Dictionary in lights:
		var at: Vector3 = l.pos
		var reach := float(l.reach_m)
		if not at.is_finite() or reach <= 0.0:
			continue
		rows.append([at, reach, clampf(float(l.get("strength", 1.0)), 0.0, 1.0), 1.0])
		lo = lo.min(at - Vector3.ONE * reach)
		hi = hi.max(at + Vector3.ONE * reach)
	_groups[key] = {lights = rows, lo = lo, hi = hi}
	_memo.erase(key)


func drop_group(key: String) -> void:
	_groups.erase(key)
	_memo.erase(key)


## Every light of the group within `r` of `at` burns at `k` of itself from now on (0: out). Returns how many.
func dim(key: String, at: Vector3, r: float, k: float) -> int:
	var n := 0
	for l: Array in (_groups.get(key, {}) as Dictionary).get("lights", []):
		if (l[0] as Vector3).distance_to(at) <= r:
			l[3] = clampf(k, 0.0, 1.0)
			n += 1
	if n > 0:
		_memo.erase(key)
	return n


## A wall of this group's place has come or gone (a door opened, a passage fell in).
func walls_changed(key := "") -> void:
	if key == "":
		_memo.clear()
	else:
		_memo.erase(key)


func carry(slot: int, pos: Vector3, reach_m: float, strength := 1.0) -> void:
	_carried[slot] = [pos, reach_m, clampf(strength, 0.0, 1.0)]


func put_out(slot: int) -> void:
	_carried.erase(slot)


func carries(slot: int) -> bool:
	return _carried.has(slot)


# ------------------------------------------------------------------ what is asked

func light_at(world_pos: Vector3) -> float:
	var dark := 1.0 - clampf(float(daylight.call(world_pos)) if daylight.is_valid() else 0.0, 0.0, 1.0)
	if dark <= 0.0:
		return 1.0
	for key: String in _groups:
		dark *= 1.0 - _standing(key, world_pos)
	for s: int in _carried:
		var c: Array = _carried[s]
		dark *= 1.0 - _from(c[0] as Vector3, float(c[1]), float(c[2]), world_pos)
	return 1.0 - dark


func brightest_near(world_pos: Vector3, radius_m: float) -> Dictionary:
	var best := {}
	var most := 0.0
	for s: int in _carried:
		var c: Array = _carried[s]
		if (c[0] as Vector3).distance_to(world_pos) <= radius_m:
			var l := _from(c[0] as Vector3, float(c[1]), float(c[2]), world_pos)
			if l > most:
				most = l
				best = {pos = c[0], light = l, carrier_slot = s}
	for key: String in _groups:
		var g: Dictionary = _groups[key]
		if not _inside(g, world_pos):
			continue
		for r: Array in g.lights:
			if (r[0] as Vector3).distance_to(world_pos) > radius_m:
				continue
			var l2 := _from(r[0] as Vector3, float(r[1]), float(r[2]) * float(r[3]), world_pos)
			if l2 > most:
				most = l2
				best = {pos = r[0], light = l2, carrier_slot = -1}
	return best


# ------------------------------------------------------------------ how it falls

static func _inside(g: Dictionary, p: Vector3) -> bool:
	var lo: Vector3 = g.lo
	var hi: Vector3 = g.hi
	return p.x >= lo.x and p.y >= lo.y and p.z >= lo.z and p.x <= hi.x and p.y <= hi.y and p.z <= hi.z


## What the standing lights of a group give in the half metre round `p`.
func _standing(key: String, p: Vector3) -> float:
	var g: Dictionary = _groups[key]
	if not _inside(g, p):
		return 0.0
	if not _memo.has(key):
		_memo[key] = {}
	var memo: Dictionary = _memo[key]
	var cell := Vector3i((p / CELL).floor())
	if memo.has(cell):
		return float(memo[cell])
	var dark := 1.0
	for r: Array in g.lights:
		dark *= 1.0 - _from(r[0] as Vector3, float(r[1]), float(r[2]) * float(r[3]), p)
	if memo.size() >= MEMO_MAX:
		memo.clear()
	memo[cell] = 1.0 - dark
	return 1.0 - dark


## One light at a place: its strength close by, half of it at two fifths of its reach, nothing at its reach or behind a wall.
func _from(at: Vector3, reach: float, strength: float, p: Vector3) -> float:
	var d := at.distance_to(p)
	if d >= reach or strength <= 0.0:
		return 0.0
	var l := strength * pow(1.0 - maxf(0.0, d - 0.5) / maxf(0.01, reach - 0.5), 1.4)
	if l < 0.004 or _hidden(at, p, d):
		return 0.0
	return clampf(l, 0.0, 1.0)


func _hidden(a: Vector3, b: Vector3, d: float) -> bool:
	if not solid.is_valid() or d <= SKIP_M * 2.0:
		return false
	var n := maxi(1, ceili((d - SKIP_M * 2.0) / STEP_M))
	var dir := (b - a) / d
	for i in n + 1:
		if bool(solid.call(a + dir * (SKIP_M + (d - SKIP_M * 2.0) * i / float(n)))):
			return true
	return false
