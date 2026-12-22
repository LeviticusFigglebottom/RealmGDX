extends SceneTree
## Cloud SK part might: blade, heavy and polearm lived from New Journey, by player commands only (walk, face, the
## attack / interact / quick save / quick load actions, the interaction card's buttons). Pure proofs of every key at
## its consumer are in test_sk_might_keys.gd; this is the live path.
##   MIGHT0  New Journey boots the valley; the might trees are in the book
##   MIGHT1  blade (a): the drill-master's lesson (E, the card's lesson button) raises the tree's blade XP
##           (WeaponSkills.use_recorded -> weapon_hit:blade)
##   MIGHT2  heavy (a): E at the yard's armory rack until an axe is in hand; attack on the timber post raises heavy XP
##   MIGHT3  polearm (a): the rack again until a spear is in hand; attack on the post raises polearm XP
##   MIGHT4  (b) the levels are seeded near the tiers to save time (blade 200, heavy 75, polearm 25; book.seed_slot,
##           said here), a quick save is made; a night's rest at the Flagon (E at its door) opens the choice card, and
##           its buttons choose blade 2a..8a, heavy 1b..3b and polearm 1a
##   MIGHT5  (d) planted fault for polearm: with polearm_1a (the other side) the spear's blow on the post carries no
##           shove, and no damage multiplier (the blade's and heavy's perks do not leak to a spear)
##   MIGHT6  (c) blade: the rack back to a sword; the blow on the post carries blade.damage_mult 1.1 (blade_8a) at
##           the consumer, and the body's felt poise carries blade_7a
##   MIGHT7  (c) heavy: the rack to the battle axe; the blow carries heavy.damage_mult 1.12 (heavy_3b), stagger_add_s
##           0.35 (heavy_1b) and kill_stamina 15 (heavy_2b)
##   MIGHT8  (c) polearm: quick load undoes the choices; a second rest's card chooses polearm_1b; the spear's blow
##           carries polearm.shove_m 0.45
##   MIGHT9  save/load: quick save, quick load: the choices are kept (polearm_1b, blade_8a, heavy_3b) and the spear's
##           blow still carries the shove
##   MIGHT10 zero orphan nodes after the launcher is torn down
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_might.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var _base_orphans := 0
var v: LivingValley = null
var slot := 0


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


func _book() -> SkillBook:
	var sbl := ValleySkillBookLife.of(v)
	return sbl.book() if sbl != null else null


func _look(at: Vector3) -> void:
	LJ.face(v, at)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
		v.player_ctrl.cam_pitch = 0.0
	await _frames(3)


## Waits for full stamina, then one press of attack; returns the encounters' last hit (with the tree's "sk" numbers).
func _swing() -> Dictionary:
	var n := 0
	while v.player_actor.vitals.stamina < v.player_actor.vitals.max_stamina - 0.001 and n < 900:
		await process_frame
		n += 1
	await _frames(20)
	var seq0 := int(v.combat_encounters._hit_seq)
	Input.action_press(&"attack")
	await _frames(3)
	Input.action_release(&"attack")
	await _frames(45)
	if int(v.combat_encounters._hit_seq) == seq0:
		return {}
	return v.combat_encounters._last_hit_event.duplicate(true)


## Swings at the timber post until one blow lands (at most 4 tries); returns that hit.
func _hit_post() -> Dictionary:
	var post: Vector3 = v.combat_encounters.get_target_status("dummy_timber").get("pos")
	await LJ.walk_to(self, v, post, 1.3)
	await _look(post)
	for _i in 4:
		var h := await _swing()
		if not h.is_empty() and String(h.get("target_id", "")) == "dummy_timber":
			return h
	return {}


func _arch() -> String:
	return String(v.weapon_loadout.get_active_loadout().get("archetype", ""))


## E at the yard's armory rack until `arch` is in hand (each press takes the next weapon from the rack).
func _rack_to(arch: String) -> bool:
	var rack: Vector3 = v.combat_encounters._armory_rack_pos
	await LJ.walk_to(self, v, rack, 1.4)
	await _look(rack)
	for _i in 14:
		if _arch() == arch:
			break
		await LJ.press(self, v, &"interact")
		await _frames(3)
		if not LJ.card_ids(v).is_empty():
			LJ.press_card(v, "leave")
			await _frames(2)
	await _frames(10)
	return _arch() == arch


func _rest() -> bool:
	var s := v.session
	var r0 := int(s.surfaces.player_state(slot).get("rest_count", 0))
	var e2 := FlagonDoor.of(v).entry()
	var spot: Vector3 = (e2["door"] as Vector3) + (e2["out_dir"] as Vector3) * 2.4
	await LJ.walk_to(self, v, spot, 0.0)
	await LJ.press(self, v, &"interact")
	await _frames(20)
	return int(s.surfaces.player_state(slot).get("rest_count", 0)) > r0


## Presses the choice card's button for each perk in order (the card shows the lowest waiting tier first).
func _choose(perk_ids: Array) -> Dictionary:
	var sbl := ValleySkillBookLife.of(v)
	var out := {"pressed": 0, "missed": []}
	for pid: Variant in perk_ids:
		var t_end := Time.get_ticks_msec() + 5000
		while not LJ.card_ids(v).has("perk:" + String(pid)) and Time.get_ticks_msec() < t_end:
			await process_frame
		if LJ.press_card(v, "perk:" + String(pid)):
			out["pressed"] = int(out["pressed"]) + 1
		else:
			(out["missed"] as Array).append("%s (card %s, last %s)" % [pid, str(LJ.card_ids(v)), str(sbl.last_card)])
		await _frames(2)
	return out


func _quick(action: StringName) -> void:
	await LJ.press(self, v, action)
	await _frames(30)


func _run() -> void:
	await _frames(2)
	_base_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "sk_might")
	v = j.get("v")
	var ok0 := bool(j.get("ok", false))
	await _frames(20)
	var bk := _book() if ok0 else null
	_gate("MIGHT0", ok0 and bk != null and bk.skills.has("blade") and bk.skills.has("heavy") and bk.skills.has("polearm"),
		"New Journey boots the valley and the might trees are in the book", String(j.get("error", "")))
	if bk == null:
		await _end(j)
		return
	slot = v.local_slot
	var sl := ValleyLife.of(v).provider("skills") as ValleySkillsLife
	var e0 := FlagonDoor.of(v).entry()
	print("INFO places (for the reach doc's photo list): post %s rack %s drill-master %s Ser Aldric %s Flagon rest %s forge %s" % [
		str(v.combat_encounters.get_target_status("dummy_timber").get("pos")), str(v.combat_encounters._armory_rack_pos), str(sl.trainer_pos(v)),
		str(v.combat_encounters.get_target_status("duelist_ser_aldric").get("pos")),
		str((e0["door"] as Vector3) + (e0["out_dir"] as Vector3) * 2.4) if e0.has("door") else "?", str(v.world.smithy_pos)])

	# ---- MIGHT1 blade (a): a lesson from the drill-master
	await LJ.press(self, v, &"weapon_slot_1")
	await _frames(10)
	var bx0 := bk.xp(slot, "blade")
	await LJ.walk_to(self, v, sl.trainer_pos(v), 1.2)
	await LJ.press(self, v, &"interact")
	var lesson_ok := LJ.press_card(v, "lesson_blade")
	await _frames(4)
	LJ.press_card(v, "leave")
	await _frames(4)
	var bx1 := bk.xp(slot, "blade")
	_gate("MIGHT1", lesson_ok and bx1 > bx0 + 1.0, "blade (a): the drill-master's lesson raises the tree's blade XP",
		"pressed=%s xp %.1f -> %.1f level %d" % [str(lesson_ok), bx0, bx1, bk.level(slot, "blade")])

	# A shift at the forge, so the purse can pay for two nights' rooms after the lesson.
	var room := v.session.surfaces.room_rate(&"sunken_flagon")
	var shifts := 0
	while v.session.surfaces.coin_of(slot) < room * 2 and shifts < 3:
		await LJ.walk_to(self, v, v.world.smithy_pos, 4.5)
		await LJ.press(self, v, &"interact")
		await _frames(4)
		shifts += 1

	# ---- MIGHT2 heavy (a): an axe from the rack, blows on the post
	var axe_ok := await _rack_to("battle_axe")
	var hx0 := bk.xp(slot, "heavy")
	var h2 := await _hit_post()
	await _hit_post()
	var hx1 := bk.xp(slot, "heavy")
	_gate("MIGHT2", axe_ok and not h2.is_empty() and hx1 > hx0, "heavy (a): with an axe from the rack, blows on the timber post raise heavy XP",
		"axe=%s xp %.1f -> %.1f" % [str(axe_ok), hx0, hx1])

	# ---- MIGHT3 polearm (a): a spear from the rack
	var spear_ok := await _rack_to("ash_spear")
	var px0 := bk.xp(slot, "polearm")
	var h3 := await _hit_post()
	await _hit_post()
	var px1 := bk.xp(slot, "polearm")
	_gate("MIGHT3", spear_ok and not h3.is_empty() and px1 > px0, "polearm (a): with a spear from the rack, blows on the post raise polearm XP",
		"spear=%s xp %.1f -> %.1f" % [str(spear_ok), px0, px1])

	# ---- MIGHT4 (b): seeded near the tiers (to save time), a quick save, a rest, the card
	bk.seed_slot(slot, {"levels": {"blade": 200, "heavy": 75, "polearm": 25}})
	var pend0 := bk.pending(slot).size()
	await _quick(&"quick_save")
	var rested := await _rest()
	var sbl := ValleySkillBookLife.of(v)
	var t_end := Time.get_ticks_msec() + 20000
	while not sbl.card_open() and Time.get_ticks_msec() < t_end:
		await process_frame
	var card_opened := sbl.card_open()
	var first: Array = ["blade_1a"] if bk.chosen(slot, "blade", 1) == "" else []
	first += ["blade_2a", "blade_3a", "blade_4a", "blade_5a", "blade_6a", "blade_7a", "blade_8a", "heavy_1b", "heavy_2b", "heavy_3b"]
	var ch1 := await _choose(first + ["polearm_1a"])
	_gate("MIGHT4", rested and card_opened and int(ch1["pressed"]) == first.size() + 1 and bk.chosen(slot, "blade", 8) == "blade_8a"
		and bk.chosen(slot, "heavy", 3) == "heavy_3b" and bk.chosen(slot, "polearm", 1) == "polearm_1a" and bk.pending(slot).is_empty(),
		"(b) a rest at the Flagon opens the choice card; its buttons choose the perks (levels seeded near the tiers to save time)",
		"pending %d rested=%s card=%s pressed=%d missed=%s" % [pend0, str(rested), str(card_opened), int(ch1["pressed"]), str(ch1["missed"])])

	# ---- MIGHT5 (d) planted fault: polearm_1a carries no shove; the other trees' perks do not leak to a spear
	var h5 := await _hit_post()
	var sk5: Dictionary = h5.get("sk", {})
	_gate("MIGHT5", _arch() == "ash_spear" and not sk5.is_empty() and is_equal_approx(float(sk5.get("shove_m", -1.0)), 0.0)
		and is_equal_approx(float(sk5.get("damage_mult", -1.0)), 1.0),
		"(d) planted fault: with the other side (polearm_1a) the spear's blow carries no shove and no damage multiplier", str(sk5))

	# ---- MIGHT6 (c) blade
	var sword_ok := await _rack_to("arming_sword")
	var h6 := await _hit_post()
	var sk6: Dictionary = h6.get("sk", {})
	var felt: Dictionary = v.player_actor.skill_mods
	_gate("MIGHT6", sword_ok and is_equal_approx(float(sk6.get("damage_mult", 0.0)), 1.1) and is_equal_approx(bk.fx(slot, "blade.damage_mult"), 1.1)
		and float(felt.get("poise_mult", 1.0)) >= 1.2 and String(felt.get("family", "")) == "blade",
		"(c) blade: the sword's blow carries blade.damage_mult 1.1 (Keen Edge) and the body's felt poise carries Hammer Cut",
		"sk=%s felt poise %.3f" % [str(sk6), float(felt.get("poise_mult", 1.0))])

	# ---- MIGHT7 (c) heavy
	var axe2_ok := await _rack_to("battle_axe")
	var h7 := await _hit_post()
	var sk7: Dictionary = h7.get("sk", {})
	_gate("MIGHT7", axe2_ok and is_equal_approx(float(sk7.get("damage_mult", 0.0)), 1.12) and is_equal_approx(float(sk7.get("stagger_add_s", 0.0)), 0.35)
		and is_equal_approx(float(sk7.get("kill_stamina", 0.0)), 15.0),
		"(c) heavy: the axe's blow carries damage x1.12, stagger +0.35 s and 15 stamina a kill", str(sk7))

	# ---- MIGHT8 (c) polearm, the other side, after a quick load
	await _quick(&"quick_load")
	bk = _book()
	sbl = ValleySkillBookLife.of(v)
	var undone := bk != null and bk.chosen(slot, "polearm", 1) == "" and bk.level(slot, "polearm") == 25
	var rested2 := await _rest()
	t_end = Time.get_ticks_msec() + 20000
	while not sbl.card_open() and Time.get_ticks_msec() < t_end:
		await process_frame
	var ch2 := await _choose(first + ["polearm_1b"])
	if _arch() != "ash_spear":
		await _rack_to("ash_spear")
	var h8 := await _hit_post()
	var sk8: Dictionary = h8.get("sk", {})
	_gate("MIGHT8", undone and rested2 and int(ch2["pressed"]) == first.size() + 1 and bk.chosen(slot, "polearm", 1) == "polearm_1b"
		and is_equal_approx(float(sk8.get("shove_m", 0.0)), 0.45),
		"(c) polearm: after a quick load and a second rest, Keep Them Off chosen: the spear's blow carries shove 0.45 m",
		"undone=%s rested=%s pressed=%d missed=%s arch=%s sk=%s" % [str(undone), str(rested2), int(ch2["pressed"]), str(ch2["missed"]), _arch(), str(sk8)])

	# ---- MIGHT9 save/load keeps the choice
	await _quick(&"quick_save")
	await _quick(&"quick_load")
	bk = _book()
	var kept := bk != null and bk.chosen(slot, "polearm", 1) == "polearm_1b" and bk.chosen(slot, "blade", 8) == "blade_8a" \
		and bk.chosen(slot, "heavy", 3) == "heavy_3b"
	var h9 := await _hit_post()
	var sk9: Dictionary = h9.get("sk", {})
	_gate("MIGHT9", kept and _arch() == "ash_spear" and is_equal_approx(float(sk9.get("shove_m", 0.0)), 0.45),
		"save/load: the choices come back and the spear's blow still carries the shove",
		"kept=%s arch=%s sk=%s" % [str(kept), _arch(), str(sk9)])

	await _end(j)


func _end(j: Dictionary) -> void:
	var launcher: Node = j.get("launcher", null)
	if launcher != null and is_instance_valid(launcher):
		if launcher.has_method(&"return_to_menu"):
			launcher.call(&"return_to_menu")
			await _frames(3)
		if launcher.get_parent() != null:
			launcher.get_parent().remove_child(launcher)
		launcher.free()
		await _frames(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _base_orphans
	_gate("MIGHT10", orphans <= 0, "zero orphan nodes after the launcher is torn down", str(orphans))
	print("SK might: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
