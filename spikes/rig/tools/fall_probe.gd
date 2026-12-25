extends SceneTree
## Fall-through probe for the proto-0.1 rig village (diagnosis only; changes nothing in the game).
## Loads res://scenes/rig/rig_village.tscn exactly as the export does, then:
##   1. coverage: a downward ray every 2 voxels over the whole rendered region -> where collision exists
##   2. walks/sprints from the spawn in 8 directions until the player drops below the visible ground
##   3. walks outward across each edge of the collision rect
##   4. drops from 12 m onto a grid of columns (fast-fall tunnelling)
##   5. sprint-jumps off the highest collidable column in 8 directions
##   6. seeded random walk inside the collision rect with jump / dodge / crouch / sprint spam (mantles, walls)
##   7. walks into the pond (water)
## Run: godot --headless --fixed-fps 60 --path spikes/rig --script res://tools/fall_probe.gd [-- out=<png>]

const S := 1.0 / 16.0
var scene: Node
var p: PlayerController
var b: RegionBuilder
var off: Vector3
var report := []


func _initialize() -> void:
	_run.call_deferred()


func vox(w: Vector3) -> Vector3:
	return w / S - off


func world(vx: float, vy: float, vz: float) -> Vector3:
	return (Vector3(vx, vy, vz) + off) * S


func ground_y(w: Vector3) -> float:
	var v := vox(w)
	var x := int(floor(v.x))
	var z := int(floor(v.z))
	if x < 0 or z < 0 or x >= b.nx or z >= b.nz:
		return -INF
	return (b.gh(x, z) + 1) * S   # terrain top (column_top would include canopy / grass)


## Below the visible ground by more than 0.5 m, or outside the volume and falling.
func fallen() -> bool:
	var g := ground_y(p.global_position)
	return p.global_position.y < g - 0.5 or p.global_position.y < -3.0


func place(w: Vector3) -> void:
	p.global_position = w
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()


func release_all() -> void:
	for a in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"jump", &"dodge", &"crouch"]:
		Input.action_release(a)


## Hold forward (and sprint) along a world yaw for up to `secs`; returns a log dict.
func walk(yaw: float, secs: float, sprint := true, jump_every := 0) -> Dictionary:
	p.cam_yaw = yaw
	p.cam_pitch = 0.0
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")
	var start := p.global_position
	var out := {fell = false, frames = 0, start = vox(start)}
	var trace := []
	var last_floor := vox(start)
	for f in int(secs * 60.0):
		if jump_every > 0 and f % jump_every == 0:
			Input.action_press(&"jump")
		elif jump_every > 0:
			Input.action_release(&"jump")
		await physics_frame
		if p.is_on_floor():
			last_floor = vox(p.global_position)
		if f % 30 == 0:
			var v := vox(p.global_position)
			trace.append("%d,%d y%.1f g%.1f" % [v.x, v.z, p.global_position.y, ground_y(p.global_position)])
		if fallen():
			out.fell = true
			out.frames = f
			out.at = vox(p.global_position)
			out.last_floor = last_floor
			out.y = p.global_position.y
			out.ground = ground_y(p.global_position)
			break
	release_all()
	out.end = vox(p.global_position)
	out.trace = trace
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("physics server: %s" % ProjectSettings.get_setting("physics/3d/physics_engine"))
	scene = load("res://scenes/rig/rig_village.tscn").instantiate()
	root.add_child(scene)
	p = scene.player
	b = scene.slice.get("builder")
	off = scene.OFF
	for i in 30:
		await physics_frame
	var spawn := p.global_position
	print("region %d x %d x %d voxels; COLLIDE %s; spawn voxel %s on_floor %s" % [b.nx, b.ny, b.nz, scene.COLLIDE, vox(spawn), p.is_on_floor()])

	# ---- 1. coverage ----
	var space := p.get_world_3d().direct_space_state
	var img := Image.create(b.nx / 2, b.nz / 2, false, Image.FORMAT_RGB8)
	var hit := 0
	var miss := 0
	var bad := 0
	var miss_in := 0
	var C: Rect2i = scene.COLLIDE
	for z in range(0, b.nz, 2):
		for x in range(0, b.nx, 2):
			var q := PhysicsRayQueryParameters3D.create(world(x + 0.5, b.ny + 4, z + 0.5), world(x + 0.5, -40, z + 0.5), 1)
			var r := space.intersect_ray(q)
			var g := (b.volume.get_column_top(x, z) + 1) * S
			var inside := C.has_point(Vector2i(x, z))
			if r.is_empty():
				miss += 1
				if inside:
					miss_in += 1
				img.set_pixel(x / 2, z / 2, Color(0.85, 0.1, 0.1) if not inside else Color(1, 0, 1))
			else:
				hit += 1
				var dy: float = (r.position as Vector3).y - g
				if absf(dy) > 0.02:
					bad += 1   # collision top differs from voxel top (leaves/grass have no collision: expected)
				var shade := clampf(g / (b.ny * S) * 2.5, 0.15, 1.0)
				img.set_pixel(x / 2, z / 2, Color(0.1, shade, 0.2) if absf(dy) <= 0.02 else Color(0.9, 0.8, 0.1))
	var sp := vox(spawn)
	for k in range(-2, 3):
		for j in range(-2, 3):
			img.set_pixel(clampi(int(sp.x / 2) + k, 0, img.get_width() - 1), clampi(int(sp.z / 2) + j, 0, img.get_height() - 1), Color(1, 1, 1))
	var outp := "res://../../captures/scale/collision_coverage.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			outp = a.substr(4)
	img.save_png(ProjectSettings.globalize_path(outp) if outp.begins_with("res://") else outp)
	print("COVERAGE: %d columns hit, %d miss (%.1f%% of the rendered region has NO collision), misses inside COLLIDE %d, top mismatch %d" % [hit, miss, 100.0 * miss / (hit + miss), miss_in, bad])

	# ---- 2. from the spawn, 8 directions ----
	print("--- 2. sprint from spawn, 8 directions (30 s max) ---")
	for i in 8:
		place(spawn)
		await physics_frame
		var yaw := i * TAU / 8.0
		var r := await walk(yaw, 30.0, true)
		var dir: String = ["N(-z)", "NW", "W(-x)", "SW", "S(+z)", "SE", "E(+x)", "NE"][i]
		if r.fell:
			print("  %s FELL after %.1f s at voxel %s (y %.2f, ground %.2f); last on floor %s" % [dir, r.frames / 60.0, r.at.round(), r.y, r.ground, r.last_floor.round()])
		else:
			print("  %s ok, ended %s" % [dir, r.end.round()])

	# ---- 3. edges of the collision rect ----
	print("--- 3. walk out across each COLLIDE edge ---")
	var edges := [[Vector2(C.position.x + 4, C.get_center().y), PI / 2.0, "west x=32"],
		[Vector2(C.end.x - 4, C.get_center().y), -PI / 2.0, "east x=320"],
		[Vector2(C.get_center().x, C.position.y + 4), 0.0, "north z=64"],
		[Vector2(C.get_center().x, C.end.y - 4), PI, "south z=320"]]
	for e in edges:
		var c: Vector2 = e[0]
		place(world(c.x, b.gh(int(c.x), int(c.y)) + 2, c.y))
		for i in 20:
			await physics_frame
		var r := await walk(e[1], 4.0, false)
		print("  %s: %s%s" % [e[2], ("FELL after %.2f s at voxel %s, y %.2f vs ground %.2f" % [r.frames / 60.0, r.at.round(), r.y, r.ground]) if r.fell else "ok", ""])

	# ---- 4. drops from 12 m ----
	print("--- 4. drop from 12 m onto a 9x9 grid inside COLLIDE ---")
	var through := 0
	var drops := 0
	for gz in 9:
		for gx in 9:
			var x := C.position.x + 8 + gx * (C.size.x - 16) / 8
			var z := C.position.y + 8 + gz * (C.size.y - 16) / 8
			place(world(x + 0.5, b.volume.get_column_top(x, z) + 1 + 192, z + 0.5))
			var landed := false
			for f in 150:
				await physics_frame
				if p.is_on_floor():
					landed = true
					break
				if fallen():
					break
			drops += 1
			if not landed or fallen():
				through += 1
				print("  drop at %d,%d: landed %s y %.2f ground %.2f" % [x, z, landed, p.global_position.y, ground_y(p.global_position)])
	print("  %d/%d drops fell through" % [through, drops])

	# ---- 5. highest collidable column, sprint-jump off ----
	var hi := Vector2i.ZERO
	var hy := -1
	for z in range(C.position.y + 6, C.end.y - 6):
		for x in range(C.position.x + 6, C.end.x - 6):
			var t := b.gh(x, z)
			if t > hy:
				hy = t
				hi = Vector2i(x, z)
	print("--- 5. sprint-jump off the highest ground column %s (gh %d) ---" % [hi, hy])
	for i in 8:
		place(world(hi.x + 0.5, hy + 3, hi.y + 0.5))
		for f in 20:
			await physics_frame
		var r := await walk(i * TAU / 8.0, 3.0, true, 20)
		print("  dir %d: %s end %s" % [i, ("FELL at %s y %.2f g %.2f" % [r.at.round(), r.y, r.ground]) if r.fell else "ok", r.end.round()])

	# ---- 6. seeded random walk with action spam inside COLLIDE ----
	print("--- 6. random walk 240 s inside COLLIDE (jump/dodge/crouch/sprint spam) ---")
	place(spawn)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var falls := 0
	var steps_before := [p.ground_steps, p.air_steps]
	var safe_pos := spawn
	var held := []
	for f in 240 * 60:
		if f % 45 == 0:
			release_all()
			held.clear()
			var v := vox(p.global_position)
			var inner := Rect2i(C.position + Vector2i(12, 12), C.size - Vector2i(24, 24))
			if inner.has_point(Vector2i(int(v.x), int(v.z))):
				p.cam_yaw = rng.randf() * TAU
			else:
				var to := world(C.get_center().x, 0, C.get_center().y) - p.global_position
				p.cam_yaw = atan2(-to.x, -to.z)
			Input.action_press(&"move_forward")
			if rng.randf() < 0.5:
				Input.action_press(&"sprint")
			if rng.randf() < 0.15:
				Input.action_press(&"crouch")
		if f % 45 == 10 and rng.randf() < 0.5:
			Input.action_press(&"jump")
		if f % 45 == 12:
			Input.action_release(&"jump")
		if f % 90 == 30 and rng.randf() < 0.3:
			Input.action_press(&"dodge")
		if f % 90 == 32:
			Input.action_release(&"dodge")
		await physics_frame
		if p.is_on_floor():
			safe_pos = p.global_position
		if fallen():
			falls += 1
			print("  fall %d at f%d voxel %s y %.2f ground %.2f (last floor %s)" % [falls, f, vox(p.global_position).round(), p.global_position.y, ground_y(p.global_position), vox(safe_pos).round()])
			place(safe_pos + Vector3(0, 0.2, 0))
			if falls > 20:
				break
	release_all()
	print("  random walk: %d falls; ground steps %d, air mantles %d" % [falls, p.ground_steps - steps_before[0], p.air_steps - steps_before[1]])

	# ---- 7. water ----
	var wc := Vector2i(-1, -1)
	for z in range(C.position.y, C.end.y):
		for x in range(C.position.x, C.end.x):
			if b.water[z * b.nx + x] >= 0.0:
				wc = Vector2i(x, z)
				break
		if wc.x >= 0:
			break
	print("--- 7. water: first water column in COLLIDE %s ---" % wc)
	if wc.x >= 0:
		for i in 4:
			var st := Vector2(wc) + Vector2(10, 0).rotated(i * PI / 2.0)
			place(world(st.x, b.gh(int(st.x), int(st.y)) + 3, st.y))
			for f in 20:
				await physics_frame
			var to := Vector2(wc) - st
			var r := await walk(atan2(-to.x, -to.y), 4.0, false)
			print("  into water from %s: %s end %s y %.2f (water lvl %.2f m)" % [st.round(), ("FELL at %s" % r.at.round()) if r.fell else "ok", r.end.round(), p.global_position.y, b.water[wc.y * b.nx + wc.x] * S])
	print("FALL PROBE DONE")
	quit(0)
