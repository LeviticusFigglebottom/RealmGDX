class_name NeighbourWalk
extends RefCounted
## Who of a village walks to the next place of the country today, and why (docs/cloud/fc/HAMLET_DAY.md). The reason is always so by the two
## records: the next place has a house of a kind his own has not, or brings forth what his own does not; the home town has its market. He goes
## on foot by the roads, stands there a while, and is home before the night; or, where it is too far for that, sleeps in the inn there and comes
## home the next day. One man, one body: he is missed at home, met on the way
## and seen standing there (SettlementCrowd's place kind "abroad").
##
##   rows(design, recs, casts, i, ctx)        every errand the place `i` could have: {of (resident id), to (index, HOME: the home town), place [kind, id], bed (inn), why, thing,
##                                            way (PackedVector2Array, from middle to middle), len}
##   of_day(rows, folk, day, seed, ent, mpm)  those of `day`, {resident id: row and leave, back, bed_h (24: none), until (hours),
##                                            leg ("day": there and back, "out": he stays the night, "home": he has)}; mpm: metres he walks in a minute of the clock
##   gone(st)                                 those who really go under the day `st` (VillageDay's)
##   at(row, minute, mpm)                     about where he is then on his way, metres from home's middle; -1 while he is at home or asleep there
## Pure: records, seed and day. Numbers and needs: data/world/village_day.json "walk"; words: themes/*/towns/walkers.json.

const SALT := 0x4E90
const HOME := -1
const SET_OFF_MIN := 12.0          # about when in the hour he sets off (SettlementCrowd.STAGGER_MIN draws it)
const PACE_MPS := 1.44             # a grown man's (ValleyResidents.WALK_SPEED); a row's "slow" is his own share of it


static func cfg() -> Dictionary:
	return VillageDay._r("walk")


## The country's roads as one net, with what is needed to lay a way over them: {g (RoadRoutes.graph), pts {road id: points}}.
static func net(design: RegionDesign) -> Dictionary:
	var roads := {}
	var pts := {}
	for rd: Dictionary in design.plan.get("roads", []):
		var p: PackedVector2Array = rd["points"]
		if p.size() < 2:
			continue
		var l := 0.0
		for i in range(1, p.size()):
			l += p[i - 1].distance_to(p[i])
		roads[String(rd["id"])] = {"pts": p, "len": l}
		pts[String(rd["id"])] = p
	return {"g": RoadRoutes.graph(roads, design.plan), "pts": pts}


## The way by road from `a`'s middle to `b`'s ({}: the home town's), empty where none leads there.
static func way(n: Dictionary, a: Dictionary, b: Dictionary) -> PackedVector2Array:
	var g: Dictionary = n["g"]
	if b.is_empty():
		return _over(n, String((g["sids"] as Dictionary).get(int(a.get("settlement_id", 0)), "")), "hub")
	var na := String((g["sids"] as Dictionary).get(int(a.get("settlement_id", 0)), ""))
	var nb := String((g["sids"] as Dictionary).get(int(b.get("settlement_id", 0)), ""))
	return _over(n, na, nb)


## The way by road from the knot `na` to `nb` of the plan.
static func between(n: Dictionary, na: String, nb: String) -> PackedVector2Array:
	return _over(n, na, nb)


static func _over(n: Dictionary, na: String, nb: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	if na == "" or nb == "":
		return out
	var g: Dictionary = n["g"]
	for leg: Dictionary in RoadRoutes.way(g, na, nb):
		var p: PackedVector2Array = (n["pts"][String(leg["road"])] as PackedVector2Array).duplicate()
		if not bool(leg["fwd"]):
			p.reverse()
		for q: Vector2 in p:
			if out.is_empty() or q.distance_to(out[out.size() - 1]) > 0.3:
				out.append(q)
	return out


static func length(p: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, p.size()):
		l += p[i - 1].distance_to(p[i])
	return l


static func _has(rec: Dictionary, cast: Dictionary, kinds: Array) -> String:
	for k: String in kinds:
		for b: Dictionary in rec.get("buildings", []):
			if String(b["type"]) == k and String(b.get("role", "")) != "ruin" and (cast["residents"] as Array).any(func(r: Dictionary) -> bool: return String(r.get("work", "")) == String(b["id"])):
				return String(b["id"])
	return ""


## Who can be spared: grown, without a trade or an office, not the one who fetches the water nor the first on the land nor him with the lantern; the least needed there first.
## `kept`: the beasts are kept in mind too, so that never all who tend them are on the road at once (a hamlet of a quarter, Quarter.KEY).
static func can_go(cast: Dictionary, ctx: Dictionary, kept := false) -> Array:
	var out: Array = []
	var folk: Array = cast["residents"]
	for ri in folk.size():
		var r: Dictionary = folk[ri]
		var id := String(r["id"])
		if String(r.get("work", "")) != "" or String(r.get("age_band", "")) == "child" or r.has("visitor") or r.has("watch") or int(r.get("person", 0)) != 0 \
				or (ctx["sellers"] as Dictionary).has(id) or (ctx["water"] as Dictionary).has(id) or String(ctx["first"]) == id or String(ctx["lantern"]) == id or (ctx["sits"] as Array).has(id):
			continue
		var lot := float((ctx["land"] as Dictionary).get(id, 0.5))
		out.append([-lot, id])
	if out.is_empty():                        # so small a place: whoever keeps a house goes, and it is shut that day
		for id2: String in (ctx["water"] as Dictionary):
			if String(ctx["lantern"]) == id2:
				continue
			if kept and int((ctx["tends"] as Dictionary).get(id2, 1)) == 0:      # whoever has the first herd stays with it
				continue
			out.append([0.0, id2])
	out.sort()
	return out.map(func(x: Array) -> String: return String(x[1]))


static func rows(n: Dictionary, recs: Array, casts: Array, i: int, ctx: Dictionary) -> Array:
	var c := cfg()
	var mine: Dictionary = recs[i]
	var ways: Array = []
	if mine.has("of"):
		return []                             # an outlying hamlet's people have their village (QuarterDay's core)
	for j in recs.size():
		if j != i and not (recs[j] as Dictionary).has("of") and (recs[j]["pos"] as Vector2).distance_to(mine["pos"]) < float(c["most_m"]):
			var w := way(n, mine, recs[j])
			var l := length(w)
			if w.size() > 1 and l <= float(c["most_m"]):
				ways.append([l, j, w])
	var hw := way(n, mine, {})
	if hw.size() > 1 and length(hw) <= float(c["most_m"]):
		ways.append([length(hw), HOME, hw])
	ways.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and int(a[1]) < int(b[1])))
	var who := can_go(casts[i], ctx, not (mine.get("quarters", []) as Array).is_empty())
	var out: Array = []
	if who.is_empty():
		return out
	for w2: Array in ways.slice(0, int(c["places"])):
		var j2: int = w2[1]
		if j2 == HOME:
			out.append({"bed": "home", "place": ["", ""], "why": "market", "thing": String((mine.get("goods", [""]) as Array)[0]) if not (mine.get("goods", []) as Array).is_empty() else "", "to": HOME, "way": w2[2], "len": w2[0], "of": who[out.size() % who.size()]})
			continue
		var there: Dictionary = recs[j2]
		var found: Array = []
		for need: Dictionary in c["needs"]:
			var at := _has(there, casts[j2], need["kinds"])
			if at != "" and _has(mine, casts[i], need["kinds"]) == "":
				found.append({"place": ["work", at], "why": String(need["id"]), "thing": ""})
		var made: Array = mine.get("goods", [])
		var other := (there.get("goods", []) as Array).filter(func(x: Variant) -> bool: return not made.has(x))
		if not other.is_empty():
			var stalls := (there.get("centre_pieces", []) as Array).any(func(p: Dictionary) -> bool: return String(p["type"]) == SettlementStall.TYPE)
			var at2 := _has(there, casts[j2], c["goods_at"])
			if stalls or at2 != "":
				found.append({"place": ["centre", SettlementStall.TYPE] if stalls else ["work", at2], "why": "goods", "thing": String(other[0])})
		if found.is_empty() and not (there.get("centre_pieces", []) as Array).is_empty():
			found.append({"place": ["centre", String(there["centre_pieces"][0]["type"])], "why": "news", "thing": ""})
		for f: Dictionary in found:
			out.append(f.merged({"to": j2, "bed": VillageDay.tap_of(casts[j2]), "way": w2[2], "len": w2[0], "of": who[out.size() % who.size()]}))
	for k in out.size():
		out[k]["row"] = k
		for r: Dictionary in casts[i]["residents"]:
			if String(r["id"]) == String(out[k]["of"]):
				for b: Dictionary in mine["buildings"]:
					if String(b["id"]) == String(r["home"]):
						out[k]["door_m"] = (b["door"] as Vector2).distance_to(mine["pos"])
				out[k]["slow"] = float(ValleyResidents.WALK_SPEED.get(String(r.get("age_band", "adult")), PACE_MPS)) / PACE_MPS
	return out


## Clock minutes from door to door at the most: the way, the streets at both ends, and the minutes he may set off after the hour.
static func _minutes(row: Dictionary, mpm: float) -> float:
	return (float(row["len"]) + float(cfg()["within_m"]) + 1.5 * float(row.get("door_m", 0.0))) / maxf(mpm * float(row["slow"]), 0.01) + SettlementCrowd.STAGGER_MIN


static func of_day(all: Array, folk: int, day: int, seed: int, ent: int, mpm: float) -> Dictionary:
	var out := {}
	if VillageDay.planted == "still":
		return out
	var c := cfg()
	for row: Dictionary in _picks(all, folk, day - 1, seed, ent, mpm):       # who went yesterday and slept there
		if _late(row, mpm) < int(c["leave"][0]):
			var set_out := int(c["home_from"][0]) + posmod(day, int(c["home_from"][1]) - int(c["home_from"][0]) + 1)
			out[String(row["of"])] = row.merged({"leg": "home", "leave": 0, "back": set_out, "bed_h": 0, "until": mini(24, ceili(set_out + _minutes(row, mpm) / 60.0))})
	for row: Dictionary in _picks(all, folk, day, seed, ent, mpm):
		if out.has(String(row["of"])):
			continue
		var t := _minutes(row, mpm)
		var late := _late(row, mpm)
		if late < int(c["leave"][0]):
			var off := int(c["leave"][0]) + posmod(day, 2)
			out[String(row["of"])] = row.merged({"leg": "out", "leave": off, "back": 24, "bed_h": maxi(int(c["bed"]), ceili(off + t / 60.0)), "until": 24})
			continue
		var leave := int(c["leave"][0]) + posmod(day, mini(late, int(c["leave"][1])) - int(c["leave"][0]) + 1)
		var back := ceili((leave * 60.0 + t + float(c["stay_min"])) / 60.0)
		out[String(row["of"])] = row.merged({"leg": "day", "leave": leave, "back": back, "bed_h": 24, "until": mini(24, ceili(back + t / 60.0))})
	return out


## The last hour to set out in and be home in time.
static func _late(row: Dictionary, mpm: float) -> int:
	var c := cfg()
	return floori((float(c["home_by"]) * 60.0 - 2.0 * _minutes(row, mpm) - float(c["stay_min"])) / 60.0) - 1


## The errands that begin on `day`: each day others, none that cannot be done at all. Whoever sleeps away sets out on every second day only,
## so that he is home again before the next time.
static func _picks(all: Array, folk: int, day: int, seed: int, ent: int, mpm: float) -> Array:
	var c := cfg()
	var most := (float(c["home_by"]) - float(c["leave"][0]) - 1.0) * 60.0
	var can := all.filter(func(r: Dictionary) -> bool: return _late(r, mpm) >= int(c["leave"][0]) \
		or (String(r["bed"]) != "" and _minutes(r, mpm) <= most and posmod(day + RealmRng.hash_string(String(r["of"])), 2) == 0))
	var out: Array = []
	if can.is_empty():
		return out
	var first := RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_PPL_SCHEDULE, SALT, 0, 0, can.size() - 1)
	for k in clampi(ceili(folk / float(c["one_in"])), 1, int(c["most"])):
		var row: Dictionary = can[posmod(first + day + k * 2, can.size())]
		if not out.any(func(o: Dictionary) -> bool: return String(o["of"]) == String(row["of"]) or int(o["row"]) == int(row["row"])):
			out.append(row)
	return out


## Nobody sets out on a feast, a day of rest or in mourning, nor from a place in trouble; whoever is in the town for its market is there already.
static func gone(st: Dictionary) -> Dictionary:
	var w: Dictionary = st.get("walkers", {})
	if w.is_empty() or bool(st.get("feast", false)) or bool(st.get("rest", false)) or bool(st.get("sorrow", false)) or CityDay._any(st, cfg()["stay"] as Array):
		return {}
	var out := {}
	for id: String in w:
		if not (st.get("absent", {}) as Dictionary).has(id) and not (st.get("lost", {}) as Dictionary).has(id) and not (st.get("called", {}) as Dictionary).has(id):
			out[id] = w[id]
	return out


static func at(row: Dictionary, minute: float, mpm: float) -> float:
	var m := fposmod(minute, 1440.0)
	mpm *= float(row["slow"])
	var l := float(row["len"])
	if String(row["leg"]) == "home" and m < float(row["back"]) * 60.0 or m >= float(row["bed_h"]) * 60.0 and String(row["leg"]) == "out":
		return -1.0
	var out := (m - float(row["leave"]) * 60.0 - SET_OFF_MIN) * mpm - float(row.get("door_m", 0.0)) if String(row["leg"]) != "home" else INF
	var home := (m - float(row["back"]) * 60.0 - SET_OFF_MIN) * mpm - float(cfg()["within_m"]) * 0.3
	if out <= 0.0 or home >= l + 60.0:
		return -1.0
	return minf(out, l) if home <= 0.0 else maxf(0.0, l - home)


static func point(row: Dictionary, s: float) -> Vector2:
	var p: PackedVector2Array = row["way"]
	var left := s
	for i in range(1, p.size()):
		var l := p[i - 1].distance_to(p[i])
		if left <= l:
			return p[i - 1].lerp(p[i], left / maxf(l, 0.001))
		left -= l
	return p[p.size() - 1]
