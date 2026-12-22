class_name MenuFormat
extends RefCounted
## Pure deterministic text, date, hash, and Chronicle event formatting utilities for Main Menu,
## New Game wizard, Watch Mode, and Spawn Picker.
## Delegates hashing to canonical `RealmRng` (zero forked RNG/hash helpers).

const TICKS_PER_DAY := 1440
const TICKS_PER_MONTH := 43200
const TICKS_PER_YEAR := 518400

const MONTH_NAMES: Array[String] = [
	"Firstthaw", "Seedmoon", "Blossom", "Highsun", "Haytide", "Reapmoon",
	"Ciderfall", "Leafshed", "Frostcome", "Darkmoon", "Midwinter", "Snowend"
]

const CLI_TAGS: Array[String] = [
	"FIRE OUT",
	"SITUATION", "RECOGNISE", "FIREBREAK", "RECONCILE",
	"MARRIAGE",
	"CAPTURE", "GALLOWS", "DROUGHT", "BUCKETS", "REBUILT", "CHARTER", "CLEARED", "CARAVAN", "MISSING",
	"MUTINY", "CRISIS", "PLAGUE", "FAMINE", "FALLEN", "BURNED", "FEALTY", "GROWTH", "PRICES", "THREAT", "PLAYER", "BATTLE",
	"PEACE", "ANNEX", "CROWN", "EXILE", "DEATH", "COURT", "NUDGE", "BIRTH", "EVENT",
	"FALL", "PLOT", "PACT", "FIRE", "SACK", "RAID", "RISE", "DEED", "FEUD", "DEBT",
	"WAR", "ORE",
]

const TAG_LABELS := {
	"WAR": "War",
	"PEACE": "Peace",
	"MUTINY": "Mutiny",
	"RECOGNISE": "Treaty",
	"FALL": "Fall",
	"ANNEX": "Annexed",
	"CAPTURE": "Capture",
	"BATTLE": "Battle",
	"CROWN": "Crown",
	"CRISIS": "Crisis",
	"PLOT": "Plot",
	"GALLOWS": "Gallows",
	"EXILE": "Exile",
	"PLAGUE": "Plague",
	"DROUGHT": "Drought",
	"FAMINE": "Famine",
	"DEATH": "Death",
	"FALLEN": "Fallen",
	"COURT": "Court",
	"NUDGE": "Nudge",
	"MARRIAGE": "Marriage",
	"PACT": "Pact",
	"BIRTH": "Birth",
	"FIRE": "Fire",
	"BUCKETS": "Fire Watch",
	"FIREBREAK": "Firebreak",
	"FIRE OUT": "Fire Out",
	"BURNED": "Burned",
	"REBUILT": "Rebuilt",
	"CHARTER": "Charter",
	"FEALTY": "Fealty",
	"SACK": "Sack",
	"RAID": "Raid",
	"RISE": "Rise",
	"GROWTH": "Growth",
	"ORE": "Ore",
	"PRICES": "Prices",
	"DEED": "Deed",
	"SITUATION": "Situation",
	"CLEARED": "Cleared",
	"THREAT": "Threat",
	"CARAVAN": "Caravan",
	"RECONCILE": "Reconciled",
	"FEUD": "Feud",
	"DEBT": "Debt",
	"MISSING": "Missing",
	"PLAYER": "Traveller",
	"EVENT": "Event",
}

const GOOD_LABELS := {
	"grain": "Grain",
	"meat_fish": "Meat & Fish",
	"timber": "Timber",
	"stone": "Stone",
	"iron": "Iron",
	"tools_weapons": "Tools & Arms",
	"cloth": "Cloth",
	"luxury": "Luxuries",
}

const TIER_LABELS: Array[String] = [
	"Hamlet", "Village", "Market Town", "Walled City", "Metropolis"
]

const FOUNDING_LABELS: Array[String] = [
	"River Ford", "Crossroads", "Iron Mine", "Old Shrine", "Harbour", "High Keep", "Timber Camp"
]


## Pure deterministic non-negative index in [0, bound - 1] via canonical RealmRng.hash_string.
static func pick_index(seed_key: String, bound: int) -> int:
	if bound <= 0:
		return 0
	var h: int = RealmRng.hash_string(seed_key)
	var u: int = h & 0x7FFFFFFFFFFFFFFF
	return int(u % bound)


## Deterministic 16-char lowercase hex digest via canonical RealmRng.
static func hex_digest(text: String) -> String:
	return RealmRng.to_hex64(RealmRng.hash_string(text))


## Deterministic SHA-256 hex digest of raw bytes (for map snapshot fingerprinting).
static func sha256_bytes(bytes: PackedByteArray) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(bytes)
	return hc.finish().hex_encode()


static func tier_label(tier: int) -> String:
	return TIER_LABELS[clampi(tier, 0, TIER_LABELS.size() - 1)]


static func founding_label(reason_idx: int) -> String:
	if reason_idx >= 0 and reason_idx < FOUNDING_LABELS.size():
		return FOUNDING_LABELS[reason_idx]
	return "Old Crossing"


static func format_date_short(raw_date: String, tick: int = -1) -> String:
	if tick >= 0:
		var yr := tick / TICKS_PER_YEAR
		var rem := tick % TICKS_PER_YEAR
		var mo := rem / TICKS_PER_MONTH + 1
		var day := (rem % TICKS_PER_MONTH) / TICKS_PER_DAY + 1
		return "Y%d M%02d D%02d" % [yr, mo, day]
	var s := collapse_spaces(raw_date)
	if s.is_empty():
		return ""
	var re := RegEx.new()
	re.compile("^[Yy]\\s*(\\d+)\\s+[Mm](\\d+)$")
	var m := re.search(s)
	if m != null:
		return "Y%d M%02d" % [m.get_string(1).to_int(), m.get_string(2).to_int()]
	return s


static func format_calendar_tick(tick: int) -> String:
	if tick < 0:
		return "Year 0"
	var yr := tick / TICKS_PER_YEAR
	var rem := tick % TICKS_PER_YEAR
	var mo := rem / TICKS_PER_MONTH
	var day := (rem % TICKS_PER_MONTH) / TICKS_PER_DAY + 1
	var mname := MONTH_NAMES[clampi(mo, 0, MONTH_NAMES.size() - 1)]
	return "Day %d of %s, Year %d" % [day, mname, yr]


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


static func parse_event_line(raw: String, fallback_tick: int = -1) -> Dictionary:
	var s := raw.strip_edges()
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
	if tag == "":      # a tag of the core with no label here ("ARMY      the Empire ..."): never a word to read
		body = RegEx.create_from_string("^[A-Z]{3,}(?: [A-Z]{3,})? {2,}(?=\\S)").sub(body, "")

	body = collapse_spaces(body)
	if tag == "SITUATION":
		body = body.replace("missing_person", "missing person").replace("caravan_missing", "missing caravan")
		body = body.replace("plot_forming", "forming plot").replace("ambition_blocked", "blocked ambition").replace("lost_item", "lost heirloom")
	body = capitalize_first(body)
	var tag_label := String(TAG_LABELS.get(tag, tag.capitalize())) if not tag.is_empty() else ("Chronicle" if not body.is_empty() else "")
	var display := body
	if not tag_label.is_empty() and tag != "SITUATION":
		display = ("[%s] %s" % [tag_label, body]) if not body.is_empty() else ("[%s]" % tag_label)
	if not date_str.is_empty():
		display = ("%s — %s" % [date_str, display]) if not display.is_empty() else date_str
	return {
		"date": date_str,
		"tag": tag,
		"tag_label": tag_label,
		"body": body,
		"display": display,
	}


static func format_why_line(raw: String) -> String:
	return String(parse_event_line(raw)["display"])


static func event_category(tag: String) -> String:
	match tag:
		"WAR", "BATTLE", "CAPTURE", "SACK", "RAID", "FALL", "ANNEX", "FALLEN":
			return "war_battle"
		"MUTINY", "PLOT", "CRISIS", "GALLOWS", "EXILE":
			return "mutiny_plot"
		"FIRE", "BURNED", "FIREBREAK", "BUCKETS", "FIRE OUT", "REBUILT":
			return "fire_disaster"
		"FAMINE", "PLAGUE", "DROUGHT":
			return "famine_plague"
		"PEACE", "PACT", "MARRIAGE", "RECOGNISE", "FEALTY", "RECONCILE":
			return "diplomacy_peace"
		"CROWN", "DEATH", "COURT", "BIRTH", "RISE":
			return "succession_crown"
		"CARAVAN", "PRICES", "GROWTH", "CHARTER", "ORE", "DEBT":
			return "trade_growth"
		_:
			return "other"


## Returns any unresolved template tokens (`{x}`, `#x#`, `$x`) found in text.
static func find_unresolved_tokens(text: String) -> Array[String]:
	var found: Array[String] = []
	var patterns := [
		r"\{[A-Za-z0-9_.\-]+\}",
		r"#[A-Za-z0-9_.\-]+#",
		r"\$[A-Za-z_][A-Za-z0-9_.\-]*",
	]
	for pat: String in patterns:
		var re := RegEx.new()
		re.compile(pat)
		for m: RegExMatch in re.search_all(text):
			found.append(m.get_string(0))
	return found
