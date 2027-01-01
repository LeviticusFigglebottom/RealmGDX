extends SceneTree
## Cloud X, docs/cloud/x/LIFE_GAPS.md plan 1: a loyal companion is felt. From New Journey, by player commands (walk by
## LifeJourney's steps, E, the cards' buttons, the block action, quick save and quick load):
##   LB1  Alden earned by a gift of grain and asked; a second gift the same day pays approval, a third adds nothing and
##        the player is told why; his card does not claim a bond yet
##   LB2  the gift of the next day makes him loyal: his card says the bond is felt now, in the catalogue's words
##   LB3  F5/F9 (after the roster's copy of the perk is given its old untrue words, as an old save has it): loyal, the
##        day's kindness still counted, the card's words are the catalogue's
##   LB4  at the crag, with Alden holding near: the skirmisher's light blow on the guard costs stamina x0.85 a point
##   LB5  the same man's light blow with Alden holding 20 m off costs the whole
##   LB6  planted fault: bond_mods gives its input back: LB4's rule is red
##   LB7  planted fault: the distance is not asked: LB5's rule is red
##   LB8  the others, cheaper: they are taken on and made loyal in the model (marked "stand-in"), stand beside the
##        player as bodies, and each effect is measured at its own consumer: Bram's poise, Maren's wind, Vespera's stab
##        and coin, Torin's draw, a sworn notable's and Hilda's poise break, the cap; each is gone when they are far
##   LB9  a perk is not felt from a companion who is down; an untrained, unarmed hand (no mods) still gets one
##   LB10 0 orphan nodes
## Stand-ins, said here: the crag's other two men are kept off the field so one man's blows are compared; the hero's
## health is topped up between blows and he is not let turn to his buckler; the party, the bow and the walk home of LB8.
##
## Run: godot --headless --path game --script res://tests/life/test_life_bond.gd

const LJ := preload("res://tests/life/life_journey.gd")
const FOE := "bandit_skirmisher"
const OLD_WORDS := "Block stamina -15%, guard poise +20% when fighting beside Alden"

var checks := 0
var fails := 0
var v: LivingValley = null
var life: ValleyCompanionLife = null
var skills: ValleySkillsLife = null
var _blocks: Array = []
var _st := 100.0
var _hits: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _cp() -> CompanionParty:
	return life.party(v)


func _approval(cid := "comp_alden") -> int:
	return int(_cp().get_companion(v.local_slot, cid).get("approval", -999))


func _wb() -> ValleyWarBand:
	return ValleyWarBand.of(v)


func _bind() -> void:
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	skills = ValleyLife.of(v).provider("skills") as ValleySkillsLife


## Lets the skills provider put the mods on the body again (every APPLY_EVERY_S of the valley's clock).
func _reapply() -> void:
	var t := skills.clock_s() + 0.6
	while skills.clock_s() < t:
		await process_frame


# ------------------------------------------------------------------ the town

## Walks round the stalls until one is kept, and buys `n` measures there.
func _buy_grain(n: int) -> bool:
	var dp := v.deeds_presenter
	var places: Object = v.ai_director.residents.get(&"places")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 150000:
		for i in int(places.call(&"anchor_count", "market", "stall_front")):
			var front := dp.stall_front_at(i, v.player_actor.global_position.y)
			var keeper: int = ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), dp.observers(), front, ValleyDeedsPresenter.STALL_REACH_M)
			if keeper == 0:
				continue
			var kp := front
			for o: Dictionary in dp.observers():
				if int(o.id) == keeper:
					kp = o.pos
			await LJ.walk_to(self, v, front + (Vector3(kp.x, front.y, kp.z) - front) * 0.35, 0.0)
			LJ.face(v, kp)
			await _frames(1)
			await LJ.press(self, v, &"interact")
			await _frames(3)
			if Array(LJ.card_ids(v)).has("buy_grain"):
				var had := v.session.surfaces.goods_of(v.local_slot, &"grain")
				for _k in n:
					LJ.press_card(v, "buy_grain")
					await _frames(1)
				dp.close_card()
				await _frames(1)
				return v.session.surfaces.goods_of(v.local_slot, &"grain") == had + n
			dp.close_card()
		await _frames(60)
	return false


## Buys a measure, walks to the granary, E, "deliver". True when the pack's grain went in.
func _give_grain() -> bool:
	if v.session.surfaces.goods_of(v.local_slot, &"grain") <= 0 and not await _buy_grain(1):
		print("  (no grain to be had: purse %d)" % v.session.surfaces.coin_of(v.local_slot))
		return false
	await LJ.walk_to(self, v, ValleyDeeds.GRANARY_POS, 2.0)
	await LJ.press(self, v, &"interact")
	await _frames(2)
	if not LJ.press_card(v, "deliver"):
		print("  (no deliver on the card %s)" % str(LJ.card_ids(v)))
		return false
	await _frames(6)
	return v.session.surfaces.goods_of(v.local_slot, &"grain") == 0


func _join(cid: String) -> bool:
	var a := life.candidate_body(cid)
	if a == null:
		return false
	for _try in 4:                        # he stops before them: in the first hours words come a moment later (test_fix_companions)
		await LJ.walk_to(self, v, a.global_position, 1.3)
		var began := Time.get_ticks_msec()
		while String(v.interact_target().get("id", "")) != "comp:ask:" + cid and Time.get_ticks_msec() - began < 1500:
			await process_frame
		if String(v.interact_target().get("id", "")) == "comp:ask:" + cid:
			break
	await LJ.press(self, v, &"interact")
	await _frames(4)
	var ok := LJ.press_card(v, "join")
	if not ok:
		print("  (%s does not join: the key is for %s, the cards %s)" % [cid, str(v.interact_target().get("id", "nothing")), str(LJ.card_ids(v))])
	await _frames(4)
	return ok and not _cp().get_companion(v.local_slot, cid).is_empty()


func _open_card(cid: String) -> Dictionary:
	for _try in 5:
		var a := life._body_actor(v, v.local_slot, cid)
		if a == null:
			return {}
		await LJ.walk_to(self, v, a.global_position, 1.0)
		if String(v.interact_target().get("id", "")) == "comp:card:" + cid:
			await LJ.press(self, v, &"interact")
			await _frames(2)
			return (v.hud_orchestrator.interaction_card as Control).get(&"_spec")
		await _frames(10)
	print("  (E would use %s near %s)" % [str(v.interact_target().get("id", "nothing")), cid])
	return {}


## The card's facts as {k: v}.
func _facts(spec: Dictionary) -> Dictionary:
	var out := {}
	for f: Dictionary in spec.get("facts", []):
		out[String(f["k"])] = String(f["v"])
	return out


func _said(needle: String) -> bool:
	return life.spoken.any(func(e: Dictionary) -> bool: return String(e["line"]).contains(needle))


# ------------------------------------------------------------------ the crag

func _on_hit_taken(info: Dictionary) -> void:
	if not info.has("passed"):
		return                                       # not a blow that stopped on the guard
	var vit := v.player_actor.vitals
	_blocks.append({"foe": String((info.get("attacker") as Node).get(&"encounter_id")) if info.get("attacker") != null else "",
		"heavy": bool(info.heavy), "dmg": float(info.damage), "spent": _st - vit.stamina, "id": String(info.get("attack_id", ""))})


## Holds the guard up against the skirmisher where the player stands until one light blow of his lands on it. Stamina is
## read with the hero rested, so nothing but the blow moves it. {per: stamina a point of damage, ...} ({} = none came).
func _block_one(at: Vector3, label: String) -> Dictionary:
	var enc := v.combat_encounters
	var pa := v.player_actor
	await _reapply()
	_blocks.clear()
	var t0 := skills.clock_s()
	Input.action_press(&"block")
	var out := {}
	while skills.clock_s() - t0 < 90.0 and out.is_empty():
		(enc._targets_by_id[FOE] as Dictionary)["player_blocks"] = 0      # stand-in: he does not turn to his buckler against a guard
		pa.vitals.hp = pa.vitals.max_hp                # stand-in: topped up
		var foe := enc.get_target_status(FOE)
		if not bool(foe.get("alive", true)):
			break
		LJ.face(v, foe["pos"])
		if v.player_ctrl != null:
			v.player_ctrl.cam_yaw = pa.face_yaw + PI
		if Vector2(pa.global_position.x - at.x, pa.global_position.z - at.z).length() > 1.0:
			LJ.stand(v, at, foe["pos"])                 # a blow's push is walked back
		_st = pa.vitals.stamina
		var rested := _st >= pa.vitals.max_stamina - 0.001
		await process_frame
		for b: Dictionary in _blocks:
			if rested and not bool(b["heavy"]) and String(b["foe"]) == FOE and String(b["id"]) == "light_slash":
				out = b.duplicate()
		_blocks.clear()
	Input.action_release(&"block")
	if out.is_empty():
		print("  (%s: no light blow on the guard; he: %s)" % [label, str(enc.get_target_status(FOE)).left(400)])
		return {}
	out["per"] = float(out["spent"]) / float(out["dmg"])
	out["alden_m"] = life._body_actor(v, v.local_slot, "comp_alden").global_position.distance_to(pa.global_position)
	print("  %s: %s" % [label, str(out)])
	return out


func _want() -> float:
	return float(CombatRules.block_cost(1.0, v.player_actor.family, v.player_actor.stance, &"simple", v.player_actor.caught_on()).cost)


func _eased(b: Dictionary) -> bool:
	return not b.is_empty() and absf(float(b["per"]) / _want() - 0.85) < 0.01


func _full(b: Dictionary) -> bool:
	return not b.is_empty() and absf(float(b["per"]) / _want() - 1.0) < 0.01


# ------------------------------------------------------------------ the others

## Stand-in: `ids` are the party now, loyal, their bodies `off` metres from the player.
func _party_of(ids: Array, off: float) -> void:
	var cp := _cp()
	var slot := v.local_slot
	cp.recruit_gate = Callable()
	for m: Dictionary in cp.get_party(slot):
		cp.dismiss_companion(slot, String(m["companion_id"]))
	await _frames(3)
	for cid: String in ids:
		cp.recruit_companion(slot, cid)
	var sd := cp.to_slot_save_dict(slot)
	for m: Dictionary in sd["roster"]:
		m["approval"] = 75
	if not bool(cp.from_slot_save_dict(slot, sd).get("ok", false)):
		print("  (stand-in party refused)")
	_wb().muster_companions(slot)
	await _frames(3)
	_place(ids, off)
	await _reapply()


## Puts them `off` metres away and keeps them there (the order to hold, given where they stand).
func _place(ids: Array, off: float) -> void:
	var p := v.player_actor.global_position
	var i := 0
	for cid: String in ids:
		var ang := PI + float(i) * 0.5
		var at := p + Vector3(sin(ang), 0.0, cos(ang)) * off
		_wb().spawn_member_at(v.local_slot, cid, at, 0.0)
		i += 1


func _poise_lost() -> float:
	var pa := v.player_actor
	pa.vitals.poise = pa.vitals.max_poise
	pa.vitals.hp = pa.vitals.max_hp
	pa.fsm.revive()
	pa.receive_hit({attacker = null, attacker_id = 0, target = pa, target_id = pa.actor_id, zone = &"torso", push = Vector3.FORWARD,
		dir = Vector3.FORWARD, kind = &"swing", swing = &"right", style = &"simple", family = &"blade", heavy = false, damage = 1.0,
		knock = 0.0, poise = 10.0, point = pa.global_position + Vector3.UP, dtype = "cut"})
	return pa.vitals.max_poise - pa.vitals.poise


func _wind_back() -> float:
	var vit := v.player_actor.vitals
	vit.stamina = 10.0
	vit.winded = 0.0
	vit._since_spend = 9.0
	v.player_actor.tick(0.05)
	return vit.stamina - 10.0


func _run() -> void:
	var base := _orphans()
	var j: Dictionary = await LJ.begin(self, "life_bond")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("LB0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j, base)
		return
	_bind()
	await _frames(40)
	var slot := v.local_slot

	# LB1: day one.
	var g1 := await _give_grain()
	var earned := _cp().terms_earned(slot, "comp_alden") != ""
	var joined := await _join("comp_alden")
	var a0 := _approval()
	var facts0 := _facts(await _open_card("comp_alden"))
	LJ.press_card(v, "leave")
	await _frames(1)
	var g2 := await _give_grain()
	var a1 := _approval()
	var g3 := await _give_grain()
	var a2 := _approval()
	_gate("LB1", g1 and earned and joined and a0 == 25 and g2 and a1 > a0 and a1 < 70 and g3 and a2 == a1 and _said("counts once a day")
		and String(facts0.get("Bond", "")).contains("once they are loyal"),
		"a gift earns Alden, a second that day pleases him, a third adds nothing and the player is told", "approval %d -> %d -> %d | %s" % [a0, a1, a2, str(facts0.get("Bond", ""))])

	# LB2: the next day.
	var n := 0
	while n < 3 and not await _sleep():
		n += 1
	var g4 := await _give_grain()
	var a3 := _approval()
	var facts := _facts(await _open_card("comp_alden"))
	LJ.press_card(v, "leave")
	await _frames(1)
	var words := String((_cp().catalog["comp_alden"]["loyalty_perk"] as Dictionary)["desc"])
	_gate("LB2", g4 and a3 >= 70 and String(facts.get("Bond", "")).contains("felt now") and String(facts.get("What it gives", "")) == words
		and _said(words), "a gift the next day makes him loyal; his card says the bond is felt and what it gives", "approval %d | %s" % [a3, str(facts)])

	# LB3: an old roster's words, then F5 / F9.
	for m: Dictionary in _cp()._slots[slot]["roster"]:
		(m["loyalty_perk"] as Dictionary)["desc"] = OLD_WORDS
	await LJ.press(self, v, &"quick_save")
	await _frames(4)
	var counted: Dictionary = _cp().get_companion(slot, "comp_alden").get("deeds_today", {})
	_cp().dismiss_companion(slot, "comp_alden")            # something for the load to undo
	await _frames(4)
	await LJ.press(self, v, &"quick_load")
	await _frames(40)
	_bind()
	var back: Dictionary = _cp().get_companion(slot, "comp_alden")
	var facts2 := _facts(await _open_card("comp_alden"))
	LJ.press_card(v, "leave")
	await _reapply()
	var again := _cp().apply_deed(slot, "help_poor", 1.0, {"tick": int(counted.get("day", 0)) * 1440 + 700})
	_gate("LB3", int(back.get("approval", 0)) == a3 and not counted.is_empty() and str(back.get("deeds_today", {})) == str(counted)
		and (again.get("repeats", []) as Array).size() == 1 and _approval() == a3 and String(facts2.get("What it gives", "")) == words
		and is_equal_approx(float(v.player_actor.skill_mods.get("block_stamina_mult", 1.0)), 0.85),
		"quick load keeps the bond, the day's kindness and the true words", "%s | %s" % [str(counted), str(facts2.get("What it gives", ""))])
	# A save from before this change has no deeds_today; a broken one is refused.
	var old := _cp().to_slot_save_dict(slot)
	for m: Dictionary in old["roster"]:
		m.erase("deeds_today")
	var probe := CompanionParty.new(1)
	var ok_old := bool(probe.from_slot_save_dict(slot, old).get("ok", false))
	old["roster"][0]["deeds_today"] = {"day": "x", "kinds": []}
	_gate("LB3b", ok_old and not bool(probe.from_slot_save_dict(slot, old).get("ok", true)), "a roster without the day's list loads; a malformed one is refused")

	await _crag(slot)
	await _others(slot)
	await _end(j, base)


func _sleep() -> bool:
	return await LJ.stand_for_rest(self, v) and await _e_and_sleep()


func _e_and_sleep() -> bool:
	await LJ.press(self, v, &"interact")
	var ok := await LJ.answer_inn(self, v)
	await _frames(10)
	return ok


func _crag(slot: int) -> void:
	var enc := v.combat_encounters
	v.player_actor.hit_taken.connect(_on_hit_taken)
	for f: Dictionary in enc._fighters:
		if String(f["kind"]) == "bandit" and String(f["id"]) != FOE:
			f["present"] = false                        # stand-in: one man's blows are compared
	var home: Vector3 = enc._bandit_home
	var town := v.player_actor.global_position
	var out := Vector3(town.x - home.x, 0.0, town.z - home.z).normalized()
	var post := home + out * 33.0                         # Alden's place, out of the crag men's sight
	var near := home + out * 26.0
	var far := home + out * 9.0
	await LJ.walk_to(self, v, post, 0.0)
	await _frames(60)
	var card := await _open_card("comp_alden")
	await LJ.walk_to(self, v, post, 0.0)
	var held := not card.is_empty() and LJ.press_card(v, "hold")
	await _frames(30)
	# In sight of the skirmisher, then back to where he is to be met.
	await LJ.walk_to(self, v, home + out * 14.0, 0.0)
	await _frames(20)
	await LJ.walk_to(self, v, near, 0.0)
	var b4 := await _block_one(near, "Alden near")
	_gate("LB4", held and _eased(b4), "with Alden near, a light blow on the guard costs x0.85 stamina a point", "want %.3f x0.85, %s" % [_want(), str(b4)])

	skills.bond_fn = func(_c: Variant, _w: Variant, _s: int, mods: Dictionary) -> Dictionary: return mods
	var b6 := await _block_one(near, "fault: the bond gives nothing")
	if b6.is_empty():                      # he never came into reach (still "chase" after 90 s): the player steps out and back
		await LJ.walk_to(self, v, far, 0.0)
		await LJ.walk_to(self, v, near, 0.0)
		b6 = await _block_one(near, "fault: the bond gives nothing, again")
	_gate("LB6", not b6.is_empty() and not _eased(b6), "planted fault caught: bond_mods gives its input back", str(b6))
	skills.bond_fn = ValleyCompanionLife.bond_mods

	await LJ.walk_to(self, v, far, 0.0)
	var b5 := await _block_one(far, "Alden far")
	_gate("LB5", _full(b5) and float(b5.get("alden_m", 0.0)) >= 20.0, "with Alden 20 m off the same man's light blow costs the whole", str(b5))

	skills.bond_fn = func(c: Variant, w: Variant, s: int, mods: Dictionary) -> Dictionary: return ValleyCompanionLife.bond_mods(c, w, s, mods, INF)
	var b7 := await _block_one(far, "fault: distance not asked")
	_gate("LB7", not b7.is_empty() and not _full(b7), "planted fault caught: the distance is not asked", str(b7))
	skills.bond_fn = ValleyCompanionLife.bond_mods
	v.player_actor.hit_taken.disconnect(_on_hit_taken)


func _others(slot: int) -> void:
	var pa := v.player_actor
	var enc := v.combat_encounters
	var post: Vector3 = enc.get_target_status("dummy_timber").get("pos")
	var p_yaw := float((enc._targets_by_id["dummy_timber"] as Dictionary).get("yaw", 0.0))
	LJ.stand(v, post - Vector3(sin(p_yaw), 0.0, cos(p_yaw)) * 1.3, post)      # behind the post (stand-in for the walk home)
	_wb().shout(slot, "hold")
	await _frames(30)
	var ids := ["comp_bram", "comp_maren", "comp_vespera"]
	var eco := ValleyEconomyBinding.of(v)
	var hoard := {"ok": true, "coin_cp": 100, "items": [], "commodities": [], "occupant_id": "test"}
	var drop := {"id": "bond_test", "source_id": "bond_test", "name": "A fallen outlaw", "archetype": "falchion", "material_tier": "iron"}
	await LJ.press(self, v, &"weapon_slot_2")                                  # the dagger
	var got := {}
	for where: String in ["near", "far"]:
		await _party_of(ids, 4.0 if where == "near" else 25.0)
		got[where] = {"poise": _poise_lost(), "wind": _wind_back(), "hoard": int(eco.award_hoard_result(slot, hoard)["coin_cp"]),
			"body": int((eco.award_bandit_loot(slot, drop)["hoard"] as Dictionary)["coin_cp"]), "stab": await _stab(post)}
	var a: Dictionary = got["near"]
	var b: Dictionary = got["far"]
	print("  near %s\n  far  %s" % [str(a), str(b)])
	_gate("LB8a", absf(float(a["poise"]) / float(b["poise"]) - 0.75) < 0.01, "Bram near: a blow taken shakes a quarter less poise", "%.2f of %.2f" % [a["poise"], b["poise"]])
	_gate("LB8b", absf(float(a["wind"]) / float(b["wind"]) - 1.18) < 0.01, "Maren near: stamina comes back x1.18", "%.3f of %.3f" % [a["wind"], b["wind"]])
	_gate("LB8c", int(a["hoard"]) == 120 and int(b["hoard"]) == 100 and int(a["body"]) == roundi(float(b["body"]) * 1.2) and int(a["body"]) > int(b["body"]),
		"Vespera near: a fifth more coin, in a hoard and on a body", "hoard %d/%d body %d/%d" % [a["hoard"], b["hoard"], a["body"], b["body"]])
	_gate("LB8d", float(b["stab"]) > 0.0 and absf(float(a["stab"]) / float(b["stab"]) - 1.25) < 0.02, "Vespera near: a stab in the back bites x1.25", "%.2f of %.2f" % [a["stab"], b["stab"]])

	# LB9: Bram knocked down where he stands gives nothing; up again he does. An empty hand has no mods of its own.
	await _party_of(ids, 4.0)
	var body := life._body_actor(v, slot, "comp_bram")
	var bare := ValleyCompanionLife.bond_mods(_cp(), _wb(), slot, {})
	var up := ValleyCompanionLife.beside(_wb(), slot, "comp_bram")
	body._down(Vector3.FORWARD)
	var down := ValleyCompanionLife.bond_mods(_cp(), _wb(), slot, {})
	_gate("LB9", up and bare.has("poise_taken_mult") and not down.has("poise_taken_mult") and down.has("stamina_regen_mult"),
		"a companion who is down gives nothing; the others still do; no weapon mods are needed", "%s -> %s" % [str(bare), str(down)])

	# Torin's draw, a notable's and Hilda's poise break.
	var sworn := ""
	for k: String in _cp().catalog:
		if k.begins_with("chron_person_") and sworn == "":
			sworn = k
	var trio := ["comp_torin", "comp_hilda", sworn]
	v.action_equip_weapon_in_slot(v.weapon_loadout.get_active_slot(), "recurve_bow")      # stand-in: a bow put in hand
	await _reapply()
	var bow := "bow in hand" if String(pa.skill_mods.get("family", "")) == "ranged" else ""
	await _party_of(trio, 4.0)
	var d_near := pa.fsm.draw_speed_mult
	var m_near: Dictionary = pa.skill_mods.duplicate()
	await _party_of(trio, 25.0)
	var d_far := pa.fsm.draw_speed_mult
	var m_far: Dictionary = pa.skill_mods.duplicate()
	_gate("LB8e", bow != "" and absf(d_near / d_far - 1.15) < 0.01, "Torin near: the bow is drawn x1.15 faster", "%s %.3f of %.3f" % [bow, d_near, d_far])
	_gate("LB8f", sworn != "" and absf(float(m_near.get("poise_mult", 0.0)) / float(m_far.get("poise_mult", 1.0)) - 1.15) < 0.01,
		"a sworn notable near: any weapon breaks x1.15 poise, Hilda's needs a heavy one", "%s of %s" % [str(m_near.get("poise_mult")), str(m_far.get("poise_mult"))])
	await _party_of(["comp_hilda"], 4.0)
	var hv := ValleyCompanionLife.bond_mods(_cp(), _wb(), slot, {"family": "heavy", "poise_mult": 1.0})
	var cap := ValleyCompanionLife.bond_mods(_cp(), _wb(), slot, {"family": "heavy", "poise_mult": 1.7})
	var bl := ValleyCompanionLife.bond_mods(_cp(), _wb(), slot, {"family": "blade", "poise_mult": 1.0})
	_gate("LB8g", is_equal_approx(float(hv["poise_mult"]), 1.2) and is_equal_approx(float(cap["poise_mult"]), float(WeaponSkills.FELT_CAPS["poise_mult_max"]))
		and is_equal_approx(float(bl["poise_mult"]), 1.0), "Hilda near: a heavy weapon breaks x1.2 poise, never past the cap", "%s %s %s" % [hv, cap, bl])


## One stab of the dagger into the post's back; the damage the encounter reports.
func _stab(post: Vector3) -> float:
	var pa := v.player_actor
	_hits.clear()
	var cb := func(h: Dictionary) -> void: _hits.append(h)
	v.combat_encounters.combat_hit.connect(cb)
	pa.vitals.reset()
	pa.fsm.revive()
	await _frames(20)
	v.weapon_loadout.reset_combo()                    # the same step of the chain both times
	LJ.face(v, post)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = pa.face_yaw + PI
		v.player_ctrl.cam_pitch = 0.0
	await _frames(3)
	Input.action_press(&"attack")
	await _frames(3)
	Input.action_release(&"attack")
	await _frames(45)
	v.combat_encounters.combat_hit.disconnect(cb)
	if _hits.is_empty() or not bool(v.last_melee_swing.get("backstab", false)):
		print("  (no stab in the back: %s)" % str(v.last_melee_swing))
		return 0.0
	print("  stab: %s" % str(_hits[0]).left(260))
	return float((_hits[0] as Dictionary).get("damage", 0.0))


func _end(j: Dictionary, base: int) -> void:
	life = null
	skills = null
	v = null
	await LJ.finish(self, j)
	await _frames(4)
	var d := _orphans() - base
	_gate("LB10", d <= 0, "0 orphan nodes after the valley is torn down", "delta=%d" % d)
	print("LIFE BOND: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
