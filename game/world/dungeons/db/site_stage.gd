class_name SiteStage
extends RefCounted
## Cloud DB: who waits where along his way in a generated site dungeon (docs/cloud/db/STAGE.md). Not a number a room, but
## stages one after another: nobody; one alone; a pack; a patrol that goes from room to room; an ambush; two parties at odds.
##   SiteStage.apply(plan, lists, rivals)   SiteDungeonPlanner's call: deals the plan's packs anew (the lord's stays), each line with
##                                          `stage`, and the mark `occupants.staged`. Before the digest, so an entered place keeps its own
##   SiteStage.lay(plan, level, built, reach, rows)   a level's worker: sets the bodies of each stage down as it wants them
## Pure data, SiteRng on the plan's own seed, typed throughout. A plan without the mark is left as it is.

const DATA_REL := "dungeons/db/stage.json"
const KEY := 0x57A6E
const REV := 1
const NOWHERE := Vector3i(-1, -1, -1)
const S := 1.0 / 16.0

static var _doc: Dictionary = {}
static var _lock := Mutex.new()
static var dealt := true               # (tools and tests: false plans the places as they were before)


static func doc() -> Dictionary:
	_lock.lock()
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_doc = v if v is Dictionary else {}
	var out: Dictionary = _doc
	_lock.unlock()
	return out


static func rules(section: String) -> Dictionary:
	return doc().get(section, {}) as Dictionary


static func on(plan: Dictionary) -> bool:
	return int((plan.get("occupants", {}) as Dictionary).get("staged", 0)) >= 1


# ------------------------------------------------------------------ dealt with the plan

## `lists`: {guard, lair} species of the place's own people, no stronger than it bears. `rivals`: species of others who might be here.
static func apply(plan: Dictionary, lists: Dictionary, rivals: Array) -> void:
	var guards: Array = lists.get("guard", [])
	if not dealt or guards.is_empty() or String(plan.get("preset", "")) != "" or String(plan.get("size", "")) == SiteSize.DEN:
		return
	var occ: Dictionary = plan.occupants
	var tier := clampi(int(plan.tier), 1, 6)
	var R := SiteRng.new(int(plan.seed), KEY)
	var mission: Dictionary = plan.mission
	var spine: Array = mission.get("spine", [])
	var hidden := {}
	for s: Dictionary in mission.get("secrets", []):
		hidden[String(s.room)] = true
	var had := {}                                          # level -> bodies the plan had there
	var packs: Array = []
	for pk: Dictionary in occ.get("packs", []):
		if String(pk.role) == "boss":
			packs.append(pk)
			continue
		var c: Array = pk.count
		had[int(pk.level)] = float(had.get(int(pk.level), 0.0)) + minf(float(int(c[0]) + int(c[1])) * 0.5, float(DelveNumbers.crowd(pk, tier)))
	for L: Dictionary in plan.levels:
		var li := int(L.index)
		var LR := R.fork(li)
		var main: Array = spine.filter(func(id: String) -> bool: return _may(L, id, hidden))
		var side: Array = (L.rooms as Dictionary).keys().filter(func(id: String) -> bool: return not main.has(id) and _may(L, id, hidden))
		side.sort()
		var left := float(had.get(li, 0.0)) * float(rules("main").get("budget_k", 1.0))
		var stages := _deal(L, main, left, tier, LR.fork(1))
		for id: String in main:
			left -= _bodies(String(stages.get(id, "empty")), tier)
		var one := false
		for id: String in side:
			var w: Dictionary = (rules("set_piece") if String(L.rooms[id].role) == "set_piece" else rules("side")).get("weights", {})
			w = w.duplicate()
			if left <= 0.0:
				w = {"empty": 1.0, "alone": 0.12}
			if one:
				w.erase("ambush")
			var st := LR.pick_w(w)
			one = one or st == "ambush"
			stages[id] = st
			left -= _bodies(st, tier)
		for id: String in main + side:
			packs.append_array(_lines(plan, L, id, String(stages.get(id, "empty")), tier, lists, rivals, hidden, LR.fork(100 + (RealmRng.hash_string(id) & 0xffff))))
	occ["packs"] = packs
	occ["staged"] = REV


static func _may(L: Dictionary, id: String, hidden: Dictionary) -> bool:
	if not (L.rooms as Dictionary).has(id) or hidden.has(id) or id == String(L.entry):
		return false
	var r: Dictionary = L.rooms[id]
	return not (String(r.role) in ["boss", "secret", "entrance"]) and not SitePosts._is_stairwell(r)


static func _bodies(stage: String, tier: int) -> float:
	match stage:
		"empty":
			return 0.0
		"alone":
			return 1.0
	var c: Array = ((rules("count").get(stage, []) as Array)[tier - 1]) as Array
	return float(int(c[0]) + int(c[1])) * (1.0 if stage == "odds" else 0.5)


## The stages of the rooms on his way, one after another.
static func _deal(_L: Dictionary, main: Array, budget: float, tier: int, R: SiteRng) -> Dictionary:
	var M := rules("main")
	var out := {}
	var used := {}
	var last := ""
	var none := 0
	var spent := 0.0
	for i in main.size():
		var w: Dictionary = (M.get("weights", {}) as Dictionary).duplicate()
		w.erase(last)
		if last in ["pack", "odds"]:
			for hard: String in ["pack", "odds", "ambush"]:
				w.erase(hard)
		if last == "empty" and none < int(M.get("empty_run", 2)):
			w["empty"] = float((M.get("weights", {}) as Dictionary).get("empty", 1.0)) * 0.4
		for st: String in (M.get("most", {}) as Dictionary):
			if int(used.get(st, 0)) >= int(M.most[st]):
				w.erase(st)
		for st: String in w.keys():
			if tier < int((M.get("min_tier", {}) as Dictionary).get(st, 1)):
				w.erase(st)
			elif _bodies(st, tier) > maxf(budget - spent, 1.0) + 1.0:
				w.erase(st)
		if spent >= budget and budget > 0.0 and none < int(M.get("empty_run", 2)):
			w = {"empty": 1.0, "alone": 0.2} if last != "alone" else {"empty": 1.0}
		if w.is_empty():
			w = {"empty": 1.0}
		var got := R.pick_w(w)
		out[main[i]] = got
		used[got] = int(used.get(got, 0)) + 1
		none = none + 1 if got == "empty" else 0
		spent += _bodies(got, tier)
		last = got
	# a level with a way worth the name has one fight that is a fight
	if main.size() >= 3 and not (used.has("pack") or used.has("odds")):
		var at := main.size() / 2 + R.i(0, main.size() - 1 - main.size() / 2)
		out[main[at]] = "pack"
		for by: int in [at - 1, at + 1]:
			if by >= 0 and by < main.size() and String(out[main[by]]) in ["ambush", "odds"]:
				out[main[by]] = "empty"
	return out


static func _lines(plan: Dictionary, L: Dictionary, id: String, stage: String, tier: int, lists: Dictionary, rivals: Array, hidden: Dictionary, R: SiteRng) -> Array:
	if stage == "empty":
		return []
	var guards: Array = lists.guard
	var lair: Array = lists.get("lair", []) if not (lists.get("lair", []) as Array).is_empty() else guards
	var set_piece := String(L.rooms[id].role) == "set_piece"
	var line := {role = "guard", count = [1, 1], live_species = "", room = id, level = int(L.index), stage = stage, species = ""}
	match stage:
		"alone":
			line.species = String(R.pick(lair if set_piece or R.chance(0.35) else guards))
			line["manner"] = R.pick_w(rules("alone").get("manner", {"watch": 1.0}))
			return [line]
		"patrol":
			var way := _round(L, id, hidden, R.fork(3))
			if way.size() < 2:
				line["stage"] = "alone"
				line["manner"] = "watch"
			else:
				line["route"] = way
				line["role"] = "wander"
				line["count"] = _count(stage, tier)
			line.species = String(R.pick(guards))
			return [line]
		"odds":
			var free: Array = rivals.filter(func(s: String) -> bool: return not guards.has(s) and not lair.has(s))
			if free.is_empty():
				stage = "pack"
				line["stage"] = stage
			else:
				line.species = _light(guards, tier, R)
				line["count"] = _count("odds", tier)
				var other := line.duplicate(true)
				other["species"] = String(R.pick(free))
				other["role"] = "wander"                     # (they are not of the place: it is cleared without them)
				other["count"] = _count("odds", tier)
				other["rival"] = true
				return [line, other]
		"ambush":
			line.species = _light(guards, tier, R)
			line["count"] = _count("ambush", tier)
			return [line]
	line.species = String(R.pick(lair)) if set_piece else _light(guards, tier, R)
	var c := _count("pack", tier)
	line["count"] = c
	var top := DelveNumbers.crowd(line, tier)
	if top < int(c[0]):                                     # two of the heaviest, and lighter ones that run with them
		line["count"] = [top, top]
		var by: Array = (lair + guards).filter(func(s: String) -> bool: return s != String(line.species) and DelveNumbers.crowd({species = s, role = "guard"}, tier) > 99)
		if not by.is_empty():
			var more := line.duplicate(true)
			more["species"] = String(R.pick(by))
			more["count"] = [maxi(1, int(c[0]) - top), maxi(1, int(c[1]) - top)]
			return [line, more]
	return [line]


static func _count(stage: String, tier: int) -> Array:
	return ((rules("count").get(stage, []) as Array)[tier - 1] as Array).duplicate()


## One of `from`, sooner a species that can come in numbers.
static func _light(from: Array, tier: int, R: SiteRng) -> String:
	var w := {}
	for s: String in from:
		w[s] = float(w.get(s, 0.0)) + (1.0 if DelveNumbers.crowd({species = s, role = "guard"}, tier) > 99 else 0.35)
	return R.pick_w(w)


## The rooms a patrol goes to and fro through: next to each other by open ways, from `id` on.
static func _round(L: Dictionary, id: String, hidden: Dictionary, R: SiteRng) -> Array:
	var out: Array = [id]
	var want := R.ir(rules("patrol").get("rooms", [3, 4]))
	var at := id
	while out.size() < want:
		var next: Array = []
		for e: Dictionary in L.edges:
			if not (String(e.kind) in ["open", "door"]) or String(e.get("lock", "")) != "" or not (String(e.a) == at or String(e.b) == at):
				continue
			var o := String(e.b) if String(e.a) == at else String(e.a)
			if not out.has(o) and not hidden.has(o) and o != String(L.entry) and String(L.rooms[o].role) != "boss" and not SitePosts._is_stairwell(L.rooms[o]):
				next.append(o)
		if next.is_empty():
			break
		next.sort()
		at = String(R.pick(next))
		out.append(at)
	return out


# ------------------------------------------------------------------ set down, on the level's worker

## `rows` (SiteDungeonOccupants.plan's, one a body) with each stage's bodies where it wants them.
static func lay(plan: Dictionary, level: int, built: Dictionary, reach: Dictionary, rows: Array) -> Array:
	if not on(plan) or rows.is_empty():
		return rows
	var by := {}                                           # room -> its lines
	var tree := {}
	for pk: Dictionary in (plan.occupants as Dictionary).packs:
		if int(pk.level) == level and pk.has("stage"):
			(by.get_or_add(String(pk.room), []) as Array).append(pk)
	if by.is_empty():
		return rows
	tree = SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var rids: Array = (built.rooms as Dictionary).keys()
	rids.sort()
	var C := {cells = SiteDungeonOccupants._cells_by_room(built.rooms, rids, reach, origin), rooms = built.rooms, origin = origin}
	var out: Array = rows.duplicate(true)
	var R := SiteRng.new(int(plan.seed), KEY).fork(9000 + level)
	var rooms: Array = by.keys()
	rooms.sort()
	for room: String in rooms:
		var pool: Array = (C.cells as Dictionary).get(room, [])
		if pool.is_empty():
			continue
		var door := door_of(plan, C, tree, room)
		var far := SitePostsLive._far_end(C, room, door)
		var taken: Array[Vector3] = []
		for pv: Variant in (built.get("mission_points", {}) as Dictionary).values() + (built.get("link_points", {}) as Dictionary).values():
			var at: Vector3i = (pv as Dictionary).pos if pv is Dictionary else pv
			taken.append(Vector3(at - origin))
		var k := 0
		for pk: Dictionary in by[room]:
			var key := SiteDungeonSave.pack_key(pk)
			var mine: Array = out.filter(func(r: Dictionary) -> bool: return String(r.pack_key) == key)
			for i in mine.size():
				_put(mine[i], pk, i, k, mine.size(), pool, door, far, taken, R)
				k += 1
	return out


## Where he comes into `room`, in cells.
static func door_of(plan: Dictionary, C: Dictionary, tree: Dictionary, room: String) -> Vector3:
	var from := String(tree.get(room, ""))
	if from == "" or SiteMission._lvl(from) != SiteMission._lvl(room):
		return SitePostsLive._mid(C, room)
	return SitePostsLive._door(plan, C, from, room)


static func _put(r: Dictionary, pk: Dictionary, i: int, k: int, _n: int, pool: Array, door: Vector3, far: Vector3, taken: Array[Vector3], R: SiteRng) -> void:
	var into := (far - door) * Vector3(1, 0, 1)
	var deep := into.length()
	into = into.normalized() if deep > 1.0 else Vector3(0, 0, 1)
	var aside := Vector3(into.z, 0, -into.x)
	var want := door + into * deep * 0.62
	var face := door
	match String(pk.stage):
		"alone":
			match String(pk.get("manner", "watch")):
				"back":
					want = door + into * deep * 0.7 + aside * R.i(-24, 24)
					face = want + into * 20.0 + aside * R.i(-14, 14)
				"asleep":
					want = door + into * deep * 0.8 + aside * (40.0 if R.chance(0.5) else -40.0)
					face = door + into * deep * 0.5
		"pack":                                             # about a middle, their faces to it
			var mid := want
			var a := TAU * float(k) / 5.0 + 0.4
			want = mid + (into * cos(a) + aside * sin(a)) * 26.0
			face = mid
		"ambush":                                           # either side of the door, where he has gone by before he sees them
			want = door + into * 14.0 + aside * (46.0 + 18.0 * float(i / 2)) * (1.0 if i % 2 == 0 else -1.0)
			face = door + into * 50.0
		"odds":
			var side := -1.0 if bool(pk.get("rival", false)) else 1.0
			var gap := float(rules("odds").get("apart_m", 3.4)) / S * 0.5
			want = want + aside * side * gap + into * (float(i) - 0.5) * 26.0
			face = want - aside * side * gap * 2.0
	var got := NOWHERE
	for clear: float in [20.0, 13.0, 0.0]:
		var bd := INF
		for c_v: Variant in pool:
			var c := Vector3(c_v as Vector3i)
			var d := c.distance_squared_to(want)
			if d < bd and not taken.any(func(q: Vector3) -> bool: return q.distance_to(c) < clear):
				bd = d
				got = c_v as Vector3i
		if got != NOWHERE:
			break
	if got == NOWHERE:
		return
	taken.append(Vector3(got))
	r["cell"] = got
	r["room_id"] = String(pk.room)
	r["yaw"] = SitePostsLive._yaw(Vector3(got), face)


# ------------------------------------------------------------------ words

const TEXT_SUB := "dungeons/stage_text.json"
static var _text: Dictionary = {}
static var _text_theme := ""

## The theme's line at `path` ("alarm/folk"): "" when it has none.
static func line(path: String) -> String:
	_lock.lock()
	if _text.is_empty() or _text_theme != ThemeData.active_id():
		var t: Variant = ThemeData.load_json(TEXT_SUB)
		_text = t if t is Dictionary else {}
		_text_theme = ThemeData.active_id()
	var v: Variant = _text
	_lock.unlock()
	for k: String in path.split("/"):
		v = (v as Dictionary).get(k, "") if v is Dictionary else ""
	return String(v) if v is String else ""


# ------------------------------------------------------------------ what is owed

## What the deal of `plan` breaks of its own rules (test_db_stage plants faults).
static func violations(plan: Dictionary) -> Array[String]:
	var v: Array[String] = []
	var by := {}
	var keys := {}
	for pk: Dictionary in (plan.occupants as Dictionary).packs:
		var key := SiteDungeonSave.pack_key(pk)
		if keys.has(key):
			v.append("ONE_KEY_TWICE:%s" % key)
		keys[key] = true
		if String(pk.role) == "boss":
			continue
		if not pk.has("stage"):
			v.append("NO_STAGE:%s" % key)
		by[String(pk.room)] = String(pk.get("stage", "?"))
		if String(pk.get("stage", "")) == "patrol" and (pk.get("route", []) as Array).size() < 2:
			v.append("PATROL_GOES_NOWHERE:%s" % key)
	var spine: Array = (plan.mission as Dictionary).get("spine", [])
	var hidden := {}
	for s: Dictionary in (plan.mission as Dictionary).get("secrets", []):
		hidden[String(s.room)] = true
	for L: Dictionary in plan.levels:
		var last := ""
		var none := 0
		var hard := false
		var used := {}
		var main: Array = spine.filter(func(id: String) -> bool: return _may(L, id, hidden))
		for id: String in main:
			var st := String(by.get(id, "empty"))
			if st == last and st != "empty":
				v.append("TWICE_RUNNING:%s:%s" % [st, id])
			if last in ["pack", "odds"] and st in ["pack", "odds", "ambush"]:
				v.append("NO_BREATH:%s" % id)
			none = none + 1 if st == "empty" else 0
			if none > int(rules("main").get("empty_run", 2)):
				v.append("NOBODY_FOR_LONG:%s" % id)
			hard = hard or st in ["pack", "odds"]
			used[st] = int(used.get(st, 0)) + 1
			last = st
		for st: String in (rules("main").get("most", {}) as Dictionary):
			if int(used.get(st, 0)) > int((rules("main").most as Dictionary)[st]):
				v.append("TOO_OFTEN:%s:L%d" % [st, int(L.index)])
		if main.size() >= 3 and not hard:
			v.append("NO_FIGHT:L%d" % int(L.index))
	return v
