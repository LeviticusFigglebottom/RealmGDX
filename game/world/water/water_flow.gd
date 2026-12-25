class_name WaterFlow
extends RefCounted
## Which way water runs, and how fast, at any point: courses (polylines, upstream to downstream, a half width and a speed
## a point) and things standing in them (piers, a wheel) that leave a wake. Still water is wherever no course reaches.
## Pure once built; any thread may ask.

const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const CELL := 16.0
const REACH := 5.0                     # a course pulls the water this far past its edge

var _a := PackedVector2Array()
var _b := PackedVector2Array()
var _hw := PackedFloat32Array()        # half width at a, b
var _hwb := PackedFloat32Array()
var _sp := PackedFloat32Array()        # speed in the middle (m/s)
var _bend := PackedFloat32Array()      # how the course turns here (rad a metre, + toward its right hand)
var _pull := PackedFloat32Array()      # a narrow race rules over the river beside it
var _grid := {}
var wakes: Array = []                  # [Vector2 at, radius, strength]


func add_course(pts: PackedVector2Array, half_w: PackedFloat32Array, speed: PackedFloat32Array, pull := 1.0) -> void:
	for i in pts.size() - 1:
		if pts[i].distance_squared_to(pts[i + 1]) < 0.0001:
			continue
		var k := _a.size()
		_a.append(pts[i])
		_b.append(pts[i + 1])
		_hw.append(half_w[i])
		_hwb.append(half_w[i + 1])
		_sp.append((speed[i] + speed[i + 1]) * 0.5)
		_pull.append(pull)
		var u0 := (pts[i] - pts[maxi(i - 2, 0)]).normalized()
		var u1 := (pts[mini(i + 3, pts.size() - 1)] - pts[mini(i + 1, pts.size() - 2)]).normalized()
		var over := pts[maxi(i - 1, 0)].distance_to(pts[mini(i + 2, pts.size() - 1)])
		_bend.append(clampf(u0.cross(u1) / maxf(over, 1.0), -0.2, 0.2) if u0 != Vector2.ZERO and u1 != Vector2.ZERO else 0.0)
		var r := Rect2(pts[i], Vector2.ZERO).expand(pts[i + 1]).grow(maxf(half_w[i], half_w[i + 1]) + REACH)
		for cj in range(int(floor(r.position.y / CELL)), int(floor(r.end.y / CELL)) + 1):
			for ci in range(int(floor(r.position.x / CELL)), int(floor(r.end.x / CELL)) + 1):
				var key := Vector2i(ci, cj)
				if not _grid.has(key):
					_grid[key] = PackedInt32Array()
				var l: PackedInt32Array = _grid[key]
				l.append(k)
				_grid[key] = l


func add_wake(at: Vector2, radius: float, strength: float) -> void:
	wakes.append([at, radius, strength])


## Metres a second, downstream; ZERO in still water. Fastest down the middle, slack along the banks.
func at(x: float, z: float) -> Vector2:
	var l: Variant = _grid.get(Vector2i(int(floor(x / CELL)), int(floor(z / CELL))))
	if typeof(l) == TYPE_NIL:
		return Vector2.ZERO
	var p := Vector2(x, z)
	var out := Vector2.ZERO
	var tot := 0.0
	for k: int in (l as PackedInt32Array):
		var ab := _b[k] - _a[k]
		var t := clampf((p - _a[k]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var hw := lerpf(_hw[k], _hwb[k], t)
		var d := p.distance_to(_a[k] + ab * t)
		if d > hw + REACH:
			continue
		var u := d / hw
		var v := _sp[k] * (maxf(1.0 - u * u * 0.85, 0.15) if u < 1.0 else 0.15 * (1.0 - (d - hw) / REACH))
		var w := _pull[k] / (0.05 + u * u * u * u + absf(t - 0.5) * 0.02)      # the nearest bend's direction, its neighbours blended in
		out += ab.normalized() * v * w
		tot += w
	return out / tot if tot > 0.0 else Vector2.ZERO


## How far from the middle of the stream a point lies, in half widths of the course nearest by that measure: 0 the middle, 1 the
## edge; 9 where no course reaches.
func aside(x: float, z: float) -> float:
	var out := 9.0
	var l: Variant = _grid.get(Vector2i(int(floor(x / CELL)), int(floor(z / CELL))))
	if typeof(l) == TYPE_NIL:
		return out
	var p := Vector2(x, z)
	for k: int in (l as PackedInt32Array):
		var ab := _b[k] - _a[k]
		var t := clampf((p - _a[k]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		out = minf(out, p.distance_to(_a[k] + ab * t) / lerpf(_hw[k], _hwb[k], t))
	return out


## How much of a beach the shore is at a point, 0..1: all of it by still water, the inside of a bend where the stream lays its
## sand down, none along a straight reach or an outer bank.
func beach_at(x: float, z: float) -> float:
	var l: Variant = _grid.get(Vector2i(int(floor(x / CELL)), int(floor(z / CELL))))
	if typeof(l) == TYPE_NIL:
		return 1.0
	var p := Vector2(x, z)
	var best := INF
	var out := 1.0
	for k: int in (l as PackedInt32Array):
		var ab := _b[k] - _a[k]
		var t := clampf((p - _a[k]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(_a[k] + ab * t) - lerpf(_hw[k], _hwb[k], t)
		if d < best:
			best = d
			var hand := signf(ab.cross(p - _a[k]))
			out = clampf(_bend[k] * hand * 55.0 - 0.25, 0.0, 1.0)
	return lerpf(out, 1.0, smoothstep(REACH * 0.7, REACH * 1.4, best))


## Broken water 0..1 at a point: round a thing standing in the stream and down its lee.
func wake_at(x: float, z: float, fl: Vector2) -> float:
	var out := 0.0
	var sp := fl.length()
	for w: Array in wakes:
		var rel := Vector2(x, z) - (w[0] as Vector2)
		var r := float(w[1])
		if rel.length_squared() > r * r * 90.0:
			continue
		var dir := fl / sp if sp > 0.05 else Vector2(0, 1)
		var along := rel.dot(dir)
		var across := absf(rel.cross(dir))
		if along < -r * 1.4 or along > r * 9.0:
			continue
		var wide := r * (1.15 + maxf(along, 0.0) * 0.10)
		var fall := 1.0 - maxf(along, 0.0) / (r * 9.0)
		out = maxf(out, float(w[2]) * fall * clampf(1.6 - across / wide * 1.2, 0.0, 1.0))
	return clampf(out, 0.0, 1.0)


## The nearest point of any course to (x, z) within `reach` m: [Vector2, speed, half width], or [].
func nearest(x: float, z: float, reach: float) -> Array:
	var p := Vector2(x, z)
	var best := reach
	var out: Array = []
	for k in _a.size():
		var ab := _b[k] - _a[k]
		var t := clampf((p - _a[k]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var c := _a[k] + ab * t
		var hw := lerpf(_hw[k], _hwb[k], t)
		var d := maxf(p.distance_to(c) - hw, 0.0)
		if d < best:
			best = d
			out = [c if d <= 0.0 else p + (c - p).normalized() * d, _sp[k], hw]
	return out


## A river's course from its points and half widths: what flows through is the same everywhere, so it runs where it
## narrows and idles where it spreads.
static func of_river(pts: PackedVector2Array, half_w: PackedFloat32Array, base: float, at_hw: float) -> WaterFlow:
	var f := WaterFlow.new()
	var sp := PackedFloat32Array()
	for i in pts.size():
		sp.append(clampf(base * at_hw / maxf(half_w[i], 0.5), 0.35, 2.6))
	f.add_course(pts, half_w, sp)
	return f


## Belorgard's river, its millrace (ValleySitePlan.RACE) and what stands in them: the bridge's piers and the wheel.
static func belorgard(b: ValleyLandscapeBuilder) -> WaterFlow:
	var f := of_river(b.river_spline, b.river_widths, 0.95, 9.2)
	var race: PackedVector2Array = SitePlan.RACE
	var hw := PackedFloat32Array()
	var sp := PackedFloat32Array()
	for i in race.size():
		hw.append(SitePlan.RACE_HALF[i])
		sp.append(clampf(1.4 / SitePlan.RACE_HALF[i], 0.7, 2.6))
	f.add_course(race, hw, sp, 6.0)
	var c := ValleyLandscapeBuilder.BRIDGE_CENTER
	for px: float in [-4.85, 4.85]:
		f.add_wake(c + Vector2(px, -1.0), 1.5, 0.62)
	f.add_wake(Vector2(SitePlan.MILL_POS.x + 2.125, SitePlan.MILL_POS.y + 1.2), 0.85, 1.0)      # what the wheel throws up
	f.add_wake(SitePlan.SLUICE + Vector2(0.0, 0.5), 0.6, 0.85)                                  # the jet under the sluice board
	return f
