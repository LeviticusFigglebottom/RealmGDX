extends Node3D
## M2 rig test scene: the reference slice (the village tile of the region) with collision, the player
## (1st person by default, V for 3rd) and three rigged practice dummies walking patrols, plus a rigged
## villager sitting by the campfire talking (the seated-action vocabulary on the new rig).
## Controls: see PlayerController. Run: godot --path spikes/rig res://scenes/rig/rig_village.tscn

const S := 1.0 / 16.0
const OFF := Vector3(-SliceBuilder.NX / 2.0, 0.0, -SliceBuilder.NZ / 2.0)   # slice.gd's offset
const COLLIDE := Rect2i(32, 64, 288, 256)   # voxel columns given collision (the village and the camp)
const SPAWN := Vector2(118, 214)
## Patrols (voxel x, z): before the cottage's front, west of the camp, along the east gable.
const PATROLS := [
	[Vector2(150, 190), Vector2(196, 190), Vector2(196, 214), Vector2(150, 214)],
	[Vector2(96, 196), Vector2(96, 236), Vector2(80, 236)],
	[Vector2(222, 128), Vector2(222, 176)],
]

var slice: Node3D
var player: PlayerController
var dummies: Array[NpcDummy] = []
var sitter: NpcDummy


func _ready() -> void:
	slice = load("res://scenes/slice/slice.tscn").instantiate()
	slice.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(slice)
	var t0 := Time.get_ticks_msec()
	_collision()
	print("RigVillage: collision for %d x %d voxels in %d ms" % [COLLIDE.size.x, COLLIDE.size.y, Time.get_ticks_msec() - t0])
	var mat: Material = slice.get("_mat_voxel")
	var glow: Material = slice.get("_mat_glow")
	var b: RegionBuilder = slice.get("builder")
	var fire: Vector3i = b.anchors[&"fire"]
	player = RigWorld.spawn_player(self, at(SPAWN), _yaw(SPAWN, Vector2(196, 214)), mat, glow)
	player.cam.make_current()
	for i in PATROLS.size():
		var pts: Array = PATROLS[i]
		var fam: StringName = [&"", &"blade", &"heavy"][i]
		var d := RigWorld.spawn_dummy(self, at(pts[0]), _yaw(pts[0], pts[1]), mat, glow, RigWorld.LOOKS[i + 1], 100 + i, fam,
				&"brute" if i == 2 else &"default")
		for p: Vector2 in pts:
			d.patrol.append(at(p))
		d.block_mode = &"react" if i == 1 else &"never"
		d.retaliate = i == 1
		dummies.append(d)
	# A villager on the ground by the fire, talking (the old seated-action vocabulary on the new rig).
	var seat := Vector2(fire.x - 14, fire.z + 4)
	sitter = RigWorld.spawn_dummy(self, at(seat), _yaw(seat, Vector2(fire.x, fire.z)), mat, glow, RigWorld.LOOKS[4], 200, &"")
	sitter.sitting = &"sit_ground"
	sitter.anim.action = &"talk"


## World position standing on the ground at a voxel column.
func at(c: Vector2) -> Vector3:
	var b: RegionBuilder = slice.get("builder")
	return (Vector3(c.x, b.gh(int(c.x), int(c.y)) + 1.3, c.y) + OFF) * S


static func _yaw(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


func _collision() -> void:
	var root := Node3D.new()
	root.name = "Collision"
	add_child(root)
	var b: RegionBuilder = slice.get("builder")
	for cz in range(COLLIDE.position.y, COLLIDE.end.y, 64):
		for cx in range(COLLIDE.position.x, COLLIDE.end.x, 64):
			RigWorld.add_collision(root, b.volume.build_collision(Vector2i(cx, cz), Vector2i(cx + 64, cz + 64), S, OFF))
