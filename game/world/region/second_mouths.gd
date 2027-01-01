extends RefCounted
## Where a dungeon lets him out that is not where he came in (country number 5 on): a robbers' hole behind the mound, or a shaft
## up the slope, by what lies below (BELOW). One row a dungeon at most, in RegionDesign.second_mouths, the same at every start:
##   {site, kind: "hole" | "shaft", pos (where he stands), facing (a quarter turn: away from the piece, the way he walks off), rot, y, pad,
##    keep_rects (his 3 x 3 m and the piece's ground behind him), keep_clear, walk (spot, bend, the mouth's gate)}
## and a site of kind "second_mouth" in design.sites, its `parts` empty: what stands there is the dungeons' own.
## Planned by RegionSites.plan after houses, roads and set pieces, before the wild places, which keep off it as trees and rocks do.

const F := preload("res://world/region/region_page_field.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const BELOW := {"cave": "shaft", "mine": "shaft", "beast_nest": "shaft", "insect_hive": "shaft", "lair": "shaft", "warren": "shaft", "siege_tunnel": "shaft",      # theme-lint: ok (ids of dungeon kinds)
	"barrow": "hole", "catacomb": "hole", "crypt": "hole", "vault_library": "hole", "ruin_hideout": "hole"}      # theme-lint: ok (ids of dungeon kinds); every other kind, and one that finds no ground, has none
const HOLE_M: Array[float] = [16.0, 20.0, 25.0, 30.0, 36.0]                          # from the mouth's gate, behind its body
const SHAFT_M: Array[float] = [42.0, 50.0, 60.0, 75.0, 90.0, 110.0, 130.0, 150.0]
const AROUND := 24
const HALF_M := 1.5                  # a level place of 3 x 3 m
const RELIEF_M := 0.75               # as much as the ground may rise across it
const BACK_M := 2.0                  # behind it the piece stands, so deep ...
const BACK_HALF_M := 2.0             # ... and so far to either side
const BACK_RELIEF_M := 1.0           # ... on ground at most so much higher or lower
const UP_M := 2.0                    # a shaft comes out so much higher than the mouth lies ...
const SLOPE_M := 1.5                 # ... on ground that rises or falls so much
const SLOPE_AT_M := 10.0             # ... so far from it
const WATER_M := 6.0
const ROAD_M := 4.0                  # from a road's edge
const YARD_M := 3.0                  # from what stands or is fenced
const STEP_M := 0.7                  # the most the walk to the mouth climbs in a metre
const APRON_M := 2.0


static func plan_into(design: RegionDesign) -> void:
	design.second_mouths = []
	for e: Dictionary in design.entrances:
		var site := site_of(design, "entrance_%s" % String(e["plan_site"]))
		var kind := String(BELOW.get(String(e.get("below", "")), ""))
		if site.is_empty() or kind == "":
			continue
		var row := _row(design, site, String(e["plan_site"]), kind)
		if row.is_empty():
			continue
		design.second_mouths.append(row)
		var kr: Rect2 = row["keep_rects"][0]
		design.sites.append({"id": "second_%s" % row["site"], "kind": "second_mouth", "pos": row["pos"], "rot": row["rot"], "seed": int(site["seed"]),
			"y": row["y"], "half": Vector2(HALF_M, HALF_M), "parts": [], "hedge": PackedVector2Array(), "posts": PackedVector2Array(), "gate": row["pos"],
			"track": PackedVector2Array(), "door": row["pos"], "keep_rects": row["keep_rects"], "keep_clear": row["keep_clear"], "pads": row["pad"],
			"road": "", "reach": kr.size.length()})
		design.site_pads.append_array(row["pad"])


static func site_of(design: RegionDesign, id: String) -> Dictionary:
	for st: Dictionary in design.sites:
		if String(st["id"]) == id:
			return st
	return {}


static func _row(design: RegionDesign, site: Dictionary, id: String, kind: String) -> Dictionary:
	var gate: Vector2 = site["gate"]
	var near := near_of(design, gate, id)
	for ring: float in (HOLE_M if kind == "hole" else SHAFT_M):
		var best := {}
		for k in AROUND:
			var p := (gate + Vector2.from_angle(TAU * float(k) / float(AROUND)) * ring).snapped(Vector2(0.5, 0.5))
			if kind == "hole" and (p - gate).dot((site["pos"] as Vector2) - gate) <= 0.0:
				continue
			if why_not(design, near, site, kind, p) != "":
				continue
			var rise := _relief(design, p)
			if not best.is_empty() and rise.y - rise.x >= float(best["relief"]):
				continue
			var y := snappedf((rise.x + rise.y) * 0.5, 0.25)
			var walk := _walk(design, near, p, gate)
			if walk.is_empty():
				continue
			var rot := SitePlan.quarter((walk[1] - p).normalized())
			if not _back_holds(design, p, rot, y):
				continue
			best = {"pos": p, "walk": walk, "relief": rise.y - rise.x, "y": y, "rot": rot}
		if best.is_empty():
			continue
		var at: Vector2 = best["pos"]
		var pad := PackedFloat64Array([at.x, at.y, 0.0, float(best["y"]), -1.0, HALF_M, HALF_M, APRON_M])
		if not RegionSites.pad_allowed(design, pad):
			continue
		var off := SitePlan.turn(int(best["rot"]), Vector2(0, 1))
		var side := off.orthogonal().abs() * BACK_HALF_M
		var keep := Rect2(at + off * HALF_M + side, Vector2.ZERO).expand(at - off * (HALF_M + BACK_M) - side)
		return {"site": id, "kind": kind, "pos": at, "facing": off, "rot": int(best["rot"]), "y": float(best["y"]), "pad": pad,
			"keep_rects": [keep], "keep_clear": [Vector3(at.x, at.y, HALF_M + 1.5)], "walk": best["walk"]}
	return {}


## The piece's ground behind him neither falls away nor climbs more than it can stand on.
static func _back_holds(design: RegionDesign, p: Vector2, rot: int, y: float) -> bool:
	for v: Vector2 in [Vector2(0, -1), Vector2(-1, -1), Vector2(1, -1)]:
		for deep: float in [HALF_M, HALF_M + BACK_M]:
			var q := p + SitePlan.turn(rot, Vector2(v.x * BACK_HALF_M, -deep))
			if absf(design.design_height(q.x, q.y) - y) > BACK_RELIEF_M:
				return false
	return true


## What lies about a mouth, its own second one left out: {rects, pads: [Rect2 with their aprons], roads: [from, to, half width], grounds}.
static func near_of(design: RegionDesign, gate: Vector2, id: String) -> Dictionary:
	var far := SHAFT_M[-1] + 30.0
	var box := Rect2(gate - Vector2(far, far), Vector2(far, far) * 2.0)
	var out := {"rects": [], "pads": [], "roads": [], "grounds": []}
	for st: Dictionary in design.sites:
		if String(st["id"]) == "second_%s" % id:
			continue
		for r: Rect2 in st.get("keep_rects", []):
			if r.intersects(box):
				(out["rects"] as Array).append(r)
	var own := PackedFloat64Array()
	for row: Dictionary in design.second_mouths:
		if String(row["site"]) == id:
			own = row["pad"]
	for p in range(0, design.site_pads.size(), F.PAD_N):
		var x := design.site_pads[p]
		var z := design.site_pads[p + 1]
		if absf(x - gate.x) > far or absf(z - gate.y) > far or (own.size() > 0 and x == own[0] and z == own[1]):
			continue
		var h := Vector2(design.site_pads[p + 5], design.site_pads[p + 6]) + Vector2.ONE * (maxf(design.site_pads[p + 2], 0.0) + design.site_pads[p + 7])
		(out["pads"] as Array).append(Rect2(Vector2(x, z) - h, h * 2.0))
	for i: int in RegionSites._segments_near(design, box.position.x, box.position.y, box.end.x, box.end.y, 1.0):
		(out["roads"] as Array).append([Vector2(design._sax[i], design._saz[i]), Vector2(design._sbx[i], design._sbz[i]), float(design._shw[i])])
	for rec: Dictionary in design.settlement_recs:
		var g: PackedVector2Array = rec.get("own_ground", PackedVector2Array())
		if g.size() > 2 and (rec["pos"] as Vector2).distance_to(gate) < float(rec["radius"]) * 3.0 + far:
			(out["grounds"] as Array).append(g)
	return out


static func _relief(design: RegionDesign, p: Vector2) -> Vector2:
	var out := Vector2(INF, -INF)
	for q: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var h := design.design_height(p.x + q.x * HALF_M, p.y + q.y * HALF_M)
		out = Vector2(minf(out.x, h), maxf(out.y, h))
	return out


## Why no second mouth may stand at `p`; "" where it may.
static func why_not(design: RegionDesign, near: Dictionary, site: Dictionary, kind: String, p: Vector2) -> String:
	var gate: Vector2 = site["gate"]
	if p.distance_to(gate) < HOLE_M[0] - 1.0:
		return "at the mouth"
	var back := HALF_M + BACK_M
	for r: Rect2 in near["rects"]:
		if r.grow(maxf(YARD_M + HALF_M, back)).has_point(p):
			return "taken"
	for pr: Rect2 in near["pads"]:
		if pr.grow(back).has_point(p):
			return "laid ground"
	for rd: Array in near["roads"]:
		if Geometry2D.get_closest_point_to_segment(p, rd[0], rd[1]).distance_to(p) - float(rd[2]) < ROAD_M + HALF_M:
			return "road"
	for g: PackedVector2Array in near["grounds"]:
		if Geometry2D.is_point_in_polygon(p, g):
			return "town"
	var rise := _relief(design, p)
	if rise.y - rise.x > RELIEF_M:
		return "steep"
	if design.water_at(p.x, p.y) > rise.x or design._query_river_info(p.x, p.y).x < WATER_M:
		return "water"
	if kind == "shaft":
		var h := design.design_height(p.x, p.y)
		if h - float(site["y"]) < UP_M:
			return "low"
		var most := 0.0
		for k in 8:
			var e := p + Vector2.from_angle(TAU * float(k) / 8.0) * SLOPE_AT_M
			most = maxf(most, absf(design.design_height(e.x, e.y) - h))
		if most < SLOPE_M:
			return "level"
	return ""


## The way from the spot to the mouth's gate, straight or round to one side: [spot, bend, gate]; empty where there is none to walk.
static func _walk(design: RegionDesign, near: Dictionary, p: Vector2, gate: Vector2) -> PackedVector2Array:
	for side: float in [0.0, 0.35, -0.35, 0.7, -0.7]:
		var mid := (p + gate) * 0.5 + (gate - p).orthogonal() * side
		if _goes(design, near, p, mid, gate) and _goes(design, near, mid, gate, gate):
			return PackedVector2Array([p, mid, gate])
	return PackedVector2Array()


static func _goes(design: RegionDesign, near: Dictionary, a: Vector2, b: Vector2, gate: Vector2) -> bool:
	var n := maxi(int(ceil(a.distance_to(b))), 1)
	var was := design.design_height(a.x, a.y)
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / float(n))
		var y := design.design_height(q.x, q.y)
		if absf(y - was) > STEP_M or design.water_at(q.x, q.y) > y + 0.3:
			return false
		was = y
		if q.distance_to(gate) > 6.0:
			for r: Rect2 in near["rects"]:
				if r.grow(0.5).has_point(q):
					return false
	return true
