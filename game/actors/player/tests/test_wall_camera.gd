extends SceneTree
## Third person, locked on a foe of the Warden's size, the hero's back at a wall or in a corner (the lead's judgement of the
## Warden's film): the lens fell into the hero's head or into the foe. Four halls, two distances, the foe before him and to either side.
##   WC1  the hero is seen: drawn, and at least HERO_SEEN of his head, breast and hips in the picture with no wall before them
##   WC2  so is the foe: at least FOE_SEEN of crest, shoulders, breast and soles, not behind a wall nor behind the hero
##   WC3  the lens stands in neither: HEAD_M from the hero's head, FOE_M from the foe's skin, and in no wall
##   WC4  while the foe walks round him the lens does not leap: at most LEAP_M in a tick
##   WC5  planted: with the search for room as it is before a man, WC1 or WC2 is red
## Run: godot --headless --path game --script res://actors/player/tests/test_wall_camera.gd   (exit = failed checks)

const DT := 1.0 / 60.0
const HERO_SEEN := 0.65
const FOE_SEEN := 0.75
const HEAD_M := 0.5
const FOE_M := 0.4
const LEAP_M := 0.35
const TALL := 2.4
const WIDE := 0.5
const HERO_BONES: Array[StringName] = [&"head", &"torso", &"hips"]
## name -> half the width, half the length, height; posts and beams: [centre from the hero's place, size]
const HALLS := {
	"the great hall": {x = 7.0, z = 7.0, h = 6.0, more = []},
	"the low vault": {x = 4.0, z = 4.0, h = 2.9, more = []},
	"the passage": {x = 1.9, z = 7.0, h = 3.2, more = []},
	"under the stair": {x = 5.0, z = 5.0, h = 5.0, more = [[Vector3(0.0, 2.7, 1.0), Vector3(4.0, 0.3, 0.4)], [Vector3(1.7, 1.5, 0.9), Vector3(0.5, 3.0, 0.5)]]},
}

var _fails := 0
var _n := 0
var _row := {}


func _ok(id: String, good: bool, what: String) -> void:
	_n += 1
	_fails += int(not good)
	print("  [%s] %s :: %s" % ["PASS" if good else "FAIL", id, what])


func _initialize() -> void:
	_run.call_deferred()


func _wall(at: Vector3, size: Vector3, into: Node3D) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	into.add_child(b)
	b.global_position = at


## The hall round a hero at `at`, his back `0.45 m` from the wall behind him (-z), or in its corner (-x too).
func _hall(h: Dictionary, at: Vector3, corner: bool, into: Node3D) -> void:
	var x := float(h.x)
	var z := float(h.z)
	var high := float(h.h)
	var mid := at + Vector3(x - 0.45 if corner else 0.0, high * 0.5, z - 0.45)
	_wall(mid + Vector3(0, 0, -z - 0.25), Vector3(2.0 * x + 1.0, high, 0.5), into)
	_wall(mid + Vector3(0, 0, z + 0.25), Vector3(2.0 * x + 1.0, high, 0.5), into)
	_wall(mid + Vector3(-x - 0.25, 0, 0), Vector3(0.5, high, 2.0 * z + 1.0), into)
	_wall(mid + Vector3(x + 0.25, 0, 0), Vector3(0.5, high, 2.0 * z + 1.0), into)
	_wall(mid + Vector3(0, high * 0.5 + 0.2, 0), Vector3(2.0 * x + 1.0, 0.4, 2.0 * z + 1.0), into)
	for m: Array in h.more:
		_wall(at + (m[0] as Vector3), m[1], into)


func _foe(at: Vector3) -> void:
	_row = {"id": "boss", "encounter_id": "boss", "pos": at, "feet": at, "point": at + Vector3(0.0, TALL * 0.6, 0.0), "height": TALL, "radius": WIDE,
		"valid": true, "state": "stalk", "kind": "boss", "name": "boss", "hostile": true, "aggro": true, "node": null}


func _behind_him(pc: PlayerController, p: Vector3) -> bool:
	for b: StringName in HERO_BONES:
		var m := pc.actor.rig.meshes.get(b) as MeshInstance3D
		if m == null or m.mesh == null or (pc.cam.cull_mask & m.layers) == 0:
			continue
		var inv := (pc.actor.rig.bones[b] as Node3D).global_transform.affine_inverse()
		if m.mesh.get_aabb().intersects_segment(inv * pc.cam.global_position, inv * p) != null:
			return true
	return false


func _seen(pc: PlayerController, p: Vector3) -> bool:
	if not pc.cam.is_position_in_frustum(p):
		return false
	var q := PhysicsRayQueryParameters3D.create(pc.cam.global_position, p, 1, [pc.actor.get_rid()])
	var past: Array[RID] = [pc.actor.get_rid()]
	for i in 4:                                  # (through each thing that is gone for the lens)
		q.exclude = past
		var hit := pc.actor.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return true
		if not _gone(pc, hit.position):
			return false
		past.append(hit.rid)
	return false


func _gone(pc: PlayerController, at: Vector3) -> bool:
	if pc.interior == null:
		return false
	for list: Array in pc.interior.blocks.values():
		for b: Dictionary in list:
			if float(b.gone) > 0.9 and (b.box as AABB).has_point(at):
				return true
	return false


var _was_asked := 0.0
var _was_arm := 0.0
var _was_yaw := 0.0
var _was_says := ""


func _arm_says(pc: PlayerController) -> String:
	return "goal %.2f room %.2f arm %.2f pitch %.3f turning %.2f lift %.2f" % [pc.get(&"_tp_dist_goal_cur"), pc.tp_target_distance, pc.get(&"_tp_smooth_dist"), pc.cam_pitch, pc.get(&"_yaw_speed"), pc.get(&"_tp_lift_cur")]


var _was_sf := 0.0
var _was_foot := Vector3.ZERO


func _asked(pc: PlayerController) -> float:
	return float(pc.get(&"_lock_angle")) * float(pc.get(&"_lock_side"))


## The fight held still for a moment, the foe `gap` m off and `turn` rad round from straight before him. {hero, foe, head_m, foe_m, leap, said}
func _look(pc: PlayerController, feet: Vector3, gap: float, turn: float, frames: int, x_from: float, x_to: float) -> Dictionary:
	var out := {leap = 0.0, leapt = ""}
	var was := pc.cam.global_position
	for i in frames:
		var way := Vector3(sin(turn), 0.0, cos(turn))
		var at := feet + way * (gap + WIDE)
		at.x = clampf(at.x, feet.x + x_from, feet.x + x_to)      # (he does not stand in the wall)
		at.z = maxf(at.z, feet.z - 0.45 + WIDE + 0.1)
		_foe(at)
		pc.lock.target_id = "boss"
		pc.lock.set(&"_current", _row)
		pc.actor.anim.ready = true
		pc.actor.face_yaw = turn
		pc.actor.rotation.y = turn
		pc.update_camera(DT)
		var now := pc.cam.global_position
		if i > 0 and now.distance_to(was) > out.leap:
			out.leap = now.distance_to(was)
			out.leapt = "asked %.2f rad and arm %.2f m, a tick before %.2f and %.2f; yaw %.2f after %.2f, side step %.2f after %.2f, foot %s, %s; before: %s; by %s" % [_asked(pc), pc.cam_hit_distance, _was_asked, _was_arm, pc.cam_yaw, _was_yaw, float(pc.get(&"_wall_sf")), _was_sf, ((pc.get(&"_cam_root") as Node3D).global_position - _was_foot).snapped(Vector3.ONE * 0.01), _arm_says(pc), _was_says, (now - was).snapped(Vector3.ONE * 0.01)]
		was = now
		_was_asked = _asked(pc)
		_was_arm = pc.cam_hit_distance
		_was_yaw = pc.cam_yaw
		_was_says = _arm_says(pc)
		_was_sf = float(pc.get(&"_wall_sf"))
		_was_foot = (pc.get(&"_cam_root") as Node3D).global_position
	var foe := _row["feet"] as Vector3
	var side := pc.cam.global_basis.x * WIDE * 0.8
	var asked: Array[Vector3] = [foe + Vector3(0, TALL * 0.95, 0), foe + side + Vector3(0, TALL * 0.75, 0), foe - side + Vector3(0, TALL * 0.75, 0), foe + Vector3(0, TALL * 0.55, 0), foe + Vector3(0, 0.1, 0)]
	var n := 0
	out.lost = ""
	for i in asked.size():
		var p := asked[i]
		var good := _seen(pc, p) and not _behind_him(pc, p)
		n += int(good)
		if not good:
			var l := pc.cam.global_transform.affine_inverse() * p
			var k := tan(deg_to_rad(pc.cam.fov) * 0.5) * maxf(-l.z, 0.01)
			out.lost += "%s %s %.1f,%.1f " % [["crest", "right", "left", "breast", "soles"][i], "behind him" if _seen(pc, p) else ("out" if not pc.cam.is_position_in_frustum(p) else "wall"), l.x / (k * 16.0 / 9.0), l.y / k]
	out.foe = float(n) / asked.size()
	n = 0
	var his := ""
	for b: StringName in HERO_BONES:
		var m := pc.actor.rig.meshes[b] as MeshInstance3D
		var p := (pc.actor.rig.bones[b] as Node3D).global_position
		var good := (pc.cam.cull_mask & m.layers) != 0 and _seen(pc, p)
		n += int(good)
		if not good:
			var l := pc.cam.global_transform.affine_inverse() * p
			var k := tan(deg_to_rad(pc.cam.fov) * 0.5) * maxf(-l.z, 0.01)
			his += "%s %.2f m up %s %.1f,%.1f " % [b, p.y - feet.y, "hidden" if (pc.cam.cull_mask & m.layers) == 0 else ("out" if not pc.cam.is_position_in_frustum(p) else "wall"), l.x / (k * 16.0 / 9.0), l.y / k]
	out.hero = float(n) / HERO_BONES.size()
	var lens := pc.cam.global_position
	out.head_m = lens.distance_to((pc.actor.rig.bones[&"head"] as Node3D).global_transform * Vector3(0.0, 0.18, 0.0))
	out.foe_m = lens.distance_to(Geometry3D.get_closest_point_to_segment(lens, foe + Vector3(0, 0.3, 0), foe + Vector3(0, TALL, 0))) - WIDE
	var ball := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.08
	ball.shape = s
	ball.transform = Transform3D(Basis.IDENTITY, lens)
	ball.collision_mask = 1
	ball.exclude = [pc.actor.get_rid()]
	out.stone = not pc.actor.get_world_3d().direct_space_state.intersect_shape(ball, 1).is_empty()
	out.said = "%.0f%% of him, %.0f%% of the foe, lens %.2f m from his head, %.2f m from the foe, arm %.2f, %.0f degrees off, pitch %.2f, own view %.1f, asked %.2f rad, lens %s from him, picture %.0f degrees, big %.2f (%s)" % [out.hero * 100.0, out.foe * 100.0,
		out.head_m, out.foe_m, pc.cam_hit_distance, rad_to_deg((pc.cam.global_basis.z * Vector3(1, 0, 1)).angle_to(feet - foe)), pc.cam_pitch, pc.own_view_t, _asked(pc), (lens - feet).snapped(Vector3.ONE * 0.01), pc.cam.fov, float(pc.get(&"_big")), his]
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var arena := RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var planted_red := 0
	for plant: bool in [false, true]:
		PlayerController.wall_view = not plant
		for name: String in HALLS:
			for corner: bool in [false, true]:
				for inside: bool in ([false, true] if (HALLS[name].more as Array).is_empty() else [true]):      # (a stair with beams is a room)
					var at: Vector3 = arena.ground(80, 100, 0.5)
					var hall := Node3D.new()
					arena.add_child(hall)
					_hall(HALLS[name], at, corner, hall)
					var pc: PlayerController = RigWorld.spawn_player(arena, at, 0.0, arena.mat, arena.glow)
					for i in 10:
						await physics_frame
					pc.set_view(&"tp")
					if inside:
						var v := InteriorView.new()
						var boxes := []
						for m: Array in HALLS[name].more:           # (beams and posts are whole things there, as in every dungeon)
							boxes.append({box = AABB(at + (m[0] as Vector3) - (m[1] as Vector3) * 0.5, m[1]).grow(0.02), host = null, gone = 0.0})
						if not boxes.is_empty():
							v.blocks[1] = boxes
						v.furnish(hall, at.y, at, 6.0)             # (without its lights it knows no lens, and nothing goes)
						pc.enter_interior(v)
					pc.lock.providers.append(func(_slot: int) -> Array: return [_row] if not _row.is_empty() else [])
					var feet := pc.actor.global_position
					var half := float(HALLS[name].x)
					var x_from := -0.45 + WIDE + 0.1 if corner else WIDE + 0.1 - half
					var x_to := (2.0 * half - 0.45 if corner else half) - WIDE - 0.1
					for gap: float in [1.2, 2.6]:
						for turn: float in ([0.0, 0.7, 1.3] if corner else [0.0, -0.8, 0.8]):
							var r := _look(pc, feet, gap, turn, 240, x_from, x_to)
							var place := "%s%s, %s, foe at %.1f m, %.0f degrees round" % [name, ", the corner" if corner else "", "indoors" if inside else "open", gap, rad_to_deg(turn)]
							var good_hero: bool = r.hero >= HERO_SEEN
							var good_foe: bool = r.foe >= FOE_SEEN
							if plant:
								planted_red += int(not good_hero or not good_foe)
								continue
							_ok("WC1", good_hero, "%s: %s" % [place, r.said])
							_ok("WC2", good_foe, "%s: %.0f%% of the foe (%s) %s, he stands %s from him" % [place, r.foe * 100.0, r.lost, r.said, ((_row["feet"] as Vector3) - feet).snapped(Vector3.ONE * 0.01)])
							_ok("WC3", r.head_m >= HEAD_M and r.foe_m >= FOE_M and not r.stone, "%s: %.2f m from his head, %.2f m from the foe%s" % [place, r.head_m, r.foe_m, ", in the stone" if r.stone else ""])
					if not plant:
						var leap := 0.0
						var leapt := ""
						for k in 60:                                    # (each look: 4 ticks)
							var r := _look(pc, feet, 1.8, lerpf(0.0, 1.3, k / 59.0), 4, x_from, x_to)
							if r.leap > leap:
								leap = r.leap
								leapt = r.leapt
						_ok("WC4", leap <= LEAP_M, "%s%s, %s: the lens goes %.2f m in a tick while the foe walks round (%s)" % [name, ", the corner" if corner else "", "indoors" if inside else "open", leap, leapt])
					_row = {}
					if inside:
						pc.enter_interior(null)
					pc.actor.queue_free()
					pc.queue_free()
					hall.queue_free()
					await physics_frame
	PlayerController.wall_view = true
	_ok("WC5", planted_red > 20, "planted, without the wall's own rules: %d looks red" % planted_red)
	print("WALL CAMERA: %d checks, %d failed (planted: %d looks red)" % [_n, _fails, planted_red])
	quit(mini(_fails, 100))
