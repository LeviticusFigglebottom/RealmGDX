class_name ChronicleFormat
extends RefCounted
## Pure deterministic text, date, calendar, number, and Chronicle CLI-event formatting utilities.
## Unifies M4 ChronicleFormat and M5 M5TextFormat without losing any API.
## Normalizes Chronicle C++ `theme::date()` / `theme::describe()` output for proportional-font UI
## without altering authoritative Chronicle data.
## ZERO RNG; ZERO player singletons; ZERO var_to_bytes.

const _ThemeData = preload("res://themes/theme_data.gd")

## The walked town goes by one name (ValleyMap.HOME_NAME) whatever this world's Chronicle calls it. When the Chronicle
## also has a town of that very name, the other one is told as the far one, so "a caravan of Belorgard bound for
## Belorgard" never happens: [the shared name, what the other is called], set by ValleyMap; empty when there is no twin.
static var twin_town: PackedStringArray = []


## Generated towns that bear the name of a hand-written place (ValleyNames.place_apart): {name: what it is told as}. From the country
## number 5 on; empty before, for those journeys have told them by that name all along.
static var far_towns: Dictionary = {}


## The upland town, told by the name its village goes by (ValleyMap.UPLAND_NAME): [the Chronicle's name, ours], or empty.
static var upland_town: PackedStringArray = []


## Raw Chronicle text (never the game's own sentences) with the far twin of the home town told apart, and Halungard by its name.
static func tell_twin(raw_in: String) -> String:
	var raw := raw_in
	if upland_town.size() == 2 and upland_town[0] != upland_town[1] and raw.contains(upland_town[0]):
		raw = raw.replace(upland_town[0], upland_town[1])
	for far: String in far_towns:
		if raw.contains(far) and not raw.contains(String(far_towns[far])):
			raw = raw.replace(far, String(far_towns[far]))
	if twin_town.size() < 2 or not raw.contains(twin_town[0]) or raw.contains(twin_town[1]):
		return raw
	return raw.replace(twin_town[0], twin_town[1])


const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const TICKS_PER_MONTH := 43200
const TICKS_PER_YEAR := 518400

## The month names are theme data: chronicle/calendar.json "months" (twelve), read through ThemeData by
## month_names() (docs/prod/theme/AUDIT.md finding 24). The compiled chronicle writes months as numbers.
const CALENDAR_REL := "chronicle/calendar.json"


## The active theme's twelve month names (a fresh copy); "Month 1".."Month 12" when the theme ships none.
static func month_names() -> Array[String]:
	var out: Array[String] = []
	var v: Variant = _ThemeData.table(CALENDAR_REL).get("months", [])
	if v is Array and (v as Array).size() == 12:
		for m: Variant in v:
			out.append(String(m))
		return out
	for i in 12:
		out.append("Month %d" % (i + 1))
	return out

const CLI_TAGS: Array[String] = [
	"FIRE OUT",
	"SITUATION", "RECOGNISE", "FIREBREAK", "RECONCILE",
	"MARRIAGE",
	"CAPTURE", "GALLOWS", "DROUGHT", "BUCKETS", "REBUILT", "CHARTER", "CLEARED", "CARAVAN", "MISSING",  # theme-lint: ok (compiled chronicle tokens)
	"MUTINY", "CRISIS", "DECREE", "REPEAL", "PLAGUE", "FAMINE", "FALLEN", "BURNED", "FEALTY", "GROWTH", "PRICES", "THREAT", "PLAYER", "BATTLE",  # theme-lint: ok (compiled chronicle tokens, not shown; labels are theme data)
	"PEACE", "ANNEX", "CROWN", "EXILE", "DEATH", "COURT", "NUDGE", "BIRTH", "EVENT",  # theme-lint: ok (compiled chronicle tokens)
	"FALL", "PLOT", "PACT", "FIRE", "SACK", "RAID", "RISE", "DEED", "FEUD", "DEBT",
	"WAR", "ORE",
	"SETTLERS", "HEARTH", "HELP",   # a player's place (SIM_CONTRACT 20.19)
]

## Player-facing tag labels ("CROWN" -> "Crown") are theme data: data/themes/<theme>/chronicle/tags.json, read
## through ThemeData (tag_labels()).
const TAG_LABELS_REL := "chronicle/tags.json"
## Used only when no theme ships the table (a test's bare data root): the theme-neutral labels that differ
## from the capitalised tag. Every other tag shows capitalised.
const NEUTRAL_TAG_LABELS := {
	"RECOGNISE": "Treaty", "ANNEX": "Annexed", "BUCKETS": "Fire Watch", "RECONCILE": "Reconciled", "REPEAL": "Decree Lapsed", "PLAYER": "Traveller",
}


## The active theme's tag -> label table (shared; do not change it).
static func tag_labels() -> Dictionary:
	var v: Variant = _ThemeData.table(TAG_LABELS_REL).get("labels", {})
	return v if v is Dictionary and not (v as Dictionary).is_empty() else NEUTRAL_TAG_LABELS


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
	var months := month_names()
	var mname := months[clampi(mo, 0, months.size() - 1)]
	return "%s of %s, Year %d" % [ordinal(day), mname, yr]


## Formats a tick for standalone date labels, e.g. `"Day 12 of Snowend, Year 1"`.
static func format_calendar_tick(tick: int) -> String:
	if tick < 0:
		return "unknown day"
	var yr := tick / TICKS_PER_YEAR
	var rem := tick % TICKS_PER_YEAR
	var mo := rem / TICKS_PER_MONTH
	var day := (rem % TICKS_PER_MONTH) / TICKS_PER_DAY + 1
	var months := month_names()
	var mname := months[clampi(mo, 0, months.size() - 1)]
	return "Day %d of %s, Year %d" % [day, mname, yr]


## Formats a tick into compact short date `"Y2 M01 D07"` (negative clamps to `"Y0 M01 D01"`).
static func format_tick_short(tick: int) -> String:
	if tick < 0:
		return "Y0 M01 D01"
	var yr := tick / TICKS_PER_YEAR
	var rem := tick % TICKS_PER_YEAR
	var mo := rem / TICKS_PER_MONTH + 1
	var day := (rem % TICKS_PER_MONTH) / TICKS_PER_DAY + 1
	return "Y%d M%02d D%02d" % [yr, mo, day]


## Formats compact UI dates without CLI padding spaces:
##   - `format_date_short(tick: int)` -> `"Y2 M01 D07"` (M5TextFormat API)
##   - `format_date_short(raw_date: String, tick: int = -1)` -> `"Y2 M01 D07"` or `"Y8 M01"` (M4 API)
static func format_date_short(raw_or_tick: Variant, tick: int = -1) -> String:
	if raw_or_tick is int and not (raw_or_tick is bool):
		return format_tick_short(int(raw_or_tick))
	if tick >= 0:
		return format_tick_short(tick)
	var s := collapse_spaces(String(raw_or_tick))
	if s.is_empty():
		return ""
	var re := RegEx.new()
	re.compile("^[Yy]\\s*(\\d+)\\s+[Mm](\\d+)$")
	var m := re.search(s)
	if m != null:
		return "Y%d M%02d" % [m.get_string(1).to_int(), m.get_string(2).to_int()]
	return s


## A span of game minutes as players read it: "under an hour", "5 hours", "1 day", "2 days 4 hours".
static func span_text(ticks: int) -> String:
	var t := absi(ticks)
	@warning_ignore("integer_division")
	var days := t / TICKS_PER_DAY
	@warning_ignore("integer_division")
	var hours := (t % TICKS_PER_DAY) / TICKS_PER_HOUR
	if days == 0 and hours == 0:
		return "under an hour"
	var parts: PackedStringArray = []
	if days > 0:
		parts.append("%d day%s" % [days, "" if days == 1 else "s"])
	if hours > 0:
		parts.append("%d hour%s" % [hours, "" if hours == 1 else "s"])
	return " ".join(parts)


## The tick a caravan Party is due: the Chronicle lands caravans in its daily pass (chronicle.cpp World.Daily,
## run_caravan_pass; sys_economy.cpp intent_caravan `tick >= arrive`), so at the first midnight at or after `arrive`.
static func caravan_due_tick(arrive: int) -> int:
	if arrive <= 0:
		return 0
	@warning_ignore("integer_division")
	return ((arrive + TICKS_PER_DAY - 1) / TICKS_PER_DAY) * TICKS_PER_DAY


## A caravan Party's arrival against the Chronicle clock (party fields `arrive`, `status`): ETA = due - now, with
## due = caravan_due_tick(arrive). {moving, due_tick, eta_ticks, overdue, text}; an idle (resting) caravan is not
## moving and has no ETA. "overdue" = still on the road after the midnight it was due.
static func caravan_eta(arrive: int, now_tick: int, status: String) -> Dictionary:
	if not (status in ["trade", "return"]) or arrive <= 0:
		return {"moving": false, "due_tick": 0, "eta_ticks": 0, "overdue": false, "text": ""}
	var due := caravan_due_tick(arrive)
	var d := due - now_tick
	if d >= 0:
		return {"moving": true, "due_tick": due, "eta_ticks": d, "overdue": false, "text": "due in %s" % span_text(d)}
	return {"moving": true, "due_tick": due, "eta_ticks": d, "overdue": true, "text": "overdue by %s" % span_text(-d)}


static func collapse_spaces(s: String) -> String:
	var out := s.strip_edges()
	while out.find("  ") != -1:
		out = out.replace("  ", " ")
	return out


static func capitalize_first(s: String) -> String:
	var t := s.strip_edges()
	if t.is_empty():
		return ""
	return t.substr(0, 1).to_upper() + t.substr(1)


## Capitalizes the start of a string and any lowercase ASCII letter beginning a new sentence.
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


## Parses a raw Chronicle event or `why()` string (`"y  8 m01  CLEARED   the threat to Belorgard is ended"`)
## into `{date, tag, tag_label, body, display}`.
static func parse_event_line(raw: String, fallback_tick: int = -1) -> Dictionary:
	var s := tell_twin(raw.strip_edges())
	var date_str := ""
	var re_dt := RegEx.new()
	re_dt.compile("^[Yy]\\s*(\\d+)\\s+[Mm](\\d+)(?:\\s+[Dd](\\d+))?(?:\\s*—\\s*|\\s+)(.*)$")
	var dm := re_dt.search(s)
	if dm != null:
		var d_day := dm.get_string(3)
		if not d_day.is_empty():
			date_str = "Y%d M%02d D%02d" % [dm.get_string(1).to_int(), dm.get_string(2).to_int(), d_day.to_int()]
		else:
			date_str = "Y%d M%02d" % [dm.get_string(1).to_int(), dm.get_string(2).to_int()]
		s = dm.get_string(4).strip_edges()
	elif fallback_tick >= 0:
		date_str = format_date_short("", fallback_tick)

	var tag := ""
	var body := s
	for t: String in CLI_TAGS:
		if s.begins_with(t + " "):
			tag = t
			body = s.substr(t.length()).strip_edges()
			break
	if tag == "":      # the core writes a tag this build has no label for ("ARMY      the Empire ..."): never a word to read
		body = RegEx.create_from_string("^[A-Z]{3,}(?: [A-Z]{3,})? {2,}(?=\\S)").sub(body, "")

	body = collapse_spaces(body)
	if tag == "SITUATION":
		body = _humanize_situation_event_body(body)
	body = capitalize_first(body)
	var tag_label := String(tag_labels().get(tag, tag.capitalize())) if not tag.is_empty() else ""
	var display := body
	if not tag_label.is_empty() and tag != "SITUATION":
		display = "[%s] %s" % [tag_label, body]
	if not date_str.is_empty():
		display = "%s — %s" % [date_str, display]
	return {
		"date": date_str,
		"tag": tag,
		"tag_label": tag_label,
		"body": body,
		"display": display,
	}


static func format_why_line(raw: String) -> String:
	return String(parse_event_line(raw)["display"])


## A why() line as a chronicler would set it down: "Y1 M06 — The threat to Draidor is ended" (no "[Cleared]" state
## tag, situation states told in words). For the player-facing Chronicle pages; `format_why_line` keeps the tags.
static func format_why_prose(raw: String) -> String:
	var p := parse_event_line(raw)
	var line := prose(String(p["tag"]), String(p["body"]))
	return ("%s — %s" % [String(p["date"]), line]) if String(p["date"]) != "" else line


## A raw Chronicle line as someone would say it: a whole sentence, no date, no tag, no state words
## ("SITUATION threat opens in Pellaemund" -> "A threat troubles Pellaemund.").
static func told(raw: String) -> String:
	var p := parse_event_line(raw)
	var line := prose(String(p["tag"]), String(p["body"]))
	return line if line == "" or line.right(1) in [".", "!", "?", "\""] else line + "."


## EventKinds that the Chronicle core writes as "kind 24" (chronicle/src/core_tokens.h), told in words. The words
## are theme data: chronicle/tags.json "unworded_events" (keyed by the kind number as text) and "unworded_fallback"
## (any other kind), read through ThemeData. The fallback below is used only when no theme ships them.
const UNWORDED_NEUTRAL := "an unnamed event"


static func unworded_event(kind: int) -> String:
	var t := _ThemeData.table(TAG_LABELS_REL)
	var ev: Variant = t.get("unworded_events", {})
	if ev is Dictionary and (ev as Dictionary).has(str(kind)):
		return String((ev as Dictionary)[str(kind)])
	return String(t.get("unworded_fallback", UNWORDED_NEUTRAL))


## The Chronicle's state words told as prose. Situation states ("threat opens in Draidor", "feud moot in Draidor")
## become sentences; counters in brackets ("(strike 1)") go; the body is never prefixed with its tag.
static func prose(tag: String, body: String) -> String:
	var b := collapse_spaces(body.strip_edges())
	var re_strike := RegEx.new()
	re_strike.compile("\\s*\\((?:strike|step|stage|round)\\s*\\d+\\)\\s*$")
	b = re_strike.sub(b, "")
	if tag == "":                      # a core token this build has no label for ("DELAY a caravan of ...") is not a word
		b = RegEx.create_from_string("^[A-Z]{3,}(?: [A-Z]{3,})* (?=[a-z])").sub(b, "")
	b = homeward(b)
	var re_kind := RegEx.create_from_string("(?i)^kind (\\d+)$")     # the core has no sentence for this event yet
	var km := re_kind.search(b)
	if km != null:
		b = unworded_event(int(km.get_string(1)))
	var re_sit := RegEx.new()
	re_sit.compile("(?i)^(.+?)\\s+(opens|moot|resolved|expired|failed)\\s+in\\s+(.+)$")
	var m := re_sit.search(b)
	if m != null and (tag == "SITUATION" or tag == ""):
		var kind := _humanize_situation_event_body(m.get_string(1).strip_edges()).to_lower()
		var place := m.get_string(3).strip_edges()
		var art := "an" if kind.substr(0, 1) in ["a", "e", "i", "o", "u"] else "a"
		match m.get_string(2).to_lower():
			"opens":
				b = "%s %s troubles %s" % [art, kind, place]
			"moot":
				b = "the %s in %s comes to nothing" % [kind, place]
			"resolved":
				b = "the %s in %s is %s" % [kind, place, "found" if kind.begins_with("missing") else "laid to rest"]
			"failed":
				b = "the %s in %s ends badly" % [kind, place]
			"expired":
				b = "the %s in %s is left to fade" % [kind, place]
	elif tag == "FEUD" and b.to_lower().ends_with(" escalates"):
		b = b.substr(0, b.length() - " escalates".length()) + " grows more bitter"
	return capitalize_first(b)


## A caravan on its homeward leg is filed as "of X bound for X", held up "near X".
static func homeward(line: String) -> String:
	var b := RegEx.create_from_string("(?i)\\bcaravan of (.+?) bound for \\1(?= is\\b| was\\b|$|[,.:])").sub(line, "caravan on its way home to $1")
	return RegEx.create_from_string("home to (.+?) (is|was) held up near \\1\\b").sub(b, "home to $1 $2 held up within sight of it")


static func _humanize_situation_event_body(body: String) -> String:
	var out := body
	out = out.replace("missing_person", "missing person")
	out = out.replace("caravan_missing", "missing caravan")
	out = out.replace("plot_forming", "forming plot")
	out = out.replace("ambition_blocked", "blocked ambition")
	out = out.replace("lost_item", "lost heirloom")
	return out
