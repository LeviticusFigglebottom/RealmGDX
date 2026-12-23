extends RefCounted
## Finds a spot of the open country where a push ends in something (PlaceDanger): for the test and the film of it.


static func ground(lv: LivingValley, p: Vector3) -> Vector3:
	return Vector3(p.x, lv.world.ground_y_at(p.x, p.z), p.z)


## The nearest to `home` where `kind` begins half a metre before `feet` on the way `way`, with 3 m of open, level ground behind
## them, on the land itself (no bridge, no wall): {feet, way, d}, {} for none within 400 m. The hero is taken to each to see
## that what he would stand on and fall on is really so: what is built has its solids only near him. (`feet` themselves are not
## asked of is_walkable: it calls all ground within half a metre of a cliff a cliff.)
static func near(lv: LivingValley, home: Vector3, kind: String) -> Dictionary:
	var tried: Array[Vector3] = []
	for ring in 100:
		for k in maxi(1, ring * 6):
			var a := TAU * k / maxi(1, ring * 6)
			var e := _here(lv, ground(lv, home + Vector3(sin(a), 0.0, cos(a)) * ring * 4.0), kind)
			if e.is_empty() or tried.any(func(t: Vector3) -> bool: return t.distance_to(e.feet) < 8.0):
				continue
			tried.append(e.feet)
			if tried.size() > 40:
				return {}
			if await _is_so(lv, e, kind):
				return e
	return {}


static func _here(lv: LivingValley, p: Vector3, kind: String) -> Dictionary:
	var place := lv.combat_encounters.place
	if not lv.world.is_walkable(p) or place.depth(p) > 0.1:
		return {}
	for i in 8:
		var way := Vector3(sin(i * TAU / 8.0), 0.0, cos(i * TAU / 8.0))
		var d := place.ahead(p, way, 3.5)
		if d.is_empty() or String(d.kind) != kind or (kind == "edge" and (float(d.drop) > 5.0 or place.depth(d.at) > 0.1)):
			continue
		var feet := ground(lv, p + way * maxf(0.0, float(d.d) - 0.5))
		var behind := ground(lv, feet - way * 3.0)
		var again := place.ahead(feet, way, 1.0)
		if absf(behind.y - feet.y) < 0.9 and again.get("kind", "") == kind and lv.world.is_walkable(behind) \
				and absf(lv.world.terrain_y_at(feet.x, feet.z) - feet.y) < 0.5:
			return {"feet": feet, "way": way, "d": again}
	return {}


static func _is_so(lv: LivingValley, e: Dictionary, kind: String) -> bool:
	var a := lv.player_actor
	var way: Vector3 = e.way
	var feet: Vector3 = e.feet
	lv.world.teleport_player(a, feet - way * 1.5 + Vector3.UP * 0.05)
	for i in 400:
		await lv.get_tree().physics_frame
		if i > 5 and not lv.world.is_held(a) and a.is_on_floor():
			break
	var tw := lv.thrown_works()
	for p: Vector3 in [feet - way * 1.5, feet]:
		var g := ground(lv, p)
		if absf(tw._floor(g + Vector3.UP).y - g.y) > 0.4:
			return false
	if kind == "edge" and feet.y - tw._floor((e.d.at as Vector3) + way * 0.5 + Vector3.UP).y < 1.3:
		return false
	return a.global_position.distance_to(feet - way * 1.5) < 1.0 and tw._clear(feet - way * 1.5 + Vector3.UP, feet + way * 1.5 + Vector3.UP) \
			and lv.combat_encounters.place.ahead(feet, way, 1.0).get("kind", "") == kind
