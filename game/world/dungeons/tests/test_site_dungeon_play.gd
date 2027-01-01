extends SceneTree
## Voxel playthrough of site dungeons (SiteDungeonPlay + SiteDungeonWalk with shut blockers): one player slot starts at
## the entrance of level 0 with every lock, one-way door and secret door shut in the voxels, and repeatedly uses every
## key, lever, valve, seal, lock and one-way door it can walk to, and goes down every stair it can reach, until nothing
## changes. Never opening a secret, it must: enter every level, open every lock, reach the boss, and reach every room
## that is not a secret room; every lock it opens must have shut its far room off until then (the lock is real in the
## voxels); then, opening the secrets it can reach, every room. Also: SiteDungeonPlay's refusals (a key lock without
## the key, a one-way door from the wrong side) and the save round trip of the final state.
## godot --headless --path game --script res://world/dungeons/tests/test_site_dungeon_play.gd -- [--seeds N] [--kinds a,b]

var SEEDS := 8
var KINDS: Array = []
var _pass := 0
var _fail := 0
var _mutex := Mutex.new()


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


static var ONLY := -1
static var anew := false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--seeds")
	if i >= 0 and i + 1 < a.size():
		SEEDS = int(a[i + 1])
	i = a.find("--only")                   # one seed by its number, and what shuts it printed (with --anew: every level walked anew each round)
	if i >= 0 and i + 1 < a.size():
		ONLY = int(a[i + 1])
	anew = a.has("--anew")
	i = a.find("--kinds")
	if i >= 0 and i + 1 < a.size():
		KINDS = Array(a[i + 1].split(","))
	call_deferred("_run")


## Plays one plan. Returns {ok, why, levels, locks, opened_locks, iterations, boss, rooms_missed, lock_leaks}.
static func play(p: Dictionary) -> Dictionary:
	var built: Array = []
	for li in (p.levels as Array).size():
		built.append(SiteDungeonBuilder.build_level(p, li))
	var save := SiteDungeonSave.new()
	var site := String(p.site_id)
	var M: Dictionary = p.mission
	var entered := {0: true}
	var lock_leaks: Array = []
	var checked := 0
	var riddles := 0
	var it := 0
	var last: Dictionary = {}
	var walks := {}                        # level -> [which doors were shut, the walk]
	var progress := true
	while progress and it < 60:
		progress = false
		it += 1
		var lvls: Array = entered.keys()
		lvls.sort()
		for li: int in lvls:
			var b: Dictionary = built[li]
			var closed := SiteDungeonPlay.closed_blockers(save, site, b)
			var w := _walk(walks, b, p, li, closed)
			if not last.has(li):
				progress = true                # (what lies on a level seen for the first time may open something on one above: a round more)
			last[li] = w
			var pts: Array = w.get("reached_points", [])
			for pt: String in pts:
				var head := pt.split(":")[0]
				if not head in ["key", "lock", "oneway"]:
					continue
				var mp: Dictionary = b.mission_points[pt]
				var r := SiteDungeonPlay.use(save, p, b, 0, pt, String(mp.get("from_room", "")))
				if String(r.why) == "the_mechanism_holds_it":      # worked once what it needs has been read
					var pid := SiteLive.guard_of(p, "key", pt.split(":")[1])
					var pz := SiteLive.puzzle_of(p, pid)
					if told(p, pz, last):
						save.solve_puzzle(site, pid)
						riddles += 1
						progress = true
						r = SiteDungeonPlay.use(save, p, b, 0, pt, String(mp.get("from_room", "")))
				for op: String in r.opened:
					progress = true
					if op.begins_with("lock:"):
						# the lock's far room was shut off until now
						var lk := SiteDungeonPlay._lock(p, op.substr(5))
						var far := _far_room(p, lk)
						if far != "":
							checked += 1
						if far != "" and int((w.reached_rooms as Dictionary).get(far, 0)) > 0:
							lock_leaks.append("%s far room %s reached while shut" % [op, far])
			for lk: Dictionary in p.links:
				if int(lk.from_level) == li and not entered.has(int(lk.to_level)):
					if (w.get("reached_links", []) as Array).has(String(lk.id)):
						entered[int(lk.to_level)] = true
						progress = true
	var why: Array = []
	var nl := (p.levels as Array).size()
	if entered.size() != nl:
		why.append("levels entered %d/%d" % [entered.size(), nl])
	var locks: Array = M.get("locks", [])
	var opened := 0
	for lk: Dictionary in locks:
		if save.is_lock_open(site, String(lk.id)):
			opened += 1
		else:
			why.append("lock %s (%s) never opened" % [lk.id, lk.kind])
	var boss: Dictionary = M.get("boss", {})
	var bl := int(boss.get("level", nl - 1))
	var boss_ok := last.has(bl) and ((last[bl] as Dictionary).get("reached_points", []) as Array).has("boss")
	if not boss_ok:
		why.append("boss not reached")
	var missed: Array = []
	for li in nl:
		if not last.has(li):
			continue
		var L: Dictionary = p.levels[li]
		for rid: String in (L.rooms as Dictionary).keys():
			if String((L.rooms[rid] as Dictionary).role) == "secret":
				continue
			if int(((last[li] as Dictionary).reached_rooms as Dictionary).get(rid, 0)) == 0:
				missed.append(rid)
	if not missed.is_empty():
		why.append("rooms not reached without secrets: %s" % str(missed.slice(0, 4)))
	if not lock_leaks.is_empty():
		why.append(str(lock_leaks.slice(0, 2)))
	if ONLY >= 0 and not why.is_empty():
		for lk: Dictionary in locks:
			var pid := SiteLive.guard_of(p, "key", String(lk.id))
			print("  SHUT %s | its key is held by %s: %s" % [str(lk), pid if pid != "" else "nobody", str(SiteLive.puzzle_of(p, pid)).left(1500) if pid != "" else ""])
		for li in nl:
			print("  SHUT level %d: %s reached of %s; points %s; links %s" % [li, str(((last[li] as Dictionary).reached_rooms as Dictionary).keys()) if last.has(li) else "-", str(((p.levels[li] as Dictionary).rooms as Dictionary).keys()),
				str((last[li] as Dictionary).get("reached_points", [])) if last.has(li) else "-", str((last[li] as Dictionary).get("reached_links", [])) if last.has(li) else "-"])
		for l: Dictionary in p.links:
			var on := int(l.from_level)
			if not last.has(on) or ((last[on] as Dictionary).get("reached_links", []) as Array).has(String(l.id)) or not (built[on].link_points as Dictionary).has(String(l.id)):
				continue
			_show_link(built[on], p, on, l, last[on])
		print("  SHUT links %s" % str((p.links as Array).map(func(l: Dictionary) -> Array: return [l.id, l.kind, l.from_level, l.from_room, l.to_level, l.to_room])))
	# then the secrets: every room
	var secret_missed: Array = []
	for li in nl:
		if not entered.has(li):
			continue
		var b: Dictionary = built[li]
		for pass_i in 3:
			var closed := SiteDungeonPlay.closed_blockers(save, site, b)
			var w := _walk(walks, b, p, li, closed)
			var any := false
			for pt: String in w.get("reached_points", []):
				if pt.begins_with("secret:"):
					var r := SiteDungeonPlay.use(save, p, b, 0, pt)
					any = any or not (r.opened as Array).is_empty()
			if not any:
				for rid: String in ((p.levels[li] as Dictionary).rooms as Dictionary).keys():
					if int((w.reached_rooms as Dictionary).get(rid, 0)) == 0:
						secret_missed.append(rid)
				break
	if not secret_missed.is_empty():
		why.append("rooms not reached with secrets: %s" % str(secret_missed.slice(0, 4)))
	# save round trip
	var s2 := SiteDungeonSave.new()
	s2.load_shared_dict(save.save_shared_dict())
	s2.from_dict(0, save.to_dict(0))
	if s2.state_hash() != save.state_hash():
		why.append("save round trip differs")
	return {ok = why.is_empty(), why = why, levels = nl, locks = locks.size(), opened = opened, iterations = it, riddles = riddles, leaks = lock_leaks.size(), checked = checked}


## Two stones on the lip of a stair shut a lava depth of four levels (1 January 2027): they are swept away, and planted they shut it again.
func _litter(knobs: Dictionary, RU: Dictionary, TH: Dictionary) -> void:
	var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "p23021", seed = 23021, kind = "lava_depth", tier = 4, biome = "mixed_forest"}), knobs, RU, TH)
	p["rev"] = SitePuzzles.REV
	var left: Array = SiteDungeonWalk.lint(SiteDungeonBuilder.build_level(p, 2), p, 2).violations
	SiteDungeonBuilder.planted_litter = true
	var shut: Array = SiteDungeonWalk.lint(SiteDungeonBuilder.build_level(p, 2), p, 2).violations
	SiteDungeonBuilder.planted_litter = false
	_ok("P:litter", left.is_empty() and shut.has("STAIR_FOOT_UNREACHABLE:K03:down"), "no litter shuts the head of a stair (planted: it does)", "%s; planted %s" % [str(left), str(shut)])


## The clue points of a riddle that lie in other rooms stand in the voxels where a body has been (`walks`: level -> its
## last walk lint): the room is reached with every other door still shut that is shut.
static func told(p: Dictionary, pz: Dictionary, walks: Dictionary) -> bool:
	for rid: String in SitePuzzles.far_rooms(pz):
		var lv := int(SitePuzzles._room(p, rid).level)
		if not walks.has(lv) or int(((walks[lv] as Dictionary).reached_rooms as Dictionary).get(rid, 0)) == 0:
			return false
	return true


## What stands at the foot of link `l` on level `on`, which the walk did not come to: the room as built and as planned, and what the walk
## complained of.
static func _show_link(b: Dictionary, p: Dictionary, on: int, l: Dictionary, w: Dictionary) -> void:
	var at: Vector3i = b.link_points[String(l.id)]
	print("  SHUT %s (%s) in %s at %s, room %s" % [l.id, l.kind, l.from_room, at, str((b.rooms as Dictionary).get(String(l.from_room), {})).left(900)])
	print("  SHUT the room in the plan: %s" % str(((p.levels[on] as Dictionary).rooms as Dictionary).get(String(l.from_room), {})).left(1500))
	print("  SHUT with every door open: %s" % str(SiteDungeonWalk.lint(b, p, on).violations))
	print("  SHUT its steps: %s" % str((b.get("stair_links", []) as Array).filter(func(st: Dictionary) -> bool: return str(st.id).contains(String(l.id)))))
	var vol: Variant = b.get("volume")
	var o: Vector3i = b.origin
	var names: Array = (b.pal as Object).get("_entries") if b.get("pal") is Object else []
	# from above: in every column the lowest thing a body of 26 would strike over the step it stands on ("." nothing, 1 to 9 and + how high, # no step there)
	var st: Dictionary = (b.get("stair_links", []) as Array).filter(func(x: Dictionary) -> bool: return str(x.id).begins_with(String(l.id))).front()
	print("  SHUT from above, x %d to %d, a row a z from %d; the steps begin at x %d" % [(st.lo as Vector3i).x - 24, (st.hi as Vector3i).x + 4, (st.lo as Vector3i).z - 6, (st.lo as Vector3i).x])
	var stuff := {}
	for z in range((st.lo as Vector3i).z - 6, (st.hi as Vector3i).z + 6):
		var row := ""
		for x in range((st.lo as Vector3i).x - 24, (st.hi as Vector3i).x + 4):
			var foot := -1
			for y in range((st.top as Vector3i).y + 1, (st.foot as Vector3i).y - 3, -1):
				if int((vol as Object).call(&"get_voxel", x - o.x, y - 1 - o.y, z - o.z)) != 0 and int((vol as Object).call(&"get_voxel", x - o.x, y - o.y, z - o.z)) == 0:
					foot = y
					break
			if foot < 0:
				row += "#"
				continue
			var over := 0
			for y in range(foot, foot + 26):
				var v := int((vol as Object).call(&"get_voxel", x - o.x, y - o.y, z - o.z))
				if v != 0:
					over = y - foot
					stuff[v] = int(stuff.get(v, 0)) + 1
					break
			row += "." if over == 0 else (str(over) if over < 10 else "+")
		print("  SHUT %4d %s" % [z, row])
	print("  SHUT hangs over it: %s" % str(stuff.keys().map(func(v: int) -> String: return "%d x %s" % [stuff[v], str(names[v]).left(60) if v < names.size() else str(v)])))
	print("  SHUT the walk reached %d cells of the room; built keys %s" % [int((w.reached_rooms as Dictionary).get(String(l.from_room), 0)), str(b.keys())])


## The walk through level `li`, made anew only when its doors stand otherwise than at the last one: it would be the same.
static func _walk(walks: Dictionary, b: Dictionary, p: Dictionary, li: int, closed: Dictionary) -> Dictionary:
	var ids := closed.keys()
	ids.sort()
	var shut := str(ids)
	if anew or not walks.has(li) or String(walks[li][0]) != shut:
		walks[li] = [shut, SiteDungeonWalk.lint(b, p, li, {closed = closed if not closed.is_empty() else {"-": true}})]
	return walks[li][1]


## The room beyond a lock: the lock edge's end deeper from the entrance (plan room depth; an edge's a/b order says
## nothing about which side a level is entered from).
static func _far_room(p: Dictionary, lk: Dictionary) -> String:
	var L: Dictionary = p.levels[int(lk.level)]
	for e: Dictionary in L.edges:
		if String(e.id) == String(lk.edge):
			var da := int((L.rooms[e.a] as Dictionary).get("depth", 0))
			var db := int((L.rooms[e.b] as Dictionary).get("depth", 0))
			return String(e.a) if da > db else String(e.b)
	return ""


## True when the lock's edge is the only way into its far room on that level (no other edge touches it), so a shut
## lock must shut the room off.
static func _only_way(p: Dictionary, lk: Dictionary) -> bool:
	var far := _far_room(p, lk)
	var L: Dictionary = p.levels[int(lk.level)]
	var n := 0
	for e: Dictionary in L.edges:
		if String(e.a) == far or String(e.b) == far:
			n += 1
	for l: Dictionary in p.links:
		if (int(l.to_level) == int(lk.level) and String(l.to_room) == far) or (int(l.from_level) == int(lk.level) and String(l.from_room) == far):
			n += 1
	return n == 1


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== SITE DUNGEON PLAYTHROUGH (seeds per kind: %d) ===" % SEEDS)
	var RU := SiteDungeonPlanner.rules()
	var TH := SiteDungeonPlanner.theme_kinds()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	SiteDungeonBuilder.species_family("")
	var kinds: Array = (TH.kinds as Dictionary).keys() if KINDS.is_empty() else KINDS
	kinds.sort()
	var tot := 0
	for kind: String in kinds:
		var tk := Time.get_ticks_msec()
		var plans: Array = []
		for s in SEEDS:
			if ONLY >= 0 and 5000 + s * 6007 != ONLY:
				continue
			var tier := 1 + (s % 6)
			var seed := 5000 + s * 6007
			plans.append(SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "p%d" % seed, seed = seed, kind = kind, tier = tier, biome = "mixed_forest"}), knobs, RU, TH))
			plans[-1]["rev"] = SitePuzzles.REV      # (the planner's own mark, once it writes it: a riddle holds what it lies over)
		var res: Array = []
		res.resize(plans.size())
		var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
			var r := play(plans[j])
			r.seed = int(plans[j].seed)
			r.tier = int(plans[j].tier)
			_mutex.lock()
			res[j] = r
			_mutex.unlock(), plans.size(), -1, true, "site play test")
		WorkerThreadPool.wait_for_group_task_completion(grp)
		var bad := 0
		var first := ""
		var locks := 0
		var its := 0
		var chk := 0
		var rid := 0
		for r: Dictionary in res:
			rid += int(r.riddles)
			locks += int(r.locks)
			its = maxi(its, int(r.iterations))
			chk += int(r.checked)
			if not bool(r.ok):
				bad += 1
				if first == "":
					first = "seed %d tier %d: %s" % [int(r.seed), int(r.tier), str(r.why)]
		tot += res.size()
		_ok("P:%s" % kind, bad == 0, "%d plans solved in the voxels without secrets, every lock real, every room with secrets" % SEEDS,
			first if bad > 0 else "%d locks opened (%d with their far room checked shut off until then), %d riddles over a key worked after their clue was in reach, at most %d rounds, %.1f s" % [locks, chk, rid, its, (Time.get_ticks_msec() - tk) / 1000.0])
	if KINDS.is_empty() or KINDS.has("lava_depth"):
		_litter(knobs, RU, TH)
	_refusals()
	print("plans played: %d, time %.1f s" % [tot, (Time.get_ticks_msec() - t0) / 1000.0])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


## A key lock refuses a slot without the key and opens for one with it (and stays open for the other slot); a one-way
## door refuses the near side.
func _refusals() -> void:
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var found_key := false
	var found_one := false
	for s in 40:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "r%d" % s, seed = 9100 + s, kind = "barrow", tier = 3 + s % 3, biome = "mixed_forest"}), knobs)
		p["rev"] = SitePuzzles.REV
		for li in (p.levels as Array).size():
			var b := SiteDungeonBuilder.build_level(p, li)
			for pt: String in (b.mission_points as Dictionary).keys():
				var mp: Dictionary = b.mission_points[pt]
				if not found_key and pt.begins_with("lock:") and String(mp.get("lock_kind", "")) == "key":
					var sv := SiteDungeonSave.new()
					var id := pt.substr(5)
					var r0 := SiteDungeonPlay.use(sv, p, b, 1, pt)
					var held := SiteLive.guard_of(p, "key", id)
					if held != "" and (b.mission_points as Dictionary).has("key:" + id):
						_ok("R:riddle", String(SiteDungeonPlay.use(sv, p, b, 0, "key:" + id).why) == "the_mechanism_holds_it", "a key with a riddle over it is not simply taken")
						sv.solve_puzzle(String(p.site_id), held)
					var r1 := SiteDungeonPlay.use(sv, p, b, 0, "key:" + id) if (b.mission_points as Dictionary).has("key:" + id) else SiteDungeonPlay._r(sv.take_key(0, String(p.site_id), id).ok, "")
					var r2 := SiteDungeonPlay.use(sv, p, b, 0, pt)
					var r3 := SiteDungeonPlay.use(sv, p, b, 1, pt)
					_ok("R:key", not bool(r0.ok) and String(r0.why) == "no_key" and bool(r1.ok) and bool(r2.ok) and (r2.opened as Array) == ["lock:" + id] and bool(r3.ok) and String(r3.why) == "already_open",
						"a key lock refuses a slot without its key, opens for the key holder, stays open for all", "%s %s %s %s" % [r0.why, r1.ok, r2.opened, r3.why])
					found_key = true
				if not found_one and pt.begins_with("oneway:"):
					var sv := SiteDungeonSave.new()
					var r0 := SiteDungeonPlay.use(sv, p, b, 0, pt, "nowhere")
					var r1 := SiteDungeonPlay.use(sv, p, b, 0, pt, String(mp.from_room))
					var st := SiteDungeonPlay.open_blockers(sv, String(p.site_id), b)
					_ok("R:oneway", not bool(r0.ok) and bool(r1.ok) and st.has(pt), "a one-way door is barred from the near side and opens from the deep side",
						"%s / %s / %s" % [r0.why, r1.opened, st])
					found_one = true
			if found_key and found_one:
				return
	_ok("R:found", found_key and found_one, "a key lock and a one-way door were found to test", "key %s oneway %s" % [found_key, found_one])
