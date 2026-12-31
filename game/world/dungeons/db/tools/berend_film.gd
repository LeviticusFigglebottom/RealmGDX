extends "res://scenes/valley/tests/test_db_barrow_e2e.gd"
## Pictures of the Lamplit Howe: its mouth with the cart and the casks on the country's ground, the lantern before it at dusk, Berend by
## his wall, his name on it, and what he says (where TalkScenes is in the tree). OUT: the folder.


func _shot(nm: String) -> void:
	await p.frames(30)
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_jpg(OS.get_environment("OUT").path_join("howe_%s.jpg" % nm), 0.86)
	print("SHOT %s prompt '%s' at %s, page: %s" % [nm, p.hud_prompt(), _me(), p.screen_text(260).replace("\n", " / ")])


func _run() -> void:
	root.size = Vector2i(1280, 720)
	OS.set_environment("REALM_REGION", "")
	p = QP.new(self, "howe_film")
	if not await p.boot(false, "old_empire", journey):
		quit(1)
		return
	lv = p.v
	await _answer_the_road()
	var m: Dictionary = (load("res://world/dungeons/db/howe_light.gd") as GDScript).call(&"mouth_of", lv)
	print("MOUTH ", m, " site ", HoweKeeper.site_of(lv.session))
	if m.is_empty():
		quit(1)
		return
	var at: Vector3 = (m.at as Vector3) + (m.out as Vector3) * 13.0
	at.y = lv.world.ground_y_at(at.x, at.z) + 0.3
	lv.world.teleport_player(lv.player_actor, at)
	await p.set_down(40.0)
	await p.frames(60)
	for foe: Dictionary in p.foes():
		print("FOE ", foe.get("name", foe.get("id", "")))
	p.look_at(m.at)
	await _shot("mouth")
	var side := Vector3((m.out as Vector3).z, 0.0, -(m.out as Vector3).x)
	for k: float in [1.0, -1.0]:
		var b: Vector3 = (m.at as Vector3) + (m.out as Vector3) * 9.0 + side * 6.0 * k
		b.y = lv.world.ground_y_at(b.x, b.z) + 0.3
		lv.world.teleport_player(lv.player_actor, b)
		await p.frames(20)
		p.look_at((m.at as Vector3) + (m.out as Vector3) * 5.0)
		await _shot("mouth_side%d" % int(k))
	var by := await p.go((m.at as Vector3) + (m.out as Vector3) * 1.0, 1.2, false)
	p.look_at(m.at)
	await p.frames(12)
	print("DOWN by ", by, " prompt ", p.hud_prompt())
	await p.key("E")
	await p.frames(90)
	var k: HoweKeeper = null
	for st: Dictionary in lv.world.site_dungeons.slots.values():
		if st.get("keeper", null) is HoweKeeper:
			k = st.keeper
	print("KEEPER ", k != null, " in ", lv._in_dungeon)
	if k == null:
		quit(1)
		return
	var him := k.get_node(^"Berend") as Node3D
	for o: Dictionary in (lv.world.site_dungeons.state(k.slot).bestiary as DungeonBestiary).occupants:
		o.hold_t = 1.0e9
	var into := him.global_transform.basis.z
	for shot: Array in [["berend_far", 5.0], ["berend", 2.6]]:
		lv.player_actor.global_position = him.global_position + into * float(shot[1]) + Vector3(0.0, 0.1, 0.0)
		p.look_at(him.global_position + Vector3.UP)
		await _shot(String(shot[0]))
	await p.key("E")
	await _shot("talk")
	await p.key("1")
	await _shot("talk2")
	p.close_all()
	lv.player_actor.global_position = k.mark + into * 0.9 + Vector3(0.0, 0.1, 0.0)
	p.look_at(k.mark)
	await _shot("wall")
	await p.key("E")
	await _shot("wall_read")
	quit(0)
