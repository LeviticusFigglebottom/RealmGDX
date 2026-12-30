extends SceneTree
## Whose weapon fell (QA playtest 2, row 5: "You let the iron falchion fall. Press E to take it up." when an outlaw
## dropped his). In the live valley, each outlaw at the crag struck down by the encounters' own blow:
##   DW1  nothing is said of his weapon: it is still in his hand (lead, 12-29: "lies on the ground" was false)
##   DW3  his purse lies still on the ground beside him, a hand wide; planted, the old bundle over him is caught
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


## "" when the purse is small, still, on the ground and clear of his trunk; else what is wrong.
func _beside(purse: Node3D, body: EncounterActor, was: Vector3) -> String:
	var bad := PackedStringArray()
	if not purse.position.is_equal_approx(was):
		bad.append("it moves")
	var mi := purse.get_child(0) as MeshInstance3D
	var wide := mi.mesh.get_aabb().size.x * mi.scale.x
	if wide > 0.16:
		bad.append("%.2f m wide" % wide)
	var over := purse.position.y - lv.combat_encounters._ground_y(purse.position.x, purse.position.z)
	if over > 0.05:
		bad.append("%.2f m over the ground" % over)
	for bone: StringName in [&"hips", &"torso", &"head"]:
		var b := body.rig.bones.get(bone) as Node3D
		if b != null and Vector2(b.global_position.x - purse.position.x, b.global_position.z - purse.position.z).length() < 0.3:
			bad.append("on his %s" % bone)
	return ", ".join(bad)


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
		var before := _newest()
		for _k in 20:
			if not bool(t["alive"]):
				break
			ce._apply_damage_to_target(t, {"damage": 500.0, "attacker_pos": lv.player_actor.global_position})
		var body := t["actor"] as EncounterActor
		_ok("DW1", _said.size() == 1 and _said[0] == before and body.weapon != null and body.weapon.is_visible_in_tree(),
			"%s is down: his weapon is in his hand and nothing is said of it" % String(t["display_name"]), str(_said))
		var purse := ce._loot_drops[-1]["node"] as Node3D
		if purse == null:                    # no pictures are built without a window: laid down here as the encounters lay it
			purse = Node3D.new()
			lv.add_child(purse)
			purse.add_child(ValleyGear.bundle_mesh(ValleyCombatEncounters.PURSE_CELL_M))
			purse.position = ce._purse_spot(ce._loot_drops[-1]["pos"], body.global_position - lv.player_actor.global_position)
		var was := purse.position
		for _k in 90:
			await physics_frame
		var good := _beside(purse, body, was)
		purse.position = (t["pos"] as Vector3) + Vector3(0.0, 0.36, 0.0)
		(purse.get_child(0) as Node3D).scale = Vector3.ONE * 64.0 / 24.0
		_ok("DW3", good == "" and _beside(purse, body, was) != "", "his purse lies beside him", "%s; planted: %s" % [good, _beside(purse, body, was)])
	lv._on_loot_dropped({"archetype": "arming_sword", "material_tier": "steel"})
	var own := ""
	for _k in 600:                                    # (the news waits its turn behind what is being read)
		for l: String in lv.hud._status_toast_lbl.text.split("\n"):
			if l.begins_with("You let the"):
				own = l
		if own != "":
			break
		await physics_frame
	_ok("DW2", own.begins_with("You let the steel arming sword fall. Press ") and own.ends_with(" to take it up."), "the hero's own weapon is told as his, with its key", own)
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	for _i in 3:
		await process_frame
	print("DROP WORDS: %d passed, %d failed" % [_p, _f])
	quit(_f)
