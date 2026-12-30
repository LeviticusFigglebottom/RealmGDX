extends SceneTree
## The one HUD layout authority (game/ui/kit/hud_layout.gd, P4 ui lane; docs/prod/ui/README.md), headless:
##   L1  at every canvas the owner and the release check (1920x1080, 2560x1080, ~2000x840, 1600x900, 1280x720,
##       16:10) no two regions overlap, and every region sits inside the 32 du safe rect
##   L2  the controls help (inn and valley lists) fits its region whole: no row clipped, no overflow
##   L3  the onboarding card, two toasts and the arrival digest land inside their regions
##   L4  the help is per scene and read from the InputMap: only bound actions, F1 named as its key, touch-cast
##       shows the key the map holds (never text written in code), valley-only rows absent in the inn
##   L5  the help hides while blocked (a card, window, dialogue or pause) and returns when unblocked
##   L6  the layout audit catches an overlap and a stray when one is planted (negative control)
##   L7  the dialogue region (S09 talk panel) sits inside the safe rect and clear of the vitals, weapons, spell bar
##       and compass, which stay on screen beside it
##   L8  a floating 3D bark's screen box is reported as crossing a visible HUD card (help / onboarding / story),
##       and not once the card hides or the box moves clear (BarkLabel stands back while it crosses one)
##   L9  P3 combat feel in the valley HUD: the locked target's bar shows its poise and stays inside the compass
##       region; a word-only update keeps the poise, a new target clears it; stamina under 25% breathes, above not;
##       a stamina refusal brings a short edge vignette, none under reduced motion
##   L10 the valley spell bar (ValleySpellHud, ws6b) sits whole in the spell slot at every test canvas and at the
##       smallest and largest HUD text scale, its words and key caps drawn whole, clear of the weapons, the help and
##       the vitals; beside the real ValleyHUD the layout audit reports no overlap
##   L11 the compass tells the truth: the heading follows the camera (the body when there is no camera), and a
##       landmark dead ahead sits on the notch, for all four cardinal directions (-z north, +x east)
## Run: godot --headless --path game --script res://ui/tests/test_hud_layout.gd
## Exit code = number of failures.

const Layout := preload("res://ui/kit/hud_layout.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const HelpT := preload("res://ui/hud/controls_help.gd")
const KeyCapT := preload("res://ui/kit/ui_keycap.gd")
const OnboardingT := preload("res://ui/screens/onboarding_overlay.gd")
const ToastT := preload("res://ui/notice_toast_bar.gd")
const KeyCapScript := preload("res://ui/kit/ui_keycap.gd")

## Window sizes -> canvas (keep_height: 900 du tall, width follows the aspect).
const WINDOWS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(2000, 840), Vector2i(1600, 900),
	Vector2i(1280, 720), Vector2i(1440, 900)]

var fails := 0
var checks := 0


func ok(cond: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if cond:
		print("ok   ", what)
	else:
		fails += 1
		print("FAIL ", what, "  ", detail)


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


static func canvas_for(win: Vector2i) -> Vector2:
	return Vector2(round(900.0 * float(win.x) / float(win.y)), 900.0)


func _run() -> void:
	PlayerController._ensure_actions()
	# L1: regions
	for win: Vector2i in WINDOWS:
		var c := canvas_for(win)
		var regs := Layout.regions(c)
		var bad: Array = []
		var ids: Array = regs.keys()
		for i in ids.size():
			for j in range(i + 1, ids.size()):
				var a: Rect2 = regs[ids[i]]
				var b: Rect2 = regs[ids[j]]
				if a.intersects(b):
					bad.append("%s x %s" % [ids[i], ids[j]])
		ok(bad.is_empty(), "L1 %dx%d (canvas %dx900): %d regions, no two overlap" % [win.x, win.y, int(c.x), ids.size()], bad)
		var safe := Metrics.safe_rect(c)
		var out: Array = []
		for id: StringName in ids:
			if not safe.encloses(regs[id]):
				out.append(id)
		ok(out.is_empty(), "L1 %dx%d: every region inside the 32 du safe rect" % [win.x, win.y], out)
		var help_r: Rect2 = regs[Layout.HELP]
		var cross := c * 0.5
		ok(not help_r.grow(12.0).has_point(cross), "L1 %dx%d: the help region keeps clear of the crosshair" % [win.x, win.y], help_r)
		# L7: the talk panel's modal region
		var dlg := Layout.region(Layout.DIALOGUE, c)
		var dlg_hits: Array = []
		for keep: StringName in [Layout.VITALS, Layout.WEAPONS, Layout.SPELL, Layout.COMPASS]:
			if dlg.intersects(regs[keep]):
				dlg_hits.append(keep)
		ok(safe.encloses(dlg) and dlg.size.x >= 1000.0 and dlg.size.y >= 300.0 and dlg_hits.is_empty(),
			"L7 %dx%d: dialogue region %s inside the safe rect, clear of vitals/weapons/spell/compass" % [win.x, win.y, dlg],
			dlg_hits)

	# L2, L3, L5 in a viewport of each canvas size
	for win: Vector2i in [Vector2i(1920, 1080), Vector2i(2000, 840), Vector2i(2560, 1080)]:
		var c := canvas_for(win)
		var host := SubViewport.new()
		host.size = Vector2i(int(c.x), int(c.y))
		host.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(host)
		var layer := CanvasLayer.new()
		host.add_child(layer)
		for scene_id: StringName in [&"inn", &"valley"]:
			var help = HelpT.new()
			layer.add_child(help)
			help.bind_scene(scene_id, null, 0)
			help.toggle()
			var first: int = help.row_count()
			help.toggle()
			ok(first <= 6 and first >= 4 and help.row_count() > first and help.visible, "L2 %s help: the first evening's keys (%d), then all (%d)" % [scene_id, first, help.row_count()])
			await _frames(2)
			help.layout_in(c)
			await _frames(2)
			var reg := Layout.region(Layout.HELP, c)
			var need: Vector2 = help.get_combined_minimum_size()
			var r: Rect2 = help.get_global_rect()
			ok(need.y <= reg.size.y + 0.5 and need.x <= reg.size.x + 0.5 and reg.grow(0.5).encloses(r),
				"L2 %dx%d %s help fits its region (%d rows; needs %.0fx%.0f, region %.0fx%.0f)" % [win.x, win.y, scene_id,
					help.row_count(), need.x, need.y, reg.size.x, reg.size.y], r)
			var clipped: Array = []
			for lbl: Node in help.find_children("*", "Label", true, false):
				var l := lbl as Label
				var lr := l.get_global_rect()
				var want_w: float = l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size(&"font_size")).x
				if want_w > lr.size.x + 1.0 or not r.grow(0.5).encloses(lr):
					clipped.append("%s (%.0f > %.0f)" % [l.text, want_w, lr.size.x])
			ok(clipped.is_empty(), "L2 %dx%d %s help: every row's words drawn whole" % [win.x, win.y, scene_id], clipped)
			help.set_blocked(true)
			ok(not help.visible and help.is_wanted(), "L5 %s help steps aside while blocked, the wish kept" % scene_id)
			help.set_blocked(false)
			ok(help.visible, "L5 %s help returns when unblocked" % scene_id)
			ok(not help.toggle() and not help.visible, "L5 %s help: the third press puts it away" % scene_id)
			help.queue_free()
		# onboarding card
		var ov = OnboardingT.new()
		ov.viewport_h_override = 0
		layer.add_child(ov)
		ov.set_anchors_preset(Control.PRESET_FULL_RECT)
		ov.bind_slot(0)
		ov.reset_slot(0)
		await _frames(3)
		ov.call(&"_layout")
		await _frames(2)
		var card: Control = ov.get("_card")
		var oreg := Layout.region(Layout.ONBOARDING, c)
		ok(card != null and oreg.grow(0.5).encloses(card.get_global_rect()),
			"L3 %dx%d onboarding card inside its region" % [win.x, win.y], [card.get_global_rect() if card != null else null, oreg])
		# The orientation questline's first card (prod-quest): the longest body, a two-line hint and two choices.
		ov.set_quest_beat(0, {"is_quest": true, "eyebrow": "First evening · Belorgard", "title": "The Road In",
			"step_index": 0, "step_count": 8, "next_label": "Show me the valley", "dismiss_label": "I know these roads",
			"body": "You come to Belorgard as the light goes amber, a stranger with the road still on your boots. Smoke from a dozen chimneys, a lamp lit over the tavern door, and somewhere a dog with firm opinions about newcomers. Would you be shown the valley, or do you know these roads already?",
			"hint_resolved": "◆ Walk to the Sunken Flagon to begin. The same choice waits in your journal (J)."})
		await _frames(3)
		ov.call(&"_layout")
		await _frames(3)
		var qr: Rect2 = card.get_global_rect()
		var qneed: Vector2 = card.get_combined_minimum_size()
		var qcut: Array = []
		for lbl_n: Node in card.find_children("*", "Label", true, false):
			var ql := lbl_n as Label
			if ql.is_visible_in_tree() and not qr.grow(0.5).encloses(ql.get_global_rect()):
				qcut.append(ql.text.left(24))
		for btn_n: Node in card.find_children("*", "Button", true, false):
			var qb := btn_n as Button
			if qb.is_visible_in_tree() and not qr.grow(0.5).encloses(qb.get_global_rect()):
				qcut.append(qb.text)
		ok(oreg.grow(0.5).encloses(qr) and qneed.y <= oreg.size.y + 0.5 and qcut.is_empty(),
			"L3 %dx%d the orientation card (longest body, hint, two choices) whole in its region (needs %.0fx%.0f, region %.0fx%.0f)" % [
				win.x, win.y, qneed.x, qneed.y, oreg.size.x, oreg.size.y], [qr, qcut])
		ov.queue_free()
		# toasts
		var tb = ToastT.new()
		layer.add_child(tb)
		tb.set_anchors_preset(Control.PRESET_FULL_RECT)
		var feed := NoticeFeed.new(true)
		feed.register_slot(0)
		tb.bind_feed(feed, 0)
		feed.push_deed(0, "Arson", {"is_actor": true, "witnessed": true, "caught": true, "settlement_id": 1, "player_settlement_id": 1,
			"in_settlement": true, "tick": 10, "now_ms": 1000, "player_caused": true})
		feed.push_deed(0, "Theft", {"is_actor": true, "witnessed": true, "caught": true, "settlement_id": 1, "player_settlement_id": 1,
			"in_settlement": true, "tick": 11, "now_ms": 1100, "player_caused": true})
		tb.poll(1200)
		await _frames(3)
		tb.call(&"_snap_layout")
		var stack: Control = tb.get_node_or_null("ToastStack")
		var treg := Layout.region(Layout.TOASTS, c)
		var n_toasts: int = tb.visible_toast_count()
		ok(stack != null and n_toasts >= 1 and treg.grow(0.5).encloses(Rect2(stack.global_position, stack.size)),
			"L3 %dx%d %d toasts inside their region" % [win.x, win.y, n_toasts], [stack.get_global_rect() if stack != null else null, treg])
		tb.queue_free()
		host.queue_free()
		await _frames(2)

	# L4: per-scene lists from the input map
	var inn_rows := HelpT.entries_for(&"inn")
	var valley_rows := HelpT.entries_for(&"valley")
	var missing: Array = []
	for row: Array in inn_rows + valley_rows:
		for a: Variant in row[0]:
			if not InputMap.has_action(StringName(a)):
				missing.append(a)
	ok(missing.is_empty(), "L4 every help row names a real input action", missing)
	var inn_actions := _actions(inn_rows)
	var valley_actions := _actions(valley_rows)
	ok(not inn_actions.has(&"weapon_slot_1") and not inn_actions.has(&"lock_on") and inn_actions.has(&"steal") and inn_actions.has(&"rest_wait"),
		"L4 the inn list: purse and rest, no valley weapon slots or lock-on", inn_actions)
	# (cloud X stealth: the steal key works in the walked valley too now, so its list names it)
	ok(valley_actions.has(&"steal") and not valley_actions.has(&"sit") and valley_actions.has(&"weapon_slot_1"),
		"L4 the valley list: weapon slots and the purse, no inn-only sit", valley_actions)
	var f1 := KeyCapT.action_caps(&"toggle_help")
	ok(f1.size() == 1 and f1[0] == "F1", "L4 the help names its own key from the map (F1)", f1)
	var touch := KeyCapT.action_caps(&"cast_bolt")
	var expect := ""
	for ev: InputEvent in InputMap.action_get_events(&"cast_bolt"):
		if ev is InputEventKey:
			var k := ev as InputEventKey
			var txt := OS.get_keycode_string(k.physical_keycode if int(k.physical_keycode) != 0 else k.keycode)
			expect = String(KeyCapT.KEYCAP_WORDS.get(txt, txt))
			break
	ok(touch.size() == 1 and touch[0] == expect and expect != "", "L4 the cast key shows the key the map holds (%s)" % expect, touch)
	var mouse := KeyCapT.action_caps(&"attack")
	ok(mouse.size() == 1 and mouse[0] == "@mouse_left", "L4 a mouse button is drawn as a mouse, not a code name", mouse)
	var pad := KeyCapT.action_caps(&"interact", true)
	ok(pad.size() == 1 and pad[0] == "X", "L4 with a gamepad the prompt names the pad button (interact = X)", pad)

	# L6: negative control - the audit must see a planted overlap and a stray
	var c2 := Vector2(1600, 900)
	var host2 := SubViewport.new()
	host2.size = Vector2i(1600, 900)
	host2.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(host2)
	var a := Panel.new()
	host2.add_child(a)
	Layout.place(a, Layout.ONBOARDING, c2)
	a.custom_minimum_size = Vector2(200, 100)
	Layout.place(a, Layout.ONBOARDING, c2)
	var b := Panel.new()
	host2.add_child(b)
	Layout.tag(b, Layout.HELP)
	b.position = a.position + Vector2(20, 20)
	b.size = Vector2(120, 60)
	await _frames(2)
	var au: Dictionary = Layout.audit_canvas(host2, c2)
	ok(int(au.overlaps) >= 1 and int(au.outside) >= 1, "L6 negative control: the audit reports the planted overlap and stray",
		[au.overlaps, au.outside])
	b.position = Layout.region(Layout.HELP, c2).position
	await _frames(1)
	var au2: Dictionary = Layout.audit_canvas(host2, c2)
	ok(int(au2.overlaps) == 0 and int(au2.outside) == 0, "L6 the same two pieces in their own regions audit clean", au2.pairs)
	# L8: barks never over a HUD card
	var card := Panel.new()
	host2.add_child(card)
	Layout.place(card, Layout.STORY_CARD, c2)
	card.size = Vector2(300, 120)
	Layout.deepen(card)
	await _frames(1)
	var cr := card.get_global_rect()
	var over := Layout.covers_card(Rect2(cr.position + Vector2(40, 20), Vector2(200, 40)))
	var clear := Layout.covers_card(Rect2(c2 * 0.5, Vector2(200, 40)))
	card.visible = false
	var hidden_over := Layout.covers_card(Rect2(cr.position + Vector2(40, 20), Vector2(200, 40)))
	ok(over and not clear and not hidden_over, "L8 a bark box over a visible HUD card is caught; clear or hidden card is not",
		[over, clear, hidden_over])
	host2.queue_free()
	await _frames(2)

	# L9: target poise and the low-stamina pulse (ValleyHUD, real build, 1600x900 root)
	var vh: CanvasLayer = (load("res://scenes/valley/valley_hud.gd") as GDScript).new()
	root.add_child(vh)
	await _frames(2)
	vh.call("set_lock_target", true, "Cleaver", 0.6, 0.3, "Locked")
	await _frames(3)
	var tp: Control = vh.get("_target_panel")
	var creg := Layout.region(Layout.COMPASS, Metrics.canvas_size(root))
	var tr: Rect2 = tp.get_global_rect()
	ok(tp.visible and absf(float(vh.call("target_poise")) - 0.3) < 0.01 and creg.grow(0.5).encloses(tr),
		"L9 locked target bar shows poise 0.3 inside the compass region", [tr, creg, vh.call("target_poise")])
	vh.call("set_lock_target", true, "Cleaver", 0.55, -1.0, "Staggered")
	var kept := absf(float(vh.call("target_poise")) - 0.3) < 0.01
	vh.call("set_lock_target", true, "Skirmisher", 1.0, -1.0, "Locked")
	ok(kept and float(vh.call("target_poise")) < 0.0, "L9 a word-only update keeps the poise; a new target clears it",
		[kept, vh.call("target_poise")])
	vh.call("set_vitals", 1.0, 0.15, 1.0)
	await _frames(2)
	var low := bool(vh.call("is_stamina_low"))
	vh.call("set_vitals", 1.0, 0.8, 1.0)
	await _frames(2)
	ok(low and not bool(vh.call("is_stamina_low")), "L9 stamina at 15% breathes; at 80% it does not", low)
	vh.call("refuse_stamina")
	vh.call("tick_hud_effects", 0.05)
	var vig_on := bool(vh.call("is_stamina_vignette_on"))
	vh.call("tick_hud_effects", 1.0)
	var vig_gone := not bool(vh.call("is_stamina_vignette_on"))
	vh.set("steady_cues", true)
	vh.call("refuse_stamina")
	vh.call("tick_hud_effects", 0.05)
	var vig_steady_off := not bool(vh.call("is_stamina_vignette_on"))
	vh.set("steady_cues", false)
	ok(vig_on and vig_gone and vig_steady_off, "L9 a refused action shades the screen edges briefly; never under reduced motion",
		[vig_on, vig_gone, vig_steady_off])
	vh.queue_free()
	await _frames(2)

	# L10: the valley spell bar in the spell slot, at every canvas and at both ends of the HUD text scale
	for win: Vector2i in WINDOWS:
		var c3 := canvas_for(win)
		var host3 := SubViewport.new()
		host3.size = Vector2i(int(c3.x), int(c3.y))
		host3.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(host3)
		for ts: float in [Metrics.hud_text_scale(0.0), Metrics.hud_text_scale(9.0)]:
			var sh := ValleySpellHud.new()
			host3.add_child(sh)
			sh.set_text_scale(ts)
			await _frames(2)
			sh.relayout()
			await _frames(1)
			var sreg := Layout.region(Layout.SPELL, c3)
			var sr := sh.get_global_rect()
			var need3 := sh.get_combined_minimum_size()
			ok(need3.x <= sreg.size.x + 0.5 and need3.y <= sreg.size.y + 0.5 and sreg.grow(0.5).encloses(sr),
				"L10 %dx%d text x%.2f: spell bar whole in its slot (needs %.0fx%.0f, slot %.0fx%.0f)" % [win.x, win.y, ts,
					need3.x, need3.y, sreg.size.x, sreg.size.y], sr)
			var cut: Array = []
			for l: Label in sh.labels():
				var lw: float = l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size(&"font_size")).x
				if lw > l.size.x + 1.0 or not sr.grow(0.5).encloses(l.get_global_rect()):
					cut.append(l.text)
			for cap: Node in sh.find_children("Cap_*", "", true, false):
				if not sr.grow(0.5).encloses((cap as Control).get_global_rect()) or String(cap.get("key")) == "":
					cut.append(cap.name)
			ok(cut.is_empty(), "L10 %dx%d text x%.2f: every spell name, word and key cap drawn whole" % [win.x, win.y, ts], cut)
			var clash: Array = []
			for other: StringName in [Layout.WEAPONS, Layout.HELP, Layout.VITALS, Layout.TOASTS, Layout.PROMPT]:
				if sr.intersects(Layout.region(other, c3)):
					clash.append(other)
			ok(clash.is_empty(), "L10 %dx%d text x%.2f: clear of weapons, help, vitals, toasts, prompt" % [win.x, win.y, ts], clash)
			sh.queue_free()
			await _frames(1)
		host3.queue_free()
		await _frames(1)
	var vh2: CanvasLayer = (load("res://scenes/valley/valley_hud.gd") as GDScript).new()
	root.add_child(vh2)
	var sh2 := ValleySpellHud.new()
	var sh_layer := CanvasLayer.new()
	root.add_child(sh_layer)
	sh_layer.add_child(sh2)
	await _frames(3)
	sh2.relayout()
	await _frames(2)
	var au3: Dictionary = Layout.audit_canvas(root, Metrics.canvas_size(root))
	ok(int(au3.overlaps) == 0 and int(au3.outside) == 0 and (au3.showing as Array).has(Layout.SPELL) and (au3.showing as Array).has(Layout.WEAPONS),
		"L10 beside the real ValleyHUD the spell bar audits clean (%d tagged pieces)" % int(au3.items), [au3.pairs, au3.strays])
	vh2.queue_free()
	sh_layer.queue_free()
	await _frames(2)

	await _compass_checks()
	print("test_hud_layout: %d checks, %d failed" % [checks, fails])
	quit(fails)


func _actions(rows: Array) -> Array:
	var out: Array = []
	for row: Array in rows:
		for a: Variant in row[0]:
			out.append(StringName(a))
	return out


## What ValleyHUD reads from its parent: the actor, the controller and the world's landmarks.
class _CompassHost extends Control:
	var player_actor: Node3D = null
	var player_ctrl: Object = null
	var world: Object = null


class _CompassActor extends Node3D:
	var yielded := false          # what the HUD's lasting line asks of whoever plays (settled_line.gd), as is_down()
	var sitting := &""
	var face_yaw := 0.0

	func is_down() -> bool:
		return false


class _CompassCtrl extends RefCounted:
	var cam_yaw := 0.0


class _CompassWorld extends RefCounted:
	var anchors := {"tavern_door": Vector3.ZERO}
	func world_pos(v: Variant) -> Vector3:
		return v as Vector3


func _compass_checks() -> void:
	var host := _CompassHost.new()
	var actor := _CompassActor.new()
	host.add_child(actor)
	var hud: CanvasLayer = (load("res://scenes/valley/valley_hud.gd") as GDScript).new()
	host.add_child(hud)
	root.add_child(host)
	await process_frame
	hud.set_process(false)
	host.player_actor = actor
	host.world = _CompassWorld.new()
	var ribbon: Control = hud.get("_compass_ribbon")
	var dirs := {"north": [Vector3(0, 0, -1), 0.0], "east": [Vector3(1, 0, 0), 90.0], "south": [Vector3(0, 0, 1), 180.0], "west": [Vector3(-1, 0, 0), 270.0]}
	for with_cam: bool in [true, false]:
		for k: String in dirs:
			var d: Vector3 = dirs[k][0]
			actor.face_yaw = atan2(d.x, d.z) if not with_cam else 1.0
			var ctrl := _CompassCtrl.new()
			ctrl.cam_yaw = atan2(-d.x, -d.z)
			host.player_ctrl = ctrl if with_cam else null
			(host.world as _CompassWorld).anchors["tavern_door"] = d * 50.0
			hud.call("_sync_compass_and_prompt_from_parent")
			var deg: float = ribbon.call("compass_degrees", float(ribbon.get("heading_rad")))
			var marks: Array = ribbon.get("landmarks")
			var mark := rad_to_deg(float((marks[0] as Dictionary)["bearing"])) if marks.size() == 1 else 999.0
			ok(absf(wrapf(deg - float(dirs[k][1]), -180.0, 180.0)) < 0.01, "L11 looking %s reads %s (%s)" % [k, k, "camera" if with_cam else "body"], deg)
			ok(absf(wrapf(mark - deg, -180.0, 180.0)) < 0.01, "L11 a landmark dead ahead to the %s sits on the notch" % k, mark)
	root.remove_child(host)
	host.free()
