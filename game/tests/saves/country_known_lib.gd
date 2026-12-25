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


# ------------------------------------------------------------------ a journey well travelled (gen_country_travelled_fixture.gd)

## The places inside the valley that the land gave it (not the town's own and not the Chronicle's, which come with the years).
static func valley_rows(lv: LivingValley) -> Array:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	vp.ensure_plan(lv)
	return vp.plan_list.filter(func(r: Dictionary) -> bool: return String(r.get("source", "")) == "native" and not bool(r.get("anchor", false)) and not String(r["id"]).begins_with("wc:"))


static func valley(lv: LivingValley) -> Dictionary:
	var out := {}
	for r: Dictionary in valley_rows(lv):
		out["valley:" + String(r["id"])] = _v3(r["pos"]) + [String(r["poi"])]
	return out


## Every dungeon of the country as it is planned and as he left it: what it is, its rooms, its rewards, its locks, who lives there, what is open,
## taken and dead.
static func dungeons(lv: LivingValley) -> Dictionary:
	var out := {}
	if lv.world.site_dungeons == null:                # nobody has been near one yet
		lv.world.site_dungeons = ValleySiteDungeons.new(lv.world)
	var ro: Dictionary = lv.world.site_dungeons.roster()
	var save := SiteDungeonSave.of(lv.session)
	for id: String in ro["plans_by_site_id"]:
		var p: Dictionary = ro["plans_by_site_id"][id]
		var m: Dictionary = p["mission"]
		var said := func(v: Variant) -> String: return var_to_str(v).md5_text().substr(0, 12)
		out[id] = {"slot": int(ro["slots_by_site_id"][id]), "kind": String(p["kind"]), "seed": int((ro["records_by_site_id"][id] as Dictionary)["seed"]), "poi": String((ro["records_by_site_id"][id] as Dictionary)["poi"]),
			"tier": int(p["tier"]), "rooms": said.call((p["levels"] as Array).map(func(l: Dictionary) -> Array: return [l["rooms"], l["edges"]])), "rewards": said.call(m["rewards"]), "locks": said.call(m["locks"]),
			"packs": said.call((p["occupants"]["packs"] as Array).map(SiteDungeonSave.pack_key)), "boss": said.call(p["occupants"].get("boss")),
			"state": JSON.parse_string(JSON.stringify(save.site_state(id), "", true)), "mine": JSON.parse_string(JSON.stringify(save.slot_state(lv.local_slot, id), "", true)), "been": save.site_ids().has(id)}
	return out


static func _do(lv: LivingValley, site: String, action: String, arg: Variant) -> bool:
	var r: Dictionary = lv.session.call(&"submit_sim_command", lv.local_slot, &"site_dungeon_progress", {"site_id": site, "action": action, "arg": arg})
	print("  dungeon ", site, " ", action, " ", arg, " ", r.get("ok"), " ", r.get("error", ""))
	return bool(r.get("ok", false))


## A companion joins him; he goes to every place in the valley and lays something down at each; he goes down into a dungeon of the country, takes
## what one chest has, opens a lock and kills a pack (and its lord, where `lord`); he pins a place far off that he never saw. `below`: he saves
## down there. Else he stands on one of the valley's places and his horse on another, of those whose kind is in `bodied`.
static func live_well(lv: LivingValley, bodied: Array, lord: bool, below: bool) -> Dictionary:
	var slot := lv.local_slot
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	var st := WildPlacesStore.of(lv.session)
	var did := {"below": below}
	var cp: CompanionParty = lv.session.progression.companion_party
	var cid := String(cp.catalog.keys()[0])
	var life := ValleyLife.of(lv).provider("companions") as ValleyCompanionLife
	life.set(&"_asking", cid)                       # as if he had asked face to face
	print("  companion ", cid, " ", cp.recruit_companion(slot, cid, 0))
	life.set(&"_asking", "")
	ValleyWarBand.of(lv).muster_companions(slot)
	did["companion"] = cid
	var mine: Array = lv.valley_gear.gear.ledger.list_items(slot)
	var rows := valley_rows(lv).filter(func(r: Dictionary) -> bool: return bodied.has(String(r["poi"])))
	did["valley"] = []
	for i in rows.size():
		await _go(lv, (rows[i]["pos"] as Vector3) + Vector3.UP * 0.05)
		if i < mine.size() - 1:
			lv.valley_gear.drop(int((mine[i] as ItemModel).item_id))
		(did["valley"] as Array).append(String(rows[i]["id"]))
		if i == 0:
			st.place(String(rows[i]["id"]))["looted_until"] = 100000
	var out: Array = vp.country_list.filter(func(r: Dictionary) -> bool: return bodied.has(String(r["poi"])) and String(r.get("how", "")) == "road").slice(0, 2)
	did["country"] = out.map(func(r: Dictionary) -> String: return String(r["id"]))
	for r: Dictionary in out:
		await _go(lv, _spot(lv, Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z), 20.0))
	var far: Dictionary = {}
	for r: Dictionary in vp.country_list:
		if bodied.has(String(r["poi"])) and not (st.slot(slot)["discovered"] as Dictionary).has(String(r["id"])):
			far = r
	MapKnowledge.of(lv).pin(slot, far["pos"], "go there")
	did["pinned"] = String(far["id"])
	var mouths: Array = SettlementEntrances.entrances_of(lv).filter(func(e: Dictionary) -> bool: return int(e.get("slot", 0)) > 0)
	var e: Dictionary = mouths[0]
	await _go(lv, _spot(lv, e["mouth"], 30.0))
	var in_ok := SettlementEntrances.of(lv).enter(e)
	for _i in 3600:
		await lv.get_tree().physics_frame
		if lv.site_dungeon_slot_here() > 0:
			break
	for _i in 60:
		await lv.get_tree().physics_frame
	var here := lv.site_dungeon_slot_here()
	var site: Dictionary = lv.world.site_dungeons.site_for_slot(here)
	print("  mouth ", e, " ", in_ok, " in dungeon slot ", here, " ", site.get("site_id"))
	did["dungeon"] = String(site["site_id"])
	var m: Dictionary = site["plan"]["mission"]
	if not (m["locks"] as Array).is_empty():
		_do(lv, did["dungeon"], "open_lock", String(m["locks"][0]["id"]))
	_do(lv, did["dungeon"], "loot_reward", String(m["rewards"][0]["room"]))
	var packs: Array = site["plan"]["occupants"]["packs"]
	if not packs.is_empty():
		_do(lv, did["dungeon"], "slay", SiteDungeonSave.pack_key(packs[0]))
	if lord:
		for pk: Dictionary in packs:
			if String(pk.get("role", "")) == "boss":
				_do(lv, did["dungeon"], "slay", SiteDungeonSave.pack_key(pk))
	if below:
		return did
	lv.action_toggle_dungeon()
	for _i in 60:
		await lv.get_tree().physics_frame
	var horse: Dictionary = rows[rows.size() - 2]
	await _go(lv, (horse["pos"] as Vector3) + Vector3.UP * 0.05)
	ValleyMounts.of(lv).grant_horse(slot)
	ValleyMounts.of(lv).saddle_horse(slot)
	ValleyMounts.of(lv).body(slot).place(horse["pos"], 0.4)
	did["horse_on"] = String(horse["id"])
	await _go(lv, (rows[-1]["pos"] as Vector3) + Vector3.UP * 0.05)
	did["hero_on"] = String(rows[-1]["id"])
	return did
