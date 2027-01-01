extends RefCounted
## The journal's "Heard and read" in the words of somebody who tells it: a short line for the list, the day it belongs to, and where he has it
## from. Pure; no class_name: preload it.

const MOST := 46                     # letters of a line in the list
const WEEK := 7
const GROUPS: Array[StringName] = [&"today", &"yesterday", &"week", &"before", &"older"]
## A line never ends on one of these: what follows belongs to it.
const LEADS := ["of", "the", "a", "an", "in", "on", "at", "to", "by", "and", "or", "from", "for", "with", "near", "his", "her", "their", "is", "are", "has", "that", "who", "de"]


## Its own short line where the teller wrote one (`short`); until then the first sentence, ended at a whole word and never inside a name.
static func short_of(row: Dictionary, most := MOST) -> String:
	var own := String(row.get("short", "")).strip_edges()
	return own if own != "" else cut(first_sentence(String(row.get("text", ""))), most)


static func first_sentence(text: String) -> String:
	var t := text.strip_edges()
	var at := t.find(". ")
	while at > 0 and at < 12:            # ("St. ", "Yr. ": no sentence)
		at = t.find(". ", at + 2)
	return t.left(at + 1) if at > 0 else t


static func cut(line: String, most := MOST) -> String:
	if line.length() <= most:
		return line
	var words := line.split(" ", false)
	var n := 0
	var long := -1
	while n < words.size() and long + 1 + words[n].length() <= most - 2:
		long += 1 + words[n].length()
		n += 1
	while n > 1 and (LEADS.has(words[n - 1].to_lower()) or words[n - 1].is_valid_int() or (n < words.size() and _big(words[n - 1]) and not words[n - 1].ends_with(",") and _big(words[n]))):
		n -= 1
	return " ".join(words.slice(0, maxi(1, n))).trim_suffix(",").trim_suffix(";") + " ..."


static func _big(word: String) -> bool:
	return word != "" and word[0] != word[0].to_lower()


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
