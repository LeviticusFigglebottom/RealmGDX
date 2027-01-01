extends "res://tests/wild/test_place_moments.gd"
## Cloud Y: which places lie nearest to where a New Journey begins, with the metres and whether something is to be done there. For reading.
## Env: Y_COUNTRY_SEED (5)
## Run: godot --headless --path game --script res://tests/wild/tools/near_start.gd


func _run() -> void:
	var p := QP.new(self, "y_near")
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var seed_n := int(seed_s) if seed_s.is_valid_int() else 5
	if not await p.boot(true, "old_empire", seed_n):
		print("NEAR no journey")
		quit(1)
		return
	var pl := _pl(p)
	pl.ensure_plan(p.v)
	var me: Vector3 = p.v.player_actor.global_position
	var rows: Array = pl.plan_list + ValleyPlaces.nest_bodies(pl.wn, pl.nest_list)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return PlaceMoment.flat(a["pos"], me) < PlaceMoment.flat(b["pos"], me))
	for r: Dictionary in rows.slice(0, 40):
		var at: Vector3 = r["pos"]
		print("NEAR seed %d: %5.0f m %-26s (%.0f, %.0f) %s" % [seed_n, PlaceMoment.flat(at, me), r["poi"], at.x, at.z, "moment" if String(r["poi"]) in PlaceMoments.kinds() and (bool(r.get("nest", false)) or pl.moments.may_live(r)) else ("-" if PoiBody.has_body(String(r["poi"])) else "no body")])
	await p.finish()
	quit(0)
