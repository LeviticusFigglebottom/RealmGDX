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
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


static func _seed(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(_session(lv).world_seed)


static func _places(lv: Node) -> ValleyPlaces:
	var zzt := Time.get_ticks_usec()
	return ValleyLife.of(lv).provider("places") as ValleyPlaces


static func _wild(lv: Node) -> WildEncounters:
	var zzt := Time.get_ticks_usec()
	return ValleyLife.of(lv).provider("wild") as WildEncounters


static func _pos(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pos:57")
	return a.global_position if a != null and is_instance_valid(a) else Vector3.INF


static func night(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var h := WildEncounters.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd night:62")
	return h < 5.0 or h >= 20.0


static func _v3(lv: Node, cm: Variant) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if not (cm is Array) or (cm as Array).size() != 2:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _v3:68")
	var x := float(cm[0]) / 100.0
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _v3:69")
	var z := float(cm[1]) / 100.0
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _v3:70")
	return Vector3(x, float((lv.get(&"world") as Object).call(&"ground_y_at", x, z)), z)


static func _cm(p: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	return [roundi(p.x * 100.0), roundi(p.z * 100.0)]


static func _flat(a: Vector3, b: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(a.x - b.x, a.z - b.z).length()


## The slot's state, begun on its first sight of the valley. {} while there is nothing to keep it in.
func state(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd state:84")
	if s == null or s.chronicle == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd state:86")
	var log := OnwardLog.of(s)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd state:87")
	if log == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd state:89")
	var st := log.slot(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd state:90")
	if int(st["first_day"]) < 0:
		st["first_day"] = ValleyPlaces.today(lv)
		st["home"] = str(int(s.active_settlement_id))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd state:93")
	return st


func at_home(lv: Node, st: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return not st.is_empty() and str(int(_session(lv).active_settlement_id)) == String(st["home"])


func live(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := state(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd live:102")
	var id := OnwardThreads.live_id(st.get("runs", {}))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd live:103")
	return {"id": id, "run": st["runs"][id]} if id != "" else {}


## Where the live thread's next meeting stands (Vector3.INF for none): tests and the QA driver walk there.
func spot_now(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var l := live(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd spot_now:109")
	if l.is_empty():
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_onward.gd spot_now:111")
	return _v3(lv, l["run"]["start" if String(l["run"]["state"]) == "offer" else "spot"])


## The run whose teller stands in town now: {id, run, pos} or {}.
func teller(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := state(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd teller:117")
	for id: Variant in (st.get("runs", {}) as Dictionary).keys():
		var run: Dictionary = st["runs"][id]
		var l: Dictionary = run.get("later", {})
		if String(l.get("state", "")) == "stand":
			return {"id": String(id), "run": run, "pos": _town_spot(lv, String(l["at"]))}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd teller:122")
	return {}


static func _town_spot(lv: Node, at: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p := ValleyStories.anchor_pos(at)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _town_spot:127")
	return Vector3(p.x, float((lv.get(&"world") as Object).call(&"ground_y_at", p.x, p.z)), p.z)


func vars_of(lv: Node, id: String, run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v := OnwardThreads.names_of(id, _seed(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd vars_of:132")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd vars_of:133")
	var pl: Dictionary = run.get("place", {})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd vars_of:134")
	var title := String(pl.get("title", ""))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd vars_of:135")
	v.merge({"home": String(s.settlement_name(String(state(lv)["home"]).to_int())), "place": title, "Place": WildPlaces.cap(title), "dist": str(pl.get("dist", "")),
		"dir": String(pl.get("dir", "")), "road": _road_name(String(run.get("road", ""))), "title": String(OnwardThreads.thread(id).get("title", ""))})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd vars_of:137")
	v["next"] = ""
	zzt = LoadTrace.zz(zzt, "valley_onward.gd vars_of:138")
	return v


static func _road_name(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var rn: Dictionary = WildEncounterDirector.doc().get("road_names", {})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_name:143")
	return String(rn.get(id, rn.get("", ""))) if id != "" else OnwardThreads.word("road")


var _facts: Dictionary = {}
var _facts_key := ""


## What kind of world it is today (WildWorldRead's own facts, read once a day): which threads are told here, and which first.
func world_facts(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := _wild(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd world_facts:153")
	var key := "%d:%d:%d" % [_session(lv).get_instance_id(), _slot(lv), ValleyPlaces.today(lv)]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd world_facts:154")
	if w != null and key != _facts_key:
		_facts_key = key
		_facts = w.read_world(lv, {})["facts"]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd world_facts:157")
	return _facts


## What points on from here: the thread that waits, or the one that would come next.
func tease(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var st := state(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd tease:163")
	var id := OnwardThreads.live_id(st["runs"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd tease:164")
	if id != "" and String((st["runs"][id] as Dictionary)["state"]) != "offer":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_onward.gd tease:166")
	if id == "":
		id = OnwardThreads.next_id(st["runs"], _seed(lv), world_facts(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd tease:168")
	if id == "":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_onward.gd tease:170")
	return WildPlaces.fill(String(OnwardThreads.thread(id).get("tease", "")), vars_of(lv, id, st["runs"].get(id, {})))


# ------------------------------------------------------------------ the days

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_onward.gd on_valley_tick:177")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_onward.gd on_valley_tick:178")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd on_valley_tick:180")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_onward.gd on_valley_tick:181")
	var st := state(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd on_valley_tick:182")
	if st.is_empty() or bool(lv.get(&"_in_dungeon")) or not _pos(lv).is_finite():
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd on_valley_tick:184")
	if at_home(lv, st):
		_lapse(lv, st)
		_tellers(lv, st)
		if OnwardThreads.may_begin(st, ValleyPlaces.today(lv), _seed(lv), world_facts(lv)) and _quiet_now(lv) and OneVoice.may(lv, "onward"):
			_begin(lv, st)
		_watch(lv, st)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd on_valley_tick:190")
	_sync_bodies(lv, st)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd on_valley_tick:191")
	_sync_beacon(lv, st)


## Nothing new while something else has him: an encounter on the road, an open card, a great story taken up today.
func _quiet_now(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if bool(lv.call(&"_is_any_modal_open")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _quiet_now:198")
	var w := _wild(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _quiet_now:199")
	if w != null and String(w.live_of(_slot(lv)).get("state", "")) in ["waiting", "fighting"]:
		return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _quiet_now:201")
	var e := StoryEngine.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _quiet_now:202")
	if e != null:
		for r: Variant in e.runs(_slot(lv)).values():
			if String((r as Dictionary).get("state", "")) == "active" and int((r as Dictionary).get("started", -1)) == ValleyPlaces.today(lv):
				return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _quiet_now:206")
	return true


func _begin(lv: Node, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var id := OnwardThreads.next_id(st["runs"], _seed(lv), world_facts(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _begin:211")
	var run := {"state": "offer", "day": ValleyPlaces.today(lv), "vars": {}, "seen": 0, "arrived": 0, "end": "", "end_day": -1}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _begin:212")
	if not _set_down(lv, id, run):
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _begin:214")
	st["runs"][id] = run
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _begin:215")
	st["begin_day"] = run["day"]


## Puts a thread's start by a road near the player and picks the place it leads to. False when the ground has no room.
func _set_down(lv: Node, id: String, run: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var pos := _pos(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:221")
	var near := OnwardThreads.span("near_m", Vector2(22, 75))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:222")
	var runs: Dictionary = state(lv)["runs"]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:223")
	var was := {}                                         # another road than the threads before, where one is near enough
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:224")
	for o: Variant in runs.keys():
		if String(o) != id:
			was[String((runs[o] as Dictionary).get("road", ""))] = true
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:227")
	var best := nearest(_road_spots(lv), pos, near, was, _clear.bind(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:228")
	if best.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:230")
	if run.get("start", []) == _cm(best["pos"]):          # it waits there already: the place it leads to stays too
		return true
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:232")
	var pl := _pick_place(lv, id, best["pos"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:233")
	if pl.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:235")
	run["road"] = String(best["road"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:236")
	run["start"] = _cm(best["pos"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:237")
	run["place"] = pl["place"]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:238")
	run["spot"] = _cm(pl["spot"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _set_down:239")
	return true


## The clear spot (`clear`: a spot's position -> bool) nearest to `pos` and at least near.x from it; one further than near.y, or by a road
## in `was`, counts as near.y further. The ground is asked of the nearest first, so of a few of the hundreds: it was asked of every one
## that was nearer than those before it in the list, twice a second while he rode in the open country, up to 50 ms a time.
static func nearest(spots: Array, pos: Vector3, near: Vector2, was: Dictionary, clear: Callable) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var score := PackedFloat64Array()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd nearest:247")
	for r: Dictionary in spots:
		var d := _flat(r["pos"], pos)
		score.append(INF if d < near.x else d + (near.y if was.has(String(r["road"])) or d > near.y else 0.0))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd nearest:250")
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
	zzt = LoadTrace.zz(zzt, "valley_onward.gd nearest:260")
	return {}


var _spots_kept: Array = []
var _spots_key := 0

## Points beside the valley's roads, outside the town: [{pos, road}], kept while the roads are the same.
func _road_spots(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var w := _wild(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots:269")
	var key := (w.roads(lv) if w != null else {}).hash()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots:270")
	if key != _spots_key:
		_spots_kept = _road_spots_new(lv)
		_spots_key = key
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots:273")
	return _spots_kept


func _road_spots_new(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots_new:278")
	var town := OnwardThreads.span("town_m", Vector2(46, 205))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots_new:279")
	var side := OnwardThreads.pacing("roadside_m", 2.4)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots_new:280")
	var w := _wild(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots_new:281")
	var rds: Dictionary = w.roads(lv) if w != null else {}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots_new:282")
	var rn: Dictionary = WildEncounterDirector.doc().get("road_names", {})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots_new:283")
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
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _road_spots_new:298")
	return out


## Dry, level, open ground with nothing else to press near it.
func _clear(at: Vector3, lv: Node, near_place := "") -> bool:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:304")
	var ls: Object = w.get(&"landscape")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:305")
	if (ls.call(&"_query_river_info", at.x, at.z) as Vector2).x < 2.5 or not bool(ls.call(&"_is_building_clear", at.x, at.z)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:307")
	var y := float(w.call(&"ground_y_at", at.x, at.z))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:308")
	for o: Vector2 in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
		if absf(float(w.call(&"ground_y_at", at.x + o.x, at.z + o.y)) - y) > 0.9:
			return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:311")
	var ow: Variant = w.get(&"overworld")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:312")
	if ow is Object and is_instance_valid(ow) and (ow as Object).get(&"_tree_cells") is Dictionary:
		if ((ow as Object).get(&"_tree_cells") as Dictionary).has(Vector2i(floori(at.x / TREE_CELL_M), floori(at.z / TREE_CELL_M))):
			return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:315")
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:316")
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
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:326")
	var room := OnwardThreads.pacing("clear_m", 9.0)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:327")
	var pl := _places(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:328")
	for p: Dictionary in pl.plan_list:
		if String(p["id"]) != near_place and _flat(p["pos"], at) < pl.reach_of(String(p["id"])) + room * 0.5:
			return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:331")
	for n: Dictionary in pl.nest_list:
		if _flat(n["pos"], at) < (OnwardThreads.pacing("nest_clear_m", 45.0) if String(n["kind"]) == "nest" else pl.reach_of(String(n["id"])) + 2.0):
			return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:334")
	for k: Variant in StoryEngine.anchors().keys():
		if _flat(ValleyStories.anchor_pos(String(k)), at) < room:
			return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:337")
	for r: Dictionary in WildPlaces.ValleyTerrain.new(ls).combat_rings():
		if _flat(r["center"], at) < float(r["radius"]) + 14.0:
			return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _clear:340")
	return true


## The place a thread leads to: one he has not found, of the kinds the thread fits (the first that fits best), and a clear
## spot beside its own point. {} when there is none.
func _pick_place(lv: Node, id: String, from: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pl := _places(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:347")
	pl.ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:348")
	var kinds: Array = OnwardThreads.thread(id).get("place", [])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:349")
	var high := float(OnwardThreads.thread(id).get("high", 0.0))     # a light wants a hill: so much a metre above the road
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:350")
	var span := OnwardThreads.span("place_from_m", Vector2(55, 320))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:351")
	var used := {}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:352")
	var runs: Dictionary = state(lv)["runs"]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:353")
	for o: Variant in runs.keys():
		if String(o) != id:
			used[String(((runs[o] as Dictionary).get("place", {}) as Dictionary).get("id", ""))] = true
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:356")
	var cands: Array = []
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:357")
	for p: Dictionary in pl.plan_list:
		var pid := String(p["id"])
		var rec: Dictionary = pl.wp.places.get(String(p["poi"]), {})
		var k := kinds.find(String(rec.get("template", "")))
		var d := _flat(p["pos"], from)
		if k < 0 or d < span.x or d > span.y or used.has(pid) or String(p.get("source", "")) == WildCountry.SOURCE:
			continue
		var up := (float((p["pos"] as Vector3).y) - float((lv.get(&"world") as Object).call(&"ground_y_at", from.x, from.z))) * high
		cands.append([(1000 if pl.is_discovered(lv, pid) else 0) + k * 10 + d * 0.05 - up, pid, p, String(rec.get("title", pid))])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:366")
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (is_equal_approx(float(a[0]), float(b[0])) and String(a[1]) < String(b[1])))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:367")
	for c: Array in cands:
		var at: Vector3 = (c[2] as Dictionary)["pos"]
		var spot := _beside(lv, at, String(c[1]))
		if spot.is_finite():
			return {"place": {"id": String(c[1]), "title": String(c[3]), "dist": roundi(_flat(at, from) / 10.0) * 10, "dir": _dir(from, at)}, "spot": spot}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pick_place:372")
	return {}


## Kept for the day: it hangs on the place, not on where the thread begins.
var _beside_kept: Dictionary = {}       # place id -> [day, its point, spot]

func _beside(lv: Node, at: Vector3, pid: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var had: Array = _beside_kept.get(pid, [])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _beside:380")
	if had.size() == 3 and int(had[0]) == ValleyPlaces.today(lv) and had[1] == at and (not (had[2] as Vector3).is_finite() or _clear(had[2], lv, pid)):
		return had[2]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _beside:382")
	var spot := _beside_new(lv, at, pid)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _beside:383")
	_beside_kept[pid] = [ValleyPlaces.today(lv), at, spot]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _beside:384")
	return spot


func _beside_new(lv: Node, at: Vector3, pid: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var ring := OnwardThreads.span("place_ring_m", Vector2(4, 9))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _beside_new:389")
	var home := atan2(-at.x, -at.z)                       # the town's side first: he comes from there
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _beside_new:390")
	for r: float in [ring.x, (ring.x + ring.y) * 0.5, ring.y]:
		for i in 12:
			var a := home + TAU / 12.0 * float((i + 1) / 2) * (1.0 if i % 2 else -1.0)
			var q := Vector3(at.x + sin(a) * r, 0.0, at.z + cos(a) * r)
			if _clear(q, lv, pid):
				return q
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _beside_new:396")
	return Vector3.INF


static func _dir(from: Vector3, to: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var dirs: Array = (OnwardThreads.doc().get("words", {}) as Dictionary).get("dirs", [])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _dir:401")
	return String(dirs[posmod(roundi(atan2(to.x - from.x, -(to.z - from.z)) / (TAU / 8.0)), 8)]) if dirs.size() == 8 else ""


## What the live thread does as he walks: a start nobody has seen comes along to where he is; one in sight is told in a
## line, once; so is the arrival at the place.
func _watch(lv: Node, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var id := OnwardThreads.live_id(st["runs"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:408")
	if id == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:410")
	var run: Dictionary = st["runs"][id]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:411")
	var pos := _pos(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:412")
	var offer := String(run["state"]) == "offer"
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:413")
	var at := _v3(lv, run["start" if offer else "spot"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:414")
	var key := "seen" if offer else "arrived"
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:415")
	if int(run[key]) != 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:417")
	if offer and _flat(at, pos) > OnwardThreads.pacing("move_m", 85.0):
		if _quiet_now(lv):
			_set_down(lv, id, run)
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:421")
	if offer and not OneVoice.may(lv, "onward"):             # his own great line has him today: the thing by the road can wait
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:423")
	if not bool(_places(lv).sees(lv, at + Vector3(0.0, 0.6, 0.0), OnwardThreads.pacing("sight_m", 26.0))["seen"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:425")
	run[key] = 1
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:426")
	var v := vars_of(lv, id, run)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:427")
	WildEncounterLog.of(_session(lv)).hold(_slot(lv), OnwardThreads.pacing("quiet_s", 120.0))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:428")
	_toast(lv, WildPlaces.cap(WildPlaces.fill(String(OnwardThreads.at_hour(OnwardThreads.node_of(id, run, false), night(lv)).get("sign", "")), v)))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _watch:429")
	if offer:
		st["sign_day"] = ValleyPlaces.today(lv)
		_pin(lv, at, WildPlaces.fill(OnwardThreads.word("pin_start"), v))


func _lapse(lv: Node, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var id := OnwardThreads.live_id(st["runs"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lapse:436")
	if id == "" or String(_open.get("id", "")) == id:       # not under his hand
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lapse:438")
	var run: Dictionary = st["runs"][id]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lapse:439")
	var e := OnwardThreads.lapse_of(id, run, ValleyPlaces.today(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lapse:440")
	if e != "":
		_end(lv, id, run, e, "lapsed")


# ------------------------------------------------------------------ who tells of it

## The day after an end somebody of it stands in town, for some days or until they are heard.
func _tellers(lv: Node, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var day := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _tellers:449")
	var standing := not teller(lv).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _tellers:450")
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
	var zzt := Time.get_ticks_usec()
	var taken := {}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _free_town_spot:470")
	var vs := ValleyLife.of(lv).provider("stories") as ValleyStories
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _free_town_spot:471")
	if vs != null:
		for s: Dictionary in vs.spots(lv):
			taken[String(s["at"])] = true
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _free_town_spot:474")
	for at: Variant in OnwardThreads.doc().get("later_spots", []):
		if not taken.has(String(at)):
			return String(at)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _free_town_spot:477")
	return ""


## ValleyTalk._decorate hook: when a talk opens, the townsman may speak of a thread's end (one line a day), or of the thing
## that waits by the road.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lv: Node = talk.get(&"host") as Node
	zzt = LoadTrace.zz(zzt, "valley_onward.gd talk_decorate:484")
	var self_o := ValleyLife.of(lv).provider(PROVIDER) as ValleyOnward if lv != null and opening else null
	zzt = LoadTrace.zz(zzt, "valley_onward.gd talk_decorate:485")
	if self_o == null or bool(out.get("closed", false)) or OneVoice.spoken(out):
		return out
	zzt = LoadTrace.zz(zzt, "valley_onward.gd talk_decorate:487")
	var t := self_o.town_line(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd talk_decorate:488")
	if t != "":
		var lines: Array = out.get("lines", [])
		lines.append({"who": npc, "text": t, "kind": "onward"})
		out["lines"] = lines
	zzt = LoadTrace.zz(zzt, "valley_onward.gd talk_decorate:492")
	return out


func town_line(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var st := state(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd town_line:497")
	var day := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd town_line:498")
	if st.is_empty() or not at_home(lv, st) or int(st["told_day"]) == day:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_onward.gd town_line:500")
	var newest := ""
	zzt = LoadTrace.zz(zzt, "valley_onward.gd town_line:501")
	for id: Variant in (st["runs"] as Dictionary).keys():
		var run: Dictionary = st["runs"][id]
		var since := day - int(run["end_day"])
		if String(run["end"]) != "" and since >= 1 and since <= int(OnwardThreads.pacing("talk_days", 5.0)) \
				and (newest == "" or int(run["end_day"]) > int(st["runs"][newest]["end_day"])):
			newest = String(id)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd town_line:507")
	var t := ""
	zzt = LoadTrace.zz(zzt, "valley_onward.gd town_line:508")
	if newest != "":
		var run: Dictionary = st["runs"][newest]
		t = WildPlaces.fill(String(OnwardThreads.end_of(newest, String(run["end"])).get("talk", "")), vars_of(lv, newest, run))
	else:
		var l := live(lv)
		if not l.is_empty() and String(l["run"]["state"]) == "offer" and int(l["run"]["seen"]) == 0 and day >= int(l["run"].get("teased", -TEASE_AGAIN_DAYS)) + TEASE_AGAIN_DAYS:
			t = tease(lv)
			l["run"]["teased"] = day
	zzt = LoadTrace.zz(zzt, "valley_onward.gd town_line:516")
	if t != "":
		st["told_day"] = day
	zzt = LoadTrace.zz(zzt, "valley_onward.gd town_line:518")
	return t


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var st := state(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_candidates:525")
	if st.is_empty() or not at_home(lv, st):
		return []
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_candidates:527")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_candidates:528")
	var bias := OnwardThreads.pacing("bias_deg", 30.0)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_candidates:529")
	var l := live(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_candidates:530")
	if not l.is_empty():
		var at := spot_now(lv)
		var reach := OnwardThreads.pacing("reach_m", 3.2)
		if _flat(at, pos) <= reach:
			out.append({"id": CAND + String(l["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true, "bias_deg": bias})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_candidates:535")
	var t := teller(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_candidates:536")
	if not t.is_empty() and _flat(t["pos"], pos) <= LATER_REACH_M:
		out.append({"id": CAND + "later:" + String(t["id"]), "pos": Vector3((t["pos"] as Vector3).x, pos.y, (t["pos"] as Vector3).z),
			"reach": LATER_REACH_M, "fixed": true, "bias_deg": bias})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_candidates:539")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", "")).trim_prefix(CAND)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_prompt:544")
	var later := id.begins_with("later:")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_prompt:545")
	id = id.trim_prefix("later:")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_prompt:546")
	var run: Dictionary = state(lv)["runs"].get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_prompt:547")
	if run.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_prompt:549")
	var v := vars_of(lv, id, run)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_prompt:550")
	var node := OnwardThreads.node_of(id, run, later)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_prompt:551")
	if later:
		v["who"] = String(v.get(String(node.get("who", "")), ""))
		return WildPlaces.fill(OnwardThreads.word("later_prompt"), v)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd interact_prompt:554")
	return "[@interact] " + WildPlaces.fill(String(OnwardThreads.at_hour(node, night(lv)).get("prompt", "")), v)


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", "")).trim_prefix(CAND)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd use_interact_target:559")
	var later := id.begins_with("later:")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd use_interact_target:560")
	id = id.trim_prefix("later:")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd use_interact_target:561")
	var run: Dictionary = state(lv)["runs"].get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd use_interact_target:562")
	if run.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_onward.gd use_interact_target:564")
	run["seen" if String(run["state"]) == "offer" else "arrived"] = 1
	zzt = LoadTrace.zz(zzt, "valley_onward.gd use_interact_target:565")
	_open_card(lv, id, later)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd use_interact_target:566")
	return true


# ------------------------------------------------------------------ the card

func _open_card(lv: Node, id: String, later: bool) -> void:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:573")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "OnwardCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(c: String) -> void: choose(_lv, c))
		_card.dismissed.connect(func() -> void: _open = {})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:579")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:580")
	_open = {"id": id, "later": later}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:581")
	var run: Dictionary = state(lv)["runs"][id]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:582")
	var node := OnwardThreads.at_hour(OnwardThreads.node_of(id, run, later), night(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:583")
	var v := vars_of(lv, id, run)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:584")
	if later:
		v["next"] = tease(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:586")
	var body := WildPlaces.fill(String(node.get("body", "")), v).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:587")
	for k: Variant in (node.get("body_if", {}) as Dictionary).keys():
		if int((run["vars"] as Dictionary).get(String(k), 0)) != 0:
			body += " " + WildPlaces.fill(String(node["body_if"][k]), v)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:590")
	var money := WildEncounters.money_of(_session(lv), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:591")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:592")
	for c: Dictionary in node.get("choices", []):
		var why := OnwardThreads.barred(c, run["vars"], money)
		if why != "hidden":
			choices.append({"id": String(c["id"]), "text": WildPlaces.fill(String(c["label"]), v), "hint": WildPlaces.fill(String(c.get("hint", "")), v), "enabled": why == ""})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:596")
	choices.append({"id": "close", "text": OnwardThreads.word("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _open_card:597")
	_present(lv, {"title": WildPlaces.fill(String(node.get("title", "")), v), "subtitle": String(v["title"]), "body": body,
		"facts": [{"k": OnwardThreads.word("fact_money"), "v": str(money)}], "choices": choices, "show_hints": true})


func _present(lv: Node, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _present:603")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


## The open card's answer (its button does this). Returns {ok, id, choice, end, text}.
func choose(lv: Node, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if lv == null or not is_instance_valid(lv) or _open.is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:611")
	var id := String(_open["id"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:612")
	var later := bool(_open["later"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:613")
	if choice_id == "close" or bool(_open.get("told", false)):
		_open = {}
		_card.dismiss()
		return {"ok": true, "id": id, "choice": "close"}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:617")
	var run: Dictionary = state(lv)["runs"][id]
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:618")
	var c := OnwardThreads.choice(OnwardThreads.node_of(id, run, later), choice_id)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:619")
	if c.is_empty() or OnwardThreads.barred(c, run["vars"], WildEncounters.money_of(_session(lv), _slot(lv))) != "":
		return {"ok": false, "id": id}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:621")
	var v := vars_of(lv, id, run)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:622")
	for k: Variant in (c.get("set", {}) as Dictionary).keys():
		run["vars"][String(k)] = int(c["set"][k])          # the data's JSON numbers are floats
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:624")
	var pos := _pos(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:625")
	var text := WildPlaces.fill(String(c.get("outcome", "")), v)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:626")
	var go := String(c.get("go", ""))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:627")
	var res := {"ok": true, "id": id, "choice": choice_id, "later": later, "end": ""}
	# The state first: the hours a choice takes run the Chronicle on, and nothing may lapse or save half done meanwhile.
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:629")
	if later:
		run["later"]["state"] = "done"
		run["later"]["choice"] = choice_id
	elif go == "place":
		run["state"] = "open"
		run["open_day"] = ValleyPlaces.today(lv)
		_lead_on(lv, id, run, v)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:636")
	text += _apply(lv, id, run, c.get("eff", {}), pos)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:637")
	if go.begins_with("end:"):
		res["end"] = go.trim_prefix("end:")
		_end(lv, id, run, String(res["end"]), "done")
	elif later:
		_journal(lv, String(v["title"]), text)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:642")
	res["text"] = text
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:643")
	last_outcome = res
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:644")
	_open["told"] = true
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:645")
	_present(lv, {"title": String(v["title"]), "body": text, "choices": [{"id": "close", "text": OnwardThreads.word("farewell"), "hint": "", "enabled": true}], "show_hints": true})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd choose:646")
	return res


## The way to the place: a pin, and the thread in the journal's Active tab.
func _lead_on(lv: Node, id: String, run: Dictionary, v: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var pid := String(run["place"]["id"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lead_on:652")
	var at := _places(lv).pos_of(lv, pid)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lead_on:653")
	_pin(lv, at if at.is_finite() else _v3(lv, run["spot"]), WildPlaces.fill(OnwardThreads.word("pin_place"), v))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lead_on:654")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lead_on:655")
	var ql: Object = s.quest_log
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lead_on:656")
	var lead := WildPlaces.fill(String(OnwardThreads.thread(id).get("lead", "")), v)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _lead_on:657")
	if ql != null:
		var vv := v.duplicate()
		vv["lead"] = lead
		ql.call(&"accept_quest", _slot(lv), {"quest_id": CAND + id, "state": "active", "state_token": "open", "quest_kind": "onward",
			"settlement_id": int(s.active_settlement_id), "player_linked": true,
			"surfaces": {"title": String(v["title"]), "objective": WildPlaces.fill(OnwardThreads.word("objective"), vv), "journal_full": lead},
			"clock": {"days_remaining": int(OnwardThreads.pacing("open_days", 4.0))}}, _tick(lv))


static func _tick(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(_session(lv).chronicle.call(&"get_tick"))


## A thread ends: what it does to the world, the journal, and who will tell of it.
func _end(lv: Node, id: String, run: Dictionary, end: String, how: String) -> void:
	var zzt := Time.get_ticks_usec()
	run["state"] = how
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:673")
	run["end"] = end
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:674")
	run["end_day"] = ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:675")
	var e := OnwardThreads.end_of(id, end)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:676")
	if e.has("later"):
		run["later"] = {"state": "wait", "at": "", "choice": ""}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:678")
	_apply(lv, id, run, e.get("eff", {}), _pos(lv))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:679")
	var v := vars_of(lv, id, run)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:680")
	var note := WildPlaces.fill(String(e.get("note", "")), v)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:681")
	var ql: Object = _session(lv).quest_log
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:682")
	var qid := CAND + id
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:683")
	var known := ql != null and (ql.call(&"ensure_slot", _slot(lv))["accepted"] as Dictionary).has(qid)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _end:684")
	if known and how == "done":
		ql.call(&"complete_quest", _slot(lv), qid, _tick(lv), note)
	elif known:
		ql.call(&"mark_moot", _slot(lv), qid, _tick(lv), "", note)
	elif int(run["seen"]) != 0:                            # one he never saw leaves nothing in his journal
		_journal(lv, String(v["title"]), note)


# ------------------------------------------------------------------ what it does

## Carries out a choice's or an end's effects; returns the words they add to the card.
func _apply(lv: Node, id: String, run: Dictionary, eff: Dictionary, pos: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	if eff.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:698")
	var said := ""
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:699")
	var pl := _places(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:700")
	var day := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:701")
	var plain := eff.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:702")
	for k: String in ["boon", "reveal", "foe", "calm", "hp"]:
		plain.erase(k)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:704")
	if not plain.is_empty():
		_wild(lv).apply_effects(lv, _slot(lv), {"kind": PROVIDER + "_" + id, "vars": {}, "pos": pos}, "", plain)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:706")
	if eff.has("hp"):
		pl._heal(lv, float(eff["hp"]) / 100.0)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:708")
	if eff.has("boon"):
		var b: Dictionary = pl.store(lv).slot(_slot(lv))["boons"]
		var bid := String(eff["boon"]["id"])
		b[bid] = maxi(int(b.get(bid, -1)), day + int(eff["boon"]["days"]) - 1)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:712")
	if eff.has("foe"):
		run["foe_until"] = day + int(eff["foe"]["days"])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:714")
	if eff.has("calm"):
		run["foe_until"] = -1
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:716")
	if eff.has("reveal"):
		var rs := pl.reveal_near(lv, pos, 10000.0, int(eff["reveal"]))
		if not rs.is_empty():
			said = " " + WildPlaces.fill(String((pl.wp.data.get("words", {}) as Dictionary).get("boon_reveal", "")), {"list": ValleyPlaces._titles(rs)})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _apply:720")
	return said


## The danger an end left on the roads (the riders by the lamp, the dog in the hills): a hook for the director.
func encounter_hooks(lv: Node, _at: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_onward.gd encounter_hooks:726")
	var st := state(lv)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd encounter_hooks:727")
	if st.is_empty() or not at_home(lv, st):
		return out
	zzt = LoadTrace.zz(zzt, "valley_onward.gd encounter_hooks:729")
	for id: Variant in (st["runs"] as Dictionary).keys():
		var run: Dictionary = st["runs"][id]
		var foe: Dictionary = (OnwardThreads.end_of(String(id), String(run["end"])).get("eff", {}) as Dictionary).get("foe", {})
		if not foe.is_empty() and ValleyPlaces.today(lv) < int(run.get("foe_until", -1)):
			out.append({"kind": String(foe["kind"]), "weight": float(foe["weight"]), "source": PROVIDER, "ref": String(id), "facts": {}})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd encounter_hooks:734")
	return out


func on_encounter_outcome(lv: Node, hook: Dictionary, choice_id: String, outcome: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var run: Dictionary = state(lv)["runs"].get(String(hook.get("ref", "")), {})
	zzt = LoadTrace.zz(zzt, "valley_onward.gd on_encounter_outcome:739")
	if not run.is_empty() and choice_id == "fight" and bool(outcome.get("won", true)):
		run["foe_until"] = -1


# ------------------------------------------------------------------ surfaces

func _pin(lv: Node, at: Vector3, label: String) -> void:
	var zzt := Time.get_ticks_usec()
	var sf: Object = _session(lv).surfaces
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _pin:747")
	if sf != null:
		sf.call(&"submit", _slot(lv), &"add_map_pin", {"pos": Vector2i(roundi(at.x), roundi(at.z)), "label": label})
		sf.call(&"flush")


func _journal(lv: Node, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	var sf: Object = _session(lv).surfaces
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _journal:754")
	if sf != null and body != "":
		sf.call(&"submit", _slot(lv), &"add_journal", {"kind": &"road", "title": title, "body": body})
		sf.call(&"flush")


func _toast(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	toast_log.append(text)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _toast:761")
	if toast_log.size() > 24:
		toast_log.remove_at(0)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _toast:763")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _toast:764")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ who and what stands there (only with a display)

func _sync_bodies(lv: Node, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:773")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:774")
	if at_home(lv, st):
		var l := live(lv)
		if not l.is_empty():
			var nd := OnwardThreads.at_hour(OnwardThreads.node_of(String(l["id"]), l["run"], false), night(lv))
			rows.append([String(l["id"]) + String(l["run"]["state"]), nd.get("stand", {}), spot_now(lv)])
		var t := teller(lv)
		if not t.is_empty():
			rows.append([String(t["id"]) + "_later", OnwardThreads.node_of(String(t["id"]), t["run"], true).get("stand", {}), t["pos"]])
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:782")
	var key := str(rows)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:783")
	if key == _body_key and (rows.is_empty() or (_bodies != null and is_instance_valid(_bodies))):
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:785")
	_body_key = key
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:786")
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:788")
	_bodies = null
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:789")
	if rows.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:791")
	_bodies = StandIns.make(lv, "Onward")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:792")
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_bodies:793")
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
	var zzt := Time.get_ticks_usec()
	var l := live(lv) if at_home(lv, st) else {}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_beacon:811")
	var b: Dictionary = OnwardThreads.thread(String(l["id"])).get("beacon", {}) if not l.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_beacon:812")
	if b.is_empty() or not night(lv):
		if _beacon != null and is_instance_valid(_beacon):
			_beacon.queue_free()
		_beacon = null
		return
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_beacon:817")
	var at := _v3(lv, l["run"]["spot"]) + Vector3(0.0, float(b.get("height", 0.9)), 0.0)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_beacon:818")
	if _beacon == null or not is_instance_valid(_beacon):
		_beacon = _make_beacon(b)
		lv.add_child(_beacon)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_beacon:821")
	_beacon.global_position = at
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_beacon:822")
	var on := float(b.get("on_s", 12.0))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _sync_beacon:823")
	_beacon.visible = fmod(Time.get_ticks_msec() / 1000.0, on + float(b.get("off_s", 10.0))) < on


static func _make_beacon(b: Dictionary) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:828")
	root.name = "OnwardBeacon"
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:829")
	var hue := Color(String(b["color"]))                    # the data says it: onward.json beacon
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:830")
	var lamp := OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:831")
	lamp.light_color = hue
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:832")
	lamp.omni_range = float(b.get("range", 11.0))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:833")
	lamp.light_energy = float(b.get("energy", 2.2))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:834")
	root.add_child(lamp)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:835")
	var mat := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:836")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:837")
	mat.albedo_color = hue
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:838")
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:839")
	mat.fixed_size = true                                  # the same on the screen from the road as from beside it
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:840")
	mat.disable_fog = true
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:841")
	var quad := QuadMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:842")
	quad.size = Vector2.ONE * float(b.get("spark", 0.008))
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:843")
	quad.material = mat
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:844")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:845")
	mi.mesh = quad
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:846")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:847")
	root.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_onward.gd _make_beacon:848")
	return root
