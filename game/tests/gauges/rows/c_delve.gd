extends "res://tests/gauges/rows/c_base.gd"
## Rows O11 G095 G103 G097: with a bow at a room asleep in one of the country's own dungeons, by the attack button: an arrow into the
## wall beside them, then one into a body. Who wakes? Then an axe at a shut door and at crates and barrels. HARNESS: set down before the
## mouth and, below, at a place with a clear line to a sleeper; bow and axe given; health kept. CONTROL: ten seconds of standing there without a
## shot must wake nobody (else the place says nothing); BWR's fault (DungeonBestiary.planted_deaf) must leave the neighbours asleep.


func _run() -> void:
	if not await begin("c_delve"):
		quit(1)
		return
	var rd := ValleySiteDungeons.new(w)
	var doors: Array = []
	for e: Dictionary in w.region.design.entrances:
		var s := int(e.get("slot", 0))
		var site := rd.site_for_slot(s) if s > 0 else {}
		if site.is_empty():
			continue
		var on0 := 0
		for pk: Dictionary in (site.plan.occupants as Dictionary).get("packs", []):
			on0 += int(int(pk.get("level", 0)) == 0)
		if on0 >= 2:
			doors.append([(e.mouth as Vector2).length(), e])
	doors.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	fed = true
	var done := 0
	for d: Array in doors:
		if done >= 2:
			break
		if await one_site(d[1]):
			done += 1
	fin()


func one_site(e: Dictionary) -> bool:
	var m: Vector2 = e.mouth
	var od: Vector2 = e.get("out", (m - (e.pos as Vector2)).normalized())
	await down(ground(m + od * 7.0))
	for _t in 6:
		await p.walk_keys(Vector3(m.x, 0, m.y), 1.0, 6.0)
		p.look_at(Vector3(m.x, me().global_position.y, m.y))
		await p.idle(0.5)
		await p.key("E")
		for _w in 60:
			await p.idle(0.5)
			if p.v._in_dungeon or p.v._is_any_modal_open():
				break
		if p.v._in_dungeon:
			break
		await p.close_all()
	if not p.v._in_dungeon:
		say("O11", "did not get in at %s" % str(e.get("id", "")))
		return false
	await p.idle(4.0)
	await p.close_all()
	var b := p.v._melee_foes() as DungeonBestiary
	if b == null:
		say("O11", "no bestiary here")
		return false
	say("O11", "below in %s, %d bodies, asleep %d" % [p.v.dungeon_place_name(), b.occupants.size(), b.occupants.filter(func(o: Dictionary) -> bool: return bool(o.alive) and not bool(o.awake)).size()])
	await arm("wpn.ranged.longbow")
	await view(&"fp")
	var tried := 0
	for planted: bool in [false, true]:
		for o: Dictionary in b.occupants:
			if not bool(o.alive) or bool(o.awake) or bool(o.get("lurk", false)):
				continue
			var by: Array = b.occupants.filter(func(x: Dictionary) -> bool: return x != o and bool(x.alive) and not bool(x.awake) and not bool(x.get("lurk", false)) and b.cell_to_world(x.cell).distance_to(b.cell_to_world(o.cell)) < 8.5 and not b.parted(Vector3(o.cell), Vector3(x.cell)))
			if by.is_empty():
				continue
			var spot := Vector3.INF
			var at := b.cell_to_world(o.cell)
			for id in b.paths.graph.get_point_ids():
				var c := b.paths.graph.get_point_position(id)
				var q := b.cell_to_world(c)
				var dd := q.distance_to(at)
				if dd > 7.5 and dd < 15.0 and absf(q.y - at.y) < 1.0 and not b.parted(c, Vector3(o.cell)):
					var ray := PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.5, 0), at + Vector3(0, 0.6, 0), 1)
					if p.v.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() and (spot == Vector3.INF or dd > spot.distance_to(at)):
						spot = q
			if spot == Vector3.INF:
				continue
			w.teleport_player(me(), spot + Vector3(0, 0.1, 0))
			p.look_at(at)
			await p.idle(0.3)
			var all: Array = [o] + by
			var sleep := func() -> String: return str(all.map(func(x: Dictionary) -> String: return "%s %s%s" % [x.display_name, "awake" if bool(x.awake) else "asleep", ", called" if int(x.get("called_slot", -1)) >= 0 else ""]))
			await p.idle(6.0)
			if all.any(func(x: Dictionary) -> bool: return bool(x.awake)):
				say("O11", "CONTROL at %.0f m somebody woke without a shot, another place" % spot.distance_to(at))
				continue
			var side := (at - spot).normalized().cross(Vector3.UP)
			if not planted:
				await shoot_at(at + Vector3(0, 1.0, 0) + side * 1.6)
				await p.idle(3.0)
				say("O11", "a MISS 1.6 m beside %s from %.0f m: after 3 s %s" % [o.display_name, spot.distance_to(at), sleep.call()])
			if bool(o.awake):
				continue
			DungeonBestiary.planted_deaf = planted
			var hp0: float = (o.ai as MonsterAI).hp
			await shoot_at(at + Vector3(0, maxf(0.35, float(o.height_m) * 0.55 if float(o.height_m) > 0.0 else 0.9), 0))
			await p.idle(3.0)
			DungeonBestiary.planted_deaf = false
			say("O11", "%sa HIT asked at %s: health %.0f -> %.0f; after 3 s %s" % ["PLANTED deaf: " if planted else "", o.display_name, hp0, (o.ai as MonsterAI).hp, sleep.call()])
			tried += 1
			break
	if tried == 0:
		say("O11", "no pair of sleepers with a clear line here")
	await breaks()
	return tried > 0


func shoot_at(at: Vector3) -> void:
	await rested()
	await aim(at)
	p.mouse(MOUSE_BUTTON_LEFT, true)
	for i in 72:
		await physics_frame
		if i % 8 == 0:
			await aim(at)
	p.mouse(MOUSE_BUTTON_LEFT, false)


## An axe at the nearest standing things with a name of door, crate, barrel, chest: does any go?
func breaks() -> void:
	await arm("wpn.heavy.axe")
	await view(&"tp")
	var got := {}
	for n: Node in root.find_children("*", "CollisionObject3D", true, false):
		var nm := (n.get_parent().name + "/" + n.name).to_lower()
		for k: String in ["door", "crate", "barrel", "table", "bench", "shelf"]:
			if nm.contains(k) and not got.has(k) and (n as Node3D).is_visible_in_tree() and (n as Node3D).global_position.distance_to(me().global_position) < 60.0:
				got[k] = n
	for k: String in got:
		var n := got[k] as Node3D
		var at := n.global_position
		w.teleport_player(me(), at + Vector3(1.3, 0.2, 0))
		await p.idle(0.5)
		p.look_at(at)
		for i in 6:
			await rested()
			await press(MOUSE_BUTTON_LEFT, 30)
			await ticks(50)
		say("G095 G103", "six heavy axe blows at a %s (%s): still there %s" % [k, n.get_parent().name, is_instance_valid(n) and n.is_visible_in_tree()])
	if got.is_empty():
		say("G095 G103", "no body called door, crate, barrel, table, bench or shelf within 60 m")
