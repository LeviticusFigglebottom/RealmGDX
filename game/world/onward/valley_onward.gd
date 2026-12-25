class_name ValleyOnward
extends RefCounted
## Cloud Y, the land calls him onward (docs/cloud/y/ONWARD.md): the ValleyLife provider "onward". From the second day on,
## one short thread at a time begins by a road near the player (a cut satchel, a bitten man, small footprints, a light on
## the hill), leads to a place he has not found, changes something, and the day after somebody in town says so and points on.
## The threads and every word are data (data/surfacing/onward.json, OnwardThreads); what he has met is OnwardLog's (saved,
## per slot). Nothing of its own besides: places are ValleyPlaces', effects WildEncounters.apply_effects', the danger a
## choice leaves on the road is a hook to the encounter director, words in the town go through ValleyTalk.
##
## Per LivingValley, for its own player slot (lv.local_slot). No RNG of its own: the world's seed picks order and names.
## Only at home: in another town (the country off builds it on the same ground) nobody of these stands about.

const PROVIDER := "onward"
const CAND := "onward:"
const TICK_S := 0.5
const TICKS_PER_DAY := 1440
const TREE_CELL_M := 4.0
const LATER_REACH_M := 2.8
const TEASE_AGAIN_DAYS := 4        # the town speaks of the same thing by the road again after so long, not every day

var last_outcome: Dictionary = {}
var toast_log: Array[String] = []

var _acc := 0.0
var _lv: Node = null
var _card: InteractionCardPresenter = null
var _open: Dictionary = {}          # {id, later: bool} of the card that is up
var _bodies: StandIns = null
var _body_key := ""
var _beacon: Node3D = null          # the light at the place a thread leads to (its data's "beacon")


# ------------------------------------------------------------------ readers

static func _session(lv: Node) -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q110(lv)
	ValleyLife.QE("valley_onward._session", _qt)
	return _qr


static func _session_q110(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q110(lv)
	ValleyLife.QE("valley_onward._slot", _qt)
	return _qr


static func _slot_q110(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func _seed(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _seed_q110(lv)
	ValleyLife.QE("valley_onward._seed", _qt)
	return _qr


static func _seed_q110(lv: Node) -> int:
	return int(_session(lv).world_seed)


static func _places(lv: Node) -> ValleyPlaces:
	var _qt := ValleyLife.QB()
	var _qr: ValleyPlaces = _places_q110(lv)
	ValleyLife.QE("valley_onward._places", _qt)
	return _qr


static func _places_q110(lv: Node) -> ValleyPlaces:
	return ValleyLife.of(lv).provider("places") as ValleyPlaces


static func _wild(lv: Node) -> WildEncounters:
	var _qt := ValleyLife.QB()
	var _qr: WildEncounters = _wild_q110(lv)
	ValleyLife.QE("valley_onward._wild", _qt)
	return _qr


static func _wild_q110(lv: Node) -> WildEncounters:
	return ValleyLife.of(lv).provider("wild") as WildEncounters


static func _pos(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _pos_q110(lv)
	ValleyLife.QE("valley_onward._pos", _qt)
	return _qr


static func _pos_q110(lv: Node) -> Vector3:
	var a := lv.get(&"player_actor") as Node3D
	return a.global_position if a != null and is_instance_valid(a) else Vector3.INF


static func night(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = night_q110(lv)
	ValleyLife.QE("valley_onward.night", _qt)
	return _qr


static func night_q110(lv: Node) -> bool:
	var h := WildEncounters.hour_of(lv)
	return h < 5.0 or h >= 20.0


static func _v3(lv: Node, cm: Variant) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _v3_q110(lv, cm)
	ValleyLife.QE("valley_onward._v3", _qt)
	return _qr


static func _v3_q110(lv: Node, cm: Variant) -> Vector3:
	if not (cm is Array) or (cm as Array).size() != 2:
		return Vector3.INF
	var x := float(cm[0]) / 100.0
	var z := float(cm[1]) / 100.0
	return Vector3(x, float((lv.get(&"world") as Object).call(&"ground_y_at", x, z)), z)


static func _cm(p: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _cm_q110(p)
	ValleyLife.QE("valley_onward._cm", _qt)
	return _qr


static func _cm_q110(p: Vector3) -> Array:
	return [roundi(p.x * 100.0), roundi(p.z * 100.0)]


static func _flat(a: Vector3, b: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _flat_q110(a, b)
	ValleyLife.QE("valley_onward._flat", _qt)
	return _qr


static func _flat_q110(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The slot's state, begun on its first sight of the valley. {} while there is nothing to keep it in.
func state(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = state_q110(lv)
	ValleyLife.QE("valley_onward.state", _qt)
	return _qr


func state_q110(lv: Node) -> Dictionary:
	var s := _session(lv)
	if s == null or s.chronicle == null:
		return {}
	var log := OnwardLog.of(s)
	if log == null:
		return {}
	var st := log.slot(_slot(lv))
	if int(st["first_day"]) < 0:
		st["first_day"] = ValleyPlaces.today(lv)
		st["home"] = str(int(s.active_settlement_id))
	return st


func at_home(lv: Node, st: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = at_home_q110(lv, st)
	ValleyLife.QE("valley_onward.at_home", _qt)
	return _qr


func at_home_q110(lv: Node, st: Dictionary) -> bool:
	return not st.is_empty() and str(int(_session(lv).active_settlement_id)) == String(st["home"])


func live(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = live_q110(lv)
	ValleyLife.QE("valley_onward.live", _qt)
	return _qr


func live_q110(lv: Node) -> Dictionary:
	var st := state(lv)
	var id := OnwardThreads.live_id(st.get("runs", {}))
	return {"id": id, "run": st["runs"][id]} if id != "" else {}


## Where the live thread's next meeting stands (Vector3.INF for none): tests and the QA driver walk there.
func spot_now(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = spot_now_q110(lv)
	ValleyLife.QE("valley_onward.spot_now", _qt)
	return _qr


func spot_now_q110(lv: Node) -> Vector3:
	var l := live(lv)
	if l.is_empty():
		return Vector3.INF
	return _v3(lv, l["run"]["start" if String(l["run"]["state"]) == "offer" else "spot"])


## The run whose teller stands in town now: {id, run, pos} or {}.
func teller(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = teller_q110(lv)
	ValleyLife.QE("valley_onward.teller", _qt)
	return _qr


func teller_q110(lv: Node) -> Dictionary:
	var st := state(lv)
	for id: Variant in (st.get("runs", {}) as Dictionary).keys():
		var run: Dictionary = st["runs"][id]
		var l: Dictionary = run.get("later", {})
		if String(l.get("state", "")) == "stand":
			return {"id": String(id), "run": run, "pos": _town_spot(lv, String(l["at"]))}
	return {}


static func _town_spot(lv: Node, at: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _town_spot_q110(lv, at)
	ValleyLife.QE("valley_onward._town_spot", _qt)
	return _qr


static func _town_spot_q110(lv: Node, at: String) -> Vector3:
	var p := ValleyStories.anchor_pos(at)
	return Vector3(p.x, float((lv.get(&"world") as Object).call(&"ground_y_at", p.x, p.z)), p.z)


func vars_of(lv: Node, id: String, run: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = vars_of_q110(lv, id, run)
	ValleyLife.QE("valley_onward.vars_of", _qt)
	return _qr


func vars_of_q110(lv: Node, id: String, run: Dictionary) -> Dictionary:
	var v := OnwardThreads.names_of(id, _seed(lv))
	var s := _session(lv)
	var pl: Dictionary = run.get("place", {})
	var title := String(pl.get("title", ""))
	v.merge({"home": String(s.settlement_name(String(state(lv)["home"]).to_int())), "place": title, "Place": WildPlaces.cap(title), "dist": str(pl.get("dist", "")),
		"dir": String(pl.get("dir", "")), "road": _road_name(String(run.get("road", ""))), "title": String(OnwardThreads.thread(id).get("title", ""))})
	v["next"] = ""
	return v


static func _road_name(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _road_name_q110(id)
	ValleyLife.QE("valley_onward._road_name", _qt)
	return _qr


static func _road_name_q110(id: String) -> String:
	var rn: Dictionary = WildEncounterDirector.doc().get("road_names", {})
	return String(rn.get(id, rn.get("", ""))) if id != "" else OnwardThreads.word("road")


var _facts: Dictionary = {}
var _facts_key := ""


## What kind of world it is today (WildWorldRead's own facts, read once a day): which threads are told here, and which first.
func world_facts(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = world_facts_q110(lv)
	ValleyLife.QE("valley_onward.world_facts", _qt)
	return _qr


func world_facts_q110(lv: Node) -> Dictionary:
	var w := _wild(lv)
	var key := "%d:%d:%d" % [_session(lv).get_instance_id(), _slot(lv), ValleyPlaces.today(lv)]
	if w != null and key != _facts_key:
		_facts_key = key
		_facts = w.read_world(lv, {})["facts"]
	return _facts


## What points on from here: the thread that waits, or the one that would come next.
func tease(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = tease_q110(lv)
	ValleyLife.QE("valley_onward.tease", _qt)
	return _qr


func tease_q110(lv: Node) -> String:
	var st := state(lv)
	var id := OnwardThreads.live_id(st["runs"])
	if id != "" and String((st["runs"][id] as Dictionary)["state"]) != "offer":
		return ""
	if id == "":
		id = OnwardThreads.next_id(st["runs"], _seed(lv), world_facts(lv))
	if id == "":
		return ""
	return WildPlaces.fill(String(OnwardThreads.thread(id).get("tease", "")), vars_of(lv, id, st["runs"].get(id, {})))


# ------------------------------------------------------------------ the days

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q110(lv, dt)
	ValleyLife.QE("valley_onward.on_valley_tick", _qt)


func on_valley_tick_q110(lv: Node, dt: float) -> void:
	_lv = lv
	_acc += dt
	if _acc < TICK_S:
		return
	_acc = 0.0
	var st := state(lv)
	if st.is_empty() or bool(lv.get(&"_in_dungeon")) or not _pos(lv).is_finite():
		return
	if at_home(lv, st):
		_lapse(lv, st)
		_tellers(lv, st)
		if OnwardThreads.may_begin(st, ValleyPlaces.today(lv), _seed(lv), world_facts(lv)) and _quiet_now(lv) and OneVoice.may(lv, "onward"):
			_begin(lv, st)
		_watch(lv, st)
	_sync_bodies(lv, st)
	_sync_beacon(lv, st)


## Nothing new while something else has him: an encounter on the road, an open card, a great story taken up today.
func _quiet_now(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _quiet_now_q110(lv)
	ValleyLife.QE("valley_onward._quiet_now", _qt)
	return _qr


func _quiet_now_q110(lv: Node) -> bool:
	if bool(lv.call(&"_is_any_modal_open")):
		return false
	var w := _wild(lv)
	if w != null and String(w.live_of(_slot(lv)).get("state", "")) in ["waiting", "fighting"]:
		return false
	var e := StoryEngine.of(_session(lv))
	if e != null:
		for r: Variant in e.runs(_slot(lv)).values():
			if String((r as Dictionary).get("state", "")) == "active" and int((r as Dictionary).get("started", -1)) == ValleyPlaces.today(lv):
				return false
	return true


func _begin(lv: Node, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_begin_q110(lv, st)
	ValleyLife.QE("valley_onward._begin", _qt)


func _begin_q110(lv: Node, st: Dictionary) -> void:
	var id := OnwardThreads.next_id(st["runs"], _seed(lv), world_facts(lv))
	var run := {"state": "offer", "day": ValleyPlaces.today(lv), "vars": {}, "seen": 0, "arrived": 0, "end": "", "end_day": -1}
	if not _set_down(lv, id, run):
		return
	st["runs"][id] = run
	st["begin_day"] = run["day"]


## Puts a thread's start by a road near the player and picks the place it leads to. False when the ground has no room.
func _set_down(lv: Node, id: String, run: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _set_down_q110(lv, id, run)
	ValleyLife.QE("valley_onward._set_down", _qt)
	return _qr


func _set_down_q110(lv: Node, id: String, run: Dictionary) -> bool:
	var pos := _pos(lv)
	var near := OnwardThreads.span("near_m", Vector2(22, 75))
	var runs: Dictionary = state(lv)["runs"]
	var was := {}                                         # another road than the threads before, where one is near enough
	for o: Variant in runs.keys():
		if String(o) != id:
			was[String((runs[o] as Dictionary).get("road", ""))] = true
	var best := nearest(_road_spots(lv), pos, near, was, _clear.bind(lv))
	if best.is_empty():
		return false
	if run.get("start", []) == _cm(best["pos"]):          # it waits there already: the place it leads to stays too
		return true
	var pl := _pick_place(lv, id, best["pos"])
	if pl.is_empty():
		return false
	run["road"] = String(best["road"])
	run["start"] = _cm(best["pos"])
	run["place"] = pl["place"]
	run["spot"] = _cm(pl["spot"])
	return true


## The clear spot (`clear`: a spot's position -> bool) nearest to `pos` and at least near.x from it; one further than near.y, or by a road
## in `was`, counts as near.y further. The ground is asked of the nearest first, so of a few of the hundreds: it was asked of every one
## that was nearer than those before it in the list, twice a second while he rode in the open country, up to 50 ms a time.
static func nearest(spots: Array, pos: Vector3, near: Vector2, was: Dictionary, clear: Callable) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = nearest_q110(spots, pos, near, was, clear)
	ValleyLife.QE("valley_onward.nearest", _qt)
	return _qr


static func nearest_q110(spots: Array, pos: Vector3, near: Vector2, was: Dictionary, clear: Callable) -> Dictionary:
	var score := PackedFloat64Array()
	for r: Dictionary in spots:
		var d := _flat(r["pos"], pos)
		score.append(INF if d < near.x else d + (near.y if was.has(String(r["road"])) or d > near.y else 0.0))
	while true:
		var i := -1
		for k in score.size():
			if score[k] < INF and (i < 0 or score[k] < score[i]):
				i = k
		if i < 0:
			break
		if bool(clear.call(spots[i]["pos"])):
			return spots[i]
		score[i] = INF
	return {}


var _spots_kept: Array = []
var _spots_key := 0

## Points beside the valley's roads, outside the town: [{pos, road}], kept while the roads are the same.
func _road_spots(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _road_spots_q110(lv)
	ValleyLife.QE("valley_onward._road_spots", _qt)
	return _qr


func _road_spots_q110(lv: Node) -> Array:
	var w := _wild(lv)
	var key := (w.roads(lv) if w != null else {}).hash()
	if key != _spots_key:
		_spots_kept = _road_spots_new(lv)
		_spots_key = key
	return _spots_kept


func _road_spots_new(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _road_spots_new_q110(lv)
	ValleyLife.QE("valley_onward._road_spots_new", _qt)
	return _qr


func _road_spots_new_q110(lv: Node) -> Array:
	var out: Array = []
	var town := OnwardThreads.span("town_m", Vector2(46, 205))
	var side := OnwardThreads.pacing("roadside_m", 2.4)
	var w := _wild(lv)
	var rds: Dictionary = w.roads(lv) if w != null else {}
	var rn: Dictionary = WildEncounterDirector.doc().get("road_names", {})
	for id: Variant in rds.keys():
		if not rn.has(String(id)):                        # the valley's own roads, which have a name
			continue
		var pts: PackedVector2Array = rds[id]["pts"]
		for i in range(1, pts.size()):
			var seg := pts[i] - pts[i - 1]
			var n := maxi(1, ceili(seg.length() / 8.0))
			var nrm := Vector2(-seg.y, seg.x).normalized()
			for k in n:
				var c := pts[i - 1] + seg * (float(k) / float(n))
				if c.length() < town.x or c.length() > town.y:
					continue
				for sd: float in [side, -side]:
					var q := c + nrm * sd
					out.append({"pos": Vector3(q.x, 0.0, q.y), "road": String(id)})
	return out


## Dry, level, open ground with nothing else to press near it.
func _clear(at: Vector3, lv: Node, near_place := "") -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _clear_q110(at, lv, near_place)
	ValleyLife.QE("valley_onward._clear", _qt)
	return _qr


func _clear_q110(at: Vector3, lv: Node, near_place := "") -> bool:
	var w: Object = lv.get(&"world")
	var ls: Object = w.get(&"landscape")
	if (ls.call(&"_query_river_info", at.x, at.z) as Vector2).x < 2.5 or not bool(ls.call(&"_is_building_clear", at.x, at.z)):
		return false
	var y := float(w.call(&"ground_y_at", at.x, at.z))
	for o: Vector2 in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
		if absf(float(w.call(&"ground_y_at", at.x + o.x, at.z + o.y)) - y) > 0.9:
			return false
	var ow: Variant = w.get(&"overworld")
	if ow is Object and is_instance_valid(ow) and (ow as Object).get(&"_tree_cells") is Dictionary:
		if ((ow as Object).get(&"_tree_cells") as Dictionary).has(Vector2i(floori(at.x / TREE_CELL_M), floori(at.z / TREE_CELL_M))):
			return false
	var a := lv.get(&"player_actor") as Node3D
	if a != null and a.is_inside_tree():
		var q := PhysicsShapeQueryParameters3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.6
		q.shape = sh
		q.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, y + 1.3, at.z))
		if a is CollisionObject3D:
			q.exclude = [(a as CollisionObject3D).get_rid()]
		if not a.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return false
	var room := OnwardThreads.pacing("clear_m", 9.0)
	var pl := _places(lv)
	for p: Dictionary in pl.plan_list:
		if String(p["id"]) != near_place and _flat(p["pos"], at) < pl.reach_of(String(p["id"])) + room * 0.5:
			return false
	for n: Dictionary in pl.nest_list:
		if _flat(n["pos"], at) < (OnwardThreads.pacing("nest_clear_m", 45.0) if String(n["kind"]) == "nest" else pl.reach_of(String(n["id"])) + 2.0):
			return false
	for k: Variant in StoryEngine.anchors().keys():
		if _flat(ValleyStories.anchor_pos(String(k)), at) < room:
			return false
	for r: Dictionary in WildPlaces.ValleyTerrain.new(ls).combat_rings():
		if _flat(r["center"], at) < float(r["radius"]) + 14.0:
			return false
	return true


## The place a thread leads to: one he has not found, of the kinds the thread fits (the first that fits best), and a clear
## spot beside its own point. {} when there is none.
func _pick_place(lv: Node, id: String, from: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _pick_place_q110(lv, id, from)
	ValleyLife.QE("valley_onward._pick_place", _qt)
	return _qr


func _pick_place_q110(lv: Node, id: String, from: Vector3) -> Dictionary:
	var pl := _places(lv)
	pl.ensure_plan(lv)
	var kinds: Array = OnwardThreads.thread(id).get("place", [])
	var high := float(OnwardThreads.thread(id).get("high", 0.0))     # a light wants a hill: so much a metre above the road
	var span := OnwardThreads.span("place_from_m", Vector2(55, 320))
	var used := {}
	var runs: Dictionary = state(lv)["runs"]
	for o: Variant in runs.keys():
		if String(o) != id:
			used[String(((runs[o] as Dictionary).get("place", {}) as Dictionary).get("id", ""))] = true
	var cands: Array = []
	for p: Dictionary in pl.plan_list:
		var pid := String(p["id"])
		var rec: Dictionary = pl.wp.places.get(String(p["poi"]), {})
		var k := kinds.find(String(rec.get("template", "")))
		var d := _flat(p["pos"], from)
		if k < 0 or d < span.x or d > span.y or used.has(pid) or String(p.get("source", "")) == WildCountry.SOURCE:
			continue
		var up := (float((p["pos"] as Vector3).y) - float((lv.get(&"world") as Object).call(&"ground_y_at", from.x, from.z))) * high
		cands.append([(1000 if pl.is_discovered(lv, pid) else 0) + k * 10 + d * 0.05 - up, pid, p, String(rec.get("title", pid))])
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (is_equal_approx(float(a[0]), float(b[0])) and String(a[1]) < String(b[1])))
	for c: Array in cands:
		var at: Vector3 = (c[2] as Dictionary)["pos"]
		var spot := _beside(lv, at, String(c[1]))
		if spot.is_finite():
			return {"place": {"id": String(c[1]), "title": String(c[3]), "dist": roundi(_flat(at, from) / 10.0) * 10, "dir": _dir(from, at)}, "spot": spot}
	return {}


## Kept for the day: it hangs on the place, not on where the thread begins.
var _beside_kept: Dictionary = {}       # place id -> [day, its point, spot]

func _beside(lv: Node, at: Vector3, pid: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _beside_q110(lv, at, pid)
	ValleyLife.QE("valley_onward._beside", _qt)
	return _qr


func _beside_q110(lv: Node, at: Vector3, pid: String) -> Vector3:
	var had: Array = _beside_kept.get(pid, [])
	if had.size() == 3 and int(had[0]) == ValleyPlaces.today(lv) and had[1] == at and (not (had[2] as Vector3).is_finite() or _clear(had[2], lv, pid)):
		return had[2]
	var spot := _beside_new(lv, at, pid)
	_beside_kept[pid] = [ValleyPlaces.today(lv), at, spot]
	return spot


func _beside_new(lv: Node, at: Vector3, pid: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _beside_new_q110(lv, at, pid)
	ValleyLife.QE("valley_onward._beside_new", _qt)
	return _qr


func _beside_new_q110(lv: Node, at: Vector3, pid: String) -> Vector3:
	var ring := OnwardThreads.span("place_ring_m", Vector2(4, 9))
	var home := atan2(-at.x, -at.z)                       # the town's side first: he comes from there
	for r: float in [ring.x, (ring.x + ring.y) * 0.5, ring.y]:
		for i in 12:
			var a := home + TAU / 12.0 * float((i + 1) / 2) * (1.0 if i % 2 else -1.0)
			var q := Vector3(at.x + sin(a) * r, 0.0, at.z + cos(a) * r)
			if _clear(q, lv, pid):
				return q
	return Vector3.INF


static func _dir(from: Vector3, to: Vector3) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _dir_q110(from, to)
	ValleyLife.QE("valley_onward._dir", _qt)
	return _qr


static func _dir_q110(from: Vector3, to: Vector3) -> String:
	var dirs: Array = (OnwardThreads.doc().get("words", {}) as Dictionary).get("dirs", [])
	return String(dirs[posmod(roundi(atan2(to.x - from.x, -(to.z - from.z)) / (TAU / 8.0)), 8)]) if dirs.size() == 8 else ""


## What the live thread does as he walks: a start nobody has seen comes along to where he is; one in sight is told in a
## line, once; so is the arrival at the place.
func _watch(lv: Node, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_watch_q110(lv, st)
	ValleyLife.QE("valley_onward._watch", _qt)


func _watch_q110(lv: Node, st: Dictionary) -> void:
	var id := OnwardThreads.live_id(st["runs"])
	if id == "":
		return
	var run: Dictionary = st["runs"][id]
	var pos := _pos(lv)
	var offer := String(run["state"]) == "offer"
	var at := _v3(lv, run["start" if offer else "spot"])
	var key := "seen" if offer else "arrived"
	if int(run[key]) != 0:
		return
	if offer and _flat(at, pos) > OnwardThreads.pacing("move_m", 85.0):
		if _quiet_now(lv):
			_set_down(lv, id, run)
		return
	if offer and not OneVoice.may(lv, "onward"):             # his own great line has him today: the thing by the road can wait
		return
	if not bool(_places(lv).sees(lv, at + Vector3(0.0, 0.6, 0.0), OnwardThreads.pacing("sight_m", 26.0))["seen"]):
		return
	run[key] = 1
	var v := vars_of(lv, id, run)
	WildEncounterLog.of(_session(lv)).hold(_slot(lv), OnwardThreads.pacing("quiet_s", 120.0))
	_toast(lv, WildPlaces.cap(WildPlaces.fill(String(OnwardThreads.at_hour(OnwardThreads.node_of(id, run, false), night(lv)).get("sign", "")), v)))
	if offer:
		st["sign_day"] = ValleyPlaces.today(lv)
		_pin(lv, at, WildPlaces.fill(OnwardThreads.word("pin_start"), v))


func _lapse(lv: Node, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_lapse_q110(lv, st)
	ValleyLife.QE("valley_onward._lapse", _qt)


func _lapse_q110(lv: Node, st: Dictionary) -> void:
	var id := OnwardThreads.live_id(st["runs"])
	if id == "" or String(_open.get("id", "")) == id:       # not under his hand
		return
	var run: Dictionary = st["runs"][id]
	var e := OnwardThreads.lapse_of(id, run, ValleyPlaces.today(lv))
	if e != "":
		_end(lv, id, run, e, "lapsed")


# ------------------------------------------------------------------ who tells of it

## The day after an end somebody of it stands in town, for some days or until they are heard.
func _tellers(lv: Node, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_tellers_q110(lv, st)
	ValleyLife.QE("valley_onward._tellers", _qt)


func _tellers_q110(lv: Node, st: Dictionary) -> void:
	var day := ValleyPlaces.today(lv)
	var standing := not teller(lv).is_empty()
	for id: Variant in (st["runs"] as Dictionary).keys():
		var run: Dictionary = st["runs"][id]
		var l: Dictionary = run.get("later", {})
		var since := day - int(run["end_day"])
		match String(l.get("state", "")):
			"wait":
				if since >= int(OnwardThreads.pacing("later_wait_days", 1.0)) and not standing:
					var at := _free_town_spot(lv)
					if at != "":
						l["state"] = "stand"
						l["at"] = at
						standing = true
			"stand":
				if since > int(OnwardThreads.pacing("later_days", 6.0)):
					l["state"] = "gone"


## A spot in town none of the great stories' people has today (the anchors are the stories').
func _free_town_spot(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _free_town_spot_q110(lv)
	ValleyLife.QE("valley_onward._free_town_spot", _qt)
	return _qr


func _free_town_spot_q110(lv: Node) -> String:
	var taken := {}
	var vs := ValleyLife.of(lv).provider("stories") as ValleyStories
	if vs != null:
		for s: Dictionary in vs.spots(lv):
			taken[String(s["at"])] = true
	for at: Variant in OnwardThreads.doc().get("later_spots", []):
		if not taken.has(String(at)):
			return String(at)
	return ""


## ValleyTalk._decorate hook: when a talk opens, the townsman may speak of a thread's end (one line a day), or of the thing
## that waits by the road.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_decorate_q110(talk, out, npc, opening)
	ValleyLife.QE("valley_onward.talk_decorate", _qt)
	return _qr


static func talk_decorate_q110(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var lv: Node = talk.get(&"host") as Node
	var self_o := ValleyLife.of(lv).provider(PROVIDER) as ValleyOnward if lv != null and opening else null
	if self_o == null or bool(out.get("closed", false)) or OneVoice.spoken(out):
		return out
	var t := self_o.town_line(lv)
	if t != "":
		var lines: Array = out.get("lines", [])
		lines.append({"who": npc, "text": t, "kind": "onward"})
		out["lines"] = lines
	return out


func town_line(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = town_line_q110(lv)
	ValleyLife.QE("valley_onward.town_line", _qt)
	return _qr


func town_line_q110(lv: Node) -> String:
	var st := state(lv)
	var day := ValleyPlaces.today(lv)
	if st.is_empty() or not at_home(lv, st) or int(st["told_day"]) == day:
		return ""
	var newest := ""
	for id: Variant in (st["runs"] as Dictionary).keys():
		var run: Dictionary = st["runs"][id]
		var since := day - int(run["end_day"])
		if String(run["end"]) != "" and since >= 1 and since <= int(OnwardThreads.pacing("talk_days", 5.0)) \
				and (newest == "" or int(run["end_day"]) > int(st["runs"][newest]["end_day"])):
			newest = String(id)
	var t := ""
	if newest != "":
		var run: Dictionary = st["runs"][newest]
		t = WildPlaces.fill(String(OnwardThreads.end_of(newest, String(run["end"])).get("talk", "")), vars_of(lv, newest, run))
	else:
		var l := live(lv)
		if not l.is_empty() and String(l["run"]["state"]) == "offer" and int(l["run"]["seen"]) == 0 and day >= int(l["run"].get("teased", -TEASE_AGAIN_DAYS)) + TEASE_AGAIN_DAYS:
			t = tease(lv)
			l["run"]["teased"] = day
	if t != "":
		st["told_day"] = day
	return t


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q110(lv, pos, _fwd)
	ValleyLife.QE("valley_onward.interact_candidates", _qt)
	return _qr


func interact_candidates_q110(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var st := state(lv)
	if st.is_empty() or not at_home(lv, st):
		return []
	var out: Array = []
	var bias := OnwardThreads.pacing("bias_deg", 30.0)
	var l := live(lv)
	if not l.is_empty():
		var at := spot_now(lv)
		var reach := OnwardThreads.pacing("reach_m", 3.2)
		if _flat(at, pos) <= reach:
			out.append({"id": CAND + String(l["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true, "bias_deg": bias})
	var t := teller(lv)
	if not t.is_empty() and _flat(t["pos"], pos) <= LATER_REACH_M:
		out.append({"id": CAND + "later:" + String(t["id"]), "pos": Vector3((t["pos"] as Vector3).x, pos.y, (t["pos"] as Vector3).z),
			"reach": LATER_REACH_M, "fixed": true, "bias_deg": bias})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q110(lv, t)
	ValleyLife.QE("valley_onward.interact_prompt", _qt)
	return _qr


func interact_prompt_q110(lv: Node, t: Dictionary) -> String:
	var id := String(t.get("id", "")).trim_prefix(CAND)
	var later := id.begins_with("later:")
	id = id.trim_prefix("later:")
	var run: Dictionary = state(lv)["runs"].get(id, {})
	if run.is_empty():
		return ""
	var v := vars_of(lv, id, run)
	var node := OnwardThreads.node_of(id, run, later)
	if later:
		v["who"] = String(v.get(String(node.get("who", "")), ""))
		return WildPlaces.fill(OnwardThreads.word("later_prompt"), v)
	return "[@interact] " + WildPlaces.fill(String(OnwardThreads.at_hour(node, night(lv)).get("prompt", "")), v)


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q110(lv, t)
	ValleyLife.QE("valley_onward.use_interact_target", _qt)
	return _qr


func use_interact_target_q110(lv: Node, t: Dictionary) -> bool:
	var id := String(t.get("id", "")).trim_prefix(CAND)
	var later := id.begins_with("later:")
	id = id.trim_prefix("later:")
	var run: Dictionary = state(lv)["runs"].get(id, {})
	if run.is_empty():
		return false
	run["seen" if String(run["state"]) == "offer" else "arrived"] = 1
	_open_card(lv, id, later)
	return true


# ------------------------------------------------------------------ the card

func _open_card(lv: Node, id: String, later: bool) -> void:
	var _qt := ValleyLife.QB()
	_open_card_q110(lv, id, later)
	ValleyLife.QE("valley_onward._open_card", _qt)


func _open_card_q110(lv: Node, id: String, later: bool) -> void:
	_lv = lv
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "OnwardCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(c: String) -> void: choose(_lv, c))
		_card.dismissed.connect(func() -> void: _open = {})
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_open = {"id": id, "later": later}
	var run: Dictionary = state(lv)["runs"][id]
	var node := OnwardThreads.at_hour(OnwardThreads.node_of(id, run, later), night(lv))
	var v := vars_of(lv, id, run)
	if later:
		v["next"] = tease(lv)
	var body := WildPlaces.fill(String(node.get("body", "")), v).strip_edges()
	for k: Variant in (node.get("body_if", {}) as Dictionary).keys():
		if int((run["vars"] as Dictionary).get(String(k), 0)) != 0:
			body += " " + WildPlaces.fill(String(node["body_if"][k]), v)
	var money := WildEncounters.money_of(_session(lv), _slot(lv))
	var choices: Array = []
	for c: Dictionary in node.get("choices", []):
		var why := OnwardThreads.barred(c, run["vars"], money)
		if why != "hidden":
			choices.append({"id": String(c["id"]), "text": WildPlaces.fill(String(c["label"]), v), "hint": WildPlaces.fill(String(c.get("hint", "")), v), "enabled": why == ""})
	choices.append({"id": "close", "text": OnwardThreads.word("leave"), "hint": "", "enabled": true})
	_present(lv, {"title": WildPlaces.fill(String(node.get("title", "")), v), "subtitle": String(v["title"]), "body": body,
		"facts": [{"k": OnwardThreads.word("fact_money"), "v": str(money)}], "choices": choices, "show_hints": true})


func _present(lv: Node, spec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_q110(lv, spec)
	ValleyLife.QE("valley_onward._present", _qt)


func _present_q110(lv: Node, spec: Dictionary) -> void:
	_card.present(spec)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


## The open card's answer (its button does this). Returns {ok, id, choice, end, text}.
func choose(lv: Node, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q110(lv, choice_id)
	ValleyLife.QE("valley_onward.choose", _qt)
	return _qr


func choose_q110(lv: Node, choice_id: String) -> Dictionary:
	if lv == null or not is_instance_valid(lv) or _open.is_empty():
		return {"ok": false}
	var id := String(_open["id"])
	var later := bool(_open["later"])
	if choice_id == "close" or bool(_open.get("told", false)):
		_open = {}
		_card.dismiss()
		return {"ok": true, "id": id, "choice": "close"}
	var run: Dictionary = state(lv)["runs"][id]
	var c := OnwardThreads.choice(OnwardThreads.node_of(id, run, later), choice_id)
	if c.is_empty() or OnwardThreads.barred(c, run["vars"], WildEncounters.money_of(_session(lv), _slot(lv))) != "":
		return {"ok": false, "id": id}
	var v := vars_of(lv, id, run)
	for k: Variant in (c.get("set", {}) as Dictionary).keys():
		run["vars"][String(k)] = int(c["set"][k])          # the data's JSON numbers are floats
	var pos := _pos(lv)
	var text := WildPlaces.fill(String(c.get("outcome", "")), v)
	var go := String(c.get("go", ""))
	var res := {"ok": true, "id": id, "choice": choice_id, "later": later, "end": ""}
	# The state first: the hours a choice takes run the Chronicle on, and nothing may lapse or save half done meanwhile.
	if later:
		run["later"]["state"] = "done"
		run["later"]["choice"] = choice_id
	elif go == "place":
		run["state"] = "open"
		run["open_day"] = ValleyPlaces.today(lv)
		_lead_on(lv, id, run, v)
	text += _apply(lv, id, run, c.get("eff", {}), pos)
	if go.begins_with("end:"):
		res["end"] = go.trim_prefix("end:")
		_end(lv, id, run, String(res["end"]), "done")
	elif later:
		_journal(lv, String(v["title"]), text)
	res["text"] = text
	last_outcome = res
	_open["told"] = true
	_present(lv, {"title": String(v["title"]), "body": text, "choices": [{"id": "close", "text": OnwardThreads.word("farewell"), "hint": "", "enabled": true}], "show_hints": true})
	return res


## The way to the place: a pin, and the thread in the journal's Active tab.
func _lead_on(lv: Node, id: String, run: Dictionary, v: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_lead_on_q110(lv, id, run, v)
	ValleyLife.QE("valley_onward._lead_on", _qt)


func _lead_on_q110(lv: Node, id: String, run: Dictionary, v: Dictionary) -> void:
	var pid := String(run["place"]["id"])
	var at := _places(lv).pos_of(lv, pid)
	_pin(lv, at if at.is_finite() else _v3(lv, run["spot"]), WildPlaces.fill(OnwardThreads.word("pin_place"), v))
	var s := _session(lv)
	var ql: Object = s.quest_log
	var lead := WildPlaces.fill(String(OnwardThreads.thread(id).get("lead", "")), v)
	if ql != null:
		var vv := v.duplicate()
		vv["lead"] = lead
		ql.call(&"accept_quest", _slot(lv), {"quest_id": CAND + id, "state": "active", "state_token": "open", "quest_kind": "onward",
			"settlement_id": int(s.active_settlement_id), "player_linked": true,
			"surfaces": {"title": String(v["title"]), "objective": WildPlaces.fill(OnwardThreads.word("objective"), vv), "journal_full": lead},
			"clock": {"days_remaining": int(OnwardThreads.pacing("open_days", 4.0))}}, _tick(lv))


static func _tick(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_q110(lv)
	ValleyLife.QE("valley_onward._tick", _qt)
	return _qr


static func _tick_q110(lv: Node) -> int:
	return int(_session(lv).chronicle.call(&"get_tick"))


## A thread ends: what it does to the world, the journal, and who will tell of it.
func _end(lv: Node, id: String, run: Dictionary, end: String, how: String) -> void:
	var _qt := ValleyLife.QB()
	_end_q110(lv, id, run, end, how)
	ValleyLife.QE("valley_onward._end", _qt)


func _end_q110(lv: Node, id: String, run: Dictionary, end: String, how: String) -> void:
	run["state"] = how
	run["end"] = end
	run["end_day"] = ValleyPlaces.today(lv)
	var e := OnwardThreads.end_of(id, end)
	if e.has("later"):
		run["later"] = {"state": "wait", "at": "", "choice": ""}
	_apply(lv, id, run, e.get("eff", {}), _pos(lv))
	var v := vars_of(lv, id, run)
	var note := WildPlaces.fill(String(e.get("note", "")), v)
	var ql: Object = _session(lv).quest_log
	var qid := CAND + id
	var known := ql != null and (ql.call(&"ensure_slot", _slot(lv))["accepted"] as Dictionary).has(qid)
	if known and how == "done":
		ql.call(&"complete_quest", _slot(lv), qid, _tick(lv), note)
	elif known:
		ql.call(&"mark_moot", _slot(lv), qid, _tick(lv), "", note)
	elif int(run["seen"]) != 0:                            # one he never saw leaves nothing in his journal
		_journal(lv, String(v["title"]), note)


# ------------------------------------------------------------------ what it does

## Carries out a choice's or an end's effects; returns the words they add to the card.
func _apply(lv: Node, id: String, run: Dictionary, eff: Dictionary, pos: Vector3) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _apply_q110(lv, id, run, eff, pos)
	ValleyLife.QE("valley_onward._apply", _qt)
	return _qr


func _apply_q110(lv: Node, id: String, run: Dictionary, eff: Dictionary, pos: Vector3) -> String:
	if eff.is_empty():
		return ""
	var said := ""
	var pl := _places(lv)
	var day := ValleyPlaces.today(lv)
	var plain := eff.duplicate()
	for k: String in ["boon", "reveal", "foe", "calm", "hp"]:
		plain.erase(k)
	if not plain.is_empty():
		_wild(lv).apply_effects(lv, _slot(lv), {"kind": PROVIDER + "_" + id, "vars": {}, "pos": pos}, "", plain)
	if eff.has("hp"):
		pl._heal(lv, float(eff["hp"]) / 100.0)
	if eff.has("boon"):
		var b: Dictionary = pl.store(lv).slot(_slot(lv))["boons"]
		var bid := String(eff["boon"]["id"])
		b[bid] = maxi(int(b.get(bid, -1)), day + int(eff["boon"]["days"]) - 1)
	if eff.has("foe"):
		run["foe_until"] = day + int(eff["foe"]["days"])
	if eff.has("calm"):
		run["foe_until"] = -1
	if eff.has("reveal"):
		var rs := pl.reveal_near(lv, pos, 10000.0, int(eff["reveal"]))
		if not rs.is_empty():
			said = " " + WildPlaces.fill(String((pl.wp.data.get("words", {}) as Dictionary).get("boon_reveal", "")), {"list": ValleyPlaces._titles(rs)})
	return said


## The danger an end left on the roads (the riders by the lamp, the dog in the hills): a hook for the director.
func encounter_hooks(lv: Node, _at: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = encounter_hooks_q110(lv, _at)
	ValleyLife.QE("valley_onward.encounter_hooks", _qt)
	return _qr


func encounter_hooks_q110(lv: Node, _at: Vector3) -> Array:
	var out: Array = []
	var st := state(lv)
	if st.is_empty() or not at_home(lv, st):
		return out
	for id: Variant in (st["runs"] as Dictionary).keys():
		var run: Dictionary = st["runs"][id]
		var foe: Dictionary = (OnwardThreads.end_of(String(id), String(run["end"])).get("eff", {}) as Dictionary).get("foe", {})
		if not foe.is_empty() and ValleyPlaces.today(lv) < int(run.get("foe_until", -1)):
			out.append({"kind": String(foe["kind"]), "weight": float(foe["weight"]), "source": PROVIDER, "ref": String(id), "facts": {}})
	return out


func on_encounter_outcome(lv: Node, hook: Dictionary, choice_id: String, outcome: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	on_encounter_outcome_q110(lv, hook, choice_id, outcome)
	ValleyLife.QE("valley_onward.on_encounter_outcome", _qt)


func on_encounter_outcome_q110(lv: Node, hook: Dictionary, choice_id: String, outcome: Dictionary) -> void:
	var run: Dictionary = state(lv)["runs"].get(String(hook.get("ref", "")), {})
	if not run.is_empty() and choice_id == "fight" and bool(outcome.get("won", true)):
		run["foe_until"] = -1


# ------------------------------------------------------------------ surfaces

func _pin(lv: Node, at: Vector3, label: String) -> void:
	var _qt := ValleyLife.QB()
	_pin_q110(lv, at, label)
	ValleyLife.QE("valley_onward._pin", _qt)


func _pin_q110(lv: Node, at: Vector3, label: String) -> void:
	var sf: Object = _session(lv).surfaces
	if sf != null:
		sf.call(&"submit", _slot(lv), &"add_map_pin", {"pos": Vector2i(roundi(at.x), roundi(at.z)), "label": label})
		sf.call(&"flush")


func _journal(lv: Node, title: String, body: String) -> void:
	var _qt := ValleyLife.QB()
	_journal_q110(lv, title, body)
	ValleyLife.QE("valley_onward._journal", _qt)


func _journal_q110(lv: Node, title: String, body: String) -> void:
	var sf: Object = _session(lv).surfaces
	if sf != null and body != "":
		sf.call(&"submit", _slot(lv), &"add_journal", {"kind": &"road", "title": title, "body": body})
		sf.call(&"flush")


func _toast(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q110(lv, text)
	ValleyLife.QE("valley_onward._toast", _qt)


func _toast_q110(lv: Node, text: String) -> void:
	toast_log.append(text)
	if toast_log.size() > 24:
		toast_log.remove_at(0)
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ who and what stands there (only with a display)

func _sync_bodies(lv: Node, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_sync_bodies_q110(lv, st)
	ValleyLife.QE("valley_onward._sync_bodies", _qt)


func _sync_bodies_q110(lv: Node, st: Dictionary) -> void:
	if not StandIns.shown():
		return
	var rows: Array = []
	if at_home(lv, st):
		var l := live(lv)
		if not l.is_empty():
			var nd := OnwardThreads.at_hour(OnwardThreads.node_of(String(l["id"]), l["run"], false), night(lv))
			rows.append([String(l["id"]) + String(l["run"]["state"]), nd.get("stand", {}), spot_now(lv)])
		var t := teller(lv)
		if not t.is_empty():
			rows.append([String(t["id"]) + "_later", OnwardThreads.node_of(String(t["id"]), t["run"], true).get("stand", {}), t["pos"]])
	var key := str(rows)
	if key == _body_key and (rows.is_empty() or (_bodies != null and is_instance_valid(_bodies))):
		return
	_body_key = key
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	_bodies = null
	if rows.is_empty():
		return
	_bodies = StandIns.make(lv, "Onward")
	var w: Object = lv.get(&"world")
	for r: Array in rows:
		var stand: Dictionary = r[1]
		var at: Vector3 = r[2]
		var face := StandIns.yaw_to(at, Vector3.ZERO)
		if stand.has("person"):
			_bodies.person(String(r[0]), stand["person"]["look"], StandIns.low_ground(w, at), face, &"idle_look", StringName(String(stand["person"].get("holds", ""))))
		if stand.has("beast"):
			var bp := at + (Vector3(cos(face), 0.0, -sin(face)) * 1.1 if stand.has("person") else Vector3.ZERO)
			_bodies.beast(String(stand["beast"]), StandIns.low_ground(w, bp), face)
		if stand.has("prop"):
			_bodies.prop(String(stand["prop"]), StandIns.low_ground(w, at, 0.2), face)


## A thread with a "beacon" shows its light at the place from the moment it is offered until it ends, after dark: a flame with
## its small pool of light, and a spark of one size on the screen, so that it is seen from the road. It burns, and goes dark
## while one counts to ten. The nodes are made without a display too (the test asks for them); nothing else reads them.
func _sync_beacon(lv: Node, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_sync_beacon_q110(lv, st)
	ValleyLife.QE("valley_onward._sync_beacon", _qt)


func _sync_beacon_q110(lv: Node, st: Dictionary) -> void:
	var l := live(lv) if at_home(lv, st) else {}
	var b: Dictionary = OnwardThreads.thread(String(l["id"])).get("beacon", {}) if not l.is_empty() else {}
	if b.is_empty() or not night(lv):
		if _beacon != null and is_instance_valid(_beacon):
			_beacon.queue_free()
		_beacon = null
		return
	var at := _v3(lv, l["run"]["spot"]) + Vector3(0.0, float(b.get("height", 0.9)), 0.0)
	if _beacon == null or not is_instance_valid(_beacon):
		_beacon = _make_beacon(b)
		lv.add_child(_beacon)
	_beacon.global_position = at
	var on := float(b.get("on_s", 12.0))
	_beacon.visible = fmod(Time.get_ticks_msec() / 1000.0, on + float(b.get("off_s", 10.0))) < on


static func _make_beacon(b: Dictionary) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _make_beacon_q110(b)
	ValleyLife.QE("valley_onward._make_beacon", _qt)
	return _qr


static func _make_beacon_q110(b: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "OnwardBeacon"
	var hue := Color(String(b["color"]))                    # the data says it: onward.json beacon
	var lamp := OmniLight3D.new()
	lamp.light_color = hue
	lamp.omni_range = float(b.get("range", 11.0))
	lamp.light_energy = float(b.get("energy", 2.2))
	root.add_child(lamp)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = hue
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.fixed_size = true                                  # the same on the screen from the road as from beside it
	mat.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * float(b.get("spark", 0.008))
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return root
