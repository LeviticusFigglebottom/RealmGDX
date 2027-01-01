extends "res://scenes/valley/n/tests/test_n_family_unit.gd"
## Lane N: what his own house, land and family ask of him, as the journal's one record of a task (ValleyOwnTasks, docs/cloud/n/reach/own_tasks.md).
## The Living Valley spawned directly; the family and the debts are set by code, no time passes.
##   OT1 ILL      an illness he has not heard of is no task; told, it is one, says what, why and what he may lose; sat with today, it says tomorrow; up again, closed
##   OT2 DEATH    the sickbed's task ends with the death, and the burial's stands with its day, its hour and its place; missed, it says so
##   OT3 WED      the yes is a task with the day, and is closed by the vows
##   OT4 HOUSE    upkeep owed: the sum, the last day, what is lost; paid, closed; shut, a task of its own until it is paid
##   OT5 SHARE    whoever was passed over for the road, until paid
##   OT6 KEPT     the journal through its save: the same entries, none twice
##   OT7 WHERE    the goal line's mark is the thing's own place
##   OT8 WORDS    every task says what and why, no bare name of a word, and nothing is announced a second time
##   OT9 MORE     an estate in the red, a wood without a hand, a wage overdue: every word they need
## Planted: N_TASKS_PLANT=mute (nothing is closed): OT1 to OT5 red. =twice (announced here too): OT8 red.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_own_tasks.gd

const Where := preload("res://quests/quest_where.gd")

var lv: LivingValley = null
var vf: ValleyFamily = null
var slot := 0
var said := PackedStringArray()
var marks := PackedStringArray()


## The open task of this kind, {} for none; its words are looked over on the way.
func task(kind: String) -> Dictionary:
	vf.last_toast = ""
	ValleyOwnTasks.sync(vf, slot)
	if vf.last_toast != "":
		said.append("announced: " + vf.last_toast)
	var out := {}
	for t: Dictionary in lv.session.quest_log.tasks(slot, vf.day()):
		if String(t["quest_kind"]) != ValleyOwnTasks.KIND:
			continue
		for k: String in ["title", "aim", "why", "loss", "gain", "if_late", "due_what"]:
			if String(t[k]).contains("{") or String(t[k]).contains("  "):
				said.append("%s %s: %s" % [t["quest_id"], k, t[k]])
		if String(t["aim"]) == "" or String(t["why"]) == "" or String(t["title"]) == "":
			said.append("%s says too little" % t["quest_id"])
		if String(t["quest_id"]).begins_with("own:%s:" % kind):
			out = t
	return out


func closed(kind: String, as_what := "") -> Dictionary:
	ValleyOwnTasks.sync(vf, slot)
	var out := {}
	for e: Dictionary in lv.session.quest_log.get_entries(slot):
		if String(e["quest_id"]).begins_with("own:%s:" % kind) and String(e["status"]) != "active" and (as_what == "" or String(e["status"]) == as_what):
			out = e
	return out


func where(t: Dictionary, near: Variant, kind: String) -> void:
	var at: Dictionary = Where.of(lv, slot, lv.session.quest_log.get_entry(slot, String(t.get("quest_id", "")))).get("at", {})
	if not at.has("pos") or not (near is Vector3) or Vector2(at["pos"].x - near.x, at["pos"].z - near.z).length() > 1.0:
		marks.append("%s: %s, not %s" % [kind, at, near])


func _run() -> void:
	ValleyOwnTasks.planted = OS.get_environment("N_TASKS_PLANT")
	var dir := ProjectSettings.globalize_path("user://n_own_tasks_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	await _frames(2)
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.autosave_root = dir
	lv.prefs_dir = dir
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(60)
	slot = lv.local_slot
	vf = ValleyFamily.of(lv)
	var hh := ValleyHousehold.of(lv)
	lv.session.deeds.ensure()
	var a := lv.ai_director.residents.agent("orin_forge")
	var npc := ValleyTalk.of(lv)._person_for({"key": a.key, "name": a.speaker, "role": "", "age": a.age})
	vf._ensure_suitor(slot, npc)
	(vf._live_state(slot)["suitors"][str(npc)] as Dictionary).merge({"approval": 95, "betrothed_day": vf.day()}, true)
	# ---- the wedding
	var wed := task("wedding")
	where(wed, vf.wedding_place(slot)["pos"], "wedding")
	vf.submit(slot, &"family_marry", {"npc_id": npc})
	(vf._live_state(slot)["spouse"] as Dictionary).merge({"wed_day": vf.day() - 5, "key": "orin_forge", "town": 0, "talk_day": vf.day()}, true)
	var was_wed := closed("wedding")
	_ok("OT3", "the wedding is a task with its day, closed by the vows", int(wed.get("due", -1)) == vf.day() + 1 and int(wed["due_hour"]) == 14 and String(wed["aim"]).contains("Orin") and was_wed.get("status") == "completed", str([wed, was_wed.get("outcome_note")]))
	# ---- the sickbed
	var sp: Dictionary = vf._live_state(slot)["spouse"]
	sp["ill"] = {"since": vf.day(), "days": 6, "care": 0, "kind": "lungs", "sat": -1}
	var quiet := task("ill")
	sp["ill"]["told"] = true
	var ill := task("ill")
	sp["ill"]["sat"] = vf.day()
	var sat := task("ill")
	sp.erase("ill")
	var up := closed("ill")
	_ok("OT1", "an illness: unheard of no task, then one, then closed", quiet.is_empty() and String(ill.get("aim", "")).contains("healer") and String(ill["loss"]).contains("die") and int(ill["due"]) == -1
		and String(sat.get("aim", "")).contains("tomorrow") and up.get("status") == "completed" and String(up["outcome_note"]).contains("up again"), str([quiet, ill, sat, up.get("outcome_note")]))
	# ---- whoever was passed over
	vf.submit(slot, &"family_welcome_child", {"child_name": "Wren"})
	var c: Dictionary = (vf._live_state(slot)["children"] as Array)[0]
	c["passed"] = {"cp": 30, "day": vf.day()}
	var share := task("share")
	c.erase("passed")
	var settled := closed("share")
	_ok("OT5", "the share of whoever was passed over", String(share.get("aim", "")).contains("30") and String(share["why"]).contains("Wren") and settled.get("status") == "completed", str([share, settled.get("outcome_note")]))
	# ---- the house
	var homes := ValleyHomes.of(lv.session)
	var h := homes.house("cottage_e")
	var bid := int(h["bid"])
	lv.session.surfaces.credit_coin(slot, 2000)
	lv.session.purse.reconcile(slot)
	var bought := homes.buy(slot, bid)
	homes.deeds_book().properties[bid]["tax_arrears_cp"] = 12
	homes.home_state(slot, bid)["weeks_late"] = 1
	var debt := task("house")
	where(debt, h["door"], "house")
	homes.home_state(slot, bid)["seized"] = true
	var shut := task("house_shut")
	var after_shut := closed("house")
	homes.pay_arrears(slot, bid)
	var again := closed("house_shut")
	_ok("OT4", "upkeep owed, then shut, then paid", bool(bought["ok"]) and String(debt.get("aim", "")).contains("12 ") and int(debt["due"]) > vf.day() and String(debt["loss"]) != "" and not shut.is_empty() and int(shut["due"]) == -1
		and after_shut.get("status") == "failed" and again.get("status") == "completed", str([debt, shut, after_shut.get("outcome_note"), again.get("outcome_note")]))
	# ---- the death and the burial; the journal through its save
	sp["ill"] = {"since": vf.day() - 2, "days": 6, "care": 0, "kind": "lungs", "sat": -1, "told": true}
	task("ill")
	sp.erase("ill")
	hh.die(slot, "lungs")
	hh._tell_death(slot, hh.late(slot))
	var burial := task("burial")
	var bed := closed("ill", "failed")
	where(burial, ValleyHousehold.household(lv.session, slot)["people"][0]["burial"]["pos"], "burial")
	var ql: PlayerQuestLog = lv.session.quest_log
	var n := ql.get_entries(slot, "active").size()
	var back := ql.from_slot_save_dict(slot, JSON.parse_string(JSON.stringify(ql.to_slot_save_dict(slot))))
	var kept := task("burial")
	_ok("OT6", "through a save: the same entries, none twice", bool(back.get("ok", false)) and ql.get_entries(slot, "active").size() == n and String(kept.get("quest_id", "")) == String(burial.get("quest_id", "-")) and int(kept["due"]) == int(burial["due"]), str([back, n, kept]))
	hh.late(slot)["day"] = vf.day() - 3
	var missed := closed("burial")
	_ok("OT2", "the sickbed ends with the death, and the burial has its day and hour; missed, it says so", bed.get("status") == "failed" and int(burial.get("due", -1)) == vf.day() + 1 and int(burial["due_hour"]) == 12 and String(burial["due_what"]) != ""
		and missed.get("status") == "failed" and String(missed["outcome_note"]).contains("without you"), str([bed.get("outcome_note"), burial, missed.get("outcome_note")]))
	var v := {"name": "the wood by Belorgard", "sum": 40, "why": "Nobody works the wood by Belorgard.", "who": "Tom"}
	var bad := PackedStringArray()
	for k: String in ["estate", "wood", "wage"]:          # (their debts are test_n_wishes' and test_n_wishes_e2e's; here the words)
		var t := ValleyOwnTasks._task({"kind": k, "v": v, "due": 9, "due_hour": -1})
		for line: String in [t["aim"], t["why"], t["loss"], t["due_what"], ValleyOwnTasks.word(k, "title", v), ValleyOwnTasks.word(k, "done", v), ValleyOwnTasks.word(k, "lost", v)]:
			if line == "" or line.contains("{"):
				bad.append("%s: '%s'" % [k, line])
	_ok("OT9", "an estate, a wood and a wage have all their words", bad.is_empty(), "; ".join(bad))
	_ok("OT7", "the mark is the thing's own place", marks.is_empty(), "; ".join(marks))
	_ok("OT8", "each says what and why, and nothing is announced twice", said.is_empty(), "; ".join(said))
	ValleyOwnTasks.planted = ""
	print("N_OWN_TASKS_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	lv.queue_free()
	await _frames(4)
	quit(_failed)
