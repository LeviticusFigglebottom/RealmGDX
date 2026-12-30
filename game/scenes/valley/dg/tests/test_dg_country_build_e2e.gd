extends "res://scenes/valley/dg/tests/dg_alive_base.gd"
## Lane DG: building and founding a place out in the open country (docs/cloud/dg/BUILD.md, HAMLET.md), with the country on
## (REALM_REGION=1, set here), from New Journey. The pieces go up by the works' own rules on a region page:
##   HOUSE    a house whole: solid walls, its door by key, a night in its bed; taken down again piece by piece
##   REFUSED  the country's roads, water, sites and every town's houses
##   PLACE    three houses and a hearth named; the Chronicle has it as far from the nearest town as it stands
##   FOLK     a household comes and stands on the page's ground
##   AWAY     the page's ground let go and brought back: pieces, floor and place as they were
##   SAVE     Save, title, Continue inside a house: the same pieces, the same place, he stands on its floor
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_country_build_e2e.gd

const NAME := "Farhearth"

const ROAD := 80.0             # metres: nobody settles more than a hundred paces from a road (the card says so)
const SLOPE := 0.8            # metres: the country lies as nature made it, hardly anywhere level to 0.3 over a whole hamlet

var hm: ValleyHamlet = null
var wrong_at: Array[String] = []
var _hit_name := ""
var houses: Array[Vector2] = []    # the three houses' north-west corners from the hearth (_houses_round)


func _init() -> void:
	OS.set_environment("REALM_REGION", "1")


func suite_name() -> String:
	return "DG_COUNTRY_BUILD"


func undo_faults() -> void:
	ValleyWorks.planted = &""


func bind() -> void:
	super()
	hm = ValleyHamlet.of(lv)
	lv.enable_autosave = false


func wait_for(cond: Callable, timeout_s: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


## Set down at `p` once its ground is there.
func arrive(p: Vector2) -> bool:
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, lv.world.ground_y_at(p.x, p.y) + 0.1, p.y))
	return await wait_for(func() -> bool: return not lv.world.is_held(lv.player_actor), 150.0)


func press(action: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(2)


## Whatever E opened out there (a wood has things of its own to offer) is left by the back key.
func put_away(what: String) -> void:
	for _i in 3:
		if not lv._is_any_modal_open():
			return
		print("  (info) E opened something else, left by the back key: %s" % what)
		await press(&"menu_back")
		await frames(4)


func to_hour(h: int) -> void:
	var m := posmod(h * 60 - ValleyOrientation.visible_minute(lv), 1440)
	ValleyOrientation.pass_minutes(lv, m if m > 0 else 1440)
	await frames(2)


# ------------------------------------------------------------------ the ground

## Where to look: country within ROAD of a road and off it, the most level first (the land's design knows its heights
## and roads before a page stands there).
func _by_the_road() -> Array[Vector2]:
	var gap := ValleyHamlet.rule("town_gap_m") + 50.0        # a hearth so near a town is the town's (ValleyHamlet.survey)
	var found: Array = []
	for ring in range(300, 520, 20):
		for k in 60:
			var p := (Vector2.from_angle(TAU * float(k) / 60.0) * float(ring)).round()
			var e := lv.world.road_edge_at(p.x, p.y)
			if e < 22.0 or e > ROAD - 15.0 or ValleyLandscapeBuilder.WORLD_BOUNDS.grow(60.0).has_point(p) or not lv.world.ground_can_be_at(p.x, p.y) or w.land_why(slot, p) != "" \
					or p.distance_to(hm._town_near(Vector3(p.x, 0.0, p.y))["pos"]) < gap:
				continue
			var h := lv.world.height_range_at(p.x, p.y, 16.0, 16.0)
			found.append([h.y - h.x, p])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array[Vector2] = []
	for f: Array in found:
		if out.size() < 12 and out.all(func(q: Vector2) -> bool: return q.distance_to(f[1]) > 60.0):
			out.append(f[1])
	return out


## A hearth's spot on a page of the country with room for three houses round it (`houses`), or INF. Woods stand there: each
## house goes where there is room for it, as a player would set it.
func _spot() -> Vector2:
	for at0: Vector2 in _by_the_road():
		if not await arrive(at0):
			continue
		for r in range(0, 48, 6):
			for k in (1 if r == 0 else 8):
				var c := (at0 + Vector2.from_angle(TAU * float(k) / 8.0) * float(r)).round()
				if not _houses_round(c):
					continue
				await stand(_v3(c))                          # the trees near him have bodies only when he is there a while
				await frames(60)
				if _houses_round(c):
					return c
			await process_frame
	return Vector2.INF


## Whether a hearth can stand at `c` with three houses round it; `houses` are their corners from it. Six metres apart at
## least: nearer than snap_m the works set two houses on one level.
func _houses_round(c: Vector2) -> bool:
	houses.clear()
	if ValleyLandscapeBuilder.WORLD_BOUNDS.grow(30.0).has_point(c) or not lv.world.ground_live_at(c.x, c.y) or lv.world.road_edge_at(c.x, c.y) > ROAD:
		return false
	w._keep_at = Vector2(INF, INF)
	w._gather_keep(c)
	if not _free(c - Vector2(1, 1), 2.0):
		return false
	for x in range(-16, 13, 4):
		for z in range(-16, 13, 4):
			var o := Vector2(x, z)
			var box := Rect2(o, Vector2(4, 4))
			if box.grow(3.0).has_point(Vector2.ZERO) or houses.any(func(h: Vector2) -> bool: return Rect2(h, Vector2(4, 4)).grow(6.0).intersects(box)):
				continue
			if lv.world.ground_live_at(c.x + o.x, c.y + o.y) and _free(c + o, 4.0) and stands_level(c + o):
				houses.append(o)
				if houses.size() == 3:
					return true
	return false


## level_at, with what stands there asked first: it is by far the cheaper question.
func _free(p: Vector2, size: float) -> bool:
	return nothing_on(Vector3(p.x, lv.world.terrain_y_at(p.x + size * 0.5, p.y + size * 0.5), p.y), size, size, 1.25) and level_at(p, size, lv.world.terrain_y_at(p.x + size * 0.5, p.y + size * 0.5), SLOPE)


## The fault of the ground's row: the same asked on the road. What was found is kept.
func _road_takes_it(road: Vector2) -> bool:
	var had := houses.duplicate()
	var r := _houses_round(road)
	houses = had
	return r


func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, lv.world.terrain_y_at(p.x, p.y), p.y)


## What is solid between two points at breast height: the works' id there, -1 for something else, 0 for nothing.
func _hit(a: Vector3, b: Vector3) -> int:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [lv.player_actor.get_rid()]
	var h := lv.world.get_world_3d().direct_space_state.intersect_ray(q)
	_hit_name = "nothing" if h.is_empty() else "%s at %s" % [(h["collider"] as Node).name, str(h["position"])]
	if h.is_empty():
		return 0
	return int((h["collider"] as Node).get_meta(&"works_id", -1))


## The top of what one stands on at a place of open ground.
func _floor_y(p: Vector2) -> float:
	var y := lv.world.ground_y_at(p.x, p.y)
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 1.2, p.y), Vector3(p.x, y - 3.0, p.y), 1)
	q.exclude = [lv.player_actor.get_rid()]
	var h := lv.world.get_world_3d().direct_space_state.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else NAN


## The floor row's fault: a board lies 0.3 m over the ground at `p` while its height is asked.
func _floor_with_board(p: Vector2) -> float:
	var board := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.1, 1.0)
	cs.shape = box
	board.add_child(cs)
	lv.world.add_child(board)
	board.global_position = Vector3(p.x, lv.world.ground_y_at(p.x, p.y) + 0.3, p.y)
	await frames(3)
	var y := _floor_y(p)
	board.free()
	await frames(2)
	return y


## The walls' fault: `ask` is asked while the pieces stand in the records and nothing of them is solid.
func _without_bodies(ask: Callable) -> Variant:
	ValleyWorks.planted = &"no_body"
	w._clear_nodes()
	w._stand(slot)
	await frames(3)
	var r: Variant = ask.call()
	ValleyWorks.planted = &""
	w._clear_nodes()
	w._stand(slot)
	await frames(3)
	return r


## `ask` asked while the first piece of `kind` is missing from the records.
func _missing(kind: String, ask: Callable) -> Variant:
	var all := w._all(slot)
	var i := all.find_custom(func(r: Dictionary) -> bool: return String(r["kind"]) == kind)
	var r0: Dictionary = all[i]
	all.remove_at(i)
	var got: Variant = await ask.call()
	all.insert(i, r0)
	return got


## Every house's three whole walls stop one, and its floor is where the land says; the number that do not.
func _wrong(c: Vector2) -> int:
	var n := 0
	wrong_at.clear()
	for o in houses:
		var m := c + o + Vector2(2, 2)
		var y := lv.world.ground_y_at(m.x, m.y)
		var mid := Vector3(m.x, y + 1.2, m.y)
		for d: Vector3 in [Vector3(-3, 0, -1), Vector3(3, 0, 1), Vector3(-1, 0, -3)]:
			var side := Vector3(0.0, 0.0, d.z) if absf(d.x) > 1.5 else Vector3(d.x, 0.0, 0.0)
			if _hit(mid + side, mid + d) <= 0:
				n += 1
				wrong_at.append("wall %s of %s: %s" % [str(d), str(o), _hit_name])
		var fy := _floor_y(m)
		if is_nan(fy) or absf(fy - y) > 0.03:
			n += 1
			wrong_at.append("floor of %s: %.2f, the land %.2f" % [str(o), fy, y])
	return n


# ------------------------------------------------------------------ the suite

func play() -> void:
	if lv.world.region == null:
		ok("GROUND", "the country is on", false, false)
		return
	var c := await _spot()
	if c == Vector2.INF:
		ok("GROUND", "there is room for three houses out in the country", false, false)
		return
	var road := _nearest(c, func(p: Vector2) -> bool: return lv.world.road_edge_at(p.x, p.y) < -0.8)
	ok("GROUND", "there is room for three houses out in the country", not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(c) and houses.size() == 3, _road_takes_it(road), "%s; not on the road at %s" % [str(c), str(road)])
	await _house(c)
	await _refused(c)
	if not await arrive(c + Vector2(0, 3)):
		return
	await _place(c)
	await _folk(c)
	await _away(c)
	await _save(c)


func _house(c: Vector2) -> void:
	var o := _v3(c + houses[0])
	var whole := raise(o, 2, "wall", true)
	var walls := 0
	for r: Dictionary in w.here(slot):
		walls += int(String(r["kind"]) == "wall")
	await frames(3)
	var hs := w.buildings(slot)
	ok("HOUSE", "a house goes up whole on the country's ground", whole and hs.size() == 1 and walls == 7, not (await _missing("wall", func() -> Array: return w.buildings(slot))).is_empty(), "%s, %d pieces" % [str(o), w.here(slot).size()])
	if not whole:
		return
	var mid := o + Vector3(2.0, 1.2, 1.0)
	var stops := _hit(mid, mid + Vector3(0, 0, -3))
	var ghostly: int = await _without_bodies(_hit.bind(mid, mid + Vector3(0, 0, -3)))
	ok("HOUSE", "its wall is solid", stops > 0, ghostly > 0, "piece %d" % stops)
	var y_in := _floor_y(Vector2(o.x + 2.0, o.z + 2.0))
	var y_board := await _floor_with_board(Vector2(o.x + 2.0, o.z + 2.0))
	var y_land := lv.world.ground_y_at(o.x + 2.0, o.z + 2.0)
	ok("HOUSE", "its floor is the ground's own", absf(y_in - y_land) < 0.03, absf(y_board - y_land) < 0.03, "%.2f" % y_in)
	# the door, by key
	var door: Dictionary = {}
	for r2: Dictionary in w.here(slot):
		if String(r2["kind"]) == "door":
			door = r2
	var leaf := w.door_of(slot, int(door["id"]))
	await stand(Vector3(o.x + 1.0, 0.0, o.z + 5.1))
	lv.player_actor.face_yaw = PI
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await frames(3)
	var prompt := lv.interact_prompt()
	var at_door := lv.player_actor.global_position
	await stand(at_door + Vector3(0.0, 0.0, 6.0))                 # planted: E pressed out of its reach
	var says := lv.interact_prompt()
	await press(&"interact")
	var far := leaf.is_open
	await put_away(says)
	await stand(at_door)
	lv.player_actor.face_yaw = PI
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await frames(3)
	await press(&"interact")
	ok("HOUSE", "E opens its door", leaf.is_open, far, prompt)
	leaf.toggle()
	await frames(2)
	# a night in its bed, by key
	await to_hour(23)
	await stand(o + Vector3(2.0, 0.0, 1.6))
	lv.player_actor.face_yaw = -PI * 0.5
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await frames(3)
	var t0 := w._tick_now()
	var night := func() -> bool:
		await press(&"interact")
		await frames(4)
		return w.last_toast == ValleyWorks.word("slept") and w._tick_now() > t0 + 60
	var open_house: bool = await _missing("wall", night)      # planted: with a wall gone it is no house
	var slept: bool = await night.call()
	ok("HOUSE", "he sleeps the night in its bed", slept, open_house, "'%s', %d minutes on" % [w.last_toast, w._tick_now() - t0])
	# taken down again
	var wood := w.goods_of(slot, "timber")
	var ids: Array[int] = []
	for kind: String in ["roof", "bed", "hearth", "door", "wall"]:
		for r3: Dictionary in w.here(slot):
			if String(r3["kind"]) == kind:
				ids.append(int(r3["id"]))
	await stand(o + Vector3(2.0, 0.0, 6.5))
	var refused := 0
	for id in ids:
		refused += int(not bool(w.take_down(slot, id)["ok"]))
	await frames(4)
	var left := _hit(mid, mid + Vector3(0, 0, -3))
	ok("HOUSE", "taken down it is gone, wall and way, and half its goods are back", refused == 0 and w.here(slot).is_empty() and left == 0 and w.goods_of(slot, "timber") > wood
		and HandBars.at(Vector2(o.x + 1.0, o.z)) == HandBars.OPEN, stops == left, "%d timber back" % (w.goods_of(slot, "timber") - wood))


## The nearest place to `c` out in the country of which `is_it` is true, or INF.
func _nearest(c: Vector2, is_it: Callable) -> Vector2:
	for r in range(8, 640, 4):
		var n := maxi(16, r / 3)
		for k in n:
			var p := (c + Vector2.from_angle(TAU * float(k) / float(n)) * float(r)).round()
			if not ValleyLandscapeBuilder.WORLD_BOUNDS.grow(8.0).has_point(p) and lv.world.ground_can_be_at(p.x, p.y) and lv.world.world_bounds.grow(-6.0).has_point(p) and bool(is_it.call(p)):
				return p
	return Vector2.INF


func _refuse(label: String, p: Vector2, why: String) -> void:
	if p == Vector2.INF:
		ok("REFUSED", label, false, false, "none found")
		return
	await arrive(p + Vector2(0, 3))
	w._keep_at = Vector2(INF, INF)
	var rec := w.record_for(slot, "wall", 0, _v3(p))
	var n := w.here(slot).size()
	var v := w.set_piece(slot, rec)
	ValleyWorks.planted = &"any_land"
	var v2 := w.may_set(slot, rec)
	ValleyWorks.planted = &""
	ok("REFUSED", label, not bool(v["ok"]) and String(v["why"]) == why and w.here(slot).size() == n, String(v2["why"]) == why, "'%s' at %s" % [String(v.get("line", "")), str(p)])


func _refused(c: Vector2) -> void:
	await _refuse("not on the country's road", _nearest(c, func(p: Vector2) -> bool: return lv.world.road_edge_at(p.x, p.y) < -0.8), "road")
	await _refuse("not in the country's water", _nearest(c, func(p: Vector2) -> bool: return lv.world.river_edge_at(p.x, p.y) < -1.0 and lv.world.road_edge_at(p.x, p.y) > 6.0), "water")
	var homes: Array[Vector2] = []
	for rec: Dictionary in lv.world.region.design.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			homes.append(b["pos"])
	var free := _open_lots()
	ValleyWorks.planted = &"any_land"
	var free2 := _open_lots()
	ValleyWorks.planted = &""
	ok("REFUSED", "on no house of any town of the country", homes.size() > 10 and free.is_empty(), free2.is_empty(), "%d houses, %d open: %s" % [homes.size(), free.size(), str(free.slice(0, 4))])
	var ricks := _open_fields()
	ValleyWorks.planted = &"any_land"
	var ricks2 := _open_fields()
	ValleyWorks.planted = &""
	ok("REFUSED", "nor where a town's rick or scarecrow stands on its field", ricks.x > 0 and ricks.y == 0, ricks2.y == 0, "%d of %d open" % [ricks.y, ricks.x])
	var spots := _open_places()
	ValleyWorks.planted = &"no_places"
	var spots2 := _open_places()
	ValleyWorks.planted = &""
	ok("REFUSED", "nor where a place of the country stands, its body grown or not", spots.x > 5 and spots.y == 0, spots2.y == 0, "%d of %d open (without the rule %d)" % [spots.y, spots.x, spots2.y])
	homes.sort_custom(func(a: Vector2, b2: Vector2) -> bool: return a.distance_squared_to(c) < b2.distance_squared_to(c))
	if not homes.is_empty():
		await arrive(homes[0] + Vector2(0, 9))
		var rec2 := w.record_for(slot, "wall", 0, _v3(homes[0]))
		lv.player_actor.global_position = _v3(homes[0] + Vector2(3, 3))
		var v := w.may_set(slot, rec2)
		ValleyWorks.planted = &"any_land"
		var v2 := w.may_set(slot, rec2)
		ValleyWorks.planted = &""
		ok("REFUSED", "nor by hand, standing before one", not bool(v["ok"]) and String(v["why"]) in ["lot", "grave"], String(v2["why"]) == String(v["why"]), "'%s'" % String(v["line"]))


## The towns' houses one could build into.
func _open_lots() -> Array[String]:
	var free: Array[String] = []
	for rec: Dictionary in lv.world.region.design.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			for o: Vector2 in [Vector2.ZERO, Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
				var at: Vector2 = (b["pos"] as Vector2) + o
				if w.land_why(slot, at) == "":
					free.append("%s at %s" % [b["id"], str(at)])
	return free


## What the towns set out on their fields: how many, and into how many of them one could build.
func _open_fields() -> Vector2i:
	var n := Vector2i.ZERO
	for st: Dictionary in lv.world.region.design.sites:
		if (st.get("half", Vector2(4.0, 4.0)) as Vector2).length() < 1.0:
			for part: Dictionary in st.get("parts", []):
				n += Vector2i(1, int(w.land_why(slot, part["pos"]) == ""))
	return n


## The country's places with a body: how many, and into the middle of how many of them one could build.
func _open_places() -> Vector2i:
	var n := Vector2i.ZERO
	var places := ValleyLife.of(lv).provider("places") as ValleyPlaces
	for r: Dictionary in places.bodies.rows.values():
		var lie: Dictionary = r.get("lie", {})
		if not lie.has("mid"):
			continue
		w._keep_at = Vector2(INF, INF)
		w._gather_keep(lie["mid"])
		n += Vector2i(1, int(w.land_why(slot, lie["mid"]) == ""))
	w._keep_at = Vector2(INF, INF)
	return n


func _press_card(id: String) -> bool:
	var i := hm.choice_index(id)
	var b := hm.card().choice_button_at(i) if i >= 0 else null
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await frames(2)
	return true


func _open_hearth(c: Vector2, off := 1.6) -> bool:
	await stand(Vector3(c.x, 0.0, c.y + off))
	lv.player_actor.face_yaw = PI
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await frames(3)
	await press(&"interact")
	return hm.card_open()


## Waits until nobody stands where the house at `o` goes up (deer and travellers pass through a wood), ten seconds at most,
## and says who it was.
func _wait_clear(o: Vector3) -> void:
	lv.player_actor.global_position = o + Vector3(2.0, 0.05, 7.5)
	await frames(20)
	for i in 20:
		var q := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(4.6, 2.0, 4.6)
		q.shape = box
		q.transform.origin = o + Vector3(2.0, 1.5, 2.0)
		q.collision_mask = 0x7FFFFFFF
		q.exclude = [lv.player_actor.get_rid()]
		var there := lv.world.get_world_3d().direct_space_state.intersect_shape(q, 8).filter(func(h: Dictionary) -> bool: return not (h["collider"] as Node).has_meta(&"works_slot") and not ValleyEarth._is_ground(h["collider"]))
		if there.is_empty():
			return
		print("  (info) in the way at %s: %s" % [str(o), str(there.map(func(h: Dictionary) -> String: return "%s (%s, layer %d) at %s" % [(h["collider"] as Node).name, (h["collider"] as Node).get_class(), h["collider"].get(&"collision_layer"), str((h["collider"] as Node3D).global_position)]))])
		await frames(30)


func _place(c: Vector2) -> void:
	var up := put("hearth", _v3(c), 0) != 0
	for i in houses.size():
		var o := _v3(c + houses[i])
		await _wait_clear(o)
		up = up and raise(o) and put("bed", o + Vector3(1.0, 0, 1.0), 0) != 0
		if i == 1:
			hm._kept_slot = -1
			var two: Dictionary = hm.survey(slot)
			var rules: Dictionary = ValleyHamlet.data()["rules"]
			var need: Variant = rules["buildings"]
			rules["buildings"] = 2                    # planted: two would do
			var easy := bool(hm.survey(slot)["ok"])
			rules["buildings"] = need
			ok("PLACE", "two houses and a hearth are no place", not bool(two["ok"]) and (two["houses"] as Array).size() == 2, not easy, "%d houses" % (two["houses"] as Array).size())
	await frames(3)
	ok("PLACE", "three houses and a hearth stand on the page", up and w.buildings(slot).size() == 3, (await _missing("door", func() -> Array: return w.buildings(slot))).size() == 3, "%d" % w.buildings(slot).size())
	var from_afar := await _open_hearth(c, 9.0)
	var unnamed := String(hm.place(slot).get("name", ""))
	var opened := await _open_hearth(c)
	ok("PLACE", "E at the hearth opens its card and it asks for a name", opened and hm.choice_index("names") >= 0, from_afar, lv.interact_prompt())
	if not opened:
		return
	await _press_card("names")
	await _press_card("name_own")
	var box := hm.name_box()
	if box != null:
		box.edit.text = NAME
		box.ok_button.pressed.emit()
		await frames(4)
	var p := hm.place(slot)
	ok("PLACE", "it is a place of the Chronicle, and told so", String(p.get("name", "")) == NAME, unnamed == NAME, "%s; %s" % [str(hm.last_result), hm.last_toast])
	if p.is_empty():
		return
	# as far from the nearest town in the Chronicle as here, and that town the nearest of the country
	var near := {}
	for h: Dictionary in lv.world.hamlet_places:
		if near.is_empty() or (h["pos"] as Vector2).distance_to(c) < (near["pos"] as Vector2).distance_to(c):
			near = h
	var rows := {}
	for t: Dictionary in lv.session.chronicle.call(&"get_settlements"):
		rows[int(t["id"])] = Vector2(float(t["x"]), float(t["z"]))
	var town_id := int(lv.session.valley_map.hamlets[int(near["idx"])]["settlement_id"])
	var off: Vector2 = ((rows[int(p["id"])] as Vector2) - (rows[town_id] as Vector2)) / 16.0 if rows.has(town_id) and rows.has(int(p["id"])) else Vector2.INF
	var here := c - (near["pos"] as Vector2)
	ok("PLACE", "the Chronicle has it where it stands, from the nearest town", off.distance_to(here) < 2.0, off.distance_to(-here) < 2.0, "%s from %s, here %s" % [str(off), hm.town_name(town_id), str(here)])
	ok("PLACE", "its road is the country's", int(p["road_m"]) == hm._road_m(_v3(c)), int(p["road_m"]) == hm._road_m(_v3(_nearest(c, func(q: Vector2) -> bool: return lv.world.road_edge_at(q.x, q.y) < -0.8))), "%d m" % int(p["road_m"]))
	lv.session.surfaces.credit_goods(slot, &"grain", 20)
	hm._show("hearth", "")
	var ungiven := float(hm.place(slot)["food"])
	for _k in 3:
		await _press_card("give:grain:5")
	ok("PLACE", "his grain goes into its store", float(hm.place(slot)["food"]) > float(p["food"]), ungiven > float(p["food"]), "%.0f" % float(hm.place(slot)["food"]))
	await _press_card("leave")


## Days pass until a household has come; by day they are on the page's ground, out of doors and in nobody's wall.
func _folk(c: Vector2) -> void:
	var days := 0
	var came0 := int(hm.place(slot).get("came", 0))
	while days < 60 and int(hm.place(slot).get("came", 0)) == 0:
		await to_hour(10)
		days += 1
		await wait_for(func() -> bool: return not hm._dirty, 5.0)
		if float(hm.place(slot).get("food_days", 0.0)) < 25.0:
			hm.act(slot, ValleyHamlet.ACT_GIVE, PackedInt64Array([0, 500]))
	print("  (info) %d days; %s; needs %s" % [days, hm.last_toast, str(hm.place(slot).get("needs", []))])
	await to_hour(10)
	await stand(Vector3(c.x, 0.0, c.y + 1.6))
	await wait_for(func() -> bool: return not hm.people.folk.is_empty() and hm.people.folk.all(func(f: ValleyHamletPeople.Folk) -> bool: return f.walk == null), 90.0)
	var n := hm.people.folk.size()
	ok("FOLK", "a household has come to live there", n > 0 and int(hm.place(slot)["came"]) > 0, came0 > 0, "%d people after %d days" % [n, days])
	var bad := _astray(c)
	if n > 0:
		ok("FOLK", "they stand on the page's ground by the fire and the houses", bad == 0, _astray_lifted(c) == 0, "%d astray" % bad)


## The same count with one of them held two metres up.
func _astray_lifted(c: Vector2) -> int:
	if hm.people.folk.is_empty():
		return 0
	var f0: ValleyHamletPeople.Folk = hm.people.folk[0]
	var was := f0.pos
	f0.pos.y += 2.0
	var n := _astray(c)
	f0.pos = was
	return n


func _astray(c: Vector2) -> int:
	var n := 0
	for f: ValleyHamletPeople.Folk in hm.people.folk:
		var g := lv.world.ground_y_at(f.pos.x, f.pos.z)
		n += int(absf(f.pos.y - g) > 0.35 or Vector2(f.pos.x, f.pos.z).distance_to(c) > 60.0 or (hm.people.out_of_doors(f) and hm.people.inside_house(Vector2(f.pos.x, f.pos.z), 0.0)))
	return n


func _records() -> String:
	return JSON.stringify(w.capture_slot(slot))


func _spot_kept(c: Vector2) -> bool:
	var h := hm._hearth_of(slot)
	return Vector2(h.x, h.z).distance_to(c) < 1.1 and not hm.interact_candidates(Vector3(h.x, lv.world.ground_y_at(h.x, h.z), h.z)).is_empty()


func _away(c: Vector2) -> void:
	var was := _records()
	var folk := int(hm.place(slot)["population"])
	ok("AWAY", "before he goes every wall and floor is where it was set", _wrong(c) == 0, (await _without_bodies(_wrong.bind(c))) == 0, "%d wrong" % _wrong(c))
	await arrive(Vector2(8, 8))
	var far := -c.normalized() * 700.0
	var gone_far := lv.world.ground_can_be_at(far.x, far.y)
	if gone_far:
		lv.world.teleport_player(lv.player_actor, Vector3(far.x, lv.world.ground_y_at(far.x, far.y) + 0.1, far.y))
	var region: RegionPager = lv.world.region
	var gone := func(p: Vector2) -> bool:
		var b := region.block_at(p.x, p.y)
		return b == null or not b.ground_live
	var let_go := await wait_for(gone.bind(c), 120.0)
	await to_hour(10)
	await frames(30)
	ok("AWAY", "the page's ground is let go when he is far off", let_go, gone.call(Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z)), str(lv.player_actor.global_position))
	ok("AWAY", "the pieces and the place are kept meanwhile", _records() == was and w.buildings(slot).size() == 3 and hm.place(slot)["name"] == NAME and int(hm.place(slot)["homes"]) == 2, (await _missing("wall", _records)) == was,
		"%d homes, %d people (were %d)" % [int(hm.place(slot)["homes"]), int(hm.place(slot)["population"]), folk])
	ok("AWAY", "nobody falls out of a page that is not there", _astray(c) == 0 and not hm.people.folk.is_empty(), _astray_lifted(c) == 0, "%d astray" % _astray(c))
	var m := c + houses[0] + Vector2(2, 2.6)
	var back := await arrive(m)
	await frames(40)
	var here := lv.player_actor.global_position
	ok("AWAY", "back again he stands on his own floor", back and not lv.world.is_held(lv.player_actor) and _on_floor(here, m, 0.5), _on_floor(here + Vector3(0, 0.5, 0), m, 0.5), "%.2f m off" % (here.y - lv.world.ground_y_at(m.x, m.y)))
	var t0 := Time.get_ticks_msec()                 # a house across a block's border: that block's ground comes a moment after his own
	var all_live := await wait_for(func() -> bool: return houses.all(func(o: Vector2) -> bool: return lv.world.ground_live_at(c.x + o.x + 2.0, c.y + o.y + 2.0)), 30.0)
	await frames(4)
	print("  (info) the ground under all three houses is back after %d ms more (%s)" % [Time.get_ticks_msec() - t0, all_live])
	if _wrong(c) > 0:
		print("  (info) %s" % str(wrong_at))
	ok("AWAY", "every wall and floor is where it was", _wrong(c) == 0, (await _without_bodies(_wrong.bind(c))) == 0, "%d wrong" % _wrong(c))
	ok("AWAY", "and the hearth is the place's", _spot_kept(c), _spot_kept(c + Vector2(5, 0)))


func _on_floor(at: Vector3, m: Vector2, near: float) -> bool:
	return absf(at.y - lv.world.ground_y_at(at.x, at.z)) < 0.15 and Vector2(at.x, at.z).distance_to(m) < near


func _save(c: Vector2) -> void:
	var was := _records()
	var pid := int(hm.place(slot)["id"])
	var st0 := JSON.stringify(hm.capture_slot(slot))
	var m := c + houses[1] + Vector2(2, 2.6)
	await arrive(m)
	await frames(10)
	if not await round_trip():
		ok("SAVE", "Save, title, Continue", false, false)
		return
	await wait_for(func() -> bool: return not lv.world.is_held(lv.player_actor), 150.0)
	var all_live := await wait_for(func() -> bool: return houses.all(func(o: Vector2) -> bool: return lv.world.ground_live_at(c.x + o.x + 2.0, c.y + o.y + 2.0)), 30.0)      # as in AWAY
	await frames(60)
	print("  (info) the ground under all three houses is back: %s; %s" % [all_live, str(wrong_at) if _wrong(c) > 0 else "nothing wrong"])
	var at := lv.player_actor.global_position
	ok("SAVE", "Continue sets him down in the house he saved in", not lv.world.is_held(lv.player_actor) and _on_floor(at, m, 1.0), _on_floor(at + Vector3(0, 0.5, 0), m, 1.0), str(at))
	ok("SAVE", "the same pieces stand", _records() == was and w.buildings(slot).size() == 3 and _wrong(c) == 0, (await _without_bodies(_wrong.bind(c))) == 0, "%d wrong" % _wrong(c))
	ok("SAVE", "walkers know the walls again", HandBars.at(c + houses[0] + Vector2(3, 0)) == HandBars.WALL, HandBars.at(c + Vector2(0, 30)) == HandBars.WALL)
	ok("SAVE", "the same place at the same hearth", int(hm.place(slot).get("id", 0)) == pid and String(hm.place(slot)["name"]) == NAME and JSON.stringify(hm.capture_slot(slot)) == st0 and _spot_kept(c), _spot_kept(c + Vector2(5, 0)), st0)
	var afar := await _open_hearth(c, 9.0)
	ok("SAVE", "its card opens by key", await _open_hearth(c), afar, String(hm.card_spec(slot, "hearth")["title"]))
	if hm.card_open():
		await _press_card("leave")
