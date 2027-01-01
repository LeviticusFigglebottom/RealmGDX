extends RefCounted
## The one great thing that HAPPENS in a generated dungeon and changes what he does next (docs/cloud/db/MOMENTS.md). Rules in
## data/dungeons/db/moments.json, words in the theme's dungeons/moments_text.json.
##   choose(open)      the country deals each of its places at most one, the one it has met least, and how it goes there (`play`): two
##                     places with the same moment never play alike while there are ways left
##   deal(plan, rec)   into the finished plan: plan.moment {kind, play, level, room, ...}; an entered place keeps its own with its plan
##   lay(...)          on a built level: the bodies and the points it needs, by how it stands in the save (pure, the level's worker)
##   apply(...)        what the bus op site_dungeon_progress, action "post", does with a tag "moment:<kind>:<how>" (SitePostsSave keeps it)
##   town_word(...)    what the nearest village says of it, whichever he did
## GRAVES, the dead get up. He walks past heaps of bones to a grave with a gift worth having. Taken, they get up; laid back, they lie
## down again. `stand`: they stand in the rooms between him and the way out. `pass`: each waits until he goes by. `come`: they come.
## Nothing of it ever closes a way.
## WATER rises in one room, and carries him to a ledge nobody can climb to. `wheel`: he turns it, and may turn it back. `plate`: it rises when
## the stone is lifted off a plate, and runs out again by itself. `low`: the room stands full when he comes; he dives for what lies on its
## floor, or lets the water out first, and then what lay under it gets up. Its doors are open all the while.
## GALLERY, the roof comes down. A passage on cracked props that one can also go round (the loop is found without a key or a hidden door, so
## neither side of the rubble is ever shut in). `behind`: it falls on the passage when he is through its middle. `walk`: it falls when anybody
## runs there, he or who hunts him. `strike`: it falls when he knocks the wedge out. The rubble stays, and holds whoever is behind it.
## ANY OTHER KIND is a row in moments.json and one script moment_<kind>.gd beside this one (own_of), which extends site_moments_live.gd and has
## the static functions deal, lay, apply and faults. Nothing here or in the valley has to know its name.
## Journeys made before SiteDeal.FROM have no `moment` in their records, so nothing of this touches them.

const RULES := "dungeons/db/moments.json"
const WORDS := "dungeons/moments_text.json"
const HEAPS := "moment:L%02d"
const ROBBER := "moment_robber:L%02d"
const AROUND := 20.0                    # voxels of open floor wanted round a grave, so that it never stands in a way

static var planted_none := false        # (test: nothing is dealt)


static func rules(kind: String) -> Dictionary:
	var v: Variant = DataRoot.shared_json(RULES)
	return (v as Dictionary).get(kind, {}) if v is Dictionary else {}


static func words(path: String, vals: Dictionary = {}) -> String:
	var v: Variant = ThemeData.cached_json(WORDS)
	for k: String in path.split("/"):
		v = (v as Dictionary).get(k, "") if v is Dictionary else ""
	var s := String(v) if v is String else ""
	for k: String in vals:
		s = s.replace("{%s}" % k, String(vals[k]))
	return s


static func kinds() -> Array[String]:
	var out: Array[String] = []
	var v: Variant = DataRoot.shared_json(RULES)
	for k: String in (v as Dictionary) if v is Dictionary else {}:
		if (v as Dictionary)[k] is Dictionary:
			out.append(k)
	return out


## The script of `kind`: null for the graves, which are this file's and site_moments_live.gd's own.
static func own_of(kind: String) -> GDScript:
	var path := "res://world/dungeons/db/moment_%s.gd" % kind
	return load(path) as GDScript if kind.is_valid_identifier() and ResourceLoader.exists(path) else null


static func _asks(kind: String, what: StringName, args: Array) -> Variant:
	var s := own_of(kind)
	return s.callv(what, args) if s != null and s.get_script_method_list().any(func(f: Dictionary) -> bool: return StringName(f.name) == what) else null


static var planted_first := false       # (test: the first kind of the list wins every tie, goes its first way first, and has no second)


## Each place its moment: the kind its country has met least, ties by the country's own order, and behind it the other kinds its ground allows
## (`also`), for whether there is room for one is known only when the plan is drawn. Every one has a way of its own, those dealt first first.
static func choose(open: Array) -> void:
	var ks := kinds()
	if open.is_empty() or ks.is_empty():
		return
	var own := 0 if planted_first else absi(hash([int((open[0] as Dictionary).get("seed", 0)), "moments"]))
	var order := ks.duplicate()
	if not planted_first:
		order.sort_custom(func(a: String, b: String) -> bool: return hash([own, a]) < hash([own, b]))
	var n := {}
	var later: Array = []                    # [rec, kind]
	for rec: Dictionary in open:
		if String(SiteDungeonPlanner.head(rec).size) == SiteSize.DEN:
			continue
		var k := SiteDungeonRoster.kind_of(rec)
		var can := order.filter(func(m: String) -> bool: return (rules(m).get("kinds", []) as Array).has(k))
		if can.is_empty():
			continue
		var best: String = can[0]
		for m: String in can:
			if int(n.get(m, 0)) < int(n.get(best, 0)):
				best = m
		rec["moment"] = {kind = best, play = own % 3 + int(n.get(best, 0))}
		n[best] = int(n.get(best, 0)) + 1
		for m: String in can:
			if m != best and not planted_first:
				later.append([rec, m])
	for l: Array in later:
		((l[0] as Dictionary).moment.get_or_add("also", []) as Array).append({kind = l[1], play = own % 3 + int(n.get(l[1], 0))})
		n[l[1]] = int(n.get(l[1], 0)) + 1


static func deal(plan: Dictionary, rec: Dictionary) -> void:
	var m: Dictionary = rec.get("moment", {})
	if m.is_empty() or planted_none or String(plan.get("preset", "")) != "":
		return
	for x: Dictionary in [m] + (m.get("also", []) as Array):
		var out := _dealt(plan, String(x.kind), int(x.play))
		if not out.is_empty():
			plan["moment"] = out
			return


static func _dealt(plan: Dictionary, kind: String, play: int) -> Dictionary:
	match kind:
		"graves":
			return _graves(plan, play)
		"gallery":
			return _gallery(plan, play)
		"water":
			return _water(plan, play)
	var v: Variant = _asks(kind, &"deal", [plan, play])
	return v if v is Dictionary else {}


static func of(plan: Dictionary) -> Dictionary:
	return plan.get("moment", {}) as Dictionary


static func tag(kind: String, how: String) -> String:
	return "moment:%s:%s" % [kind, how]


static func stands(save: SiteDungeonSave, site_id: String, plan: Dictionary, how: String) -> bool:
	return save != null and SitePostsSave.has(save, site_id, tag(String(of(plan).get("kind", "")), how))


# ------------------------------------------------------------------ where

## The rooms from the way into a level to `room`, by doors he need not find: [] when there is no such way on the level itself.
static func way_to(plan: Dictionary, tree: Dictionary, lv: int, room: String) -> Array[String]:
	var out: Array[String] = [room]
	var at := room
	var entry := String((plan.levels[lv] as Dictionary).entry)
	while at != entry:
		var from := String(tree.get(at, ""))
		if from == "" or SiteMission._lvl(from) != lv:
			return []
		var e := SitePosts.edge_of(plan, from, at)
		if e.is_empty() or String(e.kind) in ["secret", "oneway", "walled"]:
			return []
		out.push_front(from)
		at = from
	return out


static func _graves(plan: Dictionary, play: int) -> Dictionary:
	var R := rules("graves")
	var plays: Array = R.plays
	var P: Dictionary = plays[play % plays.size()]
	var busy := {String(((plan.mission as Dictionary).get("boss", {}) as Dictionary).get("room", "")): true}
	var posts := SitePosts.of(plan)
	for x: Dictionary in (posts.price as Array) + (posts.rests as Array) + (posts.held as Array):
		busy[String(x.room)] = true
	for s: Dictionary in (plan.mission as Dictionary).get("set_pieces", []):
		busy[String(s.room)] = true
	var spine: Array = (plan.mission as Dictionary).get("spine", [])
	var tree := SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
	var best: Array[String] = []
	var bs := -INF
	for lv: int in (plan.levels as Array).size():
		var L: Dictionary = plan.levels[lv]
		var ids: Array = (L.rooms as Dictionary).keys()
		ids.sort()
		for id: String in ids:
			if busy.has(id) or id in [String(L.entry), String(L.exit_down)] or String((L.rooms[id] as Dictionary).role) in ["secret", "lever", "key"] or SitePosts._is_stairwell(L.rooms[id]):
				continue
			var way := way_to(plan, tree, lv, id)
			if way.size() < 3:
				continue
			var s := minf(way.size(), 5.0) * 2.0 + (0.0 if spine.has(id) else 3.0) + (2.0 if String((L.rooms[id] as Dictionary).role) == "reward" else 0.0) \
				+ minf(float(SiteMission._area(L.rooms[id])) / 20000.0, 2.0) + float(lv)
			if s > bs:
				bs = s
				best = way
	if best.is_empty():
		return {}
	var room: String = best[-1]
	var on_way: Array = best.slice(1, -1).slice(-int(R.rooms_max))
	var tiers: Array = R.count_by_tier
	return {kind = "graves", play = String(P.id), level = SiteMission._lvl(room), room = room, heaps = on_way,
		count = mini(int(tiers[clampi(int(plan.get("tier", 1)), 1, tiers.size()) - 1]), on_way.size() * int(R.a_room)), gift = String(P.gift)}


const RUN := 44                          # voxels of straight level passage that come down
const ENDS := 18                        # and so much of it left standing at either end


static func _gallery(plan: Dictionary, play: int) -> Dictionary:
	var R := rules("gallery")
	var plays: Array = R.plays
	var P: Dictionary = plays[play % plays.size()]
	var tree := SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
	var spine: Array = (plan.mission as Dictionary).get("spine", [])
	var boss := String(((plan.mission as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	var spots: Array = []
	for lv: int in (plan.levels as Array).size():
		var L: Dictionary = plan.levels[lv]
		for e: Dictionary in L.edges:
			if String(e.get("lock", "")) != "" or String(e.kind) in ["secret", "oneway", "walled", "bridge"] or boss in [String(e.a), String(e.b)]:
				continue
			var a := String(e.a)
			var b := String(e.b)
			if String(tree.get(a, "")) == b:
				a = String(e.b)
				b = String(e.a)
			if SitePosts.way_round(L, a, b) == "":
				continue
			var path: Array = e.get("path", [])
			for i: int in path.size() - 1:
				var p: Vector3i = path[i]
				var q: Vector3i = path[i + 1]
				var long := absi(q.x - p.x) + absi(q.z - p.z)
				if p.y != q.y or p.x != q.x and p.z != q.z or long < RUN + ENDS * 2:
					continue
				spots.append([(4.0 if spine.has(a) and spine.has(b) else 0.0) + (2.0 if String(tree.get(b, "")) == a else 0.0) + minf(long, 160.0) / 160.0 + float(lv), {level = lv, edge = String(e.id), a = a, b = b, i = i}])
	if spots.is_empty():
		return {}
	spots.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]) or float(x[0]) == float(y[0]) and "%s%d" % [x[1].edge, x[1].i] < "%s%d" % [y[1].edge, y[1].i])
	var best: Dictionary = spots[0][1]
	return {kind = "gallery", play = String(P.id), level = best.level, edge = best.edge, a = best.a, b = best.b, i = best.i}


const LEDGE := 42                       # voxels: higher than anybody jumps and pulls himself up to (2.6 m)
const AIR := 27                         # over it: a man stands there


static func _water(plan: Dictionary, play: int) -> Dictionary:
	var R := rules("water")
	var plays: Array = R.plays
	var P: Dictionary = plays[play % plays.size()]
	var busy := {String(((plan.mission as Dictionary).get("boss", {}) as Dictionary).get("room", "")): true}
	var posts := SitePosts.of(plan)
	for x: Dictionary in (posts.price as Array) + (posts.rests as Array) + (posts.held as Array):
		busy[String(x.room)] = true
	var tree := SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
	var spots: Array = []
	for lv: int in (plan.levels as Array).size():
		var L: Dictionary = plan.levels[lv]
		for id: String in L.rooms:
			var r: Dictionary = L.rooms[id]
			if busy.has(id) or id in [String(L.entry), String(L.exit_down)] or String(r.role) in ["secret", "lever", "key"] or SitePosts._is_stairwell(r) or way_to(plan, tree, lv, id).is_empty():
				continue
			var high := (r.hi as Vector3i).y - (r.lo as Vector3i).y
			if high < (LEDGE + AIR if String(P.id) != "low" else 50):
				continue
			spots.append([(3.0 if String(r.role) in ["set_piece", "reward"] else 0.0) + minf(float(SiteMission._area(r)) / 20000.0, 2.0) + float(lv) * 0.5, id])
	if spots.is_empty():
		return {}
	spots.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]) or float(x[0]) == float(y[0]) and String(x[1]) < String(y[1]))
	var room := String(spots[0][1])
	return {kind = "water", play = String(P.id), level = SiteMission._lvl(room), room = room, gift = String(P.gift)}


## A wall of the room where a ledge 48 long and 22 deep has its place, clear of doors and things: [lo, hi) cells; [] when it has none.
static func ledge_box(m: Dictionary, C: Dictionary) -> Array:
	var r: Dictionary = (C.rooms as Dictionary)[String(m.room)]
	var o: Vector3i = C.origin
	var lo: Vector3i = (r.lo as Vector3i) - o
	var hi: Vector3i = (r.hi as Vector3i) - o
	var fy: int = int(r.floor_y) - o.y
	var has := {}
	for c: Vector3i in (C.cells as Dictionary).get(String(m.room), []) as Array:
		if absi(c.y - fy) <= 2:
			has[Vector2i(c.x, c.z)] = true
	var doors: Array[Vector3] = []
	for e: Dictionary in (C.plan.levels[int(m.level)] as Dictionary).edges:
		if String(m.room) in [String(e.a), String(e.b)] and not (e.get("path", []) as Array).is_empty():
			doors.append(Vector3(((e.path[0] if String(e.a) == String(m.room) else e.path[-1]) as Vector3i) - o))
	var best: Array = []
	var bs := -INF
	for side: int in 4:
		var on_x := side < 2                # along the x walls or the z walls
		var long := (hi.x - lo.x) if on_x else (hi.z - lo.z)
		for at: int in range(6, long - 54, 8):
			var a: Vector3i
			if on_x:
				a = Vector3i(lo.x + at, fy, lo.z if side == 0 else hi.z - 22)
			else:
				a = Vector3i(lo.x if side == 2 else hi.x - 22, fy, lo.z + at)
			var b := a + (Vector3i(48, LEDGE, 22) if on_x else Vector3i(22, LEDGE, 48))
			var box := AABB(Vector3(a), Vector3(b - a))
			if doors.any(func(d: Vector3) -> bool: return box.grow(30.0).has_point(Vector3(d.x, fy + 2, d.z))) or (C.avoid as Array[Vector3]).any(func(d: Vector3) -> bool: return box.grow(14.0).has_point(Vector3(d.x, fy + 2, d.z))):
				continue
			# floor along its whole foot, and deep water beside it to swim in
			var foot := 0
			for k: int in range(4, 48, 8):
				for off: int in [8, 20]:
					var q := Vector2i(a.x + k, (b.z + off) if side == 0 else (a.z - off)) if on_x else Vector2i((b.x + off) if side == 2 else (a.x - off), a.z + k)
					foot += int(has.has(q))
			var far := 60.0
			for d: Vector3 in doors:
				far = minf(far, box.get_center().distance_to(d) * 0.25)
			if foot >= 10 and foot + far > bs:
				bs = foot + far
				best = [a, b]
	return best


static func _lay_water(m: Dictionary, C: Dictionary, out: Dictionary) -> void:
	var o: Vector3i = C.origin
	var room := String(m.room)
	var r: Dictionary = (C.rooms as Dictionary)[room]
	var fy: int = int(r.floor_y) - o.y
	var rows: Array = (out.rows as Array).duplicate()
	var fed := Vector3.INF                   # what he comes for
	if String(m.play) != "low":
		var b := ledge_box(m, C)
		if b.is_empty():
			return
		out["ledge"] = b
		fed = (Vector3(b[0] as Vector3i) + Vector3(b[1] as Vector3i)) * 0.5
		fed.y = fy + LEDGE
		for k: int in 3:                     # nothing else stands in it, or at its foot
			(C.avoid as Array[Vector3]).append(Vector3(b[0]).lerp(Vector3(b[1]), 0.15 + 0.35 * k) * Vector3(1, 0, 1) + Vector3(0, fy, 0))
		out.points["gift"] = {kind = "gift", cell = Vector3i(fed) + o, room = room}
	else:
		var g := _open_floor(C, room, 20.0)
		if g == SitePostsLive.NOWHERE:
			g = SitePostsLive._spot(C, room, SitePostsLive._mid(C, room))
		if g == SitePostsLive.NOWHERE:
			return
		(C.avoid as Array[Vector3]).append(Vector3(g))
		fed = Vector3(g)
		out.points["gift"] = {kind = "gift", cell = g + o, room = room}
		for i: int in int(rules("water").bones):
			var c := _aside(C, room)
			if c != SitePostsLive.NOWHERE:
				var key := HEAPS % int(m.level)
				rows.append({id = "%s#%d" % [key, i], pack_key = key, species = "skeleton", role = "moment", boss = false, room_id = room, cell = c, yaw = SitePostsLive._yaw(Vector3(c), fed)})
				(out.heaps as Array).append("site_%s#%d" % [key, i])
	var w := SitePostsLive._spot(C, room, SitePostsLive._far_end(C, room, fed), fed, 30.0)
	if w == SitePostsLive.NOWHERE:
		w = SitePostsLive._spot(C, room, SitePostsLive._mid(C, room))
	var s := _aside(C, room) if String(m.play) != "low" else SitePostsLive._spot(C, room, SitePostsLive._mid(C, room))      # (a mark on the wall, a man against it)
	if w == SitePostsLive.NOWHERE or s == SitePostsLive.NOWHERE:
		(out.points as Dictionary).clear()
		out.heaps = []
		out.erase("ledge")
		return
	out.points["works"] = {kind = "works", cell = w + o, room = room}
	out.points["sign"] = {kind = "sign", cell = s + o, room = room}
	out["pool"] = [Vector3((r.lo as Vector3i) - o) * Vector3(1, 0, 1) + Vector3(0, fy, 0), Vector3((r.hi as Vector3i) - o)]
	out.rows = rows


## The box of passage that comes down: {lo, hi} (cells, hi exclusive, floor to roof), `along` (from `a` to `b`), mid. {} when something else lies there.
static func gallery_box(plan: Dictionary, m: Dictionary, C: Dictionary) -> Dictionary:
	var e: Dictionary = {}
	for x: Dictionary in (plan.levels[int(m.level)] as Dictionary).edges:
		if String(x.id) == String(m.edge):
			e = x
	if e.is_empty():
		return {}
	var path: Array = e.path
	var o: Vector3i = C.origin
	var p: Vector3i = (path[int(m.i)] as Vector3i) - o
	var q: Vector3i = (path[int(m.i) + 1] as Vector3i) - o
	var dir := (q - p).sign()
	var long := absi(q.x - p.x) + absi(q.z - p.z)
	var half: int = int(e.get("w", 52)) / 2 + 4
	var side := Vector3i(absi(dir.z), 0, absi(dir.x))
	var free: int = (long - RUN) / 2 - ENDS
	for s: int in [0, 1, -1, 2, -2, 3, -3]:
		if absi(s) * 16 > free:
			continue
		var mid := p + dir * (long / 2 + s * 16)
		var lo := mid - Vector3i(absi(dir.x), 0, absi(dir.z)) * (RUN / 2) - side * half
		var hi := mid + Vector3i(absi(dir.x), 0, absi(dir.z)) * (RUN / 2) + side * half + Vector3i(1, int(e.get("h", 52)) + 2, 1)
		var far := Vector3(lo) - Vector3.ONE * 10.0
		if (C.avoid as Array[Vector3]).any(func(a: Vector3) -> bool: return AABB(far, Vector3(hi - lo) + Vector3.ONE * 20.0).has_point(a)):
			continue
		var on := Vector3(dir) * (1.0 if String(e.a) == String(m.a) else -1.0)
		return {lo = lo, hi = hi, mid = mid, along = on, w = int(e.get("w", 52)), h = int(e.get("h", 52))}
	return {}


static func _lay_gallery(m: Dictionary, C: Dictionary, out: Dictionary) -> void:
	var b := gallery_box(C.plan, m, C)
	if b.is_empty():
		return
	out["box"] = b
	var o: Vector3i = C.origin
	var side := Vector3((b.along as Vector3).z, 0.0, (b.along as Vector3).x)
	var before := Vector3(b.mid as Vector3i) - (b.along as Vector3) * (RUN / 2.0 + 10.0) + side * (int(b.w) / 2.0 - 12.0)
	out.points["sign"] = {kind = "sign", cell = Vector3i(before) + o, room = ""}
	if String(m.play) == "strike":
		out.points["wedge"] = {kind = "wedge", cell = Vector3i(Vector3(b.mid as Vector3i) + (b.along as Vector3) * (RUN / 2.0 + 10.0) - side * (int(b.w) / 2.0 - 12.0)) + o, room = ""}


static func play_of(m: Dictionary) -> Dictionary:
	for p: Dictionary in rules(String(m.kind)).get("plays", []):
		if String(p.id) == String(m.play):
			return p
	return {}


# ------------------------------------------------------------------ on a built level

## {points: {id: {kind, cell, room}}, rows, heaps: [body ids], robber}
static func lay(plan: Dictionary, level: int, built: Dictionary, cells: Dictionary, rows: Array, posts: Dictionary) -> Dictionary:
	var out := {points = {}, rows = rows, heaps = [], robber = ""}
	var m := of(plan)
	if m.is_empty() or int(m.level) != level or cells.is_empty():
		return out
	var C := SitePostsLive.ground(plan, level, built, cells)
	C["plan"] = plan
	for p: Dictionary in (posts.get("points", {}) as Dictionary).values():
		(C.avoid as Array[Vector3]).append(Vector3((p.cell as Vector3i) - (C.origin as Vector3i)))
	match String(m.kind):
		"graves":
			_lay_graves(m, C, out)
		"gallery":
			_lay_gallery(m, C, out)
		"water":
			_lay_water(m, C, out)
		_:
			_asks(String(m.kind), &"lay", [m, C, out])
	return out


## Open floor of `room` farthest from its doors and things, a grave's room on every side; NOWHERE when it has none.
static func _open_floor(C: Dictionary, room: String, apart: float) -> Vector3i:
	var pool: Array = (C.cells as Dictionary).get(room, [])
	var has := {}
	for c: Vector3i in pool:
		has[Vector2i(c.x, c.z)] = true
	var mid := SitePostsLive._mid(C, room)
	var got := SitePostsLive.NOWHERE
	var bd := INF
	for c: Vector3i in pool:
		var v := Vector3(c)
		var d := v.distance_squared_to(mid)
		if d >= bd or (C.avoid as Array[Vector3]).any(func(a: Vector3) -> bool: return a.distance_to(v) < apart):
			continue
		var clear := true
		for i: int in 8:
			var q := Vector2(c.x, c.z) + Vector2.from_angle(TAU * i / 8.0) * AROUND
			if not has.has(Vector2i(q.round())):
				clear = false
				break
		if clear:
			bd = d
			got = c
	return got


static func _lay_graves(m: Dictionary, C: Dictionary, out: Dictionary) -> void:
	var R := rules("graves")
	var P := play_of(m)
	var lv := int(m.level)
	var room := String(m.room)
	var free := true
	var g := SitePostsLive.NOWHERE
	for apart: float in [34.0, 24.0, 16.0]:
		g = _open_floor(C, room, apart)
		if g != SitePostsLive.NOWHERE:
			break
	if g == SitePostsLive.NOWHERE:
		g = SitePostsLive._spot(C, room, SitePostsLive._mid(C, room))
		free = false
	if g == SitePostsLive.NOWHERE:
		return
	(C.avoid as Array[Vector3]).append(Vector3(g))
	out.points["gift"] = {kind = "gift", cell = g + (C.origin as Vector3i), room = room, free = free}
	var rows: Array = (out.rows as Array).duplicate()
	var key := HEAPS % lv
	for i: int in int(m.count):
		var in_room := String((m.heaps as Array)[i % (m.heaps as Array).size()])
		var c := _aside(C, in_room)
		if c == SitePostsLive.NOWHERE:
			continue
		rows.append({id = "%s#%d" % [key, i], pack_key = key, species = String(R.species), role = "moment", boss = false, room_id = in_room, cell = c,
			yaw = SitePostsLive._yaw(Vector3(c), Vector3(g))})
		(out.heaps as Array).append("site_%s#%d" % [key, i])
	if (out.heaps as Array).is_empty():
		(out.points as Dictionary).clear()
		return
	var sign_at := SitePostsLive.NOWHERE
	match String(P.sign):
		"robber":                               # he had got as far as the last room before the grave
			var r_room := String((m.heaps as Array)[-1])
			sign_at = _aside(C, r_room)
			if sign_at != SitePostsLive.NOWHERE:
				var rk := ROBBER % lv
				rows.append({id = rk + "#0", pack_key = rk, species = String(R.robber), role = "moment", boss = false, room_id = r_room, cell = sign_at, yaw = SitePostsLive._yaw(Vector3(g), Vector3(sign_at))})
				out.robber = "site_%s#0" % rk
		"empty":
			sign_at = _open_floor(C, room, 40.0)
			if sign_at == SitePostsLive.NOWHERE:
				sign_at = SitePostsLive._spot(C, room, SitePostsLive._far_end(C, room, Vector3(g)))
		"words":
			var from := Vector3(g).direction_to(SitePostsLive._mid(C, String((m.heaps as Array)[-1]))) * Vector3(1, 0, 1)
			sign_at = SitePostsLive._spot(C, room, Vector3(g) + from.normalized() * 30.0, Vector3(g), 20.0)
	if sign_at != SitePostsLive.NOWHERE:
		out.points["sign"] = {kind = "sign", cell = sign_at + (C.origin as Vector3i), room = room, shows = String(P.sign)}
	out.rows = rows


## A cell at the side of `room`, clear of all its things, and of those laid aside before.
static func _aside(C: Dictionary, room: String) -> Vector3i:
	var avoid: Array[Vector3] = C.avoid
	var mid := SitePostsLive._mid(C, room)
	var got := SitePostsLive.NOWHERE
	var bs := -INF
	for c: Vector3i in (C.cells as Dictionary).get(room, []) as Array:
		var v := Vector3(c)
		if v.distance_to(C.mouth as Vector3) < SitePostsLive.MOUTH_CLEAR:
			continue
		var near := 48.0
		for a: Vector3 in avoid:
			near = minf(near, a.distance_to(v))
		var s := near + minf(v.distance_to(mid), 60.0) * 0.25
		if near >= 14.0 and s > bs:
			bs = s
			got = c
	if got != SitePostsLive.NOWHERE:
		avoid.append(Vector3(got))
	return got


# ------------------------------------------------------------------ kept

static func _no(why: String) -> Dictionary:
	return {ok = false, first = false, events = [], why = why}


static func gift_name(plan: Dictionary) -> String:
	return String(SiteLootCatalog.get_default().find_row("unique", String(of(plan).get("gift", ""))).get("name", ""))


## The gift of this place as `slot` has it in his pack; null when he has not.
static func gift_of(session: Object, slot: int, site_id: String, plan: Dictionary) -> ItemModel:
	var led := SiteLoot.ledger_of(session, slot)
	if led == null:
		return null
	for it: ItemModel in led.list_items(slot):
		var mt := SiteLootGrant.meta(it)
		if String(mt.get("id", "")) == String(of(plan).get("gift", "-")) and String(mt.get("site", "")) == site_id:
			return it
	return null


static func apply(session: Object, save: SiteDungeonSave, slot: int, site_id: String, parts: PackedStringArray, plan: Dictionary, near: Dictionary) -> Dictionary:
	var m := of(plan)
	if parts.size() != 3 or m.is_empty() or String(m.kind) != parts[1]:
		return _no("no_such_moment")
	var out := {ok = true, first = true, events = ["moment"], post = {}}
	var taken := tag(parts[1], "taken")
	if SitePostsSave.has(save, site_id, tag(parts[1], parts[2])):
		return {ok = true, first = false, events = []}
	match "%s:%s" % [parts[1], parts[2]]:
		"water:taken", "graves:taken":
			var led := SiteLoot.ledger_of(session, slot)
			if led == null:
				return _no("no_pack")
			var r: Dictionary = led.submit_command(slot, "add_site_find", {site_id = site_id, place = String(near.get("name", site_id)), finds = [{cls = "unique", id = String(m.gift)}], cp = 0, goods = []})
			if not bool(r.get("ok", false)):
				return _no("no_pack")
			out.post = {thing = String((r.names as Array)[0]), item_id = int((r.item_ids as Array)[0])}
			_drop(save, site_id, tag("graves", "back"))
		"graves:back":
			var it := gift_of(session, slot, site_id, plan)
			if it == null or not SitePostsSave.has(save, site_id, taken):
				return _no("nothing_to_lay_back")
			SiteLoot.ledger_of(session, slot).remove_item(slot, it.item_id)
			out.post = {thing = it.display_name}
			_drop(save, site_id, taken)
		"gallery:down", "water:turned":
			pass
		"water:back":                        # (the wheel turned home again)
			_drop(save, site_id, tag("water", "turned"))
			return out
		_:
			var v: Variant = _asks(parts[1], &"apply", [session, slot, site_id, plan, parts[2], func(how: String) -> bool: return stands(save, site_id, plan, how)])
			if not v is Dictionary:
				return _no("no_such_moment")
			if not bool((v as Dictionary).get("ok", false)):
				return _no(String((v as Dictionary).get("why", "not_now")))
			out.post = (v as Dictionary).get("post", {})
			for how: String in (v as Dictionary).get("undoes", []):
				_drop(save, site_id, tag(parts[1], how))
			if bool((v as Dictionary).get("passes", false)):
				return out
	SitePostsSave._add(save, site_id, tag(parts[1], parts[2]))
	return out


static func _drop(save: SiteDungeonSave, site_id: String, t: String) -> void:
	var st := save._site(site_id)
	(st.get(SitePostsSave.SET, []) as Array).erase(t)


# ------------------------------------------------------------------ in the town

## {key, site_id, text}: one place near `town` where he did something they know of and nobody has said so yet (`told`: a key -> bool); {} for none.
static func town_word(save: SiteDungeonSave, roster: Dictionary, town: String, told: Callable) -> Dictionary:
	if town == "":
		return {}
	var plans: Dictionary = roster.get("plans_by_site_id", {})
	var nears: Dictionary = roster.get("near_by_site_id", {})
	var ids := plans.keys()
	ids.sort()
	for id: String in ids:
		var plan: Dictionary = plans[id]
		if of(plan).is_empty() or String((nears.get(id, {}) as Dictionary).get("name", "")) != town:
			continue
		for how: Array in rules(String(of(plan).kind)).get("town", [["taken", "kept"], ["back", "back"], ["down", "down"]]):
			var key := "moment|%s|%s" % [id, how[1]]
			if not stands(save, id, plan, how[0]) or bool(told.call(key)):
				continue
			var v: Variant = ((ThemeData.cached_json(WORDS) as Dictionary).get(String(of(plan).kind), {}) as Dictionary).get("town", {})
			var pool: Array = (v as Dictionary).get(how[1], [])
			if not pool.is_empty():
				return {key = key, site_id = id, text = String(pool[RealmRng.hash_string(id) % pool.size()]).replace("{gift}", gift_name(plan)).replace("{site}", SiteDungeonStory.name(plan, nears.get(id, {})))}
	return {}
