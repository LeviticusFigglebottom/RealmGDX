extends RefCounted
## What a journey knows of the country round Belorgard, asked the same way of the build that made a save and of the one that opens it
## (test_country_kept.gd; tools/save_audit/released/gen_country_kept_fixture.gd). It names no class newer than 0e1889845.


static var old_text := false          # tests only: as the three saves were first described (test_country_kept.gd, renew=)


static func _v2(p: Vector2) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]


static func _v3(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]


## In whole centimetres: "%.2f" rounds a half to even on one system and away from nought on another.
static func _way(pts: PackedVector2Array) -> Array:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	for p in pts:
		ctx.update((("%.2f %.2f;" % [p.x, p.y]) if old_text else ("%d %d;" % [roundi(p.x * 100.0), roundi(p.y * 100.0)])).to_utf8_buffer())
	return [pts.size(), ctx.finish().hex_encode().substr(0, 12)]


## A line for everything of the country that a journey knows and that may not move: {id: [numbers and words]}.
static func known(lv: LivingValley) -> Dictionary:
	var out := {}
	var d: RegionDesign = lv.world.region.design
	for h: Dictionary in lv.world.hamlet_places:
		out["hamlet:%d" % int(h["idx"])] = _v2(h["pos"]) + [String(h.get("name", ""))]
	for rec: Dictionary in d.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			var door: Variant = b.get("door")
			out["house:%s:%s" % [rec["hamlet_id"], b["id"]]] = _v2(b["pos"]) + [snappedf(float(b["y"]), 0.01), int(b["rot"]), String(b["role"]), String(b["type"])] \
				+ (_v2(door) if door is Vector2 else [])
	for id: String in d.road_splines:
		out["road:" + id] = _way(d.road_splines[id])
	for i in d.bridges.size():
		out["bridge:%d" % i] = _v2(d.bridges[i]["pos"]) + _v2(d.bridges[i]["dir"]) + [snappedf(float(d.bridges[i]["deck_y"]), 0.01)]
	var river := PackedVector2Array()
	for i in d._rx.size():
		river.append(Vector2(d._rx[i], d._rz[i]))
	out["river"] = _way(river)
	for s: Dictionary in d.sites:
		if (s["pos"] as Vector2).is_finite():
			out["site:" + String(s["id"])] = _v2(s["pos"]) + [snappedf(float(s.get("yaw", 0.0)), 0.01), snappedf(float(s.get("y", 0.0)), 0.01), String(s.get("kind", ""))]
	for it: Dictionary in lv.world.region.roadside.items:
		var on: Vector2 = it["pos"]
		out[("wayside:%s:%.1f:%.1f" % [it["kind"], on.x, on.y]) if old_text else ("wayside:%s:%d:%d" % [it["kind"], roundi(on.x * 100.0), roundi(on.y * 100.0)])] = _v2(it["pos"]) + [snappedf(float(it.get("yaw", 0.0)), 0.01)]
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	vp.ensure_plan(lv)
	for p: Dictionary in vp.country_list:
		out["place:" + String(p["id"])] = _v3(p["pos"]) + [String(p["poi"]), snappedf(float(p.get("yaw", 0.0)), 0.01), String(p.get("how", ""))]
	for n: Dictionary in vp.country_nests:
		out["nest:" + String(n["id"])] = _v3(n["pos"])
	var mon: WildMonsters = lv.world.wild_monsters
	if mon != null and mon.enabled():
		for cz in range(-7, 8):
			for cx in range(-7, 8):
				var l: Dictionary = mon.plan(cx, cz)
				if not l.is_empty():
					out["lair:%d:%d" % [cx, cz]] = _v2(l["at"])
	return out


## The heights of the country's ground, every eight metres.
static func ground(lv: LivingValley) -> PackedFloat64Array:
	var d: RegionDesign = lv.world.region.design
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for z in range(int(-d.half), int(d.half) + 1, 8):
		for x in range(int(-d.half), int(d.half) + 1, 8):
			xs.append(x)
			zs.append(z)
	return d.design_heights(xs, zs)


## What is his, and what he did.
static func his(lv: LivingValley) -> Dictionary:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	var heaps: Array = []
	for h: Dictionary in lv.valley_gear.gear.heaps():
		heaps.append(_v3(ValleyGear._heap_at(h)))
	var st: Dictionary = WildPlacesStore.of(lv.session).save_shared_dict()
	return {"horse_is": String(ValleyMounts.of(lv).body(lv.local_slot).mode), "hero": _v3(lv.player_actor.global_position), "horse": _v3(ValleyMounts.of(lv).body(lv.local_slot).global_position), "heaps": heaps,
		"places": JSON.parse_string(JSON.stringify(st["places"], "", true)), "found": WildPlacesStore.of(lv.session).slot(lv.local_slot)["discovered"].size(), "found_ids": WildPlacesStore.of(lv.session).slot(lv.local_slot)["discovered"].keys(),
		"seen": MapKnowledge.of(lv).revealed_cells(lv.local_slot), "deed": lv.session.country_rev, "listed": vp.country_list.size()}


static func at_his(lv: LivingValley) -> Dictionary:
	var out := {"hero": lv.player_actor.global_position, "horse": ValleyMounts.of(lv).body(lv.local_slot).global_position}
	for h: Dictionary in lv.valley_gear.gear.heaps():
		out["heap " + String(h["id"])] = ValleyGear._heap_at(h)
	return out


## Everything of his that the ground carries: how far over or under it, and whether it is in a wall, by name.
static func over(lv: LivingValley) -> Dictionary:
	var out := at_his(lv)
	for k: String in out:
		var p: Vector3 = out[k]
		out[k] = snappedf(p.y - lv.world.ground_y_at(p.x, p.z), 0.01)
	return out


static func _spot(lv: LivingValley, near: Vector2, reach: float, water := false) -> Vector3:
	for r in range(0, int(reach), 2):
		for k in 16:
			var q := near + Vector2.from_angle(TAU * k / 16.0) * r
			var e: float = lv.world.region.design._query_river_info(q.x, q.y).x
			if e < 1.0 or water and e > 12.0:
				continue
			var y := lv.world.ground_y_at(q.x, q.y)
			var low := y
			var high := y
			for m in 8:
				var h := lv.world.ground_y_at(q.x + cos(TAU * m / 8.0), q.y + sin(TAU * m / 8.0))
				low = minf(low, h)
				high = maxf(high, h)
			if high - low < (1.6 if water else 0.8):
				return Vector3(q.x, y + 0.05, q.y)
	return Vector3.INF


static func _go(lv: LivingValley, at: Vector3) -> void:
	lv.world.teleport_player(lv.player_actor, at)
	for _i in 900:
		await lv.get_tree().physics_frame
		if lv.world.region.ground_live(at.x, at.z) and lv.player_actor.global_position.distance_to(at) < 3.0 and lv.player_actor.is_on_floor():
			break
	for _i in 40:
		await lv.get_tree().physics_frame


## He rides out: to a wild place, half empties it, drops something by the river, leaves the horse there and goes on into a gorge or a pass.
static func live(lv: LivingValley) -> Dictionary:
	var slot := lv.local_slot
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	var d: RegionDesign = lv.world.region.design
	vp.ensure_plan(lv)
	var here: Dictionary = vp.country_list.filter(func(r: Dictionary) -> bool: return String(r.get("how", "")) == "road")[0]
	await _go(lv, _spot(lv, Vector2((here["pos"] as Vector3).x, (here["pos"] as Vector3).z), 30.0))
	var st := WildPlacesStore.of(lv.session)
	st.place(String(here["id"]))["looted_until"] = 100000
	st.slot(slot)["discovered"][String(here["id"])] = 1
	var bank := Vector3.INF
	for i in d._rx.size():
		var p := Vector2(d._rx[i], d._rz[i])
		if maxf(absf(p.x), absf(p.y)) > 290.0 and maxf(absf(p.x), absf(p.y)) < d.half - 60.0:
			bank = _spot(lv, p, 60.0, true)
			if bank.is_finite():
				break
	await _go(lv, bank)
	ValleyMounts.of(lv).grant_horse(slot)
	ValleyMounts.of(lv).saddle_horse(slot)        # led out: a stalled horse is saved as stalled, wherever her body is put
	ValleyMounts.of(lv).body(slot).place(bank, 0.4)
	var mine: Array = lv.valley_gear.gear.ledger.list_items(slot) if lv.valley_gear.gear.ledger != null else []
	if not mine.is_empty():
		lv.valley_gear.drop(int((mine[0] as ItemModel).item_id))
	var far := Vector2.ZERO                     # the end of the longest way out of the country
	for id: String in d.road_splines:
		for p in d.road_splines[id]:
			if maxf(absf(p.x), absf(p.y)) > maxf(absf(far.x), absf(far.y)) and maxf(absf(p.x), absf(p.y)) < d.half + 20.0:
				far = p
	await _go(lv, _spot(lv, far, 30.0))
	return {"place": here["id"], "bank": _v3(bank), "pass": _v2(far), "dropped": mine.size()}
