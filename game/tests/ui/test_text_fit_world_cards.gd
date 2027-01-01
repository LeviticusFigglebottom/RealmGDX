extends SceneTree
## Controls words (cloud T): larger text without cut words, the windows the world itself opens (docs/cloud/t/
## CONTROLS_WORDS.md section 3), at every row of the interface scale's limit (AccessibilityLive.SMALLEST_CANVAS: a text size
## and the smallest canvas it may stand on), checked with every page (TextFitHost):
##
##   TD1  a townsperson, pad X in front of them: the talk, at the player's text size, each choice said in turn
##   TD2  the talk with the longest real answers and nine choices
##   TC1..the interaction card: a stall by pad X; every station, road meeting and wild place; granary, board, watch,
##        rest, stable, sellswords, muster, family, homestead, needs, water, companions, craft, homes: with what a
##        choice says back; and one card holding the longest real title, words and choices
##   TC4  by pad X where they stand: a town business, a house for sale, life beside the road, the realm's arrivals if any
##   TL   the Realm Ledger in play, every page
##   TX   the trade window (smith, market), buying and selling; a chest
##   TR   the road choice, the way to begin; the arrival card; the valley map, the Codex, the notice board
##   TF   planted faults: a card whose words are clipped, and one whose text size is not the player's, are both caught
##   godot --headless --path game --script res://tests/ui/test_text_fit_world_cards.gd   (exit = failures)

const Host := preload("res://tests/ui/text_fit_host.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")
const ArrivalCardT := preload("res://ui/arrival_card.gd")

var h: Host
var v: LivingValley
var _cards := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_text_fit_world_cards ===")
	h = Host.new(self)
	await h.check_canvas()
	v = await h.open_valley("words_text_fit_cards")
	for row: Dictionary in Host.rows():
		await h.set_row(float(row["text"]), row["canvas"])
		h.row_tag = "%.2f %dx%d " % [h.TEXT_MAX, h.CANVAS.x, h.CANVAS.y]
		_cards = 0
		# Mid-morning on every row: the stalls are kept and people are about (they shut at dusk, where a journey begins).
		v.atmosphere_rig.set_hour(10.0, true)
		v.ai_director.set_hour(10.0)
		await h.settle(40)
		await _road_choice()
		await _talk()
		await _door_cards()
		await _open_cards()
		await _stall()                       # by now the keepers have walked to their stalls
		await _longest_card()
		await _trade()
		await _ledger()
		await _windows()
		await _arrival()
	quit(await h.finish("TEXT_FIT_IN_WORLD_CARDS_SUMMARY"))


## Stands the hero `gap` metres in front of a spot, looking at it (test_pad_first_hour walks there by the sticks).
func _stand_by(at: Vector3, gap: float) -> void:
	var from := v.player_actor.global_position
	var dir := Vector3(from.x - at.x, 0.0, from.z - at.z)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3(0, 0, 1)
	var p := at + dir * gap
	p.y = at.y + 0.1
	v.player_actor.global_position = p
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = ResidentTalk.yaw_toward(p, at)
	v.player_ctrl.cam_yaw = atan2(-(at.x - p.x), -(at.z - p.z))
	await h.settle(6)


# ------------------------------------------------------------------ talk

func _talk() -> void:
	var talk := ValleyTalk.of(v)
	var cands: Array = talk.call(&"_candidates")
	var me := v.player_actor.global_position
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return me.distance_to(a.pos) < me.distance_to(b.pos))
	var opened := false
	for c: Dictionary in cands.slice(0, 8):
		await _stand_by(c.pos, 1.2)
		if String(v.interact_target().get("kind", "")) != "talk":
			continue
		await h.pad(JOY_BUTTON_X)
		await h.settle(4)
		if talk.is_open():
			opened = true
			break
	if not h.ok(opened, "TD1 pad X in front of a townsperson opens the talk (%d about)" % cands.size()):
		return
	var root_c := talk.panel.get(&"_root") as Control
	h.ok(is_equal_approx(talk.panel.text_scale, h.TEXT_MAX), "TD1 the talk is set in the player's text size (%.2f)" % talk.panel.text_scale)
	await h.fit("TD1 talk / greeting", root_c)
	var said := {}
	for i in 8:
		if not talk.is_open():
			break
		var pick := ""
		for m: Dictionary in talk.last_response.get("menu", []):
			if not said.has(String(m.id)) and String(m.id) != "farewell":
				pick = String(m.id)
				break
		if pick == "":
			break
		said[pick] = true
		talk.choose(pick)
		await h.fit("TD1 talk / %s" % pick, root_c)
	h.ok(said.size() >= 2, "TD1 %d things said and answered" % said.size())
	if talk.is_open():
		var offer := _told()
		var paths: Dictionary = _json("res://people/data/creator/lifepaths.json")
		var menu: Array = []
		for st: Dictionary in paths["stages"]:
			for o: Dictionary in st["options"]:
				menu.append({"id": "x%d" % menu.size(), "label": String(o["title"])})
		menu.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.label).length() > String(b.label).length())
		var resp := talk.last_response.duplicate(true)
		resp["lines"] = [{"text": String(offer["body"])}, {"text": String(paths["stages"][0]["options"][0]["text"])}]
		resp["menu"] = menu.slice(0, 9)
		resp["closed"] = false
		resp["is_dark_place"] = true
		talk.panel.show_response(resp)
		await h.fit("TD2 talk / longest", root_c)
		# The last choice is reached by the pad and is then in view, whole.
		for _i in 8:
			await h.pad(JOY_BUTTON_DPAD_DOWN)
		var last: Button = talk.panel.choice_buttons()[8]
		var sc := talk.panel.get(&"_choice_scroll") as ScrollContainer
		h.ok(last.has_focus() and sc.get_global_rect().grow(1.5).encloses(last.get_global_rect()),
			"TD2 the d-pad reaches the ninth choice and the list shows it whole (%s in %s)" % [str(last.get_global_rect()), str(sc.get_global_rect())])
	talk.close()
	v.sync_modal_input_state(true)
	await h.settle(3)


static func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


# ------------------------------------------------------------------ cards

func _card() -> Control:
	var c: Control = v.hud_orchestrator.interaction_card
	return c if c != null and bool(c.call(&"is_open")) else null


func _fit_card(tag: String) -> void:
	var c := _card()
	if c == null:
		print("  INFO %s: no card opened here" % tag)
		return
	_cards += 1
	var win := c.get(&"window") as Control
	await h.fit(tag, win)
	h.ok(is_equal_approx(float(win.get(&"text_scale")), h.TEXT_MAX), "%s: set in the player's text size (%.2f)" % [tag, float(win.get(&"text_scale"))])


func _shut_card() -> void:
	for _i in 4:
		if _card() == null:
			break
		await h.pad(JOY_BUTTON_B)
	if _card() != null:
		v.hud_orchestrator.close_interaction_card()
	v.sync_modal_input_state(true)
	await h.settle(2)


func _stall() -> void:
	var dp := v.deeds_presenter
	var opened := false
	for i in 5:
		ValleyTalk.of(v).close()
		var front: Vector3 = dp.stall_front_at(i, 0.0)
		# On the square's own ground: at the height he came from (a road card's place lies lower) he stood under it, and the
		# fall net carried him away from the stall before he could press.
		front.y = v.world.ground_y_at(front.x, front.z)
		v.player_actor.global_position = front
		# He faces the keeper over the counter, as a player who walked up does. Left with the way he looked last (at the last
		# talk or door), the keeper was behind him, and the key rightly had nothing to say.
		for o: Dictionary in dp.observers():
			var at: Vector3 = o.pos
			if ValleyPeople.is_manning(o) and Vector2(at.x - front.x, at.z - front.z).length() < ValleyDeedsPresenter.KEEPER_REACH_M:
				v.player_actor.face_yaw = ResidentTalk.yaw_toward(front, at)
				v.player_ctrl.cam_yaw = atan2(-(at.x - front.x), -(at.z - front.z))
				break
		await h.settle(8)
		await h.pad(JOY_BUTTON_X)
		await h.settle(3)
		if _card() != null:
			opened = true
			break
		print("    stall %d: prompt '%s', target %s, hour %.1f" % [i, v.interact_prompt(), str(v.interact_target().get("id", "")), v.atmosphere_rig.get_hour()])
	h.ok(opened, "TC1 pad X at a stall opens its card")
	if opened:
		await _fit_card("TC1 stall")
		await h.pad(JOY_BUTTON_A)
		await _fit_card("TC1 stall / after a choice")
	await _shut_card()


func _first_choice() -> String:
	var c := _card()
	for id: String in (c.call(&"choice_ids") as PackedStringArray) if c != null else PackedStringArray():
		var b := c.call(&"choice_button", id) as Button
		if b != null and not b.disabled and id != "leave":
			return id
	return ""


## Opens a card, measures it, takes its first open choice with the pad's A and measures what it says back.
func _walk_card(tag: String, opener: Callable, act := true) -> void:
	opener.call()
	await h.settle(3)
	await _fit_card("TC2 " + tag)
	if act and _first_choice() != "":
		await h.pad(JOY_BUTTON_A)
		await h.settle(2)
		if _card() != null:
			await _fit_card("TC2 %s / after a choice" % tag)
	await _shut_card()


## Cards a player opens by walking up and pressing the interact button (X on the pad): the town's businesses, houses for
## sale, life beside the road, and whoever the realm has sent. The hero is stood there; the press is the pad's.
func _door_cards() -> void:
	var vl := ValleyLife.of(v)
	var tl := vl.provider("townlife") as TownLife
	var spots: Array = []
	for b: Dictionary in tl.businesses(v).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == TownLife.VALLEY_SID).slice(0, 4):
		spots.append(["town life " + String(b["kind"]), "townlife", b["pos"]])
	var homes: Object = (vl.provider("property") as ValleyHomesLife).call(&"_homes", v)
	for site: String in (homes.call(&"site_ids") as Array).slice(0, 2):
		spots.append(["home " + site, "homes", ValleyHomesLife.door_point(homes.call(&"house", site))])
	var ws := vl.provider("wayside") as WaysideLife
	for sc: Dictionary in ws.scenes_now(v).slice(0, 4):
		spots.append(["wayside " + String(sc["kind"]), "wayside", ws.call(&"_ground_v3", v, sc["pos"])])
	var av := v.get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
	if av != null:
		for w: Variant in av.walkers.values():
			spots.append(["arrival " + String(w.spec.role), "arrivals", w.pos])
	var opened := {}
	for sp: Array in spots:
		await _stand_by(sp[2], 1.0)
		await h.settle(10)
		await h.pad(JOY_BUTTON_X)
		await h.settle(3)
		if _card() == null:
			print("  INFO %s: X opened no card (prompt '%s')" % [sp[0], v.interact_prompt()])
			ValleyTalk.of(v).close()
			continue
		opened[sp[1]] = int(opened.get(sp[1], 0)) + 1
		await _fit_card("TC4 " + String(sp[0]))
		if _first_choice() != "":
			await h.pad(JOY_BUTTON_A)
			await h.settle(2)
			if _card() != null:
				await _fit_card("TC4 %s / after a choice" % sp[0])
		await _shut_card()
	h.ok(int(opened.get("townlife", 0)) > 0 and int(opened.get("homes", 0)) > 0 and int(opened.get("wayside", 0)) > 0,
		"TC4 pad X opened a business's, a house's and a roadside card (%s; arrivals about: %d)" % [str(opened), av.walkers.size() if av != null else 0])


func _open_cards() -> void:
	for id: String in ValleyActivityStations.STATION_ORDER:
		await _walk_card("station " + id, v.action_open_activity_station.bind(id))
	for id: Variant in v.get_road_encounter_positions():
		await _walk_card("road " + String(id), v.action_open_road_encounter.bind(String(id)))
	for id: Variant in v.get_wilderness_site_positions():
		await _walk_card("wild " + String(id), v.action_open_wilderness_site.bind(String(id)))
	var dp := v.deeds_presenter
	await _walk_card("granary", dp.open_granary, false)
	await _walk_card("board", dp.open_board)
	await _walk_card("watch", dp.open_arrest, false)
	await _walk_card("rest", ValleyRest.of(v).open_wait, false)
	await _walk_card("inn bed", ValleyRest.of(v).ask_inn, false)
	await _walk_card("stable", ValleyMounts.of(v).open_stable_card.bind(0), false)
	await _walk_card("sellswords", ValleySellswords.of(v).open_card.bind(0), false)
	await _walk_card("muster field", ValleyMusterField.of(v).open_card.bind(0), false)
	await _walk_card("war band", ValleyWarBand.of(v).open_muster_card.bind(0), false)
	for k: String in ["table"]:
		await _walk_card("family " + k, ValleyFamily.of(v).open_card.bind(0, k), false)
	for k: String in ["door", "table"]:
		await _walk_card("homestead " + k, ValleyHomestead.of(v).open_card.bind(0, k), false)
	for k: String in ["hatch", "healer"]:
		await _walk_card("needs " + k, ValleyNeeds.of(v).open_card.bind(0, k), false)
	await _walk_card("water", ValleyWater.of(v).open_card.bind(0), false)
	await _walk_card("saddle", ValleySaddle.of(v).open_card.bind(0), false)
	for st: String in StationCraft.STATION_SPECS:
		await _walk_card("craft " + st, ValleyCraftStations.of(v).open.bind(st))
	await _walk_card("cell", ValleyLawLife.of(v).open_cell.bind(v), false)
	await _walk_card("fence", ValleyLawLife.of(v).open_fence.bind(v), false)
	await _walk_card("court", ValleyLawLife.of(v).open_court.bind(v), false)
	h.ok(_cards >= 25, "TC2 %d cards stood open and were measured" % _cards)


## Two paragraphs of the first line, as the journal keeps them one after the other: as long as the old road's card was.
static func _told() -> Dictionary:
	return {"body": WilkinLine.words("para.yes") + " " + WilkinLine.words("para.aldric")}


## The longest real words the game holds, all on one card; then the two planted faults.
func _longest_card() -> void:
	var offer := _told()
	var stages: Array = _json("res://people/data/creator/lifepaths.json")["stages"]
	var choices: Array = []
	for o: Dictionary in stages[3]["options"]:
		choices.append({"id": "c%d" % choices.size(), "text": String(o["title"]), "hint": String(o["text"]), "enabled": choices.size() != 1})
	v.hud_orchestrator.open_interaction_card({"title": String(stages[3]["options"][3]["title"]), "subtitle": "Quillfeather's Boiled-leather and Goose-fletched Arrows",
		"body": String(offer["body"]), "facts": [{"k": "Cloister-schooled", "v": String(stages[0]["options"][3]["text"])}, {"k": "Gravedigger's fee", "v": "1,250 copper"}],
		"notice": {"title": "Grandfather's hedge-scholar", "text": String(stages[0]["options"][0]["text"])},
		"choices": choices, "show_hints": true, "footer": "Step away to leave it for another day.", "text_scale": 1.0})
	await h.settle(3)
	await _fit_card("TC3 longest card")
	var c := _card()
	if c == null:
		return
	# The longest title any card in the world has (the Quarry's), over the longest words: on a low canvas words and choices
	# then share one scroll. Nothing cut, every choice reached. (A title of twice that fills the card by itself at 1.75.)
	v.hud_orchestrator.open_interaction_card({"title": "Old Quarry Ore Outcrop and Prospector's Cairn",
		"subtitle": "Collector of the realm's tax for the Empire of Norunric", "body": String(offer["body"]), "choices": choices, "show_hints": true, "footer": "Step away to leave it for another day."})
	await h.settle(4)
	await _fit_card("TC3 longest title")
	c.call(&"focus_first_choice")
	await h.settle(2)
	var r: Dictionary = await Host.Reach.reach(c.get(&"window") as Control, h.vp, {"Close": "B closes the card"})
	h.ok((r["unreachable"] as Array).is_empty(), h.row_tag + "TC3 the d-pad reaches every choice under the longest title (one scroll: %s)%s" % [
		str((c.get(&"choice_box") as Node).get_parent() == c.get(&"_body_col")), " MISSED " + String(r["unreachable_names"]) if not (r["unreachable"] as Array).is_empty() else ""])
	var body := c.get(&"body_label") as Label
	body.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.clip_text = true
	await h.settle(3)
	var found: Array = Host.Fit.scan(c.get(&"window") as Control, Rect2(Vector2.ZERO, Vector2(h.CANVAS)))
	h.ok(found.any(func(f: Dictionary) -> bool: return String(f["path"]).ends_with("Body") and String(f["kind"]) == "cut"),
		"TF1 planted fault: the card's words on one clipped line are caught (%d found)" % found.size())
	body.clip_text = false
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.set(&"text_scale", h.TEXT_MAX * 0.9)
	c.call(&"configure_card", {"title": "The Smithy", "body": "The forge is hot.", "choices": []})
	h.ok(not is_equal_approx(float((c.get(&"window") as Control).get(&"text_scale")), h.TEXT_MAX),
		"TF2 planted fault: a card left at another text size fails the text-size check")
	c.set(&"text_scale", h.TEXT_MAX)
	await _shut_card()


# ------------------------------------------------------------------ windows

func _road_choice() -> void:
	var o := v.get_node_or_null(ValleyOrientation.NODE_NAME) as ValleyOrientation
	var rows: Array = [["TR1 the arrival's card", o.way_offer()], ["TR1 way to begin", _json("res://quests/data/orientation.json")["offer_ways"]["sandbox"]]]
	var l := o.line()
	for para: String in ["yes", "aldric", "gorm", "gorm_first", "gorm_no", "tally_after_no", "met_after_no", "tally", "tally_first", "met_first", "sent", "sergeant", "old_crag"]:      # what the first line tells him
		rows.append(["TR1 told: " + para, {"title": l.say("wilkin.title"), "body": l.say("para." + para), "told": WilkinLine.words("go_on"), "told_hint": l.say("aim.aldric_night")}])
	for row: Array in rows:
		var offer: Dictionary = row[1]
		if not h.ok(not offer.is_empty(), "%s: the journey has it to ask" % row[0]):
			continue
		var layer := CanvasLayer.new()
		layer.layer = Metrics.LAYER_WINDOW
		v.add_child(layer)
		var p := RoadChoicePanel.new()
		p.configure(offer, float(v.hud_orchestrator.text_scale))
		layer.add_child(p)
		p.open()
		await h.settle(4)
		await h.fit(String(row[0]), p)
		# Down shows the lit plaque, then the next: neither is passed over unseen, and each comes into view whole.
		# (One taller than the room is shown down to its foot, a step at a time: its top and its foot are each seen.)
		var tops: Array[bool] = [false, false]
		var feet: Array[bool] = [false, false]
		for _i in 8:
			var room: Rect2 = p.get(&"_story").get_global_rect().grow(2.0)
			for k in p.buttons.size():
				var pr := p.buttons[k].get_global_rect()
				tops[k] = tops[k] or (p.selected == k and pr.position.y >= room.position.y and pr.position.y < room.end.y - 20.0)
				feet[k] = feet[k] or (p.selected == k and pr.end.y <= room.end.y and pr.end.y > room.position.y + 20.0)
			print("    plaque %d lit: %s in %s" % [p.selected, str(p.buttons[p.selected].get_global_rect()), str(p.get(&"_story").get_global_rect())])
			await h.pad(JOY_BUTTON_DPAD_DOWN)
		h.ok((tops.slice(0, p.buttons.size()) + feet.slice(0, p.buttons.size())).all(func(b: bool) -> bool: return b), "%s: the d-pad shows each plaque from top to foot while it is lit (%s, %s)" % [row[0], str(tops), str(feet)])
		layer.queue_free()
		await h.settle(2)


func _trade() -> void:
	var vg: Object = v.valley_gear
	for keeper: String in ItemSources.doc()["keepers"]:
		var w: ExchangeWindow = vg.call(&"open_shop", keeper)
		await h.fit("TX trade / %s" % keeper, w.win)
		await h.pad(JOY_BUTTON_DPAD_RIGHT)
		await h.fit("TX trade / %s / a thing looked at" % keeper, w.win)
		var mine: Array = w.gear.stacks()
		if not mine.is_empty():
			w.call(&"_choose", mine[0]["item"], true)
			w.act()
			await h.fit("TX trade / %s / sold" % keeper, w.win)
		await h.pad(JOY_BUTTON_B)
		await h.settle(2)
	var chest: ExchangeWindow = vg.call(&"open_chest", 0)
	await h.fit("TX chest", chest.win)
	await h.pad(JOY_BUTTON_B)
	await h.settle(2)


func _ledger() -> void:
	v.action_toggle_realm_ledger()
	await h.settle(3)
	var rl := v.hud.realm_ledger()
	if not h.ok(rl != null and rl.is_open(), "TL the Realm Ledger opens in play"):
		return
	for pid: StringName in Specs.page_ids():
		rl.open(pid)
		await h.fit("TL ledger / %s" % String(pid), rl.window())
	await h.pad(JOY_BUTTON_B)
	if rl.is_open():
		rl.close()
	await h.settle(2)


func _windows() -> void:
	v.action_toggle_map()
	await h.fit("TR3 valley map", v.hud._map_modal)
	v.action_toggle_map()
	await h.settle(2)
	v.action_open_codex()
	await h.settle(3)
	await h.fit("TR3 World Codex", v.hud_orchestrator.get(&"_codex_overlay") as Control)
	v.action_close_codex()
	v.action_open_notice_board()
	await h.settle(3)
	await h.fit("TR3 notice board", v.hud_orchestrator.get(&"_notice_board_overlay") as Control)
	v.action_close_notice_board()
	await h.settle(2)


func _arrival() -> void:
	var card := ArrivalCardT.of(v)
	card.set(&"is_local", func(_b: Node) -> bool: return true)
	card.set(&"_place", "Near Queniathas")
	(card.get(&"clock") as Object).call(&"held", 1, -100.0)
	card.call(&"update", 0.0)
	h.ok(bool(card.call(&"is_showing")), "TR2 a long wait raises the arrival card")
	var veil := card.get(&"veil") as Node
	await h.settle(2)
	await h.fit("TR2 arrival card", veil.get(&"_root") as Control)
	h.ok((veil.get(&"_line") as Label).get_theme_font_size(&"font_size") > (26 if h.TEXT_MAX > 1.05 else 25), "TR2 its words follow the player's text size")
	(card.get(&"clock") as Object).call(&"released", 1)
	card.call(&"update", 0.0)
