class_name TableThings
extends Node3D
## What stands on a room's tables at its true size: tankards, loaves, cheeses, plates (tools/ai_props/aip_things.py,
## table_things). DungeonKit.lay lists them in the builder's `anchors.laid` as [model, foot in voxels, turn]; the scene that
## has the builder makes one of these from the list. One draw call a model.
## A sitter's tankard is one of these: HandRests claims it, turns its handle to him, and takes it off the table while it is
## in his hand. What the table under it no longer holds up falls to what is below. Only looks: nothing here is saved.

const GROUP := &"table_things"
const TANKARD := "tankard"
const SPARE := 16                      # tankards that may yet be laid before somebody
const HELD_UP_M := 0.05                # a thing this far over a surface still stands on it
const FALL_MPS := 2.4

var things: Array[Dictionary] = []     # {model, at: Vector3, yaw, i: row in its model's draw, stood: bool, to: y it falls to}
var _draws := {}                       # model -> MultiMeshInstance3D
var _next := 0
var _falling := false


## `laid`: see above; `to_world` turns a place in voxels into metres. Null when there is nothing to lay.
static func make(laid: Array, to_world: Callable) -> TableThings:
	if laid.is_empty():
		return null
	var t := TableThings.new()
	t.name = "TableThings"
	var n := {TANKARD: SPARE}
	for e: Array in laid:
		n[String(e[0])] = int(n.get(String(e[0]), 0)) + 1
	for m: String in n:
		var d := AiVoxelModels.make_multimesh("Laid_" + m, m, n[m])
		t._draws[m] = d
		t.add_child(d)
	for e: Array in laid:
		t._add(String(e[0]), to_world.call(e[1]) as Vector3, float(e[2]))
	t.add_to_group(GROUP)
	return t


func _add(model: String, at: Vector3, yaw: float) -> int:
	var mm := (_draws[model] as MultiMeshInstance3D).multimesh
	if mm.visible_instance_count >= mm.instance_count:
		return -1
	things.append({model = model, at = at, yaw = yaw, i = mm.visible_instance_count, stood = false, to = NAN, owner = 0, off = false})
	mm.visible_instance_count += 1
	_place(things.size() - 1)
	return things.size() - 1


## Where thing `k` stands, as its mesh is drawn.
func xf(k: int) -> Transform3D:
	var t := things[k]
	if t.model == TANKARD:
		return AiProps.tankard_at(t.at, t.yaw)
	return Transform3D(Basis(Vector3.UP, t.yaw), t.at)


func _place(k: int) -> void:
	var t := things[k]
	var x := xf(k)
	if t.off:
		x = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.at)
	(_draws[t.model] as MultiMeshInstance3D).multimesh.set_instance_transform(t.i, x)


## The tankard for somebody who would take it at `at`: the nearest nobody has claimed within `near` metres, brought there
## (nothing else may stand in the way), or a new one. Its handle is on the side `yaw` points away from. -1: no room for it.
func claim(who: int, at: Vector3, yaw: float, near := 0.45) -> int:
	var best := -1
	for k in things.size():
		var t := things[k]
		if t.model == TANKARD and t.owner == 0 and is_nan(t.to) and t.at.distance_to(at) < near and (best < 0 or t.at.distance_to(at) < things[best].at.distance_to(at)):
			best = k
	for k in things.size():
		if k != best and things[k].at.distance_to(at) < _wide(things[k].model) + 0.07:
			return -1
	if best < 0:
		best = _add(TANKARD, at, yaw)
		if best < 0:
			return -1
	things[best].at = at
	things[best].yaw = yaw
	things[best].owner = who
	_place(best)
	return best


static func _wide(model: String) -> float:
	var s := AiVoxelModels.size_m(model)
	return 0.07 if model == TANKARD else maxf(s.x, s.z) * 0.5


## He goes: it stays where it is for whoever sits down next.
func release(k: int) -> void:
	things[k].owner = 0
	take(k, false)


## Off the table into a hand (`gone`), or back.
func take(k: int, gone: bool) -> void:
	if bool(things[k].off) != gone:
		things[k].off = gone
		_place(k)


func standing(k: int) -> bool:
	return is_nan(things[k].to)


## One thing a tick is asked whether anything still holds it up.
func _physics_process(dt: float) -> void:
	if things.is_empty():
		return
	if _falling:
		_fall(dt)
	_next = (_next + 1) % things.size()
	var t := things[_next]
	if not is_nan(t.to):
		return
	var q := PhysicsRayQueryParameters3D.create(t.at + Vector3(0, 0.03, 0), t.at - Vector3(0, 4.0, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var y: float = (hit.position as Vector3).y if not hit.is_empty() else -INF
	if t.at.y - y < HELD_UP_M:
		t.stood = true
	elif t.stood:                          # not before the room's floor and tables are there to stand on
		t.to = y if y > -INF else t.at.y - 4.0
		t.owner = 0
		_falling = true


func _fall(dt: float) -> void:
	_falling = false
	for k in things.size():
		var t := things[k]
		if is_nan(t.to):
			continue
		t.at.y = maxf(t.to, t.at.y - FALL_MPS * dt)
		_place(k)
		if t.at.y <= t.to:
			t.to = NAN
			t.stood = false
		else:
			_falling = true
