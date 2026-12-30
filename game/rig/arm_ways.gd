class_name ArmWays
extends RefCounted
## Where hand and elbow go in each cut. The fist and the weapon's line are keyed. How the hand lies round the handle and where on its
## circle between shoulder and wrist the elbow lies is free, and what of it spares the wrist, the body and the face changes through the
## cut. Looked for tick by tick (RigPoseKit._wrist_pole) the elbow had now one, now the other side and changed over in one tick: upper
## arm and forearm turned by up to 180 degrees while the hand went on. A way with no step over some ten degrees a tick exists in every
## cut, but at the turn one must know where the cut goes. So it is found once, over the whole cut, by tools/rig/arm_ways_bake.gd, and
## lies in arm_ways_table.gd: the hand's `up` and the direction from the line shoulder to wrist to the elbow (the torso's axes, in
## hundredths), STEP of them from key to key. A new key wants a new table (test_arm_ways tells).

const Table := preload("res://rig/arm_ways_table.gd")
static var on := true              # (tests plant false: as it was)
static var _rows := {}


static func has(key: String) -> bool:
	return Table.WAYS.has(key)


## In cut `key` at `at_key` (0: the stance, 1: drawn back, 2: the middle, 3: the end, 4: the stance) the hand's up (what 0) or the
## elbow's direction (what 1); ZERO: no such way.
static func at(key: String, at_key: float, what: int) -> Vector3:
	if not _rows.has(key):
		_rows[key] = PackedFloat32Array(Table.WAYS.get(key, []))
	var row: PackedFloat32Array = _rows[key]
	if row.is_empty():
		return Vector3.ZERO
	var x := clampf(at_key, 0.0, 4.0) * Table.STEP
	var n := mini(int(x), 4 * Table.STEP - 1)
	var i := n * 6 + what * 3
	return Vector3(row[i], row[i + 1], row[i + 2]).lerp(Vector3(row[i + 6], row[i + 7], row[i + 8]), x - float(n))
