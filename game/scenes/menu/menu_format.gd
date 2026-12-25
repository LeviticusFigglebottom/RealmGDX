class_name MenuFormat
extends RefCounted
## Pure deterministic text, date, hash, and Chronicle event formatting utilities for Main Menu,
## New Game wizard, Watch Mode, and Spawn Picker.
## Delegates hashing to canonical `RealmRng` (zero forked RNG/hash helpers).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const TICKS_PER_DAY := 1440
const TICKS_PER_MONTH := 43200
const TICKS_PER_YEAR := 518400

const CLI_TAGS: Array[String] = [  # l10n: ok (the tags the Chronicle writes into its lines, never shown)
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
	"WAR": "new_game.war",
	"PEACE": "new_game.peace",
	"MUTINY": "new_game.mutiny",
	"RECOGNISE": "new_game.treaty",
	"FALL": "new_game.fall",
	"ANNEX": "new_game.annexed",
	"CAPTURE": "new_game.capture",
	"BATTLE": "new_game.battle",
	"CROWN": "new_game.crown",
	"CRISIS": "new_game.crisis",
	"PLOT": "new_game.plot",
	"GALLOWS": "new_game.gallows",
	"EXILE": "new_game.exile",
	"PLAGUE": "new_game.plague",
	"DROUGHT": "new_game.drought",
	"FAMINE": "new_game.famine",
	"DEATH": "new_game.death",
	"FALLEN": "new_game.fallen",
	"COURT": "new_game.court",
	"NUDGE": "new_game.nudge",
	"MARRIAGE": "new_game.marriage",
	"PACT": "new_game.pact",
	"BIRTH": "new_game.birth",
	"FIRE": "new_game.fire",
	"BUCKETS": "new_game.fire_watch",
	"FIREBREAK": "new_game.firebreak",
	"FIRE OUT": "new_game.fire_out",
	"BURNED": "new_game.burned",
	"REBUILT": "new_game.rebuilt",
	"CHARTER": "new_game.charter",
	"FEALTY": "new_game.fealty",
	"SACK": "new_game.sack",
	"RAID": "new_game.raid",
	"RISE": "new_game.rise",
	"GROWTH": "new_game.growth",
	"ORE": "new_game.ore",
	"PRICES": "new_game.prices",
	"DEED": "new_game.deed",
	"SITUATION": "new_game.situation",
	"CLEARED": "new_game.cleared",
	"THREAT": "new_game.threat",
	"CARAVAN": "new_game.caravan",
	"RECONCILE": "new_game.reconciled",
	"FEUD": "new_game.feud",
	"DEBT": "new_game.debt",
	"MISSING": "new_game.missing",
	"PLAYER": "new_game.traveller",
	"EVENT": "new_game.event",
}

const GOOD_LABELS := {
	"grain": "new_game.grain",
	"meat_fish": "new_game.meat_fish",
	"timber": "new_game.timber",
	"stone": "new_game.stone",
	"iron": "new_game.iron",
	"tools_weapons": "new_game.tools_arms",
	"cloth": "new_game.cloth",
	"luxury": "new_game.luxuries",
}

const TIER_LABELS: Array[String] = [
	"new_game.hamlet", "new_game.village", "new_game.market_town", "new_game.walled_city", "new_game.metropolis"
]

const FOUNDING_LABELS: Array[String] = [
	"new_game.river_ford", "new_game.crossroads", "new_game.iron_mine", "new_game.old_shrine", "new_game.harbour", "new_game.high_keep", "new_game.timber_camp"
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
	return ScreenWords.w(TIER_LABELS[clampi(tier, 0, TIER_LABELS.size() - 1)])


static func founding_label(reason_idx: int) -> String:
	if reason_idx >= 0 and reason_idx < FOUNDING_LABELS.size():
		return ScreenWords.w(FOUNDING_LABELS[reason_idx])
	return ScreenWords.w("new_game.old_crossing")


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
		return ScreenWords.w("new_game.year_0")
	var yr := tick / TICKS_PER_YEAR
	var rem := tick % TICKS_PER_YEAR
	var mo := rem / TICKS_PER_MONTH
	var day := (rem % TICKS_PER_MONTH) / TICKS_PER_DAY + 1
	var mname := ChronicleFormat.month_names()[clampi(mo, 0, 11)]
	return ScreenWords.w("new_game.day_of_year", {"day": int(day), "mname": mname, "yr": int(yr)})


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
		body = body.replace("missing_person", ScreenWords.w("new_game.missing_person")).replace("caravan_missing", ScreenWords.w("new_game.missing_caravan"))
		body = body.replace("plot_forming", ScreenWords.w("new_game.forming_plot")).replace("ambition_blocked", ScreenWords.w("new_game.blocked_ambition")).replace("lost_item", ScreenWords.w("new_game.lost_heirloom"))
	body = capitalize_first(body)
	var tag_label := ScreenWords.w(TAG_LABELS.get(tag, tag.capitalize())) if not tag.is_empty() else (ScreenWords.w("new_game.chronicle") if not body.is_empty() else "")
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
