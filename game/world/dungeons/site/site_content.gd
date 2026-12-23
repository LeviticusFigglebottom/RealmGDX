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
	return {hidden = (m.get("secrets", []) as Array).size(), finds = finds, ways = ways(plan)}


## How many stretches of the main way can be gone round (by no hidden door, and none that opens from the far side only).
static func ways(plan: Dictionary) -> int:
	var spine: Array = plan.mission.get("spine", [])
	var n := 0
	var before := false
	for i in range(1, spine.size()):
		var a := String(spine[i - 1])
		var b := String(spine[i])
		var lv := SiteMission._lvl(a)
		var here := lv == SiteMission._lvl(b) and _round(plan.levels[lv], a, b)
		n += int(here and not before)
		before = here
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
	return out
