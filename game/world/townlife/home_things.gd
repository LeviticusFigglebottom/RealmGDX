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

var _root: Node3D = null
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
		things[String(s["slot"])] = {"pos": s["pos"], "out": Vector3(sin(float(s["yaw"])), 0.0, cos(float(s["yaw"]))), "name": t["name"], "look": t["look"]}
	_up[bid] = {"node": n, "at": (h["door"] as Dictionary)["door"], "things": things, "recipe": r}
	return true


func clear() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_up.clear()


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
