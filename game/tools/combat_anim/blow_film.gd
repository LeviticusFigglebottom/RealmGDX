extends SceneTree
## A landed blow as the player sees it, from the real valley through the game's own third-person camera: a light and a heavy
## blow at a man, one picture per frame while anything of the hit is in the air. Needs a window.
##   godot --path game --fixed-fps 60 --script res://tools/combat_anim/blow_film.gd -- out=<dir> [arm=arming_sword] [hour=11] [gore=low] [mat=flesh] [view=tp]
var _out := "user://blow_film"
var _arm := "arming_sword"
var _hour := 11.0
var _gore := "low"
var _mat := "flesh"
var _view := &"tp"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("arm="):
			_arm = a.substr(4)
		elif a.begins_with("hour="):
			_hour = float(a.substr(5))
		elif a.begins_with("gore="):
			_gore = a.substr(5)
		elif a.begins_with("mat="):
			_mat = a.substr(4)
		elif a.begins_with("view="):
			_view = StringName(a.substr(5))
	_main.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _main() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("blow_film: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	root.add_child(lv)
	await _wait(150)
	var pc := lv.player_ctrl
	pc.input_enabled = false
	lv.set_live_weather("clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	lv.atmosphere_rig.set_hour(_hour, true)
	var a := lv.player_actor
	var yard: Dictionary = (lv.world.get_combat_anchors() as Dictionary).get("village_training_yard", {})
	var c: Vector3 = yard.get("center", Vector3(34.0, 0.0, 16.0))
	lv.action_equip_weapon_in_slot(2, _arm, "steel")
	lv.action_select_weapon_slot(2)
	pc.set_view(_view)
	lv.prefs_store.set_pref(lv.local_slot, "gameplay.gore", _gore)
	pc.cam_yaw = 0.0
	pc.cam_pitch = -0.12
	var vfx: CombatFeedbackVfx = lv.combat_feedback_vfx
	var bow := _arm.contains("bow")
	for heavy: bool in [false, true]:
		var part := "heavy" if heavy else "light"
		# The place in the yard farthest from its straw men, or the blade finds one of them.
		var at := c
		var room := 0.0
		for k in 48:
			var p := c + Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0)) * (1.5 + 1.5 * float(k / 16))
			var d := INF
			for row: Dictionary in lv.combat_encounters.get_lock_on_candidates(lv.local_slot, false):
				d = minf(d, Vector2((row["point"] as Vector3).x - p.x, (row["point"] as Vector3).z - p.z).length())
			if d > room:
				room = d
				at = p
		at.y = float(lv.world.ground_y_at(at.x, at.z))
		var man: Dictionary = lv.combat_encounters.spawn_battle_fighter({"id": "film_" + part, "display_name": "", "kind": "bandit", "faction": "wild_highwaymen", "role": &"bandit",
			"gear_kit": &"outlaw", "archetype": "falchion", "material_tier": "iron", "shield_kind": "", "armor_dr": 0.1, "impact_material": _mat, "hp": 200.0, "poise": 30.0,
			"attack_damage": 0.1, "attack_poise": 0.1, "windup_sec": 30.0, "active_sec": 0.15, "recover_sec": 0.6, "guard_break": false, "move_speed": 0.0, "hostile": true, "pos": at,
			"patrol_points": [at], "person_seed": 77, "loot_index": 0, "with_trail": false, "side": "b", "friendly": false, "brain_id": "bandit_skirmisher"})
		lv.world.teleport_player(a, at + Vector3(0.0, 0.3, 5.0 if bow else 1.55))
		a.face_yaw = PI
		a.rotation.y = PI
		await _wait(90)
		a.vitals.stamina = a.vitals.max_stamina
		var hp := float(man.hp)
		if bow:
			lv.action_fire_recurve_bow(1.0 if heavy else 0.5)
		else:
			a.command(&"attack_press", {"dir": &"right"})
		var n := 0
		for i in 150:
			man["blocking"] = false
			await process_frame
			if not bow and i == (48 if heavy else 2):
				a.command(&"attack_release", {})
			if vfx.live_cube_count() > 0 and n < 40:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [_out, part, n], 0.92)
				n += 1
		print("BLOW_FILM %s %s: %d pictures, health %.0f to %.0f, he stands at %s, the hero at %s; struck %s, %.1f, %s; %.1f m from the next body" % [_arm, part, n, hp, float(man.hp), man.pos, a.global_position,
			lv.last_combat_hit.get("target_id", ""), float(lv.last_combat_hit.get("damage", 0.0)), lv.last_combat_hit.get("impact_material", ""), room])
		man["hp"] = 0.0
	quit()
