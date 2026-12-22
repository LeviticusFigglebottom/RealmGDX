extends SceneTree
## Cloud SK part grit: every effect key of unarmed, athletics and smithing at its consumer, with a book that has the
## perk and a book that chose the other side of the same tier (the planted fault). No valley: the consumers are
## called directly (RigActor on a test floor, SwimController with test water, ValleyRoadTravel.road_pace,
## StationCraft with a session that holds the book, ValleySkillBookLife.weapon_felt).
##   GRITK1 athletics.sprint_mult: a held sprint reaches SPRINT x 1.1 (RigActor._move); the other side leaves SPRINT
##   GRITK2 athletics.wind_mult: stamina comes back 1.2x as fast (RigActor.tick -> Vitals); the other side 1x
##   GRITK3 athletics.land_mult: a hard landing checks the stride 0.4x (RigActor landing absorb); the other side 1x
##   GRITK4 athletics.swim_mult: the stroke is 1.25x (RigActor -> SwimController.step_actor); the other side 1x
##   GRITK5 athletics.breath_mult: the grit hook keeps max breath 160 (SwimController); the other side 100
##   GRITK6 athletics.road_mult: a lone walker's trip 1.12x faster (self), a band's when leading it (band); the band
##          perk does nothing alone, nothing mounted or by ferry (ValleyRoadTravel.road_pace)
##   GRITK7 smithing.hands_add / thrift_add / sales_add at StationCraft (hand_of, forge_need, sales_cap); the other
##          side leaves each at the plain number; the kitchen is never touched
##   GRITK8 unarmed felt keys through ValleySkillBookLife.weapon_felt (stamina, reach, pierce, poise); other side 1x
##   GRITK9 the hook's day caps: a third forge shift in a day teaches nothing
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_grit_keys.gd

const GH := preload("res://scenes/valley/sk/hooks/sk_hooks_grit.gd")
const DT := 1.0 / 60.0

var checks := 0
var fails := 0


class FakeSession:
	extends RefCounted
	var game_session: GameSession


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## A book with `skill` at `level` and `side` chosen at `tier`.
func _book(skill: String, tier: int, side: String) -> SkillBook:
	var b := SkillBook.new()
	b.load_data()
	b.register_slot(0)
	b.seed_slot(0, {"levels": {skill: tier * b.tier_step()}, "choices": {skill: {tier: side}}})
	return b


func _floor(world: Node3D) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0.0, -0.5, 0.0)
	world.add_child(body)


func _actor(world: Node3D, at: Vector3, id: int, b: SkillBook) -> RigActor:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	var a := RigWorld.spawn_actor(world, at, 0.0, mat, mat, RigParts.villager(), &"blade", id)
	a.standalone = false
	a.athletic_mods = GH.body_mods(b, 0)
	return a


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	_floor(world)
	await _frames(2)

	# ---- GRITK1 sprint
	var ka := _book("athletics", 1, "a")
	var kb := _book("athletics", 1, "b")
	var s_a := _actor(world, Vector3(0.0, 0.05, 0.0), 7101, ka)
	var s_b := _actor(world, Vector3(4.0, 0.05, 0.0), 7102, kb)
	var top_a := 0.0
	var top_b := 0.0
	for _i in 90:
		for a: RigActor in [s_a, s_b]:
			a.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "sprint": true})
			a.tick(DT)
		top_a = maxf(top_a, s_a.move_speed)
		top_b = maxf(top_b, s_b.move_speed)
		await physics_frame
	_gate("GRITK1", top_b > RigActor.WALK and absf(top_a / top_b - 1.1) < 0.005,
		"athletics.sprint_mult: Long Legs sprints at SPRINT x 1.1; the other side at SPRINT", "%.3f vs %.3f" % [top_a, top_b])

	# ---- GRITK2 wind (athletics_1b vs 1a)
	for a: RigActor in [s_a, s_b]:
		a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
		a.vitals.stamina = 20.0
	for _i in 15:
		s_a.tick(DT)
		s_b.tick(DT)
	var gain_a := s_a.vitals.stamina - 20.0   # side a: no wind
	var gain_b := s_b.vitals.stamina - 20.0   # side b: Second Wind
	_gate("GRITK2", gain_a > 0.0 and absf(gain_b / gain_a - 1.2) < 0.02, "athletics.wind_mult: Second Wind brings stamina back 1.2x; the other side 1x",
		"gain %.3f vs %.3f" % [gain_b, gain_a])
	s_a.queue_free()
	s_b.queue_free()

	# ---- GRITK3 land (athletics_2b vs 2a)
	var la := _book("athletics", 2, "b")
	var lb := _book("athletics", 2, "a")
	var d_a := _actor(world, Vector3(20.0, 4.0, 0.0), 7103, la)
	var d_b := _actor(world, Vector3(24.0, 4.0, 0.0), 7104, lb)
	var got := {}   # a lambda captures locals by value: the landings are kept in a Dictionary
	d_a.landed.connect(func(i: float, _fs: float) -> void:
		if not got.has("a"):
			got["a"] = [i, float(d_a.get(&"_landing_absorb_k"))])
	d_b.landed.connect(func(i: float, _fs: float) -> void:
		if not got.has("b"):
			got["b"] = [i, float(d_b.get(&"_landing_absorb_k"))])
	for _i in 120:
		d_a.tick(DT)
		d_b.tick(DT)
		await physics_frame
	var imp := float((got.get("a", [0.0, -1.0]) as Array)[0])
	var k_a := float((got.get("a", [0.0, -1.0]) as Array)[1])
	var k_b := float((got.get("b", [0.0, -1.0]) as Array)[1])
	_gate("GRITK3", imp > 0.3 and absf(k_a - 0.4 * imp) < 0.01 and absf(k_b - imp) < 0.01,
		"athletics.land_mult: Roll the Fall takes 0.4 of a hard landing's check; the other side all of it", "impact %.2f k %.3f vs %.3f" % [imp, k_a, k_b])
	d_a.queue_free()
	d_b.queue_free()

	# ---- GRITK4 swim (athletics_2a vs 2b) and GRITK5 breath (athletics_4a vs 4b)
	var sw_a := _book("athletics", 2, "a")
	var sw_b := _book("athletics", 2, "b")
	var water := func(p: Vector3) -> float: return 2.0 if p.x > 40.0 else -INF
	var sc_a := SwimController.new(water)
	var sc_b := SwimController.new(water)
	var w_a := _actor(world, Vector3(50.0, 0.3, 0.0), 7105, sw_a)
	var w_b := _actor(world, Vector3(56.0, 0.3, 0.0), 7106, sw_b)
	w_a.slot = 0
	w_b.slot = 0
	w_a.swim_controller = sc_a
	w_b.swim_controller = sc_b
	for _i in 120:
		for a: RigActor in [w_a, w_b]:
			a.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "sprint": false})
			a.tick(DT)
		await physics_frame
	var v_a := Vector2(w_a.velocity.x, w_a.velocity.z).length()
	var v_b := Vector2(w_b.velocity.x, w_b.velocity.z).length()
	_gate("GRITK4", w_a.is_swimming and w_b.is_swimming and v_b > 0.3 and absf(v_a / v_b - 1.25) < 0.03,
		"athletics.swim_mult: Strong Stroke swims 1.25x; the other side 1x", "swimming %s/%s speed %.3f vs %.3f" % [w_a.is_swimming, w_b.is_swimming, v_a, v_b])
	var br_a := _book("athletics", 4, "a")
	var br_b := _book("athletics", 4, "b")
	var h_a := GH.new()
	h_a.book = br_a
	h_a.slot = 0
	h_a.apply_body(w_a)
	var h_b := GH.new()
	h_b.book = br_b
	h_b.slot = 0
	h_b.apply_body(w_b)
	_gate("GRITK5", is_equal_approx(float(sc_a.state_of(0).get("max_breath", 0.0)), 160.0) and is_equal_approx(float(sc_b.state_of(0).get("max_breath", 0.0)), 100.0),
		"athletics.breath_mult: Deep Lungs holds 160 breath; the other side 100", "%s vs %s" % [str(sc_a.state_of(0).get("max_breath")), str(sc_b.state_of(0).get("max_breath"))])
	w_a.queue_free()
	w_b.queue_free()

	# ---- GRITK6 road
	var r_self := _book("athletics", 3, "a")
	var r_band := _book("athletics", 3, "b")
	var p1 := ValleyRoadTravel.road_pace(r_self, 0, false, false, "road")
	var p2 := ValleyRoadTravel.road_pace(r_band, 0, true, false, "road")
	var p3 := ValleyRoadTravel.road_pace(r_band, 0, false, false, "road")
	var p4 := ValleyRoadTravel.road_pace(r_self, 0, true, false, "road")
	var p5 := ValleyRoadTravel.road_pace(r_self, 0, false, true, "road")
	var p6 := ValleyRoadTravel.road_pace(r_self, 0, false, false, "ferry")
	_gate("GRITK6", is_equal_approx(p1, 1.12) and is_equal_approx(p2, 1.12) and is_equal_approx(p3, 1.0) and is_equal_approx(p4, 1.0)
		and is_equal_approx(p5, 1.0) and is_equal_approx(p6, 1.0),
		"athletics.road_mult: Road Legs alone and Forced March at a band's head are 1.12x; neither in the other's case, mounted or by ferry",
		"%.2f %.2f %.2f %.2f %.2f %.2f" % [p1, p2, p3, p4, p5, p6])

	# ---- GRITK7 smithing at StationCraft
	var sc := StationCraft.new()
	var fs_h := _fake(_book("smithing", 1, "a"))
	var fs_h0 := _fake(_book("smithing", 1, "b"))
	var fs_t := _fake(_book("smithing", 2, "a"))
	var fs_t0 := _fake(_book("smithing", 2, "b"))
	var fs_s := _fake(_book("smithing", 3, "b"))
	var fs_s0 := _fake(_book("smithing", 3, "a"))
	var blade_need := StationCraft.needs("forge", "blade", "bloom")
	var knife_need := StationCraft.needs("forge", "knife", "bloom")
	var hand_ok := is_equal_approx(sc.hand_of(fs_h, 0, "forge"), float(StationCraft.SKILL_START) + 6.0) and is_equal_approx(sc.hand_of(fs_h0, 0, "forge"), float(StationCraft.SKILL_START)) \
		and is_equal_approx(sc.hand_of(fs_h, 0, "kitchen"), float(StationCraft.SKILL_START))
	var thrift_ok := int(StationCraft.forge_need(fs_t, 0, "forge", blade_need)["goods"]["timber"]) == 1 and int(StationCraft.forge_need(fs_t0, 0, "forge", blade_need)["goods"]["timber"]) == 2 \
		and int(StationCraft.forge_need(fs_t, 0, "forge", knife_need)["goods"]["timber"]) == 1 and int(blade_need["goods"]["timber"]) == 2
	var cap_ok := StationCraft.sales_cap(fs_s, 0, "forge") == StationCraft.SALES_PER_DAY + 1 and StationCraft.sales_cap(fs_s0, 0, "forge") == StationCraft.SALES_PER_DAY \
		and StationCraft.sales_cap(fs_s, 0, "kitchen") == StationCraft.SALES_PER_DAY
	_gate("GRITK7", hand_ok and thrift_ok and cap_ok,
		"smithing.hands_add +6 hand at the forge, thrift_add one timber less (never below one), sales_add one more sale; the other sides and the kitchen plain",
		"hand %.0f/%.0f thrift %s/%s cap %d/%d" % [sc.hand_of(fs_h, 0, "forge"), sc.hand_of(fs_h0, 0, "forge"), str(StationCraft.forge_need(fs_t, 0, "forge", blade_need)["goods"]),
			str(StationCraft.forge_need(fs_t0, 0, "forge", blade_need)["goods"]), StationCraft.sales_cap(fs_s, 0, "forge"), StationCraft.sales_cap(fs_s0, 0, "forge")])

	# ---- GRITK8 unarmed felt keys
	var base := {"family": "unarmed", "stamina_mult": 1.0, "poise_mult": 1.0, "pierce_add": 0.0, "reach_add_m": 0.0, "draw_mult": 1.0}
	var bad: Array[String] = []
	for row: Array in [[1, "b", "poise_mult", 1.2], [2, "b", "stamina_mult", 0.88], [3, "b", "reach_add_m", 0.12], [4, "b", "pierce_add", 0.1]]:
		var good := ValleySkillBookLife.weapon_felt(_book("unarmed", int(row[0]), String(row[1])), 0, base)
		var other := ValleySkillBookLife.weapon_felt(_book("unarmed", int(row[0]), "a"), 0, base)
		if absf(float(good[row[2]]) - float(row[3])) > 0.001 or absf(float(other[row[2]]) - float(base[row[2]])) > 0.001:
			bad.append("%s %s/%s" % [String(row[2]), str(good[row[2]]), str(other[row[2]])])
	_gate("GRITK8", bad.is_empty(), "unarmed felt keys (poise, stamina, reach, pierce) through weapon_felt; the legacy side leaves them plain", str(bad))

	# ---- GRITK9 day caps
	var h := GH.new()
	h.book = _book("smithing", 1, "a")
	h.slot = 0
	var x0 := h.book.xp(0, "smithing")
	var r1: Dictionary = h.call(&"_count", "smithing:shift", 1.0)
	var r2: Dictionary = h.call(&"_count", "smithing:shift", 1.0)
	var x2 := h.book.xp(0, "smithing")
	var r3: Dictionary = h.call(&"_count", "smithing:shift", 1.0)
	_gate("GRITK9", bool(r1.get("ok", false)) and bool(r2.get("ok", false)) and not bool(r3.get("ok", true)) and String(r3.get("reason", "")) == "day_cap"
		and is_equal_approx(h.book.xp(0, "smithing"), x2) and x2 > x0,
		"the day cap: a third forge shift in a day teaches nothing", "%s %s %s" % [str(r1.get("ok")), str(r2.get("ok")), str(r3)])

	world.queue_free()
	await _frames(3)
	print("SK GRIT KEYS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _fake(b: SkillBook) -> FakeSession:
	var fs := FakeSession.new()
	fs.game_session = GameSession.new(1, "sk_grit_keys", false)
	fs.game_session.register_subsystem(SkillBook.SUB_NAME, b)
	return fs
