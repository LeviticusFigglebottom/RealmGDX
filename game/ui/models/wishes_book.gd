class_name WishesBook
extends RefCounted
## What he has been told is worth having, and what a story has left to be said, for the journal: StoryWishes (cloud PR) keeps them, this
## hands them over whole. It only reads, but for laying one aside. Without that lane there are none.
##
##   row {id, title, price (0: not sold), who, told_tick, where, sid, pos (Vector3 or null), lacks, had, funds (-1: unknown)}

const SOURCE := "res://world/stories/story_wishes.gd"

var _lane: GDScript = null


func _init(source := SOURCE) -> void:
	_lane = load(source) as GDScript if ResourceLoader.exists(source) else null


## The told ones: what he has by now stands last.
func rows(session: Object, slot: int) -> Array[Dictionary]:
	var open: Array[Dictionary] = []
	var had: Array[Dictionary] = []
	if _lane == null or session == null:
		return open
	var funds := -1
	var sf: Variant = session.get(&"surfaces")
	if sf is Object and is_instance_valid(sf) and (sf as Object).has_method(&"coin_of"):  # theme-lint: ok (the name of a method of the wallet surface)
		funds = int((sf as Object).call(&"coin_of", slot))  # theme-lint: ok (the name of a method of the wallet surface)
	for w: Dictionary in _lane.call(&"wishes", session, slot):  # signal_fit: ok (StoryWishes, cloud PR's lane, joins with batch 13)
		var r := whole(w)
		r["funds"] = funds
		(had if bool(r["had"]) else open).append(r)
	open.append_array(had)
	return open


func lay_aside(session: Object, slot: int, id: String) -> bool:
	return _lane != null and session != null and bool(_lane.call(&"lay_aside", session, slot, id))


static func whole(w: Dictionary) -> Dictionary:
	var pos: Variant = w.get("pos")
	return {"id": String(w.get("id", "")), "title": String(w.get("title", "")), "price": int(w.get("price", 0)), "who": String(w.get("who", "")), "told_tick": int(w.get("told_tick", 0)),
		"where": String(w.get("where", "")), "sid": String(w.get("sid", "")), "pos": pos if pos is Vector3 else null, "lacks": String(w.get("lacks", "")), "had": bool(w.get("had", false))}


## Of the story behind a quest of the journal: {cause_text, word_from {name, where, pos}}, {} for any other quest.
static func story_of(session: Object, slot: int, quest_id: String) -> Dictionary:
	if session == null or not quest_id.begins_with("story:"):
		return {}
	var e := StoryEngine.of(session)
	if e == null or not e.slots.has(slot):
		return {}
	for j: Dictionary in e.journal(slot):
		if String(j["line"]) == quest_id.trim_prefix("story:"):
			return {"cause_text": String(j.get("cause_text", "")), "word_from": j.get("word_from", {})}
	return {}
