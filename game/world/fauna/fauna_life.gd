class_name FaunaLife
extends RefCounted
## What a wild beast does beside standing in its field: where it lives (in the water, on the shore), where it drinks, when
## it sleeps, whether it has young with it, whether it stands its ground. The rules are a kind's `life` block in
## data/themes/fantasy/lands/fauna.json:
##
##   "life": {"home": "water" | "shore",        only cells with water have it, and it is placed there; `swim` is its clip there
##            "drinks": [[from, to], ...],       hours at which it goes to the water, if there is any within DRINK_M
##            "sleeps": [[from, to], ...],       hours at which it lies asleep where it lives (it notices one much later)
##            "young": {"creature": id, "n": [lo, hi], "chance": 0..1, "seasons": [0, 1]},     with it in these seasons (0 spring .. 3 winter)
##            "stand_m": 14, "back_m": 5}        it stands its ground inside stand_m (clip `threat`) and gives way at back_m
##
## place(), drink_at() and young() are pure in (seed, cell) and run on the worker with the cell's plan, once. doing() and
## step() are asked only for a group that is being drawn. Nothing here keeps a list or a clock.

const DRINK_M := 60.0
const BY_WATER_K := 6.0                     # in a cell with water, what lives by the water is so much likelier than its weight says
const CALM_S := 45.0                       # after a fright, before it goes about its day again
const DEEP_M := 0.35                       # water a swimmer floats in


static func life(kd: Dictionary) -> Dictionary:
	return kd.get("life", {}) as Dictionary


## Metres to the nearest water's edge at `p`, below 0 in it.
static func to_water(f: RegionFauna, p: Vector2) -> float:
	return (f.design._query_river_info(p.x, p.y) as Vector2).x


static func depth(f: RegionFauna, p: Vector2) -> float:
	return f.design.water_at(p.x, p.y) - f.design.sample_height(p.x, p.y)


## The first point on the way from `c` straight to the nearest water that is at least `deep` under it (0.02: the wet edge
## itself), and the last dry one before it: [wet, dry], or [] with no water within `reach`.
static func water_from(f: RegionFauna, c: Vector2, reach: float, deep: float) -> Array:
	var e := to_water(f, c)
	if e > reach:
		return []
	var g := Vector2(to_water(f, c + Vector2(1.0, 0.0)) - to_water(f, c - Vector2(1.0, 0.0)), to_water(f, c + Vector2(0.0, 1.0)) - to_water(f, c - Vector2(0.0, 1.0)))
	if g.length() < 0.05:
		return []
	g = -g.normalized()
	var dry := c
	var p := c
	for i in int(maxf(e, 0.0) + 16.0):
		if depth(f, p) >= deep:
			return [p, dry]
		if depth(f, p) < 0.02:
			dry = p
		p += g
	return []


## Where a kind that lives by or on the water is put, near `q`: Vector2.INF when that is nowhere it may be.
static func place(f: RegionFauna, home: String, q: Vector2) -> Vector2:
	var w := water_from(f, q, f.cell_m, DEEP_M if home == "water" else 0.02)
	if w.is_empty():
		return Vector2.INF
	var p: Vector2 = w[0] if home == "water" else w[1]
	return p if f.air_ok(p) and p.distance_to(q) < f.cell_m * 1.4 else Vector2.INF


## The step from a herd's place to where it drinks, or Vector2.ZERO: no water near, or a road or a house at it.
static func drink_at(f: RegionFauna, kd: Dictionary, c: Vector2) -> Vector2:
	if not life(kd).has("drinks"):
		return Vector2.ZERO
	var w := water_from(f, c, DRINK_M, 0.02)
	if w.is_empty() or not f.air_ok(w[1] as Vector2) or (f.design._query_road_info((w[1] as Vector2).x, (w[1] as Vector2).y) as Vector2).x < 2.0:
		return Vector2.ZERO
	return (w[1] as Vector2) - c


## How many young go with a group: `u` its own draw, `n` another.
static func young_n(kd: Dictionary, u: float, n: float) -> int:
	var y := life(kd).get("young", {}) as Dictionary
	if y.is_empty() or u >= float(y.get("chance", 0.5)):
		return 0
	var r: Array = y.get("n", [1, 2])
	return int(r[0]) + int(floorf(n * float(int(r[1]) - int(r[0]) + 1)))


## Whether the young are about at this time of the year.
static func young_now(kd: Dictionary) -> bool:
	var at: Array = (life(kd).get("young", {}) as Dictionary).get("seasons", [])
	return at.is_empty() or MonsterLook.season < 0 or at.has(float(MonsterLook.season)) or at.has(MonsterLook.season)


static func _in(hours: Variant, h: float) -> bool:
	for w: Array in (hours as Array if hours is Array else []):
		if (h >= float(w[0]) and h < float(w[1])) if float(w[0]) <= float(w[1]) else (h >= float(w[0]) or h < float(w[1])):
			return true
	return false


## "feed", "drink" or "sleep" at an hour of the day; `u` (the group's own) spreads the herds by up to half an hour.
static func doing(g: Dictionary, kd: Dictionary, hour: float) -> String:
	var lf := life(kd)
	if lf.is_empty():
		return "feed"
	var h := fposmod(hour + (float(g.get("u", 0.5)) - 0.5), 24.0)
	if _in(lf.get("sleeps"), h):
		return "sleep"
	return "drink" if _in(lf.get("drinks"), h) and (g.get("drink", Vector2.ZERO) as Vector2) != Vector2.ZERO else "feed"


## Whether it stands its ground against one `near` metres away: "stand", "back" (it gives way) or "" (it is not the kind).
static func stands(kd: Dictionary, near: float) -> String:
	var lf := life(kd)
	if not lf.has("stand_m"):
		return ""
	return "back" if near <= float(lf.get("back_m", 5.0)) else ("stand" if near <= float(lf["stand_m"]) else "")


## Sends a herd that is at peace to where it is at this hour: at a walk while one looks on, at once when it has just come
## into view (`first`).
static func step(g: Dictionary, hs: Dictionary, kd: Dictionary, hour: float, now: float, first: bool) -> void:
	var what := doing(g, kd, hour)
	hs["doing"] = what
	if bool(hs["moving"]) or bool(hs["wary"]) or now < float(hs.get("calm_at", 0.0)):
		return
	var to: Vector2 = g.get("drink", Vector2.ZERO) if what == "drink" else Vector2.ZERO
	if (hs["off"] as Vector2).distance_to(to) < 1.0:
		return
	if first:
		hs["off"] = to
		return
	hs["from"] = hs["off"]
	hs["to"] = to
	hs["t"] = 0.0
	hs["moving"] = true
	hs["slow"] = true
