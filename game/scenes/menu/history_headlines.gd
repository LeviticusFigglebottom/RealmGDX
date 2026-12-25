extends RefCounted
## Headlines of a world's own history for the card a new journey loads behind (cloud PR; GAME_PLAN 2.3, ledger P91).
## Read from the Chronicle's log alone: every headline is one event that happened there. No draws, nothing written.

const WatchT := preload("res://scenes/menu/watch_mode.gd")
const COUNT := 5
const MIN_IMPORTANCE := 0.45


## Up to `count` headlines, oldest first: the years are cut into as many parts, and each part gives its weightiest event
## (the older of two), of a kind not told yet where it has one. Rows: {id, tick, year, tag, text}.
static func pick(ch: Object, count: int = COUNT) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if ch == null or not is_instance_valid(ch) or not ch.has_method(&"events_since") or count <= 0:
		return out
	var rows: Array = ch.call(&"events_since", 0, MIN_IMPORTANCE, true)
	rows = rows.filter(func(e: Dictionary) -> bool: return int(e.get("tick", 0)) > 0)      # year 0 is the map being drawn
	if rows.is_empty():
		return out
	var end := int(ch.call(&"get_tick")) + 1
	var parts: Array = []
	for i in count:
		parts.append([])
	for e: Dictionary in rows:
		(parts[clampi(int(e["tick"]) * count / end, 0, count - 1)] as Array).append(e)
	var told := {}
	for part: Array in parts:
		var best := {}
		var best_rank := -1.0
		for e: Dictionary in part:
			var tag := _tag(e)
			var rank := float(e.get("importance", 0.0)) + (0.0 if told.has(tag) else 1.0)
			if rank > best_rank:
				best_rank = rank
				best = e
		if best.is_empty():
			continue
		var line := _line(best)
		if line == "":
			continue
		told[_tag(best)] = true
		out.append({"id": int(best["id"]), "tick": int(best["tick"]), "year": int(best["tick"]) / MenuFormat.TICKS_PER_YEAR, "tag": _tag(best), "text": line})
	return out


## The headlines as the card shows them: "Year 43. The Duke of ... marches on ..."
static func lines(ch: Object, count: int = COUNT) -> PackedStringArray:
	var out := PackedStringArray()
	for h: Dictionary in pick(ch, count):
		out.append("Year %d. %s" % [int(h["year"]), String(h["text"])])
	return out


static func _tag(e: Dictionary) -> String:
	return String(MenuFormat.parse_event_line(String(e.get("text", "")), int(e.get("tick", 0)))["tag"])


static func _line(e: Dictionary) -> String:
	var parsed := MenuFormat.parse_event_line(String(e.get("text", "")), int(e.get("tick", 0)))
	return _said(MenuFormat.capitalize_first(WatchT._plain_history(ChronicleFormat.prose(String(parsed.get("tag", "")), String(parsed["body"])))).strip_edges())


## The log's shorthand in words; what happened, to whom and where stays as it is.
static func _said(s: String) -> String:
	for r: Array in [["\\s*\\(taken by ([^)]+)\\)", ", taken by $1"], ["\\s*\\(ruler\\) dies", ", who ruled, dies"], ["\\s*\\([^)]*\\)", ""],
			["\\b1 settlements? breaks? away", "one town breaks away"], ["\\b(\\d+) settlements\\b", "$1 towns"]]:
		s = RegEx.create_from_string(String(r[0])).sub(s, String(r[1]), true)
	return "" if s == "" else (s if s.right(1) in [".", "!", "?"] else s + ".")
