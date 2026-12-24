class_name SiteLive
extends RefCounted
## What lane S puts in a live site level (cloud S; docs/cloud/s/REACH.md "Hooks"): the clue, lore, shortcut-mark,
## cache and puzzle points of a level, their prompts, and what using one does. Pure: the caller (ValleySiteDungeons)
## sends the returned steps over the CommandBus (site_dungeon_progress: read_clue, solve_puzzle, skip_puzzle, and the
## mission's own take_key / open_lock / loot_reward when a solved puzzle gives what it guarded). Puzzle progress
## between moves lives with the caller per site (`puzzle_state`); solved and skipped puzzles and the clues each
## player read are saved (SiteDungeonSave, DUNG chunk).

static var _cache := {}
static var _mutex := Mutex.new()
## One plan at a time: several workers prepare levels at once, and the engine's operator cache is not safe the first time
## two threads meet the same untyped operator (tools/op_lint, coming with trial). The rooms' furnishing, clues and
## puzzles are only ever made in here.
static var _build := Mutex.new()


## {furnish, secrets, puzzles} of a plan, cached by its digest.
static func site(plan: Dictionary) -> Dictionary:
	var key := String(plan.get("digest", ""))
	_mutex.lock()
	var have: Variant = _cache.get(key) if key != "" else null
	_mutex.unlock()
	if have is Dictionary:
		return have
	_build.lock()
	_mutex.lock()
	have = _cache.get(key) if key != "" else null      # somebody made it while this one waited
	_mutex.unlock()
	if have is Dictionary:
		_build.unlock()
		return have
	var out := _make(plan, key)
	_build.unlock()
	return out


static func _make(plan: Dictionary, key: String) -> Dictionary:
	var f := SiteFurnish.furnish(plan)
	var out := {furnish = f, secrets = SiteSecrets.plan_secrets(plan, f), puzzles = SitePuzzles.generate(plan)}
	if key != "":
		_mutex.lock()
		if _cache.size() > 32:
			_cache.clear()
		_cache[key] = out
		_mutex.unlock()
	return out


## Level `level`'s points: id -> {kind: "clue"|"lore"|"mark"|"puzzle", pos: Vector3i (level voxels, floor), room,
## text, ref (clue / lore / puzzle id)}. Rumours have no point (they are told in the settlement).
static func points(plan: Dictionary, level: int) -> Dictionary:
	var S := site(plan)
	var out := {}
	var sec: Dictionary = S.secrets
	for c: Dictionary in sec.get("clues", []):
		if int(c.level) != level or not (c.get("pos") is Vector3):
			continue
		out["clue:" + String(c.id)] = {kind = "clue", pos = Vector3i((c.pos as Vector3).round()), room = String(c.room), text = String(c.text), ref = String(c.id)}
	for l: Dictionary in sec.get("lore", []):
		if int(l.level) == level:
			out["lore:" + String(l.id)] = {kind = "lore", pos = Vector3i((l.pos as Vector3).round()), room = String(l.room), text = String(l.text), ref = String(l.id),
				reveals = String(l.get("reveals", ""))}
	var sc: Dictionary = sec.get("shortcut", {})
	if not sc.is_empty() and int(sc.level) == level:
		out["mark:shortcut"] = {kind = "mark", pos = Vector3i((sc.pos as Vector3).round()), room = String(sc.mark_room), text = String(sc.text), ref = "shortcut"}
	var rooms: Dictionary = ((plan.get("levels", []) as Array)[level] as Dictionary).get("rooms", {}) if level < (plan.get("levels", []) as Array).size() else {}
	for pz: Dictionary in (S.puzzles as Dictionary).get("puzzles", []):
		if int(pz.level) != level or not rooms.has(String(pz.room)):
			continue
		var r: Dictionary = rooms[String(pz.room)]
		var lo := SiteFurnish._v3(r.lo)
		var hi := SiteFurnish._v3(r.hi)
		out["puzzle:" + String(pz.id)] = {kind = "puzzle", pos = Vector3i(roundi((lo.x + hi.x) * 0.5), int(r.get("floor_y", lo.y)), roundi((lo.z + hi.z) * 0.5)),
			room = String(pz.room), text = SitePuzzles.line(String((pz.text as Dictionary).intro), (pz.text as Dictionary).get("args", {})), ref = String(pz.id)}
	return out


static func prompt(p: Dictionary, solved := false) -> String:
	match String(p.get("kind", "")):
		"clue", "mark": return "[@interact] Look closer"
		"lore": return "[@interact] Read it"
		"puzzle": return "[@interact] Look at the mechanism" if not solved else "[@interact] Look at it (solved)"
	return "[@interact] Use"


static func puzzle_of(plan: Dictionary, pid: String) -> Dictionary:
	for pz: Dictionary in (site(plan).puzzles as Dictionary).get("puzzles", []):
		if String(pz.id) == pid:
			return pz
	return {}


## Using point `p` with `action` ("" = look; for a puzzle a verb of its `actions`, "force", "skill:<total>",
## "cast:<tag>", "reset", or "skip[:<method>]"). `puzzle_state` is the caller's live copy of the puzzle ({} = fresh).
## Returns {ok, text, steps: [[action, arg]], puzzle (the updated copy, puzzles only), solved, events, verbs}.
static func use(plan: Dictionary, p: Dictionary, action: String, puzzle_state: Dictionary = {}, items: Array = []) -> Dictionary:
	var kind := String(p.get("kind", ""))
	if kind != "puzzle":
		var steps: Array = [["read_clue", String(p.ref)]]
		return {ok = true, text = String(p.text), steps = steps, puzzle = {}, solved = false, events = [], verbs = [], reveals = String(p.get("reveals", ""))}
	var pz: Dictionary = puzzle_state if not puzzle_state.is_empty() else puzzle_of(plan, String(p.ref))
	if pz.is_empty():
		return {ok = false, text = "", steps = [], puzzle = {}, solved = false, events = [], verbs = []}
	var verbs: Array = SitePuzzleModels.moves(String(pz.model), pz.params, (pz.state as Dictionary).v)
	if action == "":
		var lines: Array[String] = [String(p.text)]
		for c: Dictionary in pz.get("clues", []):
			if String(c.room) == String(pz.room):
				lines.append(SitePuzzles.clue_line(plan, c))
		return {ok = true, text = " ".join(lines), steps = [], puzzle = pz, solved = bool((pz.state as Dictionary).solved), events = [], verbs = verbs + (pz.actions as Array)}
	var r: Dictionary
	var skipped := false
	if action == "skip" or action.begins_with("skip:"):
		r = SitePuzzles.skip(pz, action.substr(5) if action.begins_with("skip:") else "", items)
		skipped = true
	else:
		r = SitePuzzles.act(pz, action)
	var out := {ok = bool(r.ok), text = "", steps = [], puzzle = r.puzzle, solved = bool(r.solved), events = r.events, verbs = verbs}
	if bool(r.solved) and not bool((pz.state as Dictionary).solved):
		out.text = SitePuzzles.line(String((pz.text as Dictionary).solved), (pz.text as Dictionary).get("args", {}))
		out.steps = solved_steps(pz, skipped)
	return out


## What the bus is told when puzzle `pz` is solved (or got round at its price): the puzzle, and what it guarded is given: the
## key of its lock, the lever pulled, the reward opened.
static func solved_steps(pz: Dictionary, skipped: bool) -> Array:
	var steps: Array = [["skip_puzzle" if skipped else "solve_puzzle", String(pz.id)]]
	var op: Dictionary = pz.get("opens", {})
	match String(op.get("kind", "")):
		"key": steps.append(["take_key", String(op.lock)])
		"lever": steps.append(["open_lock", String(op.lock)])
		"reward": steps.append(["loot_reward", String(pz.room)])
	return steps
