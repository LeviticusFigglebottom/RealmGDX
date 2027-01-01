class_name RiotCrew
extends RefCounted
## Cloud PR (SIM_CONTRACT 20.27, 20.28): who stands before the granary while a town has risen for bread, and where. Ten to fourteen of its people
## in a half ring before the door, nobody taken from a watch or an inn's counter; three of the watch between them and it, their backs to the
## boards. The same ones all three days, by the event's own number. Beside WorksCrew: the same shape goes into SettlementCrowd.set_to_work, with
## `yaws` (the watch looks the other way) and no tools. Pure. Numbers: data/themes/<theme>/towns/riot.json `crew`.

const RISEN := "riot"              # the crew's `work`


## Whether `working` is people who stand before a door, and nobody at the crown's works.
static func is_crowd(working: Dictionary) -> bool:
	return String(working.get("work", "")) in [RISEN, TownTrial.BENCH]


static func rules() -> Dictionary:
	return (ThemeData.table("towns/riot.json") as Dictionary).get("crew", {})


## The crew of the rising `eid` in the town `rec`; {} where the theme has no words for it. `but`: nobody of this first name, whoever speaks for them has it.
static func of(rec: Dictionary, cast: Dictionary, ctx: Dictionary, eid: int, seed: int, but := "") -> Dictionary:
	var ru := rules()
	if ru.is_empty():
		return {}
	var pl := place(rec)
	var folk := people(rec, cast, ctx, eid, seed, but)
	var guard: Array = folk["watch"]
	var crowd: Array = folk["crowd"]
	var out := {"id": "riot:%d" % eid, "work": RISEN, "at": pl["at"], "face": pl["face"], "stands": [], "yaws": [], "tools": [""], "who": {}, "watch": [], "speaker": "", "next": folk["next"]}
	for part: Array in [[guard, pl["watch"], pl["face"]], [crowd, pl["crowd"], -(pl["face"] as Vector2)]]:
		for k in mini((part[0] as Array).size(), (part[1] as Array).size()):
			var d: Vector2 = part[2]
			out["who"][part[0][k]] = (ru["hours"] as Array).map(func(h: Array) -> Array: return [int(h[0]), int(h[1]), WorksCrew.KIND, str((out["stands"] as Array).size())])
			(out["stands"] as Array).append(part[1][k])
			(out["yaws"] as Array).append(atan2(d.x, d.y))
	out["watch"] = guard.slice(0, (pl["watch"] as Array).size())
	out["speaker"] = String(crowd[0]) if not crowd.is_empty() else ""
	return out


## Who goes: whoever lives nearest to it, `from_m` for one step; who has a trade half a step later. (By lot alone eleven of fourteen in a
## city were still on their way there at half past nine: one walks at one's own pace, and the hours go by faster.)
static func people(rec: Dictionary, cast: Dictionary, ctx: Dictionary, eid: int, seed: int, but := "") -> Dictionary:
	var ru := rules()
	var ent := RealmRng.hash_string(String(rec["id"])) % 100000
	var by: Vector2 = place(rec)["at"]
	var homes := {}
	for b: Dictionary in rec.get("buildings", []):
		homes[String(b["id"])] = b["pos"]
	var guard: Array = []
	var can: Array = []
	var residents: Array = cast.get("residents", [])
	for ri in residents.size():
		var r: Dictionary = residents[ri]
		var draw := (homes.get(String(r.get("home", "")), by) as Vector2).distance_to(by) / float(ru["from_m"]) + 0.3 * RealmRng.draw_f01(seed, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, WorksCrew.LOT, eid & 0x7FFFFFFF)
		if r.has("watch"):
			guard.append([draw, String(r["id"])])
		elif String(r.get("age_band", "")) in (ru["ages"] as Array) and not r.has("visitor") and String(r.get("role", "")) != "innkeep" and int(r.get("person", 0)) == 0 \
				and (but == "" or String(r.get("name", "")).get_slice(" ", 0) != but):
			can.append([draw + (0.0 if CityDay.work_of(r, ctx) == "" else 0.5), String(r["id"])])      # who has a trade comes when there are too few without
	guard.sort()
	can.sort()
	var n: Array = ru["people"]
	var n_ := int(n[0]) + posmod(eid, int(n[1]) - int(n[0]) + 1)
	return {"next": can.slice(n_, n_ * 2).map(func(c: Array) -> String: return c[1]), "watch": guard.slice(0, int(ru["watch"])).map(func(c: Array) -> String: return c[1]),
		"crowd": can.slice(0, n_).map(func(c: Array) -> String: return c[1])}


## {at (the door), face (out of it), watch [three], crowd [fourteen]}: before the granary; where the town has none, before its first house of work, else on its square.
static func place(rec: Dictionary) -> Dictionary:
	var b := WorksCrew._granary(rec)
	var at: Vector2 = b["door"] if not b.is_empty() else rec["pos"]
	var o := at - (b["pos"] as Vector2) if not b.is_empty() else Vector2(0, 1)
	o = o.normalized() if o.length() > 0.01 else Vector2(0, 1)
	var side := Vector2(-o.y, o.x)
	var guard: Array = []
	for lat: float in [0.0, 1.3, -1.3]:
		guard.append(at + o * 1.5 + side * lat)
	var crowd: Array = []
	for row in 7:                              # further back, and to the sides, where houses stand opposite
		for k in 7 + 2 * (row / 2):
			var lat := ceilf(k / 2.0) * (1.0 if k % 2 == 1 else -1.0) * 1.25 + (0.6 if row % 2 == 1 else 0.0)
			var p := at + o * (4.0 + 1.3 * row - absf(lat) * 0.18) + side * lat
			if WorksCrew._free(rec, p, 0.45):
				crowd.append(p)
	var most := int((rules()["people"] as Array)[1])
	if crowd.size() < most:                    # a granary with houses all round it: wherever there is room near its door, the nearest first
		var more: Array = []
		for i in range(-11, 12):
			for k in range(0, 12):
				var p := at + side * (1.25 * i) + o * (4.0 + 1.25 * k)
				if p.distance_to(at) < 16.0 and WorksCrew._free(rec, p, 0.45) and crowd.all(func(c: Vector2) -> bool: return c.distance_to(p) > 1.2):
					more.append([p.distance_to(at), i, k, p])
		more.sort()
		for m: Array in more:
			if crowd.size() < most and crowd.all(func(c: Vector2) -> bool: return c.distance_to(m[3]) > 1.2):
				crowd.append(m[3])
	return {"at": at, "face": o, "watch": guard, "crowd": crowd.slice(0, most)}
