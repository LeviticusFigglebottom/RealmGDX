extends "res://tests/wild/test_wild_scenic_reach.gd"
## Cloud Y, the scenic places' forms in the living country (REALM_REGION=1, New Journey by clicks): each one of this country's that
## has a form is come to by keys over its last 45 m three times: on foot by day, in the saddle, and on foot by night. (The way there
## from Belorgard is test_wild_scenic_reach's; here he is set down 45 m off, on the side of the road, and that is written.)
##   ST1  the form stands when he is near, on the ground, and no tree grows through it (planted: the same look finds trees in the wood round it)
##   ST2  on foot by day: found from farther than a cairn would be, reached, its prompt, its card, an act that changes something
##   ST3  in the saddle: he rides up to it (or as near as she will go: ST8 counts those), gets down by E (reined in first while she still goes, as the plate says), and has its prompt
##   ST4  by night: reached and read
##   ST7  from the road itself (within 16 m along it), looking up the gap: made out and found without leaving it, when it lies within its sight
##   ST5  F5 and F9 beside it: it stands again, found, its act as it was left
##   ST8  a horse gets up to three in four of them; where the planner found no straight way for her in the whole land, he walks the last of it
##   ST6  no SCRIPT ERROR, never through the floor
## Env: Y_COUNTRY_SEED (5), Y_SCENIC_ONLY=<form,form>, Y_LANDS=alpine,redrock_canyon,... (these lands, and two that people can
## live in, are picked in the wizard's options, "biomes.enabled"; only the asked lands' places are tried)
## Run: godot --headless --path game --script res://tests/wild/test_wild_scenic_stand.gd   (some minutes)

const OFF_M := 45.0

var on_foot: Array[String] = []      # places no horse gets up to: at the most one in four (ST8)


func _stand_near(p: Variant, at: Vector3, yaw: float, m: float) -> bool:
	var v: LivingValley = p.v
	var to := at + Vector3(sin(yaw), 0.0, cos(yaw)) * m
	to.y = v.world.ground_y_at(to.x, to.z)
	LJ.stand(v, to)
	await p.frames(5)
	var ok := await ground_ready(p, to, at)
	LJ.stand(v, Vector3(to.x, v.world.ground_y_at(to.x, to.z), to.z), at)
	await p.frames(30)
	return ok


## Boxes of the woods (not the form's own, nor the ground) within `rad` of `mid`.
## Up to `tall` metres: a crown spread over the top of a low form is a roof, not a tree through it.
func _trees(v: LivingValley, form: Node, mid: Vector3, rad: float, say := false, tall := 3.7) -> int:
	var sp := CylinderShape3D.new()
	sp.radius = rad
	sp.height = maxf(tall, 1.7) - 0.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sp
	q.transform = Transform3D(Basis.IDENTITY, mid + Vector3(0, 0.7 + sp.height * 0.5, 0))
	q.collision_mask = 1
	q.exclude = [v.player_actor.get_rid()]
	var n := 0
	for hit: Dictionary in v.player_actor.get_world_3d().direct_space_state.intersect_shape(q, 64):
		var c := hit["collider"] as CollisionObject3D
		if c == null or (is_instance_valid(form) and form.is_ancestor_of(c)):
			continue
		var d: Variant = PhysicsServer3D.shape_get_data(PhysicsServer3D.body_get_shape(hit["rid"], int(hit["shape"])))
		if d is Vector3 and (d as Vector3).x < 20.0:      # (a box of 64 m is the pager's own: ground still to come, held shut)
			n += 1
			if say:
				print("    %s of %s, half %s, %s" % [c.name, str(c.get_path()).right(70), str(d), str(PhysicsServer3D.body_get_shape_transform(hit["rid"], int(hit["shape"])).origin + c.global_position)])
	return n


## W held, the view turned to `to`; where she stops, he turns her aside for a stretch, one side and then the other, as anyone in the
## saddle does before a rock. Counted in the game's own frames, whatever the machine is busy with. The metres left.
func _ride(p: Variant, to: Vector3, stop := 3.0, max_frames := 5400) -> float:
	var v: LivingValley = p.v
	Input.action_press(&"move_forward")
	var best := INF
	var best_i := 0
	var left := INF
	var aside := 0                                    # frames still to go aside
	var turn := 0.0
	var tries := 0
	for i in max_frames:
		var q: Vector3 = v.player_actor.global_position
		left = Vector2(to.x - q.x, to.z - q.z).length()
		if left < best - 0.3:
			best = left
			best_i = i
		if left <= stop or v._is_any_modal_open():
			break
		if aside == 0 and i - best_i > 90:
			if tries >= 10:
				break
			tries += 1
			turn = deg_to_rad(60.0 + 12.0 * float(tries / 2)) * (1.0 if tries % 2 == 1 else -1.0)
			aside = 110 + 25 * tries
		if aside > 0:
			aside -= 1
			if aside == 0:
				best = left
				best_i = i
			p.look_at(q + Vector3(to.x - q.x, 0.0, to.z - q.z).normalized().rotated(Vector3.UP, turn) * 10.0 + Vector3(0, to.y - q.y, 0))
		else:
			p.look_at(to)
		await physics_frame
	Input.action_release(&"move_forward")
	await p.frames(30)
	return left


## Some frames in clear air: fog, rain and dusk shorten how far he sees (WE's weather, WeWeatherLife.eyes: its own tests hold that),
## and this suite asks what the land and the woods leave in view.
func _clear_air(p: Variant, n: int) -> void:
	var we := WeWeatherLife.on(p.v)
	for i in n:
		if we != null:
			we._eyes = 1.0
		await p.frames(1)


func _what(hit: Dictionary) -> String:
	var body := hit["rid"] as RID
	var k := int(hit["shape"])
	var tf := PhysicsServer3D.body_get_shape_transform(body, k)
	var at := (hit["collider"] as Node3D).global_transform * tf.origin
	var c := hit["collider"] as Node3D
	return "%s shape %s, middle %.1f m off the line's point and %.1f above it, metas %s, %d shapes" % [c.name, str(PhysicsServer3D.shape_get_data(PhysicsServer3D.body_get_shape(body, k))).left(60),
		Vector2(at.x - (hit["position"] as Vector3).x, at.z - (hit["position"] as Vector3).z).length(), at.y - (hit["position"] as Vector3).y, str(c.get_meta_list()), PhysicsServer3D.body_get_shape_count(body)]


func _come(p: Variant, at: Vector3) -> float:
	var left: float = await _hike(p, at)
	p.look_at(at)
	await p.frames(20)
	return left


func _run() -> void:
	var p := QP.new(self, "y_scenic_stand")
	var wall := Time.get_ticks_msec()
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var lands := OS.get_environment("Y_LANDS").split(",", false)
	var more := {"monsters.pressure": "none"}                 # the forms are asked here, not the night: what hunts in the dark beat him down at the long table (since WE's night in the woods)
	if not lands.is_empty():
		more.merge({"biomes.enabled": Array(lands) + ["temperate_meadow", "mixed_forest"], "biomes.target_count": lands.size() + 2, "biomes.overlay_rate": 4.0})
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else 5, more)
	var v: LivingValley = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("ST0", false, "New Journey boots with the country on")
		_end(p)
		return
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var only := OS.get_environment("Y_SCENIC_ONLY").split(",", false)
	var rows: Array = pl.scenic.rows.filter(func(r: Dictionary) -> bool: return only.is_empty() or only.has(String(r["form"])))
	if not lands.is_empty():
		var own := {}
		for l: String in lands:
			for poi: String in pl.wc.scenic_of(l):
				own[poi.trim_prefix("sc:")] = l
		rows = rows.filter(func(r: Dictionary) -> bool: return own.has(String(r["form"])))
		_gate("ST0b", rows.size() == own.size(), "both places of each land asked for stand in this journey's country", "%d of %d" % [rows.size(), own.size()])
	_gate("ST0", not rows.is_empty(), "this country has scenic places with a form", str(rows.map(func(r: Dictionary) -> String: return String(r["form"]))))
	var vm := ValleyMounts.of(v)
	vm.grant_horse(v.local_slot, "bramble", "test")
	var falls0 := v.world.respawns
	for r: Dictionary in rows:
		await _one(p, pl, vm, r)
	_gate("ST8", on_foot.size() * 4 <= rows.size(), "a horse gets up to three in four at the least", str(on_foot))
	_gate("ST6", p.trap.count == 0 and v.world.respawns == falls0, "no SCRIPT ERROR; never through the floor", "%d %s falls %d" % [p.trap.count, str(p.trap.lines.slice(0, 4)), v.world.respawns - falls0])
	print("  stand %s, wall %.0f s" % [str(pl.scenic.stats) if is_instance_valid(pl.scenic) else "", (Time.get_ticks_msec() - wall) / 1000.0])
	_end(p)


func _one(p: Variant, pl: ValleyPlaces, vm: ValleyMounts, r: Dictionary) -> void:
	var v: LivingValley = p.v
	var id := String(r["id"])
	var f := String(r["form"])
	var at: Vector3 = r["at"]
	var yaw := float(r["yaw"])
	var rec: Dictionary = pl.wp.places["sc:" + f]
	var found: Dictionary = pl.store(v).slot(v.local_slot)["discovered"]
	var known0 := found.has(id)
	print("  %s: %s" % [f, String(pl.place_by_id(id).get("faults", "a spot without a fault"))])
	var road: Vector2 = r["road"]
	var far := road.distance_to(Vector2(at.x, at.z))
	var off_m := clampf(far, 15.0, OFF_M)             # he comes from the road, not from behind it
	if far <= ScenicStand.seen_m("sc:" + f) - 4.0:
		LJ.stand(v, Vector3(road.x, v.world.ground_y_at(road.x, road.y), road.y), at)
		await p.frames(5)
		for i in 2400:
			# The pager holds ground still to come shut with a box of 64 m, which hides what is behind it: wait for all the way.
			var all_in := pl.scenic.is_up(id)
			for k in 9:
				var c := road.lerp(Vector2(at.x, at.z), float(k) / 8.0)
				all_in = all_in and v.world.ground_live_at(c.x, c.y)
			if all_in:
				break
			await p.frames(1)
		p.look_at(at)
		await _clear_air(p, 90)
		# He is walking the road: a bank beside it hides a thing from one step and not from the next.
		var along := (Vector2(at.x, at.z) - road).normalized().orthogonal()
		for k: float in [8.0, -8.0, 16.0, -16.0]:
			if found.has(id):
				break
			var step := road + along * k
			if not v.world.ground_live_at(step.x, step.y):
				continue
			LJ.stand(v, Vector3(step.x, v.world.ground_y_at(step.x, step.y), step.y), at)
			await p.frames(5)
			p.look_at(at)
			await _clear_air(p, 60)
		_gate("ST7 " + f, found.has(id), "made out from the road, %.0f m off" % far, str(pl.sees(v, at, ScenicStand.seen_m("sc:" + f), ScenicStand.tall_m("sc:" + f))))
		if not found.has(id):                           # what stands between: the land, or a thing
			var eye := v.player_actor.global_position + Vector3(0, 1.6, 0)
			var top := Vector3(at.x, v.world.ground_y_at(at.x, at.z) + 2.6, at.z)
			var prof := ""
			for k in range(0, 22, 2):                       # the last of the way as it is, and as the plan had it
				var c := road.move_toward(Vector2(at.x, at.z), float(k))
				prof += " %.1f/%.1f" % [v.world.ground_y_at(c.x, c.y), float(v.world.region.design.design_height(c.x, c.y))]
			print("    ground and plan from the road on, each 2 m:%s; the place %.1f/%.1f" % [prof, v.world.ground_y_at(at.x, at.z), float(v.world.region.design.design_height(at.x, at.z))])
			var rq := PhysicsRayQueryParameters3D.create(eye, top, 1, [v.player_actor.get_rid()])
			var hit := v.player_actor.get_world_3d().direct_space_state.intersect_ray(rq)
			print("    the land leaves it in view: %s; a ray meets %s" % [WildSight.ground_clear(eye, top, Callable(v.world, &"ground_y_at")), "nothing" if hit.is_empty() else "%s at %.0f m of %.0f" % [_what(hit), eye.distance_to(hit["position"]), eye.distance_to(top)]])
	else:
		print("  %s lies %.0f m off the road, farther than it is made out (%.0f)" % [f, far, ScenicStand.seen_m("sc:" + f)])
	var floor_in := await _stand_near(p, at, yaw, off_m)
	for more in 5:                                    # a busy machine: the ground gets another while
		if floor_in:
			break
		floor_in = await ground_ready(p, v.player_actor.global_position, at)
	for i in 600:
		if pl.scenic.is_up(id):
			break
		await p.frames(1)
	await p.frames(40)
	var mid := ScenicStand.middle(at, yaw, f)
	for i in 900:                                     # shaped on the plan's heights first, and again when the ground itself is in: a machine's time
		var n0 := pl.scenic.node_of(id)
		if n0 != null and absf(n0.global_position.y - v.world.ground_y_at(mid.x, mid.z)) < 0.03:
			break
		await p.frames(1)
	var node := pl.scenic.node_of(id)
	var rad := ScenicStand.radius_of("sc:" + f)
	var inside := _trees(v, node, Vector3(mid.x, v.world.ground_y_at(mid.x, mid.z), mid.z), rad - 0.5, true, ScenicStand.tall_m("sc:" + f))
	var round_it := 0
	for k in 12:
		var q := mid + Vector3(cos(TAU * k / 12.0), 0, sin(TAU * k / 12.0)) * (rad + 9.0 + 6.0 * float(k % 3))
		round_it += _trees(v, node, Vector3(q.x, v.world.ground_y_at(q.x, q.z), q.z), 6.0)
	if inside > 0:
		var woods: Object = v.world.region.get(&"places")
		print("    held: %d circles, %d within 12 m of it" % [(woods.call(&"held") as Array).size(), (woods.call(&"held") as Array).filter(func(h: Vector3) -> bool: return Vector2(h.x - mid.x, h.y - mid.z).length() < 12.0).size()])
	_gate("ST1 " + f, floor_in and node != null and inside == 0 and absf(node.global_position.y - v.world.ground_y_at(mid.x, mid.z)) < 0.05, "stands on the ground, no tree through it", "floor %s, %d inside, %d round it, ground %.2f, at %s" % [floor_in, inside, round_it, v.world.ground_y_at(mid.x, mid.z), str(node.global_position.snappedf(0.1)) if node != null else "nowhere"])
	var seen_at := found.has(id)
	var left := await _come(p, at)
	var prompt: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	var body: String = p.card_text()
	var s0 := _state(pl, v, p, id)
	var act: Dictionary = (rec["more"] as Array)[0]
	if (act["effect"] as Dictionary).has("hours"):
		act = (rec["more"] as Array)[1]
	await p.press_card(String(act["id"]))
	await p.frames(6)
	var said := String(pl.last_outcome.get("text", ""))
	var s1 := _state(pl, v, p, id)
	await p.close_all()
	_gate("ST2 " + f, found.has(id) and left <= 4.0 and prompt.ends_with("] " + String(rec["prompt"])) and body.contains(String(rec["line"]).left(30)) and str(s0) != str(s1),
		"on foot by day", "seen from %.0f m %s, %.1f m short, '%s' | %s" % [OFF_M, seen_at, left, prompt, said])

	if float(pl.place_by_id(id).get("climb", 0.0)) > WildCountry.RIDE_SLOPE:
		print("  %s: no straight way for a horse in all its land; he leaves her below and walks (ST2)" % f)
		on_foot.append(f)
		await _load_and_night(p, pl, r, at, yaw)
		return
	# The horse, set down beside him 45 m off; E up, W there, E down.
	await _stand_near(p, at, yaw, off_m)
	var hb := vm.body(v.local_slot)
	var keep := vm.keep_of(v.local_slot)                  # fed and shod: unfed for a week she walks home to her stall (lane N), and this walk goes from night to night
	if not keep.is_empty():
		keep["belly"] = 100
		keep["fed"] = int(keep["day"])
	var me: Vector3 = v.player_actor.global_position
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * 1.5
	hb.place(Vector3(me.x + side.x, v.world.ground_y_at(me.x + side.x, me.z + side.z), me.z + side.z), yaw + PI)
	hb.mode = &"idle"
	p.look_at(hb.global_position)
	await p.frames(20)
	await p.key("E")
	await p.frames(60)
	var up := vm.is_mounted(v.local_slot)
	var from: Vector3 = v.player_actor.global_position
	left = await _ride(p, at)
	print("  rode from %s to %s, %.1f m left, she refused %s, now %s, blown %s, speed %.1f" % [str(from.snappedf(0.1)), str(v.player_actor.global_position.snappedf(0.1)), left, str(hb.refusals), hb.refusal, hb.blown, hb.speed])
	if left > 6.0:
		var q3 := PhysicsShapeQueryParameters3D.new()
		var bb := BoxShape3D.new()
		bb.size = Vector3(3.0, 1.6, 3.0)
		q3.shape = bb
		q3.transform = Transform3D(Basis.IDENTITY, hb.global_position + Vector3(0, 1.2, 0))
		q3.exclude = hb.exclude + [v.player_actor.get_rid()]
		for hit: Dictionary in v.player_actor.get_world_3d().direct_space_state.intersect_shape(q3, 16):
			print("    near her: %s %s" % [str((hit["collider"] as Node).get_path()).right(80), str(PhysicsServer3D.shape_get_data(PhysicsServer3D.body_get_shape(hit["rid"], int(hit["shape"])))).left(60)])
	var rode := vm.is_mounted(v.local_slot)
	var there: Vector3 = v.player_actor.global_position
	await p.frames(60)
	# He does what the plate says: while she still goes it is "Rein in at ..." and the key stops her; the next one, "Dismount at ...",
	# sets him down (QA AUDIT_8). Standing, one press does it. Never a third, and never a word that is not so.
	var rein := MountData.prompt("rein_in").get_slice("{", 0)
	var going := absf(hb.speed) > ValleyMounts.PASSING_MPS
	var asked: String = p.hud_prompt()
	await p.key("E")
	await p.frames(70)
	var honest := asked.contains(rein) == going and vm.is_mounted(v.local_slot) == going
	if going:
		honest = honest and not (p.hud_prompt() as String).contains(rein) and absf(hb.speed) < 0.1
		await p.key("E")
		await p.frames(70)
	var down := honest and not vm.is_mounted(v.local_slot)
	print("  %s: '%s' at %s, then he is %s" % [f, asked, "a walk or more" if going else "a stand", "down" if down else "still up, or the plate was wrong"])
	hb.place(at + Vector3(sin(yaw), 0, cos(yaw)) * 14.0, yaw)        # she grazes a little way off, so that E is the place's again
	hb.mode = &"idle"
	await _come(p, at)
	prompt = p.hud_prompt()
	var to_go_m := Vector2(there.x - at.x, there.z - at.z).length()
	if up and rode and down and to_go_m > 6.0 and prompt.ends_with("] " + String(rec["prompt"])):
		# She would not go nearer though he tried her ten ways round (a chamois' ledges are no road for a horse): he got down and
		# walked. No fault of the one place; ST8 counts how many there are.
		print("  %s: she stops %.0f m short, he walks the last of it" % [f, to_go_m])
		on_foot.append(f)
		await _load_and_night(p, pl, r, at, yaw)
		return
	_gate("ST3 " + f, up and rode and down and Vector2(there.x - at.x, there.z - at.z).length() <= 6.0 and prompt.ends_with("] " + String(rec["prompt"])), "in the saddle",
		"up %s, rode to %.1f m, down %s, '%s'" % [up, Vector2(there.x - at.x, there.z - at.z).length(), down, prompt])

	await _load_and_night(p, pl, r, at, yaw)


func _load_and_night(p: Variant, pl: ValleyPlaces, r: Dictionary, at: Vector3, yaw: float) -> void:
	var v: LivingValley = p.v
	var id := String(r["id"])
	var f := String(r["form"])
	var rec: Dictionary = pl.wp.places["sc:" + f]
	var left := 0.0
	var prompt := ""
	await p.key("F5")
	await p.frames(10)
	var s2 := _state(pl, v, p, id)
	pl.store(v).slot(v.local_slot)["used"] = {}
	await p.key("F9")
	await p.frames(60)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	for i in 900:
		if pl.scenic != null and pl.scenic.is_up(id):
			break
		await p.frames(1)
	var s3 := _state(pl, v, p, id)
	_gate("ST5 " + f, pl.scenic.is_up(id) and pl.is_discovered(v, id) and s3["used"] == s2["used"] and s3["place"] == s2["place"] and s2["used"] != "[]", "after a load it stands as it was left", "%s | %s" % [str(s2), str(s3)])

	# Night: the Chronicle runs on to eleven, he comes again on foot.
	var t := int(ValleyPlaces._tick(v))
	var to_go := posmod(23 * 60 - posmod(t, 1440), 1440)
	v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"now_tick")) + to_go if v.session.chronicle.has_method(&"now_tick") else p.chron() + to_go)
	await p.frames(30)
	await _stand_near(p, at, yaw, 25.0)
	left = await _come(p, at)
	prompt = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	await p.press_card("look")
	await p.frames(6)
	var tale := String(pl.last_outcome.get("text", ""))
	await p.close_all()
	var h := ValleyPlaces.hour(v)
	_gate("ST4 " + f, (h >= 21.0 or h < 5.0) and left <= 4.0 and prompt.ends_with("] " + String(rec["prompt"])) and tale.begins_with(String(rec["tale"]).left(40)), "by night", "%02d:00, %.1f m short, '%s', %d lights" % [int(h), left, prompt, pl.scenic._lights.size()])


func _end(p: Variant) -> void:
	print("test_wild_scenic_stand: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)
