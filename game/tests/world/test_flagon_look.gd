extends SceneTree
## The Flagon's taproom worked finer than a voxel (FlagonLook over VoxelCraft._tavern_hall), on the prefab itself:
##   godot --headless --path game --script res://tests/world/test_flagon_look.gd
## FL1. the older rooms have none of it: no worked faces, no fine fire, no lamp that throws shadows;
## FL2. the new rooms have it, and the body under it is the hall's own: only the log stack is more than before (the voxel furniture's count
##      and place are test_tavern_interior's and rooms_audit's);
## FL3. no hole: from four places every way one can look ends on something drawn inside the walls, but for the door and the stair's well;
## FL4. nothing drawn where one walks: no worked piece stands more than a hand out of the solid body below the height of a head, but for
##      what lies flat on the floor or stands against a wall. Planted: a bar across the way to the bar is told;
## FL5. bench tops are bare: nothing lies on a seat;
## FL6. every voxel of tableware has a worked thing of its size, within a finger each way, and nobody's old journey gets one.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const FlagonLook := preload("res://world/grammar/flagon_look.gd")
const S := 1.0 / 16.0
const HAND := 0.16
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(yes: bool, what: String) -> void:
	print(("  ok   " if yes else "  FAIL ") + what)
	_bad += 0 if yes else 1


func _worked(pf: Dictionary) -> Array:
	var out: Array = []
	var m: ArrayMesh = pf["mesh"]
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		if not uv.is_empty() and uv[0].x < 0.0:
			out.append(a)
	return out


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var old: Dictionary = Craft.new().build_prop("tavern_hall", 11, RoomsSwitch.OLD)
	var t1 := Time.get_ticks_msec()
	var pf: Dictionary = Craft.new().build_prop("tavern_hall", 11, RoomsSwitch.FIRST_PASS)
	print("  built in %d ms, the older one in %d ms (on a worker, while the valley loads)" % [Time.get_ticks_msec() - t1, t1 - t0])
	_ok(_worked(old).is_empty() and not (old["flames"] as Array).any(func(f: Dictionary) -> bool: return bool(f["fine"])) \
			and not (old["lights"] as Array).any(func(l: Dictionary) -> bool: return bool(l.get("casts", false))), "FL1 the older rooms are as they were")
	var w := _worked(pf)
	_ok(w.size() == 1 and (w[0][Mesh.ARRAY_VERTEX] as PackedVector3Array).size() > 50000, "FL2 the new room is worked")
	if w.is_empty():
		quit(1)
		return
	_ok((pf["flames"] as Array).all(func(f: Dictionary) -> bool: return bool(f["fine"])) and not (pf["flames"] as Array).is_empty(), "FL2 its fire burns in tongues")
	_holes(pf)
	var vol: VoxelVolume = pf["vol"]
	var gy := int(pf["gy"])
	var a: Array = w[0]
	_ok(_in_the_way(a, vol, gy) == "", "FL4 nothing drawn stands in a way %s" % _in_the_way(a, vol, gy))
	var fault := a.duplicate()
	var v2 := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	v2.append_array(PackedVector3Array([Vector3(1.6, 1.0, 1.0), Vector3(1.6, 1.1, 1.0), Vector3(1.6, 1.1, 1.3)]))
	fault[Mesh.ARRAY_VERTEX] = v2
	_ok(_in_the_way(fault, vol, gy) != "", "FL4 PLANTED: a bar across the way is told")
	_benches(a)
	_ware()
	_dry()
	print("test_flagon_look: %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(0 if _bad == 0 else 1)


## Rays from the middle of the room against what is drawn and against the body.
func _holes(pf: Dictionary) -> void:
	var m: ArrayMesh = pf["mesh"]
	var drawn := m.generate_triangle_mesh()
	var col: PackedVector3Array = pf["col"]
	var body := TriangleMesh.new()
	body.create_from_faces(col)
	var open := 0
	var where := ""
	for from: Vector3 in [Vector3(1.6, 1.6, 1.0), Vector3(-1.3, 1.6, 0.4), Vector3(3.6, 1.6, 2.6), Vector3(-1.3, 1.6, -2.6)]:
		for i in 900:
			var y := 1.0 - 2.0 * (float(i) + 0.5) / 900.0
			var a := float(i) * 2.39996
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var b := body.intersect_ray(from, d)
			if b.is_empty():
				continue
			var s := drawn.intersect_ray(from, d)
			var out := s.is_empty()                            # a leg may be thinner than its body, a wall may not be missing
			if not out:
				var q: Vector3 = s["position"]
				out = absf(q.x) > 6.0 or absf(q.z) > 4.6 or q.y < -0.1
			if out and not _open_way(b["position"]):
				open += 1
				where = "%s -> %s" % [from, b["position"]]
	_ok(open == 0, "FL3 no hole in what is drawn (%d ways open %s)" % [open, where])


## Where the house itself is open: the doorway and the stair's well.
static func _open_way(p: Vector3) -> bool:
	return (p.z > 4.0 and absf(p.x) < 0.85 and p.y < 2.7) or p.y > 3.4


## The first worked vertex more than a hand out of the solid body, between the ankle and the head of who walks there ("" for none).
func _in_the_way(a: Array, vol: VoxelVolume, gy: int) -> String:
	var sz := vol.get_size()
	var off := Vector3(float(sz.x) * 0.5, float(gy), float(sz.z) * 0.5)
	var mid := Vector3(float(int(sz.x / 2.0)) + 0.5, float(gy), float(int(sz.z / 2.0)) + 0.5)
	off = mid
	var r := int(ceilf(HAND / S))
	for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
		if p.y < 0.16 or p.y > 1.75 or absf(p.x) > 5.5 or absf(p.z) > 3.85 or (p.z < -3.6 and absf(p.x) < 1.1):      # against a wall, in the firebox
			continue
		var q := Vector3i((p / S + off).floor())
		var held := false
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if not held and vol.get_voxel(q.x + dx, q.y + dy, q.z + dz) != 0:
						held = true
		if not held:
			return "(%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]
	return ""


func _benches(a: Array) -> void:
	var on := ""
	for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
		if p.y < 0.53 or p.y > 0.76:
			continue
		for t: Vector3 in Craft.TAVERN_TABLES:
			var d := Vector2(p.x - t.x, p.z - t.y)
			if t.z > 0.5:
				d = Vector2(d.y, d.x)
			if absf(absf(d.y) - 0.8125) < 0.15 and absf(d.x) < 1.2:
				on = "(%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]
	_ok(on == "", "FL5 the benches are bare %s" % on)


## FL7. no rain is drawn in the room, whichever way the house is turned (FlagonDoor.box_of, ValleyShelter.rain_box).
func _dry() -> void:
	var wet: Array[String] = []
	for q in 4:
		var od := Vector3(0, 0, 1).rotated(Vector3.UP, float(q) * PI * 0.5)
		var side := Vector3(od.z, 0, -od.x)
		var mid := Vector3(30, 7, -12)
		var box := FlagonDoor.box_of({"room_center": mid, "out_dir": od, "door": mid + od * 4.4})
		for x: float in [-5.7, 0.0, 1.1, 5.7]:
			for z: float in [-4.2, 0.45, 4.2]:
				for y: float in [0.05, 1.0, 3.6]:
					if not box.has_point(mid + side * x + od * z + Vector3.UP * y):
						wet.append("%d: %s" % [q, Vector3(x, y, z)])
		if box.has_point(mid + od * 5.2 + Vector3.UP) or box.has_point(mid + side * 6.6 + Vector3.UP):
			wet.append("%d: the street is dry too" % q)
	_ok(wet.is_empty(), "FL7 it rains outside the hall and not in it %s" % str(wet))


func _ware() -> void:
	RoomsSwitch.play(RoomsSwitch.OLD)
	var before := {}
	for n: String in TableWare.NAMES:
		before[n] = AiVoxelModels.mesh(n)
	RoomsSwitch.play(RoomsSwitch.FIRST_PASS)
	var off: Array[String] = []
	for n: String in TableWare.NAMES:
		var was := (before[n] as ArrayMesh).get_aabb()
		var now := AiVoxelModels.mesh(n).get_aabb()
		var k := 0.42 if n == "tankard" else 0.16
		if AiVoxelModels.mesh(n) == before[n] or not was.grow(0.02 / k).encloses(now):
			off.append(n)
	_ok(off.is_empty(), "FL6 worked tableware keeps the size and place of the old %s" % str(off))
	var feast := AiVoxelModels.mesh("dish_feast").get_aabb()
	_ok(maxf(maxf(-feast.position.x, feast.end.x), maxf(-feast.position.z, feast.end.z)) * 0.16 <= TableSets.half_of("dish_feast") + 0.005 and feast.position.y > -0.01, "FL6 the full board takes the room it is given %s" % feast)
	var lute := FlagonLook.lute_case().get_aabb()
	_ok(AiVoxelModels.mesh("lute_case").get_aabb().grow(0.1).encloses(lute) and AiVoxelModels.mesh("minstrel_hat").get_aabb().grow(0.08).encloses(FlagonLook.minstrel_hat().get_aabb()), "FL6 lute and hat lie where the voxel ones lay %s" % lute)
	RoomsSwitch.play(RoomsSwitch.OLD)
	_ok(TableWare.NAMES.all(func(n: String) -> bool: return AiVoxelModels.mesh(n) == before[n]), "FL6 an older journey has its own")
	RoomsSwitch.leave()
