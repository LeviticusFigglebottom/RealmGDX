extends SceneTree
## Site dungeon puzzles (docs/cloud/s/PUZZLES.md): plans dungeons of all 25 kinds at tiers 1-6 over several seeds,
## generates their puzzles, and proves every one honest with SitePuzzleSolver.check: a non-skip way that, replayed
## through SitePuzzles.act by player commands only, ends solved; the logic way the shortest the search finds; a priced
## skip that always opens; a force, skill or magic way on every main-way puzzle; every clue and key in a room reached
## before the puzzle. Also: every family appears, grades spread over 1..5, the same plan gives the same puzzles, the
## plan itself (its digest) is untouched, every text key is in the theme, and planted faults (an unsolvable mirror
## grid, a clue behind its own puzzle, a main-way puzzle without another way, a puzzle without a skip) are caught.
## godot --headless --path game --script res://world/dungeons/tests/test_site_puzzles.gd [-- --seeds N]

var _pass := 0
var _fail := 0
var SEEDS := 6


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--seeds")
	if i >= 0 and i + 1 < args.size():
		SEEDS = int(args[i + 1])
	call_deferred("_run")


func _rec(kind: String, seed: int, tier: int, biome := "mixed_forest") -> Dictionary:
	return SiteDungeonRecord.from_dict({site_id = "d%d" % seed, seed = seed, kind = kind, tier = tier, biome = biome})


func _canon(d: Dictionary) -> String:
	return JSON.stringify(SiteDungeonPlanner.to_json_safe(d), "", true)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== SITE DUNGEON PUZZLES ===")
	var RU := SiteDungeonPlanner.rules()
	var TH := SiteDungeonPlanner.theme_kinds()
	var PR := SitePuzzles.rules()
	var PT := SitePuzzles.theme()
	_ok("P0", not PR.is_empty() and not PT.is_empty() and (PT.families as Dictionary).size() >= 12,
		"puzzle rules and theme families load (>= 12 families)", "%d families" % (PT.get("families", {}) as Dictionary).size())
	var models := {}
	for f: String in (PT.families as Dictionary).keys():
		models[String(PT.families[f].model)] = true
	_ok("P1", models.size() >= 12 and (PR.models as Dictionary).size() >= models.size() + 1,
		"families use >= 12 distinct models, all known to the core rules", str(models.keys()))
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var kinds: Array = (TH.kinds as Dictionary).keys()
	kinds.sort()
	var fams := {}
	var grades := {}
	var vias := {}
	var n_pz := 0
	var n_plans := 0
	var ms_plans := 0
	var n_main := 0
	var bad: Array[String] = []
	var nondet := ""
	var touched := ""
	var missing_text := {}
	var unresolved := ""
	var replay_bad := ""
	var lens := {}
	var keep_plan: Dictionary = {}
	var keep_spine_plan: Dictionary = {}
	for kind: String in kinds:
		var t_kind := Time.get_ticks_msec()
		var kind_pz := 0
		for tier in range(1, 7):
			for s in SEEDS:
				var seed := 5000 + s * 7919 + tier * 131
				var t_plan := Time.get_ticks_msec()
				var p := SiteDungeonPlanner.plan(_rec(kind, seed, tier), knobs, RU, TH)
				ms_plans += Time.get_ticks_msec() - t_plan
				if s % 2 == 0:                 # half as a plan of today (its mark, SitePuzzles.REV), half as one of before
					p["rev"] = SitePuzzles.REV
					p.digest = SiteDungeonPlanner.digest(p)
				n_plans += 1
				var before := _canon(p)
				var doc := SitePuzzles.generate(p)
				if _canon(p) != before or SiteDungeonPlanner.digest(p) != String(p.digest):
					touched = "%s seed %d tier %d" % [kind, seed, tier]
				if s == 0 and _canon(SitePuzzles.generate(p)) != _canon(doc):
					nondet = "%s seed %d tier %d" % [kind, seed, tier]
				var chk := SitePuzzleSolver.check(p, doc)
				for v: String in chk.violations:
					if bad.size() < 12:
						bad.append("%s/%d/t%d %s" % [kind, seed, tier, v])
				for pz: Dictionary in doc.puzzles:
					n_pz += 1
					kind_pz += 1
					fams[String(pz.family)] = int(fams.get(String(pz.family), 0)) + 1
					grades[int(pz.grade)] = int(grades.get(int(pz.grade), 0)) + 1
					lens[String(pz.model)] = maxi(int(lens.get(String(pz.model), 0)), int(pz.length))
					if bool(pz.main):
						n_main += 1
					for sol: Dictionary in pz.solutions:
						vias[String(sol.via)] = int(vias.get(String(sol.via), 0)) + 1
					# replay the solver's own shortest path through act, one player command at a time
					var sv: Dictionary = (chk.ways as Dictionary)[String(pz.id)]
					if bool(sv.ok) and not SitePuzzleSolver.replay(pz, sv.path) and replay_bad == "":
						replay_bad = "%s %s" % [pz.id, pz.family]
					for c: Dictionary in pz.clues:
						var ln := SitePuzzles.clue_line(p, c)
						if ln.contains("{") and unresolved == "":
							unresolved = "%s: %s" % [c.key, ln]
				for k: String in SitePuzzles.text_keys(doc):
					if not (PT.text as Dictionary).has(k):
						missing_text[k] = true
				if keep_plan.is_empty() and tier >= 3:
					keep_plan = p
				if keep_spine_plan.is_empty() and tier >= 4 and (p.mission.spine as Array).size() >= 5:
					keep_spine_plan = p
		print("    %s: %d puzzles, %d ms" % [kind, kind_pz, Time.get_ticks_msec() - t_kind])
	_ok("S1", bad.is_empty(), "%d plans, %d puzzles: every one proved (solvable, shortest, skip, main-way alternative, clues before)" % [n_plans, n_pz],
		str(bad) if not bad.is_empty() else "")
	_ok("S2", replay_bad == "", "the solver's shortest path, replayed through act(), reaches solved for every puzzle", replay_bad)
	var all_f := SitePuzzles.drawn(PT)                           # (one marked `by_hand` is laid by an author, never drawn)
	all_f.sort()
	var absent: Array = []
	for f: String in all_f:
		if not fams.has(f):
			absent.append(f)
	_ok("S3", absent.is_empty(), "every family a planner may draw appears", "missing %s" % str(absent) if not absent.is_empty() else str(fams))
	var gs: Array = grades.keys()
	gs.sort()
	_ok("S4", grades.size() >= 5, "grades spread over 1..5", str(grades))
	_ok("S5", nondet == "", "same plan -> same puzzles", nondet)
	_ok("S6", touched == "", "generate() leaves the plan and its digest untouched", touched)
	_ok("S7", missing_text.is_empty(), "every text key the puzzles use is in the theme", str(missing_text.keys().slice(0, 6)))
	_ok("S8", unresolved == "", "every clue line resolves its tokens", unresolved)
	_ok("S9", vias.has("logic") and vias.has("knowledge") and vias.has("force") and vias.has("skill") and vias.has("magic"),
		"ways through: logic, knowledge, force, skill and magic all occur", str(vias))
	_ok("S10", n_main > 0, "some puzzles sit on the main way (each checked for another way)", "%d main of %d" % [n_main, n_pz])
	print("    longest logic solution per model: %s" % str(lens))

	_then()

	# ---- the player API
	var P := keep_plan
	var opens := SitePuzzles._opens(P)
	var any_room := _off_spine_room(P)
	var R := SiteRng.new(99, 7)
	var lk := SitePuzzles.build(P, any_room, "many_way_lock", "t_lock", R.fork(1), PR, PT, opens)
	var r1 := SitePuzzles.act(lk, "use_key")
	_ok("A1", not bool(r1.ok) and not bool(r1.solved), "an illegal command (use a key not held) does nothing")
	var r2 := SitePuzzles.act(lk, "skill:1")
	_ok("A2", bool(r2.ok) and not bool(r2.solved) and String(r2.events[0].kind) == "skill_fail", "a failed skill roll makes noise and leaves it shut")
	var r3 := SitePuzzles.act(lk, "skill:%d" % int(lk.alts.skill.dc))
	_ok("A3", bool(r3.solved) and String(r3.state.via) == "skill", "a skill roll at the dc opens it (via skill)")
	var r4 := SitePuzzles.act(lk, "cast:%s" % String(lk.alts.magic.tags[0]))
	var r4b := SitePuzzles.act(lk, "cast:nothing")
	_ok("A4", bool(r4.solved) and not bool(r4b.solved), "a spell of the right tag opens it, any other does nothing")
	var ms := SitePuzzles.build(P, any_room, "mirror_beam", "t_beam", R.fork(2), PR, PT, opens)
	var item_m := ""
	for m: String in (ms.skip.methods as Dictionary).keys():
		if (ms.skip.methods[m].price as Dictionary).has("item"):
			item_m = m
	var s1 := SitePuzzles.skip(ms, item_m)
	var s2 := SitePuzzles.skip(ms, item_m, [String(ms.skip.methods[item_m].price.item)])
	var s3 := SitePuzzles.skip(ms)
	_ok("A5", item_m != "" and not bool(s1.solved) and bool(s2.solved) and bool(s3.solved) and not (s3.price as Dictionary).is_empty(),
		"skip: an item method needs the item, the default method opens and charges its price", str(s3.price))
	var mv: Array = SitePuzzleModels.moves(String(ms.model), ms.params, ms.state.v)
	var moved: Dictionary = SitePuzzles.act(ms, String(mv[0])).puzzle
	var back: Dictionary = SitePuzzles.act(moved, "reset").puzzle
	_ok("A6", (back.state.v as Array) == (ms.start as Array) and (moved.state.v as Array) != (ms.start as Array), "reset returns the start state (no softlock)")

	# ---- planted faults the checker must reject
	# F1: an unsolvable mirror grid (the receiver where no setting of the mirrors sends the beam), other ways removed
	var f1 := ms.duplicate(true)
	var exits := {}
	var m := (f1.params.mirrors as Array).size()
	for bits in 1 << m:
		var v: Array = []
		for k in m:
			v.append((bits >> k) & 1)
		var e: Array = SitePuzzleModels.beam_exit(f1.params, v)
		if not e.is_empty():
			exits["%s%d" % [e[0], int(e[1])]] = true
	var dead := []
	for side: String in ["n", "e", "s", "w"]:
		for k in maxi(int(f1.params.w), int(f1.params.h)):
			if dead.is_empty() and not exits.has("%s%d" % [side, k]) and k < (int(f1.params.w) if side in ["n", "s"] else int(f1.params.h)):
				dead = [side, k]
	f1.params.recv = dead
	f1.alts = {}
	f1.solutions = (f1.solutions as Array).filter(func(x: Dictionary) -> bool: return String(x.via) == "logic")
	var c1 := SitePuzzleSolver.check(P, {puzzles = [f1]})
	_ok("F1", not dead.is_empty() and not bool(SitePuzzleSolver.solve(f1).ok) and _has(c1.violations, "UNSOLVABLE:"),
		"planted: an unsolvable mirror grid is rejected", str(c1.violations))
	# F2: a clue placed behind its own puzzle (in a room reached only through the puzzle's room)
	var SP := keep_spine_plan
	var spine: Array = SP.mission.spine
	var f2room := ""
	var behind := ""
	for i in range(1, spine.size() - 1):
		var reach := SitePuzzleSolver.before_rooms(SP, String(spine[i]))
		for j in range(i + 1, spine.size()):
			if not reach.has(String(spine[j])):
				f2room = String(spine[i])
				behind = String(spine[j])
				break
		if f2room != "":
			break
	var f2 := SitePuzzles.build(SP, f2room, "history_seal", "t_seal", R.fork(3), PR, PT)
	var c2ok := SitePuzzleSolver.check(SP, {puzzles = [f2]})
	(f2.clues as Array)[0].room = behind
	var c2 := SitePuzzleSolver.check(SP, {puzzles = [f2]})
	_ok("F2", f2room != "" and bool(c2ok.ok) and _has(c2.violations, "CLUE_BEHIND_PUZZLE:"),
		"planted: a clue behind its own puzzle is rejected (the honest one passes)", "%s behind %s: %s" % [behind, f2room, str(c2.violations)])
	# F3: a main-way puzzle with no force, skill or magic way
	var f3 := SitePuzzles.build(SP, f2room, "pressure_plates", "t_plates", R.fork(4), PR, PT)
	var c3ok := SitePuzzleSolver.check(SP, {puzzles = [f3]})
	f3.alts = {}
	f3.solutions = (f3.solutions as Array).filter(func(x: Dictionary) -> bool: return String(x.via) in ["logic", "knowledge"])
	var c3 := SitePuzzleSolver.check(SP, {puzzles = [f3]})
	_ok("F3", bool(f3.main) and bool(c3ok.ok) and _has(c3.violations, "SPINE_NO_ALT:"),
		"planted: a main-way puzzle without another way is rejected", str(c3.violations))
	# F4: a puzzle without a skip (or one that only costs an item)
	var f4 := ms.duplicate(true)
	for k: String in (f4.skip.methods as Dictionary).keys():
		f4.skip.methods[k].price = {item = "light_source"}
	var c4 := SitePuzzleSolver.check(P, {puzzles = [f4]})
	_ok("F4", _has(c4.violations, "NO_SKIP:"), "planted: a puzzle whose only skips need an item is rejected", str(c4.violations))

	var ms_total := Time.get_ticks_msec() - t0 - ms_plans      # (T1: what it always counted; the 3320 throws below are not in it)
	# S12: whatever a model's dice throw, its start has a way by thought. One spire in seeds 1 to 12 had dials no turning could
	# bring home: the throw had come out solved, and one ring was then moved without the ring it is linked to.
	var no_way: Array = []
	var throws := 0
	var tight := 0
	for mo: String in ["rings", "flip_ring", "balance", "beam", "tones", "lineage", "seal", "plates", "levers", "pipes", "push", "pools"]:
		for c5 in range(1, 6):
			for t5 in (400 if mo == "rings" else 24):
				var g5 := SitePuzzles._gen(mo, P, c5, SiteRng.new(9100 + t5, c5), PT)
				throws += 1
				var one := {model = mo, params = g5.params, state = {v = g5.v}}
				if mo == "rings" and (g5.v as Array).count(1) > 0:
					var alone: Array = (g5.v as Array).map(func(_x: Variant) -> int: return 0)
					alone[0] = 1
					tight += int(not bool(SitePuzzleSolver.solve({model = mo, params = g5.params, state = {v = alone}}).ok))
				if not bool(SitePuzzleSolver.solve(one).ok) or SitePuzzleModels.goal(mo, g5.params, g5.v):
					no_way.append("%s c%d t%d" % [mo, c5, t5])
	_ok("S12", no_way.is_empty(), "%d throws of 12 models: each starts unsolved and has a way" % throws, str(no_way.slice(0, 8)))
	var f12 := SitePuzzles.build(SP, f2room, "star_dials", "t_dials", R.fork(5), PR, PT)
	var c12ok := SitePuzzleSolver.check(SP, {puzzles = [f12]})
	f12.params = {positions = 4, links = [1, 0]}
	f12.state.v = [1, 0]
	f12.start = [1, 0]
	f12.solutions = (f12.solutions as Array).filter(func(x: Dictionary) -> bool: return String(x.via) != "logic")
	var c12 := SitePuzzleSolver.check(SP, {puzzles = [f12]})
	_ok("F12", bool(c12ok.ok) and _has(c12.violations, "NO_LOGIC_WAY:") and tight > 0,
		"planted: two linked rings, one of them moved alone, are rejected (%d of the throws would be so)" % tight, str(c12.violations))

	print("  sample: %s" % _sample(P))
	# The riddles' own time. The plans they are dealt into are another suite's (test_site_dungeon_plan): since the floor of
	# content (23 December) a site is drawn up to 36 times over, more than a third of what this row then counted.
	_ok("T1", ms_total < 90000, "the riddles' own runtime under 90 s", "%d ms, beside %d ms for the plans" % [ms_total, ms_plans])
	print("=== %d passed, %d failed ===" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


const THEN := "res://world/dungeons/tests/fixtures/old_form_plans.json"


## Five plans made before 2026-12-23 (frozen: what the riddles read of a plan) and the riddles they had then, by the
## planner and the riddles of 3b64c044e. Somebody may stand in such a place: its riddles never move.
func _then() -> void:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(THEN))
	var D: Dictionary = v if v is Dictionary else {}
	var moved: Array = []
	var new_ones := 0
	for k: String in D.keys():
		var p: Dictionary = D[k].plan
		if JSON.stringify(_said(p)) != JSON.stringify(D[k].riddles):
			moved.append(k)
		var q := p.duplicate(true)
		q["rev"] = SitePuzzles.REV
		var r := p.duplicate(true)
		r.mission["own"] = {id = "x", room = "L0R01", level = 0}
		new_ones += int(JSON.stringify(_said(q)) != JSON.stringify(D[k].riddles) and _said(q) == _said(r))
	_ok("S11", D.size() == 5 and moved.is_empty(), "a plan of before, without a mark, has the riddles it had", str(moved))
	_ok("F11", new_ones == D.size(), "planted: marked, or dealt a thing of its own, the same plan has today's", "%d of %d" % [new_ones, D.size()])


static func _said(p: Dictionary) -> Array:
	var out: Array = []
	for z: Dictionary in SitePuzzles.generate(p).puzzles:
		out.append([z.id, z.family, z.room, (z.clues as Array).map(func(c: Dictionary) -> String: return String(c.room)), str(z.start), float(z.grade)])
	return JSON.parse_string(JSON.stringify(out))


func _has(vs: Array, prefix: String) -> bool:
	for v: String in vs:
		if v.begins_with(prefix):
			return true
	return false


func _off_spine_room(p: Dictionary) -> String:
	var spine: Array = p.mission.spine
	for L: Dictionary in p.levels:
		var ids: Array = (L.rooms as Dictionary).keys()
		ids.sort()
		for id: String in ids:
			if not spine.has(id) and String(L.rooms[id].role) in ["room", "side", "reward"]:
				return id
	return String(spine[1])


func _sample(p: Dictionary) -> String:
	var doc := SitePuzzles.generate(p)
	if (doc.puzzles as Array).is_empty():
		return "(none)"
	var pz: Dictionary = doc.puzzles[0]
	var lines: Array = [SitePuzzles.line(String(pz.text.name)), "grade %d" % int(pz.grade), "room %s" % pz.room]
	for c: Dictionary in pz.clues:
		lines.append("clue in %s: %s" % [c.room, SitePuzzles.clue_line(p, c)])
	return " | ".join(PackedStringArray(lines))
