extends SceneTree
## A landed blow as the player sees it, from the real valley through the game's own third-person camera: a light and a heavy
## blow at a man, one picture per frame while anything of the hit is in the air. Needs a window.
##   godot --path game --fixed-fps 60 --script res://tools/combat_anim/blow_film.gd -- out=<dir> [arm=arming_sword] [hour=11] [barrow=1]
## barrow=1: afterwards the hero's bier in the barrow (valley seed 11), before it and from behind its stone, in both views.
var _out := "user://blow_film"
var _arm := "arming_sword"
var _hour := 11.0
var _barrow := false


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("arm="):
			_arm = a.substr(4)
		elif a.begins_with("hour="):
			_hour = float(a.substr(5))
		elif a == "barrow=1":
			_barrow = true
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
	if _barrow:
		lv.valley_seed = 11
	lv.enable_autosave = false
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
	pc.set_view(&"tp")
	pc.cam_yaw = 0.0
	pc.cam_pitch = -0.12
	var vfx: CombatFeedbackVfx = lv.combat_feedback_vfx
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
			"gear_kit": &"outlaw", "archetype": "falchion", "material_tier": "iron", "shield_kind": "", "armor_dr": 0.1, "impact_material": "flesh", "hp": 200.0, "poise": 30.0,
			"attack_damage": 0.1, "attack_poise": 0.1, "windup_sec": 30.0, "active_sec": 0.15, "recover_sec": 0.6, "guard_break": false, "move_speed": 0.0, "hostile": true, "pos": at,
			"patrol_points": [at], "person_seed": 77, "loot_index": 0, "with_trail": false, "side": "b", "friendly": false, "brain_id": "bandit_skirmisher"})
		lv.world.teleport_player(a, at + Vector3(0.0, 0.3, 1.55))
		a.face_yaw = PI
		a.rotation.y = PI
		await _wait(90)
		a.vitals.stamina = a.vitals.max_stamina
		var hp := float(man.hp)
		a.command(&"attack_press", {"dir": &"right"})
		var n := 0
		for i in 150:
			man["blocking"] = false
			await process_frame
			if i == (48 if heavy else 2):
				a.command(&"attack_release", {})
			if vfx.live_cube_count() > 0 and n < 40:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [_out, part, n], 0.92)
				n += 1
		print("BLOW_FILM %s %s: %d pictures, health %.0f to %.0f, he stands at %s, the hero at %s; struck %s, %.1f, %s; %.1f m from the next body" % [_arm, part, n, hp, float(man.hp), man.pos, a.global_position,
			lv.last_combat_hit.get("target_id", ""), float(lv.last_combat_hit.get("damage", 0.0)), lv.last_combat_hit.get("impact_material", ""), room])
		man["hp"] = 0.0
	if _barrow:
		await _bier(lv)
	quit()


func _bier(lv: LivingValley) -> void:
	lv.action_toggle_dungeon()
	await _wait(60)
	var b: DungeonBestiary = lv.world.dungeon_bestiary
	for rec: Dictionary in b.occupants:
		rec.hold_t = 1e9
		rec.alive = false                    # (nobody to walk into the picture)
	var bier: Dictionary = ((lv.world.dungeon_built.plan as DungeonGrammar.Plan).rooms[&"hero_room"] as Dictionary).bier
	var org: Vector3i = (lv.world.dungeon_built as Dictionary).get("origin", Vector3i.ZERO)
	var at := Vector3((bier["at"] as Vector3i) - org)
	var toward := Vector3(bier["toward"] as Vector3i)
	var right := Vector3(bier["right"] as Vector3i)
	var stone := b.cell_to_world(at + toward * 17.0)
	for row: Array in [["before", at - toward * 52.0 + right * 8.0], ["side", at + toward * 4.0 + right * 60.0], ["behind_near", at + toward * 29.0 + right * 6.0], ["behind_corner", at + toward * 27.0 - right * 44.0], ["behind_far", at + toward * 74.0 + right * 6.0]]:
		var w := b.cell_to_world(row[1] as Vector3)
		lv.world.teleport_player(lv.player_actor, w + Vector3(0.0, 0.15, 0.0))
		var d := stone - w
		if String(row[0]) == "behind_corner":
			d = b.cell_to_world(at + toward * 27.0 + right * 44.0) - w      # along the new ground
		lv.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
		lv.player_ctrl.cam_pitch = -0.22
		lv.player_actor.face_yaw = atan2(d.x, d.z)
		lv.player_actor.rotation.y = lv.player_actor.face_yaw
		for v: StringName in [&"fp", &"tp"]:
			lv.player_ctrl.set_view(v)
			await _wait(50)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/bier_%s_%s.jpg" % [_out, row[0], v], 0.92)
		print("BLOW_FILM bier %s: meant %s, he stands at %s" % [row[0], w.snappedf(0.01), lv.player_actor.global_position.snappedf(0.01)])
