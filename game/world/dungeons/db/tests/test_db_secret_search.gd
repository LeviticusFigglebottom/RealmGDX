extends SceneTree
## Cloud DB (docs/cloud/db/HOME_SITE.md, row V55; docs/cloud/s/SECRETS.md): looking is enough. A searcher who has only what
## a player has finds three secrets: the barrow's, and two in dungeons the generator made. The places stand as the valley builds them
## (ValleySiteDungeons, DbBarrow), in the bots' small world; the barrow's by keys from New Journey: test_db_barrow_traps_e2e.
## What the searcher has: where he can walk from where he came in; the words the HUD shows where he stands; the words that
## come when he presses the key; the name of the room he is in, as its banner tells it; north, south, east and west. He is
## given no point, no id and no plan (Searcher asks the place for nothing else). How he goes about it:
##   he walks the floor and reads whatever there is to read or to look at. Words that speak of a wall send him to one: "this
##   wall" and "here" to those round where he stands, a side and a room to that wall of the rooms so called. Only there does
##   he try a wall that can be tried; one he happens on without a word about it he leaves alone (and it is counted).
##   SS1  three secrets found, the barrow's among them; each after its clue was read
##   SS2  no wall in the barrow has words before a clue to it was read, and no journal line speaks of a secret before
## Planted: SF1 one who reads nothing tries no wall; SF2 one whose clue speaks of another place finds nothing.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_secret_search.gd

const KING := preload("res://world/dungeons/db/tests/test_db_barrow_king.gd")
const WANT := 2                       # in generated dungeons, beside the barrow's
const MOST := 5                       # dungeons he goes down into for them


## The HUD, as far as he needs one: the words last shown on it.
class Hud extends Node:
	var line := ""
	func show_toast(t: String, _secs := 0.0) -> void:
		line = t


class Searcher extends RefCounted:
	const STEP_M := 1.1
	const LOOK := ["Look closer", "Read it", "Look at the floor", "Read the scratches"]
	const TRY := ["Search the wall", "Put your shoulder to the wall"]
	const SIDES := {"north": Vector3(0, 0, -1), "south": Vector3(0, 0, 1), "east": Vector3(1, 0, 0), "west": Vector3(-1, 0, 0)}

	var world: DelveBotWorld = null
	var slot := 0
	var me := Vector3.ZERO                    # where he stands
	var hud := Hud.new()
	var floor_at: Array[Vector3] = []         # where he can walk
	var read: Array[Dictionary] = []          # {text, at, room}
	var tried := 0                            # walls he put his hand to
	var passed := 0                           # walls he could have tried and had no word about
	var last := ""                            # what the HUD said of the wall he tried last
	var opened: Array[Dictionary] = []        # {clue, after: places he tried}
	var blind := false                        # planted: he reads nothing
	var misled := false                       # planted: what he reads speaks of elsewhere
	var asked: Array[String] = []             # every word the HUD showed him

	func _init(p_world: DelveBotWorld, p_slot: int, p_at: Vector3) -> void:
		world = p_world
		slot = p_slot
		me = p_at

	## The floor he can come to on foot from where he stands, doors that are shut being shut.
	func look_round() -> void:
		var df := world.site_dungeons.state(slot).bestiary as DungeonBestiary
		var g := df.paths.graph
		var from := g.get_closest_point(df.world_to_cell(me))
		var seen := {from: true}
		var line: Array[int] = [from]
		var cells := {}
		while not line.is_empty():
			var id: int = line.pop_front()
			var w := df.cell_to_world(g.get_point_position(id) + Vector3(0.5, 0.3, 0.5))
			var k := Vector3i((w / STEP_M).round())
			if not cells.has(k):
				cells[k] = true
				floor_at.append(w)
			for n: int in g.get_point_connections(id):
				if not seen.has(n):
					seen[n] = true
					line.append(n)

	## The HUD's words where he stands.
	func words() -> String:
		var sd := world.site_dungeons
		if sd is DbBarrow:
			return (sd as DbBarrow).words_at(me)
		return "" if sd.at_mouth(slot, me) else sd.use_prompt(slot, sd.nearest_use(slot, me))

	func go(at: Vector3) -> void:
		me = at

	## The key, and what the HUD says then (LivingValley.site_dungeon_interact).
	func press() -> String:
		var sd := world.site_dungeons
		hud.line = ""
		if sd is DbBarrow:
			(sd as DbBarrow).interact(self.hud.get_parent(), me, 0)
			return hud.line
		return LivingValley._site_use_line(sd.use_point(slot, String(sd.nearest_use(slot, me).get("id", "")), 0, sd.room_at(slot, me)))

	func room() -> String:
		var sd := world.site_dungeons
		return "" if sd is DbBarrow else String(sd.banner(slot, sd.room_at(slot, me), 0).get("purpose_label", ""))

	static func _any(text: String, of: Array) -> bool:
		return of.any(func(x: String) -> bool: return text.contains(x))

	func search() -> void:
		look_round()
		var start := me
		if not blind:
			for at: Vector3 in floor_at:
				go(at)
				var w := words()
				if w != "" and not asked.has(w):
					asked.append(w)
				if _any(w, TRY) and read.is_empty():
					passed += 1
				if not _any(w, LOOK) or read.any(func(r: Dictionary) -> bool: return (r.at as Vector3).distance_to(at) < 2.6 and String(r.w) == w):
					continue
				var name := room()
				read.append({text = press(), at = at, room = name, w = w})
		for r: Dictionary in read:
			_follow(r)
		go(start)

	## Where the words send him, the likeliest first.
	func _places(r: Dictionary) -> Array[Vector3]:
		var text := String(r.text)
		var here: Vector3 = r.at
		var side := Vector3.ZERO
		for s: String in SIDES:
			if text.contains(s + " wall"):
				side = SIDES[s]
		if misled:
			side = -side
			here = floor_at.reduce(func(a: Vector3, b: Vector3) -> Vector3: return a if a.distance_to(here) > b.distance_to(here) else b)
		var out: Array[Vector3] = []
		if side != Vector3.ZERO:
			for at: Vector3 in floor_at:                   # that wall of a room: no floor a stride farther that way
				if floor_at.any(func(o: Vector3) -> bool: return absf((o - at).dot(side.rotated(Vector3.UP, PI * 0.5))) < 0.8 and (o - at).dot(side) > 0.5 and (o - at).dot(side) < 1.8 and absf(o.y - at.y) < 1.0):
					continue
				if text.contains(" of the ") and slot > 0:
					go(at)
					var called := room().to_lower().split(" (")
					var is_it := false
					for c: String in called:
						is_it = is_it or (c.trim_suffix(")") != "" and text.to_lower().contains("of the " + c.trim_suffix(")")))
					if is_it == misled:
						continue
				out.append(at)
		elif _any(text, ["this wall", "The floor is scuffed", "the wall", "One brick here"]):
			for at: Vector3 in floor_at:
				if at.distance_to(here) < 7.0:
					out.append(at)
			out.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(here) < b.distance_to(here))
		return out

	func _follow(r: Dictionary) -> void:
		var n := 0
		for at: Vector3 in _places(r):
			go(at)
			n += 1
			if not _any(words(), TRY):
				continue
			tried += 1
			var was := words()
			var said := press()
			last = said
			if said.contains("gives way") or words() != was and said != "":
				opened.append({clue = String(r.text), after = n, said = said})
				return


var _passed := 0
var _failed := 0
var vs: ValleySession = null


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(420.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 420 s")
		quit(2))
	_run.call_deferred()


func _found(sid: String) -> Array:
	return SiteDungeonSave.of(vs).slot_state(0, sid).get("secrets_found", [])


## Lines of the journal that would point at a secret without a clue.
func _told_of() -> Array[String]:
	var out: Array[String] = []
	for e: Variant in vs.surfaces.player_state(0).get("journal", []):
		if str(e).to_lower().contains("hid their share") or str(e).to_lower().contains("secret"):
			out.append(str(e).left(80))
	return out


class Scene extends Node:                  # what holds the HUD for DbBarrow.interact
	var hud: Hud = null


func _search(w: DelveBotWorld, slot: int, at: Vector3, how := "") -> Searcher:
	var s := Searcher.new(w, slot, at)
	var scene := Scene.new()
	scene.hud = s.hud
	scene.add_child(s.hud)
	s.blind = how == "blind"
	s.misled = how == "misled"
	s.search()
	scene.free()
	return s


## Generated plans whose first level hides something, one of a kind. (That is this test's choice of where to go; the searcher
## is told nothing of it.)
func _places() -> Array:
	var out: Array = []
	var knobs := DungeonRoster.resolve_knobs({})
	for kind: String in DelveBotRun.kinds():
		if out.size() >= MOST:
			break
		for seed_v in [1, 2, 3]:
			var plan := DelveBotRun.plan_of({kind = kind, size = "hold", tier = 3, seed = seed_v, size_own = true}, knobs)
			if (plan.get("mission", {}) as Dictionary).get("secrets", []).any(func(x: Dictionary) -> bool: return int(x.level) == 0 and String(x.room) != ""):
				out.append(plan)
				break
	return out


func _run() -> void:
	print("== test_db_secret_search ==")
	vs = DelveBotRun.boot("")
	var before := _told_of()
	var home := DbBarrow.site_id_of()
	var w0 := KING.BarrowWorld.new()
	root.add_child(w0)
	w0.setup(vs)
	var seed_v := int(vs.valley_map.dungeon_zone().dungeon_seed)
	var plan0 := BarrowHalls.plan_for(seed_v, &"lakeland", StringName(vs.valley_map.dungeon_zone().get("dungeon_theme", &"reliquary")))
	var built := DungeonGrammar.build(plan0, null, Vector3i.ZERO)
	var reach: Dictionary = DungeonWalkability.lint(built, {keep_reach = true}).reach
	var pre := DungeonBestiary.plan_data(built, reach, seed_v)
	w0.take({seed = seed_v, built = built, reach = reach, pre = pre, found = DbBarrow.survey(built, reach, pre.layout.occupants)})
	w0.mount(0, 0)
	var door := w0.site_dungeons._stand_world(0, built.entrance_pos as Vector3i)
	var none := _search(w0, 0, door, "blind")
	_ok(none.tried == 0 and none.floor_at.size() > 200 and _found(home).is_empty(), "SF1 planted: one who reads nothing tries no wall and finds nothing")
	var s := _search(w0, 0, door)
	_ok(_found(home).size() == 1 and s.opened.size() == 1, "SS1 the barrow: %d places walked, %d things read, its wall found at place %d of those he tried" % [s.floor_at.size(), s.read.size(), int(s.opened[0].after) if not s.opened.is_empty() else -1],
		String(s.opened[0].clue) if not s.opened.is_empty() else str(s.read).left(600))
	_ok(s.passed == 0 and before.is_empty(), "SS2 no words stood at that wall before a clue was read, and no journal line spoke of it", str(s.asked).left(300) + str(before))
	w0.release()
	root.remove_child(w0)
	w0.free()

	var w := DelveBotWorld.new()
	root.add_child(w)
	w.setup(vs)
	var got := 0
	var misled_ok := 0
	var been := 0
	var plans := _places()
	w.set_sites(plans.map(func(x: Dictionary) -> Dictionary: return {site_id = String(x.site_id), plan = x, slot = 1}))
	for plan: Dictionary in plans:
		if got >= WANT:
			break
		var sid := String(plan.site_id)
		w.set_sites([{site_id = sid, plan = plan, slot = 1}])
		w.mount(1, 0)
		if w.site_dungeons.state(1).get("bestiary") == null:
			w.release()
			continue
		been += 1
		door = w.site_dungeons.entry_world(1)
		var wrong := _search(w, 1, door, "misled")
		var fooled := _found(sid).is_empty()
		s = _search(w, 1, door)
		var f := _found(sid)
		got += int(not f.is_empty())
		misled_ok += int(not f.is_empty() and fooled)
		print("    %s: %d places, %d read, %d walls tried, found %d (%s); misled he tried %d and found %s" % [w.site_dungeons.title(1), s.floor_at.size(), s.read.size(), s.tried, f.size(), s.last, wrong.tried, "nothing" if fooled else "it"])
		for o: Dictionary in s.opened:
			print("      by: \"%s\" at place %d: %s" % [o.clue, int(o.after), o.said])
		if s.opened.is_empty():
			print("      read: %s" % str(s.read.map(func(r: Dictionary) -> String: return String(r.text).left(110))))
		w.release()
	_ok(got >= WANT, "SS1 %d secrets in dungeons the generator made, of %d he went down into, by their clues alone" % [got, been])
	_ok(misled_ok >= 1, "SF2 planted: words that speak of another place find him nothing, where he finds it by the true ones (%d places)" % misled_ok)
	root.remove_child(w)
	w.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)
