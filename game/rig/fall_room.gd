class_name FallRoom
extends RefCounted
## Which way a person goes down, for everybody who falls: the hero, the people of a town, the foes of the valley (RigActor._topple)
## and the armed foes below ground (PersonFoe). A counter, a table or a wall he does not fall into: he turns from it as he drops,
## by no more than it takes, and lies where there is room for the length of him. Where there is none, where there is most.

const ROOM_M := 1.6              # his length on the ground, from where he stood
const TURNS: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8, 2.5, -2.5, PI]

static var on := true            # (false: the tests' planted fault)


## `way`: where the fall itself would take him, level, in the world.
static func way(space: PhysicsDirectSpaceState3D, at: Vector3, way_: Vector3) -> Vector3:
	var best := way_
	var most := 0.0
	for turn: float in TURNS:
		var d := way_.rotated(Vector3.UP, turn)
		var room := ROOM_M
		for up: float in [0.3, 0.7]:         # a bench, a table
			for side: float in [-0.22, 0.22]:
				var from := at + Vector3(0.0, up, 0.0)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * ROOM_M + d.cross(Vector3.UP) * side, HitSweeper.WORLD_LAYER))
				if not hit.is_empty():
					room = minf(room, from.distance_to(hit.position))
		if room > most + 0.05:
			most = room
			best = d
		if room >= ROOM_M:
			break
	return best


## The fall `anim` has just begun (RigAnimator.begin_death) of the figure `body`, turned to where there is room.
static func turn(anim: RigAnimator, body: Node3D) -> void:
	if not on or not body.is_inside_tree():
		return
	var b := body.global_transform.basis.orthonormalized()
	anim.topple_dir = b.inverse() * way(body.get_world_3d().direct_space_state, body.global_position, b * anim.topple_dir)
