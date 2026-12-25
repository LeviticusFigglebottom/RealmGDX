extends "res://scenes/valley/dg/tests/test_dg_earth_e2e.gd"
## Lane DG, digging in the open country round Belorgard (docs/cloud/dg/EARTH.md), with the country on (REALM_REGION=1, set
## here), from New Journey.
##   PIT    out on a region page he digs by key; a pit as deep as may be has its floor where the cells say
##   AWAY   he goes home until the page's ground is gone, and the pit's own floor with it; back again he is held until the
##          pit is open, and it is as he left it (planted: a pit that was not opened anew has the old ground over it)
##   SAVE   saved standing in the pit; title, Continue: the same cells, and he stands on its floor
##   LOOK   the country's terrain nodes are found by their own names (planted: Belorgard's names find none)
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_country_e2e.gd


func _init() -> void:
	summary = "DG_COUNTRY_E2E_SUMMARY"
	OS.set_environment("REALM_REGION", "1")


## Open level ground of the country, some way out of Belorgard, that may be dug and is nobody's.
func _wild(lv: LivingValley, e: ValleyEarth) -> Vector2:
	for at0: Vector2 in [Vector2(380, 60), Vector2(-380, 40), Vector2(60, -400), Vector2(-40, 400), Vector2(420, -160), Vector2(-420, 200)]:
		if not lv.world.ground_can_be_at(at0.x, at0.y):
			continue
		lv.world.teleport_player(lv.player_actor, Vector3(at0.x, lv.world.ground_y_at(at0.x, at0.y) + 0.1, at0.y))
		await _wait_until(func() -> bool: return not lv.world.is_held(lv.player_actor), 150.0)
		for r in range(0, 40, 4):
			for k in 12:
				var p := at0 + Vector2.from_angle(TAU * float(k) / 12.0) * float(r)
				var ok := lv.world.ground_live_at(p.x, p.y)
				for o: Vector2 in [Vector2.ZERO, Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
					var q := p + o
					if ok:
						var m := e.may_dig(0, Vector3i(floori(q.x * 4.0), e.ledger.base_top(floori(q.x * 4.0), floori(q.y * 4.0)) - 1, floori(q.y * 4.0)))
						ok = bool(m["ok"]) and StringName(m["deed"]) == &"" and absf(lv.world.ground_y_at(q.x, q.y) - lv.world.ground_y_at(p.x, p.y)) < 0.3
				if ok:
					return p
	return Vector2.INF


func _off(lv: LivingValley, e: ValleyEarth, cols: Array) -> int:
	var n := 0
	for c: Vector2i in cols:
		var x := (float(c.x) + 0.5) * 0.25
		var z := (float(c.y) + 0.5) * 0.25
		var y := _floor(lv, x, z)
		n += int(is_nan(y) or absf(y - e.ground_y(x, z)) > 0.01)
	return n


func _play(lv: LivingValley) -> void:
	var e := ValleyEarth.of(lv)
	var h := e.hand(lv.local_slot)
	_ok("PIT", "the country is on", lv.world.region != null)
	if lv.world.region == null:
		return
	lv.enable_autosave = false
	var got := EarthWays.give_thing(lv, 0, "quarry_pick") and EarthWays.give_thing(lv, 0, "spade")
	_ok("PIT", "he has a pick and a spade", got and h.has(&"spade") and h.has(&"pick"))
	var at := await _wild(lv, e)
	_ok("PIT", "there is ground to dig out in the country", at != Vector2.INF and not ValleyEarth.VLB.WORLD_BOUNDS.has_point(at), str(at))
	if at == Vector2.INF:
		return
	await _stand(lv, at.x, at.y)
	await _wait_until(func() -> bool: return not lv.world.is_held(lv.player_actor), 60.0)
	if lv.player_ctrl.view != &"fp":
		await _tap(&"toggle_view")
	await _tap(&"dig_tool")
	print("  (info) in hand: '%s'; '%s'; hands %s; at %s, ground %.2f, water %.2f" % [h.held, h.last_line, str(lv.get("hands_stowed_by")), str(lv.player_actor.global_position), lv.world.ground_y_at(at.x, at.y), lv.world.query_water_y(lv.player_actor.global_position)])
	await _look(lv, Vector3(at.x, lv.world.ground_y_at(at.x, at.y), at.y) + Vector3(0.0, 0.0, -1.0))
	for _k in 6:
		var hit := await _strike(lv, h)
		if not hit:
			print("  (info) no blow: held %s, target %s, awake %s, busy %s, stamina %.0f, card %s, modal %s, view %s" % [h.held, str(h.target), h._awake(), lv.player_actor.fsm.is_busy(), lv.player_actor.vitals.stamina,
				lv.player_ctrl.input_enabled, lv._is_any_modal_open(), lv.player_ctrl.view])
	_ok("PIT", "the spade stays in his hand while the ground opens", h.held == &"spade" and not lv.world.is_held(lv.player_actor), "'%s'" % h.held)
	_ok("PIT", "the spade takes the country's ground", e.ledger.count > 0 and not h.target.is_empty(), "%d cells, last %s" % [e.ledger.count, str(h.last)])
	await _tap(&"dig_tool")
	await _tap(&"dig_tool")
	# The rest of the pit by the same call the strokes end in.
	var o := Vector3i(floori(at.x * 4.0), 0, floori(at.y * 4.0) - 8)
	var cells: Array[Vector3i] = []
	for y in 8:
		for z in 6:
			for x in range(-3, 3):
				cells.append(Vector3i(o.x + x, e.ledger.base_top(o.x + x, o.z + z) - 1 - y, o.z + z))
	e.dig(0, cells, &"pick")
	await _wait_until(func() -> bool: return not e.busy(), 60.0)
	await _frames(3)
	var cols: Array = e.ledger.tops.keys()
	var mid := Vector2(float(o.x) * 0.25, (float(o.z) + 3.0) * 0.25) + Vector2(0.125, 0.125)
	_ok("PIT", "the pit is open, its floor where the cells say", e.dug_depth(mid.x, mid.y) >= 1.2 and _off(lv, e, cols) == 0, "%.2f m, %d of %d columns differ" % [e.dug_depth(mid.x, mid.y), _off(lv, e, cols), cols.size()])
	var fl := e._country_floor(EarthLedger.plot_of(o.x, o.z))
	_ok("PIT", "no deeper than the far country drawn beneath it", e.ground_y(mid.x, mid.y) >= fl and String(e.may_dig(0, Vector3i(o.x, floori(fl * 4.0) - 1, o.z))["key"]) == "too_deep", "floor %.2f, far ground %.2f" % [e.ground_y(mid.x, mid.y), fl])
	var plot := EarthLedger.plot_of(floori(mid.x * 4.0), floori(mid.y * 4.0))
	_names(lv, e, plot)
	var was := e.ledger.plots.duplicate(true)

	# AWAY
	lv.world.teleport_player(lv.player_actor, Vector3(8.0, lv.world.ground_y_at(8.0, 8.0) + 0.1, 8.0))
	var region: RegionPager = lv.world.region
	# Belorgard is near every page: the pager lets a block go only beyond its own reach, so the far side is gone to as well.
	var far := Vector2(-at.x, -at.y).normalized() * 700.0
	if lv.world.ground_can_be_at(far.x, far.y):
		lv.world.teleport_player(lv.player_actor, Vector3(far.x, lv.world.ground_y_at(far.x, far.y) + 0.1, far.y))
	var gone := await _wait_until(func() -> bool:
		var b := region.block_at(at.x, at.y)
		return b == null or not b.ground_live, 120.0)
	await _frames(30)
	_ok("AWAY", "the page's ground is let go when he is far off", gone, "he is at %s" % str(lv.player_actor.global_position))
	_ok("AWAY", "and the pit's own floor with it", not e._open.has(plot) and not e._nodes.has(plot), "%d plots open" % e._open.size())
	_ok("AWAY", "nothing is forgotten", _lost(was, e.ledger.plots) == 0, "%d of his cells lost" % _lost(was, e.ledger.plots))
	var short := e.ledger.plots.duplicate(true)
	(short[plot] as Dictionary).erase((short[plot] as Dictionary).keys()[0])
	_ok("AWAY", "planted: one cell forgotten would be found", _lost(was, short) == 1)
	lv.world.teleport_player(lv.player_actor, Vector3(mid.x, e.ground_y(mid.x, mid.y) + 0.1, mid.y))
	var opened_first := false
	var back := false
	var end := Time.get_ticks_msec() + 150000
	while Time.get_ticks_msec() < end and not back:
		await process_frame
		back = not lv.world.is_held(lv.player_actor)
		if back:
			opened_first = e._open.has(plot)
	await _frames(60)
	_ok("AWAY", "back again he is held until the pit is open", back and opened_first)
	var y0 := lv.player_actor.global_position.y
	_ok("AWAY", "and stands on its floor", absf(y0 - e.ground_y(mid.x, mid.y)) < 0.15 and e.dug_depth(mid.x, mid.y) >= 1.2, "%.2f m off, %.2f m deep" % [y0 - e.ground_y(mid.x, mid.y), e.dug_depth(mid.x, mid.y)])
	_ok("AWAY", "every column of it has its floor again", _off(lv, e, cols) == 0, "%d of %d differ" % [_off(lv, e, cols), cols.size()])
	var body := e._ground_body(mid.x, mid.y)
	var kept: Array = []
	for cs: Node in body.get_children():
		if cs is CollisionShape3D and cs.has_meta(&"earth_base"):
			var hm := (cs as CollisionShape3D).shape as HeightMapShape3D
			kept.append([hm, hm.map_data])
			hm.map_data = cs.get_meta(&"earth_base")
	await _frames(3)
	_ok("AWAY", "planted: were it not opened anew, the old ground would lie over it", _off(lv, e, cols) > 0 and not kept.is_empty(), "%d columns" % _off(lv, e, cols))
	for k: Array in kept:
		(k[0] as HeightMapShape3D).map_data = k[1]
	await _frames(3)

	# SAVE
	var sv: Dictionary = lv.action_quick_save(true)
	_ok("SAVE", "Save Journey, standing in the pit", bool(sv.get("ok", false)), str(sv.get("error", "")))
	lv.request_return_to_menu()
	var home := await _wait_until(func() -> bool: return _world() == null, 120.0)
	await _frames(6)
	var cont: Dictionary = _menu().call(&"trigger_continue") if (home and _menu() != null) else {"ok": false}
	_ok("SAVE", "Continue from the title", bool(cont.get("ok", false)), str(cont.get("error", "")))
	if not await _wait_until(_valley_ready, 400.0):
		_ok("SAVE", "the valley is back", false)
		return
	var lv2 := _world()
	var e2 := ValleyEarth.of(lv2)
	await _wait_until(func() -> bool: return not lv2.world.is_held(lv2.player_actor), 150.0)
	await _frames(60)
	_ok("SAVE", "the same cells are gone", _lost(was, e2.ledger.plots) == 0, "%d of his cells lost, %d in all" % [_lost(was, e2.ledger.plots), e2.ledger.count])
	var p := lv2.player_actor.global_position
	_ok("SAVE", "he stands on the pit's floor", Vector2(p.x, p.z).distance_to(mid) < 1.0 and absf(p.y - e2.ground_y(p.x, p.z)) < 0.2 and e2.dug_depth(p.x, p.z) > 1.0, "%s, floor %.2f, %.2f m deep" % [str(p), e2.ground_y(p.x, p.z), e2.dug_depth(p.x, p.z)])
	_ok("SAVE", "and every column has its floor", _off(lv2, e2, cols) == 0, "%d of %d differ" % [_off(lv2, e2, cols), cols.size()])


## Cells of `was` that are gone or changed in `now`. More may have come: the old cellar by Belorgard is laid some cells a frame.
func _lost(was: Dictionary, now: Dictionary) -> int:
	var n := 0
	for p: Vector2i in was:
		var there: Dictionary = now.get(p, {})
		for k: Variant in was[p]:
			n += 0 if there.has(k) and there[k] == was[p][k] else 1
	return n


## The cut in the drawn ground: a stand-in block with nodes named as RegionPager names them.
func _names(lv: LivingValley, e: ValleyEarth, plot: Vector2i) -> void:
	var tile := ValleyEarth._tile_of(plot)
	var fx := (float(tile.x) + 0.5) * 64.0
	var fz := (float(tile.y) + 0.5) * 64.0
	var f := lv.world.terrain_field_at(fx, fz)
	var t := (floori((fz - f.z0) / 64.0)) * ValleyEarth.F.TILES + floori((fx - f.x0) / 64.0)
	var b := lv.world.region.block_at(fx, fz)
	var had: Node3D = b.root
	var fake := Node3D.new()
	var own := MeshInstance3D.new()
	own.name = "Tile_%d" % t
	fake.add_child(own)
	b.root = fake
	var tn := e._terrain_nodes(tile, f, t)
	own.name = "Tile_%d_%d" % [t % ValleyEarth.F.TILES, t / ValleyEarth.F.TILES]
	var tn2 := e._terrain_nodes(tile, f, t)
	b.root = had
	_ok("LOOK", "the country's own tile is the one that is cut", tn["tile"] == own, str(tn["name"]))
	_ok("LOOK", "planted: by Belorgard's names it would not be found", tn2["tile"] == null)
	fake.free()
