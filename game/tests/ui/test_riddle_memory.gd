extends SceneTree
## A riddle whose answer is cut in another room (owner, 29 December: nobody shall have to go back and forth and read). Real
## places of a new journey, their level mounted, the stones read by the game's own command.
##   RM1  before he has looked at the riddle nothing is marked; after its sign the unread stone is, at its true place
##   RM2  each stone read, the mark goes on to the next, and after the last there is none
##   RM3  he comes back to the riddle and is told what he read, all of it, once; gone off and come again, once more
##   RM4  solved, nothing is said and nothing marked
##   RM6  what he read waits until the fight is over and the room's name is gone, then comes once; planted: in the midst of it
##   RM5  planted: as it was, neither
##   godot --headless --path game --script res://tests/ui/test_riddle_memory.gd   (exit = failures)

const RM := preload("res://ui/hud/riddle_memory.gd")

var _good := 0
var _bad := 0


func _ok(cond: bool, what: String, detail := "") -> void:
	_good += int(cond)
	_bad += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", what, " -- " + detail if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## A level with a riddle that has at least one stone elsewhere on its own floor: [plan, puzzle]. The one with most stones.
func _place() -> Array:
	var best: Array = []
	for s in range(1, 5):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var d := RegionDesign.new()
		d.setup(bel, s, RegionDesign.make_plan(s, [], 0, {}), true)
		var by: Dictionary = SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}), {}, {}).plans_by_site_id
		for id: String in by:
			for pz: Dictionary in (SiteLive.site(by[id]).puzzles as Dictionary).get("puzzles", []):
				var far := (pz.clues as Array).filter(func(c: Dictionary) -> bool: return String(c.room) != String(pz.room) and int(c.level) == int(pz.level) and not String(c.key).ends_with(".key"))
				if far.size() == (pz.clues as Array).size() and far.size() > (best[2] if not best.is_empty() else 0):
					best = [by[id], pz, far.size()]
	return best


## The valley's own HUD, with a fight on and a room's name to say.
func _waits(st: SitePuzzleStage, at: Vector3, off: Vector3, told: String) -> void:
	var hud := ValleyHUD.new()
	root.add_child(hud)
	await process_frame
	hud.set_process(false)
	hud.set_blade(true, 0.0)
	RM.planted_at_once = true
	_ok(RM.due(st, 0, at, hud.free_to_say()) == told, "RM6 planted: in the midst of the fight")
	RM.planted_at_once = false
	RM.due(st, 0, off, hud.free_to_say())
	hud.room_words("Husk Row", [] as Array[String])
	var early: Array[String] = []
	var times := 0
	var name_seen := false
	for i in 400:                                 # five seconds of blows, then calm
		hud.set_blade(i < 100, 0.05)
		hud.tick_hud_effects(0.05)
		var name_up := hud._status_toast_timer > 0.0 and hud._status_toast_lbl.text == "Husk Row"
		name_seen = name_seen or name_up
		var out := RM.due(st, 0, at, hud.free_to_say())
		if out != "":
			times += 1
			hud.show_toast(out)
			if i < 100 or name_up or not name_seen or out != told:
				early.append("%d %s" % [i, out])
	_ok(times == 1 and early.is_empty() and name_seen, "RM6 after the fight and the room's name, once", "%d times, %s" % [times, early])
	RM.due(st, 0, off, true)
	hud.queue_free()
	await process_frame


func _run() -> void:
	var found := _place()
	if found.is_empty():
		_ok(false, "RM0 no place of four seeds has a riddle told on its own floor")
		quit(1)
		return
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var plan: Dictionary = (found[0] as Dictionary).duplicate(true)
	plan.site_id = "rm_place"
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = 1}])
	world.mount(1, int(found[1].level))
	var st := world.site_dungeons.puzzle_stage(1)
	var pid := String(found[1].id)
	var sign_at := st.thing_at(pid, "sign")
	var off := sign_at + Vector3(0.0, 0.0, 30.0)
	print("  %s %s, %d stones" % [pid, found[1].family, found[2]])
	_ok(RM.mark(st, 0, sign_at) == Vector3.INF and RM.line(st, 0, sign_at) == "", "RM1 not looked at: nothing marked, nothing said")
	RM.line(st, 0, off)
	RM.looked(st, "h|%s/sign" % pid, 0)
	RM.planted_forgets = true
	_ok(RM.mark(st, 0, sign_at) == Vector3.INF, "RM5 planted: as it was, no mark")
	RM.planted_forgets = false
	_ok(RM.mark(st, 1, sign_at) == Vector3.INF, "RM1 the other player has not looked: no mark for them")
	var read := 0
	var true_places := true
	for _i in int(found[2]) + 1:
		var to := RM.mark(st, 0, sign_at)
		if to == Vector3.INF:
			break
		var stone := ""
		for i in int(found[2]):
			if st.thing_at(pid, "clue%d" % i).distance_to(to) < 0.05:
				stone = "%s/clue%d" % [pid, i]
		true_places = true_places and stone != "" and to.distance_to(sign_at) > 3.0
		st.use(stone, 0)
		read += 1
	_ok(true_places, "RM1 the mark stands on an unread stone")
	_ok(read == int(found[2]) and RM.mark(st, 0, sign_at) == Vector3.INF, "RM2 from stone to stone, and none after the last", "%d of %d" % [read, found[2]])
	RM.planted_forgets = true
	_ok(RM.line(st, 0, sign_at) == "", "RM5 planted: as it was, nothing said")
	RM.planted_forgets = false
	var told := RM.line(st, 0, sign_at)
	var all := (st._by_id[pid].pz.clues as Array).all(func(c: Dictionary) -> bool: return told.contains(SitePuzzles.clue_line(plan, c)))
	_ok(told != "" and all and RM.line(st, 0, sign_at) == "", "RM3 told what he read, once", told)
	RM.line(st, 0, off)
	_ok(RM.line(st, 0, sign_at) == told, "RM3 gone and come again: once more")
	RM.line(st, 0, off)
	await _waits(st, sign_at, off, told)
	vs.record_site_dungeon_progress(0, st.site_id, "solve_puzzle", pid, {})
	_ok(bool(st.state_of(pid).solved) and RM.line(st, 0, sign_at) == "" and RM.mark(st, 0, sign_at) == Vector3.INF, "RM4 solved: nothing said, nothing marked")
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)
