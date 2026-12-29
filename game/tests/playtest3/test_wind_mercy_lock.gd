extends SceneTree
## Three rules of a fight the player meets in his first minute (playtest 3: A1, B1, A3), on bare ground and by his own keys.
##   WS1  every swing he starts is paid for, with every kind of weapon and in both views: twenty clicks spend cost x swings, and with
##        the wind gone no further swing starts (regeneration is off here, so the sum is exact)
##   WS2  the same for somebody who is no player
##   MD1  one who lies knocked out can be killed with an edge, but not by the one cut that strays: it takes a second
##   MD2  nobody else's blow finishes him (a foe's, a spell's, lightning), no fist, no club, no shove
##   MD3  a body the encounter runs (a companion, a hired blade) is not finished by anything while he is down
##   MD4  while somebody on his feet is fighting him there, his swings pass over the one who lies
##   MD5  what kills at 0 health is defeat.json's rule for the axe as for the sword
##   MD6 one whose spec says `mortal` (a townsman struck down) can be killed where he lies; every trade has a weapon that is made
##       and drawn, and the blow tells whether it was meant (locked on this very one)
##   LK1  the lock goes from a foe that fell to the next foe, never to a bystander, and lets go when there is none
##   LK2  a shot is not drawn onto a bystander; the button still locks one; a flick away from a foe finds foes only
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/playtest3/test_wind_mercy_lock.gd

var arena: RigArena
var fails := 0
var checks := 0
var rows: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(tag: String, good: bool, msg: String) -> void:
	checks += 1
	fails += 0 if good else 1
	print("  %s %s: %s" % ["ok  " if good else "FAIL", tag, msg])


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _clear() -> void:
	for c: Node in arena.get_children():
		if c is RigActor:
			c.queue_free()
	await _frames(3)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	arena = RigArena.new()
	arena.empty = true
	root.add_child(arena)
	await _frames(2)
	await _wind()
	await _mercy()
	_lock()
	arena.queue_free()
	await _frames(3)
	print("WIND MERCY LOCK: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ the wind

func _clicks(a: RigActor, n: int, gap: int) -> Dictionary:
	a.vitals.reset()
	a.vitals.regen_per_s = 0.0
	a.fsm.revive()
	var id0 := a.fsm.swing_id
	var late := 0
	for i in n:
		var broke := a.vitals.is_winded() or a.vitals.stamina <= 0.0
		var was := a.fsm.swing_id
		a.command(&"attack_press", {"dir": &"right"})
		await _frames(2)
		a.command(&"attack_release")
		await _frames(gap)
		if broke and a.fsm.swing_id != was:
			late += 1
	return {"swings": a.fsm.swing_id - id0, "spent": a.vitals.max_stamina - a.vitals.stamina, "late": late}


func _wind() -> void:
	var pc := RigWorld.spawn_player(arena, arena.ground(96, 96, 0.5), PI, arena.mat, arena.glow)
	var a := pc.actor
	await _frames(10)
	for arch: String in ["arming_sword", "great_dane_axe", "ash_spear", "rondel_dagger", "unarmed", "recurve_bow", "spell_staff"]:
		if not CombatProfiles.has_archetype(arch):
			_ok("WS1", false, "no table for %s" % arch)
			continue
		for view: StringName in [&"tp", &"fp"]:
			for i in 200:                      # the last weapon's swing over: a table is taken between swings
				if a.fsm.state == ActionFSM.State.IDLE and not a.fsm.is_attack():
					break
				await physics_frame
			CombatProfiles.bind(a.fsm, arch, view)
			await _frames(3)
			var cost := a.fsm.tuned_stamina(false)
			var r := await _clicks(a, 20, 14)
			var due := minf(float(r.swings) * cost, a.vitals.max_stamina)
			_ok("WS1", int(r.swings) >= 2 and absf(float(r.spent) - due) < 0.6 and int(r.late) == 0,
				"%s, %s: %d swings at %.0f spend %.0f of %.0f due, %d after the wind was gone" % [arch, view, r.swings, cost, r.spent, due, r.late])
	a.fsm.planted_free_chain = true
	CombatProfiles.bind(a.fsm, "arming_sword", &"tp")
	var f := await _clicks(a, 20, 14)
	a.fsm.planted_free_chain = false
	_ok("WS1", float(f.spent) < float(f.swings) * a.fsm.tuned_stamina(false) - 10.0, "planted, unpaid chains: %d swings spend only %.0f" % [f.swings, f.spent])
	await _clear()
	var d := RigWorld.spawn_dummy(arena, arena.ground(96, 96, 0.5), 0.0, arena.mat, arena.glow, RigWorld.look(2), 2, &"blade")
	await _frames(10)
	var n := await _clicks(d, 24, 14)
	var each := CombatRules.attack_stamina(&"blade", &"right", false, d.stance)
	_ok("WS2", int(n.swings) >= 3 and absf(float(n.spent) - minf(float(n.swings) * each, 100.0)) < 0.6 and int(n.late) == 0,
		"somebody else, no table: %d swings at %.0f spend %.0f, %d after the wind was gone" % [n.swings, each, n.spent, n.late])
	await _clear()


# ------------------------------------------------------------------ one who lies on the ground

func _pair(fam: StringName, dist := 1.0) -> Array:
	var pc := RigWorld.spawn_player(arena, arena.ground(96, 96, 0.5), PI, arena.mat, arena.glow)
	var p := pc.actor
	if fam != p.family:
		p.set_family(fam)
	var d := RigWorld.spawn_dummy(arena, p.global_position + Vector3(0.0, 0.0, -dist), 0.0, arena.mat, arena.glow, RigWorld.look(3), 3)
	d.respawn_time = 1e9
	await _frames(12)
	return [p, d]


func _blow(by: RigActor, t: RigActor, dmg: float, fam: StringName, dtype: String, zone := &"torso", kind := &"swing") -> Dictionary:
	return {attacker = by, attacker_id = by.actor_id if by != null else 0, target = t, target_id = t.actor_id, zone = zone, bone = &"",
		point = t.global_position, local_point = Vector3.ZERO, zone_gap = 0.0, from = t.global_position + Vector3.BACK, dir = Vector3.FORWARD, push = Vector3.FORWARD,
		swing = &"overhead", heavy = false, family = fam, kind = kind, style = &"simple", stance = &"guard", from_back = false, damage = dmg, dtype = dtype,
		knock = 0.5, guard_break = false, poise = 5.0, riposte = false, clip_t = 0.0}


func pd5_ctrl(a: RigActor) -> PlayerController:
	for n: Node in root.find_children("*", "PlayerController", true, false):
		if (n as PlayerController).actor == a:
			return n
	return null


func _mercy() -> void:
	# He strikes down at the one before his feet, by the key, till something comes of it.
	for fam: StringName in [&"blade", &"heavy"]:
		var pd := await _pair(fam, 0.9)
		var p: RigActor = pd[0]
		var d: RigActor = pd[1]
		d._down(Vector3(0.0, 0.0, -1.0))
		await _frames(100)
		var log: Array = []
		p.hit_dealt.connect(func(i: Dictionary) -> void: log.append("%s %s %.0f" % [i.result, i.zone, i.damage]))
		p.command(&"look", {"yaw": p.face_yaw, "pitch": -0.9})
		for i in 8:
			p.vitals.stamina = p.vitals.max_stamina
			p.command(&"attack_press", {"dir": &"overhead"})
			await _frames(2)
			p.command(&"attack_release")
			await _frames(75)
			if d.dead:
				break
		_ok("MD1", d.dead and log.size() >= 1, "%s: struck where he lies he is dead after %s" % [fam, log])
		await _clear()
	var pd2 := await _pair(&"blade")
	var p2: RigActor = pd2[0]
	var d2: RigActor = pd2[1]
	d2._down()
	await _frames(60)
	var deeds: Array = []
	d2.deeds.deed.connect(func(x: Dictionary) -> void: deeds.append(x))
	var one := d2.receive_hit(_blow(p2, d2, 18.0, &"blade", "cut"))
	_ok("MD1", one == &"hit" and not d2.dead, "one light cut on one who lies there is no killing (%s)" % one)
	var two := d2.receive_hit(_blow(p2, d2, 18.0, &"blade", "cut"))
	_ok("MD1", two == &"killed" and d2.dead, "the second is (%s)" % two)
	_ok("MD1", deeds.size() == 1 and int(deeds[0].get("kind", -1)) == CombatDeeds.KILL, "and it is told as a killing, once (%s)" % [deeds.map(func(x: Dictionary) -> int: return int(x.get("kind", -1)))])
	await _clear()

	var pd3 := await _pair(&"blade")
	var p3: RigActor = pd3[0]
	var d3: RigActor = pd3[1]
	var foe := RigWorld.spawn_dummy(arena, p3.global_position + Vector3(4.0, 0.0, 0.0), 0.0, arena.mat, arena.glow, RigWorld.look(4), 4, &"blade")
	await _frames(5)
	d3._down()
	await _frames(60)
	for i in 5:
		d3.receive_hit(_blow(foe, d3, 60.0, &"blade", "cut"))
		d3.receive_hit(_blow(null, d3, 60.0, &"ranged", "pierce", &"torso", &"arrow"))
		d3.receive_hit(_blow(null, d3, 60.0, &"fist", "cut"))
		d3.receive_hit(_blow(p3, d3, 60.0, &"blunt", "crush"))
		d3.receive_hit(_blow(p3, d3, 60.0, &"", "crush"))
		d3.receive_hit(_blow(p3, d3, 60.0, &"blade", "cut", &"torso", &"shove"))
	_ok("MD2", not d3.dead, "a foe's blade, an arrow or a spell of nobody's, claws, the hero's club, fist and shove: he lives")

	# somebody on his feet fights him over the one who lies
	d3._down()
	foe.global_position = p3.global_position + Vector3(1.6, 0.0, 0.2)
	foe.foe = p3
	foe.alert = 60.0
	await _frames(3)
	var beset := p3._may_strike(d3)
	foe.foe = null
	_ok("MD4", not beset and p3._may_strike(d3), "beset, his blade passes over the fallen (%s); alone it may strike him (%s)" % [not beset, p3._may_strike(d3)])
	await _clear()

	var pd5 := await _pair(&"blade")
	var p5: RigActor = pd5[0]
	var e := EncounterActor.new()
	e.actor_id = RigWorld.next_id()
	arena.add_child(e)
	e.global_position = p5.global_position + Vector3(0.0, 0.0, -2.4)
	e.setup(RigParts.villager(RigWorld.look(5)), RigWorld.style(&"default"), arena.mat, arena.glow, &"blade")
	await _frames(4)
	e._down()
	for i in 5:
		e.receive_hit(_blow(p5, e, 60.0, &"blade", "cut", &"head"))
		e.receive_hit(_blow(null, e, 60.0, &"ranged", "pierce", &"torso", &"arrow"))
	_ok("MD3", not e.dead and e.is_down() and not p5._may_strike(e), "a companion who is down is finished by nothing, and the hero's swing does not touch him")
	e = EncounterActor.new()
	arena.add_child(e)
	e.setup_fighter(RigParts.villager(RigWorld.look(6)), RigWorld.style(&"default"), "flanged_mace", "iron", "", 77, "wpn.blunt.club")
	e.mortal = true
	e.global_position = arena.ground(100, 90, 0.0)
	await _frames(4)
	e._down()
	var once := e.receive_hit(_blow(p5, e, 18.0, &"blade", "cut"))
	var twice := e.receive_hit(_blow(p5, e, 18.0, &"blade", "cut"))
	_ok("MD6", once == &"hit" and twice == &"killed" and e.dead, "a townsman who lies there: %s, then %s" % [once, twice])
	var unmade: Array = []
	for trade: String in (TradeWeapons.doc()["trades"] as Dictionary).keys() + ["nobody"]:
		var w := TradeWeapons.of(trade)
		var thing: Node3D = null
		if String(w.weapon_id) != "":
			var model := WeaponMeshFactory.model_of(w.weapon_id, w.archetype)
			thing = WeaponMeshFactory.build_item(model, w.archetype, w.material_tier)
			if not CombatData.weapon(w.weapon_id).has("family") or thing == null:
				unmade.append(trade)
		elif w.archetype != "unarmed":
			unmade.append(trade)
		if thing != null:
			thing.free()
	_ok("MD6", unmade.is_empty(), "every trade's weapon is known and made (%s)" % [unmade])
	var ctl := pd5_ctrl(p5)
	ctl.lock.target_id = "ann"
	var meant := DungeonFight.intent_of(ctl, "ann", false, 7, "cut", "arming_sword")
	var strayed := DungeonFight.intent_of(ctl, "bob", false, 7, "cut", "arming_sword")
	ctl.lock.target_id = ""
	_ok("MD6", bool(meant.locked) and not bool(strayed.locked) and int(meant.swing) == 7, "locked on Ann the blow is meant for Ann, not for Bob")
	await _clear()

	_ok("MD5", CombatRules.npc_falls("cut", &"torso", 20.0, &"heavy", false) == &"downed" and CombatRules.npc_falls("cut", &"torso", 30.0, &"heavy", false) == &"dead" \
		and CombatRules.npc_falls("cut", &"head", 15.0, &"heavy", false) == &"dead", "an axe kills at 30 past the last of his health, 15 on the head, as the data says")


# ------------------------------------------------------------------ the lock

func _all_rows(_slot: int) -> Array:
	return rows


func _lock() -> void:
	var row := func(id: String, at: Vector3, bystander: bool, more := {}) -> Dictionary:
		var r := {"id": id, "point": at + Vector3.UP, "feet": at, "height": 1.7, "valid": true, "hostile": not bystander, "aggro": not bystander}
		if bystander:
			r["bystander"] = true
		r.merge(more, true)
		return r
	var no: Array[RID] = []
	var lock := LockOnTargeter.new(0)
	lock.add_provider(_all_rows)
	var hero := Vector3.ZERO
	var eye := Vector3(0.0, 1.6, 2.0)
	var fwd := Vector3.FORWARD
	rows = [row.call("thug", Vector3(0, 0, -6), false), row.call("baker", Vector3(0.3, 0, -2), true), row.call("wolf", Vector3(5, 0, -5), false)]
	lock.acquire(null, hero, eye, fwd, null, no)
	_ok("LK1", lock.target_id == "thug", "the button takes the foe behind the baker (%s)" % lock.target_id)
	(rows[0] as Dictionary)["valid"] = false
	lock.update(0.02, null, hero, eye, null, no)
	_ok("LK1", lock.target_id == "wolf", "he falls: the lock goes to the other foe, 7 m off, not to the baker at 2 m (%s)" % lock.target_id)
	(rows[2] as Dictionary)["valid"] = false
	lock.update(0.02, null, hero, eye, null, no)
	_ok("LK1", lock.target_id == "", "no foe is left: it lets go (%s)" % lock.target_id)
	rows = [row.call("baker", Vector3(0.0, 0, -8), true)]
	_ok("LK2", lock.candidates(null).size() == 1, "the baker is there to be found")
	var soft := lock.soft_lock(null, eye, fwd, null, no, 5.0)
	_ok("LK2", soft.is_empty(), "no arrow is drawn onto the baker (%s)" % soft.get("id", "nobody"))
	_ok("LK2", lock.acquire(null, hero, eye, fwd, null, no) and lock.target_id == "baker", "asked for by the button he is locked")
	rows = [row.call("thug", Vector3(0, 0, -6), false), row.call("baker", Vector3(1.0, 0, -5), true), row.call("wolf", Vector3(5, 0, -5), false)]
	lock.clear()
	lock.acquire(null, hero, eye, fwd, null, no)
	lock.switch_target(null, 1.0, hero, eye, null, no)
	_ok("LK2", lock.target_id == "wolf", "a flick to the right finds the foe there, past the baker (%s)" % lock.target_id)
	rows = [row.call("thug", Vector3(0, 0, -6), false), row.call("baker", Vector3(1.0, 0, -5), true)]
	lock = LockOnTargeter.new(0)
	lock.add_provider(_all_rows)
	lock.acquire(null, hero, eye, fwd, null, no)
	lock.switch_target(null, 1.0, hero, eye, null, no)
	_ok("LK2", lock.target_id == "thug", "with only the baker on that side a flick changes nothing (%s)" % lock.target_id)
