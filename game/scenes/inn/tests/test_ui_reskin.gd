extends SceneTree
## Step 0c UI Reskin & NoticeToastBar automated verification + Forward+ screenshot capture.
##
## Headless run (default):
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_ui_reskin.gd
## Forward+ visual capture (1600x900):
##   godot --fixed-fps 30 --resolution 1600x900 --path game --script res://scenes/inn/tests/test_ui_reskin.gd -- --capture
## Exit code = number of failed checks (0 = PASS).

const SCENE := "res://scenes/inn/inn_evening.tscn"
const SkinLib := preload("res://ui/ui_skin.gd")
const DialoguePanelT := preload("res://dialogue/ui/dialogue_panel.gd")
const PauseMenuT := preload("res://scenes/inn/pause_menu.gd")
const NoticeBarT := preload("res://ui/notice_toast_bar.gd")
const RESULTS_DIR := "res://scenes/inn/tests/results"

var fails := 0
var checks := 0


func _initialize() -> void:
	_go.call_deferred()


func ok(cond: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not cond:
		fails += 1
	var suffix := (" " + str(detail)) if str(detail) != "" else ""
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", what, suffix])


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func render_frames(n: int) -> void:
	for i in n:
		await process_frame


func _all_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _all_upright(ch):
			return false
	return true


func _go() -> void:
	AudioServer.set_bus_mute(0, true)
	var args := OS.get_cmdline_user_args()
	var do_capture := "--capture" in args
	if do_capture:
		await _run_visual_captures()
		print("UI RESKIN CAPTURE %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
		quit(fails)
		return

	await _test_dialogue_panel_skins_and_rules()
	await _test_pause_menu_standalone()
	await _test_notice_toast_bar_isolation_and_digest()
	await _test_live_inn_integration()
	print("UI RESKIN SUITE %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


# ------------------------------------------------------------------ 1. DialoguePanel skins & hard rules

func _test_dialogue_panel_skins_and_rules() -> void:
	print("== 1. DialoguePanel dynamic culture skinning, dark override & hard rules")
	var panel: DialoguePanel = DialoguePanelT.new()
	panel.player_id = 101
	root.add_child(panel)
	await process_frame

	var cases: Array = [
		{
			"label": "hearthfolk (Marta in inn)",
			"resp": {"npc": 1, "player": 101, "speaker": "Marta Quillfeather", "speaker_culture": "hearthfolk", "place_culture": "hearthfolk",
				"lines": [{"who": 1, "text": "Come in, mind the cat. *wipes a tankard*", "kind": "greet"}],
				"menu": [{"id": "topic:rumours", "label": "Rumours?"}, {"id": "farewell", "label": "Farewell"}]},
			"expect_skin": "hearthfolk",
			"expect_rot": false,
		},
		{
			"label": "imperial speaker in hearthfolk inn (speaker wins)",
			"resp": {"npc": 2, "player": 101, "speaker": "Legate Cassia", "speaker_culture": "imperial", "place_culture": "hearthfolk",
				"lines": [{"who": 2, "text": "All roads lead home, if you paid the toll.", "kind": "greet"}],
				"menu": [{"id": "topic:prices", "label": "Prices"}, {"id": "farewell", "label": "Farewell"}]},
			"expect_skin": "imperial",
			"expect_rot": false,
		},
		{
			"label": "fjordfolk speaker in imperial forum (speaker wins)",
			"resp": {"npc": 3, "player": 101, "speaker": "Helga Grimdotter", "speaker_culture": "fjordfolk", "place_culture": "imperial",
				"lines": [{"who": 3, "text": "Hail, stranger. Ale first, questions after.", "kind": "greet"}],
				"menu": [{"id": "topic:work", "label": "Work"}, {"id": "farewell", "label": "Farewell"}]},
			"expect_skin": "fjordfolk",
			"expect_rot": false,
		},
		{
			"label": "goblin_warren scavenged corners (upright text)",
			"resp": {"npc": 4, "player": 101, "speaker": "Skwee Cheesestabber", "speaker_culture": "goblin_warren",
				"lines": [{"who": 4, "text": "If it's shiny, it's mine.", "kind": "greet"}],
				"menu": [{"id": "topic:rumours", "label": "Shinies?"}, {"id": "farewell", "label": "Leave"}]},
			"expect_skin": "goblin_warren",
			"expect_rot": false,
		},
		{
			"label": "dark place override over hearthfolk speaker",
			"resp": {"npc": 5, "player": 101, "speaker": "Marta Quillfeather", "speaker_culture": "hearthfolk", "is_dark_place": true,
				"lines": [{"who": 5, "text": "Keep your voice down near the gibbet.", "kind": "greet"}],
				"menu": [{"id": "farewell", "label": "Leave"}]},
			"expect_skin": "dark",
			"expect_rot": false,
		},
		{
			"label": "dark rot-site override swaps ground to rot_ground",
			"resp": {"npc": 6, "player": 101, "speaker": "Marta Quillfeather", "speaker_culture": "hearthfolk", "is_dark_place": true, "rot_site": true,
				"lines": [{"who": 6, "text": "The blight clings to the stone.", "kind": "greet"}],
				"menu": [{"id": "farewell", "label": "Leave"}]},
			"expect_skin": "dark",
			"expect_rot": true,
		},
		{
			"label": "omitted speaker_culture falls back to place_culture",
			"resp": {"npc": 7, "player": 101, "speaker": "Well-keeper", "place_culture": "wellfolk",
				"lines": [{"who": 7, "text": "Drink while the cistern is sweet.", "kind": "greet"}],
				"menu": [{"id": "farewell", "label": "Farewell"}]},
			"expect_skin": "wellfolk",
			"expect_rot": false,
		},
		{
			"label": "omitted speaker_culture & place_culture falls back to hearthfolk inn default",
			"resp": {"npc": 8, "player": 101, "speaker": "Marta Quillfeather",
				"lines": [{"who": 8, "text": "Evening, stranger.", "kind": "greet"}],
				"menu": [{"id": "farewell", "label": "Farewell"}]},
			"expect_skin": "hearthfolk",
			"expect_rot": false,
		},
		{
			"label": "unknown speaker_culture safely falls back to neutral",
			"resp": {"npc": 9, "player": 101, "speaker": "Nameless Nomad", "speaker_culture": "unknown_outer_clan",
				"lines": [{"who": 9, "text": "Far from any map.", "kind": "greet"}],
				"menu": [{"id": "farewell", "label": "Farewell"}]},
			"expect_skin": "neutral",
			"expect_rot": false,
		},
	]

	for c: Dictionary in cases:
		panel.show_response(c["resp"])
		await process_frame
		var th: Theme = panel.active_theme
		var sb: StyleBox = th.get_stylebox("panel", "PanelContainer") if th != null else null
		var sbt: StyleBoxTexture = sb as StyleBoxTexture
		var margin_ok: bool = sbt != null and sbt.content_margin_left >= 26.0 and sbt.content_margin_right >= 26.0 and sbt.content_margin_top >= 26.0 and sbt.content_margin_bottom >= 26.0
		var contrast: float = float(th.get_meta("body_contrast", 0.0)) if th != null else 0.0
		var source_ok: bool = th != null and String(th.get_meta("source", "")) == "data_json"
		var rot_ok: bool = th != null and bool(th.get_meta("rot_ground_active", false)) == bool(c["expect_rot"])
		var upright_ok: bool = _all_upright(panel._root)
		ok(
			panel.active_skin_id == String(c["expect_skin"]) and source_ok and rot_ok and margin_ok and contrast >= 4.5 and upright_ok,
			"DialoguePanel %s" % String(c["label"]),
			"skin=%s src=%s rot=%s margin=%.0f cr=%.2f upright=%s" % [
				panel.active_skin_id,
				String(th.get_meta("source", "")) if th != null else "null",
				str(th.get_meta("rot_ground_active", false)) if th != null else "?",
				sbt.content_margin_left if sbt != null else -1.0,
				contrast,
				str(upright_ok),
			]
		)

	# Verify per-player filtering & choice_selected signal / keyboard shortcut preservation
	var picked: Array = []
	panel.choice_selected.connect(func(n: int, ch: String) -> void: picked.append([n, ch]))
	panel.show_response({
		"npc": 42, "player": 101, "speaker": "Marta Quillfeather", "speaker_culture": "hearthfolk",
		"lines": [{"who": 42, "text": "What will it be?", "kind": "greet"}],
		"menu": [{"id": "topic:rumours", "label": "Rumours?"}, {"id": "farewell", "label": "Farewell"}],
	})
	# Response addressed to another player_id must be ignored!
	panel.show_response({
		"npc": 99, "player": 999, "speaker": "Wrong Player Speaker", "speaker_culture": "imperial",
		"lines": [{"who": 99, "text": "Should not appear.", "kind": "greet"}],
		"menu": [],
	})
	ok(panel.npc == 42 and panel.active_skin_id == "hearthfolk", "DialoguePanel ignores responses addressed to other player_id")

	var k1 := InputEventKey.new()
	k1.keycode = KEY_1
	k1.pressed = true
	panel._unhandled_input(k1)
	var kesc := InputEventKey.new()
	kesc.keycode = KEY_ESCAPE
	kesc.pressed = true
	panel._unhandled_input(kesc)
	ok(picked.size() == 2 and picked[0] == [42, "topic:rumours"] and picked[1] == [42, "farewell"],
		"DialoguePanel preserves 1..9 & Esc keyboard shortcuts", picked)

	panel.close()
	ok(not panel.visible and panel.npc == 0, "DialoguePanel.close() hides and resets npc")
	panel.queue_free()
	await process_frame


# ------------------------------------------------------------------ 2. PauseMenu standalone checks

func _test_pause_menu_standalone() -> void:
	print("== 2. PauseMenu Neutral UiSkin & pref controls")
	var pm: CanvasLayer = PauseMenuT.new()
	root.add_child(pm)
	await process_frame

	var th: Theme = pm.active_theme
	var sb: StyleBoxTexture = th.get_stylebox("panel", "PanelContainer") as StyleBoxTexture if th != null else null
	ok(
		pm.active_skin_id == "neutral" and th != null and String(th.get_meta("source", "")) == "data_json",
		"PauseMenu uses live data_json 'neutral' UiSkin theme",
		"skin=%s src=%s" % [pm.active_skin_id, String(th.get_meta("source", "")) if th != null else "null"]
	)
	ok(
		sb != null and sb.content_margin_left >= 26.0 and float(th.get_meta("body_contrast", 0.0)) >= 4.5 and _all_upright(pm._root),
		"PauseMenu obeys margin >= 26 px, WCAG >= 4.5:1, and upright text",
		"margin=%.0f cr=%.2f" % [sb.content_margin_left if sb != null else -1.0, float(th.get_meta("body_contrast", 0.0)) if th != null else 0.0]
	)
	ok(
		pm._style is OptionButton and pm._style.item_count == 2
		and pm._camera is OptionButton and pm._camera.item_count == 2
		and pm._gore is OptionButton and pm._gore.item_count == 3
		and pm._sens is HSlider and pm._resume_btn is Button and pm._rest_btn is Button and pm._quit_btn is Button,
		"PauseMenu preserves all pref controls (combat.style, camera, gore, mouse sensitivity) and action buttons"
	)
	pm.queue_free()
	await process_frame


# ------------------------------------------------------------------ 3. NoticeToastBar per-slot isolation, cap, merge, digest & suppression

func _test_notice_toast_bar_isolation_and_digest() -> void:
	print("== 3. NoticeToastBar per-slot isolation, stack cap, merge, arrival digest & suppression")
	var feed := NoticeFeed.new(true)
	feed.register_slot(0)
	feed.register_slot(1)

	var bar0: NoticeToastBar = NoticeBarT.new()
	var bar1: NoticeToastBar = NoticeBarT.new()
	bar0.auto_poll = false
	bar1.auto_poll = false
	root.add_child(bar0)
	root.add_child(bar1)
	await process_frame

	bar0.bind_feed(feed, 0)
	bar1.bind_feed(feed, 1)

	ok(
		bar0.active_skin_id == "neutral" and bar0.active_theme != null and String(bar0.active_theme.get_meta("source", "")) == "data_json",
		"NoticeToastBar defaults to live data_json 'neutral' UiSkin"
	)
	ok(
		bar0.mouse_filter == Control.MOUSE_FILTER_IGNORE and bar0.focus_mode == Control.FOCUS_NONE,
		"NoticeToastBar never steals focus or blocks mouse input"
	)

	# Slot 0 gets a witnessed Arson deed -> bar0 displays it, bar1 remains completely isolated (0 toasts)!
	var r0: Dictionary = feed.push_deed(0, "Arson", {"is_actor": true, "witnessed": true, "settlement_id": 10, "now_ms": 5000, "player_caused": true})
	bar0.poll(5000)
	bar1.poll(5000)
	ok(
		String(r0.get("routed", "")) == "now" and bar0.visible_toast_count() == 1 and bar1.visible_toast_count() == 0,
		"NoticeToastBar enforces strict slot 0 vs slot 1 isolation",
		"slot0=%d slot1=%d" % [bar0.visible_toast_count(), bar1.visible_toast_count()]
	)

	# Duplicate merge on slot 0 within 10s updates existing card count to x2 without duplicating card
	var r0_dup: Dictionary = feed.push_deed(0, "Arson", {"is_actor": true, "witnessed": true, "settlement_id": 10, "now_ms": 6500, "player_caused": true})
	bar0.poll(6500)
	var first_rec: Dictionary = bar0._active_toasts[0] if not bar0._active_toasts.is_empty() else {}
	var count_lbl: Label = first_rec.get("count_lbl", null)
	ok(
		String(r0_dup.get("routed", "")) == "now_merged" and bar0.visible_toast_count() == 1 and count_lbl != null and count_lbl.text == "×2",
		"NoticeToastBar merges repeated toasts cleanly with ×2 badge",
		"count_badge='%s'" % (count_lbl.text if count_lbl != null else "null")
	)

	# Slot 1 gets its own deed -> bar1 shows 1, bar0 unaffected
	feed.push_deed(1, "Theft", {"is_actor": true, "witnessed": true, "settlement_id": 10, "now_ms": 5000, "player_caused": true})
	bar0.poll(5000)
	bar1.poll(5000)
	ok(
		bar0.visible_toast_count() == 1 and bar1.visible_toast_count() == 1 and bar0.active_toast_texts()[0] != bar1.active_toast_texts()[0],
		"NoticeToastBar slot 1 displays only its own slot's toast",
		"slot0='%s' slot1='%s'" % [bar0.active_toast_texts()[0], bar1.active_toast_texts()[0]]
	)

	# Visible stack cap: push 3 more distinct spaced `now` notices to slot 0 -> capped at max_visible_toasts (2)
	bar0.max_visible_toasts = 2
	feed.push_deed(0, "Theft", {"is_actor": true, "witnessed": true, "settlement_id": 10, "now_ms": 12000, "player_caused": true})
	feed.push_deed(0, "Assault", {"is_actor": true, "witnessed": true, "settlement_id": 10, "now_ms": 18000, "player_caused": true})
	feed.push_deed(0, "Bribe", {"is_actor": true, "witnessed": true, "settlement_id": 10, "now_ms": 24000, "player_caused": true})
	bar0.poll(24000)
	ok(bar0.visible_toast_count() == 2, "NoticeToastBar enforces max_visible_toasts cap (2)", "got=%d" % bar0.visible_toast_count())

	# Dark variant override
	bar0.set_dark_override(true, true)
	ok(
		bar0.active_skin_id == "dark" and bool(bar0.active_theme.get_meta("rot_ground_active", false)),
		"NoticeToastBar supports dark + rot_ground override"
	)
	bar0.set_dark_override(false)
	ok(bar0.active_skin_id == "neutral", "NoticeToastBar restores neutral skin after dark override")

	# Suppression (hides cleanly when dialogue/pause is open)
	bar0.set_suppressed(true)
	ok(not bar0.visible and bar0.visible_toast_count() == 0, "NoticeToastBar hides cleanly when suppressed")
	bar0.set_suppressed(false)
	ok(bar0.visible and bar0.visible_toast_count() == 2, "NoticeToastBar restores cleanly when unsuppressed")

	# Auto-fade expires active toasts cleanly
	bar0.step(bar0.toast_duration_s + 0.5)
	ok(bar0.visible_toast_count() == 0 and not bar0.visible, "NoticeToastBar auto-fades expired toasts cleanly")

	# Arrival digest banner: queue 7 next_visit items -> capped at 5 lines, destination culture skin, player_caused last
	for i in 7:
		feed.push_event(0, "Famine", {
			"settlement_id": 77,
			"event_id": 1000 + i,
			"tick": 100 + i * 10,
			"importance": 0.2 + float(i) * 0.1,
			"player_caused": (i == 6),
			"text": "Digest item #%d" % (i + 1),
		})
	var drained: Array[Dictionary] = bar0.drain_arrival_digest(77, "Pons Durum", "imperial")
	ok(
		drained.size() == 5 and bar0.visible_digest_line_count() == 5 and bar0.digest_skin_id == "imperial" and bar0._digest_lines[-1].begins_with("◆ [Your Deed]"),
		"NoticeToastBar renders Arrival Digest capped at 5 lines in destination culture skin with player_caused last",
		"lines=%d skin=%s last='%s'" % [bar0.visible_digest_line_count(), bar0.digest_skin_id, bar0._digest_lines[-1] if not bar0._digest_lines.is_empty() else ""]
	)

	bar0.queue_free()
	bar1.queue_free()
	await process_frame


# ------------------------------------------------------------------ 4. Live Inn integration (HUD + NoticeToastBar + Dialogue + Pause)

func _test_live_inn_integration() -> void:
	print("== 4. Live inn_evening.tscn integration (HUD + NoticeToastBar + Marta Dialogue + Pause)")
	var sc: Node = load(SCENE).instantiate()
	root.add_child(sc)
	await frames(25)

	var hud = sc.hud
	var panel: DialoguePanel = sc.panel
	var menu = sc.menu
	var b = sc.bubble
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]
	var a: RigActor = sc.pc.actor

	ok(
		hud.active_skin_id == "neutral" and hud.active_theme != null and String(hud.active_theme.get_meta("source", "")) == "data_json",
		"Live InnHUD uses data_json 'neutral' UiSkin"
	)
	ok(
		hud.notice_bar != null and hud.notice_feed != null and hud.notice_bar.player_slot == sc.local_slot,
		"Live InnHUD mounts NoticeToastBar bound to local player slot (%d)" % sc.local_slot
	)

	# Push a live toast into HUD's NoticeFeed and verify it appears cleanly during gameplay
	hud.notice_feed.push_deed(sc.local_slot, "Arson", {
		"is_actor": true, "witnessed": true, "settlement_id": int(b.store.settlement_id), "now_ms": 5000, "player_caused": true
	})
	hud.notice_bar.poll(5000)
	await process_frame
	ok(hud.notice_bar.visible and hud.notice_bar.visible_toast_count() == 1, "Live HUD NoticeToastBar displays active toast in gameplay")

	# Face Marta and open dialogue -> Hearthfolk skin active, HUD prompt/crosshair/NoticeToastBar suppressed!
	a.global_position = marta.global_position + Vector3(-2.0, 0.1, -0.2)
	a.velocity = Vector3.ZERO
	b.teleported(a)
	await frames(4)
	var to_m := marta.global_position + Vector3(0, 1.3, 0) - (a.global_position + Vector3(0, 1.55, 0))
	sc.pc.cam_yaw = atan2(-to_m.x, -to_m.z)
	sc.pc.cam_pitch = atan2(to_m.y, Vector2(to_m.x, to_m.z).length())
	await frames(4)
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
	await frames(6)
	await process_frame
	ok(
		panel.visible and panel.active_skin_id == "hearthfolk" and String(panel.active_theme.get_meta("source", "")) == "data_json",
		"Live Marta dialogue renders in data_json 'hearthfolk' vellum skin"
	)
	ok(
		not hud.notice_bar.visible and not hud._prompt.visible and not hud._cross.visible,
		"Live Marta dialogue suppresses NoticeToastBar, world prompt, and crosshair"
	)
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "farewell"})
	await frames(2)
	panel.close()
	await process_frame
	ok(hud.notice_bar.visible and hud.notice_bar.visible_toast_count() == 1, "Closing Marta dialogue restores active NoticeToastBar toast")

	# Open PauseMenu while facing Marta -> Neutral skin active, zero leaked Marta prompt or NoticeToastBar!
	menu.open()
	await process_frame
	ok(
		menu.visible and menu.active_skin_id == "neutral" and not hud._prompt.visible and hud._prompt.text == ""
		and not hud._cross.visible and not hud._help.visible and not hud.notice_bar.visible,
		"Live PauseMenu renders Neutral skin and suppresses Marta prompt, crosshair, help, and NoticeToastBar"
	)
	menu.close()
	await process_frame
	ok(not menu.visible and hud.notice_bar.visible, "Closing PauseMenu restores HUD & NoticeToastBar cleanly")

	sc.queue_free()
	await process_frame
	await process_frame


# ------------------------------------------------------------------ 5. Forward+ Live Visual Verification Captures

func _save_shot(filename: String) -> String:
	var out_dir := ProjectSettings.globalize_path(RESULTS_DIR)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out_path := out_dir.path_join(filename)
	var img := root.get_viewport().get_texture().get_image()
	var err := img.save_png(out_path)
	ok(err == OK and img.get_width() >= 1280 and img.get_height() >= 720,
		"Saved Forward+ screenshot %s (%dx%d)" % [filename, img.get_width(), img.get_height()], out_path)
	return out_path


func _run_visual_captures() -> void:
	print("== Forward+ Visual Verification Captures (live inn_evening.tscn)")
	var sc: Node = load(SCENE).instantiate()
	root.add_child(sc)
	await render_frames(45)

	var b = sc.bubble
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]

	# Stand cleanly in front of the bar facing Marta (clear of Harl, same open sightline as U2)
	a.global_position = marta.global_position + Vector3(-1.8, 0.1, -1.0)
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	b.teleported(a)
	await render_frames(4)
	var eye := a.global_position + Vector3(0, 1.55, 0)
	var to_m := marta.global_position + Vector3(0, 1.3, 0) - eye
	pc.cam_yaw = atan2(-to_m.x, -to_m.z)
	pc.cam_pitch = atan2(to_m.y, Vector2(to_m.x, to_m.z).length())
	await render_frames(10)

	# 1. Capture live HUD with Neutral styling + active NoticeToastBar toast + Marta interaction prompt
	sc.hud._help.visible = false
	sc.hud.notice_feed.push_deed(sc.local_slot, "Theft", {
		"is_actor": true,
		"witnessed": true,
		"settlement_id": int(b.store.settlement_id),
		"now_ms": 5000,
		"player_caused": true,
	})
	sc.hud.notice_bar.poll(5000)
	sc.hud.notice_bar.toast_duration_s = 30.0
	await render_frames(10)
	ok(sc.hud.notice_bar.visible and sc.hud.notice_bar.visible_toast_count() == 1 and sc.hud._prompt.visible,
		"Capture 3 pre-check: live HUD shows Neutral bars, Marta prompt, and active NoticeToastBar toast")
	_save_shot("reskin_hud_notice.png")

	# 2. Capture live Marta Dialogue with Hearthfolk vellum skin & two-shot framing (Capture 06 position)
	a.global_position = marta.global_position + Vector3(-2.0, 0.1, -0.2)
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	b.teleported(a)
	await render_frames(4)
	eye = a.global_position + Vector3(0, 1.55, 0)
	to_m = marta.global_position + Vector3(0, 1.3, 0) - eye
	pc.cam_yaw = atan2(-to_m.x, -to_m.z)
	pc.cam_pitch = atan2(to_m.y, Vector2(to_m.x, to_m.z).length())
	await render_frames(6)
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
	await render_frames(18)
	ok(
		sc.panel.visible and sc.panel.active_skin_id == "hearthfolk" and not sc.hud.notice_bar.visible and not sc.hud._prompt.visible,
		"Capture 1 pre-check: Marta dialogue active in Hearthfolk vellum with two-shot framing and suppressed HUD prompts/toasts"
	)
	_save_shot("reskin_dialogue_hearthfolk.png")

	# Close dialogue cleanly before opening pause menu
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "farewell"})
	await render_frames(4)
	sc.panel.close()
	await render_frames(8)

	# 3. Capture live PauseMenu in Neutral dark-leather/brass skin with ZERO leaked Marta prompts/toasts/barks
	a.global_position = marta.global_position + Vector3(-1.8, 0.1, -1.0)
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	b.teleported(a)
	await render_frames(4)
	eye = a.global_position + Vector3(0, 1.55, 0)
	to_m = marta.global_position + Vector3(0, 1.3, 0) - eye
	pc.cam_yaw = atan2(-to_m.x, -to_m.z)
	pc.cam_pitch = atan2(to_m.y, Vector2(to_m.x, to_m.z).length())
	await render_frames(8)
	sc.menu.open()
	await render_frames(10)
	ok(
		sc.menu.visible and sc.menu.active_skin_id == "neutral" and not sc.hud._prompt.visible and sc.hud._prompt.text == ""
		and not sc.hud._cross.visible and not sc.hud.notice_bar.visible,
		"Capture 2 pre-check: PauseMenu active in Neutral skin with zero leaked prompts, reticle, or toasts"
	)
	_save_shot("reskin_pause_neutral.png")
	sc.menu.close()

	sc.queue_free()
	await render_frames(2)
