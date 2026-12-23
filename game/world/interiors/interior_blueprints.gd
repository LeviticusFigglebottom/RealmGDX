class_name InteriorBlueprints
extends RefCounted
## Room blueprints for settlement interiors (docs/cloud/s/INTERIORS.md): load, validate, pick and realise.
##
## Theme-neutral: every room purpose, building type, trade, wealth tier, prop id and vocabulary word comes from the
## active theme's `interiors/blueprints.json` and `interiors/props.json` (over `dungeons/props.json`), and the bands
## from `data/dungeons/play_space.json` (`interior`, `furnish`). The rules are those of
## tools/interior_blueprints/interior_lint.py, rule ids I01-I12; the two must agree (test_interior_blueprints.gd
## compares the clear-floor shares with the lint's parity fixture).
##
## Frame (canonical): the room is w wide along x (west to east) and d deep along z (north to south); its main
## entrance is on the south wall. Positions in a blueprint are normalised [u, v]; `realize` returns metres.
## Randomness only through RealmRng on STREAM_CNT_INTERIOR (counter based; raw_rng_lint clean).

const BLUEPRINTS_SUB := "interiors/blueprints.json"
const PROPS_SUB := "interiors/props.json"
const BASE_PROPS_SUB := "dungeons/props.json"
const PLAY_REL := "dungeons/play_space.json"
const SIDES := ["n", "s", "e", "w"]
const FACINGS := ["n", "s", "e", "w", "in", "out", "door"]
const EPS := 0.000001

static var _cache: Dictionary = {}
static var _lock := Mutex.new()


## A counter-based draw cursor on RealmRng's interior stream. Two cursors with the same (seed, key) draw the same.
class Draw:
	extends RefCounted
	var seed := 0
	var key := 0
	var n := 0

	func _init(p_seed: int = 0, p_key: int = 0) -> void:
		seed = p_seed
		key = p_key

	func f() -> float:
		n += 1
		return RealmRng.draw_f01(seed, key, RealmRng.STREAM_CNT_INTERIOR, 0x31, n)

	func i(lo: int, hi: int) -> int:
		n += 1
		return RealmRng.draw_int_range(seed, key, RealmRng.STREAM_CNT_INTERIOR, 0x32, n, lo, hi)

	func pick_index(weights: Array) -> int:
		n += 1
		return maxi(RealmRng.pick_weighted(weights, seed, key, RealmRng.STREAM_CNT_INTERIOR, 0x33, n), 0)


# ------------------------------------------------------------------ loading

## {doc, props, play} for the active theme (cached). `reload` drops the cache.
static func data(reload := false) -> Dictionary:
	_lock.lock()
	var key := ThemeData.active_id()
	if reload or not _cache.has(key):
		var doc: Variant = ThemeData.load_json(BLUEPRINTS_SUB)
		var play: Variant = DataRoot.load_json(PLAY_REL)
		_cache[key] = {
			"doc": doc if doc is Dictionary else {},
			"props": merged_props(ThemeData.load_json(BASE_PROPS_SUB), ThemeData.load_json(PROPS_SUB)),
			"play": play if play is Dictionary else {},
		}
	var out: Dictionary = _cache[key]
	_lock.unlock()
	return out


## The prop vocabulary: the base document's props, the interior document's props over them, then its `extend` keys.
static func merged_props(base: Variant, top: Variant) -> Dictionary:
	var out := {}
	for d: Variant in [base, top]:
		if not (d is Dictionary):
			continue
		var ps: Dictionary = (d as Dictionary).get("props", {})
		for k: String in ps:
			out[k] = (ps[k] as Dictionary).duplicate(true)
		var ext: Dictionary = (d as Dictionary).get("extend", {})
		for k: String in ext:
			if out.has(k):
				(out[k] as Dictionary).merge(ext[k] as Dictionary, true)
	return out


static func bands(play: Dictionary) -> Dictionary:
	var i: Dictionary = play.get("interior", {})
	var f: Dictionary = play.get("furnish", {})
	return {
		"cell": float(f.get("cell", 0.25)), "r": float(f.get("capsule_r", 0.28)), "keep": float(f.get("door_keep_clear", 1.0)),
		"door_w": float(i.get("door_w", 1.0)), "room_h": float(i.get("room_h_min", 2.4)), "way_w": float(i.get("way_w", 0.9)),
		"h2": float(i.get("ceiling_h2", 2.125)), "share": float(i.get("clear_share_min", 0.5)),
		"share_store": float(i.get("clear_share_store", 0.35)), "reach": float(i.get("use_reach", 0.6)),
		"tight": float(i.get("gap_tight", 0.5)), "lamp": float(i.get("lamp_bottom_min", 2.0)), "eye": float(i.get("eye_h", 1.34)),
		"keep_extra": float(i.get("door_keep_extra", 0.25)),
	}


## A wealth word of the game (an int tier 0-3, or a word the document's `wealth.aliases` knows) as a tier name.
static func wealth_name(w: Variant, doc: Dictionary = {}) -> String:
	var d := doc if not doc.is_empty() else (data().doc as Dictionary)
	var wl: Dictionary = d.get("wealth", {})
	var order: Array = wl.get("order", [])
	var s := str(int(w)) if (w is int or w is float) else String(w)
	if order.has(s):
		return s
	var al: Dictionary = wl.get("aliases", {})
	return String(al.get(s, order[mini(1, order.size() - 1)] if not order.is_empty() else s))


## The trade a resident role of the game works (the first trade, by id, whose `roles` list it), "" for none.
static func trade_of_role(role: String, doc: Dictionary = {}) -> String:
	var d := doc if not doc.is_empty() else (data().doc as Dictionary)
	var trades: Dictionary = d.get("trades", {})
	var ids: Array = trades.keys()
	ids.sort()
	for t: String in ids:
		if ((trades[t] as Dictionary).get("roles", []) as Array).has(role):
			return t
	return ""


static func blueprint(id: String, doc: Dictionary = {}) -> Dictionary:
	var d := doc if not doc.is_empty() else (data().doc as Dictionary)
	for bp: Dictionary in d.get("blueprints", []):
		if String(bp.get("id", "")) == id:
			return bp
	return {}


# ------------------------------------------------------------------ programmes and picking

## The programme ids that house this building type at this wealth (and trade, when given), sorted.
static func programmes_for(building_type: String, wealth: Variant, trade: String = "", doc: Dictionary = {}) -> Array:
	var d := doc if not doc.is_empty() else (data().doc as Dictionary)
	var wn := wealth_name(wealth, d)
	var out: Array = []
	var progs: Dictionary = d.get("buildings", {})
	for pid: String in progs:
		var pg: Dictionary = progs[pid]
		if not (pg.get("types", []) as Array).has(building_type):
			continue
		if not (pg.get("wealth", []) as Array).has(wn):
			continue
		var trs: Array = pg.get("trades", [])
		if trade != "" and not (trs.has(trade) or trs.has("*")):
			continue
		out.append(pid)
	out.sort()
	# A trade's own programme first, then the general ones.
	if trade != "":
		out.sort_custom(func(a: String, b: String) -> bool:
			var ta: bool = ((progs[a] as Dictionary).get("trades", []) as Array).has(trade)
			var tb: bool = ((progs[b] as Dictionary).get("trades", []) as Array).has(trade)
			return a < b if ta == tb else ta)
	return out


## The rooms a building has: [{purpose, storey}] (counts drawn), with the programme's near / far pairs.
## {} when no programme houses the type at that wealth.
static func rooms_for(building_type: String, wealth: Variant, trade: String, rng: Variant, doc: Dictionary = {}) -> Dictionary:
	var d := doc if not doc.is_empty() else (data().doc as Dictionary)
	var ids := programmes_for(building_type, wealth, trade, d)
	if ids.is_empty():
		return {}
	var dr: Variant = _draw(rng, "rooms|" + building_type + "|" + trade)
	var pid: String = ids[0]
	var pg: Dictionary = (d.buildings as Dictionary)[pid]
	var wn := wealth_name(wealth, d)
	var rooms: Array = []
	for r: Dictionary in pg.get("rooms", []):
		if r.has("wealth") and not (r.wealth as Array).has(wn):
			continue
		var c: Array = r.get("count", [1, 1])
		var n := _draw_int(dr, int(c[0]), int(c[1]))
		for k in n:
			rooms.append({"purpose": String(r.purpose), "storey": String(r.get("storey", "ground"))})
	return {"programme": pid, "rooms": rooms, "near": pg.get("near", []), "far": pg.get("far", [])}


## A blueprint for a room of `purpose` in a building of `building_type` at `wealth` (and `trade`), fitting `size_m`
## (w, d metres; Vector2.ZERO for any). Deterministic for the same rng. {} when none serves the purpose.
static func pick(building_type: String, wealth: Variant, purpose: String, size_m: Vector2, rng: Variant,
		trade: String = "", doc: Dictionary = {}) -> Dictionary:
	var d := doc if not doc.is_empty() else (data().doc as Dictionary)
	var wn := wealth_name(wealth, d)
	var progs := programmes_for(building_type, wealth, trade, d)
	var cands: Array = []
	for bp: Dictionary in d.get("blueprints", []):
		if not (bp.get("purposes", []) as Array).has(purpose):
			continue
		var bw: Array = bp.get("wealth", [])
		if not (bw.has("*") or bw.has(wn)):
			continue
		var bb: Array = bp.get("buildings", [])
		var ok := bb.has("*")
		for p: String in progs:
			ok = ok or bb.has(p)
		if not ok:
			continue
		cands.append(bp)
	if cands.is_empty():
		return {}
	# The trade's own blueprints when it has some; a blueprint naming other trades only when nothing else serves.
	if trade != "":
		var own: Array = []
		for bp: Dictionary in cands:
			if not bp.has("trades") or (bp.trades as Array).has(trade):
				own.append(bp)
		if not own.is_empty():
			cands = own
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.id) < String(b.id))
	var fit: Array = []
	if size_m != Vector2.ZERO:
		for bp: Dictionary in cands:
			if _size_miss(bp, size_m) <= EPS:
				fit.append(bp)
		if fit.is_empty():
			var best := INF
			for bp: Dictionary in cands:
				best = minf(best, _size_miss(bp, size_m))
			for bp: Dictionary in cands:
				if _size_miss(bp, size_m) <= best + EPS:
					fit.append(bp)
	else:
		fit = cands
	var ws: Array = []
	for bp: Dictionary in fit:
		ws.append(float(bp.get("weight", 1.0)))
	var dr: Variant = _draw(rng, "pick|" + building_type + "|" + purpose + "|" + wn)
	return fit[dr.pick_index(ws) if dr is Draw else int(clampi(int(floor(float(dr.call("f")) * fit.size())), 0, fit.size() - 1))]


## A variant id of the blueprint, drawn by weight.
static func pick_variant(bp: Dictionary, rng: Variant) -> String:
	var vs: Array = bp.get("variants", [])
	if vs.is_empty():
		return ""
	var ws: Array = []
	for v: Dictionary in vs:
		ws.append(float(v.get("weight", 1.0)))
	var dr: Variant = _draw(rng, "variant|" + String(bp.get("id", "")))
	var k: int = dr.pick_index(ws) if dr is Draw else clampi(int(floor(float(dr.call("f")) * vs.size())), 0, vs.size() - 1)
	return String((vs[k] as Dictionary).id)


static func _size_miss(bp: Dictionary, s: Vector2) -> float:
	var sz: Dictionary = bp.get("size", {})
	var w: Array = sz.get("w", [0, 0])
	var dd: Array = sz.get("d", [0, 0])
	return maxf(float(w[0]) - s.x, 0.0) + maxf(s.x - float(w[1]), 0.0) + maxf(float(dd[0]) - s.y, 0.0) + maxf(s.y - float(dd[1]), 0.0)


## rng: an int seed, a Draw, or any cursor with f() (SiteRng). Ints become a Draw keyed by `ctx`.
static func _draw(rng: Variant, ctx: String) -> Variant:
	if rng is Draw:
		return rng
	if rng is Object and (rng as Object).has_method("f"):
		return rng
	return Draw.new(int(rng), RealmRng.hash_string(ctx))


static func _draw_int(dr: Variant, lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	if dr is Draw:
		return (dr as Draw).i(lo, hi)
	return lo + clampi(int(floor(float(dr.call("f")) * (hi - lo + 1))), 0, hi - lo)


# ------------------------------------------------------------------ realisation

## The room realised at size_m (w, d metres; Vector2.ZERO = the smallest size): props, lights and spots in
## room-local metres. variant / change name a variant id and a change key ("" for none). xform {mirror: bool,
## turn: 0 | 90 | 180 | 270}: mirror flips x; turn moves the main entrance from the south wall to the west (90),
## north (180) or east (270) wall, and w and d swap for 90 and 270. Returns {w, d, h, props: [{id, x, z, w, d, h,
## facing, blocks, purpose}], lights, work, sleep, loot, customer, sight, entrances}.
static func realize(bp: Dictionary, size_m: Vector2 = Vector2.ZERO, variant: String = "", change: String = "",
		xform: Dictionary = {}, props: Dictionary = {}) -> Dictionary:
	var vocab := props if not props.is_empty() else (data().props as Dictionary)
	var sz: Dictionary = bp.get("size", {})
	var w := size_m.x if size_m.x > 0.0 else float((sz.get("w", [1, 1]) as Array)[0])
	var d := size_m.y if size_m.y > 0.0 else float((sz.get("d", [1, 1]) as Array)[0])
	var r := _realize_canon(bp, vocab, w, d, variant, change)
	r["h"] = float((sz.get("h", [2.4, 2.4]) as Array)[0])
	var ents: Array = []
	for e: Dictionary in bp.get("entrances", []):
		ents.append({"side": String(e.side), "at_m": float(e.get("at", 0.5)) * (w if String(e.side) in ["n", "s"] else d),
				"w": float(e.get("w", 1.0)), "kind": String(e.get("kind", "internal")), "main": bool(e.get("main", false))})
	r["entrances"] = ents
	return _transform(r, bool(xform.get("mirror", false)), int(xform.get("turn", 0)))


static func _rot_size(size: Array, facing: String) -> Vector3:
	var sw := float(size[0])
	var sd := float(size[1])
	var sh := float(size[2])
	return Vector3(sd, sw, sh) if facing in ["e", "w"] else Vector3(sw, sd, sh)


static func _resolve_facing(f: String, x: float, z: float, w: float, d: float, door: Vector2) -> String:
	if f in SIDES:
		return f
	var dx := 0.0
	var dz := 0.0
	if f == "in":
		dx = w / 2.0 - x
		dz = d / 2.0 - z
	elif f == "out":
		var best := "w"
		var bd := INF
		for c: Array in [[x, "w"], [w - x, "e"], [z, "n"], [d - z, "s"]]:
			var v := float(c[0])
			if v < bd - EPS or (absf(v - bd) <= EPS and "nsew".find(String(c[1])) < "nsew".find(best)):
				bd = v
				best = String(c[1])
		return best
	else:
		dx = door.x - x
		dz = door.y - z
	if absf(dx) > absf(dz) + EPS:
		return "e" if dx > 0.0 else "w"
	return "s" if dz >= 0.0 else "n"


static func door_point(e: Dictionary, w: float, d: float) -> Vector2:
	var a := float(e.get("at", 0.5))
	match String(e.side):
		"n":
			return Vector2(a * w, 0.0)
		"s":
			return Vector2(a * w, d)
		"w":
			return Vector2(0.0, a * d)
	return Vector2(w, a * d)


static func _main_entrance(bp: Dictionary) -> Dictionary:
	var ents: Array = bp.get("entrances", [])
	for e: Dictionary in ents:
		if bool(e.get("main", false)):
			return e
	return ents[0] if not ents.is_empty() else {"side": "s", "at": 0.5, "w": 1.0}


## A placed piece names its prop by `prop` (`id` is read too: the dungeon blueprint shape).
static func pid(p: Dictionary) -> String:
	return String(p.get("prop", p.get("id", "")))


static func _raw_props(bp: Dictionary) -> Array:
	var out: Array = []
	var k := 0
	for p: Dictionary in bp.get("props", []):
		var q := p.duplicate(true)
		q["id"] = pid(p)
		q["_k"] = "p%d" % k
		if q.has("by") and ((q.by as Dictionary).get("of") is int or (q.by as Dictionary).get("of") is float):
			q.by["of"] = "p%d" % int(q.by.of)
		out.append(q)
		k += 1
	return out


static func _apply_mods(props: Array, mods: Dictionary, tag: String) -> Array:
	var removed: Array = mods.get("remove", [])
	var swap: Dictionary = mods.get("swap", {})
	var keep: Array = []
	var gone := {}
	for p: Dictionary in props:
		var of_k: Variant = (p.get("by", {}) as Dictionary).get("of", null)
		if removed.has(String(p.id)) or (of_k != null and gone.has(of_k)):
			gone[p._k] = true
			continue
		if swap.has(String(p.id)):
			var q0 := p.duplicate(true)
			q0["id"] = String(swap[p.id])
			keep.append(q0)
		else:
			keep.append(p)
	var j := 0
	for a: Dictionary in mods.get("add", []):
		var q := a.duplicate(true)
		q["id"] = pid(a)
		q["_k"] = "add:%s:%d" % [tag, j]
		j += 1
		if q.has("by") and ((q.by as Dictionary).get("of") is int or (q.by as Dictionary).get("of") is float):
			q.by["of"] = "p%d" % int(q.by.of)
			if gone.has(q.by.of):
				continue
		keep.append(q)
	return keep


static func _realize_canon(bp: Dictionary, vocab: Dictionary, w: float, d: float, variant: String, change: String) -> Dictionary:
	var door := door_point(_main_entrance(bp), w, d)
	var props := _raw_props(bp)
	if variant != "":
		for v: Dictionary in bp.get("variants", []):
			if String(v.get("id", "")) == variant:
				props = _apply_mods(props, v, "v")
				break
	if change != "":
		var c: Variant = (bp.get("change", {}) as Dictionary).get(change)
		if c is Dictionary:
			props = _apply_mods(props, c, "c")
	var placed := {}
	var out: Array = []
	for p: Dictionary in props:
		if not vocab.has(String(p.id)):
			continue
		var rec: Dictionary = vocab[String(p.id)]
		var rep: Dictionary = p.get("repeat", {})
		var n := int(rep.get("n", 1))
		var step: Array = rep.get("step", [0.0, 0.0])
		var broke := false
		for ri in n:
			var x := 0.0
			var z := 0.0
			var f := ""
			var ps := Vector3.ZERO
			if p.has("by"):
				var base: Variant = placed.get(p.by.of)
				if base == null:
					broke = true
					break
				var bx := float(base.x)
				var bz := float(base.z)
				var bw := float(base.w)
				var bd := float(base.d)
				f = String(p.get("facing", "s"))
				if not (f in SIDES):
					f = _resolve_facing(f, bx, bz, w, d, door)
				ps = _rot_size(rec.size, f)
				var side := String((p.by as Dictionary).get("side", "s"))
				var gap := float((p.by as Dictionary).get("gap", 0.0))
				var along := float((p.by as Dictionary).get("along", 0.0))
				match side:
					"s":
						x = bx + along
						z = bz + bd / 2.0 + gap + ps.y / 2.0
					"n":
						x = bx + along
						z = bz - bd / 2.0 - gap - ps.y / 2.0
					"e":
						x = bx + bw / 2.0 + gap + ps.x / 2.0
						z = bz + along
					_:
						x = bx - bw / 2.0 - gap - ps.x / 2.0
						z = bz + along
			else:
				x = float(p.at[0]) * w
				z = float(p.at[1]) * d
				f = _resolve_facing(String(p.get("facing", "s")), x, z, w, d, door)
				ps = _rot_size(rec.size, f)
				var anc := String(p.get("anchor", ""))
				var sides: Array = []
				if anc.begins_with("wall:"):
					sides = [anc.substr(5)]
				elif anc.begins_with("corner:"):
					sides = [anc.substr(7, 1), anc.substr(8, 1)]
				for s: String in sides:
					match s:
						"w":
							x = ps.x / 2.0
						"e":
							x = w - ps.x / 2.0
						"n":
							z = ps.y / 2.0
						"s":
							z = d - ps.y / 2.0
			x += float(step[0]) * ri
			z += float(step[1]) * ri
			var item := {"id": String(p.id), "x": x, "z": z, "w": ps.x, "d": ps.y, "h": ps.z, "facing": f,
					"blocks": bool(rec.get("blocks", false)), "purpose": String(p.get("purpose", "")),
					"keep_front": float(rec.get("keep_front", 0.0))}
			if ri == 0:
				placed[p._k] = item
			out.append(item)
		if broke:
			continue
	var res := {"w": w, "d": d, "props": out}
	for key: String in ["work", "sleep", "loot"]:
		var pts: Array = []
		for s: Dictionary in bp.get(key, []):
			var q: Variant = _spot(s, placed, w, d)
			if q != null:
				pts.append(q)
		res[key] = pts
	var lights: Array = []
	for l: Dictionary in bp.get("lights", []):
		var q: Variant = _spot(l, placed, w, d)
		if q != null:
			lights.append({"kind": String(l.get("kind", "")), "x": (q as Vector2).x, "z": (q as Vector2).y, "h": float(l.get("h", 1.0))})
	res["lights"] = lights
	var cust: Array = []
	for p: Array in bp.get("customer", []):
		cust.append(Vector2(float(p[0]) * w, float(p[1]) * d))
	res["customer"] = cust
	var sight: Array = []
	for seg: Array in bp.get("sight", []):
		sight.append([Vector2(float(seg[0][0]) * w, float(seg[0][1]) * d), Vector2(float(seg[1][0]) * w, float(seg[1][1]) * d)])
	res["sight"] = sight
	return res


static func _spot(s: Dictionary, placed: Dictionary, w: float, d: float) -> Variant:
	if s.has("of"):
		var base: Variant = placed.get("p%d" % int(s.of))
		if base == null:
			return null
		var side := String(s.get("side", base.facing))
		var off := float(s.get("off", 0.4))
		var along := float(s.get("along", 0.0))
		var bx := float(base.x)
		var bz := float(base.z)
		match side:
			"s":
				return Vector2(bx + along, bz + float(base.d) / 2.0 + off)
			"n":
				return Vector2(bx + along, bz - float(base.d) / 2.0 - off)
			"e":
				return Vector2(bx + float(base.w) / 2.0 + off, bz + along)
		return Vector2(bx - float(base.w) / 2.0 - off, bz + along)
	return Vector2(float(s.at[0]) * w, float(s.at[1]) * d)


static func _transform(r: Dictionary, mirror: bool, turn: int) -> Dictionary:
	var w := float(r.w)
	var d := float(r.d)
	var t := ((turn % 360) + 360) % 360
	var fm := {"e": "w", "w": "e", "n": "n", "s": "s"}
	var ft := {0: {"s": "s", "w": "w", "n": "n", "e": "e"}, 90: {"s": "w", "w": "n", "n": "e", "e": "s"},
			180: {"s": "n", "w": "e", "n": "s", "e": "w"}, 270: {"s": "e", "e": "n", "n": "w", "w": "s"}}
	var tf: Dictionary = ft.get(t, ft[0])
	var pt := func(p: Vector2) -> Vector2:
		var x := (w - p.x) if mirror else p.x
		var z := p.y
		match t:
			90:
				return Vector2(d - z, x)
			180:
				return Vector2(w - x, d - z)
			270:
				return Vector2(z, w - x)
		return Vector2(x, z)
	var out := r.duplicate(true)
	if t == 90 or t == 270:
		out["w"] = d
		out["d"] = w
	var ps: Array = []
	for p: Dictionary in r.props:
		var q := p.duplicate()
		var c: Vector2 = pt.call(Vector2(float(p.x), float(p.z)))
		q["x"] = c.x
		q["z"] = c.y
		var f := String(p.facing)
		if mirror:
			f = String(fm.get(f, f))
		q["facing"] = String(tf.get(f, f))
		if t == 90 or t == 270:
			q["w"] = p.d
			q["d"] = p.w
		ps.append(q)
	out["props"] = ps
	for key: String in ["work", "sleep", "loot", "customer"]:
		var a: Array = []
		for p: Vector2 in r[key]:
			a.append(pt.call(p))
		out[key] = a
	var ls: Array = []
	for l: Dictionary in r.lights:
		var c2: Vector2 = pt.call(Vector2(float(l.x), float(l.z)))
		ls.append({"kind": l.kind, "x": c2.x, "z": c2.y, "h": l.h})
	out["lights"] = ls
	var sg: Array = []
	for seg: Array in r.sight:
		sg.append([pt.call(seg[0]), pt.call(seg[1])])
	out["sight"] = sg
	var es: Array = []
	for e: Dictionary in r.get("entrances", []):
		var q := e.duplicate()
		var s := String(e.side)
		var at_m := float(e.at_m)
		var p0 := Vector2(at_m, 0.0) if s == "n" else (Vector2(at_m, d) if s == "s" else (Vector2(0.0, at_m) if s == "w" else Vector2(w, at_m)))
		var c3: Vector2 = pt.call(p0)
		var sm := String(fm.get(s, s)) if mirror else s
		q["side"] = String(tf.get(sm, sm))
		q["at_m"] = c3.x if String(q.side) in ["n", "s"] else c3.y
		es.append(q)
	out["entrances"] = es
	return out


# ------------------------------------------------------------------ geometry for the rules

static func _rect(p: Dictionary) -> Rect2:
	return Rect2(float(p.x) - float(p.w) / 2.0, float(p.z) - float(p.d) / 2.0, float(p.w), float(p.d))


static func _rect_gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(maxf(b.position.x - a.end.x, a.position.x - b.end.x), 0.0)
	var dz := maxf(maxf(b.position.y - a.end.y, a.position.y - b.end.y), 0.0)
	if dx > 0.0 and dz > 0.0:
		return sqrt(dx * dx + dz * dz)
	return maxf(dx, dz)


static func _overlap(a: Rect2, b: Rect2) -> Vector2:
	return Vector2(minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x), minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y))


static func _gap_rect(a: Rect2, b: Rect2) -> Rect2:
	var gx := Vector2.ZERO
	var gz := Vector2.ZERO
	if b.position.x >= a.end.x or a.position.x >= b.end.x:
		gx = Vector2(minf(a.end.x, b.end.x), maxf(a.position.x, b.position.x))
	else:
		gx = Vector2(maxf(a.position.x, b.position.x), minf(a.end.x, b.end.x))
	if b.position.y >= a.end.y or a.position.y >= b.end.y:
		gz = Vector2(minf(a.end.y, b.end.y), maxf(a.position.y, b.position.y))
	else:
		gz = Vector2(maxf(a.position.y, b.position.y), minf(a.end.y, b.end.y))
	var x0 := minf(gx.x, gx.y)
	var z0 := minf(gz.x, gz.y)
	return Rect2(x0, z0, maxf(gx.x, gx.y) - x0, maxf(gz.x, gz.y) - z0)


static func _gap_filled(a: Rect2, b: Rect2, others: Array) -> bool:
	var g := _gap_rect(a, b)
	var hit := 0
	var n := 5
	for i in n:
		for j in n:
			var x := g.position.x + g.size.x * (i + 0.5) / n
			var z := g.position.y + g.size.y * (j + 0.5) / n
			for o: Rect2 in others:
				if o.position.x <= x and x <= o.end.x and o.position.y <= z and z <= o.end.y:
					hit += 1
					break
	return hit >= 0.8 * n * n


static func _opening(e: Dictionary, w: float, d: float) -> Array:
	var s := String(e.side)
	var L := w if s in ["n", "s"] else d
	var c := float(e.get("at", 0.5)) * L
	var hw := float(e.get("w", 1.0)) / 2.0
	return [s, c - hw, c + hw, L]


static func _wall_segments(bp: Dictionary, w: float, d: float) -> Array:
	var cuts := {"n": [], "s": [], "e": [], "w": []}
	for e: Dictionary in bp.get("entrances", []):
		var o := _opening(e, w, d)
		(cuts[o[0]] as Array).append(Vector2(o[1], o[2]))
	var out: Array = []
	for s: String in SIDES:
		var L := w if s in ["n", "s"] else d
		var pos := 0.0
		var cs: Array = cuts[s]
		cs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var segs: Array = []
		for c: Vector2 in cs:
			if c.x > pos:
				segs.append(Vector2(pos, c.x))
			pos = maxf(pos, c.y)
		if pos < L:
			segs.append(Vector2(pos, L))
		for sg: Vector2 in segs:
			match s:
				"n":
					out.append(Rect2(sg.x, 0.0, sg.y - sg.x, 0.0))
				"s":
					out.append(Rect2(sg.x, d, sg.y - sg.x, 0.0))
				"w":
					out.append(Rect2(0.0, sg.x, 0.0, sg.y - sg.x))
				_:
					out.append(Rect2(w, sg.x, 0.0, sg.y - sg.x))
	return out


class Grid:
	extends RefCounted
	var cell := 0.25
	var nx := 1
	var nz := 1
	var blocked := PackedByteArray()

	func _init(w: float, d: float, p_cell: float) -> void:
		cell = p_cell
		nx = maxi(1, int(floor(w / cell + 0.000001)))
		nz = maxi(1, int(floor(d / cell + 0.000001)))
		blocked.resize(nx * nz)
		blocked.fill(0)

	func centre(i: int, j: int) -> Vector2:
		return Vector2((i + 0.5) * cell, (j + 0.5) * cell)

	func stamp(r: Rect2, rad: float) -> void:
		var i0 := maxi(0, int(floor((r.position.x - rad) / cell)))
		var i1 := mini(nx - 1, int(floor((r.end.x + rad) / cell)))
		var j0 := maxi(0, int(floor((r.position.y - rad) / cell)))
		var j1 := mini(nz - 1, int(floor((r.end.y + rad) / cell)))
		for j in range(j0, j1 + 1):
			var cz := (j + 0.5) * cell
			var dz := maxf(maxf(r.position.y - cz, cz - r.end.y), 0.0)
			for i in range(i0, i1 + 1):
				var cx := (i + 0.5) * cell
				var dx := maxf(maxf(r.position.x - cx, cx - r.end.x), 0.0)
				if dx * dx + dz * dz < rad * rad - 0.000001:
					blocked[j * nx + i] = 1

	func is_free(i: int, j: int) -> bool:
		return i >= 0 and i < nx and j >= 0 and j < nz and blocked[j * nx + i] == 0

	func flood(seeds: Array) -> PackedByteArray:
		var seen := PackedByteArray()
		seen.resize(nx * nz)
		seen.fill(0)
		var stack: Array = []
		for s: Vector2i in seeds:
			if is_free(s.x, s.y) and seen[s.y * nx + s.x] == 0:
				seen[s.y * nx + s.x] = 1
				stack.append(s)
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var a := c + dv
				if is_free(a.x, a.y) and seen[a.y * nx + a.x] == 0:
					seen[a.y * nx + a.x] = 1
					stack.append(a)
		return seen

	func near(seen: PackedByteArray, p: Vector2, dist: float) -> bool:
		var i0 := maxi(0, int(floor((p.x - dist) / cell)))
		var i1 := mini(nx - 1, int(floor((p.x + dist) / cell)))
		var j0 := maxi(0, int(floor((p.y - dist) / cell)))
		var j1 := mini(nz - 1, int(floor((p.y + dist) / cell)))
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				if seen[j * nx + i] != 0 and centre(i, j).distance_squared_to(p) <= dist * dist + 0.000001:
					return true
		return false


static func _walk(bp: Dictionary, real: Dictionary, rad: float, cell: float) -> Dictionary:
	var w := float(real.w)
	var d := float(real.d)
	var g := Grid.new(w, d, cell)
	for sg: Rect2 in _wall_segments(bp, w, d):
		g.stamp(sg, rad)
	for p: Dictionary in real.props:
		if bool(p.blocks):
			g.stamp(_rect(p), rad)
	var doors: Array = []
	var ents: Array = bp.get("entrances", [])
	var main := 0
	for i in ents.size():
		if bool((ents[i] as Dictionary).get("main", false)):
			main = i
			break
	var k := 0
	for e: Dictionary in ents:
		var o := _opening(e, w, d)
		var seeds: Array = []
		for j in g.nz:
			for i in g.nx:
				var c := g.centre(i, j)
				var along := c.x if String(o[0]) in ["n", "s"] else c.y
				var dep := 0.0
				match String(o[0]):
					"n":
						dep = c.y
					"s":
						dep = d - c.y
					"w":
						dep = c.x
					_:
						dep = w - c.x
				if float(o[1]) - EPS <= along and along <= float(o[2]) + EPS and dep <= 0.8 and g.is_free(i, j):
					seeds.append(Vector2i(i, j))
		doors.append({"name": "%s%d" % [String(e.get("kind", "door")), k], "seeds": seeds})
		k += 1
	var seen := PackedByteArray()
	if doors.is_empty():
		seen.resize(g.nx * g.nz)
		seen.fill(0)
	else:
		seen = g.flood((doors[main] as Dictionary).seeds)
	return {"g": g, "seen": seen, "doors": doors}


# ------------------------------------------------------------------ the rules (I01-I12)

## Findings ["I05 <blueprint>: <what>", ...] for a blueprints document (default: the active theme's), with the
## prop vocabulary and play bands given or loaded. `known_types`: building type ids I10 checks against (empty: not
## checked; the Python lint checks them against the game's data).
static func validate(doc: Dictionary = {}, props: Dictionary = {}, play: Dictionary = {}, known_types: Array = []) -> Array:
	var D := data()
	var dd := doc if not doc.is_empty() else (D.doc as Dictionary)
	var vocab := props if not props.is_empty() else (D.props as Dictionary)
	var pl := play if not play.is_empty() else (D.play as Dictionary)
	var L := _Lint.new(dd, vocab, pl, known_types)
	L.run()
	return L.out


## validate() and the clear-floor share of every realisation of every blueprint, {findings, share: {id: {label:
## share}}} (the share is what the parity fixture of the Python lint holds).
static func lint(doc: Dictionary = {}, props: Dictionary = {}, play: Dictionary = {}, known_types: Array = []) -> Dictionary:
	var D := data()
	var dd := doc if not doc.is_empty() else (D.doc as Dictionary)
	var vocab := props if not props.is_empty() else (D.props as Dictionary)
	var pl := play if not play.is_empty() else (D.play as Dictionary)
	var L := _Lint.new(dd, vocab, pl, known_types)
	L.run()
	return {"findings": L.out, "share": L.share}


class _Lint:
	extends RefCounted
	var doc: Dictionary
	var vocab: Dictionary
	var b: Dictionary
	var known: Array
	var out: Array = []
	var share: Dictionary = {}
	var changes: Array
	var door_kinds: Array
	var light_kinds: Array
	var loot_kinds: Array
	var hung := ""

	func _init(p_doc: Dictionary, p_vocab: Dictionary, p_play: Dictionary, p_known: Array) -> void:
		doc = p_doc
		vocab = p_vocab
		b = InteriorBlueprints.bands(p_play)
		known = p_known
		var v: Dictionary = doc.get("vocab", {})
		changes = v.get("changes", [])
		door_kinds = v.get("door_kinds", [])
		light_kinds = v.get("light_kinds", [])
		loot_kinds = v.get("loot_kinds", [])
		hung = String(v.get("hung_light", ""))

	func f(rule: String, where: String, msg: String) -> void:
		out.append("%s %s: %s" % [rule, where, msg])

	func run() -> void:
		if not schema():
			return
		for bp: Dictionary in doc.blueprints:
			points(bp)
			heights(bp)
			spots(bp)
			realised(bp)
		programmes()

	static func _is_pair(v: Variant) -> bool:
		return v is Array and (v as Array).size() == 2

	func schema() -> bool:
		if String(doc.get("format", "")) != "realm-interior-blueprints":
			f("I01", "doc", "format is not realm-interior-blueprints")
		if not (doc.get("blueprints") is Array):
			f("I01", "doc", "blueprints is not a list")
			return false
		var ok := true
		var seen := {}
		var order: Array = (doc.get("wealth", {}) as Dictionary).get("order", [])
		var progs: Dictionary = doc.get("buildings", {})
		for bp: Dictionary in doc.blueprints:
			var bid := String(bp.get("id", "?"))
			var miss: Array = []
			for k: String in ["id", "purposes", "buildings", "wealth", "size", "entrances", "props", "lights", "work", "loot",
					"variants", "change"]:
				if not bp.has(k):
					miss.append(k)
			if not miss.is_empty():
				f("I01", bid, "missing " + ", ".join(PackedStringArray(miss)))
				ok = false
				continue
			if seen.has(bid):
				f("I01", bid, "duplicate id")
			seen[bid] = true
			for k: String in ["w", "d", "h"]:
				var rng: Variant = (bp.size as Dictionary).get(k)
				if not (_is_pair(rng) and 0.0 < float(rng[0]) and float(rng[0]) <= float(rng[1])):
					f("I01", bid, "size.%s is not a [min, max] range" % k)
					ok = false
			for wv: Variant in bp.wealth:
				if String(wv) != "*" and not order.has(String(wv)):
					f("I01", bid, "unknown wealth %s" % wv)
			for pg: Variant in bp.buildings:
				if String(pg) != "*" and not progs.has(String(pg)):
					f("I01", bid, "unknown building programme %s" % pg)
			var has_main := false
			for e: Dictionary in bp.entrances:
				has_main = has_main or bool(e.get("main", false))
				if not (String(e.get("side", "")) in SIDES) or not door_kinds.has(String(e.get("kind", "internal"))):
					f("I01", bid, "bad entrance %s" % [e])
					ok = false
			if not has_main:
				f("I01", bid, "no main entrance")
			var mods: Array = (bp.variants as Array).duplicate()
			for c: String in changes:
				mods.append((bp.change as Dictionary).get(c))
			for m: Variant in mods:
				if m is Dictionary:
					var sw: Dictionary = (m as Dictionary).get("swap", {})
					for a: String in sw:
						if not vocab.has(String(sw[a])):
							f("I01", bid, "swap to unknown prop %s" % sw[a])
			var lists: Array = [["props", bp.props]]
			for v: Dictionary in bp.variants:
				lists.append(["variant " + String(v.get("id", "")), v.get("add", [])])
			for c: String in changes:
				var cv: Variant = (bp.change as Dictionary).get(c)
				if cv is Dictionary:
					lists.append(["change " + c, (cv as Dictionary).get("add", [])])
			for wl: Array in lists:
				var where := String(wl[0])
				var k := 0
				for p: Dictionary in wl[1]:
					if not vocab.has(InteriorBlueprints.pid(p)):
						f("I01", bid, "%s: unknown prop %s" % [where, InteriorBlueprints.pid(p)])
					if not (String(p.get("facing", "s")) in FACINGS):
						f("I01", bid, "%s: bad facing %s" % [where, p.get("facing")])
					var anc := String(p.get("anchor", ""))
					if anc != "" and not _anchor_ok(anc):
						f("I01", bid, "%s: bad anchor %s" % [where, anc])
					if p.has("by"):
						var of: Variant = (p.by as Dictionary).get("of")
						var lim: int = k if where == "props" else (bp.props as Array).size()
						if not ((of is int or of is float) and int(of) >= 0 and int(of) < lim) or not (String((p.by as Dictionary).get("side", "s")) in SIDES):
							f("I01", bid, "%s: bad by %s" % [where, p.by])
							ok = false
					elif not _is_pair(p.get("at")):
						f("I01", bid, "%s: prop %s has neither at nor by" % [where, InteriorBlueprints.pid(p)])
						ok = false
					k += 1
			for key: String in ["lights", "work", "sleep", "loot"]:
				for sp: Dictionary in bp.get(key, []):
					if sp.has("of"):
						var of2: Variant = sp.of
						if not ((of2 is int or of2 is float) and int(of2) >= 0 and int(of2) < (bp.props as Array).size()) or not (String(sp.get("side", "s")) in SIDES):
							f("I01", bid, "%s spot: bad of %s" % [key, sp])
							ok = false
					elif not _is_pair(sp.get("at")):
						f("I01", bid, "%s spot without at or of" % key)
						ok = false
			for l: Dictionary in bp.lights:
				if not light_kinds.has(String(l.get("kind", ""))):
					f("I01", bid, "unknown light kind %s" % l.get("kind", ""))
			for l: Dictionary in bp.loot:
				if not loot_kinds.has(String(l.get("kind", ""))):
					f("I01", bid, "unknown loot kind %s" % l.get("kind", ""))
			for v: Dictionary in bp.variants:
				if String(v.get("id", "")) == "" or float(v.get("weight", 1)) <= 0.0:
					f("I01", bid, "variant without id or weight")
		return ok

	static func _anchor_ok(a: String) -> bool:
		if a.begins_with("wall:") and a.length() == 6:
			return a.substr(5) in SIDES
		if a.begins_with("corner:") and a.length() == 9:
			return a.substr(7, 1) in ["n", "s"] and a.substr(8, 1) in ["e", "w"]
		return false

	func points(bp: Dictionary) -> void:
		var bid := String(bp.id)
		var pts: Array = []
		for p: Dictionary in bp.props:
			if p.has("at"):
				pts.append(["prop " + InteriorBlueprints.pid(p), p.at])
		for v: Dictionary in bp.variants:
			for p: Dictionary in v.get("add", []):
				if p.has("at"):
					pts.append(["variant prop " + InteriorBlueprints.pid(p), p.at])
		for c: String in changes:
			var cv: Variant = (bp.change as Dictionary).get(c)
			if cv is Dictionary:
				for p: Dictionary in (cv as Dictionary).get("add", []):
					if p.has("at"):
						pts.append(["change prop " + InteriorBlueprints.pid(p), p.at])
		for key: String in ["lights", "work", "sleep", "loot"]:
			for s: Dictionary in bp.get(key, []):
				if not s.has("of"):
					pts.append([key, s.get("at", [-1, -1])])
		for p: Array in bp.get("customer", []):
			pts.append(["customer", p])
		for seg: Array in bp.get("sight", []):
			pts.append(["sight", seg[0]])
			pts.append(["sight", seg[1]])
		for e: Dictionary in bp.entrances:
			pts.append(["entrance", [float(e.get("at", 0.5)), 0.5]])
		for wp: Array in pts:
			var p: Array = wp[1]
			if not (float(p[0]) >= -EPS and float(p[0]) <= 1.0 + EPS and float(p[1]) >= -EPS and float(p[1]) <= 1.0 + EPS):
				f("I02", bid, "%s at %s outside [0, 1]" % [wp[0], p])

	func heights(bp: Dictionary) -> void:
		var bid := String(bp.id)
		var hmin := float((bp.size.h as Array)[0])
		var need := maxf(float(b.h2), float(b.room_h))
		if hmin + EPS < need:
			f("I03", bid, "room height %.2f < %.2f (SCALE H2 / interior.room_h_min)" % [hmin, need])
		for l: Dictionary in bp.lights:
			if String(l.get("kind", "")) == hung and not (float(b.lamp) - EPS <= float(l.get("h", 0)) and float(l.get("h", 0)) <= hmin + EPS):
				f("I03", bid, "hung lamp at %.2f m: bottom under %.2f m or over the ceiling" % [float(l.get("h", 0)), float(b.lamp)])
		var allp: Array = (bp.props as Array).duplicate()
		for v: Dictionary in bp.variants:
			allp.append_array(v.get("add", []))
		for p: Dictionary in allp:
			var rec: Dictionary = vocab.get(InteriorBlueprints.pid(p), {})
			if not rec.is_empty() and not bool(rec.get("through", false)) and float(rec.size[2]) > hmin - 0.1 + EPS:
				f("I03", bid, "prop %s %.2f m tall under a %.2f m ceiling" % [InteriorBlueprints.pid(p), float(rec.size[2]), hmin])

	func spots(bp: Dictionary) -> void:
		var bid := String(bp.id)
		var sleep_p: Array = doc.get("sleep_purposes", [])
		var work_p: Array = doc.get("work_purposes", [])
		var has_sleep := false
		var has_work := false
		for pu: Variant in bp.purposes:
			has_sleep = has_sleep or sleep_p.has(pu)
			has_work = has_work or work_p.has(pu)
		if (bp.loot as Array).is_empty():
			f("I11", bid, "no loot spot")
		if has_sleep and (bp.get("sleep", []) as Array).is_empty():
			f("I11", bid, "a sleeping purpose without sleep spots")
		if has_work and (bp.get("work", []) as Array).is_empty():
			f("I11", bid, "a work purpose without work spots")
		if bool(bp.get("public", false)):
			var cp: Array = bp.get("customer", [])
			if cp.size() < 2:
				f("I11", bid, "public room without a customer path")
			else:
				var w := float(bp.size.w[0])
				var d := float(bp.size.d[0])
				var p0 := Vector2(float(cp[0][0]) * w, float(cp[0][1]) * d)
				var near := false
				for e: Dictionary in bp.entrances:
					if String(e.get("kind", "")) in ["front", "back"] and p0.distance_to(InteriorBlueprints.door_point(e, w, d)) <= 1.5:
						near = true
				if not near:
					f("I11", bid, "customer path does not start at a street entrance")
		if (bp.variants as Array).size() < 2:
			f("I11", bid, "fewer than 2 variants")
		for c: String in changes:
			if not ((bp.change as Dictionary).get(c) is Dictionary):
				f("I11", bid, "change %s missing" % c)

	func realised(bp: Dictionary) -> void:
		var bid := String(bp.id)
		var store := bool(bp.get("store", false))
		var gaps := {}
		var gap_keys: Array = []
		var mods: Array = [["base", "", ""]]
		for v: Dictionary in bp.variants:
			mods.append(["variant " + String(v.id), String(v.id), ""])
		for c: String in changes:
			if (bp.change as Dictionary).get(c) is Dictionary:
				mods.append(["change " + c, "", c])
		for sn: String in ["min", "max"]:
			var si := 0 if sn == "min" else 1
			var w := float(bp.size.w[si])
			var d := float(bp.size.d[si])
			for m: Array in mods:
				var label := "%s %s" % [sn, m[0]]
				var real := InteriorBlueprints._realize_canon(bp, vocab, w, d, String(m[1]), String(m[2]))
				var props: Array = real.props
				var blk: Array = []
				for p: Dictionary in props:
					if bool(p.blocks):
						blk.append(p)
				_doors(bp, label, w, d, blk)
				_fronts(bid, label, props, blk)
				_inside(bid, label, w, d, props)
				_gaps(String(m[0]), sn, w, d, blk, gaps, gap_keys)
				_walks(bp, label, real, store)
				_sight(bid, label, real, blk)
		for key: String in gap_keys:
			var by: Dictionary = gaps[key]
			for s: String in ["min", "max"]:
				if by.has(s) and float(b.tight) + EPS < float(by[s]) and float(by[s]) < float(b.way_w) - EPS:
					f("I07", bid, "%s %s leaves %.2f m (touch: <= %.2f, or a way: >= %.2f)" % [s, key, float(by[s]), float(b.tight), float(b.way_w)])
					break

	func _doors(bp: Dictionary, label: String, w: float, d: float, blk: Array) -> void:
		var bid := String(bp.id)
		for e: Dictionary in bp.entrances:
			var o := InteriorBlueprints._opening(e, w, d)
			var s := String(o[0])
			var lo := float(o[1])
			var hi := float(o[2])
			var ew := float(e.get("w", 1.0))
			if label == "min base":
				if ew + EPS < float(b.door_w):
					f("I04", bid, "entrance %s %.2f m wide < door_w %.2f" % [s, ew, float(b.door_w)])   # voice-lint: ok (the blueprint lint's own report)
				if lo < 0.1 - EPS or hi > float(o[3]) - 0.1 + EPS:
					f("I04", bid, "entrance %s does not fit its wall at the smallest size" % s)
			var leaves := maxi(1, int(e.get("leaves", 1)))
			var depth := maxf(float(b.keep), ew / leaves if bool(e.get("leaf", true)) else 0.0)
			var ex := float(b.keep_extra) / 2.0
			var z := Rect2()
			match s:
				"s":
					z = Rect2(lo - ex, d - depth, hi - lo + 2.0 * ex, depth)
				"n":
					z = Rect2(lo - ex, 0.0, hi - lo + 2.0 * ex, depth)
				"w":
					z = Rect2(0.0, lo - ex, depth, hi - lo + 2.0 * ex)
				_:
					z = Rect2(w - depth, lo - ex, depth, hi - lo + 2.0 * ex)
			for p: Dictionary in blk:
				var ov := InteriorBlueprints._overlap(InteriorBlueprints._rect(p), z)
				if ov.x > 0.01 and ov.y > 0.01:
					f("I04", bid, "%s: %s in the keep-clear of the %s entrance" % [label, p.id, s])

	func _fronts(bid: String, label: String, props: Array, blk: Array) -> void:
		for p: Dictionary in props:
			var kf := float(p.keep_front)
			if kf <= 0.0:
				continue
			var r0 := InteriorBlueprints._rect(p)
			var zone := Rect2()
			match String(p.facing):
				"s":
					zone = Rect2(r0.position.x, r0.end.y, r0.size.x, kf)
				"n":
					zone = Rect2(r0.position.x, r0.position.y - kf, r0.size.x, kf)
				"e":
					zone = Rect2(r0.end.x, r0.position.y, kf, r0.size.y)
				_:
					zone = Rect2(r0.position.x - kf, r0.position.y, kf, r0.size.y)
			for q: Dictionary in blk:
				if is_same(q, p):
					continue
				var ov := InteriorBlueprints._overlap(InteriorBlueprints._rect(q), zone)
				if ov.x > 0.01 and ov.y > 0.01:
					f("I04", bid, "%s: %s stands in front of %s" % [label, q.id, p.id])

	func _inside(bid: String, label: String, w: float, d: float, props: Array) -> void:
		for k in props.size():
			var p: Dictionary = props[k]
			var rp := InteriorBlueprints._rect(p)
			if rp.position.x < -0.01 or rp.position.y < -0.01 or rp.end.x > w + 0.01 or rp.end.y > d + 0.01:
				f("I08", bid, "%s: %s outside the walls" % [label, p.id])
			if not bool(p.blocks):
				continue
			for k2 in range(k + 1, props.size()):
				var q: Dictionary = props[k2]
				if bool(q.blocks):
					var ov := InteriorBlueprints._overlap(rp, InteriorBlueprints._rect(q))
					if ov.x > 0.01 and ov.y > 0.01:
						f("I08", bid, "%s: %s overlaps %s" % [label, p.id, q.id])

	func _gaps(mod: String, sn: String, w: float, d: float, blk: Array, gaps: Dictionary, keys: Array) -> void:
		var rects: Array = []
		for p: Dictionary in blk:
			rects.append(InteriorBlueprints._rect(p))
		var walls := {"w": Rect2(-1.0, 0.0, 1.0, d), "e": Rect2(w, 0.0, 1.0, d), "n": Rect2(0.0, -1.0, w, 1.0), "s": Rect2(0.0, d, w, 1.0)}
		var tight := float(b.tight)
		var way := float(b.way_w)
		for k in blk.size():
			var rp: Rect2 = rects[k]
			for s: String in ["w", "e", "n", "s"]:
				var key := "%s: %s to wall %s #%d" % [mod, blk[k].id, s, k]
				var gv := InteriorBlueprints._rect_gap(rp, walls[s])
				if tight < gv and gv < way:
					var others := rects.duplicate()
					others.remove_at(k)
					if InteriorBlueprints._gap_filled(rp, walls[s], others):
						gv = 0.0
				_put(gaps, keys, key, sn, gv)
			for k2 in range(k + 1, blk.size()):
				var key2 := "%s: %s to %s #%d-%d" % [mod, blk[k].id, blk[k2].id, k, k2]
				var gv2 := InteriorBlueprints._rect_gap(rp, rects[k2])
				if tight < gv2 and gv2 < way:
					var others2: Array = []
					for m in rects.size():
						if m != k and m != k2:
							others2.append(rects[m])
					if InteriorBlueprints._gap_filled(rp, rects[k2], others2):
						gv2 = 0.0
				_put(gaps, keys, key2, sn, gv2)

	static func _put(gaps: Dictionary, keys: Array, key: String, sn: String, v: float) -> void:
		if not gaps.has(key):
			gaps[key] = {}
			keys.append(key)
		gaps[key][sn] = v

	func _walks(bp: Dictionary, label: String, real: Dictionary, store: bool) -> void:
		var bid := String(bp.id)
		var cell := float(b.cell)
		var wk := InteriorBlueprints._walk(bp, real, float(b.r), cell)
		var g: InteriorBlueprints.Grid = wk.g
		var seen: PackedByteArray = wk.seen
		for dr: Dictionary in wk.doors:
			var hit := false
			for s: Vector2i in dr.seeds:
				hit = hit or seen[s.y * g.nx + s.x] != 0
			if not hit:
				f("I05", bid, "%s: entrance %s not reached from the main entrance" % [label, dr.name])
		for key: String in ["work", "sleep"]:
			for p: Vector2 in real[key]:
				if not g.near(seen, p, cell):
					f("I05", bid, "%s: %s spot (%.2f, %.2f) is not standing floor reached from the door" % [label, key, p.x, p.y])
		for p: Vector2 in real.loot:
			if not g.near(seen, p, float(b.reach)):
				f("I05", bid, "%s: loot spot (%.2f, %.2f) out of reach" % [label, p.x, p.y])
		var cp: Array = real.customer
		for p: Vector2 in cp:
			if not g.near(seen, p, cell):
				f("I05", bid, "%s: customer point (%.2f, %.2f) not reached" % [label, p.x, p.y])
		for i in range(cp.size() - 1):
			var a: Vector2 = cp[i]
			var c: Vector2 = cp[i + 1]
			var n := maxi(1, int(a.distance_to(c) / (cell / 2.0)))
			for t in n + 1:
				var q := a.lerp(c, float(t) / n)
				if not g.near(seen, q, cell):
					f("I05", bid, "%s: customer path blocked near (%.2f, %.2f)" % [label, q.x, q.y])
					break
		var empty := InteriorBlueprints.Grid.new(float(real.w), float(real.d), cell)
		for sg: Rect2 in InteriorBlueprints._wall_segments(bp, float(real.w), float(real.d)):
			empty.stamp(sg, float(b.r))
		var total := 0
		for v: int in empty.blocked:
			if v == 0:
				total += 1
		var got := 0
		for v: int in seen:
			got += v
		var sh := float(got) / total if total > 0 else 0.0
		if not share.has(bid):
			share[bid] = {}
		share[bid][label] = snappedf(sh, 0.0001)
		var need := float(b.share_store) if store else float(b.share)
		if sh + EPS < need:
			f("I09", bid, "%s: cramped, %d%% of the floor clear (needs %d%%)" % [label, int(round(sh * 100)), int(round(need * 100))])
		var wr := float(b.way_w) / 2.0
		var wk2 := InteriorBlueprints._walk(bp, real, wr, cell)
		var g2: InteriorBlueprints.Grid = wk2.g
		var seen2: PackedByteArray = wk2.seen
		for dr2: Dictionary in wk2.doors:
			var hit2 := false
			for s2: Vector2i in dr2.seeds:
				hit2 = hit2 or seen2[s2.y * g2.nx + s2.x] != 0
			if not hit2:
				f("I06", bid, "%s: no %.2f m way from the main entrance to %s" % [label, float(b.way_w), dr2.name])
		for key: String in ["work", "sleep"]:
			for p: Vector2 in real[key]:
				if not g2.near(seen2, p, float(b.reach)):
					f("I06", bid, "%s: no %.2f m way to the %s spot (%.2f, %.2f)" % [label, float(b.way_w), key, p.x, p.y])
		for p: Vector2 in cp:
			if not g2.near(seen2, p, float(b.reach)):
				f("I06", bid, "%s: no %.2f m way along the customer path at (%.2f, %.2f)" % [label, float(b.way_w), p.x, p.y])

	func _sight(bid: String, label: String, real: Dictionary, blk: Array) -> void:
		for seg: Array in real.sight:
			var a: Vector2 = seg[0]
			var c: Vector2 = seg[1]
			var n := maxi(1, int(a.distance_to(c) / 0.1))
			var hit := ""
			for t in n + 1:
				var q := a.lerp(c, float(t) / n)
				for p: Dictionary in blk:
					var rp := InteriorBlueprints._rect(p)
					if float(p.h) > float(b.eye) and rp.position.x < q.x and q.x < rp.end.x and rp.position.y < q.y and q.y < rp.end.y:
						hit = String(p.id)
				if hit != "":
					break
			if hit != "":
				f("I12", bid, "%s: %s blocks a sight line" % [label, hit])

	func programmes() -> void:
		var bps: Array = doc.get("blueprints", [])
		var progs: Dictionary = doc.get("buildings", {})
		var order: Array = (doc.get("wealth", {}) as Dictionary).get("order", [])
		var trades: Dictionary = doc.get("trades", {})
		var used := {}
		for pid: String in progs:
			var pg: Dictionary = progs[pid]
			var purp: Array = []
			for r: Dictionary in pg.get("rooms", []):
				purp.append(String(r.purpose))
				used[String(r.purpose)] = true
			if not known.is_empty():
				for t: Variant in pg.get("types", []):
					if not known.has(String(t)):
						f("I10", pid, "unknown building type %s" % t)
			for tr: Variant in pg.get("trades", []):
				if String(tr) != "*" and not trades.has(String(tr)):
					f("I10", pid, "unknown trade %s" % tr)
			var pairs: Array = (pg.get("near", []) as Array) + (pg.get("far", []) as Array)
			for pr: Array in pairs:
				if not purp.has(String(pr[0])) or not purp.has(String(pr[1])):
					f("I10", pid, "near/far pair %s-%s names a purpose the programme lacks" % [pr[0], pr[1]])
			var pw: Array = pg.get("wealth", order)
			for r: Dictionary in pg.get("rooms", []):
				for wv: Variant in r.get("wealth", pw):
					if not pw.has(wv):
						f("I10", pid, "room %s names wealth %s the programme lacks" % [r.purpose, wv])
						continue
					var hit := false
					for bp: Dictionary in bps:
						if (bp.get("purposes", []) as Array).has(r.purpose) \
								and ((bp.get("buildings", []) as Array).has("*") or (bp.get("buildings", []) as Array).has(pid)) \
								and ((bp.get("wealth", []) as Array).has("*") or (bp.get("wealth", []) as Array).has(wv)):
							hit = true
							break
					if not hit:
						f("I10", pid, "no blueprint for %s at wealth %s" % [r.purpose, wv])
			if (pg.get("rooms", []) as Array).is_empty():
				f("I10", pid, "programme without rooms")
		for tid: String in trades:
			var has := false
			for pid2: String in progs:
				has = has or ((progs[pid2] as Dictionary).get("trades", []) as Array).has(tid)
			if not has:
				f("I10", tid, "trade has no building programme")
		for bp: Dictionary in bps:
			var any := false
			for pu: Variant in bp.get("purposes", []):
				any = any or used.has(String(pu))
			if not any:
				f("I10", String(bp.get("id", "?")), "blueprint serves no programme's room")
		var cov: Dictionary = doc.get("coverage", {})
		if bps.size() < int(cov.get("blueprints_min", 0)):
			f("I10", "doc", "%d blueprints < coverage.blueprints_min %d" % [bps.size(), int(cov.blueprints_min)])
		for wv2: Variant in cov.get("home_wealth", []):
			var ok := false
			for pid3: String in progs:
				var pg3: Dictionary = progs[pid3]
				ok = ok or ((pg3.get("wealth", []) as Array).has(wv2) and bool(pg3.get("home", false)))
			if not ok:
				f("I10", "doc", "no home programme for wealth %s" % wv2)
		for kd: Variant in cov.get("kinds", []):
			var ok2 := false
			for pid4: String in progs:
				ok2 = ok2 or String((progs[pid4] as Dictionary).get("kind", "")) == String(kd)
			if not ok2:
				f("I10", "doc", "no programme of kind %s" % kd)
