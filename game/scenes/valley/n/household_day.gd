class_name HouseholdDay
extends RefCounted
## Lane N: the household's rules without a scene (ValleyHousehold has the scene): how a child grows, where it is at which hour, who comes to a
## wedding, when husband or wife falls ill and what comes of it. Pure: data (data/ai/valley_household.json), the world's seed, days.

const ValleyNames := preload("res://people/valley_names.gd")
const DOC := "valley_household"


static func doc() -> Dictionary:
	return AiData.load_doc(DOC)


static func sec(key: String) -> Dictionary:
	return doc()[key]


static func num(group: String, key: String) -> float:
	return float(sec(group)[key])


static func fill(text: String, args: Dictionary) -> String:
	return text.format(args)


static func word(key: String, args := {}) -> String:
	return fill(String(sec("words")[key]), args)


static func first(name: String) -> String:
	return ValleyNames.first_of(name)


static func draw(seed: int, who: String, d: int, n: int, lo: int, hi: int) -> int:
	return RealmRng.draw_int_range(seed, AiData.key_id("household:" + who), RealmRng.STREAM_PPL_SCHEDULE, d, n, lo, hi)


static func listed(names: Array) -> String:
	if names.size() < 2:
		return String(names[0]) if names.size() == 1 else ""
	return ", ".join(PackedStringArray(names.slice(0, -1))) + " and " + String(names[-1])


static func part_of_day(h: int) -> String:
	return "morning" if h >= 4 and h < 9 else "work" if h >= 9 and h < 17 else "supper" if h >= 17 and h < 20 else "evening"


# ------------------------------------------------------------------ a child

static func grown_after() -> int:
	return int(ValleyFamily.sec("children").get("grown_after_days", 20))


static func stage(days: int) -> String:
	if days >= grown_after():
		return "grown"
	for s: String in ["youth", "child", "small"]:
		if days >= int(num("stages", s)):
			return s
	return "cradle"


static func band(st: String) -> String:
	return "adult" if st == "grown" else "youth" if st == "youth" else "child"


## The day of a child in Belorgard, as an override of the table's: [from, to, zone, activity]. What a youth turns a hand to goes by their nature.
static func town_hours(st: String, traits: Dictionary) -> Array:
	match st:
		"small":
			return [["08:00", "12:00", "homes", "home_doors"], ["12:00", "14:00", "homes", "at_home"], ["14:00", "18:00", "homes", "home_doors"], ["18:00", "20:00", "homes", "at_home"], ["20:00", "08:00", "homes", "asleep"]]
		"child":
			return [["07:00", "08:30", "homes", "home_doors"], ["08:30", "12:00", "well", "children_playing"], ["12:00", "13:00", "homes", "at_home"], ["13:00", "17:00", "well", "children_playing"],
				["17:00", "18:00", "homes", "home_doors"], ["18:00", "20:30", "homes", "at_home"], ["20:30", "07:00", "homes", "asleep"]]
	var bold := int(traits.get("bold", 0))
	var kind := int(traits.get("kind", 0))
	var hand := ["yard", "drilling"] if bold > maxi(kind, 15) else ["shrine", "tending_shrine"] if kind > 15 else ["granary", "loading_cart"]
	var out := [["07:30", "12:00", hand[0], hand[1]], ["12:00", "13:00", "homes", "at_home"], ["13:00", "17:00", "market", "browsing"], ["17:00", "18:00", "homes", "home_doors"],
		["18:00", "20:00", "homes", "at_home"], ["20:00", "22:00", "homes", "home_doors"], ["22:00", "07:30", "homes", "asleep"]]
	if st == "grown":
		out[5] = ["20:00", "22:00", "inn_tables", "seated_drinking"]
	return out


## A row for ResidentScheduleTable.add_rows. `line`: the key the face takes after.
static func town_row(key: String, name: String, sex: String, st: String, lot: String, line: String, traits: Dictionary) -> Dictionary:
	return {"key": key, "name": name, "speaker": name, "role": "child", "pious": 0, "shift_parity": 0, "work_zone": "well", "home": lot,
		"overrides": town_hours(st, traits).map(func(h: Array) -> Dictionary: return {"from": h[0], "to": h[1], "zone": h[2], "activity": h[3]}),
		"look": {"role": "commoner", "sex": sex, "age_band": band(st), "wealth": "common", "lineage": line}}


## The same in a village, for SettlementCrowd.bid: [[from, until, kind, id], ...]; the later row of an hour holds.
static func country_hours(st: String, home: String, work: String, pieces: Array, fields: int) -> Array:
	var out: Array = [[0, 24, "home", home]]
	match st:
		"small":
			out.append_array([[8, 12, "step", home], [14, 18, "step", home]])
		"child":
			out.append_array([[8, 12, "centre", String(pieces[0]) if not pieces.is_empty() else ""], [13, 17, "centre", String(pieces[-1]) if not pieces.is_empty() else ""], [17, 18, "step", home]])
		_:
			if fields > 0:
				out.append([7, 12, "field", "0"])
			out.append([13, 17, "work", work] if work != "" else [13, 17, "centre", String(pieces[0]) if not pieces.is_empty() else ""])
			out.append([17, 18, "step", home])
	return out


## A resident of a village's cast (SettlementPeople.cast's shape).
static func cast_row(key: String, name: String, sex: String, st: String, days: int, home: String, household: String, culture: String) -> Dictionary:
	return {"id": key, "person": 0, "name": name, "culture": culture, "role": "child" if band(st) == "child" else "commoner", "home": home, "work": "", "age_band": band(st), "sex": sex,
		"age": clampi(days, 3, 24), "household": household, "schedule": [[0, "home", home]], "standing": 1, "of_him": true}


# ------------------------------------------------------------------ a wedding

## `rows` [[rank, key], ...]: the first `most` by rank, and of those who are neither kin nor acquainted (under 1000) only so many as make `least`.
static func pick_guests(rows: Array, least: int, most: int) -> Array:
	var r := rows.duplicate()
	r.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	var out: Array = []
	for x: Array in r:
		if out.size() < (most if int(x[0]) >= 1000 else least):
			out.append(String(x[1]))
	return out


# ------------------------------------------------------------------ an illness

static func falls_ill(seed: int, npc: int, sp: Dictionary, age: String, d: int, plague: bool) -> bool:
	if d - int(sp.get("wed_day", d)) < int(num("illness", "after_wed")) or d - int(sp.get("ill_last", -9999)) < int(num("illness", "gap")):
		return false
	var pm := float((sec("illness")["day_pm"] as Dictionary)[age]) * (num("illness", "plague_x") if plague else 1.0)
	return RealmRng.draw_f01(seed, npc, RealmRng.STREAM_DEM_DEATH, d, 71) * 1000.0 < pm


## The chance to die of `ill` ({care, healer}).
static func risk(ill: Dictionary, age: String) -> float:
	var i := sec("illness")
	return maxf(float((i["least"] as Dictionary)[age]), float((i["risk"] as Dictionary)[age]) - float(i["care_cut"]) * int(ill.get("care", 0)) - (float(i["healer_cut"]) if bool(ill.get("healer", false)) else 0.0))


static func dies(seed: int, npc: int, ill: Dictionary, age: String) -> bool:
	return RealmRng.draw_f01(seed, npc, RealmRng.STREAM_DEM_DEATH, int(ill["since"]), 72) < risk(ill, age)
