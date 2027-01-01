class_name ValleyLawTasks
extends RefCounted
## Cloud X (docs/cloud/mq/TASKS_30.md, "every kind of quest, by the one standard"): what the law, the alley behind the tavern and the guilds
## want of him, written as the one record every task has (PlayerQuestLog.set_task). INTERFACE draws it; here is no card and no notice.
##
##   charge   a deed stands on his sheet in a town: what, how much, where it is settled, and that it fades if he lets it
##   word     he was let go on his word: where and by what hour, and what a broken word costs
##   parcel   the hooded man's parcel: to the well, and back for the pay
##   wares    wares left with him to have their marks taken off
##   roll     his time on a guild's roll is nearly over (ROLL_DAYS before, then its last day)
##
## It counts nothing itself: the sheet is ValleyLaw's, the roll TownGuild's. TaskKeeper keeps the entries. Words: data/ai/valley_law_tasks.json.
## Held by ValleyLawLife's tick, for its local slot. Saved with the journal; an older save gets its entries at the first look.

const PREFIX := "law:"
const KIND := "own"                   # his own affairs, as lane N's: one kind in the journal
const ROLL_DAYS := 10
static var _doc: Dictionary = {}      # op_lint: static ok, the page's thread


static func word(kind: String, key: String, v: Dictionary) -> String:
	if _doc.is_empty():
		_doc = DataRoot.load_json("ai/valley_law_tasks.json")
	return VoiceWords.fill(String((_doc[kind] as Dictionary).get(key, "")), v)


static func sync(lv: Node, life: ValleyLawLife) -> void:
	var s := lv.get(&"session") as ValleySession
	var lw := life.law(lv)
	if s == null or s.quest_log == null or lw == null:
		return
	var slot := int(lv.get(&"local_slot"))
	if lw.serving(slot):
		return                        # behind bars nothing of it can be done; what came of it is written when he is out
	TaskKeeper.sync(s.quest_log, slot, lw.now_tick(), PREFIX, KIND, rows(lv, life), func(_id: String, keep: Dictionary) -> Dictionary:
		var good := _came_good(lw, s, slot, keep)
		return {"good": good, "line": word(String(keep["kind"]), "done" if good else "lost", keep)})


## What there is to do now; only reads.
static func rows(lv: Node, life: ValleyLawLife) -> Array:
	var out: Array = []
	var lw := life.law(lv)
	var slot := int(lv.get(&"local_slot"))
	if lw == null:
		return []
	_charges(lv, life, lw, slot, out)
	var pl := life.places(lv)
	var j := lw.job(slot)
	if not j.is_empty():
		var back := String(j["stage"]) == "delivered"
		out.append(_row("parcel", "parcel:%d" % int(j["day"]), {"sum": int(j["reward"]), "day": int(j["day"])}, "aim_back" if back else "aim", pl.get("fence" if back else "drop")))
	var w := lw.launder_jobs(slot)
	if int(w["working"]) + int(w["ready"]) > 0:
		var done := int(w["working"]) == 0
		out.append(_row("wares", "wares", {}, "aim_back" if int(w["ready"]) > 0 else "aim", pl.get("fence"), -1 if done else int(w["by"]) / 1440, -1 if done else int(w["by"]) % 1440 / 60))
	_rolls(lv, slot, out)
	return out


static func _row(kind: String, id: String, v: Dictionary, aim: String, pos: Variant, due := -1, due_hour := -1, if_late := "if_late") -> Dictionary:
	return {"id": id, "title": word(kind, "title", v), "giver": word(kind, "who", v), "pos": pos, "keep": v.merged({"kind": kind}), "task": {
		"aim": word(kind, aim, v), "who": word(kind, "who", v), "why": word(kind, "why", v), "scale": PlayerQuestLog.SCALE_ERRAND, "due": due, "due_hour": due_hour,
		"due_what": word(kind, "due_what", v) if due >= 0 else "", "if_late": word(kind, if_late, v), "gain": word(kind, "gain", v), "loss": word(kind, "loss", v), "fresh": false}}


## One for each town that has something on him. A word given is the same matter with a day to it, and so is a word broken without one.
static func _charges(lv: Node, life: ValleyLawLife, lw: ValleyLaw, slot: int, out: Array) -> void:
	var by := {}                      # town -> its charges
	for ch: Dictionary in lw.open_charges(slot):
		(by.get_or_add(int(ch["sid"]), []) as Array).append(ch)
	var until := lw.word_until(slot)
	for sid: int in by:
		var chs: Array = by[sid]
		var most := 0
		for ch2: Dictionary in chs:
			most = maxi(most, int(ch2["bounty"]))
		var v := {"town": String((chs[0] as Dictionary)["town"]), "what": lw.charge_words(slot, chs), "sum": lw.fine_due(slot, chs), "days": ceili(float(most) / ValleyLaw.BOUNTY_DECAY_CP),
			"evs": chs.map(func(c: Dictionary) -> int: return int(c["ev"]))}
		var blood := lw.past_fining(slot, chs)
		var at: Variant = (life.home_places(lv) if sid == 0 else life.towns_of(lv).places(sid)).get("court")
		if until > lw.now_tick() and not blood:
			out.append(_row("word", "sheet:%d" % sid, v, "aim", at, until / 1440, (until % 1440) / 60))
		else:
			out.append(_row("charge", "sheet:%d" % sid, v, "aim_blood" if blood else "aim", at, -1, -1, "if_late_blood" if blood else "if_late"))


static func _rolls(lv: Node, slot: int, out: Array) -> void:
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	var g := tl.handlers.get(TownGuild.PART) as TownGuild if tl != null else null
	if g == null:
		return
	var today := TownLife.today(lv)
	for k: String in TownGuild.rolls(lv.get(&"session"), slot):
		var sid := k.get_slice("|", 0)
		var trade := k.get_slice("|", 1)
		var until := int(TownGuild.roll(lv.get(&"session"), slot, sid, trade)["until"])
		if until < today or until - today > ROLL_DAYS:
			continue
		for bid: String in g.halls(tl, lv, sid):
			if String(g.halls(tl, lv, sid)[bid]) == trade:
				var hall := tl.business(lv, bid)
				out.append(_row("roll", "roll:" + k, {"key": k, "until": until, "trade": TownGuild.trade_name(trade), "hall": String(hall["name"]), "town": TownBank._town_name(tl, lv, sid)}, "aim", hall["pos"], until))


## Whether what an entry asked for was done, now that nothing asks for it any more; read from the thing itself.
static func _came_good(lw: ValleyLaw, s: Object, slot: int, keep: Dictionary) -> bool:
	match String(keep["kind"]):
		"charge", "word": return (keep["evs"] as Array).any(func(ev: Variant) -> bool: return lw.was_answered(slot, int(ev)))
		"parcel": return int(lw.slot_state(slot)["last_job_day"]) >= int(keep["day"])
		"roll": return int(TownGuild.roll(s, slot, String(keep["key"]).get_slice("|", 0), String(keep["key"]).get_slice("|", 1))["until"]) > int(keep["until"])
	return true                       # wares: he takes them back, or has none there
