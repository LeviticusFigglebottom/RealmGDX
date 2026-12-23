class_name QuestWays
extends RefCounted
## The rule behind the notice board (docs/cloud/mq/BOARD_REACH.md): no work is offered, by the board or by a giver, that
## cannot be ended from where the player can go today. Which way a kind is ended by is data (data/quests/ways.json); whether
## that way stands open now is `check` here, one line per way. ValleyQuestBoard asks `of_quest` for every row.

const TABLE := "quests/ways.json"

## A planted fault for the tests: everything is offered, as before 2026-12-23.
static var planted_offer_all := false


static func table() -> Dictionary:
	var raw: Variant = DataRoot.load_json(TABLE)
	return raw as Dictionary if raw is Dictionary else {}


## The key a quest is looked up by: its Chronicle situation kind, "" for an errand from the data.
static func kind_of(q: Dictionary) -> String:
	return String(q.get("situation_kind", ""))


## How `slot` could end `q` today: {ok, way, words}. `source`: "chronicle" | "m5" | "errand". `words` name the way (may be "").
static func of_quest(session: Object, slot: int, q: Dictionary, source: String) -> Dictionary:
	var section: Dictionary = table().get({"chronicle": "kinds"}.get(source, source), {})
	var row: Dictionary = section.get(kind_of(q), section.get("*", {}))
	var here := int((session.get(&"slot_locations") as Dictionary).get(slot, session.get(&"active_settlement_id")))
	var sid := int(q.get("settlement_id", 0))
	var ids: Array[String] = []
	if sid == here or sid == 0:
		ids.append(String(row.get("home", "")))
	else:
		ids.append(String(row.get("away", "")))
		if ValleyCarter.road_to(session, sid):
			ids.append(String(row.get("open", "")))
	for id: String in ids:
		if id == "":
			continue
		var c := check(session, slot, id, q)
		if bool(c["ok"]):
			return {"ok": true, "way": id, "words": String(c["words"])}
	return {"ok": planted_offer_all, "way": "", "words": ""}


## Whether way `id` stands open for `q` now, and the words that name it.
static func check(session: Object, slot: int, id: String, q: Dictionary) -> Dictionary:
	var sid := int(q.get("settlement_id", 0))
	var here := int((session.get(&"slot_locations") as Dictionary).get(slot, session.get(&"active_settlement_id")))
	var carter := ValleyCarter.of(session)
	match id:
		"granary", "carter", "road_post":
			var ok := id == "granary" or (carter.in_time(slot, q) and (id == "road_post" or carter.any_cart()))
			return {"ok": ok, "words": carter.way_words(slot, String(q.get("quest_id", "")), sid, here) if ok else ""}
		"walk_cart":
			var w := carter.cart_to_walk_with(sid)
			return {"ok": w != "", "words": w}
		"board":
			return {"ok": true, "words": ""}
	return {"ok": false, "words": ""}


## What else is said with the way when the work is offered (not in the journal's one line): what the grain costs.
static func more_words(session: Object, slot: int, way: String, q: Dictionary) -> String:
	return ValleyCarter.of(session).cost_words(slot, int(q.get("settlement_id", 0))) if way in ["granary", "carter", "road_post"] else ""
