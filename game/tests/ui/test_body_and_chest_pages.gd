extends SceneTree
## The page over a fallen man's things and over a chest in the deep, as a player has it (the lead, 1 January: without a window everything was
## simply taken, so no suite had ever seen it). In the real valley; the page is worked by key presses and by the mouse, never by its functions.
##   BP1  the key at a body: the words name it, the page comes up, the pointer is free and the hero stands still
##   BP2  by keys: the focus lands on a thing, the accept key takes that one and no other; Esc shuts the page; what he left is there again
##   BP3  by mouse: a click takes the thing under the pointer, the money goes into his purse, "Take all" takes the rest, and the empty body is no find any more
##   BP4  a chest in the deep: one thing taken, one left, one of his own laid in; closed by a click and opened again, it holds the same
##   BP5  the play goes on after each: no page, the pointer caught again
##   BP6  planted: as it was without a window, no page and everything taken
##   godot --headless --path game --script res://tests/ui/test_body_and_chest_pages.gd   (exit = failures)

const Host := preload("res://tests/ui/text_fit_host.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")

var h: Host
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_body_and_chest_pages ===")
	Host.for_mouse = true
	h = Host.new(self)
	h.TEXT_MAX = 1.0
	h.CANVAS = Vector2i(1600, 900)
	h.vp.size = h.CANVAS
	h.vp.gui_embed_subwindows = true
	v = await h.open_valley("body_pages")
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	ValleyGear.pages_without_window = true
	await h.settle(20)
	await _body()
	await _chest()
	await _planted()
	quit(await h.finish("BODY_PAGES_SUMMARY"))


func _key(action: StringName) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			for down: bool in [true, false]:
				var e := ev.duplicate() as InputEventKey
				e.pressed = down
				h.vp.push_input(e)
				await h.settle(1)
			return
	h.ok(false, "a key does '%s'" % action)


func _page() -> ExchangeWindow:
	return v.valley_gear._exchange if v.valley_gear.is_exchange_open() else null


func _sockets(g: GridContainer) -> Array[ItemSocket]:
	var out: Array[ItemSocket] = []
	for c: Node in g.get_children():
		if c is ItemSocket and (c as ItemSocket).item != null:
			out.append(c as ItemSocket)
	return out


func _names(w: ExchangeWindow) -> Array:
	var out := w.their_things().map(func(it: ItemModel) -> String: return it.display_name)
	out.sort()
	return out


## How many of `what` he carries.
func _has(what: String) -> int:
	var n := 0
	for st: Dictionary in v.valley_gear.gear.stacks():
		n += int(st["count"]) if (st["item"] as ItemModel).display_name == what else 0
	return n


## An outlaw has fallen a step before him.
func _fallen(tag: String) -> String:
	var p := v.player_actor.global_position
	var at := p + Vector3(sin(v.player_actor.face_yaw), 0.0, cos(v.player_actor.face_yaw)) * 1.1
	v.combat_encounters._spawn_loot_drop({"id": "bp_" + tag, "archetype": "arming_sword", "material_tier": "iron", "shield_kind": "round", "display_name": "The fallen outlaw", "pos": at, "foe_no": 7})
	return String(v.combat_encounters._loot_drops.back()["id"])


func _free(what: String) -> void:
	h.ok(_page() == null and v.player_ctrl.input_enabled and not v._is_any_modal_open(), "BP5 %s: the play goes on" % what)


func _body() -> void:
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	var id := _fallen("one")
	await h.settle(12)
	var words := v.hud.prompt_text()
	await _key(&"interact")
	await h.settle(6)
	var w := _page()
	if not h.ok(w != null and words.contains("utlaw"), "BP1 \"%s\": the key brings the page up" % words):
		return
	h.ok(v._is_any_modal_open() and not v.player_ctrl.input_enabled, "BP1 he stands still and the pointer is free")
	var all := _names(w)
	h.ok(all.size() >= 3, "BP1 what he carried lies there: %s" % str(all))
	# by keys
	var on := h.vp.gui_get_focus_owner()
	for _i in 3:
		if on is ItemSocket and (on as ItemSocket).item != null:
			break
		await _key(&"ui_right")                  # (the money stands first)
		on = h.vp.gui_get_focus_owner()
	if h.ok(on is ItemSocket and (on as ItemSocket).item != null, "BP2 the keys come to a thing (%s)" % on):
		var what := (on as ItemSocket).item.display_name
		var had := _has(what)
		await _key(&"ui_accept")
		await h.settle(3)
		var left := all.duplicate()
		left.erase(what)
		h.ok(_page() != null and _names(w) == left and _has(what) == had + 1, "BP2 '%s' is taken, and nothing else: %s are left" % [what, str(_names(w)) if _page() != null else "no page"])
	all = _names(w)
	await _key(&"ui_cancel")
	await h.settle(6)
	_free("Esc")
	await _key(&"interact")
	await h.settle(6)
	w = _page()
	if not h.ok(w != null and _names(w) == all, "BP2 what he left is there when he looks again"):
		return
	# by mouse
	var s := _sockets(w._theirs)[0]
	var name0 := s.item.display_name
	var had0 := _has(name0)
	var why := await Mouse.click(h.vp, s)
	await h.settle(3)
	h.ok(why == "" and _has(name0) == had0 + 1 and w.their_things().size() == all.size() - 1, "BP3 a click takes '%s' %s" % [name0, why])
	var money: Array = w._theirs.get_children().filter(func(c: Node) -> bool: return c is ItemSocket and (c as ItemSocket).item == null)
	var coin := w.body.coin_cp
	if h.ok(coin > 0 and money.size() == 1, "BP3 there is money on him (%d)" % coin):
		var purse := v.session.purse.coin(0)
		why = await Mouse.click(h.vp, money[0])
		await h.settle(3)
		h.ok(why == "" and v.session.purse.coin(0) == purse + coin, "BP3 a click takes the money: %d more in the purse %s" % [v.session.purse.coin(0) - purse, why])
	for _i in 3:                       # (the buttons are written anew whenever he passes over a thing: looked for again, as an eye does)
		why = await Mouse.click(h.vp, Mouse.find_button(w.win, "Take all"))
		if not why.begins_with("went away"):
			break
	await h.settle(6)
	h.ok(why == "" and _page() == null and v.combat_encounters.loot_record(id).is_empty(), "BP3 \"Take all\" empties him, the page goes, and he is no find any more %s" % why)
	_free("Take all")


func _chest() -> void:
	v.valley_gear.open_find("bp:chest", 2)
	await h.settle(6)
	var w := _page()
	if not h.ok(w != null and w.their_things().size() >= 1, "BP4 a chest in the deep opens with its things: %s" % (str(_names(w)) if w != null else "no page")):
		return
	var loose := _sockets(w._mine).filter(func(k: ItemSocket) -> bool: return not k.worn)
	var mine := (loose[0] as ItemSocket).item.display_name
	var put := await Mouse.click(h.vp, loose[0])          # (a drag into a chest is test_mouse_business MB2)
	await h.settle(3)
	h.ok(put == "" and _names(w).has(mine), "BP4 '%s' of his own, clicked, lies in it %s" % [mine, put])
	var s := _sockets(w._theirs).filter(func(k: ItemSocket) -> bool: return k.item.display_name != mine)
	var what := (s[0] as ItemSocket).item.display_name if not s.is_empty() else ""
	var had := _has(what)
	var why := await Mouse.click(h.vp, s[0]) if not s.is_empty() else "nothing of its own"
	await h.settle(3)
	h.ok(why == "" and _has(what) == had + 1, "BP4 '%s' clicked is his %s" % [what, why])
	var left := _names(w)
	why = await Mouse.click(h.vp, Mouse.find_button(w.win, "Close"))
	await h.settle(6)
	h.ok(why == "" and _page() == null, "BP4 a click closes it %s" % why)
	_free("Close")
	v.valley_gear.open_find("bp:chest", 2)
	await h.settle(6)
	h.ok(_page() != null and _names(_page()) == left, "BP4 opened again it holds the same: %s" % str(left))
	await _key(&"ui_cancel")
	await h.settle(6)


func _planted() -> void:
	ValleyGear.pages_without_window = false
	var id := _fallen("two")
	await h.settle(12)
	await _key(&"interact")
	await h.settle(6)
	h.ok(_page() == null and v.combat_encounters.loot_record(id).is_empty(), "BP6 planted: as it was, no page, and everything is taken")
