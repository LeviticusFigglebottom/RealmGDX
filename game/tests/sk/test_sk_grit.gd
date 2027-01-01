extends SceneTree
## Cloud SK part grit: brawling (unarmed), athletics and smithing lived in the walked valley, from New Journey, by
## player commands only (walk, face, the move / sprint / attack / weapon-slot / interact / quick save / quick load
## actions, the loadout's equip as the loadout screen sends it, the cards' buttons).
##   GRIT0  New Journey boots the valley; the skill book is bound with the grit hook
##   GRIT1  unarmed (a): fists in slot 4, blows on the timber post raise the tree's unarmed XP (weapon_hit:unarmed)
##   GRIT2  athletics (a): walking 30 m and running at a sprint (move + sprint held) raise athletics
##          (stride:walk, stride:run); before any perk the sprint tops out at RigActor.SPRINT
##   GRIT3  smithing (a): a shift at the smithy's forge raises the tree's smithing (smithing:shift) and the shift's
##          toast names the tree's level; a knife made at the forge card raises it again (smithing:craft)
##   GRIT4  (b) a rest at the Flagon's door opens the choice card; its buttons choose unarmed_1b, athletics_1a,
##          smithing_1b, smithing_2b, smithing_3a (levels seeded with book.seed_slot to reach the tiers quickly:
##          unarmed 25, athletics 25, smithing 75 - the only thing not done by play)
##   GRIT5  (c) unarmed_1b: with fists in hand the body's poise_mult is WeaponSkills' x 1.2; (d) the other side's
##          legacy perk (unarmed_25) stays locked and stamina_mult is WeaponSkills' own
##   GRIT6  (c) athletics_1a: the body carries sprint_mult 1.1 and a held sprint now reaches SPRINT x 1.1;
##          (d) the other side's wind_mult is not on the body
##   GRIT7  (c) smithing_1b: a forge shift pays wage + skilled-hand bonus + 3; (d) smithing_1a's hand is not added
##          (StationCraft.hand_of == skill_of)
##   GRIT8  (c) smithing_2b: the forge buyer's quote is the fair price x 1.12 and the sale pays it; (d) smithing_3b's
##          day cap is not raised (sales_cap == SALES_PER_DAY)
##   GRIT9  (c) smithing_3a: a piece begun by hand at the forge needs 4 strikes, not 5
##   GRIT10 quick save, quick load: the choices come back, the perks are on the body again
##   GRIT11 zero orphan nodes at the end
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_grit.gd

const SN := preload("res://tests/sk/sk_night.gd")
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


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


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


## Holds move-forward and sprint for `n` physics frames; returns the top move_speed seen.
func _run_sprint(v: LivingValley, n: int) -> float:
	var top := 0.0
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	for _i in n:
		await physics_frame
		top = maxf(top, v.player_actor.move_speed)
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	await _physics(20)
	return top


# ---- the forge card (ValleyCraftStations), as test_w_craft_live drives it

func _craft_button(v: LivingValley, id: String) -> Button:
	var cs := ValleyCraftStations.of(v)
	var c: Control = cs.card.card() if cs.card != null else null
	for i in 24:
		var b: Button = c.call(&"choice_button_at", i) as Button if c != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


func _craft_choose(v: LivingValley, id: String) -> Dictionary:
	var b := _craft_button(v, id)
	if b == null or b.disabled:
		return {"ok": false, "error": "no button " + id, "missing": b == null}
	ValleyCraftStations.of(v).last_result = {}
	b.pressed.emit()
	await _frames(1)
	return ValleyCraftStations.of(v).last_result


func _goto_forge(v: LivingValley) -> bool:
	var econ := ValleyEconomyBinding.of(v)
	var at: Variant = null
	for rh: Dictionary in econ.rehost_points(v.player_actor.global_position):
		if String(rh.get("kind", "")) == "craft" and String(rh["id"]) == "forge":
			at = rh["pos"]
	if not (at is Vector3):
		return false
	var cs := ValleyCraftStations.of(v)
	cs.close()
	await _frames(1)
	var p: Vector3 = at
	await LJ.walk_to(self, v, p + Vector3(0.0, 0.0, 1.2), 0.0)
	LJ.face(v, p)
	await _frames(1)
	await LJ.press(self, v, &"interact")
	if not cs.is_open():
		var ev := LJ.action_event(&"interact")
		v._unhandled_input(ev)
		await _frames(2)
	return cs.is_open() and cs.open_station == "forge"


func _shift(v: LivingValley) -> void:
	ValleyCraftStations.of(v).close()
	await LJ.walk_to(self, v, v.world.smithy_pos, 4.5)
	await LJ.press(self, v, &"interact")
	await _frames(4)
	LJ.take_shift(v)
	await _frames(4)


func _run() -> void:
	await _frames(2)
	_base_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "sk_grit")
	var v: LivingValley = j.get("v")
	var booted := bool(j.get("ok", false))
	await _frames(20)
	var life := ValleySkillBookLife.of(v) if booted else null
	var book: SkillBook = life.ensure(v) if life != null else null
	var hook: Object = life.hook("grit") if life != null else null
	_gate("GRIT0", booted and book != null and hook != null, "New Journey boots the valley with the skill book and the grit hook",
		String(j.get("error", "")))
	if book == null or hook == null:
		await _end(j)
		return
	var slot := v.local_slot
	var ws := v.session.progression.weapon_skills
	var sl := ValleyLife.of(v).provider("skills") as ValleySkillsLife

	# ---- GRIT1: fists on the timber post
	v.action_equip_weapon_in_slot(4, "wpn.unarmed.fists")
	await LJ.press(self, v, &"weapon_slot_4")
	await _frames(20)
	var post: Vector3 = v.combat_encounters.get_target_status("dummy_timber").get("pos")
	await LJ.walk_to(self, v, post, 1.1)
	await _look(v, post)
	var ux0 := book.xp(slot, "unarmed")
	var hits0 := int(v.combat_encounters.get_target_status("dummy_timber").get("hits_taken", 0))
	for _k in 4:
		await _swing(v)
	var hits1 := int(v.combat_encounters.get_target_status("dummy_timber").get("hits_taken", 0))
	var ux1 := book.xp(slot, "unarmed")
	_gate("GRIT1", hits1 > hits0 and ux1 > ux0 and float((book.state(slot).get("practice", {}) as Dictionary).get("weapon_hit:unarmed", 0.0)) > 0.0,
		"blows with bare fists on the post raise the tree's unarmed XP",
		"weapon %s hits %d->%d xp %.2f->%.2f" % [String(v.weapon_loadout.get_active_loadout().get("weapon_id", "")), hits0, hits1, ux0, ux1])

	# ---- GRIT2: walking and running
	var ax0 := book.xp(slot, "athletics")
	var start := v.player_actor.global_position
	await LJ.walk_to(self, v, start + Vector3(30.0, 0.0, 0.0), 0.0)
	await _frames(10)
	var walked: Dictionary = (hook.get(&"last_uses") as Dictionary).get("stride:walk", {})
	var ax1 := book.xp(slot, "athletics")
	await _look(v, v.player_actor.global_position + Vector3(30.0, 0.0, 0.0))
	var top0 := await _run_sprint(v, 180)
	await _frames(10)
	var ran: Dictionary = (hook.get(&"last_uses") as Dictionary).get("stride:run", {})
	var ax2 := book.xp(slot, "athletics")
	_gate("GRIT2", bool(walked.get("ok", false)) and ax1 > ax0 and bool(ran.get("ok", false)) and ax2 > ax1
		and top0 > RigActor.WALK and top0 <= RigActor.SPRINT + 0.01,
		"walking and a held sprint raise athletics; with no perk the sprint tops out at SPRINT",
		"xp %.2f->%.2f->%.2f walk=%s run=%s top %.2f" % [ax0, ax1, ax2, str(walked), str(ran), top0])

	# ---- GRIT3: the forge shift and the forge card
	var sx0 := book.xp(slot, "smithing")
	await _shift(v)
	var shifted: Dictionary = (hook.get(&"last_uses") as Dictionary).get("smithing:shift", {})
	var sx1 := book.xp(slot, "smithing")
	var sl1 := book.level(slot, "smithing")          # (a beginner's levels run: the knife after it is another one)
	var t_end := sl.clock_s() + 12.0
	var shift_line := ""
	while sl.clock_s() < t_end and shift_line == "":
		for ln: String in sl.toast_log:
			if ln.begins_with("Smithing "):
				shift_line = ln
		await process_frame
	var surf := v.session.surfaces
	if surf.coin_of(slot) < 200:
		surf.credit_coin(slot, 200 - surf.coin_of(slot))   # pocket money for the smith's iron (not a skill)
		v.session.purse.reconcile(slot)
	var opened := await _goto_forge(v)
	var lot := await _craft_choose(v, "buy")
	var made := await _craft_choose(v, "make")
	var crafted: Dictionary = (hook.get(&"last_uses") as Dictionary).get("smithing:craft", {})
	var sx2 := book.xp(slot, "smithing")
	_gate("GRIT3", bool(shifted.get("ok", false)) and sx1 > sx0 and _told(shift_line, sl1)
		and opened and bool(made.get("ok", false)) and bool(crafted.get("ok", false)) and sx2 > sx1,
		"a forge shift and a knife made at the forge raise the tree's smithing; the shift's toast names the tree's level",
		"xp %.2f->%.2f->%.2f line=%s open=%s lot=%s made=%s" % [sx0, sx1, sx2, shift_line, str(opened), str(lot.get("ok", "")), str(made)])
	ValleyCraftStations.of(v).close()
	await _frames(2)

	# ---- GRIT4: a rest by the fire opens the choice card
	book.unchoose(slot, "smithing", 1)   # the start chose smithing's first tier (side a); a teacher would unlearn it
	book.seed_slot(slot, {"levels": {"unarmed": 25, "athletics": 25, "smithing": 75}})   # to reach the tiers quickly
	var want := {"unarmed:1": "b", "athletics:1": "a", "smithing:1": "b", "smithing:2": "b", "smithing:3": "a"}
	var e2 := FlagonDoor.of(v).entry()
	var rest_spot: Vector3 = (e2["door"] as Vector3) + (e2["out_dir"] as Vector3) * 2.4
	LJ.stand(v, rest_spot)
	await _physics(2)
	if FlagonDoor.of(v).own_hall():      # a journey of the town's own hall: the bed is asked for at the bar
		await LJ.stand_for_rest(self, v)
	var rc0 := int(surf.player_state(slot).get("rest_count", 0))
	v.action_context_interact()
	await _frames(10)
	await SN.answer_inn(self, v)   # the inn asks first (lane N item 8): Sleep, or wait for dusk and then Sleep
	for _i in 240:
		if life.card_open():
			break
		await process_frame
	var rc1 := int(surf.player_state(slot).get("rest_count", 0))
	var card_opened := life.card_open()
	var chosen: Array[String] = []
	var guard := 0
	while life.card_open() and life.last_card.has("skill") and guard < 40:
		guard += 1
		var c := life.last_card
		var k := "%s:%d" % [String(c["skill"]), int(c["tier"])]
		var pid := String(c[String(want.get(k, "a"))])
		life.choose_on_card("perk:" + pid)
		chosen.append(pid)
		await _frames(1)
	if life.card_open():
		life.choose_on_card("later")   # the points card after the perks: decide later
		await _frames(1)
	var all_in := true
	for k: String in want:
		var parts := k.split(":")
		var pid2 := String(book.pair(parts[0], int(parts[1]))[0 if want[k] == "a" else 1])
		if not book.has_perk(slot, pid2):
			all_in = false
	_gate("GRIT4", rc1 > rc0 and card_opened and all_in and book.pending(slot).is_empty(),
		"a rest at the Flagon's door opens the choice card; its buttons choose the five grit perks",
		"rest %d->%d card=%s chosen=%s" % [rc0, rc1, str(card_opened), str(chosen)])
	await _frames(10)

	# ---- GRIT5: unarmed_1b felt with fists in hand
	await LJ.press(self, v, &"weapon_slot_4")
	await _frames(10)
	var key := ValleySkillsLife.weapon_key(v)
	var raw := ws.felt_combat_mods(slot, key) if key != "" else {}
	var mods: Dictionary = v.player_actor.skill_mods
	var want_poise := clampf(float(raw.get("poise_mult", 1.0)) * 1.2, 1.0, float(WeaponSkills.FELT_CAPS["poise_mult_max"]))
	_gate("GRIT5", String(mods.get("family", "")) == "unarmed" and absf(float(mods.get("poise_mult", 0.0)) - want_poise) < 0.001
		and not book.legacy_allowed(slot, "unarmed_25") and absf(float(mods.get("stamina_mult", 0.0)) - float(raw.get("stamina_mult", 1.0))) < 0.001,
		"Heavy Hands: fists break a fifth more poise; the other side's legacy perk stays locked, stamina is WeaponSkills' own",
		"mods %s raw %s" % [str(mods), str(raw)])

	# ---- GRIT6: athletics_1a on the body
	await _frames(4)
	var am: Dictionary = v.player_actor.athletic_mods
	await _look(v, v.player_actor.global_position + Vector3(-30.0, 0.0, 0.0))
	var top1 := await _run_sprint(v, 180)
	_gate("GRIT6", is_equal_approx(float(am.get("sprint_mult", 0.0)), 1.1) and not am.has("wind_mult")
		and top1 > RigActor.SPRINT + 0.3 and top1 <= RigActor.SPRINT * 1.1 + 0.01,
		"Long Legs: the body carries sprint_mult 1.1 and a held sprint reaches SPRINT x 1.1; the other side's wind is not on it",
		"mods %s top %.2f (before %.2f)" % [str(am), top1, top0])

	# ---- GRIT7: smithing_1b, a forge shift pays 3 more
	var led := ValleyEconomyBinding.of(v).ledger()
	var craft0 := TradeSkills.level_of(led, slot, "craft")
	var c0 := surf.coin_of(slot)
	await _shift(v)
	var c1 := surf.coin_of(slot)
	var wage := int((ValleySurfaces.WORKPLACES[&"smithy"] as Dictionary)["wage"])
	var sc := StationCraft.of(v.session)
	_gate("GRIT7", c1 - c0 == wage + TradeSkills.shift_bonus_cp(craft0) + 3 and int(sl.last_shift.get("bonus_cp", -1)) == TradeSkills.shift_bonus_cp(craft0) + 3
		and is_equal_approx(sc.hand_of(v.session, slot, "forge"), float(sc.skill_of(slot, "forge"))),
		"Hired Hand: a forge shift pays 3 copper more; the other side's hand is not added",
		"purse %d->%d wage %d bonus %d shift %s hand %.1f skill %d" % [c0, c1, wage, TradeSkills.shift_bonus_cp(craft0), str(sl.last_shift),
			sc.hand_of(v.session, slot, "forge"), sc.skill_of(slot, "forge")])

	# ---- GRIT8: smithing_2b, the forge buyer pays an eighth more
	await _goto_forge(v)
	await _craft_choose(v, "buy")
	await _craft_choose(v, "make")
	var best := sc.best_piece(v.session, slot, "forge")
	var q: Dictionary = sc.quote(v.session, slot, "forge", best) if best != null else {}
	# W: a piece's fair worth has the town's prices in it already (StationCraft.town_cost), so they are not counted again.
	var plain := maxi(1, int(round(float(q.get("fair", 0)) * float(q.get("glut_factor", 1.0)))))
	var c2 := surf.coin_of(slot)
	var sold := await _craft_choose(v, "sell")
	var c3 := surf.coin_of(slot)
	_gate("GRIT8", best != null and int(q.get("price", 0)) > plain and absf(float(q.get("price", 0)) - float(q.get("fair", 0)) * float(q.get("glut_factor", 1.0)) * 1.12) <= 1.0
		and bool(sold.get("ok", false)) and c3 - c2 == int(sold.get("price_cp", -1)) and StationCraft.sales_cap(v.session, slot, "forge") == StationCraft.SALES_PER_DAY,
		"Smith's Word: the forge's buyer pays an eighth more and the sale pays it; the other side's day cap is not raised",
		"quote %s plain %d sold %s purse %d->%d" % [str(q), plain, str(sold), c2, c3])

	# ---- GRIT9: smithing_3a, one strike fewer by hand
	if surf.coin_of(slot) < 400:
		surf.credit_coin(slot, 400 - surf.coin_of(slot))   # pocket money for the smith's iron (not a skill)
		v.session.purse.reconcile(slot)
	var md := await _craft_choose(v, "mode:deep")
	var lot2 := await _craft_choose(v, "buy")
	var begun := await _craft_choose(v, "deep:begin")
	var tel := sc.telemetry(v.session, slot)
	_gate("GRIT9", bool(begun.get("ok", false)) and int(tel.get("target", 0)) == 4,
		"Fewer Heats: a piece worked by hand at the forge needs 4 strikes, not 5",
		"mode %s buy %s begin %s tel %s ids %s" % [str(md), str(lot2), str(begun), str(tel), str(LJ.card_ids(v))])
	await _craft_choose(v, "leave")
	await _frames(2)

	# ---- GRIT10: quick save, quick load
	var before := book.chosen_perks(slot)
	await LJ.press(self, v, &"quick_save")
	await _frames(4)
	await LJ.press(self, v, &"quick_load")
	await _frames(40)
	var life2 := ValleySkillBookLife.of(v)
	var book2: SkillBook = life2.ensure(v) if life2 != null else null
	await _frames(10)
	var am2: Dictionary = v.player_actor.athletic_mods
	_gate("GRIT10", book2 != null and str(book2.chosen_perks(slot)) == str(before) and is_equal_approx(float(am2.get("sprint_mult", 0.0)), 1.1),
		"quick load brings the choices back and the perks are on the body again",
		"%s vs %s mods %s" % [str(before), str(book2.chosen_perks(slot)) if book2 != null else "-", str(am2)])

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
	_gate("GRIT11", orphans <= 0, "zero orphan nodes after the launcher is torn down", str(orphans))
	print("SK GRIT: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## The toast names the tree's own level: the last one worth telling (the first, and each fifth) that the shift reached.
func _told(line: String, level: int) -> bool:
	return line.contains("Smithing %d." % (level - level % 5 if level >= 5 else 1))
