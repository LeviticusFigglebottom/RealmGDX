class_name SkillTeachers
extends RefCounted
## Cloud SK (docs/cloud/sk/reach/teachers.md): the rules of a paid lesson in a skill: who teaches what and how far, what
## it costs one they regard so, and why not. Rules: data/progression/skill_teachers.json; words: the theme's file of the
## same name. The skill itself and the day's lessons are SkillBook's (lesson, note_taught); the scene's half (the talk,
## the card, the purse and the clock) is ValleyTeachers. Pure and static.

const REL := "progression/skill_teachers.json"
const TICKS_PER_DAY := 1440

## Tests plant a fault in it: {} = read from the data.
static var _rules: Dictionary = {}


static func rules() -> Dictionary:
	if _rules.is_empty():
		var d: Variant = DataPacks.load_json(REL)
		_rules = d if d is Dictionary else {}
	return _rules


static func words() -> Dictionary:
	var d: Variant = HomeCast.told_doc("theme/" + REL, DataPacks.theme_json(REL))
	return d if d is Dictionary else {}


static func word(path: String, fill: Dictionary = {}) -> String:
	var cur: Variant = words()
	for part: String in path.split("."):
		cur = (cur as Dictionary).get(part, "") if cur is Dictionary else ""
	return String(cur).format(fill) if cur is String else ""


## "an hour and a half", in the theme's words.
static func time_words(minutes: int) -> String:
	if minutes < 60:
		return word("time.half")
	if minutes < 90:
		return word("time.hour")
	return word("time.hour_half") if minutes < 120 else word("time.hours", {"n": roundi(minutes / 60.0)})


# ------------------------------------------------------------------ who

## What the holder of the post `key` teaches: [{row, level}], in data order. `here(key) -> bool` says who else of a
## row lives and is in town: the first one who is teaches it. A town's prefix on the key (AwayTown) stays on the others'.
static func taught_by(key: String, here: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if key == "":
		return out
	var post := AwayTown.post_of(key)
	var town := key.trim_suffix(post)
	for r: Dictionary in rules().get("lessons", []):
		for w: Array in r["who"]:
			if String(w[0]) == post:
				out.append({"row": r, "level": int(w[1])})
				break
			if bool(here.call(town + String(w[0]))):
				break
	return out


static func row_of(skill: String) -> Dictionary:
	for r: Dictionary in rules().get("lessons", []):
		if String(r["skill"]) == skill:
			return r
	return {}


# ------------------------------------------------------------------ on what terms

## The day a lesson counts for: it turns at dawn, not in the middle of the night watch.
static func day_of(tick: int) -> int:
	return floori(float(tick - int(rules().get("dawn_hour", 6)) * 60) / TICKS_PER_DAY)


## Which row of "pace" this regard has reached: how they speak to him and what they ask.
static func band_of(regard: int) -> int:
	var rows: Array = rules().get("pace", [])
	var band := 0
	for i in rows.size():
		if regard >= int(rows[i][0]):
			band = i
	return band


static func price_cp(row: Dictionary, level: int, regard: int) -> int:
	var rows: Array = rules().get("pace", [])
	var mult := float(rows[band_of(regard)][1]) if not rows.is_empty() else 1.0
	return ceili((float(row["price_cp"]) + float(rules().get("per_level_cp", 0)) * maxi(0, level)) * mult)


## Whether they would teach him now. `p`: {key, level (the teacher's), regard, wanted, day, coin, goods}. {ok (with coin),
## in_kind (with the goods asked instead), reason, price_cp, minutes, now, after, top}. reason: "" | "outgrown" (nothing more to learn of them) |
## "wanted" | "dislike" | "regard" | "today" | "full" | "broke". `after`: the level the lesson would bring him to.
static func check(b: SkillBook, slot: int, row: Dictionary, p: Dictionary) -> Dictionary:
	var skill := String(row["skill"])
	var top := int(p["level"])
	var now := b.level(slot, skill)
	var would := b.lesson_would(slot, skill, top, float(row["xp"]))
	var regard := int(p.get("regard", 0))
	var out := {"ok": false, "in_kind": false, "reason": "", "price_cp": price_cp(row, now, regard), "minutes": int(row["minutes"]),
		"now": now, "after": int(would["level"]), "top": mini(top, b.limit(slot, skill))}
	var had := b.taught_on(slot, int(p.get("day", 0)))
	if float(would["gained"]) <= 0.0:
		out["reason"] = "outgrown"
	elif bool(p.get("wanted", false)):
		out["reason"] = "wanted"
	elif regard < int(rules().get("refuse_below", -1000)):
		out["reason"] = "dislike"
	elif regard < int(row.get("regard", -1000)):
		out["reason"] = "regard"
	elif had.has(String(p["key"])):
		out["reason"] = "today"
	elif had.size() >= int(rules().get("per_day", 1)):
		out["reason"] = "full"
	else:
		var f: Dictionary = row.get("favour", {})
		out["in_kind"] = not f.is_empty() and int(p.get("goods", 0)) >= int(f["count"])
		out["ok"] = int(p.get("coin", 0)) >= int(out["price_cp"])
		out["reason"] = "" if bool(out["ok"]) else "broke"
	return out


## The lesson itself: the practice and the day's mark. The caller has asked `check` and takes the coin and the hours.
static func give(b: SkillBook, slot: int, row: Dictionary, p: Dictionary) -> Dictionary:
	var res := b.lesson(slot, String(row["skill"]), int(p["level"]), float(row["xp"]))
	b.note_taught(slot, int(p.get("day", 0)), String(p["key"]))
	return res


# ------------------------------------------------------------------ books

## The book a thing of the pack is ("kit.book_herbal" -> "herbal"), "" when it is none (items.json `book`).
static func book_of(base_id: String) -> String:
	return String(GearCatalog.thing_row(base_id).get("book", ""))


## The books that can be read where they stand: `at` = "<home>:<piece>".
static func shelf(at: String) -> Array:
	return (rules().get("shelves", {}) as Dictionary).get(at, [])
