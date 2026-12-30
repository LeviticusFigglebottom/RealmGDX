extends SceneTree
## Cloud SK part wits: roguery, scouting, tactics and engineering lived in the walked valley, from New Journey, by
## player commands (walk, face, interact, the cards' buttons, the skill choice card after a rest, quick save / load).
## Two dev entries stand in where the walked game has no quick way in, and say so: the battle is opened by
## ValleyBattle.force (the hourly meeting of two hosts, which a test cannot wait for) or, when this world has no pair
## of hostile hosts in reach, by ValleyBattle.open_local (the same field a siege's assault sets), and each skill's level is
## seeded to 25 with SkillBook.seed_slot (to save the hours of practice a tier wants); the choice itself is made on
## the card the rest opens.
##   WITS1  New Journey boots the valley with the skill book and the wits hooks bound
##   WITS2  (a) scouting: walking out to unseen country clears the map and raises scouting (fog_cells)
##   WITS3  (a) roguery: lifting from a market stall raises roguery (lift_seen / lift_unseen)
##   WITS4  (a) engineering: buying a plot and choosing a plan at its table raises engineering (build_plan)
##   WITS5  (a) tactics: a battle on the field, closed when the player leaves it, raises tactics (battle_fought); with no
##          perk the battle's lines break at half
##   WITS6  (b) levels seeded to 25: dusk waited for on the inn's card by the Flagon, then a night camped on the player's
##          own plot (its table's "camp", by night only) opens the choice card at the next
##          quiet moment; its buttons pick the four perks (another skill's waiting tier takes its side a)
##   WITS7  (c) roguery_1b: the fence's quote and the coppers he pays are his cut x 1.2; (d) planted fault: with
##          roguery_1a (the other side) chosen instead the quote is his plain cut
##   WITS8  (c) scouting_1a: the map clears 46.8 m round the walker (36 x 1.3); (d) with scouting_1b: 36 m
##   WITS9  (c) tactics_1a: a battle opened with the perk breaks the player's line at 0.6 down, not 0.5;
##          (d) with tactics_1b his line breaks at 0.5 and theirs at 0.4
##   WITS10 (c) engineering_1a: the builders' wage at the table is 3/4 of the plan's and the purse pays that;
##          (d) with engineering_1b the wage is the plan's
##   WITS11 quick save and quick load keep the levels and the four choices; the hooks are bound again
##   WITS12 zero script errors and zero orphan nodes
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_wits.gd

const SN := preload("res://tests/sk/sk_night.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const SKILLS: Array[String] = ["roguery", "scouting", "tactics", "engineering"]
const PICKS := {"roguery": "roguery_1b", "scouting": "scouting_1a", "tactics": "tactics_1a", "engineering": "engineering_1a"}

var checks := 0
var fails := 0
var _log: Logger = null
var v: LivingValley = null
var slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func book() -> SkillBook:
	return SkillBook.of(v.session)


func sbl() -> ValleySkillBookLife:
	return ValleySkillBookLife.of(v)


func hook() -> Object:
	return sbl().hook("wits") if sbl() != null else null


func law() -> ValleyLaw:
	return ValleyLaw.of(v.session)


func life() -> ValleyLawLife:
	return ValleyLawLife.of(v)


func dp() -> ValleyDeedsPresenter:
	return v._deeds_presenter()


func purse() -> int:
	return v.session.surfaces.coin_of(slot)


func tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func _press_card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(2)
	return ok


## The watch's arrest card, if a guard has walked up: pay the fine when the purse can, else go quietly and sit it out.
func _answer_watch() -> void:
	if not dp().is_card_open():
		return
	var ids := LJ.card_ids(v)
	if "arrest:pay" in ids and await _press_card("arrest:pay"):
		return
	if "arrest:jail" in ids:
		await _press_card("arrest:jail")
		await _frames(4)
		await _walk_use(life().places(v).cell, 0.0)
		await _press_card("wait_out")


## One press and release of an action, as the player's key sends it (through the viewport: Input.parse_input_event).
func _press(action: StringName) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await process_frame
	Input.parse_input_event(LJ.action_event(action, false))
	await _frames(2)


## The skill choice card, if a rest opened it with something waiting: "decide later" (its button).
func _later() -> void:
	for _i in 4:
		if sbl() == null or not sbl().card_open():
			return
		if not LJ.press_card(v, "later"):
			sbl().choose_on_card("later")
		await _frames(3)


## Waits up to `n` frames for the skill card to open (it waits for a quiet moment after the night).
func _wait_card(n := 240) -> bool:
	for _i in n:
		if sbl().card_open():
			return true
		await _frames(1)
	return sbl().card_open()


## Answers the skill card by its buttons: a tier of one of `picks` takes that pick; another skill's waiting tier takes
## its side a; the points part, or anything else, "later". Returns how many of `picks` were pressed.
func _answer_card(picks: Array) -> int:
	var got := 0
	for _i in 24:
		if not sbl().card_open():
			break
		var ids := LJ.card_ids(v)
		var pick := ""
		for p: Variant in picks:
			if ids.has("perk:" + String(p)):
				pick = "perk:" + String(p)
		var other_a := String(sbl().last_card.get("a", ""))
		if pick == "" and other_a != "" and ids.has("perk:" + other_a):
			pick = "perk:" + other_a
		if pick == "":
			pick = "later"
		if not LJ.press_card(v, pick):
			sbl().choose_on_card(pick)
		if pick.trim_prefix("perk:") in picks:
			got += 1
		await _frames(4)
		if pick == "later":
			break
	return got


func _shift() -> void:
	await _answer_watch()
	await LJ.walk_to(self, v, v.world.smithy_pos, 4.5)
	await _press(&"interact")
	await _frames(2)
	LJ.take_shift(v)          # the smith asks first
	await _frames(4)


## A night at the Sunken Flagon (test_life_law's way): forge shifts first if the room cannot be paid.
func _rest() -> int:
	await _answer_watch()
	var rate := int(v.session.surfaces.room_rate(&"sunken_flagon"))
	for _i in 8:
		if purse() >= rate:
			break
		await _shift()
	var t0 := tick()
	var found := await _to_inn()
	var rc0 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	var prompt := v.interact_prompt()
	await _press(&"interact")
	await _frames(6)
	await SN.answer_inn(self, v)   # the inn asks first (lane N item 8): Sleep, or wait for dusk and then Sleep
	print("  rest: found=%s prompt '%s' rests %d->%d purse %d offered %s card %s modal %s ids %s" % [str(found), prompt, rc0,
		int(v.session.surfaces.player_state(slot).get("rest_count", 0)), purse(), str(book().state(slot).get("offered_rest", "-")),
		str(sbl().card_open()), str(sbl()._modal_busy(v)), str(LJ.card_ids(v))])
	return tick() - t0


## Walks to the rest spot by the Flagon's door, where the HUD's prompt says "Rest" (test_sk_reach_player's way).
func _to_inn() -> bool:
	var door := FlagonDoor.of(v).rest_point(v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	await LJ.walk_to(self, v, door, 0.5)
	var found: bool = FlagonDoor.of(v).own_hall() and await LJ.stand_for_rest(self, v)      # a journey of the town's own hall: the bed is asked for at the bar
	for r: float in ([] if found else [2.5, 3.5, 4.5, 5.5]):
		for k in 12:
			var a := TAU * float(k) / 12.0
			LJ.stand(v, door + Vector3(cos(a) * r, 0.0, sin(a) * r), door)
			await _frames(2)
			if v.interact_prompt().to_lower().contains("rest"):
				found = true
				break
		if found:
			break
	if not found:
		# no "Rest" on the HUD's prompt here: the old way, a few steps out from the door, facing away from it
		var e := FlagonDoor.of(v).entry()
		var dr: Vector3 = e["door"]
		var od: Vector3 = e["out_dir"]
		for dist: float in [5.0, 6.5, 4.0]:
			await LJ.walk_to(self, v, dr + od * dist, 0.0)
			LJ.face(v, dr + od * (dist + 4.0))
			await _frames(1)
			if v.interact_target().is_empty():
				break
	return found


## By day: the inn's card by the Flagon waits until dusk ("wait_dusk", or an hour at a time) without taking a room;
## the card is left when it offers a room (night has come). True when it is night.
func _wait_dusk() -> bool:
	await _answer_watch()
	await _to_inn()
	await _press(&"interact")
	var ids: PackedStringArray = await SN._ids(self, v)
	for _i in 14:
		if ids.has("sleep") or ids.is_empty():
			break
		var w := "wait_dusk" if ids.has("wait_dusk") else ("wait_hour" if ids.has("wait_hour") else "")
		if w == "" or not LJ.press_card(v, w):
			break
		await _frames(6)
		if LJ.card_ids(v).is_empty():
			await _press(&"interact")
		ids = await SN._ids(self, v)
	var night := ids.has("sleep")
	if not LJ.card_ids(v).is_empty() and not LJ.press_card(v, "leave"):
		v.hud_orchestrator.interaction_card.call(&"close")
	await _frames(4)
	return night


func _walk_use(at: Vector3, stop := 1.0) -> String:
	await _answer_watch()
	await LJ.walk_to(self, v, at, stop)
	await _frames(1)
	var p := LJ.prompt(v)
	await _press(&"interact")
	await _frames(2)
	return p


func _places() -> Object:
	return v.ai_director.residents.get(&"places")


## A manned stall, fewest people about first (test_life_law's _manned_stall). {i, front, keeper, obs} or {}.
func _manned_stall(timeout_s := 240.0) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < timeout_s:
		var mod := life().minute_of_day(v)
		if mod < 7 * 60 + 40 or mod >= 17 * 60:
			await _frames(10)
			continue
		var obs: Array = dp().observers()
		var y := v.player_actor.global_position.y
		var n := int(_places().call(&"anchor_count", "market", "stall_front"))
		var best := {}
		for i in n:
			var front := dp().stall_front_at(i, y)
			var keeper: int = ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), obs, front, ValleyDeedsPresenter.STALL_REACH_M)
			if keeper == 0 or int(v.session.deeds.store.persons[keeper].wealth) < 4 * 65536:
				continue
			var near := 0
			for o: Dictionary in obs:
				if int(o.id) != keeper and Vector2(o.pos.x - front.x, o.pos.z - front.z).length() <= 18.0:
					near += 1
			if best.is_empty() or near < int(best.near):
				best = {"i": i, "front": front, "keeper": keeper, "obs": obs, "near": near}
		if not best.is_empty():
			return best
		await _frames(30)
	return {}


func _steal(st: Dictionary) -> Dictionary:
	var kp: Vector3 = st.front
	for o: Dictionary in st.obs:
		if int(o.id) == int(st.keeper):
			kp = o.pos
	await LJ.walk_to(self, v, st.front + (Vector3(kp.x, st.front.y, kp.z) - st.front) * 0.35, 0.0)
	LJ.face(v, kp)
	await _frames(1)
	var n0: int = v.session.deeds.log.size()
	await _press(&"interact")
	await _frames(1)
	if not ("steal" in LJ.card_ids(v)):
		dp().close_card()
		return {}
	await _press_card("steal")
	return v.session.deeds.log[-1] if v.session.deeds.log.size() > n0 else {}


func _hs() -> ValleyHomestead:
	return ValleyHomestead.of(v)


## The homestead's table: walk to it and press interact (through the viewport; the homestead reads the key itself).
func _at_table() -> bool:
	var hs := _hs()
	var site: Dictionary = hs.sites.get(hs.site_of(slot), {})
	if site.is_empty():
		hs._ensure_site(hs.site_of(slot))
		site = hs.sites.get(hs.site_of(slot), {})
	if site.is_empty():
		return false
	await LJ.walk_to(self, v, site.table, 1.0)
	await _frames(2)
	await _press(&"interact")
	if not hs.card_open():
		hs.try_interact(slot)              # the key went to a nearer pick of the valley's: the table's own answer
		await _frames(2)
	return hs.card_open()


## A night rolled in a blanket on the player's own plot while it is built (the table's "camp"): a rest that costs
## nothing, as a player with a light purse would take it.
func _camp() -> void:
	await _answer_watch()
	var rc0 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	var camp_ok := func() -> bool:
		for c: Dictionary in _hs().table_choices(slot):
			if String(c.id) == "camp":
				return bool(c.enabled)
		return false
	if not camp_ok.call():
		print("  camp: by day; the inn's card waits for dusk: night=%s" % str(await _wait_dusk()))
	if await _at_table():
		await _press_card("camp")
	await _frames(6)
	print("  camp: rests %d->%d card %s ids %s" % [rc0, int(v.session.surfaces.player_state(slot).get("rest_count", 0)), str(sbl().card_open()), str(LJ.card_ids(v))])


func _wait_hook_tick() -> void:
	await _frames(12)        # the bridge polls the hooks every 0.25 s of valley frames; rumours look round every 0.5 s


func _uw_raw_quote() -> int:
	var c: CcSession = v.session.hub_cc
	var t := 0
	for it: Dictionary in law().stolen_goods(slot):
		t += int(c.underworld.quote_fence_value(slot, ValleyLaw.SYNDICATE, int(it.base_value_cp), float(it.notoriety)).get("buy_payout_cp", 0))   # the goods are in the one ledger (W)
	return t


## Swaps tier 1 of `skill` to side `side` (the teacher's unpick, then the choice), for the planted faults.
## A battle on the field around the player: the Chronicle's meeting when this world has one (force), else a local
## fight of four against four on the same field (what a siege's assault opens).
func _open_battle(vb: ValleyBattle) -> Dictionary:
	var r := vb.force(slot)
	if bool(r.get("ok", false)):
		return r
	var r2 := vb.open_local(slot, {"why": "sk_test", "names": ["your company", "the raiders"], "leaders": ["", ""], "n": [4, 4],
		"realms": [0, 0], "on_battle_over": func(_o: int, _l: Array, _b: Dictionary) -> String: return ""})
	r2["via"] = "open_local (force: %s)" % String(r.get("reason", ""))
	return r2


## Walks the player out past politics.battle_leave_m from the field, and waits for the field to close.
func _leave_battle(vb: ValleyBattle) -> void:
	if not vb.is_active():
		return
	var center: Vector3 = vb.battle.center
	var away := v.player_actor.global_position - center
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
	await LJ.walk_to(self, v, center + away * (RealmKnobs.f(v.session, RealmKnobs.BATTLE_LEAVE_M) + 20.0), 0.0)
	for _i in 90:
		if not vb.is_active() or bool(vb.battle.get("closed", false)):
			break
		await _frames(2)


func _swap(skill: String, side: String) -> void:
	book().unchoose(slot, skill, 1)
	book().choose(slot, skill, 1, side)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "sk_wits")
	v = j.get("v")
	if not _gate("WITS1", bool(j.get("ok", false)) and book() != null, "New Journey boots the valley with the skill book", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	slot = v.local_slot
	await _frames(8)
	_gate("WITS1b", hook() != null and String(hook().get(&"ATTRIBUTE")) == "wits", "the wits hooks are bound", str(hook()))
	var b := book()
	var rum := ValleyLife.of(v).provider("rumours") as ValleyRumours

	# ---- WITS2: scouting by walking out ----
	var sx0 := b.xp(slot, "scouting")
	var cells0 := MapKnowledge.of(v.session).revealed_cells(slot)
	await LJ.walk_to(self, v, Vector3(150.0, 0.0, 60.0), 0.0)
	await _wait_hook_tick()
	var cells1 := MapKnowledge.of(v.session).revealed_cells(slot)
	_gate("WITS2", cells1 > cells0 and b.xp(slot, "scouting") > sx0 and is_equal_approx(rum.last_walk_m, 36.0),
		"(a) walking into unseen country clears the map and raises scouting; no perk: the map clears 36 m round",
		"cells %d->%d scouting xp %.1f->%.1f walk_m %.1f" % [cells0, cells1, sx0, b.xp(slot, "scouting"), rum.last_walk_m])

	# ---- WITS3: roguery at a stall ----
	await _rest()
	await _frames(20)
	await _later()
	var rx0 := b.xp(slot, "roguery")
	var st := await _manned_stall()
	var rec: Dictionary = await _steal(st) if not st.is_empty() else {}
	await _wait_hook_tick()
	var lift_src := ""
	for u: Dictionary in hook().get(&"last_uses"):
		if String(u.source).begins_with("lift_"):
			lift_src = String(u.source)
	_gate("WITS3", not rec.is_empty() and b.xp(slot, "roguery") > rx0 and lift_src != "" and law().stolen_goods(slot).size() >= 1,
		"(a) lifting from a stall raises roguery", "stall %s identified=%s witnesses=%d src=%s xp %.1f->%.1f goods %d" % [str(st.get("i", -1)),
			str(rec.get("identified", "?")), (rec.get("witnesses", []) as Array).size(), lift_src, rx0, b.xp(slot, "roguery"), law().stolen_goods(slot).size()])
	await _answer_watch()

	# ---- WITS4: engineering at the plot's table ----
	var fee := ValleyHomestead.plan_fee(v.session, slot, "plot_cottage")
	var need := ValleyHomestead.plot_price() + fee + ValleyHomestead.stage_wage("plot_cottage", 0) + int(v.session.surfaces.room_rate(&"sunken_flagon")) + 10
	for _i in 10:
		if purse() >= need:
			break
		await _shift()
		await _answer_watch()
	var ex0 := b.xp(slot, "engineering")
	var at_table := await _at_table()
	var bought := at_table and await _press_card("buy_plot")
	var planned := false
	if bought:
		if not _hs().card_open():
			await _at_table()
		planned = await _press_card("plan:plot_cottage")
	await _wait_hook_tick()
	_gate("WITS4", planned and _hs().phase(slot) == "building" and b.xp(slot, "engineering") > ex0,
		"(a) buying a plot and choosing a plan at its table raises engineering", "table=%s bought=%s planned=%s phase=%s xp %.1f->%.1f purse %d" % [str(at_table),
			str(bought), str(planned), _hs().phase(slot), ex0, b.xp(slot, "engineering"), purse()])
	if _hs().card_open():
		await _press_card("leave")

	# ---- WITS5: a battle on the field, left behind ----
	var vb := ValleyBattle.of(v)
	var tx0 := b.xp(slot, "tactics")
	var h0 := vb.history.size()
	var fr := await _open_battle(vb)
	var rout0: Array = (vb.battle.get("rout_at", []) as Array).duplicate() if vb.is_active() else []
	await _leave_battle(vb)
	await _wait_hook_tick()
	_gate("WITS5", bool(fr.get("ok", false)) and vb.history.size() > h0 and b.xp(slot, "tactics") > tx0 and rout0 == [0.5, 0.5],
		"(a) a battle closed with the player in it raises tactics; no perk: both lines break at half", "opened=%s via %s history %d->%d rout %s xp %.1f->%.1f" % [
			str(fr.get("ok", false)), String(fr.get("via", "force")), h0, vb.history.size(), str(rout0), tx0, b.xp(slot, "tactics")])

	# ---- WITS6: seeded to 25, a night at the Flagon, the card ----
	var levels := {}
	for s_id: String in SKILLS:
		levels[s_id] = maxi(b.level(slot, s_id), 25)
	b.seed_slot(slot, {"levels": levels})
	var hire_base := ValleyHomestead.build_wage(v.session, slot, "plot_cottage", 0)
	await _answer_watch()
	await _camp()
	var opened := await _wait_card()
	var picks: Array = PICKS.values()
	var pressed := await _answer_card(picks)
	for _round in 3:
		if pressed >= picks.size():
			break
		# a tier still waiting after "later": the card comes back after the next night
		await _camp()
		if await _wait_card():
			pressed += await _answer_card(picks)
	var all_chosen := true
	for s_id: String in SKILLS:
		all_chosen = all_chosen and b.has_perk(slot, String(PICKS[s_id]))
	_gate("WITS6", opened and all_chosen, "(b) a rest opens the choice card and the four perks are chosen on it",
		"opened=%s pressed=%d chosen=%s pending=%d" % [str(opened), pressed, str(b.chosen_perks(slot)), b.pending(slot).size()])
	await _later()

	# ---- WITS7: roguery at the fence ----
	var fence_at: Vector3 = life().places(v).fence
	await _walk_use(fence_at, 1.2)
	if life().card_kind() == "alley":
		await _press_card("wait_dark")
		await _answer_watch()
		await _walk_use(fence_at, 1.2)
	print("  fence: card '%s' ids %s deeds-card %s line '%s' wait %s goods %d" % [life().card_kind(), str(LJ.card_ids(v)), str(dp().is_card_open()),
		life().last_line, str(life().last_wait), law().stolen_goods(slot).size()])
	var raw := _uw_raw_quote()
	var q_perk := law().fence_quote(slot)
	_swap("roguery", "a")
	var q_fault := law().fence_quote(slot)
	_swap("roguery", "b")
	var c7 := purse()
	var sold := life().card_kind() == "fence" and await _press_card("fence_sell")
	var paid := purse() - c7
	_gate("WITS7", raw > 0 and q_perk == roundi(raw * 1.2) and q_fault == raw and sold and paid == q_perk,
		"(c) roguery_1b: the fence quotes and pays his cut x 1.2; (d) planted fault: with roguery_1a it is his plain cut",
		"raw %d perk %d fault %d paid %d card %s" % [raw, q_perk, q_fault, paid, life().card_kind()])
	await _answer_watch()

	# ---- WITS8: scouting walks wider ----
	await LJ.walk_to(self, v, Vector3(-150.0, 0.0, 90.0), 0.0)
	await _wait_hook_tick()
	var walk_perk := rum.last_walk_m
	_swap("scouting", "b")
	await LJ.walk_to(self, v, Vector3(-150.0, 0.0, 70.0), 0.0)
	await _wait_hook_tick()
	var walk_fault := rum.last_walk_m
	_swap("scouting", "a")
	_gate("WITS8", is_equal_approx(walk_perk, 36.0 * 1.3) and is_equal_approx(walk_fault, 36.0),
		"(c) scouting_1a: the map clears 46.8 m round the walker; (d) planted fault: with scouting_1b, 36 m", "perk %.2f fault %.2f" % [walk_perk, walk_fault])

	# ---- WITS9: tactics: the line holds longer ----
	if vb.is_active():
		await _leave_battle(vb)
	for _i in 900:
		if vb.battle.is_empty():
			break
		await _frames(2)                       # the last field's dead are cleared (CORPSE_CLEAR_S) before another is set
	var fr9 := await _open_battle(vb)
	var rout_perk: Array = (vb.battle.get("rout_at", []) as Array).duplicate() if vb.is_active() else []
	_swap("tactics", "b")
	var r_fault := [vb.rout_loss_for(slot, 0), vb.rout_loss_for(slot, 1)]
	_swap("tactics", "a")
	await _leave_battle(vb)
	_gate("WITS9", bool(fr9.get("ok", false)) and rout_perk.size() == 2 and is_equal_approx(float(rout_perk[0]), 0.6) and is_equal_approx(float(rout_perk[1]), 0.5)
		and is_equal_approx(float(r_fault[0]), 0.5) and is_equal_approx(float(r_fault[1]), 0.4),
		"(c) tactics_1a: a battle opened with the perk breaks the player's line at 0.6; (d) planted fault: with tactics_1b, 0.5 and theirs 0.4",
		"opened=%s via %s perk %s fault %s" % [str(fr9.get("ok", false)), String(fr9.get("via", "force")), str(rout_perk), str(r_fault)])

	# ---- WITS10: engineering: the builders' wage ----
	var w_perk := ValleyHomestead.build_wage(v.session, slot, "plot_cottage", 0)
	_swap("engineering", "b")
	var w_fault := ValleyHomestead.build_wage(v.session, slot, "plot_cottage", 0)
	_swap("engineering", "a")
	for _i in 4:
		if purse() >= w_perk + 5:
			break
		await _shift()
	var t10 := await _at_table()
	var hire_row := ""
	for c: Dictionary in _hs().table_choices(slot):
		if String(c.id) == "hire":
			hire_row = String(c.text)
	var c10 := purse()
	var hired := t10 and await _press_card("hire")
	var hire_paid := c10 - purse()
	_gate("WITS10", hire_base == ValleyHomestead.stage_wage("plot_cottage", 0) and w_perk == roundi(hire_base * 0.75) and w_fault == hire_base
		and hired and hire_paid == w_perk and hire_row.contains(str(w_perk)),
		"(c) engineering_1a: the table's builders ask 3/4 of the plan's wage and the purse pays it; (d) planted fault: with engineering_1b, the plan's wage",
		"base %d perk %d fault %d paid %d row '%s'" % [hire_base, w_perk, w_fault, hire_paid, hire_row])
	if _hs().card_open():
		await _press_card("leave")

	# ---- WITS11: quick save and load ----
	var saved := {"levels": {}, "chosen": b.chosen_perks(slot)}
	for s_id: String in SKILLS:
		saved["levels"][s_id] = b.level(slot, s_id)
	await _press(&"quick_save")
	await _frames(4)
	_swap("roguery", "a")
	await _press(&"quick_load")
	await _frames(30)
	var b2 := book()
	var back := {"levels": {}, "chosen": b2.chosen_perks(slot)}
	for s_id: String in SKILLS:
		back["levels"][s_id] = b2.level(slot, s_id)
	var h2: Object = hook()
	_gate("WITS11", str(back) == str(saved) and h2 != null and h2.get(&"book") == b2 and b2.has_perk(slot, "roguery_1b"),
		"quick save and load keep the levels and the four choices; the wits hooks are bound to the loaded book", "saved %s back %s" % [str(saved), str(back)])

	await _end(j, base_orphans)


func _end(j: Dictionary, base_orphans: int) -> void:
	await LJ.finish(self, j)
	v = null
	await _frames(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _frames(3)
	var errs := int(_log.call(&"error_count"))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_gate("WITS12", errs == 0 and orphans <= 0, "zero script errors and zero orphan nodes", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	print("SK WITS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
