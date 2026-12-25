extends SceneTree
## Cloud SK: the skill trees lived in the walked valley, from New Journey, by player commands only (walk, face, attack,
## weapon slot, interact, the Flagon's rest, the cards' buttons, quick save / quick load).
##   TR1  the start is put in the book once: the creator's blade (25) carries over with its older perk as the tier's
##        choice, and WeaponSkills counts that perk only because the tree chose it
##   TR2  learning by doing: dagger blows on the yard's post raise the tree's short-blade XP (through WeaponSkills, so
##        the dummy rules hold)
##   TR3  a tier opening is told once and quietly (one toast line, no flood)  [short blades seeded to 24 to save time]
##   TR4  planted fault: a rest at the Flagon opens the choice card; "Decide later" chooses nothing
##   TR5  the next rest's card: pressing a perk's button chooses it; the card moves on or closes
##   TR5b character levels give focus points; by the fire, after the waiting perk, they go into the skill practised
##        most  [XP given and short blades brought to their next tier: points alone open no card]
##   TR6  the drill-master unlearns the blade's choice: the price is paid, a day of practice is lost (never below the
##        tier's own level, so the choice stays open), the older perk stops counting and the felt reach drops
##   TR7  the screen model: every skill has a card; the next choice is the blade's tier; what changed says why
##   TR8  quick save, a choice, quick load: the book is back as saved (hash)
##   TR9  zero orphan nodes
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_trees_live.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var _base_orphans := 0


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


func _look(v: LivingValley, at: Vector3) -> void:
	LJ.face(v, at)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
		v.player_ctrl.cam_pitch = 0.0
	await _frames(3)


func _swing(v: LivingValley) -> void:
	var n := 0
	while v.player_actor.vitals.stamina < v.player_actor.vitals.max_stamina - 0.001 and n < 900:
		await process_frame
		n += 1
	await _frames(20)
	Input.action_press(&"attack")
	await _frames(3)
	Input.action_release(&"attack")
	await _frames(45)


## Waits (up to n frames) for the interaction card to show choices: the trees answer a night at their next tick.
func _wait_card(v: LivingValley, n := 90) -> PackedStringArray:
	for _i in n:
		var ids := LJ.card_ids(v)
		if not ids.is_empty():
			return ids
		await process_frame
	return LJ.card_ids(v)


func _wait_toasts(sk: ValleySkillBookLife, max_frames := 900) -> void:
	var n := 0
	while sk.pending_toasts() > 0 and n < max_frames:
		await process_frame
		n += 1


func _run() -> void:
	await _frames(2)
	_base_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "sk_trees")
	var v: LivingValley = j.get("v")
	_gate("TR0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	var slot := v.local_slot
	await _frames(20)
	var sk := ValleySkillBookLife.of(v)
	var b: SkillBook = sk.book() if sk != null else null
	var ws := v.session.progression.weapon_skills

	# ---- TR1
	var t1 := b.chosen(slot, "blade", 1) if b != null else ""
	_gate("TR1", b != null and b.is_seeded(slot) and b.level(slot, "blade") == int(ws.get_skill(slot, "blade").get("level", -1))
		and t1 != "" and String(b.perks[t1].get("legacy", "")) == "blade_25" and ws.has_perk(slot, "blade_25")
		and ws.perk_gate.is_valid(),
		"the start is in the book once; the blade's older perk is the tier's choice and counts through the tree",
		"blade %d / ws %d t1=%s" % [b.level(slot, "blade") if b else -1, int(ws.get_skill(slot, "blade").get("level", -1)), t1])

	# ---- TR2: dagger blows on the post
	var post: Vector3 = v.combat_encounters.get_target_status("dummy_timber").get("pos")
	await LJ.walk_to(self, v, post, 1.3)
	await LJ.press(self, v, &"weapon_slot_2")
	await _frames(20)
	await _look(v, post)
	var sx0 := b.xp(slot, "short")
	await _swing(v)
	await _swing(v)
	var sx1 := b.xp(slot, "short")
	_gate("TR2", sx1 > sx0, "dagger blows raise the tree's short blades (through WeaponSkills)", "xp %.1f -> %.1f" % [sx0, sx1])

	# ---- TR3: a tier opens, told once
	await _wait_toasts(sk)
	var log0 := sk.toast_log.size()
	b.seed_slot(slot, {"levels": {"short": 24}})
	b.state(slot)["xp"]["short"] = float(b.total_xp_for(25)) - 1.0
	var tries := 0
	while b.level(slot, "short") < 25 and tries < 6:
		await _look(v, post)
		await _swing(v)
		tries += 1
	await _wait_toasts(sk)
	var new_lines := sk.toast_log.slice(log0)
	var tier_lines := new_lines.filter(func(l: String) -> bool: return l.contains("choose"))
	_gate("TR3", b.level(slot, "short") >= 25 and tier_lines.size() == 1 and new_lines.size() <= 3,
		"short blades reach 25: one line tells a choice is open, no flood", str(new_lines))

	# ---- TR4: rest, decide later (planted fault)
	var pend0 := b.pending(slot).size()
	v.action_rest_tavern()
	var ids := await _wait_card(v)
	var a_id := "perk:" + String(b.pair("short", 1)[0])
	var b_id := "perk:" + String(b.pair("short", 1)[1])
	var has_both := ids.has(a_id) and ids.has(b_id) and ids.has("later")
	LJ.press_card(v, "later")
	await _frames(5)
	_gate("TR4", pend0 >= 1 and has_both and b.chosen(slot, "short", 1) == "" and LJ.card_ids(v).is_empty(),
		"a rest opens the choice card; decide later chooses nothing", "pending %d ids %s" % [pend0, str(ids)])

	# ---- TR5: rest again, choose side b
	v.action_rest_tavern()
	await _wait_card(v)
	var pressed := LJ.press_card(v, b_id)
	await _frames(5)
	_gate("TR5", pressed and b.chosen(slot, "short", 1) == b_id.trim_prefix("perk:"),
		"the next rest's card: the perk's button chooses it", "chosen %s" % b.chosen(slot, "short", 1))
	if not LJ.card_ids(v).is_empty():
		LJ.press_card(v, "later")
		await _frames(5)

	# ---- TR5b: free points by the fire  [a day of practice given as XP to save time]
	var cl0 := b.char_level(slot)
	b.practise(slot, "short", 6000.0, "weapon_hit")
	# Points alone open no card after a night (they follow a waiting perk): bring short blades to their next tier too.
	var nxt := (b.level(slot, "short") / b.tier_step() + 1) * b.tier_step()
	b.state(slot)["xp"]["short"] = float(b.total_xp_for(nxt)) - 1.0
	b.practise(slot, "short", 400.0, "weapon_hit")
	var pts: Dictionary = b.free_points(slot)
	var top := sk.practised_skills(1)
	var f0 := b.focus(slot, top[0]) if not top.is_empty() else -1
	v.action_rest_tavern()
	var pids := await _wait_card(v)
	var guard := 0
	while guard < 8 and not pids.has("focus:" + (top[0] if not top.is_empty() else "")):
		guard += 1
		var perk_ids := Array(pids).filter(func(x: String) -> bool: return x.begins_with("perk:"))
		if not perk_ids.is_empty():
			LJ.press_card(v, String(perk_ids[0]))   # waiting perk choices come first; take side a and go on
			await _frames(5)
		else:
			v.action_rest_tavern()
			await _wait_card(v)
		pids = LJ.card_ids(v)
	var pressed_f := not top.is_empty() and LJ.press_card(v, "focus:" + top[0])
	await _frames(5)
	_gate("TR5b", b.char_level(slot) > cl0 and int(pts["focus"]) > 0 and pressed_f and b.focus(slot, top[0]) == f0 + 1
		and int(b.free_points(slot)["focus"]) == int(pts["focus"]) - 1,
		"character levels give focus; by the fire it goes into the skill practised most",
		"level %d->%d pts %s top %s focus %d->%d ids %s" % [cl0, b.char_level(slot), str(pts), str(top), f0, b.focus(slot, top[0]) if not top.is_empty() else -1, str(pids)])
	while not LJ.card_ids(v).is_empty():
		LJ.press_card(v, "later")
		await _frames(5)

	# ---- TR6: the drill-master unlearns the blade's tier 1
	await LJ.press(self, v, &"weapon_slot_1")
	await _frames(20)
	var reach0 := float(v.player_actor.skill_mods.get("reach_add_m", 0.0))
	var sl := ValleyLife.of(v).provider("skills") as ValleySkillsLife
	var tp := sl.trainer_pos(v)
	await LJ.walk_to(self, v, tp, 1.4)
	await _look(v, tp)
	var coin0 := int(v.session.surfaces.coin_of(slot))
	var bx0 := b.xp(slot, "blade")
	await LJ.press(self, v, &"interact")
	await _frames(6)
	var un_id := "sk:unpick:blade:1"
	var offered := LJ.card_ids(v).has(un_id)
	LJ.press_card(v, un_id)
	await _frames(20)
	var reach1 := float(v.player_actor.skill_mods.get("reach_add_m", 0.0))
	var price := b.unpick_price(1)
	_gate("TR6", offered and b.chosen(slot, "blade", 1) == "" and not ws.has_perk(slot, "blade_25")
		and int(v.session.surfaces.coin_of(slot)) == coin0 - price
		and is_equal_approx(b.xp(slot, "blade"), maxf(float(b.total_xp_for(b.tier_step())), bx0 - float(b.rules["unpick"]["day_xp"]))) and reach1 < reach0
		and b.pending(slot).any(func(p: Dictionary) -> bool: return String(p["skill"]) == "blade" and int(p["tier"]) == 1),
		"the drill-master unlearns the blade's choice: paid, a day of practice lost, the older perk off, the tier waits",
		"offered %s coin %d->%d (price %d) xp %.0f->%.0f reach %.2f->%.2f" % [str(offered), coin0, int(v.session.surfaces.coin_of(slot)), price, bx0, b.xp(slot, "blade"), reach0, reach1])
	LJ.press_card(v, "leave")
	await _frames(5)

	# ---- TR7: the screen model
	var m := SkillTreeModel.new(v.session, slot)
	var snap := m.snapshot()
	var rec: Array = snap["recent"]
	_gate("TR7", (snap["skills"] as Array).size() == b.skill_order.size() and (snap["attributes"] as Array).size() == 6
		and String((snap["next_choice"] as Dictionary).get("skill", "")) != "" and m.tree("blade").size() == b.tier_count()
		and rec.size() > 0 and String((rec[0] as Dictionary).get("kind", "")) in ["unpicked", "chosen", "level"],
		"the screen model: every skill, six attributes, the next choice, the blade's ten tiers, what changed",
		"next %s recent0 %s" % [str(snap["next_choice"].get("skill", "")), str(rec[0]) if rec.size() > 0 else "-"])

	# ---- TR8: save, choose, load
	await LJ.press(self, v, &"quick_save")
	await _frames(4)
	var h_saved := b.slot_hash(slot)
	var d_saved := b.to_dict(slot)
	b.choose(slot, "blade", 1, "b")
	var h_changed := b.slot_hash(slot)
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	sk = ValleySkillBookLife.of(v)
	var b2: SkillBook = SkillBook.of(v.session)
	_gate("TR8", h_changed != h_saved and b2 != null and b2.slot_hash(slot) == h_saved and b2.chosen(slot, "blade", 1) == "",
		"quick load puts the book back as saved", "%s / %s differ: %s" % [h_saved.substr(0, 10), b2.slot_hash(slot).substr(0, 10) if b2 else "-", _diff(d_saved, b2.to_dict(slot) if b2 else {})])

	await _end(j)


func _diff(a: Dictionary, c: Dictionary) -> String:
	var out: Array[String] = []
	for k: Variant in a:
		if str(a[k]) != str(c.get(k)):
			out.append("%s: %s vs %s" % [str(k), str(a[k]).left(80), str(c.get(k)).left(80)])
	return "; ".join(out)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	await _frames(10)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _base_orphans
	_gate("TR9", orphans <= 0, "zero orphan nodes", "%d" % orphans)
	print("SK trees live: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
