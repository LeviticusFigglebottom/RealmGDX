extends Node
## Test stand-in for ValleyWorks (docs/cloud/dg/CONTRACT.md): the same signals and the same records, put there by a test.

signal work_built(slot: int, rec: Dictionary)
signal work_removed(slot: int, rec: Dictionary)

var _works: Dictionary = {}       # slot -> [rec]
var _buildings: Dictionary = {}   # slot -> [rec]
var _next := 1


static func put_on(host: Node) -> Node:
	var old := host.get_node_or_null("ValleyWorks")
	if old != null:
		old.name = "ValleyWorksReal"
	var n: Node = (load("res://scenes/valley/dg/tests/dg_works_stand_in.gd") as GDScript).new()
	n.name = "ValleyWorks"
	host.add_child(n)
	return n


func works(slot: int) -> Array:
	return _works.get(slot, [])


func buildings(slot: int) -> Array:
	return _buildings.get(slot, [])


func add_work(slot: int, kind: String, at: Vector3) -> Dictionary:
	var r := {"id": _next, "kind": kind, "x": at.x, "y": at.y, "z": at.z, "yaw": 0.0, "mat": "timber", "slot": slot, "tick": 0}
	_next += 1
	if not _works.has(slot):
		_works[slot] = []
	(_works[slot] as Array).append(r)
	work_built.emit(slot, r)
	return r


func add_house(slot: int, at: Vector3, half: Vector2, bed: bool, roofed := true) -> void:
	if not _buildings.has(slot):
		_buildings[slot] = []
	(_buildings[slot] as Array).append({"id": _next, "centre": at, "half": half, "pieces": [], "roofed": roofed, "door": true, "hearth": false})
	_next += 1
	if bed:
		add_work(slot, "bed", at)
	else:
		add_work(slot, "roof", at)


func remove_kind(slot: int, kind: String) -> void:
	var keep: Array = []
	var gone: Array = []
	for r: Dictionary in works(slot):
		(gone if String(r["kind"]) == kind else keep).append(r)
	_works[slot] = keep
	for g: Dictionary in gone:
		work_removed.emit(slot, g)
