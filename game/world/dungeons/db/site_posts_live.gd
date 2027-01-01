class_name SitePostsLive
extends Node
## Cloud DB: a level's things to decide, as they stand in the valley (docs/cloud/db/POSTS.md).
##
## `lay` (on the level's worker, ValleySiteDungeons.prepare) gives what SitePosts dealt this level its places: it sets the
## bodies of a sleeper's and a held room's packs where they lie and stand, adds the watches a fire will bring, and finds a
## clear spot for every thing to use. `make` (when the level is mounted) puts one of these under the level (slot state
## `posts`), which keeps the bodies to it and, each frame, says what the player must know.
## Its points are used as the boss's are (ValleySiteDungeons.nearest_use / use_prompt / use_point), ids "p|<point>"; the
## built chest of a priced room keeps its own id ("reward:<n>") and is asked here first. A press costs what its words say:
## everything that can be paid is on the prompt before it is paid. What must be done to the player and the clock (a crawl,
## hours by a fire) is handed back in the answer's `act`; `after_use` does it in the valley, the proof bots do it by theirs.
## Effects go over the bus: site_dungeon_progress "post" (SitePostsSave), "loot_reward".
## [NEEDS PC GPU REVIEW] the plate, the dish, the crawls, the fire, the hung stone and the arrow are plain boxes.

const NODE_NAME := "SitePosts"
const S := 1.0 / 16.0
const NOWHERE := Vector3i(-9999, -9999, -9999)
const MOUTH_CLEAR := 60.0               # voxels a point keeps from the way out (its key would be the way up)
const APART := [44.0, 32.0, 22.0]       # voxels two points keep from each other, tried in order
const GONE_T := 1.0e6                   # a body out of sight (DungeonBestiary.CORPSE_S long past)

var sd: ValleySiteDungeons = null
var slot := -1
var level := 0
var site_id := ""
var plan: Dictionary = {}
var posts: Dictionary = {}
var laid: Dictionary = {}
var best: DungeonBestiary = null
var points: Dictionary = {}          # id -> {kind, cell (absolute), room, ...}
var lines: Array[String] = []         # every line said (tests read them)
var _met: Dictionary = {}
var _seen: Dictionary = {}
var _things: Dictionary = {}          # point id -> Node3D drawn for it
var _arrow: MeshInstance3D = null
var _arrow_t := 0.0
var _said_trap := false
var _called: Dictionary = {}          # body id -> {until, call_m (its own)}: those a noise, a light or an answer has called


# ------------------------------------------------------------------ on the worker

## Does the side room of price `x` ask it? Not where a riddle already holds what lies there.
static func asks_price(plan: Dictionary, x: Dictionary) -> bool:
	return SiteLive.guard_of(plan, "reward", String(x.room)) == ""


## Where the posts of `level` stand: {points: {id: {...}}, rows: the occupant rows as they are to stand}. Pure.
static func lay(plan: Dictionary, level: int, built: Dictionary, reach: Dictionary, rows: Array, delve: Dictionary = {}) -> Dictionary:
	var P := SitePosts.of(plan)
	var out := {points = {}, rows = rows, held = [], sleepers = [], watches = [], den = {}}
	var rooms: Dictionary = built.get("rooms", {})
	if rooms.is_empty() or reach.is_empty():
		return out
	# one chest, one keeper: where a riddle lies over a room's prize it asks no price besides (he paid, and went round the riddle)
	var prices := (P.price as Array).filter(func(x: Dictionary) -> bool: return asks_price(plan, x))
	var mine: Array = (prices + (P.held as Array) + (P.rests as Array) + (P.get("loads", []) as Array)).filter(func(x: Dictionary) -> bool: return int(x.level) == level)
	var den: Dictionary = P.den
	if mine.is_empty() and (den.is_empty() or int(den.level) != level):
		return out
	var rids: Array = rooms.keys()
	rids.sort()
	var C := ground(plan, level, built, SiteDungeonOccupants._cells_by_room(rooms, rids, reach, built.get("origin", Vector3i.ZERO)))
	out["cells"] = C.cells                                   # (who comes after asks for the same sorting: ValleySiteDungeons.prepare)
	var stand: Array = []
	for r: Variant in rows:
		stand.append((r as Dictionary).duplicate())
	out.rows = stand
	for p: Dictionary in prices:
		if int(p.level) == level:
			_lay_price(p, built, C, stand, out)
	for h: Dictionary in P.held:
		if int(h.level) == level:
			_lay_held(h, plan, C, stand, out)
	for r: Dictionary in P.rests:
		if int(r.level) == level:
			_lay_rest(r, plan, C, stand, out, delve)
	for l: Dictionary in P.get("loads", []):
		if int(l.level) == level:
			var c := _near(C, String(l.by), Vector3(float((l.at as Array)[0]), float(int((rooms[String(l.by)] as Dictionary).floor_y) - (C.origin as Vector3i).y), float((l.at as Array)[1])))
			if c != NOWHERE:
				_put(out, C, "load:" + String(l.id), "load", c, {room = String(l.room), load = l})
	if not den.is_empty() and int(den.level) == level:
		_lay_den(den, plan, built, C, stand, out)
	return out


## What a level offers to whoever lays something out on it: the cells of its rooms, and the points those things keep clear of. Pure.
static func ground(plan: Dictionary, level: int, built: Dictionary, cells: Dictionary) -> Dictionary:
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var avoid: Array[Vector3] = []
	for m: Variant in (built.get("mission_points", {}) as Dictionary).values():
		if not String((m as Dictionary).get("kind", "")) in ["set_piece", "boss"]:
			avoid.append(Vector3(((m as Dictionary).pos as Vector3i) - origin))
	for v: Variant in (built.get("link_points", {}) as Dictionary).values():
		avoid.append(Vector3((v as Vector3i) - origin))
	for sp: Variant in SiteLive.points(plan, level).values():
		avoid.append(Vector3(((sp as Dictionary).pos as Vector3i) - origin))
	return {cells = cells, avoid = avoid, mouth = Vector3((built.get("entrance_pos", Vector3i.ZERO) as Vector3i) - origin), origin = origin,
		rooms = built.get("rooms", {}), vol = built.get("volume", null)}


## The stand cell of `room` nearest `want`, clear of the other points (closer to them in a cramped room) and of the way out.
## `far_from`/`far`: and at least so far from there. NOWHERE when the room has none.
static func _spot(C: Dictionary, room: String, want: Vector3, far_from := Vector3.INF, far := 0.0) -> Vector3i:
	var pool: Array = (C.cells as Dictionary).get(room, [])
	var avoid: Array[Vector3] = C.avoid
	for apart: float in APART:
		var got := NOWHERE
		var bd := INF
		for c_v: Variant in pool:
			var c := Vector3(c_v as Vector3i)
			var d := c.distance_squared_to(want)
			if d >= bd or c.distance_to(C.mouth as Vector3) < MOUTH_CLEAR or (far_from.is_finite() and c.distance_to(far_from) < far):
				continue
			var ok := true
			for a: Vector3 in avoid:
				if c.distance_to(a) < apart:
					ok = false
					break
			if ok:
				bd = d
				got = c_v as Vector3i
		if got != NOWHERE:
			avoid.append(Vector3(got))
			return got
	return NOWHERE


## The stand cell of `room` nearest `want`, whatever stands about it.
static func _near(C: Dictionary, room: String, want: Vector3) -> Vector3i:
	var got := NOWHERE
	var bd := INF
	for c_v: Variant in (C.cells as Dictionary).get(room, []) as Array:
		var d := Vector3(c_v as Vector3i).distance_squared_to(want)
		if d < bd:
			bd = d
			got = c_v as Vector3i
	return got


static func _mid(C: Dictionary, room: String) -> Vector3:
	return Vector3((((C.rooms as Dictionary)[room] as Dictionary).centre as Vector3i) - (C.origin as Vector3i))


## Where the way from `from` comes into `room` (cells).
static func _door(plan: Dictionary, C: Dictionary, from: String, room: String) -> Vector3:
	var e := SitePosts.edge_of(plan, from, room)
	var path: Array = e.get("path", [])
	if not path.is_empty():
		return Vector3((path[0] if String(e.a) == room else path[path.size() - 1]) as Vector3i)
	return _mid(C, room)


static func _yaw(from: Vector3, to: Vector3) -> float:
	return snappedf(atan2(to.x - from.x, to.z - from.z), 0.0001)


## The cell of `room` farthest from `at` (its far end).
static func _far_end(C: Dictionary, room: String, at: Vector3) -> Vector3:
	var got := at
	var bd := -1.0
	for c_v: Variant in (C.cells as Dictionary).get(room, []) as Array:
		var d := Vector3(c_v as Vector3i).distance_squared_to(at)
		if d > bd:
			bd = d
			got = Vector3(c_v as Vector3i)
	return got


static func _put(out: Dictionary, C: Dictionary, id: String, kind: String, cell: Vector3i, more: Dictionary = {}) -> void:
	var p := {kind = kind, cell = cell + (C.origin as Vector3i)}
	p.merge(more)
	(out.points as Dictionary)[id] = p


## A body of the pack planned for `room` (whoever lives there now: a place that changed hands keeps its rooms).
static func _of_room(r: Dictionary, lv: int, room: String) -> bool:
	return String(r.pack_key).begins_with("%d/%s/" % [lv, room]) and String(r.role) != "boss"


static func _lay_price(p: Dictionary, built: Dictionary, C: Dictionary, stand: Array, out: Dictionary) -> void:
	var room := String(p.room)
	var prize := Vector3.INF
	var chest := ""
	for id: Variant in (built.get("mission_points", {}) as Dictionary):
		var mp: Dictionary = built.mission_points[id]
		if String(id).begins_with("reward:") and String(mp.get("room", "")) == room:
			chest = String(id)
			prize = Vector3((mp.pos as Vector3i) - (C.origin as Vector3i))
	if chest == "":
		var c := _spot(C, room, _mid(C, room))
		if c == NOWHERE:
			return
		prize = Vector3(c)
		_put(out, C, "prize:" + room, "prize", c, {room = room, ask = String(p.kind)})
	else:
		(out.points as Dictionary)[chest] = {kind = "prize", cell = Vector3i(prize) + (C.origin as Vector3i), room = room, ask = String(p.kind), chest = true}
	if String(p.kind) == "sleeper":
		var first := true
		for r: Dictionary in stand:
			if not _of_room(r, int(p.level), room):
				continue
			(out.sleepers as Array).append({id = "site_" + String(r.id), room = room})
			if first:
				first = false
				var by := NOWHERE
				var bd := INF
				for c_v: Variant in (C.cells as Dictionary).get(room, []) as Array:       # his back against it, room for a hand between
					var d := absf(Vector3(c_v as Vector3i).distance_to(prize) - 15.0)
					if d < bd:
						bd = d
						by = c_v as Vector3i
				if by != NOWHERE:
					r["cell"] = by
					r["room_id"] = room
					r["yaw"] = _yaw(prize, Vector3(by))
		return
	var far := _far_end(C, room, prize)
	var c2 := _spot(C, room, far, prize, 40.0)
	if c2 == NOWHERE:
		c2 = _spot(C, room, far)
	if c2 != NOWHERE:
		_put(out, C, String(p.kind) + ":" + room, String(p.kind), c2, {room = room})


static func _lay_held(h: Dictionary, plan: Dictionary, C: Dictionary, stand: Array, out: Dictionary) -> void:
	var room := String(h.room)
	var pool: Array = (C.cells as Dictionary).get(room, [])
	if pool.is_empty():
		return
	var door := _door(plan, C, String(h.from), room)
	var far := _far_end(C, room, door)
	var deep := far.distance_to(door)
	var reach_v := float((SitePosts.rules("held").get("shot_m", [3.0, 13.0]) as Array)[1]) * 16.0 - 24.0
	var line := door.lerp(far, clampf(0.62, 0.0, reach_v / maxf(deep, 1.0)))
	var side := (far - door).cross(Vector3.UP).normalized()
	var placed: Array[Vector3] = []
	var ids: Array = []
	var bow := false
	var k := 0
	var sees := {}
	for r: Dictionary in stand:
		if not _of_room(r, int(h.level), room):
			continue
		var want := line + side * (float((k + 1) / 2) * 28.0 * (1.0 if k % 2 == 1 else -1.0))
		var got := NOWHERE
		for clear: float in [22.0, 14.0, 0.0]:
			var bd := INF
			for c_v: Variant in pool:
				var c := Vector3(c_v as Vector3i)
				var d := c.distance_squared_to(want)
				if d >= bd or placed.any(func(q: Vector3) -> bool: return q.distance_to(c) < clear):
					continue
				if not sees.has(c):                      # (asked last, and once: a line through the stone for every cell of a hall took 19 s)
					sees[c] = _sees(C.vol, c, door)
				d += 0.0 if bool(sees[c]) else 4000.0
				if d < bd:
					bd = d
					got = c_v as Vector3i
			if got != NOWHERE:
				break
		if got == NOWHERE:
			continue
		placed.append(Vector3(got))
		r["cell"] = got
		r["room_id"] = room
		r["yaw"] = _yaw(Vector3(got), door)
		ids.append("site_" + String(r.id))
		bow = bow or SitePosts.shoots(String(r.species))
		k += 1
	if placed.is_empty():
		return
	var rm: Dictionary = (C.rooms as Dictionary)[room]
	(out.held as Array).append({room = room, from = String(h.from), ids = ids, bow = bow, face = door, round = String(h.round),
		lo = Vector3((rm.lo as Vector3i) - (C.origin as Vector3i)), hi = Vector3((rm.hi as Vector3i) - (C.origin as Vector3i))})


static func _behind(C: Dictionary, room: String, door: Vector3, placed: Array[Vector3], off: float) -> Vector3i:
	var got := NOWHERE
	var bs := -INF
	var avoid: Array[Vector3] = C.avoid
	for c_v: Variant in (C.cells as Dictionary).get(room, []) as Array:
		var c := Vector3(c_v as Vector3i)
		var s := c.distance_to(door)
		if s <= bs or placed.any(func(q: Vector3) -> bool: return q.distance_to(c) < off) or avoid.any(func(q: Vector3) -> bool: return q.distance_to(c) < 22.0):
			continue
		if off > 0.0 and placed.any(func(q: Vector3) -> bool: return (c - q).dot(door - q) > 0.0):
			continue                                        # in front of one of them
		bs = s
		got = c_v as Vector3i
	if got != NOWHERE:
		avoid.append(Vector3(got))
	return got


## Nothing solid between two cells, a man's chest high.
static func _sees(vol: Variant, a: Vector3, b: Vector3) -> bool:
	if not (vol is VoxelVolume):
		return true
	var v: VoxelVolume = vol
	var sz := v.get_size()
	var n := int(ceil(a.distance_to(b) / 2.0))
	for i: int in range(1, n):
		var p := a.lerp(b, float(i) / float(n))
		var c := Vector3i(int(p.x), int(p.y) + 20, int(p.z))
		if c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < sz.x and c.y < sz.y and c.z < sz.z and v.get_voxel(c.x, c.y, c.z) != 0:
			return false
	return true


static func _lay_rest(r: Dictionary, plan: Dictionary, C: Dictionary, stand: Array, out: Dictionary, delve: Dictionary) -> void:
	var lv := int(r.level)
	var room := String(r.room)
	var c := _spot(C, room, _mid(C, room)) if not r.has("at") \
		else _near(C, room, Vector3(float((r.at as Array)[0]), float(((C.rooms as Dictionary)[room] as Dictionary).floor_y) - (C.origin as Vector3i).y, float((r.at as Array)[1])))
	if c == NOWHERE:
		return
	_put(out, C, "rest", "rest", c, {room = room})
	if bool(r.get("alone", false)):              # a fire nobody comes to
		return
	# who comes: more of those who stand on this level, set down out of sight in the room beside it nearest the way down
	var species := ""
	var guards: Array = []
	for pk: Variant in (plan.get("occupants", {}) as Dictionary).get("packs", []) as Array:
		if String((pk as Dictionary).get("role", "")) in ["guard", "wander"]:
			guards.append([absi(int((pk as Dictionary).get("level", 0)) - lv), String((pk as Dictionary).species)])
	guards.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	if guards.is_empty():
		return
	species = String((guards[0] as Array)[1])
	var from := ""
	for e_v: Variant in ((plan.levels as Array)[lv] as Dictionary).get("edges", []) as Array:
		var e: Dictionary = e_v
		if String(e.get("lock", "")) != "" or String(e.kind) in ["secret", "oneway", "walled"] or not (String(e.a) == room or String(e.b) == room):
			continue
		var o := String(e.b) if String(e.a) == room else String(e.a)
		if not ((C.cells as Dictionary).get(o, []) as Array).is_empty() and (from == "" or o < from):
			from = o
	if from == "":
		from = room
	var R := SitePosts.rules("rest")
	var by_tier: Array = R.get("watch", [2])
	var n := maxi(1, roundi(float(by_tier[clampi(int(plan.get("tier", 1)), 1, by_tier.size()) - 1]) * DelveNumbers.pack_mult(delve, int(delve.get("players", 1)))))
	var at := _far_end(C, from, Vector3(c))
	for k: int in range(1, int(R.get("times", 1)) + 1):
		var key := SitePostsSave.watch_key(lv, k)
		var ids: Array = []
		for i: int in n:
			var cell := _near(C, from, at + Vector3(18.0 * float(i % 2), 0.0, 18.0 * float(i / 2)))
			stand.append({id = "%s#%d" % [key, i], pack_key = key, species = species, role = "watch", boss = false, room_id = from, cell = cell,
				yaw = _yaw(Vector3(cell), Vector3(c))})
			ids.append("site_%s#%d" % [key, i])
		(out.watches as Array).append({k = k, ids = ids})


static func _lay_den(den: Dictionary, plan: Dictionary, built: Dictionary, C: Dictionary, stand: Array, out: Dictionary) -> void:
	var room := String(den.room)
	var from := String(den.from)
	var pk := DbBossBook.boss_pack(plan)
	var who := "%s#0" % SiteDungeonSave.pack_key(pk)
	var row := {}
	for r: Dictionary in stand:
		if String(r.id) == who:
			row = r
	if row.is_empty():
		return
	var door := _door(plan, C, from, room)
	var sits := Vector3(row.cell as Vector3i)
	out.den = {id = "site_" + who, room = room, from = from}
	match String(den.kind):
		"round":
			row["yaw"] = _yaw(sits, door)
			var back := NOWHERE
			for off: float in [56.0, 40.0, 28.0, 0.0]:
				back = _behind(C, room, door, [sits] as Array[Vector3], off)
				if back != NOWHERE:
					break
			var near := _spot(C, from, _far_end(C, from, _door(plan, C, room, from)))
			if near != NOWHERE and back != NOWHERE:
				_put(out, C, "in:" + room, "crawl", near, {room = from, to = "out:" + room, words = "den/round", past = room})
				_put(out, C, "out:" + room, "crawl", back, {room = room, to = "in:" + room, words = "den/round"})
		"trap":
			var far := door if door.distance_to(sits) > 48.0 else _far_end(C, room, sits)
			var mark := _near(C, room, far.lerp(sits, 0.5))
			var rope := _spot(C, room, far, Vector3(mark), 40.0)
			if rope == NOWHERE:
				rope = _spot(C, from, _door(plan, C, room, from))
			if rope != NOWHERE and mark != NOWHERE:
				_put(out, C, "rope", "rope", rope, {room = room, mark = mark + (C.origin as Vector3i)})
		"riddle":
			var rs: Array = SitePosts.text().get("riddles", [])
			if rs.is_empty():
				return
			var q: Dictionary = rs[int(den.get("n", 0)) % rs.size()]
			var at := _spot(C, from, _door(plan, C, room, from))
			if at == NOWHERE:
				return
			_put(out, C, "ask", "ask", at, {room = from, q = String(q.q)})
			var ends: Array[Vector3] = [_mid(C, from), _far_end(C, from, Vector3(at)), Vector3(at)]
			var turn := int(den.get("n", 0)) / 7
			for i: int in 3:                              # the right one is the first of the text; where it lies is the seed's
				var c := _spot(C, from, ends[(i + turn) % 3])
				if c != NOWHERE:
					_put(out, C, "answer:%d" % i, "answer", c, {room = from, answer = String((q.a as Array)[i]), n = i})
	if (out.points as Dictionary).is_empty() and not built.is_empty():
		out.den = {}


# ------------------------------------------------------------------ mounted

static func make(p_sd: ValleySiteDungeons, p_slot: int, prep: Dictionary, site: Dictionary, bestiary: DungeonBestiary) -> SitePostsLive:
	var l: Dictionary = prep.get("posts", {})
	if (l.get("points", {}) as Dictionary).is_empty() and (l.get("held", []) as Array).is_empty() and (l.get("sleepers", []) as Array).is_empty():
		return null
	var n := SitePostsLive.new()
	n.name = NODE_NAME
	n.sd = p_sd
	n.slot = p_slot
	n.level = int(prep.get("level", 0))
	n.site_id = String(site.get("site_id", ""))
	n.plan = site.get("plan", {})
	n.posts = SitePosts.of(n.plan)
	n.laid = l
	n.points = (l.points as Dictionary).duplicate(true)
	n.best = bestiary
	n._man()
	return n


func built() -> Dictionary:
	return sd.state(slot).get("built", {})


## The cells of the level a body can stand on (volume-local).
func reach() -> Dictionary:
	var out := {}
	if best != null:
		for col: Vector2i in best._stand_cols:
			for y: int in best._stand_cols[col]:
				out[Vector3i(col.x, y, col.y)] = true
	return out


func _save() -> SiteDungeonSave:
	return SiteDungeonSave.of(sd.world.get(&"session")) if sd != null and sd.world != null else null


func _rec(id: String) -> Dictionary:
	return best.find(id) if best != null and is_instance_valid(best) else {}


## The bodies take their places.
func _man() -> void:
	if best == null:
		return
	var save := _save()
	for s: Dictionary in laid.sleepers:
		var rec := _rec(String(s.id))
		if not rec.is_empty() and bool(rec.alive):
			rec["asleep"] = true
			rec["doing"] = "rest"
			PostHold.first_blow(rec)
	var H := SitePosts.rules("held")
	for h: Dictionary in laid.held:
		var bows := int(H.get("bows_max", 1)) if bool(h.bow) else 0
		for id: String in h.ids:
			var rec := _rec(id)
			if rec.is_empty() or not bool(rec.alive):
				continue
			var e := float(H.get("edge_m", 0.4)) / S
			rec["post"] = {room = String(h.room), lo = (h.lo as Vector3) + Vector3(-e, 0.0, -e), hi = (h.hi as Vector3) + Vector3(e, 0.0, e),
				stand = Vector3(rec.cell), face = h.face, bow = bows > 0}
			rec["leash_m"] = maxf(float(H.get("leash_m", 17.0)), float((H.get("shot_m", [3.0, 13.0]) as Array)[1]) + 1.0)
			rec["may_lunge"] = false
			rec["doing"] = "stand"
			bows -= 1
			PostHold.first_blow(rec)
	for w: Dictionary in laid.watches:
		var come := SitePostsSave.rests(save, site_id, level) >= int(w.k)
		for id: String in w.ids:
			var rec := _rec(id)
			if not rec.is_empty() and not come:
				rec.merge({alive = false, awake = false, corpse_t = GONE_T, rise_at = -1.0, bones_broken = true, loot_rolled = true, watch = true}, true)
	if String(posts.den.get("kind", "")) == "round" and not (laid.den as Dictionary).is_empty():
		var rec := _rec(String(laid.den.id))
		if not rec.is_empty() and bool(rec.alive):
			PostHold.first_blow(rec)
	if SitePostsSave.has(save, site_id, "dark:L%02d" % level):
		_eyes_dark()


func _ready() -> void:
	if best != null and best.visuals_built:
		for id: String in points:
			_draw(id)
	if SitePostsSave.has(_save(), site_id, "dark:L%02d" % level):
		_fires_out()


func _process(dt: float) -> void:
	step()
	if _arrow != null:
		_arrow_t -= dt
		_arrow.visible = _arrow_t > 0.0


## One look at the bodies (each frame; the proof bots call it after each tick of theirs).
func step() -> void:
	if best == null or not is_instance_valid(best):
		return
	if not _called.is_empty():
		var fell := best._rows.any(func(r: Dictionary) -> bool: return r.get("actor") is RigActor and is_instance_valid(r.actor) and (r.actor as RigActor).is_down())
		for id: String in _called.keys():
			if fell or best.sim_time > float(_called[id].until):
				var o := _rec(id)
				if not o.is_empty():
					o["called_slot"] = -1
					o["call_m"] = float(_called[id].call_m)
				_called.erase(id)
	for f: Dictionary in _falls.duplicate():
		if best.sim_time >= float(f.at):
			_falls.erase(f)
			_land(f)
	for s: Dictionary in laid.sleepers:
		var rec := _rec(String(s.id))
		if bool(rec.get("asleep", false)) and (bool(rec.awake) or not bool(rec.alive)):
			rec.erase("asleep")
			if bool(rec.alive) and not _met.has("woke:" + String(s.room)):
				_met["woke:" + String(s.room)] = true
				_say(SitePosts.line("price/sleeper/woke", _who(rec)))
	for h: Dictionary in laid.held:
		for id: String in h.ids:
			var rec := _rec(id)
			if bool(rec.get("awake", false)) and rec.has("post") and not _met.has(h.room):
				_met[h.room] = true
				_say(SitePosts.line("held/met_bow" if bool(h.bow) else "held/met", _who(rec)))
			var l: Dictionary = rec.get("loosed", {})
			if not l.is_empty() and float(l.t) != float(_seen.get(id, -1.0)):
				_seen[id] = float(l.t)
				_loose(best.cell_to_world(rec.cell) + Vector3(0.0, 1.3, 0.0), l.to)
	if points.has("rope") and not _said_trap and SitePostsSave.den_said(_save(), site_id) == "" and best._rows.size() > 0:
		var a := (best._rows[0] as Dictionary).get("actor") as RigActor
		if a != null and is_instance_valid(a) and _at("rope").distance_to(a.global_position) < 5.0:
			_said_trap = true
			_say(SitePosts.line("den/trap/see"))
	if not (laid.den as Dictionary).is_empty():
		var b := _rec(String(laid.den.id))
		if bool(b.get("unaware", false)) and (bool(b.awake) or not bool(b.alive)):
			b.erase("unaware")


func _who(rec: Dictionary) -> Dictionary:
	return {who = String(rec.get("display_name", "")).to_lower()}


func _say(t: String) -> void:
	if t == "":
		return
	lines.append(t)
	if best != null and is_instance_valid(best):
		best.notice.emit(t)


# ------------------------------------------------------------------ the points

func _at(id: String) -> Vector3:
	return sd._stand_world(slot, (points[id] as Dictionary).cell as Vector3i) if points.has(id) else Vector3.INF


## The points that are its own, in use now: {id: world position} (a built chest is the level's own point).
func use_points() -> Dictionary:
	var out := {}
	var save := _save()
	var den := SitePostsSave.den_said(save, site_id)
	for id: String in points:
		var p: Dictionary = points[id]
		if bool(p.get("chest", false)) or (String(p.kind) == "prize" and taken(String(p.room))) or (String(p.kind) == "answer" and den != ""):
			continue
		out[id] = _at(id)
	return out


func taken(room: String) -> bool:
	var save := _save()
	return save != null and (save.site_state(site_id).rewards_looted as Array).has(room)


## Whether the level's own point `id` asks something first (a chest with a price nobody has emptied).
func asks(id: String) -> bool:
	return points.has(id) and bool((points[id] as Dictionary).get("chest", false)) and not taken(String((points[id] as Dictionary).room))


func _actor(player_slot: int) -> RigActor:
	if best != null and is_instance_valid(best):
		for row: Dictionary in best._rows:
			if int(row.get("slot", 0)) == player_slot and row.get("actor") is RigActor and is_instance_valid(row.actor):
				return row.actor as RigActor
	return null


func _low(player_slot: int) -> bool:
	var a := _actor(player_slot)
	return a != null and a.crouched


## Whoever keeps the hoard of `room` does not know that `player_slot` is at it: he came round behind, and is low.
func unseen(room: String, player_slot: int) -> bool:
	if String((laid.den as Dictionary).get("room", "")) != room or not _low(player_slot):
		return false
	var b := _boss()
	if not bool(b.get("unaware", false)) or bool(b.awake):
		return false
	_say(SitePosts.line("den/round/lifted"))
	return true


## The sleeper of `room` who sleeps yet ({} when he is up, or dead).
func sleeper(room: String) -> Dictionary:
	for s: Dictionary in laid.sleepers:
		var rec := _rec(String(s.id))
		if String(s.room) == room and bool(rec.get("alive", false)) and bool(rec.get("asleep", false)) and float(rec.get("rouse_t", -1.0)) < 0.0:
			return rec
	return {}


func prompt(id: String, player_slot := 0) -> String:
	var p: Dictionary = points.get(id, {})
	var save := _save()
	match String(p.get("kind", "")):
		"prize":
			var room := String(p.room)
			if String(p.ask) == "sleeper":
				var rec := sleeper(room)
				if rec.is_empty():
					return SitePosts.line("price/sleeper/awake")
				return SitePosts.line("price/sleeper/low" if _low(player_slot) else "price/sleeper/tall", _who(rec))
			return SitePosts.line("price/%s/%s" % [p.ask, "open" if SitePostsSave.open(save, site_id, room) else "prize"])
		"plate", "light":
			var k := String(p.kind)
			if SitePostsSave.open(save, site_id, String(p.room)):
				return SitePosts.line("price/%s/done" % k, {thing = _left(String(p.room))})
			if k == "light":
				return SitePosts.line("price/light/pay")
			var it := SitePostsSave.weight_of(sd.world.get(&"session"), player_slot)
			return SitePosts.line("price/plate/pay", {thing = GearCatalog.title(it)}) if it != null else SitePosts.line("price/plate/poor")
		"crawl":
			return SitePosts.line("%s/%s" % [p.words, "in" if p.has("past") else "out"])
		"rest":
			return _rest_prompt()
		"load":
			var W: Dictionary = (p.load as Dictionary).words
			return String(W.done if SitePostsSave.has(save, site_id, id) else (W.under if not beneath(p).is_empty() else W.far))
		"rope":
			if SitePostsSave.den_said(save, site_id) != "" or _boss().is_empty():
				return SitePosts.line("den/trap/done")
			return SitePosts.line("den/trap/under" if under() else "den/trap/far")
		"ask":
			return SitePosts.line("den/riddle/ask")
		"answer":
			return SitePosts.line("den/riddle/press", {answer = String(p.answer)})
	return ""


## Those of the room who stand under the hung stones of point `p` now.
func beneath(p: Dictionary) -> Array:
	var l: Dictionary = p.load
	var m := _hung_at(l)
	return best.occupants.filter(func(o: Dictionary) -> bool:
		var w := best.cell_to_world(o.cell)
		return bool(o.alive) and absf(w.y - m.y) < 1.2 and Vector2(m.x - w.x, m.z - w.z).length() <= float(l.get("r_m", 1.0)) + float(o.radius) * 0.5) if best != null else []


## The floor under the hung stones, in the world.
func _hung_at(l: Dictionary) -> Vector3:
	var b := built()
	var fy := int(((b.rooms as Dictionary)[String(l.room)] as Dictionary).floor_y)
	var o: Vector3i = b.get("origin", Vector3i.ZERO)
	return sd._stand_world(slot, Vector3i(int((l.over as Array)[0]) + o.x, fy, int((l.over as Array)[1]) + o.z))


var _falls: Array = []                # [{id, at (sim time it lands), slot}]

func _let_go(id: String, p: Dictionary, player_slot: int, out: Dictionary) -> void:
	if SitePostsSave.has(_save(), site_id, id):
		out.text = String(((p.load as Dictionary).words as Dictionary).done)
		return
	out.ok = bool(_send(player_slot, "post", id, out).get("ok", false))
	if not out.ok:
		return
	_falls.append({id = id, at = best.sim_time + SiteHungLoad.fall_s(p.load), slot = player_slot})
	var n: Variant = _things.get(id, null)
	if n is SiteHungLoad:
		(n as SiteHungLoad).let_go()
	_thud("lift", _at(id))


## The stones are on the floor: whoever stands there now has them on him.
func _land(f: Dictionary) -> void:
	var p: Dictionary = points[f.id]
	var l: Dictionary = p.load
	var hit := beneath(p)
	for o: Dictionary in hit:
		best._damage_occupant(o, (o.ai as MonsterAI).max_hp * float(l.get("share", 1.2)), "crush", int(f.slot), Vector3.DOWN, 160, "room")
	_thud("wrong", _hung_at(l))
	_say(String((l.words as Dictionary).hit if not hit.is_empty() else (l.words as Dictionary).miss))


func _thud(cue: String, at: Vector3) -> void:
	var w: Variant = (sd.slots.get(slot, {}) as Dictionary).get("works", null)
	if w is SitePuzzleStage and is_instance_valid(w):
		(w as SitePuzzleStage)._sound(cue, at)


var _left_what: Dictionary = {}

func _left(room: String) -> String:
	return String(_left_what.get(room, SitePosts.line("price/plate/left")))


func _boss() -> Dictionary:
	var rec := _rec(String((laid.den as Dictionary).get("id", "")))
	return rec if bool(rec.get("alive", false)) else {}


## Whether the one the stone is meant for stands under it.
func under() -> bool:
	var b := _boss()
	if b.is_empty() or not points.has("rope"):
		return false
	var m := sd._stand_world(slot, points["rope"].mark as Vector3i)
	var w := best.cell_to_world(b.cell)
	return Vector2(m.x - w.x, m.z - w.z).length() <= float(SitePosts.rules("den").get("under_m", 1.8)) + float(b.radius) * 0.5


func _valley() -> Node:
	return sd.world.get_parent() if sd != null and is_instance_valid(sd.world) and sd.world.is_inside_tree() else null


static func clock(minute: int) -> String:
	return "%02d:%02d" % [posmod(minute, 1440) / 60, posmod(minute, 60)]


func rest_minutes() -> int:
	return int(SitePosts.rules("rest").get("hours", 3)) * 60


## The fire's words: what it costs in hours, by the clock the player sees, and what it brings, before he agrees.
func _rest_prompt() -> String:
	var left := wood()
	if left <= 0:
		return SitePosts.line("rest/spent")
	if hunted():
		return SitePosts.line("rest/not_now")
	var now := ValleyOrientation.visible_minute(_valley()) if _valley() != null and _valley().get(&"session") != null else 0
	return SitePosts.line("rest/hearth" if hearth() else ("rest/alone" if _alone() else ("rest/last" if left == 1 else "rest/prompt")), {now = clock(now), until = clock(now + rest_minutes()), hours = rest_minutes() / 60})


## Somebody is up and after a player near the fire.
func hunted() -> bool:
	if best == null or not points.has("rest"):
		return false
	var at := _at("rest")
	return best.occupants.any(func(r: Dictionary) -> bool:
		return bool(r.alive) and bool(r.awake) and best.cell_to_world(r.cell).distance_to(at) < float(SitePosts.rules("rest").get("clear_m", 14.0)))


func _send(player_slot: int, action: String, arg: Variant, out: Dictionary) -> Dictionary:
	var session: Object = sd.world.get(&"session")
	var r: Dictionary = session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress", {site_id = site_id, action = action, arg = arg})
	(out.results as Array).append(r)
	var inner: Dictionary = r.get("result", r) if r.get("result") is Dictionary else r
	for ev: Variant in inner.get("events", []):
		(out.events as Array).append(String(ev))
	return inner


## `player_slot` uses point `id`. ValleySiteDungeons.use_point's answer, and `act`: what is still to be done to him,
## {move: world position, seconds} or {rest: minutes, k}.
func use(id: String, player_slot: int) -> Dictionary:
	var out := {ok = false, why = "", text = "", opened = [], events = [], results = [], act = {}}
	var p: Dictionary = points.get(id, {})
	var save := _save()
	match String(p.get("kind", "")):
		"prize":
			_take_prize(id, p, player_slot, out)
		"plate", "light":
			var room := String(p.room)
			var k := String(p.kind)
			if SitePostsSave.open(save, site_id, room):
				out.ok = true
				out.text = prompt(id, player_slot)
				return out
			var r := _send(player_slot, "post", "paid:" + room, out)
			out.ok = bool(r.get("ok", false))
			out.why = String(r.get("why", ""))
			if out.ok:
				var left := String((r.get("post", {}) as Dictionary).get("thing", ""))
				if left != "":
					_left_what[room] = left
				out.text = SitePosts.line("price/%s/paid" % k, {thing = left})
				if k == "light":
					_fires_out()
					_eyes_dark()
			else:
				out.text = SitePosts.line("price/%s/poor" % k)
		"crawl":
			out.ok = true
			var goes_in := p.has("past")
			out.act = {move = _at(String(p.to)), seconds = float(SitePosts.rules("den").get("crawl_s", 6.0))}
			if goes_in:
				_turn_backs(String(p.past))
			out.text = SitePosts.line("%s/%s" % [p.words, "through" if goes_in else "back"])
		"rest":
			var k2 := SitePostsSave.rests(save, site_id, level) + 1
			if wood() <= 0 or hunted():
				out.why = "not_now" if hunted() else "burnt_out"
				out.text = prompt(id, player_slot)
				return out
			var r3 := _send(player_slot, "post", "rest:L%02d:%d" % [level, k2], out)
			out.ok = bool(r3.get("ok", false))
			out.why = String(r3.get("why", ""))
			if out.ok:
				out.act = {rest = rest_minutes(), k = k2}
		"load":
			_let_go(id, p, player_slot, out)
		"rope":
			_cut_rope(player_slot, out)
		"ask":
			out.ok = true
			out.text = "%s %s" % [String(p.q), SitePosts.line("den/riddle/rule")] if SitePostsSave.den_said(save, site_id) == "" and not _boss().is_empty() \
				else SitePosts.line("den/riddle/done")
		"answer":
			_answer(int(p.n) == 0, player_slot, out)
	return out


func _take_prize(id: String, p: Dictionary, player_slot: int, out: Dictionary) -> void:
	var room := String(p.room)
	var ask := String(p.ask)
	if ask == "sleeper":
		var rec := sleeper(room)
		var low := _low(player_slot)
		if not rec.is_empty():
			out.text = SitePosts.line("price/sleeper/took_low" if low else "price/sleeper/took_tall", _who(rec))
		_loot(room, player_slot, out)
		if bool(out.ok) and not rec.is_empty() and not low:
			sd._rouse_keeper(slot, _point_of(id, p), room, player_slot)
		return
	if not SitePostsSave.open(_save(), site_id, room):
		if not bool(_send(player_slot, "post", "pried:" + room, out).get("ok", false)):
			return
		out.text = SitePosts.line("price/%s/pried" % ask)
		_noise(_at(id), player_slot)
	_loot(room, player_slot, out)
	if bool(out.ok):
		sd._rouse_keeper(slot, _point_of(id, p), room, player_slot)


func _point_of(_id: String, p: Dictionary) -> Dictionary:
	return {pos = p.cell}


func _loot(room: String, player_slot: int, out: Dictionary) -> void:
	var r := _send(player_slot, "loot_reward", room, out)
	out.ok = bool(r.get("ok", false))
	if not out.ok:
		out.why = "already_looted"


## A crack that carries: the nearest few who sleep or stand about come to it (not the boss, not those who keep a post).
func _noise(at: Vector3, player_slot: int) -> int:
	if best == null:
		return 0
	var P := SitePosts.rules("price")
	var near: Array = []
	for o: Dictionary in best.occupants:
		if not bool(o.alive) or bool(o.awake) or o.has("post") or o.has("db_boss") or bool(o.get("db_held", false)) or bool(o.get("watch", false)) or String(o.id) == String((laid.den as Dictionary).get("id", "")):
			continue
		var d := best.cell_to_world(o.cell).distance_to(at)
		if d <= float(P.get("noise_m", 30.0)):
			near.append([d, o])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var n := 0
	for r: Array in near.slice(0, int(P.get("noise_calls", 3))):
		_call(r[1], player_slot)
		n += 1
	return n


## A body goes to look for `player_slot`'s player, however far (within the level's calls: DelveWits.call_for_help).
## It looks for so long and no longer: a call is over after call_s, or when he has fallen (step), and then it is any body.
func _call(o: Dictionary, player_slot: int) -> void:
	if best != null and not _called.has(String(o.id)):
		_called[String(o.id)] = {until = best.sim_time + float(SitePosts.rules("price").get("call_s", 25.0)), call_m = float(o.get("call_m", 0.0))}
	o["called_slot"] = player_slot
	o["cried_wake"] = true
	o["call_m"] = maxf(float(o.get("call_m", 0.0)), 60.0)


## Somebody crawls round to the back of `room`: whoever rules there, if it is not up already, watches the door.
func _turn_backs(room: String) -> void:
	if String((laid.den as Dictionary).get("room", "")) == room:
		var b := _boss()
		if not b.is_empty() and not bool(b.awake):
			b["unaware"] = true


func _cut_rope(player_slot: int, out: Dictionary) -> void:
	if SitePostsSave.den_said(_save(), site_id) != "" or _boss().is_empty():
		out.text = SitePosts.line("den/trap/done")
		return
	var hit := under()
	var r := _send(player_slot, "post", "den:trap:" + ("hit" if hit else "miss"), out)
	out.ok = bool(r.get("ok", false))
	if not out.ok:
		return
	out.text = SitePosts.line("den/trap/hit" if hit else "den/trap/miss")
	var b := _boss()
	if hit:
		var D := SitePosts.rules("den")
		best._damage_occupant(b, (b.ai as MonsterAI).max_hp * float(D.get("hurt", 0.35)), "crush", player_slot, Vector3.DOWN, 120, "room")
		if bool(b.alive):
			b.hold_t = 0.0
			b.reel_t = float(D.get("reel_s", 3.0))
			b.reel_kind = "staggered"
	else:
		b.awake = true
		b.hurt_by_slot = player_slot


func _answer(right: bool, player_slot: int, out: Dictionary) -> void:
	var b := _boss()
	if b.is_empty():
		out.text = SitePosts.line("den/riddle/done")
		return
	var r := _send(player_slot, "post", "den:riddle:" + ("right" if right else "wrong"), out)
	out.ok = bool(r.get("ok", false))
	out.why = String(r.get("why", ""))
	if not out.ok:
		out.text = SitePosts.line("den/riddle/done")
		return
	out.text = SitePosts.line("den/riddle/right" if right else "den/riddle/wrong")
	if not right:
		b.awake = true
		b.hurt_by_slot = player_slot
		_call(b, player_slot)
		return
	var bl: Variant = (sd.slots[slot] as Dictionary).get("boss", null)
	if bl is DbBossLive and is_instance_valid(bl) and (bl as DbBossLive).best != null:
		(bl as DbBossLive)._ended("gone")
	for rec: Dictionary in best.occupants:                # he and those of his own hall
		if bool(rec.alive) and String(rec.id).begins_with(String(laid.den.id).trim_suffix("0")):
			rec.merge({alive = false, hold_t = 0.0, rise_at = -1.0, corpse_t = GONE_T}, true)


# ------------------------------------------------------------------ dark, and the watch

## The fires of the level go out for good; what glows of itself is left, fainter.
func _fires_out() -> void:
	var vis: Node = get_parent().get_node_or_null(^"DungeonVisuals") if get_parent() != null else null
	if vis == null:
		return
	for n: Node in vis.find_children("*", "OmniLight3D", true, false):
		var o := n as OmniLight3D
		if o.has_meta(&"post_dark"):
			continue
		o.set_meta(&"post_dark", true)
		if String(o.get_meta(&"kind", "")) in ValleySiteDungeonFx.FIRE_KINDS:
			o.visible = false
		else:
			o.light_energy *= float((SitePosts.rules("price").get("dark", {}) as Dictionary).get("other_lights_k", 0.45))


## In the dark a wind-up is seen later, and so is he.
func _eyes_dark() -> void:
	if best == null:
		return
	var D: Dictionary = SitePosts.rules("price").get("dark", {})
	for rec: Dictionary in best.occupants:
		if rec.has("post_dark"):
			continue
		rec["post_dark"] = true
		rec.windup_s = maxf(CombatProfiles.telegraph_min_sec(), float(rec.windup_s) * float(D.get("windup_k", 0.88)))
		rec["wake_m"] = float(rec.get("wake_m", DungeonBestiary.WAKE_M)) * float(D.get("wake_k", 0.75))


## The k-th watch has seen the light: it comes. Returns how many.
func watch_comes(k: int, player_slot: int) -> int:
	var n := 0
	for w: Dictionary in laid.watches:
		if int(w.k) != k or best == null:
			continue
		for id: String in w.ids:
			var rec := _rec(id)
			if rec.is_empty() or not bool(rec.get("watch", false)):
				continue
			rec.merge({alive = true, corpse_t = -1.0, bones_broken = false, loot_rolled = false, watch = false, reel_t = 0.0}, true)
			(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp
			_call(rec, player_slot)
			n += 1
	return n


func _posts() -> Dictionary:
	return SitePosts.of(sd.state(slot).get("plan", {}))


func hearth() -> bool:
	return SitePosts.is_hearth(_posts(), level)


func _alone() -> bool:
	return (_posts().get("rests", []) as Array).any(func(r: Dictionary) -> bool: return int(r.level) == level and bool(r.get("alone", false)))


## How often one can still rest here.
func wood() -> int:
	return SitePosts.times_of(_posts(), level) - SitePostsSave.rests(_save(), site_id, level)


## What a rest by a hearth puts into his hands: his draughts up to the hearth's number, once and once more for every fall in this
## place (it fills what a fight cost, it is no well to sell from). Only a rest that did fill something counts: whoever sat there
## with all he can carry has it still to come. [[what, how many], ...]
func fills(player_slot: int, has: Callable) -> Array:
	var out: Array = []
	if hearth() and SitePostsSave.filled(_save(), site_id, level, player_slot) < DelveRecord.falls(_save(), player_slot, site_id) + 1:
		for row: Array in (SitePosts.rules("rest").get("hearth", {}) as Dictionary).get("fills", []):
			var lack := int(row[1]) - int(has.call(String(row[0])))
			if lack > 0:
				out.append([String(row[0]), lack])
	return out


## What a rest gives back.
static func mend(v: Vitals, whole := false) -> void:
	v.hp = v.max_hp if whole else minf(v.max_hp, v.hp + v.max_hp * float(SitePosts.rules("rest").get("heal", 0.7)))
	v.stamina = v.max_stamina


var tag_of_fill := ""

func rested(k: int, player_slot: int, actor: RigActor) -> String:
	if actor != null and actor.vitals != null:
		mend(actor.vitals, hearth())
	_fire_shown()
	var n := watch_comes(k, player_slot)
	var now := ValleyOrientation.visible_minute(_valley()) if _valley() != null and _valley().get(&"session") != null else 0
	var gear := PlayerGear.of(sd.world.get(&"session"), player_slot) if hearth() else null
	if gear != null:
		var held := func(what: String) -> int:
			return gear.ledger.list_items(player_slot).filter(func(it: ItemModel) -> bool: return it.base_id.trim_prefix("kit.") == what).size()
		var give := fills(player_slot, held)
		if not give.is_empty():
			var tag := SitePostsSave.fill_key(_save(), site_id, level, player_slot)
			if not bool(_send(player_slot, "post", tag, {results = [], events = []}).get("ok", false)):
				give = []
			tag_of_fill = tag
		var got := DelveLive.grant(sd.world.get(&"session"), player_slot, give, "%s|%s" % [site_id, tag_of_fill])
		if not got.is_empty():
			return SitePosts.line("rest/filled", {until = clock(now), items = ", ".join(got)})
	return SitePosts.line("rest/done" if n > 0 else "rest/done_alone", {until = clock(now),
		n = SitePosts.line("watch_one") if n == 1 else SitePosts.line("watch_many", {n = n})})


# ------------------------------------------------------------------ in the valley

static func here(st: Dictionary) -> SitePostsLive:
	var v: Variant = st.get("posts", null)
	return v as SitePostsLive if v is SitePostsLive and is_instance_valid(v) else null


## LivingValley.site_dungeon_interact's hook after a use: what the press still owes the player. True when it was one of
## these (its words are said here).
static func after_use(lv: LivingValley, p_slot: int, id: String, res: Dictionary) -> bool:
	var sd0: ValleySiteDungeons = lv.world.site_dungeons
	var me := here(sd0.state(p_slot))
	if me == null or not res.has("act"):
		return false
	if String(res.get("text", "")) != "":
		me.lines.append(String(res.text))
		if lv.hud != null:
			lv.hud.show_toast(String(res.text))
	if bool(res.get("ok", false)) and String((me.points.get(id.trim_prefix("p|"), {}) as Dictionary).get("kind", "")) == "prize":
		SiteLoot.on_reward(lv, p_slot, res)
	var act: Dictionary = res.act
	if act.get("move") is Vector3 and (act.move as Vector3).is_finite():
		lv.world.teleport_player(lv.player_actor, act.move)
		lv._site_room = ""
	elif act.has("rest"):
		var k := int(act.k)
		var ps := int(lv.local_slot)
		var done := func() -> void:
			if not is_instance_valid(me) or not is_instance_valid(lv):
				return
			var said := me.rested(k, ps, lv.player_actor)
			me.lines.append(said)
			lv._hud_last_sig = ""
			if lv.hud != null:
				lv.hud.show_toast(said)
		if lv.defeat_behind_fade:
			ValleyPassage.go(lv, int(act.rest), SitePosts.line("rest/card_title"), SitePosts.line("rest/card_line"), done)
		else:
			ValleyOrientation.pass_minutes(lv, int(act.rest))
			done.call()
	return true


# ------------------------------------------------------------------ to be seen until the PC draws them

const LOOKS := {"plate": Vector3(12, 1, 12), "light": Vector3(6, 9, 6), "crawl": Vector3(12, 10, 3), "rest": Vector3(12, 4, 12), "rope": Vector3(2, 24, 2),
	"ask": Vector3(12, 20, 2), "answer": Vector3(7, 7, 7), "prize": Vector3(14, 8, 9)}

func _draw(id: String) -> void:
	var p: Dictionary = points[id]
	if bool(p.get("chest", false)):
		return
	if String(p.kind) in ["rest", "load"]:
		_draw_own(id, p)
		return
	var m := BoxMesh.new()
	m.size = (LOOKS.get(String(p.kind), Vector3(6, 6, 6)) as Vector3) * S
	var mat := StandardMaterial3D.new()
	var look: Dictionary = SitePosts.text().get("stand_ins", {})
	mat.albedo_color = Color.html(String(look.get(String(p.kind), look.get("_", ""))))
	mat.roughness = 0.9
	if String(p.kind) == "rest":
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	add_child(mi)
	mi.global_position = _at(id) + Vector3(0.0, m.size.y * 0.5, 0.0)
	_things[id] = mi


## The fire he can rest by, and what hangs over a room.
func _draw_own(id: String, p: Dictionary) -> void:
	var b := built()
	var pal := b.get("pal") as VoxelPalette
	if pal == null:
		return
	var view: Variant = sd.world.get(&"dungeon_view")
	if String(p.kind) == "load":
		var l: Dictionary = p.load
		var o: Vector3i = b.get("origin", Vector3i.ZERO)
		var to_world := func(q: Vector3) -> Vector3:
			var c := Vector3i(floori(q.x), floori(q.y), floori(q.z))
			return sd._stand_world(slot, c + o) + (q - Vector3(c)) * S
		var h := SiteHungLoad.make(l, to_world, int(((b.rooms as Dictionary)[String(l.room)] as Dictionary).floor_y) - o.y, (p.cell as Vector3i).y - o.y, pal, view, SitePostsSave.has(_save(), site_id, id))
		_things[id] = h
		add_child(h)
		return
	var n := Node3D.new()
	add_child(n)
	n.global_position = _at(id)
	for part: String in ["campfire", "flame"]:
		var mesh := SitePuzzleShapes._cut(part, pal) as ArrayMesh
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = part
		mi.mesh = mesh
		mi.position.y = 0.0 if part == "campfire" else 3.0 * S
		ValleySiteDungeons._dress_mesh(mi, view)
		n.add_child(mi)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = LordBowls.FIRE
	light.light_energy = 1.8
	light.omni_range = 6.0
	light.shadow_enabled = false
	light.position.y = 0.7
	n.add_child(light)
	_things[id] = n
	_fire_shown()


## It burns while there is wood for one more rest.
func _fire_shown() -> void:
	var n := _things.get("rest", null) as Node3D
	if n == null:
		return
	var left := wood() > 0
	for part: String in ["flame", "Light"]:
		var x := n.get_node_or_null(part) as Node3D
		if x != null:
			x.visible = left


func _loose(from: Vector3, to: Vector3) -> void:
	if not best.visuals_built or not is_inside_tree():
		return
	var lv := _valley()
	if lv != null:
		WorldAudioBridge.told(lv, "post.looses", from)
	if _arrow == null:
		_arrow = MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.03, 0.03, 1.0)
		_arrow.mesh = m
		add_child(_arrow)
	_arrow_t = 0.18
	_arrow.scale = Vector3.ONE
	if from.distance_to(to) > 0.1:
		_arrow.look_at_from_position(from.lerp(to, 0.5), to)
	_arrow.scale = Vector3(1.0, 1.0, from.distance_to(to))
