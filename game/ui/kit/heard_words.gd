extends RefCounted
## The journal's "Heard and read" in the words of somebody who tells it: a short line for the list, the day it belongs to, and where he has it
## from. Pure; no class_name: preload it.

const MOST := 46                     # letters of a line in the list; a piece of news may take two
const WEEK := 7
const GROUPS: Array[StringName] = [&"today", &"yesterday", &"week", &"before", &"older"]
## Its own short line where the teller wrote one (`short`); until then what comes first and is whole. Nothing ever ends in dots.
static func short_of(row: Dictionary, most := MOST) -> String:
	var own := String(row.get("short", "")).strip_edges()
	return told(own) if own != "" else clause(first_sentence(told(String(row.get("text", "")))), most * 2)


static var planted_raw := false      # tests only: as it was written down


## As somebody would say it: every sentence begins large, and what stands in brackets with figures ("(1)", "(309 of 14,563, 2.1%)") is a
## clerk's note that nobody reads out.
static func told(text: String) -> String:
	var t := text.strip_edges()
	if planted_raw or t == "":
		return t
	var at := t.find("(")
	while at >= 0:
		var end := t.find(")", at)
		if end < 0:
			break
		var inside := t.substr(at + 1, end - at - 1)
		if inside.left(1).is_valid_int():
			t = t.left(at).strip_edges(false, true) + t.substr(end + 1)
			at = t.find("(", at - 1 if at > 0 else 0)
		else:
			at = t.find("(", end)
	var out := t.left(1).to_upper() + t.substr(1)
	at = out.find(". ")
	while at >= 0:
		if at >= 4 and out.substr(at - 3, 3) != " St":
			out = out.left(at + 2) + out.substr(at + 2, 1).to_upper() + out.substr(at + 3)
		at = out.find(". ", at + 2)
	return out


static func first_sentence(text: String) -> String:
	var t := text.strip_edges()
	var at := t.find(". ")
	while at > 0 and at < 12:            # ("St. ", "Yr. ": no sentence)
		at = t.find(". ", at + 2)
	return t.left(at + 1) if at > 0 else t


## The sentence, or where it is longer than `most` letters as much of it as ends at a mark of its own; with no mark in a fair place, all of it.
static func clause(line: String, most := MOST * 2) -> String:
	if line.length() <= most:
		return line
	var at := -1
	for mark: String in [": ", "; ", ", "]:      # a list of names is left at its colon, not in its middle
		at = line.rfind(mark, most - 1)
		if at >= most / 2:
			break
	return line.left(at) + "." if at >= most / 2 else line


## Which part of the list it stands in. `came`: the day he came here (-1: not known); `near`: it touches a place he knows.
static func group_of(day: int, today: int, came := -1, near := true) -> StringName:
	if today < 0:
		return &"today"
	if not near or today - day >= WEEK and day >= came or day < came and today - came >= WEEK:
		return &"older"
	if day < came:
		return &"before"
	return &"today" if day >= today else (&"yesterday" if today - day == 1 else &"week")


static func sign_of(row: Dictionary) -> StringName:
	if bool(row.get("player_caused", false)):
		return &"deed"
	return {"notice_board": &"board", "notice": &"note"}.get(String(row.get("_row_kind", "")), &"talk")
