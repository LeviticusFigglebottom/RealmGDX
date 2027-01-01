extends RefCounted
## What the card on the screen and the journal say of a task besides its own sentences: how big it is, and by when. The fields
## are PlayerQuestLog.TASK's; `today` is the world's day (-1: not known, and then no day is told). No class_name: preload it.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SCALES: PackedStringArray = ["task.errand", "task.town", "task.realm"]
const GROUPS: PackedStringArray = ["task.errands", "task.towns", "task.realms"]


static func step(task: Dictionary) -> int:
	return clampi(int(task.get("scale", 0)), 0, 2)


## Days from today to the day it is due; -1 when time does not count, -2 when the day is over.
static func days_left(task: Dictionary, today: int) -> int:
	var due := int(task.get("due", -1))
	if due < 0 or today < 0:
		return -1
	return due - today if due >= today else -2


static func days(n: int) -> String:
	if n == 1:
		return ScreenWords.w("task.one_day")
	return ScreenWords.w("task.days", {"n": ScreenWords.w("task.number_%d" % n) if n >= 2 and n <= 12 else str(n)})


static func _hour(h: int) -> String:
	if h < 0:
		return ""
	return " " + ScreenWords.w("task.hour_%s" % ("morning" if h >= 5 and h < 11 else ("noon" if h >= 11 and h < 14 else ("afternoon" if h >= 14 and h < 18 else ("evening" if h >= 18 and h < 22 else "night")))))


static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


## One sentence: "The crowning is in nine days." / "Two days left." / "Time runs out tomorrow in the evening."; "" when time does not count.
static func due_line(task: Dictionary, today: int) -> String:
	var n := days_left(task, today)
	if n == -1:
		return ""
	var what := _cap(String(task.get("due_what", "")).strip_edges())
	var how := "past" if n == -2 else ("today" if n == 0 else ("tomorrow" if n == 1 else "later"))
	var key := "task.falls_%s" % how if what != "" else "task.ends_%s" % how
	return ScreenWords.w(key, {"what": what, "days": days(n) if what != "" else _cap(days(n)), "hour": _hour(int(task.get("due_hour", -1))) if n in [0, 1] else ""})


## The same in two words, for a row of the journal's list.
static func due_short(task: Dictionary, today: int) -> String:
	var n := days_left(task, today)
	match n:
		-1: return ""
		-2: return ScreenWords.w("task.short_past")
		0: return ScreenWords.w("task.short_today")
		1: return ScreenWords.w("task.short_tomorrow")
	return days(n)
