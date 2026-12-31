extends RefCounted
## Cloud X (docs/cloud/x/OWN_LIFE.md): the one matter whoever comes to him names. Only what truly runs is asked for (the notice board holds
## pleas, stories, the villages' work and the errands; its own accept takes it, and gives the mark and the journal). Which of them fits
## the station is data (own_life.json, `fits`: kind -> points): a noble, a guard and a beggar begin three different days in one town.
##   pick(lv, slot, life) -> {quest_id, kind, title, offer, objective, days, town, points}, {} when nothing runs that fits


## What a notice is: the plea's scene without its variant ("feud", "missing_person", "threat_wolves"), else its source.
static func kind_of(session: Object, slot: int, n: Dictionary) -> String:
	var run := PleaBook.of(session).run_of(slot, String(n["quest_id"]))
	if not run.is_empty():
		return String(run["scene"]).get_slice(":", 0)
	return String(n["source"])


static func pick(lv: Node, slot: int, fits: Dictionary) -> Dictionary:
	var s: ValleySession = lv.get(&"session")
	var best := {}
	for n: Dictionary in s.quest_board.notices(slot):
		if bool(n.get("accepted", false)):
			continue
		var kind := kind_of(s, slot, n)
		var pts := int(fits.get(kind, fits.get(String(n["source"]), 0)))
		if pts <= 0:
			continue
		pts += 10 if bool(n["local"]) else 0
		if best.is_empty() or pts > int(best["points"]) or (pts == int(best["points"]) and String(n["quest_id"]) < String(best["quest_id"])):
			best = {"quest_id": String(n["quest_id"]), "kind": kind, "title": String(n["title"]), "offer": String(n["offer"]), "objective": String(n["objective"]),
				"days": int(n.get("days_remaining", 0)), "town": String(n.get("settlement_name", "")), "points": pts}
	return best
