extends SceneTree
## Cloud SK, part lore: every effect key the lore perks use, proven at its consumer (the function the live game calls)
## with a book that has the perk and with one that chose the other side of the same tier (the planted fault), and
## with no book at all (the default path: identity). Keys the live test (test_sk_lore.gd) reaches by player input are
## proven there too; the rest are here because their place in play is slow or knob-gated to reach from New Journey
## (the needs' fever and healer need `player.needs = full`; a
## repossession needs weeks of unpaid upkeep; a band member must be knocked down in a fight).
##   LORE20 medicine.brew_potency_mult  StationCraft.tree_potency_mult (_make's bench brew): the bench only, not the forge
##   LORE21 medicine.catch_mult         ValleyNeeds.catch_prob_for (drain_to_now's exposure to a sick resident)
##   LORE22 medicine.night_cure         ValleyNeeds.night_cure_for (after_sleep doses the felt sickness, free)
##   LORE23 medicine.sick_slow_mult     ValleyNeeds.pace_for (_apply_effects' stamina pace; a pace >= 1 untouched)
##   LORE24 medicine.remedy_price_mult  ValleyNeeds.price_for (remedy_price, the healer's card and buy_remedy)
##   LORE25 medicine.getup_s_mult / medicine.getup_hp_add (band)  ValleyWarBand.getup_for (_tick_member's get-up)
##   LORE26 stewardship.rent_add / max_sets_add (town)  ValleyHomes.rent_for and max_sets_for (rent_of, furnish)
##   LORE27 stewardship.upkeep_mult (town)  ValleyHomes.upkeep_mult_for (upkeep_of and the week's charge)
##   LORE28 stewardship.grace_weeks_add (town)  ValleyHomes.grace_weeks_for (the week's repossession limit)
##   LORE29 stewardship.furnish_price_mult  ValleyHomes.furnish_price_for (furnish and the home card)
##   LORE30 elements.will_cost_mult / mysteries.will_cost_mult  ValleySpellCaster.charge_will by school
##   LORE31 elements.overcast_add       ValleySpellCaster.charge_will: a cast deep in Will debt goes through
##   LORE32 elements.backlash_mult / elements.bolt_damage_mult  sk_school_fx (cast's will_over, the bolt's damage)
##   LORE33 mysteries.will_regen_mult / mysteries.regen_wait_mult  ValleySpellCaster._regen_will
##   LORE34 mysteries.will_pool_mult    ValleySpellCaster.will_of (the pool every cast and Will's comeback read)
##   LORE36 medicine.bind_mult          ValleyGear.bind_heal_for (_body_uses: a dressing by its quick key)
##   LORE35 every key the four skill files register is proven above
## Run: godot --headless --path game --script res://tests/sk/test_sk_lore_keys.gd

## A session as the consumers see it (duck-typed: its `game_session`).
class FakeSession:
	extends RefCounted
	var game_session: GameSession


var checks := 0
var fails := 0
var proven: Dictionary = {}


func _initialize() -> void:
	_run()
	print("SK lore keys: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## A book whose slot 0 chose `perk_id` (its tier opened by level).
func _with(perk_id: String) -> SkillBook:
	var b := SkillBook.new()
	b.load_data()
	b.register_slot(0)
	var p: Dictionary = b.perks[perk_id]
	b.seed_slot(0, {"levels": {String(p["skill"]): int(p["tier"]) * b.tier_step()}})
	b.choose(0, String(p["skill"]), int(p["tier"]), perk_id)
	return b


## The other side of `perk_id`'s tier.
func _other(perk_id: String) -> SkillBook:
	var b := SkillBook.new()
	b.load_data()
	var p: Dictionary = b.perks[perk_id]
	var pr := b.pair(String(p["skill"]), int(p["tier"]))
	return _with(String(pr[1]) if String(pr[0]) == perk_id else String(pr[0]))


func _prove(keys: Array) -> void:
	for k: Variant in keys:
		proven[String(k)] = true


func _caster_with(b: SkillBook) -> ValleySpellCaster:
	var c := ValleySpellCaster.new().setup({})
	c.register_player(0, 7, 0, func() -> Vector3: return Vector3.ZERO)
	if b != null:
		var fs := FakeSession.new()
		fs.game_session = GameSession.new(1, "", false)
		fs.game_session.register_subsystem(SkillBook.SUB_NAME, b)
		c.set_meta(&"sk_test_session", fs)          # kept alive for the weak ref
		c._session_w = weakref(fs)
	return c


func _run() -> void:
	# LORE20
	var on := _with("medicine_1a")
	var off := _other("medicine_1a")
	_gate("LORE20", is_equal_approx(StationCraft.tree_potency_mult(on, 0, "bench"), 1.15) and is_equal_approx(StationCraft.tree_potency_mult(on, 0, "forge"), 1.0)
		and is_equal_approx(StationCraft.tree_potency_mult(off, 0, "bench"), 1.0) and is_equal_approx(StationCraft.tree_potency_mult(null, 0, "bench"), 1.0),
		"medicine.brew_potency_mult: bench brews x1.15 with Steady Hand; the forge, the other side and no book x1",
		"on %.2f forge %.2f off %.2f" % [StationCraft.tree_potency_mult(on, 0, "bench"), StationCraft.tree_potency_mult(on, 0, "forge"), StationCraft.tree_potency_mult(off, 0, "bench")])
	_prove(["medicine.brew_potency_mult"])

	# LORE21
	on = _with("medicine_1b")
	off = _other("medicine_1b")
	_gate("LORE21", is_equal_approx(ValleyNeeds.catch_prob_for(on, 0), ValleyNeeds.CATCH_PROB * 0.7)
		and is_equal_approx(ValleyNeeds.catch_prob_for(off, 0), ValleyNeeds.CATCH_PROB) and is_equal_approx(ValleyNeeds.catch_prob_for(null, 0), ValleyNeeds.CATCH_PROB),
		"medicine.catch_mult: the fever is caught at 0.7 of the chance; other side and no book unchanged",
		"%.3f / %.3f" % [ValleyNeeds.catch_prob_for(on, 0), ValleyNeeds.catch_prob_for(off, 0)])
	_prove(["medicine.catch_mult"])

	# LORE36 (the same tier as LORE21)
	_gate("LORE36", is_equal_approx(ValleyGear.bind_heal_for(on, 0, 20.0), 30.0) and is_equal_approx(ValleyGear.bind_heal_for(off, 0, 20.0), 20.0)
		and is_equal_approx(ValleyGear.bind_heal_for(null, 0, 20.0), 20.0), "medicine.bind_mult: a dressing of 20 mends 30; other side and no book 20",
		"%.1f / %.1f" % [ValleyGear.bind_heal_for(on, 0, 20.0), ValleyGear.bind_heal_for(off, 0, 20.0)])
	_prove(["medicine.bind_mult"])

	# LORE22
	on = _with("medicine_4a")
	off = _other("medicine_4a")
	var felt: Array[String] = ["swamp_ague"]
	var none: Array[String] = []
	_gate("LORE22", ValleyNeeds.night_cure_for(on, 0, felt) == "willow_bark_tonic" and ValleyNeeds.night_cure_for(on, 0, none) == ""
		and ValleyNeeds.night_cure_for(off, 0, felt) == "" and ValleyNeeds.night_cure_for(null, 0, felt) == "",
		"medicine.night_cure: a felt ague is dosed with its plain remedy after sleep; nothing when well, on the other side, or with no book",
		ValleyNeeds.night_cure_for(on, 0, felt))
	_prove(["medicine.night_cure"])

	# LORE23
	on = _with("medicine_3a")
	off = _other("medicine_3a")
	_gate("LORE23", is_equal_approx(ValleyNeeds.pace_for(on, 0, 0.6), 0.7) and is_equal_approx(ValleyNeeds.pace_for(on, 0, 1.1), 1.1)
		and is_equal_approx(ValleyNeeds.pace_for(off, 0, 0.6), 0.6) and is_equal_approx(ValleyNeeds.pace_for(null, 0, 0.6), 0.6),
		"medicine.sick_slow_mult: a 0.6 pace eases to 0.7 (three quarters of the slowdown); a pace above normal is untouched; other side unchanged",
		"%.3f %.3f" % [ValleyNeeds.pace_for(on, 0, 0.6), ValleyNeeds.pace_for(off, 0, 0.6)])
	_prove(["medicine.sick_slow_mult"])

	# LORE24
	on = _with("medicine_2b")
	off = _other("medicine_2b")
	_gate("LORE24", ValleyNeeds.price_for(on, 0, 10) == 8 and ValleyNeeds.price_for(off, 0, 10) == 10 and ValleyNeeds.price_for(null, 0, 10) == 10
		and ValleyNeeds.price_for(on, 0, 0) == 0, "medicine.remedy_price_mult: a 10-copper remedy costs 8; other side and no book 10",
		"%d %d" % [ValleyNeeds.price_for(on, 0, 10), ValleyNeeds.price_for(off, 0, 10)])
	_prove(["medicine.remedy_price_mult"])

	# LORE25
	var up_on := ValleyWarBand.getup_for(_with("medicine_5a"), 0)
	var up_off := ValleyWarBand.getup_for(_other("medicine_5a"), 0)
	var up_none := ValleyWarBand.getup_for(null, 0)
	var up_self := ValleyWarBand.getup_for(_with("medicine_2a"), 0)
	_gate("LORE25", is_equal_approx(float(up_on["after_s"]), float(up_none["after_s"]) * 0.8) and is_equal_approx(float(up_on["hp_frac"]), float(up_none["hp_frac"]) + 0.1)
		and is_equal_approx(float(up_off["after_s"]), float(up_none["after_s"])) and is_equal_approx(float(up_off["hp_frac"]), float(up_none["hp_frac"]))
		and float(up_self["after_s"]) < float(up_none["after_s"]),
		"medicine.getup_s_mult / getup_hp_add (band): the band's downed get up sooner and stronger; the other side leaves both",
		"on %s off %s none %s" % [str(up_on), str(up_off), str(up_none)])
	_prove(["medicine.getup_s_mult", "medicine.getup_hp_add"])

	# LORE26
	on = _with("stewardship_1a")
	off = _other("stewardship_1a")
	var sets_on := _with("stewardship_3a")
	_gate("LORE26", ValleyHomes.rent_for(on, 0, 1) == ValleyHomes.rent_for(null, 0, 1) + 4 and ValleyHomes.rent_for(off, 0, 1) == ValleyHomes.rent_for(null, 0, 1)
		and ValleyHomes.max_sets_for(sets_on, 0) == ValleyHomes.max_sets_for(null, 0) + 1 and ValleyHomes.rent_for(sets_on, 0, 3) > ValleyHomes.rent_for(null, 0, 3)
		and ValleyHomes.max_sets_for(_other("stewardship_3a"), 0) == ValleyHomes.max_sets_for(null, 0),
		"stewardship.rent_add / max_sets_add (town): +4 a week; a third set allowed and paid for; the other sides leave both",
		"rent %d/%d/%d sets %d" % [ValleyHomes.rent_for(on, 0, 1), ValleyHomes.rent_for(off, 0, 1), ValleyHomes.rent_for(null, 0, 1), ValleyHomes.max_sets_for(sets_on, 0)])
	_prove(["stewardship.rent_add", "stewardship.max_sets_add"])

	# LORE27
	on = _with("stewardship_1b")
	off = _other("stewardship_1b")
	_gate("LORE27", is_equal_approx(ValleyHomes.upkeep_mult_for(on, 0), 0.8) and is_equal_approx(ValleyHomes.upkeep_mult_for(off, 0), 1.0)
		and is_equal_approx(ValleyHomes.upkeep_mult_for(on, -1), 1.0), "stewardship.upkeep_mult (town): a house's upkeep x0.8; other side and no owner x1",
		"%.2f" % ValleyHomes.upkeep_mult_for(on, 0))
	_prove(["stewardship.upkeep_mult"])

	# LORE28
	on = _with("stewardship_2b")
	off = _other("stewardship_2b")
	_gate("LORE28", ValleyHomes.grace_weeks_for(on, 0) == ValleyHomes.grace_weeks_for(null, 0) + 1 and ValleyHomes.grace_weeks_for(off, 0) == ValleyHomes.grace_weeks_for(null, 0),
		"stewardship.grace_weeks_add (town): one more week before repossession; the other side none", "%d vs %d" % [ValleyHomes.grace_weeks_for(on, 0), ValleyHomes.grace_weeks_for(null, 0)])
	_prove(["stewardship.grace_weeks_add"])

	# LORE29
	on = _with("stewardship_2a")
	off = _other("stewardship_2a")
	_gate("LORE29", ValleyHomes.furnish_price_for(on, 0) == 21 and ValleyHomes.furnish_price_for(off, 0) == 30 and ValleyHomes.furnish_price_for(null, 0) == 30,
		"stewardship.furnish_price_mult: a set costs 21 not 30; the other side 30", "%d" % ValleyHomes.furnish_price_for(on, 0))
	_prove(["stewardship.furnish_price_mult"])

	# LORE30: the caster's charge_will, by school.
	var c_el := _caster_with(_with("elements_1a"))
	var c_my := _caster_with(_with("mysteries_1a"))
	var c_no := _caster_with(null)
	var cost := func(c: ValleySpellCaster, spell: String) -> float:
		c.will_of(7).cur = 74.0
		return float(c.charge_will(7, spell).cost)
	var f_el: float = cost.call(c_el, "ember_dart")
	var t_el: float = cost.call(c_el, "water_jet")
	var f_my: float = cost.call(c_my, "ember_dart")
	var t_my: float = cost.call(c_my, "water_jet")
	var f_no: float = cost.call(c_no, "ember_dart")
	var t_no: float = cost.call(c_no, "water_jet")
	_gate("LORE30", is_equal_approx(f_el, f_no * 0.8) and is_equal_approx(t_el, t_no) and is_equal_approx(t_my, t_no * 0.75) and is_equal_approx(f_my, f_no),
		"elements / mysteries will_cost_mult: Flame costs x0.8 with elements, Tide x0.75 with mysteries; each leaves the other school alone",
		"flame %.2f/%.2f/%.2f tide %.2f/%.2f/%.2f" % [f_el, f_my, f_no, t_el, t_my, t_no])
	_prove(["elements.will_cost_mult", "mysteries.will_cost_mult"])

	# LORE31: deep in debt.
	var c_ov := _caster_with(_with("elements_2a"))
	var c_ovf := _caster_with(_other("elements_2a"))
	for c: ValleySpellCaster in [c_ov, c_ovf, c_no]:
		c.will_of(7).cur = -0.5 * 74.0 + 3.0
	var r_ov := c_ov.charge_will(7, "ember_dart")
	var r_ovf := c_ovf.charge_will(7, "ember_dart")
	var r_no := c_no.charge_will(7, "ember_dart")
	c_ov.will_of(7).cur = -0.5 * 74.0 + 3.0
	var t_ov := c_ov.charge_will(7, "water_jet")
	_gate("LORE31", String(r_ov.why) == "" and String(r_ovf.why) == "not enough will" and String(r_no.why) == "not enough will"
		and String(t_ov.why) == "not enough will",
		"elements.overcast_add: a Flame 46% into Will debt goes through with Into the Red; refused on the other side, with no book, and for a Tide",
		"%s / %s / %s / tide %s" % [r_ov.why, r_ovf.why, r_no.why, t_ov.why])
	_prove(["elements.overcast_add"])

	# LORE32
	var bl := _with("elements_2b")
	var dm := _with("elements_1b")
	_gate("LORE32", is_equal_approx(ValleySpellCaster.sk_school_fx(bl, 0, "charge", ".backlash_mult", 1.0), 0.7)
		and is_equal_approx(ValleySpellCaster.sk_school_fx(bl, 0, "water", ".backlash_mult", 1.0), 1.0)
		and is_equal_approx(ValleySpellCaster.sk_school_fx(_other("elements_2b"), 0, "charge", ".backlash_mult", 1.0), 1.0)
		and is_equal_approx(ValleySpellCaster.sk_school_fx(dm, 0, "heat", ".bolt_damage_mult", 1.0), 1.15)
		and is_equal_approx(ValleySpellCaster.sk_school_fx(dm, 0, "water", ".bolt_damage_mult", 1.0), 1.0)
		and is_equal_approx(ValleySpellCaster.sk_school_fx(_other("elements_1b"), 0, "heat", ".bolt_damage_mult", 1.0), 1.0),
		"elements.backlash_mult / bolt_damage_mult: a Storm's overspend x0.7, a Flame bolt x1.15; Tide and the other sides x1")
	_prove(["elements.backlash_mult", "elements.bolt_damage_mult"])

	# LORE33: Will's comeback.
	var c_rg := _caster_with(_with("mysteries_1b"))
	var c_wt := _caster_with(_with("mysteries_2b"))
	var c_wtf := _caster_with(_other("mysteries_2b"))
	var gain := func(c: ValleySpellCaster, since: float) -> float:
		var w := c.will_of(7)
		w.cur = 10.0
		w.last_cast = c._will_t - since
		c._regen_will(1.0)
		return float(w.cur) - 10.0
	var g_rg: float = gain.call(c_rg, 10.0)
	var g_no: float = gain.call(c_no, 10.0)
	var w_wt: float = gain.call(c_wt, 1.0)
	var w_wtf: float = gain.call(c_wtf, 1.0)
	var w_no: float = gain.call(c_no, 1.0)
	_gate("LORE33", g_no > 0.0 and is_equal_approx(g_rg, g_no * 1.3) and w_wt > 0.0 and w_wtf == 0.0 and w_no == 0.0,
		"mysteries.will_regen_mult x1.3; regen_wait_mult: Will returns 2 s after a cast with Quick Breath, not on the other side or with no book",
		"regen %.3f vs %.3f; 2 s after: %.3f / %.3f / %.3f" % [g_rg, g_no, w_wt, w_wtf, w_no])
	_prove(["mysteries.will_regen_mult", "mysteries.regen_wait_mult"])

	# LORE34: the pool's size.
	var c_pl := _caster_with(_with("mysteries_2a"))
	var c_plf := _caster_with(_other("mysteries_2a"))
	var mx_on := float(c_pl.will_of(7).max)
	var mx_off := float(c_plf.will_of(7).max)
	var mx_no := float(c_no.will_of(7).max)
	c_pl.will_of(7).cur = 10.0
	c_pl.will_of(7).last_cast = c_pl._will_t - 10.0
	c_pl._regen_will(200.0)
	_gate("LORE34", is_equal_approx(mx_on, 74.0 * 1.2) and is_equal_approx(mx_off, 74.0) and is_equal_approx(mx_no, 74.0)
		and is_equal_approx(float(c_pl.will_of(7).cur), mx_on),
		"mysteries.will_pool_mult: the Will pool holds a fifth more (88.8) and fills to it; other side and no book 74",
		"%.1f / %.1f / %.1f filled %.1f" % [mx_on, mx_off, mx_no, float(c_pl.will_of(7).cur)])
	_prove(["mysteries.will_pool_mult"])

	for c: ValleySpellCaster in [c_el, c_my, c_no, c_ov, c_ovf, c_rg, c_wt, c_wtf, c_pl, c_plf]:
		c.free()

	# LORE35
	var b := SkillBook.new()
	b.load_data()
	var missing: Array[String] = []
	for k: Variant in b.effect_keys:
		var sk := String(k).get_slice(".", 0)
		if sk in ["medicine", "stewardship", "elements", "mysteries"] and not proven.has(String(k)) \
				and not String(k).contains(".act_"):          # an act moves no number: proven in test_sk_acts_rules.gd and test_sk_acts.gd
			missing.append(String(k))
	_gate("LORE35", missing.is_empty() and proven.size() >= 20, "every lore key is proven at its consumer", "%d proven, missing %s" % [proven.size(), str(missing)])
