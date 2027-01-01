extends "res://tests/playtest3/test_first_evening_hall.gd"
## "Wilkin's Wagon" from New Journey to Marta's thanks, played as somebody plays it: the title's buttons, then keys and mouse alone, in
## the game's own time. No hour is passed for him, nobody is moved, weakened or held still, and where the keys do not carry him he
## stands there and it is written down. Not a test: it tells what happened, with the aim and the hour at each place, and with a window
## it keeps a picture of each (`shots=`).
##   godot --path game --resolution 1600x900 --script res://tests/prod_quest/play_the_line.gd -- shots=<dir> [style=guard|dodge|parry]

class Hands extends "res://tests/gauges/fun_eyes.gd":
	var halts: Array = []
	var trail: Array[Vector3] = []          # the way he has come, a step every three metres: who finds no way on goes back by it

	func _frame() -> void:
		super()
		if in_valley() and not v._in_dungeon and (trail.is_empty() or trail[-1].distance_to(v.player_actor.global_position) > 3.0):
			trail.append(v.player_actor.global_position)
		if in_valley():
			_tell()

	# ---- the story as he is told it: every new word on the screen with the hour and who says it, and its picture
	var pics := ""                          # a folder, with a window only
	var told: Dictionary = {}               # kind of word -> what stood there last
	var _every := 0.0
	var _due := -1.0
	var _why := ""
	var _n_pic := 0

	func _tell() -> void:
		var t := ValleyTalk.of(v)
		_word("TALK", String(t.last_response.get("speaker", t.talking_key)) if t.is_open() else "", _plain(String(t.panel.get(&"_text").text)) if t.is_open() else "")
		var said := v.hud._status_toast_lbl.text if v.hud._status_toast_panel.visible else ""
		_word("NOTICE", "", said)
		_word("AIM", "", goal())
		var c: Dictionary = v.hud_orchestrator.task_card.current() if v.hud_orchestrator.task_card != null else {}
		_word("POP-UP", "", "%s: %s %s" % [c.get("title"), c.get("paragraph"), c.get("aim")] if not c.is_empty() else "")
		_word("CARD", "", card_text())
		var dt := tree.root.get_process_delta_time()
		_every -= dt
		if _due >= 0.0:
			_due -= dt
		if pics != "" and (_every <= 0.0 or (_due < 0.0 and _why != "")):
			_every = 10.0
			_n_pic += 1
			var im := tree.root.get_texture().get_image()
			im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
			im.save_jpg(pics.path_join("s%04d_%s_%s.jpg" % [_n_pic, clock_str().replace(" ", "_").replace(":", ""), _why if _why != "" else "way"]), 0.85)
			_why = ""

	func _word(kind: String, who: String, text: String) -> void:
		var now := text.strip_edges()
		var was := String(told.get(kind, ""))
		if now == was:
			return
		told[kind] = now
		if _why == "":
			_why = kind.to_lower()
			_due = 0.7                       # it has faded in
		if now == "":
			if kind == "AIM":
				print("STORY %s | AIM | (none)" % clock_str())
			return
		print("STORY %s | %s%s | %s" % [clock_str(), kind, " " + who if who != "" else "", (now.trim_prefix(was) if was != "" and kind == "TALK" else now).strip_edges().replace("\n", " ")])

	static func _plain(bb: String) -> String:
		var r := RegEx.new()
		r.compile("\\[[^\\]]*\\]")
		return r.sub(bb, "", true)

	func _step_to(to: Vector3, _stop_short := 1.2) -> void:          # the gauge carries a stuck body the rest of the way; nobody does here
		halts.append([clock_str(), v.player_actor.global_position.snappedf(0.1), to.snappedf(0.1), _what_blocks(to).left(120)])
		print("  HALT ", halts[-1])
		await tree.process_frame


var style := "guard"
var last_aim := ""
var _pic := 0


func _process(_dt: float) -> bool:
	return false                                     # (Hands keeps its own seconds)


func _at(what: String) -> void:
	var a: RigActor = p.v.player_actor
	_pic += 1
	print("AT %02d %s | %s | health %d | aim '%s' | key '%s'" % [_pic, what, p.clock_str(), roundi(a.hp), p.goal(), p.hud_prompt()])
	var se := StoryEngine.of(p.v.session)
	if se != null:
		print("  stories: held %s, asked %s, %s" % [se.held(0), (se.slots.get(0, {}) as Dictionary).get("asked"), se.journal(0).map(func(j: Dictionary) -> String: return "%s:%s" % [j["line"], j["state"]])])
	await _shot("%02d_%s" % [_pic, what.replace(" ", "_").replace("'", "")])


func _over(why: String) -> void:
	await _at("the end")
	print("THE LINE: %s; step %s; %d halts, keys %s; engine errors %d %s" % [why, _line().current_step_id(0), (p.halts as Array).size(), p.how, p.trap.count, p.trap.lines.slice(0, 6)])
	OS.remove_logger(p.trap)
	quit(0)


## Everything that somebody reads and puts away: a pop-up, a card.
func _read() -> void:
	await p.frames(90)
	for _i in 4:
		if not p.v._is_any_modal_open():
			return
		await _shot("%02d_read_%d" % [_pic, _i])
		await p.close_all()
		await p.frames(30)


func _down() -> bool:
	var a: RigActor = p.v.player_actor
	return a.is_down() or a.dead or a.downed_t >= 0.0


func _start() -> bool:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			shots = a.trim_prefix("shots=")
		if a.begins_with("style="):
			style = a.trim_prefix("style=")
	QP.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	ValleyArrival.ask_without_window = true
	p = Hands.new(self, "the_line")
	if DisplayServer.get_name() != "headless":
		p.pics = shots
	process_frame.connect(p._frame)
	if not await p.boot_clicks("guided", 1):
		print("THE LINE: no journey ", p.boot_info)
		quit(1)
		return false
	FlagonDoor.one_verb = true
	p.stop_on_prompt = false
	await _until("the arrival's card", _asking, 60.0)
	await p.frames(60)
	await _at("arrival")
	await _put_away()
	await _until("the card to close", func() -> bool: return not _asking())
	await p.frames(90)
	return true


func _go() -> void:
	if not await _start():
		return
	var v: LivingValley = p.v
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.go(door + od * 3.0, 0.8, false)
	p.look_at(door)
	await p.frames(40)
	await _at("before the door")
	await p.go(door - od * 1.6, 0.6, false)
	await _until("he is in the hall", _in_hall, 3.0)
	await _at("the hall")
	var late := WilkinLine.is_late(posmod(p.tick(), 1440))
	var m := await _talk_with(LineT_MARTA, ["who", "look", "go_late" if late else "go"], "marta")
	print("TALK marta ", m)
	await _read()
	await _at("after Marta")

	# ---- Ser Aldric, where she sent him
	await p.go(door - od * 1.6, 0.6, false)
	await p.go(door + od * 3.0, 0.8, false)
	await p.go(_where(OrientationLine.ALDRIC), 4.0, false)
	p.look_at(_where(OrientationLine.ALDRIC))
	await p.frames(30)
	await _at("the yard")
	var al := await _talk_with(OrientationLine.ALDRIC, ["dead", "able"], "aldric")
	print("TALK aldric ", al)
	await _read()
	await _at("after Aldric")
	if _line().fact(0, "aldric") < 1:
		await _over("Ser Aldric was not heard")
		return

	# ---- Maud and the mare
	var mo := ValleyMounts.of(v)
	var w := await _talk_with(ValleyMounts.MASTER_KEY, ["both"], "maud")
	print("TALK maud ", w)
	await _read()
	await _at("after Maud")
	var hb: Node3D = (mo.bodies.get(0, {}) as Dictionary).get("bramble", null)
	if is_instance_valid(hb) and hb.is_inside_tree():
		await p.go(hb.global_position, 1.6, false)
		p.look_at(hb.global_position + Vector3.UP)
		await p.frames(30)
		await _at("the mare")
		await p.key("E")
		await p.idle(4.0)
	print("  in the saddle: ", mo.is_mounted(0))
	if not await _the_crag():
		return
	await _hollowbone()


const LineT_MARTA := "marta_quillfeather"


## To the mark on his compass, and off the mare when the words say so.
func _to_the_mark(near: float) -> Vector3:
	var goal: Dictionary = preload("res://quests/quest_goal.gd").goal(p.v, 0)
	if goal.is_empty():
		print("  NO MARK")
		return Vector3.INF
	var mo := ValleyMounts.of(p.v)
	p.stop_on_word = "Rein in at the bandit camp"
	var at: Vector3 = goal["pos"]
	var how: String = await p.go(at, near, true)
	if mo.is_mounted(0):
		await p.frames(20)
		if p.hud_prompt().contains("Rein in"):
			await p.key("E")
			await p.idle(2.5)
		await _at("he reins in")
		await p.key("E")
		await p.idle(2.5)
		print("  off the mare: ", not mo.is_mounted(0))
	p.stop_on_word = ""
	print("  to the mark: ", how)
	return at


func _the_crag() -> bool:
	var v: LivingValley = p.v
	var from: int = (p.trail as Array).size()
	for attempt in 3:
		await _to_the_mark(6.0)
		await _at("the crag")
		var t0: float = p.sim_s
		while v.is_in_fight() and not _down() and p.sim_s - t0 < 240.0:
			var d: Dictionary = await p.duel(style, 60.0, "crag", 45.0, 0.3)
			print("FIGHT crag ", {"kills": d.get("kills"), "hp0": d.get("hp0"), "hp1": d.get("hp1"), "s": d.get("secs"), "down": d.get("downed")})
			await p.frames(30)
		if not _down():
			if _line().fact(0, "crag") > 0:
				break
			var left := ValleyOrientation.CRAG_OUTLAWS.filter(func(id: String) -> bool: return bool(v.combat_encounters.get_target_status(id).get("alive", false)))
			print("  still standing: ", left)
			if left.is_empty():
				break
			await p.walk_keys(v.combat_encounters.get_target_status(left[0])["pos"], 3.0, 20.0, false)
			continue
		await _at("struck down at the crag")
		await _after_a_fall()
	await p.idle(2.0)
	await _read()
	await _at("the crag is quiet")
	var goal: Dictionary = preload("res://quests/quest_goal.gd").goal(v, 0)
	if _line().current_step_id(0) == "wagon":
		await p.go(goal["pos"], 2.2, false)
		for _i in 8:
			p.look_at(goal["pos"])
			await p.frames(30)
			if p.hud_prompt().contains(WilkinLine.words("wagon.prompt")):
				break
			await p.key("E")                            # what the dead let fall lies nearer
			await p.frames(30)
			await p.close_all()
		await _at("the wagon")
		await p.key("E")
		await p.frames(60)
		await _at("the tally")
		await p.key("1")
		await _read()
	await _at("after the crag")
	var back: Array = (p.trail as Array).slice(maxi(0, from - 1))
	var far := 0.0
	for i in range(back.size() - 1, -1, -1):           # down the hill as he came up, till the slope is behind him
		far = (back[i] as Vector3).distance_to(goal["pos"]) if not goal.is_empty() else far
		await p.walk_keys(back[i], 1.0, 6.0, false)
		if far > 55.0:
			break
	if _line().current_step_id(0) != "barrow":
		await _over("the crag did not open the way to Hollowbone")
		return false
	return true


## He lies there, and then somewhere else: what he is told, and by whom. He does what stands on the key, and waits till he can walk.
func _after_a_fall() -> void:
	for i in 12:
		await p.idle(5.0)
		await _at("after the fall %d" % i)
		if p.v._is_any_modal_open():
			await _read()
		elif ValleyCaptive.holds(p.v):
			await p.key("E")
			await p.idle(1.0)
			var ids: PackedStringArray = p.card_ids()
			print("  at the post: ", ids, " ", p.card_text().left(300))
			if not ids.is_empty():
				await p.key("1")
				await p.idle(2.0)
				await p.close_all()
		elif not _down():
			return


func _hollowbone() -> void:
	var v: LivingValley = p.v
	await _to_the_mark(9.0)
	var bw := v.world.barrow_pos
	var out := v.world.barrow_out()
	await p.go(bw + out * 11.0, 1.2, false)
	await p.go(bw + out * 4.0, 0.7, false)
	p.look_at(bw)
	await p.frames(20)
	await _at("Hollowbone's mouth")
	await p.key("E")
	await p.idle(2.0)
	if not v._in_dungeon:
		await _over("the barrow let nobody in")
		return
	await _read()
	await _at("below")
	var boy := ValleyWilkin.of(v)
	var b := v.world.dungeon_bestiary
	var r := ValleyWilkin.refuge(v)
	var a := v.player_actor
	var t0: float = p.sim_s
	var shot_at := 0.0
	while p.sim_s - t0 < 900.0:
		if _down():
			await _at("struck down below")
			await _after_a_fall()
			await _over("fallen in Hollowbone")
			return
		if b.occupants.any(func(o: Dictionary) -> bool: return bool(o.alive) and bool(o.awake) and b.cell_to_world(o.cell).distance_to(a.global_position) < 12.0):
			var d: Dictionary = await p.duel(style, 60.0, "half", 14.0, 0.3)
			print("FIGHT below ", {"kills": d.get("kills"), "hp0": d.get("hp0"), "hp1": d.get("hp1")})
			if int(d.get("swings", 0)) > 0 or _down():
				continue
		var goal: Vector3 = r.call(&"outside") if r != null else boy.spot(v)
		var there := a.global_position.distance_to(goal) < 2.5
		if there and boy.way_clear(v):
			break
		if p.sim_s - shot_at > 40.0:
			shot_at = p.sim_s
			await _at("in the halls")
		var to := goal
		if there:
			for o: Dictionary in b.occupants:
				if bool(o.alive) and not bool(o.get("db_seated", false)) and (r == null or ((r.get(&"at") as Dictionary).get("back", []) as Array).has(String(o.room_id))):
					to = b.cell_to_world(o.cell)
		var next := to
		for c: Vector3 in b.paths.way(b.world_to_cell(a.global_position), b.world_to_cell(to)):
			next = b.cell_to_world(c)
			if Vector2(next.x - a.global_position.x, next.z - a.global_position.z).length() > 1.8:
				break
		await p.walk_keys(next, 0.6, 3.0)
	await _at("Wilkin's door")
	for _i in 3:
		p.look_at(boy.ear.global_position)
		await p.frames(20)
		if not ValleyTalk.of(v).is_open():
			await p.key("E")
			await p.frames(40)
		if ValleyTalk.of(v).is_open():
			break
	await _first_rows("wilkin", ["marta", "oil", "run"])
	await _read()
	await _at("Wilkin runs")
	if _line().fact(0, "sent") < 1:
		await _over("Wilkin was not sent home")
		return
	t0 = p.sim_s
	var mouth := v.world.dungeon_entrance_world()
	while v._in_dungeon and p.sim_s - t0 < 240.0 and not _down():
		var next := mouth
		for c: Vector3 in b.paths.way(b.world_to_cell(a.global_position), b.world_to_cell(mouth)):
			next = b.cell_to_world(c)
			if Vector2(next.x - a.global_position.x, next.z - a.global_position.z).length() > 1.8:
				break
		await p.walk_keys(next, 0.6, 3.0)
		if a.global_position.distance_to(mouth) < 2.5:
			await _at("the stair")
			await p.key("E")
			await p.idle(2.0)
	await _at("up again")

	# ---- home
	var e := FlagonDoor.of(v).entry()
	var od: Vector3 = e["out_dir"]
	await p.go((e["door"] as Vector3) + od * 3.0, 0.8, true)
	await p.go((e["door"] as Vector3) - od * 1.6, 0.6, false)
	await _at("home again")
	var m := await _talk_with(LineT_MARTA, ["boy", "glad"], "home")
	print("TALK home ", m)
	await _read()
	await _over("played to its end" if _line().status(0) not in [OrientationLine.ST_ACTIVE, OrientationLine.ST_WAITING] else "Marta has not closed it")


func _first_rows(tag: String, want: Array) -> void:
	var t := ValleyTalk.of(p.v)
	for id: String in want:
		await p.frames(40)
		print("SAYS '%s' | %s" % [str(t.panel.get(&"_text").text).left(300), _rows(t)])
		await _shot("%02d_%s_%s" % [_pic, tag, id])
		if not t.is_open() or not _rows(t).has(TalkScenes.ROW + id):
			print("  no row ", id)
			return
		await _take_row(t, TalkScenes.ROW + id)
	await p.frames(40)
	if t.is_open():
		await _leave_talk(t)
