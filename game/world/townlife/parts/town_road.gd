class_name TownRoad
extends RefCounted
## Cloud W part "road" (docs/cloud/w/ROAD_DAYS.md): the long carts as one sees and hears of them. The rule, the prices and the words are
## RoadDays'; what they sell and buy goes over the place's own stalls and its market (SettlementServices.carts_of). Here: the board and the
## keepers name the next visit, and on the day two carts with their people stand on the square.

const NODE := "TownRoad"
const DRAW_M := 220.0

var look: Array = []            # what stands now, for tests and the PC's pictures: [{pos, yaw}]
var _drawn := ""
var _last_did := 0
var _last_day := -1
var _last_open := false
var _last_carts: Array = []


## A drawn assembly of the road's own (data/ai/voxel_props.json): [[model, offset, yaw], ...].
static func _wagon(id: String) -> Array:
	var m := float(AiVoxelModels.doc().get("voxel_m", 0.0625))
	return ((AiVoxelModels.doc().get("assemblies", {}) as Dictionary).get(id, []) as Array).map(func(p: Dictionary) -> Array:
		return [String(p["model"]), Vector3(float(p["at"][0]), float(p["at"][1]), float(p["at"][2])) * m, 0.0])


static func word_of(lv: Node, sid: String) -> String:
	var s := lv.get(&"session") as ValleySession
	if s == null or s.place_lands.is_empty():
		return ""
	return RoadDays.told(int(sid.trim_prefix("s")) if sid != TownLife.VALLEY_SID else 0, LandWorth.day_of(s), TownLife.hour_of(lv), func(i: int) -> String: return s.settlement_name(i))


func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	var w := word_of(lv, sid)
	return [w] if w != "" else []


func tick(_tl: Object, lv: Node, _dt: float) -> void:
	var d := SettlementServices.design_of(lv)
	var s := lv.get(&"session") as ValleySession
	if d == null or s == null:
		return
	var did := d.get_instance_id()
	var day := LandWorth.day_of(s)
	var hr := TownLife.hour_of(lv)
	var rdoc := RoadDays.doc()
	var open := hr >= float(rdoc.get("from", 6)) and hr < float(rdoc.get("until", 18))
	if did != _last_did or day != _last_day or open != _last_open:
		_last_did = did
		_last_day = day
		_last_open = open
		_last_carts = SettlementServices.carts_of(d, day, hr) if open else []
	var here := _last_carts
	var hero: Variant = lv.get(&"player_actor")
	if not here.is_empty() and (not (hero is Node3D) or ((hero as Node3D).global_position).distance_to(here[0]["pos"]) > DRAW_M):
		here = []
	if here.is_empty() and _drawn == "":
		return
	var key := "%d:%s" % [did, str(here.map(func(p: Dictionary) -> Vector3: return p["pos"]))]
	if key == _drawn:
		return
	_drawn = key
	look = []
	var old := lv.get_node_or_null(NODE)
	if old != null:
		old.name = NODE + "Gone"
		old.queue_free()
	if here.is_empty():
		return
	var h := StandIns.make(lv, NODE)
	var props: Dictionary = RoadDays.doc().get("stand", {})
	for i in here.size():
		var c: Vector2 = here[i]["rec"]["pos"]
		var at := StandIns.low_ground(lv.get(&"world"), here[i]["pos"], 0.9)
		var out := Vector3(at.x - c.x, 0.0, at.z - c.y).normalized()      # their backs to the houses, the goods to the square
		var side := Vector3(out.z, 0.0, -out.x)
		var yaw := atan2(-out.x, -out.z)
		look.append({"pos": at, "yaw": yaw})
		h.prop(_wagon(String(props.get("main", ""))), at, yaw + PI, true)
		h.person("carter%d" % i, {"role": &"merchant", "wealth": &"common"}, StandIns.low_ground(lv.get(&"world"), at + side * 1.7 - out * 0.4), yaw, &"idle_look")
		for k in mini((props.get("goods", []) as Array).size(), 2):
			h.prop(String(props["goods"][k]), StandIns.low_ground(lv.get(&"world"), at - side * (1.6 + 0.9 * k) - out * 0.3), yaw, k == 0)
