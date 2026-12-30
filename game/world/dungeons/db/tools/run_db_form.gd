extends SceneTree
## Is a dungeon a formula? (INBOX_DB, 29 December 2026.) One line of numbers for each generated place, off the rules the game itself
## goes by: who stands where (SiteDungeonOccupants, SitePostsLive), who notices him and from where (DungeonBestiary's own senses,
## asked every half metre of his way), how he has to walk, how far each clue lies from its riddle, which rooms are alike.
##   godot --headless --path game --script res://world/dungeons/db/tools/run_db_form.gd -- [--kinds=crypt,mine] [--tiers=1,3,5] \
##     [--seeds=3] [--shard=0/3] [--out=<.jsonl>] [--plans=1 (nothing built: no senses)]
## The table is made of the lines by db/tools/form_table.py. What it does not know: he meets each foe where it first stands (nobody has
## been drawn off by a fight), and every door is open.

const STEP_M := 0.75
const S := 1.0 / 16.0
const LINK_M := 8.0               # a stair or a shaft, as so much of a way

var _hero: RigActor
var _md: MonsterData


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(name: String, def := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return def


func _run() -> void:
	var kinds: Array = Array(_arg("kinds").split(",", false)) if _arg("kinds") != "" else (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	kinds.sort()
	var shard := _arg("shard", "0/1").split("/")
	var knobs := DungeonRoster.resolve_knobs({})
	var f := FileAccess.open(_arg("out"), FileAccess.WRITE) if _arg("out") != "" else null
	_hero = RigActor.new()
	root.add_child(_hero)
	_hero.process_mode = Node.PROCESS_MODE_DISABLED
	var i := -1
	for kind: String in kinds:
		for tier: String in _arg("tiers", "1,3,5").split(",", false):
			for s in int(_arg("seeds", "3")):
				i += 1
				if i % int(shard[1]) != int(shard[0]):
					continue
				if i / int(shard[1]) < int(_arg("from", "0")):      # a run cut short goes on after so many lines
					continue
				var t := Time.get_ticks_msec()
				var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "form", seed = 9100 + 613 * s + 7 * int(tier), kind = kind,
					tier = int(tier), biome = "mixed_forest"}), knobs)
				if _arg("senses") == "1":            # how they would notice him with the senses of SiteSense
					plan["senses"] = 1
				var row := {kind = kind, tier = int(tier), seed = s, size = String(plan.size), levels = (plan.levels as Array).size()}
				row.merge(rooms_of(plan))
				row.merge(ways_of(plan))
				row.merge(clues_of(plan))
				if _arg("plans") != "1":
					row.merge(_met(plan))
				row["ms"] = Time.get_ticks_msec() - t
				var js := JSON.stringify(row)
				print("FORM ", js)
				if f != null:
					f.store_line(js)
					f.flush()
	quit(0)


# ------------------------------------------------------------------ the rooms, by the plan

## {rooms, alike (rooms with another of their outline, breadth within a metre and height within half a metre in the place), shapes, heights}
static func rooms_of(plan: Dictionary) -> Dictionary:
	var seen := {}
	var shapes := {}
	var heights := {}
	var n := 0
	for L: Dictionary in plan.levels:
		for r: Dictionary in (L.rooms as Dictionary).values():
			var d := (r.hi as Vector3i) - (r.lo as Vector3i)
			var key := "%s|%d|%d|%d" % [r.shape, roundi(maxi(d.x, d.z) / 16.0), roundi(mini(d.x, d.z) / 16.0), roundi(d.y / 8.0)]
			seen[key] = int(seen.get(key, 0)) + 1
			shapes[String(r.shape)] = int(shapes.get(String(r.shape), 0)) + 1
			heights[roundi(d.y / 8.0)] = true
			n += 1
	var alike := 0
	for k: String in seen:
		alike += int(seen[k]) if int(seen[k]) > 1 else 0
	return {rooms = n, alike = alike, shapes = shapes, heights = heights.size(), most_shape = float(shapes.values().max()) / maxf(n, 1.0)}


# ------------------------------------------------------------------ the ways, by the plan

## room -> [[room, metres, lock, edge kind]]
static func ways(plan: Dictionary) -> Dictionary:
	var G := {}
	for L: Dictionary in plan.levels:
		for id: String in L.rooms:
			G[id] = []
		for e: Dictionary in L.edges:
			var kind := String(e.kind)
			if kind == "secret" or kind == "walled":
				continue
			var mid := func(id: String) -> Vector3: return (Vector3(L.rooms[id].lo as Vector3i) + Vector3(L.rooms[id].hi as Vector3i)) * 0.5 * Vector3(1, 0, 1)
			var pts: Array = [mid.call(String(e.a))]
			for p: Variant in e.get("path", []):
				pts.append(Vector3(p as Vector3i) * Vector3(1, 0, 1))
			pts.append(mid.call(String(e.b)))
			var m := 0.0
			for i in range(1, pts.size()):
				m += (pts[i] as Vector3).distance_to(pts[i - 1] as Vector3) * S
			if kind != "oneway" or String(e.get("from", e.a)) == String(e.a):
				(G[String(e.a)] as Array).append([String(e.b), m, String(e.get("lock", "")), kind])
			if kind != "oneway" or String(e.get("from", e.a)) == String(e.b):
				(G[String(e.b)] as Array).append([String(e.a), m, String(e.get("lock", "")), kind])
	for k: Dictionary in plan.links:
		if String(k.from_room) == "" or String(k.to_room) == "" or bool(k.get("shortcut", false)):
			continue
		(G[String(k.from_room)] as Array).append([String(k.to_room), LINK_M, "", "link"])
		(G[String(k.to_room)] as Array).append([String(k.from_room), LINK_M, "", "link"])
	return G


## {dist {room: metres}, prev} from `a`, through locks he has the key of (`all`: through every one).
static func flood(G: Dictionary, a: String, have: Dictionary, all := false) -> Dictionary:
	var dist := {a: 0.0}
	var prev := {}
	var open: Array = [a]
	while not open.is_empty():
		var bi := 0
		for i in open.size():
			if float(dist[open[i]]) < float(dist[open[bi]]):
				bi = i
		var at := String(open.pop_at(bi))
		for w: Array in G.get(at, []):
			if String(w[2]) != "" and not all and not have.has(String(w[2])):
				continue
			var d := float(dist[at]) + float(w[1])
			if d < float(dist.get(w[0], INF)):
				dist[w[0]] = d
				prev[w[0]] = at
				if not open.has(w[0]):
					open.append(w[0])
	return {dist = dist, prev = prev}


## The rooms he goes through, one after another, to do all of `wants` ([room, needs: rooms that must be seen first]) and come to the boss: nearest first.
static func route(plan: Dictionary, wants: Array) -> Array:
	var G := ways(plan)
	var boss := String(plan.mission.boss.room)
	var at := String(plan.levels[0].entry)
	var way: Array = [at]
	var seen := {at: true}
	var have := {}
	var left := wants.duplicate()
	var guard := 0
	while guard < 400:
		guard += 1
		for lk: Dictionary in plan.mission.locks:
			if seen.has(String(lk.key_room)):
				have[String(lk.id)] = true
		left = left.filter(func(w: Array) -> bool: return not (seen.has(w[0]) and at == String(w[0]) and (w[1] as Array).all(func(n: String) -> bool: return seen.has(n))))
		var F := flood(G, at, have)
		var goal := ""
		var gd := INF
		for w: Array in left:
			if (w[1] as Array).all(func(n: String) -> bool: return seen.has(n)) and float((F.dist as Dictionary).get(w[0], INF)) < gd:
				goal = String(w[0])
				gd = float(F.dist[w[0]])
		for lk: Dictionary in plan.mission.locks:                # a key for a lock he has to pass, when nothing nearer is to be done
			if not have.has(String(lk.id)) and float((F.dist as Dictionary).get(String(lk.key_room), INF)) < gd and (goal != "" or not (F.dist as Dictionary).has(boss)):
				goal = String(lk.key_room)
				gd = float(F.dist[goal])
		if goal == "":
			goal = boss if (F.dist as Dictionary).has(boss) else ""
		if goal == "" or goal == at:
			break
		var leg: Array = []
		var k := goal
		while k != at:
			leg.push_front(k)
			k = String(F.prev[k])
		for r: String in leg:
			way.append(r)
			seen[r] = true
		at = goal
		if goal == boss and left.is_empty():
			break
	return way


static func _again(way: Array) -> Dictionary:
	var n := {}
	for r: String in way:
		n[r] = int(n.get(r, 0)) + 1
	return {steps = way.size(), rooms = n.size(), twice = n.values().filter(func(x: int) -> bool: return x > 1).size(), most = n.values().max()}


## What he walks: `need` the keys and the lord alone, `whole` every riddle (its clues read first) and prize as well.
static func ways_of(plan: Dictionary) -> Dictionary:
	return {need = _again(route(plan, [])), whole = _again(route(plan, _wants(plan)))}


static func _wants(plan: Dictionary) -> Array:
	var out: Array = []
	var hidden := {}
	for s: Dictionary in plan.mission.get("secrets", []):
		hidden[String(s.room)] = true
	for pz: Dictionary in SitePuzzles.generate(plan).puzzles:
		var first := {}
		for c: Dictionary in pz.clues:
			if String(c.room) != String(pz.room) and not hidden.has(String(c.room)):
				first[String(c.room)] = true
				out.append([String(c.room), []])
		out.append([String(pz.room), first.keys()])
	for rw: Dictionary in plan.mission.get("rewards", []):
		if not hidden.has(String(rw.room)) and not bool(rw.get("boss", false)):
			out.append([String(rw.room), []])
	return out.filter(func(w: Array) -> bool: return not hidden.has(String(w[0])))


## Each riddle: what it asks to be told, and how far from the thing itself that stands: riddles [[family, clues, of them elsewhere, metres of the
## farthest, rooms, levels, can it be done without having read them]], keys [[metres, rooms, levels]] from each lock to its key.
static func clues_of(plan: Dictionary) -> Dictionary:
	var G := ways(plan)
	var TH := SitePuzzles.theme()
	var riddles: Array = []
	for pz: Dictionary in SitePuzzles.generate(plan).puzzles:
		var F := flood(G, String(pz.room), {}, true)
		var far := 0
		var m := 0.0
		var hops := 0
		var lv := 0
		for c: Dictionary in pz.clues:
			if String(c.room) == String(pz.room):
				continue
			far += 1
			if float((F.dist as Dictionary).get(String(c.room), 0.0)) > m:
				m = float(F.dist[String(c.room)])
				hops = _hops(F, String(c.room))
				lv = absi(int(c.level) - int(pz.level))
		riddles.append([String(pz.family), (pz.clues as Array).size(), far, snappedf(m, 0.1), hops, lv,
			not bool((TH.families[pz.family] as Dictionary).get("far", false)) and String(pz.model) != "lock"])
	var keys: Array = []
	for lk: Dictionary in plan.mission.locks:
		var e := {}
		for x: Dictionary in plan.levels[int(lk.level)].edges:
			if String(x.id) == String(lk.edge):
				e = x
		if e.is_empty() or String(lk.key_room) == "":
			continue
		var F := flood(G, String(e.a), {}, true)
		var F2 := flood(G, String(e.b), {}, true)
		if float((F2.dist as Dictionary).get(lk.key_room, INF)) < float((F.dist as Dictionary).get(lk.key_room, INF)):
			F = F2
		keys.append([snappedf(float((F.dist as Dictionary).get(lk.key_room, 0.0)), 0.1), _hops(F, String(lk.key_room)), absi(int(lk.key_level) - int(lk.level))])
	return {riddles = riddles, keys = keys}


static func _hops(F: Dictionary, to: String) -> int:
	var n := 0
	var k := to
	while (F.prev as Dictionary).has(k):
		k = String(F.prev[k])
		n += 1
	return n


# ------------------------------------------------------------------ who is met, and where he is when they notice him

## foes: [n in each room, the lord's room and hidden ones left out]; stage: {word: rooms}; met: [[share word, metres, opening, species, metres he still was from its room]] a foe, where `share`
## is "in" (he stood in its room), "out" (he did not yet) or "never"; opening: the kind of way between his room and its own, "far" for more than one.
func _met(plan: Dictionary) -> Dictionary:
	var foes: Array = []
	var met: Array = []
	var way := route(plan, _wants(plan))
	var delve := DelveSettings.profile(DelveSettings.default_id()).duplicate()
	delve["players"] = 1
	var boss := String(plan.mission.boss.room)
	var hidden := {}
	for s: Dictionary in plan.mission.get("secrets", []):
		hidden[String(s.room)] = true
	for li in (plan.levels as Array).size():
		var t0 := Time.get_ticks_msec()
		var built := SiteDungeonBuilder.build_level(plan, li)
		SiteLive.site(plan)
		for b: Dictionary in built.get("blockers", []):
			ValleySiteDungeons.clear_blocker(built, String(b.id))
		var t1 := Time.get_ticks_msec()
		var reach: Dictionary = SiteDungeonWalk.lint(built, plan, li, {keep_reach = true}).get("reach", {})
		var t2 := Time.get_ticks_msec()
		var occ := SiteDungeonOccupants.plan(DelveNumbers.packs_for(plan, delve, 1), li, built, reach)
		var posts := SitePostsLive.lay(plan, li, built, reach, occ.get("occupants", []), delve)
		var rows: Array = (posts.rows as Array).filter(func(r: Dictionary) -> bool: return String(r.get("role", "")) != "watch")
		var tb := Time.get_ticks_msec()
		var by := {}
		for id: String in plan.levels[li].rooms:
			by[id] = 0
		for r: Dictionary in rows:
			by[String(r.room_id)] = int(by.get(String(r.room_id), 0)) + 1
		for id: String in by:
			if id != boss and not hidden.has(id):
				foes.append(by[id])
		if rows.is_empty():
			continue
		var fr := ValleySiteDungeons.field_roster(rows, [])
		var best := DungeonBestiary.new()
		root.add_child(best)
		var sd := (int(plan.seed) * 31 + li) & 0x7fffffff
		var pre := DungeonBestiary.plan_data(built, reach, sd, fr.roster)
		var tc := Time.get_ticks_msec()
		pre["layout"] = ValleySiteDungeons.layout_of(rows, [], pre["monster_data"])
		best.pre_planned = pre
		best.delve = delve
		best.setup(built, reach, sd, Vector3.ZERO, Vector3.ZERO, false, fr.roster)
		SceneParts.seat(best, plan, built)
		_as_they_lie(best, posts)
		var t3 := Time.get_ticks_msec()
		met.append_array(_walk(best, plan, li, built, way))
		if _arg("time") == "1":
			print("TIME level %d: build %d, floor %d, stands %d, ways %d, set up %d, walk %d ms" % [li, t1 - t0, t2 - t1, tb - t2, tc - tb, t3 - tc, Time.get_ticks_msec() - t3])
		root.remove_child(best)
		best.free()
	return {foes = foes, met = met}


## Sleepers and holders, as SitePostsLive._man leaves them.
func _as_they_lie(best: DungeonBestiary, posts: Dictionary) -> void:
	for s: Dictionary in posts.get("sleepers", []):
		var r := best.find(String(s.id))
		if not r.is_empty():
			r["asleep"] = true
	for h: Dictionary in posts.get("held", []):
		for id: String in h.ids:
			var r := best.find(id)
			if not r.is_empty():
				r["post"] = {bow = bool(h.bow), room = String(h.room)}


func _walk(best: DungeonBestiary, plan: Dictionary, li: int, built: Dictionary, way: Array) -> Array:
	var out: Array = []
	var org: Vector3i = built.get("origin", Vector3i.ZERO)
	var rooms: Dictionary = built.rooms
	var L: Dictionary = plan.levels[li]
	var left: Array = best.occupants.duplicate()
	var prev := ""
	for rid: String in way:
		if not (L.rooms as Dictionary).has(rid):
			prev = ""
			continue
		var to := Vector3((rooms[rid].centre as Vector3i) - org)
		var pts := PackedVector3Array([to])
		if prev != "":
			var from := Vector3((rooms[prev].centre as Vector3i) - org)
			var w := best.paths.way(from, to)
			if not w.is_empty():
				pts = w
		prev = rid
		var last := Vector3.INF
		for i in pts.size():
			var a := pts[maxi(0, i - 1)]
			var n := maxi(1, int(ceil(a.distance_to(pts[i]) * S / STEP_M)))
			for k in range(1, n + 1):
				var c := a.lerp(pts[i], float(k) / float(n))
				if last.is_finite() and c.distance_to(last) * S < STEP_M * 0.5:
					continue
				last = c
				left = _asked(best, L, rooms, org, c, left, out)
	for r: Dictionary in left:
		out.append(["never", 0.0, "", String(r.species)])
	return out


func _asked(best: DungeonBestiary, L: Dictionary, rooms: Dictionary, org: Vector3i, c: Vector3, left: Array, out: Array) -> Array:
	var w := best.cell_to_world(c)
	_hero.global_position = w
	var row := {slot = 0, actor = _hero, gait = "walk"}
	var still: Array = []
	for r: Dictionary in left:
		best.sim_time += 1.0
		best._ways_sought = 0
		var d := w.distance_to(best.cell_to_world(r.cell as Vector3))
		if d > maxf(best.wake_radius(r, row), 0.0) or not best._knows_of(r, row, w):
			still.append(r)
			continue
		_note(best, L, rooms, org, c, r, d, out)
		if r.has("sense"):                                # whoever he calls knows of him too, from where the hero is now
			r["quiet_until"] = -1.0
			SiteSense.alarm(best, r, 0)
	if best.occupants.any(func(o: Dictionary) -> bool: return o.has("sense")):
		for o: Dictionary in still.duplicate():
			if int(o.get("called_slot", -1)) == 0 or o.has("hark"):
				still.erase(o)
				_note(best, L, rooms, org, c, o, w.distance_to(best.cell_to_world(o.cell as Vector3)), out)
	return still


func _note(_best: DungeonBestiary, L: Dictionary, rooms: Dictionary, org: Vector3i, c: Vector3, r: Dictionary, d: float, out: Array) -> void:
	var here := _room_at(rooms, org, c)
	var its := _room_at(rooms, org, r.cell as Vector3)
	if its == "":
		its = String(r.room_id)
	if here == its:
		out.append(["in", snappedf(d, 0.1), "", String(r.species), 0.0])
	else:
		out.append(["out", snappedf(d, 0.1), _between(L, here, its), String(r.species), snappedf(_from_room(rooms, org, its, c), 0.1)])


static func _room_at(rooms: Dictionary, org: Vector3i, c: Vector3) -> String:
	for id: String in rooms:
		var lo := (rooms[id].lo as Vector3i) - org
		var hi := (rooms[id].hi as Vector3i) - org
		if c.x >= lo.x and c.x <= hi.x and c.z >= lo.z and c.z <= hi.z and c.y >= lo.y - 24 and c.y <= hi.y:
			return id
	return ""


## Metres from the wall of room `id`.
static func _from_room(rooms: Dictionary, org: Vector3i, id: String, c: Vector3) -> float:
	if not rooms.has(id):
		return 0.0
	var lo := (rooms[id].lo as Vector3i) - org
	var hi := (rooms[id].hi as Vector3i) - org
	return Vector2(c.x - clampf(c.x, lo.x, hi.x), c.z - clampf(c.z, lo.z, hi.z)).length() * S


static func _between(L: Dictionary, a: String, b: String) -> String:
	for e: Dictionary in L.edges:
		if a == "" and (String(e.a) == b or String(e.b) == b):
			return "a passage"
		if (String(e.a) == a and String(e.b) == b) or (String(e.a) == b and String(e.b) == a):
			return String(e.kind)
	return "far"
