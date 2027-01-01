extends RefCounted
## Cloud CT: the player's hands for the town-life journeys, on the model of QA's driver (game/tests/qa/
## qa_play_common.gd on claude/cloud-qa-play2; docs/cloud/AUDIT1_ORDERS.md rule 1). Not a test: preload it.
##
## Honest about what is a player command:
##   - Title -> New Journey -> a way to begin -> Begin Journey are Button.pressed emits (clicks on those buttons).
##   - E and Esc are key presses through Input.parse_input_event (the viewport routes them as a real key).
##   - Walking stands the body on the ground one physics frame at a time along a straight line at a run (7 m/s) and
##     sets its facing (QA's run_to); the move keys are not used; walls are not checked. It waits for ground still
##     coming in, as a walking player must.
##   - A card's choice is a Button.pressed emit (a click). With MOUSE=1 in the environment it is a real click instead: the wheel
##     turned to the row, the pointer moved there as a hand moves it, pressed and let go (MouseReachAudit). A row the pointer
##     cannot have, or a card that leaves the pointer caught, stands in `mouse_bad`. The game then stands in a view of
##     1600x900 of its own, since a headless window is two pixels wide; keys are handed on to it (KeysOn).

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")
const RUN_MPS := 7.0
## The country the towns' journeys walk: these New Journey rules, set as the rules panel sets them, with
## REALM_REGION=1 (a suite sets it in _initialize, before the boot).
const COUNTRY := {"world.generator": "v2", "settlement.size_distribution": "few_large"}

## Hands the keys that reach the root window on to the view the game stands in.
class KeysOn extends Node:
	var to: SubViewport

	func _input(ev: InputEvent) -> void:
		if not ev is InputEventMouse:
			to.push_input(ev, true)


var tree: SceneTree
var tag := ""
var launcher: RealmLauncher = null
var v: LivingValley = null
var tmp := ""
var takes := ""        # a role (or "servant"): somebody of the town who is taken over, by the page's own choice
var held_frames := 0   # frames spent waiting for ground (wait_ground)
var by_mouse := OS.get_environment("MOUSE") == "1"
var mouse_clicks := 0
var mouse_bad: PackedStringArray = []


func _init(p_tree: SceneTree, p_tag: String) -> void:
	tree = p_tree
	tag = p_tag


func frames(n: int) -> void:
	for _i in n:
		await tree.process_frame


## Title -> New Journey -> the first way to begin (or `experience_id`) -> Begin Journey, by the buttons.
## `knobs` {rule: value} are New Journey's rules, set as the rules panel sets them (the menu's schema_config.set_knob),
## before Begin Journey: e.g. {"world.generator": "v2"} for a country of generated towns (with REALM_REGION=1).
## "preset" among them is no rule but the realm's card, pressed before the rules are set.
func boot(experience_id := "", seed_val := 11, knobs: Dictionary = {}) -> Dictionary:
	tmp = OS.get_user_data_dir().path_join("town_drive_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var vp: SubViewport = null
	if by_mouse:
		vp = SubViewport.new()
		vp.size = Vector2i(1600, 900)
		vp.gui_embed_subwindows = true
		vp.handle_input_locally = true
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		tree.root.add_child(vp)
		var on := KeysOn.new()
		on.to = vp
		tree.root.add_child(on)
	launcher = FD.make_launcher(tree, tmp, tag, vp)
	await frames(4)
	var menu := launcher.menu_node
	var info := {}
	var ng := menu.find_child("NewGameButton", true, false) as Button
	info["new_game_button"] = ng != null
	if ng == null:
		return info
	ng.pressed.emit()
	await frames(3)
	var spin := menu.find_child("SeedSpin", true, false)
	if spin is SpinBox:
		(spin as SpinBox).value = seed_val          # the player types a seed (reproducible runs)
	await frames(2)
	var eb: Button = null
	if experience_id != "":
		eb = menu.find_child("Experience_" + experience_id, true, false) as Button
	if eb == null:
		var row := menu.find_child("ExperienceRow", true, false)
		if row != null:
			for b: Node in row.get_children():
				if b is Button:
					eb = b as Button
					break
	info["experience_button"] = eb != null
	if eb != null:
		eb.pressed.emit()
	await frames(2)
	if knobs.has("theme"):    # the world's card on the first page
		info["theme"] = menu.select_theme(String(knobs["theme"])).get("ok", false)
		knobs = knobs.duplicate()
		knobs.erase("theme")
		await frames(4)
	if knobs.has("preset"):   # the realm's card on the wizard's second page ("Shattered Provinces"...), chosen by its button
		var pb: Button = (menu.get("_preset_cards_buttons") as Dictionary).get(String(knobs["preset"]), null) as Button
		info["preset_button"] = pb != null
		if pb != null:
			pb.pressed.emit()
		knobs = knobs.duplicate()
		knobs.erase("preset")
		await frames(2)
	if not knobs.is_empty():
		var sc: Object = menu.get("schema_config")
		for k: String in knobs.keys():
			var kr: Variant = sc.call("set_knob", k, knobs[k]) if sc != null else {}
			info["knob:" + k] = kr is Dictionary and bool((kr as Dictionary).get("ok", false))
		await frames(2)
	if experience_id == "ruler":              # the crowns to choose from are counted in the world's own time; the first is chosen
		for _i in 1800:
			if menu.find_child("CrownRow", true, false) != null:
				break
			await tree.process_frame
		await frames(4)
		info["crown"] = menu.chosen_crown().get("capital_name", "")
	if takes != "":
		menu.prepare_spawn_picker()
		var where := int(menu.spawn_picker.get_slot_state(0).get("settlement_id", 0))
		for c: Dictionary in menu.spawn_picker.takeover_everyone(menu.watch_mode.ch, where, 0):
			if String(c["station"]) == takes or String(c["role"]) == takes and String(c["station"]) != "servant":
				info["takes"] = menu.choose_takeover(int(c["id"])).get("ok", false)
				info["who"] = [c["name"], c["role"], c["age"]]
				break
		await frames(2)
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	info["begin_button"] = qb != null
	if qb == null:
		return info
	qb.pressed.emit()
	await frames(8)
	for _i in 30:
		await tree.physics_frame
	v = launcher.active_world as LivingValley
	info["ok"] = v != null and v.session != null
	return info


func finish() -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
	await frames(2)


## One key press and release through Input.
func press(action: StringName) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await frames(2)
	Input.parse_input_event(LJ.action_event(action, false))
	await frames(2)


## Waits while the world holds the body because the ground under it is still coming in (ValleyWorld.arrive: out of
## the player's hands until then), thirty seconds of frames at most: a player cannot walk where there is no ground yet.
func wait_ground() -> void:
	for _i in 1800:
		if v.world == null or not v.world.has_method(&"is_held") or not bool(v.world.call(&"is_held", v.player_actor)):
			return
		held_frames += 1
		await tree.physics_frame


## Runs along a straight line to `to` (stopping `stop_short` before it) and faces `face_to`.
func run_to(to: Vector3, face_to: Vector3 = Vector3.INF, stop_short := 0.0) -> void:
	var from := v.player_actor.global_position
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var d := maxf(0.0, flat.length() - stop_short)
	var dir := flat.normalized() if flat.length() > 0.001 else Vector2.ZERO
	var n := maxi(1, ceili(d / (RUN_MPS / float(Engine.physics_ticks_per_second))))
	for i in range(1, n + 1):
		var f := d * float(i) / n
		LJ.stand(v, Vector3(from.x + dir.x * f, 0.0, from.z + dir.y * f), face_to if face_to != Vector3.INF else to)
		await tree.physics_frame
		await wait_ground()
	if face_to != Vector3.INF:
		LJ.face(v, face_to)
	await frames(2)


## Runs to a business's door and faces it.
func go_to(b: Dictionary) -> void:
	var p: Vector3 = b["pos"]
	var from := v.player_actor.global_position
	var dir := Vector2(from.x - p.x, from.z - p.z)
	var stand := p + (Vector3(dir.x, 0.0, dir.y).normalized() * 1.4 if dir.length() > 0.1 else Vector3(0, 0, 1.4))
	await run_to(stand, p)


## At the Flagon of a new journey the house answers at its bar (TownLife.asked_at_its_bar): he greets Marta once, stands at the bar's end
## where the bed is let, and E opens ValleyRest's card. True when that card is up.
func bar_card() -> bool:
	var rq := ValleyRest.of(v)
	for _i in 4:
		if not await LJ.stand_for_rest(tree, v, 4):
			continue
		await press(&"interact")
		await frames(4)
		if rq.card_open():
			return true
		await press(&"ui_cancel")             # whoever stood nearer had the key
		await frames(30)
	return false


## A row of the bar's card, by its own button's signal: "sleep", "wait_dusk", "house", "leave". False when it is not there or shut.
func bar_row(id: String) -> bool:
	var rq := ValleyRest.of(v)
	if not rq.card_open() or not rq.card_choices.any(func(c: Dictionary) -> bool: return String(c["id"]) == id and bool(c.get("enabled", true))):
		return false
	rq._card.choice_selected.emit(id)
	await frames(6)
	return true


## The page of business `b`, opened as a player does: E at its door, or at the Flagon's bar and there the row for the rest of the house.
func open_house(b: Dictionary) -> bool:
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	if TownLife.asked_at_its_bar(v, b):
		return await bar_card() and await bar_row("house") and tl.card_open()
	await go_to(b)
	await press(&"interact")
	return tl.card_open() and String(tl._talk.get("bid", "")) == String(b["bid"])


func card_ids() -> PackedStringArray:
	return LJ.card_ids(v)


## The generated town ({town, businesses}, TownLife.towns) with the most kinds of business, among those that have
## every kind of `need`; {} when the country has none.
func biggest_town(tl: TownLife, need: Array = []) -> Dictionary:
	var best: Dictionary = {}
	var best_n := 0
	for e: Dictionary in tl.towns(v):
		if not bool((e["town"] as Dictionary).get("own_people", false)):
			continue
		var kinds := kinds_of(e)
		if need.all(func(k: String) -> bool: return kinds.has(k)) and kinds.size() > best_n:
			best = e
			best_n = kinds.size()
	return best


## kind -> its first business in the town `e`.
static func kinds_of(e: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for b: Dictionary in (e.get("businesses", []) as Array):
		if not out.has(String(b["kind"])):
			out[String(b["kind"])] = b
	return out


## Clicks the card's choice `id`, however far down the card it is (false when it is not there or not enabled).
func click(id: String) -> bool:
	if LJ.StallHand.is_open(v):
		var hit := LJ.StallHand.press(v, id)
		await frames(3)
		return hit
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	var b: Button = c.call(&"choice_button", id) as Button if c != null and bool(c.call(&"is_open")) else null
	if b == null and id == "leave" and c != null and bool(c.call(&"is_open")):
		b = c.call(&"choice_button", "close") as Button      # the card of one with a request of his own is shut by that word
	var ok := b != null and not b.disabled
	if ok and by_mouse:
		ok = await _by_mouse(b, id)
	elif ok:
		b.pressed.emit()
	await frames(3)
	return ok


## The row pressed with the pointer alone. What is in the way is kept with the row's words.
func _by_mouse(b: Button, id: String) -> bool:
	if v.get_viewport().get_visible_rect().size.x < 640.0:
		mouse_bad.append("%s: no window to press in" % id)
		return false
	await frames(2)                                        # the card lays itself out, and the scene lets the pointer go
	if MouseCaptureOwner.of(v, v.local_slot).desired_mode() != Input.MOUSE_MODE_VISIBLE:
		mouse_bad.append("%s: the card leaves the pointer caught" % id)
		return false
	var fired := [false]
	var on := func() -> void: fired[0] = true
	b.pressed.connect(on)
	var why: String = await Mouse.click(v.get_viewport(), b)
	if is_instance_valid(b) and b.pressed.is_connected(on):
		b.pressed.disconnect(on)
	if not bool(fired[0]):
		mouse_bad.append("%s '%s': %s" % [id, b.text if is_instance_valid(b) else "gone", why if why != "" else "clicked, and nothing was pressed"])
		return false
	mouse_clicks += 1
	return true


func prompt() -> String:
	return v.interact_prompt()


## A bed is let from dusk (ValleyOrientation.may_sleep). By day: the wait key and "until dusk" on its card, as a player
## who comes to the inn too early does. True when beds are to be had now.
func to_dusk() -> bool:
	if ValleyOrientation.may_sleep(v):
		return true
	await press(&"rest_wait")
	await frames(2)
	var rq := ValleyRest.of(v)
	# Less than an hour before dusk the card offers the hour alone.
	for id: String in ["wait_dusk", "wait_hour"]:
		if rq.card_open() and rq.choice_ids().has(id):
			rq._card.choice_selected.emit(id)
			await frames(6)
			break
	if not ValleyOrientation.may_sleep(v):
		print("  no wait: refusal '%s', window open %s, card %s %s, %.1f h" % [rq.wait_refusal(), bool(v.call(&"_is_any_modal_open")), rq.card_open(), str(rq.choice_ids()), TownLife.hour_of(v)])
	return ValleyOrientation.may_sleep(v)
