extends RefCounted
## The journal's "Heard and read" in the words of somebody who tells it: a short line for the list, the day it belongs to, and where he has it
## from. Pure; no class_name: preload it.

const MOST := 46                     # letters of a line in the list; a piece of news may take two
const WEEK := 7
const GROUPS: Array[StringName] = [&"today", &"yesterday", &"week", &"before", &"older"]
## Its own short line where the teller wrote one (`short`); until then what comes first and is whole. Nothing ever ends in dots.
static func short_of(row: Dictionary, most := MOST) -> String:
	var own := String(row.get("short", "")).strip_edges()
	return own if own != "" else clause(first_sentence(String(row.get("text", ""))), most * 2)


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
	for mark: String in [", ", "; ", ": "]:
		at = maxi(at, line.rfind(mark, most - 1))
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
