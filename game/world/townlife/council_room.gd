class_name CouncilRoom
extends Node3D
## Cloud CT (V91, A52): the room a town's council sits in, laid out by the agreed floor (AssemblyFloor "council":
## 7.8 x 7.8 m clear, the head at the far end, the way in opposite). No house of the walked town is that wide inside, and a
## new house would change the voxel world (every shipped cache and golden); so it is the vault under the hall's own door,
## wider than the house over it: stairs go down from that door. It stands straight below, DEPTH_M under the sill, as a box of
## its own: walls and furniture for the feet with or without a display, one voxel mesh drawn with the houses' own material.
##
## Frame: metres round the middle of the floor, the head at z -, the door at z + (AssemblyFloor's). One box list (`pieces`)
## makes both what is seen and what stops a walker, so the two cannot differ.

const S := 1.0 / 16.0
const DEPTH_M := 12.0
const HALF_X := 4.75               # to the walls: the clear floor is 3.9 to each side
const BACK_Z := -4.75
const FRONT_Z := 6.5
const HIGH_M := 3.5
const WALL := 6                    # voxels
const DOOR := Vector3(0.0, 0.0, 6.5)      # the foot of the stair, in the front wall
const CLEAR_HALF := 3.9
const ENTER := Vector3(0.0, 0.0, 5.2)
const KEEPER := Vector3(-3.1, 0.0, 5.35)
const NODE := "CouncilRoom"

var body: StaticBody3D = null
var _lights: Array[OmniLight3D] = []


## Raises the room under the door `door_name` of `world` (a ValleyWorld, its buildings standing) and tells the world that a
## body in it is not lost under the ground. Null when there is no such door.
static func raise_under(world: Node3D, parent: Node3D, door_name: String, visuals: bool, material: Material, glow: Material) -> CouncilRoom:
	var zzt := Time.get_ticks_usec()
	if door_name == "":
		return null
	zzt = LoadTrace.zz(zzt, "council_room.gd raise_under:34")
	for d: Variant in world.get(&"doors"):
		if d is Dictionary and String((d as Dictionary).get("name", "")) == door_name:
			var at: Vector3 = (d as Dictionary)["pos"]
			var r := CouncilRoom.new()
			r.name = NODE
			r.position = Vector3(at.x, at.y - DEPTH_M, at.z) - Vector3(DOOR.x, 0.0, DOOR.z)
			parent.add_child(r)
			r._stand()
			if visuals:
				r._draw(material, glow)
			(world.get(&"rooms_below") as Array).append(r.box())
			return r
	zzt = LoadTrace.zz(zzt, "council_room.gd raise_under:46")
	return null


static func of(world: Node) -> CouncilRoom:
	var zzt := Time.get_ticks_usec()
	var r: Variant = world.get(&"council_room") if world != null and is_instance_valid(world) else null
	zzt = LoadTrace.zz(zzt, "council_room.gd of:51")
	return r as CouncilRoom if r is CouncilRoom and is_instance_valid(r) else null


## The room's air in the world, a hand wider than its floor.
func box() -> AABB:
	var zzt := Time.get_ticks_usec()
	return AABB(position + Vector3(-HALF_X - 0.5, -0.5, BACK_Z - 0.5), Vector3(HALF_X * 2.0 + 1.0, HIGH_M + 1.0, FRONT_Z - BACK_Z + 1.0))


func holds(p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	return box().has_point(p)


func at(local: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return position + local


## [lo, hi, group, solid] in voxels of the room's frame (hi past the last). Nothing solid stands on the clear floor but the
## head's step, which is AssemblyFloor's own.
static func pieces() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:71")
	var x := roundi(HALF_X / S)
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:72")
	var z0 := roundi(BACK_Z / S)
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:73")
	var z1 := roundi(FRONT_Z / S)
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:74")
	var h := roundi(HIGH_M / S)
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:75")
	out.append([Vector3i(-x - WALL, -4, z0 - WALL), Vector3i(x + WALL, 0, z1 + WALL), &"floor", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:76")
	out.append([Vector3i(-x - WALL, h, z0 - WALL), Vector3i(x + WALL, h + 4, z1 + WALL), &"board", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:77")
	for sd: int in [-1, 1]:
		var lo := x if sd > 0 else -x - WALL
		out.append([Vector3i(lo, 0, z0 - WALL), Vector3i(lo + WALL, h, z1 + WALL), &"wall", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:80")
	out.append([Vector3i(-x, 0, z0 - WALL), Vector3i(x, h, z0), &"wall", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:81")
	out.append([Vector3i(-x, 0, z1), Vector3i(x, h, z1 + WALL), &"wall", true])
	# The door at the stair's foot: an oak leaf in a stone frame, set in the front wall.
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:83")
	out.append([Vector3i(-12, 0, z1 - 1), Vector3i(12, 38, z1), &"post", false])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:84")
	out.append([Vector3i(-10, 0, z1 - 2), Vector3i(10, 36, z1 - 1), &"board", false])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:85")
	for y: int in [8, 26]:
		out.append([Vector3i(-10, y, z1 - 3), Vector3i(8, y + 2, z1 - 2), &"metal", false])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:87")
	out.append([Vector3i(6, 16, z1 - 4), Vector3i(8, 19, z1 - 2), &"fitting", false])
	# Beams over the length, posts at the walls: outside the clear floor.
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:89")
	for bz: int in [-64, -24, 16, 56, 92]:
		out.append([Vector3i(-x, h - 7, bz), Vector3i(x, h, bz + 6), &"post", false])
		for sd: int in [-1, 1]:
			var px := x - 6 if sd > 0 else -x
			out.append([Vector3i(px, 0, bz), Vector3i(px + 6, h - 7, bz + 6), &"post", true])
	# The head's step and seat, a cloth behind it.
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:95")
	var st := roundi(AssemblyFloor.STEP_M / S)
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:96")
	var jz := roundi(-AssemblyFloor.RADIUS / S)
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:97")
	out.append([Vector3i(-16, 0, z0), Vector3i(16, st, jz + 9), &"board", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:98")
	out.append([Vector3i(-7, st, jz - 12), Vector3i(7, st + 7, jz - 3), &"post", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:99")
	out.append([Vector3i(-7, st + 7, jz - 14), Vector3i(7, st + 26, jz - 11), &"post", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:100")
	out.append([Vector3i(-13, 14, z0), Vector3i(13, h - 8, z0 + 1), &"cloth", false])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:101")
	out.append([Vector3i(-9, 24, z0 + 1), Vector3i(9, 26, z0 + 2), &"trim", false])
	# A carpet from the door to the middle, where the word is taken: flat, stepped on.
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:103")
	out.append([Vector3i(-11, 0, -4), Vector3i(11, 1, z1 - 4), &"carpet", false])
	# The keeper's desk by the door and the records behind it; lights; a bench along the other front corner.
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:105")
	out.append([Vector3i(-62, 0, 72), Vector3i(-38, 13, 78), &"post", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:106")
	out.append([Vector3i(-63, 13, 71), Vector3i(-37, 14, 79), &"board", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:107")
	out.append([Vector3i(-54, 14, 73), Vector3i(-46, 15, 77), &"candle", false])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:108")
	out.append([Vector3i(-x, 0, z1 - 8), Vector3i(-x + 28, 30, z1), &"post", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:109")
	for y: int in [4, 13, 22]:
		for bx in 6:
			out.append([Vector3i(-x + 2 + bx * 4, y, z1 - 9), Vector3i(-x + 5 + bx * 4, y + 6, z1 - 8), &"records", false])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:112")
	out.append([Vector3i(36, 0, z1 - 9), Vector3i(70, 7, z1 - 2), &"board", true])
	zzt = LoadTrace.zz(zzt, "council_room.gd pieces:113")
	return out


## Where candles burn: stands in the corners outside the clear floor, and the one on the desk.
static func candles() -> Array[Vector3]:
	var zzt := Time.get_ticks_usec()
	return [Vector3(-4.3, 1.7, -4.3), Vector3(4.3, 1.7, -4.3), Vector3(4.3, 1.7, 3.9), Vector3(-3.6, 0.95, 4.7)]


## The two rings of lights hung from the beams: over the council, and over those who listen.
static func rings() -> Array[Vector3]:
	var zzt := Time.get_ticks_usec()
	return [Vector3(0.0, 2.45, -1.31), Vector3(0.0, 2.45, 3.69)]


func _stand() -> void:
	var zzt := Time.get_ticks_usec()
	body = StaticBody3D.new()
	zzt = LoadTrace.zz(zzt, "council_room.gd _stand:128")
	body.name = "Walls"
	zzt = LoadTrace.zz(zzt, "council_room.gd _stand:129")
	body.collision_layer = 1
	zzt = LoadTrace.zz(zzt, "council_room.gd _stand:130")
	body.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "council_room.gd _stand:131")
	add_child(body)
	zzt = LoadTrace.zz(zzt, "council_room.gd _stand:132")
	for p: Array in pieces():
		if not bool(p[3]):
			continue
		var lo := Vector3(p[0] as Vector3i) * S
		var hi := Vector3(p[1] as Vector3i) * S
		var sh := BoxShape3D.new()
		sh.size = hi - lo
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.position = (lo + hi) * 0.5
		body.add_child(cs)


func _draw(material: Material, glow: Material) -> void:
	var zzt := Time.get_ticks_usec()
	var pal := VoxelPalette.new(&"dungeon")
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:147")
	var lo := Vector3i(roundi(-HALF_X / S) - WALL, -4, roundi(BACK_Z / S) - WALL)
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:148")
	var hi := Vector3i(roundi(HALF_X / S) + WALL, roundi(HIGH_M / S) + 4, roundi(FRONT_Z / S) + WALL)
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:149")
	var vol := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:150")
	vol.create(hi - lo)
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:151")
	pal.apply_to(vol)
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:152")
	for p: Array in pieces():
		var a := (p[0] as Vector3i) - lo
		var b := (p[1] as Vector3i) - lo - Vector3i.ONE
		var g := look(pal, p[2])
		var k := g.size() - 2 if p[2] in [&"carpet", &"cloth"] else int(VoxelVolume.hash3(a.x, a.y, a.z) * g.size()) % g.size()
		vol.fill_box(a, b, g[k])
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:158")
	_course(vol, pal, lo, hi)
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:159")
	for c: Vector3 in candles():
		var v := Vector3i((c / S).round()) - lo
		if c.y > 1.0:
			vol.fill_box(Vector3i(v.x, 4, v.z), Vector3i(v.x, v.y - 3, v.z), look(pal, &"metal")[0])
			vol.fill_box(Vector3i(v.x - 2, 4, v.z - 2), Vector3i(v.x + 2, 4, v.z + 2), look(pal, &"metal")[1])
			vol.fill_box(Vector3i(v.x - 2, v.y - 3, v.z - 2), Vector3i(v.x + 2, v.y - 3, v.z + 2), look(pal, &"metal")[1])
		vol.fill_box(Vector3i(v.x, v.y - 2, v.z), Vector3i(v.x, v.y - 1, v.z), look(pal, &"candle")[1])
		vol.set_voxel(v.x, v.y, v.z, look(pal, &"flame")[0])
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:167")
	for c: Vector3 in rings():
		var v := Vector3i((c / S).round()) - lo
		vol.fill_box(Vector3i(v.x, v.y, v.z), Vector3i(v.x, 4 + roundi(HIGH_M / S) - 8, v.z), look(pal, &"metal")[0])
		for dx in range(-9, 10):
			for dz in range(-9, 10):
				var d := Vector2(dx, dz).length()
				if (d >= 7.5 and d <= 9.2) or ((dx == 0 or dz == 0) and d < 8.0):
					vol.set_voxel(v.x + dx, v.y, v.z + dz, look(pal, &"metal")[1])
		for k in 8:
			var o := Vector2.from_angle(TAU * (k + 0.5) / 8.0) * 8.2
			var f := v + Vector3i(roundi(o.x), 1, roundi(o.y))
			vol.set_voxel(f.x, f.y, f.z, look(pal, &"candle")[1])
			vol.set_voxel(f.x, f.y + 1, f.z, look(pal, &"flame")[0])
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:180")
	var mesh: ArrayMesh = vol.build_mesh(Vector2i.ZERO, Vector2i(hi.x - lo.x, hi.z - lo.z), S, Vector3(lo))
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:181")
	if mesh != null and mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.name = "Drawn"
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, glow if mesh.surface_get_name(i) == "glow" else material)
		add_child(mi)
	zzt = LoadTrace.zz(zzt, "council_room.gd _draw:188")
	for c: Vector3 in rings() + candles():
		var high := c.x == 0.0
		var l := OmniLight3D.new()
		l.position = c + (Vector3(0.0, -0.35, 0.0) if high else Vector3(-signf(c.x) * 0.3, 0.25, 0.0))
		l.light_color = Color.html(String((TownCouncilHall.cfg().get("materials", {}) as Dictionary).get("light", "#ffffff")))
		l.light_energy = 3.0 if high else 1.2
		l.omni_range = 9.0 if high else 5.0
		l.omni_attenuation = 1.2
		l.distance_fade_enabled = true
		l.distance_fade_begin = 9.0
		l.distance_fade_length = 2.5
		add_child(l)
		_lights.append(l)


## The theme's palette group for one of the room's own materials (council_hall.json `materials`).
static func look(pal: VoxelPalette, what: StringName) -> Array:
	var zzt := Time.get_ticks_usec()
	return pal.groups[StringName(String((TownCouncilHall.cfg().get("materials", {}) as Dictionary).get(what, "stone")))]


## Joints and tones over the plain boxes: flags underfoot, coursed stone in the walls' faces.
func _course(vol: VoxelVolume, pal: VoxelPalette, lo: Vector3i, hi: Vector3i) -> void:
	var zzt := Time.get_ticks_usec()
	var n := hi - lo
	zzt = LoadTrace.zz(zzt, "council_room.gd _course:211")
	var flags := look(pal, &"floor")
	zzt = LoadTrace.zz(zzt, "council_room.gd _course:212")
	var mortar: int = look(pal, &"joint")[0]
	zzt = LoadTrace.zz(zzt, "council_room.gd _course:213")
	var stone := look(pal, &"wall")
	zzt = LoadTrace.zz(zzt, "council_room.gd _course:214")
	for z in range(WALL, n.z - WALL):
		for x in range(WALL, n.x - WALL):
			if vol.get_voxel(x, 4, z) != 0:
				continue
			var row := z / 10
			var fx := x + (row % 2) * 7
			vol.set_voxel(x, 3, z, mortar if z % 10 == 0 or fx % 14 == 0 else flags[int(VoxelVolume.hash3(fx / 14, 0, row) * flags.size()) % flags.size()])
	zzt = LoadTrace.zz(zzt, "council_room.gd _course:221")
	for y in range(4, n.y - 4):
		var course := y / 5
		for side in 4:
			var along := n.x if side < 2 else n.z
			for a in range(WALL, along - WALL):
				var p: Vector3i = [Vector3i(a, y, WALL - 1), Vector3i(a, y, n.z - WALL), Vector3i(WALL - 1, y, a), Vector3i(n.x - WALL, y, a)][side]
				var off := a + course % 2 * 6
				vol.set_voxel(p.x, p.y, p.z, mortar if y % 5 == 0 or off % 12 == 0 else stone[int(VoxelVolume.hash3(off / 12, course, side) * stone.size()) % stone.size()])
