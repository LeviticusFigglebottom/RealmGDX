extends SceneTree
## Lane first-look (docs/prod/first-look/README.md): a new journey as a player meets it, windowed, through the real
## launcher: title -> New Journey -> Who You Are -> Begin -> the valley, then the road to the Flagon's door on foot
## (the move keys, real collision), the hours of the day, the landmarks and the first talk.
##   godot --path game --script res://tools/visual_audit/first_look.gd -- out=<dir> [res=1920x1080] [disc=blade|bow|staff]
##     [seed=N] [preset=<creator preset>] [only=arrival,choice,walk,hours,land,yard,talk] [hours=5.5,6.5,12,17,18,...]
## Shots: `<tag>_<shot>.jpg`. Nothing is staged before Begin; after it every shot names what moved the hero.

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const PATHS := {
	"blade": ["raised.market_town", "youth.poacher", "became.hunter", "drive.debt"],
}

var _a := {"out": "user://first_look", "res": "1920x1080", "disc": "blade", "seed": "", "preset": "wayfarer",
	"only": "arrival,choice,walk,hours,land,yard,talk", "hours": "5.6,6.6,9,12,16,17.5,18,18.5,19,19.5,20.2,0", "weather": "", "tag": "", "quality": "High"}
var _res := Vector2i(1920, 1080)
var _launcher: Node = null
var _t_valley := 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			_a[kv[0]] = kv[1]
	var wh := String(_a.res).split("x")
	_res = Vector2i(int(wh[0]), int(wh[1]))
	if String(_a.tag) == "":
		_a.tag = "%s%s" % [_a.disc, ("_s" + String(_a.seed)) if String(_a.seed) != "" else ""]
	call_deferred("_run")


func _wants(part: String) -> bool:
	return part in String(_a.only).split(",")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _save(shot: String, note := "") -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var path := "%s/%s_%s.jpg" % [_a.out, _a.tag, shot]
	img.save_jpg(path, 0.92)
	print("first_look: %s %s" % [path.get_file(), note])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("first_look: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(String(_a.out))
	var tmp := OS.get_user_data_dir().path_join("first_look_tmp_%d" % OS.get_process_id())   # its own: two captures may run side by side
	DoorTest._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.size = _res
	root.position = Vector2i.ZERO
	await _frames(6)
	if _wants("tour"):
		_tour_on = true
		_ticker()
	_launcher = DoorTest.make_launcher(self, tmp, "first")
	await _seconds(1.5)
	await _hold(14.0, "00_title")
	var menu: MainMenu = _launcher.get("menu_node") as MainMenu
	menu.start_new_game_flow(1)
	await _seconds(0.5)
	if String(_a.seed) != "":
		menu.set_world_seed(int(String(_a.seed)))
	for st: int in [MainMenu.STEP_REALM, MainMenu.STEP_RULES, MainMenu.STEP_HISTORY, MainMenu.STEP_ORIGIN]:
		menu.set_wizard_step(st)
		await _seconds(0.4 if st != MainMenu.STEP_HISTORY else 2.0)
		# A first journey leaves the Advanced pages (rules, history) alone: a glance, not a read.
		await _hold(7.0, "01_journey_%d" % st, 8.0 if st in [MainMenu.STEP_RULES, MainMenu.STEP_HISTORY] else 50.0)
	if _wants("pause"):
		await _save("origin_page")
	(menu.find_child("WizardNextButton", true, false) as Button).pressed.emit()
	await _seconds(0.8)
	var cc: CharacterCreator = menu._creator_view
	if cc == null:
		push_error("first_look: the creator did not open")
		quit(1)
		return
	if _wants("creator"):
		await _creator_faces(cc)
	await _hold(10.0, "02_creator")
	cc.apply_preset(String(_a.preset))
	cc.set_page("lifepath")
	await _hold(8.0, "03_lifepath", 25.0)
	var stages := CreatorRules.stage_ids()
	for i in stages.size():
		cc.choose_option(stages[i], String((PATHS["blade"] as Array)[i]), false)
		await _hold(4.0, "", 20.0)                         # tour: a player reads each stage's choices, skims the rest
	cc.choose_discipline(String(_a.disc))
	cc.set_character_name("Maud Fenwick")
	cc.set_page("summary")
	await _seconds(0.3)
	await _hold(8.0, "04_summary")
	(cc.find_child("CreatorNextButton", true, false) as Button).pressed.emit()
	var t0 := Time.get_ticks_msec()
	while (_launcher.get("active_world") == null or not (_launcher.get("active_world") as Node) is LivingValley) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	var v := _launcher.get("active_world") as LivingValley
	if v == null:
		push_error("first_look: Begin did not reach the valley")
		quit(1)
		return
	_t_valley = Time.get_ticks_msec()
	print("first_look: Begin -> valley node %d ms" % (_t_valley - t0))
	await _arrival(v)
	await _hold(10.0, "10_arrival_card")
	if String(_a.weather) != "":
		v.set_live_weather(String(_a.weather))
	if _wants("choice"):
		await _choice(v)
	if _wants("pause"):
		await _pause_ways(v)
	if _wants("walk"):
		await _walk(v)
	if _wants("hours"):
		await _hours(v)
	if _wants("far"):
		await _hours(v, true)
	if _wants("place"):
		await _place(v)
	if _wants("land"):
		await _land(v)
	if _wants("yard"):
		await _yard(v)
	if _wants("quest"):
		await _quest(v)
	if _wants("faces"):
		await _faces_valley(v)
		await _faces_inn(v)
	if _wants("cost"):
		await _cost(v)
	if _wants("resume"):
		await _resume(v)
	if _wants("huds"):
		await _huds(v)
	if _wants("talk"):
		await _talk(v)
	if _wants("leave"):
		await _leave()
	if _wants("town"):
		var vt2 := _launcher.get("active_world") as LivingValley
		if vt2 != null:
			await _town(vt2)
	_tour_on = false
	if _wants("tuft"):
		var vt := _launcher.get("active_world") as LivingValley      # after `leave`, the valley the door let out into
		if vt != null:
			await _tuft(vt)
	_tour_on = false
	DoorTest._rm_tree(tmp)
	print("first_look: done")
	quit(0)


## From the card's lift: what the player sees, second by second, hands off the keys.
## `only=...,tour`: the first minutes at a player's pace. A frame every `every` s (default 25) whatever is happening,
## `w_<seconds>.jpg`, and the sounds playing then in the log; `_hold` waits as a player reads, only on a tour.
var _tour_on := false
var _tour_t0 := 0


func _hold(sec: float, shot: String, cap := 50.0) -> void:
	if not _wants("tour"):
		return
	if shot != "":
		await _save(shot)
	# `pace`: as long as a player takes to read what is on the screen (about 230 words a minute), never less than `sec`.
	var read_s := _words_on_screen() / 3.8 if _wants("pace") else 0.0
	var hold := clampf(maxf(sec, read_s), sec, maxf(cap, sec))
	print("first_look: hold %.0f s (%.0f s to read) %s" % [hold, read_s, shot])
	await _seconds(hold)


## The words a player has not read yet: every visible Label, RichTextLabel and Button on screen whose text was not
## there at the last hold (the pinned quest card and the HUD are read once, not again at every stop).
var _read_before := {}
func _words_on_screen() -> float:
	var n := 0
	var now := {}
	for c: Node in root.find_children("*", "", true, false):
		var t := ""
		if c is Label and (c as Label).is_visible_in_tree():
			t = (c as Label).text
		elif c is RichTextLabel and (c as RichTextLabel).is_visible_in_tree():
			t = (c as RichTextLabel).get_parsed_text()
		elif c is Button and (c as Button).is_visible_in_tree():
			t = (c as Button).text
		if t != "" and (c as CanvasItem).modulate.a > 0.2:
			now[t] = true
			if not _read_before.has(t):
				n += t.split(" ", false).size()
	_read_before.merge(now)
	return float(n)


func _ticker() -> void:
	_tour_t0 = Time.get_ticks_msec()
	var every := float(_a.get("every", "25"))
	var n := 0
	while _tour_on:
		await _seconds(0.5)
		var el := (Time.get_ticks_msec() - _tour_t0) / 1000.0
		if el >= (n + 1) * every:
			n += 1
			# Flat players (music, beds, ambience) by what they play; placed ones only counted, by stream.
			var flat := []
			var placed := {}
			for p: Node in root.find_children("*", "", true, false):
				if not ((p is AudioStreamPlayer or p is AudioStreamPlayer3D) and bool(p.get("playing")) and not bool(p.get("stream_paused"))):
					continue
				var stv: Variant = p.get("stream")
				var what := String(p.name)
				if stv is AudioStream:
					var rp := (stv as AudioStream).resource_path
					what = rp.get_file() if rp != "" else ((stv as AudioStream).get_class() + ":" + String(p.name))
				if p is AudioStreamPlayer:
					flat.append("%s@%.0fdB" % [what, float(p.get("volume_db"))])
				else:
					placed[what] = int(placed.get(what, 0)) + 1
			await _save("w_%03d" % int(el), "scene=%s flat=%s placed=%s" % [String(_launcher.get("active_scene_id")) if _launcher != null else "-", str(flat), str(placed)])


func _arrival(v: LivingValley) -> void:
	var veil: CanvasLayer = _launcher.call(&"loading_veil")
	while veil != null and veil.visible and Time.get_ticks_msec() - _t_valley < 30000:
		await process_frame
	var t0 := Time.get_ticks_msec()
	print("first_look: the card is gone; weather=%s hour=%.2f pos=%s yaw=%.2f" % [v.weather_sim.weather_state if v.weather_sim != null else "?",
		v.atmosphere_rig.get_hour(), v.player_actor.global_position, v.player_ctrl.cam_yaw])
	if not _wants("arrival"):
		await _seconds(7.0)
		return
	for t: float in [0.0, 1.0, 2.0, 3.0, 4.5, 6.0, 8.0, 12.0]:
		while Time.get_ticks_msec() - t0 < int(t * 1000.0):
			await process_frame
		await _save("10_arrival_%04.1fs" % t, "draws=%d" % RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _choice(v: LivingValley) -> void:
	var o: Node = v.get_node_or_null("ValleyOrientation")
	if o == null:
		return
	# The keys the card shows, as a player presses them.
	await _key(&"dialogue_next")
	await _seconds(0.3)
	await _save("11_choice_second")
	await _key(&"dialogue_choice_1")
	await _seconds(1.0)
	await _save("12_after_choice", "step=%s" % String(o.call(&"current_step_id")))
	await _hold(6.0, "")


## `only=choice,pause`: the pause menu and what it opens (the annals, the codex, the almanac, photo mode).
func _pause_ways(v: LivingValley) -> void:
	v.pause_menu.open()
	await _seconds(0.6)
	await _save("pause_menu")
	v.pause_menu.close()
	for part: Array in [["annals", func() -> void: v.action_open_realm_hub(&"chronicle"), func() -> void: v.hud_orchestrator.close_screens()],
			["codex", func() -> void: v.action_open_codex(), func() -> void: v.action_close_codex()],
			["almanac", func() -> void: v.action_toggle_season_almanac(true), func() -> void: v.action_toggle_season_almanac(false)],
			["photo", func() -> void: v.action_toggle_photo_mode(true), func() -> void: v.action_toggle_photo_mode(false)]]:
		(part[1] as Callable).call()
		await _seconds(0.8)
		await _save("pause_%s" % part[0])
		(part[2] as Callable).call()
		await _seconds(0.3)


func _key(action: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


func _face(v: LivingValley, to: Vector3, pitch := -0.2) -> void:
	var d := to - v.player_actor.global_position
	v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
	v.player_ctrl.cam_pitch = pitch


## Walks with the move key toward each point in turn; a shot every `every` seconds. Reports where the hero sticks.
func _walk_to(v: LivingValley, pts: Array, shot: String, every := 1.6, max_s := 60.0) -> void:
	var a := v.player_actor
	var n := 0
	var t0 := Time.get_ticks_msec()
	var t_shot := 0
	var queue: Array = pts.duplicate()
	var tried: Array = []                                # the ways round already used for the current point
	while not queue.is_empty():
		var p: Vector3 = queue.pop_front()
		var detour := queue.size() > 0 and bool(p.y == -1000.0)
		if detour:
			p.y = 0.0
		var best := INF
		var t_best := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
			var d := Vector2(p.x - a.global_position.x, p.z - a.global_position.z).length()
			if d < (1.4 if detour else 0.9):
				if not detour:
					tried.clear()
				break
			if d < best - 0.15:
				best = d
				t_best = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - t_best > 2500:
				# As a player would: step round what is in the way (the clearer side, 3 m), then on to the point.
				if detour:                               # a way round that is itself shut: give it up, back to the point
					break
				var side := _round_side(v, p, tried)
				if side != Vector3.INF:
					print("first_look: round an obstacle (%s) at %s toward %s, by %s" % [shot, a.global_position, p, side])
					queue.push_front(p)
					queue.push_front(Vector3(side.x, -1000.0, side.z))
				else:
					print("first_look: STUCK %s at %s toward %s (%.1f m left)" % [shot, a.global_position, p, d])
					tried.clear()
				break
			var dv := p - a.global_position
			v.player_ctrl.cam_yaw = lerp_angle(v.player_ctrl.cam_yaw, atan2(-dv.x, -dv.z), 0.08)
			Input.action_press(&"move_forward")
			await process_frame
			if Time.get_ticks_msec() - t_shot > int(every * 1000.0):
				t_shot = Time.get_ticks_msec()
				await _save("%s_%02d" % [shot, n], "pos=%s road10=%.3f" % [a.global_position, _road_luma(v)])
				n += 1
	Input.action_release(&"move_forward")
	await _seconds(0.6)
	await _save("%s_%02d_end" % [shot, n], "pos=%s" % a.global_position)


## Where to step to get round what stops the hero on the way to `p`: the first way (60, 100, 140 degrees to either side,
## then straight back) with 3 m clear at the waist, or INF. `tried` holds the ways already used for this point.
func _round_side(v: LivingValley, p: Vector3, tried: Array = []) -> Vector3:
	var a := v.player_actor
	var fwd := Vector3(p.x - a.global_position.x, 0.0, p.z - a.global_position.z).normalized()
	var space := v.get_world_3d().direct_space_state
	var eye := a.global_position + Vector3.UP * 0.9
	for deg: float in [60.0, -60.0, 100.0, -100.0, 140.0, -140.0, 180.0]:
		if tried.has(deg):
			continue
		var dir := fwd.rotated(Vector3.UP, deg_to_rad(deg))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + dir * 3.5, 1, [a.get_rid()]))
		var free_len := 3.5 if hit.is_empty() else eye.distance_to(hit.position)
		if free_len >= 3.0:
			tried.append(deg)
			return a.global_position + dir * (free_len - 0.6)
	return Vector3.INF


## From where the journey opens to the Flagon's door, on foot.
func _walk(v: LivingValley) -> void:
	var e := FlagonDoor.of(v).entry()
	var out: Vector3 = e["outside"]
	var pts: Array = []
	var arr: Object = v.get_node_or_null("ValleyArrival")
	if arr != null:
		pts = arr.call(&"road_points")
	pts.append(out + (e["out_dir"] as Vector3) * 2.0)
	await _walk_to(v, pts, "20_walk", float(_a.get("walk_every", "1.6")))


## Through the Flagon's door with the interact key, then Marta: the first talk as a player has it.
## Everyone in the valley who can be talked to, from a step and a half before them: the conversation's portrait.
func _faces_valley(v: LivingValley) -> void:
	var t := ValleyTalk.of(v)
	for c: Dictionary in t._candidates():
		if _a.has("who"):
			break
		var key := String(c.key)
		var a: ValleyResidents.Agent = t._residents().agent(key)
		var at: Vector3 = a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.5
		await _stand(v, at, a.pos, -0.2, 0.2)
		t.talking_key = key
		var id := t._person_for(c)
		if id == 0 or t.talk_to(id).is_empty():
			print("first_look: no talk with %s" % key)
			continue
		await _seconds(1.4)
		await _save("80_valley_%s" % key, _shot_line(t.shot) + " yaw=%.2f look=%.2f head=%.2f seated=%s phase=%s kind=%s" % [a.yaw, a.talk_look, a.head_yaw, a.seated, a.phase, a.pose_kind])
		t.close()
		await _frames(4)


func _faces_inn(v: LivingValley) -> void:
	var sc := await _enter_inn(v)
	if sc == null:
		return
	var b: Object = sc.get("bubble")
	var a: RigActor = (sc.get("pc") as PlayerController).actor
	var panel: DialoguePanel = sc.get("panel")
	for id: int in b.get("npcs"):
		var n: RigActor = b.get("npcs")[id]
		if not n.is_present() or n.is_down():
			continue
		var nm := String(b.get("store").call(&"first_name", id))
		if _a.has("who") and not nm in String(_a.who).split(","):
			continue
		a.global_position = n.global_position + Vector3(sin(n.rotation.y), 0.1, cos(n.rotation.y)) * Vector3(1.5, 1.0, 1.5)
		a.velocity = Vector3.ZERO
		b.call(&"teleported", a)
		await _seconds(0.3)
		sc.call(&"send", &"dialogue_choice", {"npc": n.actor_id, "choice": "open"})
		await _seconds(1.4)
		var shot: Dictionary = sc.get("_shot")
		if int(shot.get("hidden", 0)) + 2 - int(shot.get("shoulders", 2)) > 0:          # what stands before the face
			var f: Vector3 = TalkLens.face_of(n.rig)
			var side := (f - (shot.at as Vector3)).cross(Vector3.UP).normalized()
			for off: Vector3 in [Vector3.ZERO, side * 0.22 - Vector3(0, 0.22, 0), side * -0.22 - Vector3(0, 0.22, 0), side * 0.2 - Vector3(0, 0.4, 0), side * -0.2 - Vector3(0, 0.4, 0)]:
				var h: Dictionary = n.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(shot.at, f + off, 1, [a.get_rid(), n.get_rid()]))
				if not h.is_empty():
					print("first_look: before %s at %.2f m of %.2f: %s %s" % [nm, (shot.at as Vector3).distance_to(h.position), (shot.at as Vector3).distance_to(f), (h.collider as Node).get_path(), h.position])
		await _save("81_inn_%s" % nm, _shot_line(sc.get("_shot")) + " sit=%s gaze=%.0f" % [n.sitting, _gaze_off(n.rig)])
		panel.close()
		await _seconds(0.5)


## How far a speaker really looks past the lens, deg.
func _gaze_off(rig: VoxelRig) -> float:
	var d := root.get_camera_3d().global_position - TalkLens.face_of(rig)
	return rad_to_deg(angle_difference(TalkLens.gaze_of(rig), atan2(d.x, d.z)))


func _shot_line(r: Dictionary) -> String:
	if r.is_empty():
		return "NO SHOT"
	return "ok=%s d=%.2f off=%.0f hidden=%d shoulders=%d clear=%s crossed=%s near=%.2f cost=%.2f" % [r.ok, r.d, r.off_face, r.hidden, r.shoulders, r.wall_clear, r.crossed, r.other_near, r.cost]


## Through the Flagon's door; null when it does not open.
func _enter_inn(v: LivingValley) -> Node:
	var e := FlagonDoor.of(v).entry()
	await _stand(v, e["outside"], e["door"], -0.1, 0.8)
	await _save("70_at_door")
	if _wants("save"):
		v.action_quick_save()
		await _seconds(0.6)
		await _save("69_quick_save")
	await _key(&"interact")
	var t0 := Time.get_ticks_msec()
	while String(_launcher.get("active_scene_id")) != "inn" and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var sc: Node = _launcher.get("active_world")
	var veil: CanvasLayer = _launcher.call(&"loading_veil")
	while veil.visible and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	if String(_launcher.get("active_scene_id")) != "inn":
		print("first_look: the door did not open")
		return null
	await _seconds(2.0)
	return sc


## The HUD of the places past the valley: the barrow's dark, the Sunken Vault, and the hamlet down the road.
func _huds(v: LivingValley) -> void:
	v.action_toggle_dungeon()
	await _seconds(3.5)
	await _save("hud_barrow")
	for place: String in ["dungeon", "hamlet"]:
		var r: Dictionary = _launcher.call(&"travel_to_realm", place)
		print("first_look: travel %s %s" % [place, r.get("reason", "ok")])
		var t0 := Time.get_ticks_msec()
		while (String(_launcher.get("active_scene_id")) != place or (_launcher.call(&"loading_veil") as CanvasLayer).visible) and Time.get_ticks_msec() - t0 < 60000:
			await process_frame
		await _seconds(4.0)
		await _save("hud_%s" % place)


## Save, go back to the title and Continue, as the menus do it: once on the lane outdoors, once in the Flagon.
func _resume(v: LivingValley) -> void:
	await _stand(v, Vector3(-3.0, 0.0, 9.0), Vector3(-20.0, 0.0, 30.0), -0.14, 0.6)
	await _save("90_outdoors_at_save", "pos=%s" % v.player_actor.global_position)
	print("first_look: outdoor save ", bool(v.action_quick_save(true).get("ok", false)))
	var back := await _title_and_continue(v, "91_outdoors")
	if not back is LivingValley:
		return
	var sc := await _enter_inn(back as LivingValley)
	if sc == null:
		return
	await _save("92_indoors_at_save")
	print("first_look: indoor save ", bool((sc.call(&"quicksave") as Dictionary).get("ok", false)))
	await _title_and_continue(sc, "93_indoors")


func _title_and_continue(w: Node, shot: String) -> Node:
	var old := w.get_instance_id()
	if w.has_signal(&"return_to_menu_requested"):
		w.emit_signal(&"return_to_menu_requested")
	else:
		w.call(&"request_return_to_menu")
	await _seconds(3.0)
	await _save(shot + "_title")
	var menu := _launcher.get("menu_node") as MainMenu
	if menu == null:
		print("first_look: no title after leaving")
		return null
	menu.call(&"trigger_continue")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		var up: Variant = _launcher.get("active_world")
		if is_instance_valid(up) and (up as Node).get_instance_id() != old:
			break
		await process_frame
	var veil: CanvasLayer = _launcher.call(&"loading_veil")
	while veil != null and veil.visible and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	await _seconds(0.4)
	await _save(shot + "_continued", "scene=%s" % String(_launcher.get("active_scene_id")))
	await _seconds(6.0)
	var now: Node = _launcher.get("active_world")
	await _save(shot + "_continued_6s", "scene=%s pos=%s" % [String(_launcher.get("active_scene_id")), (now.get("player_actor") as Node3D).global_position if now is LivingValley else "-"])
	return now


func _talk(v: LivingValley) -> void:
	var sc := await _enter_inn(v)
	if sc == null:
		return
	var bm: Object = sc.get("bubble")
	var pcm: PlayerController = sc.get("pc")
	var mt: RigActor = bm.get("npcs")[bm.get("store").call(&"person_by_key", &"marta")]
	var head := mt.global_position + Vector3(0, 1.6, 0)
	var vs := root.get_visible_rect().size
	var sp := pcm.cam.unproject_position(head)
	await _save("71_inn_first", "marta on screen at %.0f%%, %.0f%% (behind=%s)" % [sp.x / vs.x * 100.0, sp.y / vs.y * 100.0, pcm.cam.is_position_behind(head)])
	await _hold(6.0, "")
	if _wants("tour"):                                   # a player looks about: the hearth, then back to the bar
		var pcl: PlayerController = sc.get("pc")
		var y0 := pcl.cam_yaw
		for k: int in 40:
			pcl.cam_yaw = lerp_angle(y0, y0 - 0.9, (k + 1) / 40.0)
			await process_frame
		await _hold(3.0, "71b_look_hearth")
		for k: int in 40:
			pcl.cam_yaw = lerp_angle(y0 - 0.9, y0, (k + 1) / 40.0)
			await process_frame
	if _wants("inncam"):
		var pc0: PlayerController = sc.get("pc")
		for va: Array in [[384.0, -0.17, 190.0, 0.0], [390.0, -0.08, 188.0, 0.0]]:
			pc0.tp_fov_offset = float(va[3])
			pc0.actor.global_position = sc.call(&"vpos", Vector3(va[2], 0.0, va[0])) * Vector3(1, 0, 1) + Vector3(0, pc0.actor.global_position.y, 0)
			pc0.cam_yaw = float(va[1]) + PI
			pc0.actor.face_yaw = float(va[1])
			await _seconds(1.0)
			print("first_look: hero at %s, lens %s, %s" % [pc0.actor.global_position / 0.0625, pc0.cam.global_position / 0.0625, (sc.get("bubble").get("npcs") as Dictionary).values().map(func(n: RigActor) -> String: return "%s %s" % [n.name, (n.global_position / 0.0625).round()]) if float(va[1]) == 0.0 else ""])
			await _save("75_inncam_%03d_%03d_%02d_%02d" % [int(va[0]), int(va[2]), int(float(va[1]) * 100.0), int(va[3])])
	var b: Object = sc.get("bubble")
	var marta: RigActor = b.get("npcs")[b.get("store").call(&"person_by_key", &"marta")]
	var pc: PlayerController = sc.get("pc")
	pc.actor.global_position = marta.global_position + Vector3(-1.6, 0.1, -0.4)
	var d := marta.global_position - pc.actor.global_position
	pc.cam_yaw = atan2(-d.x, -d.z)
	pc.actor.face_yaw = atan2(d.x, d.z)
	await _seconds(0.5)
	await _key(&"interact")
	await _seconds(1.5)
	var panel: DialoguePanel = sc.get("panel")
	if not panel.visible:
		sc.call(&"send", &"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
		await _seconds(1.5)
	print("first_look: talk open=%s choices=%d plaque=%s name=%s more=%s" % [panel.visible, panel.choice_buttons().size(), panel._plaque.size, panel._name.text, panel._more.text])
	await _save("72_marta_first")
	await _hold(14.0, "")
	for _i in panel.choice_buttons().size() - 1:
		panel.move_selection(1)
	await _seconds(0.5)
	await _save("73_marta_last_row")
	for ch: int in [1, 3]:                              # answers: the panel grows with them
		await _key(StringName("dialogue_choice_%d" % ch))
		await _seconds(1.5)
		await _save("74_answer_%d" % ch)
		await _hold(12.0, "")


## `only=...,leave,town`: after the Flagon, the evening a player spends: the notice board (read, one notice taken), a
## stall (a measure of grain bought), then the road out of town to the first milestone, on foot.
func _town(v: LivingValley) -> void:
	var dp: Object = v.call(&"_deeds_presenter")
	# The notice board.
	var board := ValleyDeeds.NOTICE_BOARD_POS
	var here := v.player_actor.global_position
	var near_b := board + (Vector3(here.x, 0, here.z) - board).normalized() * 1.6
	await _walk_to(v, [near_b], "80_to_board", 6.0, 40.0)
	_face(v, board, -0.15)
	await _seconds(0.6)
	var it: Dictionary = v.call(&"interact_target")
	await _save("81_board_prompt", "target=%s" % String(it.get("kind", "")))
	await _key(&"interact")
	await _seconds(1.0)
	if not (dp.get("_card") != null and bool((dp.get("_card") as Object).call(&"is_open"))):
		print("first_look: the key did not open the board (target %s); opened as the card does" % String(it.get("kind", "")))
		dp.call(&"open_board")
		await _seconds(0.8)
	await _hold(10.0, "82_board")
	var rows: Array = (dp.call(&"_board") as Object).call(&"notices", v.local_slot)
	if not rows.is_empty():
		dp.call(&"_on_choice", "accept:" + String((rows[0] as Dictionary).quest_id))
		await _seconds(1.0)
		await _hold(6.0, "83_board_taken")
	dp.call(&"close_card")
	await _seconds(0.8)
	# A stall: the nearest one keeping a stall in the market.
	var store: Object = (v.session.get(&"deeds") as Object).call(&"ensure")
	var best: Dictionary = {}
	var bd := INF
	for o: Dictionary in dp.call(&"observers"):
		var ex: Dictionary = store.extra.get(int(o.id), {})
		if String(ex.get("job", "")) in ["merchant", "weaver", "broker", "caravaner"]:
			var d := _to_stall(v, o.pos as Vector3)          # one standing at a market stall
			print("first_look: trader %s (%s) %.1f m from a stall" % [store.display_name(int(o.id)), String(ex.get("job", "")), d])
			if d < bd:
				bd = d
				best = o
	if not best.is_empty() and bd > 4.0:
		print("first_look: no trader stands at a stall at this hour (nearest %.1f m); the nearest one is used" % bd)
	if not best.is_empty():
		var kp: Vector3 = best.pos
		await _walk_to(v, [kp + (v.player_actor.global_position - kp).normalized() * 1.8], "84_to_stall", 6.0, 40.0)
		_face(v, kp, -0.12)
		await _seconds(0.6)
		var it2: Dictionary = v.call(&"interact_target")
		await _save("85_stall_prompt", "target=%s keeper=%s" % [String(it2.get("kind", "")), store.display_name(int(best.id))])
		if String(it2.get("kind", "")) == "deeds_stall":
			await _key(&"interact")
		else:
			print("first_look: at the stall the prompt is %s, not the stall; opened as the card does" % String(it2.get("kind", "")))
			dp.call(&"open_stall", int(best.id))
		await _seconds(1.0)
		await _hold(8.0, "86_stall")
		dp.call(&"_on_choice", "buy_grain")
		await _seconds(1.2)
		await _hold(5.0, "87_bought")
		dp.call(&"close_card")
		await _seconds(0.6)
	# The road out, to the first milestone.
	var plan: Object = v.world.landscape.get("site_plan")
	var ms: Vector2 = Vector2.INF
	var here2 := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	if plan != null:
		for st: Dictionary in plan.get("sites"):
			if String(st.get("type", "")) == "milestone" and (st["pos"] as Vector2).distance_to(here2) < ms.distance_to(here2):
				ms = st["pos"]
	if ms == Vector2.INF:
		print("first_look: no milestone in the site plan")
		return
	var pts: Array = []
	var best_road: PackedVector2Array
	var best_d := INF
	for rd: Variant in (v.world.get_road_splines() as Dictionary).values():
		if rd is PackedVector2Array:
			for p: Vector2 in rd:
				if p.distance_to(ms) < best_d:
					best_d = p.distance_to(ms)
					best_road = rd
	if best_road.size() > 1:
		var i_here := 0
		var i_ms := 0
		for i in best_road.size():
			if best_road[i].distance_to(here2) < best_road[i_here].distance_to(here2):
				i_here = i
			if best_road[i].distance_to(ms) < best_road[i_ms].distance_to(ms):
				i_ms = i
		var step := 1 if i_ms >= i_here else -1
		var last := Vector2.INF
		for i in range(i_here, i_ms + step, step):
			if last == Vector2.INF or best_road[i].distance_to(last) > 6.0:
				pts.append(Vector3(best_road[i].x, 0.0, best_road[i].y))
				last = best_road[i]
	pts.append(Vector3(ms.x, 0.0, ms.y) + Vector3(1.5, 0.0, 1.5))
	print("first_look: the road out, %d points to the milestone at %s (%.0f m from the road)" % [pts.size(), ms, best_d])
	await _walk_to(v, pts, "88_road_out", 25.0, 240.0)
	_face(v, Vector3(ms.x, 0.0, ms.y), -0.1)
	await _hold(10.0, "89_milestone")


## How far a point is from the nearest market stall of the square (the site plan's `market_stall` props).
func _to_stall(v: LivingValley, at: Vector3) -> float:
	var plan: Object = v.world.landscape.get("site_plan")
	var best := INF
	if plan != null:
		for st: Dictionary in plan.get("sites"):
			if String(st.get("type", "")) == "market_stall":
				best = minf(best, (st["pos"] as Vector2).distance_to(Vector2(at.x, at.z)))
	return best


## The road 10 m ahead of the hero at night: the picture's mean brightness (0..1, sRGB) in a small box there.
func _road_luma(v: LivingValley) -> float:
	var a := v.player_actor
	var cam := v.player_ctrl.cam
	var fwd := Vector3(-cam.global_basis.z.x, 0.0, -cam.global_basis.z.z).normalized()
	var p := a.global_position + fwd * 10.0
	if cam.is_position_behind(p):
		return -1.0
	var img := root.get_texture().get_image()
	var sp := cam.unproject_position(p) * Vector2(img.get_size()) / root.get_visible_rect().size
	var sum := 0.0
	var n := 0
	for dx in range(-24, 25, 4):
		for dy in range(-10, 11, 4):
			var x := clampi(int(sp.x) + dx, 0, img.get_width() - 1)
			var y := clampi(int(sp.y) + dy, 0, img.get_height() - 1)
			sum += img.get_pixel(x, y).get_luminance()
			n += 1
	return sum / maxf(1.0, float(n))


## `only=...,talk,leave`: from the talk with Marta to the door, on foot, turned to the way out, the interact key; then the
## square outside, and a walk across it.
func _leave() -> void:
	var sc: Node = _launcher.get("active_world")
	if sc == null or String(_launcher.get("active_scene_id")) != "inn":
		return
	var panel: DialoguePanel = sc.get("panel")
	if panel != null and panel.visible:
		await _key(&"ui_cancel")
		await _seconds(0.6)
		if panel.visible:
			panel.close()
	await _seconds(1.0)
	var pc: PlayerController = sc.get("pc")
	# As a player goes: round the tables to the arrivals' spot inside the entrance, then down the passage to the door.
	var t0 := Time.get_ticks_msec()
	var t_shot := 0
	var n := 0
	for wv: Vector3 in [Vector3(200.5, 48.0, 404.5), Vector3(190.0, 48.0, 392.0)]:
		var to: Vector3 = sc.call(&"vpos", wv)
		var t_leg := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t_leg < 25000:
			var d := Vector2(to.x - pc.actor.global_position.x, to.z - pc.actor.global_position.z)
			if d.length() < 0.5:
				break
			pc.cam_yaw = lerp_angle(pc.cam_yaw, atan2(-d.x, -d.y), 0.1)
			Input.action_press(&"move_forward")
			await process_frame
			if Time.get_ticks_msec() - t_shot > int(float(_a.get("walk_every", "6")) * 1000.0):
				t_shot = Time.get_ticks_msec()
				await _save("94_to_door_%02d" % n, "pos=%s" % pc.actor.global_position)
				n += 1
		Input.action_release(&"move_forward")
		print("first_look: leg to %s ended %.1fs, %.2f m short" % [wv, (Time.get_ticks_msec() - t_leg) / 1000.0,
			Vector2(to.x - pc.actor.global_position.x, to.z - pc.actor.global_position.z).length()])
	pc.cam_yaw = 0.0
	await _seconds(1.0)
	var it: Dictionary = sc.call(&"interaction")
	await _save("95_door_inside", "prompt=%s" % str(it.get("kind", "")))
	await _key(&"interact")
	t0 = Time.get_ticks_msec()
	while String(_launcher.get("active_scene_id")) != "valley" and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var veil: CanvasLayer = _launcher.call(&"loading_veil")
	while veil != null and veil.visible and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	var v := _launcher.get("active_world") as LivingValley
	if v == null:
		print("first_look: the door did not let me out")
		return
	await _seconds(1.0)
	await _save("96_outside", "pos=%s" % v.player_actor.global_position)
	await _hold(8.0, "")
	await _walk_to(v, [Vector3(-8, 0, -6), Vector3(2, 0, 4)], "97_square", 6.0, 40.0)
	await _hold(15.0, "98_square_stand")


## `only=...,tuft`: a watchman's lantern (ValleyResidents: warm, 1.7, 7.5 m, no shadow) behind the square's grass, seen
## from the square, at 20:30 (3.5 and 6.5 m out) and at noon (no lamp); with `oldshader=<file>`, each again with that
## voxel shader code (before the fix), then the shader is put back.
func _tuft(v: LivingValley) -> void:
	v.hud.visible = false
	if v.hud_orchestrator != null:
		v.hud_orchestrator.visible = false
	v.player_ctrl.input_enabled = false
	var s := Vector3(6, 0, 12)
	var look := Vector3(-16, 0, -20)
	var dir := (look - s).normalized()
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.76, 0.42)
	lamp.light_energy = 1.7
	lamp.omni_range = 7.5
	lamp.shadow_enabled = false
	v.add_child(lamp)
	var sh: Shader = load("res://shaders/voxel.gdshader")
	var now_code := sh.code
	var old_path := String(_a.get("oldshader", ""))
	var old_code := FileAccess.get_file_as_string(old_path) if old_path != "" else ""
	var t_live := Time.get_ticks_msec()
	await _stand(v, s, look, -0.14, 0.5)
	while not (v.world.ground_live_at(s.x, s.z) and v.world.ground_live_at(look.x * 0.3 + s.x * 0.7, look.z * 0.3 + s.z * 0.7)) and Time.get_ticks_msec() - t_live < 30000:
		await process_frame
	await _seconds(3.0)
	print("first_look: tuft ground live after %d ms" % (Time.get_ticks_msec() - t_live))
	for case: Array in [[20.5, 3.5], [20.5, 6.5], [12.0, 0.0]]:
		var h: float = case[0]
		var dist: float = case[1]
		v.atmosphere_rig.set_hour(h)
		var at := s + dir * maxf(dist, 1.0)
		lamp.global_position = Vector3(at.x, v.world.ground_y_at(at.x, at.z) + 1.1, at.z)
		lamp.visible = dist > 0.0
		await _stand(v, s, look, -0.14, 0.8)
		await _save("99_tuft_%05.2f_lamp%.1f_after" % [h, dist])
		if old_code != "":
			sh.code = old_code
			await _seconds(0.5)
			await _save("99_tuft_%05.2f_lamp%.1f_before" % [h, dist])
			sh.code = now_code
			await _seconds(0.3)
	lamp.queue_free()
	v.hud.visible = true
	if v.hud_orchestrator != null:
		v.hud_orchestrator.visible = true
	v.player_ctrl.input_enabled = true


## `only=far`: the mountains round the basin from the square, all four ways, as the player sees them (`dist=400`: as far
## as they saw before).
func _hours(v: LivingValley, far := false) -> void:
	var s := Vector3(2.0, 0.0, 5.0)
	var own_far := v.player_ctrl.cam.far
	if far:
		v.player_ctrl.cam.far = float(_a.get("dist", GraphicsQuality.VIEW_FAR_M))
	var views := [["north", s, s + Vector3(0, 0, -50)], ["east", s, s + Vector3(50, 0, 0)], ["south", s, s + Vector3(0, 0, 50)], ["west", s, s + Vector3(-50, 0, 0)]] if far else [["west", Vector3(-44, 0, 2.5), Vector3(-23, 0, -15)], ["square", Vector3(6, 0, 12), Vector3(-16, 0, -20)], ["east", Vector3(40, 0, -4), Vector3(-10, 0, -6)]]
	if String(_a.get("views", "")) == "rim":            # close under the mountains, and across the whole valley to the far side
		views = [["east_out", Vector3(225, 0, 60), Vector3(300, 0, 60)], ["corner_across", Vector3(-225, 0, 225), Vector3(0, 0, 0)],
			["north_out", Vector3(90, 0, -225), Vector3(90, 0, -300)], ["west_along", Vector3(-225, 0, -60), Vector3(-225, 0, -300)]]
	var keep := String(_a.get("views", ""))
	if keep != "" and keep != "rim":                     # views=square: one view an hour (the dusk-to-dawn sheet)
		views = views.filter(func(vw: Array) -> bool: return String(vw[0]) in keep.split(","))
	v.hud.visible = false
	if v.hud_orchestrator != null:
		v.hud_orchestrator.visible = false
	v.player_ctrl.input_enabled = false
	for hs: String in String(_a.hours).split(","):
		v.atmosphere_rig.set_hour(float(hs))
		for vw: Array in views:
			await _stand(v, vw[1], vw[2], 0.16 if far else -0.14)
			if _wants("nightab"):                             # round nine's windows (as by day), then round ten's, from the same spot
				var ow: Variant = v.world.get(&"overworld") if v.world != null else null
				for ten: bool in [false, true]:
					AtmosphereRig.NIGHT_WINDOW_GLOW = 0.9 if ten else 0.0
					if ow != null:
						ow.set(&"night_override", -1.0 if ten else 0.0)
						ow.call(&"set_night", v.atmosphere_rig.get_night_factor() if ten else 0.0, true)
					v.atmosphere_rig.set_hour(float(hs))
					await _seconds(1.0)
					await _save("42_night_%05.2f_%s_%s" % [float(hs), vw[0], "r10" if ten else "r9"], "road10=%.3f" % _road_luma(v))
				continue
			await _save("%s_%05.2f_%s" % ["41_far" if far else "40_hour", float(hs), vw[0]])
			if String(_a.get("probe", "")) != "":
				_probe_near(v.player_actor.global_position, float(_a.probe))
	v.player_ctrl.cam.far = own_far
	v.atmosphere_rig.set_hour(18.0, false)
	v.hud.visible = true
	if v.hud_orchestrator != null:
		v.hud_orchestrator.visible = true
	v.player_ctrl.input_enabled = true


## `probe=R`: every light within R m of the hero, and every drawn thing within R m with an unshaded or glowing look.
func _probe_near(at: Vector3, r: float) -> void:
	for n: Node in root.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l.is_visible_in_tree() and l.global_position.distance_to(at) < r + (l.get("omni_range") if l is OmniLight3D else 0.0):
			print("first_look: probe light %s d=%.1f e=%.2f range=%s col=%s shadow=%s" % [l.get_path(), l.global_position.distance_to(at), l.light_energy, l.get("omni_range"), l.light_color, l.shadow_enabled])
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var box := g.global_transform * g.get_aabb()
		if box.grow(r).has_point(at) and box.size.length() < 60.0:
			var mats := []
			var mo := g.material_override
			if mo != null:
				mats.append(mo)
			if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
				for i in (g as MeshInstance3D).mesh.get_surface_count():
					var m := (g as MeshInstance3D).get_active_material(i)
					if m != null:
						mats.append(m)
			elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null and (g as MultiMeshInstance3D).multimesh.mesh != null:
				var mm := (g as MultiMeshInstance3D).multimesh.mesh
				for i in mm.get_surface_count():
					if mm.surface_get_material(i) != null:
						mats.append(mm.surface_get_material(i))
			var notes := []
			for m: Material in mats:
				if m is BaseMaterial3D:
					var bm := m as BaseMaterial3D
					notes.append("std unshaded=%s emit=%s %s" % [bm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, bm.emission_enabled, bm.emission if bm.emission_enabled else ""])
				elif m is ShaderMaterial and (m as ShaderMaterial).shader != null:
					notes.append("shader %s" % (m as ShaderMaterial).shader.resource_path.get_file())
			print("first_look: probe geom %s box=%s %s" % [g.get_path(), box, notes])


## `only=cost` (run it alone on the PC: `gdrun.sh -m`): what the view distance, the fires, the mist and a talk's camera
## cost, on High, vsync off. Each is switched off and on again four times from the same spot, so a busy PC weighs on both.
func _cost(v: LivingValley) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	GraphicsQuality.apply_preset(String(_a.quality), v, root)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	v.player_ctrl.input_enabled = false
	var cam := v.player_ctrl.cam
	var ow: Node = v.find_child("MountainHorizonVista2km", true, false).get_parent()
	var far := func(on: bool) -> void: cam.far = GraphicsQuality.VIEW_FAR_M if on else 400.0
	var show := func(nm: String) -> Callable:
		var n := ow.find_child(nm, true, false) as Node3D
		return func(on: bool) -> void: n.visible = on
	var s := Vector3(2.0, 0.0, 5.0)
	v.atmosphere_rig.set_hour(10.0)
	for vw: Array in [["road", Vector3(40, 0, -4), Vector3(-10, 0, -6)], ["north", s, s + Vector3(0, 0, -50)], ["south", s, s + Vector3(0, 0, 50)], ["hill", Vector3(-190, 0, 190), Vector3(190, 0, -190)]]:
		await _stand(v, vw[1], vw[2], 0.0, 2.0)
		await _ab("view 400 m -> %d m, %s" % [int(GraphicsQuality.VIEW_FAR_M), vw[0]], far)
	v.atmosphere_rig.set_hour(20.2)
	await _stand(v, Vector3(6, 0, 12), Vector3(-16, 0, -20), -0.1, 2.0)
	await _ab("fires, the square after dark", show.call("ValleyFires"))
	v.atmosphere_rig.set_hour(10.0)
	await _stand(v, Vector3(-71.0, 0, -156.5), v.world.waterfall_pos, 0.2, 2.0)
	await _ab("mist, close to the falls", show.call("FallsMist"))
	var t := ValleyTalk.of(v)
	var ms := []
	for c: Dictionary in t._candidates():
		var a: ValleyResidents.Agent = t._residents().agent(String(c.key))
		await _stand(v, a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.5, a.pos, -0.2, 0.2)
		t.talking_key = String(c.key)
		var id := t._person_for(c)
		if id == 0 or t.talk_to(id).is_empty():
			continue
		t._shot_key = ""
		var t0 := Time.get_ticks_usec()
		t._tick_lens()
		ms.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		await _frames(3)
		t.close()
		await _frames(3)
	_row("camera search, %d valley speakers, ms" % ms.size(), ms)
	v.atmosphere_rig.set_hour(19.0)                     # the Flagon full
	await _seconds(1.0)
	var sc := await _enter_inn(v)
	if sc == null:
		return
	var b: Object = sc.get("bubble")
	var pa: RigActor = (sc.get("pc") as PlayerController).actor
	ms = []
	for nid: int in b.get("npcs"):
		var n: RigActor = b.get("npcs")[nid]
		if not n.is_present() or n.is_down():
			continue
		pa.global_position = n.global_position + Vector3(sin(n.rotation.y), 0.1, cos(n.rotation.y)) * Vector3(1.5, 1.0, 1.5)
		await _frames(3)
		var t1 := Time.get_ticks_usec()
		sc.call(&"compose_shot", pa, n)
		ms.append(float(Time.get_ticks_usec() - t1) / 1000.0)
	_row("camera search, %d people in the Flagon, ms" % ms.size(), ms)


func _row(what: String, a: Array) -> void:
	a.sort()
	print("COST %s: median %.2f, worst %.2f" % [what, a[a.size() / 2], a[a.size() - 1]])


func _ab(what: String, set_on: Callable) -> void:
	var rid := root.get_viewport_rid()
	var got := {}
	for on: bool in [false, true]:
		got[on] = {"ms": [], "gpu": [], "cpu": [], "draws": 0, "prims": 0}
	for _round in 4:
		for on: bool in [false, true]:
			set_on.call(on)
			await _seconds(0.5)
			var g: Dictionary = got[on]
			var last := Time.get_ticks_usec()
			var end := last + 2000000
			while last < end:
				await process_frame
				var now := Time.get_ticks_usec()
				g.ms.append((now - last) / 1000.0)
				g.gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				g.cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
				last = now
			g.draws = maxi(g.draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			g.prims = maxi(g.prims, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	for on: bool in [false, true]:
		var g2: Dictionary = got[on]
		for k: String in ["ms", "gpu", "cpu"]:
			(g2[k] as Array).sort()
		var n: int = g2.ms.size()
		print("COST %s [%s]: frame p50 %.2f p95 %.2f ms, gpu %.2f ms, render cpu %.2f ms, draws %d, prims %dk" % [what, "with" if on else "without",
			g2.ms[n / 2], g2.ms[int(n * 0.95)], g2.gpu[n / 2], g2.cpu[n / 2], g2.draws, g2.prims / 1000])


func _stand(v: LivingValley, p: Vector3, look: Vector3, pitch := -0.14, settle := 0.5) -> void:
	v.world.teleport_player(v.player_actor, Vector3(p.x, v.world.ground_y_at(p.x, p.z) + 0.1, p.z))
	v.player_actor.velocity = Vector3.ZERO
	var d := look - p
	var yaw := atan2(-d.x, -d.z)
	v.player_actor.face_yaw = yaw + PI
	v.player_actor.rotation.y = yaw + PI
	v.player_ctrl.cam_yaw = yaw
	v.player_ctrl.cam_pitch = pitch
	await _seconds(settle)


## `only=place`: the picture the New Journey page shows of Belorgard (scenes/menu/places/belorgard.jpg is cut from it):
## the arrival's own view at the arrival's hour, with nobody's back and no HUD in it.
## `only=choice,creator`: the creator's faces, each preset from the front, three-quarters and the side, as its own page
## shows them (the page whole once, then the preview's own picture).
func _creator_faces(cc: CharacterCreator) -> void:
	cc.set_page("look")
	await _seconds(0.8)
	var n := 0
	for p: Dictionary in HeroLook.presets():
		cc.apply_preset(String(p["id"]))
		cc.preview.auto_turn = false
		cc.preview.set_framing(&"face")
		for ang: Array in [["front", 0.0], ["three_quarter", 0.7], ["side", PI * 0.5]]:
			cc.preview.set_yaw(float(ang[1]))
			await _seconds(0.7)
			if n == 0 and String(ang[0]) == "three_quarter":
				await _save("05_creator_page")
			await RenderingServer.frame_post_draw
			var img := cc.preview.picture()
			img.convert(Image.FORMAT_RGB8)
			img.save_jpg("%s/%s_06_face_%02d_%s_%s.jpg" % [_a.out, _a.tag, n, String(p["id"]), ang[0]], 0.92)
		n += 1
	print("first_look: creator faces, %d presets" % n)


## `only=choice,quest`: The Road In from its first step to its last: at each step's place, the card and the marker as the
## player has them; then the step's own counters are recorded (the acts themselves have their own tests) and on to the next.
func _quest(v: LivingValley) -> void:
	var o: Node = v.get_node_or_null("ValleyOrientation")
	if o == null:
		return
	var l: OrientationLine = o.call(&"line")
	var slot := int(o.get("slot"))
	if not l.is_active(slot):
		o.call(&"choose", "begin")
		await _seconds(0.6)
	v.atmosphere_rig.set_hour(18.0)
	var places: Dictionary = l.places
	var n := 0
	while l.is_active(slot) and n < 12:
		var sid := l.current_step_id(slot)
		var at: Vector3 = l.place_pos(String(l.step_def(sid).get("place", "")))
		var from := at + (Vector3(2.0, 0.0, 5.0) - at).limit_length(9.0)     # nine metres short of it, on the side of the square
		if sid == "yard":
			from = Vector3(27.0, 0.0, 12.5)             # the lane into the yard: the straight line ends against the smithy's wall
		if sid == "rest" or sid == "errand":
			v.atmosphere_rig.set_hour(8.0)              # the night at the Flagon is behind her
		await _stand(v, Vector3(from.x, 0.0, from.z), Vector3(at.x, 0.0, at.z), -0.10, 2.5)
		await _seconds(1.2)
		await _save("70_quest_%d_%s" % [n, sid], "checklist=%s" % str(l.checklist(slot)))
		for c: Dictionary in l.checklist(slot):
			l.record(slot, String(c["counter"]), int(c["need"]) - int(c["have"]))
		await _seconds(1.0)
		if l.current_step_id(slot) == sid and l.is_active(slot):
			push_error("first_look: step %s did not complete" % sid)
			break
		n += 1
	await _seconds(0.8)
	await _save("70_quest_%d_done" % n, "status=%s" % l.status(slot))


func _place(v: LivingValley) -> void:
	var p := v.player_actor.global_position
	var fwd := Vector3(-sin(v.player_ctrl.cam_yaw), 0, -cos(v.player_ctrl.cam_yaw))
	v.hud_orchestrator.visible = false
	v.player_actor.visible = false
	var cam := Camera3D.new()
	v.add_child(cam)
	cam.far = GraphicsQuality.VIEW_FAR_M
	cam.fov = 50.0
	for s: Array in [["near", 2.0, 2.4, -0.02], ["back", -2.0, 3.2, -0.04], ["high", -5.0, 5.0, -0.10]]:
		cam.global_position = p + fwd * float(s[1]) + Vector3.UP * float(s[2])
		cam.rotation = Vector3(float(s[3]), v.player_ctrl.cam_yaw, 0)
		cam.make_current()
		await _seconds(1.5)
		await _save("place_%s" % s[0])
	cam.queue_free()
	v.player_actor.visible = true
	v.hud_orchestrator.visible = true


func _land(v: LivingValley) -> void:
	if v.hud_orchestrator != null:
		v.hud_orchestrator.visible = false
	v.player_ctrl.input_enabled = false
	for h: float in [9.0, 18.0, 20.0]:
		v.atmosphere_rig.set_hour(h)
		var w: Vector3 = v.world.waterfall_pos
		var b: Vector3 = v.world.barrow_pos
		for s: Array in [["falls_spit", Vector3(-75.5, 0, -157.5), w, 0.12], ["falls_near", Vector3(-71.0, 0, -156.5), w, 0.2], ["falls_far", Vector3(-52, 0, -128), w, 0.02],
				["barrow_14", b + (Vector3.ZERO - b).normalized() * 14.0, b, -0.05], ["barrow_7", b + (Vector3.ZERO - b).normalized() * 7.0, b, 0.0],
				["barrow_side", b + Vector3(13, 0, -9), b, -0.1], ["smithy", Vector3(13.0, 0, 13.0), v.world.smithy_pos, -0.1],
				["stable", (ValleyMounts.of(v).stable["xf"] as Transform3D) * Vector3(1.0, 0.0, 7.5), ValleyMounts.of(v).stable["pos"], -0.12]]:
			await _stand(v, s[1], s[2], float(s[3]), 1.2)
			await _save("50_%s_%02d" % [s[0], int(h)], "pos=%s" % v.player_actor.global_position)
	v.atmosphere_rig.set_hour(18.0, false)
	if v.hud_orchestrator != null:
		v.hud_orchestrator.visible = true
	v.player_ctrl.input_enabled = true


## From the Flagon's door to Ser Aldric's yard, by day.
func _yard(v: LivingValley) -> void:
	v.atmosphere_rig.set_hour(float(_a.get("yard_hour", "12")))
	if v.ai_director != null:
		v.ai_director.set_hour(float(_a.get("yard_hour", "12")))                 # the people keep their own clock: without this they stay at dusk
	var e := FlagonDoor.of(v).entry()
	var p0: Vector3 = (e["outside"] as Vector3) + (e["out_dir"] as Vector3) * 1.5
	await _stand(v, p0, p0 + Vector3(10, 0, 8))
	if String(_a.get("yard", "walk")) == "walk":
		await _walk_to(v, [Vector3(-14, 0, -11), Vector3(2, 0, -1), Vector3(12, 0, 8), Vector3(27, 0, 12.5), Vector3(31, 0, 14)], "60_yard", 1.6, 70.0)
	# Who is on the post: Ser Aldric's schedule row and the yard's duelist (he is one man: the duelist shows him).
	if v.ai_director != null and v.ai_director.residents != null:
		var al: Variant = v.ai_director.residents.agent("ser_aldric")
		if al != null:
			print("first_look: yard %s: ser_aldric zone=%s activity=%s phase=%s pos=%s" % [_a.get("yard_hour", "12"), al.zone, al.activity, al.phase, al.pos])
		var st: Dictionary = v.combat_encounters.call(&"get_target_status", "duelist_ser_aldric") if v.combat_encounters != null else {}
		print("first_look: yard duelist present=%s pos=%s on_post=%s" % [st.get("present", "?"), st.get("pos", "?"), v.ai_director.residents.is_duelist_on_post()])
	# The yard itself, from each side and from within (the straight walk from the square ends against a hand cart).
	var yard := Vector3(34.0, 0.0, 16.0)
	for s: Array in [["west", Vector3(-8, 0, -2)], ["south", Vector3(0, 0, 9)], ["east", Vector3(9, 0, 1)], ["north", Vector3(1, 0, -9)], ["within", Vector3(-2.5, 0, 1.5)]]:
		await _stand(v, yard + (s[1] as Vector3), yard, -0.12, 1.5)
		await _save("61_yard_%s" % s[0])
	if v.combat_encounters != null:                  # Ser Aldric himself, from four steps off, as a player who comes to spar
		var dst: Dictionary = v.combat_encounters.call(&"get_target_status", "duelist_ser_aldric")
		if bool(dst.get("present", false)):
			var at: Vector3 = dst["pos"]
			var off := (yard - at).normalized() if (yard - at).length() > 0.5 else Vector3(0, 0, 1)
			var side := Vector3(-off.z, 0.0, off.x)
			await _stand(v, at + off * 4.0 - side * 1.2, at + side * 1.8, -0.10, 1.5)   # the hero a step aside, so he is not behind her
			await _save("61_yard_aldric")
