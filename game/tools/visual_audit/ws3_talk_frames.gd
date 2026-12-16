extends SceneTree
## WS3 frames owed to the PC (docs/visual-audit/slice-ws3/README.md): talk in the valley and the hamlet, windowed.
##   godot --path game --script res://tools/visual_audit/ws3_talk_frames.gd -- out=<dir> [scene=valley|hamlet|both]
## Valley (seed 42, sellsword background: Marta is owed twelve crowns), the player's own camera, panel open:
##   ws3_1_valley_talk_1080.png   a resident conversation at 1920x1080 (after one topic)
##   ws3_2_valley_talk_2560.png   the same conversation at 2560x1080
##   ws3_3_marta_tie.png          Marta Quillfeather's first line: the tie
##   ws3_4_quest_accept.png       Clerk Rowan Ash's request hook, then "I'll take it on" (the journal toast)
##   ws3_4b_journal.png           the journal screen with the accepted work
##   ws3_6_second_hand.png        a day after the granary burned: a townsperson's second-hand line with its source
## Hamlet (hamlet_demo, its own people):
##   ws3_5_hamlet_talk.png        a hamlet resident's conversation at 1920x1080
## Also writes ws3_measures.json: the S09 measures of every shot (DialoguePanel.measure) and the panel's controls in
## the ui_layout probe format (python3 tools/overhaul_checks/ui_layout.py --probe needs all four resolutions; this
## file has the talk shots only, so read its `runs` by eye or run tests/overhaul_checks/ui_layout_probe.gd, which
## now opens the "talk" screen too). Headless it runs the same steps and saves no PNGs (a dry run).

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const HAMLET_SCENE := "res://scenes/hamlet/hamlet_demo.tscn"
const DRAWING := ["Label", "RichTextLabel", "Button", "PanelContainer", "Panel", "TextureRect", "ColorRect"]

var _out := "user://ws3_frames"
var _scene := "both"
var _shots: Array = []
var _measures: Dictionary = {"runs": [], "shots": {}}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("scene="):
			_scene = a.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out) if _out.begins_with("user://") else _out)
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _window(res: Vector2i) -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(res)
	root.size = res
	await _frames(8)


func _shot(file_name: String, panel: DialoguePanel, res: Vector2i) -> void:
	await _frames(4)
	if panel != null and panel.visible:
		var m := panel.measure(res)
		_measures.shots[file_name] = {"resolution": [res.x, res.y], "speaker": panel._name.text, "speech": panel.speech_text(),
			"choices_vertical": m.choices_vertical, "portrait_left_of_text": m.portrait_left_of_text, "text_fits": m.text_fits,
			"fits_safe": m.fits_safe, "panel_max_ok": m.panel_max_ok, "upright": m.upright, "contrast": m.contrast,
			"panel_du": [m.panel_du.x, m.panel_du.y], "portrait_du": [m.portrait_du.x, m.portrait_du.y]}
		_measures.runs.append({"resolution": [res.x, res.y], "screen": "talk:" + file_name, "controls": _walk(panel, res)})
		print("  %s: %s | %s" % [file_name, panel._name.text, panel.speech_text().replace("\n", " / ").left(160)])
	if DisplayServer.get_name() == "headless":
		print("  (headless) would save %s" % file_name)
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := _out.path_join(file_name)
	if img != null and img.save_png(path) == OK:
		_shots.append(path)
		print("  saved %s" % path)


func _walk(panel: Node, res: Vector2i) -> Array:
	var out: Array = []
	var stack: Array[Node] = [panel]
	var k := float(res.y) / Metrics_canvas_h()
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if not (n is Control) or not (n as Control).is_visible_in_tree() or not (n.get_class() in DRAWING):
			continue
		var c := n as Control
		var r := c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
		out.append({"path": String(panel.get_path_to(c)), "class": c.get_class(),
			"rect": [snappedf(r.position.x * k, 0.1), snappedf(r.position.y * k, 0.1), snappedf(r.size.x * k, 0.1), snappedf(r.size.y * k, 0.1)],
			"rotation": c.get_global_transform_with_canvas().get_rotation()})
	return out


static func Metrics_canvas_h() -> float:
	return 900.0


## Stands the player 1.5 m in front of resident `key` (facing them) and presses the interact key; falls back to
## opening the talk directly when the resident is indoors at this hour (the panel is the subject of the frame).
func _talk_valley(lv: LivingValley, key: String) -> bool:
	var talk := ValleyTalk.of(lv)
	var res := talk._residents()
	var ag: ValleyResidents.Agent = res.agent(key) if res != null else null
	if ag != null and (ag.phase == ValleyResidents.PH_AT or ag.phase == ValleyResidents.PH_WALK):
		var face := Vector3(sin(ag.yaw), 0.0, cos(ag.yaw))
		var at := ag.pos + face * 1.5
		var y := float(lv.world.landscape.ground_y_at(at.x, at.z)) + 0.1
		lv.world.teleport_player(lv.player_actor, Vector3(at.x, y, at.z))
		lv.player_actor.face_yaw = atan2(ag.pos.x - at.x, ag.pos.z - at.z)
		await _frames(20)
		if talk.nearest(lv.player_actor.global_position, Vector3(sin(lv.player_actor.face_yaw), 0.0, cos(lv.player_actor.face_yaw))).get("key", "") == key:
			lv.action_context_interact()
			await _frames(4)
			if talk.is_open():
				return true
	print("  %s is not out to walk up to at this hour: opening the talk directly" % key)
	return not talk.talk_to(lv.session.deeds.person_by_key(key)).is_empty()


func _end_talk(lv: LivingValley) -> void:
	ValleyTalk.of(lv).close()
	await _frames(4)


func _run() -> void:
	if _scene == "valley" or _scene == "both":
		await _run_valley()
	if _scene == "hamlet" or _scene == "both":
		await _run_hamlet()
	var f := FileAccess.open(_out.path_join("ws3_measures.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_measures, "  "))
		f.close()
	print("WS3_FRAMES saved=%d measures=%s" % [_shots.size(), _out.path_join("ws3_measures.json")])
	quit(0)


func _run_valley() -> void:
	await _window(Vector2i(1920, 1080))
	var tmp := OS.get_user_data_dir().path_join("ws3_frames_valley")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	lv.session_config = {"background": {"id": "sellsword", "character_name": "Aaron Wayfarer"}}
	root.add_child(lv)
	await _frames(240)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.set_hour(16.5, true)
	await _frames(30)
	var talk := ValleyTalk.of(lv)
	# 1-2: a resident conversation at 1920x1080 and 2560x1080 (after one topic, so the speech column has lines).
	var who := ""
	for k: String in ["harl_tenpenny", "orin_forge", "odile_vane", "edyth_barrow", "wendel_marsh"]:
		if await _talk_valley(lv, k):
			who = k
			break
	talk.choose("topic:smalltalk")
	await _shot("ws3_1_valley_talk_1080.png", talk.panel, Vector2i(1920, 1080))
	await _window(Vector2i(2560, 1080))
	await _shot("ws3_2_valley_talk_2560.png", talk.panel, Vector2i(2560, 1080))
	await _window(Vector2i(1920, 1080))
	await _end_talk(lv)
	# 3: Marta's tie line.
	await _talk_valley(lv, "marta_quillfeather")
	await _shot("ws3_3_marta_tie.png", talk.panel, Vector2i(1920, 1080))
	await _end_talk(lv)
	# 4: a quest giver's hook and the accept.
	await _talk_valley(lv, "rowan_ash")
	talk.choose("hook:accept")
	await _shot("ws3_4_quest_accept.png", talk.panel, Vector2i(1920, 1080))
	await _end_talk(lv)
	if lv.hud_orchestrator != null:
		lv.hud_orchestrator.open_screen(&"journal")
		await _shot("ws3_4b_journal.png", null, Vector2i(1920, 1080))
		lv.hud_orchestrator.close_screens()
		await _frames(4)
	# 6: the granary burned today; a day on, a townsperson brings it up second-hand.
	var dl := lv.session.deeds
	dl.burn_granary(lv.local_slot, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), lv._deeds_presenter().observers())
	var now := dl.chronicle_tick()
	var to := (now / 1440 + 1) * 1440 + 17 * 60
	if lv.living_clock != null and lv.living_clock.has_method(&"advance_minutes"):
		lv.living_clock.call(&"advance_minutes", to - now)
	else:
		dl.advance_minutes(to - now)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.set_hour(17.0, true)
	await _frames(60)
	var said := false
	for h: Dictionary in dl.second_hand_holders(lv.local_slot):
		if bool(h.guard) or String(h.key) == "wendel_marsh":
			continue
		await _talk_valley(lv, String(h.key))
		for l: Dictionary in talk.last_response.get("lines", []):
			if String(l.get("kind", "")) == "deed" and String(l.text).contains(String(dl.store.first_name(int(h.source)))):
				said = true
		if said:
			break
		await _end_talk(lv)
	await _shot("ws3_6_second_hand.png", talk.panel, Vector2i(1920, 1080))
	await _end_talk(lv)
	print("  valley talk shots done (first resident %s, second-hand named=%s)" % [who, str(said)])
	root.remove_child(lv)
	lv.free()
	await _frames(4)


func _run_hamlet() -> void:
	await _window(Vector2i(1920, 1080))
	var hd: Node = (load(HAMLET_SCENE) as PackedScene).instantiate()
	root.add_child(hd)
	await _frames(240)
	var talk := HamletTalk.of(hd)
	for a: Variant in hd.get(&"npc_actors"):
		var npc := a as Node3D
		if not npc.is_visible_in_tree():
			continue
		var pa: RigActor = hd.get(&"player_actor")
		var fwd := -npc.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
		pa.global_position = npc.global_position + fwd * 1.5 + Vector3(0.0, 0.05, 0.0)
		pa.face_yaw = atan2(-fwd.x, -fwd.z)
		await _frames(20)
		if talk.interact_from_player():
			break
	talk.choose("topic:smalltalk")
	await _shot("ws3_5_hamlet_talk.png", talk.panel, Vector2i(1920, 1080))
	talk.close()
	root.remove_child(hd)
	hd.free()
	await _frames(4)
