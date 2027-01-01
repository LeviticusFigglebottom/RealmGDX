class_name DrillYard
extends RefCounted
## Lane N: the drill yard of any town or city whose plan laid one (docs/cloud/n/DRILL.md). Until 1 January only the home town's yard had
## anybody in it. The part of the watch that had nothing to do by day (the second half of its roll, CityDay) and the spare hands of the
## barracks drill there of a morning: one leads, some stand in a line before him, some at the straw men, one or two of the town look on.
## They are the town's own people, missing elsewhere at that hour; who leads teaches for the town's yard (ValleySchools.at_person).
##
##   context(ctx, rec, cast)     what does not change, written into CityDay's ctx: ctx.parts (the places, as QuarterDay's: the crowd knows
##                               them already) and ctx.drill {lead: id, people, rows {id: place in ctx.parts}}; {} for a place without a yard
##   lay(out, r, ri, ctx, st)    over the 24 places of his own day
## Asked by kind of quarter and of common thing (TownQuarters), never by a place's name. Numbers: data/world/city_day.json, drill.
## Pure: record, cast, seed and the day's state.

const SALT := 0x4D10
const LEAD := "drill_lead"
const LINE := "drill_line"
const POST := "drill_post"
const WATCH := "drill_watch"            # who looks on
const ROWS: Array[String] = [LEAD, LINE, POST, WATCH]

## Planted faults for the tests: "empty" (as it was), "always" (night, feast and siege alike), "no_lead", "twice" (who drills is met
## at home as well: his own day is not touched).
static var planted := ""


static func rules() -> Dictionary:
	return CityDay._r("drill")


## {pos, dir, people} of the yard, {} where the plan laid none.
static func yard_of(rec: Dictionary) -> Dictionary:
	for kind: String in rules().get("quarters", []):
		for q: Dictionary in rec.get("town_quarters", []):
			var c: Dictionary = q.get("common", {})
			if String(q.get("kind", "")) == kind and String(c.get("type", "")) == String(rules()["thing"]) and c.has("pos"):
				var d: Vector2 = c.get("dir", Vector2(0, 1))
				return {"pos": c["pos"], "dir": d.normalized() if d.length() > 0.1 else Vector2(0, 1), "people": String(q.get("people", ""))}
	return {}


static func context(ctx: Dictionary, rec: Dictionary, cast: Dictionary) -> void:
	ctx["drill"] = {}
	var yard := yard_of(rec)
	if yard.is_empty() or planted == "empty":
		return
	var men := _men(ctx, rec, cast)
	if men.size() < int(rules()["fewest"]):
		return                                          # one man alone is no drill
	var at: Dictionary = rules()["at"]
	var taken := {LINE: 0, POST: 0, WATCH: 0}
	var rows := {}
	rows[men[0]] = _place(ctx, yard, LEAD, at[LEAD][0])
	var order: Array = rules()["order"]
	for k in range(1, men.size()):
		var row := String(order[(k - 1) % order.size()])
		if int(taken[row]) >= (at[row] as Array).size():
			row = POST if row == LINE else LINE
		if int(taken[row]) >= (at[row] as Array).size():
			break
		rows[men[k]] = _place(ctx, yard, row, at[row][int(taken[row])])
		taken[row] = int(taken[row]) + 1
	for id: String in _lookers(ctx, rec, cast, yard):
		while int(taken[WATCH]) < (at[WATCH] as Array).size():
			var spot: Array = at[WATCH][int(taken[WATCH])]
			taken[WATCH] = int(taken[WATCH]) + 1
			if not QuarterDay._in_a_house(rec, _world(yard, spot), 0.5):
				rows[id] = _place(ctx, yard, WATCH, spot)
				break
	ctx["drill"] = {"lead": men[0], "people": yard["people"], "rows": rows}


## Who drills, the leader first: the barracks' spare hands (the first keeps its door, and of a house that never shuts the second has its
## night), then the second half of the watch's roll, whom only a curfew or a siege calls out. The crier is the last to be taken.
static func _men(ctx: Dictionary, rec: Dictionary, cast: Dictionary) -> Array:
	var wt := CityDay._r("watch")
	var n := int((wt.get("by_tier", {}) as Dictionary).get(String(rec.get("tier", "")), 0))
	var spare: Array = []
	var roll: Array = []
	for r: Dictionary in cast.get("residents", []):
		var id := String(r["id"])
		if r.has("watch"):
			if int(r["watch"]) >= n:
				roll.append([int(r["watch"]) if int(r["watch"]) > n else 1000, id])
			continue
		var w := CityDay.work_of(r, ctx)
		if w == "" or String(r.get("age_band", "")) != "adult" or int(r.get("person", 0)) != 0 or (ctx["sellers"] as Dictionary).has(id) \
				or not String((ctx["shops"] as Dictionary).get(w, "")) in (wt.get("house_kinds", []) as Array):
			continue
		var hand := int((ctx["hand"] as Dictionary).get(id, 0))
		if hand >= (2 if CityDay._always(CityDay.hours_of(ctx, {}, w)) else 1):
			spare.append([hand, id])
	spare.sort()
	roll.sort()
	var out := (spare + roll).map(func(m: Array) -> String: return String(m[1]))
	return out.slice(0, int((rules()["most"] as Dictionary).get(String(rec.get("tier", "")), 0)))


## One or two without a trade who live nearest to it, the young before the others.
static func _lookers(ctx: Dictionary, rec: Dictionary, cast: Dictionary, yard: Dictionary) -> Array:
	var at := {}
	for b: Dictionary in rec.get("buildings", []):
		at[String(b["id"])] = b["pos"]
	var can: Array = []
	for r: Dictionary in cast.get("residents", []):
		var id := String(r["id"])
		if CityDay.work_of(r, ctx) != "" or r.has("watch") or r.has("visitor") or int(r.get("person", 0)) != 0 or (ctx["sellers"] as Dictionary).has(id) \
				or not String(r.get("age_band", "")) in ["youth", "elder"] or not at.has(String(r.get("home", ""))):
			continue
		can.append([(0.0 if String(r["age_band"]) == "youth" else float(rules()["elder_m"])) + (at[String(r["home"])] as Vector2).distance_to(yard["pos"]), id])
	can.sort()
	return can.slice(0, (rules()["at"][WATCH] as Array).size()).map(func(c: Array) -> String: return String(c[1]))


## A point of the yard's own ground (x to its right, z to its front, where its way in is) in the world.
static func _world(yard: Dictionary, p: Array) -> Vector2:
	var d: Vector2 = yard["dir"]
	return (yard["pos"] as Vector2) + Vector2(d.y, -d.x) * float(p[0]) + d * float(p[1])


## `spot`: [x, z, looks at x, looks at z]. In by the gap in the rail.
static func _place(ctx: Dictionary, yard: Dictionary, row: String, spot: Array) -> int:
	var ru := rules()
	var pt := _world(yard, spot)
	var to := _world(yard, spot.slice(2, 4)) - pt
	var gate: Array = ru["gate"]
	var before := _world(yard, gate[0])
	var via: Array = [before] if row == WATCH else [before, _world(yard, gate[1])]
	var does: Array = (ru["does"] as Dictionary)[row]
	(ctx["parts"] as Array).append({"row": row, "pt": pt, "apt": before, "via": via, "anchor": "drill", "yaw": atan2(to.x, to.y),
		"sky": "wet" if row != WATCH else "in", "does": String(does[0]), "tool": String(does[1])})
	return (ctx["parts"] as Array).size() - 1


# ------------------------------------------------------------------ the day

## The spans [[from, until], ..] of the drill on a day of this kind, [] for none.
static func hours(ctx: Dictionary, st: Dictionary) -> Array:
	var ru := rules()
	if planted == "always":
		return [[0, 24]]
	if bool(st.get("rest", false)) or bool(st.get("feast", false)) or int(st.get("curfew_from", -1)) >= 0 or CityDay._any(st, ru.get("spared", []) as Array):
		return []
	var of: Dictionary = (ru["by_people"] as Dictionary).get(String((ctx["drill"] as Dictionary).get("people", "")), ru["hours"])
	return of[["spring", "summer", "autumn", "winter"][VillageDay._season(st)]]


## Over his own day, and only where it left him at home, on the square or at his work: a post, a line before the baker, a fire go before.
static func lay(out: Array, r: Dictionary, ri: int, ctx: Dictionary, st: Dictionary) -> void:
	var dr: Dictionary = ctx.get("drill", {})
	var id := String(r["id"])
	if dr.is_empty() or not (dr["rows"] as Dictionary).has(id) or planted == "twice":
		return
	var part := int(dr["rows"][id])
	var row := String((ctx["parts"] as Array)[part]["row"])
	if planted == "no_lead" and row == LEAD:
		return
	if row == WATCH and RealmRng.draw_f01(int(ctx["seed"]), int(ctx["ent"]) * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, SALT, int(st.get("lot", 0))) >= float(rules()["watch_p"]):
		return
	for s: Array in hours(ctx, st):
		for h in range(int(s[0]) + (1 if row == WATCH else 0), int(s[1])):
			if String((out[h] as Array)[0]) in ["home", "centre", "work", "inside"] or planted == "always":
				out[h] = ["part", str(part)]


## What he does in the yard at hour `h` of this day, one of ROWS, "" for nobody of the drill.
static func row_at(r: Dictionary, ri: int, ctx: Dictionary, st: Dictionary, h: int) -> String:
	if not ((ctx.get("drill", {}) as Dictionary).get("rows", {}) as Dictionary).has(String(r["id"])):
		return ""
	var at: Array = CityDay.hours_of_day(r, ri, ctx, st)[posmod(h, 24)]
	return String((ctx["parts"] as Array)[int(at[1])]["row"]) if String(at[0]) == "part" else ""
