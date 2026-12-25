extends RefCounted
## Cloud Z: New Journey with every lane's system on, for the merged-tree checks (test_z_*). Not a test: preload it.
##
##   const ZJ := preload("res://tests/z/z_journey.gd")
##   var j := await ZJ.begin(self, "tag")    # {ok, launcher, v, tmp, overrides, error}; walk/press with LifeJourney
##
## The world rules are picked in the wizard as the option buttons pick them (schema_config.set_knob): needs full
## (lane N), crafting deep (lane W); politics and economy stay living (New Journey's own defaults).

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const ALL_ON := {"player.needs": "full", "crafting.complexity": "deep"}


static func begin(tree: SceneTree, tag: String, preset := "old_empire", seed_val := 11, family := "market_craft",
		knobs: Dictionary = ALL_ON) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("z_tmp_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(tree, tmp, tag)
	for _i in 3:
		await tree.process_frame
	var menu := launcher.menu_node
	menu.select_preset(preset)       # a preset sets the rules afresh, so the rules are picked after it
	menu.set_world_seed(seed_val)
	var refused: Array = []
	for k: String in knobs:
		var r: Dictionary = menu.schema_config.set_knob(k, knobs[k])
		if not bool(r.get("ok", false)):
			refused.append(k)
	var j: Dictionary = _wizard_rest(launcher, family)
	for _i in 4:
		await tree.process_frame
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null or not refused.is_empty():
		return {"ok": false, "launcher": launcher, "v": v, "error": "%s refused=%s" % [String(j.get("error", "no valley")), str(refused)]}
	return {"ok": true, "launcher": launcher, "v": v, "tmp": tmp, "journey": j,
		"overrides": ((j.get("cfg", {}) as Dictionary).get("overrides", {}) as Dictionary)}


## The wizard after preset, seed and rules (FD.wizard_journey's own steps): watch, start settlement, background.
static func _wizard_rest(launcher: RealmLauncher, family: String) -> Dictionary:
	var menu := launcher.menu_node
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return {"ok": false, "error": "watch world: " + String(booted.get("error", ""))}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	if roster.is_empty():
		return {"ok": false, "error": "empty roster"}
	var sid := int((roster[0] as Dictionary)["id"])
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	var bg_id := ""
	var bgs: Array = gen.get("backgrounds", []) as Array
	for bg: Dictionary in bgs:
		if String(bg.get("archetype", "")) == family:
			bg_id = String(bg["id"])
			break
	if bg_id == "" and not bgs.is_empty():
		bg_id = String((bgs[0] as Dictionary)["id"])
	if bg_id == "":
		return {"ok": false, "error": "no background"}
	menu.spawn_picker.select_background(0, bg_id)
	var cfg := menu.launch_new_world()
	return {"ok": bool(cfg.get("ok", false)), "cfg": cfg, "sid": sid, "bg_id": bg_id, "error": String(cfg.get("error", ""))}
