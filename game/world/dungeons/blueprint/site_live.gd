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
	if key != "":
		key += "|%d" % SitePuzzles.rev(plan)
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
	var out := {furnish = f, secrets = SiteSecrets.plan_secrets(plan, f), puzzles = SitePuzzles.generate(plan), points = {}}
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
	_mutex.lock()                           # (asked for every frame by the interact prompt; read only)
	var had: Variant = (S.points as Dictionary).get(level)
	_mutex.unlock()
	if had is Dictionary:
		return had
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
	# (what a riddle needs to be told, cut in another room, and a key that hangs there: SitePuzzlePieces stands them)
	out.merge(SiteOwnThings.point(plan, level, func(rid: String) -> Vector3i: return _free_spot(S, plan, level, rid, out)))
	_mutex.lock()
	(S.points as Dictionary)[level] = out
	_mutex.unlock()
	return out


## The save's name for "this player has read what riddle `pz` needs in room `rid`" (clues_read).
static func far_ref(pz: Dictionary, rid: String) -> String:
	return "riddle:%s:%s" % [String(pz.id), rid]


const APART := 28.0                   # voxels between two points one reads or works: nearer, only one could be used


## Where in room `rid` one more point goes: its clue spot farthest from the points already in it (`have`); when all of
## them are taken, a place a third of the way from its middle to a corner.
static func _free_spot(S: Dictionary, plan: Dictionary, level: int, rid: String, have: Dictionary) -> Vector3i:
	var fl: Array = (S.furnish as Dictionary).get("levels", [])
	var fr: Dictionary = (fl[level] as Dictionary).get("rooms", {}) if level < fl.size() else {}
	var best := Vector3i.ZERO
	var bd := -1.0
	var at: Array = SiteSecrets.spots_of(fr, plan.levels[level], rid).map(func(sp: Dictionary) -> Vector3i: return Vector3i((sp.pos as Vector3).round()))
	var spots := at.size()
	var r: Dictionary = ((plan.levels[level] as Dictionary).rooms as Dictionary)[rid]
	var lo := SiteFurnish._v3(r.lo)
	var hi := SiteFurnish._v3(r.hi)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		at.append(Vector3i(roundi((lo.x + hi.x) * 0.5 + q.x * (hi.x - lo.x) * 0.3), int(r.get("floor_y", lo.y)), roundi((lo.z + hi.z) * 0.5 + q.y * (hi.z - lo.z) * 0.3)))
	for i in at.size():
		if i == spots and bd >= APART:
			break
		var p: Vector3i = at[i]
		var d := 1e9
		for o: Dictionary in have.values():
			if String(o.room) == rid:
				d = minf(d, Vector3(p - (o.pos as Vector3i)).length())
		if d > bd:
			bd = d
			best = p
	return best


## Has the reader of `read` (clue refs) been told all riddle `pz` needs? True for one that needs nothing from another room.
## A stone read is "<riddle>/clue<n>" (SitePuzzleStage); a key that hangs elsewhere is nothing to read.
static func told(pz: Dictionary, read: Array) -> bool:
	for rid: String in SitePuzzles.far_rooms(pz):
		if not told_in(pz, rid, read):
			return false
	return true


## The same of what is cut in room `rid` alone.
static func told_in(pz: Dictionary, rid: String, read: Array) -> bool:
	if read.has(far_ref(pz, rid)):
		return true
	var clues: Array = pz.get("clues", [])
	for i in clues.size():
		var c: Dictionary = clues[i]
		if String(c.room) == rid and not String(c.key).ends_with(".key") and not read.has("%s/clue%d" % [String(pz.id), i]):
			return false
	return true


## The riddle over mission point `kind` / `id` (key: a lock id, reward: a room id), "" when nothing holds it.
static func guard_of(plan: Dictionary, kind: String, id: String) -> String:
	if String(plan.get("preset", "")) != "":
		return SitePreset.guard_of(plan, id) if kind == "key" else ""
	return SitePuzzles.guard_of(plan, site(plan).puzzles, kind, id) if SitePuzzles.rev(plan) >= 2 else ""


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
## No key of the player's sends a riddle's verbs: he works it at its own things (SitePuzzleStage). They are here for the
## tests that prove a riddle's rules and its other ways, and are not a second way to play it.
## `read`: the clue refs this player has read (null: not asked): a riddle whose answer lies in another room says so.
## Returns {ok, text, steps: [[action, arg]], puzzle (the updated copy, puzzles only), solved, events, verbs}.
static func use(plan: Dictionary, p: Dictionary, action: String, puzzle_state: Dictionary = {}, items: Array = [], read: Variant = null) -> Dictionary:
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
		if read is Array:
			for rid: String in SitePuzzles.far_rooms(pz):
				lines.append(SitePuzzles.line("puzzle.far.read") + " " + _told_line(plan, pz, rid) if told_in(pz, rid, read) else elsewhere(plan, pz, rid))
		return {ok = true, text = " ".join(lines), steps = [], puzzle = pz, solved = bool((pz.state as Dictionary).solved), events = [], verbs = verbs + (pz.actions as Array)}
	if read is Array and action == "take_key" and not told(pz, read):     # the key hangs where it hangs
		return {ok = false, text = elsewhere(plan, pz, String(pz.params.key_room)), steps = [], puzzle = pz, solved = false, events = [{kind = "no_effect"}], verbs = verbs}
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
		out.steps = solved_steps(plan, pz, skipped)
	return out


## Where what riddle `pz` needs is to be looked for: the room by its name (and relative level when on another floor).
static func elsewhere(plan: Dictionary, pz: Dictionary, rid: String) -> String:
	var name := SiteDungeonStory.room_label(plan, rid)
	var here_lvl := _room_level(plan, String(pz.get("room", "")))
	var there_lvl := _room_level(plan, rid)
	if here_lvl >= 0 and there_lvl >= 0 and there_lvl != here_lvl:
		name = SitePuzzles.line("puzzle.far.below" if there_lvl > here_lvl else "puzzle.far.above", {room = name})
	return SitePuzzles.line("puzzle.far.key" if String(pz.model) == "lock" else "puzzle.far.elsewhere", {room = name})


static func _room_level(plan: Dictionary, rid: String) -> int:
	if rid == "":
		return -1
	var levels: Array = plan.get("levels", [])
	for i in levels.size():
		var L_v: Variant = levels[i]
		if L_v is Dictionary and ((L_v as Dictionary).get("rooms", {}) as Dictionary).has(rid):
			return i
	return -1


static func _told_line(plan: Dictionary, pz: Dictionary, rid: String) -> String:
	var lines: Array[String] = []
	for c: Dictionary in pz.clues:
		if String(c.room) == rid:
			lines.append(SitePuzzles.clue_line(plan, c))
	return " ".join(lines)


## What the bus is told when puzzle `pz` is solved (or got round at its price): the puzzle, and what it guarded is given: the
## key of its lock, the lever pulled, the reward opened.
static func solved_steps(plan: Dictionary, pz: Dictionary, skipped: bool) -> Array:
	var steps: Array = [["skip_puzzle" if skipped else "solve_puzzle", String(pz.id)]]
	var op: Dictionary = pz.get("opens", {})
	match String(op.get("kind", "")):
		"key": steps.append(["take_key", String(op.lock)])
		"lever": steps.append(["open_lock", String(op.lock)])
		"reward":
			if SitePuzzles.rev(plan) < 2:     # from revision 2 on the riddle lets go of the chest; he opens it himself
				steps.append(["loot_reward", String(pz.room)])
	return steps
