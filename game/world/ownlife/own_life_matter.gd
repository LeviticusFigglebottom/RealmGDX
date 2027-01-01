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


static func pick(lv: Node, slot: int, fits: Dictionary, duty_words := "") -> Dictionary:
	var s: ValleySession = lv.get(&"session")
	var best := duty(lv, int(fits.get("duty", 0)), duty_words)
	for n: Dictionary in s.quest_board.notices(slot):
		if bool(n.get("accepted", false)):
			continue
		var kind := kind_of(s, slot, n)
		var pts := int(fits.get(kind, 0))
		if pts <= 0:
			continue
		pts += 10 if bool(n["local"]) else 0
		if best.is_empty() or pts > int(best["points"]) or (pts == int(best["points"]) and String(n["quest_id"]) < String(best["quest_id"])):
			best = {"quest_id": String(n["quest_id"]), "kind": kind, "title": String(n["title"]), "offer": String(n["offer"]), "objective": String(n["objective"]),
				"days": int(n.get("days_remaining", 0)), "town": String(n.get("settlement_name", "")), "points": pts}
	return best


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
	if id.begins_with(ValleyQuestBoard.STORY_PREFIX):
		for j: Dictionary in StoryEngine.of(s).journal(slot):
			if String(j["line"]) == id.trim_prefix(ValleyQuestBoard.STORY_PREFIX):
				return {"text": String(j.get("ending_text", ""))} if String(j["state"]) == "done" else {}
	return {"text": ""}
