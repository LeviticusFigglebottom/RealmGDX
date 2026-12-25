class_name SiteFurnish
extends RefCounted
## The furnish layer of a site dungeon (cloud S, docs/cloud/s/BLUEPRINTS.md section 6): reads a finished plan and
## gives every room its programme purpose (SiteProgramme), a blueprint (RoomBlueprints.pick), the changes its history
## made (age from the builder era's years, flood and fire from the breach and the site's fluid, the current
## occupants' own use), and the realized props, lights, patrol, ambush, loot, cover and clue spots in the level's
## voxel frame. Also the dungeon's one-line story. Pure data; never changes the plan (its digest stays), cached by
## the plan digest. Core code: purposes, props and text keys are data ids.

const VOX := 16.0
const K_FURNISH := 0x5F11
const TEXT_SUB := "dungeons/furnish_text.json"
## Years after which the builders' rooms show their age.
const AGE_YEARS := 60

static var _cache := {}
static var _mutex := Mutex.new()


## {levels: [{rooms: {id: Room}}], story: {...}, story_line: String, stats: {...}}. Room:
## {purpose, use, zone, kind, blueprint, variant, mirror, side, fit, changes, props, lights, patrol, ambush, loot,
## cover, clue_spots, dropped, water, charred} with points as Vector3 in level-local voxels (floor height in y).
static func furnish(plan: Dictionary, lib: Dictionary = {}) -> Dictionary:
	var key := String(plan.get("digest", ""))
	if lib.is_empty() and key != "":
		_mutex.lock()
		var have: Variant = _cache.get(key)
		_mutex.unlock()
		if have is Dictionary:
			return have
	var L := lib if not lib.is_empty() else RoomBlueprints.library()
	var out := _furnish(plan, L)
	if lib.is_empty() and key != "":
		_mutex.lock()
		if _cache.size() > 64:
			_cache.clear()
		_cache[key] = out
		_mutex.unlock()
	return out


## One level's rooms (furnish(plan).levels[level].rooms).
static func level(plan: Dictionary, li: int) -> Dictionary:
	var f := furnish(plan)
	var lv: Array = f.get("levels", [])
	return (lv[li] as Dictionary).get("rooms", {}) if li >= 0 and li < lv.size() else {}


static func _furnish(plan: Dictionary, lib: Dictionary) -> Dictionary:
	var assigned := SiteProgramme.assign(plan, lib)
	var R := SiteRng.new(int(plan.get("seed", 1)), K_FURNISH)
	var levels: Array = plan.get("levels", [])
	var out_levels: Array = []
	var stats := {rooms = 0, fit_ok = 0, fit_under = 0, fit_over = 0, no_blueprint = 0, dropped = 0, blueprints = {}}
	var hist := history(plan)
	for li in levels.size():
		var Lv: Dictionary = levels[li]
		var rooms: Dictionary = Lv.get("rooms", {})
		var ids := rooms.keys()
		ids.sort()
		var side_of := main_sides(Lv)
		var lr := {}
		for id: Variant in ids:
			var room: Dictionary = rooms[id]
			var a: Dictionary = assigned.get(id, {})
			var purpose := String(a.get("purpose", room.get("purpose", "")))
			var lk := String(a.get("kind", plan.get("kind", "")))
			var lo := _v3(room.get("lo"))
			var hi := _v3(room.get("hi"))
			var side := String(side_of.get(id, "s"))
			var ext := hi - lo
			# canonical frame: width across the main entrance, depth away from it
			var wd := Vector2(ext.x, ext.z) if side == "n" or side == "s" else Vector2(ext.z, ext.x)
			var size_m := Vector3(wd.x / VOX, wd.y / VOX, ext.y / VOX)
			var RR := R.fork(li * 4099 + (RealmRng.hash_string(String(id)) & 0xffff))
			stats.rooms = int(stats.rooms) + 1
			var choice := RoomBlueprints.pick(lib, lk, purpose, String(room.get("role", "")), size_m, RR)
			var rec := {purpose = purpose, use = String(a.get("use", purpose)), zone = String(a.get("zone", "")), kind = lk,
				blueprint = "", variant = "", mirror = false, side = side, fit = "", changes = [], props = [], lights = [],
				patrol = [], ambush = [], loot = [], cover = [], clue_spots = [], dropped = [], water = 0.0, charred = false}
			if choice.is_empty():
				stats.no_blueprint = int(stats.no_blueprint) + 1
				lr[id] = rec
				continue
			var changes := changes_for(hist, li, levels.size(), String(a.get("zone", "")), RR.fork(9))
			var real := RoomBlueprints.realize(lib, choice, Vector2(size_m.x, size_m.y), changes)
			rec.blueprint = String(choice.id)
			rec.variant = String(choice.variant)
			rec.mirror = bool(choice.mirror)
			rec.fit = String(choice.fit)
			rec.changes = changes
			rec.dropped = real.dropped
			rec.water = real.water
			rec.charred = real.charred
			stats["fit_" + String(choice.fit)] = int(stats.get("fit_" + String(choice.fit), 0)) + 1
			stats.dropped = int(stats.dropped) + (real.dropped as Array).size()
			stats.blueprints[rec.blueprint] = int((stats.blueprints as Dictionary).get(rec.blueprint, 0)) + 1
			var fy := float(room.get("floor_y", lo.y))
			for p: Dictionary in real.props:
				var q := p.duplicate()
				q.pos = to_level(Vector2(p.x, p.z), side, lo, hi, fy)
				q.facing = turn_facing(String(p.facing), side)
				(rec.props as Array).append(q)
			for key: String in ["lights", "ambush", "loot", "cover", "clue_spots"]:
				for p: Dictionary in real[key]:
					(rec[key] as Array).append({pos = to_level(Vector2(p.x, p.z), side, lo, hi, fy), kind = p.kind})
			for p: Vector2 in real.patrol:
				(rec.patrol as Array).append(to_level(p, side, lo, hi, fy))
			lr[id] = rec
		out_levels.append({rooms = lr})
	var story := story_of(plan, lib, assigned, hist)
	return {levels = out_levels, story = story, story_line = story_line(story), stats = stats}


static func _v3(v: Variant) -> Vector3:
	if v is Vector3i:
		return Vector3(v)
	if v is Vector3:
		return v
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3.ZERO


## The wall of each room its main way comes in by: the edge towards the room's graph parent (a neighbour nearer the
## level entry), read from the corridor's end point on the room's box. "s" when unknown.
static func main_sides(Lv: Dictionary) -> Dictionary:
	var rooms: Dictionary = Lv.get("rooms", {})
	var out := {}
	var best_depth := {}
	for e_v: Variant in Lv.get("edges", []):
		var e: Dictionary = e_v
		var path: Array = e.get("path", [])
		if path.is_empty():
			continue
		for end in 2:
			var me := String(e.a if end == 0 else e.b)
			var other := String(e.b if end == 0 else e.a)
			if not rooms.has(me) or not rooms.has(other):
				continue
			var od := int((rooms[other] as Dictionary).get("depth", 0))
			if od >= int((rooms[me] as Dictionary).get("depth", 0)) and int((rooms[me] as Dictionary).get("depth", 0)) > 0:
				continue
			if best_depth.has(me) and int(best_depth[me]) <= od:
				continue
			var p := _v3(path[0] if end == 0 else path[path.size() - 1])
			var r: Dictionary = rooms[me]
			out[me] = side_of_point(p, _v3(r.get("lo")), _v3(r.get("hi")))
			best_depth[me] = od
	return out


static func side_of_point(p: Vector3, lo: Vector3, hi: Vector3) -> String:
	var dn := absf(p.z - lo.z)
	var ds := absf(p.z - hi.z)
	var dw := absf(p.x - lo.x)
	var de := absf(p.x - hi.x)
	var m := minf(minf(dn, ds), minf(dw, de))
	if m == ds:
		return "s"
	if m == dn:
		return "n"
	if m == de:
		return "e"
	return "w"


## Canonical metres (x across, z towards the main entrance) -> level voxels, with the main entrance on `side`.
static func to_level(c: Vector2, side: String, lo: Vector3, hi: Vector3, fy: float) -> Vector3:
	var x := c.x * VOX
	var z := c.y * VOX
	match side:
		"n": return Vector3(hi.x - x, fy, hi.z - z)
		"e": return Vector3(lo.x + z, fy, hi.z - x)
		"w": return Vector3(hi.x - z, fy, lo.z + x)
	return Vector3(lo.x + x, fy, lo.z + z)


static func turn_facing(f: String, side: String) -> String:
	var maps := {
		"s": {"n": "n", "e": "e", "s": "s", "w": "w"},
		"n": {"n": "s", "e": "w", "s": "n", "w": "e"},
		"e": {"n": "w", "e": "n", "s": "e", "w": "s"},
		"w": {"n": "e", "e": "s", "s": "w", "w": "n"},
	}
	return String((maps.get(side, maps.s) as Dictionary).get(f, f))


# ------------------------------------------------------------------ history -> changes

## {builder_culture, years_ago, breach_cause, breach_level, fluid, faction}.
static func history(plan: Dictionary) -> Dictionary:
	var h := {builder_culture = "", years_ago = 0, breach_cause = "", breach_level = -1, fluid = String((plan.get("ambience", {}) as Dictionary).get("fluid", "")),
		faction = String(plan.get("faction", "")), kind = String(plan.get("kind", ""))}
	for e_v: Variant in plan.get("era_layers", []):
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		match String(e.get("era", "")):
			"builder":
				h.builder_culture = String(e.get("culture", ""))
				h.years_ago = int(e.get("years_ago", 0))
			"breach":
				h.breach_cause = String(e.get("cause", ""))
				h.breach_level = int(e.get("level", -1))
	return h


## The change keys a room shows, in order: age (the builders are long gone), flood (a flood breach at or above
## this level, or a wet site's deep rooms now and then), fire (a fiery site), then the occupants' own use.
static func changes_for(h: Dictionary, li: int, nlev: int, zone: String, R: SiteRng) -> Array:
	var out: Array = []
	if int(h.years_ago) >= AGE_YEARS:
		out.append("age")
	var flooded := String(h.breach_cause) == "flood" and int(h.breach_level) >= 0 and li >= int(h.breach_level)
	if flooded or (String(h.fluid) == "water" and zone == "deep" and R.chance(0.35)):
		out.append("flood")
	if String(h.fluid) == "lava" and R.fork(1).chance(0.5):
		out.append("fire")
	if String(h.faction) != "":
		out.append("occupant:" + String(h.faction))
	return out


# ------------------------------------------------------------------ story

static func text() -> Dictionary:
	var v: Variant = ThemeData.cached_json(TEXT_SUB)
	return v if v is Dictionary else {}


## The data of the generated one-line story: who built the place for what, what broke into it, who lives there
## now and what they made of the builders' rooms.
static func story_of(plan: Dictionary, lib: Dictionary, assigned: Dictionary, h: Dictionary) -> Dictionary:
	var prog: Dictionary = (lib.get("programmes", {}) as Dictionary).get(String(plan.get("kind", "")), {})
	var reused: Array = []
	var ids := assigned.keys()
	ids.sort()
	for id: Variant in ids:
		var a: Dictionary = assigned[id]
		if String(a.use) != String(a.purpose) and not reused.has([String(a.purpose), String(a.use)]):
			reused.append([String(a.purpose), String(a.use)])
	return {kind = String(plan.get("kind", "")), built_for = String(prog.get("built_for", "")),
		wild_origin = String(prog.get("wild_origin", "")), builder_culture = String(h.builder_culture),
		years_ago = int(h.years_ago), breach_cause = String(h.breach_cause), faction = String(h.faction), reused = reused}


## "Built by <culture> <years> years ago for <built_for>. <breach>. It belongs to <faction> now, with the <purpose> made over
## into the <use>." A place no hands made (no builder's culture) says how it came to be instead (`wild_origin`).
## Every word from data/themes/<theme>/dungeons/furnish_text.json; missing parts are left out.
static func story_line(s: Dictionary) -> String:
	var T := text()
	var parts: Array[String] = []
	var tpl: Dictionary = T.get("story", {})
	var cultures: Dictionary = T.get("cultures", {})
	var factions: Dictionary = T.get("factions", {})
	var causes: Dictionary = T.get("breach", {})
	if String(s.builder_culture) == "" and String(s.get("wild_origin", "")) != "":
		parts.append(String(s.wild_origin))
	elif String(s.built_for) != "":
		var who := String(cultures.get(String(s.builder_culture), String(cultures.get("", ""))))
		parts.append(String(tpl.get("built", "{built_for}")).format({who = who, years = int(s.years_ago), built_for = String(s.built_for)}))
	if String(s.breach_cause) != "" and causes.has(String(s.breach_cause)):
		parts.append(String(causes[String(s.breach_cause)]))
	if String(s.faction) != "":
		var now := String(tpl.get("now", "{faction}")).format({faction = String(factions.get(String(s.faction), String(s.faction).replace("_", " ")))})
		if not (s.reused as Array).is_empty():
			var r: Array = s.reused[0]
			now += String(tpl.get("reuse", "")).format({purpose = purpose_label(String(r[0])), use = purpose_label(String(r[1]))})
		parts.append(now)
	var line := String(tpl.get("join", "; ")).join(parts)
	return line.substr(0, 1).to_upper() + line.substr(1) + (String(tpl.get("end", ".")) if line != "" else "")


## A purpose's name: site_text.json purposes, then furnish_text.json purposes, then the id in words.
static func purpose_label(pid: String) -> String:
	var st: Variant = ThemeData.cached_json(SiteDungeonStory.TEXT_SUB)
	if st is Dictionary and ((st as Dictionary).get("purposes", {}) as Dictionary).has(pid):
		return String(st.purposes[pid]).to_lower()
	var P: Dictionary = text().get("purposes", {})
	return String(P.get(pid, pid.replace("_", " ")))
