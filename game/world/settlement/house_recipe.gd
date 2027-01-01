class_name HouseRecipe
extends RefCounted
## What a home has of its people (docs/cloud/ct/RECIPE.md), in a country whose houses have a trade (HouseTrades): its trade x how well off
## it is x who lives there x ONE ODD THING. Data: data/themes/<theme>/towns/house_recipe.json.
##
##   settle(rec, seed)   writes each home's odd thing into the plan (ODD), once, with the country: no two neighbours the same
##   of(rec, b, cast)    {trade, craft ("" beyond the trades the table knows), means 0 to 2, kin, odd, things: {slot: {model, name, look}}, act, keeper}
##   hours(r, ...)       who of a trade that is done out of doors is away, and when: a part of his day (SettlementPeople.cast)
##
## Pure, no state. What stands where in the grown house is HomeSpots' and HomeThings'.

const _ThemeData = preload("res://themes/theme_data.gd")
const REL := "towns/house_recipe.json"
const ODD := "house_odd"
const S := RealmRng.STREAM_GEN_BACKGROUND
enum { K_ODD = 742, K_AWAY = 743 }
const NEAR_M := 26.0                    # as far as HouseTrades' next door
const SLOTS: Array[String] = ["work", "odd", "kin"]

static var planted := ""                # for the test: "same" (the first odd thing for everybody)


static func table() -> Dictionary:
	return _ThemeData.table(REL)


static func craft_of(trade: String) -> Dictionary:
	return (table().get("crafts", {}) as Dictionary).get(trade, {})


## A business that took an ordinary home (TownModel) has the room of the home trade it is: the tailor's is the seamstress'.
static func trade_of_kind(kind: String) -> String:
	return String((table().get("kinds", {}) as Dictionary).get(kind, ""))


## 0 poor, 1 plain, 2 well off.
static func means_of(rec: Dictionary, b: Dictionary) -> int:
	return mini(HouseTrades.wealth_of(rec, b), 2)


## The odd things a home may have: its trade's own, then those anybody may have; of its means.
static func odds_for(trade: String, means: int) -> Array:
	var own: Array = []
	var any: Array = []
	var all: Dictionary = table().get("odd", {})
	for id: String in all:
		var o: Dictionary = all[id]
		if means < int((o.get("means", [0, 2]) as Array)[0]) or means > int((o.get("means", [0, 2]) as Array)[1]):
			continue
		if trade in (o.get("trades", []) as Array):
			own.append(id)
		elif not o.has("trades"):
			any.append(id)
	return own + any


static func settle(rec: Dictionary, seed: int) -> void:
	var ent := SettlementPeople._ent(rec)
	var homes: Array = (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return b.has(HouseTrades.KEY))
	var had := {}
	for i in homes.size():
		var b: Dictionary = homes[i]
		var row := odds_for(String(b[HouseTrades.KEY]), means_of(rec, b))
		if row.is_empty():
			continue
		if planted == "same":
			b[ODD] = String((table()["odd"] as Dictionary).keys()[0])
			continue
		var next_door := {}
		for o: Dictionary in homes.slice(0, i):
			if o.has(ODD) and (o["pos"] as Vector2).distance_to(b["pos"]) < NEAR_M:
				next_door[String(o[ODD])] = true
		var best := ""
		var least := INF
		for k in row.size():
			var id := String(row[k])
			var own := ((table()["odd"] as Dictionary)[id] as Dictionary).has("trades")
			var cost := RealmRng.draw_f01(seed, ent, S, K_ODD * 1000 + i, k) + (0.0 if own else 0.6) + 1.0 * float(had.get(id, 0)) + (1000.0 if next_door.has(id) else 0.0)
			if cost < least:
				least = cost
				best = id
		b[ODD] = best
		had[best] = int(had.get(best, 0)) + 1


## Who lives there, in a word of the table's `kin`: "children", "old", "many", "pair" or "alone"; "" for an empty house.
static func kin_of(cast: Dictionary, bid: String) -> String:
	var n := 0
	var small := 0
	var old := 0
	for r: Dictionary in cast.get("residents", []):
		if String(r.get("home", "")) != bid or bool(r.get("lodger", false)):
			continue
		n += 1
		small += int(String(r["age_band"]) == "child")
		old += int(String(r["age_band"]) == "elder")
	if n == 0:
		return ""
	if small > 0:
		return "children"
	if old > 0:
		return "old"
	return "many" if n > 3 else ("alone" if n == 1 else "pair")


## `kind`: the business that keeps the house, "" for none.
static func of(rec: Dictionary, b: Dictionary, cast: Dictionary, kind := "") -> Dictionary:
	if not b.has(HouseTrades.KEY) or String(b.get("role", "")) != "home":
		return {}
	var t := table()
	var bid := String(b["id"])
	var trade := String(b[HouseTrades.KEY])
	if kind != "" and trade_of_kind(kind) != "":
		trade = trade_of_kind(kind)
	var craft := craft_of(trade)
	var kin := kin_of(cast, bid)
	var means := means_of(rec, b)
	var out := {"trade": trade, "craft": trade if not craft.is_empty() else "", "means": means, "kin": kin, "odd": String(b.get(ODD, "")), "things": {}, "act": {}, "keeper": HouseTrades.keeper(cast, b)}
	if not craft.is_empty():
		out["things"]["work"] = {"model": craft["model"], "name": craft["name"], "look": (craft["look"] as Array)[means]}
		out["act"] = (craft["act"] as Dictionary).merged({"slot": "work"})
	var odd: Dictionary = (t["odd"] as Dictionary).get(out["odd"], {})
	if not odd.is_empty():
		out["things"]["odd"] = {"model": odd["model"], "name": odd["name"], "look": odd["look"]}
	var fam: Dictionary = (t["kin"] as Dictionary).get(kin, {})
	if not fam.is_empty():
		out["things"]["kin"] = {"model": fam["model"], "name": fam["name"], "look": fam["look"]}
		if craft.is_empty():
			out["act"] = (fam["act"] as Dictionary).merged({"slot": "kin"})
	return out


## The hours the head of the house is out at his trade, [from, to], [] for one who works at home.
static func away(trade: String) -> Array:
	return craft_of(trade).get("away", [])


## His day as the town has it (CityDay), when his trade is done at home: in the hours of work he is not in the field, on the square nor at another's
## work, and only what calls everybody (a service, a queue, a post) has him out. Nothing for a trade the table does not know, nor for one done outside.
static func stay_in(hours: Array, r: Dictionary) -> void:
	var c := craft_of(String(r.get("trade", "")))
	if c.is_empty() or c.has("away") or String(r.get("work", "")) != "" or planted == "roams":
		return
	for span: Array in table().get("at_work", []):
		for h in range(int(span[0]), int(span[1])):
			if String((hours[h] as Array)[0]) in ["centre", "field", "work", "beasts", "yard"]:
				hours[h] = ["home", String(r["home"])]


## His day, when his trade takes him out: to the houses of work the trade names (`at`, civic types) or about the middle of the place. Written over
## the plan of SettlementPeople.cast. False where he stays in.
static func day_out(plan: Array, r: Dictionary, works: Array, piece: String, seed: int, ent: int, i: int) -> bool:
	var h := away(String(r.get("trade", "")))
	if h.size() != 2 or String(r["age_band"]) != "adult":
		return false
	var types: Array = craft_of(String(r["trade"])).get("at", [])
	var there := works.filter(func(w: Dictionary) -> bool: return String(w["type"]) in types)
	if not there.is_empty():
		plan.append([int(h[0]), "work", String((there[int(RealmRng.draw_f01(seed, ent, S, K_AWAY * 1000 + i, 0) * float(there.size())) % there.size()] as Dictionary)["id"])])
	elif piece != "":
		plan.append([int(h[0]), "centre", piece])
	else:
		return false
	plan.append([int(h[1]), "home", String(r["home"])])
	return true
