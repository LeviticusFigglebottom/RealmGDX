extends SceneTree
## Lane c-config gate: the New Journey menu offers only rules that change what the player gets, and its history rules
## now do what they say.
##   O1  The rules page (M6SchemaConfig.build_ui) builds a row for every offered rule (schema `reach` live or
##       chronicle, not hidden) and for no other; world.size, biomes.target_count and world.dungeon_density (waiting
##       for the paged world) are not offered; neither is any rule the schema marks pending.
##   O2  history.epoch_years: the years of history the journey opens on (the menu's Watch Mode Chronicle) follow it:
##       left alone, a hundred (the lead, 2026-12-23), and the row shows the same;
##       set to 12 by the player, twelve; set to 5, five; a preset that sets it (Frontier
##       Colonies, 40) gives forty. Left alone, the Chronicle is handed no epoch_years (default digests do not move).
##   O3  The journey's Chronicle is grown again when the player changes a rule after the History page grew it (it used
##       to keep the stale world while the session took the new rules).
##   O4  history.start_mode: "watch" sends New Journey's Next from the realm page to the History page first;
##       "immerse" (the default) goes straight to where you begin.
##   O5  A single choice nothing reads is not on the page either (data/ui/out_of_play.json `knob_options`, the schema's
##       `unavailable`): no "arcade" way of fighting, no travel "anywhere", no flood among the great events, no goods
##       set; a world that holds such a choice shows it and keeps it, and setting its neighbours does not lose it.
##       Planted: a choice put on the list goes from the page.
##   godot --headless --path game --script res://tests/config_live/test_config_menu_offer.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var u = U.new("config_menu_offer")
	# O1
	var cfg := M6SchemaConfig.new()
	var lr := cfg.load_all()
	u.check(bool(lr.get("ok", false)), "the schema loads", lr.get("error", ""))
	var host := Control.new()
	root.add_child(host)
	var ui := cfg.build_ui(host, {"default_tier": "all"})
	var reg: Dictionary = ui["widget_registry"]
	var offered := cfg.offered_keys()
	var country := JourneyPlaces.region_on()      # the country's own rules are offered when the next journey has it (RegionSwitch)
	var shown_pending: Array = []
	var missing: Array = []
	for kd: Dictionary in cfg.knobs_ordered:
		var key := String(kd["key"])
		# Out of play (data/ui/out_of_play.json): read only by systems no player meets, so never offered.
		var want := String(kd.get("tier", "")) != "hidden" and (String(kd.get("reach", "")) in ["live", "chronicle"] or (country and String(kd.get("reach_region", "")) == "live")) and not OutOfPlay.knob_hidden(key) and (country or not OutOfPlay.country_knob(key)) \
				and (kd.get("offered_when", {}) as Dictionary).is_empty()   # the founding of colonies: only in a world without realms (test_settings_dead_no_more)
		if reg.has(key) and not want:
			shown_pending.append(key)
		if want and not reg.has(key):
			missing.append(key)
	u.check(shown_pending.is_empty(), "O1: no rule nothing reads is offered", shown_pending)
	u.check(missing.is_empty() and reg.size() == offered.size(), "O1: every offered rule has its row", [reg.size(), offered.size(), missing])
	var oop_shown: Array = (OutOfPlay.data()["knobs"] as Dictionary).keys().filter(func(k: Variant) -> bool: return reg.has(String(k)))
	u.check(oop_shown.is_empty() and not (OutOfPlay.data()["knobs"] as Dictionary).is_empty(), "O1: no out-of-play rule is offered", oop_shown)
	for k: String in ["world.size", "world.size_km", "biomes.target_count", "world.dungeon_density", "world.climate_spread"]:
		u.check(cfg.is_offered(k) == country and reg.has(k) == country, "O1: %s is offered with the country and not without it" % k)
	u.check(not reg.has("world.seed") and not cfg.is_offered("world.seed"), "O1: world.seed is not offered")
	for k: String in ["world.climate", "combat.difficulty", "history.epoch_years", "history.start_mode", "quests.density", "settlement.density"]:
		u.check(reg.has(k), "O1: %s is offered" % k)
	var ep_spin: SpinBox = ((reg["history.epoch_years"] as Dictionary)["controls"] as Dictionary).get("spin") as SpinBox
	u.check(ep_spin != null and int(ep_spin.value) == JK.DEFAULT_PROLOGUE_YEARS and JK.prologue_years(cfg) == int(ep_spin.value),
		"O2: the history row shows the years an untouched journey opens on", [ep_spin.value if ep_spin != null else null, JK.prologue_years(cfg)])
	var count_lbl: Label = ui["count_label"]
	u.check(count_lbl.text.ends_with("of %d shown" % offered.size()), "O1: the count says how many rules there are to see", count_lbl.text)
	root.remove_child(host)
	host.free()
	_choices(u, cfg)

	# O2-O4 on the real menu.
	var packed: PackedScene = ResourceLoader.load("res://scenes/menu/main_menu.tscn")
	var menu: MainMenu = packed.instantiate()
	menu.player_slot = 0
	menu.saves_root = OS.get_user_data_dir().path_join("config_menu_offer/saves")
	menu.prefs_dir = OS.get_user_data_dir().path_join("config_menu_offer/prefs")
	menu.auto_quit_on_exit = false
	root.add_child(menu)
	menu.ensure_initialized()
	menu.start_new_game_flow(1)
	menu.select_preset("old_empire")
	menu.set_world_seed(9)
	u.check(JK.prologue_years(menu.schema_config) == 100 and JK.DEFAULT_PROLOGUE_YEARS == 100, "O2: left alone, the journey opens on a hundred years of history", JK.prologue_years(menu.schema_config))
	var p0 := menu.prepare_spawn_picker()
	var y0 := int(menu.watch_mode.ch.get_year())
	menu.schema_config.set_knob("history.epoch_years", 12)
	var p1 := menu.prepare_spawn_picker()
	var y1 := int(menu.watch_mode.ch.get_year())
	u.check(y0 == 100 and y1 == 12, "O2+O3: set to 12, the journey's Chronicle is grown again and opens twelve years on", [y0, y1, p0.get("error", ""), p1.get("error", "")])
	var h1 := String(menu.watch_mode.ch.state_hash())
	menu.schema_config.set_knob("settlement.density", 1.6)
	menu.prepare_spawn_picker()
	u.check(String(menu.watch_mode.ch.state_hash()) != h1 and JK.watch_world_stale(menu.watch_mode, menu.schema_config) == false,
		"O3: a rule changed after the history was grown grows it again", "")
	menu.schema_config.set_knob("history.epoch_years", 5)
	menu.prepare_spawn_picker()
	u.check(int(menu.watch_mode.ch.get_year()) == 5 and JK.prologue_years(menu.schema_config) == 5,
		"O2: set to 5, the journey opens five years on", menu.watch_mode.ch.get_year())
	menu.schema_config.set_knob("history.epoch_years", JK.DEFAULT_PROLOGUE_YEARS)
	u.check(not menu.schema_config.build_chronicle_sets().has("history.epoch_years") and JK.prologue_years(menu.schema_config) == 100,
		"O2: set back to a hundred, the Chronicle is handed no epoch_years, as for an untouched journey", menu.schema_config.build_chronicle_sets())
	menu.select_preset("frontier_colonies")
	u.check(JK.prologue_years(menu.schema_config) == 40, "O2: a preset's history (Frontier Colonies: 40 years) is honoured", JK.prologue_years(menu.schema_config))
	var launch := menu.launch_new_world()
	u.check(bool(launch.get("ok", false)) and int(menu.watch_mode.ch.get_year()) >= 40, "O2: the Frontier Colonies journey opens forty years on", [launch.get("error", ""), menu.watch_mode.ch.get_year()])

	# O4
	menu.select_preset("old_empire")
	menu.start_new_game_flow(1)
	menu.set_wizard_step(1)
	(menu._wizard_next_btn as Button).pressed.emit()
	var immerse_step := menu.current_wizard_step
	menu.set_wizard_step(1)
	menu.schema_config.set_knob("history.start_mode", "watch")
	(menu._wizard_next_btn as Button).pressed.emit()
	var watch_step := menu.current_wizard_step
	(menu._wizard_next_btn as Button).pressed.emit()
	var after_watch := menu.current_wizard_step
	u.check(immerse_step == MainMenu.STEP_ORIGIN and watch_step == MainMenu.STEP_HISTORY and after_watch == MainMenu.STEP_ORIGIN,
		"O4: watch shows the realm's history before where you begin; immerse goes straight there", [immerse_step, watch_step, after_watch])
	root.remove_child(menu)
	menu.free()
	quit(u.finish())


## The choices the page lists for `key`: an option row's words, a set row's boxes.
static func _listed(reg: Dictionary, key: String) -> Array:
	var c: Dictionary = (reg.get(key, {}) as Dictionary).get("controls", {})
	if c.has("option"):
		return (c["options"] as Array).duplicate()
	return (c.get("set_boxes", {}) as Dictionary).keys()


func _choices(u: Object, cfg: M6SchemaConfig) -> void:
	cfg.apply_preset("old_empire")
	var host := Control.new()
	root.add_child(host)
	var reg: Dictionary = cfg.build_ui(host, {"default_tier": "all"})["widget_registry"]
	var extra: Array = []
	for key: String in reg:
		for o: Variant in _listed(reg, key):
			if OutOfPlay.option_hidden(key, String(o)) or (cfg.get_knob_def(key).get("unavailable", []) as Array).has(o):
				extra.append("%s=%s" % [key, o])
	u.check(extra.is_empty(), "O5: no choice nothing reads is on the page", extra)
	u.check(_listed(reg, "combat.style") == ["simple", "directional"], "O5: two ways of fighting, no arcade", _listed(reg, "combat.style"))
	u.check(not _listed(reg, "sim.injector_set").has("flood") and _listed(reg, "sim.injector_set").has("plague"), "O5: the great events listed are those that come", _listed(reg, "sim.injector_set"))
	u.check(_listed(reg, "player.morphology") == ["off", "tint"], "O5: the marks deeds leave on a body are offered, off or shown", _listed(reg, "player.morphology"))
	u.check(not reg.has("economy.goods_set") and not reg.has("player.background_mode"), "O5: neither the set of goods nor the background's mode is offered")
	# Taking the plague out keeps the names the page does not list, so the rule reads as it did for everything else.
	((reg["sim.injector_set"]["controls"] as Dictionary)["set_boxes"]["plague"] as CheckBox).button_pressed = false
	var now: Array = cfg.get_value("sim.injector_set")
	u.check(not now.has("plague") and now.has("flood") and now.has("drought"), "O5: a box unticked takes only its own choice", now)
	root.remove_child(host)
	host.free()
	# A realm that brings a choice the page leaves out (Daggerfall Classic travels "anywhere") shows what it holds.
	cfg.apply_preset("old_empire")
	cfg.set_knob("settlement.max_tier", "metropolis")
	u.check(cfg.offered_options(cfg.get_knob_def("settlement.max_tier")).has("metropolis"), "O5: a choice a world holds is shown while it holds it")
	cfg.apply_preset("old_empire")
	_waits(u, cfg)
	# Planted: the page must follow the list.
	((OutOfPlay.data()["knobs"] as Dictionary))["player.morphology"] = "planted by the test"
	u.check(not cfg.is_offered("player.morphology"), "O5: planted: the marks put back on the list go from the page")
	((OutOfPlay.data()["knob_options"] as Dictionary))["world.landmass"] = {"island": "planted by the test"}
	u.check(not cfg.offered_options(cfg.get_knob_def("world.landmass")).has("island"), "O5: planted: a choice put on the list goes from the page")
	OutOfPlay.reload()
	u.check(cfg.offered_options(cfg.get_knob_def("world.landmass")).has("island") and cfg.is_offered("player.morphology"), "O5: taken off the list it is back")


## O5: a rule or choice that waits for another rule comes to the page when that one is set, and not before.
func _waits(u: Object, cfg: M6SchemaConfig) -> void:
	var host := Control.new()
	root.add_child(host)
	var ui := cfg.build_ui(host, {"default_tier": "all"})
	var reg: Dictionary = ui["widget_registry"]
	var seen := func() -> Array:
		var ob: OptionButton = (reg["world.landmass"]["controls"] as Dictionary)["option"]
		var at: int = ((reg["world.landmass"]["controls"] as Dictionary)["options"] as Array).find("archipelago")
		return [(reg["world.river_density"]["row"] as Control).visible, (reg["politics.government_mix"]["row"] as Control).visible, not ob.is_item_disabled(at)]
	var before: Array = seen.call()
	cfg.set_knob("world.generator", "v2")
	cfg.refresh_ui(ui)
	var after: Array = seen.call()
	u.check(before == [false, false, false] and after == [true, true, true], "O5: rivers, forms of rule and islands wait for the map that draws them", [before, after])
	root.remove_child(host)
	host.free()
	cfg.apply_preset("old_empire")
