extends SceneTree
## Cloud SK magic, part foes (docs/cloud/sk/MAGIC.md "Foes by the same rules"), without a valley: the rules of FoeCaster,
## then the same caster on the encounters' own bodies (ValleyCombatEncounters built on flat ground) and the bone lich's
## one spell on a real bestiary. The live meeting is test_sk_magic_foes.gd. Placed here, said here: every fighter, hero and
## boss stands where the test puts him and the clock is stepped by hand; the lich stands in the barrow's hall (his own
## vault needs a region), with DbBossLive and DungeonBestiary as the game runs them.
##   FK1  a caster has one or two spells, unlike in school and in shape; the journey's knobs leave none (planted: a
##        caster with no knob against him is there)
##   FK2  on the road: never in a player's first fight, then sometimes, less where magic is rare, never where it is not
##   FK3  he picks by the distance: the fan close, the bolt far, nothing between or beyond
##   FK4  a wind-up is never under 1.0 s nor under the telegraph floor (planted: a 0.2 s row)
##   FK5  Will: paid as the wind-up begins, not given back when it breaks; dry until wake_frac of it is back
##   FK6  a real blow or a stagger breaks the spell, a scratch does not
##   FK7  the step-aside numbers: every bolt, from near_m out, from 10 m with 0.3 s lost (planted: at the player's own
##        34 m/s a walker is not clear)
##   FK8  a bolt flown: hits a standing hero once for its damage and leaves its touch; a walker who starts as it leaves is
##        clear at 10 m; a guard takes it for stamina; dodge frames pass through and it flies on; a ward turns it
##   FK9  a wall stops it; one of his own in the line makes him wait, and one who steps in takes it
##   FK10 the fighter himself: he winds up (the lock-on row says so and for how long), looses, runs dry, waits; a blow
##        breaks him and opens him; bolts in the air are capped
##   FK12 his staff: a blow of it lands from 1.3 to 1.4 m, where he stops to strike (planted: swung round, as it was, it goes by)
##   FK11 the lich: a 1.9 s tell on his lock-on row, his bolt hits one who stands, misses one who steps out, a ward turns
##        it, a heavy blow breaks it and he reels, a light one does not; another boss casts nothing
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_foes_keys.gd

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const DT := 1.0 / 60.0

var checks := 0
var fails := 0


class Ward extends RefCounted:
	var left := 0.0
	var asked := 0
	func ward_turns(_p: Vector3, _school: String, dmg: float) -> Dictionary:
		asked += 1
		return {"final": dmg * left, "turned": true}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	_rules()
	await _bodies()
	await _boss()
	print("sk_magic_foes_keys: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 21 else 0)


func _rules() -> void:
	var odd := 0
	var sets := {}
	for who in 200:
		var c := FoeCaster.make("outlaw_caster", who, 11)
		sets[str(c.spells.map(func(s: Dictionary) -> String: return s.id))] = true
		if c.spells.size() != 2 or c.spells[0].school == c.spells[1].school or c.spells[0].form == c.spells[1].form:
			odd += 1
	var off: Array = [{"systems.magic": false}, {"magic.prevalence": "none"}, {"magic.npc_casters": "none"}, {"magic.npc_casters": "law_abiding"}, {"magic.schools": ["earth"]}]
	_gate("FK1", odd == 0 and sets.size() >= 3 and off.all(func(k: Dictionary) -> bool: return FoeCaster.make("outlaw_caster", 5, 11, k) == null)
		and FoeCaster.make("outlaw_caster", 5, 11, {"magic.npc_casters": "anyone"}) != null, "two spells, unlike; the knobs leave none", str(sets.keys()))

	var fs: Dictionary = (WildEncounterDirector.doc().kinds as Dictionary).highwaymen.fighters
	var n := {"first": 0, "common": 0, "rare": 0, "none": 0, "alone": 0}
	for k in 400:
		n.first += int(not FoeCaster.on_road(fs, 3, 0, 11, k, {}).is_empty())
		n.common += int(not FoeCaster.on_road(fs, 3, 1, 11, k, {}).is_empty())
		n.rare += int(not FoeCaster.on_road(fs, 3, 1, 11, k, {"magic.prevalence": "rare"}).is_empty())
		n.none += int(not FoeCaster.on_road(fs, 3, 1, 11, k, {"magic.prevalence": "none"}).is_empty())
		n.alone += int(not FoeCaster.on_road(fs, 1, 1, 11, k, {}).is_empty())
	_gate("FK2", n.first == 0 and n.none == 0 and n.alone == 0 and n.common > 120 and n.common < 200 and n.rare > 20 and n.rare < 90, "sometimes, never in the first fight", "of 400: %s" % str(n))

	var c := FoeCaster.make("outlaw_caster", 5, 11)
	var pick := func(d: float) -> String: return String(c.pick(d).get("form", ""))
	_gate("FK3", pick.call(1.5) == "cone" and pick.call(3.8) == "" and pick.call(10.0) == "bolt" and pick.call(17.0) == ""
		and c.decide(10.0, true, true)["do"] == "cast" and c.decide(10.0, true, false)["do"] == "side" and c.decide(3.8, true, true)["do"] == "back"
		and c.decide(20.0, true, true)["do"] == "in" and c.decide(10.0, false, true)["do"] == "wait", "the fan close, the bolt far")

	var least := INF
	for id: String in FoeCaster.rules().spells:
		least = minf(least, FoeCaster.windup_s(FoeCaster.spell(id)))
	_gate("FK4", least >= 1.0 and least >= CombatProfiles.telegraph_min_sec() and is_equal_approx(FoeCaster.windup_s({"windup_s": 0.2}), maxf(1.0, CombatProfiles.telegraph_min_sec())),
		"no wind-up under a second", "least %.2f s, telegraph floor %.2f s, a 0.2 s row is shown %.2f s" % [least, CombatProfiles.telegraph_min_sec(), FoeCaster.windup_s({"windup_s": 0.2})])

	var w0 := c.will
	var far := c.pick(10.0)
	c.begin(far)
	var paid := w0 - c.will
	var broke := c.struck(20.0, false)
	var kept: bool = c.will == w0 - float(far.cost) and paid == float(far.cost)
	var casts := 1
	while not c.pick(10.0).is_empty():
		c.begin(c.pick(10.0))
		c.release()
		casts += 1
	while not c.pick(1.0).is_empty():
		c.begin(c.pick(1.0))
		c.release()
	var was_dry := c.dry
	c.rest(1.0)
	var still: bool = c.pick(10.0).is_empty() and c.decide(1.5, true, true)["do"] == "strike" and c.decide(5.0, true, true)["do"] == "back"
	var waited := 1.0
	while c.dry and waited < 60.0:
		c.rest(0.5)
		waited += 0.5
	_gate("FK5", kept and broke and was_dry and still and casts == 3 and not c.pick(10.0).is_empty() and waited > 5.0, "Will is spent, not lent; it runs dry and comes back",
		"%.0f Will, %d bolts, then %.1f s of nothing" % [w0, casts, waited])

	c.begin(c.pick(10.0))
	var scratch := c.struck(8.9, false)
	var holds := not c.casting.is_empty()
	var blow := c.struck(9.0, false)
	c.will = c.will_max
	c.dry = false
	c.begin(c.pick(10.0))
	_gate("FK6", not scratch and holds and blow and c.struck(1.0, true) and c.casting.is_empty() and not c.struck(50.0, true), "a real blow or a stagger breaks it, a scratch does not")

	var hit_m := float(FoeCaster.rules().hit_m)
	var tight := {}
	var bad := 0
	for id: String in FoeCaster.rules().spells:
		var sp := FoeCaster.spell(id)
		if sp.form != "bolt":
			continue
		var at10 := FoeCaster.aside_m(sp, 10.0, RigActor.WALK, RigActor.GROUND_ACCEL)
		var late := FoeCaster.aside_m(sp, 10.0, RigActor.WALK, RigActor.GROUND_ACCEL, 0.3)
		var near := FoeCaster.aside_m(sp, float(sp.near_m), RigActor.WALK, RigActor.GROUND_ACCEL, -float(sp.get("commit_s", 0.0)))
		tight[id] = "10 m: %.2f, 0.3 s late: %.2f, %.0f m: %.2f" % [at10, late, float(sp.near_m), near]
		if at10 < hit_m * 2.0 or late <= hit_m or near <= hit_m:
			bad += 1
	var fast := FoeCaster.aside_m({"speed_mps": 34.0}, 10.0, RigActor.WALK, RigActor.GROUND_ACCEL)
	_gate("FK7", bad == 0 and fast < hit_m, "a walker who starts as it leaves the hand is clear", "needs %.2f m; %s; at 34 m/s only %.2f" % [hit_m, str(tight), fast])


# ------------------------------------------------------------------ on the encounters' bodies

var ce: ValleyCombatEncounters
var hero: RigActor
var foe: Dictionary
var seen: Array = []


func _place_foe(id: String, at: Vector3, casts := true, who := 5) -> Dictionary:
	var kit: Dictionary = (WildEncounterDirector.doc().fighter_kits as Dictionary)["outlaw_caster" if casts else "bandit_skirmisher"].duplicate()
	kit.merge({"id": id, "display_name": "Foe", "kind": "bandit", "faction": "t", "hostile": true, "pos": at, "patrol_points": [at], "person_seed": 7,
		"with_trail": false, "side": "b", "friendly": false, "brain_id": "outlaw_caster" if casts else "bandit_skirmisher"}, true)
	var f := ce.spawn_battle_fighter(kit)
	f["aggro"] = true
	f["state"] = "chase"
	if casts:
		f["caster"] = FoeCaster.make("outlaw_caster", who, 11)
	return f


func _tick(n := 1) -> void:
	for _i in n:
		ce.set_player_targets([{"slot": 0, "actor": hero, "sprinting": false, "untouchable": false}])
		ce.tick_encounters(DT, hero.global_position, false, false)


## The hero stands at the origin, whole, on nothing: the foe 10 m off looses one bolt of `id` at him.
func _shoot(id: String) -> Dictionary:
	hero.vitals.reset()
	hero.fsm.revive()
	hero.fsm.hitstop = 0.0
	hero.global_position = Vector3(600.0, 0.0, 600.0)
	hero.rotation.y = 0.0
	foe["pos"] = hero.global_position + Vector3(0.0, 0.0, 10.0)
	foe["yaw"] = PI
	(foe.actor as EncounterActor).place(foe["pos"], PI)
	seen.clear()
	ce._enemy_arrows.clear()
	var c := FoeCaster.of(foe)
	c._touches.clear()
	c.casting = FoeCaster.spell(id)
	ce.set_player_targets([])
	c.loose(ce, foe, {"pos": hero.global_position, "actor": hero, "slot": 0})
	return ce._enemy_arrows[-1] if not ce._enemy_arrows.is_empty() else {}


## Flies it, the hero at `v` m/s sideways after RigActor's own acceleration, until it is done. Returns seconds.
func _fly(rec: Dictionary, v := 0.0, each := Callable()) -> float:
	var t := 0.0
	var s := 0.0
	var space := ce.get_world_3d().direct_space_state
	while t < 3.0 and is_instance_valid(rec.node) and (rec.node as RangedArrowProjectile).is_flying():
		t += DT
		s = minf(v, s + RigActor.GROUND_ACCEL * DT)
		hero.global_position.x += s * DT
		if each.is_valid():
			each.call(t)
		FoeCaster.step_bolt(ce, rec, rec.node, DT, space, [{"slot": 0, "actor": hero, "pos": hero.global_position, "down": hero.is_down(), "untouchable": false}])
	return t


func _bodies() -> void:
	ce = ValleyCombatEncounters.new()
	root.add_child(ce)
	ce.build_encounters(null, 11, false)
	for f: Dictionary in ce._fighters:
		f["present"] = false                                # the camp and the yard keep out of this
	ce._wolves.clear()
	ce._stags.clear()
	hero = Rig.hero(ce, 0, 4401)
	await physics_frame
	foe = _place_foe("fk_caster", Vector3(600.0, 0.0, 610.0))
	ce.enemy_attack_resolved.connect(func(ev: Dictionary) -> void: seen.append(ev))

	var rec := _shoot("heat_bolt")
	var hp0 := hero.hp
	var once := not (rec.node as Node).is_physics_processing()     # (the encounters step it: the physics tick must not as well)
	var t := _fly(rec)
	var lost := hp0 - hero.hp
	for _i in 180:
		FoeCaster.of(foe).tick_touches(DT)
	var burnt := hp0 - lost - hero.hp
	_gate("FK8a", once and absf(t - 0.89) < 0.05 and seen.size() == 1 and is_equal_approx(lost, 15.0) and absf(burnt - 3.0) < 0.1 and String(seen[0].source) == "enemy_spell", "a standing hero is hit once, for its damage, and singed",
		"%.1f hp after %.2f s, then %.1f more" % [lost, t, burnt])
	_fly(_shoot("cold_bolt"))
	var slowed := hero.vitals.limp
	rec = _shoot("heat_bolt")
	hp0 = hero.hp
	var near := [INF]
	var gap := func(_t: float) -> void:
		if is_instance_valid(rec.node):
			near[0] = minf(near[0], Vector2(hero.global_position.x - (rec.node as Node3D).global_position.x, hero.global_position.z - (rec.node as Node3D).global_position.z).length())
	_fly(rec, RigActor.WALK, gap)
	var clear := hero.hp == hp0 and seen.is_empty()
	rec = _shoot("heat_bolt")
	(rec.node as RangedArrowProjectile).velocity *= 3.4      # planted: the player's own 34 m/s
	_fly(rec, RigActor.WALK)
	_gate("FK8b", clear and hero.hp < hp0 and is_equal_approx(slowed, 1.8), "one who walks as it leaves the hand is clear of it, 10 m off (planted: at 34 m/s he is not); the frost slows for 1.8 s", "nearest %.2f m" % near[0])

	rec = _shoot("heat_bolt")
	hero.fsm.set_block(true)
	hero._block_t = 99.0
	hp0 = hero.hp
	var st0 := hero.vitals.stamina
	_fly(rec)
	var guard := [hp0 - hero.hp, st0 - hero.vitals.stamina, String(rec.get("result", ""))]
	hero.fsm.set_block(false)
	hero.fsm.revive()
	_gate("FK8c", guard[2] == "blocked" and guard[1] > 0.0 and guard[0] < 15.0 * 0.5 and FoeCaster.of(foe)._touches.is_empty(), "a raised guard takes it for stamina", "lost %.1f hp, %.1f stamina" % [guard[0], guard[1]])

	rec = _shoot("heat_bolt")
	hp0 = hero.hp
	var z_end := [0.0]
	var began := [false]
	_fly(rec, 0.0, func(tt: float) -> void:
		if tt > 0.8 and not began[0]:
			began[0] = hero.dodge(Vector3.ZERO) or hero.fsm.state == ActionFSM.State.DODGE
		if began[0]:
			hero.fsm.tick(DT)
		if is_instance_valid(rec.node):
			z_end[0] = (rec.node as Node3D).global_position.z)
	_gate("FK8d", began[0] and hero.hp == hp0 and z_end[0] < 598.0 and (rec.passed as Dictionary).size() == 1, "dodge frames pass through it and it flies on", "it was at %.1f m past him" % (600.0 - z_end[0]))
	hero.fsm.revive()

	var wd := Ward.new()
	var c := FoeCaster.of(foe)
	hero.vitals.reset()
	hp0 = hero.hp
	var full := c.strike(FoeCaster.spell("heat_bolt"), hero, hero.global_position + Vector3(0, 1.1, 0), foe["pos"], null, ce, wd)
	var none := hp0 - hero.hp
	wd.left = 0.4
	var part := c.strike(FoeCaster.spell("heat_bolt"), hero, hero.global_position + Vector3(0, 1.1, 0), foe["pos"], null, ce, wd)
	_gate("FK8e", String(full.result) == "turned" and none == 0.0 and String(part.result) == "hit" and is_equal_approx(hp0 - hero.hp, 6.0) and c._touches.is_empty() and wd.asked == 2,
		"a ward turns it, whole or in part, and its touch with it", "whole %.1f, in part %.1f" % [none, hp0 - hero.hp])

	# ---- a wall; one of his own
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.0, 3.0, 0.2)
	cs.shape = bs
	wall.add_child(cs)
	ce.add_child(wall)
	wall.global_position = Vector3(600.0, 1.5, 600.4)
	await physics_frame
	await physics_frame
	rec = _shoot("heat_bolt")
	hp0 = hero.hp
	var blind := FoeCaster.line_clear(ce, foe, {"pos": hero.global_position})
	_fly(rec)
	var wall_said := String(rec.get("result", ""))
	var stopped := hero.hp == hp0 and String(rec.get("result", "")) == "stopped" and not blind
	wall.free()
	await physics_frame
	var friend := _place_foe("fk_friend", Vector3(600.0, 0.0, 605.0), false)
	await physics_frame
	await physics_frame
	var held := FoeCaster.line_clear(ce, foe, {"pos": hero.global_position})
	rec = _shoot("heat_bolt")
	(friend.actor as EncounterActor).place(Vector3(600.0, 0.0, 605.0), 0.0)
	await physics_frame
	await physics_frame
	var fhp := float(friend["hp"])
	hp0 = hero.hp
	_fly(rec)
	_gate("FK9", stopped and not held and hero.hp == hp0 and float(friend["hp"]) < fhp and String(rec.get("result", "")) == "friend" and int(friend.get("hurt_by_slot", -1)) == -1,
		"a wall stops it; he waits for his own to be out of the line, and one who steps in takes it", "wall: %s (%s, clear %s), clear before %s, friend %.1f -> %.1f (%s, by %d), hero %.1f -> %.1f" % [stopped, wall_said, blind, held, fhp, float(friend["hp"]), rec.get("result", ""), int(friend.get("hurt_by_slot", -1)), hp0, hero.hp])
	ce.remove_battle_fighter("fk_friend")
	await physics_frame

	# ---- the fighter himself, ticked as the valley ticks him
	hero.vitals.reset()
	hero.global_position = Vector3(600.0, 0.0, 600.0)
	foe["pos"] = Vector3(600.0, 0.0, 609.0)
	foe["cooldown_t"] = 0.0
	foe["state"] = "chase"
	c.casting = {}
	c.will = c.will_max
	c.dry = false
	c.stats = {"begun": 0, "loosed": 0, "broken": 0, "beats": 0, "waited": 0, "ran_dry": 0}
	seen.clear()
	var shown := 0.0
	var top := 0.0
	var glow := 0.0
	var first := -1.0
	var dry_at := -1.0
	var most := 0
	var tt := 0.0
	while tt < 40.0 and dry_at < 0.0:
		tt += DT
		hero.vitals.hp = hero.vitals.max_hp
		_tick()
		for r: Dictionary in ce.get_lock_on_candidates(0):
			if r.id == "fk_caster" and r.state == "windup" and c.stats.loosed == 0:
				shown += DT
				top = maxf(top, float(r.windup_frac))
				glow = maxf(glow, (foe.actor as EncounterActor).anim.cast_charge)
		if c.stats.loosed == 1 and first < 0.0:
			first = tt
		most = maxi(most, ce._enemy_arrows.size())
		if c.dry and c.casting.is_empty():
			dry_at = tt
	var at_dry := int(c.stats.begun)
	_tick(120)
	_gate("FK10a", shown >= 1.0 and top > 0.95 and glow > 0.9 and c.stats.beats >= 4 and at_dry == 3 and c.stats.begun == at_dry and c.dry and seen.size() >= 2,
		"he winds up in the open, looses, runs dry and waits", "shown %.2f s (to %.2f, light %.2f, %d beats of sound), %d spells, dry after %.1f s, %d landed" % [shown, top, glow, int(c.stats.beats), at_dry, dry_at, seen.size()])
	c.will = c.will_max
	c.dry = false
	foe["pos"] = Vector3(600.0, 0.0, 609.0)
	tt = 0.0
	while String(foe["state"]) != "windup" and tt < 8.0:
		_tick()
		tt += DT
	_tick(20)
	var will1 := c.will
	var n0 := int(c.stats.loosed)
	ce._apply_damage_to_target(foe, {"raw_damage": 5.0, "poise_damage": 1.0, "attacker_slot": 0})
	var holds := String(foe["state"]) == "windup"
	ce._apply_damage_to_target(foe, {"raw_damage": 14.0, "poise_damage": 1.0, "attacker_slot": 0})
	var opened := String(foe["state"]) == "staggered" and float(foe["stagger_t"]) >= 1.2
	_tick(60)
	_gate("FK10b", holds and opened and c.stats.loosed == n0 and c.stats.broken == 1 and c.casting.is_empty() and c.will <= will1 + 1.5 and (foe.actor as EncounterActor).anim.cast_charge == 0.0 and String(foe["state"]) == "staggered",
		"a scratch does not break it; a real blow does, and opens him", "Will %.1f, staggered %.2f s" % [c.will, float(foe["stagger_t"])])
	for _i in 30:
		c.casting = FoeCaster.spell("heat_bolt")
		c.loose(ce, foe, {"pos": hero.global_position})
	_gate("FK10c", ce._enemy_arrows.size() <= int(FoeCaster.rules().max_bolts), "bolts in the air are capped", "%d after 30" % ce._enemy_arrows.size())
	await _staff()
	ce.queue_free()
	await process_frame


## The staff itself, at the distances he strikes from: what its end does, and what a swing round did.
func _staff() -> void:
	foe = _place_foe("fk_staff", Vector3(600.0, 0.0, 602.0))
	await physics_frame
	var a := foe.actor as EncounterActor
	var lost := {}
	foe["attack_id"] = "strike"
	foe["windup_sec"] = 0.65
	foe["active_sec"] = 0.15
	foe["recover_sec"] = 0.8
	for way: String in ["his", "right"]:
		lost[way] = []
		for d: float in [1.3, 1.35, 1.4]:
			hero.vitals.reset()
			hero.fsm.revive()
			hero.fsm.hitstop = 0.0
			hero.global_position = Vector3(600.0, 0.0, 600.0)
			hero.rotation.y = 0.0
			a.fsm.revive()
			a.place(hero.global_position + Vector3(0.0, 0.0, d), PI)
			a.targets = [hero]
			var spec := ce._attack_spec(foe)
			if way != "his":
				spec["dir"] = way                       # planted: what it was
			var hp := hero.hp
			a.begin(spec)
			for _i in 120:
				a.encounter_tick(DT)
			(lost[way] as Array).append(snappedf(hp - hero.hp, 0.1))
	_gate("FK12", float((lost["his"] as Array).min()) > 0.0 and (lost["right"] as Array).filter(func(x: float) -> bool: return x <= 0.0).size() >= 2, "a blow of his staff lands from where he strikes", "%s; planted, swung round: %s" % [lost["his"], lost["right"]])


# ------------------------------------------------------------------ the lich

func _boss() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var main := Rig.build()
	var best := DungeonBestiary.new()
	holder.add_child(best)
	var dsz: Vector3i = (main.built.volume as VoxelVolume).get_size()
	best.setup(main.built, main.reach, int(main.seed), Vector3.ZERO, Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5), false,
		[{"species": "lich", "count": [1, 1], "where": "hero_room", "matter": ""}])
	var who := Rig.hero(holder, 0, 4402)
	var rec: Dictionary = best.occupants[0]
	var spot := Rig.stand_at_range(main.reach, Vector3i(rec.cell), 5.5, 9.0, 7.0)
	var lives := {}
	for id: String in ["bone_lich", "barrow_king"]:
		var l := DbBossLive.new()
		l.best = best
		l.boss_id = String(rec.id)
		l.engaged = true
		l.plan = {"seed": 77}
		l.card = {"id": id, "def": DbBossBook.def_of(id), "tx": DbBossBook.text().bosses[id], "name": "B", "room": "r"}
		l.fight = DbBossFight.new(l.card.def)
		l.base_windup = float(rec.windup_s)
		lives[id] = l
		holder.add_child(l)
		l.set_process(false)
	var none := BossCaster.of(lives.barrow_king) == null and BossCaster.of(lives.bone_lich) != null
	var live: DbBossLive = lives.bone_lich
	var b := BossCaster.of(live)
	rec.awake = true
	rec.hurt_by_slot = 0
	(rec.ai as MonsterAI).max_hp = 1500.0
	(rec.ai as MonsterAI).hp = 1500.0
	var home := Vector3(rec.cell)
	var stand := best.cell_to_world(Vector3(spot))
	var near_at := best.cell_to_world(Vector3(Rig.stand_at_range(main.reach, Vector3i(rec.cell), 1.5, 2.6, 1.8)))
	var evs: Array = []
	best.enemy_attack_resolved.connect(func(e: Dictionary) -> void: evs.append(e))
	# One cast from its first moment: he is put back to 7 m and made ready. `mid`: called once half-way through the tell.
	var cast := func(mid: Callable, walk: float, near := false) -> Dictionary:
		best.tick_combat(DT, Rig.rows(who))
		rec.cell = home
		rec.hold_t = 0.0
		rec.reel_t = 0.0
		rec.poise = rec.max_poise
		rec.attack_t = -1.0
		(rec.ai as MonsterAI).call("_transition", &"stalk")
		who.vitals.reset()
		who.fsm.revive()
		who.fsm.hitstop = 0.0
		who.global_position = near_at if near else stand
		b.next_at = 0.0
		b.caster.will = b.caster.will_max
		b.caster.dry = false
		b.last = ""
		evs.clear()
		var out := {"shown": 0.0, "top": 0.0, "hp": who.hp, "reel": 0.0, "kind": ""}
		var t := 0.0
		var side := Vector3.ZERO
		var s := 0.0
		var done := false
		live.step()                                         # at arm's length his next blow would come first: the spell begins now
		while t < 6.0 and (b.last == "" or b.last == "flying"):
			t += DT
			best.tick_combat(DT, Rig.rows(who))
			live.step()
			if b.ends_at >= 0.0:
				var r: Dictionary = best.get_lock_on_candidates()[0]
				if r.state == "windup":
					out.shown += DT
					out.top = maxf(out.top, float(r.windup_frac))
				if out.shown > 1.0 and not done and mid.is_valid():
					done = true
					mid.call()
			if walk > 0.0 and (b.last == "flying" or (b.ends_at >= 0.0 and b.ends_at - best.sim_time < 0.45)):
				var to := best.cell_to_world(rec.cell) - who.global_position
				side = Vector3(to.z, 0.0, -to.x).normalized()
				s = minf(walk, s + RigActor.GROUND_ACCEL * DT)
				who.global_position += side * s * DT
		out.reel = float(rec.reel_t)
		out.kind = String(rec.reel_kind)
		out["hp_lost"] = float(out.hp) - who.hp
		out["last"] = b.last
		return out
	var stood: Dictionary = cast.call(Callable(), 0.0)
	var n_ev := evs.size()
	_gate("FK11a", none and stood.last == "hit" and is_equal_approx(float(stood.hp_lost), 26.0) and stood.shown >= 1.85 and stood.top > 0.9 and n_ev == 1,
		"the lich shows his spell and it hits one who stands; the barrow king casts nothing", str(stood))
	var walked: Dictionary = cast.call(Callable(), RigActor.WALK)
	var close: Dictionary = cast.call(Callable(), 0.0, true)
	var stepped: Dictionary = cast.call(Callable(), RigActor.WALK, true)
	_gate("FK11b", walked.last == "missed" and float(walked.hp_lost) == 0.0 and close.last == "hit" and stepped.last == "missed" and float(stepped.hp_lost) == 0.0,
		"one who steps out of its line as he commits is clear, 7 m off and 1.8 m off (planted: standing there he is not)", "%s / %s / %s" % [str(walked), str(close), str(stepped)])
	var light: Dictionary = cast.call(func() -> void: best._damage_occupant(rec, 12.0, "cut", 0, Vector3.FORWARD, 60, "melee", 4.0), 0.0)
	var heavy: Dictionary = cast.call(func() -> void: best._damage_occupant(rec, 40.0, "crush", 0, Vector3.FORWARD, 60, "melee", 4.0), 0.0)
	_gate("FK11c", light.last == "hit" and heavy.last == "broken" and float(heavy.hp_lost) == 0.0 and heavy.kind == "staggered" and heavy.reel > 1.5 and b.bolts.is_empty(),
		"a heavy blow breaks it and he reels; a light one does not", "%s / %s" % [str(light), str(heavy)])
	live.set_meta(&"ward_field", Ward.new())
	var warded: Dictionary = cast.call(Callable(), 0.0)
	live.remove_meta(&"ward_field")
	_gate("FK11d", warded.last == "turned" and float(warded.hp_lost) == 0.0, "a ward turns it", str(warded))
	holder.free()
