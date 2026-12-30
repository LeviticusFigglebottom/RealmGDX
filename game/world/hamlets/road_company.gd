class_name RoadCompany
extends RefCounted
## Cloud MQ: the one matter that meets him ON the road (docs/cloud/mq/HAMLETS.md; the lead, 25 December: "the long ways between villages,
## two minutes without a word"). Somebody of one village sits by the way to the next with something they were sent for, and does not go
## on. He can walk along with them: they go at his side by the road, wait when he stays behind, and speak on the way. The rest is a
## matter like any other of HamletBook (trade "road", its id "road_<hamlet he goes to>"), saved with them: people, ends, what stays.
##
## Where they are is the run's own: `path` [[x, z], ...] in centimetres and `hands.m`, the metres gone. The body is one of the road's
## parties (RoadLife.guests). Once a journey, by day, when a village's matter is behind him, for lv.local_slot.

const TRADE := "road"
const HID := "road_"
const SID := "hamlet_company"
const ON_ROAD_M := 9.0
const SHARES: Array[float] = [0.05, 0.27, 0.5, 0.73, 1.0]     # how much of the way is gone at each of the pieces

## Tests only: he is met nowhere.
static var planted_nobody := false
## Tests only: a road ends at its next crossing, as it was (in some worlds nobody was ever met).
static var planted_one_piece := false

var last_no := ""                     # why nobody was met at the last look (tests)
var _was: Array[Vector2] = []         # where he stood at the last looks, a second apart
var _m := -1.0                        # metres gone, finer than the save has it
var _yaw := 0.0


static func is_road(run: Dictionary) -> bool:
	return String(run.get("hid", "")).begins_with(HID)


## The run of the road's matter in the slot, {} for none yet.
static func run_in(b: HamletBook, slot: int) -> Dictionary:
	for h: String in b.runs(slot):
		if h.begins_with(HID):
			return b.runs(slot)[h]
	return {}


# ------------------------------------------------------------------ meeting them

## Once a second: whether somebody sits on the way ahead of him from here on.
func look(lv: Node, vh: ValleyHamlets, at: Vector2) -> void:
	_was.append(at)
	if _was.size() > 7:
		_was.pop_front()
	var b := ValleyHamlets.book(lv)
	var slot := ValleyHamlets._slot(lv)
	last_no = _why_not(lv, vh, b, slot, at)
	if last_no != "":
		return
	var found := way_ahead(lv, at, at - _was[0])
	if found.is_empty():
		last_no = "no village ahead on this road"
		return
	var ctx := ValleyHamlets.context(lv, String(found["hid"]))
	if ctx.is_empty():
		last_no = "no neighbour"
		return
	var path: PackedVector2Array = found["path"]
	var spot := path[0]
	ctx["hid"] = HID + String(found["hid"])
	ctx["trade"] = TRADE
	ctx["place"] = {"id": "road", "title": HamletBook.word("road_place", {"village": ctx["rec"]["name"]}), "pos": Vector3(spot.x, 0.0, spot.y)}
	var run := b.begin(slot, ctx)
	if run.is_empty():
		last_no = "nobody to send"
		return
	run["path"] = Array(path).map(func(q: Vector2) -> Array: return [roundi(q.x * 100.0), roundi(q.y * 100.0)])
	vh.log.append({"day": run["day"], "hid": run["hid"], "what": "seen", "matter": run["matter"]})


func _why_not(lv: Node, vh: ValleyHamlets, b: HamletBook, slot: int, at: Vector2) -> String:
	if planted_nobody or HamletBook.matter_of_trade(TRADE).is_empty():
		return "none"
	if not run_in(b, slot).is_empty():
		return "met"
	if vh._in != "" or at.distance_to(ValleyHamlets.HOME) < ValleyHamlets.HOME_M:
		return "in a village"
	if not b.runs(slot).values().any(func(r: Dictionary) -> bool: return HamletBook.over(r) and String(r["end"]) != HamletBook.LEFT):
		return "no matter behind him"
	var h := WildEncounters.hour_of(lv)
	if h < 8.0 or h > 17.0:
		return "not by day"
	if ValleyKeyGate.fight_on(lv) != &"":
		return "a fight"
	if _was.size() < 5 or _was[0].distance_to(at) < 12.0:
		return "he stands"
	return ""


## The road he goes along on to a village: {hid, path: the way from where somebody sits, some way ahead of him, to that village's
## entrance}. {} when this road leads to none, or it is too near or too far. A road is laid in pieces from crossing to crossing: it is
## followed over them to the nearest village, but whoever sits there sits before the next crossing, where he comes by whichever way he takes.
static func way_ahead(lv: Node, at: Vector2, going: Vector2) -> Dictionary:
	var dz: RegionDesign = lv.get(&"world").get(&"region").get(&"design")
	var ahead := HamletBook.rule("road_ahead_m")
	for id: Variant in dz.road_splines:
		var poly: PackedVector2Array = dz.road_splines[id]
		var near := -1
		for i in poly.size():
			if poly[i].distance_to(at) < (ON_ROAD_M if near < 0 else poly[near].distance_to(at)):
				near = i
		if near < 0:
			continue
		for step: int in [1, -1]:
			var on := near + step * 4
			if on < 0 or on >= poly.size() or (poly[on] - poly[near]).dot(going) <= 0.0:
				continue
			var found := _on_to(lv, dz.road_splines, [id], _piece(poly, near, step), 0.0)
			if not found.is_empty() and float(found["all"]) >= HamletBook.rule("road_from_m") and float(found["clear"]) >= ahead + 10.0:
				return {"hid": String((found["town"] as SettlementCrowd.Town).rec["hamlet_id"]), "path": _cut(found["way"], ahead, found["town"])}
	return {}


static func _piece(poly: PackedVector2Array, from: int, step: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var i := from
	while i >= 0 and i < poly.size():
		out.append(poly[i])
		i += step
	return out


## Along `piece` and over the crossings after it to the nearest village by road, `gone` metres being behind: {town, way, all (metres to it),
## clear (metres to the first crossing where the road parts)}, {} when there is none within road_to_m. `been`: the pieces walked already.
static func _on_to(lv: Node, roads: Dictionary, been: Array, piece: PackedVector2Array, gone: float) -> Dictionary:
	var way := PackedVector2Array()
	var m := gone
	for q: Vector2 in piece:
		if not way.is_empty():
			m += q.distance_to(way[way.size() - 1])
		if m > HamletBook.rule("road_to_m"):
			return {}
		way.append(q)
		var t := _village_at(lv, q)
		if t != null:
			return {"town": t, "way": way, "all": m, "clear": m}
	if planted_one_piece:
		return {}
	var best := {}
	var parts := 0
	for id: Variant in roads:
		var poly: PackedVector2Array = roads[id]
		if id in been or poly.size() < 2:
			continue
		for from: int in [0, poly.size() - 1]:
			if poly[from].distance_to(piece[piece.size() - 1]) > 1.0:
				continue
			parts += 1
			var on := _on_to(lv, roads, been + [id], _piece(poly, from, 1 if from == 0 else -1), m)
			if not on.is_empty() and (best.is_empty() or float(on["all"]) < float(best["all"])):
				best = on
			break
	if best.is_empty():
		return {}
	return {"town": best["town"], "way": way + (best["way"] as PackedVector2Array).slice(1), "all": best["all"], "clear": m if parts > 1 else best["clear"]}


## The village whose entrance or first houses are at `q`, null for none.
static func _village_at(lv: Node, q: Vector2) -> SettlementCrowd.Town:
	for t: SettlementCrowd.Town in SettlementTalk.crowd_of(lv).towns:
		if q.distance_to(t.rec["arrival"]) < 40.0 or q.distance_to(t.rec["pos"]) < float(t.rec["radius"]):
			return t
	return null


## The way from `from_m` on, a point every eight metres or so, as far as the village's first houses.
static func _cut(way: PackedVector2Array, from_m: float, t: SettlementCrowd.Town) -> PackedVector2Array:
	var out := PackedVector2Array([point(way, from_m)])
	var all := length_of(way)
	var m := from_m + 8.0
	while m < all:
		var q := point(way, m)
		out.append(q)
		if q.distance_to(t.rec["pos"]) < float(t.rec["radius"]) - 8.0:
			break
		m += 8.0
	return out


static func length_of(way: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, way.size()):
		l += way[i].distance_to(way[i - 1])
	return l


static func point(way: PackedVector2Array, m: float) -> Vector2:
	for i in range(1, way.size()):
		var d := way[i].distance_to(way[i - 1])
		if m <= d or i == way.size() - 1:
			return way[i - 1].lerp(way[i], clampf(m / maxf(d, 0.01), 0.0, 1.0))
		m -= d
	return way[0]


static func path_of(run: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Array in run.get("path", []):
		out.append(Vector2(float(q[0]), float(q[1])) / 100.0)
	return out


# ------------------------------------------------------------------ on the way

## Whether they walk with him now.
static func walks(run: Dictionary) -> bool:
	return bool(HamletBook.hands(run).get("walk", false))


## Where they are: by the way, on it, or at the fence at its end. INF when they are in no such place.
static func stands_at(run: Dictionary) -> Vector2:
	if not is_road(run) or not HamletBook.open(run) or HamletBook.has(run, "alone"):
		return Vector2.INF
	var way := path_of(run)
	if way.is_empty():
		return Vector2.INF
	if walks(run):
		return point(way, float((run[HamletBook.HANDS] as Dictionary).get("m", 0)))
	return way[way.size() - 1] if HamletBook.has(run, "came") else way[0]


## Every frame: they go on while he is by, and say the next of their pieces where it is due; with the last the way is done.
func tick(lv: Node, vh: ValleyHamlets, hero: Vector2, dt: float) -> void:
	var run := run_in(ValleyHamlets.book(lv), ValleyHamlets._slot(lv))
	if run.is_empty() or not walks(run):
		_m = -1.0
		_show(lv, run, hero, false)
		return
	var h: Dictionary = run[HamletBook.HANDS]
	var way := path_of(run)
	var all := length_of(way)
	if _m < 0.0 or absf(_m - float(h.get("m", 0))) > 2.0:      # begun, or loaded
		_m = float(h.get("m", 0))
	var by: bool = point(way, _m).distance_to(hero) <= HamletBook.rule("walk_near_m") and not bool(lv.call(&"_is_any_modal_open"))
	if by:
		_m = minf(all, _m + HamletBook.rule("walk_mps") * dt)
		h["m"] = floori(_m)
		if _m >= all * SHARES[mini(int(h["done"]), SHARES.size() - 1)] - 0.01:
			vh.company_says(lv, run)
	_show(lv, run, hero, by)


## The body: a guest among the road's parties (RoadLife).
func _show(lv: Node, run: Dictionary, hero: Vector2, going: bool) -> void:
	var rl := ValleyLife.of(lv).provider("roadlife") as RoadLife
	if rl == null:
		return
	var at := stands_at(run) if not run.is_empty() else Vector2.INF
	if not at.is_finite() or at.distance_to(hero) > 220.0:
		rl.guests.erase(SID)
		return
	if walks(run) and _m >= 0.0:
		at = point(path_of(run), _m)
		var on := point(path_of(run), _m + 1.5)
		if on.distance_to(at) > 0.1:
			_yaw = atan2(on.x - at.x, on.y - at.y)
	var who: Dictionary = run["people"]["carrier"]
	var a := ValleyHamlets.agent(lv, String(who["key"]))
	var p: Dictionary = rl.guests.get_or_add(SID, {"sid": SID, "id": AiData.key_id(String(who["key"])) & 0xFFFF, "kind": "company", "people": 1, "names": [who["name"]], "role": "commoner", "prop": "sack"})
	if a != null and not p.has("look"):
		p["look"] = SettlementTalk.crowd_of(lv)._look_person(a)
	p["pos"] = ValleyHamlets._ground(lv, at)
	p["yaw"] = _yaw
	p["speed_mps"] = HamletBook.rule("walk_mps")
	p["state"] = "moving" if going else ("camp" if not walks(run) and not HamletBook.has(run, "came") else "halt")
