extends SceneTree
## Cloud SK acts (docs/cloud/sk/ACTS.md) lived from New Journey: five acts done in the valley by the player's own keys
## and card buttons, each tried first without its perk (the planted fault: the same key, the same place, nothing). What is
## not the player's doing, said here: the levels are seeded near the tiers (book.seed_slot), as the other SK tests do;
## the clock is run on to the hour a person keeps (ValleyOrientation.pass_minutes); the body is set down behind a
## resident who stands in the open; the hero's health is kept up through the bout. A sack of charcoal is bought.
##   ACT0  New Journey boots the valley; no act is chosen at the start
##   ACT1  planted fault: in a bout with Ser Aldric, bare hands, the shove key does nothing to him; the steal key behind
##         a resident does nothing; the cast key with a sword in hand is refused; the forge's card has no "Break up"
##   ACT2  a night at the Flagon; the card's buttons choose the acts
##   ACT3  the shove key, bare hands, before Ser Aldric in a bout: dirt in his eyes, he begins no blow while he blinks
##   ACT4  crouch and the steal key behind a resident (ValleyThiefLife): their purse, never felt; the town's own record
##   ACT5  the readied spell brought to Tide by its key, the cast key with the sword in hand: the touch goes, for Will
##   ACT6  the forge's card: "Break up" the spare blade: a bar of iron in the pack, a sack of charcoal gone
##   ACT7  the jump key and forward at a wall over his head (2.3 m) set in the green: on top of it; before the perk, at its foot
##   ACT8  quick save, quick load: the acts are still his (the shove key throws again)
##   ACT9  zero orphan nodes
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_acts.gd

const SN := preload("res://tests/sk/sk_night.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const ALDRIC := "duelist_ser_aldric"
const WALL_M := 2.3                  # nobody without the perk climbs it (test_ledge LG2: 1.9 m, not 2.4)

var checks := 0
var fails := 0
var _base_orphans := 0
var v: LivingValley = null
var slot := 0
var keep_well := false
var _wall: StaticBody3D = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	process_frame.connect(func() -> void:
		if keep_well and is_instance_valid(v) and is_instance_valid(v.player_actor):
			v.player_actor.vitals.hp = v.player_actor.vitals.max_hp)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _key(action: StringName, down: bool) -> void:
	Input.parse_input_event(LJ.action_event(action, down))


func _press(action: StringName, hold := 3) -> void:
	_key(action, true)
	await _frames(hold)
	_key(action, false)
	await _frames(3)


func _look(at: Vector3) -> void:
	LJ.face(v, at)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	v.player_ctrl.cam_pitch = 0.0
	await _frames(3)


func _book() -> SkillBook:
	return ValleySkillBookLife.of(v).book()


func _acts() -> SkActs:
	return SkActs.of(v)


func _aldric() -> Dictionary:
	return v.combat_encounters._targets_by_id[ALDRIC]


## The game's clock run on to `hour` (today or tomorrow).
func _to_hour(hour: int) -> void:
	var now := int(v.session.chronicle.call(&"get_tick")) % 1440
	ValleyOrientation.pass_minutes(v, posmod(hour * 60 - now, 1440))
	await _frames(30)


## Empty hands, by the quick key of what is in them.
func _bare() -> bool:
	for _i in 3:
		var it := v.valley_gear.gear.in_hand()
		if it == null:
			break
		await _press(QuickBar.action_of(v.valley_gear.gear.quick_cell_of(it.item_id)))
		await _frames(10)
	return v.valley_gear.gear.in_hand() == null and SkWeaponFx.family_in_hand(v, slot) == "unarmed"


func _hold_blade() -> bool:
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var it := v.valley_gear.gear.item(int(v.valley_gear.gear.quick(c).get("item_id", 0)))
		if it != null and GearCatalog.kind(it) == &"weapon" and SkWeaponFx.family_of(v, it.base_id) == "blade":
			if v.valley_gear.gear.in_hand() != it:
				await _press(QuickBar.action_of(c))
				await _frames(10)
			return SkWeaponFx.family_in_hand(v, slot) == "blade"
	return false


## E at Ser Aldric in his yard asks for a bout. True while it is on.
func _bout() -> bool:
	for _i in 6:
		var f := _aldric()
		if bool(f["spar_active"]):
			return true
		if bool(f.get("present", true)):
			await LJ.walk_to(self, v, f["pos"], 1.7)
			await _look(f["pos"])
			await _press(&"interact")
			await _frames(5)
			if not bool(f["spar_active"]) and ValleyTalk.of(v).is_open():      # his key is his talk since 31 December, and the bout a row of it
				await _ask_for_the_bout()
			if bool(f["spar_active"]):
				return true
		else:
			await _to_hour((int(v.session.chronicle.call(&"get_tick")) % 1440) / 60 + 1)
		await create_timer(1.0).timeout
	return bool(_aldric()["spar_active"])


## The row of his talk that asks for a bout, where it stands: on the first page, among what is only asked, or behind "something else".
func _ask_for_the_bout() -> void:
	var t := ValleyTalk.of(v)
	for turn: String in ["", "scene:row:later", TalkMenu.QUESTIONS, TalkMenu.MORE, TalkMenu.MORE, TalkMenu.MORE]:
		if turn != "" and not await _press_row(turn):
			continue
		if await _press_row("scene:keep:aldric_bout"):
			await _press_row("scene:row:now")
			break
	if t.is_open():
		t.close()
	await _frames(30)                      # (the bout begins once no page stands open)


func _press_row(id: String) -> bool:
	for b: Button in ValleyTalk.of(v).panel.choice_buttons():
		if String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			b.pressed.emit()
			await _frames(6)
			return true
	return false


## Up to the man and the shove key, till it does something or `tries` are spent; what the act reported last.
func _shove_him(tries: int) -> Dictionary:
	_acts().last = {}
	for _i in tries:
		var f := _aldric()
		if not bool(f["spar_active"]):
			await _bout()
		if (f["pos"] as Vector3).distance_to(v.player_actor.global_position) > 2.2:
			await LJ.walk_to(self, v, f["pos"], 1.7)
		await _look(f["pos"])
		await _press(&"shove")
		for _k in 40:
			await physics_frame
			if bool(_acts().last.get("ok", false)):
				return _acts().last.duplicate()
		if String(_acts().last.get("why", "")) == "hard":       # the yard's stones: he draws him off onto the grass
			var turf := _soft_near()
			print("INFO hard ground at %s, soft at %s" % [str(v.player_actor.global_position), str(turf)])
			await LJ.walk_to(self, v, turf, 0.0)
			for _k in 240:
				await physics_frame
				if (_aldric()["pos"] as Vector3).distance_to(v.player_actor.global_position) < 2.1:
					break
	return _acts().last.duplicate()


## The nearest spot with room round it that a hand can scoop from (as the horse's hooves know the ground).
func _soft_near() -> Vector3:
	var vm := v.get_node(ValleyMounts.NODE_NAME) as ValleyMounts
	var at := v.player_actor.global_position
	for r in range(3, 24, 2):
		for k in 16:
			var p := LJ.ground(v, at + Vector3(cos(TAU * k / 16.0) * r, 0.0, sin(TAU * k / 16.0) * r))
			if absf(p.y - at.y) < 1.5 and range(4).all(func(q: int) -> bool: return SkActs.SOFT.has(vm.ground_kind(p + Vector3([2.0, -2.0, 0.0, 0.0][q], 0.0, [0.0, 0.0, 2.0, -2.0][q])))):
				return p
	return at


## Crouched behind one of the town's people out in the open, the steal key. {ok, victim, tried}.
func _steal(tries: int) -> Dictionary:
	var dp := v._deeds_presenter()
	var th := ValleyThiefLife.of(v)
	var out := {"open": false, "tried": 0, "why": []}
	_key(&"crouch", true)
	await _frames(10)
	for _t in tries:
		for o: Dictionary in dp.observers():
			var me := v.session.deeds.person_of(slot)
			if int(o["id"]) == me:
				continue
			var spot := (o["pos"] as Vector3) - (o["facing"] as Vector3).normalized() * 1.1
			LJ.stand(v, spot, o["pos"])
			await _look(o["pos"])
			await _frames(2)
			th.last_line = ""
			await _press(&"steal")
			out["tried"] = int(out["tried"]) + 1
			(out["why"] as Array).append(th.last_line)
			if th.is_open() and LJ.card_ids(v).has("lift:purse"):
				out["open"] = true
				LJ.press_card(v, "lift:purse")
				await _frames(4)
				out["odds"] = th.last_odds
				_key(&"crouch", false)
				await _frames(10)
				return out
			if th.is_open():
				LJ.press_card(v, "leave")
				await _frames(4)
			if int(out["tried"]) >= tries:
				break
	_key(&"crouch", false)
	await _frames(10)
	return out


## Tide readied by the spell key.
func _tide() -> bool:
	for _i in 9:
		if String(v._valley_spells().spell_of(slot).get("school", "")) == "water":
			return true
		await _press(&"spell_radial")
		await _frames(4)
	return false


func _open_forge() -> bool:
	print("INFO to the forge: bout %s, he at %s, Aldric %s at %s, home %s" % [_aldric().get("spar_active"), v.player_actor.global_position.round(), _aldric().get("state"), _aldric()["pos"], _aldric().get("home_pos")])
	var at: Variant = ValleyCraftStations.anchor_of(v, "forge")
	if not at is Vector3:
		return false
	for _i in 4:
		await LJ.walk_to(self, v, at, 1.2)
		await _look(at)
		var told := "'%s', bout %s, Aldric %.1f m off (%s)" % [LJ.prompt(v), _aldric().get("spar_active"), (_aldric()["pos"] as Vector3).distance_to(v.player_actor.global_position), "%s at %s" % [_aldric().get("state"), _aldric()["pos"]]]
		await _press(&"interact")
		await _frames(6)
		if ValleyCraftStations.of(v).is_open():
			return true
		print("INFO before the key: %s" % told)
		print("INFO the forge's card is shut: he at %s, the forge %s, prompt '%s', in a bout %s, talk %s" % [v.player_actor.global_position, at, LJ.prompt(v), _aldric().get("spar_active"),
			v.hud_orchestrator.is_dialogue_open()])
	return false


## Forward and jump at the wall; how high he ends.
func _at_the_wall() -> float:
	var top := (_wall.global_position.y + WALL_M * 0.5)
	LJ.stand(v, _wall.global_position + Vector3(0.0, 0.0, -2.6), _wall.global_position)
	await _look(_wall.global_position)
	await _frames(20)
	_key(&"move_forward", true)
	for _k in 3:
		for _i in 25:
			await physics_frame
		await _press(&"jump")
	var y := v.player_actor.global_position.y - 1.0      # the highest place he comes to stand on, not where one frame finds him
	for _i in 90:
		await physics_frame
		if v.player_actor.is_on_floor():
			y = maxf(y, v.player_actor.global_position.y)
	_key(&"move_forward", false)
	await _frames(10)
	return y - top


func _raise_wall() -> void:
	var post: Vector3 = v.combat_encounters.get_target_status("dummy_timber").get("pos")
	var at := LJ.ground(v, post + Vector3(-9.0, 0.0, 6.0))
	_wall = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.0, WALL_M, 3.0)
	cs.shape = box
	_wall.add_child(cs)
	v.add_child(_wall)
	_wall.global_position = at + Vector3(0.0, WALL_M * 0.5, 0.0)


## In a bout the town offers him nothing (ValleyKeyGate), and nobody sleeps. He walks off, and it is over (it lasted its three minutes
## out until 25 December: Ser Aldric came after him, and the way was measured from him).
func _bout_over() -> void:
	if not bool(_aldric()["spar_active"]):
		return
	var until := Time.get_ticks_msec() + 600000
	await LJ.walk_to(self, v, v.player_actor.global_position + Vector3(-40.0, 0.0, 0.0), 0.0)
	while bool(_aldric()["spar_active"]) and Time.get_ticks_msec() < until:
		await _frames(10)


func _rest() -> bool:
	var s := v.session
	var r0 := int(s.surfaces.player_state(slot).get("rest_count", 0))
	if s.surfaces.coin_of(slot) < 60:
		s.surfaces.credit_coin(slot, 60)
		s.purse.reconcile(slot)
	await _bout_over()
	print("INFO he walked off to %s, Aldric at %s: bout %s, far for %.1f s, %.1f s old" % [v.player_actor.global_position.round(), (_aldric()["pos"] as Vector3).round(), str(_aldric()["spar_active"]), float(_aldric().get("spar_far_t", 0.0)), float(_aldric().get("spar_t", 0.0))])
	await _to_hour(21)
	var door := FlagonDoor.of(v).rest_point(v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	await LJ.walk_to(self, v, door, 0.5)
	var hall: bool = FlagonDoor.of(v).own_hall() and await LJ.stand_for_rest(self, v)      # a journey of the town's own hall: the bed is asked for at the bar
	for r: float in ([] if hall else [2.5, 3.5, 4.5, 5.5]):
		for k in 12:
			if v.interact_prompt().to_lower().contains("rest"):
				break
			var a := TAU * float(k) / 12.0
			LJ.stand(v, door + Vector3(cos(a) * r, 0.0, sin(a) * r), door)
			await physics_frame
			await _frames(2)
	print("INFO rest: bout %s words '%s'" % [str(_aldric()["spar_active"]), v.interact_prompt()])
	await _press(&"interact")
	await _frames(5)
	await SN.answer_inn(self, v)
	return int(s.surfaces.player_state(slot).get("rest_count", 0)) > r0


func _choose(ids: Array) -> Array:
	var missed := []
	for pid: String in ids:
		var end := Time.get_ticks_msec() + 5000
		while not LJ.card_ids(v).has("perk:" + pid) and Time.get_ticks_msec() < end:
			await process_frame
		if not LJ.press_card(v, "perk:" + pid):
			missed.append("%s (%s)" % [pid, str(LJ.card_ids(v))])
		await _frames(3)
	return missed


func _run() -> void:
	await _frames(2)
	_base_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "sk_acts")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("ACT0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await _frames(30)
	slot = v.local_slot
	var bk := _book()
	var early := bk.chosen_perks(slot).filter(func(p: String) -> bool: return String((bk.perks[p] as Dictionary)["kind"]) == "act")
	_gate("ACT0", early.is_empty(), "New Journey boots the valley, and no act is his at the start", str(early))
	_raise_wall()

	# ---- ACT1 the planted fault: every key first without its perk
	await _to_hour(10)
	keep_well = true
	var bout0 := await _bout()
	var bare0 := await _bare()
	var sw0 := _acts().done.size()
	var f1 := await _shove_him(3)
	var steal0 := await _steal(40)
	var blade0 := await _hold_blade()
	var tide0 := await _tide()
	var w0 := float(v._valley_spells().will_of(v.player_actor.actor_id).cur)
	await _press(&"cast_bolt")
	await _frames(20)
	var w1 := float(v._valley_spells().will_of(v.player_actor.actor_id).cur)
	await _bout_over()
	var forge0 := await _open_forge()
	var rows0 := LJ.card_ids(v)
	LJ.press_card(v, "leave")
	await _frames(6)
	var foot := await _at_the_wall()
	_gate("ACT1", bout0 and bare0 and f1.is_empty() and _acts().done.size() == sw0 and bool(steal0["open"]) and float(steal0.get("odds", 1.0)) < 1.0 and blade0 and tide0 and w1 >= w0 - 0.01
		and forge0 and not rows0.has("melt") and foot < -0.4,
		"planted fault: without the perks the shove, the steal key, the cast key without a staff, the forge's card and the wall are as they always were",
		"bout %s bare %s shove %s steal %s blade %s tide %s will %.1f -> %.1f forge %s %s wall %.2f" % [str(bout0), str(bare0), str(f1), str(steal0), str(blade0), str(tide0), w0, w1, str(forge0), str(rows0), foot])

	# ---- ACT2 chosen by the fire
	bk.seed_slot(slot, {"levels": {"unarmed": 50, "roguery": 50, "mysteries": 50, "smithing": 50, "athletics": 50}})
	var rested := await _rest()
	var sbl := ValleySkillBookLife.of(v)
	for _i in 300:
		if sbl.card_open():
			break
		await process_frame
	var want: Array = []
	for row: Dictionary in bk.pending(slot):
		var pick: String = {"unarmed": "a", "roguery": "a", "mysteries": "b", "smithing": "a", "athletics": "b"}.get(String(row["skill"]), "a")
		want.append(String(row[pick]))
	var missed := await _choose(want)
	if LJ.card_ids(v).has("later"):
		LJ.press_card(v, "later")
	await _frames(10)
	var his := ["unarmed_1a", "roguery_2a", "mysteries_2b", "smithing_2a", "athletics_2b"].filter(func(p: String) -> bool: return bk.has_perk(slot, p))
	_gate("ACT2", rested and missed.is_empty() and his.size() == 5, "a night at the Flagon, and the card's buttons choose the acts", "rested %s pressed %s missed %s his %s" % [str(rested), str(want), str(missed), str(his)])

	# ---- ACT3 dirt
	await _to_hour(10)
	await _bout()
	var bare := await _bare()
	var st0 := v.player_actor.vitals.stamina
	var dirt := await _shove_him(8)
	var begun := 0
	if bool(dirt.get("ok", false)):
		for _i in int(SkFoeActs.BLIND_S * 60.0) - 12:
			await physics_frame
			begun += 1 if String(_aldric()["state"]) == "windup" else 0
	_gate("ACT3", bare and String(dirt.get("act", "")) == "unarmed.dirt" and bool(dirt.get("ok", false)) and begun == 0 and String(dirt.get("said", "")) != "",
		"the shove key with bare hands: dirt in Ser Aldric's eyes, and he begins no blow while he blinks", "%s, blows begun %d, ground %s, stamina from %.0f" % [str(dirt), begun, _acts().ground_kind(), st0])

	# ---- ACT4 the purse
	await _to_hour(11)
	var c0 := v.session.surfaces.coin_of(slot)
	var thefts := v.session.deeds.log.size()
	var stolen := await _steal(40)
	var rec: Dictionary = v.session.deeds.log.back() if v.session.deeds.log.size() > 0 else {}
	_gate("ACT4", bool(stolen["open"]) and float(stolen.get("odds", 0.0)) == 1.0 and v.session.surfaces.coin_of(slot) > c0 and v.session.deeds.log.size() > thefts and String(rec.get("kind", "")) == "Pickpocket" and String(rec.get("subkind", "")) == "purse",
		"crouched behind a resident their purse is never felt going, and the town's record has the deed", "%s coin %d -> %d, seen by %s" % [str(stolen).right(200), c0, v.session.surfaces.coin_of(slot), str(rec.get("witnesses", []))])

	# ---- ACT5 the open hand
	var blade := await _hold_blade()
	var tide := await _tide()
	var heard := {"n": 0, "out": {}}
	v._valley_spells().cast_submitted.connect(func(_s: int, o: Dictionary) -> void:
		heard["n"] = int(heard["n"]) + 1
		heard["out"] = o)
	w0 = float(v._valley_spells().will_of(v.player_actor.actor_id).cur)
	v.player_ctrl.cam_pitch = -0.9
	await _press(&"cast_bolt")
	w1 = float(v._valley_spells().will_of(v.player_actor.actor_id).cur)
	_gate("ACT5", blade and tide and int(heard["n"]) == 1 and bool((heard["out"] as Dictionary).get("ok", false)) and w1 < w0 - 0.5 and SkWeaponFx.family_in_hand(v, slot) == "blade",
		"the cast key with the sword in his hand lays Tide's touch, for Will", "will %.1f -> %.1f %s" % [w0, w1, str(heard["out"])])

	# ---- ACT6 the forge
	v.session.surfaces.credit_coin(slot, 60)
	v.session.purse.reconcile(slot)
	await _bout_over()
	var open := await _open_forge()
	LJ.press_card(v, "buy")
	await _frames(6)
	var inv0: Dictionary = (v.session.surfaces.player_state(slot)["inventory"] as Dictionary).duplicate()
	var had := v.valley_gear.gear.ledger.list_items(slot).size()
	var rows := LJ.card_ids(v)
	var melted := LJ.press_card(v, "melt")
	await _frames(8)
	var inv1: Dictionary = v.session.surfaces.player_state(slot)["inventory"]
	LJ.press_card(v, "leave")
	await _frames(6)
	_gate("ACT6", open and melted and int(inv1.get("iron", 0)) == int(inv0.get("iron", 0)) + 1 and int(inv1.get("timber", 0)) == int(inv0.get("timber", 0)) - 1
		and v.valley_gear.gear.ledger.list_items(slot).size() == had - 1 and SkWeaponFx.family_in_hand(v, slot) == "blade",
		"the forge's card breaks up the spare blade for its iron", "rows %s iron %s -> %s" % [str(rows), str(inv0.get("iron", 0)), str(inv1.get("iron", 0))])

	# ---- ACT7 the wall
	var up := await _at_the_wall()
	_gate("ACT7", up > -0.1 and v.player_actor.wall_steps > 0, "forward and the jump key at a wall of 2.3 m: he is on top of it (at its foot before)", "%.2f m from the top, before %.2f; pulled up %d" % [up, foot, v.player_actor.wall_steps])

	# ---- ACT8 kept
	await _press(&"quick_save")
	await _frames(30)
	await _press(&"quick_load")
	await _frames(60)
	bk = _book()
	await _to_hour(10)
	await _bout()
	await _bare()
	var once := await _shove_him(8)
	_gate("ACT8", bk.has_perk(slot, "unarmed_1a") and bk.has_perk(slot, "mysteries_2b") and bool(once.get("ok", false)), "saved and loaded, the acts are still his: the shove key throws again", str(once))
	await _end(j)


func _end(j: Dictionary) -> void:
	keep_well = false
	await LJ.finish(self, j)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _base_orphans
	_gate("ACT9", orphans <= 0, "zero orphan nodes", str(orphans))
	print("SK acts: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 or checks < 10 else 0)
