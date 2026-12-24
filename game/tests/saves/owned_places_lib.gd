extends RefCounted
## What a player may own in the valley and where it lies, asked the same way of the build that made a save and of the one that opens it
## (test_owned_places.gd; tools/save_audit/released/gen_owned_places_fixture.gd).


## Buys plot `site`, rents, tills and sows the strip, puts a hen in the pen and a horse in the stable.
static func take(lv: LivingValley, site: int) -> Dictionary:
	var slot := lv.local_slot
	lv.session.surfaces.credit_coin(slot, 5000)
	var hs := ValleyHomestead.of(lv)
	hs.state[slot] = ValleyHomesteadSave.make_slot(site, "", {"stone": 3}, -1, 0, "", lv.world.settlement_id)
	hs._ensure_site(site)
	var land := ValleyLand.of(lv)
	var said := []
	for c: Array in [["field", "rent"], ["field", "till"], ["field", "sow:" + String(land.crops_in_season()[0]) if not land.crops_in_season().is_empty() else "sow:none"], ["pen", "buy:hen"]]:
		said.append([c[1], bool(land._choose(slot, c[0], c[1]).get("ok", false))])
	ValleyMounts.of(lv).grant_horse(slot)
	for _i in 30:
		await lv.get_tree().physics_frame
	return {"said": said, "stabled": ValleyMounts.of(lv).horse_state(slot, "bramble").get("state")}


static func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]


static func places(lv: LivingValley) -> Dictionary:
	var hs := ValleyHomestead.of(lv)
	var site: Dictionary = hs.sites.get(hs.site_of(lv.local_slot), {})
	var m := ValleyMounts.of(lv)
	var land := ValleyLand.of(lv)
	return {"plot": _v(site.get("pos", Vector3.INF)), "plot_table": _v(site.get("table", Vector3.INF)), "plot_yaw": snappedf(float(site.get("yaw", 0.0)), 0.001),
		"stable": _v(m.stable.get("pos", Vector3.INF)), "stable_yaw": snappedf(float(m.stable.get("yaw", 0.0)), 0.001),
		"horse": _v(m.body(lv.local_slot).global_position), "strip": _v(land.place_pos("field")), "pen": _v(land.place_pos("pen"))}
