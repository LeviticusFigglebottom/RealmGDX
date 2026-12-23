class_name RoomBlueprints
extends RefCounted
## Dungeon room blueprints (cloud S, docs/cloud/s/BLUEPRINTS.md): load the active theme's programmes, blueprints and
## prop vocabulary (data packs merge rows by id before this reads them), validate them by the same rules as
## tools/dungeon_blueprints/blueprint_lint.py (B01-B07, B10-B12 here; B08/B09 programme coverage there and in
## test_room_blueprints), pick one for a room, and realize it in room-local metres. Pure data: no nodes, no voxels.
## Core code: the kinds, purposes and props are data ids; no theme nouns here.

const PLAY_REL := "dungeons/play_space.json"
const PROPS_SUB := "dungeons/props.json"
const BP_DIR_SUB := "dungeons/blueprints"
## The file of shared blueprints beside one file per kind of the theme's kinds.json.
const SHARED_FILE := "shared"
## The shipped blueprints' proofs: {id: proof_of()} of every blueprint that passed validate(), written by
## tools/write_blueprint_sums.gd and held fresh by test_room_blueprints. The geometry rules take about 0.1 s a blueprint
## (45 s for the library, on the frame a player first stood in a room): a blueprint that is, with its props and the play
## space, exactly what was proved is not proved again. A pack's new or changed one still is.
const SUMS_SUB := "dungeons/blueprint_sums.json"
const SIDES := ["n", "s", "e", "w"]
const FACINGS := ["n", "s", "e", "w", "in", "out", "door"]
## Tolerance (metres, and grid cells) both validators use, so float32 positions here judge as Python's floats do.
const EPS := 0.0001
const WALL_TS := [0.15, 0.85, 0.5, 0.3, 0.7, 0.05, 0.95, 0.4, 0.6, 0.2, 0.8]

static var _cache: Dictionary = {}
static var _cache_id := ""
static var _mutex := Mutex.new()


## {play, props, blueprints: Array, by_id, programmes: {kind: programme}, files: [names], invalid: {id: [rules]}}.
## Blueprints that fail validation are left out of `blueprints` (listed in `invalid`), so a broken pack row never
## reaches the generator.
static func library() -> Dictionary:
	_mutex.lock()
	var id := ThemeData.active_id() + "|" + DataRoot.dir()
	if _cache.is_empty() or _cache_id != id:
		_cache = build_library(_load_files())
		_cache_id = id
	var out := _cache
	_mutex.unlock()
	return out


static func clear_cache() -> void:
	_mutex.lock()
	_cache = {}
	_mutex.unlock()


static func _load_files() -> Dictionary:
	var files := {}
	var names: Array = (SiteDungeonPlanner.theme_kinds().get("kinds", {}) as Dictionary).keys()
	names.sort()
	names.append(SHARED_FILE)
	for f: String in names:
		var v: Variant = ThemeData.load_json("%s/%s.json" % [BP_DIR_SUB, f])
		if v is Dictionary:
			files[f] = v
	var play_v: Variant = DataRoot.load_json(PLAY_REL)
	var props_v: Variant = ThemeData.load_json(PROPS_SUB)
	var sums_v: Variant = ThemeData.load_json(SUMS_SUB)
	return {sums = (sums_v as Dictionary).get("sums", {}) if sums_v is Dictionary else {}, files = files, play = play_v if play_v is Dictionary else {}, props = (props_v as Dictionary).get("props", {}) if props_v is Dictionary else {}}


## Builds the library from loaded documents {files: {name: doc}, play, props} (tests plant faults through this).
static func build_library(src: Dictionary) -> Dictionary:
	var props: Dictionary = (src.get("props", {}) as Dictionary).duplicate()
	var files: Dictionary = src.get("files", {})
	var names := files.keys()
	names.sort()
	for n: Variant in names:
		props.merge((files[n] as Dictionary).get("props", {}), true)
	var sums: Dictionary = src.get("sums", {})
	var play_s := JSON.stringify(src.get("play", {})) if not sums.is_empty() else ""
	var lib := {play = src.get("play", {}), props = props, blueprints = [], by_id = {}, programmes = {}, invalid = {}, files = names}
	for n: Variant in names:
		var doc: Dictionary = files[n]
		if doc.get("programme") is Dictionary:
			lib.programmes[String(doc.get("kind", n))] = doc.programme
		for bp_v: Variant in doc.get("blueprints", []):
			if not (bp_v is Dictionary):
				continue
			var bp: Dictionary = bp_v
			var proved := String(sums.get(String(bp.get("id", "")), ""))
			var errs: Array[String] = []
			if proved == "" or proved != proof_of(bp, props, play_s):
				errs = validate(bp, props, lib.play)
			if lib.by_id.has(String(bp.get("id", ""))):
				errs.append("B01 id repeats")
			if errs.is_empty():
				lib.blueprints.append(bp)
				lib.by_id[String(bp.id)] = bp
			else:
				lib.invalid[String(bp.get("id", "?"))] = errs
	return lib


## {id: proof} of every blueprint of the active theme that passes validate(), each proved now (the kept proofs unread).
static func prove_all() -> Dictionary:
	var src := _load_files()
	src["sums"] = {}
	var lib := build_library(src)
	var play_s := JSON.stringify(src.get("play", {}))
	var out := {}
	var ids: Array = (lib.by_id as Dictionary).keys()
	ids.sort()
	for id: Variant in ids:
		out[String(id)] = proof_of(lib.by_id[id], lib.props, play_s)
	return out


## What validate() judges of `bp`, as one digest: the blueprint, the props it places and the play space (`play_s`: its
## JSON text).
static func proof_of(bp: Dictionary, props: Dictionary, play_s: String) -> String:
	var used := {}
	if bp.get("props") is Array and bp.get("variants") is Array and bp.get("change") is Dictionary:
		for p_v: Variant in _all_props(bp):
			if p_v is Dictionary:
				used[pname(p_v)] = props.get(pname(p_v), null)
	return (JSON.stringify(bp) + JSON.stringify(used) + play_s).sha256_text().left(16)


# ------------------------------------------------------------------ validate

## Rule ids with a short reason ("B04 ...") for one blueprint; [] when it passes.
static func validate(bp: Dictionary, props: Dictionary, play: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	for key: String in ["id", "kinds", "purposes", "roles", "size", "entrances", "props", "lights", "patrol", "change", "variants"]:
		if not bp.has(key):
			errs.append("B01 missing %s" % key)
	if not errs.is_empty():
		return errs
	var sz: Dictionary = bp.size if bp.size is Dictionary else {}
	for ax: String in ["w", "d", "h"]:
		var r: Variant = sz.get(ax)
		if not (r is Array and (r as Array).size() == 2 and float(r[0]) > 0.0 and float(r[0]) <= float(r[1])):
			errs.append("B01 size.%s" % ax)
	var mains := 0
	for e_v: Variant in bp.entrances:
		var e: Dictionary = e_v
		if bool(e.get("main", false)):
			mains += 1
		if not SIDES.has(String(e.get("side", ""))):
			errs.append("B01 entrance side")
	if mains != 1:
		errs.append("B01 main entrances %d" % mains)
	if (bp.variants as Array).size() < 2:
		errs.append("B01 variants < 2")
	if (bp.patrol as Array).size() < 2:
		errs.append("B01 patrol < 2")
	for c: String in ["age", "flood", "fire", "occupant"]:
		if not (bp.change as Dictionary).has(c):
			errs.append("B01 change.%s" % c)
	for p_v: Variant in _all_props(bp):
		var p: Dictionary = p_v
		if not props.has(pname(p)):
			errs.append("B01 unknown prop %s" % pname(p))
		elif not FACINGS.has(String(p.get("facing", "n"))):
			errs.append("B01 facing")
		var at: Variant = p.get("at", [0.5, 0.5])
		if not (at is String and String(at) == "wall") and not _in01(at):
			errs.append("B02 prop %s outside" % pname(p))
	for key: String in ["lights", "loot", "ambush", "cover", "clue_spots"]:
		for r_v: Variant in bp.get(key, []):
			if not _in01((r_v as Dictionary).get("at")):
				errs.append("B02 %s outside" % key)
	for p_v: Variant in bp.patrol:
		if not _in01(p_v):
			errs.append("B02 patrol outside")
	if not errs.is_empty():
		return errs
	var FU: Dictionary = play.get("furnish", {})
	if float(sz.h[0]) < float(play.get("room_h_min", 3.0)) - 0.0001:
		errs.append("B03 height")
	var boss := (bp.roles as Array).has("boss")
	if boss and float(sz.h[0]) < float(play.get("boss_h_min", 6.0)) - 0.0001:
		errs.append("B10 boss height")
	for e_v: Variant in bp.entrances:
		var e: Dictionary = e_v
		var need := float(play.get("door_main_w", 2.0)) if bool(e.get("main", false)) else float(play.get("door_side_w", 1.2))
		if float(e.get("w", 0.0)) < need - 0.0001:
			errs.append("B03 entrance width")
	var cell := float(FU.get("cell", 0.25))
	var cap := float(FU.get("capsule_r", 0.28))
	var keep := float(FU.get("door_keep_clear", 1.0))
	var GE: Dictionary = play.get("generator", {})
	if not GE.is_empty():
		var box: Array = GE.get("boss_box" if boss else "room_box", [9.0, 11.75])
		if float(sz.w[0]) > float(box[0]) + EPS or float(sz.d[0]) > float(box[0]) + EPS:
			errs.append("B12 smallest size does not fit the generator's smallest room")
		if float(sz.h[0]) > float(GE.get("boss_h_fit_max" if boss else "h_fit_max", 6.0)) + EPS:
			errs.append("B12 lowest height above the level's room")
	var disc_r := 0.0
	if not GE.is_empty() and (boss or bool(bp.get("fight", false))):
		disc_r = float(GE.get("boss_disc_r" if boss else "fight_disc_r", 4.0))
	var sizes := [Vector2(float(sz.w[0]), float(sz.d[0])), Vector2(float(sz.w[0]), float(sz.d[1])),
		Vector2(float(sz.w[1]), float(sz.d[0])), Vector2(float(sz.w[1]), float(sz.d[1]))]
	for s_v: Variant in sizes:
		var s: Vector2 = s_v
		for lay: Array in layouts(bp):
			var placed := place_props(lay, props, s.x, s.y, bp.entrances, keep)
			var tag := "%s %dx%d" % [String(bp.id), int(s.x), int(s.y)]
			var bl: Array = []
			for q: Dictionary in placed:
				if float(q.u) < 0.0:
					errs.append("B07 no wall slot %s %s" % [tag, String(q.id)])
					continue
				var o := _sides(q)
				if o[0] < -0.001 or o[1] > s.x + 0.001 or o[2] < -0.001 or o[3] > s.y + 0.001:
					errs.append("B07 wall %s %s" % [tag, String(q.id)])
				if bool(q.blocks):
					bl.append(q)
			for i in bl.size():
				for j in range(i + 1, bl.size()):
					var a: Dictionary = bl[i]
					var b: Dictionary = bl[j]
					if absf(float(a.cx) - float(b.cx)) < (float(a.fw) + float(b.fw)) / 2.0 - 0.02 and absf(float(a.cz) - float(b.cz)) < (float(a.fd) + float(b.fd)) / 2.0 - 0.02:
						errs.append("B07 overlap %s %s %s" % [tag, String(a.id), String(b.id)])
			for e_v: Variant in bp.entrances:
				var kb := keep_box(e_v, s.x, s.y, keep)
				for q: Dictionary in bl:
					var o := _sides(q)
					if o[1] > kb[0] + 0.001 and o[0] < kb[1] - 0.001 and o[3] > kb[2] + 0.001 and o[2] < kb[3] - 0.001:
						errs.append("B06 %s %s" % [tag, String(q.id)])
			if disc_r > 0.0:
				for q: Dictionary in bl:
					var dx := maxf(absf(float(q.cx) - s.x / 2.0) - float(q.fw) / 2.0, 0.0)
					var dz := maxf(absf(float(q.cz) - s.y / 2.0) - float(q.fd) / 2.0, 0.0)
					if Vector2(dx, dz).length() < disc_r - EPS:
						errs.append("B11 %s %s in the clear disc" % [tag, String(q.id)])
			var sq := clear_square(bl, s.x, s.y, cell)
			if bool(bp.get("fight", false)) and sq < float(play.get("fight_clear", 8.0)) - 0.0001:
				errs.append("B04 %s clear %.2f" % [tag, sq])
			if boss and sq < float(play.get("boss_clear", 14.0)) - 0.0001:
				errs.append("B10 %s clear %.2f" % [tag, sq])
			var walk := walk_check(bp, bl, s.x, s.y, cell, cap)
			if walk != "":
				errs.append("B05 %s %s" % [tag, walk])
			if errs.size() > 12:
				return errs
	return errs


## A placement's prop id: "prop" (data packs merge list rows by "id", and a room places one prop many times);
## "id" is read too.
static func pname(p: Dictionary) -> String:
	return String(p.get("prop", p.get("id", "")))


static func _in01(p: Variant) -> bool:
	return p is Array and (p as Array).size() == 2 and float(p[0]) >= 0.0 and float(p[0]) <= 1.0 and float(p[1]) >= 0.0 and float(p[1]) <= 1.0


static func _all_props(bp: Dictionary) -> Array:
	var out: Array = (bp.props as Array).duplicate()
	for v: Dictionary in bp.variants:
		out.append_array(v.get("add", []))
	for c_v: Variant in (bp.change as Dictionary).values():
		if c_v is Dictionary:
			out.append_array((c_v as Dictionary).get("add", []))
			for sub: Variant in (c_v as Dictionary).values():
				if sub is Dictionary:
					out.append_array((sub as Dictionary).get("add", []))
	return out


## Every prop list the blueprint can produce: each variant, bare and under each change (age, flood, fire, every
## occupant entry).
static func layouts(bp: Dictionary) -> Array:
	var changes: Array = [{}]
	var ch: Dictionary = bp.change
	for c: String in ["age", "flood", "fire"]:
		if ch.get(c) is Dictionary:
			changes.append(ch[c])
	var occ: Variant = ch.get("occupant", {})
	if occ is Dictionary:
		var keys := (occ as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			if occ[k] is Dictionary:
				changes.append(occ[k])
	var out: Array = []
	for v: Dictionary in bp.variants:
		for c: Dictionary in changes:
			out.append(apply_change(bp.props, v, [c]))
	return out


## The prop list of variant `variant` under the changes in `changes` (each {remove: [ids], add: [props]}), in order.
static func apply_change(base: Array, variant: Dictionary, changes: Array) -> Array:
	var cur: Array = []
	var blocks: Array = [variant]
	blocks.append_array(changes)
	for p: Variant in base:
		cur.append((p as Dictionary).duplicate())
	for c_v: Variant in blocks:
		if not (c_v is Dictionary) or (c_v as Dictionary).is_empty():
			continue
		var c: Dictionary = c_v
		var rem: Array = c.get("remove", [])
		var keep: Array = []
		for p: Dictionary in cur:
			if not rem.has(pname(p)):
				keep.append(p)
		for p: Variant in c.get("add", []):
			keep.append((p as Dictionary).duplicate())
		cur = keep
	return cur


# ------------------------------------------------------------------ geometry (canonical frame, metres)

static func footprint(size: Array, facing: String) -> Vector2:
	var w := float(size[0])
	var d := float(size[1])
	return Vector2(d, w) if facing == "e" or facing == "w" else Vector2(w, d)


static func resolve_facing(f: String, u: float, v: float) -> String:
	if SIDES.has(f):
		return f
	if f == "door":
		return "s"
	var du := u - 0.5
	var dv := v - 0.5
	if f == "in":
		return ("w" if du > 0.0 else "e") if absf(du) > absf(dv) else ("n" if dv > 0.0 else "s")
	return ("e" if du > 0.0 else "w") if absf(du) > absf(dv) else ("s" if dv > 0.0 else "n")


## Props placed in a w x d room: [{id, cx, cz, fw, fd, blocks, facing, u, v, h}] (u < 0: no wall slot had room).
static func place_props(plist: Array, props: Dictionary, w: float, d: float, entrances: Array, keep: float) -> Array:
	var out: Array = []
	var free: Array = []
	for pr_v: Variant in plist:
		var pr: Dictionary = pr_v
		var pid := pname(pr)
		if not props.has(pid):
			continue
		if minf(w, d) < float(pr.get("min_side", 0.0)) - EPS:
			continue   # furniture that comes only when the room is stretched this far
		var at: Variant = pr.get("at", [0.5, 0.5])
		if at is String:
			free.append(pr)
			continue
		var pts: Array = [Vector2(float(at[0]), float(at[1]))]
		var rep: Variant = pr.get("repeat")
		if rep is Dictionary:
			var nv: Variant = (rep as Dictionary).get("n", [1, 1])
			var n := int(nv[1]) if nv is Array else int(nv)
			var span := float((rep as Dictionary).get("span", 0.8))
			pts = []
			for i in maxi(1, n):
				var t := 0.0 if n <= 1 else (float(i) / float(n - 1) - 0.5) * span
				pts.append(Vector2(float(at[0]) + t, float(at[1])) if String((rep as Dictionary).get("along", "u")) == "u" else Vector2(float(at[0]), float(at[1]) + t))
		var P: Dictionary = props[pid]
		for p: Vector2 in pts:
			var fac := resolve_facing(String(pr.get("facing", "n")), p.x, p.y)
			var fp := footprint(P.size, fac)
			var cx := p.x * w
			var cz := p.y * d
			match String(pr.get("anchor", "")):
				"wall:w": cx = fp.x / 2.0
				"wall:e": cx = w - fp.x / 2.0
				"wall:n": cz = fp.y / 2.0
				"wall:s": cz = d - fp.y / 2.0
			out.append({id = pid, cx = cx, cz = cz, fw = fp.x, fd = fp.y, blocks = bool(pr.get("blocks", P.get("blocks", true))),
				facing = fac, u = p.x, v = p.y, h = float(P.size[2])})
	for k in free.size():
		out.append(_place_on_wall(free[k], props, w, d, out, entrances, keep, k))
	return out


static func _place_on_wall(pr: Dictionary, props: Dictionary, w: float, d: float, placed: Array, entrances: Array, keep: float, k: int) -> Dictionary:
	var pid := pname(pr)
	var P: Dictionary = props[pid]
	var blk := bool(pr.get("blocks", P.get("blocks", true)))
	var order := ["n", "e", "w", "s"]
	order = order.slice(k % 4) + order.slice(0, k % 4)
	for side: String in order:
		for t: float in WALL_TS:
			var fac: String = {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
			var fp := footprint(P.size, fac)
			if fp.x > w or fp.y > d:
				continue
			var cx: float
			var cz: float
			if side == "n" or side == "s":
				cx = clampf(t * w, fp.x / 2.0, w - fp.x / 2.0)
				cz = fp.y / 2.0 if side == "n" else d - fp.y / 2.0
			else:
				cz = clampf(t * d, fp.y / 2.0, d - fp.y / 2.0)
				cx = fp.x / 2.0 if side == "w" else w - fp.x / 2.0
			var ok := true
			for q: Dictionary in placed:
				if blk and bool(q.blocks) and float(q.u) >= 0.0 and absf(cx - float(q.cx)) < (fp.x + float(q.fw)) / 2.0 - EPS and absf(cz - float(q.cz)) < (fp.y + float(q.fd)) / 2.0 - EPS:
					ok = false
					break
			if ok and blk:
				for e_v: Variant in entrances:
					var kb := keep_box(e_v, w, d, keep)
					if cx + fp.x / 2.0 > kb[0] + EPS and cx - fp.x / 2.0 < kb[1] - EPS and cz + fp.y / 2.0 > kb[2] + EPS and cz - fp.y / 2.0 < kb[3] - EPS:
						ok = false
						break
			if ok:
				return {id = pid, cx = cx, cz = cz, fw = fp.x, fd = fp.y, blocks = blk, facing = fac, u = cx / w, v = cz / d, h = float(P.size[2])}
	return {id = pid, cx = -1.0, cz = -1.0, fw = 0.0, fd = 0.0, blocks = blk, facing = "n", u = -1.0, v = -1.0, h = 0.0}


static func entrance_point(e: Dictionary, w: float, d: float, inset: float) -> Vector2:
	var at := float(e.get("at", 0.5))
	match String(e.get("side", "s")):
		"s": return Vector2(at * w, d - inset)
		"n": return Vector2(at * w, inset)
		"e": return Vector2(w - inset, at * d)
	return Vector2(inset, at * d)


## [x0, x1, z0, z1] of an entrance's keep-clear box.
static func keep_box(e: Dictionary, w: float, d: float, keep: float) -> Array[float]:
	var p := entrance_point(e, w, d, 0.0)
	var hw := float(e.get("w", 2.0)) / 2.0
	match String(e.get("side", "s")):
		"n": return [p.x - hw, p.x + hw, 0.0, keep]
		"s": return [p.x - hw, p.x + hw, d - keep, d]
		"w": return [0.0, keep, p.y - hw, p.y + hw]
	return [w - keep, w, p.y - hw, p.y + hw]


## [x0, x1, z0, z1] of a placed prop. Typed: several workers plan rooms at once (tools/op_lint).
static func _sides(q: Dictionary) -> Array[float]:
	var cx: float = q.cx
	var cz: float = q.cz
	var hw: float = float(q.fw) / 2.0
	var hd: float = float(q.fd) / 2.0
	return [cx - hw, cx + hw, cz - hd, cz + hd]


static func _grid(bl: Array, w: float, d: float, cell: float, grow: float, walls: float) -> Dictionary:
	var nx := maxi(1, int(floor(w / cell + 0.000001)))
	var nz := maxi(1, int(floor(d / cell + 0.000001)))
	var g := PackedByteArray()
	g.resize(nx * nz)
	for q: Dictionary in bl:
		var o := _sides(q)
		var x0 := floori((o[0] - grow) / cell + EPS)
		var x1 := ceili((o[1] + grow) / cell - EPS)
		var z0 := floori((o[2] - grow) / cell + EPS)
		var z1 := ceili((o[3] + grow) / cell - EPS)
		for z in range(maxi(0, z0), mini(nz, z1)):
			for x in range(maxi(0, x0), mini(nx, x1)):
				g[z * nx + x] = 1
	if walls > 0.0:
		for z in nz:
			for x in nx:
				var px := (x + 0.5) * cell
				var pz := (z + 0.5) * cell
				if px < walls or pz < walls or px > w - walls or pz > d - walls:
					g[z * nx + x] = 1
	return {g = g, nx = nx, nz = nz, cell = cell}


## Side of the largest square free of blocking props, metres.
static func clear_square(bl: Array, w: float, d: float, cell: float) -> float:
	var G := _grid(bl, w, d, cell, 0.0, 0.0)
	var nx: int = G.nx
	var best := 0
	var prev := PackedInt32Array()
	prev.resize(nx + 1)
	for z in int(G.nz):
		var cur := PackedInt32Array()
		cur.resize(nx + 1)
		for x in nx:
			if (G.g as PackedByteArray)[z * nx + x] == 0:
				cur[x + 1] = 1 + mini(prev[x], mini(prev[x + 1], cur[x]))
				best = maxi(best, cur[x + 1])
		prev = cur
	return best * cell


## "" when every entrance, patrol point and loot spot is reached from the main entrance by the capsule; else why.
static func walk_check(bp: Dictionary, bl: Array, w: float, d: float, cell: float, cap: float) -> String:
	var G := _grid(bl, w, d, cell, cap, cap)
	var main: Dictionary = {}
	for e: Dictionary in bp.entrances:
		if bool(e.get("main", false)):
			main = e
	var seen := _flood(G, entrance_point(main, w, d, cap + cell))
	if not _near(G, seen, entrance_point(main, w, d, cap + cell), 0.3):
		return "main entrance blocked"
	for e: Dictionary in bp.entrances:
		if not _near(G, seen, entrance_point(e, w, d, cap + cell), 0.3):
			return "entrance %s not reached" % String(e.side)
	for p: Variant in bp.patrol:
		if not _near(G, seen, Vector2(float(p[0]) * w, float(p[1]) * d), 0.4):
			return "patrol point not reached"
	for l: Dictionary in bp.get("loot", []):
		if not _near(G, seen, Vector2(float(l.at[0]) * w, float(l.at[1]) * d), 1.2):
			return "loot spot not reached"
	return ""


static func _cell_of(G: Dictionary, p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / float(G.cell)), 0, int(G.nx) - 1), clampi(int(p.y / float(G.cell)), 0, int(G.nz) - 1))


static func _flood(G: Dictionary, start: Vector2) -> PackedByteArray:
	var nx: int = G.nx
	var nz: int = G.nz
	var g: PackedByteArray = G.g
	var seen := PackedByteArray()
	seen.resize(nx * nz)
	var s := _cell_of(G, start)
	if g[s.y * nx + s.x] != 0:
		return seen
	var q: Array[Vector2i] = [s]
	seen[s.y * nx + s.x] = 1
	var head := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		for dlt: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + dlt
			if n.x >= 0 and n.y >= 0 and n.x < nx and n.y < nz and seen[n.y * nx + n.x] == 0 and g[n.y * nx + n.x] == 0:
				seen[n.y * nx + n.x] = 1
				q.append(n)
	return seen


static func _near(G: Dictionary, seen: PackedByteArray, p: Vector2, radius: float) -> bool:
	var r := int(ceil(radius / float(G.cell)))
	var c := _cell_of(G, p)
	var nx: int = G.nx
	for z in range(maxi(0, c.y - r), mini(int(G.nz), c.y + r + 1)):
		for x in range(maxi(0, c.x - r), mini(nx, c.x + r + 1)):
			if seen[z * nx + x] != 0:
				return true
	return false


# ------------------------------------------------------------------ pick and realize

## Blueprints usable for `purpose` as `role` in a `kind` (the kind's own first, then shared ones that name the
## purpose, then shared ones that take the role).
static func candidates(lib: Dictionary, kind: String, purpose: String, role: String, depth := 0) -> Array:
	var own: Array = []
	var shared_p: Array = []
	var shared_r: Array = []
	for bp: Dictionary in lib.blueprints:
		var ks: Array = bp.kinds
		var mine := ks.has(kind)
		var shared := ks.has("*")
		if not (mine or shared):
			continue
		var has_p := (bp.purposes as Array).has(purpose)
		var has_r := (bp.roles as Array).has(role)
		if mine and has_p and has_r:
			own.append(bp)
		elif shared and has_p and has_r:
			shared_p.append(bp)
		elif shared and has_r:
			shared_r.append(bp)
	if not own.is_empty():
		return own
	if not shared_p.is_empty():
		return shared_p
	if shared_r.is_empty() and depth < 1:
		# a role the kind's data does not name (a lattice's nave is a "hall"): the purpose's own blueprints for a
		# fallback role, then shared ones
		for r: Variant in SiteProgramme.ROLE_FALLBACK.get(role, []):
			var c := candidates(lib, kind, purpose, String(r), depth + 1)
			if not c.is_empty():
				return c
	return shared_r


## {bp, variant, mirror, turn, fit} for a room of `size_m` (x = width, y = depth, z = height). Prefers blueprints
## whose size range holds the room; `fit` is "ok", "under" (the room is smaller than every candidate's minimum:
## the blueprint is squeezed and its blocking props that do not fit are dropped) or "over".
static func pick(lib: Dictionary, kind: String, purpose: String, role: String, size_m: Vector3, R: SiteRng) -> Dictionary:
	var cands := candidates(lib, kind, purpose, role)
	if cands.is_empty():
		return {}
	var fitting: Array = []
	for bp: Dictionary in cands:
		if _fits(bp, size_m) == "ok":
			fitting.append(bp)
	var pool := fitting if not fitting.is_empty() else cands
	var bp: Dictionary = pool[R.i(0, pool.size() - 1)]
	var ws := {}
	for v: Dictionary in bp.variants:
		ws[String(v.id)] = float(v.get("weight", 1))
	var turn := 0
	return {bp = bp, id = String(bp.id), variant = R.fork(1).pick_w(ws), mirror = bool(bp.get("mirror", true)) and R.fork(2).chance(0.5),
		turn = turn, fit = _fits(bp, size_m)}


static func _fits(bp: Dictionary, s: Vector3) -> String:
	var sz: Dictionary = bp.size
	var a := Vector2(minf(s.x, s.y), maxf(s.x, s.y))
	var lo := Vector2(minf(float(sz.w[0]), float(sz.d[0])), maxf(float(sz.w[0]), float(sz.d[0])))
	var hi := Vector2(minf(float(sz.w[1]), float(sz.d[1])), maxf(float(sz.w[1]), float(sz.d[1])))
	var st := float(bp.get("stretch", 1.0))
	if a.x < lo.x - 0.01 or a.y < lo.y - 0.01:
		return "under"
	if a.x > hi.x * st + 0.01 or a.y > hi.y * st + 0.01:
		return "over"
	return "ok"


## The realized room in room-local metres (x east, z south, origin at the room's north-west floor corner), after
## the choice's mirror: {props: [{id, x, z, fw, fd, h, facing, blocks}], lights, patrol, ambush, loot, cover,
## clue_spots (each {x, z, kind}), dropped: [ids] (blocking props squeezed out of an undersized room)}.
## `changes` are the change keys to apply in order ("age", "flood", "fire", "occupant:<faction>").
static func realize(lib: Dictionary, choice: Dictionary, size_m: Vector2, changes: Array) -> Dictionary:
	var bp: Dictionary = choice.bp
	var variant: Dictionary = {}
	for v: Dictionary in bp.variants:
		if String(v.id) == String(choice.variant):
			variant = v
	var ch: Array = []
	for c: String in changes:
		if c.begins_with("occupant:"):
			var occ: Dictionary = (bp.change as Dictionary).get("occupant", {})
			var f := c.substr(9)
			if occ.has(f):
				ch.append(occ[f])
			elif occ.has("*"):
				ch.append(occ["*"])
		elif (bp.change as Dictionary).get(c) is Dictionary:
			ch.append(bp.change[c])
	var plist := apply_change(bp.props, variant, ch)
	var w := size_m.x
	var d := size_m.y
	var keep := float((lib.play as Dictionary).get("furnish", {}).get("door_keep_clear", 1.0))
	var placed := place_props(plist, lib.props, w, d, bp.entrances, keep)
	var mir := bool(choice.get("mirror", false))
	var out := {props = [], lights = [], patrol = [], ambush = [], loot = [], cover = [], clue_spots = [], dropped = [],
		water = 0.0, charred = false}
	for q: Dictionary in placed:
		var o := _sides(q)
		var fits: bool = float(q.u) >= 0.0 and o[0] >= -0.01 and o[1] <= w + 0.01 and o[2] >= -0.01 and o[3] <= d + 0.01
		if not fits:
			out.dropped.append(String(q.id))
			continue
		var fac := String(q.facing)
		if mir and (fac == "e" or fac == "w"):
			fac = "w" if fac == "e" else "e"
		out.props.append({id = String(q.id), x = (w - float(q.cx)) if mir else float(q.cx), z = q.cz, fw = q.fw, fd = q.fd, h = q.h, facing = fac, blocks = bool(q.blocks)})
	for key: String in ["lights", "ambush", "loot", "cover", "clue_spots"]:
		for r: Dictionary in bp.get(key, []):
			var u := float(r.at[0])
			(out[key] as Array).append({x = ((1.0 - u) if mir else u) * w, z = float(r.at[1]) * d, kind = String(r.get("kind", ""))})
	for p: Variant in bp.patrol:
		var u := float(p[0])
		(out.patrol as Array).append(Vector2(((1.0 - u) if mir else u) * w, float(p[1]) * d))
	for c: Dictionary in ch:
		out.water = maxf(float(out.water), float(c.get("water", 0.0)))
		out.charred = bool(out.charred) or bool(c.get("char", false))
	return out
