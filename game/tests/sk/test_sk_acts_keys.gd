extends SceneTree
## Cloud SK acts (docs/cloud/sk/ACTS.md), the weapon trees: each act at the place that reads its key, with the perk and
## with the other side of the same tier (the planted fault). A small yard stands in for the valley (a floor, the hero's
## real body, the real encounters with fighters spawned as a battle's are, the real DungeonFight and SkActs), so the
## foe's own brain and body answer. The way there from New Journey, by keys, is test_sk_acts.gd.
##   ACTK1  unarmed.act_dirty: a reeling man is kicked back and reels longer; not again at once; the other side nothing
##   ACTK2  unarmed.act_dirty: dirt breaks the blow he was winding up and he begins none while he blinks; without the
##          perk he strikes in the same time; hard ground gives nothing
##   ACTK3  unarmed.act_strip: a reeling man's weapon is taken: his reach and harm fall, his body has no weapon left on it
##   ACTK4  blade.act_bind: only in the opening of one's own parry, only the man parried, and the opening is spent
##   ACTK5  heavy.act_split: a heavy blow on a raised shield: no guard goes up again; a light one leaves it whole
##   ACTK6  polearm.act_set_point: guard held and still: a man who walks on is struck and stopped, once; a hero who moves,
##          or who has not learnt it, stops nobody
##   ACTK7  ranged.act_pin: full draw and a crouch: he cannot come on, though he still may strike; standing, or a short
##          draw, or his shield up: no pin
##   ACTK8  riding.act_ride_down: at a trot the man before her goes down; too slow, blown or a levelled spear: not
##   ACTK10 unarmed.act_fling: a reeling man is thrown back 2.4 m, or as far as the wall behind him; not one who stands
##   ACTK11 unarmed.parry_hold_s: a man parried by empty hands reels a second longer, once a parry; not with a blade in hand
##   ACTK9  a beast is no man: neither dirt nor the hand does anything to a wolf
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_acts_keys.gd

const DT := 1.0 / 60.0
const AT := Vector3(30.0, 0.0, 30.0)         # the hero: off the origin, where a new body is for the instant before it is placed

var checks := 0
var fails := 0
var yard: Yard = null
var book: SkillBook = null
var enc: ValleyCombatEncounters = null
var acts: SkActs = null
var hero: RigActor = null
var _n := 0


class FakeProg:
	extends RefCounted
	var weapon_skills: WeaponSkills = null


class FakeSession:
	extends RefCounted
	var game_session: GameSession = null
	var progression: FakeProg = null


class Yard:
	extends Node3D
	var session: FakeSession = null
	var local_slot := 0
	var weapon_loadout: WeaponLoadoutController = null
	var actor: RigActor = null
	var combat_encounters: ValleyCombatEncounters = null
	var feel: CombatFeelHooks = null
	var fight: DungeonFight = null
	var _hitstop_t := 0.0

	func dungeon_fight() -> DungeonFight:
		return fight

	func fight_actor(_s: int) -> RigActor:
		return actor

	func fight_ctrl(_s: int) -> PlayerController:
		return null

	func fight_loadout(_s: int) -> WeaponLoadoutController:
		return weapon_loadout

	func fight_archetype(_s: int) -> String:
		return String(weapon_loadout.get_active_loadout().get("archetype", "arming_sword"))

	func fight_foes(_s: int) -> Variant:
		return combat_encounters

	func fight_feel(_s: int) -> CombatFeelHooks:
		return feel

	func fight_shot_exclude(_s: int) -> Array[RID]:
		return [actor.get_rid()] as Array[RID]


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _build() -> void:
	var ws := WeaponSkills.new()
	ws.load_data()
	var sess := FakeSession.new()
	sess.game_session = GameSession.new(7)
	sess.progression = FakeProg.new()
	sess.progression.weapon_skills = ws
	yard = Yard.new()
	yard.session = sess
	yard.weapon_loadout = WeaponLoadoutController.new(0)
	root.add_child(yard)
	var fl := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	cs.shape = box
	fl.add_child(cs)
	fl.position = Vector3(0.0, -0.5, 0.0)
	yard.add_child(fl)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	hero = RigWorld.spawn_actor(yard, AT, 0.0, mat, mat, RigParts.villager(), &"blade", 7301)
	hero.standalone = false
	yard.actor = hero
	enc = ValleyCombatEncounters.new()
	yard.add_child(enc)
	yard.combat_encounters = enc
	enc._brain = CombatBrain.new(3)
	enc._wolf_tokens = enc._brain.new_token_pool("normal")
	enc._init_shared_resources()
	for nm: String in ["_encounters_root", "_projectiles_root", "_loot_root", "_vfx_root"]:
		var n := Node3D.new()
		enc.add_child(n)
		enc.set(nm, n)
	enc._tokens = enc._pool_for(0)
	yard.fight = DungeonFight.new(yard)
	yard.feel = CombatFeelHooks.new().bind(yard, 0)
	book = SkillBook.of(sess)
	acts = SkActs.of(yard)
	acts.set_physics_process(false)          # stepped by hand, with the bodies


## Slot 0 has side `side` of `skill`'s tier `tier`, slot 1 the other side.
func _sides(skill: String, tier: int, side: String) -> void:
	for sl in 2:
		book.unregister_slot(sl)
		book.register_slot(sl)
		book.seed_slot(sl, {"levels": {skill: tier * book.tier_step()}})
		book.choose(sl, skill, tier, side if sl == 0 else ("b" if side == "a" else "a"))


func _hold(weapon_id: String) -> void:
	yard.weapon_loadout.equip_slot(1, weapon_id)
	yard.weapon_loadout.select_slot(1)


## A bandit `m` metres before the hero (who looks along +z), facing him.
func _man(m: float, extra: Dictionary = {}) -> Dictionary:
	_clear()
	_n += 1
	var spec := {"id": "acts_man_%d" % _n, "display_name": "Outlaw", "kind": "bandit", "faction": "x", "archetype": "arming_sword",
		"material_tier": "iron", "shield_kind": "", "hp": 200.0, "poise": 200.0, "armor_dr": 0.0, "attack_damage": 10.0, "attack_poise": 5.0,
		"windup_sec": 0.45, "active_sec": 0.15, "recover_sec": 0.5, "move_speed": 3.0, "pos": AT + Vector3(0.0, 0.0, m), "side": "b",
		"brain_id": "bandit_skirmisher", "with_trail": false}
	spec.merge(extra, true)
	var f := enc.spawn_battle_fighter(spec)
	f["yaw"] = PI
	f["aggro"] = true
	f["state"] = "chase"
	f["cooldown_t"] = 0.0
	return f


func _clear() -> void:
	for f: Dictionary in enc._fighters.duplicate():
		enc.remove_battle_fighter(String(f["id"]))
	enc._fighters.clear()
	enc._wolves.clear()
	hero.global_position = AT + Vector3(0.0, 0.02, 0.0)
	hero.velocity = Vector3.ZERO
	hero.face_yaw = 0.0
	hero.rotation.y = 0.0
	hero.vitals.hp = hero.vitals.max_hp
	hero.vitals.stamina = hero.vitals.max_stamina


## `n` ticks of the hero's body, the foes and the acts, as a frame of the valley runs them.
func _run_ticks(n: int, each := Callable()) -> void:
	for _i in n:
		hero.tick(DT)
		acts._physics_process(DT)
		enc.set_player_targets([{"slot": 0, "actor": hero, "sprinting": false, "gait": "walk", "untouchable": true, "held": false}])
		enc.tick_encounters(DT, hero.global_position, false, false)
		if each.is_valid():
			each.call()
		await physics_frame


func _reel(f: Dictionary, s: float) -> void:
	enc._stagger_target(f, s)


func _run() -> void:
	_build()
	await physics_frame
	await physics_frame
	await _run_ticks(4)

	# ---- ACTK1 the kick
	_hold("wpn.unarmed.fists")
	_sides("unarmed", 1, "a")
	var r1 := []
	for sl in 2:
		yard.local_slot = sl
		var f := _man(1.2)
		_reel(f, 0.4)
		var z0 := float((f["pos"] as Vector3).z)
		var got := acts.hand_act("unarmed")
		var moved := float((f["pos"] as Vector3).z) - z0
		f["pos"] = AT + Vector3(0.0, 0.0, 1.2)
		var again := acts.hand_act("unarmed")
		r1.append([got, moved, float(f["stagger_t"]), again])
	_gate("ACTK1", bool(r1[0][0]) and absf(float(r1[0][1]) - SkFoeActs.KICK_BACK_M) < 0.02 and float(r1[0][2]) >= SkFoeActs.KICK_REEL_S - 0.01 and not bool(r1[0][3])
		and not bool(r1[1][0]) and absf(float(r1[1][1])) < 0.001 and absf(float(r1[1][2]) - 0.4) < 0.001,
		"unarmed.act_dirty: a reeling man is kicked back once; the other side's shove passes him by", str(r1))

	# ---- ACTK2 dirt
	var r2 := []
	for sl in 2:
		yard.local_slot = sl
		var f := _man(1.9)
		var guard := 0
		while String(f["state"]) != "windup" and guard < 240:
			guard += 1
			await _run_ticks(1)
		var was := String(f["state"])
		var got := acts.hand_act("unarmed")
		var began := {"n": 0}
		var s0 := int(f["swings"])
		await _run_ticks(int(SkFoeActs.BLIND_S * 60.0) - 6, func() -> void:
			if String(f["state"]) in ["windup", "active"]:
				began["n"] = int(began["n"]) + 1)
		var blinking := int(began["n"])
		guard = 0
		while not (String(f["state"]) in ["windup", "active"]) and guard < 240:
			guard += 1
			await _run_ticks(1)
		r2.append({"was": was, "got": got, "in_the_blow_ticks": blinking, "after": String(f["state"]), "swings": int(f["swings"]) - s0})
	_gate("ACTK2", bool(r2[0]["got"]) and r2[0]["was"] == "windup" and int(r2[0]["in_the_blow_ticks"]) == 0 and String(r2[0]["after"]) in ["windup", "active"]
		and not bool(r2[1]["got"]) and int(r2[1]["in_the_blow_ticks"]) > 10,
		"unarmed.act_dirty: dirt breaks his blow and he begins none until he sees again, then he does; without the perk he strikes", str(r2))

	# ---- ACTK3 the weapon taken
	_sides("unarmed", 2, "a")
	var r3 := []
	for sl in 2:
		yard.local_slot = sl
		var f := _man(1.2)
		await _run_ticks(1)
		var reach0 := float(f["reach_m"])
		_reel(f, 1.0)
		var fresh := acts.hand_act("unarmed") if sl == 0 else false
		if sl == 1:
			acts.hand_act("unarmed")
		await _run_ticks(70)
		var body := f["actor"] as EncounterActor
		f["hp"] = 0.5
		enc._apply_damage_to_target(f, {"raw_damage": 30.0})
		var drop: Dictionary = enc._loot_drops[-1]
		r3.append({"ok": fresh, "reach": [reach0, float(f["reach_m"])], "armed": body.weapon != null, "dmg": float(f["attack_damage"]), "drop_bare": bool(drop.get("disarmed", false))})
	var stand := _man(1.2)
	yard.local_slot = 0
	var unreeling := acts.hand_act("unarmed")
	_gate("ACTK3", bool(r3[0]["ok"]) and not bool(r3[0]["armed"]) and float(r3[0]["reach"][1]) == SkFoeActs.BARE_REACH_M and float(r3[0]["dmg"]) <= 10.0 * SkFoeActs.BARE_HARM + 0.01
		and bool(r3[0]["drop_bare"]) and bool(r3[1]["armed"]) and not bool(r3[1]["drop_bare"]) and float(r3[1]["dmg"]) > 5.0 and not unreeling and not bool(stand.get("disarmed", false)),
		"unarmed.act_strip: a reeling man's weapon is out of his hand and off his body, and he fights with fists; one who is not reeling keeps it", str(r3))

	# ---- ACTK4 the bind
	_hold("wpn.blade.arming")
	_sides("blade", 2, "a")
	var r4 := []
	for mode: String in ["perk", "other side", "no parry", "another man"]:
		yard.local_slot = 1 if mode == "other side" else 0
		var f := _man(1.3)
		await _run_ticks(1)
		if mode != "no parry":
			yard.feel.on_enemy_blow({"result": "parry", "attacker_id": String(f["id"]) if mode != "another man" else "someone"}, Vector3.ZERO, "metal")
			_reel(f, 1.0)
		var got := acts.hand_act("blade")
		r4.append([mode, got, bool(f.get("disarmed", false)), yard.feel.riposte_window_open()])
		yard.feel.spend_riposte()
	_gate("ACTK4", r4[0] == ["perk", true, true, false] and r4[1] == ["other side", false, false, true] and r4[2] == ["no parry", false, false, false]
		and r4[3] == ["another man", false, false, true], "blade.act_bind: in the opening of one's own parry the parried man loses his weapon, and the opening is spent; nowhere else", str(r4))

	# ---- ACTK5 the shield split
	_hold("wpn.heavy.axe")
	_sides("heavy", 2, "a")
	var r5 := []
	for mode: String in ["perk heavy", "perk light", "other side heavy"]:
		yard.local_slot = 1 if mode == "other side heavy" else 0
		var f := _man(1.4, {"shield_kind": "round"})
		await _run_ticks(1)
		f["blocking"] = true
		f["state"] = "chase"
		var res := enc.apply_player_melee_hit(AT + Vector3(0.0, 1.1, 0.0), Vector3(0.0, 0.0, 1.0), {"archetype": "battle_axe", "base_damage": 20.0, "poise_damage": 1.0,
			"heavy": mode != "perk light", "target_id": String(f["id"]), "reach_total_m": 3.0}, AT, yard.local_slot)
		var up := {"n": 0}
		await _run_ticks(300, func() -> void:
			if bool(f["blocking"]):
				up["n"] = int(up["n"]) + 1)
		r5.append({"mode": mode, "blocked": bool(res["blocked"]), "shield": String(f["shield_kind"]), "guard_ticks_after": int(up["n"])})
	_gate("ACTK5", r5[0]["shield"] == "" and int(r5[0]["guard_ticks_after"]) == 0 and not bool(r5[0]["blocked"])
		and r5[1]["shield"] == "round" and bool(r5[1]["blocked"]) and int(r5[1]["guard_ticks_after"]) > 0 and r5[2]["shield"] == "round" and int(r5[2]["guard_ticks_after"]) > 0,
		"heavy.act_split: a heavy blow on a raised shield leaves him none to raise again; a light blow, or the other side, leaves it whole", str(r5))

	# ---- ACTK6 the set point
	_hold("wpn.polearm.spear")
	_sides("polearm", 2, "a")
	var r6 := []
	for mode: String in ["perk", "other side", "moving"]:
		yard.local_slot = 1 if mode == "other side" else 0
		var f := _man(6.0)
		hero.command(&"block", {"on": true})
		await _run_ticks(4)
		var hp0 := float(f["hp"])
		var seen := {"reel": 0}
		var n0 := int(acts.done.get("polearm.set_point", 0))
		var st0 := hero.vitals.stamina
		if mode == "moving":
			hero.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0)})
		var low := {"st": st0}
		await _run_ticks(150, func() -> void:
			low["st"] = minf(float(low["st"]), hero.vitals.stamina)
			if String(f["state"]) == "staggered":
				seen["reel"] = int(seen["reel"]) + 1)
		hero.command(&"move", {"dir": Vector3.ZERO})
		hero.command(&"block", {"on": false})
		r6.append({"mode": mode, "hurt": hp0 - float(f["hp"]), "reel": int(seen["reel"]), "times": int(acts.done.get("polearm.set_point", 0)) - n0, "paid": st0 - float(low["st"])})
		await _run_ticks(20)
	_gate("ACTK6", float(r6[0]["hurt"]) > 5.0 and int(r6[0]["reel"]) > 20 and int(r6[0]["times"]) == 1 and float(r6[0]["paid"]) > SkActs.POINT_STAMINA - 1.0
		and float(r6[1]["hurt"]) == 0.0 and int(r6[1]["reel"]) == 0 and int(r6[2]["times"]) == 0,
		"polearm.act_set_point: he who walks onto the set point is struck and stopped, once, for the hero's stamina; not without the perk, nor on the move", str(r6))

	# ---- ACTK7 the pinning arrow
	_hold("wpn.ranged.longbow")
	_sides("ranged", 2, "a")
	var r7 := []
	for mode: String in ["perk", "other side", "standing", "short draw", "his shield up"]:
		yard.local_slot = 1 if mode == "other side" else 0
		var f := _man(8.0, {"shield_kind": "round"} if mode == "his shield up" else {})
		hero.crouched = mode != "standing"
		var proj := RangedArrowProjectile.create_launched(Vector3(0.0, 1.4, 0.4), Vector3(0.0, 0.0, 40.0), "arrow", "iron", 10.0, 0.1, hero.actor_id)
		var nocked := acts.nock_pin(proj, 0.5 if mode == "short draw" else 1.0)
		await _run_ticks(1)
		f["blocking"] = mode == "his shield up"
		proj.impacted.emit({"position": (f["pos"] as Vector3) + Vector3(0.0, 0.9, 0.0), "collider": null})
		proj.free()
		var z0 := float((f["pos"] as Vector3).z)
		await _run_ticks(100)
		r7.append({"mode": mode, "nocked": nocked, "came_on_m": snappedf(z0 - float((f["pos"] as Vector3).z), 0.01)})
	hero.crouched = false
	var near := _man(1.4)                  # (inside the 1.55 m he starts a blow from: pinned, he cannot step in)
	SkFoeActs.pin(enc, near)
	var struck := {"n": 0}
	await _run_ticks(120, func() -> void:
		if String(near["state"]) == "windup":
			struck["n"] = 1)
	_gate("ACTK7", bool(r7[0]["nocked"]) and absf(float(r7[0]["came_on_m"])) < 0.05 and float(r7[1]["came_on_m"]) > 2.0 and not bool(r7[1]["nocked"]) and not bool(r7[2]["nocked"])
		and not bool(r7[3]["nocked"]) and bool(r7[4]["nocked"]) and float(r7[4]["came_on_m"]) > 2.0 and int(struck["n"]) == 1,
		"ranged.act_pin: a full draw from a crouch holds him where he stands (he still strikes what is in reach); no other shot does, nor through his shield", str(r7))

	# ---- ACTK8 ride him down
	_hold("wpn.blade.arming")
	_sides("riding", 2, "b")
	var r8 := []
	for mode: String in ["perk", "other side", "slow", "blown", "spear"]:
		yard.local_slot = 1 if mode == "other side" else 0
		acts._clock += 10.0
		var f := _man(2.0, {"archetype": "ash_spear"} if mode == "spear" else {})
		await _run_ticks(1)
		var hb := HorseBody.new()
		hb.visuals = false
		yard.add_child(hb)
		hb.set_physics_process(false)
		hb.global_position = hero.global_position
		hb.heading = 0.0
		hb.speed = 1.0 if mode == "slow" else 6.0
		hb.stamina = 5.0 if mode == "blown" else 100.0
		var hp0 := float(f["hp"])
		var took := acts.ride_down(hb)
		r8.append({"mode": mode, "took": took, "state": String(f["state"]), "hurt": hp0 - float(f["hp"]), "her_wind": hb.stamina, "her_speed": hb.speed, "why": String(acts.last.get("why", "")) if took else ""})
		hb.free()
	_gate("ACTK8", r8[0]["state"] == "staggered" and float(r8[0]["hurt"]) > 5.0 and is_equal_approx(float(r8[0]["her_wind"]), 82.0) and float(r8[0]["her_speed"]) < 3.5
		and not bool(r8[1]["took"]) and float(r8[1]["hurt"]) == 0.0 and r8[2]["why"] == "slow" and r8[3]["why"] == "blown" and r8[4]["why"] == "spear" and float(r8[4]["hurt"]) == 0.0
		and float(r8[4]["her_speed"]) < 1.5, "riding.act_ride_down: at a trot the man before her is down, for her wind and way; slow, blown or before a spear she does not", str(r8))

	# ---- ACTK10 thrown down
	_hold("wpn.unarmed.fists")
	_sides("unarmed", 4, "a")
	var r10 := []
	for mode: String in ["perk", "other side", "standing", "a wall"]:
		yard.local_slot = 1 if mode == "other side" else 0
		var f := _man(1.2)
		var wall: StaticBody3D = null
		if mode == "a wall":
			wall = StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(4.0, 3.0, 0.4)
			cs.shape = box
			wall.add_child(cs)
			yard.add_child(wall)
			wall.global_position = AT + Vector3(0.0, 1.5, 2.6)
		if mode != "standing":
			_reel(f, 0.4)
		await physics_frame
		await physics_frame
		var z0 := float((f["pos"] as Vector3).z)
		var got := acts.hand_act("unarmed")
		r10.append({"mode": mode, "got": got, "m": snappedf(float((f["pos"] as Vector3).z) - z0, 0.01), "reel": float(f["stagger_t"])})
		if wall != null:
			wall.free()
	_gate("ACTK10", bool(r10[0]["got"]) and absf(float(r10[0]["m"]) - SkFoeActs.FLING_BACK_M) < 0.02 and float(r10[0]["reel"]) >= SkFoeActs.FLING_REEL_S - 0.01
		and not bool(r10[1]["got"]) and float(r10[1]["m"]) == 0.0 and not bool(r10[2]["got"]) and float(r10[2]["m"]) == 0.0
		and bool(r10[3]["got"]) and float(r10[3]["m"]) > 0.3 and float(r10[3]["m"]) < 1.0,
		"unarmed.act_fling: a reeling man is thrown back and lies long; not one who stands, not by the other side, and through no wall", str(r10))

	# ---- ACTK11 the arm caught
	_sides("unarmed", 3, "a")
	var r11 := []
	for mode: String in ["perk", "other side", "a blade"]:
		_hold("wpn.blade.arming" if mode == "a blade" else "wpn.unarmed.fists")
		yard.local_slot = 1 if mode == "other side" else 0
		var f := _man(1.2)
		_reel(f, 1.2)
		yard.feel.slot = yard.local_slot
		for _twice in 2:                    # the valley tells of a parry twice (parry_triggered, enemy_attack_resolved)
			yard.feel.on_enemy_blow({"result": "parry", "attacker_id": String(f["id"])}, Vector3.ZERO, "metal")
		r11.append([mode, snappedf(float(f["stagger_t"]), 0.01)])
		yard.feel.spend_riposte()
	yard.feel.slot = 0
	_gate("ACTK11", r11 == [["perk", 2.2], ["other side", 1.2], ["a blade", 1.2]], "unarmed.parry_hold_s: whom his bare hands parry reels a second longer, once; not the other side's, nor with a blade", str(r11))

	# ---- ACTK9 beasts
	_hold("wpn.unarmed.fists")
	yard.local_slot = 0
	book.seed_slot(0, {"levels": {"unarmed": 50}, "choices": {"unarmed": {1: "a", 2: "a"}}})
	_clear()
	var w := {"id": "acts_wolf", "display_name": "Wolf", "kind": "wolf", "hostile": true, "alive": true, "present": true, "hp": 50.0, "max_hp": 50.0, "poise": 50.0,
		"max_poise": 50.0, "pos": AT + Vector3(0.0, 0.0, 1.2), "radius": 0.45, "height": 0.9, "head_y": 0.7, "state": "staggered", "stagger_t": 2.0}
	enc._wolves.append(w)
	enc._targets_by_id["acts_wolf"] = w
	var bit := acts.hand_act("unarmed")
	_gate("ACTK9", not bit and not w.has("blind_t") and float(w["stagger_t"]) == 2.0, "a beast is no man: neither the boot, the dirt nor the hand does anything to a wolf")
	enc._wolves.clear()

	yard.queue_free()
	await process_frame
	await process_frame
	print("SK acts keys: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
