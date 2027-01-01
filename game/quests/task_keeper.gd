class_name TaskKeeper
extends RefCounted
## Cloud X: keeps journal entries in step with things that are counted elsewhere (a charge on the sheet, a parcel in hand, a guild's year).
## Whoever owns the thing says what there is to do now (`rows`); this opens an entry for each, keeps its words true, and closes it with what
## came of it. It decides nothing and announces nothing. Made after lane N's ValleyOwnTasks.sync, so that the next owner needs no third copy.
##
## A row: {id (one matter keeps one id), title, giver, task (fields of PlayerQuestLog.TASK), pos (Vector3 or null), keep (Dictionary of
## plain values the owner wants back when the matter is over)}. The entry has them under "kept": {id, pos, keep}, saved with the journal.

static var planted_mute := false      # tests only: an entry is never closed


## `over.call(id, keep) -> {good: bool, line: String}` is asked once, when nothing asks for a matter any more.
static func sync(ql: PlayerQuestLog, slot: int, tick: int, prefix: String, kind: String, rows: Array, over: Callable) -> void:
	var open := {}                        # a matter's id -> its entry's
	for e: Dictionary in ql.get_entries(slot, "active"):
		if String(e["quest_id"]).begins_with(prefix):
			open[String((ql.accepted_entry(slot, String(e["quest_id"])).get("kept", {}) as Dictionary).get("id", ""))] = String(e["quest_id"])
	for r: Dictionary in rows:
		var id := String(r["id"])
		var t: Dictionary = r["task"]
		if not open.has(id):
			var n := tick                     # (the Chronicle's minute moves by the hour: the same matter twice within one is the next number)
			while not ql.get_entry(slot, "%s%s@%d" % [prefix, id, n]).is_empty():
				n += 1
			var qid := "%s%s@%d" % [prefix, id, n]
			if not ql.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": kind, "player_linked": true, "giver_name": String(r["giver"]), "settlement_name": "",
					"surfaces": {"title": String(r["title"]), "objective": String(t["aim"]), "journal_full": String(t["why"])}, "clock": {"clock_kind": "none"}}, tick):
				continue
			open[id] = qid
		var qid2 := String(open[id])
		var p: Variant = r["pos"]
		ql.accepted_entry(slot, qid2)["kept"] = {"id": id, "keep": r["keep"], "pos": [(p as Vector3).x, (p as Vector3).y, (p as Vector3).z] if p is Vector3 else []}
		ql.set_objective(slot, qid2, String(t["aim"]))
		ql.set_task(slot, qid2, t)
		open.erase(id)
	if planted_mute:
		return
	for gone: String in open:
		var kept: Dictionary = ql.accepted_entry(slot, String(open[gone])).get("kept", {})
		if kept.is_empty():
			continue
		var how: Dictionary = over.call(gone, kept["keep"])
		if bool(how["good"]):
			ql.complete_quest(slot, String(open[gone]), tick, String(how["line"]), [], true, slot)
		else:
			ql.fail_quest(slot, String(open[gone]), tick, String(how["line"]))


## QuestWhere's answer for an entry of a keeper's: where its step is, or that no place can be named now.
static func place(lv: Node, slot: int, e: Dictionary) -> Dictionary:
	var p: Array = (((lv.get(&"session") as ValleySession).quest_log.accepted_entry(slot, String(e["quest_id"])).get("kept", {})) as Dictionary).get("pos", [])
	return {"at": {"pos": Vector3(float(p[0]), float(p[1]), float(p[2]))}} if p.size() == 3 else {"at": {}, "why": "away"}
