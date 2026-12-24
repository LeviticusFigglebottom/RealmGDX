extends SceneTree
## QA playtest 2: sentences of the notes for players, tried by keys. what=barrow: walks to the hero's room fighting, then
## what stands there, what can be read and opened, what he gets. what=come: stands still inside the first room that holds
## foes' sight and waits: does anybody come? what=title: which worlds and ways to begin New Journey offers.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func said(n0: int) -> String:
	return str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))


func _run() -> void:
	var what := "barrow"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("what="):
			what = s.trim_prefix("what=")
	p = PT.new(self, "notes_" + what)
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	if what == "title":
		var menu: Node = (p.j.launcher as RealmLauncher).menu_node
		for n: Node in menu.find_children("Experience_*", "Button", true, false) + menu.find_children("RealmCard_*", "PanelContainer", true, false):
			var t: Array = n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
			print("[notes] offered: %s %s" % [n.name, str(t)])
		quit(0)
		return
	var mouth: Vector3 = p.v.world.world_pos(Vector3(p.v.world.anchors.get("barrow_mouth", p.v.world.anchors.dungeon_portal)))
	await p.go(mouth, 2.0)
	await p.key("E")
	await p.idle(2.0)
	var b: DungeonBestiary = p.v.world.dungeon_bestiary
	var a := p.v.player_actor
	print("[notes] below %s, %d live here" % [str(p.v._in_dungeon), b.alive_count()])
	if what == "sight":
		var hero0: Vector3 = p.v.world.dungeon_hero_world()
		var seen_at := -1.0
		for _k in 60:
			var f := p.nearest_foe(14.0)
			if not f.is_empty():
				var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, 1.5, 0), (f["pos"] as Vector3) + Vector3(0, 1.0, 0), 1)
				if p.v.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					seen_at = a.global_position.distance_to(f["pos"])
					print("[notes] in plain sight of %s, %.1f m; now he stands still" % [f["name"], seen_at])
					break
			var w := b.paths.way(b.world_to_cell(a.global_position), b.world_to_cell(hero0))
			if w.size() < 4:
				break
			await p.walk_keys(b.cell_to_world(Vector3(w[mini(7, w.size() - 1)])), 0.8, 3.0)
		var t9 := Time.get_ticks_msec()
		var hp9 := a.hp
		var close := 99.0
		while Time.get_ticks_msec() - t9 < 60000 and a.hp >= hp9:
			await p.idle(0.5)
			var n := p.nearest_foe(60.0)
			if not n.is_empty():
				close = minf(close, a.global_position.distance_to(n["pos"]))
		print("[notes] after %.0f s: nearest came to %.1f m, hp %.0f -> %.0f" % [(Time.get_ticks_msec() - t9) / 1000.0, close, hp9, a.hp])
		quit(0)
		return
	if what == "come":
		var rm: Dictionary = p.v.world.dungeon_built.plan.rooms["room_2"]
		var c := b._stand_at(Vector3((rm.lo.x + rm.hi.x) / 2, rm.floor_y, (rm.lo.z + rm.hi.z) / 2))
		await along(b, b.cell_to_world(Vector3(c)), 40.0)
		var from := {}
		for r: Dictionary in p.foes():
			from[r.id] = a.global_position.distance_to(r.pos)
		var t := Time.get_ticks_msec()
		var hp := a.hp
		while Time.get_ticks_msec() - t < 90000 and a.hp >= hp:
			await p.idle(1.0)
		for r: Dictionary in p.foes():
			if from.has(r.id) and float(from[r.id]) < 60.0:
				print("[notes] %s (%s): %.0f m off, after %.0f s of standing still %.0f m" % [r.id, r.name, from[r.id], (Time.get_ticks_msec() - t) / 1000.0, a.global_position.distance_to(r.pos)])
		print("[notes] first blood after %.0f s, hp %.0f" % [(Time.get_ticks_msec() - t) / 1000.0, a.hp])
		quit(0)
		return
	var hero: Vector3 = p.v.world.dungeon_hero_world()
	for _k in 14:
		var out := await along(b, hero, 60.0)
		if out == "fight":
			var r2 := await p.duel("guard", 60.0, "in the barrow (start)", 9.0)
			print("[notes] fight: hp %d -> %d, kills %d" % [r2.hp0, r2.hp1, r2.kills])
		elif out == "there":
			break
		if a.is_down():
			await p.idle(8.0)
			await p.close_all()
	print("[notes] in the hero's room at %s, alive %d, hp %.0f" % [str(a.global_position), b.alive_count(), a.hp])
	var tried := {}
	for off: Vector3 in [Vector3(0, 0, 0), Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2), Vector3(3.5, 0, 0), Vector3(-3.5, 0, 0), Vector3(0, 0, 3.5), Vector3(0, 0, -3.5), Vector3(3, 0, 3), Vector3(-3, 0, 3), Vector3(3, 0, -3), Vector3(-3, 0, -3), Vector3(-5.5, 0, 2.5), Vector3(5.5, 0, 2.5), Vector3(-5.5, 0, -2.5), Vector3(5.5, 0, -2.5)]:
		await p.walk_keys(hero + off, 0.6, 5.0)
		await p.idle(0.3)
		var h := p.hud_prompt()
		if h != "" and not tried.has(h) and not h.containsn("climb"):
			tried[h] = true
			var n0 := p.toasts.size()
			var it0 := p.items()
			var c0 := p.purse()
			await p.key("E")
			await p.idle(1.5)
			print("[notes] '%s': card %s %s | told %s | purse %+d | pack %s" % [h, p.card_text().left(400), str(p.card_ids()), said(n0), p.purse() - c0, PT._dict_diff(it0, p.items())])
			var ids := p.card_ids()
			if ids.size() > 0 and ids[0] != "leave":
				await p.press_card(ids[0])
				await p.idle(1.0)
				print("[notes]    click '%s': %s | told %s | purse %+d | pack %s" % [ids[0], p.card_text().left(300), said(n0), p.purse() - c0, PT._dict_diff(it0, p.items())])
			await p.close_all()
	print("[notes] words in the hero's room: %s" % str(tried.keys()))
	quit(0)


## Along the level's own way with W held; "there", "fight" when somebody hostile is near, "stuck".
func along(b: DungeonBestiary, to: Vector3, max_s: float) -> String:
	var a := p.v.player_actor
	var t := Time.get_ticks_msec()
	var way := b.paths.way(b.world_to_cell(a.global_position), b.world_to_cell(to))
	for cell: Variant in way:
		if Time.get_ticks_msec() - t > int(max_s * 1000.0) or a.is_down():
			return "stuck"
		if not p.nearest_foe(5.0).is_empty():
			return "fight"
		await p.walk_keys(b.cell_to_world(Vector3(cell)), 0.8, 3.0)
	return "there"
