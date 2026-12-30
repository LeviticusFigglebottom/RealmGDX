extends SceneTree
## Cloud SK part might: blade, heavy and polearm lived from New Journey, by player commands only (walk, face, the
## attack / interact / quick-bar / quick save / quick load keys through Input.parse_input_event, the interaction card's
## and the smith's boards' buttons). Pure proofs of every key at its consumer are in test_sk_might_keys.gd; this is the
## live path. The start purse (130) cannot buy an axe and a spear (about 190 each) and pay a lesson: it is topped up
## once to what they cost (said here, as the seeded levels are), and everything is then bought by clicking.
##   MIGHT0  New Journey boots the valley; the might trees are in the book
##   MIGHT1  blade (a): the drill-master's lesson (E, the card's lesson button) raises the tree's blade XP
##           (WeaponSkills.use_recorded -> weapon_hit:blade)
##   MIGHT2  heavy (a): E at the yard's rack opens the smith's boards; the cheapest axe or mace is bought by clicking
##           it and Buy; its quick-bar key takes it in hand; attack on the timber post raises heavy XP
##   MIGHT3  polearm (a): the same for the cheapest spear; attack on the post raises polearm XP
##   MIGHT4  (b) the levels are seeded near the tiers to save time (blade 200, heavy 75, polearm 25; book.seed_slot,
##           said here); a night's rest at the Flagon (E where the door's prompt says Rest) opens the choice card, and its buttons choose
##           blade 2a..8a, heavy 1b..3b and polearm 1b
##   MIGHT5  (d) planted fault: the spear's blow before any polearm perk (MIGHT3's) carried no shove and no damage
##           multiplier; the other side of each tier is proven at the consumers in test_sk_might_keys.gd
##   MIGHT6  (c) polearm: the spear's blow now carries polearm.shove_m 0.45 (Keep Them Off), and still no damage
##           multiplier (the blade's and heavy's perks do not leak to a spear)
##   MIGHT7  (c) blade: the sword's quick key; the blow on the post carries blade.damage_mult 1.1 (blade_8a) at
##           the consumer, and the body's felt poise carries blade_7a
##   MIGHT8  (c) heavy: the axe's quick key; the blow carries heavy.damage_mult 1.12 (heavy_3b), stagger_add_s
##           0.35 (heavy_1b) and kill_stamina 15 (heavy_2b)
##   MIGHT9  save/load: quick save, quick load: the choices are kept (polearm_1b, blade_8a, heavy_3b) and the axe's
##           blow still carries its numbers (one save and one load: a valley boot with more loads runs out of memory
##           beside the other parts' runs)
##   MIGHT10 zero orphan nodes after the launcher is torn down
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_might.gd

const SN := preload("res://tests/sk/sk_night.gd")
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


## One press and release of an action through Input.parse_input_event (the viewport routes it as a key would).
func _press(action: StringName, hold_frames := 2) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await _frames(hold_frames)
	Input.parse_input_event(LJ.action_event(action, false))
	await _frames(2)


## Waits for full stamina, then one press of attack; returns the encounters' last hit (with the tree's "sk" numbers).
func _swing() -> Dictionary:
	var n := 0
	while v.player_actor.vitals.stamina < v.player_actor.vitals.max_stamina - 0.001 and n < 900:
		await process_frame
		n += 1
	await _frames(20)
	var seq0 := int(v.combat_encounters._hit_seq)
	await _press(&"attack", 3)
	# To the end of the blow, not a count of drawn frames: an axe lands 27 to 79 of them after the key, by the box's pace.
	var end := Time.get_ticks_msec() + 8000
	while v.player_actor.fsm.state != ActionFSM.State.IDLE and int(v.combat_encounters._hit_seq) == seq0 and Time.get_ticks_msec() < end:
		await process_frame
	await _frames(3)
	if int(v.combat_encounters._hit_seq) == seq0:
		return {}
	return v.combat_encounters._last_hit_event.duplicate(true)


## Swings at the timber post until one blow lands (at most 4 tries); returns that hit.
func _hit_post() -> Dictionary:
	var post: Vector3 = v.combat_encounters.get_target_status("dummy_timber").get("pos")
	await LJ.walk_to(self, v, post, 1.3)
	await _look(post)
	for i in 8:
		if i == 4:   # a heavy weapon's swing can fall short of the post: a step closer and face it again
			await LJ.walk_to(self, v, post, 1.0)
			await _look(post)
		var h := await _swing()
		if not h.is_empty() and String(h.get("target_id", "")) == "dummy_timber":
			return h
	return {}


func _fam() -> String:
	return SkWeaponFx.family_in_hand(v, slot)


func _gear() -> PlayerGear:
	return v.valley_gear.gear


## The quick-bar cell holding a weapon of `fam` (0 = none).
func _cell_of(fam: String) -> int:
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var it := _gear().item(int(_gear().quick(c).get("item_id", 0)))
		if it != null and SkWeaponFx.family_of(v, it.base_id) == fam:
			return c
	return 0


## Takes a weapon of `fam` in hand with its quick-bar key (QuickBar.action_of: weapon_slot_1..4, spell_slot_1..3).
func _hold(fam: String) -> bool:
	if _fam() == fam:
		return true
	var c := _cell_of(fam)
	if c == 0:
		return false
	await _press(QuickBar.action_of(c))
	await _frames(10)
	return _fam() == fam


## E at the yard's rack opens the smith's boards; the cheapest thing of `fam` the purse covers is clicked, then Buy,
## then the window is closed. Returns {ok, base, paid}.
func _buy(fam: String) -> Dictionary:
	var rack: Vector3 = v.combat_encounters._armory_rack_pos
	await LJ.walk_to(self, v, rack, 1.4)
	await _look(rack)
	await _press(&"interact")
	await _frames(5)
	var out := {"ok": false, "base": "", "paid": 0, "open": v.valley_gear.is_exchange_open()}
	if not v.valley_gear.is_exchange_open():
		return out
	var w: ExchangeWindow = v.valley_gear._exchange
	var things := w.their_things()
	var best := -1
	for i in things.size():
		if SkWeaponFx.family_of(v, things[i].base_id) == fam and w.shop.ask(things[i]) <= v.session.surfaces.coin_of(slot):
			if best < 0 or w.shop.ask(things[i]) < w.shop.ask(things[best]):
				best = i
	if best >= 0 and w._socks.has("their:%d" % best):
		var it := things[best]
		var c0 := v.session.surfaces.coin_of(slot)
		(w._socks["their:%d" % best] as ItemSocket).pressed.emit()
		await _frames(2)
		var act := w._acts.get_node_or_null("ActButton") as Button
		if act != null:
			act.pressed.emit()
		await _frames(3)
		out["base"] = it.base_id
		out["paid"] = c0 - v.session.surfaces.coin_of(slot)
		out["ok"] = int(out["paid"]) > 0 and _cell_of(fam) != 0
	w.win.close_button.pressed.emit()
	await _frames(5)
	return out


## E where the Flagon's door prompt says Rest (looked for around the door, as test_sk_reach_player does).
func _rest() -> bool:
	var s := v.session
	var r0 := int(s.surfaces.player_state(slot).get("rest_count", 0))
	var door := FlagonDoor.of(v).rest_point(v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	await LJ.walk_to(self, v, door, 0.5)
	var found: bool = FlagonDoor.of(v).own_hall() and await LJ.stand_for_rest(self, v)      # a journey of the town's own hall: the bed is asked for at the bar
	for r: float in ([] if found else [2.5, 3.5, 4.5, 5.5]):
		for k in 12:
			var a := TAU * float(k) / 12.0
			LJ.stand(v, door + Vector3(cos(a) * r, 0.0, sin(a) * r), door)
			await physics_frame
			await _frames(2)
			if v.interact_prompt().to_lower().contains("rest"):
				found = true
				break
		if found:
			break
	await _press(&"interact")
	await _frames(5)
	await SN.answer_inn(self, v)   # the inn asks first (lane N item 8): Sleep, or wait for dusk and then Sleep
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
	await _press(action)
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

	# The purse is topped up once to what the axe, the spear, a lesson and a room cost (the start purse cannot; said in
	# the header). Everything is then paid for by the player's own clicks.
	var shop0 := ItemTrade.open(v.session, slot, "smith")
	var need := ValleySkillLessons.price_cp(int(v.session.progression.weapon_skills.get_skill(slot, "blade").get("level", 0))) \
		+ v.session.surfaces.room_rate(&"sunken_flagon") + 10
	for fam: String in ["heavy", "polearm"]:
		var cheapest := 0
		for it: ItemModel in shop0.stock:
			if SkWeaponFx.family_of(v, it.base_id) == fam and (cheapest == 0 or shop0.ask(it) < cheapest):
				cheapest = shop0.ask(it)
		need += cheapest
	var topped := maxi(0, need - v.session.surfaces.coin_of(slot))
	if topped > 0:
		v.session.surfaces.credit_coin(slot, topped)
		v.session.purse.reconcile(slot)

	# ---- MIGHT1 blade (a): a lesson from the drill-master
	await _hold("blade")
	var bx0 := bk.xp(slot, "blade")
	await LJ.walk_to(self, v, sl.trainer_pos(v), 1.2)
	await _press(&"interact")
	var lesson_ok := LJ.press_card(v, "lesson_blade")
	await _frames(4)
	LJ.press_card(v, "leave")
	await _frames(4)
	var bx1 := bk.xp(slot, "blade")
	_gate("MIGHT1", lesson_ok and bx1 > bx0 + 1.0, "blade (a): the drill-master's lesson raises the tree's blade XP",
		"pressed=%s xp %.1f -> %.1f level %d (purse topped up by %d)" % [str(lesson_ok), bx0, bx1, bk.level(slot, "blade"), topped])

	# ---- MIGHT2 heavy (a): an axe bought off the smith's boards, blows on the post
	var axe := await _buy("heavy")
	var axe_ok := await _hold("heavy")
	var hx0 := bk.xp(slot, "heavy")
	var h2 := await _hit_post()
	var h2b := await _hit_post()
	if h2.is_empty():
		h2 = h2b                                    # the first swing after the boards close may meet air
	var hx1 := bk.xp(slot, "heavy")
	_gate("MIGHT2", bool(axe["ok"]) and axe_ok and not h2.is_empty() and hx1 > hx0,
		"heavy (a): an axe bought at the smith's boards, taken in hand by its key; blows on the timber post raise heavy XP",
		"bought=%s in hand=%s xp %.1f -> %.1f" % [str(axe), str(axe_ok), hx0, hx1])

	# ---- MIGHT3 polearm (a): a spear bought off the boards
	var spear := await _buy("polearm")
	var spear_ok := await _hold("polearm")
	var px0 := bk.xp(slot, "polearm")
	var h3 := await _hit_post()
	var h3b := await _hit_post()
	if h3.is_empty():
		h3 = h3b
	var px1 := bk.xp(slot, "polearm")
	_gate("MIGHT3", bool(spear["ok"]) and spear_ok and not h3.is_empty() and px1 > px0,
		"polearm (a): a spear bought at the boards, taken in hand; blows on the post raise polearm XP",
		"bought=%s in hand=%s xp %.1f -> %.1f" % [str(spear), str(spear_ok), px0, px1])

	# ---- MIGHT4 (b): seeded near the tiers (to save time), a rest, the card
	var sk3: Dictionary = h3.get("sk", {})
	bk.seed_slot(slot, {"levels": {"blade": 200, "heavy": 75, "polearm": 25}})
	var pend0 := bk.pending(slot).size()
	var rested := await _rest()
	var sbl := ValleySkillBookLife.of(v)
	for _i in 240:
		if sbl.card_open():
			break
		await process_frame
	var card_opened := sbl.card_open()
	var first: Array = ["blade_1a"] if bk.chosen(slot, "blade", 1) == "" else []
	first += ["blade_2a", "blade_3a", "blade_4a", "blade_5a", "blade_6a", "blade_7a", "blade_8a", "heavy_1b", "heavy_2b", "heavy_3b", "polearm_1b"]
	var ch1 := await _choose(first)
	var other_pending := bk.pending(slot).size()        # other parts' skills the start opened (smithing...): later
	if LJ.card_ids(v).has("later"):
		LJ.press_card(v, "later")
		await _frames(5)
	_gate("MIGHT4", rested and card_opened and int(ch1["pressed"]) == first.size() and bk.chosen(slot, "blade", 8) == "blade_8a"
		and bk.chosen(slot, "heavy", 3) == "heavy_3b" and bk.chosen(slot, "polearm", 1) == "polearm_1b" and not sbl.card_open(),
		"(b) a rest at the Flagon opens the choice card; its buttons choose the perks (levels seeded near the tiers to save time)",
		"pending %d (other skills' left for later %d) rested=%s card=%s pressed=%d missed=%s" % [pend0, other_pending, str(rested), str(card_opened), int(ch1["pressed"]), str(ch1["missed"])])

	# ---- MIGHT5 (d) planted fault: no polearm perk, no shove (the spear's blow in MIGHT3)
	_gate("MIGHT5", not sk3.is_empty() and is_equal_approx(float(sk3.get("shove_m", -1.0)), 0.0) and is_equal_approx(float(sk3.get("damage_mult", -1.0)), 1.0),
		"(d) planted fault: before any polearm perk the spear's blow carried no shove and no damage multiplier", str(sk3))

	# ---- MIGHT6 (c) polearm
	var h6 := await _hit_post()
	var sk6: Dictionary = h6.get("sk", {})
	_gate("MIGHT6", _fam() == "polearm" and is_equal_approx(float(sk6.get("shove_m", 0.0)), 0.45) and is_equal_approx(float(sk6.get("damage_mult", 0.0)), 1.0),
		"(c) polearm: Keep Them Off chosen, the spear's blow carries shove 0.45 m; the other trees' damage does not leak to it",
		"fam=%s sk=%s" % [_fam(), str(sk6)])

	# ---- MIGHT7 (c) blade
	var sword_ok := await _hold("blade")
	var h7 := await _hit_post()
	var sk7: Dictionary = h7.get("sk", {})
	var felt: Dictionary = v.player_actor.skill_mods
	_gate("MIGHT7", sword_ok and is_equal_approx(float(sk7.get("damage_mult", 0.0)), 1.1) and is_equal_approx(bk.fx(slot, "blade.damage_mult"), 1.1)
		and float(felt.get("poise_mult", 1.0)) >= 1.2 and String(felt.get("family", "")) == "blade",
		"(c) blade: the sword's blow carries blade.damage_mult 1.1 (Keen Edge) and the body's felt poise carries Hammer Cut",
		"sk=%s felt poise %.3f" % [str(sk7), float(felt.get("poise_mult", 1.0))])

	# ---- MIGHT8 (c) heavy
	var axe2_ok := await _hold("heavy")
	var h8 := await _hit_post()
	var sk8: Dictionary = h8.get("sk", {})
	_gate("MIGHT8", axe2_ok and is_equal_approx(float(sk8.get("damage_mult", 0.0)), 1.12) and is_equal_approx(float(sk8.get("stagger_add_s", 0.0)), 0.35)
		and is_equal_approx(float(sk8.get("kill_stamina", 0.0)), 15.0),
		"(c) heavy: the axe's blow carries damage x1.12, stagger +0.35 s and 15 stamina a kill", str(sk8))

	# ---- MIGHT9 save/load keeps the choice
	await _quick(&"quick_save")
	await _quick(&"quick_load")
	bk = _book()
	var kept := bk != null and bk.chosen(slot, "polearm", 1) == "polearm_1b" and bk.chosen(slot, "blade", 8) == "blade_8a" \
		and bk.chosen(slot, "heavy", 3) == "heavy_3b"
	var h9 := await _hit_post()
	var sk9: Dictionary = h9.get("sk", {})
	_gate("MIGHT9", kept and _fam() == "heavy" and is_equal_approx(float(sk9.get("damage_mult", 0.0)), 1.12) and is_equal_approx(float(sk9.get("stagger_add_s", 0.0)), 0.35),
		"save/load: the choices come back and the axe's blow still carries them",
		"kept=%s fam=%s sk=%s" % [str(kept), _fam(), str(sk9)])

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
