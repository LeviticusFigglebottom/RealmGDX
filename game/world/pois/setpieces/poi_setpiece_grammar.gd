class_name PoiSetpieceGrammar
extends RefCounted
## Grows one place of interest from its spec (docs/cloud/l/POIS.md):
##   {kind, layout, state, culture, biome, seed, gore, cause, era, extras: {span_half, deck_m, drop_m, road_lane_m}}
## The kind's data (data/themes/fantasy/lands/pois/<kind>.json) gives its layouts: each an ordered list of slots
## (a symbol, where it goes - a spot, a ring, a scatter over a zone -, when it appears - a chance, the states -, and
## its parameters as ranges and weighted choices). Expansion runs in three phases: ground-forming symbols (mounds,
## outcrops), structures, then the state's passes (the ruin cut, sagging roofs) and the props, then the biome's
## (sand drifts, moss, char, snow), the footing and the floater sweep. Every draw is a hash of the spec's seed.
## `grow` and `prefab` are pure and run on any thread (the region's page workers call them).

const Canvas := preload("res://world/pois/setpieces/poi_canvas.gd")
const DIR := "themes/fantasy/lands/pois/"
const GROUND_SYMS: Array[String] = ["mound", "outcrop"]
const STRUCT_SYMS: Array[String] = ["tower", "hut", "stilt_tower", "stilt_hut", "blockhouse", "wall_ring", "palisade",
	"lean_to", "shrine", "well", "kennel", "sawpit", "headframe", "rotunda", "bridge", "fence_wing", "wall_wing",
	"palisade_wing", "dolmen", "ring_stones", "stone_row", "menhir", "adit", "hull", "hull_shelter", "altar", "spires",
	"nest", "burrow", "stair_down", "obelisk", "pit", "trench", "great_cairn"]
const COUNT_KEYS: Array[String] = ["n", "storeys", "rows", "cols", "pairs"]

static var _syms: PoiSymbols = null
static var _sym_lock := Mutex.new()


static func index() -> Array:
	return (PoiStyle._json(DIR + "_index.json") as Dictionary).get("kinds", [])


static func rules() -> Dictionary:
	return PoiStyle._json(DIR + "_rules.json")


static func kind_def(kind: String) -> Dictionary:
	return PoiStyle._json(DIR + kind + ".json")


static func layout_ids(kind: String) -> Array:
	var out: Array = []
	for l: Dictionary in kind_def(kind).get("layouts", []):
		out.append(String(l["id"]))
	return out


static func _symbols() -> PoiSymbols:
	_sym_lock.lock()
	if not is_instance_valid(_syms):
		_syms = PoiSymbols.new()
	var s := _syms
	_sym_lock.unlock()
	return s


## A parameter value resolved with the canvas's draws: [lo, hi] a range (whole numbers when both ends are), a
## Dictionary a weighted choice, anything else itself.
static func resolve(c: PoiCanvas, key: String, v: Variant) -> Variant:
	if v is Array and (v as Array).size() == 2 and ((v as Array)[0] is float or (v as Array)[0] is int):
		var lo := float(v[0])
		var hi := float(v[1])
		if key in COUNT_KEYS or (is_equal_approx(lo, floorf(lo)) and is_equal_approx(hi, floorf(hi)) and key in ["heel", "n"]):
			return c.rint(int(lo), int(hi))
		return c.rrange(lo, hi)
	if v is Dictionary:
		var keys: Array = (v as Dictionary).keys()
		keys.sort()
		var tot := 0.0
		for k: Variant in keys:
			tot += float(v[k])
		var u := c.r01() * tot
		for k2: Variant in keys:
			u -= float(v[k2])
			if u <= 0.0:
				return k2
		return keys[keys.size() - 1]
	return v


static func _zone_point(c: PoiCanvas, zone: String) -> Vector2:
	var hx := c.half.x - 1.0
	var hz := c.half.y - 1.0
	match zone:
		"front":
			return Vector2(c.rrange(-hx, hx), c.rrange(0.3 * hz, hz))
		"back":
			return Vector2(c.rrange(-hx, hx), c.rrange(-hz, -0.3 * hz))
		"side":
			var s := 1.0 if c.r01() < 0.5 else -1.0
			return Vector2(s * c.rrange(0.5 * hx, hx), c.rrange(-hz, hz))
		"edge":
			var e := c.rint(0, 3)
			var t := c.rrange(-1.0, 1.0)
			match e:
				0: return Vector2(t * hx, c.rrange(0.75, 1.0) * hz)
				1: return Vector2(t * hx, -c.rrange(0.75, 1.0) * hz)
				2: return Vector2(c.rrange(0.75, 1.0) * hx, t * hz)
			return Vector2(-c.rrange(0.75, 1.0) * hx, t * hz)
	return Vector2(c.rrange(-hx, hx), c.rrange(-hz, hz))


## The layout record of a kind (by id), or the first.
static func layout_of(kind: String, layout_id: String) -> Dictionary:
	var ls: Array = kind_def(kind).get("layouts", [])
	for l: Dictionary in ls:
		if String(l["id"]) == layout_id:
			return l
	return ls[0] if not ls.is_empty() else {}


## Grows the canvas of a spec. Returns {canvas, sdigest, vdigest, ms, floaters}.
static func grow(spec: Dictionary) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var kind := String(spec["kind"])
	var def := kind_def(kind)
	var lay := layout_of(kind, String(spec.get("layout", "")))
	var ex: Dictionary = spec.get("extras", {})
	var style := PoiStyle.make(String(spec.get("culture", "")), String(spec.get("biome", ""))).duplicate()
	style["road_lane_m"] = float(ex.get("road_lane_m", def.get("road_lane_m", 3.2)))
	style["deck_m"] = float(ex.get("deck_m", 0.4))
	style["drop_m"] = float(ex.get("drop_m", 3.0))
	var hv: Array = def.get("half", [8.0, 8.0])
	var half := Vector2(float(hv[0]), float(hv[1]))
	if half.x <= 0.0:
		half.x = float(ex.get("span_half", 9.0))
	var footing := 1.0
	if str(def.get("place", "")) == "river_span":
		footing = float(style["drop_m"]) + 1.0
	var state := String(spec.get("state", "intact"))
	var c := PoiCanvas.new(style, half, float(def.get("height", 10.0)), footing, int(spec["seed"]), state, String(spec.get("gore", "low")))
	var syms := _symbols()
	var mirror: bool = c.r01() < 0.5 and String(def.get("place", "")) != "river_span"
	var slots: Array = lay.get("slots", [])
	var phases: Array = [[], [], []]
	for s: Dictionary in slots:
		var sym := String(s["sym"])
		var ph := 0 if sym in GROUND_SYMS else (1 if sym in STRUCT_SYMS else 2)
		phases[ph].append(s)
	for ph2 in 3:
		if ph2 == 2:
			_state_pass(c, spec)
		for s2: Dictionary in phases[ph2]:
			_slot(c, syms, s2, mirror)
	_hook_object(c, syms, spec)
	_biome_pass(c, spec)
	c.footing(String(def.get("place", "")) != "river_span")
	c.clear_border()
	c.sweep_floaters()
	return {"canvas": c, "lost": c.lost, "sdigest": c.structure_digest(), "vdigest": c.voxel_digest(), "ms": (Time.get_ticks_usec() - t0) / 1000.0,
		"floaters": c.removed_floaters, "layout": String(lay.get("id", ""))}


static func _slot(c: PoiCanvas, syms: PoiSymbols, s: Dictionary, mirror: bool) -> void:
	var states: Array = s.get("states", [])
	if not states.is_empty() and c.state not in states:
		return
	if s.has("p") and c.r01() >= float(s["p"]):
		return
	var sym := String(s["sym"])
	var raw: Dictionary = s.get("params", {})
	var keys: Array = raw.keys()
	keys.sort()
	if s.has("at"):
		var at: Array = s["at"]
		var x := float(at[0]) * c.half.x
		var z := float(at[1]) * c.half.y
		if mirror:
			x = -x
		var p := {}
		for k: Variant in keys:
			p[k] = resolve(c, String(k), raw[k])
		if sym not in ["bridge", "barrier", "fence_wing", "wall_wing", "palisade_wing"]:
			x += c.rrange(-0.25, 0.25)
			z += c.rrange(-0.25, 0.25)
		var rot := int(s.get("rot", 0))
		if mirror and (rot & 1) == 1:
			rot = (rot + 2) & 3
		syms.draw(sym, c, x, z, rot, p)
		return
	if s.has("ring"):
		var rg: Dictionary = s["ring"]
		var n := int(resolve(c, "n", rg.get("n", 4)))
		var rr := float(rg.get("r", 0.7)) * minf(c.half.x, c.half.y)
		var ph := c.r01() * TAU
		for q in n:
			var a := ph + float(q) * TAU / float(n)
			var p2 := {}
			for k2: Variant in keys:
				p2[k2] = resolve(c, String(k2), raw[k2])
			syms.draw(sym, c, cos(a) * rr, sin(a) * rr, 0, p2)
		return
	var zone := String(s.get("scatter", "any"))
	var cnt: Variant = s.get("n", 1)
	var n2 := int(resolve(c, "n", cnt)) if cnt is Array else int(cnt)
	for q2 in n2:
		var p3 := {}
		for k3: Variant in keys:
			p3[k3] = resolve(c, String(k3), raw[k3])
		var foot := _foot(sym, p3)
		for _try in 18:
			var pt := _zone_point(c, zone)
			if c.is_free(pt.x, pt.y, foot.x, foot.y):
				syms.draw(sym, c, pt.x, pt.y, c.rint(0, 3) if sym in ["bedroll", "logpile", "cart", "barrels", "crates"] else 0, p3)
				break


## The place's hook made solid where the plan put it (spec.hook_local, the anchor PoiHooks uses): the ground there
## cleared (whatever stood on the spot goes), then a chest for loot, the clue's own thing (a pinned note, a carved
## stele, a crate with a page, a trail of tracks), and for a person only the clear spot they stand on.
static func _hook_object(c: PoiCanvas, syms: PoiSymbols, spec: Dictionary) -> void:
	var hook := String(spec.get("hook", ""))
	if hook == "" or not spec.has("hook_local"):
		return
	var at: Vector2 = spec["hook_local"]
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	var g := c.ground_at(i, k)
	c.clear(i - 6, g, k - 6, i + 6, c.sy - 2, k + 6)
	match hook:
		"loot":
			syms.draw("chest", c, at.x, at.y, 0, {})
		"clue":
			var prop := String((PoiStyle._json(DIR + "_hooks.json").get("clue_props", {}) as Dictionary).get(String(spec.get("hook_detail", "")), "note"))
			syms.draw("clue_" + prop, c, at.x, at.y, 0, {})


## Roughly how much ground a scattered symbol needs (m, half extents).
static func _foot(sym: String, p: Dictionary) -> Vector2:
	match sym:
		"tent":
			return Vector2(1.5, 1.7)
		"cart":
			return Vector2(2.9, 1.2)
		"logpile":
			var l := float(p.get("len", 2.5)) * 0.5 + 0.3
			return Vector2(l, l)
		"spoil", "haystack":
			var r := float(p.get("r", 1.5)) + 0.2
			return Vector2(r, r)
		"rock":
			var r2 := float(p.get("r", 0.8))
			return Vector2(r2, r2)
		"grave":
			return Vector2(0.8, 1.2)
		"scorch", "pit", "great_cairn":
			var r3 := float(p.get("r", 2.0)) * (0.6 if sym == "scorch" else 1.1)
			return Vector2(r3, r3)
		"weapon_field":
			var r4 := float(p.get("r", 3.0)) * 0.5
			return Vector2(r4, r4)
		"trench":
			var l5 := float(p.get("len", 8.0)) * 0.5 + 0.6
			return Vector2(float(p.get("w", 1.6)), l5)
		"prayer_flags":
			return Vector2(float(p.get("len", 5.0)) * 0.5, 0.4)
		"weapons", "bones", "flowers", "stumps", "eggs", "banner", "crystals", "carrion":
			return Vector2(0.6, 0.6)
		"well":
			return Vector2(1.2, 1.2)
		"menhir":
			return Vector2(0.8, 0.8)
		"deadtree":
			return Vector2(1.0, 1.0)
	return Vector2(1.0, 1.0)


## What the state does to the grown structures before the props come: the ruin cut (how far follows the era), the
## roofs of an abandoned place sagging through.
static func _state_pass(c: PoiCanvas, spec: Dictionary) -> void:
	match c.state:
		"ruined":
			var age := String(spec.get("era", ""))
			var sev := 0.55
			match age:
				"first_years": sev = 0.85
				"old_kingdom": sev = 0.75
				"the_long_war": sev = 0.65
			c.ruin_pass(sev + c.rrange(-0.08, 0.08))
		"abandoned":
			for st: Dictionary in c.structs:
				if int(st["y1"]) - int(st["y0"]) < 12 or c.r01() < 0.4:
					continue
				var i := c.rint(int(st["i0"]) + 2, maxi(int(st["i1"]) - 2, int(st["i0"]) + 2))
				var k := c.rint(int(st["k0"]) + 2, maxi(int(st["k1"]) - 2, int(st["k0"]) + 2))
				var top := c.vol.get_column_top(i, k)
				if top > int(st["y0"]) + 8:
					c.vol.fill_blob(Vector3(i, top, k), Vector3(5, 4, 5), PackedInt32Array([0]), 0.4, c.seed_v, false)


static func _biome_pass(c: PoiCanvas, spec: Dictionary) -> void:
	var t := c.traits
	var weather := {"ruined": 1.0, "abandoned": 0.65, "intact": 0.15, "occupied": 0.1}
	var wv := float(weather.get(c.state, 0.2))
	if c.state in ["ruined", "abandoned"]:
		c.drift_pass(float(t.get("drift", 0.0)) * wv)
	var cause := String(spec.get("cause", ""))
	var charred := cause.contains("fire") or cause.contains("burn") or float(t.get("char", 0.0)) > 0.0 and c.state == "ruined"
	if charred and c.state in ["ruined", "abandoned"]:
		c.char_pass(0.6 + float(t.get("char", 0.0)))
	c.moss_pass(float(t.get("moss", 0.3)) * wv)
	c.snow_pass(float(t.get("snow_cap", 0.0)))


## The finished prefab the region's sites hang under a block (RegionSites.build): {mesh, col, size, lights, flames,
## hooks, grow_ms, sdigest, vdigest, palette_ids, floaters}. Runs on the page's worker.
static func prefab(spec: Dictionary, surfaces_only := false) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var g := grow(spec)
	var c: PoiCanvas = g["canvas"]
	var off := Vector3(-float(c.cx), -float(c.gy), -float(c.cz))
	var out := {}
	if c.vol.has_method(&"mark_cover"):
		c.vol.call(&"mark_cover")                         # no snow under its roofs
	if surfaces_only and c.vol.has_method(&"mesh_surfaces"):       # merged into its site, never drawn by itself (VoxelCraft.surfaces_only)
		out["surfaces"] = c.vol.call(&"mesh_surfaces", Vector2i.ZERO, Vector2i(c.sx, c.sz), Canvas.S, off, true)
	else:
		out["mesh"] = c.vol.build_mesh_merged(Vector2i(0, 0), Vector2i(c.sx, c.sz), Canvas.S, off)
	var col := PackedVector3Array()
	var faces: Variant = c.vol.build_collision(Vector2i(0, 0), Vector2i(c.sx, c.sz), Canvas.S, off)
	if faces is PackedVector3Array:
		col = faces
	out.merge({"col": col, "size": Vector3(c.sx, c.sy, c.sz) * Canvas.S, "lights": c.lights, "flames": c.flames,
		"hooks": c.hooks, "grow_ms": (Time.get_ticks_usec() - t0) / 1000.0, "canvas_ms": g["ms"], "sdigest": g["sdigest"],
		"vdigest": g["vdigest"], "palette_ids": c.pal._entries.size() - 1, "floaters": g["floaters"], "counts": c.counts})
	return out
