extends RefCounted
## Tests: the first line at one of its steps (WilkinLine.STEPS), by the facts that lead there, whatever it was before.

const FACTS := {
	"flagon": [], "ask": ["at_flagon", "spoke"], "aldric": ["at_flagon", "spoke", "heard", "yes"],
	"crag": ["at_flagon", "spoke", "heard", "yes", "aldric"], "wagon": ["at_flagon", "spoke", "heard", "yes", "aldric", "gorm", "crag"],
	"barrow": ["at_flagon", "spoke", "heard", "yes", "aldric", "gorm", "crag", "tally"],
	"clear": ["at_flagon", "spoke", "heard", "yes", "aldric", "gorm", "crag", "tally", "met"],
	"home": ["at_flagon", "spoke", "heard", "yes", "aldric", "gorm", "crag", "tally", "met", "sent"],
}


## `o`: the valley's node, whose pop-ups are not wanted here.
static func put(l: OrientationLine, slot: int, sid: String, o: ValleyOrientation = null) -> void:
	var st: Dictionary = (l.get(&"_slots") as Dictionary)[slot]
	st["status"] = OrientationLine.ST_ACTIVE
	st["offer_pending"] = false
	st["facts"] = {}
	st["told"] = []
	st["course"] = 0
	st["clock_tick"] = -1
	var ql: PlayerQuestLog = l.session.get(&"quest_log")
	for e: Dictionary in ql.get_entries(slot, "active"):
		if String(e["quest_id"]).begins_with(OrientationLine.QUEST_PREFIX):
			ql.complete_quest(slot, String(e["quest_id"]), 0, "", [], true, slot)
	(ql.accepted_entry(slot, "orient_bed") as Dictionary)["status"] = "active"
	if sid != "flagon" and sid != "ask":
		var w := ql.accepted_entry(slot, "orient_wilkin")
		if not w.is_empty():
			w["status"] = "active"
	for f: String in FACTS[sid]:
		l.set_fact(slot, f)
	if ql.get_pinned_quest_id(slot) == "" or ql.get_pinned_quest_id(slot).begins_with(OrientationLine.QUEST_PREFIX):
		ql.pin_quest(slot, l.entry_id(slot))
	if o != null:
		(o.get(&"_pops") as Array).clear()
