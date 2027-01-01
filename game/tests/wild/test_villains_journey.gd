extends SceneTree
## Cloud Y part 2, VJ: villains from New Journey, by player commands only (walk, face, press interact, press a
## card's button, swing). old_empire seed 13: the valley's ruler is greedy (a tyrant), a bandit chief holds a
## Chronicle lair near the valley.
##   VJ1  in town the player hears of the villains: a rumour in the journal and a proclamation on the board
##   VJ2  the wanted post beside the notice board: the interact key names it and opens the wanted card
##   VJ3  the chief's lookout on the switchback: talk (evidence), pay them off (the purse pays, a bribe deed)
##   VJ4  back at the board, expose the chief: the villain is exposed and an accuse deed is recorded in the Chronicle
##   VJ5  the tyrant's patrol on the highroad takes its levy from the purse; the town's mood carries the fear
##   VJ6  the resistance contact: hear them, rise; the rising's result is the villain's state (or a grudge)
##   VJ7  challenge the chief at the lookout and cut them down: DEED_KILL_BANDIT_CAPTAIN names the person, who is
##        dead in the Chronicle; the villain is slain
##   VJ8  save and load keep the villains, the grudges and the evidence
##   VJ10 a bounty taken up at the post is a goal in the journal; VJ11 done by his own hand, the watch pays it, once
##   VJ9  planted fault: a forged choice id is refused and changes nothing
##   godot --headless --path game --script res://tests/wild/test_villains_journey.gd   (exit = failures)

const LJ := preload("res://tests/life/life_journey.gd")
const SEED := 13
const EK_DEED := 47          # chronicle/src/core_tokens.h EventKind

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d + "]") if d != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## Walks up to `at` from the side `from_dir`, faces it, and says what the interact key would use.
func _approach(v: LivingValley, at: Vector3, from_dir := Vector3(1, 0, 0)) -> Dictionary:
	var stand := at + from_dir.normalized() * 1.3
	await LJ.walk_to(self, v, stand, 0.0)
	LJ.face(v, at)
	await _frames(2)
	return v.interact_target()


func _vv(v: LivingValley) -> ValleyVillains:
	return ValleyLife.of(v).provider("villains") as ValleyVillains


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "villains", "old_empire", SEED)
	var v: LivingValley = j.get("v")
	_gate("VJ0", bool(j.get("ok", false)) and _vv(v) != null, "New Journey boots the valley with the villains provider", j.get("error", ""))
	if not bool(j.get("ok", false)):
		_end(j)
		return
	var s: ValleySession = v.session
	var vv := _vv(v)
	await _frames(90)                     # the provider's first look at the Chronicle (POLL_S)
	var roll := VillainRoll.of(s)
	var chief := roll.live_of("outlaw")
	var tyrant := roll.live_of("tyrant")
	var chief_name := String((roll.villains.get(chief, {}) as Dictionary).get("name", ""))
	var heard := false
	for rm: Variant in s.quest_log.get_rumors(0):
		heard = heard or String((rm as Dictionary).get("text", "")).contains(chief_name)
	var on_board := false
	for p: Dictionary in s.quest_board.proclamations:
		on_board = on_board or (String(p.get("source", "")) == "villains" and String(p.get("text", "")).contains(chief_name))
	_gate("VJ1", chief != "" and tyrant != "" and on_board and heard,
		"in town the player hears of %s: a rumour and a proclamation on the board" % chief_name, "rumour=%s board=%s" % [str(heard), str(on_board)])

	# ---- VJ2 the wanted post
	var t := await _approach(v, ValleyVillains.WANTED_POS)
	_gate("VJ2a", String(t.get("provider", "")) == "villains" and String(t.get("spot", "")) == "board", "the interact key would use the wanted post", t.get("id", ""))
	_gate("VJ2b", LJ.prompt(v) == VillainRoll.word("board.prompt"), "the HUD names it", LJ.prompt(v))
	await LJ.press(self, v, &"interact")
	var ids := LJ.card_ids(v)
	_gate("VJ2c", ("board:bounty" in ids or "board:next" in ids) and "close" in ids, "the wanted card opens with its choices", str(ids))
	LJ.press_card(v, "close")
	await _frames(2)

	# ---- VJ3 the lookout
	var purse0 := ValleyManor.of(s).purse_of(0)
	t = await _approach(v, ValleyVillains.LOOKOUT_POS, Vector3(0, 0, -1))
	_gate("VJ3a", String(t.get("spot", "")) == "lair" and String(t.get("vid", "")) == chief, "at the lookout the key would parley with the chief",
		LJ.prompt(v))
	await LJ.press(self, v, &"interact")
	ids = LJ.card_ids(v)
	var talked := LJ.press_card(v, "lair:talk")
	await _frames(2)
	var paid := LJ.press_card(v, "lair:pay")
	await _frames(2)
	var purse1 := ValleyManor.of(s).purse_of(0)
	_gate("VJ3b", talked and roll.evidence(0, chief) >= 1, "talking to the chief is evidence", str(ids))
	_gate("VJ3c", paid and purse1 == purse0 - VillainRoll.PAY_CP and _sent(vv, ValleyVillains.DK_BRIBE, chief, roll),
		"paying them off takes %d from the purse and is a bribe deed" % VillainRoll.PAY_CP, "%d -> %d" % [purse0, purse1])
	LJ.press_card(v, "close")
	await _frames(2)

	# ---- VJ4 expose at the board
	t = await _approach(v, ValleyVillains.WANTED_POS)
	await LJ.press(self, v, &"interact")
	for _k in 4:
		if String(vv._ctx.get("vid", "")) == chief:
			break
		LJ.press_card(v, "board:next")
		await _frames(1)
	var ev0 := int(s.chronicle.call(&"event_count"))
	var exposed := LJ.press_card(v, "board:expose")
	await _frames(2)
	s.chronicle.call(&"advance_days", 1)
	var deed_seen := false
	for e: Variant in s.chronicle.call(&"events_since", ev0, 0.0, false):
		var ed: Dictionary = e
		if int(ed.get("kind", 0)) == EK_DEED:
			for ac: Variant in ed.get("actors", []):
				deed_seen = deed_seen or int((ac as Dictionary).get("id", 0)) == int(roll.villains[chief]["person"])
	_gate("VJ4", exposed and bool(roll.villains[chief]["exposed"]) and _sent(vv, ValleyVillains.DK_ACCUSE, chief, roll) and deed_seen,
		"exposing the chief at the board: the villain is exposed and the Chronicle records the deed", "deed event=%s" % str(deed_seen))
	LJ.press_card(v, "close")
	await _frames(2)

	# ---- VJ5 the tyrant's patrol and the town's fear
	var p0 := ValleyManor.of(s).purse_of(0)
	t = await _approach(v, ValleyVillains.PATROL_POS)
	await LJ.press(self, v, &"interact")
	var levied := LJ.press_card(v, "patrol:pay")
	await _frames(2)
	var p1 := ValleyManor.of(s).purse_of(0)
	LJ.press_card(v, "close")
	var tp: Dictionary = s.deeds.update_town_pressure() if s.get(&"deeds") != null else {}
	_gate("VJ5", String(t.get("spot", "")) == "patrol" and levied and p1 == p0 - VillainRoll.LEVY_CP and roll.levy_paid(0, roll.day)
		and "tyrant" in (tp.get("reasons", []) as Array),
		"the ruler's patrol takes the levy and the town's mood carries the fear", "%d -> %d, reasons %s" % [p0, p1, str(tp.get("reasons", []))])

	# ---- VJ6 the resistance
	t = await _approach(v, ValleyVillains.CONTACT_POS)
	await LJ.press(self, v, &"interact")
	LJ.press_card(v, "contact:hear")
	await _frames(2)
	var g_before := roll.grudge(0, tyrant)
	var rose := LJ.press_card(v, "contact:rise")
	await _frames(2)
	var won := bool(vv.last_result.get("won", false))
	var st6 := String(roll.villains[tyrant]["state"])
	_gate("VJ6", String(t.get("spot", "")) == "contact" and rose and ((won and st6 == "overthrown") or (not won and roll.grudge(0, tyrant) > g_before)),
		"the resistance's rising: overthrown, or a grudge for a failed one", "won=%s odds=%.2f state=%s" % [str(won), float(vv.last_result.get("odds", 0.0)), st6])
	LJ.press_card(v, "close")
	await _frames(2)

	# ---- VJ10 the bounty is a goal: taken up at the post, it stands in the journal with whom, for whom, why and what it pays
	t = await _approach(v, ValleyVillains.WANTED_POS)
	await LJ.press(self, v, &"interact")
	for _k in 4:
		if String(vv._ctx.get("vid", "")) == chief:
			break
		LJ.press_card(v, "board:next")
		await _frames(1)
	var ql: PlayerQuestLog = s.quest_log
	var none_yet: bool = ValleyVillains.open_bounty(v, chief).is_empty()
	var took := LJ.press_card(v, "board:bounty")
	await _frames(2)
	var mine: Array = ql.tasks(0).filter(func(k: Dictionary) -> bool: return String(k["quest_id"]) == ValleyVillains.bounty_task(chief))
	var task: Dictionary = mine[0] if not mine.is_empty() else {}
	_gate("VJ10a", none_yet and took and task.get("tracked", false) and ["aim", "who", "why", "if_late", "gain", "loss"].all(func(k: String) -> bool: return String(task.get(k, "")) != "" and not String(task[k]).contains("{")) \
		and int(task["scale"]) == PlayerQuestLog.SCALE_TOWN, "taken up, it is the goal he follows, with every word of the record; planted: before, there is none", str(task.get("aim", "")))
	_gate("VJ10b", not "board:bounty" in LJ.card_ids(v), "it is not offered twice", str(LJ.card_ids(v)))
	LJ.press_card(v, "close")
	await _frames(2)

	# ---- VJ7 the fight
	var person := int(roll.villains[chief]["person"])
	t = await _approach(v, ValleyVillains.LOOKOUT_POS, Vector3(0, 0, -1))
	await LJ.press(self, v, &"interact")
	var fought := LJ.press_card(v, "lair:fight")
	await _frames(3)
	var fid := vv.fight_id()
	var swings := 0
	for _k in 80:
		if vv.fight_id() == "":
			break
		var st: Dictionary = v.combat_encounters.get_target_status(fid)
		if st.is_empty() or not bool(st.get("alive", true)):
			await _frames(3)
			continue
		var cp: Vector3 = st["pos"]
		var me := v.player_actor.global_position
		var to := Vector3(cp.x - me.x, 0.0, cp.z - me.z)
		if to.length() > 1.6:
			LJ.stand(v, cp - to.normalized() * 1.3, cp)
		LJ.face(v, cp)
		v.action_perform_melee_swing(false)
		swings += 1
		await _frames(24)
	await _frames(70)
	var alive_after := false
	for n: Variant in s.chronicle.call(&"get_notables", 0):
		alive_after = alive_after or int((n as Dictionary).get("id", 0)) == person
	_gate("VJ7a", fought and fid != "", "challenging the chief puts them on the ground as a fighter", fid)
	_gate("VJ7b", String(roll.villains[chief]["state"]) == "slain" and _sent(vv, 1, chief, roll, 5),
		"cut down in %d swings: DEED_KILL_BANDIT_CAPTAIN names %s and the villain is slain" % [swings, chief_name], roll.villains[chief]["state"])
	s.chronicle.call(&"advance_days", 1)
	alive_after = false
	for n: Variant in s.chronicle.call(&"get_notables", 0):
		alive_after = alive_after or int((n as Dictionary).get("id", 0)) == person
	_gate("VJ7c", not alive_after, "the Chronicle person is dead")

	vv.sync(v)
	var aim := String((ValleyVillains.open_bounty(v, chief).get("task", {}) as Dictionary).get("aim", ""))
	_gate("VJ11a", aim == VillainRoll.word("board.task_claim", vv.args_of(v, roll, chief).merged({"cost": VillainRoll.BOUNTY_CP})), "dead by his hand, the goal leads back to the watch", aim)
	t = await _approach(v, ValleyVillains.WANTED_POS)
	await LJ.press(self, v, &"interact")
	var had := ValleyManor.of(s).purse_of(0)
	var claim := LJ.press_card(v, "board:claim")
	await _frames(2)
	_gate("VJ11b", claim and ValleyManor.of(s).purse_of(0) == had + VillainRoll.BOUNTY_CP and ValleyVillains.open_bounty(v, chief).is_empty() and String(ql.get_entry(0, ValleyVillains.bounty_task(chief)).get("status", "")) == "completed",
		"the watch pays what it promised, and the matter is closed", "%d -> %d" % [had, ValleyManor.of(s).purse_of(0)])
	vv._ctx = {"spot": "board", "vid": chief}
	_gate("VJ11c", not bool(vv.choose(v, "board:claim").get("ok", false)) and ValleyManor.of(s).purse_of(0) == had + VillainRoll.BOUNTY_CP, "planted: asked a second time it pays nothing")
	LJ.press_card(v, "close")
	await _frames(2)

	# ---- VJ8 save and load
	var path := ProjectSettings.globalize_path("user://villains_journey.rlmsav")
	var dg := roll.digest()
	var sv: Dictionary = s.save_valley(path)
	var s2 := ValleySession.new()
	var ld: Dictionary = s2.load_valley(path)
	var r2 := VillainRoll.of(s2)
	_gate("VJ8", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and r2 != null and r2.digest() == dg and r2.evidence(0, chief) >= 1
		and String(r2.villains[chief]["state"]) == "slain", "save and load keep the villains, grudges and evidence",
		"%s %s" % [str(sv.get("error", "")), str(ld.get("error", ""))])
	s2.release()

	# ---- VJ9 planted fault
	vv._ctx = {"spot": "board", "vid": chief}
	vv.sync(v)
	var before := roll.digest()
	var forged := vv.choose(v, "board:forged_choice")
	_gate("VJ9", not bool(forged.get("ok", true)) and roll.digest() == before, "planted: a forged choice is refused and changes nothing", forged)
	vv._close(v)
	_end(j)


func _sent(vv: ValleyVillains, kind: int, vid: String, roll: VillainRoll, sub := -1) -> bool:
	var person := int((roll.villains.get(vid, {}) as Dictionary).get("person", 0))
	for d: Dictionary in vv.deeds_sent:
		if int(d["kind"]) == kind and int(d["target"]) == person and bool(d["ok"]) and (sub < 0 or int(d.get("subkind", -1)) == sub):
			return true
	return false


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("VILLAINS JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
