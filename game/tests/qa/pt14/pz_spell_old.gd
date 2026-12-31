extends "res://tests/qa/pt14/pz_night.gd"
## QA: a spell in Marta's OLD room, by keys: 5 is not needed (the flame is ready), his eyes on a guest, G. Bolts and flashes as the room draws
## them, whom it reaches, who answers. Run with rooms=old only=spell


func stations() -> void:
	var m := b.get(&"magic") as Object
	var view := sc.get(&"mview") as Node
	var landed: Array = []
	m.connect(&"impact", func(_by: int, spell: String, point: Vector3, hit: int, _sub: String) -> void: landed.append("%s at %s on %d" % [spell, str(point.snappedf(0.1)), hit]))
	for k in 3:
		var li := people().filter(func(n: RigActor) -> bool: return not n.is_down() and not nm(n).contains("Marta"))
		li.sort_custom(func(x: RigActor, y: RigActor) -> bool: return x.global_position.distance_to(a.global_position) < y.global_position.distance_to(a.global_position))
		var n: RigActor = li[0]
		await to_point(n.global_position, 3.0)
		turn_to(n.global_position)
		pc.cam_pitch = -0.05
		await fr(20)
		landed.clear()
		var hp0 := n.hp
		var old: Array = (view.get(&"_bolts") as Dictionary).keys()
		var fly := 0
		var flash := 0
		p.raw_key(KEY_G, true)
		await fr(8)
		p.raw_key(KEY_G, false)
		for _i in 200:
			await physics_frame
			fly = maxi(fly, (view.get(&"_bolts") as Dictionary).keys().filter(func(q: Variant) -> bool: return not q in old).size())
			flash = maxi(flash, view.find_children("*", "OmniLight3D", false, false).filter(func(l: Node) -> bool: return (l as OmniLight3D).light_energy > 0.5).size())
		shows("spell %d at %s, %.1f m: seen flying %d, lights in the room's picture at most %d, came down %s; %s health %.0f -> %.0f; %s" % [k + 1, nm(n), n.global_position.distance_to(a.global_position), fly, flash, str(landed), nm(n), hp0, n.hp, " | ".join(on_screen()).left(300)])
		await fr(120)
