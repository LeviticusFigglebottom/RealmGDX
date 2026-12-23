extends SceneTree
## QA playtest 2: a journey saved on an older build, taken up on a newer one. Two runs with the same XDG_DATA_HOME:
##   older build:  ... pt_old.gd -- part=make what=mouth|village|inside      (F5 there)
##   newer build:  ... pt_old.gd -- part=load what=mouth|village|inside      (title, Continue; then what a player does)
## what=mouth: before the Sunken Barrow's mouth in the south-west, the road's last step. village: at Hollowbone's old
## stair in the village. inside: below ground in Hollowbone.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
var p: PT
var what := "mouth"
const TO_THE_BARROW := ["at_flagon", "welcomed", "rested", "morning", "bought", "board_read", "light", "heavy", "guard", "guard", "parry", "parry", "bow", "spell", "crag_clear"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func step() -> String:
	return ValleyOrientation.of(p.v).current_step_id()


func stair() -> Vector3:
	return p.v.world.world_pos(Vector3(p.v.world.anchors.get("barrow_mouth", p.v.world.anchors.dungeon_portal)))


func say(label: String) -> void:
	print("[old] %s: step '%s', goal '%s', HUD '%s', stair %s, mouth %s, %s" % [label, step(), p.goal(), p.hud_prompt(), str(stair()), str(p.v.world.barrow_pos), JSON.stringify(p.body_state())])


func _run() -> void:
	var part := "make"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
		if s.begins_with("what="):
			what = s.trim_prefix("what=")
	p = PT.new(self, "old_" + what)
	if part == "make":
		await make()
	else:
		await take_up()
	quit(0)


func make() -> void:
	if not await p.boot_clicks("", 11):
		return
	var o := ValleyOrientation.of(p.v)
	for ev: String in TO_THE_BARROW:      # HARNESS: the road up to its last step
		o._event(ev)
		o._fact(ev, 1)
		await p.idle(0.3)
	var m := ValleyMounts.of(p.v)
	if not m.owns_horse(0):
		m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.idle(1.0)
	if what == "mouth":
		var bp: Vector3 = p.v.world.barrow_pos
		await p.teleport(Vector3(bp.x + 1.0, 0, bp.z - 8.0))
	else:
		await p.teleport(stair() + Vector3(0, 0, 2.0))
		await p.go(stair(), 1.2)
		if what == "inside":
			await p.key("E")
			await p.idle(3.0)
			await p.close_all()
	await p.idle(2.0)
	say("before F5")
	print("[old] F5: %s" % await p.save_key())
	await p.idle(3.0)
	print("[old] files: %s" % str(DirAccess.get_files_at(OS.get_user_data_dir().path_join("qa3_" + p.tag))))


func take_up() -> void:
	var tmp := OS.get_user_data_dir().path_join("qa3_" + p.tag)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, p.tag)
	for _i in 6:
		await process_frame
	var cont := launcher.menu_node.find_child("ContinueButton", true, false) as Button
	print("[old] title: Continue %s '%s'" % ["there" if cont != null else "missing", cont.text if cont != null else ""])
	if cont == null or cont.disabled:
		print("[old] CANNOT CONTINUE the old journey")
		return
	cont.pressed.emit()
	for _i in 1200:
		await process_frame
		if launcher.active_world is LivingValley and (launcher.active_world as LivingValley)._ready_done:
			break
	p.v = launcher.active_world as LivingValley
	if p.v == null:
		print("[old] Continue brought no world: scene '%s'" % launcher.active_scene_id)
		return
	p.j = {"ok": true, "launcher": launcher, "v": p.v, "tmp": tmp}
	await p.idle(2.0)
	say("taken up")
	await p.close_all()
	if p.v._in_dungeon:                                        # up again, by the way a player finds
		for _k in 6:
			if p.hud_prompt() != "" and not p.hud_prompt().contains("Loot"):
				await p.key("E")
				await p.idle(3.0)
			if not p.v._in_dungeon:
				break
			await p.seek(p.v.player_actor.global_position + Vector3(0, 0, -4 if _k % 2 == 0 else 4), 1.0, 6.0)
		say("the way up")
	for at: Vector3 in [p.v.world.world_pos(Vector3(p.v.world.anchors.dungeon_portal)), stair()]:        # both places, and E where there is a word
		if p.v._in_dungeon:
			break
		await p.teleport(at + Vector3(0, 0, 12.0))
		for off: Vector3 in [Vector3(0, 0, 3), Vector3(0, 0, 1), Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, -3), Vector3(5, 0, 5), Vector3(-5, 0, 5)]:
			await p.walk_keys(at + off, 0.7, 6.0)
			await p.idle(0.4)
			if p.hud_prompt() != "" and not p.hud_prompt().contains("Mount"):
				break
		say("on foot near %s" % str(at))
		if p.hud_prompt().containsn("barrow"):
			await p.key("E")
			await p.idle(3.0)
			say("E there")
	print("[old] F5: %s" % await p.save_key())
	print("[old] F9: %s" % await p.load_key())
	await p.idle(2.0)
	say("after F5, F9")
	print("[old] notices %s" % str(p.toasts.slice(-8).map(func(x: Dictionary) -> String: return String(x.text))))
	print("[old] whistle: the horse %s" % str(ValleyMounts.of(p.v).body(0) != null))
