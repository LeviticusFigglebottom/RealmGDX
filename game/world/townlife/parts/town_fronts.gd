class_name TownFronts
extends RefCounted
## Cloud CT part "fronts" (docs/cloud/ct/BUILDINGS.md; the owner: one should know from the street what a house sells). Before the door of a
## country town's business stands a post with its trade's own thing and, while it is open, its counter, bench or yard: the same for a
## cottage, a yurt and a stilt house. Read from the businesses themselves, so what shuts for good loses its sign and what opens gets one.
## Nothing is saved, nothing drawn by lot; without a display nothing is made (`plan` is pure). Data: towns/fronts.json.

const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/fronts.json"
const PART := "fronts"
const NODE := "TownFronts"
const POLL_S := 1.0

var _t := 0.0
var _drawn := ""
var _bodies: StandIns = null
var _counters: Array = []              # [business, its counter's node]


static func doc() -> Dictionary:
	return _ThemeData.int_table(DATA_SUB)


static func rule(key: String) -> float:
	return float((doc().get("rules", {}) as Dictionary).get(key, 0.0))


## What stands before the doors of the place `rec`: [{bid, model, counter (bool), pos: Vector2, yaw}]. A sign stands at the door's one side, a counter
## at the other (a house that hangs its own sign, `own_sign`, gets no second), or on the sign's side where only there is room; one for which there is none is left out. `solids`: TownPride.solids_of.
static func plan(rec: Dictionary, businesses: Array, wealth: int, solids: Array = []) -> Array:
	var d := doc()
	var half: Array = (d["rules"] as Dictionary)["half"]
	var by := {}
	for b: Dictionary in rec["buildings"]:
		by[String(b["id"])] = b
	var out: Array = []
	var taken: Array = solids.duplicate()
	for z: Dictionary in businesses:
		var row: Dictionary = (d["kinds"] as Dictionary).get(String(z["kind"]), {})
		var b2: Dictionary = by.get(String(z["building_id"]), {})
		if row.is_empty() or b2.is_empty():
			continue
		var door: Vector2 = b2["door"]
		var o := SettlementPlanner.in_world(b2, Vector2(0, 1))           # the way the house looks
		var side := Vector2(-o.y, o.x)
		var yaw := atan2(o.x, o.y)
		var sign_at := 0.0
		if row.has("sign") and not String(b2.get("model", "")) in ((d.get("own_sign", {}) as Dictionary).get(String(z["kind"]), []) as Array):
			for s: float in [1.0, -1.0]:
				var p := door + side * s * rule("sign_side_m") + o * rule("sign_out_m")
				if _free(rec, b2, p, 0.25, taken):
					out.append({"bid": z["bid"], "model": row["sign"], "counter": false, "pos": p, "yaw": atan2(-o.y, o.x)})      # its arm over the street, its face along it
					taken.append(Vector3(p.x, p.y, 0.25))
					sign_at = s
					break
		if row.has("front"):
			var model: String = d["poor"] if wealth == 0 and (d["poor_for"] as Array).has(z["kind"]) else row["front"]
			for s2: float in ([-1.0, 1.0] if sign_at >= 0.0 else [1.0, -1.0]):
				var off := rule("front_gap_m") + float(half[0]) + (0.9 if s2 == sign_at else 0.0)      # past the sign, when both stand on one side
				var q := door + side * s2 * off + o * (rule("front_out_m") + float(half[1]) * 0.5)
				if _free(rec, b2, q, float(half[0]) * 0.8, taken):
					out.append({"bid": z["bid"], "model": model, "counter": true, "pos": q, "yaw": yaw})
					taken.append(Vector3(q.x, q.y, float(half[0])))
					break
	return out


## Free ground for a thing of radius `r` at `p` before the house `own`: in no other house, on no piece of the square, on nobody's dress, not in the middle
## of a street and not before another's door.
static func _free(rec: Dictionary, own: Dictionary, p: Vector2, r: float, taken: Array) -> bool:
	for b: Dictionary in rec["buildings"]:
		if b == own:
			continue
		var to := p - Vector2(b["pos"])
		var h := SettlementPlanner.own_half(b)
		if to.length() < h.length() + r and absf(to.dot(SettlementPlanner.in_world(b, Vector2(1, 0)))) < h.x + r and absf(to.dot(SettlementPlanner.in_world(b, Vector2(0, 1)))) < h.y + r:
			return false
		if (b["door"] as Vector2).distance_to(p) < r + 0.8:
			return false
	for pc: Dictionary in rec.get("centre_pieces", []):
		if p.distance_to(pc["pos"]) < r + 1.2:
			return false
	for v: Vector3 in taken:
		if p.distance_to(Vector2(v.x, v.y)) < r + v.z * 0.8:
			return false
	for st: Dictionary in rec.get("streets", []):
		if SettlementPlanner.poly_dist(p, st["points"]) < clampf(float(st.get("half_width", 1.5)) - 0.4, 1.0, 1.4):
			return false
	return true


## `plan` for the town `t` (TownLife.towns) as it stands: its pride and its other things count as taken ground.
static func of_place(d: RegionDesign, t: Dictionary, rec: Dictionary, bs: Array) -> Array:
	var solids := TownPride.solids_of(d, rec)
	var pr := TownPride.of_town(t)
	var sp := TownPride.spot(rec, float(pr["thing"]["half"]), solids, float(pr["thing"].get("deep", 0.0))) if not pr.is_empty() else {}
	if not sp.is_empty():
		solids.append(Vector3(sp["pos"].x, sp["pos"].y, float(pr["thing"]["half"])))
	return plan(rec, bs, int(t.get("wealth", 1)), solids)


func tick(tl: Object, lv: Node, dt: float) -> void:
	_t -= dt
	if _t > 0.0 or not StandIns.shown():
		return
	_t = POLL_S
	var body: Variant = lv.get(&"player_actor")
	var d := SettlementServices.design_of(lv)
	if d == null or not (body is Node3D) or not is_instance_valid(body) or bool(lv.get(&"_in_dungeon")):
		return
	var t := TownPrides._town_near(tl as TownLife, lv, Vector2((body as Node3D).global_position.x, (body as Node3D).global_position.z), rule("draw_m"))
	var bs := TownBoard._houses(tl as TownLife, lv, String(t["sid"])) if not t.is_empty() else []
	var w: Object = lv.get(&"world")
	var key := "" if t.is_empty() else "%s|%d|%d" % [t["sid"], w.get_instance_id(), hash(bs.map(func(b: Dictionary) -> String: return "%s:%s" % [b["bid"], b["building_id"]]))]
	if key != _drawn or (key != "" and not is_instance_valid(_bodies)):
		_drawn = key
		_make(lv, d, t, bs)
	for c: Array in _counters:                       # the goods are carried in at night
		if is_instance_valid(c[1]):
			var open := (tl as TownLife).is_open_now(lv, c[0])
			if (c[1] as Node3D).visible != open:
				(c[1] as Node3D).visible = open
				for n: Node in (c[1] as Node).find_children("*", "CollisionShape3D", true, false):
					(n as CollisionShape3D).disabled = not open


func _make(lv: Node, d: RegionDesign, t: Dictionary, bs: Array) -> void:
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	_bodies = null
	_counters = []
	if t.is_empty():
		return
	_bodies = StandIns.make(lv, NODE)
	var by := {}
	for b: Dictionary in bs:
		by[b["bid"]] = b
	for rec: Dictionary in d.settlement_recs:
		if "s%d" % int(rec.get("settlement_id", 0)) != String(t["sid"]):
			continue
		for x: Dictionary in of_place(d, t, rec, bs):
			var n := _bodies.prop(x["model"], StandIns.low_ground(lv.get(&"world"), Vector3(x["pos"].x, 0.0, x["pos"].y), 0.6), float(x["yaw"]), true)
			if n != null and bool(x["counter"]):
				_counters.append([by[x["bid"]], n])
