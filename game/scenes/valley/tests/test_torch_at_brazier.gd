extends SceneTree
## A lit torch at a brazier of a puzzle under ground, by the player's own keys in the living valley.
##   TB1 with nothing in the hand the brazier is lit by the use key alone: no puzzle hangs on fire he cannot bring
##   TB2 a blade with no torch burning lights nothing (planted: what TB4 does is the torch's doing)
##   TB3 the torch on his quick bar, lit by its key, is named by the brazier, and the use key lights it
##   TB4 with the torch burning his swing lights a cold brazier
##   TB5 the torch put out by its key: the words are the old ones again, and his swing lights nothing
## godot --headless --path game --script res://scenes/valley/tests/test_torch_at_brazier.gd

const SLOT := 1
const CELL := 7

var _lv: LivingValley
var _st: SitePuzzleStage
var _pid := ""
var _good := 0
var _bad := 0
var _dir := ""


func _ok(cond: bool, what: String, detail := "") -> void:
	_good += int(cond)
	_bad += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", what, " -- " + detail if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	create_timer(900.0).timeout.connect(func() -> void:
		print("  [FAIL] watchdog: past 900 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _run() -> void:
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 1
	_lv.enable_autosave = false
	_dir = OS.get_user_data_dir().path_join("torch_at_brazier")
	DirAccess.make_dir_recursive_absolute(_dir)
	_lv.autosave_root = _dir
	_lv.prefs_dir = _dir
	root.add_child(_lv)
	current_scene = _lv
	await _frames(10)
	var t0 := Time.get_ticks_msec()
	while _lv.world.is_held(_lv.player_actor) and Time.get_ticks_msec() - t0 < 280000:
		await process_frame
	var cold := await _enter()
	if cold.size() < 2:
		_ok(false, "TB0 a place with two cold braziers", str(cold))
	else:
		await _braziers(cold)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	_lv.queue_free()
	await _frames(4)
	for f: String in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(f))
	DirAccess.remove_absolute(_dir)
	quit(0 if _bad == 0 else 1)


## Him in the braziers' room of the first drawn place that has two cold ones, the dwellers gone. The cold ones' numbers.
func _enter() -> Array:
	var vw := _lv.world
	vw.ensure_dungeon(0)
	vw.ensure_dungeon(SLOT, vw.roster_spec(SLOT))
	for e: Dictionary in vw.region.design.entrances:
		if int(e.slot) == SLOT:
			SettlementEntrances.of(_lv).enter(e)
	await _frames(10)
	var kinds := DelveBotRun.kinds()
	for s in 200:
		var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "tb", seed = 7000 + s, kind = String(kinds[posmod(s, kinds.size())]), tier = 1}), DungeonRoster.resolve_knobs({}))
		for pz: Dictionary in (SiteLive.site(plan).puzzles as Dictionary).get("puzzles", []):
			if String(pz.model) != "flip_ring" or (pz.start as Array).count(0) < 2:
				continue
			var sd := vw.site_dungeons
			var sid := String(sd.site_for_slot(SLOT).get("site_id", ""))
			plan = plan.duplicate(true)
			plan["site_id"] = sid
			(plan.occupants as Dictionary)["packs"] = []
			(_lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = plan
			(SiteDungeonSave.of(_lv.session).shared as Dictionary).erase(sid)
			sd.unmount(SLOT)
			sd._drain(SLOT)
			if sd.mount(SLOT, vw.get(&"_dungeon_root") as Node3D, ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), int(pz.level)) == null:
				return []
			_st = sd.puzzle_stage(SLOT)
			_pid = String(pz.id)
			var out: Array = []
			for i in (pz.start as Array).size():
				if int((pz.start as Array)[i]) == 0:
					out.append(i)
			return out
	return []


func _burns(i: int) -> bool:
	return int((_st.state_of(_pid).v as Array)[i]) == 1


## The ring's own rule may put a neighbour out again: each part begins at the riddle's start.
func _afresh() -> void:
	(SiteDungeonSave.of(_lv.session).shared as Dictionary).erase(String(_lv.world.site_dungeons.site_for_slot(SLOT).get("site_id", "")))
	await _frames(12)


## Before brazier `i`, his face to it. What the key says there.
func _before(i: int) -> String:
	var a := _lv.player_actor
	var at := _st.thing_at(_pid, "fire%d" % i)
	var out := Vector3(0.7, 0.0, 0.7)
	for p: Dictionary in (_st._by_id[_pid] as Dictionary).pieces:
		if String(p.id) == "fire%d" % i and (p.out as Vector2i) != Vector2i.ZERO:
			out = Vector3((p.out as Vector2i).x, 0.0, (p.out as Vector2i).y)
	_lv.world.teleport_player(a, at + out * 0.95 + Vector3(0.0, 0.06, 0.0))
	for _t in 2:
		var d := at - a.global_position
		a.face_yaw = atan2(d.x, d.z)
		a.rotation.y = a.face_yaw
		_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
		await _frames(8)
	return _lv.site_dungeon_prompt()


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await _frames(3)


func _use() -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = &"interact"
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)
	await _frames(10)


## One swing by the attack key; true when a blow was really struck.
func _swing() -> bool:
	var before := _st._swing
	Input.action_press(&"attack")
	await _frames(4)
	Input.action_release(&"attack")
	await _frames(90)
	return _st._swing != before


func _braziers(cold: Array) -> void:
	var i := int(cold[0])
	var W := SitePuzzleStage.words().prompts as Dictionary
	var says := await _before(i)
	await _use()
	_ok(says.contains(String(W["fire.out"])) and _burns(i), "TB1 nothing in the hand: the use key lights it", says)
	await _afresh()
	await _before(i)
	var struck := await _swing()
	_ok(struck and not _burns(i), "TB2 planted: a blade with no torch burning lights nothing", "swung %s" % struck)
	var g := _lv.valley_gear.gear
	var it := GearMaker.make(g.ledger.data, "torch", {"seed": 1, "person": 1, "year": 100, "tick": 0, "place": ""}, {})
	g.set_quick(CELL, {"kind": "item", "item_id": int(g.ledger.add_item(_lv.local_slot, it).get("item_id", 0))})
	await _key(KEY_7)
	await _afresh()
	says = await _before(i)
	await _use()
	_ok(WeHandLight.burning(_lv) and says.contains(String(W["fire.torch"])) and _burns(i), "TB3 the torch lit by its key: he lights it from the torch", "torch %s, %s" % [WeHandLight.burning(_lv), says])
	await _afresh()
	i = int(cold[1])
	await _before(i)
	struck = await _swing()
	_ok(struck and _burns(i), "TB4 with the torch burning his swing lights it", "swung %s" % struck)
	await _key(KEY_7)
	await _afresh()
	says = await _before(i)
	struck = await _swing()
	_ok(not WeHandLight.burning(_lv) and says.contains(String(W["fire.out"])) and struck and not _burns(i), "TB5 the torch put out: the old words, and his swing lights nothing", says)
