extends SceneTree
## No page shows the words of its template ("Metric 1", "Action 1", "--", a bare key), open or closed:
##   TW1  the valley after New Journey, every label and button that exists there, the closed pages too
##   TW2  the Flagon, entered by its door with the interact key: on the screen at no frame of the first hundred, and in no closed card
##   TW3  each of its six cards open, as headless runs and as players see it: every tile and every choice has words
##   TW4  planted: a template's words are found; what is behind a switched-off layer counts as closed, not as seen
##   godot --headless --path game --script res://tests/ui/test_no_template_words.gd   (exit = failures)

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const ModalCard := preload("res://ui/kit/modal_card.gd")
const TEMPLATE := "(?i)^(metric|action|label|title|subtitle|text|button|item|tile|value|placeholder|todo|description) ?\\d*$|^-{2,}$|^lorem ipsum"
const BARE_KEY := "^[a-z][a-z0-9_]*(\\.[a-z0-9_]+){1,}$|\\{[a-z_0-9]+\\}"

var fails := 0
var checks := 0
var _t := RegEx.create_from_string(TEMPLATE)
var _k := RegEx.create_from_string(BARE_KEY)


func ok(cond: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not cond)
	print("%s %s  %s" % ["ok  " if cond else "FAIL", what, "" if cond else str(detail)])


func _initialize() -> void:
	preload("res://tests/slice_ws2/test_flagon_door.gd").as_before()      # TW2 reads the room behind the Flagon's door; the hall a new journey has is read by test_first_ten_minutes_hall HT2
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## [words read, {template words -> path}] of what a player sees (`seen`), or of everything there is.
func scan(from: Node, seen: bool) -> Array:
	var found := {}
	var n := 0
	var stack: Array[Node] = [from]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if seen and ((c is CanvasItem and not (c as CanvasItem).visible) or (c is CanvasLayer and not (c as CanvasLayer).visible)):
			continue
		stack.append_array(c.get_children())
		var t := ""
		if c is Label or c is Button:
			t = String(c.get(&"text"))
		elif c is RichTextLabel:
			t = (c as RichTextLabel).get_parsed_text()
		t = t.strip_edges()
		if t == "":
			continue
		n += 1
		if _t.search(t) != null or _k.search(t) != null:
			found[t] = String(from.get_path_to(c))
	return [n, found]


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("no_template_tmp")
	FD._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "words")
	await _frames(3)
	var j: Dictionary = FD.wizard_journey(la, "old_empire", 11, 0, "market_craft")
	await _frames(20)
	var v := la.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null:
		ok(false, "TW0 New Journey boots the valley", j.get("error", ""))
		quit(1)
		return
	var all := scan(root, false)
	ok(int(all[0]) > 100 and (all[1] as Dictionary).is_empty(), "TW1 the valley: %d texts, none a template's" % all[0], all[1])

	var e: Dictionary = FlagonDoor.of(v).entry()
	var od: Vector3 = e["out_dir"]
	v.player_actor.global_position = (e["outside"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(-od.x, -od.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	for _i in 3:
		await physics_frame
	v.action_context_interact()
	var waited := 0
	while la.active_scene_id != "inn" and waited < 1200:
		await process_frame
		waited += 1
	if la.active_scene_id != "inn":
		ok(false, "TW2 the door leads into the Flagon")
		quit(1)
		return
	var on_screen := {}
	for _i in 100:
		on_screen.merge(scan(root, true)[1])
		await process_frame
	var inn: Node = la.active_world
	var inside := scan(inn, false)
	ok(on_screen.is_empty(), "TW2 coming into the Flagon no template's word is on the screen", on_screen)
	ok(int(inside[0]) > 20 and (inside[1] as Dictionary).is_empty(), "TW2 nor in a closed card: %d texts" % inside[0], inside[1])

	var bad := {}
	var opened := 0
	for how: bool in [false, true]:
		ModalCard.force = how
		for part: Array in [[inn.get(&"hearth_activities"), &"open_activity", &"close_activity"], [inn.get(&"patron_tales_gear"), &"open_station", &"close_station"]]:
			for id: String in (part[0] as Node).get(&"STATION_ORDER"):
				var r: Dictionary = part[0].call(part[1], id)
				await _frames(3)
				opened += int(bool(r.get("ok", false)))
				var layer: CanvasLayer = part[0].get(&"_modal_layer")
				var now := scan(layer, true)
				if int(now[0]) < 8 or not (now[1] as Dictionary).is_empty():
					bad["%s, %s" % [id, how]] = now
				if not how:
					for tile: Dictionary in part[0].get(&"_telemetry_tiles"):
						if (tile["k"] as Label).text == "" or (tile["v"] as Label).text == "":
							bad[id + ", an empty tile"] = tile["k"]
				part[0].call(part[2])
				await _frames(2)
	ModalCard.force = false
	ok(opened == 12 and bad.is_empty(), "TW3 the six cards, both ways of drawing them: every tile and choice has words", [opened, bad])

	var plant := CanvasLayer.new()
	root.add_child(plant)
	for w: String in ["METRIC 1", "--", "Action 1", "inn.hearth_activities.metric", "Give {n} coins", "Talk to Marta", "Action recorded."]:
		var l := Label.new()
		l.text = w
		plant.add_child(l)
	ok((scan(plant, true)[1] as Dictionary).size() == 5, "TW4 planted: five template's words of seven are found", scan(plant, true))
	plant.visible = false
	ok((scan(plant, true)[1] as Dictionary).is_empty() and (scan(plant, false)[1] as Dictionary).size() == 5, "TW4 behind a layer that is off they are closed, not seen")
	print("no_template_words: %d checks, %d failed" % [checks, fails])
	la.queue_free()
	await _frames(4)
	FD._rm_tree(tmp)
	quit(fails)
