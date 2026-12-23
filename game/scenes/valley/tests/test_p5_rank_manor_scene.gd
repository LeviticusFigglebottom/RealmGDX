extends SceneTree
## P5 in the real Living Valley scene (res://scenes/valley/living_valley.tscn): the rank verbs and the estate are
## used from the valley's own grounded props and pages, and follow the living clock.
##   S1 the road watch's checkpoint card offers the rank verbs; the paid shift is refused on the card naming
##      Initiate; the unpaid watch is stood from the card;
##   S2 the drill ring's card offers "Requisition gear", refused naming Sworn;
##   S3 the Royal Assize & Exchequer waystone's card is the deeds office: buying a cottage from the card makes the
##      deed (P page) and its facts show the estate's numbers;
##   S4 the Council page is bound with the rank-gated PoliticalActions; the Character page prints the P5 lines;
##   S5 the living clock's day_rolled refreshes the ledger and steps the estate (a week: a balance sheet).
##   godot --headless --path game --script res://scenes/valley/tests/test_p5_rank_manor_scene.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const U := preload("res://people/tests/t_util.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _choice(lv: LivingValley, id: String) -> Button:
	var card: Control = lv.hud_orchestrator.interaction_card
	for i in 16:
		var b: Button = card.call(&"choice_button_at", i) as Button if card != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


func _press(lv: LivingValley, id: String) -> bool:
	var b := _choice(lv, id)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


## S12: a verb the slot has no rank for is a shut button that names the rank, and the press does nothing.
func _shut(lv: LivingValley, id: String, names: String) -> bool:
	var b := _choice(lv, id)
	return b != null and b.disabled and not _press(lv, id) and _card_text(lv).contains(names)


func _card_text(lv: LivingValley) -> String:
	var card: Control = lv.hud_orchestrator.interaction_card
	var out: PackedStringArray = []
	if card == null:
		return ""
	var stack: Array[Node] = [card]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label and (n as Label).is_visible_in_tree():
			out.append((n as Label).text)
		elif n is RichTextLabel and (n as RichTextLabel).is_visible_in_tree():
			out.append((n as RichTextLabel).get_parsed_text())
		for c: Node in n.get_children():
			stack.append(c)
	return "\n".join(out)


func _run() -> void:
	var u = U.new("p5_rank_manor_scene")
	var log := _Log.new()
	OS.add_logger(log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var tmp := OS.get_user_data_dir().path_join("p5_rank_manor_scene")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"seed": 42, "saves_root": tmp, "prefs_dir": tmp, "enable_autosave": false})
	root.add_child(lv)
	await _settle(6)
	var s: ValleySession = lv.session
	var rv := ValleyRankVerbs.of(s)
	var slot := lv.local_slot

	# ---- S1 the road watch ----
	var op := lv.action_open_road_encounter("road_patrol")
	await _settle(2)
	u.check(bool(op.get("ok", false)) and _choice(lv, "rank_watch_shift") != null and _choice(lv, "rank_volunteer_watch") != null,
		"the road watch's card offers the rank verbs", op.get("error", ""))
	u.check(_shut(lv, "rank_watch_shift", "Refused: needs rank Initiate"), "the paid shift is shut, naming Initiate", _card_text(lv).left(160))
	u.check(not bool(rv.perform("rank_watch_shift", slot).get("ok", true)), "and refused past the button")
	var st0 := int(rv.rep(slot)["standing"])
	# QA audit 4 item 5: the unpaid watch is a night's; it goes out at dusk, so the scene waits for it (by day it is
	# refused: test_z_stations_purse SD1).
	var now := ValleyOrientation.visible_minute(lv)
	if ValleyRankVerbs.watch_minutes(now) <= 0:
		lv.action_close_road_encounter()
		ValleyOrientation.pass_minutes(lv, ValleyRest.minutes_until(now, ValleyRankVerbs.WATCH_FROM_HOUR))
		lv.action_open_road_encounter("road_patrol")
		await _settle(2)
	u.check(_press(lv, "rank_volunteer_watch"), "the unpaid watch is chosen")
	await _settle(2)
	u.check(int(rv.rep(slot)["standing"]) > st0, "standing rises from the card", "%d -> %d" % [st0, int(rv.rep(slot)["standing"])])
	lv.action_close_road_encounter()
	await _settle(2)

	# ---- S2 the drill ring ----
	var op2 := lv.action_open_activity_station("sparring_ring")
	await _settle(2)
	u.check(bool(op2.get("ok", false)) and _choice(lv, "rank_requisition_gear") != null, "the drill ring's card offers Requisition gear")
	u.check(_shut(lv, "rank_requisition_gear", "Refused: needs rank Sworn"), "requisition is shut, naming Sworn", _card_text(lv).left(160))
	u.check(not bool(rv.perform("rank_requisition_gear", slot).get("ok", true)), "and refused past the button")
	lv.action_close_activity_station()
	await _settle(2)

	# ---- S3 the exchequer's deeds office ----
	s.purse.reconcile(slot)
	s.surfaces.credit_coin(slot, 1000)
	s.purse.reconcile(slot)
	var ws := lv.action_interact_waystone("assize_exchequer_pillar")
	await _settle(2)
	u.check(bool(ws.get("ok", false)) and _choice(lv, "manor_buy_rustic_cottage") != null and _choice(lv, "manor_buy_hilltop_lord_manor") != null,
		"the exchequer's card offers the deeds")
	var p0 := s.purse.coin(slot)
	u.check(_shut(lv, "manor_buy_hilltop_lord_manor", "Refused: needs rank Sworn"), "the lord's manor is shut, naming Sworn", _card_text(lv).left(160))
	u.check(not bool(ValleyManor.of(s).acquire(slot, "hilltop_lord_manor").get("ok", true)) and s.purse.coin(slot) == p0, "and refused past the button, nothing paid")
	u.check(_press(lv, "manor_buy_rustic_cottage"), "the cottage is chosen")
	await _settle(2)
	var mn := ValleyManor.of(s)
	var eid := mn.estate_here(slot)
	u.check(eid != 0 and s.purse.coin(slot) == p0 - 240, "the deed is bought from the card (240 cp)", "%d -> %d" % [p0, s.purse.coin(slot)])
	var ct := _card_text(lv)
	u.check(ct.contains(VoiceWords.money(80)) and (ct.contains("a day") or ct.contains("A DAY")), "the card's facts show the estate's numbers (treasury, raid risk)", ct.left(240))
	u.check(_choice(lv, "manor_hire_steward") != null and _press(lv, "manor_hire_steward"), "a steward is hired from the card")
	await _settle(2)
	lv.pillar_hub.close_card()
	await _settle(2)

	# ---- S4 pages ----
	var council: Control = lv.hud_orchestrator.screens_host.get_screen(&"council") if lv.hud_orchestrator.screens_host != null else null
	if council == null and lv.hud_orchestrator.open_screen(&"council"):
		await _settle(2)
		council = lv.hud_orchestrator.screens_host.get_screen(&"council")
	u.check(council != null and council.get(&"_politics") is RankGatedPoliticalActions, "the Council page is bound with the rank-gated PoliticalActions")
	var lines := RankPrivileges.lines_for(s.progression.faction_ledger, slot, rv.home_faction(slot))
	# The verb was called "Stand a watch unpaid" until QA audit 4: it is a night, from dusk to dawn, and says so.
	u.check(lines.size() >= 9 and "\n".join(PackedStringArray(lines)).contains("[open] Stand a night watch, unpaid"), "the Character page's P5 lines", lines.slice(0, 3))
	if lv.hud_orchestrator.has_method(&"close_screens"):
		lv.hud_orchestrator.call(&"close_screens")
	await _settle(2)

	# ---- S5 the living clock ----
	var n0 := rv.refresh_count
	var clock: LivingClock = lv.living_clock
	clock.advance_minutes(7 * 1440)
	clock.flush_jobs()
	await _settle(2)
	var p5_frames := 0
	while lv.session.p5_day_pending() and p5_frames < 120:   # the P5 day is sliced across frames (pump_p5_day)
		await process_frame
		p5_frames += 1
	print("MEASURE p5 day sliced: max %d usec in a frame over %d frames" % [lv.session.p5_frame_max_usec, lv.session.p5_frames])
	u.check(rv.refresh_count > n0, "day_rolled refreshed the ledger from the Chronicle", "%d -> %d (%d usec)" % [n0, rv.refresh_count, rv.last_refresh_usec])
	var last: Dictionary = (mn.meta[eid] as Dictionary).get("last", {})
	u.check(not last.is_empty() and String(last.get("sheet", "")).contains("Steward"), "a week on the living clock: the steward's sheet", String(last.get("sheet", "")).left(120))
	print("MEASURE p5 day: rank refresh %d usec, estate day %d usec" % [rv.last_refresh_usec, mn.last_day_usec])

	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	var errs := log.call(&"error_count") as int
	u.check(errs == 0, "zero script errors", "errors=%d %s" % [errs, String(log.call(&"first_errors", 4))])
	OS.remove_logger(log)
	quit(u.finish())
