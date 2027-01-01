extends SceneTree
## Cloud lane M part 4 (docs/cloud/m/DEEDS.md): the three M4 deeds done in the real LivingValley by the player's own
## paths (the granary card, the stall card, the combat hook), with time carried by the valley's living clock across
## midnight (no advance_days), and each consequence checked on six surfaces with the Chronicle's numbers:
## prices, dialogue (valley talk), the map (atlas sites), the Chronicle book (F11), the voxels (granary chunk state),
## the Worldline (F8, the release key).
##   godot --headless --path game --script res://scenes/valley/tests/test_m_deeds_live.gd

const LJ := preload("res://tests/life/life_journey.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const U := preload("res://people/tests/t_util.gd")

var _log: Logger = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _stand(lv: LivingValley, x: float, z: float) -> void:
	var y := float(lv.world.landscape.ground_y_at(x, z)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(x, y, z))
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.face_yaw = atan2(ValleyDeeds.GRANARY_POS.x - x, ValleyDeeds.GRANARY_POS.z - z)      # the key takes what he looks at (InteractPick)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


func _press(lv: LivingValley, id: String) -> bool:
	var card: Control = lv.hud_orchestrator.interaction_card
	if card == null:
		return false
	for i in 8:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			b.pressed.emit()
			return true
	return false


## The living clock, an hour at a time (its own step), with the valley's frames between (the presenter's tick
## settles the board and refreshes the atlas on a new day).
func _hours(lv: LivingValley, n: int) -> int:
	var crossed := 0
	for _i in n:
		var r: Dictionary = lv.living_clock.call(&"advance_minutes", 60)
		crossed += int(r.get("days_crossed", 0))
		lv.living_clock.call(&"flush_jobs")
		lv.deeds_presenter.tick(0.6)
	await _settle(1)
	return crossed


func _grain_cp(s: ValleySession) -> int:
	for r: Dictionary in s.price_board().get("goods", []):
		if String(r.theme_id) == "grain":
			return int(r.shop_buy_cp)
	return -1


func _home_site(lv: LivingValley) -> Dictionary:
	for site: Dictionary in lv._build_orchestrator_sites():
		if int(site.get("id", 0)) == lv.session.active_settlement_id:
			return site
	return {}


## What `key` says of the newest deed. One pressing thing is said a talk, and the rest waits for the next (TalkMenu._first_words): he
## greets up to four times, the giver of two errands and a hint has three things before it. Said in none of them, it is not said.
func _talk(lv: LivingValley, key: String) -> String:
	var t := ValleyTalk.of(lv)
	var npc: int = lv.session.deeds.person_by_key(key)
	for n in 4:
		var line := ""
		var r: Dictionary = t.talk_to(npc)
		for l: Dictionary in r.get("lines", []):
			if String(l.get("kind", "")) == "deed_consequence":
				line = String(l.text)
		print("  [INFO] talk %d with %s: %s" % [n + 1, key, str((r.get("lines", []) as Array).map(func(l2: Dictionary) -> String: return "%s: %s" % [l2.get("kind", ""), l2.get("text", "")])).left(400)])
		t.close()
		if line != "":
			return line
	return ""


## Somebody may have come to him while the hours went by (a card, a talk): the back key leaves it, as a player would, since
## F8 rightly does nothing under it.
func _leave_what_is_open(lv: LivingValley) -> void:
	for _i in 4:
		if not (lv._is_any_modal_open() or lv.back_is_taken()):
			return
		print("  [INFO] open when F8 is wanted: encounter %s, site %s, orchestrator %s, talk %s" % [lv.is_road_encounter_open(),
			lv.is_wilderness_site_open(), lv.hud_orchestrator != null and lv.hud_orchestrator.is_any_modal_open(), lv._exchange_open()])
		var back := InputEventAction.new()
		back.action = &"ui_cancel"
		back.pressed = true
		root.push_input(back)
		await _settle(2)


func _worldline_f8(lv: LivingValley) -> String:
	await _leave_what_is_open(lv)
	var ev := InputEventAction.new()
	ev.action = &"open_worldline"
	ev.pressed = true
	lv._unhandled_input(ev)
	var rep: Dictionary = lv.hud._ledger_ctrl.report if lv.hud != null and lv.hud._ledger_ctrl != null else {}
	var txt := WorldlineLedger.export_plain_text(rep)
	lv._unhandled_input(ev)   # F8 again closes it
	return txt


func _book(lv: LivingValley) -> String:
	return ChronicleBook.export_plain_text_from_data(lv.session.build_chronicle_book(0))


func _run() -> void:
	var u = U.new("m_deeds_live")
	_log = _Log.new()
	OS.add_logger(_log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("m_deeds_live_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	var s: ValleySession = lv.session
	u.check(s != null and lv.living_clock != null and s.deeds != null, "the live valley carries the living clock and the deeds")
	lv._deeds_presenter()
	var town := s.settlement_name()
	var cp0 := _grain_cp(s)

	# ================================================================ 1. burn the granary (the granary card)
	_stand(lv, ValleyDeeds.GRANARY_POS.x - 5.0, ValleyDeeds.GRANARY_POS.z + 1.0)
	await _settle(2)
	lv.action_context_interact()
	await _settle(2)
	LJ.dry_sky(lv)                    # this is of what a fire does, not of rain: the home land has weather of its own, and wet thatch goes out
	u.check(_press(lv, "burn"), "E at the granary: the card offers to set the thatch alight")
	await _settle(2)
	var hist: Array = s.deed_history.filter(func(d): return String(d.deed) == "burn_granary")
	var burn: Dictionary = hist[0] if not hist.is_empty() else {}
	var bc: Dictionary = burn.get("consequences", {})
	var cp1 := _grain_cp(s)
	u.check(not bc.is_empty() and int(bc.before.grain_cp) == cp0 and int(bc.after.grain_cp) == cp1 and cp1 > cp0,
		"PRICES now: the burn's consequence record holds the board's grain price before and after (%d -> %d cp)" % [cp0, cp1], bc.get("after", {}))
	u.check(int(burn.get("worldline_count", 0)) >= 2, "WORLDLINE: the deed counts what the Chronicle traced back to it once applied", burn.get("worldline_count", 0))
	u.check(String(s.deeds.granary_voxels().state) == "burnt" and lv.world._granary_mesh().wanted == &"burnt",
		"VOXELS now: the granary's voxels and the town chunk's patch are in the burnt state", s.deeds.granary_voxels().state)
	var site := _home_site(lv)
	u.check("GRANARY BURNED" in (site.get("badges", []) as Array) and String(site.get("status", "")).to_lower().contains("granary burnt"),
		"MAP now: the atlas site of %s carries the burnt granary as its status" % town, site.get("status", ""))
	var book := _book(lv)
	u.check(book.contains("[WORLDLINE]") and book.to_lower().contains("granary"), "BOOK now: F11's annals carry the arson as a Worldline entry")
	var line := _talk(lv, "rowan_ash")
	u.check(line.contains("%d copper" % cp1) and line.contains("%d copper" % cp0), "DIALOGUE now: a resident cites the price with both numbers", line)
	# the shortage, as the granary card shows it
	lv.action_context_interact()
	await _settle(2)
	var sh := ValleyDeedConsequences.shortage(s, s.active_settlement_id)
	u.check(bool(sh.get("open", false)) and int(sh.measures) >= 1, "the burn opened a shortage; the card can say how many measures lift it", sh)
	lv.hud_orchestrator.close_interaction_card()
	lv.deeds_presenter.close_card()
	await _settle(1)

	# ---- across midnight on the living clock ----
	var tick_a := int(s.chronicle.call(&"get_tick"))
	var to_midnight := int(ceil(float(1440 - posmod(tick_a, 1440)) / 60.0)) + 1
	var crossed := await _hours(lv, to_midnight)
	u.check(crossed >= 1, "the living clock carried the world across midnight (%d hours)" % to_midnight, crossed)
	var cp2 := _grain_cp(s)
	var famine_row := false
	for st in s.chronicle.call(&"get_settlements"):
		if int(st.id) == s.active_settlement_id:
			famine_row = bool(st.famine)
	site = _home_site(lv)
	u.check(cp2 > cp0 and famine_row and "FAMINE" in (site.get("badges", []) as Array),
		"next day: grain still dear (%d cp), the Chronicle's famine flag and the map's famine badge are up" % cp2, site.get("badges", []))
	var wl := await _worldline_f8(lv)
	u.check(wl.contains("You put the granary to the torch") and wl.contains("from %d coppers to %d coppers" % [cp0, cp1]) and wl.contains("today it is %d copper" % cp2),
		"WORLDLINE (F8): the arson with the price before, after and today", wl.left(600))
	u.check(wl.contains("shortage opened") and wl.to_lower().contains("on the map"), "WORLDLINE (F8): the arson links to the shortage and the map's badges")

	# ================================================================ 2. deliver grain into the famine (stall card, granary card)
	var need := int(ValleyDeedConsequences.shortage(s, s.active_settlement_id).get("measures", 0))
	var buy_n := need + 1
	s.surfaces.credit_coin(0, buy_n * (_grain_cp(s) + 4))   # a day's work and a sale: enough coin for what the card asks
	s.purse.reconcile(0)
	for _i in buy_n:
		lv.deeds_presenter.buy_grain()
	u.check(s.deeds.pack_grain(0) >= need, "the stall sells grain by the measure from the one purse (%d bought, %d needed)" % [s.deeds.pack_grain(0), need])
	_stand(lv, ValleyDeeds.GRANARY_POS.x - 5.0, ValleyDeeds.GRANARY_POS.z + 1.0)
	await _settle(1)
	lv.action_context_interact()
	await _settle(2)
	var cp_d0 := _grain_cp(s)
	u.check(_press(lv, "deliver"), "E at the granary: the card offers to give the grain")
	await _settle(2)
	hist = s.deed_history.filter(func(d): return String(d.deed) == "deliver_grain")
	var dc: Dictionary = (hist[0] as Dictionary).get("consequences", {}) if not hist.is_empty() else {}
	u.check(not dc.is_empty() and bool(dc.before.shortage) and not bool(dc.after.shortage) and float(dc.after.days_of_grain) > float(dc.before.days_of_grain),
		"the grain lifts the shortage: days of grain %s -> %s" % [str(dc.get("before", {}).get("days_of_grain")), str(dc.get("after", {}).get("days_of_grain"))], dc.get("after", {}))
	u.check(String(s.deeds.granary_voxels().state) == "scorched", "VOXELS: the burnt granary is patched up (scorched)", s.deeds.granary_voxels().state)
	site = _home_site(lv)
	u.check("GRAIN RELIEVED" in (site.get("badges", []) as Array), "MAP: the atlas site shows the grain relief", site.get("badges", []))
	await _hours(lv, 25)
	var cp_d1 := _grain_cp(s)
	u.check(cp_d1 < cp_d0, "PRICES: a day on, grain is cheaper than at the delivery (%d -> %d cp)" % [cp_d0, cp_d1])
	line = _talk(lv, "rowan_ash")
	u.check(line.contains("ended the shortage") and line.contains("%d copper" % cp_d1), "DIALOGUE: the town says the shortage is over, with today's price", line)
	book = _book(lv)
	u.check(book.to_lower().contains("grain to"), "BOOK: the delivery is in the annals")

	# ================================================================ 3. kill the bandit captain (the combat hook)
	lv._on_combat_hit({"defeated": true, "target_kind": "bandit", "target_id": "bandit_cleaver", "target_name": "Ironhand Cleaver",
		"spark_pos": lv.player_actor.global_position, "hp": 0.0, "max_hp": 105.0, "damage": 30.0})
	await _settle(2)
	hist = s.deed_history.filter(func(d): return String(d.deed) == "kill_bandit_captain")
	u.check(not hist.is_empty() and not ((hist[0] as Dictionary).get("consequences", {}) as Dictionary).is_empty(), "the captain's fall is a Chronicle deed with a consequence record")
	site = _home_site(lv)
	u.check("RAIDERS CLEARED" in (site.get("badges", []) as Array) and String(site.status).to_lower().contains("raiders cleared"), "MAP: the atlas site says the raiders are cleared", site.get("status", ""))
	await _hours(lv, 26)   # the nightly mingling carries the tale
	line = _talk(lv, "torwald_reed")
	u.check(line.contains("crag road clear") and line.begins_with("Since you"), "DIALOGUE: the watch captain, told by the player, says the road is clear", line)
	book = _book(lv)
	u.check(book.to_lower().contains("raiders"), "BOOK: the captain's death is in the annals")
	wl = await _worldline_f8(lv)
	u.check(wl.contains("You slew the bandit captain") and wl.contains("crag road clear") and wl.contains("You brought grain to the hungry") and wl.contains("shortage in %s is lifted" % town),
		"WORLDLINE (F8): all three deeds, each with its consequences", wl.left(900))
	u.check(String(s.deeds.granary_voxels().state) == "scorched", "VOXELS: the granary keeps its state across two midnights")
	print(wl)

	# ---- teardown ----
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := _log.call(&"error_count") as int
	u.check(errs == 0 and orphans == 0, "zero script errors and zero orphan nodes after teardown", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	quit(u.finish())
