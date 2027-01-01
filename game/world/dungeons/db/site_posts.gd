class_name SitePosts
extends RefCounted
## Cloud DB: things to decide in a generated site dungeon (docs/cloud/db/POSTS.md), dealt from its plan:
##   price  a side room whose prize asks something first: a sleeper against the chest, a plate that wants a weight, a
##          dish that wants a light (every hold and larger)
##   held   a room whose pack keeps it and never leaves it, where the finished plan has another way in (none: no post)
##   rests  a fire that mends and brings the next watch (delves and deep delves)
##   den    what a den asks before its boss: a way round him, a thing to drop on him, a riddle that spares the fight
## Dealt once, when the plan is made, and kept in it (`plan.posts`): what a place asks does not change under a player.
## Pure data, SiteRng on the plan's own seed, typed throughout (a level's worker asks too). A dungeon laid out by hand has
## its own and gets none; so does a plan made before this (no mark `rev`).
##   SitePosts.of(plan) -> {price: [{kind, level, room, reward, pack}], held: [{level, room, from, round, pack, shoots}],
##                          rests: [{level, room}], den: {} | {kind, level, room, from}, rev}
##   SitePosts.violations(plan, posts) -> what a size owes and does not have

const DATA_REL := "dungeons/db/posts.json"
const TEXT_SUB := "dungeons/posts_text.json"
const KEY := 0x0B057
const REV := 1                          # the mark of a plan that was dealt its posts
const PRICE_KINDS := ["sleeper", "plate", "light"]
const DEN_KINDS := ["round", "trap", "riddle"]

static var _doc: Dictionary = {}
static var _text: Dictionary = {}
static var _text_theme := ""
static var _arch: Dictionary = {}
static var _lock := Mutex.new()
static var dealt := true               # tools: false plays the places as they were before (run_db_bots.gd --posts=0)


static func doc() -> Dictionary:
	_lock.lock()
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_doc = v if v is Dictionary else {}
	var out: Dictionary = _doc
	_lock.unlock()
	return out


## How often the fire of level `lv` can be rested by: as long as there is wood; a hearth (a rest laid by hand before a lord's door) burns always.
static func times_of(posts: Dictionary, lv: int) -> int:
	return 999 if is_hearth(posts, lv) else int(rules("rest").get("times", 1))


static func is_hearth(posts: Dictionary, lv: int) -> bool:
	for r: Dictionary in posts.get("rests", []):
		if int(r.level) == lv and bool(r.get("hearth", false)):
			return true
	return false


static func rules(section: String) -> Dictionary:
	return doc().get(section, {}) as Dictionary


static func text() -> Dictionary:
	_lock.lock()
	if _text.is_empty() or _text_theme != ThemeData.active_id():
		var v: Variant = ThemeData.load_json(TEXT_SUB)
		_text = v if v is Dictionary else {}
		_text_theme = ThemeData.active_id()
	var out: Dictionary = _text
	_lock.unlock()
	return out


## The theme's line at `path` ("price/plate/pay"), its {tokens} filled.
static func line(path: String, vals: Dictionary = {}) -> String:
	var v: Variant = text()
	for k: String in path.split("/"):
		v = (v as Dictionary).get(k, "") if v is Dictionary else ""
	var s: String = String(v) if v is String else ""
	for k: Variant in vals:
		s = s.replace("{%s}" % String(k), str(vals[k]))
	return s


## The archetype of a species ("" when unknown).
static func archetype(sid: String) -> String:
	_lock.lock()
	if _arch.is_empty():
		var v: Variant = DataRoot.load_json("monsters/species.json")
		var sp: Dictionary = ((v as Dictionary).get("species", v) as Dictionary) if v is Dictionary else {}
		for k: Variant in sp:
			if sp[k] is Dictionary:
				_arch[String(k)] = String((sp[k] as Dictionary).get("archetype", ""))
	var out: String = String(_arch.get(sid, ""))
	_lock.unlock()
	return out


static func shoots(sid: String) -> bool:
	return (rules("held").get("shoot", []) as Array).has(archetype(sid))


static func size_of(plan: Dictionary) -> String:
	return SiteSize.band(plan)


## What `plan` holds: what was dealt when it was made. One without the mark (a plan an older save keeps, a place laid out
## by hand) holds nothing, and nothing is laid over it.
static func of(plan: Dictionary) -> Dictionary:
	var v: Variant = plan.get("posts", null)
	if v is Dictionary and int((v as Dictionary).get("rev", 0)) >= 1:
		return v
	return {price = [], held = [], rests = [], den = {}}


## SiteDungeonPlanner.plan's one call, before the digest: deals the posts into the finished plan (`plan.posts`, with the
## mark `rev`), so an entered place keeps its own with its plan. Everything else of the plan is only read.
static func apply(plan: Dictionary) -> void:
	if not dealt or String(plan.get("preset", "")) != "" or (plan.get("levels", []) as Array).is_empty():
		return
	if int(plan.get("tier", 1)) <= 1:
		_first_alone(plan)
	var out := _deal(plan)
	out["rev"] = REV
	plan["posts"] = out


## In a beginner's place whoever keeps the first room he comes to stands there alone: two at once by the door cost one who only
## strikes everything he had, where the mouth called it easy (test_db_first_room).
static func _first_alone(plan: Dictionary) -> void:
	var G := SiteMission.graph(plan)
	var entry := String((plan.levels[0] as Dictionary).entry)
	var seen := {entry: true}
	var ring: Array[String] = [entry]
	while not ring.is_empty():
		var met := false
		for pk_v: Variant in (plan.get("occupants", {}) as Dictionary).get("packs", []) as Array:
			var pk: Dictionary = pk_v
			if ring.has(String(pk.get("room", ""))):
				met = true
				if String(pk.get("role", "")) != "boss":
					pk["count"] = [1, 1]
		if met:
			return
		var next: Array[String] = []
		for id: String in ring:
			for e_v: Variant in G.get(id, []) as Array:
				var to := String((e_v as Array)[0])
				if not seen.has(to):
					seen[to] = true
					next.append(to)
		ring = next


static func _deal(plan: Dictionary) -> Dictionary:
	var size := size_of(plan)
	var out := {price = [], held = [], rests = [], den = {}}
	var R := SiteRng.new(int(plan.get("seed", 0)), KEY)
	var levels: Array = plan.levels
	var G := SiteMission.graph(plan)
	var tree := SiteMission._tree(G, String((levels[0] as Dictionary).entry))
	var packs := {}                                       # room -> its pack line
	for pk_v: Variant in (plan.get("occupants", {}) as Dictionary).get("packs", []) as Array:
		var pk: Dictionary = pk_v
		if not packs.has(String(pk.get("room", ""))):
			packs[String(pk.get("room", ""))] = pk
	if size == SiteSize.DEN:
		out.den = _den(plan, tree, packs, R.fork(1))
		return out
	var taken := {}
	out.price = _prices(plan, size, G, packs, taken, R.fork(2))
	if (rules("held").get("sizes", []) as Array).has(size):
		for lv: int in levels.size():
			var got := _held(plan, lv, tree, packs, taken)
			if not got.is_empty():
				(out.held as Array).append(got)
				taken[String(got.room)] = true
	if (rules("rest").get("sizes", []) as Array).has(size):
		var every: int = maxi(1, int(rules("rest").get("every", 2)))
		for lv: int in range(int(rules("rest").get("first_level", 1)), levels.size(), every):
			var room := _rest_room(plan, lv, tree, packs, taken)
			if room != "":
				(out.rests as Array).append({level = lv, room = room})
	return out


static func _way_in(plan: Dictionary, tree: Dictionary, room: String) -> Dictionary:
	var from := String(tree.get(room, ""))
	if from == "" or SiteMission._lvl(from) != SiteMission._lvl(room):
		return {}
	var e := edge_of(plan, from, room)
	return {from = from, edge = e} if not e.is_empty() else {}


## The edge between two rooms of one level ({} when none). (Typed: a worker asks, SiteMission's own is not.)
static func edge_of(plan: Dictionary, a: String, b: String) -> Dictionary:
	for e_v: Variant in ((plan.levels as Array)[SiteMission._lvl(a)] as Dictionary).get("edges", []) as Array:
		var e: Dictionary = e_v
		var x := String(e.a)
		var y := String(e.b)
		if (x == a and y == b) or (x == b and y == a):
			return e
	return {}


## The one thing a den asks before its boss.
static func _den(plan: Dictionary, tree: Dictionary, packs: Dictionary, R: SiteRng) -> Dictionary:
	var room := String((plan.get("mission", {}) as Dictionary).get("boss", {}).get("room", ""))
	var way := _way_in(plan, tree, room)
	if room == "" or way.is_empty():
		return {}
	var D := rules("den")
	var w: Dictionary = (D.get("weights", {}) as Dictionary).duplicate()
	var pk: Dictionary = packs.get(room, {})
	if not (D.get("minds", []) as Array).has(archetype(String(pk.get("species", "")))):
		w.erase("riddle")
	return {kind = R.pick_w(w), level = SiteMission._lvl(room), room = room, from = String(way.from), n = R.i(0, 1 << 20)}


## The side rooms with a price: the reward rooms the plan has (not the boss's, not a hidden one), one a level first, then
## a side room that has none. No two of one dungeon ask the same thing.
static func _prices(plan: Dictionary, size: String, G: Dictionary, packs: Dictionary, taken: Dictionary, R: SiteRng) -> Array:
	var P := rules("price")
	var want: int = int((P.get("count", {}) as Dictionary).get(size, 0))
	var mission: Dictionary = plan.get("mission", {})
	var spine: Array = mission.get("spine", [])
	var boss := String((mission.get("boss", {}) as Dictionary).get("room", ""))
	var cands: Array = []                                 # [score, room, level, is a reward room]
	var rewarded := {}
	var riddles := {}                                     # rooms with a riddle; true where it holds the room's prize
	var doc := SitePuzzles.generate(plan) if want > 0 else {}
	for pz: Dictionary in doc.get("puzzles", []):
		riddles[String(pz.room)] = SitePuzzles.guard_of(plan, doc, "reward", String(pz.room)) != ""
	for rw_v: Variant in mission.get("rewards", []) as Array:
		var rw: Dictionary = rw_v
		rewarded[String(rw.get("room", ""))] = true
		if bool(rw.get("boss", false)) or bool(rw.get("secret", false)) or String(rw.get("room", "")) == "":
			continue
		var draw := R.f()
		if bool(riddles.get(String(rw.room), false)):     # one chest, one keeper: whoever paid went round the riddle (two holds of three)
			continue
		cands.append([10.0 + draw, String(rw.room), int(rw.get("level", 0)), true])
	var used := {boss: true}
	for L_v: Variant in plan.levels as Array:
		used[String((L_v as Dictionary).entry)] = true
		used[String((L_v as Dictionary).exit_down)] = true
	var last := {}                                        # rooms that serve something else: only where there is no other
	for lk: Variant in mission.get("locks", []) as Array:
		last[String((lk as Dictionary).get("key_room", ""))] = true
	for id_v: Variant in SiteMission._room_ids(plan):
		var id := String(id_v)
		if used.has(id) or rewarded.has(id) or not (String(SiteMission.room(plan, id).role) in ["room", "side", "junction", "set_piece", "hall", "key", "lever"]):
			continue
		if _is_stairwell(SiteMission.room(plan, id)) or riddles.has(id):
			last[id] = true
		cands.append([(-9.0 if last.has(id) else 0.0) + (0.0 if spine.has(id) else 5.0) + (2.0 if SiteMission._degree(G, id) == 1 else 0.0) + R.f(), id, SiteMission._lvl(id), false])
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and String(a[1]) < String(b[1])))
	var out: Array = []
	var by_level := {}
	var kinds_left: Dictionary = (P.get("weights", {}) as Dictionary).duplicate()
	for again: int in 2:                                  # one a level, then wherever there is room
		for c_v: Variant in cands:
			var c: Array = c_v
			var room := String(c[1])
			if out.size() >= want:
				break
			if taken.has(room) or (again == 0 and by_level.has(int(c[2]))):
				continue
			var w := {}
			var pk: Dictionary = packs.get(room, {})
			if not pk.is_empty() and String(pk.get("role", "")) != "boss":
				w["sleeper"] = float(kinds_left.get("sleeper", 0.0))
			var L: Dictionary = (plan.levels as Array)[int(c[2])]
			if not (P.get("wild", []) as Array).has(String(L.get("style", plan.get("style", "")))) or not w.has("sleeper"):
				w["plate"] = float(kinds_left.get("plate", 0.0))
				w["light"] = float(kinds_left.get("light", 0.0))
			var kind := R.pick_w(w) if w.values().any(func(x: Variant) -> bool: return float(x) > 0.0) else String((w.keys() as Array)[0])
			kinds_left[kind] = 0.0
			by_level[int(c[2])] = true
			taken[room] = true
			out.append({kind = kind, level = int(c[2]), room = room, reward = bool(c[3]), pack = SiteDungeonSave.pack_key(pk) if not pk.is_empty() else ""})
	return out


static func _is_stairwell(r: Dictionary) -> bool:
	for f: Variant in r.get("features", []) as Array:
		if f is Dictionary and String((f as Dictionary).get("id", "")) == "spiral_stair":
			return true
	return false


## The room of level `lv` that is kept: a pack in it, come into by an open way (no lock, no hidden
## wall), and which has another door (`round`: the room that one leads from), found without a key and without
## a hidden wall; on the way down first, one with a bow before one without. {} when the level has none: a post nobody can
## come round is only a wall.
static func _held(plan: Dictionary, lv: int, tree: Dictionary, packs: Dictionary, taken: Dictionary) -> Dictionary:
	var L: Dictionary = (plan.levels as Array)[lv]
	var spine: Array = (plan.get("mission", {}) as Dictionary).get("spine", [])
	var best := {}
	var bs := -INF
	var ids: Array = (L.rooms as Dictionary).keys()
	ids.sort()
	for id_v: Variant in ids:
		var id := String(id_v)
		var pk: Dictionary = packs.get(id, {})
		if pk.is_empty() or String(pk.get("role", "")) == "boss" or taken.has(id) or id == String(L.entry) or _is_stairwell(L.rooms[id]):
			continue
		var way := _way_in(plan, tree, id)
		if way.is_empty() or String((way.edge as Dictionary).get("lock", "")) != "" or String((way.edge as Dictionary).get("kind", "")) in ["secret", "oneway", "walled", "bridge"]:
			continue
		var other := way_round(L, String(way.from), id)
		if other == "":
			continue
		var r: Dictionary = L.rooms[id]
		var bow := shoots(String(pk.get("species", "")))
		var s := (4.0 if spine.has(id) else 0.0) + (2.0 if id == String(L.exit_down) else 0.0) + (3.0 if bow else 0.0) \
			+ (-2.0 if String(pk.get("role", "")) == "wander" else 0.0) + minf(float(SiteMission._area(r)) / 20000.0, 2.0)
		if s > bs:
			bs = s
			best = {level = lv, room = id, from = String(way.from), round = other, pack = SiteDungeonSave.pack_key(pk), species = String(pk.get("species", "")),
				shoots = bow}
	return best


## The room from which `b` can be come into without the step `a` -> `b`: over the level's open ways only (no lock, no hidden
## wall, no door that opens from its far side alone, no walled one). "" when there is none.
static func way_round(L: Dictionary, a: String, b: String) -> String:
	var next := {}
	for e_v: Variant in L.get("edges", []) as Array:
		var e: Dictionary = e_v
		var x := String(e.a)
		var y := String(e.b)
		if String(e.kind) in ["secret", "walled", "oneway"] or String(e.get("lock", "")) != "" or (x == a and y == b) or (x == b and y == a):
			continue
		(next.get_or_add(x, []) as Array).append(y)
		(next.get_or_add(y, []) as Array).append(x)
	var seen := {a: true}
	var q: Array = [a]
	while not q.is_empty():
		var at := String(q.pop_front())
		for z_v: Variant in next.get(at, []) as Array:
			var z := String(z_v)
			if z == b:
				return at
			if not seen.has(z):
				seen[z] = true
				q.append(z)
	return ""


## A quiet room near the way in of level `lv` (no pack in it), else its landing.
static func _rest_room(plan: Dictionary, lv: int, tree: Dictionary, packs: Dictionary, taken: Dictionary) -> String:
	var L: Dictionary = (plan.levels as Array)[lv]
	var hidden := {}
	for s: Variant in (plan.get("mission", {}) as Dictionary).get("secrets", []) as Array:
		hidden[String((s as Dictionary).get("room", ""))] = true
	var best := String(L.entry)
	var bs := INF
	var ids: Array = (L.rooms as Dictionary).keys()
	ids.sort()
	for id_v: Variant in ids:
		var id := String(id_v)
		if packs.has(id) or taken.has(id) or hidden.has(id) or id == String(L.exit_down) or _is_stairwell(L.rooms[id]):
			continue
		var d := 0.0
		var at := id
		while at != "" and at != String(L.entry) and d < 99.0:
			at = String(tree.get(at, ""))
			d += 1.0
		if at == "":
			continue
		d = absf(d - 1.0)                                 # not on the stair itself when there is a room beside it
		if d < bs:
			bs = d
			best = id
	return best


# ------------------------------------------------------------------ the prize

## The reward lines of `plan` as the loot is drawn (SiteLootRoller.manifest): the plan's own, those with a price marked
## `priced`, and one more line for a priced room that had none. Their order is the plan's (its draws stand).
static func rewards(plan: Dictionary) -> Array:
	var src: Array = (plan.get("mission", {}) as Dictionary).get("rewards", [])
	var pr: Array = of(plan).price
	if pr.is_empty():
		return src
	var out: Array = src.duplicate()
	for p_v: Variant in pr:
		var p: Dictionary = p_v
		var found := false
		for i: int in out.size():
			var rw: Dictionary = out[i]
			if String(rw.get("room", "")) == String(p.room) and not bool(rw.get("boss", false)):
				rw = rw.duplicate()
				rw["priced"] = true
				out[i] = rw
				found = true
		if not found:
			out.append({room = String(p.room), level = int(p.level), kind = "hoard", tier = int(p.level) + 1, secret = false, priced = true})
	return out


# ------------------------------------------------------------------ what is owed

## What the size of `plan` owes and `posts` does not have (test_db_posts plants faults into `posts`).
static func violations(plan: Dictionary, posts: Dictionary) -> Array[String]:
	var v: Array[String] = []
	if String(plan.get("preset", "")) != "":
		return v
	var size := size_of(plan)
	if size == SiteSize.DEN:
		if not (String((posts.get("den", {}) as Dictionary).get("kind", "")) in DEN_KINDS):
			v.append("DEN_ASKS_NOTHING")
		return v
	# (a place so small that its one side room is a riddle's has no other for a price: 2 of 475. Its prize is asked for already.)
	var by_riddle: bool = (plan.get("mission", {}) as Dictionary).get("rewards", []).any(func(rw: Dictionary) -> bool: return SiteLive.guard_of(plan, "reward", String(rw.get("room", ""))) != "") and (_deal(plan).price as Array).is_empty()
	if not by_riddle and (posts.price as Array).size() < mini(1, int((rules("price").get("count", {}) as Dictionary).get(size, 0))):
		v.append("NO_PRICE")
	for h_v: Variant in posts.held as Array:
		var h: Dictionary = h_v
		if way_round((plan.levels as Array)[int(h.level)] as Dictionary, String(h.from), String(h.room)) == "":
			v.append("NO_WAY_ROUND:%s" % String(h.room))
	if (rules("rest").get("sizes", []) as Array).has(size) and (posts.rests as Array).is_empty():
		v.append("NO_REST")
	var rooms := {}
	for p_v: Variant in (posts.price as Array) + (posts.held as Array):
		if rooms.has(String((p_v as Dictionary).room)):
			v.append("ONE_ROOM_TWICE:%s" % String((p_v as Dictionary).room))
		rooms[String((p_v as Dictionary).room)] = true
	return v
