extends SceneTree
## Pure combat rules against the design data (data/combat/*.json): no nodes, no physics.
## Run: godot --headless --path game --script res://combat/tests/test_combat_rules.gd   (exit = failed checks)

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	_data()
	_damage()
	_guard()
	_defeat()
	_vitals()
	_input()
	_guard_let_go()
	_deeds()
	print("COMBAT RULES: %d checks, %d failed" % [checks, fails])
	quit(fails)


func _data() -> void:
	check(CombatData.stance_ids() == [&"guard", &"flow", &"press"], "three stances from stances.json %s" % [CombatData.stance_ids()])
	check(is_equal_approx(CombatData.stance_switch_time(), 0.3), "stance switch 0.3 s")
	var t := CombatData.timing(&"blade", &"right")
	check(t.size() == 3 and is_equal_approx(t[0], 0.20) and is_equal_approx(t[1], 0.14) and is_equal_approx(t[2], 0.24), "blade right timing from movesets.json %s" % [t])
	var th := CombatData.timing(&"heavy", &"overhead")
	check(is_equal_approx(th[0], 0.36), "great axe overhead windup 0.36 s")
	check(CombatData.simple_chain(&"blade") == [&"right", &"left", &"right", &"thrust"] and CombatData.simple_heavy(&"blade") == &"overhead", "simple blade chain + heavy from data")
	var st := RigWorld.style(&"default")
	var c := st.clip(&"blade_right")
	check(is_equal_approx(float(c.windup), 0.20) and is_equal_approx(float(c.active[1]) - float(c.active[0]), 0.14), "rig clip timing = movesets.json (windup %.2f, active %.2f)" % [c.windup, float(c.active[1]) - float(c.active[0])])
	var k := CombatData.knob_defaults()
	check(k.get("combat.style") == "simple" and k.get("combat.permadeath") == false, "knob defaults: combat.style simple, permadeath off")
	check(is_equal_approx(float(CombatData.knob_value("combat.difficulty", "brutal")), 2.0), "combat.difficulty brutal = 2.0")


func _damage() -> void:
	var pts := {}
	for id: String in ["wpn.blade.thin", "wpn.blade.arming", "wpn.blade.great", "wpn.short.stiletto", "wpn.polearm.spear", "wpn.blunt.maul"]:
		pts[id] = WeaponLoadoutController.point_mult(id)
	check(is_equal_approx(pts["wpn.blade.thin"], 2.1) and pts.values().filter(func(v: float) -> bool: return is_equal_approx(v, 1.0)).size() == 5,
		"a thrust with a rapier is worth its point, not its edge; no other weapon's thrust changes %s" % [pts])
	var a := {family = &"blade", dir = &"right", heavy = false, stance = &"press", style = &"simple", is_player = false}
	var base := float(CombatRules.damage(a, &"torso", false, false, 1.0, null).amount)
	var head := float(CombatRules.damage(a, &"head", false, false, 1.0, null).amount)
	var arm := float(CombatRules.damage(a, &"arm", false, false, 1.0, null).amount)
	var back := float(CombatRules.damage(a, &"torso", false, true, 1.0, null).amount)
	check(base > 0.0 and is_equal_approx(head / base, 1.5) and is_equal_approx(arm / base, 0.7), "zone multipliers head x1.5, arm x0.7 (torso %.1f)" % base)
	check(is_equal_approx(back / base, 1.25), "from behind x1.25")
	var h := a.duplicate()
	h.heavy = true
	check(is_equal_approx(float(CombatRules.damage(h, &"torso", false, false, 1.0, null).amount) / base, 1.75), "heavy x1.75")
	var vp := float(CombatRules.damage(a, &"torso", true, false, 2.0, null).amount)
	check(is_equal_approx(vp / base, 2.0), "brutal: damage to a player x2")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lo := 9e9
	var hi := 0.0
	for i in 200:
		var x := float(CombatRules.damage(a, &"torso", false, false, 1.0, rng).amount) / base
		lo = minf(lo, x)
		hi = maxf(hi, x)
	check(lo >= 0.92 - 1e-6 and hi <= 1.08 + 1e-6 and hi - lo > 0.1, "variance 0.92..1.08 (%.3f..%.3f)" % [lo, hi])
	var g := a.duplicate()
	g.stance = &"guard"
	check(float(CombatRules.damage(g, &"torso", false, false, 1.0, null).amount) < base, "guard deals less than press")
	check(CombatRules.attack_stamina(&"heavy", &"right", true, &"guard") > CombatRules.attack_stamina(&"blade", &"right", false, &"guard") * 2.0, "an axe heavy costs > 2x a blade light")


func _guard() -> void:
	var s := CombatRules.block_cost(20.0, &"blade", &"guard", &"simple")
	var d := CombatRules.block_cost(20.0, &"blade", &"guard", &"directional")
	check(float(s.cost) > float(d.cost) and is_equal_approx(float(s.pass_frac), float(d.pass_frac)), "simple blocks cost more wind and let no more through (%.1f/%.2f vs %.1f/%.2f)" % [s.cost, s.pass_frac, d.cost, d.pass_frac])
	check(is_equal_approx(float(d.pass_frac), 1.0 - 0.75), "directional pass-through = 1 - block_eff (arming sword 0.75)")
	for id: String in ["wpn.blade.great", "wpn.heavy.great_axe", "wpn.polearm.halberd", "wpn.polearm.glaive"]:
		var w := CombatRules.block_cost(20.0, &"heavy", &"guard", &"simple", CombatData.weapon(id))
		var sh := CombatRules.block_cost(20.0, &"heavy", &"guard", &"simple", WeaponLoadoutController.get_shield_entry("shd.buckler"))
		check(float(w.pass_frac) >= 0.18 and float(w.pass_frac) <= 0.27 and float(w.cost) > float(sh.cost), "%s in two hands lets about a quarter through (%.2f) and costs more wind than a buckler (%.1f, %.1f)" % [id, w.pass_frac, w.cost, sh.cost])
	var held := CombatProfiles.parry_window_sec("arming_sword", "tp", &"guard")
	check(is_equal_approx(held, 0.167) and is_equal_approx(CombatProfiles.parry_window_sec("arming_sword", "tp", &"press"), held * 0.44), "a sword parries for its own time (%.3f s in guard), Press 0.44 of it" % held)
	check(is_equal_approx(CombatRules.read_delay(0.5, 0.0, 0.0), 0.28) and CombatRules.read_delay(1.0, 1.0, 0.0) < CombatRules.read_delay(0.0, 0.0, 1.0), "NPC read delay 0.38 - 0.2 skill, Calm faster, Hot slower")
	check(bool(CombatData.family_heavy(&"heavy").get("guard_break", false)) and not bool(CombatData.family_heavy(&"blade").get("guard_break", false)), "only the heavy family's heavies break guards")


func _defeat() -> void:
	check(CombatRules.npc_falls("cut", &"torso", 35.0, &"blade", false) == &"dead", "a cut with overkill 35 kills an NPC")
	check(CombatRules.npc_falls("cut", &"torso", 10.0, &"blade", false) == &"downed", "overkill 10 only downs")
	check(CombatRules.npc_falls("cut", &"head", 16.0, &"blade", false) == &"dead", "a head blow with overkill 16 kills")
	check(CombatRules.npc_falls("crush", &"head", 50.0, &"heavy", false) == &"downed" and CombatRules.npc_falls("cut", &"torso", 99.0, &"blade", true) == &"downed", "blunt and shoves knock out")
	var kinds := DefeatRules.victor_kinds()
	check(kinds.size() >= 3, "victor kinds from defeat.json %s" % [kinds])
	for vk in kinds:
		if (CombatData.defeat().resolution.outcome_weights as Dictionary).get(vk, {}).has("terms"):
			continue                              # duels resolve by their agreed terms, not a draw
		var w := DefeatRules.weights(StringName(vk))
		var tot := 0.0
		for k in w:
			tot += float(w[k])
		check(tot > 0.0, "%s: outcome weights %s" % [vk, w])
	var one := DefeatRules.preview(&"bandit", {}, [], 42)
	var two := DefeatRules.preview(&"bandit", {}, [], 42)
	check(one.outcome == two.outcome and one.outcome != &"", "preview deterministic in its seed (%s -> %s)" % [one.outcome, one.situation_kind])
	var only := DefeatRules.weights(&"bandit", {}, ["robbed"])
	check(only.has(&"robbed") and not only.has(&"captured"), "combat.defeat_outcomes filters outcomes %s" % [only])
	for o: StringName in [&"robbed", &"debt", &"captured", &"rescued"]:
		check(DefeatRules.situation_kind(o) != &"", "outcome %s opens situation %s" % [o, DefeatRules.situation_kind(o)])


func _vitals() -> void:
	var v := Vitals.new()
	check(is_equal_approx(v.max_poise, 30.0 + 0.4 * 70.0), "poise 30 + 0.4 x mass (%.0f)" % v.max_poise)
	check(v.spend(60.0) and v.spend(60.0) and v.is_winded() and v.stamina == 0.0, "spending past empty winds")
	check(not v.spend(5.0), "no spending while winded")
	v.tick(0.5)
	check(v.stamina == 0.0, "no regen during the delay")
	for i in 90:
		v.tick(1.0 / 60.0)
	check(v.stamina > 10.0 and not v.is_winded(), "regenerates after the delay (%.1f)" % v.stamina)
	var w := Vitals.new()
	check(w.poise_hit(10.0) == &"" and w.poise_hit(50.0) == &"knockdown", "poise: small hits absorb, a big one knocks down")


func _input() -> void:
	var ci := CombatInput.new(&"simple")
	var o := ci.poll(1.0 / 60.0, true, false)
	check(o.size() == 1 and o[0][0] == &"attack_press" and o[0][1].dir == &"auto", "simple: LMB -> attack_press {dir: auto}")
	o = ci.poll(1.0 / 60.0, false, false)
	check(o.size() == 1 and o[0][0] == &"attack_release", "release -> attack_release")
	var cd := CombatInput.new(&"directional")
	for i in 3:
		cd.mouse(Vector2(0, -12))
		cd.poll(1.0 / 60.0, false, false)
	o = cd.poll(1.0 / 60.0, true, false)
	check(o.size() == 1 and o[0][1].dir == &"overhead", "directional: mouse up -> overhead (%s)" % [o[0][1].dir if not o.is_empty() else "-"])
	var cb := CombatInput.new(&"directional")
	for i in 3:
		cb.mouse(Vector2(-14, 0))
		cb.poll(1.0 / 60.0, false, false)
	o = cb.poll(1.0 / 60.0, false, true)
	check(o.size() == 1 and o[0][0] == &"block" and o[0][1].on and o[0][1].dir == &"left", "directional block carries the mouse direction (%s)" % [o])
	for c: Array in o:
		check(CommandOps.check_args(c[0], c[1]) == "", "%s args valid for the command bus" % c[0])


## The player lets go of the guard while a blow still shakes it: he says so once (CombatInput sends changes only), so it must
## come down by itself when the shaking is over; taken up again meanwhile, it stays.
func _guard_let_go() -> void:
	for again: bool in [false, true]:
		var f := ActionFSM.new(RigWorld.style(&"default"))
		f.set_block(true)
		f.blocked_hit()
		f.set_block(false)
		var held := f.state == ActionFSM.State.BLOCK
		if again:
			f.set_block(true)
		for i in 15:
			f.tick(1.0 / 60.0)
		check(held and (f.state == ActionFSM.State.BLOCK) == again, "a guard let go under a blow %s" % ("and taken up again stays up" if again else "comes down after it"))


func _deeds() -> void:
	var dd := CombatDeeds.new()
	dd.slot_of = func(id: int) -> int: return 0 if id == 11 else -1
	var got := []
	dd.sink = func(d: Dictionary) -> void: got.append(d)
	dd.assault(11, 22, Vector3.ZERO, [33])
	dd.assault(11, 22, Vector3.ZERO, [33])
	check(dd.count(CombatDeeds.ASSAULT) == 1 and got.size() == 1, "assault once per pair per encounter")
	var d: Dictionary = got[0]
	check(d.kind == 3 and d.agent == 11 and d.targets == [22] and d.slot == 0 and d.bubble_seq == 1 and d.witnesses == [33] and d.trace == 2, "deed carries §10.1 fields %s" % [d])
	var e := dd.emit(CombatDeeds.DEFEAT, 44, [55], Vector3.ONE, {subkind = &"bandit", payload = [0, 12]})
	check(e.slot == dd.default_slot and e.bubble_seq == 2 and e.kind_name == "Defeat", "an NPC-only deed goes to the reporting Bubble's slot, next in its sequence (slot %d seq %d)" % [e.slot, e.bubble_seq])
