extends SceneTree
## The net and the flask of burning oil, thrown in the real Living Valley and in its barrow by the attack's own commands
## (ThrownWorks, NetCords; numbers in weapons.json `net` and `fire`). Beside each rule its planted fault, which must be seen.
##   NF1  the net opens in the air; NF2 it holds a bandit: no step, no blow, but he fights it; without it he comes (planted)
##   NF3  he is open to blows in it, and a blow lets him out sooner; NF4 one just freed is not netted again at once
##   NF5  then it lies by him and is the thrower's again; NF6 a miss lies where it fell; NF7 a chief is slowed, not held
##   NF8  a flask is used up, the next comes to hand; it burns who stands in it, for some seconds and no longer
##   NF9  the thrower too, never to death; NF10 half as long in rain and low, not at all on water, less at its edge; NF11 his own side by the journey's share
##   NF12 a cottage's matter has the fire, under his name
##   NF13 in the barrow: a net holds a goblin and fetches the spider down; a boss is slowed; fire hurts, and burns fallen bones
##   NF14 a net on the ground and the flasks in the pack are there after a save and a load
##   godot --headless --fixed-fps 60 --path game --script res://combat/tests/test_net_flask.gd

const U := preload("res://people/tests/t_util.gd")
const FOE := "bandit_skirmisher"
var u = null
var lv: LivingValley
var works: ThrownWorks


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _secs(s: float) -> void:
	for _i in int(s * 60.0):
		await physics_frame


func _give(base: String, n: int) -> Array[ItemModel]:
	var g := lv.valley_gear.gear
	var out: Array[ItemModel] = []
	for i in n:
		var it := GearMaker.make(g.ledger.data, base, GearMaker.context(lv.session, 0, "middling", 700 + i))
		g.take_new(it, false)
		out.append(it)
	g.equip(out[0].item_id)
	return out


func _count(base: String) -> int:
	return lv.valley_gear.gear.ledger.list_items(0).filter(func(it: ItemModel) -> bool: return it.base_id == base).size()


func _heaps() -> Array:
	return lv.valley_gear.gear.heaps().filter(func(h: Dictionary) -> bool: return not (h["items"] as Array).is_empty())


func _look_at(p: Vector3) -> void:
	var pc := lv.player_ctrl
	var to := p - pc.cam.global_position
	pc.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	pc.cam_yaw = atan2(-to.x, -to.z)


## Throws what is in his hand at what `aim` gives, and waits until it is down. {fired, wide0, wide1}
func _throw(aim: Callable, held := 0.03) -> Dictionary:
	var a := lv.player_actor
	lv.last_projectile_fired = {}
	_look_at(aim.call())
	await physics_frame
	a.command(&"attack_press", {"dir": &"auto"})
	var t := 0.0
	while t < held:
		_look_at(aim.call())
		await physics_frame
		t += 1.0 / 60.0
	a.command(&"attack_release")
	for i in 120:
		_look_at(aim.call())
		await physics_frame
		if not lv.last_projectile_fired.is_empty():
			break
	var out := {"fired": String(lv.last_projectile_fired.get("variant", "")), "wide0": -1.0, "wide1": -1.0, "down": false}
	var proj: Variant = lv.last_projectile_fired.get("projectile")
	for i in 240:
		if not is_instance_valid(proj) or (proj as Node).is_queued_for_deletion():
			out.down = true
			break
		var net := (proj as Node).get_node_or_null(^"NetCords") as NetCords
		if net == null and (proj as RangedArrowProjectile)._visual_root is NetCords:
			net = (proj as RangedArrowProjectile)._visual_root
		if net != null:
			if out.wide0 < 0.0:
				out.wide0 = net.width()
			out.wide1 = net.width()
		await physics_frame
	return out


func _foe() -> Dictionary:
	return lv.combat_encounters._targets_by_id[FOE]


func _foe_at() -> Vector3:
	return (_foe()["pos"] as Vector3) + Vector3(0.0, 1.0, 0.0)


## Stands him `dist` from the foe, in his own eyes, whole; the foe whole too and as if they had never met a net.
func _before_foe(dist: float) -> void:
	var f := _foe()
	f["hp"] = f["max_hp"]
	f["net_t"] = 0.0
	f["net_free_at"] = -1.0
	f["state"] = "chase"
	f["stagger_t"] = 0.0
	f["aggro"] = true
	var at: Vector3 = f["pos"]
	var home: Vector3 = f["home_pos"]
	var best := at + Vector3(0.0, 0.2, dist)
	var bd := INF
	for i in 16:                                        # the side with the flattest open ground
		var p := at + Vector3(sin(i * TAU / 16.0), 0.0, cos(i * TAU / 16.0)) * dist
		p.y = lv.world.ground_y_at(p.x, p.z)
		if not works._clear(at + Vector3(0.0, 1.2, 0.0), p + Vector3(0.0, 1.2, 0.0)):
			continue
		var d := absf(p.y - at.y) * 4.0 + p.distance_to(home) * 0.1
		if d < bd:
			bd = d
			best = p + Vector3(0.0, 0.1, 0.0)
	lv.world.teleport_player(lv.player_actor, best)
	lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
	lv.player_actor.vitals.stamina = lv.player_actor.vitals.max_stamina
	lv.player_ctrl.set_view(&"fp")
	await _settle(3)


## What the foe does in `s` seconds: {moved, struck, turned, jerks}.
func _watch(s: float) -> Dictionary:
	var f := _foe()
	var from: Vector3 = f["pos"]
	var out := {"moved": 0.0, "struck": false, "turned": 0.0, "jerks": 0, "held": 0.0}
	var was := float(f["yaw"])
	var prev := 99.0
	var actor := f["actor"] as EncounterActor
	for i in int(s * 60.0):
		await physics_frame
		lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
		out.moved = maxf(out.moved, Vector2((f["pos"] as Vector3).x - from.x, (f["pos"] as Vector3).z - from.z).length())
		out.struck = out.struck or String(f["state"]) in ["windup", "active", "strike"]
		out.turned = float(out.turned) + absf(angle_difference(was, float(f["yaw"])))
		was = float(f["yaw"])
		if actor.fsm.state == ActionFSM.State.STAGGER and actor.fsm.state_t < prev:
			out.jerks = int(out.jerks) + 1
		prev = actor.fsm.state_t if actor.fsm.state == ActionFSM.State.STAGGER else 99.0      # (99: between two jerks)
		if lv.combat_encounters.net_left(FOE) > 0.0:
			out.held = float(out.held) + 1.0 / 60.0
	return out


func _run() -> void:
	u = U.new("net_flask")
	var base := OS.get_user_data_dir().path_join("net_flask")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base.path_join("saves")
	lv.prefs_dir = base.path_join("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = base.path_join("quick.rlmsav")
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not lv._ready_done and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	await _settle(20)
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
		await _settle(3)
	lv.player_ctrl.input_enabled = false
	lv.session.weather_sim.weather_state = "clear"
	works = lv.thrown_works()
	var g := lv.valley_gear.gear
	if g.in_hand() != null:
		g.unequip("main_hand")
	for f: Dictionary in lv.combat_encounters._fighters:
		if String(f["id"]) != FOE:
			f["present"] = false                       # one man at a time
			f["pos"] = (f["pos"] as Vector3) + Vector3(0.0, -200.0, 0.0)
	_foe().erase("throws")                              # (his own net is test_foe_throws' affair)
	await _nets(g)
	await _flasks(g)
	await _barrow()
	await _saved(g)
	lv.prepare_for_teardown()
	lv.queue_free()
	await _settle(8)
	quit(u.finish())


func _nets(g: PlayerGear) -> void:
	var ce := lv.combat_encounters
	_give("wpn.thrown.net", 1)
	await _settle(4)
	u.check(Throwing.model(lv.player_actor.weapon) == "casting_net", "a net is in his hand", GearHolds.model(lv.player_actor.weapon))
	await _before_foe(6.0)
	var thrown := await _throw(_foe_at)
	u.check(thrown.fired == "casting_net" and thrown.down, "NF1 a tap throws it", thrown)
	u.check(float(thrown.wide0) < 0.6 and float(thrown.wide1) > float(thrown.wide0) * 2.0, "NF1 it leaves his hand gathered and opens on its way", "%.2f m, then %.2f m wide" % [thrown.wide0, thrown.wide1])
	var full := ce.net_left(FOE)
	u.check(full > 2.5 and works.nets.size() == 1, "NF2 it is on the bandit", full)
	var draped := (works.nets[0]["on"][0]["node"] as NetCords) if not works.nets.is_empty() else null
	u.check(draped != null and draped.global_position.distance_to(_foe()["pos"]) < 0.3 and draped.knots[0].y > 1.2, "NF2 drawn over his head and shoulders", draped.knots[0] if draped != null else "none")
	u.check(g.in_hand() == null and _heaps().size() == 1 and lv.valley_gear.heap_near(lv.player_actor.global_position).is_empty(), "NF2 and nobody can take it off him")
	var saw := await _watch(2.4)
	u.check(float(saw.moved) < 0.25 and not bool(saw.struck), "NF2 he neither steps nor strikes in it", saw)
	u.check(int(saw.jerks) >= 2 and float(saw.turned) > 0.1, "NF2 but he fights it", saw)
	var after := await _watch(1.6)
	u.check(ce.net_left(FOE) <= 0.0 and float(after.held) < 1.2, "NF2 and is out of it after three seconds", after)
	var lies := _heaps()
	u.check(works.nets.is_empty() and lies.size() == 1 and ValleyGear._heap_at(lies[0]).distance_to(_foe()["pos"]) < 8.0 and (lies[0]["place"] as Dictionary).has("turn"), "NF5 it lies where he shook it off", lies.map(func(h: Dictionary) -> Variant: return h.place))
	await _before_foe(6.0)
	var free := await _watch(2.4)
	u.check(float(free.moved) > 0.6 or bool(free.struck), "NF2 planted, with no net on him: he comes", free)
	# taken up
	var t_heap: Dictionary = _heaps()[0]
	lv.world.teleport_player(lv.player_actor, ValleyGear._heap_at(t_heap) + Vector3(0.0, 0.2, 0.4))
	await _settle(3)
	var node := ValleyGear.thrown_node(t_heap["items"], t_heap["place"])
	var flat := node.find_children("NetCords*", "MultiMeshInstance3D", true, false)
	u.check(flat.size() == 1 and (flat[0] as NetCords).width() > 1.4 and (flat[0] as NetCords).knots[0].y < 0.2, "NF5 it lies spread on the ground")
	node.free()
	var near := lv.valley_gear.candidate(lv.player_actor.global_position)
	u.check(String(near.get("kind", "")) == "gear_heap" and String(near.get("name", "")) == "weighted net", "NF5 the key's prompt names it", near.get("name", "none"))
	lv.valley_gear.take_heap(String(t_heap["id"]))
	await _settle(4)
	var mine := g.ledger.list_items(0).filter(func(it: ItemModel) -> bool: return it.base_id == "wpn.thrown.net")
	u.check(not mine.is_empty(), "NF5 and it is his again")
	# (after the last throw his own weapon came back to hand, ValleyGear._after_the_last: the net is in his pack)
	if not mine.is_empty() and (g.in_hand() == null or g.in_hand().base_id != "wpn.thrown.net"):
		g.equip((mine[0] as ItemModel).item_id)
		await _settle(4)

	# NF3, NF4: the rules of it, on the clock of the fight
	var spec: Dictionary = Throwing.data("casting_net")["net"]
	await _before_foe(9.0)
	u.check(ce.entangle(FOE, spec, 0).said == &"held", "NF4 netted")
	var row: Dictionary = ce.get_lock_on_candidates(0).filter(func(r: Dictionary) -> bool: return r.id == FOE)[0]
	u.check(row.state == "staggered", "NF3 he is open to a telling blow in it", row.state)
	ce.cut_stagger(FOE, 0.3)                           # what every such blow does (CombatFeelHooks)
	u.check(absf(ce.net_left(FOE) - (float(spec.hold_s) - float(spec.blow_frees_s))) < 0.05 and String(_foe()["state"]) == "staggered", "NF3 the blow cuts cords: he is held on, but for less", ce.net_left(FOE))
	ce._stagger_target(_foe(), 0.2)
	u.check(float(_foe()["stagger_t"]) > 1.0, "NF3 a stagger does not get him out of it")
	ce.cut_stagger(FOE, 0.3)
	ce.cut_stagger(FOE, 0.3)
	u.check(ce.net_left(FOE) <= 0.0, "NF3 enough blows and he is out")
	u.check(ce.entangle(FOE, spec, 0).said == &"wary", "NF4 one just freed throws the next one off")
	_foe()["net_free_at"] = -1.0
	u.check(ce.entangle(FOE, spec, 0).said == &"held", "NF4 planted, without that memory he is held without end")
	_foe()["net_t"] = 0.0
	ce.cut_stagger(FOE, 0.0)
	# a chief
	_foe()["net_free_at"] = -1.0
	_foe()["kind"] = "chief"
	var strong := ce.entangle(FOE, spec, 0)
	u.check(strong.said == &"strong" and ce.net_left(FOE) <= 0.0 and float(_foe()["slow_until"]) > ce.sim_time, "NF7 a chief is slowed and not held", strong)
	u.check(Throwing.line("casting_net", "strong") != "", "NF7 and the hero is told", Throwing.line("casting_net", "strong"))
	_foe()["kind"] = "bandit"
	_foe()["slow_until"] = -1.0
	u.check(ce.entangle(FOE, spec, 0).said == &"held", "NF7 planted, the same man with no band under him is held")
	_foe()["net_t"] = 0.0
	ce.cut_stagger(FOE, 0.0)

	# NF6 a miss
	var dummy: Vector3 = ce.get_target_status("dummy_timber")["pos"]
	lv.world.teleport_player(lv.player_actor, dummy + Vector3(0.0, 0.2, 14.0))
	await _settle(6)
	var at := lv.player_actor.global_position + Vector3(0.0, 0.0, 5.0)
	at.y = lv.world.ground_y_at(at.x, at.z)
	var miss := await _throw(func() -> Vector3: return at)
	await _settle(3)
	var down := _heaps()
	u.check(miss.down and works.nets.is_empty() and down.size() == 1 and ValleyGear._heap_at(down[0]).distance_to(at) < 2.5 and lv.valley_gear._flying.is_empty(), "NF6 a miss lies where it came down", down.map(func(h: Dictionary) -> Variant: return h.place))
	u.check(ValleyGear._heap_at(down[0]).distance_to(lv.player_actor.global_position) > 2.0, "NF6 and must be fetched")


func _flasks(g: PlayerGear) -> void:
	var ce := lv.combat_encounters
	_give("wpn.thrown.flask", 3)
	await _settle(4)
	u.check(Throwing.model(lv.player_actor.weapon) == "oil_flask", "a flask is in his hand", GearHolds.model(lv.player_actor.weapon))
	await _before_foe(6.0)
	var before := _heaps().size()
	var hits: Array = []
	var on_hit := func(h: Dictionary) -> void: hits.append(h)
	ce.combat_hit.connect(on_hit)
	var pace: float = _foe()["move_speed"]
	_foe()["move_speed"] = 0.0                         # (he stands: a step aside would let the glass by, and it is the glass that is looked at)
	await _throw(_foe_at)
	_foe()["move_speed"] = pace
	await _settle(3)
	u.check(works.fires.size() == 1, "NF8 it breaks and burns", works.fires.size())
	u.check(_count("wpn.thrown.flask") == 2 and _heaps().size() == before and lv.valley_gear._flying.is_empty(), "NF8 it is used up", [_count("wpn.thrown.flask"), _heaps().size() - before])
	for i in 60:                                       # his arm follows the throw through first
		if g.in_hand() == null:
			await physics_frame
	if not u.check(g.in_hand() != null and g.in_hand().base_id == "wpn.thrown.flask", "NF8 the next comes to hand"):
		return
	var glass := hits.filter(func(h: Dictionary) -> bool: return h.source == "oil_flask")
	u.check(glass.size() == 1 and glass[0].get("damage_type", "") == "crush" and float(glass[0].damage) < 8.0, "NF8 the glass itself does little", glass.map(func(h: Dictionary) -> Variant: return h.damage))
	# held in it, he burns
	hits.clear()
	_foe()["net_free_at"] = -1.0
	works.fires[0].at = lv.world.ground_y_at(_foe()["pos"].x, _foe()["pos"].z) * Vector3.UP + Vector3(_foe()["pos"].x, 0.0, _foe()["pos"].z)
	ce.entangle(FOE, Throwing.data("casting_net")["net"], 0)
	var worn := int(g.in_hand().condition.get("durability_hits", 0))
	await _watch(2.2)
	var burns := hits.filter(func(h: Dictionary) -> bool: return h.source == "fire")
	u.check(burns.size() >= 3 and burns.size() <= 5 and burns.all(func(h: Dictionary) -> bool: return h.damage_type == "heat" and not bool(h.staggered)), "NF8 the pool burns him twice a second", burns.map(func(h: Dictionary) -> Variant: return h.damage))
	u.check(int(g.in_hand().condition.get("durability_hits", 0)) == worn, "NF8 and that wears nothing in the hero's hand")
	var born := Time.get_ticks_msec()
	await _secs(6.0)
	u.check(works.fires.is_empty(), "NF8 and is out after some seconds", Time.get_ticks_msec() - born)
	hits.clear()
	_foe()["net_free_at"] = -1.0
	ce.entangle(FOE, Throwing.data("casting_net")["net"], 0)
	await _watch(2.2)
	u.check(hits.filter(func(h: Dictionary) -> bool: return h.source == "fire").is_empty(), "NF8 planted, no pool: nothing burns him")
	ce.combat_hit.disconnect(on_hit)

	# NF11 one of his own side
	_foe()["friendly"] = true
	_foe()["hp"] = _foe()["max_hp"]
	var own := ce.burn(FOE, 5.0, 0)
	_foe()["friendly"] = false
	var foe := ce.burn(FOE, 5.0, 0)
	u.check(float(own.get("raw_damage", 0.0)) < float(foe.raw_damage) * 0.6, "NF11 his own side burns by the journey's share", [own.get("raw_damage", 0.0), foe.raw_damage, ce.friendly_fire_mult()])
	_foe()["present"] = false
	_foe()["pos"] = (_foe()["pos"] as Vector3) + Vector3(0.0, -200.0, 0.0)

	# NF9 himself
	var dummy: Vector3 = ce.get_target_status("dummy_timber")["pos"]
	lv.world.teleport_player(lv.player_actor, dummy + Vector3(0.0, 0.2, 14.0))
	await _settle(6)
	var v := lv.player_actor.vitals
	v.hp = v.max_hp
	await _throw(func() -> Vector3: return lv.player_actor.global_position + Vector3(0.0, 0.0, 0.7))
	await _settle(2)
	u.check(works.fires.size() == 1, "NF9 broken at his own feet", works.fires.size())
	works.fires[0].at = lv.player_actor.global_position
	v.hp = v.max_hp
	await _secs(1.6)
	var lost := v.max_hp - v.hp
	u.check(lost >= 9.0 and lost <= 21.0, "NF9 it burns the thrower too", lost)
	v.hp = 3.0
	await _secs(1.2)
	u.check(v.hp >= 1.0 and v.hp < 3.0 and not lv.player_actor.is_down(), "NF9 never his last breath", v.hp)
	lv.world.teleport_player(lv.player_actor, lv.player_actor.global_position + Vector3(4.0, 0.3, 0.0))
	await _settle(3)
	v.hp = 50.0
	await _secs(1.2)
	u.check(v.hp >= 50.0, "NF9 planted, a step out of it: nothing", v.hp)
	works.clear()

	# NF10 rain and water. The weather is set as the game sets it; a roof over the pool is the plant.
	var last := {}
	var by_him := lv.player_actor.global_position
	var open := Vector3.INF
	var above: Array = []
	for i in 24:
		var c := by_him + Vector3(sin(i * 0.9), 0.0, cos(i * 0.9)) * (4.0 + i * 0.5)
		c.y = lv.world.ground_y_at(c.x, c.z)
		c = works._floor(c + Vector3(0.0, 1.0, 0.0))
		var over := works._overhead(c)
		above.append(String((over.collider as Node).name) if not over.is_empty() else "-")
		if over.is_empty() and works._water(c) < c.y:
			open = c
			break
	var old := by_him + Vector3(0.0, 0.1, 4.0)
	var old_over := works._overhead(works._floor(old))
	print("NF10 the spot of before: %s, ground %.2f, over it %s" % [old, lv.world.ground_y_at(old.x, old.z), "nothing" if old_over.is_empty() else "%s at %s" % [(old_over.collider as Node).name, old_over.position]])
	u.check(open != Vector3.INF, "NF10 a place under the open sky", above)
	var roof := StaticBody3D.new()
	var slab := CollisionShape3D.new()
	slab.shape = BoxShape3D.new()
	(slab.shape as BoxShape3D).size = Vector3(5.0, 0.2, 5.0)
	roof.add_child(slab)
	for how: String in ["clear", "rain", "roof"]:
		lv.session.set_weather_mode("clear" if how == "clear" else "rain")
		if how == "roof":
			lv.world.add_child(roof)
			roof.global_position = open + Vector3(0.0, 4.0, 0.0)
			await _settle(2)
		works.register_projectile_hit({"variant": "oil_flask", "position": open + Vector3(0.0, 0.05, 0.0), "normal": Vector3.UP, "dir": Vector3.DOWN})
		var secs := 0.0                                # (the clock's seconds, not frames: a slow machine shows fewer of them)
		var seen := {}
		while not works.fires.is_empty() and secs < 10.0:
			await process_frame
			secs += root.get_process_delta_time()
			if secs >= 1.0 and seen.is_empty() and not works.fires.is_empty():
				var f0: Dictionary = works.fires[0]
				seen = {"open": f0.open_sky, "rain": f0.rain, "tall": (f0.flames[0] as Node3D).scale.y, "light": (f0.light as OmniLight3D).light_energy, "steam": (f0.steam as GPUParticles3D).emitting}
		last[how] = {"s": secs, "at_1s": seen, "state": lv.session.weather_sim.weather_state, "bps": lv.session.weather_sim.precipitation_bps}
	roof.free()
	lv.session.set_weather_mode("clear")
	u.check(last.clear.s > 5.0 and last.rain.s < last.clear.s * 0.7, "NF10 rain has it out sooner", last)
	u.check(bool(last.rain.at_1s.get("steam", false)) and float(last.rain.at_1s.get("tall", 1.0)) < 0.7 and float(last.clear.at_1s.get("tall", 0.0)) > 0.99, "NF10 and it is seen: low flames and steam", last)
	u.check(last.roof.s > last.clear.s * 0.95 and not bool(last.roof.at_1s.get("steam", true)), "NF10 planted, a roof over it: the rain does nothing", last.roof)
	# half over the water's edge
	var shore := Vector3.INF
	for x in range(-240, 241):
		for z in range(-240, 241):
			if shore != Vector3.INF:
				break
			var c := Vector3(x * 0.5, 0.0, z * 0.5)
			c.y = lv.world.ground_y_at(c.x, c.z)
			if works._water(c) > -100.0:
				continue
			for e: Vector3 in [Vector3(0.8, 0.0, 0.0), Vector3(0.0, 0.0, 0.8)]:
				var q := c + e
				q.y = lv.world.ground_y_at(q.x, q.z)
				var wy2 := works._water(q)
				if is_finite(wy2) and wy2 > q.y + 0.05 and absf(q.y - c.y) < 0.4:
					shore = c
	if u.check(shore != Vector3.INF, "NF10 there is a water's edge", shore):
		lv.world.teleport_player(lv.player_actor, shore + Vector3(0.0, 0.5, 0.0))
		await _settle(20)
		works.register_projectile_hit({"variant": "oil_flask", "position": shore + Vector3(0.0, 0.05, 0.0), "normal": Vector3.UP, "dir": Vector3.DOWN})
		var there: Array = []
		if not works.fires.is_empty():
			there = [(works.fires[0].flames as Array).size(), works.fires[0].whole]
		u.check(there.size() == 2 and int(there[0]) > 0 and int(there[0]) < ThrownWorks.FLAMES and float(there[1]) < 5.9, "NF10 what lies over the water does not burn, and it is over sooner", there)
		works.clear()
	var wet := Vector3.INF
	for x in range(-120, 121, 4):
		for z in range(-120, 121, 4):
			if wet == Vector3.INF:
				var y := lv.world.ground_y_at(x, z)
				var wy := lv.world.query_water_y(Vector3(x, y, z))
				if is_finite(wy) and wy > y + 0.4 and wy < y + 6.0:
					wet = Vector3(x, y, z)
	if u.check(wet != Vector3.INF, "NF10 there is water in the valley", wet):
		works.register_projectile_hit({"variant": "oil_flask", "position": wet + Vector3(0.0, 0.05, 0.0), "normal": Vector3.UP, "dir": Vector3.DOWN})
		u.check(works.fires.is_empty(), "NF10 on water it does not burn")
	var sold := false
	var sold_net := false
	for place in 40:
		for e: Dictionary in ItemSources.shop_plan("market", 100 + place, 0, 1, 1000):
			sold = sold or String(e["base"]) == "wpn.thrown.flask"
			sold_net = sold_net or String(e["base"]) == "wpn.thrown.net"
	u.check(sold and sold_net, "both are sold on market stalls", [sold_net, sold])

	# NF12 a cottage
	var sp := lv._valley_spells()
	if u.check(not sp.plan_sites.is_empty(), "NF12 the valley has cottages of matter", sp.plan_sites.size()):
		sp.sync_build = true
		var picks := sp.plan_sites.filter(func(st: Dictionary) -> bool: return String(st.get("type", "")) == "cottage")
		var cold := []
		for pick: Dictionary in picks.slice(0, 4):
			var got := await _burns_at(sp, pick["pos"])
			print("NF12 cottage at %s: %s" % [pick["pos"], got])
			if int(got.hot) == 0:
				cold.append(pick["pos"])
			u.check(bool(got.his), "NF12 the oil and its heat are in the cottage's matter, under his name", got.rec)
		u.check(cold.is_empty() and not picks.is_empty(), "NF12 and it is hot there, at each of %d cottages" % mini(4, picks.size()), cold)
	works.clear()


## A flask breaks in the yard of the cottage at `p2`: {his, hot: most hot spots at once, rec, ground: what lay there}.
func _burns_at(sp: ValleySpellCaster, p2: Vector2) -> Dictionary:
	lv.world.teleport_player(lv.player_actor, Vector3(p2.x + 9.0, lv.world.ground_y_at(p2.x + 9.0, p2.y) + 0.3, p2.y))
	await _settle(5)
	var site := sp.ensure_site_near(Vector3(p2.x, lv.world.ground_y_at(p2.x, p2.y), p2.y))
	var magic := sp.magic_of[site.site_id] as MagicSystem
	var floor_p := site.xf * site.yard(0.0, 1.0)
	var c := site.region.world_to_cell(floor_p)
	var ground := []
	for down: float in [1.0, 0.0, -1.0, -2.0]:
		ground.append(site.region.sim.get_material_name(site.region.sim.get_cell(Vector3i(c + Vector3(0.0, down, 0.0)))))
	var log0 := magic.log.size()
	works.register_projectile_hit({"variant": "oil_flask", "position": floor_p + Vector3(0.0, 0.1, 0.0), "normal": Vector3.UP, "dir": Vector3.DOWN})
	var tries := 0
	while magic.log.size() == log0 and tries < 240:
		await process_frame
		tries += 1
	var rec: Dictionary = magic.log.back() if magic.log.size() > log0 else {}
	var hot := []
	for i in 240:                              # (the cottage's matter steps on a worker: a busy machine gets to it later)
		await _settle(1)
		hot.append(site.region.hot_spots(64).size())
		if i >= 20 and hot.max() > 0:
			break
	return {"his": rec.get("spell", "") == "wpn.thrown.flask" and int(rec.get("actor", 0)) == lv.player_actor.actor_id and int(rec.get("cells", 0)) > 0,
		"hot": hot.max(), "after": hot.find_custom(func(n: int) -> bool: return n > 0), "rec": rec, "ground": ground, "rain": works.rain()}


func _barrow() -> void:
	lv.action_toggle_dungeon()
	await _settle(4)
	var best := lv._dungeon_foes()
	if not u.check(best != null, "NF13 he is in the barrow"):
		return
	var gob := {}
	var spider := {}
	var skel := {}
	for rec: Dictionary in best.occupants:
		rec.hold_t = 1e9
		if gob.is_empty() and String(rec.species) == "goblin_tribe":
			gob = rec
		if spider.is_empty() and bool(rec.lurk):
			spider = rec
		if skel.is_empty() and String(rec.species) == "skeleton":
			skel = rec
	var spec: Dictionary = Throwing.data("casting_net")["net"]
	if u.check(not gob.is_empty(), "NF13 a goblin is there"):
		var me := best.cell_to_world(gob.cell)
		lv.world.teleport_player(lv.player_actor, _stand(best, gob, 3.5))
		lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
		await _settle(4)
		_give("wpn.thrown.net", 1)
		await _settle(4)
		gob.hold_t = 0.0
		gob.awake = true
		var thrown := await _throw(func() -> Vector3: return best._body_pos(gob) + Vector3(0.0, 0.6, 0.0))
		u.check(thrown.fired == "casting_net" and best.net_left(gob.id) > 2.0, "NF13 the net is thrown in the barrow and is on it", [thrown, best.net_left(gob.id)])
		var from := Vector3(gob.cell)
		var moved := 0.0
		var blows := int(gob.swing_n)
		for i in 130:
			await physics_frame
			lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
			moved = maxf(moved, from.distance_to(Vector3(gob.cell)) / 16.0)
		u.check(moved < 0.6 and int(gob.swing_n) == blows, "NF13 it neither comes nor strikes", [moved, int(gob.swing_n) - blows])
		await _secs(1.6)
		u.check(best.net_left(gob.id) <= 0.0 and works.nets.is_empty(), "NF13 and is out of it in time", best.net_left(gob.id))
		var free0 := Vector3(gob.cell)
		var blows0 := int(gob.swing_n)
		lv.world.teleport_player(lv.player_actor, _stand(best, gob, 3.5))
		await _secs(2.0)
		u.check(free0.distance_to(Vector3(gob.cell)) / 16.0 > 0.3 or int(gob.swing_n) > blows0, "NF13 planted, out of the net it comes", [free0.distance_to(Vector3(gob.cell)) / 16.0, int(gob.swing_n) - blows0])
		u.check(best.entangle(gob.id, spec, 0).said == &"wary", "NF13 one just freed throws it off")
		gob["net_free_at"] = -1.0
		gob["db_boss"] = "test"
		var pace := best._pace_of(gob)
		u.check(best.entangle(gob.id, spec, 0).said == &"strong" and best.net_left(gob.id) <= 0.0 and best._pace_of(gob) < pace * 0.6, "NF13 the master of a hall is slowed, not held", [pace, best._pace_of(gob)])
		gob.erase("db_boss")
		gob["slow_until"] = -1.0
		u.check(best.entangle(gob.id, spec, 0).said == &"held", "NF13 planted, the same one as nobody's master is held")
		gob["net_t"] = 0.0
		# fire
		gob.hold_t = 1e9
		var ai: MonsterAI = gob.ai
		ai.hp = ai.max_hp
		works.clear()
		works.register_projectile_hit({"variant": "oil_flask", "position": best._body_pos(gob) + Vector3(0.0, 0.2, 0.0), "normal": Vector3.UP, "dir": Vector3.DOWN})
		await _secs(1.7)
		u.check(ai.hp < ai.max_hp - 5.0 and float(gob.hold_t) > 1e6, "NF13 burning oil hurts it, and does not hurry its blow", [ai.max_hp, ai.hp])
		works.clear()
	if u.check(not spider.is_empty(), "NF13 the spider hangs over her web"):
		u.check(best.entangle(spider.id, spec, 0).said == &"held" and not bool(spider.lurk), "NF13 a net fetches her down")
	if u.check(not skel.is_empty(), "NF13 a skeleton is there"):
		skel.hold_t = 0.0
		best._damage_occupant(skel, 9999.0, "cut", 0, Vector3.FORWARD, 0, "melee")
		u.check(float(skel.rise_at) >= 0.0, "NF13 its bones would stand again", skel.rise_at)
		works.register_projectile_hit({"variant": "oil_flask", "position": best.cell_to_world(skel.cell) + Vector3(0.0, 0.2, 0.0), "normal": Vector3.UP, "dir": Vector3.DOWN})
		await _secs(0.8)
		u.check(bool(skel.bones_broken) and float(skel.rise_at) < 0.0, "NF13 burnt, they will not")
	works.clear()
	lv.action_toggle_dungeon()
	await _settle(4)


## Open floor `dist` metres from a body of the barrow, in sight of it.
func _stand(best: DungeonBestiary, rec: Dictionary, dist: float) -> Vector3:
	var out := best.cell_to_world(rec.cell)
	var bd := INF
	for i in 24:
		for r: float in [dist, dist * 0.75, dist * 0.5]:
			var a := i * TAU / 24.0
			var st: Vector3i = best._stand_at(Vector3(rec.cell) + Vector3(sin(a), 0.0, cos(a)) * r * 16.0)
			if st.x < 0:
				continue
			var p := best.cell_to_world(Vector3(st))
			if not works._clear(best.cell_to_world(rec.cell) + Vector3(0.0, 0.7, 0.0), p + Vector3(0.0, 0.7, 0.0)):
				continue
			var d := absf(p.distance_to(best.cell_to_world(rec.cell)) - dist)
			if d < bd:
				bd = d
				out = p
	return out + Vector3(0.0, 0.05, 0.0)


func _saved(g0: PlayerGear) -> void:
	var laid := _heaps().filter(func(h: Dictionary) -> bool: return (h["items"][0] as ItemModel).base_id == "wpn.thrown.net")
	var flasks := _count("wpn.thrown.flask")
	u.check(laid.size() >= 1 and flasks >= 1, "NF14 a net lies in the valley, flasks are in the pack", [laid.size(), flasks])
	works._heaps[999999] = "ground.none"
	var ok: Dictionary = lv.action_quick_save()
	g0.take_up((laid[0]["items"][0] as ItemModel).item_id)
	var back: Dictionary = lv.action_quick_load()
	await _settle(10)
	var now := _heaps().filter(func(h: Dictionary) -> bool: return (h["items"][0] as ItemModel).base_id == "wpn.thrown.net")
	u.check(bool(ok.get("ok", true)) and bool(back.get("ok", false)) and now.size() == laid.size() and (now[0]["place"] as Dictionary).has("turn"), "NF14 after a load the net lies there still", [laid.size(), now.size()])
	u.check(_count("wpn.thrown.flask") == flasks, "NF14 and the flasks are counted as before", _count("wpn.thrown.flask"))
	u.check(works._heaps.is_empty() and works.nets.is_empty() and works.fires.is_empty(), "NF14 and nothing burns or flies on from the other world")
