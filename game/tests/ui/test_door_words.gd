extends SceneTree
## A shut door below ground says what holds it, step by step, and never the answer (owner, 29 December: the puzzles "weren't really well
## explained"). A real place of a new journey, its level mounted; DoorWords is what the key at the door asks.
##   DW1  the riddle stands in another room: that room is named at the first try; planted, another riddle's room is named and seen
##   DW2  it stands in this room: nothing more at the first try, named when he has gone away and come back; pressing again is no new visit
##   DW3  the third time what nobody has tried is named, three things at most; planted: as it was, the same line every time
##   DW4  something solved in the place begins the count anew; the riddle itself solved, nothing is said
##   DW5  a thing's prompt carries the state no eye can tell, once; without one it stays as it was
##   godot --headless --path game --script res://tests/ui/test_door_words.gd   (exit = failures)

class Works extends RefCounted:
	var word := ""
	func state_word(_id: String) -> String:
		return word

var _good := 0
var _bad := 0


func _ok(cond: bool, what: String, detail: Variant = "") -> void:
	_good += int(cond)
	_bad += int(not cond)
	print("  [%s] %s -- %s" % ["PASS" if cond else "FAIL", what, detail])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## A place with a lock a riddle holds, and a second riddle in another room: [plan, lock, riddle].
func _place() -> Array:
	for s in range(1, 5):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var d := RegionDesign.new()
		d.setup(bel, s, RegionDesign.make_plan(s, [], 0, {}), true)
		var by: Dictionary = SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}), {}, {}).plans_by_site_id
		for id: String in by:
			for lock: Dictionary in (by[id].mission as Dictionary).get("locks", []):
				var pz := DoorWords.riddle_of(by[id], "lock:" + String(lock.id))
				if not pz.is_empty() and ((SiteLive.site(by[id]).puzzles as Dictionary).puzzles as Array).any(func(o: Dictionary) -> bool:
						return SiteDungeonStory.room_label(by[id], String(o.room)) != SiteDungeonStory.room_label(by[id], String(pz.room))):
					return [by[id], lock, pz]
	return []


func _run() -> void:
	var found := _place()
	_ok(not found.is_empty(), "DW0 four seeds hold a place whose lock a riddle holds")
	if found.is_empty():
		quit(1)
		return
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var plan: Dictionary = (found[0] as Dictionary).duplicate(true)
	plan.site_id = "dw_place"
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = 1}])
	world.mount(1, int(found[2].level))
	var sd := world.site_dungeons
	var pz: Dictionary = found[2]
	var door := "lock:" + String(found[1].id)
	var its_room := SiteDungeonStory.room_label(plan, String(pz.room))
	var far := {"ok": false, "why": "no_key", "text": "It is locked."}
	var at := Vector3.ZERO
	var off := Vector3(DoorWords.AWAY_M + 1.0, 0.0, 0.0)
	print("  %s %s in %s" % [door, pz.id, its_room])

	var said := DoorWords.tried(sd, 1, door, 0, "elsewhere", at, far)
	_ok(said.begins_with("It is locked.") and said.contains(its_room) and not said.contains("{"), "DW1 another room is named at once, after what the door says itself", said)
	DoorWords.planted_wrong = true
	var wrong := DoorWords.tried(sd, 1, door, 0, "elsewhere", at, far)
	DoorWords.planted_wrong = false
	_ok(not wrong.contains(its_room), "DW1 planted: the wrong riddle's room is seen", wrong)

	var st: Dictionary = sd.slots[1]
	st.erase("door_tries")
	var room := String(pz.room)
	var first := DoorWords.tried(sd, 1, door, 0, room, at, far)
	var again := DoorWords.tried(sd, 1, door, 0, room, at, far)
	DoorWords.tick(st, 0, at + Vector3(1.0, 0.0, 0.0))
	var near := DoorWords.tried(sd, 1, door, 0, room, at, far)
	_ok(first == "" and again == "" and near == "", "DW2 in this room: his to find, however often he presses", [first, again, near])
	DoorWords.tick(st, 0, off)
	var second := DoorWords.tried(sd, 1, door, 0, room, at, far)
	_ok(second.contains("this very room") and not second.contains("not yet tried"), "DW2 come back: the riddle is named", second)
	_ok(DoorWords.tried(sd, 1, door, 1, room, at, far) == "", "DW2 the other player's first try is theirs")

	DoorWords.tick(st, 0, off)
	var third := DoorWords.tried(sd, 1, door, 0, room, at, far)
	var works: Object = sd.puzzle_stage(1)
	if works.has_method(&"untouched"):
		var left: PackedStringArray = works.call(&"untouched", String(pz.id))
		_ok(not left.is_empty() and third.contains(left[0]), "DW3 the third time what nobody tried", third)
	else:
		print("  INFO  this base has no untouched(): the third visit's words are asked by themselves")
	var four := DoorWords.words(plan, pz, room, 3, PackedStringArray(["the first lever", "the oak", "the bell", "the winch"]), "")
	_ok(four.contains("the first lever, the oak or the bell.") and not four.contains("winch") and not DoorWords.words(plan, pz, room, 2, PackedStringArray(["the oak"]), "").contains("oak")
		and DoorWords.words(plan, pz, room, 3, PackedStringArray(["the oak"]), "").contains("tried the oak."), "DW3 three of them at most, and only the third time", four)
	DoorWords.planted_mute = true
	DoorWords.tick(st, 0, off)
	_ok(DoorWords.tried(sd, 1, door, 0, room, at, far) == "", "DW3 planted: as it was, nothing more")
	DoorWords.planted_mute = false

	var other := ""
	for o: Dictionary in (SiteLive.site(plan).puzzles as Dictionary).puzzles:
		if String(o.id) != String(pz.id):
			other = String(o.id)
	vs.record_site_dungeon_progress(0, String(plan.site_id), "solve_puzzle", other, {})
	DoorWords.tick(st, 0, off)
	_ok(DoorWords.tried(sd, 1, door, 0, room, at, far) == "", "DW4 something solved: the count begins anew", other)
	vs.record_site_dungeon_progress(0, String(plan.site_id), "solve_puzzle", String(pz.id), {})
	_ok(DoorWords.tried(sd, 1, door, 0, "elsewhere", at, far) == "", "DW4 the riddle solved: nothing said")

	var w := Works.new()
	_ok(DoorWords.with_state(w, "a/b", "[@interact] Put it on the pan") == "[@interact] Put it on the pan", "DW5 no state, the prompt as it was")
	w.word = "The left pan is heavier by 3."
	var both := DoorWords.with_state(w, "a/b", "[@interact] Put it on the pan")
	_ok(both == "[@interact] Put it on the pan. The left pan is heavier by 3." and DoorWords.with_state(w, "a/b", both) == both, "DW5 the state behind it, once", both)
	_ok(DoorWords.with_state(RefCounted.new(), "a/b", "[@interact] Turn it") == "[@interact] Turn it", "DW5 a stage without states")
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)
