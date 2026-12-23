class_name SitePresetProof
extends RefCounted
## The proofs of a dungeon laid out by hand (docs/cloud/db/HANDMADE.md), used by test_site_presets and tools/preset_check:
## each returns its faults as strings, empty when the dungeon keeps the rule.
##   plan_faults(p)        the plan lint, the judge, the puzzle solver, fair clues, the author's own promises (two puzzles
##                         or more, a secret, a moment, a boss of its own, a relic, a loop back, a view)
##   way_faults(p)         DungeonSpace's sizes on every way, at most one crawl a level, and a loop for every pack (an open
##                         way out of its room and back into it by another), so that it can come from two sides
##   build(p)              every level built (SiteDungeonBuilder)
##   walk_faults / space_faults / view_faults(p, built)
##   play(p, built)        one player from the mouth to the boss and out again with every door shut until it is opened, the
##                         puzzles solved move by move, no secret needed; then every secret opened; then the save there and back
##   alike(a, b)           how much of plan a's shape is plan b's (0..1)
## Pure; no nodes.

const EYE := 26                      # voxels over the floor: a standing hero's eyes


static func plan_for(id: String, seed_v := 4242, biome := "mixed_forest", near := {}) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = "laid_%s" % id, seed = seed_v, biome = biome, tier = 1, near = near})
	rec["preset"] = id
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))


static func plan_faults(p: Dictionary) -> Array:
	var v: Array = []
	v.append_array(SiteDungeonLint.lint(p, SiteDungeonPlanner.rules()).violations)
	v.append_array(SiteJudge.check(p))
	v.append_array(way_faults(p))
	var D := SitePreset.of(p)
	var RU := SiteDungeonPlanner.rules()
	var S := SiteLive.site(p)
	var pz: Dictionary = S.puzzles
	v.append_array(SitePuzzleSolver.check(p, pz).violations)
	if (pz.puzzles as Array).size() < 2 or (pz.puzzles as Array).size() != (D.get("puzzles", []) as Array).size():
		v.append("PUZZLES:%d of %d" % [(pz.puzzles as Array).size(), (D.get("puzzles", []) as Array).size()])
	for z: Dictionary in pz.puzzles:
		var keys: Array = [z.text.name, z.text.intro, z.text.solved]
		for c: Dictionary in z.clues:
			keys.append(c.key)
		for k: Variant in keys:
			if SitePuzzles.line(String(k)) == String(k):
				v.append("NO_WORDS:%s" % String(k))
	v.append_array(SiteSecrets.check(p, S.secrets).faults)
	if (p.mission.secrets as Array).is_empty():
		v.append("NO_SECRET")
	for s: Dictionary in p.mission.secrets:
		if not (D.get("secrets", {}) as Dictionary).has(String(s.id)):
			v.append("SECRET_WITHOUT_WORDS:%s" % String(s.id))
	if String(DbBossBook.pick(p).get("id", "")) != String(D.get("boss_id", "")):
		v.append("BOSS:%s is not %s" % [String(DbBossBook.pick(p).get("id", "")), String(D.get("boss_id", ""))])
	var cat := SiteLootCatalog.get_default()
	var relic := cat.relic_of(String(p.preset))
	if relic == "":
		v.append("NO_RELIC")
	else:
		var m := SiteLootRoller.manifest(p, 1, cat)
		var has := false
		for f: Dictionary in (m.boss as Dictionary).get("finds", []):
			has = has or String(f.id) == relic
		if not has:
			v.append("RELIC_NOT_IN_HOARD")
		v.append_array(SiteLootRoller.violations(m, cat))
	v.append_array(crowded(p))
	if (((p.levels as Array)[0] as Dictionary).get("views", []) as Array).is_empty():
		v.append("NO_VIEW")
	if int((p.mission.boss as Dictionary).level) != 0:
		v.append("END_NOT_BY_THE_BEGINNING")
	for L: Dictionary in p.levels:
		var fr := SiteFurnish.level(p, int(L.index))
		for id: String in (L.rooms as Dictionary).keys():
			if String((fr.get(id, {}) as Dictionary).get("blueprint", "")) == "":
				v.append("UNFURNISHED:%s" % String((L.rooms[id] as Dictionary).name))
	var gate: Dictionary = (RU.tier_rules as Dictionary).get("species_tier", {})
	for pk: Dictionary in p.occupants.packs:
		if String(pk.room) == "" or SiteDungeonPlanner.species_tier(String(pk.species)) > int(p.tier) + int(gate.get(String(pk.role) + "_over", 1)):
			v.append("PACK:%s in %s" % [String(pk.species), String(pk.room)])
	return v


## Two things to read or work within a stride (1.5 m) of each other: only the nearer could ever be used.
static func crowded(p: Dictionary, S: Dictionary = {}) -> Array:
	var v: Array = []
	for li in (p.levels as Array).size():
		var pts: Dictionary = S if not S.is_empty() else SiteLive.points(p, li)
		var ids: Array = pts.keys()
		ids.sort()
		for i in ids.size():
			for j in range(i + 1, ids.size()):
				var a: Vector3i = (pts[ids[i]] as Dictionary).pos
				var b: Vector3i = (pts[ids[j]] as Dictionary).pos
				if Vector3(a - b).length() < 24.0:
					v.append("CROWDED:%s:%s" % [ids[i], ids[j]])
		if not S.is_empty():
			break
	return v


static func way_faults(p: Dictionary) -> Array:
	var v: Array = []
	for L: Dictionary in p.levels:
		var crawls := 0
		for e: Dictionary in L.edges:
			var w := int(e.w)
			var h := int(e.h)
			if String(e.kind) == "crawl":
				crawls += 1
			elif bool(e.main) and (w < DungeonSpace.MAIN_W or w > DungeonSpace.MAIN_W_MAX or h < DungeonSpace.MAIN_H):
				v.append("MAIN_WAY:%s:%dx%d" % [String(e.id), w, h])
			elif w < DungeonSpace.SIDE_W or h < DungeonSpace.SIDE_H:
				v.append("SIDE_WAY:%s:%dx%d" % [String(e.id), w, h])
		if crawls > DungeonSpace.CRAWLS_PER_LEVEL:
			v.append("CRAWLS:%d on level %d" % [crawls, int(L.index)])
		var spine: Array = p.mission.spine
		for i in range(1, spine.size()):
			for e2: Dictionary in L.edges:
				if [String(e2.a), String(e2.b)].has(String(spine[i - 1])) and [String(e2.a), String(e2.b)].has(String(spine[i])) and not bool(e2.main) and not bool(e2.loop):
					v.append("SPINE_NARROW:%s:%d" % [String(e2.id), int(e2.w)])
	for pk: Dictionary in p.occupants.packs:
		if String(pk.role) != "boss" and not on_loop(p, String(pk.room)):
			v.append("PACK_WITHOUT_LOOP:%s" % String(SiteMission.room(p, String(pk.room)).get("name", pk.room)))
	return v


## True when a body can leave room `rid` by one way nothing shuts and come back to it by another.
static func on_loop(p: Dictionary, rid: String) -> bool:
	var L: Dictionary = (p.levels as Array)[SiteMission._lvl(rid)]
	var free: Array = (L.edges as Array).filter(func(e: Dictionary) -> bool:
		return String(e.lock) == "" and String(e.kind) in ["open", "door", "bridge", "flooded"])
	for first: Dictionary in free:
		if String(first.a) != rid and String(first.b) != rid:
			continue
		var seen := {(String(first.b) if String(first.a) == rid else String(first.a)): true}
		var grew := true
		while grew:
			grew = false
			for e: Dictionary in free:
				if String(e.id) == String(first.id):
					continue
				for pr: Array in [[String(e.a), String(e.b)], [String(e.b), String(e.a)]]:
					if seen.has(pr[0]) and not seen.has(pr[1]):
						seen[pr[1]] = true
						grew = true
		if seen.has(rid):
			return true
	return false


static func build(p: Dictionary) -> Array:
	var out: Array = []
	for li in (p.levels as Array).size():
		out.append(SiteDungeonBuilder.build_level(p, li))
	return out


static func walk_faults(p: Dictionary, built: Array) -> Array:
	var v: Array = []
	for li in built.size():
		var w := SiteDungeonWalk.lint(built[li], p, li, {keep_reach = true})
		for x: String in w.violations:
			v.append("L%d %s" % [li, x])
		var occ := SiteDungeonOccupants.plan(p, li, built[li], w.get("reach", {}))
		for k: String in ["errors", "trimmed", "moved"]:
			for x2: Variant in occ.get(k, []):
				v.append("L%d dwellers %s %s" % [li, k, str(x2)])
	return v


static func space_faults(p: Dictionary, built: Array) -> Array:
	var v: Array = []
	for li in built.size():
		for x: Variant in DungeonSpace.check(built[li], p, li).get("violations", []):
			v.append("L%d %s" % [li, str(x)])
	return v


## The end from the beginning: from somewhere a hero can stand in the first room, his eye meets the middle of the boss's
## room with nothing solid between (iron bars are looked past only where they leave a gap).
static func view_faults(p: Dictionary, built: Array) -> Array:
	return [] if sight(p, built[0]) > 0 else ["NO_SIGHT: the boss's room is not seen from the way in"]


## How many of the places tried in the first room see the boss's place (his chest, over the dais).
static func sight(p: Dictionary, b: Dictionary) -> int:
	var L: Dictionary = (p.levels as Array)[0]
	var a: Dictionary = L.rooms[String(L.entry)]
	var o: Vector3i = b.get("origin", Vector3i.ZERO)
	if not (b.mission_points as Dictionary).has("boss"):
		return 0
	var at := Vector3(((b.mission_points as Dictionary)["boss"] as Dictionary).pos as Vector3i - o) + Vector3(0.5, 16.0, 0.5)
	var vol: VoxelVolume = b.volume
	var sol := PackedByteArray()
	sol.resize(256)
	var e: Array = (b.pal as VoxelPalette).get("_entries")
	for i in range(1, mini(256, e.size())):
		sol[i] = 1 if float(e[i][1]) <= 0.0 else 0
	var d := vol.get_data()
	var sz := vol.get_size()
	var n := 0
	var lo: Vector3i = a.lo
	var hi: Vector3i = a.hi
	var fy := int(a.floor_y)
	for z in range(lo.z + 6, hi.z - 5, 5):
		for x in range(lo.x + 6, hi.x - 5, 5):
			if sol[d[x + sz.x * (z + sz.z * (fy - 1))]] == 0 or sol[d[x + sz.x * (z + sz.z * fy)]] == 1 or sol[d[x + sz.x * (z + sz.z * (fy + 12))]] == 1:
				continue
			var from := Vector3(x + 0.5, fy + EYE + 0.5, z + 0.5)
			var steps := int(from.distance_to(at) * 2.0)
			var clear := true
			for k in range(0, steps):
				var q := Vector3i(from.lerp(at, float(k) / steps).floor())
				if sol[d[q.x + sz.x * (q.z + sz.z * q.y)]] == 1:
					clear = false
					break
			n += int(clear)
	return n


## Plays plan `p` in the voxels. A level is walked from its own entry and from wherever a stair taken set him down.
## Returns {ok, why, rounds, locks, puzzles, secrets, save}.
static func play(p: Dictionary, built: Array) -> Dictionary:
	var save := SiteDungeonSave.new()
	var site := String(p.site_id)
	var why: Array = []
	var starts := {0: [(built[0] as Dictionary).entrance_pos]}       # level -> stand points he has come in by
	var solved := {}
	var rounds := 0
	var reach := {}                                                   # level -> {rooms, points, links}
	var leaks: Array = []
	var memo := {}                                                    # a level walked before with the same doors shut
	var go := true
	while go and rounds < 80:
		go = false
		rounds += 1
		for li: int in starts.keys():
			var got := _walk(p, built[li], li, save, starts[li], memo)
			reach[li] = got
			for pid: String in _puzzles_in(p, li, got.rooms):
				if solved.has(pid):
					continue
				var steps := _solve(p, save, site, pid)
				solved[pid] = steps
				if steps < 0:
					why.append("puzzle %s has no solution by its own moves" % pid)
				go = true
			for pt: String in (got.points as Dictionary).keys():
				if not (pt.split(":")[0] in ["key", "lock", "oneway"]):
					continue
				var mp: Dictionary = (built[li] as Dictionary).mission_points[pt]
				var fr := String(mp.get("from_room", ""))
				if fr != "" and not (got.rooms as Dictionary).has(fr):
					continue
				var r := SiteDungeonPlay.use(save, p, built[li], 0, pt, fr)
				for op: String in r.opened:
					go = true
					if op.begins_with("lock:"):
						var far := _far(p, SiteDungeonPlay._lock(p, op.substr(5)))
						if int(far[0]) == li and (got.rooms as Dictionary).has(String(far[1])) and not _other_way(p, String(far[1]), op.substr(5)):
							leaks.append("%s: %s was open before it" % [op, String(far[1])])
			for lk: Dictionary in p.links:
				if bool(lk.shortcut) or int(lk.from_level) < 0:
					continue
				for end: Array in [[int(lk.from_level), int(lk.to_level)], [int(lk.to_level), int(lk.from_level)]]:
					if int(end[0]) != li or not (got.links as Dictionary).has(String(lk.id)):
						continue
					var at: Vector3i = (built[int(end[1])] as Dictionary).link_points[String(lk.id)]
					var had: Array = starts.get(int(end[1]), [])
					if not had.has(at):
						starts[int(end[1])] = had + [at]
						go = true
	if starts.size() != built.size():
		why.append("levels entered %d of %d" % [starts.size(), built.size()])
	for lk2: Dictionary in p.mission.locks:
		if not save.is_lock_open(site, String(lk2.id)):
			why.append("lock %s never opened" % String(lk2.id))
	if not ((reach.get(0, {}) as Dictionary).get("points", {}) as Dictionary).has("boss"):
		why.append("the boss was never reached")
	for z: Dictionary in (SiteLive.site(p).puzzles as Dictionary).puzzles:
		if not save.is_puzzle_solved(site, String(z.id)):
			why.append("puzzle %s never met" % String(z.id))
	var missed := _missed(p, reach, true)
	if not missed.is_empty():
		why.append("rooms not reached without a secret: %s" % str(missed))
	why.append_array(leaks)
	# out again: the way out stands at the boss's feet
	var wo: Dictionary = p.mission.get("way_out", {})
	if String(wo.get("link", "")) != "" and not ((reach.get(0, {}) as Dictionary).get("links", {}) as Dictionary).has(String(wo.link)):
		why.append("the way out is not reached from the boss's room")
	if String(wo.get("edge", "")) != "" and not (save.site_state(site).oneways_opened as Array).has(String(wo.edge)):
		why.append("the way out was never opened")
	# the secrets, found where he can stand
	for _k in 4:
		for li2: int in starts.keys():
			var g2 := _walk(p, built[li2], li2, save, starts[li2], memo)
			reach[li2] = g2
			for pt2: String in (g2.points as Dictionary).keys():
				if pt2.begins_with("secret:"):
					SiteDungeonPlay.use(save, p, built[li2], 0, pt2)
	var found: Array = save.slot_state(0, site).secrets_found
	if found.size() != (p.mission.secrets as Array).size():
		why.append("secrets found %d of %d" % [found.size(), (p.mission.secrets as Array).size()])
	missed = _missed(p, reach, false)
	if not missed.is_empty():
		why.append("rooms never reached: %s" % str(missed))
	var s2 := SiteDungeonSave.new()
	s2.load_shared_dict(save.save_shared_dict())
	s2.from_dict(0, save.to_dict(0))
	if s2.state_hash() != save.state_hash():
		why.append("the save does not come back the same")
	return {ok = why.is_empty(), why = why, rounds = rounds, locks = (p.mission.locks as Array).size(), puzzles = solved, save = save}


## For the proof bots: a hand-laid level is come back to by more than one stair, so the way on is asked of the rooms. The
## stair of level `lv` that begins the shortest road (through what stands open in `save`) from room `here` to a room not
## yet seen (`mem`: level -> {visited}) or with a pack still standing; "" when there is none among `reached`.
static func link_toward(p: Dictionary, save: SiteDungeonSave, site: String, here: String, lv: int, mem: Dictionary, reached: Array) -> String:
	var st := save.site_state(site)
	var standing := {}
	for pk: Dictionary in p.occupants.packs:
		if not (st.packs_slain as Array).has(SiteDungeonSave.pack_key(pk)):
			standing[String(pk.room)] = true
	var adj := {}
	for L: Dictionary in p.levels:
		for e: Dictionary in L.edges:
			if String(e.lock) != "" and not (st.locks_opened as Array).has(String(e.lock)):
				continue
			if String(e.kind) == "oneway" and not (st.oneways_opened as Array).has(String(e.id)):
				continue
			var shut := false
			for s: Dictionary in p.mission.secrets:
				shut = shut or (String(s.edge) == String(e.id) and not (st.secrets_opened as Array).has(String(s.id)))
			if not shut:
				_join(adj, String(e.a), String(e.b), "")
	for lk: Dictionary in p.links:
		if int(lk.from_level) >= 0 and not bool(lk.shortcut):
			_join(adj, String(lk.from_room), String(lk.to_room), String(lk.id))
	if here == "":
		here = String(((p.levels as Array)[lv] as Dictionary).entry)
	var by := {here: ""}                 # room -> the first stair on the road to it
	var q: Array = [here]
	while not q.is_empty():
		var cur := String(q.pop_front())
		var seen: Dictionary = (mem.get(SiteMission._lvl(cur), {}) as Dictionary).get("visited", {})
		if String(by[cur]) != "" and (standing.has(cur) or not seen.has(cur)):
			return String(by[cur])
		for nb: Array in adj.get(cur, []):
			if by.has(nb[0]):
				continue
			var first := String(by[cur])
			if first == "" and String(nb[1]) != "":
				if not reached.has(String(nb[1])):
					continue
				first = String(nb[1])
			by[nb[0]] = first
			q.append(nb[0])
	return ""


static func _join(adj: Dictionary, a: String, b: String, link: String) -> void:
	(adj.get_or_add(a, []) as Array).append([b, link])
	(adj.get_or_add(b, []) as Array).append([a, link])


static func _walk(p: Dictionary, b: Dictionary, li: int, save: SiteDungeonSave, from: Array, memo: Dictionary) -> Dictionary:
	var closed := SiteDungeonPlay.closed_blockers(save, String(p.site_id), b)
	closed["-"] = true
	var ck: Array = closed.keys()
	ck.sort()
	var key := "%d|%s|%s" % [li, str(ck), str(from)]
	if memo.has(key):
		return memo[key]
	var out := {rooms = {}, points = {}, links = {}}
	var c := b.duplicate()
	c["entrance_pos"] = from[0]
	var w := SiteDungeonWalk.lint(c, p, li, {closed = closed, from = from.slice(1)})
	for id: String in w.reached_rooms.keys():
		if int(w.reached_rooms[id]) > 0:
			out.rooms[id] = true
	for x: String in w.reached_points:
		out.points[x] = true
	for x2: String in w.reached_links:
		out.links[x2] = true
	memo[key] = out
	return out


static func _puzzles_in(p: Dictionary, li: int, rooms: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for z: Dictionary in (SiteLive.site(p).puzzles as Dictionary).puzzles:
		if int(z.level) == li and rooms.has(String(z.room)):
			out.append(String(z.id))
	return out


## Solves puzzle `pid` by its own moves through SiteLive.use, and does what solving gives. Returns the moves, -1 when none.
static func _solve(p: Dictionary, save: SiteDungeonSave, site: String, pid: String) -> int:
	var pz := SiteLive.puzzle_of(p, pid)
	var sol := SitePuzzleSolver.solve(pz)
	if not bool(sol.ok):
		return -1
	var pt := {kind = "puzzle", ref = pid, room = pz.room, text = ""}
	var state := {}
	for a: Variant in sol.path:
		var r := SiteLive.use(p, pt, String(a), state)
		state = r.puzzle
		for st: Array in r.steps:
			match String(st[0]):
				"solve_puzzle": save.solve_puzzle(site, String(st[1]))
				"take_key": save.take_key(0, site, String(st[1]))
				"open_lock": save.open_lock(0, site, String(st[1]))
				"loot_reward": save.loot_reward(0, site, String(st[1]), p)
	return int(sol.length)


static func _far(p: Dictionary, lk: Dictionary) -> Array:
	for e: Dictionary in ((p.levels as Array)[int(lk.level)] as Dictionary).edges:
		if String(e.id) == String(lk.edge):
			return [int(lk.level), String(e.a) if int(SiteMission.room(p, String(e.a)).depth) > int(SiteMission.room(p, String(e.b)).depth) else String(e.b)]
	return [-1, ""]


## Is room `rid` reached in the plan without lock `lid` ever opening.
static func _other_way(p: Dictionary, rid: String, lid: String) -> bool:
	return (SiteDungeonLint.solve(p, String(((p.levels as Array)[0] as Dictionary).entry), {lid: true}).reached as Dictionary).has(rid)


static func _missed(p: Dictionary, reach: Dictionary, but_secret: bool) -> Array:
	var out: Array = []
	for L: Dictionary in p.levels:
		var got: Dictionary = (reach.get(int(L.index), {}) as Dictionary).get("rooms", {})
		for id: String in (L.rooms as Dictionary).keys():
			if not got.has(id) and not (but_secret and String((L.rooms[id] as Dictionary).role) == "secret"):
				out.append(String((L.rooms[id] as Dictionary).name))
	return out


## The shape of a plan as counts: rooms by level, the ways by what they join and which way they run, the stairs.
## alike: the share two plans have in common.
static func shape(p: Dictionary) -> Dictionary:
	var out := {}
	for L: Dictionary in p.levels:
		out["level:%d:%d" % [int(L.index), (L.rooms as Dictionary).size()]] = 2.0
		for e: Dictionary in L.edges:
			var a: Dictionary = L.rooms[String(e.a)]
			var b: Dictionary = L.rooms[String(e.b)]
			var d := Vector2((b.lo as Vector3i).x - (a.lo as Vector3i).x, (b.lo as Vector3i).z - (a.lo as Vector3i).z)
			var k := "way:%d:%s:%s>%s:%d" % [int(L.index), String(e.kind), String(a.role), String(b.role), int(round(d.angle() / (PI / 4.0)))]
			out[k] = float(out.get(k, 0.0)) + 1.0
	for lk: Dictionary in p.links:
		out["link:%d>%d:%s" % [int(lk.from_level), int(lk.to_level), String(lk.kind)]] = 1.0
	return out


static func alike(a: Dictionary, b: Dictionary) -> float:
	return SiteJudge._jac(shape(a), shape(b))


## One level in letters, a metre a sign across and two down: rooms by their letter, `.` a way, `'` a stair, `=` a bridge
## or a flooded way, `?` a hidden door, `!` a locked one, `>` a door that opens from one side, `#` an opening looked through.
static func draw(p: Dictionary, li: int, per := 16) -> String:
	var L: Dictionary = (p.levels as Array)[li]
	var size: Vector3i = L.size
	var w := size.x / per + 1
	var h := size.z / (per * 2) + 1
	var g: Array = []
	for _z in h:
		var row: Array = []
		row.resize(w)
		row.fill(" ")
		g.append(row)
	var put := func(x: int, z: int, c: String) -> void:
		if x >= 0 and z >= 0 and x < w and z < h:
			g[z][x] = c
	for e: Dictionary in L.edges:
		var path: Array = e.path
		for k in range(1, path.size()):
			var a: Vector3i = path[k - 1]
			var b: Vector3i = path[k]
			for t in 65:
				var q := Vector3(a).lerp(Vector3(b), t / 64.0)
				put.call(int(q.x) / per, int(q.z) / (per * 2), "=" if String(e.kind) in ["bridge", "flooded"] else ("'" if a.y != b.y else "."))
		var mid: Vector3i = ((path[path.size() / 2] as Vector3i) + (path[path.size() / 2 - 1] as Vector3i)) / 2
		if String(e.lock) != "" or String(e.kind) in ["secret", "oneway"]:
			put.call(mid.x / per, mid.z / (per * 2), "!" if String(e.lock) != "" else ("?" if String(e.kind) == "secret" else ">"))
	var legend: Array[String] = []
	var i := 0
	var rids: Array = (L.rooms as Dictionary).keys()
	rids.sort_custom(func(a: String, b: String) -> bool:
		var fa := int((L.rooms[a] as Dictionary).floor_y)
		var fb := int((L.rooms[b] as Dictionary).floor_y)
		return fa < fb or (fa == fb and a < b))
	for id: String in rids:
		var r: Dictionary = L.rooms[id]
		var c := char(65 + i)
		i += 1
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		var x0 := lo.x / per
		var x1 := (hi.x - 1) / per
		var z0 := lo.z / (per * 2)
		var z1 := (hi.z - 1) / (per * 2)
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				if z == z0 or z == z1 or x == x0 or x == x1:
					put.call(x, z, c.to_lower())
		put.call((x0 + x1) / 2, (z0 + z1) / 2, c)
		legend.append("%s %s (floor %d%s)" % [c, String(r.name), int(r.floor_y), ", " + String(r.role) if String(r.role) != "room" else ""])
	for v: Dictionary in L.get("views", []):
		for x in range((v.lo as Vector3i).x / per, ((v.hi as Vector3i).x - 1) / per + 1):
			put.call(x, ((v.lo as Vector3i).z + (v.hi as Vector3i).z) / 2 / (per * 2), "#")
	var lines: Array[String] = ["Level %d, %s:" % [li, String((SitePreset.of(p).levels[li] as Dictionary).get("name", ""))]]
	for row2: Array in g:
		lines.append(("".join(PackedStringArray(row2))).rstrip(" "))
	lines.append("  " + "; ".join(legend))
	return "\n".join(lines)
