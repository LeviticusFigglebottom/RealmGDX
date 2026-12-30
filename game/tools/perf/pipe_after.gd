extends RefCounted
## After the road (long_ride.gd pipes=1): a first spell, a first fight with all the blood there is, a first door into a dungeon and its first
## stretch. PerfPipeNamer (pipe_namer.gd) prints what each had to build at the moment of drawing.

## The two of tests/life/life_journey.gd it needs: the exported game has no tests.
class LJ:
	static func ground(v: LivingValley, p: Vector3) -> Vector3:
		return Vector3(p.x, float(v.world.ground_y_at(p.x, p.z)) + 0.1, p.z)

	static func face(v: LivingValley, to: Vector3) -> void:
		var p := v.player_actor.global_position
		v.player_actor.face_yaw = atan2(to.x - p.x, to.z - p.z)
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI


static func _look_round(t: SceneTree, lv: LivingValley, secs: float) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		lv.player_ctrl.cam_yaw += 0.03
		await t.process_frame


## The same standing picture with the project's samples told as they are and as they were not: only the pipelines may part, not a pixel.
static func _pictures(t: SceneTree) -> void:
	const K := "rendering/anti_aliasing/quality/msaa_3d"
	var was: Variant = ProjectSettings.get_setting(K)
	t.paused = true
	Engine.time_scale = 0.0
	for i in 90:
		await t.process_frame
	var pics: Array[Image] = []
	var other := 0 if int(was) != 0 else t.root.msaa_3d
	for v: Variant in [was, was, other, was]:
		ProjectSettings.set_setting(K, v)
		for i in 40:
			await t.process_frame
		await RenderingServer.frame_post_draw
		pics.append(t.root.get_texture().get_image())
	for i in [1, 2, 3]:
		var a := pics[0].get_data()
		var b := pics[i].get_data()
		var n := 0
		var most := 0
		for k in a.size():
			var d := absi(a[k] - b[k])
			n += int(d > 0)
			most = maxi(most, d)
		print("AFTER picture %d (setting %s) against picture 0 (setting %s, view %d samples): %d of %d values differ, most by %d of 255" % [i, [was, was, other, was][i], was, t.root.msaa_3d, n, a.size(), most])
	pics[0].save_png("user://pic_a.png")
	pics[2].save_png("user://pic_b.png")
	Engine.time_scale = 1.0
	t.paused = false


static func run(t: SceneTree, lv: LivingValley, slot: int, namer: Node) -> void:
	namer.set(&"tag", "dismount")
	var vm: Object = ValleyMounts.of(lv)
	print("AFTER dismount %s" % [vm.call(&"dismount", slot, true)])
	await t.call("_seconds", 3.0)
	namer.set(&"tag", "picture")
	await _pictures(t)
	namer.set(&"tag", "spell")
	for n: int in [0, 1, 2, 3]:
		print("AFTER select %d %s" % [n, lv.action_select_spell(n)])
		await t.call("_seconds", 0.5)
		var b := lv.action_cast_spell_bolt(1.0)
		print("AFTER bolt %d %s %s" % [n, b.get("ok"), str(b.get("error", b.get("reason", "")))])
		await t.call("_seconds", 2.5)
	namer.set(&"tag", "fight")
	lv.prefs_store.set_pref(slot, "gameplay.gore", "full")
	var enc := lv.combat_encounters
	var at := lv.player_actor.global_position
	for k in 3:
		var way := Vector3(sin(TAU * k / 3), 0.0, cos(TAU * k / 3))
		enc.spawn_battle_fighter({"id": "pa_%d" % k, "display_name": "Outlaw", "kind": "bandit", "faction": "x", "archetype": ["arming_sword", "ash_spear", "flanged_mace"][k],
			"material_tier": "iron", "shield_kind": "", "hp": 60.0, "poise": 30.0, "armor_dr": 0.0, "attack_damage": 4.0, "attack_poise": 1.0,
			"windup_sec": 0.45, "active_sec": 0.15, "recover_sec": 0.5, "move_speed": 3.0, "pos": LJ.ground(lv, at + way * 3.0), "side": "b",
			"brain_id": "bandit_skirmisher", "with_trail": true})
		var man: Dictionary = enc._fighters[-1]
		man["aggro"] = true
		man["state"] = "chase"
	var end := Time.get_ticks_msec() + 25000
	var blows := 0
	while Time.get_ticks_msec() < end:
		var a := lv.player_actor
		a.vitals.hp = a.vitals.max_hp
		a.vitals.stamina = a.vitals.max_stamina
		if not a.fsm.is_attack() and not enc._fighters.is_empty():
			LJ.face(lv, enc._fighters[-1 - blows % enc._fighters.size()]["pos"])
			Input.action_press(&"attack")
			for i in 3:
				await t.process_frame
			Input.action_release(&"attack")
			blows += 1
		for i in 6:
			await t.process_frame
	print("AFTER fight: %d blows, hp left %s" % [blows, enc._fighters.map(func(f: Dictionary) -> Variant: return f.get("hp"))])
	var world: ValleyWorld = lv.world
	for e: Dictionary in world.region.design.entrances:
		var ds := int(e["slot"])
		if not world.prefetch_site_dungeon(ds):
			continue
		var m: Vector2 = e["mouth"]
		namer.set(&"tag", "before the door")
		world.teleport_player(lv.player_actor, Vector3(m.x, world.ground_y_at(m.x, m.y) + 0.4, m.y))
		await t.call("_until", func() -> bool: return world.region.collision_live(m.x, m.y) and not world.is_held(lv.player_actor), 60.0)
		await _look_round(t, lv, 5.0)
		namer.set(&"tag", "dungeon behind the card")
		print("AFTER door %s %s" % [e["id"], SettlementEntrances.of(lv).enter(e)])
		await t.call("_until", func() -> bool: return lv._in_dungeon and not SiteDescent.is_waiting(lv), 90.0)
		namer.set(&"tag", "dungeon")
		await _look_round(t, lv, 12.0)
		print("AFTER in the dungeon: %s" % lv._in_dungeon)
		break
	namer.call(&"say")
