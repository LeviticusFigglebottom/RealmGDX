extends SceneTree
## Nobody is shut in below. The key is the way up only at the foot of the stair he came down by, so from every place a
## player can walk to he must be able to walk back to it.
##   WB1  the Hollowbone Barrow, SEEDS of it: from every cell he can reach, the hero's room among them, back to the entrance
##   WB2  every other kind of dungeon, two of each, every level: from every cell back to where that level begins, and from
##        there to every stair of the level
## A walk goes up a step of DungeonWalkability.STEP and down one of STEP + 2, so a way down is not always a way back.
## Plant (`-- plant=ledge`, must go red): one place two metres across is set 6 voxels down.
## Run: godot --headless --path game --script res://world/dungeons/tests/test_way_back.gd -- [--seeds N] [--kinds a,b|none]

const UP := DungeonWalkability.STEP
const DOWN := DungeonWalkability.STEP + 2

var _pass := 0
var _fail := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	_pass += 1 if cond else 0
	_fail += 0 if cond else 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", id, what])


## The cells of `reach` a player cannot walk back from to the one of them nearest `to`: [count, one of them].
static func lost(reach: Dictionary, to: Vector3i) -> Array:
	var cols := {}
	var start := Vector3i(-1, -1, -1)
	var near := 1 << 40
	for p: Vector3i in reach:
		var c := Vector2i(p.x, p.z)
		if not cols.has(c):
			cols[c] = []
		(cols[c] as Array).append(p.y)          # a packed array behind `as` is a copy: what is appended to it is lost
		var d := (p - to).length_squared()
		if d < near:
			near = d
			start = p
	var back := {start: true}
	var q: Array[Vector3i] = [start]
	var h := 0
	while h < q.size():
		var p := q[h]
		h += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var c := Vector2i(p.x, p.z) + d
			if not cols.has(c):
				continue
			for y: int in (cols[c] as Array):
				if p.y - y > UP or y - p.y > DOWN:         # from there to here
					continue
				var n := Vector3i(c.x, y, c.y)
				if not back.has(n):
					back[n] = true
					q.append(n)
	if back.size() == reach.size():
		return [0, start]
	for p: Vector3i in reach:
		if not back.has(p):
			return [reach.size() - back.size(), p]
	return [0, start]


## The plant: a round place in the middle of the reached floor lies 6 voxels lower (down is a step, up is not).
static func _sink(reach: Dictionary, keep_from: Vector3i) -> Dictionary:
	var at := Vector3i.ZERO
	var far := -1
	for p: Vector3i in reach:
		var d := (p - keep_from).length_squared()
		if d > far:
			far = d
			at = p
	var out := {}
	for p: Vector3i in reach:
		out[p - Vector3i(0, 6, 0) if Vector2(p.x - at.x, p.z - at.z).length() < 16.0 and absi(p.y - at.y) < 4 else p] = true
	return out


func _run() -> void:
	print("=== test_way_back ===")
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[args.find("--seeds") + 1]) if args.has("--seeds") else 8
	var plant := args.has("plant=ledge")
	var jobs: Array = []
	for i in seeds:
		jobs.append({kind = "", seed = 4001 if i == 0 else 1000 + i * 7919})
	var kinds: Array = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	kinds.sort()
	if args.has("--kinds"):
		var want := args[args.find("--kinds") + 1].split(",")
		kinds = kinds.filter(func(k: String) -> bool: return want.has(k))
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var rules := SiteDungeonPlanner.rules()
	var themes := SiteDungeonPlanner.theme_kinds()
	SiteDungeonBuilder.species_family("")
	for kind: String in kinds:
		for i in 2:
			var seed := 1000 + (i + 1) * 7919
			var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "w%d" % seed, seed = seed, kind = kind, tier = 2 + i * 3, biome = "mixed_forest"}), knobs, rules, themes)
			for level in (p.levels as Array).size():
				jobs.append({kind = kind, seed = seed, plan = p, level = level})
	var res: Array = []
	res.resize(jobs.size())
	for i in jobs.size():
		var j: Dictionary = jobs[i]
		var reach: Dictionary = {}
		var from := Vector3i.ZERO
		if String(j.kind) == "":
			var built := DungeonGrammar.build(BarrowHalls.plan_for(int(j.seed), &"lakeland", &"reliquary"), null, Vector3i.ZERO)
			var l := DungeonWalkability.lint(built, {keep_reach = true})
			reach = l.get("reach", {})
			from = built.entrance_pos
			j["whole"] = bool(l.ok)
		else:
			var b := SiteDungeonBuilder.build_level(j.plan, int(j.level))
			var w := SiteDungeonWalk.lint(b, j.plan, int(j.level), {keep_reach = true})
			reach = w.get("reach", {})
			from = b.entrance_pos
			j["whole"] = bool(w.ok)
		res[i] = lost(_sink(reach, from) if plant else reach, from) + [reach.size()]
	var by := {}
	for i in jobs.size():
		var k := String((jobs[i] as Dictionary).kind)
		if not by.has(k):
			by[k] = {n = 0, cells = 0, bad = ""}
		var row: Dictionary = by[k]
		row.n = int(row.n) + 1
		row.cells = int(row.cells) + int(res[i][2])
		if (int(res[i][0]) > 0 or int(res[i][2]) == 0 or not bool((jobs[i] as Dictionary).whole)) and String(row.bad) == "":
			row.bad = "seed %d level %d: %d cells without a way back, one at %s; walk clean %s" % [int(jobs[i].seed), int(jobs[i].get("level", 0)), int(res[i][0]), str(res[i][1]), str(jobs[i].whole)]
	for k: String in by:
		var row: Dictionary = by[k]
		_ok("WB1" if k == "" else "WB2", String(row.bad) == "", "%s: %d built, %d cells, a way back from each%s" % ["the barrow" if k == "" else k, int(row.n), int(row.cells), "" if String(row.bad) == "" else " -- NOT: " + String(row.bad)])
	print("SUMMARY test_way_back: %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
