extends RefCounted
## Journey continuity (vertical slice WS1): what a New Journey hands the valley beyond seed and preset.
##
##   opening_preset_for_background(bg) -> String        the wizard background's OPENING preset id (people/data/backgrounds.json)
##   resolve_opening_tie(chronicle, sid, person, bg)    the personal tie, drawn against the live Chronicle's residents
##   opening_start(now_tick, culture_id, near_days, start_hour)
##                                                      the start moment: `start_hour` (default 15:00), `near_days`
##                                                      before the next core holiday
##   start_hour_from_config(cfg)                         the journey's start hour from a session config (`start_hour`)
##
## Pure functions of the Chronicle state and the wizard's choices: no RNG, so two runs with the same journey agree,
## and every client derives the same tie and start (MULTIPLAYER_READY).
##
## Decisions (WS1, recorded in docs/visual-audit/slice-ws1/README.md):
##   - The tie kind follows the background family, not the free-text relation: history -> mentor (pilgrim),
##     market -> debt_owed (sellsword), kin -> kin (hedge_witch), calling -> rival (smuggler), adopted notable ->
##     heirloom (nobody). The partner is the wizard's named tie person when that person lives in the start
##     settlement, else a resident whose role the OPENING preset prefers, else the lowest-id resident notable.
##   - Start: 15:00 on the day `start.near_holiday_days` (default 2) before the start culture's next core holiday
##     (data/cultures/<culture>.json, `core: true`, season anchors). 0 days, or no core holiday, = the next 15:00.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _Opening = preload("res://people/opening.gd")

## A new journey arrives in the afternoon, with the stalls, the court and the yard's fence still open and the evening
## ahead (lead, 22 December, after QA audit 2: at 18:00 everything was shutting). The one number: WS4's living clock
## (LivingClock.DEFAULT_JOURNEY_START_HOUR), the New Journey wizard and the session read it from here; a session
## config's START_HOUR_KEY overrides it.
const START_HOUR := 15
const START_HOUR_KEY := "start_hour"
const TICKS_PER_DAY := 1440
const DAYS_PER_YEAR := 360
const DAYS_PER_SEASON := 90
const DEFAULT_NEAR_HOLIDAY_DAYS := 2
const NEAR_HOLIDAY_KNOB := "start.near_holiday_days"

const ELDER_AGE := 45

const FAMILY_TO_PRESET := {
	"history_forged": "pilgrim",
	"market_craft": "sellsword",
	"culture_kin": "hedge_witch",
	"local_calling": "smuggler",
	"adopt_notable": "nobody",
}

const _HOOKS := {
	"kin": "valley.journey_start.s_is_your_kin_they_have_not",
	"debt_owed": "valley.journey_start.you_owe_money_to_s_and_they",
	"debt_due": "valley.journey_start.there_is_money_owed_you_by_s",
	"rival": "valley.journey_start.you_and_s_have_crossed_before",
	"mentor": "valley.journey_start.s_taught_you_once_they_will",
	"heirloom": "valley.journey_start.s_has_your_grandfathers_compass",
	"liege": "valley.journey_start.s_expects_to_hear_from_you",
	"counsel": "valley.journey_start.s_keeps_your_counsel_and_has",
	"alms": "valley.journey_start.s_sees_that_you_eat_on_the",
}

## VISION P4(d): a journey that takes over someone who already lives here gets a tie that fits their life (their
## lord, or for a ruler the one who keeps their counsel), never a stranger's hook. Partner roles, in order of choice.
const TAKEOVER_COUNSEL_ROLES: Array[String] = ["heir", "official", "noble", "guard", "soldier"]


## The OPENING preset id for a wizard background (`archetype` from M6SpawnPicker), or the id itself when it already
## names an OPENING preset. "" when the background is empty.
static func opening_preset_for_background(bg: Dictionary) -> String:
	if bg.is_empty():
		return ""
	var fam := String(bg.get("archetype", "")).strip_edges()
	if FAMILY_TO_PRESET.has(fam):
		return String(FAMILY_TO_PRESET[fam])
	var bid := String(bg.get("id", bg.get("background", ""))).strip_edges()
	if bid != "" and not _Opening.preset(bid).is_empty():
		return bid
	return "nobody"


## Residents of `settlement_id` who are not `exclude_person`, sorted by id.
static func settlement_residents(chronicle: Object, settlement_id: int, exclude_person: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if chronicle == null or settlement_id == 0:
		return out
	for n_v: Variant in chronicle.call(&"get_notables", 0):
		if not (n_v is Dictionary):
			continue
		var n := n_v as Dictionary
		if int(n.get("residence", 0)) != settlement_id:
			continue
		var pid := int(n.get("id", 0))
		if pid == 0 or pid == exclude_person:
			continue
		out.append(n)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return out


## Who of `people` a stranger may have a past with: the grown townsfolk; the court only where nobody else is.
static func townsfolk(people: Array) -> Array:
	var grown := people.filter(func(p: Dictionary) -> bool: return String(p.get("role", "")) != "child" and int(p.get("age", 16)) >= 16)
	for court: Array in [["ruler", "heir", "noble"], ["ruler"]]:
		var out := grown.filter(func(p: Dictionary) -> bool: return not String(p.get("role", "")) in court)
		if not out.is_empty():
			return out
	return people


## Old enough to have known the player as a child, or to have taught them: the first of ELDER_AGE, else the oldest there is.
static func eldest(people: Array) -> Dictionary:
	var best := {}
	for p: Dictionary in people:
		if int(p.get("age", 0)) >= ELDER_AGE:
			return p
		if best.is_empty() or int(p.get("age", 0)) > int(best.get("age", 0)):
			best = p
	return best


static var planted_lord_here := false      # tests: as it was

## The personal tie for the player `person_id` who starts in `settlement_id` with wizard background `bg`.
## {preset, kind, partner_id, partner_name, partner_role, source, hook, background_id, background_title, character_name}
static func resolve_opening_tie(chronicle: Object, settlement_id: int, person_id: int, bg: Dictionary) -> Dictionary:
	var preset_id := opening_preset_for_background(bg)
	if preset_id == "":
		return {}
	var spec := _Opening.preset(preset_id)
	var tie_spec: Dictionary = spec.get("tie", {}) if spec.get("tie") is Dictionary else {}
	var kind := String(tie_spec.get("kind", "heirloom"))
	var residents := LostPeople.without(chronicle, settlement_residents(chronicle, settlement_id, person_id))
	var partner: Dictionary = {}
	var source := ""
	var want_name := ""
	var ties_v: Variant = bg.get("social_ties", [])
	if ties_v is Array and not (ties_v as Array).is_empty() and (ties_v as Array)[0] is Dictionary:
		want_name = String(((ties_v as Array)[0] as Dictionary).get("person_name", "")).strip_edges()
	var taken_over := int(bg.get("adopt_person", 0)) > 0 and String(bg.get("archetype", "")) == "adopt_notable"
	if taken_over:
		kind = "liege" if want_name != "" else "counsel"
		if want_name != "" and String(((ties_v as Array)[0] as Dictionary).get("relation", "")) == "alms":
			kind = "alms"                    # a beggar has no lord; somebody feeds him
		if kind == "counsel":
			tie_spec = {"partner": TAKEOVER_COUNSEL_ROLES}
			residents.assign(residents.filter(func(p: Dictionary) -> bool:      # an heir of nine keeps nobody's counsel
				return String(p.get("role", "")) != "child" and int(p.get("age", 16)) >= 16))
	# A stranger's kin or creditor is one of the townsfolk, who can come to them in the street (TownKin); a lord is a tie
	# only to those who already live under him.
	var old := {}
	if not taken_over:
		residents.assign(townsfolk(residents))
		old = eldest(residents) if kind in ["kin", "mentor"] else {}
	if want_name != "":
		for r: Dictionary in residents:
			if String(r.get("name", "")) == want_name and (old.is_empty() or int(r.get("age", 0)) >= mini(ELDER_AGE, int(old["age"]))):
				partner = r
				source = "wizard_tie"
				break
	# His lord lives in another town as often as not. The first who lives here is not his lord: two were told of (QA audit 15, 3).
	if partner.is_empty() and taken_over and want_name != "" and not planted_lord_here:
		partner = {"id": 0, "name": want_name, "role": "ruler" if kind == "liege" else "local"}
		source = "elsewhere"
		for n: Variant in LostPeople.without(chronicle, chronicle.call(&"get_notables", 0)) if chronicle != null else []:
			if n is Dictionary and String((n as Dictionary).get("name", "")) == want_name and int((n as Dictionary).get("id", 0)) != person_id:
				partner = n
				break
	if partner.is_empty() and not old.is_empty():
		partner = old
		source = "eldest"
	if partner.is_empty():
		for want_role: Variant in (tie_spec.get("partner", []) as Array):
			for r: Dictionary in residents:
				if String(r.get("role", "")).to_lower() == String(want_role).to_lower():
					partner = r
					source = "preset_role"
					break
			if not partner.is_empty():
				break
	if partner.is_empty() and not residents.is_empty():
		partner = residents[0]
		source = "first_resident"
	var pname := String(partner.get("name", ""))
	var prole := String(partner.get("role", "local")).replace("_", " ")
	var hook := ""
	if pname != "":
		hook = ScreenWords.put(ScreenWords.w(_HOOKS.get(kind, "valley.journey_start.s_knows_you")), [ScreenWords.w("valley.journey_start.the", {"pname": pname, "prole": prole})])
	return {
		"preset": preset_id,
		"kind": kind,
		"partner_id": int(partner.get("id", 0)),
		"partner_name": pname,
		"partner_role": prole,
		"source": source,
		"hook": hook,
		"background_id": String(bg.get("id", "")),
		"background_title": String(bg.get("title", "")),
		"character_name": String(bg.get("character_name", "")),
	}


## The tie of a past made in the creator: with the one of the walked town its words name (`own` in the theme's towns/kin.json), so
## that the creator, the opening card, the journal and the talk tell of one person and one sum. {} for a kind the theme has none for.
static func own_town_tie(preset_id: String, character_name: String) -> Dictionary:
	var kind := String((_Opening.preset(preset_id).get("tie", {}) as Dictionary).get("kind", ""))
	var v: Variant = ThemeData.load_json("towns/kin.json")
	var o: Dictionary = ((v as Dictionary).get("own", {}) as Dictionary).get(kind, {}) if v is Dictionary else {}
	if o.is_empty():
		return {}
	return {"preset": preset_id, "kind": kind, "partner_id": 0, "partner_key": String(o["key"]), "partner_name": String(o["name"]),
		"partner_role": String(o["role"]), "source": "own_town", "sum_cp": int(o.get("sum", 0)),
		"hook": ScreenWords.w("quest.past.hook." + kind), "background_id": preset_id, "background_title": "", "character_name": character_name}


static func _anchor_day_of_year(anchor: Dictionary) -> int:
	# Same rule as CalendarSeasonHud._anchor_to_day_of_year, so the HUD's countdown agrees with the start date.
	if anchor.has("year_frac"):
		var yf := clampf(float(anchor["year_frac"]), 0.0, 0.9999)
		return clampi(int(round(yf * float(DAYS_PER_YEAR))) + 1, 1, DAYS_PER_YEAR)
	var sidx := 0
	match String(anchor.get("season", "spring")).strip_edges().to_lower():
		"summer": sidx = 1
		"autumn", "fall": sidx = 2
		"winter": sidx = 3
	var at_f := clampf(float(anchor.get("at", 0.5)), 0.0, 0.9999)
	return clampi(sidx * DAYS_PER_SEASON + int(round(at_f * float(DAYS_PER_SEASON))) + 1, 1, DAYS_PER_YEAR)


## Core, season-anchored holidays of `culture_id`: [{id, name, day_of_year (1-based)}], sorted by day.
static func core_holidays(culture_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cid := culture_id.strip_edges().to_lower()
	if cid == "":
		cid = "hearthfolk"
	var raw: Variant = DataRoot.load_json("cultures/%s.json" % cid)
	if not (raw is Dictionary) and cid != "hearthfolk":
		raw = DataRoot.load_json("cultures/hearthfolk.json")
	if not (raw is Dictionary) or not ((raw as Dictionary).get("holidays") is Array):
		return out
	var theme_raw: Variant = ThemeData.load_json("cultures/%s.json" % cid)
	var theme_hols: Dictionary = {}
	if theme_raw is Dictionary and (theme_raw as Dictionary).get("holidays") is Dictionary:
		theme_hols = (theme_raw as Dictionary)["holidays"]
	for h_v: Variant in ((raw as Dictionary)["holidays"] as Array):
		if not (h_v is Dictionary):
			continue
		var h := h_v as Dictionary
		var anchor: Dictionary = h.get("anchor", {}) if h.get("anchor") is Dictionary else {}
		if not bool(h.get("core", false)) or String(anchor.get("type", "")) != "season":
			continue
		var hid := String(h.get("id", ""))
		var t_entry: Dictionary = theme_hols.get(hid, {}) if theme_hols.get(hid) is Dictionary else {}
		out.append({"id": hid, "name": String(t_entry.get("name", hid.capitalize())), "day_of_year": _anchor_day_of_year(anchor)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["day_of_year"]) < int(b["day_of_year"]) or (int(a["day_of_year"]) == int(b["day_of_year"]) and String(a["id"]) < String(b["id"])))
	return out


## The start hour a session config asks for (`start_hour`, 0.0-23.99), else START_HOUR.
static func start_hour_from_config(cfg: Dictionary) -> float:
	var v: Variant = cfg.get(START_HOUR_KEY, null)
	if v is float or v is int:
		return clampf(float(v), 0.0, 23.99)
	return float(START_HOUR)


## What the loading card says of the road's end, by the hour the journey opens at (QA LOOK_1: it spoke of dusk and lit lamps,
## and the curtain rose on a sunny afternoon). The bounds are the light's own: AtmosphereRig.night_factor_for_hour.
static func opening_line(at_hour: float) -> String:
	var hour := DayLight.sun_hour(at_hour)
	if hour < 4.5 or hour >= 20.5:
		return ScreenWords.w("valley.journey_start.the_road_ends_in_the_dark")
	if hour < 6.5:
		return ScreenWords.w("valley.journey_start.the_road_ends_at_first_light")
	if hour < 11.5:
		return ScreenWords.w("valley.journey_start.the_road_ends_in_the_morning")
	if hour < 14.0:
		return ScreenWords.w("valley.journey_start.the_road_ends_at_midday")
	if hour < 18.5:
		return ScreenWords.w("valley.journey_start.the_road_ends_in_the_afternoon")
	return ScreenWords.w("valley.journey_start.the_road_ends_at_dusk")


## The OPENING start moment at or after `now_tick`: `start_hour` (default START_HOUR) on the day `near_days` before the
## next core holiday of `culture_id`. {tick, day, hour, holiday_id, holiday_name, days_before}
static func opening_start(now_tick: int, culture_id: String, near_days: int = DEFAULT_NEAR_HOLIDAY_DAYS,
		start_hour: float = float(START_HOUR)) -> Dictionary:
	var dusk_min := clampi(int(round(clampf(start_hour, 0.0, 23.99) * 60.0)), 0, TICKS_PER_DAY - 1)
	var today := floori(float(now_tick) / float(TICKS_PER_DAY))
	var best_day := -1
	var best_hol: Dictionary = {}
	var nd := clampi(near_days, 0, 10)
	if nd > 0:
		var year_start := today - posmod(today, DAYS_PER_YEAR)
		for h: Dictionary in core_holidays(culture_id):
			var cand := year_start + int(h["day_of_year"]) - 1 - nd
			while cand * TICKS_PER_DAY + dusk_min < now_tick:
				cand += DAYS_PER_YEAR
			if best_day < 0 or cand < best_day:
				best_day = cand
				best_hol = h
	if best_day < 0:
		best_day = today if today * TICKS_PER_DAY + dusk_min >= now_tick else today + 1
		nd = 0
	return {
		"tick": best_day * TICKS_PER_DAY + dusk_min,
		"day": best_day,
		"hour": float(dusk_min) / 60.0,
		"holiday_id": String(best_hol.get("id", "")),
		"holiday_name": String(best_hol.get("name", "")),
		"days_before": nd if not best_hol.is_empty() else 0,
	}
