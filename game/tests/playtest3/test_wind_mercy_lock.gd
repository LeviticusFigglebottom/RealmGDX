extends SceneTree
## Three rules of a fight the player meets in his first minute (playtest 3: A1, B1, A3), on bare ground and by his own keys.
##   WS1  every swing he starts is paid for, with every kind of weapon and in both views: twenty clicks spend cost x swings, and with
##        the wind gone no further swing starts (regeneration is off here, so the sum is exact)
##   WS2  the same for somebody who is no player
##   MD1  one who lies knocked out can be killed with an edge, but not by the one cut that strays: it takes a second
##   MD2  nobody else's blow finishes him (a foe's, a spell's, lightning), no fist, no club, no shove
##   MD3  a body the encounter runs (a companion, a hired blade) is not finished by anything while he is down
##   MD4  while somebody on his feet is fighting him there, his swings pass over the one who lies, unless he looks down at him
##   MD5  what kills at 0 health is defeat.json's rule for the axe as for the sword
##   MD6 one whose spec says `mortal` (a townsman struck down) can be killed where he lies; every trade has a weapon that is made
##       and drawn, and the blow tells whether it was meant (locked on this very one)
##   MD7 the same in the valley's own fights (DungeonFight, ValleyCombatEncounters), by his real swings: a townsman on the ground dies
##       of a sword, not of a mace, not while a foe is at him, and nothing locks him
##   MD8 one who lies beside a table is struck as in the open, whichever side it stands and however he fell; under it the wood is in
##       the way (only=table; the planted fault asks the line from the shoulder alone)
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


## The valley's fight, as far as a swing needs it.
class Ground extends Node3D:
	var actor: RigActor
	var loadout := WeaponLoadoutController.new(0)
	var enc: ValleyCombatEncounters
	var ctrl: PlayerController
	func fight_actor(_s: int) -> RigActor: return actor
	func fight_ctrl(_s: int) -> PlayerController: return ctrl
	func fight_loadout(_s: int) -> WeaponLoadoutController: return loadout
	func fight_foes(_s: int) -> Object: return enc
	func fight_profile(_s: int) -> String: return "tp"
	func fight_archetype(_s: int) -> String: return String(loadout.get_active_loadout().get("archetype", "arming_sword"))
	func fight_aim_ray(_s: int) -> Dictionary: return {"origin": actor.global_position + Vector3.UP * 1.4, "forward": actor.global_basis.z}
	func fight_shot_exclude(_s: int) -> Array[RID]: return [actor.get_rid()]
	func fight_feel(_s: int) -> CombatFeelHooks: return null
	func fight_trail(_s: int) -> WeaponTrailVfx: return null
	func fight_weapons(_s: int) -> Array: return [null, null]
	func fight_combat_sys() -> CombatSys: return null
	func fight_audio(_s: int) -> WorldAudioBridge: return null
	func fight_hitstop(_s: int, _t: float) -> void: pass


## How many swings of `arch` it takes to kill a townsman who lies before him (0: he lives after six). `foe`: a robber stands at him.
func _valley_mercy(arch: String, foe := false, pitch := -0.1) -> Dictionary:
	var pd := await _pair(&"blade", 0.9)
	var p: RigActor = pd[0]
	(pd[1] as Node).queue_free()
	p.global_position += Vector3(4.0, 0.0, 0.0)      # (a body is made at the middle of the world: not in his place, it would lift him)
	await _frames(2)
	var g := Ground.new()
	arena.add_child(g)
	g.actor = p
	g.ctrl = pd5_ctrl(p)
	g.loadout.equip_slot(1, arch, "steel", "")
	g.loadout.select_slot(1)
	var enc := ValleyCombatEncounters.new()
	g.add_child(enc)
	g.enc = enc
	enc._brain = CombatBrain.new(3)
	enc._wolf_tokens = enc._brain.new_token_pool("normal")
	enc._init_shared_resources()
	for nm: String in ["_encounters_root", "_projectiles_root", "_loot_root", "_vfx_root"]:
		var n := Node3D.new()
		enc.add_child(n)
		enc.set(nm, n)
	enc._tokens = enc._pool_for(0)
	var fight := DungeonFight.new(g)
	p.strike_host = func(a: RigActor, t0: float, t1: float, a1: float) -> void: fight.on_strike(0, a, t0, t1, a1)
	CombatProfiles.bind(p.fsm, arch, &"tp")
	var spec := {"id": "resident:9", "display_name": "Baker", "kind": "soldier", "faction": "town", "role": &"commoner", "archetype": "flanged_mace", "material_tier": "iron",
		"hp": 40.0, "poise": 20.0, "hostile": false, "mortal": true, "side": "b", "pos": p.global_position + Vector3(0.0, 0.0, -1.0), "person_seed": 77}
	spec.merge(TradeWeapons.of("baker"), true)
	var f := enc.spawn_battle_fighter(spec)
	var body := f["actor"] as EncounterActor
	body._down(Vector3(0.0, 0.0, -1.0))
	f["state"] = "floored"
	for i in 90:
		body.encounter_tick(1.0 / 60.0)
		await physics_frame
	if foe:
		var s2 := spec.duplicate()
		s2.merge({"id": "robber", "mortal": false, "hp": 900.0, "pos": p.global_position + Vector3(0.0, 0.0, 1.6), "person_seed": 78}, true)
		enc.spawn_battle_fighter(s2)["aggro"] = true
	var locked := g.ctrl.lock != null and enc.get_lock_on_candidates(0).any(func(r: Dictionary) -> bool: return r.id == "resident:9" and bool(r.valid))
	var hits: Array = []
	enc.combat_hit.connect(func(r: Dictionary) -> void: hits.append(r))
	var n_sw := 0
	g.ctrl.cam_yaw = 0.0
	g.ctrl.cam_pitch = pitch
	await _frames(4)
	for i in 6:
		p.vitals.stamina = p.vitals.max_stamina
		p.command(&"attack_press", {"dir": &"right"})
		await _frames(2)
		p.command(&"attack_release")
		n_sw += 1
		await _frames(75)
		if body.dead:
			break
	var out := {"dead": body.dead, "swings": n_sw, "hits": hits.map(func(r: Dictionary) -> String: return "%s %.0f %s" % [r.target_id, r.damage, r.defeated]), "alive": bool(f["alive"]), "lockable": locked}
	p.strike_host = Callable()
	g.queue_free()
	await _clear()
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	arena = RigArena.new()
	arena.empty = true
	root.add_child(arena)
	await _frames(2)
	var only := ""                             # only=wind|mercy|valley|lock: one part of it, while mending
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=")
	if only in ["", "wind"]:
		await _wind()
	if only in ["", "mercy"]:
		await _mercy()
	if only in ["", "table"]:
		await _by_a_table()
	if only in ["", "valley"]:
		await _fallen_in_the_valley()
	if only in ["", "lock"]:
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


func _middle(a: RigActor) -> Vector3:
	for hb: Hurtbox in a._hurt_areas():
		if hb.zone == &"torso":
			return hb.centre()
	return a.global_position


func pd5_ctrl(a: RigActor) -> PlayerController:
	for n: Node in root.find_children("*", "PlayerController", true, false):
		if (n as PlayerController).actor == a:
			return n
	return null


## A table: its board (0.75 m high) and four legs.
func _table(at: Vector3, size: Vector2) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var parts: Array = [[Vector3(0.0, 0.71, 0.0), Vector3(size.x, 0.08, size.y)]]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			parts.append([Vector3(sx * (size.x * 0.5 - 0.05), 0.34, sz * (size.y * 0.5 - 0.05)), Vector3(0.09, 0.68, 0.09)])
	for r: Array in parts:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = r[1]
		c.shape = s
		c.position = r[0]
		b.add_child(c)
	arena.add_child(b)
	b.global_position = at
	return b


## Three cuts at one who lies `gap` m off, falling `fell`, with a table at `off` from his middle (x: to the side, y: toward the hero).
## Returns how many landed on him and what stood in the way of the others.
func _cuts_by_table(gap: float, fell: Vector3, off: Vector2, size: Vector2, v: StringName) -> Dictionary:
	var pd := await _pair(&"blade", gap)
	var p: RigActor = pd[0]
	var d: RigActor = pd[1]
	d._down(fell)
	await _frames(100)
	var mid := _middle(d)
	var away := Vector3(p.global_position.x - mid.x, 0.0, p.global_position.z - mid.z)
	away = away.normalized() if away.length() > 0.05 else Vector3.BACK
	p.global_position = Vector3(mid.x, p.global_position.y, mid.z) + away * gap
	var side := away.cross(Vector3.UP)
	var t := _table(Vector3(mid.x, p.global_position.y, mid.z) + side * off.x + away * off.y, size)
	t.global_basis = Basis(side, Vector3.UP, side.cross(Vector3.UP))
	await _frames(4)
	var c := pd5_ctrl(p)
	c.set_view(v)
	var on := 0
	var how: Array = []
	for i in 3:
		var at := _middle(d) - (p.global_position + Vector3(0.0, 1.5, 0.0))
		c.cam_yaw = atan2(-at.x, -at.z)
		c.cam_pitch = maxf(atan2(at.y, Vector2(at.x, at.z).length()), -1.0 if v == &"tp" else -1.4)
		await _frames(6)
		p.vitals.stamina = p.vitals.max_stamina
		d.finish_cuts = 0
		d.finish_wear = 0.0
		var may := p._may_strike(d)
		p.command(&"attack_press", {"dir": &"auto"})
		await _frames(2)
		p.command(&"attack_release")
		var near := INF
		for k in 75:
			await physics_frame
			if p.fsm.is_attack():
				var seg := p.weapon_segment()
				near = minf(near, Geometry3D.get_closest_point_to_segment(_middle(d), seg[0], seg[1]).distance_to(_middle(d)))
		on += 1 if d.finish_cuts > 0 or d.dead else 0
		var struck := ""
		if (d.finish_cuts > 0 or d.dead) and not p.hits_log.is_empty():
			var h: Dictionary = p.hits_log.back()
			var m := _middle(d)
			struck = " (%s, struck %.2f m high, %.2f m from his middle, %.2f toward him)" % [h.bone, (h.point as Vector3).y - d.global_position.y, (h.point as Vector3).distance_to(m), ((h.point as Vector3) - m).dot(away)]
		how.append("%s may %s, blade within %.2f, he stands %.2f off%s" % ["on" if d.finish_cuts > 0 or d.dead else "MISS", may, near, Vector2(at.x, at.z).length(), struck])
		if d.dead:
			on += 2 - i
			break
	t.queue_free()
	await _clear()
	return {"on": on, "how": how}


func _by_a_table() -> void:
	var beside := {"left": Vector2(-0.75, 0.0), "right": Vector2(0.75, 0.0), "behind him": Vector2(0.0, -0.75), "its corner by his right": Vector2(-0.62, 0.45), "its corner by his left": Vector2(0.62, 0.45)}
	for v: StringName in [&"tp", &"fp"]:
		for fell: Vector3 in [Vector3.FORWARD, Vector3.LEFT]:
			for where: String in beside:
				for gap: float in [0.8, 1.2]:
					var r := await _cuts_by_table(gap, fell, beside[where], Vector2(1.1, 0.7), v)
					# One of the forty: over this corner his eye, his hand and the blade all have the wood before them at the first cut
					# (measured 2026-12-29); he comes round it by himself and the next two are on him.
					var round_it := v == &"tp" and fell == Vector3.LEFT and where == "its corner by his left" and gap > 1.0
					_ok("MD8", int(r.on) >= (2 if round_it else 3), "%s, fell %s, a table %s, %.1f m off: %d of 3 cuts on him %s" % [v, fell, where, gap, r.on, r.how])
	var between := await _cuts_by_table(1.2, Vector3.FORWARD, Vector2(0.0, 0.62), Vector2(1.6, 0.7), &"tp")
	_ok("MD8", int(between.on) == 0, "right between them the wood keeps the blade off (%s)" % [between.how])
	var counter := await _by_a_counter()
	_ok("MD9", int(counter.inside) == 0, "struck down against a counter he lies before it, not in it: %d parts of him in the wood, his middle %.2f m toward it" % [counter.inside, counter.gone])
	FallRoom.on = false
	var through := await _by_a_counter()
	FallRoom.on = true
	_ok("MD9", int(through.inside) > 0, "planted, he falls the way he was struck: %d parts of him in the wood, his middle %.2f m toward it" % [through.inside, through.gone])
	RigActor.over_tables = false
	var bad := 0
	for where: String in beside:
		for fell: Vector3 in [Vector3.FORWARD, Vector3.LEFT]:
			bad += int((await _cuts_by_table(1.2, fell, beside[where], Vector2(1.1, 0.7), &"tp")).on)
	RigActor.over_tables = true
	_ok("MD8", bad < beside.size() * 6, "planted, the line from the shoulder alone: %d of %d" % [bad, beside.size() * 6])


## One is struck down with a counter at his back: how many parts of him lie in it, and how many of three cuts reach him.
func _by_a_counter() -> Dictionary:
	var pd := await _pair(&"blade", 1.2)
	var p: RigActor = pd[0]
	var d: RigActor = pd[1]
	var into := (d.global_position - p.global_position) * Vector3(1, 0, 1)
	into = into.normalized()
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(5.0, 1.1, 0.7)
	c.shape = s
	b.add_child(c)
	arena.add_child(b)
	b.global_transform = Transform3D(Basis(into.cross(Vector3.UP), Vector3.UP, -into), d.global_position + into * 0.75 + Vector3(0.0, 0.55, 0.0))
	await _frames(3)
	d.rotation.y = atan2(into.x, into.z)          # he faces the counter: a light blow lets him pitch forward
	d.face_yaw = d.rotation.y
	d._down(into)
	await _frames(100)
	var gone := (_middle(d) - d.global_position).dot(into)
	var inside := 0
	for hb: Hurtbox in d._hurt_areas():
		var at := b.global_transform.affine_inverse() * hb.centre()
		inside += 1 if absf(at.x) < 2.5 and absf(at.y) < 0.55 and absf(at.z) < 0.35 else 0
	b.queue_free()
	await _clear()
	return {"inside": inside, "gone": gone}


func _mercy() -> void:
	# He looks down at the one before his feet and strikes by the button, whichever cut is next, in both views.
	for fam: StringName in [&"blade", &"heavy"]:
		for v: StringName in [&"tp", &"fp"]:
			for gap: float in [0.2, 0.7, 1.1]:
				var pd := await _pair(fam, gap)
				var p: RigActor = pd[0]
				var d: RigActor = pd[1]
				d._down(Vector3(0.0, 0.0, -1.0))
				await _frames(100)
				var c := pd5_ctrl(p)
				c.set_view(v)
				var log: Array = []
				p.hit_dealt.connect(func(i: Dictionary) -> void: log.append("%s %s %.0f" % [i.result, i.zone, i.damage]))
				var how: Array = []
				var n := 0
				for i in 5:
					var at := _middle(d) - (p.global_position + Vector3(0.0, 1.5, 0.0))
					c.cam_yaw = atan2(-at.x, -at.z)
					c.cam_pitch = maxf(atan2(at.y, Vector2(at.x, at.z).length()), -1.0 if v == &"tp" else -1.4)
					await _frames(6)
					p.vitals.stamina = p.vitals.max_stamina
					p.command(&"attack_press", {"dir": &"auto"})
					await _frames(2)
					p.command(&"attack_release")
					n += 1
					how.append("%s %.1f m %.0f deg off, meant %s" % [p.fsm.dir, _middle(d).distance_to(p.global_position), rad_to_deg(angle_difference(p.face_yaw, atan2(_middle(d).x - p.global_position.x, _middle(d).z - p.global_position.z))), p.pick_fallen(true) == d])
					await _frames(75)
					if d.dead:
						break
				_ok("MD1", d.dead and n <= 3, "%s, %s, he lies %.1f m off: dead %s after %d cuts, landed %s, swings %s" % [fam, v, gap, d.dead, n, log, how])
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
	var c3 := pd5_ctrl(p3)
	d3.global_position = p3.global_position + Vector3(0.0, 0.0, -0.9)
	var side := RigWorld.spawn_dummy(arena, p3.global_position + Vector3(-1.1, 0.0, -0.5), 0.0, arena.mat, arena.glow, RigWorld.look(5), 5)
	side.respawn_time = 1e9
	side._down()
	await _frames(60)
	var beset := false
	for v: StringName in [&"tp", &"fp"]:
		c3.set_view(v)
		var said: Array = []
		for row: Array in [["ahead", null, -0.1], ["him", d3, 0.0], ["the other", side, 0.0], ["up", d3, 0.3]]:
			for k in 3:                              # (his own walk and the lens settle)
				var who: RigActor = row[1]
				var at := _middle(who) if who != null else p3.global_position + Vector3(0.0, 1.4, -5.0)
				var from := p3.global_position + Vector3(0.0, 1.5, 0.0)
				c3.cam_yaw = atan2(-(at.x - from.x), -(at.z - from.z))
				c3.cam_pitch = atan2(at.y - from.y, Vector2(at.x - from.x, at.z - from.z).length()) if float(row[2]) == 0.0 else float(row[2])
				if v == &"tp":
					c3.cam_pitch = maxf(c3.cam_pitch, -0.6)
				await _frames(4)
			said.append([p3._may_strike(d3), p3._may_strike(side)])
		_ok("MD4", said == [[false, false], [true, false], [false, true], [false, false]], "%s, beset, two lie side by side: looking ahead, at him, at the other, up: %s" % [v, said])
	c3.cam_pitch = -0.6
	c3.lock.target_id = "x"
	await _frames(2)
	_ok("MD4", not p3._may_strike(d3) and not p3._may_strike(side), "with somebody locked he means him, not one who lies there")
	c3.set_view(&"fp")
	var dn := _middle(d3) - (p3.global_position + Vector3(0.0, 1.5, 0.0))
	c3.cam_yaw = atan2(-dn.x, -dn.z)
	c3.cam_pitch = atan2(dn.y, Vector2(dn.x, dn.z).length())
	await _frames(12)
	var judged: Array = []
	for m: float in [2.0, 9.0]:
		c3.lock.target_id = "x"
		c3.lock._current = {"id": "x", "point": p3.global_position + Vector3(0.0, 1.3, -m)}
		judged.append(is_finite(c3._fallen_off(d3)))
	c3.set_view(&"tp")
	c3.cam_pitch = -0.6
	judged.append(is_finite(c3._fallen_off(d3)))
	c3.lock.clear()
	_ok("MD4", judged == [false, true, false], "locked on one 2 m off, 9 m off, and 9 m off in third person, looking down at him: %s" % [judged])
	await _frames(2)
	side.queue_free()
	c3.cam_pitch = 0.0
	await _frames(4)
	beset = p3._may_strike(d3)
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


func _fallen_in_the_valley() -> void:
	for arch: String in ["arming_sword", "great_dane_axe", "rondel_dagger", "ash_spear"]:
		var r := await _valley_mercy(arch)
		_ok("MD7", bool(r.dead) and not bool(r.alive) and not bool(r.lockable) and int(r.swings) <= 3, "%s: a townsman who lies there: %s" % [arch, r])
	var mace := await _valley_mercy("flanged_mace")
	_ok("MD7", not bool(mace.dead) and (mace.hits as Array).is_empty(), "a mace does not kill him: %s" % mace)
	var fought := await _valley_mercy("arming_sword", true)
	_ok("MD7", not bool(fought.dead), "with a robber at his back his swings pass over the one who lies: %s" % fought)
	var looked := await _valley_mercy("arming_sword", true, -0.9)
	_ok("MD7", bool(looked.dead), "unless he looks down at him: %s" % looked)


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
