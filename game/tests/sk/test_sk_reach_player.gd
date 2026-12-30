extends SceneTree
## Cloud SK: the skill trees reached the way a player reaches them (audit 1 orders, rule 1): Title -> New Journey ->
## "The Open World" -> Begin Journey by button clicks; every key through Input.parse_input_event (the viewport routes
## it to every handler, as a real key would); a card's choice by its button; walking is QA's (the body stood on the
## ground one physics frame at a time at a run along a straight line, facing set). Nothing is seeded or called on the
## book: every change is the game's answer to the player.
##   RP1  the journey begins by clicks; the book holds the start (a blade with its first perk chosen)
##   RP2  learning by doing: weapon key 2 (the dagger) and attack at the yard's timber post raise short blades
##   RP3  the drill-master (E at the drill ring): his card offers to unlearn the blade's choice; the click pays and
##        leaves the tier waiting
##   RP4  E at the Sunken Flagon's door: a night's rest, and the choice card offers the blade's two perks
##   RP5  clicking a perk chooses it; it is felt (the felt numbers on the body change with the side)
##   RP6  planted fault: the other side was not chosen and its keys stay at their identity
##   RP7  the first hour's limit (audit 1 item 7): the trees spoke at most twice in any ten minutes of this play
##   RP8  zero orphan nodes
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_reach_player.gd

const SN := preload("res://tests/sk/sk_night.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const RUN_MPS := 7.0

var checks := 0
var fails := 0
var _base_orphans := 0
var launcher: RealmLauncher = null
var v: LivingValley = null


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


## Title -> New Journey -> a way to begin -> Begin Journey, by the buttons (QA play 2's boot).
func _boot(experience_id: String) -> bool:
	var tmp := OS.get_user_data_dir().path_join("sk_reach_player")
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = FD.make_launcher(self, tmp, "sk_reach_player")
	await _frames(4)
	var menu := launcher.menu_node
	var ng := menu.find_child("NewGameButton", true, false) as Button
	if ng == null:
		return false
	ng.pressed.emit()
	await _frames(3)
	var spin := menu.find_child("SeedSpin", true, false)
	if spin is SpinBox:
		(spin as SpinBox).value = 11
	await _frames(2)
	var eb := menu.find_child("Experience_" + experience_id, true, false) as Button
	if eb == null:
		return false
	eb.pressed.emit()
	await _frames(2)
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	if qb == null:
		return false
	qb.pressed.emit()
	await _frames(8)
	for _i in 30:
		await physics_frame
	v = launcher.active_world as LivingValley
	return v != null and v.session != null


func _press(action: StringName, hold_frames := 2) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await _frames(hold_frames)
	Input.parse_input_event(LJ.action_event(action, false))
	await _frames(2)


func _run_to(to: Vector3, stop_short := 0.0) -> void:
	var from := v.player_actor.global_position
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var d := maxf(0.0, flat.length() - stop_short)
	var dir := flat.normalized() if flat.length() > 0.001 else Vector2.ZERO
	var n := maxi(1, ceili(d / (RUN_MPS / float(Engine.physics_ticks_per_second))))
	for i in range(1, n + 1):
		var f := d * float(i) / n
		LJ.stand(v, Vector3(from.x + dir.x * f, 0.0, from.z + dir.y * f), to)
		await physics_frame
	await _frames(3)


func _face(at: Vector3) -> void:
	LJ.face(v, at)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
		v.player_ctrl.cam_pitch = 0.0
	await _frames(3)


func _swing() -> void:
	var n := 0
	while v.player_actor.vitals.stamina < v.player_actor.vitals.max_stamina - 0.001 and n < 900:
		await process_frame
		n += 1
	await _frames(20)
	await _press(&"attack", 3)
	await _frames(45)


func _card_ids() -> PackedStringArray:
	return LJ.card_ids(v)


func _run() -> void:
	await _frames(2)
	_base_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var booted := await _boot("sandbox")
	var sk: ValleySkillBookLife = ValleySkillBookLife.of(v) if booted else null
	await _frames(30)
	var b: SkillBook = sk.book() if sk != null else null
	var slot := v.local_slot if booted else 0
	var chosen_tier := 0
	if b != null:
		for t in range(b.tier_count(), 0, -1):
			if b.chosen(slot, "blade", t) != "":
				chosen_tier = t
				break
	_gate("RP1", booted and b != null and b.is_seeded(slot) and chosen_tier > 0,
		"the journey begins by clicks; the book holds the start with the blade's choice",
		"booted %s blade %d chosen tier %d" % [str(booted), b.level(slot, "blade") if b else -1, chosen_tier])
	if b == null:
		await _end()
		return

	# ---- RP2: the dagger at the post
	var post: Vector3 = v.combat_encounters.get_target_status("dummy_timber").get("pos")
	await _run_to(post, 1.3)
	await _press(&"weapon_slot_2")
	await _frames(20)
	await _face(post)
	var sx0 := b.xp(slot, "short")
	for _i in 3:
		await _swing()
	_gate("RP2", b.xp(slot, "short") > sx0, "weapon key 2 and attack at the post raise short blades",
		"xp %.1f -> %.1f" % [sx0, b.xp(slot, "short")])
	await _press(&"weapon_slot_1")
	await _frames(20)

	# ---- RP3: the drill-master unlearns the blade's choice
	var sl := ValleyLife.of(v).provider("skills") as ValleySkillsLife
	var tp := sl.trainer_pos(v)
	await _run_to(tp, 1.4)
	await _face(tp)
	var was := b.chosen(slot, "blade", chosen_tier)
	var coin0 := int(v.session.surfaces.coin_of(slot))
	await _press(&"interact")
	await _frames(6)
	var un_id := "sk:unpick:blade:%d" % chosen_tier
	var ids := _card_ids()
	var clicked := LJ.press_card(v, un_id)
	await _frames(10)
	var price := b.unpick_price(chosen_tier)
	_gate("RP3", ids.has(un_id) and clicked and b.chosen(slot, "blade", chosen_tier) == ""
		and int(v.session.surfaces.coin_of(slot)) == coin0 - price,
		"E at the drill ring; his card unlearns the blade's choice for its price",
		"ids %s coin %d->%d price %d" % [str(ids), coin0, int(v.session.surfaces.coin_of(slot)), price])
	LJ.press_card(v, "leave")
	await _frames(5)

	# ---- RP4: E at the Flagon's door, a night, the choice card
	var door := FlagonDoor.of(v).rest_point(v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	await _run_to(door, 0.5)
	# Where the HUD says "Rest" near the door (the door itself says "Enter"): look about as QA's survey does.
	var found: bool = FlagonDoor.of(v).own_hall() and await LJ.stand_for_rest(self, v)      # a journey of the town's own hall: the bed is asked for at the bar
	for r: float in ([] if found else [2.5, 3.5, 4.5, 5.5]):
		for k in 12:
			var a := TAU * float(k) / 12.0
			var spot := door + Vector3(cos(a) * r, 0.0, sin(a) * r)
			LJ.stand(v, spot, door)
			await physics_frame
			await _frames(2)
			if v.interact_prompt().to_lower().contains("rest"):
				found = true
				break
		if found:
			break
	var rc0 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	var prompt_at_door := v.interact_prompt()
	await _press(&"interact")
	await SN.answer_inn(self, v)   # the inn asks first (lane N item 8): Sleep, or wait for dusk and then Sleep
	var rest_ids := _card_ids()
	for _i in 120:
		if not rest_ids.is_empty():
			break
		await process_frame
		rest_ids = _card_ids()
	var pr := b.pair("blade", chosen_tier)
	var other := String(pr[1]) if String(pr[0]) == was else String(pr[0])
	_gate("RP4", int(v.session.surfaces.player_state(slot).get("rest_count", 0)) > rc0 and rest_ids.has("perk:" + String(pr[0]))
		and rest_ids.has("perk:" + String(pr[1])),
		"E at the Flagon: a night's rest, and the card offers the blade's two perks",
		"prompt '%s' rests %d->%d ids %s pending %d last_card %s" % [prompt_at_door, rc0, int(v.session.surfaces.player_state(slot).get("rest_count", 0)), str(rest_ids), b.pending(slot).size(), str(sk.last_card)])

	# ---- RP5 / RP6: choose the other side this time; it is felt, the old one is not
	var mods0: Dictionary = v.player_actor.skill_mods.duplicate()
	var picked := LJ.press_card(v, "perk:" + other)
	await _frames(20)
	var mods1: Dictionary = v.player_actor.skill_mods.duplicate()
	var felt_changed := false
	for k: String in ["stamina_mult", "poise_mult", "pierce_add", "reach_add_m"]:
		if not is_equal_approx(float(mods0.get(k, 0.0)), float(mods1.get(k, 0.0))):
			felt_changed = true
	var keys_on := true
	var felt_keys := 0
	for e_v: Variant in (b.perks[other] as Dictionary).get("effects", []):
		var e: Dictionary = e_v
		if is_equal_approx(b.fx(slot, String(e["key"]), String(e.get("scope", "self"))), b.key_identity(String(e["key"]))):
			keys_on = false
		if String(e["key"]).get_slice(".", 1) in ["stamina_mult", "poise_mult", "pierce_add", "reach_add_m"]:
			felt_keys += 1
	while not _card_ids().is_empty():
		LJ.press_card(v, "later")
		await _frames(5)
	# The blade at the post: the blow carries the tree's numbers (damage for a damage perk).
	await _run_to(post, 1.3)
	await _face(post)
	var hit := {}
	for _t in 4:
		var seq0 := int(v.combat_encounters._hit_seq)
		await _swing()
		if int(v.combat_encounters._hit_seq) != seq0:
			hit = v.combat_encounters._last_hit_event.duplicate(true)
			break
	var hsk: Dictionary = hit.get("sk", {})
	var dmg_want := b.fx(slot, "blade.damage_mult")
	_gate("RP5", picked and b.chosen(slot, "blade", chosen_tier) == other and keys_on and (felt_keys == 0 or felt_changed)
		and not hit.is_empty() and is_equal_approx(float(hsk.get("damage_mult", 1.0)), dmg_want),
		"clicking the other perk chooses it; its keys are on, and the next blow at the post carries them",
		"%s keys_on %s felt %d/%s blow sk %s (want damage x%.2f)" % [other, str(keys_on), felt_keys, str(felt_changed), str(hsk), dmg_want])
	var stays := true
	for e_v: Variant in (b.perks[was] as Dictionary).get("effects", []):
		var k := String((e_v as Dictionary)["key"])
		var in_other := false
		for o_v: Variant in (b.perks[other] as Dictionary).get("effects", []):
			if String((o_v as Dictionary)["key"]) == k:
				in_other = true
		if not in_other and not is_equal_approx(b.fx(slot, k, String((e_v as Dictionary).get("scope", "self"))), b.key_identity(k)):
			stays = false
	var leg := String((b.perks[was] as Dictionary).get("legacy", ""))
	if leg != "" and v.session.progression.weapon_skills.has_perk(slot, leg):
		stays = false
	_gate("RP6", stays, "planted fault: the unchosen perk's keys and older perk stay off", "was %s" % was)
	while not _card_ids().is_empty():
		LJ.press_card(v, "later")
		await _frames(5)

	# ---- RP7: the trees' share of the first hour's notices
	await _frames(240)
	_gate("RP7", sk.toast_log.size() <= ValleySkillBookLife.NOTICE_BUDGET * maxi(1, ceili(sk._clock / ValleySkillBookLife.NOTICE_WINDOW_S)),
		"the trees spoke within their budget (at most two lines in ten minutes)",
		"%d lines in %.0f s: %s" % [sk.toast_log.size(), sk._clock, str(sk.toast_log)])
	await _end()


func _end() -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
	await _frames(30)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _base_orphans
	_gate("RP8", orphans <= 0, "zero orphan nodes", "%d" % orphans)
	print("SK reach (player): %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
