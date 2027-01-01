class_name SitePreset
extends RefCounted
## Whole site dungeons laid out by hand (docs/cloud/db/HANDMADE.md): an authored document of the active theme
## (dungeons/handmade/<id>.json, listed in dungeons/handmade/index.json) -> the SAME plan SiteDungeonPlanner.plan returns
## (docs/slice/site-dungeons/PLAN_FORMAT.md), so the builder, the lints, the puzzle solver, the furnishing, the secrets,
## the loot, the judge, the bosses, the save and the lights all read it like any other. No second engine: the author
## fixes what the planner draws (rooms, ways, locks, puzzles, secrets, packs, words), this file only turns names into
## ids and ways into corridor paths.
##   plan(record, knobs, RU, TH)   the plan of the record's `preset` ({} when the theme has none by that id: the planner
##                                 then goes on as if nothing had been asked)
##   doc(id) / ids()               the authored document (whole numbers as ints), the ids in index order
##   of(plan)                      the document behind a plan ({} for a generated one)
##   word(plan, key) / words(...)  the author's own words ("name", "notice", "moment", ...), "" / [] when it has none
##   puzzles / secrets_words       the authored puzzles, and the authored words of the secrets, notes and marks
##   choose(records, world_seed)   which site of a roster stands as which preset (at most one of each; the choice at a
##                                 site never depends on a site after it)
##   known(session, slot, plan)    has this player heard of the place, or been in it
## Pure and worker-safe (files through SiteDungeonBuilder.data's locked cache); ids only, every noun is the theme's.
##
## Plan keys only a preset has: `preset` (its id), rooms' `name`, `L.entries` (rooms a link sets a body down in beside
## the level's own entry), `L.views` (openings one room is seen through from another: SiteDungeonBuilder._views), a
## room's `steps` {side, rise} (it is come down into: SiteDungeonBuilder._lay_steps).

const INDEX_SUB := "dungeons/handmade/index.json"
const DOC_SUB := "dungeons/handmade/%s.json"
const DEN_ROOMS := 7                 # a den laid by hand may have this many rooms (the generated ones 3)
const LANDING := 8                   # level floor at each end of a stair, over half the way's width at a bend
const K_PLACE := 0x4A11

static var _docs := {}
static var _mutex := Mutex.new()


# ------------------------------------------------------------------ documents

static func ids() -> Array[String]:
	var out: Array[String] = []
	var v: Variant = SiteDungeonBuilder.data(ThemeData.resolve_rel(INDEX_SUB))
	if v is Dictionary:
		for id: Variant in (v as Dictionary).get("order", []):
			out.append(String(id))
	return out


## One that is being tried (`trial` of the index): it can be asked for by name, and stands in no world.
static func _trial(id: String) -> bool:
	var v: Variant = SiteDungeonBuilder.data(ThemeData.resolve_rel(INDEX_SUB))
	return v is Dictionary and ((v as Dictionary).get("trial", []) as Array).has(id)


static func doc(id: String) -> Dictionary:
	var made := id.begins_with(SiteComposer.HEAD)      # one the composer lays out: its name says all of it
	if id == "" or not id.is_valid_identifier() or not (made or ids().has(id) or _trial(id)):
		return {}
	var rel := ThemeData.resolve_rel(DOC_SUB % id)
	_mutex.lock()
	var have: Variant = _docs.get(rel)
	_mutex.unlock()
	if have is Dictionary:
		return have as Dictionary
	var v: Variant = SiteComposer.doc(id) if made else SiteDungeonBuilder.data(rel)
	var d: Dictionary = SiteDungeonRoster._ints(v) as Dictionary if v is Dictionary else {}
	_mutex.lock()
	_docs[rel] = d
	_mutex.unlock()
	return d


static func of(p: Dictionary) -> Dictionary:
	var id := String(p.get("preset", ""))
	return doc(id) if id != "" else {}


## A plan may carry its author's words itself (`words`: DbBarrow, which has no document).
static func _words_of(p: Dictionary) -> Dictionary:
	return p.get("words", of(p).get("words", {}))


static func word(p: Dictionary, key: String) -> String:
	var w: Variant = _words_of(p).get(key, "")
	return String(w) if w is String else ""


static func words(p: Dictionary, key: String) -> Array:
	var w: Variant = _words_of(p).get(key, [])
	return w as Array if w is Array else []


## The label of the author's room `nm` (its `label`, "" when it has none: the purpose's own name is read).
static func room_word(p: Dictionary, nm: String) -> String:
	if nm == "":
		return ""
	for L: Dictionary in of(p).get("levels", []):
		if (L.rooms as Dictionary).has(nm):
			return String(((L.rooms as Dictionary)[nm] as Dictionary).get("label", ""))
	return ""


# ------------------------------------------------------------------ the plan

static func plan(record: Dictionary, knobs: Dictionary, RU: Dictionary, TH: Dictionary) -> Dictionary:
	return plan_of(doc(String(record.get("preset", ""))), record, knobs, RU, TH)


## The plan of document `D` (tests hand in a broken copy). {} when it is empty or its kind is not the theme's.
static func plan_of(D: Dictionary, record: Dictionary, knobs: Dictionary, RU: Dictionary, TH: Dictionary) -> Dictionary:
	var kind := String(D.get("kind", ""))
	if D.is_empty() or not (TH.get("kinds", {}) as Dictionary).has(kind):
		return {}
	var K: Dictionary = (TH.kinds as Dictionary)[kind]
	var family := String(record.get("family", ""))
	if family == "":
		family = SiteDungeonPlanner.biome_family(String(record.get("biome", "")))
	var amb: Dictionary = ((RU.ambience_by_family as Dictionary).get(family, RU.ambience_by_family.temperate) as Dictionary).duplicate()
	amb.merge(D.get("ambience", {}) as Dictionary, true)
	var tier := clampi(int(D.get("tier", 1)), 1, 6)
	var p := {
		format = SiteDungeonPlanner.FORMAT, version = SiteDungeonPlanner.VERSION, site_id = String(record.get("site_id", "")),
		seed = int(record.get("seed", 0)), kind = kind, style = String(K.style), poi = String(record.get("poi", "")),
		origin_story = String(K.get("origin_story", record.get("origin_story", ""))), tier = tier,
		size = String(D.get("size", SiteSize.band_of_tier(RU, tier))), danger = float(D.get("danger", (RU.tier_rules.danger_from_tier as Array)[tier - 1])),
		biome = String(record.get("biome", "")), family = family, ambience = amb, entrance_piece = SiteDungeonPlanner.entrance_of(TH, kind, "" if bool(record.get("first", false)) else String(record.get("poi", ""))),
		era_layers = (D.get("era_layers", []) as Array).duplicate(true), faction = String(D.get("faction", "")),
		knobs = knobs.duplicate(true), preset = String(D.get("id", "")), levels = [], links = [], mission = {}, occupants = {},
		story = {}, stats = {}, digest = "", history_source = "authored",
	}
	var id_of := {}                      # the author's room name -> room id
	for li in (D.get("levels", []) as Array).size():
		(p.levels as Array).append(_level(D, li, kind, String(K.style), K, id_of))
	_links(p, D, id_of)
	_mission(p, D, id_of)
	_packs(p, D, id_of)
	_judge(p, D, id_of)
	_late(p, D, id_of)
	var st: Dictionary = D.get("story", {})
	var reason := String(st.get("reason", ""))
	p.story = {reason = reason, reward = String(st.get("reward", "")), near = String((record.get("near", {}) as Dictionary).get("settlement", "")),
		hooks = {notice = "dungeon.notice.%s" % reason, journal_open = "dungeon.journal.%s.open" % reason,
			journal_done = "dungeon.journal.%s.done" % reason, rumour = "dungeon.rumour.%s" % reason,
			deed_clear = "dungeon_cleared", deed_loot = "dungeon_looted"},
		text = {kind = "dungeon.kind.%s" % kind, entrance = "dungeon.entrance.%s" % String(p.entrance_piece), faction = "dungeon.faction.%s" % String(p.faction)}}
	p.stats = SiteDungeonPlanner.stats(p)
	p.digest = SiteDungeonPlanner.digest(p)
	return p


static func _v3(a: Array) -> Vector3i:
	return Vector3i(int(a[0]), int(a[1]), int(a[2]))


static func _level(D: Dictionary, li: int, kind: String, style: String, K: Dictionary, id_of: Dictionary) -> Dictionary:
	var A: Dictionary = (D.levels as Array)[li]
	var size := _v3(A.size as Array)
	var rooms := {}
	var floors := {}
	var n := 0
	for nm: String in (A.rooms as Dictionary).keys():
		var r: Dictionary = A.rooms[nm]
		var id := "L%dR%02d" % [li, n]
		n += 1
		id_of[nm] = id
		var at: Array = r.at
		var half: Array = r.half
		var fy := int(r.get("floor", 24))
		var ft: Array = []
		for f: Variant in r.get("features", []):
			ft.append({id = String(f)})
		rooms[id] = {id = id, name = nm, level = li, lo = Vector3i(int(at[0]) - int(half[0]), fy, int(at[1]) - int(half[1])),
			hi = Vector3i(int(at[0]) + int(half[0]), fy + int(r.get("ceil", 56)), int(at[1]) + int(half[1])), floor_y = fy,
			shape = String(r.get("shape", "rect")), role = String(r.get("role", "room")), purpose = String(r.get("purpose", "")),
			zone = 0, depth = 0, tags = (r.get("tags", []) as Array).duplicate(), features = ft, cell = Rect2i(n - 1, 0, 1, 1)}
		if r.has("steps"):               # come down into by steps along one wall: a way in that wall ends at their head
			rooms[id]["steps"] = {side = String((r.steps as Dictionary).side), rise = int((r.steps as Dictionary).rise)}
		for k: String in ["bare", "fine", "light", "skin", "shapes", "ladder", "lift", "surface"]:                 # what it says of its own dressing and light (SiteDungeonBuilder)
			if r.has(k):
				rooms[id][k] = r[k]
		floors[fy] = true
	var edges: Array = []
	for e: Dictionary in A.get("edges", []):
		var a: Dictionary = rooms.get(String(id_of.get(String(e.a), "")), {})
		var b: Dictionary = rooms.get(String(id_of.get(String(e.b), "")), {})
		if a.is_empty() or b.is_empty():
			push_error("SitePreset %s: a way between unknown rooms %s and %s" % [String(D.get("id", "")), String(e.a), String(e.b)])
			continue
		var w := int(e.get("w", 52))
		var o := {id = "L%dE%02d" % [li, edges.size()], a = String(a.id), b = String(b.id), kind = String(e.get("kind", "open")), w = w,
			h = int(e.get("h", 48)), path = route(a, b, e, w), lock = "", loop = bool(e.get("loop", false)), main = false}
		if String(o.kind) == "oneway":
			o["from"] = String(id_of.get(String(e.get("from", e.a)), ""))
			o.loop = true
		if e.has("drop"):
			o["drop"] = int(e.drop)          # how deep the fall under a bridge is (the whole way down when it is not said)
		edges.append(o)
	var views: Array = []
	for v: Dictionary in A.get("views", []):
		views.append({id = "L%dV%02d" % [li, views.size()], kind = String(v.kind), from = String(id_of.get(String(v.from), "")),
			to = String(id_of.get(String(v.to), "")), lo = _v3(v.lo as Array), hi = _v3(v.hi as Array)})
	var voids: Array = []
	for v2: Dictionary in A.get("voids", []):
		voids.append({lo = _v3(v2.lo as Array), hi = _v3(v2.hi as Array)})
	var fl: Array = floors.keys()
	fl.sort()
	return {size = size, rooms = rooms, edges = edges, entry = String(id_of.get(String(A.get("entry", "")), "")),
		exit_down = String(id_of.get(String(A.get("exit", "")), "")), boss = "", cols = n, rows = 1, pitch = int(K.get("pitch", 240)),
		floors = fl, variant = "authored", index = li, kind = kind, style = String(A.get("style", style)), layer = "builder",
		entries = [], views = views}.merged({voids = voids} if not voids.is_empty() else {})


## The corridor centreline from room `a` to room `b` as the author asks for it. `e`: side_a / side_b (n e s w, default the
## sides that face each other), at_a / at_b (voxels along that wall from its middle), via [[x, z], ...] (corners between
## them; none: straight, one bend, or a jog at the share `jog` of the gap). A floor change is laid as stairs (rise 4 per
## going 6) on the longest legs, each with a landing.
static func route(a: Dictionary, b: Dictionary, e: Dictionary, w: int) -> Array:
	var ca := Vector2i(((a.lo as Vector3i).x + (a.hi as Vector3i).x) / 2, ((a.lo as Vector3i).z + (a.hi as Vector3i).z) / 2)
	var cb := Vector2i(((b.lo as Vector3i).x + (b.hi as Vector3i).x) / 2, ((b.lo as Vector3i).z + (b.hi as Vector3i).z) / 2)
	var dx := cb.x - ca.x
	var dz := cb.y - ca.y
	var gap_x := maxi((b.lo as Vector3i).x - (a.hi as Vector3i).x, (a.lo as Vector3i).x - (b.hi as Vector3i).x)
	var gap_z := maxi((b.lo as Vector3i).z - (a.hi as Vector3i).z, (a.lo as Vector3i).z - (b.hi as Vector3i).z)
	var along_x := gap_x >= gap_z
	var da := ("e" if dx > 0 else "w") if along_x else ("s" if dz > 0 else "n")
	var db := ("w" if dx > 0 else "e") if along_x else ("n" if dz > 0 else "s")
	var sa := String(e.get("side_a", da))
	var sb := String(e.get("side_b", db))
	var pa := _door(a, ca, sa, int(e.get("at_a", 0)))
	var pb := _door(b, cb, sb, int(e.get("at_b", 0)))
	var pts: Array[Vector2i] = [pa]
	var ax_a := sa in ["e", "w"]
	var ax_b := sb in ["e", "w"]
	var via: Array = e.get("via", [])
	if not via.is_empty():
		for q: Variant in via:
			pts.append(Vector2i(int((q as Array)[0]), int((q as Array)[1])))
	elif ax_a != ax_b:
		pts.append(Vector2i(pb.x, pa.y) if ax_a else Vector2i(pa.x, pb.y))
	elif ax_a and pa.y != pb.y:
		var mx := pa.x + int(round(float(pb.x - pa.x) * float(e.get("jog", 0.5))))
		pts.append(Vector2i(mx, pa.y))
		pts.append(Vector2i(mx, pb.y))
	elif not ax_a and pa.x != pb.x:
		var mz := pa.y + int(round(float(pb.y - pa.y) * float(e.get("jog", 0.5))))
		pts.append(Vector2i(pa.x, mz))
		pts.append(Vector2i(pb.x, mz))
	pts.append(pb)
	return _climb(pts, way_y(a, sa), way_y(b, sb), w)


## The height a way in wall `side` of room `r` has: its floor, or the head of its steps when they stand along that wall.
static func way_y(r: Dictionary, side: String) -> int:
	var st: Dictionary = r.get("steps", {})
	return int(r.floor_y) + (int(st.rise) if String(st.get("side", "")) == side else 0)


static func _door(r: Dictionary, c: Vector2i, side: String, at: int) -> Vector2i:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	match side:
		"e": return Vector2i(hi.x, c.y + at)
		"w": return Vector2i(lo.x, c.y + at)
		"s": return Vector2i(c.x + at, hi.z)
	return Vector2i(c.x + at, lo.z)


## The legs of `pts` with the climb from `ya` to `yb` laid on the longest ones; what does not fit stays a cliff the plan
## lint names (STAIR_TOO_STEEP).
static func _climb(pts: Array[Vector2i], ya: int, yb: int, w: int) -> Array:
	var rise := absi(yb - ya) / 4
	var sg := 1 if yb > ya else -1
	var n := pts.size() - 1
	var steps: Array[int] = []
	var room: Array[int] = []
	for i in n:
		var ln := absi(pts[i + 1].x - pts[i].x) + absi(pts[i + 1].y - pts[i].y)
		var pad := (LANDING if i == 0 else w / 2 + LANDING) + (LANDING if i == n - 1 else w / 2 + LANDING)
		room.append(maxi(0, (ln - pad) / 6))
		steps.append(0)
	var left := rise
	while left > 0:
		var best := -1
		for i in n:
			if steps[i] == 0 and room[i] > 0 and (best < 0 or room[i] > room[best]):
				best = i
		if best < 0:
			break
		steps[best] = mini(left, room[best])
		left -= steps[best]
	var out: Array = [Vector3i(pts[0].x, ya, pts[0].y)]
	var y := ya
	for i in n:
		var d := Vector2i(signi(pts[i + 1].x - pts[i].x), signi(pts[i + 1].y - pts[i].y))
		if steps[i] > 0:
			var ln := absi(pts[i + 1].x - pts[i].x) + absi(pts[i + 1].y - pts[i].y)
			var run := steps[i] * 6
			var before := LANDING if i == 0 else w / 2 + LANDING
			var after := LANDING if i == n - 1 else w / 2 + LANDING
			var s0 := before + (ln - run - before - after) / 2
			var q0 := pts[i] + d * s0
			var q1 := q0 + d * run
			out.append(Vector3i(q0.x, y, q0.y))
			y += sg * steps[i] * 4
			out.append(Vector3i(q1.x, y, q1.y))
		if i == n - 1 and left > 0:
			y = yb
		out.append(Vector3i(pts[i + 1].x, y, pts[i + 1].y))
	return out


# ------------------------------------------------------------------ links, mission, packs

static func _links(p: Dictionary, D: Dictionary, id_of: Dictionary) -> void:
	var L0: Dictionary = (p.levels as Array)[0]
	(p.links as Array).append({id = "K00", from_level = -1, from_room = "", to_level = 0, to_room = String(L0.entry), kind = "surface",
		oneway = false, shortcut = false})
	for k: Dictionary in D.get("links", []):
		var f := String(id_of.get(String(k.from), ""))
		var t := String(id_of.get(String(k.to), ""))
		var out := {id = "K%02d" % (p.links as Array).size(), from_level = SiteMission._lvl(f), from_room = f, to_level = SiteMission._lvl(t),
			to_room = t, kind = String(k.get("kind", "stair")), oneway = bool(k.get("oneway", false)), shortcut = bool(k.get("way_out", false))}
		if bool(out.shortcut):
			out.oneway = true
		(p.links as Array).append(out)
		if not bool(out.shortcut):
			for rid: String in [f, t]:
				var L: Dictionary = (p.levels as Array)[SiteMission._lvl(rid)]
				if rid != String(L.entry) and not (L.entries as Array).has(rid):
					(L.entries as Array).append(rid)


## Ways between levels that a riddle opens (SiteLateWays), and what is hung, lit and left to be used (SitePosts).
static func _late(p: Dictionary, D: Dictionary, id_of: Dictionary) -> void:
	var pz := {}
	for i in (D.get("puzzles", []) as Array).size():
		pz[String(((D.puzzles as Array)[i] as Dictionary).id)] = "pz%d" % i
	for k: Dictionary in D.get("short_ways", []):
		var f := String(id_of.get(String(k.from), ""))
		var t := String(id_of.get(String(k.to), ""))
		if f == "" or t == "" or not pz.has(String(k.get("after", ""))):
			continue
		(p.get_or_add("late_links", []) as Array).append({id = "W%02d" % (p.get("late_links", []) as Array).size(), from_level = SiteMission._lvl(f), from_room = f,
			to_level = SiteMission._lvl(t), to_room = t, kind = "ladder", oneway = false, shortcut = false, after = String(pz[String(k.after)])})
	var P: Dictionary = (D.get("mission", {}) as Dictionary).get("posts", {})
	if P.is_empty():
		return
	var out := {rev = SitePosts.REV, price = [], held = [], rests = [], den = {}, loads = []}
	for key: String in ["rests", "loads"]:
		for r: Dictionary in P.get(key, []):
			var q := r.duplicate(true)
			q["room"] = String(id_of.get(String(r.room), ""))
			q["by"] = String(id_of.get(String(r.get("by", r.room)), ""))
			q["level"] = SiteMission._lvl(String(q.room))
			(out[key] as Array).append(q)
	p["posts"] = out


static func _edge_of(p: Dictionary, D: Dictionary, li: int, i: int) -> Dictionary:
	return ((p.levels as Array)[li] as Dictionary).edges[i]


static func _mission(p: Dictionary, D: Dictionary, id_of: Dictionary) -> void:
	var M: Dictionary = D.get("mission", {})
	var boss := String(id_of.get(String(M.get("boss", "")), ""))
	var entrance := String((p.levels as Array)[0].entry)
	var mission := {spine = [], locks = [], secrets = [], shortcut = {}, boss = {room = boss, level = SiteMission._lvl(boss)}, rewards = [],
		traps = [], mechanics = [], set_pieces = []}
	p.mission = mission
	if bool(D.get("quiet", false)):          # it says one short line a room, no more (LivingValley.site_dungeon_room_tick)
		p["quiet"] = true
	if M.has("lord"):                        # how his hall answers him (LordBowls)
		(mission.boss as Dictionary)["lord"] = (M.lord as Dictionary).duplicate(true)
	((p.levels as Array)[SiteMission._lvl(boss)] as Dictionary)["boss"] = boss
	for li in (D.levels as Array).size():
		var AE: Array = ((D.levels as Array)[li] as Dictionary).get("edges", [])
		for i in AE.size():
			var ae: Dictionary = AE[i]
			var e: Dictionary = ((p.levels as Array)[li] as Dictionary).edges[i]
			if ae.get("lock") is Dictionary:
				var lk: Dictionary = ae.lock
				var kr := String(id_of.get(String(lk.key), ""))
				e.lock = String(lk.id)
				(mission.locks as Array).append({id = String(lk.id), kind = String(lk.kind), edge = String(e.id), level = li, key_room = kr, key_level = SiteMission._lvl(kr)})
				if String(lk.kind) != "key":
					var mk := "portcullis" if String(lk.kind) == "lever" else ("water_level" if String(lk.kind) == "valve" else "seal")
					(mission.mechanics as Array).append({id = "m_" + String(lk.id), kind = "lever_bridge" if String(e.kind) == "bridge" else mk,
						room = kr, level = SiteMission._lvl(kr), lock = String(lk.id), edge = String(e.id)})
			if ae.get("secret") is Dictionary:
				var s: Dictionary = ae.secret
				e.kind = "secret"
				(mission.secrets as Array).append({id = String(s.id), edge = String(e.id), room = String(id_of.get(String(s.get("room", "")), "")),
					level = li, tell = String(s.get("tell", "draught"))})
			if bool(ae.get("shortcut", false)):
				mission.shortcut = {kind = "oneway", edge = String(e.id), level = li, from_room = String(e.get("from", "")),
					to_room = String(e.b) if String(e.get("from", "")) == String(e.a) else String(e.a)}
	(mission.locks as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.id) < String(b.id))
	(mission.secrets as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.id) < String(b.id))
	for lk: Dictionary in p.links:
		if bool(lk.shortcut):
			mission.shortcut = {kind = String(lk.kind), link = String(lk.id), level = int(lk.from_level), from_room = String(lk.from_room), to_room = String(lk.to_room)}
			(mission.mechanics as Array).append({id = "m_shortcut", kind = String(lk.kind), room = String(lk.from_room), level = int(lk.from_level), link = String(lk.id)})
	for r: Dictionary in M.get("rewards", []):
		var rid := String(id_of.get(String(r.room), ""))
		var row := {room = rid, level = SiteMission._lvl(rid), kind = String(r.kind), tier = int(r.get("tier", p.tier)), secret = bool(r.get("secret", false))}
		if rid == boss:
			row["boss"] = true
		(mission.rewards as Array).append(row)
	for i in (M.get("traps", []) as Array).size():
		var t: Dictionary = (M.traps as Array)[i]
		var tr := String(id_of.get(String(t.room), ""))
		(mission.traps as Array).append({id = "trap%d" % i, room = tr, level = SiteMission._lvl(tr), kind = String(t.kind), dc = int(t.get("dc", 10 + int(p.tier) * 2))})
	for sp: Variant in M.get("set_pieces", []):
		var sr := String(id_of.get(String(sp), ""))
		var rm := SiteMission.room(p, sr)
		if not (rm.tags as Array).has("set_piece"):
			(rm.tags as Array).append("set_piece")
		(mission.set_pieces as Array).append({room = sr, level = SiteMission._lvl(sr)})
	if M.get("own") is Dictionary:           # the thing it is remembered by (SiteOwnThings reads its row from the document)
		var or_id := String(id_of.get(String((M.own as Dictionary).room), ""))
		mission["own"] = {id = String((M.own as Dictionary).id), room = or_id, level = SiteMission._lvl(or_id)}
	# the way through: the shortest road from the way in to the boss over ways that are not loops
	var G := SiteMission.graph(p)
	var tree := SiteMission._tree(G, entrance)
	mission.spine = SiteMission._path(tree, entrance, boss)
	var depth_of := SiteMission._depths(tree, entrance)
	var locks_on := SiteMission._path_locks(p, tree, entrance)
	for id: String in SiteMission._room_ids(p):
		var r2 := SiteMission.room(p, id)
		r2.zone = (locks_on.get(id, []) as Array).size()
		r2.depth = int(depth_of.get(id, 0))
	for i in range(1, (mission.spine as Array).size()):
		var se: Variant = SiteMission._edge_between(p, String(mission.spine[i - 1]), String(mission.spine[i]))
		if se is Dictionary and int((se as Dictionary).w) >= DungeonSpace.MAIN_W:
			(se as Dictionary)["main"] = true


static func _packs(p: Dictionary, D: Dictionary, id_of: Dictionary) -> void:
	var packs: Array = []
	for k: Dictionary in D.get("packs", []):
		var rid := String(id_of.get(String(k.room), ""))
		var line := {role = String(k.role), count = (k.get("count", [1, 1]) as Array).duplicate(), species = String(k.species), room = rid,
			level = SiteMission._lvl(rid), live_species = String(k.get("escort_species", k.species))}
		if k.has("scene"):               # who stands where, doing what (SiteScenes)
			line["scene"] = (k.scene as Dictionary).duplicate(true)
		if String(k.role) == "boss":
			line["escort"] = (k.get("escort", [0, 0]) as Array).duplicate()
		packs.append(line)
	packs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.room) < String(b.room))
	p.occupants = {faction = String(p.faction), packs = packs}


## What a player remembers (SiteJudge's records): the author's moment, the boss's other ending, the way out.
static func _judge(p: Dictionary, D: Dictionary, id_of: Dictionary) -> void:
	var M: Dictionary = D.get("mission", {})
	var mission: Dictionary = p.mission
	var boss := String((mission.boss as Dictionary).room)
	var mo: Dictionary = M.get("moment", {})
	if not mo.is_empty():
		var at := String(id_of.get(String(mo.room), ""))
		mission["moment"] = {type = String(mo.type), room = at, level = SiteMission._lvl(at)}
	var def := DbBossBook.pick(p)
	for e: Variant in def.get("endings", []):
		if String((e as Dictionary).get("id", "")) == String(M.get("choice", "")):
			mission["choice"] = {type = String((e as Dictionary).get("kind", "")), ending = String(M.choice), boss = String(def.get("id", "")), room = boss}
	var sc: Dictionary = mission.shortcut
	if not sc.is_empty():
		mission["way_out"] = {type = String(M.get("way_out", "")), link = String(sc.get("link", "")), edge = String(sc.get("edge", "")),
			kind = String(sc.kind), from_room = String(sc.from_room), to_room = String(sc.to_room)}


# ------------------------------------------------------------------ puzzles and words

## The authored puzzles of a preset plan, each built by SitePuzzles.build with the author's own layout in place of a drawn
## one (the solver, the ways round, the skip and its price are the family's). `opens_of`: SitePuzzles._opens(plan).
static func puzzles(p: Dictionary, RU: Dictionary, TH: Dictionary) -> Array:
	var D := of(p)
	var id_of := names(p)
	var out: Array = []
	var opens_of := SitePuzzles._opens(p)
	for i in (D.get("puzzles", []) as Array).size():
		var z: Dictionary = (D.puzzles as Array)[i]
		var rid := String(id_of.get(String(z.room), ""))
		if int(z.get("since", 1)) > 1 and not SitePuzzles.is_new(p):
			continue                             # laid in after this plan was made: whoever is in there never saw it
		if rid == "" or not (TH.get("families", {}) as Dictionary).has(String(z.family)):
			continue
		var clues: Array = []
		for c: Dictionary in z.get("clues", []):
			var own := {slot = String(c.slot), args = c.get("args", {}), room = String(id_of.get(String(c.get("room", z.room)), rid))}
			if not c.has("args"):                # else the family's own words say it, with what was drawn
				own["key"] = "preset.%s.%s.%s" % [String(D.id), String(z.id), String(c.slot)]
			clues.append(own)
		var g := {params = (z.params as Dictionary).duplicate(true), v = (z.start as Array).duplicate(), goal = {authored = true}, clues = clues, text_args = {}}
		var pz := SitePuzzles.build(p, rid, String(z.family), "pz%d" % i, SiteRng.new(int(p.get("seed", 1)), SitePuzzles.K_PUZZLES).fork(1000 + i), RU, TH, opens_of, g)
		pz["authored"] = String(z.id)
		pz["hands"] = z.get("hands", {})           # its own things and words, worked by hand (SitePuzzleStage)
		pz.text = {name = "preset.%s.%s.name" % [String(D.id), String(z.id)], intro = "preset.%s.%s.intro" % [String(D.id), String(z.id)],
			solved = "preset.%s.%s.solved" % [String(D.id), String(z.id)], args = {}}
		out.append(pz)
	return out


## The line behind a text key "preset.<id>.<puzzle>.<part>" ("" when it is not one or has no words).
static func line(key: String) -> String:
	var k := key.split(".")
	if k.size() != 4 or k[0] != "preset":
		return ""
	for z: Dictionary in doc(k[1]).get("puzzles", []):
		if String(z.id) != k[2]:
			continue
		if z.get(k[3]) is String:
			return String(z[k[3]])
		for c: Dictionary in z.get("clues", []):
			if String(c.slot) == k[3]:
				return String(c.text)
	return ""


## {the author's room name: room id}.
static func names(p: Dictionary) -> Dictionary:
	var out := {}
	for L: Dictionary in p.get("levels", []):
		for id: String in (L.rooms as Dictionary).keys():
			out[String((L.rooms[id] as Dictionary).get("name", id))] = id
	return out


## The puzzle whose solving works the opener in room `rid` of a preset ("" when none, or the plan is a generated one):
## there the lever or the key is given by the solving, not before it (SiteDungeonPlay.use, ValleySiteDungeons.point_steps).
static func guard_of(p: Dictionary, lock_id: String) -> String:
	if String(p.get("preset", "")) == "":
		return ""
	for pz: Dictionary in (SiteLive.site(p).puzzles as Dictionary).get("puzzles", []):
		var o: Dictionary = pz.get("opens", {})
		if String(o.get("lock", "")) == lock_id and String(o.get("kind", "")) in ["key", "lever"]:
			return String(pz.id)
	return ""


## What the author left on level `level` for whoever comes that far: [[thing, count], ...], given with the delve setting's
## own supplies when the level is reached first (DelveLive.on_level), under every setting.
static func stores(p: Dictionary, level: int) -> Array:
	var v: Variant = (of(p).get("stores", {}) as Dictionary).get(str(level), [])
	return (v as Array).duplicate(true) if v is Array else []


## The prompt at stair `link_id` seen from level `here`: up or down as the stair is built (a level of a hand-laid place
## may lie above the way in), to the level's own name. "" for a generated plan.
static func link_prompt(p: Dictionary, link_id: String, here: int) -> String:
	var D := of(p)
	if D.is_empty():
		return ""
	for lk: Dictionary in (p.get("links", []) as Array) + SiteLateWays.of(p):
		if String(lk.id) == link_id:
			var on := int(lk.from_level) == here
			var to := int(lk.to_level) if on else int(lk.from_level)
			var down := on and not bool(lk.shortcut)          # (the way out goes up; the last stair goes down to level 0's own depth)
			var levels: Array = D.levels
			if to < 0 or to >= levels.size():
				return ""
			return "[@interact] %s to %s" % ["Go down" if down else "Climb", String((levels[to] as Dictionary).get("name", "level %d" % (to + 1)))]
	return ""


## The author's words for a preset's secrets, put into SiteSecrets.plan_secrets's answer: each hidden door's tell and
## torn note (note where the author lays it), and the notes and inscriptions to read.
static func secrets_words(p: Dictionary, furnish: Dictionary, out: Dictionary) -> void:
	var D := of(p)
	if D.is_empty():
		return
	var id_of := names(p)
	var S: Dictionary = D.get("secrets", {})
	var flv: Array = furnish.get("levels", [])
	var taken := {}                      # room -> [spots]: two things to read never lie on one spot
	for c0: Dictionary in out.clues:
		if c0.get("pos") is Vector3 and String((S.get(String(c0.for_id), {}) as Dictionary).get("note_room", "")) == "" or String(c0.kind) == "tell":
			(taken.get_or_add(String(c0.room), []) as Array).append(c0.pos)
	var sh: Dictionary = out.shortcut
	if not sh.is_empty():
		(taken.get_or_add(String(sh.mark_room), []) as Array).append(sh.pos)
	for c: Dictionary in out.clues:
		var s: Dictionary = S.get(String(c.for_id), {})
		if s.is_empty():
			continue
		if String(c.kind) == "tell":
			c.text = String(s.get("tell", c.text))
		elif String(c.kind) in ["plan", "rumour"] and s.has("note"):
			var rid := String(id_of.get(String(s.get("note_room", "")), ""))
			if rid != "":
				var li := SiteMission._lvl(rid)
				c.kind = "plan"
				c.level = li
				c.room = rid
				c.pos = _spot(p, flv, rid, taken)
			c.text = String(s.note)
	var lore: Array = []
	for n: Dictionary in D.get("notes", []):
		var rid2 := String(id_of.get(String(n.room), ""))
		if rid2 == "":
			continue
		lore.append({id = "lore:%s" % String(n.id), level = SiteMission._lvl(rid2), room = rid2, pos = _spot(p, flv, rid2, taken), reveals = String(n.get("reveals", "")),
			text = String(n.text)})
	out.lore = lore
	if not (out.shortcut as Dictionary).is_empty() and word(p, "shortcut") != "":
		(out.shortcut as Dictionary)["text"] = word(p, "shortcut")


## A place to read something in room `rid`: of its blueprint's clue spots and the corners and sides of its open floor, the
## one farthest from what is read there already, off the openings looked through; it is then taken.
static func _spot(p: Dictionary, flv: Array, rid: String, taken: Dictionary) -> Vector3:
	var li := SiteMission._lvl(rid)
	var L: Dictionary = (p.levels as Array)[li]
	var fr: Dictionary = (flv[li] as Dictionary).get("rooms", {}) if li < flv.size() else {}
	var r: Dictionary = L.rooms[rid]
	var lo := Vector3(r.lo as Vector3i)
	var hi := Vector3(r.hi as Vector3i)
	var fy := float(int(r.floor_y))
	var mid := (lo + hi) * 0.5
	var had: Array = taken.get_or_add(rid, [Vector3(mid.x, fy, mid.z)])      # (the middle is the puzzle's, and the mouth's)
	var cands: Array = []
	for sp: Dictionary in SiteSecrets.spots_of(fr, L, rid):
		cands.append(sp.pos)
	var k := 0.62 if String(r.shape) in ["round", "octagon", "blob"] else 0.72
	for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		cands.append(Vector3(mid.x + d.x * (hi.x - lo.x) * 0.5 * k, fy, mid.z + d.y * (hi.z - lo.z) * 0.5 * k))
	var best: Vector3 = cands[0]
	var bd := -1.0
	for c: Vector3 in cands:
		var near := absf(c.x - mid.x) + absf(c.z - mid.z)
		for h: Vector3 in had:
			near = minf(near, Vector2(c.x - h.x, c.z - h.z).length())
		for v: Dictionary in L.get("views", []):
			var a: Vector3i = v.lo
			var b: Vector3i = v.hi
			if String(v.kind) == "well" and c.x > float(a.x - 12) and c.x < float(b.x + 12) and c.z > float(a.z - 12) and c.z < float(b.z + 12):
				near = -1.0
		if near > bd + 0.5:
			bd = near
			best = c
	had.append(best)
	return best


# ------------------------------------------------------------------ where they stand

const STRONG := 4                    # a place by hand of this tier brings its own, whatever its site drew: it stands far from home ...
const STRONG_APART := 2              # ... and no two of them with fewer than so many others between them by the way

## {site_id: preset id}. `recs`: SiteDungeonRecord rows in slot order. A preset stands at the first site its story fits
## (`place`: the entrance's POI, the depth the world gave the site, the biome family; likelier where the near
## settlement's own reasons are the story's) that a seeded draw on the site gives it; never twice.
static func choose(recs: Array, world_seed: int) -> Dictionary:
	var out := {}
	var stood := {}
	var strong: Array[int] = []              # where by their way from home the strong ones stand
	var all := ids()
	for rec: Dictionary in recs:
		var w := {}
		for id: String in all:
			if stood.has(id):
				continue
			var s := fit(doc(id), rec)
			if int(doc(id).get("tier", 1)) >= STRONG and strong.any(func(k: int) -> bool: return absi(k - int(rec.get("way_rank", 1 << 20))) <= STRONG_APART):
				continue
			if s > 0.0:
				w[id] = s
		if w.is_empty():
			continue
		var R := SiteRng.new(int(rec.get("seed", 0)) ^ (RealmRng.splitmix64(world_seed) & 0x3fffffff), K_PLACE)
		var pick := R.pick_w(w)
		if R.f() < float(w[pick]):
			out[String(rec.site_id)] = pick
			stood[pick] = true
			if int(doc(pick).get("tier", 1)) >= STRONG and rec.has("way_rank"):
				strong.append(int(rec["way_rank"]))
	return out


## How well preset `D` fits a site's record: 0 (never) .. 1 (always when it is the one drawn).
static func fit(D: Dictionary, rec: Dictionary) -> float:
	var P: Dictionary = D.get("place", {})
	if P.is_empty() or (String(rec.get("kind", "")) != "" and not bool(rec.get("first", false))) or not (P.get("pois", []) as Array).has(String(rec.get("poi", ""))):
		return 0.0
	if rec.has("way_rank") and int(D.get("tier", 1)) >= STRONG and int(rec["way_rank"]) * 2 < int(rec["way_of"]):
		return 0.0                             # (number 5 on: none of the strong ones in the nearer half of the country)
	var t: Array = P.get("site_tiers", [1, 6])
	if int(rec.get("tier", 1)) < int(t[0]) or int(rec.get("tier", 1)) > int(t[1]):
		return 0.0
	var fams: Array = P.get("families", [])
	var fam := String(rec.get("family", ""))
	if fam == "":
		fam = SiteDungeonPlanner.biome_family(String(rec.get("biome", "")))
	if not fams.is_empty() and not fams.has(fam):
		return 0.0
	var chance := float(P.get("chance", 50)) / 100.0
	for r: Variant in (rec.get("near", {}) as Dictionary).get("reasons", []):
		if (P.get("reasons", []) as Array).has(String(r)):
			return minf(1.0, chance + 0.35)
	return chance


## A preset is on no list and no chart until this player has heard of it in the settlement that speaks of it, taken its
## errand, or stood in it. Always true for a generated site and for one SiteComposer laid out.
static func known(session: Object, slot: int, p: Dictionary) -> bool:
	if String(p.get("preset", "")) == "" or String(p.preset).begins_with(SiteComposer.HEAD):
		return true
	var sid := String(p.get("site_id", ""))
	var save := SiteDungeonSave.of(session) if session != null else null
	if save == null:
		return false
	return save.stage(slot, sid) != "" or not (save.slot_state(slot, sid).get("levels_visited", []) as Array).is_empty() \
		or SiteLootBook.in_list(save, slot, "charted", sid)


## The settlement that speaks of it has told this player (DelveLive.seed_rumours): kept with what his charts show.
static func heard(session: Object, slot: int, p: Dictionary) -> void:
	var save := SiteDungeonSave.of(session) if session != null else null
	if save != null and String(p.get("preset", "")) != "" and SiteDungeonSave.is_valid_slot(slot):
		SiteLootBook.add_to_list(save, slot, "charted", String(p.get("site_id", "")))
