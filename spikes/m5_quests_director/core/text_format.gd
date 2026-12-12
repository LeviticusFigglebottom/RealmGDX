class_name M5TextFormat
extends RefCounted
## Pure deterministic calendar, sentence capitalization, and number formatting helpers
## for M5 Quests & Situation Density Director.

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const TICKS_PER_MONTH := 43200
const TICKS_PER_YEAR := 518400

const MONTH_NAMES: Array[String] = [
	"Firstthaw", "Seedmoon", "Blossom", "Highsun", "Haytide", "Reapmoon",
	"Ciderfall", "Leafshed", "Frostcome", "Darkmoon", "Midwinter", "Snowend"
]


static func ordinal(n: int) -> String:
	var an := absi(n)
	var mod100 := an % 100
	if mod100 >= 11 and mod100 <= 13:
		return "%dth" % n
	match an % 10:
		1: return "%dst" % n
		2: return "%dnd" % n
		3: return "%drd" % n
		_: return "%dth" % n


## Formats a tick for `"the #due_day#"` templates, e.g. `"12th of Snowend, Year 1"`.
static func format_due_day(tick: int) -> String:
	if tick < 0:
		return "appointed day"
	var yr := tick / TICKS_PER_YEAR
	var rem := tick % TICKS_PER_YEAR
	var mo := rem / TICKS_PER_MONTH
	var day := (rem % TICKS_PER_MONTH) / TICKS_PER_DAY + 1
	var mname := MONTH_NAMES[clampi(mo, 0, MONTH_NAMES.size() - 1)]
	return "%s of %s, Year %d" % [ordinal(day), mname, yr]


## Formats a tick for standalone date labels, e.g. `"Day 12 of Snowend, Year 1"`.
static func format_calendar_tick(tick: int) -> String:
	if tick < 0:
		return "unknown day"
	var yr := tick / TICKS_PER_YEAR
	var rem := tick % TICKS_PER_YEAR
	var mo := rem / TICKS_PER_MONTH
	var day := (rem % TICKS_PER_MONTH) / TICKS_PER_DAY + 1
	var mname := MONTH_NAMES[clampi(mo, 0, MONTH_NAMES.size() - 1)]
	return "Day %d of %s, Year %d" % [day, mname, yr]


static func format_date_short(tick: int) -> String:
	if tick < 0:
		return "Y0 M01 D01"
	var yr := tick / TICKS_PER_YEAR
	var rem := tick % TICKS_PER_YEAR
	var mo := rem / TICKS_PER_MONTH + 1
	var day := (rem % TICKS_PER_MONTH) / TICKS_PER_DAY + 1
	return "Y%d M%02d D%02d" % [yr, mo, day]


static func capitalize_sentences(s: String) -> String:
	if s.is_empty():
		return ""
	var out := s.strip_edges()
	var cap_next := true
	var n := out.length()
	for i in n:
		var ch := out.substr(i, 1)
		var code := ch.unicode_at(0)
		if cap_next:
			if code >= 97 and code <= 122:
				out = out.substr(0, i) + ch.to_upper() + out.substr(i + 1)
				cap_next = false
			elif (code >= 65 and code <= 90) or (code >= 48 and code <= 57):
				cap_next = false
		else:
			if ch == "!" or ch == "?":
				cap_next = true
			elif ch == ".":
				var prev_dot := (i > 0 and out.substr(i - 1, 1) == ".")
				var next_dot := (i + 1 < n and out.substr(i + 1, 1) == ".")
				if not prev_dot and not next_dot:
					cap_next = true
	return out


static func collapse_spaces(s: String) -> String:
	var out := s.strip_edges()
	while out.find("  ") != -1:
		out = out.replace("  ", " ")
	return out


static func format_int_commas(n: int) -> String:
	var s := str(n)
	var neg := s.begins_with("-")
	var digits := s.substr(1) if neg else s
	var out := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = digits.substr(i, 1) + out
		count += 1
	return "-" + out if neg else out


static func plural(count: int, singular_word: String, plural_word := "") -> String:
	var word := singular_word if absi(count) == 1 else (plural_word if not plural_word.is_empty() else singular_word + "s")
	return "%d %s" % [count, word]
