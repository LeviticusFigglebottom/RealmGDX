extends SceneTree
## Cloud DB (docs/cloud/db/HOME_SITE.md, row V55; docs/cloud/s/SECRETS.md): looking is enough. A searcher who has only what
## a player has finds three secrets: the barrow's, and two in dungeons the generator made (region on).
## What the searcher has: where he can walk from where he came in; the words the HUD shows where he stands; the words that
## come when he presses the key; the name of the room he is in, as its banner tells it; north, south, east and west. He is
## given no point, no id and no plan (Searcher asks the scene for nothing else). How he goes about it:
##   he walks the floor and reads whatever there is to read or to look at. Words that speak of a wall send him to one: "this
##   wall" and "here" to those round where he stands, a side and a room to that wall of the rooms so called. Only there does
##   he try a wall that can be tried; one he happens on without a word about it he leaves alone (and it is counted).
##   SS1  three secrets found, the barrow's among them; each after its clue was read
##   SS2  no compass mark, map pin or journal line names one before it is found
## Planted: SF1 one who reads nothing tries no wall; SF2 one whose clue speaks of another place finds nothing.
## godot --headless --path game --script res://scenes/valley/tests/test_db_secret_search.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WANT := 2                       # in generated dungeons, beside the barrow's
const MOST := 9                       # dungeons he goes down into for them


class Searcher extends RefCounted:
	const STEP_M := 1.1
	const LOOK := ["Look closer", "Read it", "Look at the floor", "Read the scratches"]
	const TRY := ["Search the wall", "Put your shoulder to the wall"]
	const SIDES := {"north": Vector3(0, 0, -1), "south": Vector3(0, 0, 1), "east": Vector3(1, 0, 0), "west": Vector3(-1, 0, 0)}

	var lv: LivingValley = null
	var tree: SceneTree = null
	var floor_at: Array[Vector3] = []         # where he can walk
	var read: Array[Dictionary] = []          # {text, at, room}
	var tried := 0                            # walls he put his hand to
	var passed := 0                           # walls he could have tried and had no word about
	var opened: Array[Dictionary] = []        # {clue, after: places he tried}
	var blind := false                        # planted: he reads nothing
	var misled := false                       # planted: what he reads speaks of elsewhere
	var asked: Array[String] = []             # every word the HUD showed him

	func _init(p_lv: LivingValley, p_tree: SceneTree) -> void:
		lv = p_lv
		tree = p_tree

	## The floor he can come to on foot from where he stands, doors that are shut being shut.
	func look_round() -> void:
		var g := lv._dungeon_foes().paths.graph
		var df := lv._dungeon_foes()
		var from := g.get_closest_point(df.world_to_cell(lv.player_actor.global_position))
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

	func words() -> String:
		return lv.site_dungeon_prompt()

	func go(at: Vector3) -> void:
		lv.world.teleport_player(lv.player_actor, at)

	func press() -> String:
		var lbl: Label = lv.hud.get(&"_status_toast_lbl")
		lv.hud.show_toast(" ")
		lv.action_context_interact()
		await tree.process_frame
		return lbl.text.strip_edges()

	func room() -> String:
		var slot := lv.site_dungeon_slot_here()
		if slot < 0:
			return ""
		var sd := lv.world.site_dungeons
		return String(sd.banner(slot, sd.room_at(slot, lv.player_actor.global_position), lv.local_slot).get("purpose_label", ""))

	static func _any(text: String, of: Array) -> bool:
		return of.any(func(x: String) -> bool: return text.contains(x))

	func search() -> void:
		look_round()
		var start := lv.player_actor.global_position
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
				read.append({text = await press(), at = at, room = name, w = w})
		for r: Dictionary in read:
			await _follow(r)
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
				if text.contains(" of the ") and lv.site_dungeon_slot_here() >= 0:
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
			var said := await press()
			if words() != was and said != "":
				opened.append({clue = String(r.text), after = n, said = said})
				return


var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _found(lv: LivingValley, sid: String) -> Array:
	return SiteDungeonSave.of(lv.session).slot_state(lv.local_slot, sid).get("secrets_found", [])


## Whatever would point at a secret without a clue: pins on the map and lines of the journal that speak of one.
func _told_of(lv: LivingValley) -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in lv._map_world_pins():
		if String(p.get("label", "")).to_lower().contains("secret") or String(p.get("label", "")).to_lower().contains("hidden"):
			out.append(String(p.label))
	for e: Variant in lv.session.surfaces.player_state(lv.local_slot).get("journal", []):
		if str(e).to_lower().contains("hid their share"):
			out.append(str(e).left(80))
	return out


## He stands in dungeon slot `slot` and looks. The dwellers let him: this is not about them.
func _down(lv: LivingValley, slot: int, how := "") -> Searcher:
	lv._in_dungeon = true
	lv.world.teleport_player(lv.player_actor, lv.world.dungeon_entrance_world() if slot == 0 else lv.world.site_dungeons.entry_world(slot))
	await _frames(3)
	for rec: Dictionary in lv._dungeon_foes().occupants:
		rec.hold_t = 1.0e9
	var s := Searcher.new(lv, self)
	s.blind = how == "blind"
	s.misled = how == "misled"
	await s.search()
	return s


func _run() -> void:
	print("== test_db_secret_search ==")
	OS.set_environment("REALM_REGION", "1")
	var tmp := OS.get_user_data_dir().path_join("db_secret_search")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv := (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	lv.quick_save_base = tmp.path_join("quick.rlmsav")
	root.add_child(lv)
	await _frames(6)
	var vw := lv.world
	if vw == null or vw.region == null or vw.barrow == null or vw.barrow.secret == null:
		_ok(false, "SS0 the valley is up with the country open, the barrow in it")
		_end(lv)
		return
	lv.player_actor.set_physics_process(false)
	lv.set_process(false)

	var home := DbBarrow.site_id_of()
	var before := _told_of(lv)
	var none := await _down(lv, 0, "blind")
	_ok(none.tried == 0 and _found(lv, home).is_empty(), "SF1 planted: one who reads nothing tries no wall and finds nothing")
	var s := await _down(lv, 0)
	_ok(_found(lv, home).size() == 1 and s.opened.size() == 1, "SS1 the barrow: %d places walked, %d things read, its wall found at the %d. place tried" % [s.floor_at.size(), s.read.size(), int(s.opened[0].after) if not s.opened.is_empty() else -1],
		String(s.opened[0].clue) if not s.opened.is_empty() else str(s.read).left(600))
	_ok(s.passed == 0, "SS1 and no words stood at that wall before a clue was read", str(s.asked))

	var got := 0
	var misled_done := false
	var been := 0
	for e: Dictionary in vw.region.design.entrances:
		if got >= WANT or been >= MOST:
			break
		var slot := int(e["slot"])
		if slot <= 0:
			continue
		vw.ensure_dungeon(slot, vw.roster_spec(slot))
		var st: Dictionary = vw.site_dungeons.state(slot) if vw.site_dungeons != null else {}
		if st.is_empty() or st.get("bestiary") == null:       # (nobody lives on its first level, and only its dwellers know the floor)
			continue
		been += 1
		var sid := String(st.site_id)
		if not misled_done:
			var wrong := await _down(lv, slot, "misled")
			if not wrong.read.is_empty():
				misled_done = true
				_ok(_found(lv, sid).is_empty(), "SF2 planted: words that speak of another place find him nothing in %s (%d walls tried)" % [vw.site_dungeons.title(slot), wrong.tried])
		s = await _down(lv, slot)
		var f := _found(lv, sid)
		got += int(not f.is_empty())
		print("    %s: %d places, %d read, %d walls tried, found %d, passed by %d" % [vw.site_dungeons.title(slot), s.floor_at.size(), s.read.size(), s.tried, f.size(), s.passed])
		for o: Dictionary in s.opened:
			print("      by: \"%s\" at the %d. place: %s" % [o.clue, int(o.after), o.said])
	_ok(got >= WANT and misled_done, "SS1 %d secrets in dungeons the generator made, of %d he went down into, by their clues alone" % [got, been])
	_ok(before.is_empty(), "SS2 no pin and no journal line spoke of a secret before one was found", str(before))
	_end(lv)


func _end(lv: LivingValley) -> void:
	if lv != null and is_instance_valid(lv):
		lv.prepare_for_teardown()
		root.remove_child(lv)
		lv.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)
