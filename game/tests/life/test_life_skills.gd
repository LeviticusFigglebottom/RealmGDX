extends SceneTree
## B2 cloud X, part skills: weapon skills and trades lived in the walked valley, from New Journey, by player commands
## only (walk, face, the attack / weapon-slot / interact / quick save / quick load actions, the card's buttons).
##   SK1  the blade in hand (level 25, perk Flowing Edge) is on the player's body: less stamina, more reach
##   SK2  pressing attack at the yard's timber post lands blows; the swing's stamina is the table's x the skill's
##        (measurably less), the swing's reach carries the skill's reach; a dummy teaches a level-25 blade nothing
##        (the anti-cheese rule stays)
##   SK3  the dagger in slot 2 (short blades, untrained) costs the full table stamina: the perk is what differs
##   SK4  dagger blows on the post raise short-blade XP and its level
##   SK5  the world answers: when the skill tree's short blade rises (a few more dagger blows if one level step is not
##        reached yet), the tree's toast "Your <work> improves: level N." is on the HUD
##   SK2b the post that teaches the blade nothing says so (AUDIT_1 round 2, R8)
##   SK6  the drill-master at the drill ring: E opens his card; a blade lesson costs its price and raises the level,
##        and the skill tree hears it (its blade XP rises by the lesson)
##   SK7  a second lesson is paid and learnt; planted fault: a third the same day is refused, nothing paid or learned
##
## Cloud SK (part might) update, with the reason: the skill tree (ValleySkillBookLife) took over the weapon toasts
## (ValleySkillsLife._watch_levels steps aside once WeaponSkills.perk_gate is bound) and the tree has its own level
## curve (30 + 3 x level XP a step, at the attribute's and focus's rate). So SK5 reads the tree's toast log
## (ValleySkillBookLife.toast_log, line "Your <work> improves: level N.") at the tree's level, and SK6 checks the
## tree's blade XP instead of a toast (one lesson is one WeaponSkills level but less than one tree level at 25).
## The trees speak at most NOTICE_BUDGET times in NOTICE_WINDOW_S and tell a level at 1 and every 5: SK5 passes when
## the level-1 line is shown, or when it waits its turn in the queue because the budget is spent (told later, not lost).
## SK5 needs the short-blade tree (data/progression/skill_trees/short.json, cloud SK part finesse): before that part
## is merged it fails with "short tree absent". SK6/SK7 failing with reason=unknown was the typed-array bug in
## WeaponSkills.record_combat_use (fixed in 0f49ea60).
##   SK8  a shift at the smithy's forge (its own E) raises smithing and pays a skilled hand's bonus
##   SK9  the Character sheet's model shows the families with level, next perk, what it does and what is felt,
##        and smithing with its forge pay
##   SK10 quick save, the forge refuses a second shift that evening, a night at the Flagon and the morning's shift,
##        quick load: skills, smithing, purse and lessons come back as saved; the load
##        raises no toasts and the felt numbers are back on the body
##   SK11 zero orphan nodes at the end
##
## Run: godot --headless --path game --script res://tests/life/test_life_skills.gd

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


## The camera looks where the body faces (third person: the lens behind him), as a player turning to a target does.
func _look(v: LivingValley, at: Vector3) -> void:
	LJ.face(v, at)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
		v.player_ctrl.cam_pitch = 0.0
	await _frames(3)


## Waits for full stamina, then one press of attack. Returns {spent, tuned, swing (the swing's report)}.
func _swing(v: LivingValley) -> Dictionary:
	var n := 0
	while v.player_actor.vitals.stamina < v.player_actor.vitals.max_stamina - 0.001 and n < 900:
		await process_frame
		n += 1
	await _frames(20)          # the last swing's recovery is over
	var st0 := v.player_actor.vitals.stamina
	Input.action_press(&"attack")
	await _frames(3)
	Input.action_release(&"attack")
	var st1 := v.player_actor.vitals.stamina
	await _frames(45)
	return {"spent": st0 - st1, "tuned": v.player_actor.fsm.tuned_stamina(false), "swing": v.last_melee_swing.duplicate()}


func _press_slot(v: LivingValley, action: StringName) -> void:
	await LJ.press(self, v, action)
	await _frames(20)


## Waits (up to `max_s` seconds of the valley's own clock, as the toasts count it) for a toast line containing `needle`.
func _wait_toast(sl: ValleySkillsLife, needle: String, max_s := 12.0) -> bool:
	var game_end := sl.clock_s() + max_s
	var t_end := Time.get_ticks_msec() + 180000
	while sl.clock_s() < game_end and Time.get_ticks_msec() < t_end:
		for line: String in sl.toast_log:
			if line.contains(needle):
				return true
		await process_frame
	return false


## Waits (the valley's own clock, as `_wait_toast`) for the skill tree's toast line `line` (cloud SK).
func _wait_tree_toast(sbl: ValleySkillBookLife, sl: ValleySkillsLife, line: String, max_s := 12.0) -> bool:
	var game_end := sl.clock_s() + max_s
	var t_end := Time.get_ticks_msec() + 180000
	while sl.clock_s() < game_end and Time.get_ticks_msec() < t_end:
		if sbl.toast_log.has(line) or _tree_toast_waiting(sbl, line):
			return true
		await process_frame
	return false


## The line waits in the tree's queue because the notice budget is spent (it is told when the window frees).
func _tree_toast_waiting(sbl: ValleySkillBookLife, line: String) -> bool:
	if sbl._shown_at.size() < ValleySkillBookLife.NOTICE_BUDGET:
		return false
	for q: Dictionary in sbl._queue:
		if String(q.get("text", "")) == line:
			return true
	return false


func _run() -> void:
	await _frames(2)
	_base_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_skills")
	var v: LivingValley = j.get("v")
	_gate("SK0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	var slot := v.local_slot
	var ws := v.session.progression.weapon_skills
	var sl := ValleyLife.of(v).provider("skills") as ValleySkillsLife
	await _frames(20)

	# ---- SK1: the blade in hand is felt
	var mods: Dictionary = v.player_actor.skill_mods
	var blade0 := ws.get_skill(slot, "blade")
	_gate("SK1", sl != null and String(mods.get("family", "")) == "blade" and (mods.get("perks", []) as Array).has("blade_25")
		and float(mods.get("stamina_mult", 1.0)) < 0.95 and float(mods.get("reach_add_m", 0.0)) > 0.05,
		"the blade's level and perk are on the player's body", str(mods))

	# ---- SK2: blows on the timber post with the blade
	var post: Vector3 = v.combat_encounters.get_target_status("dummy_timber").get("pos")
	await LJ.walk_to(self, v, post, 1.3)
	await _look(v, post)
	var hits0 := int(v.combat_encounters.get_target_status("dummy_timber").get("hits_taken", 0))
	var sw_blade := await _swing(v)
	await _swing(v)
	var hits1 := int(v.combat_encounters.get_target_status("dummy_timber").get("hits_taken", 0))
	var bl_sw: Dictionary = sw_blade["swing"]
	var want_spent := float(sw_blade["tuned"]) * float(mods.get("stamina_mult", 1.0))
	var eco := ValleyEconomyBinding.of(v)
	_gate("SK2", hits1 >= hits0 + 2 and absf(float(sw_blade["spent"]) - want_spent) < 0.15 and float(sw_blade["spent"]) < float(sw_blade["tuned"]) - 1.0
		and is_equal_approx(float(bl_sw.get("skill_reach_add_m", 0.0)), float(mods.get("reach_add_m", -1.0)))
		and int(ws.get_skill(slot, "blade").get("xp", -1)) == int(blade0.get("xp", -2))
		and String(eco.last_skill_use.get("cap_reason", "")) == "dummy_level_cap_reached",
		"attack lands on the post; the blade swing costs table x skill stamina and reaches farther; a post teaches a level-25 blade nothing",
		"hits %d->%d spent %.3f tuned %.1f want %.3f reach+%.2f xp %d->%d cap=%s" % [hits0, hits1, float(sw_blade["spent"]), float(sw_blade["tuned"]),
			want_spent, float(bl_sw.get("skill_reach_add_m", 0.0)), int(blade0.get("xp", 0)), int(ws.get_skill(slot, "blade").get("xp", 0)),
			String(eco.last_skill_use.get("cap_reason", ""))])

	# ---- SK2b (AUDIT_1 round 2, R8): the post that teaches the blade nothing says so
	var post_told := await _wait_toast(sl, "post has taught your blade work all it can")
	_gate("SK2b", post_told, "the post that teaches a level-25 blade nothing says so once, and where the rest is learnt", str(sl.toast_log))

	# ---- SK3: the untrained dagger pays the full table
	await _press_slot(v, &"weapon_slot_2")
	var t_mods := sl.clock_s() + 2.0
	while String(v.player_actor.skill_mods.get("family", "")) != "short" and sl.clock_s() < t_mods:
		await process_frame
	var dmods: Dictionary = v.player_actor.skill_mods
	var short0 := ws.get_skill(slot, "short")
	await _look(v, post)
	var sw_dag := await _swing(v)
	_gate("SK3", String(dmods.get("family", "")) == "short" and is_equal_approx(float(dmods.get("stamina_mult", 0.0)), 1.0)
		and absf(float(sw_dag["spent"]) - float(sw_dag["tuned"])) < 0.15
		and float(sw_blade["spent"]) / float(sw_blade["tuned"]) < float(sw_dag["spent"]) / float(sw_dag["tuned"]) - 0.05,
		"the untrained dagger costs the table's full stamina: the blade's perk and level are what differ",
		"dagger mods %s; blade %.3f of table, dagger %.3f of table (spent %.3f, table %.2f)" % [str(dmods), float(sw_blade["spent"]) / float(sw_blade["tuned"]),
			float(sw_dag["spent"]) / maxf(0.01, float(sw_dag["tuned"])), float(sw_dag["spent"]), float(sw_dag["tuned"])])

	# ---- SK4: dagger practice on the post raises short blades
	for _k in 3:
		await _swing(v)
	var short1 := ws.get_skill(slot, "short")
	_gate("SK4", int(short1.get("xp", 0)) > int(short0.get("xp", 0)) and int(short1.get("level", 0)) >= 1 and int(short0.get("level", 0)) == 0,
		"dagger blows on the post raise short-blade XP and level", "xp %d->%d level %d->%d" % [int(short0.get("xp", 0)), int(short1.get("xp", 0)),
			int(short0.get("level", 0)), int(short1.get("level", 0))])

	# ---- SK5: the world answers (the skill tree's toast, cloud SK)
	var sbl := ValleySkillBookLife.of(v)
	var bk: SkillBook = sbl.book() if sbl != null else null
	var toasted := false
	var needle := ""
	var hud_seen := false
	var tree_lvl := 0
	if bk != null and bk.skills.has("short"):
		var extra := 0
		while bk.level(slot, "short") < 1 and extra < 10:
			await _swing(v)
			extra += 1
		tree_lvl = bk.level(slot, "short")
		var work := bk.word("skills", "short", "work")
		needle = bk.line("rose") % [work if work != "" else bk.word("skills", "short").to_lower(), tree_lvl]
		toasted = tree_lvl >= 1 and await _wait_tree_toast(sbl, sl, needle)
		var hud_txt := String(v.hud._status_toast_lbl.text) if v.hud != null and v.hud._status_toast_lbl != null else ""
		hud_seen = hud_txt.contains(needle) or sbl.toast_log.has(needle) or _tree_toast_waiting(sbl, needle)
	_gate("SK5", toasted and hud_seen, "a toast tells the player the short blade rose (the skill tree's toast)",
		("short tree absent (cloud SK part finesse not merged)" if bk == null or not bk.skills.has("short") else
		"tree level %d needle=%s log=%s shown %d queued %s" % [tree_lvl, needle, str(sbl.toast_log), sbl._shown_at.size(), str(sbl._queue)]))

	# ---- SK6: the drill-master
	await _press_slot(v, &"weapon_slot_1")
	var tp := sl.trainer_pos(v)
	await LJ.walk_to(self, v, tp, 1.2)
	var prompt := LJ.prompt(v)
	await LJ.press(self, v, &"interact")
	var ids := LJ.card_ids(v)
	var coin0 := v.session.surfaces.coin_of(slot)
	var blade_a := ws.get_skill(slot, "blade")
	var bk6: SkillBook = ValleySkillBookLife.of(v).book()
	var tree_xp_a := bk6.xp(slot, "blade") if bk6 != null else -1.0
	var price := ValleySkillLessons.price_cp(int(blade_a.get("level", 0)))
	var pressed := LJ.press_card(v, "lesson_blade")
	await _frames(4)
	var coin1 := v.session.surfaces.coin_of(slot)
	var blade_b := ws.get_skill(slot, "blade")
	var lessons := ValleySkillLessons.of(v.session)
	var tree_xp_b := bk6.xp(slot, "blade") if bk6 != null else -1.0
	_gate("SK6", prompt.contains("drill-master") and ids.has("lesson_blade") and pressed and coin1 == coin0 - price
		and int(blade_b.get("level", 0)) == int(blade_a.get("level", 0)) + 1 and lessons.taken(slot) == 1 and tree_xp_b > tree_xp_a + 1.0,
		"the drill-master's lesson costs its price and raises the blade a level; the skill tree's blade hears it",
		"prompt=%s coin %d->%d price %d blade %d->%d taken %d tree xp %.1f->%.1f" % [prompt, coin0, coin1, price, int(blade_a.get("level", 0)),
			int(blade_b.get("level", 0)), lessons.taken(slot), tree_xp_a, tree_xp_b])

	# ---- SK7: a second lesson the same day is refused, for this family and for another
	# (AUDIT_2 #6: a lesson takes its hour and is one a day, until the dawn after it, as the forge's shift; it was two
	# a day, both in one game minute. test_fix_lessons plays the whole bound.)
	var short_a := ws.get_skill(slot, "short")
	var sprice := ValleySkillLessons.price_cp(int(short_a.get("level", 0)))
	if LJ.card_ids(v).is_empty():
		await LJ.press(self, v, &"interact")
	LJ.press_card(v, "lesson_short")
	await _frames(4)
	var coin2 := v.session.surfaces.coin_of(slot)
	var short_b := ws.get_skill(slot, "short")
	var second_ok := String(sl.last_lesson.get("reason", "")) == "today" and coin1 >= sprice and coin2 == coin1 and lessons.taken(slot) == 1
	var blade_c := ws.get_skill(slot, "blade")
	LJ.press_card(v, "lesson_blade")
	await _frames(4)
	var refused_ok := second_ok and String(sl.last_lesson.get("reason", "")) == "today" and v.session.surfaces.coin_of(slot) == coin2 \
		and int(ws.get_skill(slot, "blade").get("xp", -1)) == int(blade_c.get("xp", -2)) and lessons.taken(slot) == 1 \
		and int(short_b.get("xp", -1)) == int(short_a.get("xp", -2))
	_gate("SK7", refused_ok, "a second lesson the same day is refused in any family: nothing paid, nothing learned",
		"short price %d purse %d->%d->%d reason=%s taken=%d" % [sprice, coin1, coin2, v.session.surfaces.coin_of(slot), String(sl.last_lesson.get("reason", "")), lessons.taken(slot)])
	LJ.press_card(v, "leave")
	await _frames(4)

	# ---- SK8: a shift at the forge
	var led := eco.ledger()
	var craft0 := TradeSkills.level_of(led, slot, "craft")
	var c_before := v.session.surfaces.coin_of(slot)
	await LJ.walk_to(self, v, v.world.smithy_pos, 4.5)
	await LJ.press(self, v, &"interact")
	await _frames(4)
	LJ.take_shift(v)
	await _frames(4)
	var craft1 := TradeSkills.level_of(led, slot, "craft")
	var c_after := v.session.surfaces.coin_of(slot)
	var wage := int((ValleySurfaces.WORKPLACES[&"smithy"] as Dictionary)["wage"])
	var bonus := TradeSkills.shift_bonus_cp(craft0)
	var shift_toast := await _wait_toast(sl, "mithing")
	_gate("SK8", craft1 > craft0 and bonus > 0 and c_after == c_before + wage + bonus and int(sl.last_shift.get("bonus_cp", -1)) == bonus and shift_toast,
		"a forge shift raises smithing and the smith pays the skilled hand's bonus",
		"craft %.1f->%.1f purse %d->%d (wage %d + bonus %d) toasts=%s pending=%d" % [craft0, craft1, c_before, c_after, wage, bonus, str(sl.toast_log), sl.pending_toasts()])

	# ---- SK9: the Character sheet
	var model := CharacterInventoryModel.new(v.session, slot)
	var cards := model.skill_cards()
	var fam_seen := 0
	var blade_card: Dictionary = {}
	var craft_card: Dictionary = {}
	for c: Dictionary in cards:
		if String(c.get("category", "")) == "weapon":
			fam_seen += 1
			if String(c.get("family", "")) == "blade":
				blade_card = c
		elif String(c.get("skill_id", "")) == "craft":
			craft_card = c
	var blade_lines := " | ".join(PackedStringArray(blade_card.get("lines", [])))
	var craft_lines := " | ".join(PackedStringArray(craft_card.get("lines", [])))
	_gate("SK9", fam_seen == 6 and int(blade_card.get("level", 0)) == int(blade_b.get("level", -1)) and blade_lines.contains("Felt now:")
		and blade_lines.contains("less stamina") and String((blade_card.get("next_perk", {}) as Dictionary).get("doc", "")) != ""
		and craft_lines.contains("Forge shifts pay") and int(craft_card.get("shift_bonus_cp", -1)) == TradeSkills.shift_bonus_cp(craft1),
		"the Character sheet shows six families (level, next perk, what it does, what is felt) and smithing's forge pay",
		"blade: %s || craft: %s" % [blade_lines, craft_lines])

	# ---- SK10: quick save, another shift, quick load
	var saved := {"blade_xp": int(ws.get_skill(slot, "blade").get("xp", 0)), "short_xp": int(ws.get_skill(slot, "short").get("xp", 0)),
		"craft": craft1, "coin": v.session.surfaces.coin_of(slot), "taken": lessons.taken(slot), "spent": lessons.spent_cp(slot)}
	await LJ.press(self, v, &"quick_save")
	await _frames(4)
	# A shift is once a day (AUDIT_1 item 4): the same evening the forge refuses, so the player sleeps at the Flagon
	# (interact 2 m out from its door, under the rest's words: E does nothing where the HUD shows none, QA audit 1
	# item 3) and works the next morning's shift before loading.
	await LJ.walk_to(self, v, v.world.smithy_pos, 4.5)
	await LJ.press(self, v, &"interact")
	await _frames(4)
	var refused_same_day := TradeSkills.level_of(eco.ledger(), slot, "craft") == craft1
	var fe := FlagonDoor.of(v).entry()
	var fdoor: Vector3 = fe["door"]
	var fod: Vector3 = fe["out_dir"]
	await LJ.walk_to(self, v, fdoor + fod * 2.0, 0.0)
	LJ.face(v, fdoor + fod * 9.0)
	await _frames(2)
	if FlagonDoor.of(v).own_hall():      # a journey of the town's own hall: the bed is asked for at the bar
		await LJ.stand_for_rest(self, v)
	await LJ.press(self, v, &"interact")
	await LJ.answer_inn(self, v)   # lane N time: the Flagon asks first
	await _frames(10)
	await LJ.walk_to(self, v, v.world.smithy_pos, 4.5)
	await LJ.press(self, v, &"interact")
	await _frames(4)
	LJ.take_shift(v)
	await _frames(4)
	var moved := refused_same_day and TradeSkills.level_of(eco.ledger(), slot, "craft") > craft1
	var log_n := sl.toast_log.size()
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	ws = v.session.progression.weapon_skills
	lessons = ValleySkillLessons.of(v.session)
	var sl2 := ValleyLife.of(v).provider("skills") as ValleySkillsLife
	var game_wait := sl2.clock_s() + ValleySkillsLife.TOAST_GAP_S + ValleySkillsLife.TOAST_HOLD_S + 1.0
	var t_wait := Time.get_ticks_msec() + 180000
	while sl2.clock_s() < game_wait and Time.get_ticks_msec() < t_wait:
		await process_frame
	var back := {"blade_xp": int(ws.get_skill(slot, "blade").get("xp", 0)), "short_xp": int(ws.get_skill(slot, "short").get("xp", 0)),
		"craft": TradeSkills.level_of(ValleyEconomyBinding.of(v).ledger(), slot, "craft"), "coin": v.session.surfaces.coin_of(slot),
		"taken": lessons.taken(slot), "spent": lessons.spent_cp(slot)}
	var no_new_level_toast := true
	for i in range(log_n, sl2.toast_log.size()):
		var line := sl2.toast_log[i]
		if (line.contains("work improves") or line.contains("sharper") or line.contains("marksmanship") or line.contains("brawling")):
			no_new_level_toast = false
	var bound_back := not bool(lessons.bound_check(slot, "shift")["ok"])     # the day's shift, worked before the save
	_gate("SK10", moved and bound_back and str(back) == str(saved) and no_new_level_toast and (v.player_actor.skill_mods.get("perks", []) as Array).has("blade_25"),
		"quick load puts back skills, smithing, purse and lessons as saved; no toasts from the load; the felt numbers are back",
		"moved=%s bound_back=%s toasts_after_load=%s saved=%s back=%s" % [str(moved), str(bound_back), str(sl2.toast_log.slice(log_n)), str(saved), str(back)])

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
	_gate("SK11", orphans <= 0, "zero orphan nodes after the launcher is torn down", str(orphans))
	print("LIFE SKILLS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
