extends SceneTree
## The pages and cards of the places a journey reaches outside the valley's own (docs/cloud/t/SCREENS.md): the launcher's
## travel folio, the hamlet's stations, events and talk, the inn's hearth and tale tables and talk, the Vault's altar with
## its five seals, traps, Warden and alcove, and each place's pause menu. New Journey boots them; each stands on a real
## canvas of 1600x900 and of 2100x900, and with the largest text on its smallest canvas:
##
##   opens  words  shape  focus  pad     as test_every_card asks them
##   size      the page is set in the player's text size (the hamlet, the inn's tables and the Vault stood at 1.0 for all)
##   B         puts it away
##   HUD       the place's prompt, vitals and plate stand inside the middle frame and clear of each other
##   leave?    the pause menu's question before play is lost: whole on the screen, its answers by pad, the focus after Stay
##   PF        planted: a card at another text size is seen; two plates over each other are seen
##   godot --headless --path game --script res://tests/ui/test_every_place_page.gd   (exit = failures)
##   PLACE_ONLY="the atlas,the hub / map" and PLACE_TEXT="1.75" walk only those pages and that row (a look at one fault: the
##   count of pages then stays red, on purpose)
## The four places are four suites (this one is the valley; _hamlet, _inn and _vault extend it): together they need more
## memory than one process may hold here.

const Host := preload("res://tests/ui/text_fit_host.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const Shape := preload("res://polish/page_shape_audit.gd")
const ModalCard := preload("res://ui/kit/modal_card.gd")
const PlayerText := preload("res://ui/kit/player_text.gd")
const UiWindowT := preload("res://ui/kit/ui_window.gd")
const CardT := preload("res://ui/interaction_card.gd")
const EXEMPT := {"Close": "B closes it"}

var h: Host
var la: RealmLauncher
var pad_too := true
var pages := 0
var place := "valley"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_every_place_page ===")
	ModalCard.force = true                       # the cards a player sees; headless keeps the old boards otherwise
	h = Host.new(self)
	var tmp := OS.get_user_data_dir().path_join("every_place_tmp")
	FD._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	la = FD.make_launcher(self, tmp, "place")
	la.get_parent().remove_child(la)
	h.vp.add_child(la)
	await h.settle(4)
	var j: Dictionary = FD.wizard_journey(la, "old_empire", 11, 0, "market_craft")
	await h.settle(10)
	if h.ok(bool(j.get("ok", false)) and la.active_world is LivingValley, "New Journey boots the valley (%s)" % String(j.get("error", ""))):
		await call(StringName("_" + place))
	h.ok(pages >= 15, "ALL %d pages of the %s were walked" % [pages, place])
	print("  INFO memory %.0f MB" % (OS.get_static_memory_usage() / 1048576.0))
	la.queue_free()
	await h.settle(4)
	FD._rm_tree(tmp)
	ModalCard.force = false
	quit(await h.finish("EVERY_PLACE_%s_SUMMARY" % place.to_upper()))


# ------------------------------------------------------------------ the walk of one page

## Every window and card that stands now, the topmost last.
func _standing() -> Array[Control]:
	var out: Array[Control] = []
	var stack: Array[Node] = [la]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible):
			continue
		if n.get_script() == UiWindowT and (n as Control).is_visible_in_tree():
			out.append(n as Control)
		var kids := n.get_children()
		kids.reverse()
		stack.append_array(kids)
	return out


## {page -> [open: Callable, window: Callable() -> Control ({} = the topmost UiWindow), shut: Callable]}
func _walk_all(world: Node, list: Dictionary, shut_all: Callable) -> void:
	for row: Dictionary in [{"text": 1.0, "canvas": Vector2i(1600, 900), "pad": true}, {"text": 1.0, "canvas": Vector2i(2100, 900), "pad": false},
			{"text": 1.75, "canvas": Vector2i(AccessibilityLive.smallest_canvas(1.75)), "pad": true}]:
		if OS.get_environment("PLACE_TEXT") != "" and not is_equal_approx(float(OS.get_environment("PLACE_TEXT")), float(row["text"])):
			continue
		h.TEXT_MAX = float(row["text"])
		h.CANVAS = row["canvas"]
		h.vp.size = h.CANVAS
		pad_too = bool(row["pad"])
		h.row_tag = "%.2f %dx%d %s / " % [h.TEXT_MAX, h.CANVAS.x, h.CANVAS.y, place]
		_set_text(world, h.TEXT_MAX)
		await h.settle(40 if place != "valley" else 6)
		await _hud(world)
		var only := OS.get_environment("PLACE_ONLY").split(",", false)
		for what: String in list:
			if not only.is_empty() and not only.has(what):
				continue
			await _page(what, list[what], shut_all)


## The player's text size, as Settings leaves it in this place.
func _set_text(world: Node, s: float) -> void:
	for p: StringName in [&"prefs_store", &"vault_prefs"]:
		var st: Variant = world.get(p)
		if st is ClientPrefsStore:
			(st as ClientPrefsStore).set_pref(0, "accessibility.text_size", s)
			for o: StringName in [&"hud_orchestrator", &"world_hud"]:
				var orch: Variant = world.get(o)
				if orch is Object and is_instance_valid(orch):
					(orch as Object).call(&"apply_client_prefs", st)
	var pr: Variant = world.get(&"prefs")
	if pr is Object and is_instance_valid(pr) and (pr as Object).get(&"store") is ClientPrefsStore and world.get(&"world_hud") != null:
		var st2 := (pr as Object).get(&"store") as ClientPrefsStore
		st2.set_pref(0, "accessibility.text_size", s)
		(world.get(&"world_hud") as Object).call(&"apply_client_prefs", st2)
	for m: StringName in [&"pause_menu", &"menu", &"vault_pause"]:
		var pm: Variant = world.get(m)
		if pm is Object and is_instance_valid(pm) and (pm as Object).has_method(&"refresh_controls"):
			(pm as Object).call(&"refresh_controls")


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
	await h.fit(what, page)
	var rect := page.get_global_rect()
	if page.get_script() == UiWindowT:
		rect = page.call(&"window_rect")
		h.ok(is_equal_approx(float(page.get(&"text_scale")), h.TEXT_MAX), "%s: set in the player's text size (%.2f)" % [tag, float(page.get(&"text_scale"))])
	var shape: Array = Shape.scan(page, rect, Vector2(h.CANVAS))
	if what == "the pause menu":
		# The arch keeps to the far left on 21:9 too, and leaves the middle to the world (valley_pause_menu._column_rect).
		# On the smallest canvas it is as tall as its buttons with their words whole, and may use half the margin.
		var inside := Rect2(Vector2.ZERO, Vector2(h.CANVAS)).grow(-6.0).encloses(rect)
		shape = shape.filter(func(f: Dictionary) -> bool: return String(f["kind"]) != "aside" and not (String(f["kind"]) == "edge" and inside))
	h.ok(shape.is_empty(), "%s: stands well on the screen%s" % [tag, (": " + Shape.summary(shape)) if not shape.is_empty() else ""])
	var fo := h.vp.gui_get_focus_owner()
	h.ok(fo != null and page.is_ancestor_of(fo) and fo.is_visible_in_tree(), "%s: the focus is on it (%s)" % [tag, String(fo.name) if fo != null else "nowhere"])
	if pad_too:
		var r: Dictionary = await Host.Reach.reach(page, h.vp, EXEMPT)
		var un: Array = r["unreachable"]
		h.ok(r["start"] != null and un.is_empty(), "%s: %d things on it, all reached by the d-pad%s" % [tag, (r["interactive"] as Array).size(),
			" MISSED " + String(r["unreachable_names"]) if not un.is_empty() else ""])
	if what == "the pause menu":
		await _leave_question(page, tag)
	await h.pad(JOY_BUTTON_B)
	await h.settle(4)
	if what.contains("talk") and page.is_visible_in_tree():
		await h.pad(JOY_BUTTON_B)                   # the first says farewell, the second leaves (test_esc_hamlet_inn)
		await h.settle(4)
	h.ok(not is_instance_valid(page) or not page.is_visible_in_tree(), tag + ": B puts it away")
	shut_all.call()
	paused = false
	await h.settle(4)


## A journey with twenty minutes of play not saved yet: what the menu's "leave?" asks about.
class Unsaved extends RefCounted:
	func unsaved_play_s() -> float:
		return 1200.0


## "Return to title" with play not saved: the question in the place of the buttons stands whole on the screen, the pad
## reaches its three answers, and Stay gives the focus back (it was 180 below a 900 screen, and Stay left it nowhere).
func _leave_question(page: Control, tag: String) -> void:
	var q: LeaveQuestion = null
	for n: Node in page.find_children("*", "VBoxContainer", true, false):
		if n is LeaveQuestion:
			q = n as LeaveQuestion
	if q == null:
		return
	var list := q.get_parent() as Control
	var view := list.get_child(0) as Control
	var from := h.vp.gui_get_focus_owner()
	h.ok(q.ask(Unsaved.new(), view, Callable()) and q.is_asking(), tag + " / leave?: it asks")
	await h.fit("the pause menu / leave?", page)
	h.ok(Rect2(Vector2.ZERO, Vector2(h.CANVAS)).encloses(page.get_global_rect()), "%s / leave?: whole on the screen %s" % [tag, str(page.get_global_rect())])
	if pad_too:
		var r: Dictionary = await Host.Reach.reach(page, h.vp, EXEMPT)
		h.ok((r["interactive"] as Array).size() == 3 and (r["unreachable"] as Array).is_empty(), "%s / leave?: %d answers, all reached by the d-pad" % [tag, (r["interactive"] as Array).size()])
	if place == "valley" and h.TEXT_MAX == 1.0 and h.CANVAS.x == 1600:
		var column := list.get_parent().get_parent()
		q.reparent(column, false)
		await h.settle(4)
		h.ok(not Rect2(Vector2.ZERO, Vector2(h.CANVAS)).encloses(page.get_global_rect()), "PF2 planted: the question under the buttons' list, as it was, is seen to run off the screen %s" % str(page.get_global_rect()))
		q.reparent(list, false)
		await h.settle(4)
	q.stay_btn.pressed.emit()
	await h.settle(2)
	h.ok(not q.is_asking() and h.vp.gui_get_focus_owner() == from, "%s / leave?: Stay gives the buttons and the focus back" % tag)


# ------------------------------------------------------------------ the HUD of a place

func _hud(world: Node) -> void:
	var hud: Variant = null
	for p: StringName in [&"player_hud", &"vault_player_hud"]:
		if world.get(p) != null:
			hud = world.get(p)
	if hud == null:
		return
	(hud as Object).call(&"set_blocked", false)
	(hud as Object).call(&"set_prompt", [[&"interact", "Read the bills on the market cross of the square"]])
	await h.settle(2)
	h.ok(is_equal_approx(float((hud as Object).get(&"text_scale")), h.TEXT_MAX), "%sHUD: set in the player's text size (%.2f)" % [h.row_tag, float((hud as Object).get(&"text_scale"))])
	var plates := {}
	for p: StringName in [&"_vitals_panel", &"_prompt_panel", &"_place_panel"]:
		var c := (hud as Object).get(p) as Control
		if c != null and c.is_visible_in_tree():
			plates[String(p)] = c.get_global_rect()
	var over := _overlaps(plates)
	var frame := Host.Metrics.hud_frame(Vector2(h.CANVAS)).grow(1.5)
	var out: Array = plates.keys().filter(func(k: String) -> bool: return not frame.encloses(plates[k]))
	h.ok(over.is_empty() and out.is_empty() and plates.size() >= 2, "%sHUD: %d plates in the middle frame, clear of each other%s" % [h.row_tag, plates.size(),
		" (over: %s, outside: %s, %s)" % [str(over), str(out), str(plates)] if not (over.is_empty() and out.is_empty()) else ""])
	if h.TEXT_MAX == 1.0 and h.CANVAS.x == 1600:
		h.ok(not _overlaps({"a": Rect2(0, 0, 100, 40), "b": Rect2(90, 10, 100, 40)}).is_empty(), "PF1 planted: two plates over each other are seen")


static func _overlaps(plates: Dictionary) -> Array:
	var out: Array = []
	var ks := plates.keys()
	for i in ks.size():
		for k in range(i + 1, ks.size()):
			if (plates[ks[i]] as Rect2).grow(-1.0).intersects((plates[ks[k]] as Rect2).grow(-1.0)):
				out.append("%s x %s" % [ks[i], ks[k]])
	return out


# ------------------------------------------------------------------ the places

func _folio() -> Array:
	return [func() -> void: la.realm_travel_signpost.open_overlay(0), func() -> Control: return la.realm_travel_signpost.get(&"_overlay_panel") as Control]


func _go(scene: String, ready_fn: Callable) -> Node:
	la.travel_to_realm(scene, {})
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 240000 and not (la.active_scene_id == scene and la.active_world != null and bool(ready_fn.call(la.active_world))):
		await process_frame
	await h.settle(40)
	return la.active_world if la.active_scene_id == scene else null


func _valley() -> void:
	var v := la.active_world as LivingValley
	if ValleyOrientation.is_asking(v):
		await h.pad(JOY_BUTTON_B)
		await h.settle(4)
	var none := Callable()
	var list := {
		"the travel folio": _folio(),
		"the pause menu": [func() -> void: v.pause_menu.open(), func() -> Control: return v.pause_menu.get(&"_panel") as Control],
		"the notice board's window": [func() -> void: v.action_open_notice_board(), none],
		"the codex": [func() -> void: v.action_open_codex(), none],
		"the atlas": [func() -> void: v.action_open_atlas(), none],
		"the realm ledger": [func() -> void: v.action_toggle_realm_ledger(), none],
		"the Chronicle Book": [func() -> void: v.action_toggle_book(), none],
		"the Worldline": [func() -> void: v.action_toggle_worldline_ledger(), none],
		"the valley map": [func() -> void: v.action_toggle_map(), none],
	}
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		list["the hub / " + String(sid)] = [func() -> void: v.action_open_realm_hub(sid), none]
	var shut := func() -> void:
		la.realm_travel_signpost.close_overlay(false)
		if v.pause_menu.visible:
			v.pause_menu.close(true)
		v.hud_orchestrator.close_screens()
		v.action_close_codex()
		v.action_close_notice_board()
		v.action_close_atlas()
		if v.hud.is_any_overlay_open():
			v.hud.close_all_overlays()
		v.sync_modal_input_state(true)
	await _walk_all(v, list, shut)
	await _row_links()


## Two buttons side by side a few du under a long one (the map's charted places): right from the first is the second.
func _row_links() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 5)
	h.vp.add_child(box)
	box.position = Vector2(100, 100)
	box.size = Vector2(317, 0)
	var row := preload("res://ui/kit/word_row.gd").new()
	row.separation = 6
	var made: Array[Button] = []
	for i in 3:
		var b := Button.new()
		b.text = ["A long name of a charted place", "Left", "Right"][i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(box if i == 0 else row).add_child(b)
		made.append(b)
	box.add_child(row)
	await h.settle(4)
	var got: Array[Control] = []
	for planted: bool in [false, true]:
		if planted:
			made[1].focus_neighbor_right = NodePath()
		made[1].grab_focus()
		await h.settle(2)
		Host.Reach.push_pad(h.vp, JOY_BUTTON_DPAD_RIGHT)
		got.append(h.vp.gui_get_focus_owner())
	h.ok(got[0] == made[2], "a row's buttons: right leads to the one beside it")
	h.ok(got[1] != made[2], "PF3 planted: without the row's own link the long button above takes it")
	box.queue_free()
	await h.settle(2)


func _hamlet() -> void:
	var w := await _go(RealmLauncher.SCENE_HAMLET, func(n: Node) -> bool: return bool(n.get(&"_ready_done")) and n.get(&"player_actor") != null)
	if not h.ok(w != null, "the hamlet stands"):
		return
	var none := Callable()
	var list := {"the travel folio": _folio(), "the pause menu": [func() -> void: w.pause_menu.open(), func() -> Control: return _first_panel(w.pause_menu)]}
	for st: Dictionary in w.hamlet_stations.list_stations():
		list["station " + String(st["id"])] = [func() -> void: w.hamlet_stations.open_station(String(st["id"]), 0), none]
	for ev: Dictionary in w.hamlet_events.list_events():
		list["event " + String(ev["id"])] = [func() -> void: w.hamlet_events.open_event(String(ev["id"]), 0), none]
	var talk := HamletTalk.of(w)
	list["a villager's talk"] = [func() -> void:
		for c: Dictionary in talk.call(&"_candidates"):
			if talk.talk_to_key(String(c.get("key", ""))):
				return, func() -> Control: return talk.panel.get(&"_root") as Control]
	await _walk_all(w, list, func() -> void:
		w.pause_menu.close(true)
		w.hamlet_stations.close_modal(true)
		w.hamlet_events.close_modal(true)
		w.world_hud.close_screens()
		if talk.is_open():
			talk.close()
		la.realm_travel_signpost.close_overlay(false))


func _inn() -> void:
	var inn := await _go(RealmLauncher.SCENE_INN, func(n: Node) -> bool: return n.get(&"pc") != null and n.get(&"menu") != null and n.get(&"world_hud") != null)
	if not h.ok(inn != null, "the inn stands"):
		return
	var none := Callable()
	var list := {"the travel folio": _folio(), "the pause menu": [func() -> void: inn.menu.open(), func() -> Control: return _first_panel(inn.menu)]}
	for node: Array in [["hearth", &"open_activity", inn.find_children("*", "InnHearthActivities", true, false)], ["tales", &"open_station", inn.find_children("*", "InnPatronTalesAndGear", true, false)]]:
		if h.ok(not (node[2] as Array).is_empty(), "the inn has its %s tables" % node[0]):
			var t: Node = node[2][0]
			for st: Dictionary in t.call(&"list_stations"):
				var id := String(st["id"])
				list["%s table %s" % [node[0], id]] = [(func() -> void: inn.action_open_inn_activity(id, 0)) if node[0] == "hearth" else (func() -> void: inn.action_open_inn_tales_gear(id, 0)), none]
	list["a patron's talk"] = [func() -> void:
		for id: int in inn.bubble.npcs.keys():
			inn.send(&"dialogue_choice", {"npc": id, "choice": "open"})
			if inn.panel.visible:
				return, func() -> Control: return inn.panel.get(&"_root") as Control]
	await _walk_all(inn, list, func() -> void:
		inn.menu.close()
		inn.panel.close()
		inn.action_close_inn_activity()
		inn.action_close_inn_tales_gear()
		inn.world_hud.close_screens()
		la.realm_travel_signpost.close_overlay(false))


func _vault() -> void:
	node_added.connect(func(n: Node) -> void:
		if n.scene_file_path.ends_with("dungeon.tscn") or (n.get_script() is Script and (n.get_script() as Script).resource_path == "res://scenes/dungeon/dungeon.gd"):
			n.set(&"player_session_override", 1))
	var d := await _go(RealmLauncher.SCENE_DUNGEON, func(n: Node) -> bool: return n.get(&"vault_hero") != null and n.get(&"vault_pause") != null)
	if not h.ok(d != null, "the Vault stands with its hero"):
		return
	var none := Callable()
	var list := {"the pause menu": [func() -> void: d.vault_pause.open(), func() -> Control: return _first_panel(d.vault_pause)],
		"the travel folio": _folio(), "the altar": [func() -> void: d.action_open_reliquary(), none],
		"a trap": [func() -> void: d.action_open_trap_disarm("trap_0"), none], "the Warden": [func() -> void: d.action_open_warden_duel(), none],
		"the alcove": [func() -> void: d.action_open_alchemy_alcove(), none]}
	for seal: String in ["rune_dial_obelisk", "counterweight_portcullis", "floodgate_sluice_cistern", "brazier_mirror_relay", "acoustic_bell_flagstones"]:
		list["the altar / " + seal] = [func() -> void:
			d.action_open_reliquary()
			d.reliquary_bridge.call(&"_on_card_choice", "go:" + seal), none]
	await _walk_all(d, list, func() -> void:
		if d.vault_pause.visible:
			d.vault_pause.close()
		for f: String in ["action_close_reliquary", "action_close_hazards_panel", "action_close_alchemy_alcove"]:
			d.call(f)
		la.realm_travel_signpost.close_overlay(false))


## A pause menu's own column (the first drawn panel on its layer).
func _first_panel(menu: Node) -> Control:
	var p: Variant = menu.get(&"_panel")
	if p is Control:
		return p as Control
	var found := menu.find_children("*", "PanelContainer", true, false)
	for c: Node in found:
		if (c as Control).is_visible_in_tree():
			return c as Control
	return null
