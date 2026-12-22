extends SceneTree
## Lane b-combat-sys: the combat systems logic (game/combat/systems, data/combat/combat_systems.json), headless and
## deterministic: parry inside vs outside the window, poise and stagger thresholds, stamina gating, combo data and
## rhythm, telegraph timing, AI answers to block and dodge, per-slot isolation and a replay digest.
## Run: godot --headless --path game --script res://combat/systems/tests/test_combat_sys.gd   (exit = failed checks)

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	_data()
	_parry()
	_poise()
	_stamina()
	_combo()
	_telegraph()
	_reactions()
	_slots_and_replay()
	_monster_ai()
	print("COMBAT SYS: %d checks, %d failed" % [checks, fails])
	quit(fails)


## A fight with the player in slot 0 holding an arming sword and one bandit skirmisher.
func _sys(p_seed := 7) -> CombatSys:
	var s := CombatSys.new(p_seed)
	s.add_player(0, "arming_sword")
	s.add_enemy("bandit_a", "bandit_skirmisher")
	return s


## Forces every reaction rule's chance (exact-behaviour checks); _restore() reloads the file.
func _force_chance(p: float) -> void:
	CombatSysData.reload()
	for r_v: Variant in CombatSysData.reaction_rules():
		(r_v as Dictionary)["chance"] = p


func _restore() -> void:
	CombatSysData.reload()
	CombatData._cache.erase("combat/combat_systems.json")


# ------------------------------------------------------------------ data

func _data() -> void:
	print("data")
	var errs := CombatSysData.validate()
	check(errs.is_empty(), "combat_systems.json validates (%s)" % ["; ".join(errs) if not errs.is_empty() else "0 problems"])
	check(CombatSysData.tick_hz() == 60, "60 ticks a second (profiles.json frames)")
	# Combo chains agree with the live loadout's steps (direction, kind and multipliers).
	var drift: Array[String] = []
	var n_steps := 0
	for arch: String in CombatSysData.combo_archetypes():
		var spec := WeaponLoadoutController._archetype_spec(arch)
		var live: Array = spec.get("combo_steps", [])
		var mine := CombatSysData.combo(arch)
		if live.size() != mine.size():
			drift.append("%s: %d vs %d steps" % [arch, mine.size(), live.size()])
			continue
		for i in mine.size():
			n_steps += 1
			var a: Dictionary = mine[i]
			var b: Dictionary = live[i]
			if String(a["dir"]) != String(b["direction"]) or String(a["kind"]) != String(b["kind"]) \
					or not is_equal_approx(float(a["dmg_mult"]), float(b["dmg_mult"])) or not is_equal_approx(float(a["stamina_mult"]), float(b["stamina_mult"])) \
					or not is_equal_approx(float(a["poise_mult"]), float(b["poise_mult"])):
				drift.append("%s step %d" % [arch, i])
	check(drift.is_empty() and n_steps >= 30, "combo chains match WeaponLoadoutController (%d archetypes, %d steps) %s" % [CombatSysData.combo_archetypes().size(), n_steps, drift])
	check(CombatSysData.combo("recurve_bow").is_empty() and CombatSysData.combo_archetypes().size() == 11, "every melee/staff archetype has a chain; the bow has none")
	# Telegraph rows equal data/ai/combat_enemies.json seconds x 60, rounded up, with the floor.
	var ce := AiData.load_doc("combat_enemies")
	var bad: Array[String] = []
	var n_rows := 0
	for e_v: Variant in (ce.get("enemies", []) as Array):
		var e: Dictionary = e_v
		var rows: Variant = e.get("attacks", [])
		if rows is String:
			rows = (ce.get("shared_attacks", {}) as Dictionary).get(String(rows), [])
		for a_v: Variant in (rows as Array):
			var a: Dictionary = a_v
			n_rows += 1
			var t := CombatSysData.telegraph(String(e["id"]), String(a["id"]))
			var want_w := maxi(CombatSysData.sec_to_ticks(float(a["windup_s"])), 24)
			if not bool(t["known"]) or int(t["windup_f"]) != want_w or int(t["active_f"]) != CombatSysData.sec_to_ticks(float(a["active_s"])) \
					or int(t["recover_f"]) != CombatSysData.sec_to_ticks(float(a["recover_s"])):
				bad.append("%s.%s" % [e["id"], a["id"]])
	check(bad.is_empty() and n_rows >= 11, "valley telegraphs = combat_enemies.json x 60 (%d rows) %s" % [n_rows, bad])
	var under: Array[String] = []
	for kind: String in CombatSysData.enemy_kinds():
		for aid_v: Variant in CombatSysData.enemy_attacks(kind).keys():
			if int(CombatSysData.telegraph(kind, String(aid_v))["windup_f"]) < 24:
				under.append("%s.%s" % [kind, aid_v])
	check(under.is_empty() and CombatSysData.enemy_kinds().size() >= 10, "no wind-up under the 0.40 s floor (%d enemy kinds)" % CombatSysData.enemy_kinds().size())
	check(CombatSysData.has_enemy("skeleton") and CombatSysData.has_enemy("giant_spider") and CombatSysData.has_enemy("goblin_tribe"), "the barrow's three species have telegraphs")
	var unk := CombatSysData.telegraph("bandit_skirmisher", "no_such_attack")
	check(not bool(unk["known"]) and int(unk["windup_f"]) == 24, "an unknown attack still telegraphs for the floor (24 ticks)")
	# The validator catches broken data.
	CombatSysData.reload()
	var d := CombatSysData.doc()
	var steps: Array = ((d["combos"] as Dictionary)["archetypes"] as Dictionary)["arming_sword"]["steps"]
	var saved: Dictionary = (steps[1] as Dictionary).duplicate()
	(steps[1] as Dictionary)["id"] = String((steps[0] as Dictionary)["id"])
	(steps[1] as Dictionary)["stamina_mult"] = 0.0
	var tl: Dictionary = (((d["telegraphs"] as Dictionary)["enemies"] as Dictionary)["bandit_cleaver"] as Dictionary)["attacks"]["sweep"]
	var saved_w := int(tl["windup_f"])
	tl["windup_f"] = 12
	var errs2 := CombatSysData.validate()
	var joined := "\n".join(errs2)
	check(joined.contains("repeats step id") and joined.contains("stamina_mult must be > 0") and joined.contains("below the floor"), "validate() flags a repeated step id, a zero multiplier and a wind-up under the floor (%d problems)" % errs2.size())
	steps[1] = saved
	tl["windup_f"] = saved_w
	_restore()


# ------------------------------------------------------------------ parry

func _parry() -> void:
	print("parry windows")
	var win := CombatSysData.parry_ticks("arming_sword", &"guard")
	check(win == 10, "arming sword, Guard stance: 10-tick window (profiles.json parry_f 10), got %d" % win)
	check(CombatSysData.parry_ticks("arming_sword", &"press") == 4 and CombatSysData.parry_ticks("bastard_longsword", &"guard") == 12, "Press stance x0.44 = 4 ticks; longsword parry_mult 2.0 x heavy 6 = 12")
	check(CombatSysData.parry_ticks("recurve_bow") == 0, "a bow cannot parry")
	# Inside: the last tick of the window.
	var s := _sys()
	s.step(30)
	s.set_guard(0, true)
	s.step(win - 1)
	check(s.parry_open(0) and s.parry_ticks_left(0) == 1, "window open on its last tick")
	var r := s.resolve_strike("bandit_a", "p0", {"attack_id": "light_slash", "poise": 12.0})
	check(r["result"] == "parry" and not bool(r["perfect"]), "a blow on tick %d of the window is parried (not perfect)" % (win - 1))
	check(s.events_of("parry_success").size() == 1 and s.player(0).riposte_until == s.tick + 36, "parry_success fires; riposte open 36 ticks")
	check(s.fighter("bandit_a").staggered(s.tick) and String(s.events_of("stagger_started")[0]["cause"]) == "parried", "the attacker staggers (cause parried)")
	check(is_equal_approx(s.fighter("bandit_a").poise, 25.0), "a plain parry takes half the attacker's poise (50 -> 25)")
	# Riposte: the next attack carries the bonus.
	s.set_guard(0, false)
	var atk := s.attack(0)
	check(bool(atk["ok"]) and bool(atk["riposte"]) and is_equal_approx(float(atk["dmg_mult"]), 1.5), "the riposte swing deals x1.5")
	# Outside: one tick later the same blow is only blocked.
	var s2 := _sys()
	s2.step(30)
	s2.set_guard(0, true)
	s2.step(win)
	check(not s2.parry_open(0), "window closed after %d ticks" % win)
	var r2 := s2.resolve_strike("bandit_a", "p0", {"attack_id": "light_slash"})
	check(r2["result"] == "blocked" and s2.events_of("parry_success").is_empty() and s2.events_of("guard_hit").size() == 1, "a blow on tick %d is blocked, not parried" % win)
	check(is_equal_approx(s2.player(0).stamina, 100.0 - 16.0), "the block cost 16 stamina (profiles.json block.stamina)")
	# Perfect: inside the first 3 ticks the attacker's poise breaks.
	var s3 := _sys()
	s3.step(30)
	s3.set_guard(0, true)
	s3.step(2)
	var r3 := s3.resolve_strike("bandit_a", "p0", {"attack_id": "light_slash"})
	check(r3["result"] == "parry" and bool(r3["perfect"]) and s3.events_of("poise_broken").size() == 1, "tick 2: a perfect parry breaks the attacker's poise")
	# No mashing: a guard raised again within 18 ticks of dropping opens no window.
	var s4 := _sys()
	s4.step(30)
	s4.set_guard(0, true)
	s4.step(20)
	s4.set_guard(0, false)
	s4.step(10)
	s4.set_guard(0, true)
	check(not s4.parry_open(0) and s4.resolve_strike("bandit_a", "p0", {})["result"] == "blocked", "re-raised after 10 ticks: no window, the blow is blocked")
	s4.set_guard(0, false)
	s4.step(18)
	s4.set_guard(0, true)
	check(s4.parry_open(0), "re-raised after 18 ticks: the window opens again")
	# Unparryable and guard-break blows.
	var s5 := _sys()
	s5.step(30)
	s5.set_guard(0, true)
	check(s5.resolve_strike("bandit_a", "p0", {"parryable": false})["result"] == "blocked", "an unparryable blow in the window is blocked")
	var s6 := _sys()
	s6.step(30)
	s6.set_guard(0, true)
	var r6 := s6.resolve_strike("bandit_a", "p0", {"guard_break": true})
	check(r6["result"] == "guard_broken" and s6.player(0).staggered(s6.tick) and s6.player(0).stagger_until == s6.tick + 54, "a guard-break blow breaks the guard and staggers 54 ticks")
	var s7 := _sys()
	s7.step(30)
	s7.set_guard(0, true)
	check(s7.resolve_strike("bandit_a", "p0", {"blockable": false, "parryable": false})["result"] == "hit", "an unblockable blow passes the guard")
	# Dodge i-frames.
	var s8 := _sys()
	s8.step(30)
	var dg := s8.dodge(0)
	s8.step(17)
	check(bool(dg["ok"]) and int(dg["iframes_f"]) == 18 and s8.resolve_strike("bandit_a", "p0", {})["result"] == "dodged", "tick 17 of an 18-tick roll: dodged")
	s8.step(1)
	check(s8.resolve_strike("bandit_a", "p0", {})["result"] == "hit" and s8.events_of("dodge_success").size() == 1, "tick 18: the roll's i-frames are over, hit")


# ------------------------------------------------------------------ poise and stagger

func _poise() -> void:
	print("poise and stagger")
	var s := _sys()
	var e := s.fighter("bandit_a")
	check(is_equal_approx(e.max_poise, 50.0) and is_equal_approx(s.player(0).max_poise, 58.0), "poise: skirmisher 50, player 58 (= Vitals 30 + 0.4 x 70)")
	check(s.apply_poise("bandit_a", 30.0) == &"" and is_equal_approx(e.poise, 20.0), "30 (= 60 %% exactly) is absorbed: 50 -> 20")
	check(s.apply_poise("bandit_a", 19.0) == &"" and not e.staggered(s.tick), "19 more: 1 left, still standing")
	check(s.apply_poise("bandit_a", 1.0) == &"stagger" and e.staggered(s.tick) and is_equal_approx(e.poise, 25.0), "the last point breaks poise: stagger, poise reset to 50 %%")
	check(s.events_of("poise_broken").size() == 1 and int(s.events_of("stagger_started")[0]["ticks"]) == 36, "poise_broken + stagger_started (36 ticks)")
	s.step(35)
	check(e.staggered(s.tick) and s.events_of("stagger_ended").is_empty(), "still staggered on tick 35")
	s.step(1)
	check(not e.staggered(s.tick) and s.events_of("stagger_ended").size() == 1, "stagger_ended on tick 36")
	var s2 := _sys()
	check(s2.apply_poise("bandit_a", 30.01) == &"knockdown" and s2.fighter("bandit_a").stagger_until == s2.tick + 84, "one blow over 60 %% of max poise knocks down for 84 ticks")
	# Regen: nothing for 90 ticks after a hit, then 0.5 a tick.
	var s3 := _sys()
	s3.apply_poise("bandit_a", 20.0)
	s3.step(89)
	check(is_equal_approx(s3.fighter("bandit_a").poise, 30.0), "no poise regen for 89 ticks")
	s3.step(11)
	check(is_equal_approx(s3.fighter("bandit_a").poise, 35.5), "then 0.5 a tick (30 -> 35.5 after 11)")
	# Hyper-armour: the cleaver takes half poise in its active frames.
	var s4 := _sys()
	s4.add_enemy("cleaver", "bandit_cleaver")
	s4.fighter("cleaver").phase = CombatSysFighter.Phase.ACTIVE
	s4.apply_poise("cleaver", 40.0)
	check(is_equal_approx(s4.fighter("cleaver").poise, 60.0), "the cleaver's hyper-armour halves poise damage while it swings (80 -> 60)")
	# A heavy landed blow flinches even when poise holds.
	var s5 := _sys()
	var rh := s5.resolve_strike("bandit_a", "p0", {"heavy": true, "poise": 10.0})
	check(rh["result"] == "hit" and s5.player(0).staggered(s5.tick) and s5.player(0).stagger_until == s5.tick + 17, "a heavy blow flinches the player 17 ticks")
	# A staggered fighter cannot act.
	check(not bool(s5.attack(0)["ok"]) and not bool(s5.dodge(0)["ok"]), "no attack or dodge while staggered")


static func _profiles() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DataRoot.path("combat/profiles.json"))) as Dictionary


# ------------------------------------------------------------------ stamina

func _stamina() -> void:
	print("stamina")
	var s := _sys()
	var p := s.player(0)
	# Costs are profiles.json data (tuned by the combat-feel rounds; sword light 14 -> 17 on 2026-12-17): read, not pinned.
	var c_light := CombatSysData.attack_cost("arming_sword", false)
	var c_axe := CombatSysData.attack_cost("great_dane_axe", true)
	var prof_sword: Dictionary = (CombatProfiles.resolve("arming_sword", "tp").get("stamina", {}) as Dictionary)
	var prof_axe: Dictionary = (CombatProfiles.resolve("great_dane_axe", "tp").get("stamina", {}) as Dictionary)
	check(prof_sword.has("light") and is_equal_approx(c_light, float(prof_sword["light"])) and prof_axe.has("heavy") and is_equal_approx(c_axe, float(prof_axe["heavy"])) and c_axe > c_light,
		"costs from profiles.json: sword light %.0f, great axe heavy %.0f" % [c_light, c_axe])
	p.stamina = c_light * 0.5
	check(bool(s.attack(0)["ok"]), "%.1f stamina = half of %.0f: the light attack is allowed (gate share 0.5)" % [c_light * 0.5, c_light])
	var s2 := _sys()
	s2.player(0).stamina = c_light * 0.5 - 0.1
	var r := s2.attack(0)
	check(not bool(r["ok"]) and r["reason"] == "stamina" and s2.events_of("stamina_gated").size() == 1, "just under half: refused, stamina_gated fires")
	# Spending to 0 winds the fighter for 72 ticks.
	var s3 := _sys()
	s3.player(0).stamina = 10.0
	s3.attack(0)
	check(s3.player(0).winded(s3.tick) and s3.events_of("winded").size() == 1, "an attack that spends the last point winds the player")
	var s4 := _sys()
	s4.player(0).stamina = 5.0
	s4.attack(0) # refused
	s4.player(0).stamina = 1.0
	s4.player(0).winded_until = s4.tick + 72
	s4.step(71)
	check(not bool(s4.dodge(0)["ok"]), "no dodge while winded (tick 71 of 72)")
	# Regen: 36 ticks after spending, 0.4 a tick, half behind a raised guard.
	var s5 := _sys()
	s5.attack(0)
	var after := s5.player(0).stamina
	s5.step(35)
	check(is_equal_approx(s5.player(0).stamina, after), "no regen for 35 ticks after spending")
	s5.step(11)
	check(is_equal_approx(s5.player(0).stamina, after + 4.4), "then 0.4 a tick (11 ticks: +4.4)")
	s5.set_guard(0, true)
	var g0 := s5.player(0).stamina
	s5.step(10)
	check(is_equal_approx(s5.player(0).stamina, g0 + 2.0), "half as fast with the guard up")
	# A guard without the stamina for the blow breaks.
	var s6 := _sys()
	s6.step(30)
	s6.set_guard(0, true)
	s6.step(20)
	s6.player(0).stamina = 15.0
	check(s6.resolve_strike("bandit_a", "p0", {})["result"] == "guard_broken", "15 stamina under a 16-cost block: guard broken")
	var s7 := _sys()
	s7.step(30)
	s7.set_guard(0, true)
	s7.step(20)
	s7.player(0).stamina = 40.0
	var hv := s7.resolve_strike("bandit_a", "p0", {"heavy": true})
	check(hv["result"] == "blocked" and is_equal_approx(float(hv["stamina_cost"]), 16.0 * 1.8), "a heavy blow costs x1.8 to block (28.8)")
	# Dodge: 18 stamina and a cooldown.
	var s8 := _sys()
	check(bool(s8.dodge(0)["ok"]) and is_equal_approx(s8.player(0).stamina, 82.0), "a roll costs 18 (profiles.json shared.tp.dodge_stamina)")
	s8.step(20)
	check(s8.dodge(0)["reason"] == "cooldown", "no second roll before i-frames + 15 ticks")
	s8.step(13)
	check(bool(s8.dodge(0)["ok"]), "the second roll after 33 ticks")


# ------------------------------------------------------------------ combos and rhythm

func _combo() -> void:
	print("combo chains and rhythm")
	# Timings, costs and the window are data (profiles.json + combat_systems.json rhythm), retuned by the combat-feel
	# rounds (2026-12-17: sword r 20 -> 22, chain from 8 -> 12, light 14 -> 17): the test reads them, the rules stay.
	var tl := CombatSysData.attack_timing("arming_sword", false)
	var th := CombatSysData.attack_timing("arming_sword", true)
	var W := int(tl["w"])
	var A := int(tl["a"])
	var R := int(tl["r"])
	var CF := CombatSysData.chain_from("arming_sword")
	var C := CombatSysData.attack_cost("arming_sword", false)
	var CH := CombatSysData.attack_cost("arming_sword", true)
	var BEAT := CombatSysData.ticks("rhythm", "on_beat_f", 8)
	var BUF := CombatSysData.ticks("rhythm", "buffer_f", 10)
	var GRACE := CombatSysData.ticks("rhythm", "grace_f", 12)
	var BEAT_MULT := CombatSysData.num("rhythm", "on_beat_stamina_mult", 0.8)
	var steps: Array = ((CombatSysData.section("combos").get("archetypes", {}) as Dictionary).get("arming_sword", {}) as Dictionary).get("steps", [])
	check(steps.size() == 3 and CF < R and BEAT < R - CF + GRACE and BUF < W + A + CF - 5,
		"the sword's chain: 3 steps, w%d a%d r%d, window from %d into the recover to %d after it" % [W, A, R, CF, GRACE])
	var FIN_MULT := float((steps[2] as Dictionary).get("stamina_mult", 1.0)) if steps.size() == 3 else 1.0
	var s := _sys()
	var a0 := s.attack(0)
	check(bool(a0["ok"]) and int(a0["step_index"]) == 0 and String(a0["step_id"]) == "right_slash" and is_equal_approx(float(a0["cost"]), C), "first press: Right Slash, %.0f stamina" % C)
	s.step(W + A + CF)        # the first tick of the chain window
	var a1 := s.attack(0)
	check(bool(a1["ok"]) and int(a1["step_index"]) == 1 and bool(a1["on_beat"]) and is_equal_approx(float(a1["cost"]), C * BEAT_MULT), "on the beat: Left Backhand for %.1f (x%.2f)" % [C * BEAT_MULT, BEAT_MULT])
	s.step(W + A + CF + BEAT + 1)    # off the beat, still in the window
	var a2 := s.attack(0)
	check(bool(a2["ok"]) and int(a2["step_index"]) == 2 and not bool(a2["on_beat"]) and bool(a2["finisher"]) and is_equal_approx(float(a2["cost"]), C * FIN_MULT), "off the beat: Lunging Thrust, full cost x%.2f, the finisher" % FIN_MULT)
	s.step(W + A + CF)
	var a3 := s.attack(0)
	check(bool(a3["ok"]) and int(a3["step_index"]) == 0, "after the finisher the chain wraps to step 0")
	check(s.events_of("combo_step").size() == 4, "combo_step fired 4 times")
	# Too early: dropped. Buffered: fires when the window opens.
	var s2 := _sys()
	s2.attack(0)
	s2.step(5)
	var early := s2.attack(0)
	check(not bool(early["ok"]) and early["reason"] == "too_early", "a press 5 ticks into the wind-up is dropped")
	s2.step(W + A + CF - 5 - BUF)
	var buf := s2.attack(0)
	check(bool(buf["ok"]) and bool(buf["buffered"]), "a press %d ticks before the window is buffered" % BUF)
	s2.step(BUF - 1)
	check(s2.events_of("combo_step").size() == 1, "nothing fires before the window")
	s2.step(1)
	var cs := s2.events_of("combo_step")
	check(cs.size() == 2 and int(cs[1]["step_index"]) == 1 and bool(cs[1]["buffered"]) and not bool(cs[1]["on_beat"]), "the buffered press becomes step 1 the tick the window opens (not on the beat)")
	# Missed window: the chain resets.
	var s3 := _sys()
	s3.attack(0)
	s3.step(W + A + R + GRACE)
	check(s3.events_of("combo_reset").size() == 1 and String(s3.events_of("combo_reset")[0]["reason"]) == "window_missed", "past the window: combo_reset (window_missed)")
	var again := s3.attack(0)
	check(int(again["step_index"]) == 0 and String(again["reason"]) == "started", "the next press starts the chain over")
	# Heavy ends the chain and uses the heavy timings.
	var s4 := _sys()
	var h := s4.attack(0, true)
	check(bool(h["finisher"]) and int(h["windup_f"]) == int(th["w"]) and is_equal_approx(float(h["cost"]), CH), "a heavy: %d-tick wind-up, %.0f stamina, ends the chain" % [int(th["w"]), CH])
	s4.step(int(th["w"]) + int(th["a"]) + int(th["r"]) + GRACE)
	var hr: Array = s4.events_of("combo_reset")
	check(not hr.is_empty() and String((hr[0] as Dictionary)["reason"]) == "heavy", "combo_reset (heavy) after it")
	# A step override follows the live loadout's counter.
	var s5 := _sys()
	check(int(s5.attack(0, false, 2)["step_index"]) == 2, "step_override picks the step (the valley passes its own counter)")


# ------------------------------------------------------------------ telegraphs

## A field of one attack row in data/ai/combat_enemies.json.
func _cej(enemy: String, attack: String, field: String) -> float:
	for e_v: Variant in (AiData.load_doc("combat_enemies").get("enemies", []) as Array):
		if String((e_v as Dictionary).get("id", "")) == enemy:
			for a_v: Variant in ((e_v as Dictionary).get("attacks", []) as Array):
				if String((a_v as Dictionary).get("id", "")) == attack:
					return float((a_v as Dictionary).get(field, 0.0))
	return -1.0


func _telegraph() -> void:
	print("telegraph timing")
	var s := _sys()
	s.step(10)
	var t0 := s.tick
	var rec := s.begin_telegraph("bandit_a", "light_slash", 0, {"react": false})
	var row := CombatSysData.telegraph("bandit_skirmisher", "light_slash")
	var W := int(row["windup_f"])     # P3 tunes the wind-up in combat_enemies.json; the timings below follow it
	check(bool(rec["started"]) and W == CombatSysData.sec_to_ticks(_cej("bandit_skirmisher", "light_slash", "windup_s")) and int(row["active_f"]) == 9 and int(row["recover_f"]) == 30, "light slash: %d / 9 / 30 ticks (combat_enemies.json x 60)" % W)
	var st := s.events_of("telegraph_started")
	check(st.size() == 1 and int(st[0]["tick"]) == t0 and int(st[0]["strike_tick"]) == t0 + W and String(st[0]["cue"]) == "glint", "telegraph_started at once, strike on tick +%d, cue glint" % W)
	s.step(W - 11)
	check(s.events_of("telegraph_cue").is_empty(), "no cue on tick +%d" % (W - 11))
	s.step(1)
	check(s.events_of("telegraph_cue").size() == 1 and int(s.events_of("telegraph_cue")[0]["tick"]) == t0 + W - 10, "the cue on tick +%d (10 before the blow)" % (W - 10))
	s.step(9)
	check(s.events_of("telegraph_struck").is_empty(), "no blow on tick +%d" % (W - 1))
	s.step(1)
	var sk := s.events_of("telegraph_struck")
	check(sk.size() == 1 and int(sk[0]["tick"]) == t0 + W and String(sk[0]["result"]) == "hit", "the blow lands on tick +%d (auto-resolved: hit)" % W)
	check(s.events_of("strike_landed").size() == 1, "strike_landed fired")
	s.step(38)
	check(s.events_of("telegraph_ended").is_empty() and not s.telegraph_of("bandit_a").is_empty(), "still recovering on tick +%d" % (W + 38))
	s.step(1)
	check(s.events_of("telegraph_ended").size() == 1 and s.telegraph_of("bandit_a").is_empty(), "telegraph_ended on tick +%d (%d + 9 + 30)" % [W + 39, W])
	# Answering a telegraph: the guard raised inside the 10-tick window before the blow parries it.
	var s2 := _sys()
	s2.begin_telegraph("bandit_a", "light_slash", 0, {"react": false})
	s2.step(W - 5)
	s2.set_guard(0, true)
	s2.step(5)
	check(String(s2.events_of("telegraph_struck")[0]["result"]) == "parry" and s2.telegraph_of("bandit_a").is_empty(), "guard raised 5 ticks before the blow: parried, the telegraph is cut short")
	var s3 := _sys()
	s3.begin_telegraph("bandit_a", "light_slash", 0, {"react": false})
	s3.step(W - 12)
	s3.set_guard(0, true)
	s3.step(12)
	check(String(s3.events_of("telegraph_struck")[0]["result"]) == "blocked", "guard raised 12 ticks early: only blocked")
	var s4 := _sys()
	s4.begin_telegraph("bandit_a", "light_slash", 0, {"react": false})
	s4.step(W - 4)
	s4.dodge(0)
	s4.step(4)
	check(String(s4.events_of("telegraph_struck")[0]["result"]) == "dodged", "rolled 4 ticks before the blow: dodged")
	# Unblockable telegraphs say so, and the barrow skeleton's grab passes a guard.
	var g := CombatSysData.telegraph("skeleton", "grab_bite")
	check(not bool(g["blockable"]) and not bool(g["parryable"]) and int(g["windup_f"]) == 54 and String(g["cue"]) == "hollow_flare", "skeleton grab-bite: unblockable, 54-tick wind-up, hollow flare")
	var s5 := CombatSys.new(3)
	s5.add_player(0, "arming_sword")
	s5.add_enemy("sk1", "skeleton")
	s5.set_guard(0, true)
	s5.step(40)
	s5.begin_telegraph("sk1", "grab_bite", 0, {"react": false})
	s5.step(54)
	check(String(s5.events_of("telegraph_struck")[0]["result"]) == "hit", "a raised guard does not stop the grab")
	# A staggered enemy cannot begin, and a stagger cancels a wind-up.
	var s6 := _sys()
	s6.begin_telegraph("bandit_a", "light_slash", 0, {"react": false})
	s6.stagger("bandit_a", 30)
	check(s6.telegraph_of("bandit_a").is_empty() and bool(s6.events_of("telegraph_ended")[0]["cancelled"]), "a stagger cancels the wind-up (telegraph_ended cancelled)")
	check(not bool(s6.begin_telegraph("bandit_a", "light_slash", 0)["started"]), "no telegraph while staggered")
	# auto_resolve false: the live game reports the blow itself.
	var s7 := _sys()
	s7.begin_telegraph("bandit_a", "light_slash", 0, {"react": false, "auto_resolve": false})
	s7.step(W)
	check(not (s7.events_of("telegraph_struck")[0] as Dictionary).has("result") and s7.events_of("strike_landed").is_empty(), "auto_resolve false: struck fires, nothing is resolved")
	s7.report_blow("bandit_a", 0, "parry", {"attack_id": "light_slash"})
	check(s7.events_of("parry_success").size() == 1 and bool(s7.events_of("parry_success")[0]["reported"]), "report_blow fires parry_success for a live result")


# ------------------------------------------------------------------ AI reactions

func _reactions() -> void:
	print("AI reactions to block and dodge")
	var W := int(CombatSysData.telegraph("bandit_skirmisher", "light_slash")["windup_f"])
	_force_chance(1.0)
	# Blocks twice in a row -> the skirmisher's buckler bash breaks the guard.
	var s := _sys()
	s.step(30)
	s.set_guard(0, true)
	s.step(30)                     # past the parry window: plain blocks
	for i in 2:
		s.begin_telegraph("bandit_a", "light_slash", 0)
		s.step(W + 9 + 30)
	check(s.events_of("guard_hit").size() == 2 and s.events_of("ai_reaction").is_empty(), "two blocked slashes, no reaction yet")
	var r := s.begin_telegraph("bandit_a", "light_slash", 0)
	check(String(r["attack_id"]) == "buckler_bash" and bool(r["guard_break"]) and String(r["reaction"]) == "guard_break", "third attack: buckler bash, guard-breaking")
	var rx := s.events_of("ai_reaction")
	check(rx.size() == 1 and String(rx[0]["rule"]) == "break_the_turtle" and int(rx[0]["slot"]) == 0, "ai_reaction fires (break_the_turtle, slot 0)")
	s.step(30)
	check(String(s.events_of("telegraph_struck")[2]["result"]) == "guard_broken" and s.player(0).staggered(s.tick), "the bash breaks the guard and staggers the player")
	# A landed hit clears the count.
	var s1 := _sys()
	s1.reactions.note("bandit_a", 0, "blocked", 0)
	s1.reactions.note("bandit_a", 0, "hit", 1)
	s1.reactions.note("bandit_a", 0, "blocked", 2)
	check(int(s1.reactions.counts("bandit_a", 0, 3)["blocks"]) == 1, "a landed blow clears the block count")
	check(int(s1.reactions.counts("bandit_a", 0, 2 + 301)["blocks"]) == 0, "memory forgets after 300 ticks")
	# Dodges twice -> the next wind-up is held 14 ticks longer.
	var s2 := _sys()
	for i in 2:
		s2.begin_telegraph("bandit_a", "light_slash", 0)
		s2.step(W - 3)
		s2.dodge(0)
		s2.step(3 + 9 + 30 + 20)
	check(s2.events_of("dodge_success").size() == 2, "two rolls through the slash")
	var t0 := s2.tick
	var r2 := s2.begin_telegraph("bandit_a", "light_slash", 0)
	check(String(r2["reaction"]) == "delay" and int(r2["windup_f"]) == W + 14 and int(r2["strike_tick"]) == t0 + W + 14, "third: the wind-up is held 14 ticks longer (%d)" % (W + 14))
	s2.step(W - 5)
	s2.dodge(0)                   # rolls on the old rhythm...
	s2.step((W + 14) - (W - 5))
	check(String(s2.events_of("telegraph_struck")[2]["result"]) == "hit", "...and the delayed blow catches the roll's end")
	# A parry makes it wary: it backs off instead of attacking.
	var s3 := _sys()
	s3.begin_telegraph("bandit_a", "light_slash", 0)
	s3.step(W - 5)
	s3.set_guard(0, true)
	s3.step(5)
	check(s3.events_of("parry_success").size() == 1, "parried once")
	s3.step(72)
	var r3 := s3.begin_telegraph("bandit_a", "light_slash", 0)
	check(not bool(r3["started"]) and r3["reason"] == "backing_off" and int(r3["back_off_f"]) == 45, "after a parry it backs off 45 ticks")
	s3.step(44)
	check(not bool(s3.begin_telegraph("bandit_a", "light_slash", 0)["started"]), "still backing off on tick 44")
	s3.step(1)
	check(bool(s3.begin_telegraph("bandit_a", "light_slash", 0)["started"]), "attacks again on tick 45")
	# A winded player is pressed.
	var s4 := _sys()
	s4.player(0).stamina = 20.0
	check(String(s4.begin_telegraph("bandit_a", "light_slash", 0)["reaction"]) == "press", "a player under 25 %% stamina is pressed")
	# Ser Aldric never breaks a guard.
	var s5 := CombatSys.new(5)
	s5.add_player(0, "arming_sword")
	s5.add_enemy("aldric", "duelist_ser_aldric")
	s5.reactions.note("aldric", 0, "blocked", 0)
	s5.reactions.note("aldric", 0, "blocked", 1)
	var r5 := s5.begin_telegraph("aldric", "strike", 0)
	check(not bool(r5["guard_break"]) and String(r5["attack_id"]) == "strike", "Ser Aldric answers a turtle with his strike, never a guard-breaker")
	_restore()
	# With the real chances: deterministic, and close to the data's 0.85.
	var fired := 0
	var runs := 0
	var dig_a := []
	for k in 40:
		var rs := CombatSysReactions.new(11)
		rs.note("bandit_%d" % k, 0, "blocked", 0)
		rs.note("bandit_%d" % k, 0, "blocked", 1)
		var d := rs.decide("bandit_%d" % k, "bandit_skirmisher", 0, "light_slash", 2 + k)
		runs += 1
		if String(d["do"]) == "guard_break":
			fired += 1
		dig_a.append(d["rule"])
	var dig_b := []
	for k in 40:
		var rs2 := CombatSysReactions.new(11)
		rs2.note("bandit_%d" % k, 0, "blocked", 0)
		rs2.note("bandit_%d" % k, 0, "blocked", 1)
		dig_b.append(rs2.decide("bandit_%d" % k, "bandit_skirmisher", 0, "light_slash", 2 + k)["rule"])
	check(dig_a == dig_b, "the draws repeat exactly (RealmRng STREAM_MON_RESPONSE)")
	check(fired >= 26 and fired <= 39, "break_the_turtle fires %d / %d times at chance 0.85" % [fired, runs])


# ------------------------------------------------------------------ per slot, replay

func _fight(p_seed: int) -> CombatSys:
	var s := CombatSys.new(p_seed)
	s.add_player(0, "arming_sword")
	s.add_player(1, "great_dane_axe")
	s.add_enemy("b1", "bandit_skirmisher")
	s.add_enemy("b2", "bandit_cleaver")
	s.add_enemy("w1", "wolf_runner")
	for t in 900:
		if t % 70 == 0:
			s.begin_telegraph("b1", "light_slash", 0)
		if t % 95 == 5:
			s.begin_telegraph("b2", "overhead_chop", 1)
		if t % 60 == 30:
			s.begin_telegraph("w1", "lunge", 0)
		if t % 70 == 20:
			s.set_guard(0, true)
		if t % 70 == 40:
			s.set_guard(0, false)
		if t % 95 == 50:
			s.dodge(1)
		if t % 31 == 0:
			s.attack(0)
		if t % 45 == 0:
			s.attack(1, t % 90 == 0)
		s.step()
	return s


func _slots_and_replay() -> void:
	print("per slot and replay")
	var s := CombatSys.new(1)
	s.add_player(0, "arming_sword")
	s.add_player(1, "rondel_dagger")
	s.step(30)
	s.set_guard(1, true)
	check(s.parry_open(1) and not s.parry_open(0), "slot 1's guard opens slot 1's window only")
	s.attack(0)
	check(s.player(0).combo_index == 0 and s.player(1).combo_index == -1 and is_equal_approx(s.player(1).stamina, 100.0), "slot 0's attack spends slot 0's stamina only")
	s.reactions.note("e", 1, "blocked", s.tick)
	check(int(s.reactions.counts("e", 0, s.tick)["blocks"]) == 0 and int(s.reactions.counts("e", 1, s.tick)["blocks"]) == 1, "reaction memory is per player_slot")
	var a := _fight(42)
	var b := _fight(42)
	check(a.digest() == b.digest() and a.digest().length() == 64, "a 900-tick two-player fight replays to the same digest (%s...)" % a.digest().substr(0, 12))
	var hooks := {}
	for e: Dictionary in a.events:
		hooks[String(e["hook"])] = int(hooks.get(String(e["hook"]), 0)) + 1
	check(hooks.has("telegraph_started") and hooks.has("telegraph_struck") and hooks.has("combo_step") and hooks.has("guard_hit"), "the fight exercised the hooks %s" % [hooks])
	var c := _fight(43)
	check(c.digest().length() == 64 and c.tick == 900, "another seed runs the same 900 ticks")


# ------------------------------------------------------------------ the barrow's MonsterAI

func _skeleton(md: MonsterData) -> MonsterAI:
	var ai := MonsterAI.new(9001, 17, md.resolve_species("skeleton"), md)
	ai.cell_pos = Vector3(24.0, 2.0, 24.0)
	ai.set_actor_slot(0, Vector3(27.0, 2.0, 24.0), 100.0)
	return ai


## Steps until the AI enters a telegraph or `cap` steps pass; returns the steps taken.
func _to_telegraph(ai: MonsterAI, cap := 12) -> int:
	for i in cap:
		var r := ai.step_tick()
		if String(r["state"]) == "telegraph":
			return i + 1
	return -1


func _kinds(ai: MonsterAI) -> Array:
	var out := []
	for e: Dictionary in ai.events_log:
		out.append(String(e["kind"]))
	return out


func _monster_ai() -> void:
	print("barrow MonsterAI answers")
	var md := MonsterData.new()
	md.load_all()
	_force_chance(1.0)
	var plain := _skeleton(md)
	var save0 := RealmRng.hash_variant(plain.to_save_dict())
	check(_to_telegraph(plain) > 0 and plain.pending_reaction.is_empty(), "no defence seen: a plain telegraph, no reaction")
	plain.step_tick()
	check(_kinds(plain).has("attack_hit") and not _kinds(plain).has("ai_reaction"), "it strikes with no ai_reaction event")
	# Turtle: two blocks -> a guard-breaking grab.
	var ai := _skeleton(md)
	ai.note_player_defence(0, "blocked")
	ai.note_player_defence(0, "blocked")
	check(RealmRng.hash_variant(_skeleton(md).to_save_dict()) == save0, "combat memory stays out of the save dict")
	_to_telegraph(ai)
	check(String(ai.pending_reaction.get("do", "")) == "guard_break" and String(ai.pending_reaction.get("attack_id", "")) == "grab_bite", "after two blocks the skeleton's telegraph is a guard-breaking grab-bite")
	ai.step_tick()
	var hit: Dictionary = {}
	for e: Dictionary in ai.events_log:
		if String(e["kind"]) == "attack_hit":
			hit = e
	check(bool(hit.get("guard_break", false)) and String(hit.get("attack_id", "")) == "grab_bite", "its blow carries guard_break (the barrow passes it to receive_hit)")
	# Parried: it backs off for ceil(45 / 6) = 8 steps.
	var ai2 := _skeleton(md)
	ai2.note_player_defence(0, "parried")
	var before := ai2.cell_pos
	var r := ai2.step_tick()
	check(String(r["state"]) == "stalk" and ai2.back_off_steps == 8 and ai2.cell_pos.distance_to(Vector3(27.0, 2.0, 24.0)) > before.distance_to(Vector3(27.0, 2.0, 24.0)), "after a parry it steps back instead of winding up (8 steps)")
	var waited := 0
	for i in 8:
		if String(ai2.step_tick()["state"]) != "telegraph":
			waited += 1
	check(waited == 8, "no telegraph during the back-off")
	ai2.set_actor_slot(0, Vector3(27.0, 2.0, 24.0), 100.0)
	ai2.cell_pos = Vector3(24.0, 2.0, 24.0)
	check(_to_telegraph(ai2, 3) > 0, "then it comes on again")
	# Rolls: two dodges -> the wind-up is held 14 ticks longer (the barrow adds it to hold_t).
	var ai3 := _skeleton(md)
	ai3.note_player_defence(0, "dodged")
	ai3.note_player_defence(0, "dodged")
	_to_telegraph(ai3)
	check(String(ai3.pending_reaction.get("do", "")) == "delay" and int(ai3.pending_reaction.get("delay_f", 0)) == 14, "after two rolls the wind-up is held 14 ticks longer")
	# Winded hero: pressed.
	var ai4 := _skeleton(md)
	(ai4.actors_by_slot[0] as Dictionary)["stamina_frac"] = 0.1
	ai4.note_player_defence(0, "hit")
	_to_telegraph(ai4)
	check(String(ai4.pending_reaction.get("do", "")) == "press", "a winded hero is pressed")
	# Per slot: slot 1's blocks do not change how it answers slot 0.
	var ai5 := _skeleton(md)
	ai5.note_player_defence(1, "blocked")
	ai5.note_player_defence(1, "blocked")
	_to_telegraph(ai5)
	check(ai5.pending_reaction.is_empty() and ai5.target_slot == 0, "slot 1's blocks leave its answer to slot 0 alone")
	_restore()
	# Determinism with the real chances: two identical fights, identical logs.
	var logs := []
	for k in 2:
		var a := _skeleton(md)
		for t in 40:
			a.step_tick()
			if t % 4 == 1:
				a.note_player_defence(0, ["blocked", "dodged", "parried", "hit"][(t / 4) % 4])
		logs.append(RealmRng.hash_variant(a.events_log))
	check(logs[0] == logs[1], "a 40-step skeleton fight with answers replays exactly")
