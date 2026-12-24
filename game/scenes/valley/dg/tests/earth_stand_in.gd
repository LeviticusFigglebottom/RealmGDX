extends Node3D
## A stand-in for ValleyEarth in the ways' tests: the interface of docs/cloud/dg/CONTRACT.md over a dictionary of edits,
## with no mesh and no collision. Used only where the real node is not under the valley. Named "ValleyEarth".

signal earth_changed(slot: int, cells: Array[Vector3i], what: StringName)

var base := Callable()                    # (x, z) -> natural ground height
var edits := {}                           # Vector3i -> material (0: dug)
var guards := {}
var refuse := false                       # planted fault: a ground nobody can dig


static func under(lv: Node) -> Node:
	var n := new()
	n.name = "ValleyEarth"
	n.base = Callable(lv.get(&"world"), &"terrain_y_at")
	lv.add_child(n)
	return n


func top(cx: int, cz: int) -> int:
	return roundi(float(base.call((cx + 0.5) * 0.25, (cz + 0.5) * 0.25)) / 0.25)


func solid(c: Vector3i) -> bool:
	return int(edits[c]) != 0 if edits.has(c) else c.y < top(c.x, c.z)


func material(c: Vector3i) -> int:
	return int(edits[c]) if edits.has(c) else (2 if c.y < top(c.x, c.z) else 0)


func ground_y(x: float, z: float) -> float:
	var cx := floori(x / 0.25)
	var cz := floori(z / 0.25)
	var y := top(cx, cz) + 8
	while y > top(cx, cz) - 40 and not solid(Vector3i(cx, y, cz)):
		y -= 1
	return (y + 1) * 0.25


func dug_depth(x: float, z: float) -> float:
	return maxf(0.0, top(floori(x / 0.25), floori(z / 0.25)) * 0.25 - ground_y(x, z))


func may_dig(_slot: int, _c: Vector3i) -> Dictionary:
	return {"ok": not refuse, "reason": "", "deed": &""}


func dig(slot: int, cells: Array[Vector3i], _tool: StringName) -> Dictionary:
	var gone: Array[Vector3i] = []
	for c: Vector3i in cells:
		if solid(c) and not refuse:
			edits[c] = 0
			gone.append(c)
	if not gone.is_empty():
		earth_changed.emit(slot, gone, &"dug")
	return {"ok": not gone.is_empty(), "dug": gone.size(), "reason": ""}


func set_block(slot: int, c: Vector3i, mat: int) -> Dictionary:
	if solid(c):
		return {"ok": false}
	edits[c] = mat
	earth_changed.emit(slot, [c] as Array[Vector3i], &"filled")
	return {"ok": true}


func add_guard(id: StringName, fn: Callable) -> void:
	guards[id] = fn


func open_between(a: Vector3, b: Vector3) -> bool:
	var from := Vector3i((a / 0.25).floor())
	var to := Vector3i((b / 0.25).floor())
	var seen := {from: true}
	var q: Array[Vector3i] = [from]
	var i := 0
	while i < q.size() and q.size() < 20000:
		var c := q[i]
		i += 1
		if c == to:
			return true
		for d: Vector3i in [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var n := c + d
			if not seen.has(n) and not solid(n) and n.y <= top(n.x, n.z) + 1:
				seen[n] = true
				q.append(n)
	return false
