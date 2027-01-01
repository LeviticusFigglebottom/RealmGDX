extends SceneTree
## The perks that gave nothing in the journey New Journey offers, cured (docs/cloud/sk/PERKS_COUNT.md), met in the living
## valley from New Journey by the player's own keys. Each is tried first without its perk at the same place (the planted
## fault). Not the player's doing, said here: the levels are seeded (book.seed_slot) and the choice is made at the book;
## he is wounded and chilled by the test; a pack of bandages is put in his pack; he is set down before the wall.
##   PF0  New Journey boots the valley, with the needs it offers (wet_cold)
##   PF1  athletics 2b: something that stands in the valley and is too high for anybody else (2.2 to 2.5 m), by the
##        forward and the jump key: on top of it; before the perk he ends at its foot
##   PF2  the same wall everybody climbs, a lower one of the valley's own: less time on it, and no wind spent
##   PF3  medicine 1b: a bandage by its quick key mends half as much again
##   PF4  medicine 2b: what the healer asks for dressing the same wounds is a quarter less
##   PF5  medicine 3a: chilled, his breath comes back quicker than without it
##   PF6  the card by the fire says of a perk that would add nothing that it would; and of the other nothing of the kind
##   PF7  zero orphan nodes
## Run: godot --headless --path game --script res://tests/sk/test_sk_perks_felt.gd

const LJ := preload("res://tests/life/life_journey.gd")
const HIGH := Vector2(2.2, 2.5)
const LOW := Vector2(1.0, 1.4)

var checks := 0
var fails := 0
var v: LivingValley = null
var slot := 0
var _base_orphans := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _key(action: StringName, down: bool) -> void:
	Input.parse_input_event(LJ.action_event(action, down))


func _press(action: StringName) -> void:
	_key(action, true)
	await _frames(3)
	_key(action, false)
	await _frames(3)


func _book() -> SkillBook:
	return ValleySkillBookLife.of(v).book()


## `skill`'s tier `tier` with `side` chosen (or none), nothing else learned.
func _learn(skill: String, tier: int, side := "") -> void:
	var b := _book()
	b._slots[slot] = b._blank()                  # (a choice once made stands: without this "without" was still "with")
	b._slots[slot]["seeded"] = true              # (or the start's own levels are laid over it at the next tick)
	b.seed_slot(slot, {"levels": {skill: tier * b.tier_step()}, "choices": {skill: {tier: side}} if side != "" else {}})
	await _frames(20)


# ------------------------------------------------------------------ the valley's own walls

func _down(x: float, z: float, from: float, to: float) -> Dictionary:
	return v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, from, z), Vector3(x, to, z), 1, [v.player_actor.get_rid()]))


## Things of the valley `high` over the ground before them, near where he stands: [{foot, top, dir, rise}], nearest first.
func _walls(high: Vector2, most: int) -> Array:
	var out: Array = []
	var c := v.player_actor.global_position
	for r in range(4, 90):
		for k in r * 6:
			var a := TAU * k / (r * 6.0)
			var x := c.x + cos(a) * r
			var z := c.z + sin(a) * r
			var g := float(v.world.ground_y_at(x, z))
			var foot := _down(x, z, g + 8.0, g - 1.0)
			if foot.is_empty() or absf((foot["position"] as Vector3).y - g) > 0.1 or (foot["normal"] as Vector3).y < 0.95:
				continue
			for q in 4:
				var d := Vector3(cos(TAU * q / 4.0), 0.0, sin(TAU * q / 4.0))
				var tops: Array[float] = []
				for m: float in [0.9, 1.2, 1.5]:
					var t := _down(x + d.x * m, z + d.z * m, g + 8.0, g - 1.0)
					if not t.is_empty() and (t["normal"] as Vector3).y > 0.95:
						tops.append((t["position"] as Vector3).y - g)
				# (a wall before him from side to side: under a beam he walks through, round a post he goes)
				var solid := true
				for side: float in [-0.7, 0.0, 0.7]:
					var from := Vector3(x, g + 0.6, z) + Vector3(d.z, 0.0, -d.x) * side
					solid = solid and not v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 1.0, 1, [v.player_actor.get_rid()])).is_empty()
				if solid and tops.size() == 3 and tops.min() >= high.x and tops.max() <= high.y and tops.max() - tops.min() < 0.05:
					out.append({"foot": Vector3(x, g, z), "dir": d, "rise": tops[0]})
					break
			if out.size() >= most:
				return out
	return out


## Forward and jump at it. {up: metres over its foot where he comes to stand, ticks on the wall, wind}.
func _climb(w: Dictionary) -> Dictionary:
	var a := v.player_actor
	var foot: Vector3 = w["foot"]
	var dir: Vector3 = w["dir"]
	LJ.stand(v, foot - dir * 0.6, foot + dir * 4.0)
	a.vitals.stamina = a.vitals.max_stamina
	await _frames(15)
	LJ.face(v, foot + dir * 4.0)
	v.player_ctrl.cam_pitch = 0.0
	await _frames(3)
	_key(&"move_forward", true)
	for _i in 30:
		await physics_frame
	_key(&"jump", true)
	var out := {"up": -1.0, "ticks": 0, "wind": 0.0}
	var on := false
	var had := a.vitals.stamina
	for i in 150:
		await physics_frame
		if i == 4:
			_key(&"jump", false)
		if a.climbing():
			out["ticks"] = int(out["ticks"]) + 1
			if not on:
				out["wind"] = snappedf(had - a.vitals.stamina, 0.1)
				_key(&"move_forward", false)
			on = true
		elif a.is_on_floor():
			out["up"] = maxf(float(out["up"]), a.global_position.y - foot.y)
		had = a.vitals.stamina
	if int(out["ticks"]) == 0:
		var met: Array[String] = []
		for i in a.get_slide_collision_count():
			met.append("%s %s" % [a.get_slide_collision(i).get_collider(), a.get_slide_collision(i).get_normal()])
		print("INFO no climb at %s: he stands at %s (%.2f before the foot, %.2f aside), meets %s, state %d, edge %s, edge as others %s" % [str(foot), str(a.global_position), (foot - a.global_position).dot(dir),
			(foot - a.global_position).dot(Vector3(dir.z, 0.0, -dir.x)), str(met), a.fsm.state, str(SwimController.edge_over(a, dir, -INF, RigActor.RADIUS, RigActor.WALL_MORE_M)), str(SwimController.edge_over(a, dir, -INF, RigActor.RADIUS))])
	_key(&"move_forward", false)
	await _frames(5)
	return out


func _run() -> void:
	await _frames(2)
	_base_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "sk_perks_felt")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("PF0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await _frames(30)
	slot = v.local_slot
	v.enable_autosave = false
	_gate("PF0", v.session.player_needs_mode == &"wet_cold", "New Journey boots the valley, with the needs it offers", String(v.session.player_needs_mode))
	await _the_climb()
	await _the_healing()
	await _the_card()
	await _end(j)


func _the_climb() -> void:
	# What he can walk against is solid near him only, and where a journey begins has moved (the town's own hall): looked for from six places.
	var high: Array = []
	var low: Array = []
	for at: Vector2 in [Vector2(3.5, 7.9), Vector2(22.0, 16.0), Vector2(-24.0, 6.0), Vector2(8.0, -24.0), Vector2(34.0, -10.0), Vector2(-20.0, 30.0)]:
		var g := float(v.world.ground_y_at(at.x, at.y))
		LJ.stand(v, Vector3(at.x, g + 0.1, at.y), Vector3(at.x, g, at.y + 4.0))
		await _frames(60)
		high.append_array(_walls(HIGH, 12))
		low.append_array(_walls(LOW, 12))
	print("INFO high %d low %d" % [high.size(), low.size()])
	# The first the perk takes him up (a rail, a lip or somebody may stand in the way of one or another).
	await _learn("athletics", 2, "b")
	var w := {}
	var got := {}
	for row: Dictionary in high.slice(0, 24):
		got = await _climb(row)
		print("INFO wall %.2f m at %s: %s" % [row["rise"], str(row["foot"]), str(got)])
		if float(got["up"]) > float(row["rise"]) - 0.1:
			w = row
			break
	await _learn("athletics", 2, "a")
	var plain := await _climb(w) if not w.is_empty() else {}
	_gate("PF1", not w.is_empty() and int(got["ticks"]) > 5 and float(plain["up"]) < 0.9 and int(plain["ticks"]) == 0,
		"a thing of the valley's own, too high for anybody else: forward and jump, and he is on top of it; without the perk he ends at its foot",
		"%s with %s without %s" % [str(w), str(got), str(plain)])
	var l := {}
	for row: Dictionary in low.slice(0, 12):
		plain = await _climb(row)
		if int(plain["ticks"]) > 5 and float(plain["up"]) > float(row["rise"]) - 0.1:
			l = row
			break
	await _learn("athletics", 2, "b")
	got = await _climb(l) if not l.is_empty() else {}
	_gate("PF2", not l.is_empty() and int(got["ticks"]) > 5 and int(got["ticks"]) < int(plain["ticks"]) * 0.65 and float(got["wind"]) <= 0.0 and float(plain["wind"]) > 2.0,
		"what everybody climbs takes him little over half the time and no wind", "%s with %s without %s" % [str(l), str(got), str(plain)])


## Wounded to `hp`, the bandage's quick key; what it mended.
func _bind(cell: int, hp: float) -> float:
	v.player_actor.vitals.hp = hp
	await _press(QuickBar.action_of(cell))
	await _frames(5)
	print("INFO quick %d %s: %s, modal %s" % [cell, str(v.valley_gear.gear.quick(cell)), str(v.valley_gear.last_press), str(v._is_any_modal_open())])
	return v.player_actor.vitals.hp - hp


func _the_healing() -> void:
	var g := v.valley_gear.gear
	var ids: Array[int] = []
	for i in 4:
		ids.append(int(g.take_new(GearMaker.make(g.ledger.data, "bandages", GearMaker.context(v.session, 0, "poor", 90 + i)), false).get("item_id", 0)))
	print("INFO bandages %s, on the bar %s" % [str(ids), str(g.set_quick(5, {"kind": "item", "item_id": ids[0]}))])
	await _frames(10)
	await _learn("medicine", 1, "a")
	var plain := await _bind(5, 20.0)
	if int(g.quick(5).get("item_id", 0)) == 0 or g.item(int(g.quick(5).get("item_id", 0))) == null:
		for i in ids:
			if g.item(i) != null:
				g.set_quick(5, {"kind": "item", "item_id": i})
				break
	await _learn("medicine", 1, "b")
	var kind := await _bind(5, 20.0)
	_gate("PF3", plain > 1.0 and absf(kind / plain - 1.5) < 0.03, "a bandage by its quick key mends half as much again", "%.1f without, %.1f with" % [plain, kind])

	var nd := ValleyNeeds.of(v)
	v.player_actor.vitals.hp = 20.0
	await _learn("medicine", 2, "a")
	var dear := nd.dressing_price(slot)
	await _learn("medicine", 2, "b")
	var cheap := nd.dressing_price(slot)
	_gate("PF4", dear >= 12 and cheap == int(round(dear * 0.75)), "the healer dresses the same wounds for a quarter less", "%d and %d coppers" % [dear, cheap])
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp

	var st: Dictionary = v.session.needs._slots[slot]
	var pace := []
	for side: String in ["b", "a"]:
		await _learn("medicine", 3, side)
		st["cold"] = 80.0
		st["stamina_regen_mult"] = 0.56
		pace.append(nd._cold_mult(slot))
	st["cold"] = 0.0
	st["stamina_regen_mult"] = 1.0
	_gate("PF5", absf(float(pace[0]) - 0.56) < 0.02 and absf(float(pace[1]) - 0.67) < 0.02, "chilled, his breath comes back quicker than without it", str(pace))


## Athletics 8: the hare's tenth more sprint, to one who has all the sprint there is, and the river runner's.
func _the_card() -> void:
	var b := _book()
	b._slots[slot] = b._blank()                  # (a choice once made stands: without this "without" was still "with")
	b._slots[slot]["seeded"] = true              # (or the start's own levels are laid over it at the next tick)
	b.seed_slot(slot, {"levels": {"athletics": 8 * b.tier_step()}, "choices": {"athletics": {1: "a", 2: "a", 3: "a", 4: "b", 5: "a", 6: "a", 7: "a"}}})
	await _frames(10)
	var opened := ValleySkillBookLife.of(v).open_choice_card(v)
	await _frames(10)
	print("INFO card opened %s: athletics %d of %d a tier, waiting %s, points %s" % [opened, b.level(slot, "athletics"), b.tier_step(), str(b.pending(slot)), str(b.free_points(slot))])
	var full := LJ.hint_of(v, "perk:athletics_8a")
	var other := LJ.hint_of(v, "perk:athletics_8b")
	LJ.press_card(v, "later")
	await _frames(5)
	_gate("PF6", full.contains(b.line("adds_nothing")) and other != "" and not other.contains(b.line("adds_nothing")) and b.adds_nothing(slot, "athletics_8a"),
		"the card says of a perk that would add nothing that it would, and only of that one", "'%s' / '%s'" % [full, other])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _base_orphans
	_gate("PF7", orphans <= 0, "zero orphan nodes", str(orphans))
	print("SK perks felt: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 or checks < 8 else 0)
