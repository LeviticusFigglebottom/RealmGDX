extends SceneTree
## Every puzzle under ground is worked with the hands, on its own things (SitePuzzleHands, SitePuzzlePieces, SitePuzzleStage):
## all the places of the regions of seeds 1 to 12 and those laid out by hand.
##   PH1 the hand's logic: from any tangle a player makes of it there is a way on, and it solves (every puzzle, 24 tangles)
##   PH2 the old bolt beside each puzzle gives to blows, with and without a force way: nobody is ever shut in
##   PH3 how a puzzle stands is written and read back the same; the save keeps it, one line a puzzle, the same bytes twice
##   PH4 every bell, lever, weight and stone has words from the bound key (planted: one bell without them is found)
##   PH5 a bell rings to a blow and to an arrow as to the hand; the other player and a level left and come back to see the
##       same; a wrong try answers and costs, and it goes on
##   PH6 a player with keys only (DelveBot, nothing solved for him, the dwellers gone) gets from the door to the end of every
##       place: every lock open, every puzzle solved by its own things, every room of the main way seen
##   PH8 what one cannot see of how a thing stands has a word; the things nobody has tried yet are named, and a tried one no more
##   PH7 a locked door without its key says which way the key lies, as the stairs go (planted: the words that always said
##       "below"), and once it stands open no lock is offered any more
## REALM_PZ_QUICK=1: seed 1, the bell house and the place named by ONLY. REALM_PZ_ONLY=<part of a name> plays only those places in PH6; REALM_PZ_FROM=<n> leaves out the first n of them, REALM_PZ_COUNT=<n> plays so many, REALM_PZ_PLAY=1 does nothing but PH6, =reach nothing but PH9 and PH10; REALM_PZ_PURE=1 leaves PH6 out.
## godot --headless --path game --script res://world/dungeons/tests/test_site_puzzles_by_hand.gd

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + label + ((" -- " + detail) if detail != "" else ""))
	else:
		_failed += 1
		printerr("  [FAIL] " + label + ((" -- " + detail) if detail != "" else ""))


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== PUZZLES BY HAND ===")
	var plans := _places()
	var families := {}
	var quick := OS.get_environment("REALM_PZ_QUICK") == "1"
	var n := 0
	for name: String in plans:
		for pz: Dictionary in (SiteLive.site(plans[name]).puzzles as Dictionary).get("puzzles", []):
			families[String(pz.family)] = int(families.get(String(pz.family), 0)) + 1
			n += 1
	_ok((families.size() == 14 and n > 40 or quick), "PH0 %d places, %d puzzles, %d families" % [plans.size(), n, families.size()], str(families))
	var played_alone := OS.get_environment("REALM_PZ_PLAY") == "1"      # (a part of PH6 and nothing else, several side by side)
	if not played_alone:
		_hands(plans)
		_saves(plans)
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	if OS.get_environment("REALM_PZ_PLAY") == "reach":
		_in_reach(plans)
	if not played_alone and OS.get_environment("REALM_PZ_PLAY") != "reach":
		_words(world, plans)
		_in_reach(plans)
		_locks(world, plans)
		_bells(world, vs, plans)
		_other_ways(world, plans)
	if OS.get_environment("REALM_PZ_PURE") != "1" and OS.get_environment("REALM_PZ_PLAY") != "reach":
		_played(world, vs, plans)
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


## name -> plan: the regions of seeds 1 to 12 as a new journey makes them, and the ones laid out by hand.
func _places() -> Dictionary:
	var out := {}
	var quick := OS.get_environment("REALM_PZ_QUICK") == "1"
	var only := OS.get_environment("REALM_PZ_ONLY")
	for s in range(1, 13):
		if quick and s != 1 and not only.begins_with("s%d_" % s):
			continue
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var d := RegionDesign.new()
		d.setup(bel, s, RegionDesign.make_plan(s, [], 0, {}), true)
		var ro := SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}), {}, {})
		var by: Dictionary = ro.plans_by_site_id
		for id: String in by:
			out["s%d_%s" % [s, id]] = by[id]
	for id2: String in ["borrowed_supper", "drowned_choir", "house_that_counts", "last_shift", "tower_downward", "widows_light"]:
		if quick and id2 != "house_that_counts" and (only == "" or not id2.contains(only)):
			continue
		out[id2] = SitePresetProof.plan_for(id2)
	return out


func _each(plans: Dictionary, f: Callable) -> void:
	for name: String in plans:
		for pz: Dictionary in (SiteLive.site(plans[name]).puzzles as Dictionary).get("puzzles", []):
			f.call(name, pz)


# ------------------------------------------------------------------ the logic

func _solve(pz: Dictionary, s0: Dictionary) -> Dictionary:
	var s := s0.duplicate(true)
	var way := SitePuzzleHands.way_from(pz, s)
	if way.is_empty() and String(pz.model) == "push":
		s = SitePuzzleHands.work(pz, s, "winch0").s
		way = SitePuzzleHands.way_from(pz, s)
	for step: Array in way:
		var r := SitePuzzleHands.work(pz, s, String(step[0]), step[1])
		if not bool(r.ok):
			return {ok = false, why = "%s refused in %s" % [str(step), SitePuzzleHands.write(pz, s)]}
		s = r.s
		if bool(r.solved):
			return {ok = true, steps = way.size()}
	return {ok = false, why = "a way of %d steps ends unsolved in %s" % [way.size(), SitePuzzleHands.write(pz, s)]}


func _hands(plans: Dictionary) -> void:
	var bad: Array = []
	var shut: Array = []
	var count := [0, 0]
	_each(plans, func(name: String, pz: Dictionary) -> void:
		var R := SiteRng.new(77, 5)
		var ids := SitePuzzleHands.pieces(pz).map(func(p: Dictionary) -> String: return String(p.id))
		if String(pz.model) == "lock" and int((pz.start as Array)[0]) == 0:
			ids.append("key0")
		for tangle in 24:
			var s := SitePuzzleHands.fresh(pz)
			for k in tangle:
				var r := SitePuzzleHands.work(pz, s, String(R.pick(ids)), [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)][R.i(0, 3)])
				if bool(r.solved):
					break
				s = r.s
			count[0] += 1
			var got := _solve(pz, s)
			if not bool(got.ok):
				bad.append("%s %s %s: %s" % [name, pz.id, pz.family, got.why])
				break
		var b := SitePuzzleHands.fresh(pz)
		var last := {}
		for k2 in SitePuzzleHands.blows(pz):
			last = SitePuzzleHands.strike(pz, b)
			b = last.s
		count[1] += 1
		if not bool(last.solved) or String(last.via) == "":
			shut.append("%s %s" % [name, pz.id]))
	_ok(bad.is_empty(), "PH1 %d tangles, every one has a way on" % count[0], str(bad.slice(0, 6)))
	_ok(shut.is_empty(), "PH2 %d old bolts give" % count[1], str(shut.slice(0, 6)))


func _saves(plans: Dictionary) -> void:
	var bad: Array = []
	_each(plans, func(name: String, pz: Dictionary) -> void:
		var s := SitePuzzleHands.fresh(pz)
		for p: Dictionary in SitePuzzleHands.pieces(pz):
			s = SitePuzzleHands.work(pz, s, String(p.id), Vector2(1, 0)).s
			var back := SitePuzzleHands.read(pz, SitePuzzleHands.write(pz, s))
			if str(back) != str(s):
				bad.append("%s %s: %s / %s" % [name, pz.id, str(s), str(back)])
				return)
	_ok(bad.is_empty(), "PH3 how a puzzle stands is read back as written", str(bad.slice(0, 4)))
	var save := SiteDungeonSave.new()
	save.mark_puzzle("a", "pz1=1,0;-1;0")
	save.mark_puzzle("a", "pz0=2;0;3")
	save.mark_puzzle("a", "pz1=1,1;1;0")
	var d := save.save_shared_dict()
	var again := SiteDungeonSave.new()
	again.load_shared_dict(JSON.parse_string(JSON.stringify(d)))
	_ok(again.puzzle_mark("a", "pz1") == "1,1;1;0" and again.puzzle_mark("a", "pz0") == "2;0;3" and JSON.stringify(again.save_shared_dict()) == JSON.stringify(d), "PH3 the save keeps one line a puzzle", JSON.stringify(d).left(300))
	save.mark_puzzle("a", "pz1=")
	save.mark_puzzle("a", "pz0=")
	_ok(not JSON.stringify(save.save_shared_dict()).contains("puzzle_marks"), "PH3 an untouched puzzle writes nothing")


# ------------------------------------------------------------------ in the level

func _mount(world: DelveBotWorld, plan: Dictionary, tag: String, lv: int) -> SitePuzzleStage:
	var p := plan.duplicate(true)
	p.site_id = "ph_%s" % tag
	world.site_dungeons.unmount(1)
	world.set_sites([{site_id = p.site_id, plan = p, slot = 1}])
	world.mount(1, lv)
	return world.site_dungeons.puzzle_stage(1)


static func wordless(st: SitePuzzleStage) -> Array:
	var out: Array = []
	for w: Dictionary in st.works:
		for p: Dictionary in w.pieces:
			if not (String(p.kind) in ["plate", "scale", "basin"]) and st.prompt("%s/%s" % [w.id, p.id]) == "":
				out.append("%s/%s" % [w.id, p.id])
	return out


func _words(world: DelveBotWorld, plans: Dictionary) -> void:
	var bad: Array = []
	var seen := {}
	var n := 0
	var told := {bad = [], states = 0, names = 0}
	for name: String in plans:
		for pz: Dictionary in (SiteLive.site(plans[name]).puzzles as Dictionary).get("puzzles", []):
			if seen.has(pz.family):
				continue
			seen[pz.family] = true
			var st := _mount(world, plans[name], "w_" + name, int(pz.level))
			if st == null:
				bad.append("%s: nothing stands there" % name)
				continue
			n += st.points().size()
			bad.append_array(wordless(st))
			for w: Dictionary in st.works:
				for p: Dictionary in w.pieces:
					if not (w.nodes as Dictionary).has(String(p.id)) and String(p.kind) != "tablet":
						bad.append("%s %s/%s is not to be seen" % [name, w.id, p.id])
				if bool(w.here):
					_words_of(st, w, name, told)
	_ok((told.bad as Array).is_empty() and int(told.states) > 0 and int(told.names) > 0, "PH8 %d things say how they stand where the eye cannot tell, %d are named until somebody has tried them" % [int(told.states), int(told.names)], str((told.bad as Array).slice(0, 8)))
	_ok(bad.is_empty() and (seen.size() == 14 or OS.get_environment("REALM_PZ_QUICK") == "1"), "PH4 %d things of %d families have words and a shape" % [n, seen.size()], str(bad.slice(0, 8)))


## The state word and the names of what nobody has tried (SitePuzzleStage.state_word, untouched), of one puzzle just entered.
func _words_of(st: SitePuzzleStage, w: Dictionary, name: String, told: Dictionary) -> void:
	var pid := String(w.id)
	if bool(st.state_of(pid).solved):              # (an earlier family's turn in the same place has solved it)
		return
	var first := st.untouched(pid)
	told.names = int(told.names) + first.size()
	if first.is_empty() or Array(first).any(func(x: String) -> bool: return x.contains("{") or x == ""):
		(told.bad as Array).append("%s %s names %s" % [name, pid, str(first)])
	for p: Dictionary in w.pieces:
		var id := "%s/%s" % [pid, String(p.id)]
		var word := st.state_word(id)
		var hidden: bool = String(p.kind) in ["pan", "scale", "weight", "tap", "plug", "gate", "basin"]
		told.states = int(told.states) + int(word != "")
		if hidden != (word != "") or word.contains("{"):
			(told.bad as Array).append("%s says '%s'" % [id, word])
	for p2: Dictionary in w.pieces:
		if String(p2.kind) in ["bell", "fire", "lever", "mirror", "ring", "tap"]:      # one of them is tried: its name goes, the others stay
			st.use("%s/%s" % [pid, String(p2.id)], 0)
			var then := st.untouched(pid)
			if not bool(st.state_of(pid).solved) and first.size() > 1 and (then.size() >= first.size() or then.is_empty()):
				(told.bad as Array).append("%s %s after one try: %s" % [name, pid, str(then)])
			return


## How deep each level lies as the player goes: by the stairs, shafts, ladders and holes that lead down from one to the other,
## not by our numbers. (A lift or a rope is a way round and says nothing.)
static func depth_by_the_stairs(plan: Dictionary) -> Dictionary:
	var deep := {0: 0}
	for _i in (plan.levels as Array).size() + 1:
		for l: Dictionary in plan.get("links", []):
			if String(l.kind) in ["lift", "rope", "surface"] or int(l.from_level) < 0 or int(l.to_level) < 0:
				continue
			if deep.has(int(l.from_level)) and not deep.has(int(l.to_level)):
				deep[int(l.to_level)] = int(deep[int(l.from_level)]) + 1
			elif deep.has(int(l.to_level)) and not deep.has(int(l.from_level)):
				deep[int(l.from_level)] = int(deep[int(l.to_level)]) - 1
	return deep


## Every thing of every riddle can be come to by a body from the way in (SiteDungeonWalk, its own voxels), within a hand's reach. Planted: the
## shrine of world 6 without its dwellers, whose seal had both its words cut in a pocket behind the hall's slanting wall.
static func out_of_reach(p: Dictionary, levels: Array, flat: Array = []) -> Array:
	var out: Array = []
	for lv: int in levels:
		var b := SiteDungeonBuilder.build_level(p, lv)
		var works: Array = SitePuzzlePieces.lay(b, p, lv)
		for l: Dictionary in (p.get("links", []) as Array) if String(p.get("preset", "")) == "" else []:
			for end: Array in [[l.id, l.from_level, l.from_room], [l.id, l.to_level, l.to_room]]:
				if String(l.kind) in ["stair", "spiral"] and int(end[1]) == lv and (b.link_points as Dictionary).has(String(end[0])) and (b.rooms as Dictionary).has(String(end[2])) \
						and not (b.stair_links as Array).any(func(st: Dictionary) -> bool: return String(st.id).begins_with(String(l.id) + ":")):
					flat.append("L%d %s %s in %s (%s, %s)" % [lv, l.id, l.kind, end[2], (b.rooms[String(end[2])] as Dictionary).get("shape", "?"), p.get("kind", "?")])
		var g := SiteDungeonWalk.Grid.new(b, p, lv, {})
		var o: Vector3i = b.origin
		var from: Array = [g.nearest((b.entrance_pos as Vector3i) - o, 12)]
		for rid: Variant in ((p.levels[lv] as Dictionary).get("entries", []) as Array):      # (a level laid by hand may be come back to by another way)
			if (b.rooms as Dictionary).has(rid):
				from.append(g.nearest(((b.rooms[rid] as Dictionary).centre as Vector3i) - o, 12))
		for s0: int in from:
			if s0 >= 0 and g.st_r[s0] == 0:
				g.flood(s0)
		for w: Dictionary in works:
			for pc: Dictionary in w.pieces:
				if pc.has("at") and not g.near(Vector3i((pc.at as Vector3).floor()), 32, 24):
					out.append("L%d %s/%s (%s)" % [lv, w.id, pc.id, w.family])
	return out


## Stairs that are still a mark on the floor: small eight-sided and cross-shaped rooms in which no flight of steps finds room (1 January 2027; they
## can be used). One that is not here is a fault; the list only ever gets shorter.
const MARKS := ["s1_site_9 L0 K01", "s3_site_7 L0 K01", "s3_site_7 L2 K02", "s4_site_8 L1 K02", "s5_site_12 L0 K01", "s6_site_10 L1 K01", "s8_site_4 L0 K01", "s9_site_1 L0 K01"]


func _in_reach(plans: Dictionary) -> void:
	var names: Array = plans.keys()
	var res: Array = []
	res.resize(names.size())
	var flats: Array = names.map(func(_n: String) -> Array: return [])
	var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var p: Dictionary = plans[names[j]]
		res[j] = out_of_reach(p, range((p.levels as Array).size()), flats[j]), names.size(), 2, true, "riddles in reach")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var bad: Array = []
	for j in names.size():
		for t: String in res[j]:
			bad.append("%s %s" % [names[j], t])
	var flat: Array = []
	for j2 in names.size():
		for t2: String in flats[j2]:
			flat.append("%s %s" % [names[j2], t2])
	SiteDungeonBuilder.planted_marks = true
	var marks: Array = []
	for nm: String in names.filter(func(n: String) -> bool: return String((plans[n] as Dictionary).get("kind", "")) in ["cult_shrine", "crypt"]).slice(0, 8):
		out_of_reach(plans[nm], range(((plans[nm] as Dictionary).levels as Array).size()), marks)
	SiteDungeonBuilder.planted_marks = false
	_ok(not marks.is_empty(), "PH10 planted: without the narrow flight marks lie on the floor", "%d in eight places" % marks.size())
	var new_marks: Array = flat.filter(func(f: String) -> bool: return not MARKS.any(func(m: String) -> bool: return f.begins_with(m + " ")))
	_ok(new_marks.is_empty() and flat.size() <= MARKS.size(), "PH10 every stair has its steps but the %d known ones (%d; they were 42)" % [MARKS.size(), flat.size()], str(new_marks.slice(0, 30)))
	_ok(bad.is_empty() and not names.is_empty(), "PH9 every thing of every riddle can be come to, in %d places" % names.size(), str(bad.slice(0, 12)))
	if plans.has("s6_site_7"):
		var bare: Dictionary = (plans["s6_site_7"] as Dictionary).duplicate(true)      # (emptied of its dwellers both words come to lie in the lord's hall)
		(bare.occupants as Dictionary)["packs"] = []
		bare["digest"] = ""
		var now := out_of_reach(bare, [2])
		SitePuzzlePieces.planted_pocket = true
		var was := out_of_reach(bare, [2])
		SitePuzzlePieces.planted_pocket = false
		_ok(now.is_empty() and not was.is_empty(), "PH9 planted: on a floor nobody gets to they are named", "%s; now %s" % [str(was), str(now)])


## Every door locked with a key: is the word true that tells where the key lies? And at the first six of them what he is told,
## what is offered once it stands open, and that the stairs lead where their words say.
func _locks(world: DelveBotWorld, plans: Dictionary) -> void:
	var wrong: Array = []
	var ways := {}
	var old := 0
	var n := 0
	var doors: Array = []
	for name: String in plans:
		var deep := depth_by_the_stairs(plans[name])
		for lock: Dictionary in ((plans[name] as Dictionary).get("mission", {}) as Dictionary).get("locks", []):
			if String(lock.kind) != "key":
				continue
			n += 1
			doors.append([name, lock])
			var said := ValleySiteDungeons.where_the_key(plans[name], String(lock.id))
			if not deep.has(int(lock.level)) or not deep.has(int(lock.get("key_level", -1))):
				wrong.append("%s %s: no stair leads to one of the two (%s)" % [name, lock.id, said])
				continue
			var d := int(deep[int(lock.key_level)]) - int(deep[int(lock.level)])
			var way := "above" if d < 0 else ("below" if d > 0 else "on this level")
			ways[way] = int(ways.get(way, 0)) + 1
			old += int(way != "below")
			if not said.ends_with(" " + way + "."):
				wrong.append("%s %s: \"%s\", it lies %s" % [name, lock.id, said, way])
	_ok(wrong.is_empty() and n > 0, "PH7 %d doors locked with a key say truly where it lies" % n, "%s %s" % [str(ways), str(wrong.slice(0, 6))])
	_ok(old > 0, "PH7 planted: \"somewhere below\" at every door, as it was, is wrong", "%d of %d" % [old, n])
	var bad: Array = []
	var stairs := 0
	var sd := world.site_dungeons
	# three on a first level, three deeper down in places that were drawn, on a level a stair leads to (not a rope, a lift or a drop): only those have a stair back to ask
	var deep_ones := doors.filter(func(d: Array) -> bool: return int(d[1].level) > 0 and String((plans[d[0]] as Dictionary).get("preset", "")) == "" \
		and ((plans[d[0]] as Dictionary).get("links", []) as Array).any(func(l: Dictionary) -> bool: return String(l.kind) in ["stair", "spiral"] and int(l.to_level) == int(d[1].level)))
	var asked: Array = doors.filter(func(d: Array) -> bool: return not deep_ones.has(d)).slice(0, 3) + deep_ones.slice(0, 3)
	for dl: Array in asked:
		var name := String(dl[0])
		var lock: Dictionary = dl[1]
		_mount(world, plans[name], "lk_" + name, int(lock.level))
		var id := "lock:" + String(lock.id)
		var built: Dictionary = sd.state(1).built
		if not (built.mission_points as Dictionary).has(id):
			bad.append([name, "no lock stands there"])
			continue
		var at := sd.cell_world(1, Vector3((built.mission_points[id] as Dictionary).pos as Vector3i) + Vector3(0.5, 0.0, 0.5))
		var first := String(sd.nearest_use(1, at).get("id", ""))
		var told := String(sd.use_point(1, id, 0).get("text", ""))
		SiteDungeonSave.of(world.get(&"session")).open_lock(0, "ph_lk_" + name, String(lock.id))
		var then := String(sd.nearest_use(1, at).get("id", ""))
		if first != id or told != ValleySiteDungeons.where_the_key(plans[name], String(lock.id)) or then == id:
			bad.append([name, first, told, then])
		for l: Dictionary in (plans[name] as Dictionary).get("links", []):        # the stair as it is built: it rises to the level before
			if String((plans[name] as Dictionary).get("preset", "")) != "":        # laid out by hand, it has landings of its own
				break
			if String(l.kind) in ["stair", "spiral"] and int(l.to_level) == int(lock.level) and (built.link_points as Dictionary).has(String(l.id)):
				stairs += 1
				var rise := (built.link_points[String(l.id)] as Vector3i).y - int((built.rooms[String(l.to_room)] as Dictionary).floor_y)
				if rise < 8 or not sd.use_prompt(1, {kind = "link", id = String(l.id)}).contains("Climb"):
					bad.append([name, l.id, "rises %d" % rise, sd.use_prompt(1, {kind = "link", id = String(l.id)})])
	_ok(bad.is_empty() and not doors.is_empty() and (stairs > 0 or OS.get_environment("REALM_PZ_QUICK") == "1"), "PH7 %d locks: offered while shut, silent once open; %d stairs back lead up and say so" % [asked.size(), stairs], str(bad.slice(0, 3)))


func _bells(world: DelveBotWorld, vs: ValleySession, plans: Dictionary) -> void:
	var plan: Dictionary = plans["house_that_counts"]
	var pz := {}
	for z: Dictionary in (SiteLive.site(plan).puzzles as Dictionary).puzzles:
		if String(z.model) == "tones":
			pz = z
	var st := _mount(world, plan, "bells", int(pz.level))
	var pid := String(pz.id)
	var mel: Array = pz.params.melody
	var first := (pz.params.pitch as Array).find(mel[0])
	var wrong := -1
	for i in (pz.params.pitch as Array).size():
		if not mel.has((pz.params.pitch as Array)[i]) or int((pz.params.pitch as Array)[i]) != int(mel[1]) and int((pz.params.pitch as Array)[i]) != int(mel[0]):
			wrong = i
	var bell := func(i: int) -> Vector3: return st.thing_at(pid, "bell%d" % i)
	var w: Dictionary = st._by_id[pid]
	var out_of := func(i: int) -> Vector3:
		for p: Dictionary in w.pieces:
			if String(p.id) == "bell%d" % i:
				return Vector3((p.out as Vector2i).x, 0.0, (p.out as Vector2i).y)
		return Vector3.ZERO
	var at: Vector3 = bell.call(first) + out_of.call(first) * 0.9
	_faced(st, pid, "the bells")
	KeyChoice.planted_elbow = true
	var wrongs := _faced(st, pid, "planted")
	KeyChoice.planted_elbow = false
	_ok(wrongs > 0, "PH5 planted: with the elbow counting as before, another bell than the one he looks at rings", "%d places" % wrongs)
	var struck := st.blow(at, -(out_of.call(first) as Vector3), 0)
	_ok(struck == "%s/bell%d" % [pid, first] and int((st.state_of(pid).v as Array)[0]) == 1, "PH5 a blow rings the bell before him", "%s %s" % [struck, str(st.state_of(pid))])
	_ok(st.blow(at, out_of.call(first), 0) == "", "PH5 a blow the other way rings nothing")
	var r := st.use("%s/bell%d" % [pid, wrong], 0)
	_ok(bool(r.ok) and int((st.state_of(pid).v as Array)[0]) == 0 and String(r.text) != "", "PH5 a wrong bell begins the verse again and says so", String(r.text))
	var hit := st.struck_at((bell.call(first) as Vector3) + Vector3(0.1, 1.4, 0.0), 0)
	_ok(hit == struck and int((st.state_of(pid).v as Array)[0]) == 1, "PH5 an arrow rings it too", hit)
	# the other player: he works on, the first sees it; left and come back to: the same
	vs.record_site_dungeon_progress(1, st.site_id, "puzzle_mark", "%s=%s" % [pid, SitePuzzleHands.write(pz, {v = [2], hold = -1, force = 0})], {})
	var kept := str(st.state_of(pid))
	world.site_dungeons.unmount(1)
	world.mount(1, int(pz.level))
	st = world.site_dungeons.puzzle_stage(1)
	_ok(int((st.state_of(pid).v as Array)[0]) == 2 and str(st.state_of(pid)) == kept, "PH5 what the other did stands, also after the level was left", kept)
	# and through a save
	var save := SiteDungeonSave.of(vs)
	var d: Dictionary = JSON.parse_string(JSON.stringify(save.save_shared_dict()))
	st.use("%s/bell%d" % [pid, wrong], 0)
	save.load_shared_dict(d)
	_ok(str(st.state_of(pid)) == kept, "PH5 a save loaded in the middle has it as it was")
	for i in mel.size() - 2:
		r = st.use("%s/bell%d" % [pid, (pz.params.pitch as Array).find(mel[i + 2])], 0)
	_ok(bool(r.solved) and save.is_puzzle_solved(st.site_id, pid) and not st.points().has("%s/bell0" % pid), "PH5 the verse rung through solves it")
	# planted: a bell nobody gave words to
	var plain := _mount(world, plan, "plant", int(pz.level))
	var clean := wordless(plain)
	for w2: Dictionary in plain.works:
		for p2: Dictionary in w2.pieces:
			if String(p2.id) == "bell0":
				p2.kind = "gong"
	_ok(clean.is_empty() and wordless(plain).size() == 1, "PH4 planted: one bell without a prompt is found", str(wordless(plain)))


static func _flat(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(a.x - b.x, 0.0, a.z - b.z)


## Wherever he stands before a thing and looks at it, the key is for that thing, not for its neighbour at his elbow. (Where
## another stands in the same line of sight and nearer, that one may have it.)
func _faced(st: SitePuzzleStage, pid: String, name: String) -> int:
	var n := 0
	var no_place := 0
	var bad: Array[String] = []
	var ids: Array = st.points().keys()
	for p: Dictionary in (st._by_id[pid] as Dictionary).pieces:
		var id := "%s/%s" % [pid, String(p.id)]
		if not ids.has(id) or p.out == Vector2i.ZERO:
			continue
		var to := st.thing_at(pid, String(p.id))
		for deg: int in [-50, -25, 0, 25, 50]:
			for m: float in [0.8, 1.1, 1.4]:
				var from := to + Vector3((p.out as Vector2i).x, 0.0, (p.out as Vector2i).y).rotated(Vector3.UP, deg_to_rad(deg)) * m
				var look := (to - from).normalized()
				var hidden := false
				var inside := false                        # (nobody stands in the stone foot of the next lever)
				for o: String in ids:
					var off := (st.points()[o] as Vector3) - from
					off.y = 0.0
					if o != id and off.length() < 0.45:
						inside = true
					if o != id and off.length() < m and look.dot(off.normalized()) > 0.95:
						hidden = true
				no_place += int(inside)
				if hidden or inside:
					continue
				n += 1
				var got := String(st.nearest(from, look).get("id", ""))
				if got != id:
					bad.append("%s from %d degrees, %.1f m: %s, %.2f m from him, %.0f degrees off" % [String(p.id), deg, m, got, _flat(st.points().get(got, from), from).length(), rad_to_deg(_flat(st.points().get(got, from), from).angle_to(look))])
	if name != "planted":
		_ok(n > 20 and bad.is_empty(), "PH5 the key is for what he looks at (%s, %d places, %d more are inside the next thing)" % [name, n, no_place], "%d wrong %s" % [bad.size(), str(bad.slice(0, 5))])
	return bad.size()


## Fire at a brazier, a foe and a thing let fall on the plates.
func _other_ways(world: DelveBotWorld, plans: Dictionary) -> void:
	for model: String in ["flip_ring", "plates", "levers"]:
		for name: String in plans:
			var pz := {}
			for z: Dictionary in (SiteLive.site(plans[name]).puzzles as Dictionary).puzzles:
				if String(z.model) == model:
					pz = z
			if pz.is_empty():
				continue
			var st := _mount(world, plans[name], "o_" + name, int(pz.level))
			var pid := String(pz.id)
			if model == "levers":
				_faced(st, pid, "%s of %s" % [model, name])
			var up := Vector3(0.0, 0.94, 0.0)
			if model == "flip_ring":
				var cold := (pz.start as Array).find(0)
				var at := st.thing_at(pid, "fire%d" % cold)
				var arrow := st.struck_at(at + up, 0)
				var fire := st.struck_at(at + up, 0, "fire")
				var lit := int((st.state_of(pid).v as Array)[cold])
				var wet := st.struck_at(at + up, 0, "water")
				_ok(arrow == "" and fire != "" and lit == 1 and wet == fire and int((st.state_of(pid).v as Array)[cold]) == 0, "PH5 fire lights a cold brazier, water smothers it, a plain arrow does neither", name)
				var lamp := WeHandLight.of(world.get_parent())      # (planted by the row itself: with nothing in the hand the words are others)
				var bare := st.prompt("%s/fire%d" % [pid, cold])
				lamp.lit = 1
				var held := st.prompt("%s/fire%d" % [pid, cold])
				lamp.lit = 0
				var gone := st.prompt("%s/fire%d" % [pid, cold])
				lamp.free()
				_ok(gone == bare, "PH5 planted: the torch put out, the words are the old ones", gone)
				_ok(held != "" and held != bare and held.contains(String((SitePuzzleStage.words().get("prompts", {}) as Dictionary).get("fire.torch", "?"))), "PH5 with a torch in his hand he lights it from the torch", "%s / %s" % [bare, held])
			elif model == "levers":            # one tries the handle; the other comes later and sees the needle where it stayed
				var P: Dictionary = pz.params
				for i in int(P.n):                     # all right but the first
					if (int((pz.start as Array)[i]) != int(P.target[i])) != (i == 0):
						st.use("%s/lever%d" % [pid, i], 0)
				st.use("%s/handle0" % pid, 0)
				var stood := st.state_of(pid)
				var n := int(P.n)
				world.site_dungeons.unmount(1)
				world.mount(1, int(pz.level))
				st = world.site_dungeons.puzzle_stage(1)
				var hand: Node3D = (st._by_id[pid] as Dictionary).nodes.get("needle", null)
				var where := hand.rotation.z if hand != null else INF
				_ok(int(stood.hold) == n - 1 and is_equal_approx(where, 1.1 - 2.2 * float(n - 1) / float(n)), "PH5 the needle stays where the last try left it, for whoever comes later", "%s %d of %d, at %.2f" % [name, int(stood.hold), n, where])
			else:
				var way := SitePuzzleHands.way_from(pz, SitePuzzleHands.fresh(pz))
				var plate := func(i: int) -> Vector3: return st.thing_at(pid, String((way[i] as Array)[0]))
				var w: Dictionary = st._by_id[pid]
				st.tread(plate.call(0), 0)
				var by_thing := st.weigh(w, "thing:a", plate.call(1), false)
				var after := SitePuzzleHands.write(pz, st.state_of(pid))
				var darts := st.weigh(w, "foe", plate.call(0), true)
				_ok(not by_thing and after.begins_with(SitePuzzleModels.key((SitePuzzleHands.work(pz, {v = (pz.start as Array).duplicate(), hold = 0, force = 0}, String((way[1] as Array)[0])).s as Dictionary).v)) and darts and int(st.state_of(pid).hold) == -1,
					"PH5 a thing let fall sinks the next plate; a foe on a sunken one gets the darts and all come up", "%s %s" % [name, after])
			break


# ------------------------------------------------------------------ from the door to the end

func _played(world: DelveBotWorld, vs: ValleySession, plans: Dictionary) -> void:
	var cfg := DelveBotRun.config().duplicate(true)
	var hand: Dictionary = ((cfg.skills as Dictionary).expert as Dictionary).duplicate(true)
	hand.merge({puzzle = ["solve"], max_puzzle_len = 400, read_clues = 1.0, search = 9.0, spot_traps = 1.0, loot = 1.0, peek_dead_ends = 0.0}, true)
	(cfg.skills as Dictionary)["hands"] = hand
	cfg["_settings_doc"] = DelveBotRun.settings_doc()
	var only := OS.get_environment("REALM_PZ_ONLY")
	var save := SiteDungeonSave.of(vs)
	var left_out := OS.get_environment("REALM_PZ_FROM").to_int()
	for name: String in plans:
		if only != "" and not name.contains(only):
			continue
		left_out -= 1
		if left_out >= 0:
			continue
		if OS.get_environment("REALM_PZ_COUNT") != "" and -left_out > OS.get_environment("REALM_PZ_COUNT").to_int():
			break
		var p: Dictionary = (plans[name] as Dictionary).duplicate(true)
		p.site_id = "php_" + name
		# nobody is at home, and the place is the journey's own: where a word is cut hangs on who lives where (SitePuzzles._clue_room), so a plan
		# emptied of its dwellers had other riddles than the one a player walks into (until 1 January 2027)
		for pk: Dictionary in (p.occupants as Dictionary).packs:
			save.slay(0, p.site_id, SiteDungeonSave.pack_key(pk))
		world.site_dungeons.unmount(1)
		world.set_sites([{site_id = p.site_id, plan = p, slot = 1}])
		var t0 := Time.get_ticks_msec()
		var bot := DelveBot.new(world, p.site_id, "hands", cfg, {}, 7)
		bot.to_the_last = true
		var r := bot.run()
		var miss: Array = []
		for z: Dictionary in (SiteLive.site(p).puzzles as Dictionary).puzzles:
			var solved := save.is_puzzle_solved(p.site_id, String(z.id))
			var skipped: bool = (save.site_state(p.site_id).get("puzzles_skipped", []) as Array).has(String(z.id))
			if not solved or skipped:
				miss.append("%s %s L%d %s" % [z.id, z.family, int(z.level), z.room])
		for lock: Dictionary in (p.get("mission", {}) as Dictionary).get("locks", []):
			if not save.is_lock_open(p.site_id, String(lock.id)):
				miss.append("lock %s" % lock.id)
		var spine: Array = (p.get("mission", {}) as Dictionary).get("spine", [])
		var been := {}
		for lv: Variant in bot.mem:
			been.merge((bot.mem[lv] as Dictionary).visited)
		for room: String in spine:
			if not been.has(room):
				miss.append("never in %s" % room)
		if not miss.is_empty() and OS.get_environment("REALM_PZ_QUICK") == "1":
			for z: Dictionary in (SiteLive.site(p).puzzles as Dictionary).puzzles:
				if not save.is_puzzle_solved(p.site_id, String(z.id)):
					for lv: Variant in bot.mem:
						var on := SiteDungeonBuilder.build_level(p, int(lv))
						SitePuzzlePieces.lay(on, p, int(lv))
						var walked := SiteDungeonWalk.lint(on, p, int(lv))
						print("    WALK level %s: %s" % [str(lv), str(walked.violations)])
						var grid := SiteDungeonWalk.Grid.new(on, p, int(lv), {})
						var o: Vector3i = on.origin
						grid.flood(grid.nearest((on.entrance_pos as Vector3i) - o, 12))
						for wk: Dictionary in on.get("works", []):
							for pc: Dictionary in wk.get("pieces", []):
								if String(wk.id) == String(z.id):
									print("    PIECE level %s %s" % [str(lv), str(pc).left(500)])
									var spot := Vector3i((pc.at as Vector3).floor())
									var by := {}
									for rad: int in [6, 10, 14, 18, 24, 32, 48]:
										for dy: int in [4, 12, 40]:
											if grid.near(spot, rad, dy):
												by["%d/%d" % [rad, dy]] = true
									print("    BODY comes within (voxels across / up or down) %s of %s" % [str(by.keys()), pc.id])
						if int(lv) == int(z.level):
							for c: Dictionary in z.get("clues", []):
								print("    ROOM %s as built %s" % [c.room, str((on.rooms as Dictionary).get(String(c.room), {})).left(500)])
					var read: Array = save.slot_state(0, p.site_id).get("clues_read", [])
					for lv2: Variant in bot.mem:
						print("    HE HAS level %s: read %s" % [str(lv2), str(((bot.mem[lv2] as Dictionary).read as Dictionary).keys().filter(func(k: Variant) -> bool: return str(k).contains("thing:") or str(k).contains("puzzle:")))])
					print("    UNSOLVED %s: clues %s; read %s; told %s; was in %s" % [str(z).left(1600), str(z.get("clues", [])), str(read), str(SiteLive.told(z, read)),
						str((z.get("clues", []) as Array).map(func(c: Dictionary) -> String: return "%s:%s" % [c.room, (bot.mem.get(int(c.level), {}) as Dictionary).get("visited", {}).has(String(c.room))]))])
			print("    ended %s; %s" % [String(r.ended), "\n      ".join(PackedStringArray((r.notes as Array).map(func(x: Variant) -> String: return str(x).left(700))))])
		_ok(miss.is_empty() and int(r.rooms_seen) > 0, "PH6 %s %s: %d puzzles, %d rooms, %.0f min" % [name, String(p.get("kind", "")), int(r.puzzles_solved), int(r.rooms_seen), float(r.minutes)],
			"%s %s (%d ms)" % [str(miss.slice(0, 8)), str((r.notes as Array).filter(func(x: String) -> bool: return x.contains("puzzle") or x.contains("got at") or x.contains("words")).slice(0, 6)) if not miss.is_empty() else "", Time.get_ticks_msec() - t0])
