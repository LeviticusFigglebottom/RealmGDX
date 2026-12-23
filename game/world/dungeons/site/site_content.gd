class_name SiteContent
extends RefCounted
## What a planned dungeon offers besides walls and foes, and the floor under it (data/dungeons/content_floor.json):
##   riddles   its puzzles (SitePuzzles), and of how many families
##   hidden    rooms and ways behind a hidden door
##   finds     what he can carry home that is not the boss's hoard
##   ways      doors of the main way he can go round without a secret and without a key (another way to the same end)
##   own       what this place has and no other of its kind (mission.own: SiteOwn)
## The floor holds for every plan of every seed; what a plan lacks is mended in the planner. Pure.

const RULES_REL := "dungeons/content_floor.json"
const SHUT := ["secret", "walled", "oneway"]

static var _rules: Dictionary = {}
static var _lock := Mutex.new()


static func rules() -> Dictionary:
	_lock.lock()
	if _rules.is_empty():
		var v: Variant = DataRoot.load_json(RULES_REL)
		_rules = v if v is Dictionary else {}
	var out := _rules
	_lock.unlock()
	return out


## {riddles, families, hidden, finds, ways, own} of a finished plan.
static func of(plan: Dictionary) -> Dictionary:
	var fam := {}
	var pz: Array = SitePuzzles.generate(plan).puzzles
	for p: Dictionary in pz:
		fam[String(p.family)] = true
	var h := built_in(plan)
	h.merge({riddles = pz.size(), families = fam.size(), own = int(not (plan.mission.get("own", {}) as Dictionary).is_empty())})
	return h


## What the planner itself lays: {hidden, finds, ways}.
static func built_in(plan: Dictionary) -> Dictionary:
	var m: Dictionary = plan.mission
	var finds := 0
	for r: Dictionary in m.get("rewards", []):
		finds += int(not bool(r.get("boss", false)) and String(r.get("room", "")) != "")
	return {hidden = (m.get("secrets", []) as Array).size(), finds = finds, ways = ways(plan), bare = bare_levels(plan)}


## Levels without one ring to walk, in the kinds that should have one on every level (content_floor.json `ring`).
static func bare_levels(plan: Dictionary) -> Array:
	var want: Dictionary = rules().get("ring", {})
	var out: Array = []
	if String(plan.get("preset", "")) != "" or String(plan.size) == "den" or not (want.get("kinds", []) as Array).has(String(plan.kind)):
		return out
	for i in (plan.levels as Array).size():
		var level: Dictionary = plan.levels[i]
		if (level.rooms as Dictionary).size() < int(want.get("rooms", 4)):
			continue
		var ring := false
		for e: Dictionary in level.edges:
			if not SHUT.has(String(e.kind)) and _round(level, String(e.a), String(e.b)):
				ring = true
				break
		if not ring:
			out.append(i)
	return out


## In how many ways the main way can be gone round (by no hidden door, and none that opens from the far side only): on every
## level the rings of rooms that hold two rooms of the main way or more, each counted by its independent loops. A storey one
## only passes through (its stairs share one room) counts the rings about that room.
static func ways(plan: Dictionary) -> int:
	var on := {}
	var per := {}
	for id: String in plan.mission.get("spine", []):
		on[id] = true
		per[SiteMission._lvl(id)] = int(per.get(SiteMission._lvl(id), 0)) + 1
	var n := 0
	for lv: int in per:
		var level: Dictionary = plan.levels[lv]
		var next := {}
		var rung := 0
		for e: Dictionary in level.edges:
			if not SHUT.has(String(e.kind)) and _round(level, String(e.a), String(e.b)):
				(next.get_or_add(String(e.a), []) as Array).append(String(e.b))
				(next.get_or_add(String(e.b), []) as Array).append(String(e.a))
				rung += 1
		var seen := {}
		for from: String in next:
			if seen.has(from) or rung == 0:
				continue
			seen[from] = true
			var q: Array = [from]
			var rooms := 0
			var ends := 0
			var mine := 0
			while not q.is_empty():
				var c: String = q.pop_back()
				rooms += 1
				mine += int(on.has(c))
				for z: String in next[c]:
					ends += 1
					if not seen.has(z):
						seen[z] = true
						q.append(z)
			if mine >= mini(2, int(per[lv])):
				n += (ends >> 1) - rooms + 1
	return n


## Can this edge be gone round?
static func round_about(plan: Dictionary, e: Dictionary) -> bool:
	return _round(plan.levels[SiteMission._lvl(String(e.a))], String(e.a), String(e.b))


static func _round(level: Dictionary, a: String, b: String) -> bool:
	var next := {}
	for e: Dictionary in level.edges:
		var x := String(e.a)
		var y := String(e.b)
		if SHUT.has(String(e.kind)) or (x == a and y == b) or (x == b and y == a):
			continue
		(next.get_or_add(x, []) as Array).append(y)
		(next.get_or_add(y, []) as Array).append(x)
	var seen := {a: true}
	var q: Array = [a]
	while not q.is_empty():
		for z: String in next.get(q.pop_back(), []):
			if z == b:
				return true
			if not seen.has(z):
				seen[z] = true
				q.append(z)
	return false


## What the plan lacks: ["riddles 0 of 1", ...]; empty when it stands on the floor.
static func lacks(plan: Dictionary, have: Dictionary = {}) -> Array[String]:
	var h := have if not have.is_empty() else of(plan)
	var out: Array[String] = []
	var want: Dictionary = (rules().get("floor", {}) as Dictionary).get(String(plan.size), {})
	for k: String in want:
		if h.has(k) and int(h[k]) < int(want[k]):
			out.append("%s %d of %d" % [k, int(h[k]), int(want[k])])
	for i: int in h.get("bare", []):
		out.append("ring on level %d" % i)
	return out
