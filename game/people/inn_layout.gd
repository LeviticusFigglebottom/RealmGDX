class_name InnLayout
extends RefCounted
## Where the inn regulars sit, in dungeon voxel coordinates (the same anchors DungeonInn._patrons() makes from
## DungeonPlan.inn_patrons_reference()), plus the innkeeper's spot and the guard's post. The presenter converts with
## the scene's own `vpos()`; tests use VOXEL_M (1/16 m) directly. Read-only reuse of world/ data; nothing is edited.

const DungeonPlanT := preload("res://world/plans/dungeon_plan.gd")

const FY := 48
const VOXEL_M := 1.0 / 16.0
const EYE_M := 1.1
## Extra spots that are not patron seats.
const EXTRA := {
	&"innkeeper": {"seat": Vector2(318.5, 450.5), "yaw": -PI / 2.0},
	&"door": {"seat": Vector2(300.5, 480.5), "yaw": PI},
}


## Seats that differ from the reference, so that the first look from the door goes past them to the fire: the sleeper at the
## far side of the long table, his face to the door (MOVED_YAW; round nine: five voxels further along the bench, out of the
## middle of the 15-degree arrival view), the bard a step off, and the armchair twelve voxels nearer the hearth wall, beside the
## fire (InnEvening._shift_armchair moves the chair).
## Session P: the sleeper is back at x 222.5 (the round-eight seat). Round nine's five voxels toward the bar put his
## eye 3.78 m from the carter's (Harl, leaning on the bar with his back to the room), inside CrimeWitness.HEAR_RANGE
## (4 m), so every theft from Tobble was "heard" by a man facing away, and with six of eight in the room as witnesses
## no rumour was left to travel (test_crime_chain). At 222.5 the carter is 4.08 m off. Round ten moved the arrival
## view to ARRIVE_V, from where Tobble sits ~32 degrees off its axis either way (test_followups F4 asks >= 10).
## Keep the sleeper > 4 m (64 voxels) from the carter: test_crime_chain checks the carter is no witness.
const CHAIR_SHIFT := -12            # along x
const CHAIR_SHIFT_Z := -12          # round nine: and north, so the doorway sees past its back into the firebox
const MOVED := {&"sleeper": Vector2(222.5, 436.5), &"pipe_elder": Vector2(154.5 + CHAIR_SHIFT, 443.5 + CHAIR_SHIFT_Z),
	&"bard": Vector2(172.5, 481.5)}
const MOVED_YAW := {&"sleeper": PI}


## seat name -> {pos: Vector3 (voxels, floor level), yaw, facing: Vector3}
static func seats() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "inn_layout.gd seats:39")
	for e: Dictionary in DungeonPlanT.inn_patrons_reference():
		var seat: Vector2 = MOVED.get(StringName(e.name), e.seat)
		var yaw: float = atan2(e.face.x - seat.x, e.face.y - seat.y) if e.has("face") else float(MOVED_YAW.get(StringName(e.name), e.yaw))
		out[StringName(e.name)] = _spot(seat, yaw, 60 if e.get("deck", false) else 0)
	zzt = LoadTrace.zz(zzt, "inn_layout.gd seats:43")
	for k: StringName in EXTRA:
		out[k] = _spot(EXTRA[k].seat, EXTRA[k].yaw, 0)
	zzt = LoadTrace.zz(zzt, "inn_layout.gd seats:45")
	return out


static func _spot(seat: Vector2, yaw: float, dy: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"pos": Vector3(seat.x, FY + dy, seat.y), "yaw": yaw, "facing": Vector3(sin(yaw), 0.0, cos(yaw))}


## Eye position in metres (tests and the default witness pass).
static func eye_m(spot: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p: Vector3 = spot.pos
	zzt = LoadTrace.zz(zzt, "inn_layout.gd eye_m:55")
	return Vector3(p.x * VOXEL_M, p.y * VOXEL_M + EYE_M, p.z * VOXEL_M)


## Observer list for CrimeWitness from the store's current schedules (who is at the venue, awake, facing where).
static func observers(store: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := seats()
	zzt = LoadTrace.zz(zzt, "inn_layout.gd observers:61")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "inn_layout.gd observers:62")
	for id in store.people_at(store.venue):
		if store.is_player(id):
			continue
		var seat: StringName = store.extra.get(id, {}).get("seat", &"")
		if not s.has(seat):
			continue
		var sc: Dictionary = store.schedule.get(id, {})
		out.append({"id": id, "pos": eye_m(s[seat]), "facing": s[seat].facing,
			"awake": StringName(sc.get("activity", "")) != &"sleep"})
	zzt = LoadTrace.zz(zzt, "inn_layout.gd observers:71")
	return out
