extends RefCounted
## The first evening of a New Journey without its valley drawn: the title's own wizard is clicked through (New Journey, the
## seed, Begin Journey), what it sends off is caught, and ValleySession boots from it exactly as LivingValley boots it
## (LivingValley._journey_boot_opts, the living clock's first hour). Seconds a seed instead of a minute.

const FIRST_EVENING_H := 18.0


static func open(tree: SceneTree, seed_val: int, experience := "") -> ValleySession:
	var menu: MainMenu = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	var got: Array = []
	menu.start_world.connect(func(cfg: Dictionary) -> void: got.append(cfg))
	tree.root.add_child(menu)
	for _i in 4:
		await tree.process_frame
	var nb := menu.find_child("NewGameButton", true, false) as Button
	if nb == null:
		return null
	nb.pressed.emit()
	for _i in 4:
		await tree.process_frame
	if experience != "":
		(menu.find_child("Experience_" + experience, true, false) as Button).pressed.emit()
		await tree.process_frame
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = seed_val
	await tree.process_frame
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	for _i in 600:
		if not got.is_empty():
			break
		await tree.process_frame
	if got.is_empty():
		menu.queue_free()
		return null
	var cfg: Dictionary = got[0]
	var lv := LivingValley.new()
	lv.apply_session_config(cfg)
	var opts := lv._journey_boot_opts({"preset": String(cfg.get("preset", "old_empire")), "seed": lv.valley_seed, "jump_in_year": lv.jump_in_year,
		"theme_id": lv.active_theme_id, "config_overrides": cfg.get("overrides", {}), "player_slots": [0]})
	opts["start_hour_by_clock"] = false                # no living clock here: the session runs to the hour itself
	opts["start_hour"] = FIRST_EVENING_H
	lv.free()
	var s := ValleySession.new()
	var boot := s.boot(opts)
	menu.queue_free()
	await tree.process_frame
	if not bool(boot.get("ok", false)):
		push_error("evening_lib: seed %d did not boot: %s" % [seed_val, str(boot.get("error", ""))])
		return null
	s.deeds.join_slot(0)
	s.quest_board.on_sync({})
	return s


## The state of the roads, for a session with no walked valley round it: `s.road_gate = roads.why`. (A lambda of the test's own
## SceneTree there outlives the engine's libraries and corrupts the heap at exit.)
class Roads extends RefCounted:
	var shut := true

	func why() -> String:
		return "shut" if shut else ""
