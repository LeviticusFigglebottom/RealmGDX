extends SceneTree
## Whose weapon fell (QA playtest 2, row 5: "You let the iron falchion fall. Press E to take it up." when an outlaw
## dropped his). In the live valley, each outlaw at the crag struck down by the encounters' own blow:
##   DW1  his weapon's fall is told as his: that it lies there; never "you", never a key to press
##   DW2  the hero's own weapon, let fall, is still told as his own, with the key that takes it up
##   godot --headless --path game --script res://scenes/valley/tests/test_drop_words.gd   (exit = failures)

var _p := 0
var _f := 0
var lv: LivingValley
var _said: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _hear(_info: Dictionary) -> void:
	_said.append(_newest())


## The HUD keeps the last few notices, the newest on top: what it says now is the first line.
func _newest() -> String:
	return lv.hud._status_toast_lbl.text.get_slice("\n", 0)


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var base := OS.get_user_data_dir().path_join("test_drop_words")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	for _i in 6:
		await physics_frame
		await process_frame
	var ce := lv.combat_encounters
	ce.loot_dropped.connect(_hear)        # after the valley's own listener: what the HUD says of it
	for id: String in ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"]:
		var t: Dictionary = ce._targets_by_id[id]
		t["blocking"] = false
		_said.clear()
		for _k in 20:
			if not bool(t["alive"]):
				break
			ce._apply_damage_to_target(t, {"damage": 500.0, "attacker_pos": lv.player_actor.global_position})
		var line := _said[0] if _said.size() == 1 else ""
		_ok("DW1", line.contains(String(t["archetype"]).replace("_", " ")) and line.contains("lies on the ground") and not line.contains("You") and not line.contains("Press"),
			"%s is down: his weapon lies there" % String(t["display_name"]), str(_said))
	lv._on_loot_dropped({"archetype": "arming_sword", "material_tier": "steel"})
	var own := _newest()
	_ok("DW2", own.begins_with("You let the steel arming sword fall. Press ") and own.ends_with(" to take it up."), "the hero's own weapon is told as his, with its key", own)
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	for _i in 3:
		await process_frame
	print("DROP WORDS: %d passed, %d failed" % [_p, _f])
	quit(_f)
