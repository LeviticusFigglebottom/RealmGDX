class_name TavernEvening
extends RefCounted
## Lane N, an evening at the inn of a country place, its rules (docs/cloud/n/VILLAGE_EVENING.md; TownEvening is the part that shows them).
## Pure: no node, no clock, no save.
##
##   why_of(r, hours, ctx, st)      why one sits there tonight, by the very day he has had: a row of `why` in the words
##   begin / throw / hold / rest    the round of dice, "One and Out": each in turn throws one die as often as he likes and adds it up; a
##                                  one, and he is out with nothing. The highest takes the pot. Who throws later knows what he must beat.
##
## Dice are RealmRng STREAM_PLR_GAMBLE by night, round, seat and throw: thrown again after a load, they fall the same way.

const _ThemeData = preload("res://themes/theme_data.gd")
const _ScreenWords = preload("res://ui/kit/screen_words.gd")
const DATA_SUB := "towns/evening.json"
const SALT := 0x4E90
const SEASONS := ["spring", "summer", "autumn", "winter"]
const ME := "me"

## Planted fault for the tests: "loaded" (the player never throws a one).
static var planted := ""


static func doc() -> Dictionary:
	return _ThemeData.int_table(DATA_SUB)


static func num(key: String) -> float:
	return float((doc().get("numbers", {}) as Dictionary).get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	if key == "met_prompt":
		return _ScreenWords.raw("town.evening.met_prompt", args)
	return VoiceWords.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


static func list(group: String) -> Array:
	return doc().get(group, []) as Array


## One of the lines `group`.`key` has, the same for the same `u`.
static func line(group: String, key: String, u: int, args: Dictionary = {}) -> String:
	var l: Array = (doc().get(group, {}) as Dictionary).get(key, [])
	return VoiceWords.fill(String(l[posmod(u, l.size())]), args) if not l.is_empty() else ""


# ------------------------------------------------------------------ who sits there, and why

static func did(hours: Array, kind: String, from := 5, until := 18) -> bool:
	for h in range(from, until):
		if String((hours[h] as Array)[0]) == kind:
			return true
	return false


## Why `r` sits here tonight: "mourn", "stall", "field_<season>", "work", "rest" (his house was shut), "fair", "water", "old", "young" or "idle", by what the hours of his day were.
static func why_of(r: Dictionary, hours: Array, ctx: Dictionary, st: Dictionary) -> String:
	var id := String(r["id"])
	if bool(st.get("sorrow", false)) and did(hours, "mourn"):
		return "mourn"
	if (ctx.get("sellers", {}) as Dictionary).has(id):
		return "stall"
	var part := QuarterDay.row_of(hours, ctx)
	if part != "" and (doc().get("why", {}) as Dictionary).has("part_" + part):
		return "part_" + part
	if did(hours, "field"):
		return "field_" + String(SEASONS[clampi(int(st.get("season", 1)), 0, 3)])
	if CityDay.work_of(r, ctx) != "" and (did(hours, "work") or did(hours, "inside")):
		return "work"
	if bool(st.get("rest", false)) and CityDay.work_of(r, ctx) != "":
		return "rest"
	if bool(st.get("feast", false)):
		return "fair"
	if (ctx.get("water", {}) as Dictionary).has(id):
		return "water"
	return {"elder": "old", "youth": "young"}.get(String(r.get("age_band", "")), "idle")


## What brings the quarter `row` (of `quarters`) here today: its first saying whose `if` is among `so`, else one of those without.
static func today_of(row: Dictionary, so: Array, u: int) -> String:
	var plain: Array = []
	for t: Dictionary in row.get("today", []):
		if String(t.get("if", "")) == "":
			plain.append(t)
		elif String(t["if"]) in so:
			return String(t["say"])
	return String((plain[posmod(u, plain.size())] as Dictionary)["say"]) if not plain.is_empty() else ""


# ------------------------------------------------------------------ One and Out

static func die(seed: int, ent: int, night: int, round: int, seat: int, n: int) -> int:
	return RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_PLR_GAMBLE, SALT + night * 16 + round, seat * 64 + n, 1, 6)


## A round: `them` [{key, name, bold (0..1)}]; the player's seat goes on one place with every round.
static func begin(seed: int, ent: int, night: int, round: int, them: Array, stake: int) -> Dictionary:
	var seats: Array = them.map(func(t: Dictionary) -> Dictionary: return {"key": String(t["key"]), "name": String(t["name"]), "bold": float(t["bold"]), "sum": -1, "throws": []})
	seats.insert(posmod(round + night, seats.size() + 1), {"key": ME, "name": "", "bold": 0.0, "sum": -1, "throws": []})
	var g := {"seed": seed, "ent": ent, "night": night, "round": round, "stake": stake, "at": 0, "seats": seats}
	_others(g)
	return g


static func best(g: Dictionary) -> int:
	var b := 0
	for s: Dictionary in g["seats"]:
		b = maxi(b, int(s["sum"]))
	return b


static func over(g: Dictionary) -> bool:
	return int(g["at"]) >= (g["seats"] as Array).size()


static func mine(g: Dictionary) -> Dictionary:
	for s: Dictionary in g["seats"]:
		if String(s["key"]) == ME:
			return s
	return {}


static func my_turn(g: Dictionary) -> bool:
	return not over(g) and String(g["seats"][int(g["at"])]["key"]) == ME


static func so_far(s: Dictionary) -> int:
	var n := 0
	for t: Variant in s["throws"]:
		n += int(t)
	return n


## The one whose turn it is throws once: what fell. A one ends his turn with nothing.
static func _roll(g: Dictionary) -> int:
	var i := int(g["at"])
	var s: Dictionary = g["seats"][i]
	var d := die(int(g["seed"]), int(g["ent"]), int(g["night"]), int(g["round"]), i, (s["throws"] as Array).size())
	if planted == "loaded" and String(s["key"]) == ME:
		d = maxi(d, 2)
	(s["throws"] as Array).append(d)
	if d == 1:
		s["sum"] = 0
		g["at"] = i + 1
	return d


static func throw(g: Dictionary) -> int:
	if not my_turn(g):
		return 0
	var d := _roll(g)
	_others(g)
	return d


static func hold(g: Dictionary) -> void:
	if my_turn(g) and not (mine(g)["throws"] as Array).is_empty():
		mine(g)["sum"] = so_far(mine(g))
		g["at"] = int(g["at"]) + 1
		_others(g)


## Everybody whose turn it is before the player's throws: he goes on until he leads, and then as far as his nerve goes; the last has no need to.
static func _others(g: Dictionary) -> void:
	while not over(g) and not my_turn(g):
		var i := int(g["at"])
		var s: Dictionary = g["seats"][i]
		var last := i == (g["seats"] as Array).size() - 1
		var nerve := num("nerve_lo") + float(s["bold"]) * (num("nerve_hi") - num("nerve_lo"))
		var n := so_far(s)
		if n > best(g) and (last or n >= nerve):
			s["sum"] = n
			g["at"] = i + 1
		else:
			_roll(g)


## {key, name, sum, pot}: who has it when it is over; key "" when everybody threw his one, and each takes his stake back.
static func won(g: Dictionary) -> Dictionary:
	var out := {"key": "", "name": "", "sum": 0, "pot": int(g["stake"]) * (g["seats"] as Array).size()}
	for s: Dictionary in g["seats"]:
		if int(s["sum"]) > int(out["sum"]):
			out.merge({"key": String(s["key"]), "name": String(s["name"]), "sum": int(s["sum"])}, true)
	return out


## Whether what a save brings back is a round (JSON numbers come back as decimals).
static func sound(g: Variant) -> bool:
	if not (g is Dictionary) or not ((g as Dictionary).get("seats") is Array) or (g["seats"] as Array).is_empty():
		return false
	return ["seed", "ent", "night", "round", "stake", "at"].all(func(k: String) -> bool: return (g as Dictionary).has(k)) \
		and (g["seats"] as Array).all(func(s: Variant) -> bool: return s is Dictionary and (s as Dictionary).has_all(["key", "name", "bold", "sum", "throws"]) and s["throws"] is Array)
