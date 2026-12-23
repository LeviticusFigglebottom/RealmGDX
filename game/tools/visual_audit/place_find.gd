extends RefCounted
## Finds a spot of the open country where a push ends in something (PlaceDanger): for the test and the film of it.


static func ground(lv: LivingValley, p: Vector3) -> Vector3:
	return Vector3(p.x, lv.world.ground_y_at(p.x, p.z), p.z)


## The nearest to `home` where `kind` begins half a metre before `feet` on the way `way`, with 3 m of open, level ground behind
## them: {feet, way, d}, {} for none within 240 m.
static func near(lv: LivingValley, home: Vector3, kind: String) -> Dictionary:
	var place := lv.combat_encounters.place
	for ring in 60:
		for k in maxi(1, ring * 6):
			var a := TAU * k / maxi(1, ring * 6)
			var p := ground(lv, home + Vector3(sin(a), 0.0, cos(a)) * ring * 4.0)
			if place.depth(p) > 0.1 or not lv.world.is_walkable(p):
				continue
			for i in 8:
				var way := Vector3(sin(i * TAU / 8.0), 0.0, cos(i * TAU / 8.0))
				var d := place.ahead(p, way, 3.5)
				if d.is_empty() or String(d.kind) != kind or (kind == "edge" and (float(d.drop) > 5.0 or place.depth(d.at) > 0.1)):
					continue
				var feet := ground(lv, p + way * maxf(0.0, float(d.d) - 0.5))
				var behind := ground(lv, feet - way * 3.0)
				var again := place.ahead(feet, way, 1.0)
				if absf(behind.y - feet.y) < 0.9 and again.get("kind", "") == kind and lv.world.is_walkable(feet) and lv.world.is_walkable(behind) \
						and lv.thrown_works()._clear(behind + Vector3.UP, feet + Vector3.UP):
					return {"feet": feet, "way": way, "d": again}
	return {}
