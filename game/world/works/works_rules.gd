class_name WorksRules
extends RefCounted
## Lane DG build (docs/cloud/dg/BUILD.md): the rules of what a player builds piece by piece, as pure functions on
## records: the bay grid, snapping, what leans on what, and which pieces make a house. No world, no nodes, no state.
##
## Lengths are whole quarter metres (Q), the earth's own 0.25 m cell (CONTRACT.md), so a save holds whole numbers and
## a piece stands exactly on a terrace. A piece's module is 2 m = 8 Q = two of the cottage grammar's 1 m bays.
##   record {id, kind, form, mat, x, y, z (Q), rot (0..3), foot (Q the footing goes down), step (door: bit 1 a step
##           outside, bit 2 one inside), tick, place (the valley's settlement)}
##   edge pieces (wall, door, fence): x, z is the middle of the 2 m run; rot 0/2 runs along x, 1/3 along z; the
##           outside is +z, +x, -z, -x for rot 0..3 (ValleySitePlan's quarter turns)
##   cell pieces (roof, hearth, bed): x, z is the middle of the 2 x 2 m square; rot is the side it opens to
## Pieces whose runs fall on the same 2 m lattice (`phase`) share posts, corners and roofs.

const MOD := 8                       # Q in a module (2 m)
const HALF := 4
const Q_M := 0.25
const KINDS: Array[String] = ["wall", "door", "roof", "hearth", "fence", "bed"]
const EDGE_KINDS: Array[String] = ["wall", "door", "fence"]
const FRAME_KINDS: Array[String] = ["wall", "door", "roof"]          # what stands on one level and carries the rest
const FORMS: Array[String] = ["", "window"]
const MATS: Array[String] = ["timber", "stone"]
const ROOF_REACH := 2                # a roof square leans on a wall at most this many squares away
const MAX_SPAN := 8                  # modules a frame may run in one direction (16 m)


static func is_edge(kind: String) -> bool:
	return EDGE_KINDS.has(kind)


static func is_frame(kind: String) -> bool:
	return FRAME_KINDS.has(kind)


## The way out of an edge piece, or the open side of a cell piece.
static func out_of(rot: int) -> Vector2i:
	var r := rot & 3
	if r == 1:
		return Vector2i(1, 0)
	if r == 2:
		return Vector2i(0, -1)
	if r == 3:
		return Vector2i(-1, 0)
	return Vector2i(0, 1)


static func along_x(rot: int) -> bool:
	return (rot & 1) == 0


## Where a piece lies against the 2 m lattice: pieces of one phase share nodes.
static func phase(kind: String, rot: int, x: int, z: int) -> Vector2i:
	if is_edge(kind):
		return Vector2i(posmod(x - HALF, MOD), posmod(z, MOD)) if along_x(rot) else Vector2i(posmod(x, MOD), posmod(z - HALF, MOD))
	return Vector2i(posmod(x - HALF, MOD), posmod(z - HALF, MOD))


static func phase_of(rec: Dictionary) -> Vector2i:
	return phase(String(rec["kind"]), int(rec["rot"]), int(rec["x"]), int(rec["z"]))


static func _div(a: int, b: int) -> int:
	return floori(float(a) / float(b))


## An edge piece's place on its lattice: (i, j, axis): from node (i, j) along x (axis 0) or z (axis 1).
static func edge_key(rec: Dictionary) -> Vector3i:
	var p := phase_of(rec)
	var x := int(rec["x"])
	var z := int(rec["z"])
	if along_x(int(rec["rot"])):
		return Vector3i(_div(x - HALF - p.x, MOD), _div(z - p.y, MOD), 0)
	return Vector3i(_div(x - p.x, MOD), _div(z - HALF - p.y, MOD), 1)


## A cell piece's square on its lattice.
static func cell_key(rec: Dictionary) -> Vector2i:
	var p := phase_of(rec)
	return Vector2i(_div(int(rec["x"]) - HALF - p.x, MOD), _div(int(rec["z"]) - HALF - p.y, MOD))


## The four edges round a square: north (-z), south, west, east.
static func edges_of(c: Vector2i) -> Array[Vector3i]:
	return [Vector3i(c.x, c.y, 0), Vector3i(c.x, c.y + 1, 0), Vector3i(c.x, c.y, 1), Vector3i(c.x + 1, c.y, 1)] as Array[Vector3i]


## The squares either side of an edge.
static func cells_of(e: Vector3i) -> Array[Vector2i]:
	if e.z == 0:
		return [Vector2i(e.x, e.y - 1), Vector2i(e.x, e.y)] as Array[Vector2i]
	return [Vector2i(e.x - 1, e.y), Vector2i(e.x, e.y)] as Array[Vector2i]


## The piece's ground, in Q.
static func rect_of(kind: String, rot: int, x: int, z: int) -> Rect2:
	if is_edge(kind):
		if along_x(rot):
			return Rect2(float(x - HALF), float(z) - 0.5, float(MOD), 1.0)
		return Rect2(float(x) - 0.5, float(z - HALF), 1.0, float(MOD))
	return Rect2(float(x - HALF), float(z - HALF), float(MOD), float(MOD))


static func rect_of_rec(rec: Dictionary) -> Rect2:
	return rect_of(String(rec["kind"]), int(rec["rot"]), int(rec["x"]), int(rec["z"]))


## The same in metres.
static func rect_m(rec: Dictionary) -> Rect2:
	var r := rect_of_rec(rec)
	return Rect2(r.position * Q_M, r.size * Q_M)


## Ground samples under a piece (metres), one a quarter-metre cell, at the cells' middles. For an edge piece the
## even ones lie on the -x / -z side of its line, the odd ones on the other.
static func samples(kind: String, rot: int, x: int, z: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if is_edge(kind):
		for k in MOD:
			for side: int in [-1, 0]:
				var u := float(k - HALF) + 0.5
				var w := float(side) + 0.5
				out.append((Vector2(float(x) + u, float(z) + w) if along_x(rot) else Vector2(float(x) + w, float(z) + u)) * Q_M)
		return out
	for i in MOD:
		for j in MOD:
			out.append(Vector2(float(x - HALF + i) + 0.5, float(z - HALF + j) + 0.5) * Q_M)
	return out


# ------------------------------------------------------------------ snapping

## The piece of `recs` whose lattice a new piece near `at` (metres) joins: the nearest within `reach_m`; {} for none.
## A frame piece (wall, door, roof) only joins the frame of a house; the others join any.
static func anchor_near(recs: Array, kind: String, at: Vector3, reach_m: float) -> Dictionary:
	var best := {}
	var best_d := reach_m
	for r_v: Variant in recs:
		var r: Dictionary = r_v
		var k := String(r["kind"])
		if k == "fence" and kind != "fence":
			continue
		if is_frame(kind) and not is_frame(k):
			continue
		var d := Vector2(float(int(r["x"])) * Q_M - at.x, float(int(r["z"])) * Q_M - at.z).length()
		if not is_frame(k):
			d += 0.75                       # the frame draws a new piece before a bed or a hearth inside it does
		if d < best_d and absf(float(int(r["y"])) * Q_M - at.y) < 3.5:
			best_d = d
			best = r
	return best


## Where a piece of `kind` turned `rot` stands when the player looks at `at` (metres): (x, z) in Q, on `anchor`'s
## lattice, or on the ground's own quarter metres with no anchor.
static func snap(kind: String, rot: int, at: Vector3, anchor: Dictionary) -> Vector2i:
	var qx := at.x / Q_M
	var qz := at.z / Q_M
	if anchor.is_empty():
		return Vector2i(roundi(qx), roundi(qz))
	var p := phase_of(anchor)
	if is_edge(kind):
		if along_x(rot):
			return Vector2i(_floor_mod(qx - float(p.x)) + p.x + HALF, _round_mod(qz - float(p.y)) + p.y)
		return Vector2i(_round_mod(qx - float(p.x)) + p.x, _floor_mod(qz - float(p.y)) + p.y + HALF)
	return Vector2i(_floor_mod(qx - float(p.x)) + p.x + HALF, _floor_mod(qz - float(p.y)) + p.y + HALF)


static func _floor_mod(v: float) -> int:
	return floori(v / float(MOD)) * MOD


static func _round_mod(v: float) -> int:
	return roundi(v / float(MOD)) * MOD


# ------------------------------------------------------------------ what stands together

## The pieces that touch one another on one lattice, as lists; each is drawn as one thing. Fences stand alone.
static func clusters(recs: Array) -> Array[Array]:
	var by_phase: Dictionary = {}
	for r_v: Variant in recs:
		var r: Dictionary = r_v
		if String(r["kind"]) == "fence":
			continue
		var p := phase_of(r)
		if not by_phase.has(p):
			by_phase[p] = []
		(by_phase[p] as Array).append(r)
	var out: Array[Array] = []
	for p_v: Variant in by_phase.keys():
		var left: Array = by_phase[p_v]
		while not left.is_empty():
			var group: Array = [left.pop_back()]
			var i := 0
			while i < group.size():
				var a: Dictionary = group[i]
				for k in range(left.size() - 1, -1, -1):
					if touches(a, left[k] as Dictionary):
						group.append(left[k])
						left.remove_at(k)
				i += 1
			group.sort_custom(_by_id)
			out.append(group)
	out.sort_custom(_by_first_id)
	return out


static func _by_id(a: Dictionary, b: Dictionary) -> bool:
	return int(a["id"]) < int(b["id"])


static func _by_first_id(a: Array, b: Array) -> bool:
	return int((a[0] as Dictionary)["id"]) < int((b[0] as Dictionary)["id"])


## Two pieces of one lattice touch where their grounds meet and their levels are within a wall's height.
static func touches(a: Dictionary, b: Dictionary) -> bool:
	if phase_of(a) != phase_of(b) or absi(int(a["y"]) - int(b["y"])) > 8:
		return false
	return rect_of_rec(a).grow(0.6).intersects(rect_of_rec(b))


## A new piece's frame would run further than MAX_SPAN modules.
static func too_long(recs: Array, rec: Dictionary) -> bool:
	if String(rec["kind"]) == "fence":
		return false
	var all := recs.duplicate()
	all.append(rec)
	for g: Array in clusters(all):
		if not g.has(rec):
			continue
		var box := rect_of_rec(rec)
		for r: Dictionary in g:
			box = box.merge(rect_of_rec(r))
		return box.size.x > float(MAX_SPAN * MOD) + 1.5 or box.size.y > float(MAX_SPAN * MOD) + 1.5
	return false


## The piece of `recs` that is already where `rec` would stand; {} when the place is free. On one lattice two edges
## clash on the same edge and two cell pieces of a sort in the same square; off it, where their grounds overlap.
static func clash(recs: Array, rec: Dictionary) -> Dictionary:
	var kind := String(rec["kind"])
	var mine := rect_of_rec(rec).grow(0.0 if is_edge(kind) else -0.6)
	for r_v: Variant in recs:
		var r: Dictionary = r_v
		var k := String(r["kind"])
		if absi(int(r["y"]) - int(rec["y"])) > 10:
			continue
		if phase_of(r) == phase_of(rec):
			if is_edge(kind) and is_edge(k):
				if edge_key(r) == edge_key(rec):
					return r
			elif not is_edge(kind) and not is_edge(k) and (kind == "roof") == (k == "roof"):
				if cell_key(r) == cell_key(rec):
					return r
			continue
		if mine.intersects(rect_of_rec(r).grow(0.0 if is_edge(k) else -0.6)):
			return r
	return {}


# ------------------------------------------------------------------ what leans on what

## The roof squares of `recs` that no wall carries: a square is carried when a wall or a door of its frame stands on
## one of its edges, or when a carried square lies fewer than ROOF_REACH squares from it over roof.
static func unheld_roofs(recs: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for fr: Dictionary in frames(recs):
		var roofs: Dictionary = fr["roofs"]
		var edges: Dictionary = fr["edges"]
		var held: Dictionary = {}
		var ring: Array[Vector2i] = []
		for c: Vector2i in roofs.keys():
			for e in edges_of(c):
				if edges.has(e):
					held[c] = true
					ring.append(c)
					break
		for _k in ROOF_REACH - 1:
			var next: Array[Vector2i] = []
			for c2 in ring:
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if roofs.has(c2 + d) and not held.has(c2 + d):
						held[c2 + d] = true
						next.append(c2 + d)
			ring = next
		for c3: Vector2i in roofs.keys():
			if not held.has(c3):
				out.append(roofs[c3])
	return out


## The frames in `recs`: pieces of one lattice and one level: [{phase, y, edges {Vector3i: rec}, roofs {Vector2i: rec}}].
static func frames(recs: Array) -> Array[Dictionary]:
	var by: Dictionary = {}
	for r_v: Variant in recs:
		var r: Dictionary = r_v
		var k := String(r["kind"])
		if not is_frame(k):
			continue
		var p := phase_of(r)
		var key := Vector3i(p.x, int(r["y"]), p.y)
		if not by.has(key):
			by[key] = {"phase": p, "y": int(r["y"]), "edges": {}, "roofs": {}}
		if k == "roof":
			((by[key] as Dictionary)["roofs"] as Dictionary)[cell_key(r)] = r
		else:
			((by[key] as Dictionary)["edges"] as Dictionary)[edge_key(r)] = r
	var out: Array[Dictionary] = []
	var keys := by.keys()
	keys.sort()
	for k_v: Variant in keys:
		out.append(by[k_v])
	return out


# ------------------------------------------------------------------ houses, by geometry

## The houses in `recs`, judged by what stands (never by a flag): floor that walls and doors close all round, a roof
## over all of it, and a door between it and the open. Rooms that share a wall are one house.
## [{id, centre: Vector3, half: Vector2, pieces: [id], roofed, door, hearth, cells: [Vector2i], phase, y}]; `id` is
## the lowest id among the house's walls and doors. `whole` false gives every closed floor, roofed or not.
static func buildings(recs: Array, whole := true) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for fr: Dictionary in frames(recs):
		for h: Dictionary in _houses_of(fr, recs):
			if not whole or (bool(h["roofed"]) and bool(h["door"])):
				out.append(h)
	out.sort_custom(_by_id)
	return out


static func _houses_of(fr: Dictionary, recs: Array) -> Array[Dictionary]:
	var edges: Dictionary = fr["edges"]
	var out: Array[Dictionary] = []
	if edges.is_empty():
		return out
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for e: Vector3i in edges.keys():
		for c in cells_of(e):
			lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
			hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	lo -= Vector2i.ONE
	hi += Vector2i.ONE
	var box := Rect2i(lo, hi - lo + Vector2i.ONE)
	# The open: every square a walk from beyond the walls reaches.
	var open: Dictionary = {lo: true}
	var ring: Array[Vector2i] = [lo]
	while not ring.is_empty():
		var c0: Vector2i = ring.pop_back()
		var es := edges_of(c0)
		var nb: Array[Vector2i] = [c0 + Vector2i(0, -1), c0 + Vector2i(0, 1), c0 + Vector2i(-1, 0), c0 + Vector2i(1, 0)]
		for i in 4:
			if box.has_point(nb[i]) and not open.has(nb[i]) and not edges.has(es[i]):
				open[nb[i]] = true
				ring.append(nb[i])
	var seen: Dictionary = {}
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var s := Vector2i(x, z)
			if open.has(s) or seen.has(s):
				continue
			var cells: Array[Vector2i] = [s]
			seen[s] = true
			var k := 0
			while k < cells.size():                  # through inner walls as well: rooms side by side are one house
				for d: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
					var n := cells[k] + d
					if box.has_point(n) and not open.has(n) and not seen.has(n):
						seen[n] = true
						cells.append(n)
				k += 1
			out.append(_house(fr, cells, open, recs))
	return out


static func _house(fr: Dictionary, cells: Array[Vector2i], open: Dictionary, recs: Array) -> Dictionary:
	var edges: Dictionary = fr["edges"]
	var roofs: Dictionary = fr["roofs"]
	var p: Vector2i = fr["phase"]
	var y := int(fr["y"])
	var ids: Array[int] = []
	var roofed := true
	var door := false
	var hearth := false
	var first := 1 << 40
	var a := cells[0]
	var b := cells[0]
	for c in cells:
		a = Vector2i(mini(a.x, c.x), mini(a.y, c.y))
		b = Vector2i(maxi(b.x, c.x), maxi(b.y, c.y))
		if roofs.has(c):
			ids.append(int((roofs[c] as Dictionary)["id"]))
		else:
			roofed = false
		for e in edges_of(c):
			if not edges.has(e):
				continue
			var r: Dictionary = edges[e]
			var id := int(r["id"])
			if not ids.has(id):
				ids.append(id)
			first = mini(first, id)
			if String(r["kind"]) == "door":
				for side in cells_of(e):
					if open.has(side):
						door = true
	for r_v: Variant in recs:
		var f: Dictionary = r_v
		var k := String(f["kind"])
		if (k == "hearth" or k == "bed") and phase_of(f) == p and absi(int(f["y"]) - y) <= 3 and cells.has(cell_key(f)):
			ids.append(int(f["id"]))
			hearth = hearth or k == "hearth"
	ids.sort()
	var x0 := float(p.x + a.x * MOD) * Q_M
	var z0 := float(p.y + a.y * MOD) * Q_M
	var x1 := float(p.x + (b.x + 1) * MOD) * Q_M
	var z1 := float(p.y + (b.y + 1) * MOD) * Q_M
	return {"id": first, "centre": Vector3((x0 + x1) * 0.5, float(y) * Q_M, (z0 + z1) * 0.5), "half": Vector2((x1 - x0) * 0.5, (z1 - z0) * 0.5),
		"pieces": ids, "roofed": roofed, "door": door, "hearth": hearth, "cells": cells, "phase": p, "y": y}


## The house of `houses` whose floor holds `at` (metres), {} for none.
static func house_at(houses: Array[Dictionary], at: Vector3) -> Dictionary:
	for h: Dictionary in houses:
		var p: Vector2i = h["phase"]
		var c := Vector2i(floori((at.x / Q_M - float(p.x)) / float(MOD)), floori((at.z / Q_M - float(p.y)) / float(MOD)))
		if (h["cells"] as Array).has(c) and absf(at.y - float(int(h["y"])) * Q_M) < 2.4:
			return h
	return {}


# ------------------------------------------------------------------ goods

## What taking a piece down gives back of its `cost`: `frac` of each good, whole measures, rounded down.
static func back_of(cost: Dictionary, frac: float) -> Dictionary:
	var out := {}
	for g: Variant in cost.keys():
		var n := floori(float(int(cost[g])) * clampf(frac, 0.0, 1.0) + 0.0001)
		if n > 0:
			out[String(g)] = n
	return out


# ------------------------------------------------------------------ a record's shape

static func make(id: int, kind: String, form: String, mat: String, x: int, y: int, z: int, rot: int, foot: int, step: int, tick: int, place: int) -> Dictionary:
	return {"id": id, "kind": kind, "form": form, "mat": mat, "x": x, "y": y, "z": z, "rot": rot & 3, "foot": foot, "step": step,
		"tick": tick, "place": place}


static func _whole(v: Variant) -> bool:
	return (v is int) or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))


## "" when `d` is a piece's record, else what is wrong with it.
static func validate(d: Dictionary) -> String:
	if not KINDS.has(str(d.get("kind", ""))):
		return "unknown kind %s" % str(d.get("kind", ""))
	if not FORMS.has(str(d.get("form", ""))):
		return "unknown form %s" % str(d.get("form", ""))
	if not MATS.has(str(d.get("mat", ""))):
		return "unknown mat %s" % str(d.get("mat", ""))
	for k: String in ["id", "x", "y", "z", "rot", "foot", "step", "tick", "place"]:
		if not _whole(d.get(k, null)):
			return "%s must be a whole number" % k
	if int(d["id"]) < 1 or int(d["rot"]) < 0 or int(d["rot"]) > 3 or int(d["foot"]) < 0 or int(d["foot"]) > 16 or int(d["step"]) < 0 or int(d["step"]) > 3:
		return "id, rot, foot or step out of range"
	if absi(int(d["x"])) > 200000 or absi(int(d["z"])) > 200000 or absi(int(d["y"])) > 20000:
		return "a place out of the world"
	return ""


## `d` with every number whole (a save's JSON gives floats).
static func canonical(d: Dictionary) -> Dictionary:
	return make(int(d["id"]), String(d["kind"]), String(d["form"]), String(d["mat"]), int(d["x"]), int(d["y"]), int(d["z"]), int(d["rot"]), int(d["foot"]),
		int(d["step"]), int(d["tick"]), int(d["place"]))
