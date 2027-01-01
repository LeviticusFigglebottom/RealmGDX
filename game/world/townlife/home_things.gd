class_name HomeThings
extends RefCounted
## What a home of the country has of its people, set down in it (HouseRecipe; docs/cloud/ct/RECIPE.md): where the head of the house works, the one
## odd thing, and what tells who lives there. The house is one of a few dozen shared prefabs and only says where there is room (HomeSpots,
## SettlementDoors' `spots`); the things are this house's own, drawn from a few metres before its door and taken away again behind him.
## HomeVisits asks and speaks; what he has done where is a part record of TownLifeLog ("homes": "helped"). Per player slot. No RNG.

const ROOT_NODE := "HomeThings"
const DRAW_M := 22.0
const DROP_M := 30.0
const PER_TICK := 1                     # houses furnished in one tick: nothing is made for a whole street at once
const REACH_M := 1.7
const IN_IT_M := 1.1
const PART := "homes"
const FOLK_M := 16.0                    # its people are seen from so far before the door, or within
const FOLK_MOST := 3
const WORK_POSE := &"tend"

## Tests only: nobody is at home.
static var planted_empty := false

var _root: Node3D = null
var _folk: StandIns = null
var _in: Dictionary = {}                # building id -> {resident id: {pos, name, head}}
var _up: Dictionary = {}                # building id -> {node, at, things: {slot: {pos, name, look}}, recipe}


## `houses`: [{rec, b, door, cast, kind}] of those near him, nearest first.
func sync(lv: Node, at: Vector3, houses: Array) -> void:
	if _root == null or not is_instance_valid(_root):
		_root = Node3D.new()
		_root.name = ROOT_NODE
		lv.add_child(_root)
		_up.clear()
	for bid: String in _up.keys():
		if (_up[bid]["at"] as Vector3).distance_to(at) > DROP_M:
			(_up[bid]["node"] as Node).queue_free()
			_up.erase(bid)
			_gone(bid, {})
	var made := 0
	for h: Dictionary in houses:
		var bid2 := String((h["b"] as Dictionary)["id"])
		var spots: Array = (h["door"] as Dictionary).get("spots", [])
		if _up.has(bid2) or spots.is_empty() or ((h["door"] as Dictionary)["door"] as Vector3).distance_to(at) > DRAW_M:
			continue
		if made >= PER_TICK:
			return
		if spots.any(func(s: Dictionary) -> bool: return (s["pos"] as Vector3).distance_to(at) < IN_IT_M):
			continue                            # he stands where a thing goes (a journey opened in the house): not on top of him
		if _build(bid2, h, spots):
			made += 1


func _build(bid: String, h: Dictionary, spots: Array) -> bool:
	var r := HouseRecipe.of(h["rec"], h["b"], h["cast"], String(h["kind"]))
	if r.is_empty():
		return false
	var n := Node3D.new()
	n.name = "Home_" + bid
	_root.add_child(n)
	var things := {}
	for s: Dictionary in spots:
		var t: Dictionary = (r["things"] as Dictionary).get(s["slot"], {})
		var mi := AiVoxelModels.make(String(t["model"]), true) if not t.is_empty() else null
		if mi == null:
			continue
		var one := Node3D.new()
		one.name = "Thing_" + String(s["slot"])
		n.add_child(one)
		one.global_transform = Transform3D(Basis(Vector3.UP, float(s["yaw"])), s["pos"])
		one.add_child(mi)
		var box := mi.mesh.get_aabb()
		one.add_child(ValleyHouseRoom._solid(box.size, box.get_center()))
		things[String(s["slot"])] = {"pos": s["pos"], "out": Vector3(sin(float(s["yaw"])), 0.0, cos(float(s["yaw"]))), "name": t["name"], "look": t["look"], "by": s["by"]}
	_up[bid] = {"node": n, "at": (h["door"] as Dictionary)["door"], "things": things, "recipe": r, "rec": h["rec"], "b": h["b"], "cast": h["cast"], "kind": h["kind"]}
	return true


# ------------------------------------------------------------------ its people, while their day has them at home

## Who of the houses near him is in and up stands by the things of the house: the head of it at the work, the others by what is theirs.
func sync_folk(lv: Node, at: Vector3) -> void:
	for bid: String in _up:
		var e: Dictionary = _up[bid]
		var here := {}
		if (e["at"] as Vector3).distance_to(at) <= FOLK_M and String(e["kind"]) == "" and not planted_empty:      # (who keeps a shop is TownLife's)
			here = _at_home(lv, bid, e)
		_gone(bid, here)
		for id: String in here:
			var have: Dictionary = _in.get_or_add(bid, {})
			if have.has(id) and ((have[id]["pos"] as Vector3).distance_to(here[id]["pos"]) < 0.05):
				continue
			if (here[id]["pos"] as Vector3).distance_to(at) < 0.6:
				continue                            # he stands there himself
			have[id] = here[id]
			if _folk == null or not is_instance_valid(_folk):
				_folk = StandIns.make(lv, "HomeFolk")
			var look: Dictionary = here[id]["look"]
			_folk.person(id, look, here[id]["pos"], float(here[id]["yaw"]), WORK_POSE if bool(here[id]["head"]) else &"idle_look")


func _gone(bid: String, here: Dictionary) -> void:
	for id: String in (_in.get(bid, {}) as Dictionary).keys():
		if not here.has(id):
			if _folk != null and is_instance_valid(_folk):
				_folk.drop_person(id)
			(_in[bid] as Dictionary).erase(id)
	if (_in.get(bid, {}) as Dictionary).is_empty():
		_in.erase(bid)


## {resident id: {pos, yaw, name, head, look}} of those who are in and awake, the head of the house first, as many as the house has places for.
func _at_home(lv: Node, bid: String, e: Dictionary) -> Dictionary:
	var out := {}
	var things: Dictionary = e["things"]
	var places: Array = ["work", "kin", "odd"].filter(func(s: String) -> bool: return things.has(s) and (things[s]["by"] as Vector3).is_finite())
	var head := String(((e["recipe"] as Dictionary).get("keeper", {}) as Dictionary).get("id", ""))
	var mine: Array = ((e["cast"] as Dictionary).get("residents", []) as Array).filter(func(r: Dictionary) -> bool: return String(r.get("home", "")) == bid)
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) == head and String(b["id"]) != head)
	for r: Dictionary in mine:
		if places.is_empty() or out.size() >= FOLK_MOST:
			break
		if not is_in(lv, e["rec"], e["cast"], bid, r):
			continue
		var first := String(r["id"]) == head
		var slot: String = places.pop_front() if first or places.size() == 1 else places.pop_at(1 if places[0] == "work" else 0)      # the work is the head's place
		var t: Dictionary = things[slot]
		var by: Vector3 = t["by"]
		var to: Vector3 = (t["pos"] as Vector3) - by if first else (e["at"] as Vector3) - by      # the head looks at the work, the others at who comes in
		var crowd := SettlementTalk.crowd_of(lv)
		var look := crowd.look_of(String(r["id"])) if crowd != null else {}
		if look.is_empty():
			look = {"role": StringName(String(r.get("role", "commoner"))), "sex": StringName(String(r.get("sex", "m"))), "age_band": StringName(String(r.get("age_band", "adult"))),
				"culture": StringName(String((e["rec"] as Dictionary).get("culture", "")))}
		out[String(r["id"])] = {"pos": by, "yaw": atan2(to.x, to.z), "name": String(r["name"]).replace("~", "").replace("  ", " "), "head": first, "look": look}
	return out


## Whether `r` is under the roof of `bid` now and not asleep: by the crowd where the place is alive, by their day's plan where it is not.
static func is_in(lv: Node, rec: Dictionary, cast: Dictionary, bid: String, r: Dictionary) -> bool:
	if HomeVisits.is_night(TownLife.hour_of(lv)):
		return false
	var crowd := SettlementTalk.crowd_of(lv)
	var w := crowd.whereabouts(int(rec.get("settlement_id", 0)), String(r["id"])) if crowd != null else {}
	if not w.is_empty():
		return String(w["kind"]) == "home" and bool(w["indoors"]) and not bool(w["asleep"]) and String(w["building"]) in ["", bid]
	for p: Dictionary in TownCity.household_today(lv, rec, bid, cast).get("residents", []):
		if String(p["id"]) == String(r["id"]):
			return SettlementDoors.place_at(p, int(TownLife.hour_of(lv)))[1] == bid
	return false


## building id -> {resident id: {pos, name, head}} of those who stand in their houses now.
func folk() -> Dictionary:
	return _in


func folk_near(pos: Vector3) -> Array:
	var out: Array = []
	for bid: String in _in:
		for id: String in _in[bid]:
			var p: Vector3 = _in[bid][id]["pos"]
			if absf(p.y - pos.y) < HomeVisits.FLOOR_H_M and Vector2(p.x - pos.x, p.z - pos.z).length() <= HomeVisits.KEEPER_REACH_M:
				out.append({"bid": bid, "id": id, "at": p})
	return out


func clear() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_up.clear()
	_in.clear()
	if _folk != null and is_instance_valid(_folk):
		_folk.queue_free()
	_folk = null


## What stands in the house `bid` now: {slot: {pos, out, name, look}}.
func things_of(bid: String) -> Dictionary:
	return (_up.get(bid, {}) as Dictionary).get("things", {})


func recipe_of(bid: String) -> Dictionary:
	return (_up.get(bid, {}) as Dictionary).get("recipe", {})


## [{bid, slot, at}] he can look at from `pos`.
func near(pos: Vector3) -> Array:
	var out: Array = []
	for bid: String in _up:
		var things := things_of(bid)
		for slot: String in things:
			var p: Vector3 = things[slot]["pos"]
			if absf(p.y - pos.y) < HomeVisits.FLOOR_H_M and Vector2(p.x - pos.x, p.z - pos.z).length() <= REACH_M:
				out.append({"bid": bid, "slot": slot, "at": p})
	return out


## The act this home has at `slot`, {} for none.
func act_at(bid: String, slot: String) -> Dictionary:
	var a: Dictionary = recipe_of(bid).get("act", {})
	return a if String(a.get("slot", "")) == slot and things_of(bid).has(slot) else {}


# ------------------------------------------------------------------ what he has done there

## building id -> the day he last lent a hand there.
static func helped(lv: Node) -> Dictionary:
	var p := TownLifeLog.of(lv.get(&"session")).part(int(lv.get(&"local_slot")), PART)
	if not p.has("helped"):
		p["helped"] = {}
	return p["helped"]


static func word(key: String, v: Dictionary = {}) -> String:
	return TownModel.fill(String((HouseRecipe.table().get("words", {}) as Dictionary).get(key, "")), v)
