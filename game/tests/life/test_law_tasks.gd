extends "res://scenes/valley/n/tests/test_n_family_unit.gd"
## Cloud X: what the law, the hooded man and the guilds want of him, as the journal's one record of a task (ValleyLawTasks, TaskKeeper).
## The Living Valley spawned directly; the deeds go through the law's own ways, the days by its clock.
##   LT1 SHEET    a theft somebody saw: the task says what, how much, where and that it fades; paid at the court, it is closed as answered
##   LT2 FADES    left alone till nobody asks: closed, and it does not say that he answered for it
##   LT3 WORD     let go on his word: the same entry with a day and an hour; broken, it asks a quarter more
##   LT4 PARCEL   to the well, then back for the pay, then paid
##   LT5 WARES    at work, done, fetched
##   LT6 ROLL     his year with a guild: no task while it is long, one in the last ten days, closed by paying, and by letting it go
##   LT7 KEPT     the journal through its save: the same entries, none twice
##   LT8 WHERE    the goal line's mark is the court, the well, the alley, the hall
##   LT9 WORDS    every task says what and why, no bare name of a word
##   LT0 PLANTED  a keeper that closes nothing is seen
##   godot --headless --path game --script res://tests/life/test_law_tasks.gd

const Where := preload("res://quests/quest_where.gd")
var lv: LivingValley = null
var life: ValleyLawLife = null
var lw: ValleyLaw = null
var slot := 0
var said := PackedStringArray()
var marks := PackedStringArray()


func ql() -> PlayerQuestLog:
	return lv.session.quest_log


## The open task of this matter, {} for none; its words are looked over on the way.
func task(id: String) -> Dictionary:
	ValleyLawTasks.sync(lv, life)
	var out := {}
	for t: Dictionary in ql().tasks(slot, lw.today()):
		if not String(t["quest_id"]).begins_with(ValleyLawTasks.PREFIX):
			continue
		for k: String in ["title", "aim", "who", "why", "loss", "gain", "if_late", "due_what"]:
			if String(t[k]).contains("{") or String(t[k]).contains("  ") or String(t[k]).contains(": ."):
				said.append("%s %s: %s" % [t["quest_id"], k, t[k]])
		if String(t["aim"]) == "" or String(t["why"]) == "" or String(t["title"]) == "" or String(t["who"]) == "":
			said.append("%s says too little" % t["quest_id"])
		if String(t["quest_id"]).begins_with("%s%s@" % [ValleyLawTasks.PREFIX, id]):
			out = t
	return out


## The last entry of this matter that is over.
func over(id: String) -> Dictionary:
	ValleyLawTasks.sync(lv, life)
	var out := {}
	for e: Dictionary in ql().get_entries(slot):
		if String(e["quest_id"]).begins_with("%s%s@" % [ValleyLawTasks.PREFIX, id]) and String(e["status"]) != "active" \
				and (out.is_empty() or String(e["quest_id"]).get_slice("@", 1).to_int() > String(out["quest_id"]).get_slice("@", 1).to_int()):
			out = e
	return out


func where(t: Dictionary, near: Variant, what: String) -> void:
	var at: Dictionary = Where.of(lv, slot, ql().get_entry(slot, String(t.get("quest_id", "")))).get("at", {})
	if not at.has("pos") or not (near is Vector3) or Vector2(at["pos"].x - near.x, at["pos"].z - near.z).length() > 1.0:
		marks.append("%s: %s, not %s" % [what, at, near])


## A thing off a stall with half the market looking on; the charges that came of it. A minute after whatever was last.
func steal() -> Array:
	lv.session.deeds.advance_minutes(1)
	var near: Array = lv._deeds_presenter().observers(true)
	for i in near.size():
		near[i]["pos"] = Vector3(2.0 + 0.2 * i, 0.0, 2.0)
	var rec := lv.session.deeds.steal_from_stall(slot, Vector3.ZERO, near)
	if rec.has("error"):
		print("    steal: ", rec["error"])
	lw.charge_known(slot)
	return lw.open_charges(slot)


func _run() -> void:
	var dir := ProjectSettings.globalize_path("user://law_tasks_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	await _frames(2)
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.autosave_root = dir
	lv.prefs_dir = dir
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(60)
	lv.set_process(false)                      # the clock is the test's
	lv.set_physics_process(false)
	slot = lv.local_slot
	life = ValleyLawLife.of(lv)
	lw = life.law(lv)
	lv.session.deeds.ensure()
	lv.session.surfaces.credit_coin(slot, 2000)
	lv.session.purse.reconcile(slot)
	var pl := life.home_places(lv)
	# ---- a theft, answered
	var none := task("sheet:0")
	var chs := steal()
	var sheet := task("sheet:0")
	where(sheet, pl["court"], "court")
	var n := ql().get_entries(slot, "active").size()
	var back := ql().from_slot_save_dict(slot, JSON.parse_string(JSON.stringify(ql().to_slot_save_dict(slot))))
	var kept := task("sheet:0")
	_ok("LT7", "through a save: the same entry, none twice", bool(back.get("ok", false)) and ql().get_entries(slot, "active").size() == n and String(kept.get("quest_id", "")) == String(sheet.get("quest_id", "-")), str([back, n]))
	TaskKeeper.planted_mute = true
	lw.answer_charges(slot, chs)
	var mute := over("sheet:0")
	TaskKeeper.planted_mute = false
	var answered := over("sheet:0")
	_ok("LT0", "PLANTED: a keeper that closes nothing leaves it open", mute.is_empty() and not answered.is_empty(), str(mute))
	_ok("LT1", "a theft somebody saw, answered for", none.is_empty() and not chs.is_empty() and String(sheet.get("aim", "")).contains(str(_sum_of(chs))) and String(sheet["why"]).contains("theft")
		and String(sheet["if_late"]).contains("fades") and answered.get("status") == "completed" and String(answered["outcome_note"]).begins_with("You answered"), str([sheet, answered.get("outcome_note")]))
	# ---- a theft, let lie
	chs = steal()
	var second := task("sheet:0")
	var days := 0
	while not lw.open_charges(slot).is_empty() and days < 30:
		lv.session.deeds.advance_minutes(1440)
		lw.decay(slot)
		days += 1
	var faded := over("sheet:0")
	_ok("LT2", "left alone it fades, in about the days it said", not second.is_empty() and faded.get("status") == "failed" and String(faded["outcome_note"]).begins_with("Nobody") and String(second["if_late"]).contains("about %d day" % days),
		"%d days; %s; %s" % [days, second.get("if_late"), faded.get("outcome_note")])
	# ---- his word
	chs = steal()
	var asked := task("sheet:0")
	lw.give_word(slot)
	var given := task("sheet:0")
	var hour := lw.now_tick() % 1440 / 60
	lv.session.deeds.advance_minutes(ValleyLaw.WORD_MINUTES + 1)
	var broken := task("sheet:0")
	_ok("LT3", "his word is the same matter with a day to it; broken, it costs more", not asked.is_empty() and given.get("quest_id") == asked["quest_id"] and int(given["due"]) == lw.today() and int(given["due_hour"]) == hour
		and String(given["aim"]).contains("promised") and String(given["if_late"]).contains("quarter") and broken.get("quest_id") == asked["quest_id"] and int(broken["due"]) == -1 and String(broken["aim"]).contains(str(lw.fine_due(slot, chs))), str([given, broken]))
	lw.answer_charges(slot, lw.open_charges(slot))
	# ---- the parcel
	var job := lw.take_job(slot)
	var carry := task("parcel:%d" % lw.today())
	where(carry, pl["drop"], "well")
	lw.drop_parcel(slot)
	var fetch := task("parcel:%d" % lw.today())
	where(fetch, pl["fence"], "alley")
	lw.collect_job(slot)
	var paid := over("parcel:%d" % lw.today())
	_ok("LT4", "the parcel: to the well, back for the pay, paid", bool(job["ok"]) and String(carry.get("aim", "")).contains("well") and String(fetch.get("aim", "")).contains("after dark") and String(fetch["gain"]).contains(str(int(job["reward"]))) and paid.get("status") == "completed", str([job, carry, fetch, paid.get("outcome_note")]))
	# ---- the wares
	var left := lw.launder_start(slot)
	var working := task("wares")
	lv.session.deeds.advance_minutes(3 * 1440)
	var ready := task("wares")
	lw.launder_collect(slot)
	var fetched := over("wares")
	_ok("LT5", "wares left with him: at work, done, fetched", bool(left.get("ok", false)) and String(working.get("aim", "")).begins_with("Wait") and int(working["due"]) >= lw.today() - 3 and String(ready.get("aim", "")).begins_with("Fetch") and fetched.get("status") == "completed", str([left, working, ready, fetched.get("outcome_note")]))
	# ---- the guild's year
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	var halls := (tl.handlers[TownGuild.PART] as TownGuild).halls(tl, lv, TownLife.VALLEY_SID)
	var sid := TownLife.VALLEY_SID
	if halls.is_empty():                       # a valley without a guildhall: one is lent for the test, the shop he knows for its door
		(tl.handlers[TownGuild.PART] as TownGuild)._halls[sid] = {String(tl.businesses(lv)[0]["bid"]): "iron"}
		halls = (tl.handlers[TownGuild.PART] as TownGuild).halls(tl, lv, sid)
	var bid := String(halls.keys()[0])
	var trade := String(halls[bid])
	TownGuild._put(lv.session, slot, sid, trade, {"until": lw.today() + 60, "out": -1, "told": false})
	var long := task("roll:%s|%s" % [sid, trade])
	TownGuild._put(lv.session, slot, sid, trade, {"until": lw.today() + 6, "out": -1, "told": false})
	var near := task("roll:%s|%s" % [sid, trade])
	where(near, tl.business(lv, bid)["pos"], "hall")
	TownGuild._put(lv.session, slot, sid, trade, {"until": lw.today() + 96, "out": -1, "told": false})
	var stays := over("roll:%s|%s" % [sid, trade])
	TownGuild._put(lv.session, slot, sid, trade, {"until": lw.today() + 2, "out": -1, "told": false})
	lw.session.deeds.advance_minutes(1)        # (another entry than the one just closed)
	task("roll:%s|%s" % [sid, trade])
	TownGuild._put(lv.session, slot, sid, trade, {"until": lw.today() - 1, "out": -1, "told": false})
	var gone := over("roll:%s|%s" % [sid, trade])
	_ok("LT6", "a guild's year: long, nearly over, paid on, let go", long.is_empty() and int(near.get("due", -1)) == lw.today() + 6 and String(near["aim"]).contains("dues") and stays.get("status") == "completed" and gone.get("status") == "failed", str([near, stays.get("outcome_note"), gone.get("outcome_note")]))
	_ok("LT8", "the mark is where the step is done", marks.is_empty(), "; ".join(marks))
	_ok("LT9", "each says what, for whom and why, no bare name of a word", said.is_empty(), "; ".join(said))
	print("LAW_TASKS_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	lv.queue_free()
	await _frames(4)
	quit(_failed)


func _sum_of(chs: Array) -> int:
	var n := 0
	for ch: Dictionary in chs:
		n += int(ch["bounty"])
	return n
