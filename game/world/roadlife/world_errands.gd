class_name WorldErrands
extends RefCounted
## Cloud U: the wider world's matters come over this country's roads (lead, 25 December: "empty days get something out of what the
## world already knows"; docs/cloud/u/TEN_DAYS.md). In this country's own four towns the Chronicle is silent most days; in the
## towns round it somebody is missing, a town is short, raiders come. Those it concerns travel. Pure: who is on the way hangs on
## the Chronicle, the world's seed and the day alone, so it is the same after a load and nothing is saved.
##
##   of_day(ch, near, seed, day)     the errand that sets out that day: {id, kind, sit, place (its town), who, day, over}; {} without a matter
##   party(d, e, net, vox, names)    its record on every road of its way (RoadRoutes.on_roads), {} when the net has no way for it
##   under_way(...)                  all that are on the roads at minute T: {id: [records]}

const DATA_REL := "surfacing/road_errands.json"
const DAY := 1440
const ID_BASE := 7_000_000              # clear of the Chronicle's own party ids, which are typed 64-bit numbers
const SALT := 0x45525244                # "ERRD"
const STREAM := RealmRng.STREAM_TRV_ENCOUNTER

static var planted_none := false        # planted fault for test_world_errands: nobody ever sets out
static var _doc := {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_doc = v if v is Dictionary else {}
	return _doc


## The matters somebody may travel for on `day`: opened before its dawn, elsewhere than in `near` (this country's towns), within reach
## of `home` (voxels). The fresh ones; where they are too few to differ from day to day, every other day one of the last weeks', closed or
## not: a town talks of its trouble longer than it has it. {rows, turn (which of the list's days this is)}.
static func matters(ch: Object, near: Dictionary, vox: Dictionary, home: Vector2, day: int) -> Dictionary:
	var d := doc()
	var dawn := day * DAY
	var fresh: Array = []
	var old: Array = []
	for s: Dictionary in ch.call(&"get_all_situations", 0):
		var at := int(s.get("place", 0))
		var age := dawn - int(s.get("created", 0))
		if age < 0 or age > int(d.get("old_days", 60)) * DAY or not (d.get("kinds", {}) as Dictionary).has(String(s.get("kind_token", ""))):
			continue
		if near.has(at) or not vox.has(at) or home.distance_to(vox[at]) / 16000.0 > float(d.get("reach_km", 8.0)):
			continue
		if age <= int(d.get("fresh_days", 10)) * DAY:
			fresh.append(s)
		else:
			old.append(s)
	var out := fresh
	if fresh.size() < int(d.get("enough", 3)) and not old.is_empty() and (fresh.is_empty() or (day & 1) == 0):
		out = old
	var turn := day >> 1 if not fresh.is_empty() and fresh.size() < int(d.get("enough", 3)) else day      # every other day is this list's: its own are counted
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return {"rows": out, "turn": turn}


## One after another through the matters there are, so that the same one does not send people two days running while there is another.
static func of_day(ch: Object, near: Dictionary, vox: Dictionary, home: Vector2, seed_val: int, day: int) -> Dictionary:
	if planted_none or ch == null or not ch.has_method(&"get_all_situations"):
		return {}
	var ms := matters(ch, near, vox, home, day)
	var s := _pick(ms["rows"], seed_val, int(ms["turn"]))
	if s.is_empty():
		return {}
	var subjects := s.get("subjects", PackedInt64Array()) as PackedInt64Array
	return {"id": ID_BASE + day, "kind": String(s["kind_token"]), "sit": int(s["id"]), "place": int(s["place"]), "who": int(subjects[0]) if not subjects.is_empty() else 0,
		"day": day, "over": String(s.get("state_token", "open")) != "open"}


## The odd days' matters and the even days': by the lowest bit of their numbers that parts them, then one after the other.
static func _pick(ms: Array, seed_val: int, day: int) -> Dictionary:
	for bit in 12:
		var mine := ms.filter(func(m: Dictionary) -> bool: return ((int(m["id"]) >> bit) & 1) == (day & 1))
		if not mine.is_empty() and mine.size() < ms.size():
			ms = mine
			break
	return ms[posmod((day >> 1) + RealmRng.draw_int_range(seed_val, 1, STREAM, SALT, 0, 0, 97), ms.size())] if not ms.is_empty() else {}


## Its way: in by the edge that lies toward its town, to the town nearest that edge that is not the next one's, on to another.
static func way_of(e: Dictionary, net: Dictionary, vox: Dictionary, home: Vector2, seed_val: int) -> Dictionary:
	var sids: Array = (net.get("sids", {}) as Dictionary).keys()
	sids.sort()
	if sids.is_empty() or not vox.has(int(e["place"])):
		return {}
	var dir: Vector2 = (vox[int(e["place"])] as Vector2) - home
	var gates: Array = (net["gates"] as Array).filter(func(g: String) -> bool: return (net["at"] as Dictionary).has(g))
	if gates.is_empty():
		return {}
	var mid := Vector2.ZERO
	for sid: int in sids:
		mid += (net["at"][net["sids"][sid]] as Vector2) / float(sids.size())
	gates.sort_custom(func(a: String, b: String) -> bool:
		var da := ((net["at"][a] as Vector2) - mid).normalized().dot(dir.normalized())
		var db := ((net["at"][b] as Vector2) - mid).normalized().dot(dir.normalized())
		return da > db or (da == db and a < b))
	var first := RealmRng.draw_int_range(seed_val, int(e["day"]), STREAM, SALT, 1, 0, sids.size() - 1)
	for k in sids.size():
		var to := int(sids[posmod(first + k, sids.size())])
		for gate: String in gates:
			var w := RoadRoutes.way(net, gate, String(net["sids"][to]))
			if w.is_empty():
				continue
			for k2 in range(1, sids.size()):
				var on := int(sids[posmod(first + k + k2, sids.size())])
				var w2 := RoadRoutes.way(net, String(net["sids"][to]), String(net["sids"][on]))
				if w2.is_empty():
					continue
				var L := RoadRoutes.length(w)
				for leg: Dictionary in w2:
					var l := leg.duplicate()
					l["from_m"] = float(l["from_m"]) + L
					w.append(l)
				return {"way": w, "m": 0.0, "to": on}
			return {"way": w, "m": 0.0, "to": to}
	return {}


## The errand's party on every road of its way. The words of its card go with it.
static func party(d: Dictionary, e: Dictionary, rt: Dictionary, names: Dictionary, who: String) -> Array:
	var spec: Dictionary = (doc()["kinds"] as Dictionary)[String(e["kind"])]
	var kinds: Dictionary = (d.get("chronicle", {}) as Dictionary).duplicate()
	kinds["errand"] = spec
	var rec := RoadParties.chronicle_rec({"chronicle": kinds}, {"id": int(e["id"]), "kind": "errand", "origin": int(e["place"]), "destination": int(rt["to"]),
		"troops": 2 + int(e["id"]) % 4}, float(int(e["day"]) * DAY + int(doc().get("from_h", 6)) * 60), names)
	rec["prop"] = String(spec.get("prop", ""))
	rec["errand"] = String(e["kind"])
	rec["who"] = who
	rec["over"] = bool(e["over"])
	return RoadRoutes.on_roads(rt, rec)


## Metres it has behind it at valley minute `T`.
static func gone_m(d: Dictionary, e: Dictionary, T: float) -> float:
	var spec: Dictionary = (doc()["kinds"] as Dictionary)[String(e["kind"])]
	return RoadLifeMix.m_per_game_min(float(spec["speed_mps"])) * RoadParties.moving_min(d, float(int(e["day"]) * DAY + int(doc().get("from_h", 6)) * 60), T, true, false, [], 0.0)


## {errand id: its records} of all that are on the roads at `T`. `who_of`: Callable(person id) -> name. `kept`: the caller's own, {day: [errand,
## way]}: choosing one reads all the Chronicle's matters (2 ms), so it is done once; whether the matter is closed is asked each time.
static func under_way(ch: Object, d: Dictionary, net: Dictionary, vox: Dictionary, home: Vector2, names: Dictionary, seed_val: int, T: float, who_of: Callable, kept := {}) -> Dictionary:
	var out := {}
	var today := floori(T / float(DAY))
	for day in range(maxi(0, today - int(doc().get("days_on_road", 5)) + 1), today + 1):
		if T < float(day * DAY + int(doc().get("from_h", 6)) * 60):
			continue
		if not kept.has(day):
			var made := of_day(ch, net.get("sids", {}), vox, home, seed_val, day)
			kept[day] = [made, way_of(made, net, vox, home, seed_val) if not made.is_empty() else {}]
			kept.erase(day - 10)
		var e: Dictionary = kept[day][0]
		var rt: Dictionary = kept[day][1]
		if rt.is_empty() or gone_m(d, e, T) >= RoadRoutes.length(rt["way"]):
			continue
		e["over"] = String((ch.call(&"situation", int(e["sit"])) as Dictionary).get("state_token", "open")) != "open"
		out[int(e["id"])] = party(d, e, rt, names, who_of.call(int(e["who"])))
	return out
