class_name CampRounds
extends RefCounted
## Cloud WE, ledger row A115: the camp of felt tents moves with the season. A camp of the country has its own two or three grounds
## (docs/cloud/we/camp.md): the one it was planned on for spring and autumn, a high and open one for summer, a low one in the lee, near
## water, for winter. Which it stands on is a pure function of the plan and the calendar: before light on a season's first day it
## strikes its tents. Where it stood lies a trodden ring with cold hearths, and the tracks there say where it went.
## `plan` is asked once a design (WildCountry's rows), `as_of` once a day (ValleyPlaces.ensure_plan). Worldgen's own grounds
## (`grounds` in its row, PLACES_GROUND.md: [{pos, y, yaw, way, season: summer | between | winter}]) are taken before any found here.

const KIND := "nomad_camp"
const OLD := "site:camp_ground"           # a ground it is not on now (nature_acts.json)
const NEAR_M := 300.0
const FAR_M := 850.0
const APART_M := 260.0                    # its grounds lie so far from one another
const ROOM_M := 120.0                     # and so far from any other place
const LEE_M := 90.0
const TRIES := 72
const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]


## Gives every camp in `list` its `rounds`: [{pos: Vector3, seasons: [..]}], the first the one it was planned on. Pure of the design.
static func plan(world_seed: int, t: WildCountry.CountryTerrain, wc: WildCountry, list: Array) -> void:
	var _qt := ValleyLife.QB()
	plan_q114(world_seed, t, wc, list)
	ValleyLife.QE("camp_rounds.plan", _qt)


static func plan_q114(world_seed: int, t: WildCountry.CountryTerrain, wc: WildCountry, list: Array) -> void:
	for r: Dictionary in list:
		if String(r["poi"]) != KIND or r.has("rounds"):
			continue
		var given: Array = r.get("grounds", [])
		r["rounds"] = _given(given) if not given.is_empty() else _find(world_seed, t, wc, list, r)


static func _given(rows: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _given_q114(rows)
	ValleyLife.QE("camp_rounds._given", _qt)
	return _qr


static func _given_q114(rows: Array) -> Array:
	var out: Array = []
	for g: Dictionary in rows:
		var p: Variant = g["pos"]
		var at := Vector3((p as Vector2).x, float(g.get("y", 0.0)), (p as Vector2).y) if p is Vector2 else p as Vector3
		var se := String(g.get("season", ""))
		out.append({"pos": at, "ground": g, "seasons": ["spring", "autumn"] if se == "between" else [se]})
	# With no ground between the two, they come up to the summer's in spring and go down to the winter's in autumn.
	for need: Array in [["spring", "summer"], ["autumn", "winter"]]:
		if not out.any(func(o: Dictionary) -> bool: return String(need[0]) in (o["seasons"] as Array)):
			for o: Dictionary in out:
				if String(need[1]) in (o["seasons"] as Array):
					(o["seasons"] as Array).append(String(need[0]))
	return out


static func _find(world_seed: int, t: WildCountry.CountryTerrain, wc: WildCountry, list: Array, r: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _find_q114(world_seed, t, wc, list, r)
	ValleyLife.QE("camp_rounds._find", _qt)
	return _qr


static func _find_q114(world_seed: int, t: WildCountry.CountryTerrain, wc: WildCountry, list: Array, r: Dictionary) -> Array:
	var home: Vector3 = r["pos"]
	var key := RealmRng.hash_string(String(r["id"])) & 0x7FFFFFFF
	var good: Array = []                                  # [pos, how high it stands over the land round it, metres to water]
	var land := t.biome(home.x, home.z)
	for n in TRIES:
		var a := TAU * (float(n) + RealmRng.draw_f01(world_seed, key, WildCountry.STREAM_PLACE, n * 2 + 1)) / float(TRIES) * 5.0
		var d := lerpf(NEAR_M, FAR_M, sqrt(RealmRng.draw_f01(world_seed, key, WildCountry.STREAM_PLACE, n * 2 + 2)))
		var p := Vector2(home.x + sin(a) * d, home.z + cos(a) * d)
		if wc.ground_ok(t, p.x, p.y) != "" or t.road_edge(p.x, p.y) < 14.0 or not WildCountry._apart(p, ROOM_M, list):
			continue
		var there := t.biome(p.x, p.y)
		if there != land and not wc.deck_of(there).any(func(e: Dictionary) -> bool: return String(e["poi"]) == KIND):
			continue                                      # they keep to the lands that feed horses
		var y := t.height(p.x, p.y)
		var round_it := 0.0
		var steep := 0.0
		for k in 8:
			var o := Vector2.from_angle(TAU * float(k) / 8.0)
			round_it += t.height(p.x + o.x * LEE_M, p.y + o.y * LEE_M) / 8.0
			steep = maxf(steep, absf(t.height(p.x + o.x * 15.0, p.y + o.y * 14.0) - y))
		if steep > 2.2:
			continue
		good.append([Vector3(p.x, y, p.y), y - round_it, t.river_edge(p.x, p.y)])
	var low := _best(good, [home], func(g: Array) -> float: return -float(g[1]) - 0.02 * maxf(float(g[2]) - 40.0, 0.0) - 0.15 * (g[0] as Vector3).y)
	var high := _best(good, [home] + ([low] if low.is_finite() else []), func(g: Array) -> float: return float(g[1]) + 0.05 * (g[0] as Vector3).y)
	var out: Array = [{"pos": home, "seasons": ["spring", "autumn"] + ([] if low.is_finite() else ["winter"]) + ([] if high.is_finite() else ["summer"])}]
	if low.is_finite():
		out.append({"pos": low, "seasons": ["winter"]})
	if high.is_finite():
		out.append({"pos": high, "seasons": ["summer"]})
	return out


static func _best(good: Array, away: Array, worth: Callable) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _best_q114(good, away, worth)
	ValleyLife.QE("camp_rounds._best", _qt)
	return _qr


static func _best_q114(good: Array, away: Array, worth: Callable) -> Vector3:
	var best := Vector3.INF
	var top := -INF
	for g: Array in good:
		var at: Vector3 = g[0]
		if away.any(func(o: Vector3) -> bool: return Vector2(at.x - o.x, at.z - o.z).length() < APART_M):
			continue
		var w := float(worth.call(g))
		if w > top:
			top = w
			best = at
	return best


## Every ground of every camp as if a camp stood on each: the woods keep off them all.
static func all_grounds(list: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = all_grounds_q114(list)
	ValleyLife.QE("camp_rounds.all_grounds", _qt)
	return _qr


static func all_grounds_q114(list: Array) -> Array:
	var out: Array = list.duplicate()
	for r: Dictionary in list:
		var rs: Array = r.get("rounds", [])
		for i in range(1, rs.size()):
			var q := r.duplicate()
			q["pos"] = rs[i]["pos"]
			q["id"] = ground_id(String(r["id"]), i)
			out.append(q)
	return out


static func ground_id(camp: String, i: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = ground_id_q114(camp, i)
	ValleyLife.QE("camp_rounds.ground_id", _qt)
	return _qr


static func ground_id_q114(camp: String, i: int) -> String:
	return "%s:ground:%d" % [camp, i]


## Which of its grounds a camp stands on in `season` (0 when none is for it).
static func at_in(r: Dictionary, season: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = at_in_q114(r, season)
	ValleyLife.QE("camp_rounds.at_in", _qt)
	return _qr


static func at_in_q114(r: Dictionary, season: String) -> int:
	var rs: Array = r.get("rounds", [])
	for i in rs.size():
		if season in (rs[i]["seasons"] as Array):
			return i
	return 0


## The country's rows as they lie in `season`: each camp where it stands, under its own id, and its other grounds as what is left of it.
static func as_of(list: Array, season: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = as_of_q114(list, season)
	ValleyLife.QE("camp_rounds.as_of", _qt)
	return _qr


static func as_of_q114(list: Array, season: String) -> Array:
	var out: Array = []
	for r: Dictionary in list:
		var rs: Array = r.get("rounds", [])
		if rs.size() < 2:
			out.append(r)
			continue
		var now := at_in(r, season)
		for i in rs.size():
			var q := r.duplicate()
			q["pos"] = rs[i]["pos"]
			if (rs[i] as Dictionary).has("ground"):
				q["ground"] = rs[i]["ground"]
			elif i > 0:
				q.erase("ground")
			q["round"] = i
			if i != now:
				q["poi"] = OLD
				q["id"] = ground_id(String(r["id"]), i)
				q["camp"] = String(r["id"])
			out.append(q)
	return out


# ------------------------------------------------------------------ what is said of it

static func words() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = words_q114()
	ValleyLife.QE("camp_rounds.words", _qt)
	return _qr


static func words_q114() -> Dictionary:
	return PoiSky.data().get("camp", {})


## North, north-east and so on, from `a` to `b`, and how far in words.
static func way(a: Vector3, b: Vector3, dirs: Array) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = way_q114(a, b, dirs)
	ValleyLife.QE("camp_rounds.way", _qt)
	return _qr


static func way_q114(a: Vector3, b: Vector3, dirs: Array) -> Dictionary:
	var v := Vector2(b.x - a.x, b.z - a.z)
	var i := posmod(roundi(atan2(v.x, -v.y) / (TAU / 8.0)), 8)
	return {"dir": String(dirs[i]) if dirs.size() == 8 else "", "dist": int(roundf(v.length() / 50.0) * 50.0)}


## What the tracks at an old ground say: where the camp stands now.
static func tracks(old: Dictionary, camp: Dictionary, dirs: Array) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = tracks_q114(old, camp, dirs)
	ValleyLife.QE("camp_rounds.tracks", _qt)
	return _qr


static func tracks_q114(old: Dictionary, camp: Dictionary, dirs: Array) -> String:
	return String(words()["tracks"]).format(way(old["pos"], camp["pos"], dirs))


## What they answer in the camp who is asked for news: where they go next, and when.
static func next(camp: Dictionary, season: String, dirs: Array) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = next_q114(camp, season, dirs)
	ValleyLife.QE("camp_rounds.next", _qt)
	return _qr


static func next_q114(camp: Dictionary, season: String, dirs: Array) -> String:
	var rs: Array = camp.get("rounds", [])
	var here := at_in(camp, season)
	for n in range(1, 4):
		var se := SEASONS[(SEASONS.find(season) + n) % 4]
		var to := at_in(camp, se)
		if to != here:
			var w := way(rs[here]["pos"], rs[to]["pos"], dirs)
			w["season"] = se
			return String(words()["next"]).format(w)
	return ""


## What a traveller on the road says of the nearest camp to `from`, for whoever has seen one and does not know that it moved.
static func heard(from: Vector3, camp: Dictionary, dirs: Array) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = heard_q114(from, camp, dirs)
	ValleyLife.QE("camp_rounds.heard", _qt)
	return _qr


static func heard_q114(from: Vector3, camp: Dictionary, dirs: Array) -> String:
	return String(words()["heard"]).format(way(from, camp["pos"], dirs))
