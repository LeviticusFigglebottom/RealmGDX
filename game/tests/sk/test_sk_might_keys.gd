extends SceneTree
## Cloud SK part might: every effect key the blade, heavy and polearm trees use, proven at its consumer with a book
## that has the perk and with one that chose the other side of the same tier (the planted fault). No valley boot: a
## small host stands in for LivingValley (session, local_slot, fight_actor, fight_loadout) so the real consumer
## functions run as the game calls them. The live path from New Journey is test_sk_might.gd.
##   MIGHTK1  <family>.damage_mult: ValleyCombatEncounters.apply_player_melee_hit, the blow's damage x the key
##   MIGHTK2  <family>.stagger_add_s: a poise-breaking blow staggers the foe longer
##   MIGHTK3  <family>.shove_m: a landed blow drives the foe back by the key's metres
##   MIGHTK4  <family>.riposte_through_guard: a riposte goes past a raised guard
##   MIGHTK5  <family>.kill_stamina: a killing blow gives the hero stamina back
##   MIGHTK6  <family>.guard_break: a heavy attack breaks a raised guard
##   MIGHTK7  <family>.riposte_window_add_s: CombatFeelHooks, a parry's riposte window is longer
##   MIGHTK8  <family>.band_damage_mult (scope band): ValleyWarBand.band_drill_mult for the member's weapon family
##   MIGHTK9  polearm.close_add: DungeonFight.point_blank_mult eases the point-blank penalty
##   MIGHTK10 the felt keys (stamina, poise, pierce, reach) of every might perk fold into the bridge's weapon_felt
##   MIGHTK11 the generic consumer: the family comes from the weapon in hand (a blade perk does nothing with an axe)
##   MIGHTK12 sources: a won spar and a parry with the weapon in hand teach its skill (sk_hooks_might), bounded a day
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_might_keys.gd

var checks := 0
var fails := 0


class FakeProg:
	extends RefCounted
	var weapon_skills: WeaponSkills = null


class FakeSession:
	extends RefCounted
	var game_session: GameSession = null
	var progression: FakeProg = null
	var chronicle: Object = null


class FakeHost:
	extends Node
	var session: FakeSession = null
	var local_slot := 0
	var weapon_loadout: WeaponLoadoutController = null
	var actor: RigActor = null
	var combat_encounters: Node = null
	var _hitstop_t := 0.0

	func fight_actor(_slot: int) -> RigActor:
		return actor

	func fight_loadout(_slot: int) -> WeaponLoadoutController:
		return weapon_loadout

	func fight_archetype(_s: int) -> String:
		return String(weapon_loadout.get_active_loadout().get("archetype", "arming_sword"))


class FakeEnc:
	extends Node
	signal spar_completed(info: Dictionary)
	signal parry_triggered(info: Dictionary)


func _initialize() -> void:
	_run()
	print("SK might keys: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


var host: FakeHost = null
var book: SkillBook = null
var enc: ValleyCombatEncounters = null
var _n := 0


## A fresh slot with `skill` at the level that opens `tier`, side `side` chosen there.
func _slot_with(sl: int, skill: String, tier: int, side: String) -> void:
	book.unregister_slot(sl)
	book.register_slot(sl)
	book.seed_slot(sl, {"levels": {skill: tier * book.tier_step()}})
	var r := book.choose(sl, skill, tier, side)
	if not bool(r.get("ok", false)):
		push_error("choose %s %d %s: %s" % [skill, tier, side, str(r)])


## A foe in front of the hero (a fighter record the encounters own), fresh each call.
func _foe(extra: Dictionary = {}) -> Dictionary:
	_n += 1
	var id := "might_foe_%d" % _n
	var f := {"id": id, "display_name": "Foe", "kind": "wolf", "hostile": true, "alive": true, "present": true,
		"hp": 500.0, "max_hp": 500.0, "poise": 500.0, "max_poise": 500.0, "armor_dr": 0.0, "blocking": false,
		"pos": Vector3(0.0, 0.0, -1.2), "radius": 0.45, "height": 1.4, "head_y": 1.2, "state": "idle", "stagger_t": 0.0,
		"loot_dropped": true, "hits_taken": 0, "aggro": false}
	f.merge(extra, true)
	enc._wolves.append(f)
	enc._targets_by_id[id] = f
	return f


func _hit(sl: int, f: Dictionary, mv_extra: Dictionary = {}) -> Dictionary:
	var mv := {"archetype": "arming_sword", "base_damage": 20.0, "dmg_mult": 1.0, "armor_pierce": 0.1, "poise_damage": 1.0,
		"target_id": String(f["id"]), "reach_total_m": 3.0, "arc_deg": 120.0}
	mv.merge(mv_extra, true)
	return enc.apply_player_melee_hit(Vector3(0.0, 1.1, 0.0), Vector3(0.0, 0.0, -1.0), mv, Vector3.ZERO, sl)


func _equip(weapon_id: String) -> void:
	host.weapon_loadout.equip_slot(1, weapon_id)
	host.weapon_loadout.select_slot(1)


func _run() -> void:
	var ws := WeaponSkills.new()
	ws.load_data()
	var prog := FakeProg.new()
	prog.weapon_skills = ws
	var sess := FakeSession.new()
	sess.game_session = GameSession.new(7)
	sess.progression = prog
	host = FakeHost.new()
	host.session = sess
	host.weapon_loadout = WeaponLoadoutController.new(0)
	host.actor = RigActor.new()
	host.actor.vitals = Vitals.new()
	enc = ValleyCombatEncounters.new()
	host.add_child(enc)
	host.combat_encounters = enc
	book = SkillBook.of(sess)

	# ---- MIGHTK1 damage_mult (blade_1b) vs blade_1a; heavy_3b vs heavy_3a; polearm_5b vs polearm_5a
	var k1 := true
	var k1d := ""
	for row: Array in [["blade", 1, "wpn.blade.arming"], ["heavy", 3, "wpn.heavy.axe"], ["polearm", 5, "wpn.polearm.spear"]]:
		_equip(String(row[2]))
		_slot_with(0, String(row[0]), int(row[1]), "b")
		_slot_with(1, String(row[0]), int(row[1]), "a")
		var want := book.fx(0, String(row[0]) + ".damage_mult")
		var hb := _hit(0, _foe())
		var ha := _hit(1, _foe())
		var ok := want > 1.05 and is_equal_approx(float(hb["raw_damage"]), snappedf(20.0 * want, 0.1)) and is_equal_approx(float(ha["raw_damage"]), 20.0) \
			and is_equal_approx(float((hb["sk"] as Dictionary)["damage_mult"]), want)
		k1 = k1 and ok
		k1d += "%s: perk %.1f other side %.1f (x%.2f); " % [row[0], float(hb["raw_damage"]), float(ha["raw_damage"]), want]
	_gate("MIGHTK1", k1, "<family>.damage_mult multiplies the hero's blow; the other side of the tier does not", k1d)

	# ---- MIGHTK2 stagger_add_s (heavy_1b) vs heavy_1a: a poise-breaking blow
	_equip("wpn.heavy.axe")
	_slot_with(0, "heavy", 1, "b")
	_slot_with(1, "heavy", 1, "a")
	var fb := _foe({"poise": 5.0})
	var fa := _foe({"poise": 5.0})
	var sb := _hit(0, fb)
	var sa := _hit(1, fa)
	_gate("MIGHTK2", bool(sb["staggered"]) and bool(sa["staggered"]) and absf(float(fb["stagger_t"]) - float(fa["stagger_t"]) - 0.35) < 0.001,
		"heavy.stagger_add_s: the foe reels 0.35 s longer; the other side leaves the stagger as the rule has it",
		"stagger %.2f vs %.2f" % [float(fb["stagger_t"]), float(fa["stagger_t"])])

	# ---- MIGHTK3 shove_m (polearm_1b) vs polearm_1a
	_equip("wpn.polearm.spear")
	_slot_with(0, "polearm", 1, "b")
	_slot_with(1, "polearm", 1, "a")
	var pb := _foe()
	var pa := _foe()
	var z0 := float((pb["pos"] as Vector3).z)
	_hit(0, pb)
	_hit(1, pa)
	var moved_b := z0 - float((pb["pos"] as Vector3).z)
	var moved_a := z0 - float((pa["pos"] as Vector3).z)
	_gate("MIGHTK3", absf(moved_b - 0.45) < 0.01 and absf(moved_a) < 0.001, "polearm.shove_m: a landed blow drives the foe 0.45 m back; the other side does not",
		"moved %.3f vs %.3f" % [moved_b, moved_a])

	# ---- MIGHTK4 riposte_through_guard (blade_4a) vs blade_4b: a riposte on a raised guard
	_equip("wpn.blade.arming")
	_slot_with(0, "blade", 4, "a")
	_slot_with(1, "blade", 4, "b")
	var gb := _hit(0, _foe({"blocking": true}), {"riposte": true})
	var ga := _hit(1, _foe({"blocking": true}), {"riposte": true})
	var gn := _hit(0, _foe({"blocking": true}))
	_gate("MIGHTK4", not bool(gb["blocked"]) and bool(ga["blocked"]) and bool(gn["blocked"]),
		"blade.riposte_through_guard: a riposte goes past the shield; the other side (and a blow that is no riposte) is blocked",
		"perk riposte blocked=%s other side=%s perk plain=%s" % [str(gb["blocked"]), str(ga["blocked"]), str(gn["blocked"])])

	# ---- MIGHTK5 kill_stamina (blade_4b) vs blade_4a
	host.actor.vitals.stamina = 10.0
	var kb := _hit(1, _foe({"hp": 1.0}))                      # slot 1 holds blade_4b
	var st_b := host.actor.vitals.stamina
	host.actor.vitals.stamina = 10.0
	var ka := _hit(0, _foe({"hp": 1.0}))                      # slot 0 holds blade_4a
	var st_a := host.actor.vitals.stamina
	_gate("MIGHTK5", bool(kb["defeated"]) and bool(ka["defeated"]) and is_equal_approx(st_b, 25.0) and is_equal_approx(st_a, 10.0),
		"blade.kill_stamina: a kill gives back 15 stamina; the other side gives none", "stamina after kill %.1f vs %.1f" % [st_b, st_a])

	# ---- MIGHTK6 guard_break (blade_6b) vs blade_6a: a heavy attack on a raised guard
	_slot_with(0, "blade", 6, "b")
	_slot_with(1, "blade", 6, "a")
	var hb6 := _hit(0, _foe({"blocking": true}), {"heavy": true})
	var ha6 := _hit(1, _foe({"blocking": true}), {"heavy": true})
	var lb6 := _hit(0, _foe({"blocking": true}))
	_gate("MIGHTK6", bool(hb6["guard_broken"]) and not bool(ha6["guard_broken"]) and bool(ha6["blocked"]) and not bool(lb6["guard_broken"]),
		"blade.guard_break: a heavy attack breaks the guard; the other side (and a light blow) is blocked",
		"perk heavy %s other %s perk light %s" % [str(hb6["guard_broken"]), str(ha6["guard_broken"]), str(lb6["guard_broken"])])

	# ---- MIGHTK7 riposte_window_add_s (blade_2b) vs blade_2a, CombatFeelHooks on a parry
	_slot_with(0, "blade", 2, "b")
	_slot_with(1, "blade", 2, "a")
	var feel_b := CombatFeelHooks.new().bind(host, 0)
	var feel_a := CombatFeelHooks.new().bind(host, 1)
	feel_b.on_enemy_blow({"result": "parry", "attacker_id": "x"}, Vector3.ZERO, "metal")
	feel_a.on_enemy_blow({"result": "parry", "attacker_id": "x"}, Vector3.ZERO, "metal")
	var base_w := float(CombatImpactFeel.riposte_rule().get("riposte_window_s", 1.25))
	feel_b.clock += base_w + 0.2
	feel_a.clock += base_w + 0.2
	_gate("MIGHTK7", is_equal_approx(feel_b.last_riposte_window_s, base_w + 0.4) and is_equal_approx(feel_a.last_riposte_window_s, base_w)
		and feel_b.riposte_window_open() and not feel_a.riposte_window_open(),
		"blade.riposte_window_add_s: the parry's window is 0.4 s longer (still open 0.2 s past the rule); the other side is not",
		"window %.2f vs %.2f" % [feel_b.last_riposte_window_s, feel_a.last_riposte_window_s])

	# ---- MIGHTK8 band_damage_mult (scope band) for each family vs the other side
	var k8 := true
	var k8d := ""
	for row8: Array in [["blade", 5, "blade"], ["heavy", 5, "blunt"], ["polearm", 4, "polearm"]]:
		_slot_with(0, String(row8[0]), int(row8[1]), "b")
		_slot_with(1, String(row8[0]), int(row8[1]), "a")
		var mb := ValleyWarBand.band_drill_mult(host, 0, String(row8[2]))
		var ma := ValleyWarBand.band_drill_mult(host, 1, String(row8[2]))
		var mo := ValleyWarBand.band_drill_mult(host, 0, "short")
		k8 = k8 and is_equal_approx(mb, 1.15) and is_equal_approx(ma, 1.0) and is_equal_approx(mo, 1.0)
		k8d += "%s(%s) %.2f vs %.2f, a dagger man %.2f; " % [row8[0], row8[2], mb, ma, mo]
	_gate("MIGHTK8", k8, "<family>.band_damage_mult: the drilled family's band members hit 15% harder; the other side and other weapons do not", k8d)

	# ---- MIGHTK9 polearm.close_add (polearm_2b) vs polearm_2a
	_equip("wpn.polearm.spear")
	_slot_with(0, "polearm", 2, "b")
	_slot_with(1, "polearm", 2, "a")
	var cb := DungeonFight.point_blank_mult(host, 0, 0.5)
	var ca := DungeonFight.point_blank_mult(host, 1, 0.5)
	_gate("MIGHTK9", is_equal_approx(cb, 0.8) and is_equal_approx(ca, 0.5), "polearm.close_add: point-blank blows take 0.8 instead of 0.5; the other side keeps half",
		"%.2f vs %.2f" % [cb, ca])

	# ---- MIGHTK10 felt keys through the bridge
	var k10 := true
	var k10d := ""
	var felt_keys := {"stamina_mult": 1.0, "poise_mult": 1.0, "pierce_add": 0.0, "reach_add_m": 0.0}
	for fam: String in ["blade", "heavy", "polearm"]:
		for t in range(1, 11):
			for side: String in ["a", "b"]:
				var pid := String(book.pair(fam, t)[0 if side == "a" else 1])
				var effs: Array = (book.perks[pid] as Dictionary).get("effects", [])
				for e_v: Variant in effs:
					var key := String((e_v as Dictionary)["key"]).trim_prefix(fam + ".")
					if not felt_keys.has(key):
						continue
					_slot_with(0, fam, t, side)
					_slot_with(1, fam, t, "b" if side == "a" else "a")
					var base := {"family": fam, "stamina_mult": 1.0, "poise_mult": 1.0, "pierce_add": 0.0, "reach_add_m": 0.0, "draw_mult": 1.0}
					var fb2 := ValleySkillBookLife.weapon_felt(book, 0, base)
					var fa2 := ValleySkillBookLife.weapon_felt(book, 1, base)
					var other: Array = (book.perks[String(book.pair(fam, t)[1 if side == "a" else 0])] as Dictionary).get("effects", [])
					var other_has := false
					for o_v: Variant in other:
						other_has = other_has or String((o_v as Dictionary)["key"]) == fam + "." + key
					var ok10 := not is_equal_approx(float(fb2[key]), float(felt_keys[key])) and (other_has or is_equal_approx(float(fa2[key]), float(felt_keys[key])))
					if not ok10:
						k10d += "%s %s: %s vs %s; " % [pid, key, str(fb2[key]), str(fa2[key])]
					k10 = k10 and ok10
	_gate("MIGHTK10", k10, "every felt key a might perk carries moves the bridge's felt number; the other side leaves it", k10d)

	# ---- MIGHTK11 the family in hand decides
	_slot_with(0, "blade", 1, "b")
	_equip("wpn.heavy.axe")
	var h_axe := _hit(0, _foe())
	_equip("wpn.blade.arming")
	var h_sw := _hit(0, _foe())
	_gate("MIGHTK11", SkWeaponFx.family_in_hand(host, 0) == "blade" and is_equal_approx(float(h_axe["raw_damage"]), 20.0) and float(h_sw["raw_damage"]) > 22.0,
		"a blade perk acts with a sword in hand and not with an axe (the consumer reads the family in hand)",
		"axe %.1f sword %.1f" % [float(h_axe["raw_damage"]), float(h_sw["raw_damage"])])

	# ---- MIGHTK12 sources through sk_hooks_might
	book.unregister_slot(0)
	book.register_slot(0)
	var fenc := FakeEnc.new()
	host.combat_encounters = fenc
	host.add_child(fenc)
	var hk: Object = load("res://scenes/valley/sk/hooks/sk_hooks_might.gd").new()
	hk.call(&"bind", host, book, 0)
	_equip("wpn.polearm.spear")
	var x0 := book.xp(0, "polearm")
	fenc.spar_completed.emit({"result": "player_victory"})
	var x1 := book.xp(0, "polearm")
	fenc.spar_completed.emit({"result": "duelist_victory"})
	var x2 := book.xp(0, "polearm")
	for _i in 5:
		fenc.spar_completed.emit({"result": "player_victory"})
	var x3 := book.xp(0, "polearm")
	_equip("wpn.blade.arming")
	var b0 := book.xp(0, "blade")
	fenc.parry_triggered.emit({"result": "parry", "target_slot": 0})
	var b1 := book.xp(0, "blade")
	fenc.parry_triggered.emit({"result": "parry", "target_slot": 3})
	var b2 := book.xp(0, "blade")
	for _i in 40:
		fenc.parry_triggered.emit({"result": "parry", "target_slot": 0})
	var b3 := book.xp(0, "blade")
	var per_parry := b1 - b0
	var per_spar := x1 - x0
	_gate("MIGHTK12", per_spar > 0.0 and is_equal_approx(x2, x1) and is_equal_approx(x3 - x2, per_spar * 2.0) and per_parry > 0.0
		and is_equal_approx(b2, b1) and absf((b3 - b2) - per_parry * 24.0) < 0.01,
		"a won spar and a parry teach the weapon in hand; a lost spar and another slot's parry teach nothing; 3 spars and 25 parries a day",
		"spar +%.2f (lost +%.2f, 7 wins +%.2f) parry +%.2f (other slot +%.2f, 41 parries +%.2f)" % [per_spar, x2 - x1, x3 - x0, per_parry, b2 - b1, b3 - b0])
	hk.call(&"unbind")

	host.actor.free()
	host.weapon_loadout = null
	host.free()
