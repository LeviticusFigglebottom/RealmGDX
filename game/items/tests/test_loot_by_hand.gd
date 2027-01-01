extends SceneTree
## The page for what lies on a body, as a player works it: headless everything is simply taken, so no suite ever saw it opened.
## Runs in a window too, where the pointer is the system's own (--script without --headless).
##   LB1  E on a fallen man's things opens the page, the pointer is free
##   LB2  one click takes one thing, the rest stays; a click on Close puts the page away and the body keeps the rest
##   LB3  opened again the same things lie there; a click on "Take all" takes them and the coin, the page goes, the body is done with
##   LB4  the same by keys alone: Enter takes one, Esc closes, the arrows reach "Take all"
##   LB5  after it the pointer belongs to the look again
##   LB7  what is framed when the page opens is what the sheet tells of, and everything there has its name in words
##   LB8  his own chest in the smallest window, letters 1.0 and 1.75: one button turns from the chest to his pack and back; a thing put in
##        lies there and is taken out again, by mouse; on a wide screen both lists stand beside each other and there is no such button
##   LB6  planted: as it is without a screen, everything is taken at once and there is no page
##   godot --path game --script res://items/tests/test_loot_by_hand.gd

const Host := preload("res://tests/ui/text_fit_host.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")
const BODY := {"source_id": "bandit_skirmisher", "archetype": "battle_axe", "material_tier": "iron", "shield_kind": "buckler", "name": "Crag Skirmisher"}

var h: Host
var v: LivingValley
var vg: ValleyGear


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		h.vp.push_input(k)
		await h.settle(2)


func _page() -> ExchangeWindow:
	return vg._exchange if vg.is_exchange_open() else null


func _free() -> bool:
	var own := MouseCaptureOwner.of(v, 0)
	return own.desired_mode() == Input.MOUSE_MODE_VISIBLE and (DisplayServer.get_name() == "headless" or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)


func _carried() -> int:
	return PlayerGear.of(v.session, 0).ledger.list_items(0).size()


func _shot(n: String) -> void:
	var out := OS.get_environment("LOOT_SHOTS")
	if out != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		h.vp.get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.9)


func _go() -> void:
	Host.for_mouse = true
	h = Host.new(self)
	if DisplayServer.get_name() != "headless":
		h.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v = await h.open_valley("loot")
	vg = v.valley_gear
	ValleyGear.page_always = true
	await h.set_row(1.0, Vector2i(1600, 900))
	ValleyTalk.of(v).close()
	v.hud_orchestrator.close_interaction_card()
	v.hud_orchestrator.close_screens()
	v.sync_modal_input_state(true)
	await h.settle(10)
	for by_keys: bool in [false, true]:
		var tag := "by keys" if by_keys else "by mouse"
		var rec := BODY.merged({"id": "loot_%s" % by_keys, "foe_no": 41 if by_keys else 31})
		var had := _carried()
		vg.search_body(rec)
		await h.settle(10)
		var w := _page()
		if not h.ok(w != null and _free(), "LB1 %s: the page opens, the pointer is free" % tag):
			continue
		var b: LootBody = rec["body"]
		var lay := b.items.size()
		var framed := w._socks.values().filter(func(k: ItemSocket) -> bool: return k.chosen)
		var said: String = " ".join(w._card.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
		var thing: ItemSocket = framed[0] if framed.size() == 1 else null
		h.ok(thing != null and h.vp.gui_get_focus_owner() == thing and said.to_lower().contains((thing.words if thing.item == null else GearCatalog.title(thing.item)).to_lower()), "LB7 %s: the sheet tells of what is framed (%s)" % [tag, said.left(60)])
		h.ok(w._socks.values().all(func(k: ItemSocket) -> bool: return k is ExchangeWindow.TradeRow and k.words != ""), "LB7 %s: everything has its name (%s)" % [tag, ", ".join(w._socks.values().map(func(k: ItemSocket) -> String: return k.words))])
		await _shot("loot_%s" % tag.replace(" ", "_"))
		if by_keys:                                     # the first place is his coin: on to a thing
			for _i in 4:
				if w._focus.begins_with("their:"):
					break
				await _key(KEY_DOWN)
			await _key(KEY_ENTER)
		else:
			h.ok(await Mouse.click(h.vp, w._socks["their:0"] as Control) == "", "LB2 %s: the pointer gets hold of a thing" % tag)
		await h.settle(4)
		h.ok(lay > 1 and b.items.size() == lay - 1 and _carried() == had + 1, "LB2 %s: one thing taken of %d, %d left" % [tag, lay, b.items.size()])
		if by_keys:
			await _key(KEY_ESCAPE)
		else:
			await Mouse.click(h.vp, w.win.close_button)
		await h.settle(6)
		h.ok(_page() == null and b.items.size() == lay - 1, "LB2 %s: put away, the rest stays on him" % tag)
		vg.search_body(rec)
		await h.settle(10)
		w = _page()
		if not h.ok(w != null and w.their_things().size() == lay - 1, "LB3 %s: opened again the rest lies there" % tag):
			if w != null:
				w.close()
				await h.settle(4)
			continue
		var coin := v.session.purse.coin(0)
		var all := w.find_child("TakeAllButton", true, false) as Button
		if by_keys:
			for _i in 20:
				if h.vp.gui_get_focus_owner() == w.find_child("TakeAllButton", true, false):
					break
				await _key(KEY_DOWN if _i < 14 else KEY_RIGHT)
			all = h.vp.gui_get_focus_owner() as Button
			h.ok(all != null and all.name == "TakeAllButton", "LB4 the arrows reach \"Take all\" (%s)" % (all.name if all != null else &"nothing"))
			await _key(KEY_ENTER)
		else:
			h.ok(await Mouse.click(h.vp, all) == "", "LB3 the pointer gets hold of \"Take all\"")
		await h.settle(8)
		h.ok(_page() == null and b.empty() and _carried() == had + lay and v.session.purse.coin(0) >= coin, "LB3 %s: all taken, the page is gone (%d things, %d coppers)" % [tag, _carried() - had, v.session.purse.coin(0) - coin])
		h.ok(MouseCaptureOwner.of(v, 0).desired_mode() == Input.MOUSE_MODE_CAPTURED, "LB5 %s: the pointer belongs to the look again" % tag)
	var small := Vector2i(AccessibilityLive.smallest_canvas(1.75))
	for row: Array in [[1.0, Vector2i(1600, 900)], [1.0, small], [1.75, small]]:
		await h.set_row(row[0], row[1])
		var c := vg.open_chest(v.session.active_settlement_id)
		await h.settle(10)
		var tag := "%.2f %s" % [row[0], row[1]]
		var turn := c.find_child("OtherList", true, false) as Button
		if row[1] != small:
			h.ok(turn == null and c._mine.is_visible_in_tree() and c._theirs.is_visible_in_tree(), "LB8 %s: both lists, no button to turn" % tag)
			c.close()
			await h.settle(6)
			continue
		if not h.ok(turn != null and not c._mine.is_visible_in_tree() and await Mouse.click(h.vp, turn) == "", "LB8 %s: the button turns to his pack" % tag):
			c.close()
			await h.settle(6)
			continue
		await h.settle(8)
		await _shot("loot_chest_%d" % roundi(float(row[0]) * 100.0))
		var spare: Array = c._socks.keys().filter(func(k: String) -> bool: return k.begins_with("mine:") and not c._socks[k].worn)
		var put: ItemSocket = c._socks[spare[0]]
		(put.get_parent().get_parent().get_parent() as ScrollContainer).ensure_control_visible(put)
		await h.settle(3)
		var what := GearCatalog.title(put.item)
		h.ok(c._mine.is_visible_in_tree() and await Mouse.click(h.vp, put) == "", "LB8 %s: the pointer gets hold of a thing of his (%s)" % [tag, what])
		await h.settle(8)
		var back := await Mouse.click(h.vp, c.find_child("OtherList", true, false) as Button)
		await h.settle(8)
		print("  back \"%s\", chest seen %s, in it %s, said \"%s\"" % [back, c._theirs.is_visible_in_tree(), c.body.items.map(func(i: ItemModel) -> String: return GearCatalog.title(i)), c._line.text])
		h.ok(back == "" and c._theirs.is_visible_in_tree() and c.body.items.size() == 1 and GearCatalog.title(c.body.items[0]) == what, "LB8 %s: it lies in the chest" % tag)
		await Mouse.click(h.vp, c._socks["their:0"] as Control)
		await h.settle(8)
		h.ok(c.body.items.is_empty(), "LB8 %s: and comes out again" % tag)
		await Mouse.click(h.vp, c.win.close_button)
		await h.settle(6)
	await h.set_row(1.0, Vector2i(1600, 900))
	ValleyGear.page_always = false
	if DisplayServer.get_name() == "headless":
		vg.search_body(BODY.merged({"id": "loot_p", "foe_no": 51}))
		await h.settle(4)
		h.ok(_page() == null, "LB6 planted: without a page everything is taken at once")
	quit(await h.finish("LOOT_BY_HAND_SUMMARY"))
