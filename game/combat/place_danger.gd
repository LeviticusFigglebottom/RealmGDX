class_name PlaceDanger
extends RefCounted
## The place in a fight: what waits on the line of a push. An edge to go over, open lava, a fire on the floor, deep water,
## a set trap that lets something fall. Each side of foes (DungeonBestiary, WildBestiary, ValleyCombatEncounters) holds one
## and tells it how to read its own ground; both use it the same way, for the hero's push and for their own.
## Every number and word: data/combat/place.json.

var floor_fn := Callable()         # (p) -> {y, lava}: the ground at or under p; {} where there is none to stand or fall on
var barred_fn := Callable()        # (a, b) -> bool: wall or rail between two steps
var water_fn := Callable()         # (p) -> how high the water stands there, -INF where there is none
var fires_fn := Callable()         # () -> [{at, r}]: what burns on the floor (ThrownWorks.fires)
var load_fn := Callable()          # (p) -> {id, trap, pos}: a set trap's plate there, {} for none
var spring_fn := Callable()        # (load) -> bool: lets it go (LivingValley: once, for everyone)
var free_at := 0.0                 # when one of these foes may next try it on the hero
var _seen := {}                    # actor -> [clock, danger]


static func doc() -> Dictionary:
	return CombatData.combat("place")


static func part(name: String) -> Dictionary:
	return doc().get(name, {})


static func num(name: String, key: String, def := 0.0) -> float:
	return float(part(name).get(key, def))


static func word(key: String, who := "") -> String:
	var w := String(part("words").get(key, ""))
	if not w.contains("%s"):
		return w
	var said := who if who.begins_with("the ") or who.begins_with("Ser ") or who == "" else "the " + who.to_lower()
	return w % (said.substr(0, 1).to_upper() + said.substr(1))


static func kind_row(kind: String) -> Dictionary:
	return part("kinds").get(kind, {})


## What one of this archetype has nothing to fear from.
static func spares(archetype: String, kind: String) -> bool:
	return (part("nature").get(kind, []) as Array).has(archetype)


static func has_wits(archetype: String) -> bool:
	return (part("drive").get("wits", []) as Array).has(archetype)


## The part of his whole health it takes. `strong`: a master, a chief, a giant. `armour`: 0..1, it drags him down in water.
static func share(d: Dictionary, strong := false, armour := 0.0) -> float:
	if strong:
		return num("strong", "share", 0.08)
	var r := kind_row(String(d.kind))
	if String(d.kind) == "edge":
		return maxf(float(r.get("least", 0.2)), float(d.drop) * float(r.get("per_m", 0.17)))
	return float(r.get("share", 0.2)) + armour * float(r.get("armour", 0.0))


## The first danger within `metres` of `feet` on the way `dir`: {kind, at, drop, d}, {} when there is none or a wall or a
## rail comes before it. `at`: where he ends; `drop`: how far below his feet; `d`: how far off it begins.
func ahead(feet: Vector3, dir: Vector3, metres: float) -> Dictionary:
	var way := Vector3(dir.x, 0.0, dir.z)
	if not floor_fn.is_valid() or way.length_squared() < 1e-6 or metres <= 0.0:
		return {}
	way = way.normalized()
	var here: Dictionary = floor_fn.call(feet + Vector3(0.0, 0.3, 0.0))
	if here.is_empty() or absf(float(here.y) - feet.y) > 0.9:
		return {}                                  # he stands on something this ground knows nothing of (a bridge, a cart)
	var step := num("read", "step_m", 0.25)
	var back := maxi(1, roundi(num("read", "run_m", 0.75) / step))
	var edge := num("read", "edge_m", 1.5)
	var ys: Array[float] = [float(here.y)]
	var p := Vector3(feet.x, float(here.y), feet.z)
	for i in range(1, ceili(metres / step) + 1):
		var gone := minf(float(i) * step, metres)
		var q := Vector3(feet.x, ys[-1], feet.z) + way * gone
		if barred_fn.is_valid() and bool(barred_fn.call(p, q)):
			return {}
		var fl: Dictionary = floor_fn.call(q + Vector3(0.0, 0.3, 0.0))
		if fl.is_empty():
			return {}
		q.y = float(fl.y)
		var from := ys[maxi(0, ys.size() - back)]
		var hot := burning(q)
		if not hot.is_empty() and burning(feet).is_empty():
			return {"kind": "fire", "at": q, "drop": 0.0, "d": gone}
		if bool(fl.get("lava", false)):
			return {"kind": "lava", "at": q, "drop": maxf(0.0, from - q.y), "d": gone}
		var wet := depth(q)
		if wet >= num("read", "deep_m", 1.1) and q.y + wet < from + 0.6:
			return {"kind": "water", "at": q, "drop": maxf(0.0, from - q.y - wet), "d": gone, "deep": wet}
		if from - q.y >= edge:
			return _foot(q, way, from, gone)
		if load_fn.is_valid():
			var l: Dictionary = load_fn.call(q)
			if not l.is_empty() and (kind_row("load").get("traps", []) as Array).has(String(l.get("trap", ""))):
				return {"kind": "load", "at": q, "drop": 0.0, "d": gone, "load": l}
		ys.append(q.y)
		p = q
	return {}


## Over an edge: down to where the slope under it ends, and into what lies there.
func _foot(q: Vector3, way: Vector3, from: float, gone: float) -> Dictionary:
	var low := q
	var step := num("read", "step_m", 0.25)
	for i in range(1, ceili(num("read", "below_m", 3.0) / step) + 1):
		var n := low + way * step
		if barred_fn.is_valid() and bool(barred_fn.call(low, n)):
			break
		var fl: Dictionary = floor_fn.call(n + Vector3(0.0, 0.1, 0.0))
		if fl.is_empty() or float(fl.y) > low.y - step * 0.7:
			break                                    # flatter than a slide: here he stops
		low = Vector3(n.x, float(fl.y), n.z)
	var at_foot: Dictionary = floor_fn.call(low + Vector3(0.0, 0.1, 0.0))
	if bool(at_foot.get("lava", false)):
		return {"kind": "lava", "at": low, "drop": from - low.y, "d": gone}
	var wet := depth(low)
	if wet >= num("read", "deep_m", 1.1):
		return {"kind": "water", "at": low, "drop": maxf(0.0, from - low.y - wet), "d": gone, "deep": wet}
	return {"kind": "edge", "at": low, "drop": from - low.y, "d": gone}


func depth(p: Vector3) -> float:
	if not water_fn.is_valid():
		return 0.0
	var y := float(water_fn.call(p + Vector3(0.0, 0.05, 0.0)))
	return maxf(0.0, y - p.y) if is_finite(y) else 0.0


## The fire on the floor that holds `p`, {} for none.
func burning(p: Vector3, wide := 0.1) -> Dictionary:
	if fires_fn.is_valid():
		for f: Dictionary in fires_fn.call():
			var at: Vector3 = f.at
			if Vector2(p.x - at.x, p.z - at.z).length() < float(f.r) + wide and absf(p.y - at.y) < 0.9:
				return f
	return {}


## May he take this step of his own accord? Not into a fire, and with `ground` not into deep water nor off an edge. One who
## is in it already may go where he likes.
func keeps(from: Vector3, to: Vector3, ground: bool) -> bool:
	if not burning(to, 0.3).is_empty() and burning(from, 0.3).is_empty():
		return false
	if not ground or not floor_fn.is_valid():
		return true
	var way := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if way.length_squared() < 1e-8:
		return true
	var here: Dictionary = floor_fn.call(from + Vector3(0.0, 0.3, 0.0))
	var next := to + way.normalized() * 0.4
	var fl: Dictionary = floor_fn.call(next + Vector3(0.0, 0.3, 0.0))
	if here.is_empty() or fl.is_empty():
		return true
	if float(here.y) - float(fl.y) >= num("read", "edge_m", 1.5) * 0.7:
		return false
	# (and not down a slope that `ahead` calls an edge: so much lower within run_m)
	var run: Dictionary = floor_fn.call(from + way.normalized() * num("read", "run_m", 0.75) + Vector3(0.0, 0.3, 0.0))
	if not run.is_empty() and float(here.y) - float(run.y) >= num("read", "edge_m", 1.5):
		return false
	var deep := num("read", "deep_m", 1.1)
	return depth(Vector3(next.x, float(fl.y), next.z)) < deep or depth(Vector3(from.x, float(here.y), from.z)) >= deep


## His step, turned aside until it keeps clear of what would hurt him; where he stands when no way does.
func step(from: Vector3, to: Vector3, ground: bool) -> Vector3:
	if keeps(from, to, ground):
		return to
	var way := Vector3(to.x - from.x, 0.0, to.z - from.z)
	for a: float in [0.8, -0.8, 1.6, -1.6]:
		var t := from + way.rotated(Vector3.UP, a)
		if keeps(from, t, ground):
			return t
	return from


## Where the hero stands badly: the way (flat, unit) from him to the nearest danger within press_m, ZERO for none. Read
## again every look_s.
func bad_side(who: Object, feet: Vector3, clock: float) -> Vector3:
	var key := who.get_instance_id()
	var had: Array = _seen.get(key, [-INF, Vector3.ZERO])
	if clock - float(had[0]) < num("drive", "look_s", 0.5) and clock >= float(had[0]):
		return had[1]
	var best := Vector3.ZERO
	var bd := INF
	for i in 8:
		var way := Vector3(sin(i * TAU / 8.0), 0.0, cos(i * TAU / 8.0))
		var d := ahead(feet, way, num("drive", "press_m", 2.5))
		if not d.is_empty() and float(d.d) < bd:
			bd = float(d.d)
			best = way
	_seen[key] = [clock, best]
	return best


# ------------------------------------------------------------------ a body that has gone over

## {t, to, drop, down, whole}: `to` is where it lies, `whole` how long until it is up again.
static func over(d: Dictionary) -> Dictionary:
	var to: Vector3 = d.at
	var drop := float(d.drop)
	match String(d.kind):
		"water":
			to.y += maxf(0.0, float(d.get("deep", 1.1)) - 1.1)      # his head comes up again
			drop += 1.1
		"lava":
			to.y -= 0.3
	var down := sqrt(2.0 * maxf(drop, 0.3) / 12.0) + 0.1
	return {"t": 0.0, "to": to, "down": down, "whole": down + num("fall", "lie_s", 1.1) + num("fall", "climb_s", 1.1)}


static func over_at(o: Dictionary, from: Vector3, alive: bool) -> Vector3:
	var to: Vector3 = o.to
	var t := float(o.t)
	var down := float(o.down)
	if t < down:
		var k := t / down
		var out := from.lerp(to, minf(1.0, k * 1.6))
		out.y = lerpf(from.y, to.y, k * k)
		return out
	var up := (t - (float(o.whole) - num("fall", "climb_s", 1.1))) / num("fall", "climb_s", 1.1)
	if not alive or up <= 0.0:
		return to
	var rise := to.lerp(from, smoothstep(0.7, 1.0, up))
	rise.y = lerpf(to.y, from.y, smoothstep(0.0, 0.8, up))
	return rise
