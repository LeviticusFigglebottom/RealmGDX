extends "res://tests/ui/test_every_place_page.gd"
## The pages of test_every_place_page.gd by the mouse alone (docs/cloud/t/MOUSE_ONLY.md), and in the valley the ledger's
## pages, the stations, road encounters, wilderness sites, waystones, a talk, the almanac, the photo mode and Settings.
## Asked of each: the pointer is free, it gets hold of everything, a click puts the page away. See test_mouse_every_card.gd.
## Four suites, as there: this one is the valley; _hamlet, _inn and _vault extend it.
##   godot --headless --path game --script res://tests/ui/test_mouse_every_page.gd   (exit = failures)
##   PLACE_ONLY="the atlas" walks only that page; PLACE_TEXT="1.75" only that row

const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")


func _initialize() -> void:
	Host.for_mouse = true
	super()


func _walk_all(world: Node, list: Dictionary, shut_all: Callable) -> void:
	if place == "valley":
		_more(world as LivingValley, list)
		await _planted_question()
	for row: Dictionary in [{"text": 1.0, "canvas": Vector2i(1600, 900)}, {"text": 1.75, "canvas": Vector2i(AccessibilityLive.smallest_canvas(1.75))}]:
		if OS.get_environment("PLACE_TEXT") != "" and not is_equal_approx(float(OS.get_environment("PLACE_TEXT")), float(row["text"])):
			continue
		h.TEXT_MAX = float(row["text"])
		h.CANVAS = row["canvas"]
		h.vp.size = h.CANVAS
		h.row_tag = "%.2f %dx%d %s / " % [h.TEXT_MAX, h.CANVAS.x, h.CANVAS.y, place]
		_set_text(world, h.TEXT_MAX)
		await h.settle(40 if place != "valley" else 6)
		var only := OS.get_environment("PLACE_ONLY").split(",", false)
		for what: String in list:
			if not only.is_empty() and not only.has(what):
				continue
			await _page(what, list[what], shut_all)


func _more(v: LivingValley, list: Dictionary) -> void:
	var none := Callable()
	for pid: StringName in Specs.page_ids():
		list["the ledger / " + String(pid)] = [func() -> void: v.action_toggle_realm_ledger(pid), none]
	for r: Dictionary in v.activity_stations.list_stations():
		list["station " + String(r["id"])] = [func() -> void: v.action_open_activity_station(String(r["id"])), none]
	for r: Dictionary in v.road_encounters.list_encounters():
		list["road encounter " + String(r["id"])] = [func() -> void: v.action_open_road_encounter(String(r["id"])), none]
	for r: Dictionary in v.wilderness_sites.list_sites():
		list["wilderness site " + String(r["id"])] = [func() -> void: v.action_open_wilderness_site(String(r["id"])), none]
	for r: Dictionary in v.pillar_hub.list_waystones():
		list["waystone " + String(r["id"])] = [func() -> void: v.action_interact_waystone(String(r["id"]), false), none]
	list["a talk"] = [func() -> void: v.overhaul_probe_open("talk"), func() -> Control: return ValleyTalk.of(v).get(&"panel").get(&"_root") as Control]
	var boards := func() -> Control:
		var w: Variant = v.valley_gear._exchange
		return (w as ExchangeWindow).win if w is ExchangeWindow and is_instance_valid(w) else null
	for keeper: String in ItemSources.doc()["keepers"]:
		list["shop " + keeper] = [func() -> void: v.valley_gear.open_shop(keeper), boards]
	list["the chest at home"] = [func() -> void: v.valley_gear.open_chest(0), boards]
	list["the rest card"] = [func() -> void: ValleyRest.of(v).open_wait(), none]
	list["the start choice"] = [func() -> void:
		var o := v.get_node_or_null(ValleyOrientation.NODE_NAME) as ValleyOrientation
		o.set(&"_way_told", false)      # (read once in a journey, and here at two sizes)
		o.ask_road_choice(), func() -> Control: return (v.get_node_or_null(ValleyOrientation.NODE_NAME) as ValleyOrientation).get(&"_choice") as Control]
	list["the photo mode"] = [func() -> void: v.action_toggle_photo_mode(true), func() -> Control: return v.hud_orchestrator.photo_mode.get(&"_hud_root") as Control]
	for tab: String in ["display", "audio", "controls", "accessibility", "gameplay"]:
		list["settings / " + tab] = [func() -> void:
			v.pause_menu.open()
			v.pause_menu.call(&"_show_settings_view", true, false)
			var sw: Control = v.pause_menu.settings_window()
			if (sw.call(&"tab_ids") as PackedStringArray).has(tab):
				sw.call(&"open", tab), func() -> Control: return v.pause_menu.settings_window()]


## The page's own way out for the hand. Since the first evening the start choice is no question any more but a card to read: its one
## plaque answers it ("Plaque_told"; RoadChoicePanel: "every way of answering gives told"), and it has no "later" beside it. A
## question with two plaques is still asked for its own button: neither plaque puts it away without an answer.
static func _way_out(page: Control) -> BaseButton:
	var card := page as RoadChoicePanel
	if card != null and card.is_told():
		return card.buttons[0] if card.buttons.size() == 1 else null
	return Mouse.way_out(page)


static func _words_on(b: Node) -> String:
	for l: Node in b.find_children("*", "Label", true, false):
		if (l as Label).text != "":
			return (l as Label).text
	return "no words"


## Planted: a question that lost its "later" has no way out, though it has plaques; a card to read has its plaque.
func _planted_question() -> void:
	for told: bool in [false, true]:
		var c := RoadChoicePanel.new()
		c.configure({"title": "T", "body": "B", "told": "Read"} if told else {"title": "T", "body": "B", "begin": "One", "skip": "Two"})
		h.vp.add_child(c)
		c.open()
		await h.settle(4)
		var whole := _way_out(c)
		var later := c.find_child("LaterButton", true, false)
		if later != null:
			later.get_parent().remove_child(later)
			later.queue_free()
		var bare := _way_out(c)
		h.ok((whole == c.buttons[0] and bare == whole) if told else (whole != null and whole == later and bare == null),
			"PLANTED %s" % ("the card to read goes by its one plaque" if told else "the question without its 'later' has no way out, whatever its plaques say"))
		c.queue_free()
		await h.settle(2)


func _page(what: String, how: Array, shut_all: Callable) -> void:
	(how[0] as Callable).call()
	await h.settle(6)
	var page: Control = null
	if (how[1] as Callable).is_valid():
		page = (how[1] as Callable).call()
	else:
		var st := _standing()
		page = st.back() if not st.is_empty() else null
	var tag := h.row_tag + what
	if not h.ok(page != null and page.is_visible_in_tree(), tag + ": it opens"):
		shut_all.call()
		await h.settle(4)
		return
	pages += 1
	var own := MouseCaptureOwner.of(la, 0)
	h.ok(own.desired_mode() == Input.MOUSE_MODE_VISIBLE, "%s: the pointer is free" % tag)
	var r: Dictionary = await Mouse.reach(page, h.vp)
	h.ok((r["missed"] as Array).is_empty() and int(r["held"]) > 0, "%s: the pointer gets hold of all %d things%s" % [tag, int(r["held"]),
		": MISSED " + Mouse.summary(r["missed"]) if not (r["missed"] as Array).is_empty() else ""])
	for k: String in r["key_only"]:
		print("  KEYCAP %s | %s" % [what, k])
	var out: BaseButton = null
	if is_instance_valid(page):
		out = _way_out(page)
	var said := "nothing"
	if out is Button:
		said = (out as Button).text if (out as Button).text != "" else _words_on(out)
	var why := await Mouse.click(h.vp, out)
	await h.settle(4)
	if what.contains("talk"):                       # the last word stands for two seconds, then the panel goes
		await create_timer(2.5).timeout
	h.ok(why == "" and (not is_instance_valid(page) or not page.is_visible_in_tree()), "%s: a click on '%s' puts it away%s" % [tag, said, " (%s)" % why if why != "" else ""])
	shut_all.call()
	if place == "valley":
		var v := la.active_world as LivingValley
		for s: String in v.overhaul_probe_screens():
			v.overhaul_probe_close(s)
		if v.hud_orchestrator.is_photo_mode_open():
			v.hud_orchestrator.exit_photo_mode()
		if v.valley_gear.is_exchange_open():
			(v.valley_gear._exchange as ExchangeWindow).close()
		v.hud_orchestrator.close_interaction_card()
		if ValleyOrientation.is_asking(v):
			Host.Reach.push_pad(h.vp, JOY_BUTTON_B)
	paused = false
	await h.settle(4)
