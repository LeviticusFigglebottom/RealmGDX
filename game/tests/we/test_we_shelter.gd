extends SceneTree
## Cloud WE: what keeps the weather off (WeShelter, docs/cloud/we/shelter.md). Pure and with bodies stood up in an empty world; no journey.
##   SH1  the rule on boxes: a slab is a roof, a beam, a branch and a tree's crown are none; a wall keeps off the wind that comes over it and no other
##   SH2  every kind of place that has a body, on three seeds: where one can walk in and stand dry; every room a body names (hook `inside`) that has a
##        roof is found by itself, without a list
##   SH3  what the grown body promises the world keeps: at each dry spot the rays find a roof, and the walls it names; over the open ground round it none
##   SH4  the same seed the same spots; what it costs on the worker
##   SH5  what it does to a body: an hour of a storm in the open, under a roof, in a room, by the sim's own steps
##   SH7  "wait until it has gone by": over forty seeds and four seasons it has gone by when he has waited so long, and not half an hour before; where
##        the card does not offer it, it holds as long as he can wait
##   SH8  an open fire goes down in rain and storm and burns in soft snow; a camp's by the road, a place's; under a roof it burns on
##   SH6  planted: a body with its roof taken off has no dry spot; rays that take a crown for a roof are caught
## godot --headless --path game --script res://tests/we/test_we_shelter.gd [-- kinds=windmill,witch_hut table=1]

var checks := 0
var fails := 0
var opt := {}


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	for s: String in OS.get_cmdline_user_args():
		opt[s.get_slice("=", 0)] = s.get_slice("=", 1)
	_run.call_deferred()


func _box(root: Node3D, at: Vector3, size: Vector3, nm := "Box") -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nm
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	root.add_child(b)
	b.position = at
	return b


func _made(kind: String, seed_v: int, more := {}) -> Dictionary:
	var spec := PoiBody.spec_of(kind, seed_v, "temperate_meadow", "hearthfolk", more)      # land: ok, a hand-made spec
	spec["cover"] = true
	return PoiBody.make(spec, false)


func _run() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	PoiBody.warm()
	await _boxes(root)
	await _fires(root)
	await _bodies(root)
	_on_a_body()
	_truth()
	print("RESULT test_we_shelter: %d of %d passed" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)


func _boxes(root: Node3D) -> void:
	_box(root, Vector3(0, 3, 0), Vector3(4, 0.2, 4))                      # a slab
	_box(root, Vector3(20, 3, 0), Vector3(4, 0.2, 0.15))                  # a beam
	_box(root, Vector3(40, 3, 0), Vector3(4, 2, 4), SoundFacts.CROWNS + "1")
	_box(root, Vector3(100, 3, 0), Vector3(4, 2, 4), "@StaticBody3D@7").set_meta(SoundFacts.NO_ROOM, true)      # a tree of the country whose name another had
	_box(root, Vector3(60, 1.5, -1.5), Vector3(8, 3, 0.2))                # a wall to the north
	_box(root, Vector3(80, 14, 0), Vector3(4, 0.2, 4))                    # a roof of a cathedral, or a bridge far above
	await physics_frame
	await physics_frame
	var sp := root.get_world_3d().direct_space_state
	_ok("SH1", WeShelter.over(sp, Vector3.ZERO), "a slab over him is a roof")
	_ok("SH1", not WeShelter.over(sp, Vector3(20, 0, 0)), "a beam is none")
	_ok("SH1", not WeShelter.over(sp, Vector3(40, 0, 0)), "a tree's crown is none")
	_ok("SH1", not WeShelter.over(sp, Vector3(100, 0, 0)), "nor a crown that has lost its name")
	_ok("SH1", not WeShelter.over(sp, Vector3(80, 0, 0)), "what is 14 m up is none")
	var south := WeShelter.here(sp, Vector3(60, 0, 0), Vector3(0, 0, 12))            # it blows from the north, over the wall
	var west := WeShelter.here(sp, Vector3(60, 0, 0), Vector3(12, 0, 0))
	_ok("SH1", south["kind"] == &"lee" and west["kind"] == &"", "the wall keeps off the wind that comes over it, not the one along it", [south, west])
	_ok("SH6", _crown_is_roof(sp, Vector3(40, 0, 0)), "(planted) the bare ray takes the crown for a roof: SH1 would fail")
	for c in root.get_children():
		c.queue_free()
	await physics_frame


func _fires(root: Node3D) -> void:
	_ok("SH8", not WeShelter.fire_burns("rain") and not WeShelter.fire_burns("storm") and not WeShelter.fire_burns("blizzard") and WeShelter.fire_burns("snow") and WeShelter.fire_burns("clear") and WeShelter.fire_burns("storm", 0.0),
		"which weather puts an open fire out, and none with weather that does nothing")
	var camp := Node3D.new()
	var light := OmniLight3D.new()
	light.name = "Fire"
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	camp.add_child(light)
	camp.add_child(smoke)
	root.add_child(camp)
	WaysideLife.camp_fire(camp, false)
	var out := [light.visible, smoke.emitting]
	WaysideLife.camp_fire(camp, true)
	_ok("SH8", out == [false, false] and light.visible and smoke.emitting, "a camp's fire by the road goes down and is lit again", out)
	var st := PoiBodyStand.new()
	root.add_child(st)
	_box(root, Vector3(0, 3, 0), Vector3(4, 0.2, 4))
	var under := Node3D.new()
	var open := Node3D.new()
	root.add_child(under)
	root.add_child(open)
	open.position = Vector3(20, 0, 0)
	await physics_frame
	await physics_frame
	var u := {"flames": [under, open]}
	for kind: String in ["nomad_camp", "lighthouse"]:
		st.rows["x"] = {"kind": kind}
		var sky := PoiSky.MILD.duplicate()
		sky.merge({"live": true, "acts": true, "state": "storm"}, true)
		st._skies["x"] = sky
		for _k in 4:                                  # the game looks again and again; a roof is asked once its walls stand
			st._tend_flames("x", u)
		var wet := [under.visible, open.visible]
		sky["state"] = "clear"
		st._tend_flames("x", u)
		_ok("SH8", wet == [true, kind == "lighthouse"] and under.visible and open.visible, "%s in a storm: under a roof it burns, in the open %s; after it both burn" % [kind, "too, it is his duty" if kind == "lighthouse" else "it is out"], wet)
	for c in root.get_children():
		c.queue_free()
	await physics_frame


func _crown_is_roof(sp: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	return not sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.9, 0), p + Vector3(0, 9, 0), 1)).is_empty()


func _bodies(root: Node3D) -> void:
	var kinds: Array = PoiBody.rows().keys()
	kinds.sort()
	if opt.has("kinds"):
		kinds = Array(String(opt["kinds"]).split(","))
	var with_roof: PackedStringArray = []
	var rooms: PackedStringArray = []
	var missed: PackedStringArray = []
	var disagree: PackedStringArray = []
	var changed: PackedStringArray = []
	var cost := {}
	var n_spots := 0
	var n_open_wrong := 0
	var n_open := 0
	for kind: String in kinds:
		var began := Time.get_ticks_msec()
		var any := 0
		var room := 0
		for seed_v: int in [3, 11, 27]:
			var made := _made(kind, seed_v)
			var cover: Array = made["cover"]
			if seed_v == 3:
				var again := _made(kind, seed_v)
				if str(again["cover"]) != str(cover):
					changed.append(kind)
				cost[kind] = _cost(kind, seed_v)
			any += 1 if not cover.is_empty() else 0
			for r: Dictionary in cover:
				if WeShelter.count(int(r["bits"])) >= WeShelter.ROOM_WALLS:
					room += 1
					break
			# the same asked of the world as it stands
			var body := StaticBody3D.new()
			body.name = "Walls"
			var cs := CollisionShape3D.new()
			cs.shape = PoiBodyStand.shape_of(made["faces"])
			body.add_child(cs)
			root.add_child(body)
			await physics_frame
			await physics_frame
			var sp := root.get_world_3d().direct_space_state
			var bad := 0
			for r: Dictionary in cover:
				n_spots += 1
				var p: Vector3 = (r["pos"] as Vector3) + Vector3(0, 0.05, 0)
				var no_roof := not WeShelter.over(sp, p)
				var by_rays := WeShelter.walls_at(sp, p)
				var too_much := WeShelter.count(int(r["bits"]) & ~by_rays)      # a post or a table's edge a ray meets is passed over by voxels: that promises less, which is no fault
				if no_roof or too_much > 1:
					bad += 1
					if opt.has("table"):
						print("    %s/%d at %s: %s, walls %s by rays, %s by voxels" % [kind, seed_v, p, "no roof" if no_roof else "a roof", String.num_int64(by_rays, 2), String.num_int64(int(r["bits"]), 2)])
			if bad * 10 > cover.size():
				disagree.append("%s/%d: %d of %d" % [kind, seed_v, bad, cover.size()])
			for h: Dictionary in made["hooks"]:
				var hp: Vector3 = (h["pos"] as Vector3) + Vector3(0, 0.05, 0)
				if String(h["kind"]) == "inside" and WeShelter.over(sp, hp) and cover.is_empty():
					missed.append("%s/%d" % [kind, seed_v])
			var half := PoiBody.half_of(kind)
			for q: Vector2 in [Vector2(half.x + 4.0, 0), Vector2(-half.x - 4.0, 0), Vector2(0, half.y + 4.0)]:
				n_open += 1
				n_open_wrong += 1 if WeShelter.over(sp, Vector3(q.x, 0.05, q.y)) else 0
			body.queue_free()
		if opt.has("table"):
			print("  %s: %d of 3, room %d, %d ms" % [kind, any, room, Time.get_ticks_msec() - began])
		if any > 0:
			with_roof.append("%s %d/3%s" % [kind, any, " room" if room > 0 else ""])
			if room > 0:
				rooms.append(kind)
	print("  dry somewhere: %d kinds, in a room: %d" % [with_roof.size(), rooms.size()])
	print("  " + "; ".join(with_roof))
	_ok("SH2", opt.has("kinds") or with_roof.size() >= 15, "kinds of place where one can stand dry", with_roof.size())
	_ok("SH2", missed.is_empty(), "every roofed room a body names is found", missed)
	_ok("SH3", disagree.is_empty() and n_spots > 0, "body and world agree at the dry spots", [n_spots, disagree])
	_ok("SH3", n_open_wrong == 0, "no roof over the open ground round them", [n_open_wrong, n_open])
	_ok("SH4", changed.is_empty(), "the same seed, the same spots", changed)
	var worst := ""
	for k: String in cost:
		if worst == "" or float(cost[k]) > float(cost[worst]):
			worst = k
	print("  dearest on the worker: %s %.0f ms" % [worst, float(cost[worst])])
	_ok("SH4", float(cost[worst]) < 400.0, "finding them costs the worker less than 400 ms at any kind", "%s %.0f ms" % [worst, float(cost[worst])])
	# planted: the mill without its roof
	var spec := PoiBody.spec_of("windmill", 3, "temperate_meadow", "hearthfolk", {})      # land: ok, a hand-made spec
	spec["only_canvas"] = true
	var c: PoiCanvas = PoiBody.make(spec, false)["canvas"]
	var before := WeShelter.cover(c, PackedInt32Array()).size()
	for k in c.sz:
		for i in c.sx:
			for y in range(c.gy + 12, c.sy):
				if c.vol.get_voxel(i, y, k) != 0:
					c.vol.set_voxel(i, y, k, 0)
	_ok("SH6", before > 0 and WeShelter.cover(c, PackedInt32Array()).is_empty(), "(planted) the mill cut off at a man's height has no dry spot", before)


func _cost(kind: String, seed_v: int) -> float:
	var spec := PoiBody.spec_of(kind, seed_v, "temperate_meadow", "hearthfolk", {})      # land: ok, a hand-made spec
	spec["only_canvas"] = true
	var t1 := Time.get_ticks_usec()
	var c: PoiCanvas = PoiBody.make(spec, false)["canvas"]
	var t0 := Time.get_ticks_usec()
	WeShelter.cover(c, PackedInt32Array())
	if opt.has("table"):
		print("    %s: drawn in %.0f ms, its dry spots in %.0f" % [kind, float(t0 - t1) / 1000.0, float(Time.get_ticks_usec() - t0) / 1000.0])
	return float(Time.get_ticks_usec() - t0) / 1000.0


func _on_a_body() -> void:
	# A storm at 4 degrees with a full gale, as `ValleyShelter.env` hands it on; ten minutes of his own time.
	var out := {}
	for k: String in ["open", "roof", "room"]:
		var n := NeedsSim.new(NeedsSim.MODE_WET_COLD)
		n.register_slot(0)
		var rain: float = {"open": 0.9, "roof": 0.0, "room": 0.0}[k]
		var e := {"rain": rain, "ambient_temp_c": 4.0 + (WeShelter.num("room_c", 6.0) if k == "room" else 0.0), "insulation": 0.3, "body_tau_s": 120.0,
			"wind_chill": 0.0 if k == "room" else WeShelter.num("wind_chill", 1.2)}
		for _i in 600:
			n.tick_slot(0, 1.0, e)
		out[k] = [snappedf(float(n.state_of(0)["wetness"]), 0.1), snappedf(float(n.state_of(0)["cold"]), 0.1)]
	_ok("SH5", float(out["open"][0]) > 90.0 and float(out["room"][0]) < 1.0 and float(out["open"][1]) > float(out["roof"][1]) + 5.0 and float(out["roof"][1]) > float(out["room"][1]),
		"wet and cold in the open, less under a roof, dry in a room", out)
	_ok("SH5", float(out["room"][1]) < 35.0 and float(out["open"][1]) >= 50.0, "in a room he does not shiver, outside he does", out)


func _truth() -> void:
	var offered := 0
	var wrong: Array[String] = []
	var early := 0
	var held := 0
	for seed_v in 40:
		for season in 4:
			var at := (season * 91 + 20 + seed_v) * 1440 + 480
			var ws := WeatherClimateSim.new(seed_v + 1, ["temperate_meadow", "highland_moor", "taiga", "fen"][seed_v % 4], at, true)
			ws.advance_ticks(1441)
			if WeatherActs.shelter(ws) == &"":
				continue
			var m := ValleyShelter.fair_in(ws, ValleyRest.MAX_WAIT_MIN)
			if m < 0:
				ws.advance_ticks(ValleyRest.MAX_WAIT_MIN - 10)
				held += 1
				if WeatherActs.shelter(ws) == &"":
					wrong.append("seed %d season %d: not offered, and fair" % [seed_v + 1, season])
				continue
			offered += 1
			if m > 40:
				ws.advance_ticks(m - 35)
				early += 1 if WeatherActs.shelter(ws) != &"" else 0
				ws.advance_ticks(35)
			else:
				early += 1
				ws.advance_ticks(m)
			if WeatherActs.shelter(ws) != &"":
				wrong.append("seed %d season %d: %s after %d min" % [seed_v + 1, season, WeatherActs.state(ws), m])
	_ok("SH7", offered >= 8 and wrong.is_empty(), "when he has waited until it has gone by, it has", "%d waits, %d that hold; wrong: %s" % [offered, held, wrong])
	_ok("SH7", early == offered, "and he does not wait half an hour too long", "%d of %d" % [early, offered])
