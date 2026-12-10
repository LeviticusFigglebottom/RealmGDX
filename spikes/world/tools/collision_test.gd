extends SceneTree
## Collision winding + coverage check (M1 Track V, V5).
## For VoxelVolume.build_collision (legacy), VoxelWorld (default winding) and VoxelWorld (legacy winding):
##   - ray down onto a floor with hit_back_faces = false (which side is the front?)
##   - a capsule CharacterBody3D dropped onto the floor and pushed into a wall, backface_collision = false
##   - face area per section vs the legacy greedy pass, and timing on the region volume.
## godot --headless --path spikes/world --script res://tools/collision_test.gd -- <out.json>

var results := {}
var cases := []
var step := 0


func _initialize() -> void:
	var vol := VoxelVolume.new()
	vol.create(Vector3i(128, 64, 128))
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(127, 9, 127), 1)        # floor: top at y = 10 voxels
	vol.fill_box(Vector3i(70, 10, 0), Vector3i(79, 40, 127), 1)      # wall: x 70..79
	vol.set_palette_entry(1, Color(0.5, 0.5, 0.5), 0.0, false)
	var w := VoxelWorld.new()
	w.import_volume(vol, Vector3i.ZERO, w.register_volume_palette(vol, false))
	var S := 1.0 / 16.0
	w.set_mesh_params(S, Vector3.ZERO)
	var faces_legacy := vol.build_collision(Vector2i(0, 0), Vector2i(128, 128), S, Vector3.ZERO)
	var faces_world := PackedVector3Array()
	var faces_world_legacy := PackedVector3Array()
	for sx in 2:
		for sz in 2:
			faces_world.append_array(w.build_section_collision(Vector3i(sx, 0, sz)))
	w.set_legacy_collision_winding(true)
	for sx in 2:
		for sz in 2:
			faces_world_legacy.append_array(w.build_section_collision(Vector3i(sx, 0, sz)))
	w.set_legacy_collision_winding(false)
	results["area_legacy"] = _area(faces_legacy)
	results["area_world"] = _area(faces_world)
	results["tris_legacy"] = faces_legacy.size() / 3
	results["tris_world"] = faces_world.size() / 3
	cases = [["volume_legacy", faces_legacy], ["world_default", faces_world], ["world_legacy_winding", faces_world_legacy]]
	_region_bench(S)
	physics_frame.connect(_on_physics)


func _area(f: PackedVector3Array) -> float:
	var a := 0.0
	for i in range(0, f.size(), 3):
		a += (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length() * 0.5
	return a


func _region_bench(S: float) -> void:
	if not FileAccess.file_exists("res://cache/region.bin"):
		return
	var vol := VoxelVolume.new()
	vol.create(Vector3i(768, 256, 704))
	vol.set_data(FileAccess.get_file_as_bytes("res://cache/region.bin"))
	var pal := RegionBuilder.new().pal
	pal.apply_to(vol)
	var w := VoxelWorld.new()
	w.import_volume(vol, Vector3i.ZERO, w.register_volume_palette(vol, false))
	w.set_mesh_params(S, Vector3.ZERO)
	var world_ms := []
	var area_w := 0.0
	var t0 := Time.get_ticks_usec()
	for sy in 4:
		for sz in 11:
			for sx in 12:
				var t := Time.get_ticks_usec()
				var f := w.build_section_collision(Vector3i(sx, sy, sz))
				world_ms.append((Time.get_ticks_usec() - t) / 1000.0)
				area_w += _area(f)
	var legacy := vol.build_collision(Vector2i(0, 0), Vector2i(768, 704), S, Vector3.ZERO)
	results["region_area_legacy"] = _area(legacy)
	results["region_area_world"] = area_w
	world_ms.sort()
	results["region_section_collision_ms"] = {p50 = world_ms[world_ms.size() / 2], p95 = world_ms[int(world_ms.size() * 0.95)], max = world_ms[-1], n = world_ms.size()}


func _on_physics() -> void:
	step += 1
	if step == 1:
		var root3 := Node3D.new()
		root.add_child(root3)
		for c in cases:
			var name: String = c[0]
			var off := Vector3(0, 0, 0) if name == "volume_legacy" else (Vector3(20, 0, 0) if name == "world_default" else Vector3(40, 0, 0))
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = false
			shape.set_faces(c[1])
			cs.shape = shape
			body.add_child(cs)
			body.position = off
			root3.add_child(body)
			var ch := CharacterBody3D.new()
			var cap := CollisionShape3D.new()
			var cshape := CapsuleShape3D.new()
			cshape.radius = 0.25
			cshape.height = 1.6
			cap.shape = cshape
			ch.add_child(cap)
			ch.position = off + Vector3(2.0, 3.0, 4.0)
			root3.add_child(ch)
			results[name] = {"body": ch, "off": off}
		return
	if step < 4:
		return
	var space := root.get_world_3d().direct_space_state
	if step == 4:
		for c in cases:
			var name: String = c[0]
			var off: Vector3 = results[name].off
			var r := {}
			for hb in [false, true]:
				var q := PhysicsRayQueryParameters3D.create(off + Vector3(1.0, 3.0, 1.0), off + Vector3(1.0, -1.0, 1.0))
				q.hit_back_faces = hb
				var hit := space.intersect_ray(q)
				r["ray_down_hit_back_faces_%s" % hb] = hit.position.y if hit else null
				var q2 := PhysicsRayQueryParameters3D.create(off + Vector3(1.0, 1.0, 2.0), off + Vector3(6.0, 1.0, 2.0))   # toward the wall face at x = 70/16
				q2.hit_back_faces = hb
				var hit2 := space.intersect_ray(q2)
				r["ray_wall_hit_back_faces_%s" % hb] = hit2.position.x - off.x if hit2 else null
				var q3 := PhysicsRayQueryParameters3D.create(off + Vector3(1.0, 0.3, 1.0), off + Vector3(1.0, 3.0, 1.0))   # from inside the floor, up
				q3.hit_back_faces = hb
				var hit3 := space.intersect_ray(q3)
				r["ray_up_from_inside_hit_back_faces_%s" % hb] = hit3.position.y if hit3 else null
			results[name]["rays"] = r
	if step >= 4 and step < 124:
		for c in cases:
			var ch: CharacterBody3D = results[c[0]].body
			ch.velocity.y -= 9.8 / 60.0
			ch.velocity.x = 3.0 if step > 64 else 0.0   # then walk into the wall
			ch.move_and_slide()
		return
	if step == 124:
		var out := {}
		for k in results:
			out[k] = results[k]
		for c in cases:
			var name: String = c[0]
			var ch: CharacterBody3D = results[name].body
			out[name] = {"rays": results[name].rays, "rest_y": ch.position.y, "x_after_push": ch.position.x - results[name].off.x,
				"floor_top_y": 10.0 / 16.0, "wall_face_x": 70.0 / 16.0, "on_floor": ch.is_on_floor()}
		var args := OS.get_cmdline_user_args()
		var f := FileAccess.open(args[0] if args.size() > 0 else "user://collision.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "  "))
		f.close()
		print(JSON.stringify(out, "  "))
		quit()
