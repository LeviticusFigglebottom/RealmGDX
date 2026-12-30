extends SceneTree
## WS5 gate: the deed and quest surfaces in the real LivingValley, headless, by the player's own keys and cards (no
## dev shortcut, no console): the interact key at the tithe granary opens its card and "Set the thatch alight"
## burns it; the interact key at the notice board opens it and a notice is taken into the journal; a crag bandit's
## defeat through the combat hook is a Kill deed, the captain's the M4 one. Zero script errors, zero orphans.
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_deeds_live.gd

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


## Stands him at (x, z) looking at `at`: the key takes what he looks at (InteractPick).
func _stand(lv: LivingValley, x: float, z: float, at: Vector3) -> void:
	var y := float(lv.world.landscape.ground_y_at(x, z)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(x, y, z))
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.face_yaw = atan2(at.x - x, at.z - z)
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


func _run() -> void:
	var u = U.new("valley_deeds_live")
	_log = _Log.new()
	OS.add_logger(_log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("ws5_deeds_live_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	var s: ValleySession = lv.session
	u.check(s != null and s.deeds != null and s.quest_board != null, "the live session carries the deeds and the notice board")
	# ---- the granary, by the interact key ----
	_stand(lv, ValleyDeeds.GRANARY_POS.x - 5.0, ValleyDeeds.GRANARY_POS.z + 1.0, ValleyDeeds.GRANARY_POS)
	await _settle(2)
	lv.action_context_interact()
	await _settle(2)
	var orch := lv.hud_orchestrator
	u.check(lv.deeds_presenter != null and lv.deeds_presenter.is_card_open() and orch.is_interaction_card_open(),
		"the interact key at the granary opens its card on the shared interaction card")
	var price_before := float(s.capture_four_surfaces(0).surface_1_prices.grain_price)
	# A wet thatch only smokes (cloud WE), and the day this world draws may be a wet one: this row asks after a fire that took.
	var wet := WeatherActs.thatch_refuses(s)
	print("      the thatch %s" % ("would burn" if wet == &"" else "refuses (%s): dried for this row" % wet))
	if wet != &"":
		var ws := WeatherActs.sim_of(s)
		ws.set_weather_override("clear")
		ws.ground_soak_bps = 0
		ws.ground_snow_bps = 0
	u.check(_press(lv, "burn"), "the card offers to set the thatch alight")
	await _settle(2)
	var st := s.get_structure_state(0)
	u.check(bool(st.get("granary_burned", false)), "the granary burns (the Chronicle took the deed)", st)
	var arson: Array = s.deeds.log.filter(func(r): return String(r.kind) == "Arson")
	u.check(arson.size() == 1 and int(arson[0].event) != 0, "an Arson deed in Belorgard's store, witnesses from the drawn residents", (arson[0].witnesses as Array).size() if arson.size() > 0 else -1)
	# (a watchman who saw it from near by speaks at once: that card is his, and rightly up)
	u.check(lv.deeds_presenter._card_kind != "granary", "the granary's card closes on the deed", _shown_title(orch) if orch.is_interaction_card_open() else "")
	s.deeds.advance_days(1)
	u.check(float(s.capture_four_surfaces(0).surface_1_prices.grain_price) > price_before, "a day on, grain costs more on the board")
	# ---- the notice board, by the interact key ----
	_stand(lv, ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z + 2.0, ValleyDeeds.NOTICE_BOARD_POS)
	await _settle(2)
	lv.action_context_interact()
	await _settle(2)
	u.check(orch.is_interaction_card_open() and String(lv.deeds_presenter._card_kind) == "board", "the interact key at the notice board opens it")
	var notices: Array = s.quest_board.notices(0)
	var target := ""
	for n: Dictionary in notices:
		if not bool(n.accepted):
			target = String(n.quest_id)
			break
	u.check(target != "", "work is posted on the board", notices.size())
	u.check(_press(lv, "accept:" + target), "the board's notice can be taken")
	await _settle(2)
	for _i in 180:                  # a story of the town is told to the journal once a second (ValleyStories.POLL_S)
		if String(s.quest_log.get_entry(0, target).get("status", "")) == "active":
			break
		await _settle(1)
	u.check(String(s.quest_log.get_entry(0, target).get("status", "")) == "active", "the quest is in the player's journal", target)
	orch.close_interaction_card()
	await _settle(1)
	# ---- the crag captain, by the combat hook ----
	lv._on_combat_hit({"defeated": true, "target_kind": "bandit", "target_id": "bandit_cleaver", "target_name": "Ironhand Cleaver",
		"spark_pos": lv.player_actor.global_position, "hp": 0.0, "max_hp": 105.0, "damage": 30.0})
	await _settle(1)
	var kills: Array = s.deeds.log.filter(func(r): return String(r.kind) == "Kill")
	u.check(kills.size() == 1 and bool(kills[0].chronicle_ok), "the captain's fall is a Kill deed and DEED_KILL_BANDIT_CAPTAIN")
	u.check(bool(s.get_structure_state(0).get("bandits_cleared", false)), "the road is marked clear")
	# ---- a MatterDeeds record (WS6's spell fire), downstream ----
	var md: Dictionary = lv.deeds_presenter.on_matter_deed({"kind": 5, "kind_name": "Arson", "subkind": &"flame_bolt", "agent": 1,
		"targets": [], "place": Vector3(-2.0, 3.5, -24.0), "magnitude": 0.8, "slot": 0})
	u.check(bool(md.get("ok", false)) and String(md.get("kind", "")) == "Arson" and int(md.get("event", 0)) != 0,
		"a spell's fire in the square (MatterDeeds shape) becomes an Arson deed with witnesses by sight line", (md.get("witnesses", []) as Array).size())
	for _i in 20:
		lv._process(0.1)
	u.check(true, "the presenter ticks (barks, the watch, proclamations) without error")
	# ---- ws6b: the valley's spells feed this presenter, and the spell HUD sits on the HUD orchestrator ----
	var sp: ValleySpellCaster = lv._valley_spells()
	u.check(sp.deed_sink.is_valid() and sp.deed_sink.get_object() == lv.deeds_presenter and sp.deed_sink.get_method() == &"on_matter_deed",
		"ws6b: the valley's spell caster sends its matter deeds to ws5's presenter (on_matter_deed)", sp.deed_sink)
	u.check(sp.async_step and lv.spell_hud != null and lv.spell_hud.get_parent() == lv.hud_orchestrator.hud_root and lv.spell_hud.caster == sp,
		"ws6b: the matter steps on a worker, and the spell HUD is on the HUD orchestrator bound to the caster", lv.spell_hud)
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


static func _shown_title(orch: Object) -> String:
	var c: Object = orch.get(&"interaction_card")
	return "%s: %s" % [str((c.get(&"_spec") as Dictionary).get("title", "")), str((c.get(&"_spec") as Dictionary).get("body", "")).left(160)] if c != null else ""
