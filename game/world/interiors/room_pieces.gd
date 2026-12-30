class_name RoomPieces
extends RefCounted
## Which voxels of a building are one piece of furniture, noted while a builder draws (RoomAudit reads the finished voxels and
## cannot tell a crate from the wall behind it). A builder gets one in its plan ("pieces") when somebody asks: the audit
## (tools/rooms/audit_rooms.gd) and RoomFit, which moves pieces. Without one nothing is noted. It never changes what is drawn.
##
## open(kind) .. close(): every voxel written between them is the piece's; pieces opened inside a piece (the jars of a
## shelf) are part of it. A voxel written over what stood there already is told against both.

const FLAT: Array[String] = ["rug", "floor_rug", "rag_rug", "bearskin", "half_timber", "wainscot", "panel", "door", "timber_face", "mouse_hole", "cobweb"]
const SHELVES: Array[String] = ["wall_shelf", "stocked_shelf"]                      # their back may be let a voxel into the wall
const IN_WALL: Array[String] = ["hearth", "tapestry", "wall_map", "peg_rail"]      # let into the wall, or hung on it

var list: Array[Dictionary] = []      # {kind, lo, hi, n, vox: {Vector3i: id}, hit: {other piece's index, or -1 for the building: voxels}}
var owner := {}                       # Vector3i -> index in `list`
var layers := {}                      # Vector3i -> [[owner, id] ..], first what stood there before any piece
var _depth := 0
var _cur := -1


func open(kind: StringName) -> void:
	_depth += 1
	if _depth == 1:
		_cur = list.size()
		list.append({"kind": String(kind).trim_prefix("_"), "lo": Vector3i.ONE * 9999, "hi": Vector3i.ONE * -9999, "n": 0, "vox": {}, "hit": {}})


func close() -> void:
	_depth = maxi(_depth - 1, 0)
	if _depth == 0:
		_cur = -1


## Before `id` is written at `p`, where `old` stands.
func note(p: Vector3i, old: int, id: int) -> void:
	var was := int(owner.get(p, -1))
	if _cur < 0:
		if layers.has(p):
			(layers[p] as Array).append([-1, id])
		if was >= 0 and id != old:
			_hit(was, -1)
			owner.erase(p)
		return
	var me := list[_cur]
	if old != 0 and was != _cur:
		_hit(_cur, was)
	if not layers.has(p):
		layers[p] = [[-1, old]]
	var l: Array = layers[p]
	if int(l.back()[0]) == _cur:
		l.back()[1] = id
	else:
		l.append([_cur, id])
	if id == 0:
		owner.erase(p)
		(me["vox"] as Dictionary).erase(p)
		return
	owner[p] = _cur
	me["vox"][p] = id
	me["lo"] = (me["lo"] as Vector3i).min(p)
	me["hi"] = (me["hi"] as Vector3i).max(p)
	me["n"] = int(me["n"]) + (0 if was == _cur else 1)


## What stands at `p` when the pieces in `out` are taken away.
func beneath(p: Vector3i, out: Dictionary) -> int:
	var l: Array = layers.get(p, [])
	for i in range(l.size() - 1, -1, -1):
		if not out.has(int(l[i][0])):
			return int(l[i][1])
	return 0


func _hit(a: int, b: int) -> void:
	var h: Dictionary = list[a]["hit"]
	h[b] = int(h.get(b, 0)) + 1


## [[piece, other ("" the building), voxels]] for each pair that shares more than a touch: over `least` voxels and a twentieth
## of the smaller piece.
func clips(least := 4) -> Array:
	var out: Array = []
	for i in list.size():
		var a := list[i]
		if String(a["kind"]) in FLAT:
			continue
		for j: int in a["hit"]:
			var n := int(a["hit"][j])
			var small := int(a["n"]) if j < 0 else mini(int(a["n"]), int(list[j]["n"]))
			if n <= least or n * 20 < small or (j >= 0 and String(list[j]["kind"]) in FLAT):
				continue
			if j < 0 and IN_WALL.any(func(k: String) -> bool: return String(a["kind"]).contains(k)):
				continue
			if j < 0 and String(a["kind"]) in SHELVES:
				var box: Vector3i = (a["hi"] as Vector3i) - (a["lo"] as Vector3i) + Vector3i.ONE
				if n <= maxi(box.x, box.z) * box.y:
					continue
			out.append([a["kind"], "" if j < 0 else list[j]["kind"], n, a["lo"], i])
	return out
