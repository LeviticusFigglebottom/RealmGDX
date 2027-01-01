extends RefCounted
## Cloud X (docs/cloud/x/OWN_LIFE.md): the one matter whoever comes to him names. Only what truly runs is asked for (the notice board holds
## pleas, stories, the villages' work and the errands; its own accept takes it, and gives the mark and the journal). Which of them fits
## the station is data (own_life.json, `fits`: kind -> points): a noble, a guard and a beggar begin three different days in one town.
## Who serves has his day's work already (TownDuty): that is his own, and comes before anything on the board ("duty" in `fits`).
##   pick(lv, slot, life) -> {quest_id, kind, title, offer, objective, days, town, points}, {} when nothing runs that fits


## What a notice is: the plea's scene without its variant ("feud", "missing_person", "threat_wolves"), else its source.
static func kind_of(session: Object, slot: int, n: Dictionary) -> String:
	var run := PleaBook.of(session).run_of(slot, String(n["quest_id"]))
	if not run.is_empty():
		return String(run["scene"]).get_slice(":", 0)
	# What a town wants laid by has to be bought before it can be brought: no work for empty hands.
	return "shortage" if String(n["quest_id"]).begins_with("errand_town") else String(n["source"])


## What may be named to him: the notice board's, and for a life lived in another town that town's own matter alone (ValleyHamlets): the board
## hangs in Belorgard, and its stories, errands and pleas meet there.
static func open_to(lv: Node, slot: int) -> Array:
	var s: ValleySession = lv.get(&"session")
	var rec := ValleyOwnLife._town_rec(lv, ValleyOwnLife.home_sid(lv)) if ValleyOwnLife.home_sid(lv) != 0 else {}
	if ValleyOwnLife.home_sid(lv) == 0:
		return s.quest_board.notices(slot)
	var vh := ValleyLife.of(lv).provider(ValleyHamlets.NAME) as ValleyHamlets
	var run := vh.enter(lv, String(rec["hamlet_id"])) if vh != null and not rec.is_empty() else {}
	if run.is_empty() or not String(run["state"]) in ["posted", "seen", "asked"]:
		return []
	# His own people tell it, so in the words they have for it among themselves (`hint`), not in the notice's for strangers.
	return [{"quest_id": HamletBook.QUEST + String(run["hid"]), "source": "own_town", "title": HamletBook.fill(run, String((HamletBook.def(run)["notice"] as Dictionary)["title"])),
		"offer": HamletBook.hint(run), "objective": HamletBook.objective(run), "days_remaining": 0, "settlement_id": String(run["sid"]).to_int(), "settlement_name": run["v"]["village"],
		"local": true, "accepted": String(run["state"]) == "asked"}]


static func pick(lv: Node, slot: int, fits: Dictionary, duty_words := "", never: Array = [], caller := "") -> Dictionary:
	var s: ValleySession = lv.get(&"session")
	var best := duty(lv, int(fits.get("duty", 0)), duty_words)
	for n: Dictionary in open_to(lv, slot):
		if bool(n.get("accepted", false)) or _not_for(s, slot, String(n["quest_id"]), never, caller):
			continue
		var kind := kind_of(s, slot, n)
		var pts := int(fits.get(kind, 0))
		if pts <= 0:
			continue
		pts += 10 if bool(n["local"]) else 0
		if best.is_empty() or pts > int(best["points"]) or (pts == int(best["points"]) and String(n["quest_id"]) < String(best["quest_id"])):
			best = {"quest_id": String(n["quest_id"]), "kind": kind, "title": String(n["title"]), "offer": offer_of(n), "objective": String(n["objective"]),
				"days": int(n.get("days_remaining", 0)), "town": String(n.get("settlement_name", "")), "points": pts}
	return best


## Not a story against himself (`never`, of his life: a ruler is not asked to speak against his own answer), and none in whose cast the one stands
## who tells him of it: she would meet him twice, as two people (QA, AUDIT_17).
static func _not_for(s: ValleySession, slot: int, id: String, never: Array, caller: String) -> bool:
	if not id.begins_with(ValleyQuestBoard.STORY_PREFIX):
		return false
	var line := id.trim_prefix(ValleyQuestBoard.STORY_PREFIX)
	return never.has(line) or (caller != "" and (StoryEngine.of(s).run_of(slot, line).get("cast", {}) as Dictionary).values().any(
		func(w: Variant) -> bool: return w is Dictionary and String((w as Dictionary).get("name", "")).get_slice(" of ", 0) == caller.get_slice(" of ", 0)))


## What the notice says, told by somebody: first what it is about (`matter`), where the paper itself speaks of it as "it".
static func offer_of(n: Dictionary) -> String:
	var what := String(n.get("matter", "")).strip_edges()
	return String(n["offer"]) if what == "" or String(n["offer"]).contains(what) else "%s %s" % [what, n["offer"]]


## The day's work of one who serves, still to be asked for: {} for everybody else, and once it is done or in hand.
static func duty(lv: Node, points: int, words: String) -> Dictionary:
	var rec := TownDuty.record(lv) if points > 0 else {}
	if rec.is_empty() or not (rec["task"] as Dictionary).is_empty() or int(rec["done"]) == TownLife.today(lv):
		return {}
	return {"quest_id": "duty", "kind": "duty", "title": TownDuty.word(lv, rec, "goal_ask_short"), "offer": TownDuty.say(lv, rec, words), "objective": TownDuty.word(lv, rec, "goal_ask"),
		"days": 0, "town": "", "points": points}


## What became of a matter he did not take, once nobody asks for it any more: {} while it still runs or he has it in hand after all, else
## {"text"}: how its story ended without him, "" where the game keeps no word of it.
static func without_him(s: ValleySession, slot: int, id: String) -> Dictionary:
	if id == "" or id == "duty" or not s.quest_log.get_entry(slot, id).is_empty():
		return {}
	for n: Dictionary in s.quest_board.notices(slot):
		if String(n["quest_id"]) == id:
			return {}
	var run := HamletBook.of(s).run_by_quest(slot, id) if id.begins_with(HamletBook.QUEST) else {}
	if not run.is_empty() and not HamletBook.over(run):
		return {}                                  # his own town's matter waits for him
	if id.begins_with(ValleyQuestBoard.STORY_PREFIX):
		for j: Dictionary in StoryEngine.of(s).journal(slot):
			if String(j["line"]) == id.trim_prefix(ValleyQuestBoard.STORY_PREFIX):
				return {"text": String(j.get("ending_text", ""))} if String(j["state"]) == "done" else {}
	return {"text": ""}
