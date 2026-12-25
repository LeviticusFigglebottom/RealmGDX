extends SceneTree
## Cloud SK magic, a spell bound to a blade (docs/cloud/sk/MAGIC.md; rows P27 and A113), lived from New Journey ("hybrid": a
## sword and a staff) by keys and card buttons: iron bought at the smithy, herbs at the wise-woman's bench, a Flame Touch
## written and bound at her table, a foe on the road cut with it by the attack key.
## Seeded and placed, said here: Elements and Mysteries to 16 and the purse to 400 (hours of casting and work); the
## toll-takers are put ahead on the road as test_sk_magic_foes does, and the hero is kept from falling; for BL6 the
## blows left are set to two (twelve blows are SB7's); for BL8 Rot is given to him (its own lesson is test_sk_magic_places).
##   BL0  New Journey boots; with no practice the table says nothing of blades (the first hour is as it was)
##   BL1  iron at the smithy and herbs at the bench, by their cards
##   BL2  a Flame Touch written and bound by the cards: the goods and two hours go, the HUD names the blade, the pool is less
##   BL3  a straw man struck by the attack key spends nothing
##   BL4  a toll-taker struck by the attack key burns ("Alight" on his bar) and a blow is spent
##   BL5  F5, F9: the blade, its blows and the held Will are as they were
##   BL6  its last blow is told, the Will is his again, the next blow is plain steel
##   BL7  filled again at the table by its card, for herbs alone
##   BL8  Rot on the drawn blade in the street: a cry and one charge, not a second that day (with the blade put away: none)
##   BL9  the watch's fine paid by its card if it reaches him; let go of at the table: the blade is plain, the Will free
## Planted faults (SK_MAGIC_FAULT, sk_magic_journey.gd plant): binding.level=0 BL0, binding.hold_will BL2, binding.charges=1 BL2
## to BL7, bodies.schools.heat BL4, binding.renew.cost BL7, binding.look_s=9999 BL8.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_binding.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley
var slot := 0
var keep := false
var swung := 0                 # how many presses of the last _strike became a swing


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1100.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog: past 1100 s")
		quit(2))
	process_frame.connect(func() -> void:
		if keep and is_instance_valid(v) and is_instance_valid(v.player_actor):
			v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
			v.player_actor.vitals.stamina = v.player_actor.vitals.max_stamina)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep = false
	await LJ.finish(self, j)
	print("sk_magic_binding: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 10 else 0)


func craft() -> SpellCraft:
	return ValleyMagicLife.craft(v)


func ml() -> ValleyMagicLife:
	return ValleyMagicLife.of(v)


func blade() -> ItemModel:
	return SpellBinding.in_hand(craft(), slot)


func left() -> int:
	return int(SpellBinding.of_item(blade()).get("left", -1))


func pool() -> float:
	return float(v._valley_spells().will_of(v.player_actor.actor_id).max)


func hud_name() -> String:
	return String(v.hud._weapon_lbl.text) if v.hud._weapon_lbl != null else String(v.hud._weapon_name)


func ids() -> Array:
	return Array(LJ.card_ids(v))


## The sword to hand by its quick key.
func sword() -> bool:
	var g: PlayerGear = v.valley_gear.gear
	for n in range(1, 8):
		var it := g.item(int(g.quick(n).get("item_id", 0)))
		if it != null and GearCatalog.kind(it) == &"weapon" and not GearCatalog.is_focus(it) and SpellBinding.refuses(it) == "":
			if g.in_hand() == null or g.in_hand().item_id != it.item_id:
				await J.press(self, QuickBar.action_of(n))
				await J.frames(self, 20)
			return g.in_hand() != null and g.in_hand().item_id == it.item_id
	return false


## One of the station's lots, by the interact key and its card.
func _buy(station: String, times: int) -> void:
	await LJ.walk_to(self, v, ValleyCraftStations.anchor_of(v, station), 0.8)
	await J.press(self, &"interact")
	for _i in times:
		if not "buy" in ids():
			await J.press(self, &"interact")
		LJ.press_card(v, "buy")
		await J.frames(self, 6)
	await _esc()


func _esc() -> void:
	ml().close_card()
	for _i in 4:
		if not v._is_any_modal_open():
			return
		await J.press(self, &"dialogue_close")
		await J.press(self, &"ui_cancel")


func iron() -> int:
	return v.session.surfaces.goods_of(slot, &"iron")


func herbs() -> int:
	return StationCraft.flora_count(v.session, slot, "herbs")


## The attack key at a body until `cond` or `n` presses; how many of the presses it took.
func _strike(where: Callable, n: int, cond: Callable) -> int:
	swung = 0
	for i in n:
		var at: Vector3 = where.call()
		if at == Vector3.INF:
			return i
		var me := v.player_actor.global_position
		if Vector2(at.x - me.x, at.z - me.z).length() > 1.5 or Vector2(at.x - me.x, at.z - me.z).length() < 0.7:
			var away := Vector3(me.x - at.x, 0.0, me.z - at.z)
			LJ.stand(v, at + (away.normalized() if away.length() > 0.05 else Vector3.BACK) * 1.2, at)
		v.player_ctrl.cam_yaw = atan2(at.x - v.player_actor.global_position.x, at.z - v.player_actor.global_position.z) + PI
		LJ.face(v, at)
		# Held for whole steps of the body: headless frames can be shorter than a step, and a click between two is never read.
		Input.parse_input_event(LJ.action_event(&"attack", true))
		for _k in 4:
			await physics_frame
		Input.parse_input_event(LJ.action_event(&"attack", false))
		var began := false
		for _k in 90:
			if not began and v.player_actor.fsm.is_attack():
				began = true
				swung += 1
			if cond.call():
				return i + 1
			if not v.player_actor.fsm.is_attack() and _k > 6:
				break
			LJ.face(v, where.call() if where.call() != Vector3.INF else at)
			await physics_frame
	return n


func _foe() -> Dictionary:
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	for id: Variant in wild.live_of(slot).get("fighters", []):
		var r: Dictionary = v.combat_encounters._targets_by_id.get(String(id), {})
		if bool(r.get("alive", false)):
			return r
	return {}


func _foe_at() -> Vector3:
	var f := _foe()
	return f["pos"] if not f.is_empty() else Vector3.INF


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_binding")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("BL0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	J.plant()
	v.enable_autosave = false
	await J.frames(self, 10)
	slot = v.local_slot
	await sword()
	await J.open_place(self, v, "table")
	var first := ids()
	_gate("BL0", "write" in first and not first.any(func(id: String) -> bool: return id.get_slice("|", 0) in SpellBindingCard.IDS), "a beginner's table says nothing of blades", str(first))
	ml().close_card()

	J.grant(v, 16, 400, [], [])
	var had := [iron(), herbs()]
	await _buy("forge", 1)
	await _buy("bench", 3)
	_gate("BL1", iron() - int(had[0]) == 1 and herbs() - int(had[1]) == 6, "iron from the smithy, herbs from the bench", "iron %d->%d herbs %d->%d, %d cp left" % [had[0], iron(), had[1], herbs(), craft().coin(slot)])

	await _binds()
	await _post()
	await _road()
	await _street()
	await _end(j)


func _binds() -> void:
	await J.staff(self, v)
	await J.open_place(self, v, "table")
	var staffed: String = _hint("bind")
	ml().close_card()
	await J.write(self, v, [["heat", "touch"]])
	var armed := await sword()
	var was := [iron(), herbs(), pool(), craft().now_tick(), hud_name()]
	await J.open_place(self, v, "table")
	var open := await J.click(self, v, "bind")
	var done := await J.click(self, v, "bind|0")
	await J.frames(self, 10)
	_gate("BL2", armed and staffed.contains("staff") and open and done and left() == 12 and was[0] - iron() == 1 and was[1] - herbs() == 4 and craft().now_tick() - int(was[3]) >= 110
		and is_equal_approx(pool(), float(was[2]) - 16.0) and hud_name().contains("Flame bound (12)") and ml().last_line.contains("Flame is bound"),
		"a Flame Touch is written and bound by the cards", "staff in hand: '%s'; iron %d->%d herbs %d->%d %d minutes, Will %.0f->%.0f, HUD '%s'->'%s', said '%s'" % [
			staffed, was[0], iron(), was[1], herbs(), craft().now_tick() - int(was[3]), was[2], pool(), was[4], hud_name(), ml().last_line])
	await _esc()


func _hint(id: String) -> String:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	var spec: Dictionary = c.get(&"_spec") if c != null and bool(c.call(&"is_open")) else {}
	for r: Dictionary in spec.get("choices", []):
		if String(r["id"]) == id:
			return String(r.get("hint", ""))
	return ""


func _post() -> void:
	var post: Vector3 = v.combat_encounters.get_target_status("dummy_timber").get("pos")
	await LJ.walk_to(self, v, post + Vector3(0.0, 0.0, 1.2), 0.0)
	var hits := [0]
	var hear := func(h: Dictionary) -> void: hits[0] += int(String(h.get("target_kind", "")) == "dummy")
	v.combat_encounters.combat_hit.connect(hear)
	var n := await _strike(func() -> Vector3: return post, 8, func() -> bool: return hits[0] >= 2)
	v.combat_encounters.combat_hit.disconnect(hear)
	_gate("BL3", hits[0] >= 2 and left() == 12, "straw spends nothing", "%d blows on the post (%d presses, %d swings), %d left; he stands %.2f m off, modal %s, stamina %.0f, stowed %s, last hit %s" % [hits[0], n, swung,
		left(), v.player_actor.global_position.distance_to(post), v._is_any_modal_open(), v.player_actor.vitals.stamina, v.hands_stowed_by, v.dungeon_fight().last_of(slot).get("target_id", "none")])


func _meet() -> bool:
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var roads := wild.roads(v)
	var best := ""
	for id: String in roads.keys():
		if best == "" or float(roads[id].s1) > float(roads[best].s1):
			best = id
	var xz: Vector2 = wild._road_xz(roads[best], minf(150.0, float(roads[best].s1) - 40.0))
	await LJ.walk_to(self, v, LJ.ground(v, Vector3(xz.x, 0.0, xz.y)), 0.0)
	if not wild.live_of(slot).is_empty():
		wild._clear(v, slot)
	var place := wild.place_info(v, v.player_actor.global_position)
	var e := wild._make(v, "highwaymen", wild.read_world(v, place), place, {}, 9001, WildEncounters.now_min(v))
	wild._live[slot] = e
	await LJ.walk_to(self, v, e["pos"], 1.6)
	await LJ.press(self, v, &"interact")
	var pressed := LJ.press_card(v, "fight")
	await J.frames(self, 4)
	return pressed and not _foe().is_empty()


func _road() -> void:
	keep = true
	var met := await _meet()
	var tells := [""]
	var f := _foe()
	if met:
		f["hp"] = 400.0                                # (he outlasts the test)
		f["max_hp"] = 400.0
	var n0 := left()
	var h0 := float(f.get("hp", 0.0))
	var swings := await _strike(_foe_at, 25, func() -> bool:
		if left() < n0 and tells[0] == "":
			tells[0] = str(SpellField.of(v).statuses(String(_foe().get("id", ""))).keys()) + " " + _bar()
		return left() < n0)
	await J.frames(self, 6)                            # (the HUD reads the blade on its next frame)
	_gate("BL4", met and left() == n0 - 1 and String(tells[0]).contains("burning") and String(tells[0]).contains("Alight") and hud_name().contains("(%d)" % left()), "a foe on the road burns by the blade",
		"%d presses, he %.0f->%.0f, %s, HUD '%s'" % [swings, h0, float(_foe().get("hp", 0.0)), tells[0], hud_name()])

	var was := [left(), pool(), craft().bound(slot).duplicate(true)]
	await J.press(self, &"quick_save")
	await J.frames(self, 20)
	SpellBinding._write(craft(), slot, blade(), {})     # (what comes back comes from the file)
	craft().from_dict(slot, {})
	await J.press(self, &"quick_load")
	await J.frames(self, 40)
	_gate("BL5", [left(), pool(), craft().bound(slot)] == was and hud_name().contains("Flame bound (%d)" % left()), "quick save and quick load keep it", "%s -> %s HUD '%s'" % [was, [left(), pool(), craft().bound(slot)], hud_name()])

	var b := SpellBinding.of_item(blade()).duplicate()
	b["left"] = 2
	SpellBinding._write(craft(), slot, blade(), b)
	if _foe().is_empty():
		await _meet()
	for x: Dictionary in v.combat_encounters._fighters:
		if bool(x.get("hostile", false)):
			x["hp"] = 400.0
			x["max_hp"] = 400.0
	var held := pool()
	ml().last_line = ""
	await _strike(_foe_at, 40, func() -> bool: return left() == 0)
	await J.frames(self, 6)
	var said := ml().last_line
	var hits := [0]
	var hear := func(h: Dictionary) -> void: hits[0] += int(String(h.get("source", "")) == "melee")
	v.combat_encounters.combat_hit.connect(hear)
	SpellField.of(v)._st.clear()
	await _strike(_foe_at, 25, func() -> bool: return hits[0] >= 1)
	v.combat_encounters.combat_hit.disconnect(hear)
	var after: Dictionary = SpellField.of(v).statuses(String(_foe().get("id", "")))
	_gate("BL6", left() == 0 and said.contains("spent") and is_equal_approx(pool(), held + 16.0) and craft().bound(slot).is_empty() and hits[0] >= 1 and after.is_empty() and hud_name().contains("Flame spent"),
		"the last blow is told and the Will comes back", "said '%s', Will %.0f->%.0f, then %d blows of plain steel %s, HUD '%s'" % [said, held, pool(), hits[0], after, hud_name()])
	(ValleyLife.of(v).provider("wild") as WildEncounters)._clear(v, slot)
	keep = false

	var h := herbs()
	var i0 := iron()
	await J.open_place(self, v, "table")
	var ok := await J.click(self, v, "renew")
	await J.frames(self, 10)
	_gate("BL7", ok and left() == 12 and h - herbs() == 2 and iron() == i0 and is_equal_approx(pool(), held) and hud_name().contains("Flame bound (12)"), "filled again at the table for herbs",
		"herbs %d->%d, %d blows, said '%s'" % [h, herbs(), left(), ml().last_line])
	await _esc()


func _bar() -> String:
	var out := PackedStringArray()
	for l: Node in v.hud.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text.contains("Alight"):
			out.append((l as Label).text)
	return " ".join(out)


func _charges() -> int:
	return v.session.deeds.log.filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "IllegalCasting").size()


func _eyes() -> int:
	var dl: ValleyDeeds = v.session.deeds
	dl.ensure()
	var at := v.player_actor.global_position
	var pr := v._deeds_presenter()
	return CrimeWitness.witnesses(dl.store, dl.join_slot(slot), 0, at, MagicLaw.eyes(pr.observers(), at, 12.0), pr._los).size()


## Before people who look his way, until `cond` or `secs`.
func _walk_about(secs: float, cond: Callable) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		var best := Vector3.INF
		var n := 0
		var obs: Array = v._deeds_presenter().observers()
		for o: Dictionary in obs:
			var p: Vector3 = (o["pos"] as Vector3) + (o["facing"] as Vector3) * 4.0
			var k := obs.filter(func(q: Dictionary) -> bool: return (q["pos"] as Vector3).distance_to(p) < 9.0).size()
			if k > n and Vector2(p.x, p.z).length() < 50.0:
				n = k
				best = p
		if best != Vector3.INF:
			await LJ.walk_to(self, v, best, 0.0)
		for _i in 160:
			if cond.call():
				return true
			await physics_frame
	return false


func _street() -> void:
	J.grant(v, 16, 300, ["rot"], [])
	v.session.surfaces.credit_goods(slot, &"iron", 1)
	StationCraft.add_flora(v.session, slot, "herbs", 4)
	v.session.purse.reconcile(slot)
	await J.write(self, v, [["rot", "touch"]])
	await J.open_place(self, v, "table")
	await J.click(self, v, "bind")
	var warned := _hint("bind|1")
	await J.click(self, v, "bind|1")
	await _esc()
	var bound := String(SpellBinding.of_item(blade()).get("school", ""))
	var c0 := _charges()
	await J.press(self, QuickBar.action_of(v.valley_gear.gear.quick_cell_of(blade().item_id)))      # put away
	await J.frames(self, 20)
	var seen := [0]
	await _walk_about(12.0, func() -> bool:
		seen[0] = maxi(seen[0], _eyes())
		return false)
	var away := _charges() - c0
	await sword()
	var cried := await _walk_about(150.0, func() -> bool: return _charges() > c0)
	var line := ml().last_line
	var law := ml().last_law
	seen[0] = 0
	await _walk_about(12.0, func() -> bool:
		seen[0] = maxi(seen[0], _eyes())
		return false)
	_gate("BL8", bound == "rot" and warned.contains("banned") and away == 0 and cried and _charges() == c0 + 1 and String(law.get("crime", "")) == "forbidden" and seen[0] > 0,
		"Rot on a drawn blade is cried once", "hint '%s'; put away %d, drawn %d; '%s'; eyes on it afterwards %d" % [warned, away, _charges() - c0, line, seen[0]])
	await _esc()

	var p0 := pool()
	await J.open_place(self, v, "table")
	var fined := -1
	for _i in 3:                                       # (the watch he was cried to may reach him first: he pays by their card)
		if not "arrest:pay" in ids():
			break
		var c1 := craft().coin(slot)
		await J.choose(self, v, "arrest:pay")
		await J.frames(self, 40)
		fined = c1 - craft().coin(slot)
		await _esc()
		await J.open_place(self, v, "table")
	var row := ids().filter(func(id: String) -> bool: return id.begins_with("loose|"))
	var ok := row.size() == 1 and await J.click(self, v, String(row[0]))
	await J.frames(self, 6)
	_gate("BL9", ok and left() == -1 and is_equal_approx(pool(), p0 + 16.0) and not hud_name().contains("Rot"), "let go of, the blade is plain and the Will free", "%s Will %.0f->%.0f HUD '%s', fined %d, card %s" % [row, p0, pool(), hud_name(), fined, ids()])
	ml().close_card()
