class_name HouseTrades
extends RefCounted
## Whose house it is, and what is done in it, in a country laid in quarters (RegionSwitch.QUARTERED; data/world/house_trades.json):
## every home has a trade that belongs to its quarter and its people, every work building its keeper. The plan says it
## (`settle`, a home's "house_trade"), the people live by it (SettlementPeople.cast) and the rooms are furnished by it, so all three agree.
##
##   settle(rec, seed)     gives each home its trade: its people's own first, then the quarter's in turn, no two neighbours the same, a
##                         rare one no oftener than its `most` lets it (one in so many homes); a poor house has no rich man's trade
##   life(rec, b)          what a room is furnished by: {trade, who, room: [the place of work, what is made, where it is kept], mark, wealth,
##                         work: whether it is a workshop}; {} for a house nobody has a trade for (an older country)
##   wealth_of(rec, b)     0 to 3: the place's own, its quarter's step
##   keeper(cast, b)       who is the head of the house, as the cast has him: {} where nobody lives

const REL := "world/house_trades.json"
const KEY := "house_trade"
const S := RealmRng.STREAM_GEN_BACKGROUND
enum { K_TURN = 740, K_FOLK = 741 }
const FOLK_P := 0.3                    # so many of a people's homes go by a trade of its own
const NEAR_M := 26.0                   # nobody does within this what his neighbour does

static var planted := ""               # for the test: "same" (the first of the row for everybody)


static func table() -> Dictionary:
	return SettlementPeople._data(REL)


static func kind_at(b: Dictionary) -> String:
	return String(b.get("quarter_kind", ""))


static func wealth_of(rec: Dictionary, b: Dictionary) -> int:
	var steps: Dictionary = ((SettlementPlanner.rules().get("tiers", {}) as Dictionary).get("common", {}) as Dictionary).get("district_wealth", {})
	return clampi(int(rec.get("wealth", 1)) + int(steps.get(String(b.get("district", "")), 0)), 0, 3)


static func settle(rec: Dictionary, seed: int) -> void:
	var t := table()
	var trades: Dictionary = t["trades"]
	var ent := SettlementPeople._ent(rec)
	var homes: Array = (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["role"]) == "home" or String(b.get("was", "")) == "home")
	var folk: Array = (t["folk"] as Dictionary).get(String(rec.get("culture", "")), [])
	var had := {}
	for i in homes.size():
		var b: Dictionary = homes[i]
		var row: Array = ((t["quarters"] as Dictionary).get(kind_at(b), t["quarters"]["any"]) as Array).duplicate()
		var from := mini(int(RealmRng.draw_f01(seed, ent, S, K_TURN * 1000 + i, 0) * float(row.size())), row.size() - 1)
		row = row.slice(from) + row.slice(0, from)
		if not folk.is_empty() and RealmRng.draw_f01(seed, ent, S, K_FOLK * 1000 + i, 0) < FOLK_P:
			row.push_front(folk[i % folk.size()])
		row.append_array(t["quarters"]["any"])
		if planted == "same":
			b[KEY] = String(t["quarters"]["any"][0])
			continue
		var wealth := wealth_of(rec, b)
		var next_door := {}
		for o: Dictionary in homes.slice(0, i):
			if (o["pos"] as Vector2).distance_to(b["pos"]) < NEAR_M:
				next_door[String(o[KEY])] = true
		var best := ""
		var least := INF
		for k in row.size():
			var id := String(row[k])
			var tr: Dictionary = trades[id]
			var cost := float(k)
			if next_door.has(id):
				cost += 1000.0
			var off := maxi(int(tr["standing"][0]) - wealth, wealth - int(tr["standing"][1]))      # one step up: a master of it, with a better house
			if off > 0:
				cost += 8.0 if off == 1 else 100.0 * float(off)
			var over := int(had.get(id, 0)) + 1 - most_of(tr, homes.size())
			if over > 0:
				cost += 60.0 * float(over)
			if cost < least:
				least = cost
				best = id
		b[KEY] = best
		had[best] = int(had.get(best, 0)) + 1


## So many houses of one trade a place of `homes` homes has at the most.
static func most_of(tr: Dictionary, homes: int) -> int:
	return maxi(1, ceili(float(homes) / float(tr["most"])))


static func life(rec: Dictionary, b: Dictionary) -> Dictionary:
	if String(b.get("role", "")) == "ruin":
		return {}
	var out := {"wealth": wealth_of(rec, b), "people": String(rec.get("culture", "")), "quarter": kind_at(b)}
	if b.has(KEY):
		var tr: Dictionary = table()["trades"][String(b[KEY])]
		return out.merged({"trade": String(b[KEY]), "who": tr["who"], "room": tr["room"], "mark": tr["mark"], "work": false})
	if kind_at(b) == "":
		return {}
	var type := String(b["type"])
	return out.merged({"trade": type, "who": String((SettlementPeople._data(SettlementPeople.PEOPLE_REL).get("jobs", {}) as Dictionary).get(type, "worker")), "room": [], "mark": "", "work": true})


static func keeper(cast: Dictionary, b: Dictionary) -> Dictionary:
	var id := String(b["id"])
	for key: String in ["work", "home"]:
		for r: Dictionary in cast["residents"]:
			if String(r[key]) == id and String(r["age_band"]) != "child" and not (key == "home" and bool(r.get("lodger", false))):
				return r
	return {}
