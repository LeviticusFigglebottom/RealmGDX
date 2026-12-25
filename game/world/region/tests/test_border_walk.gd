extends SceneTree
## Out of the home land on foot, with the country on: nobody is stopped at Belorgard's border by nothing. On today's ground and on the
## stepped ground of an old journey, 72 ways of ten metres straight across it, 18 a side.
##   BW1  every one is walked: the stick straight ahead, and when something holds him half a second round it over the open ground he
##        sees, none with a detour of more than ten metres: no wall of shrubs stands along the line. He is out six metres past the
##        border, wherever along it (the point straight ahead may lie in the middle of a bush)
##   BW2  what holds a straight walk is a plant (its drawing and its box come out of one list) or a thing built, never the ground, a
##        fence or a body without a name; planted: a box nobody drew, across one way, is told
##   BW3  the ground is there: once the country says it is live, a ray down through the plants meets it where the ground's own height
##        has it, a metre and a hand on both sides of the border; planted: the same rays 60 m under it meet none
## The list runs it in four parts (test_border_walk_1.gd to _4.gd: a ground and two sides each, the planted faults in the first).
##   godot --headless --path game --script res://world/region/tests/test_border_walk.gd      [-- verbose=1] [seed=N] [part=1..4]

const Lib := preload("res://tests/saves/home_land_lib.gd")
const B := 256.0
const IN_M := 4.0
const OUT_M := 6.0
const FROM: Array[float] = [-200.0, -120.0, -40.0, 40.0, 120.0, 200.0]
const BESIDE: Array[float] = [-20.0, 0.0, 20.0]
const MOST_S := 20.0                  # ten metres are 3.5 s; the rest is for the way round a clump
const SIDE_M := 12.0
const DETOUR_M := 10.0
const REAL_M := 1.5
const LIVE_S := 60.0

var fails := 0
var lv: LivingValley
var a: RigActor
var talk := false
var part := 0                         # 0: all of it
var seed_v := 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


static func _at(side: int, t: float, out: float) -> Vector2:
	match side:
		0: return Vector2(B + out, t)
		1: return Vector2(-B - out, t)
		2: return Vector2(t, B + out)
	return Vector2(t, -B - out)


## How far past the border `p` lies.
static func _past(side: int, p: Vector2) -> float:
	return absf(p.x if side < 2 else p.y) - B


func _flat() -> Vector2:
	return Vector2(a.global_position.x, a.global_position.z)


## Sets him down inside the border and waits until the country beyond is live, `wide` metres to both sides.
func _stand(side: int, t: float, wide: float) -> bool:
	var s := _at(side, t, -IN_M)
	lv.world.teleport_player(a, Vector3(s.x, lv.world.ground_y_at(s.x, s.y) + 0.1, s.y))
	for n in int(LIVE_S * 60.0):
		await physics_frame
		var live := n > 10
		for d: float in [-wide, 0.0, wide]:
			for o: float in [0.5, OUT_M + 2.0]:
				var p := _at(side, clampf(t + d, -B + 1.0, B - 1.0), o)
				live = live and lv.world.region.collision_live(p.x, p.y)
		if live:
			return true
	return false


## What a body is: "" when nobody could say.
func _name_of(o: Object, k: int) -> String:
	var c := o as CollisionObject3D
	if c == null:
		return ""
	var path := str(c.get_path())
	if path.contains("/FloraCollision/") or path.contains("/FloraWood/"):
		return "a plant of the valley"
	if path.contains("/RegionPager/") and k >= 0:
		var plant: String = lv.world.region.plant_of(c.shape_owner_get_shape(c.shape_find_owner(k), 0))
		if plant != "":
			return plant.get_slice("|", 0)
	return "a thing built" if path.contains("CraftCollision") or path.contains("PropBody") else ""


## The way round, as one who sees what stands there takes it: over open ground on a lattice of half metres, no further to the side than
## SIDE_M. [] when there is none. Within REAL_M of him the way is tried with his own body (he stands touching a trunk, in a nook between
## two: by the wider measure he would be shut in there), further off with the wider one.
func _round(side: int, from: Vector2, to: Vector2) -> PackedVector2Array:
	var space := root.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.36
	body.height = 1.6
	q.shape = body
	q.collision_mask = 1
	q.exclude = [a.get_rid()]
	var ahead := (to - from).normalized()
	var came := {Vector2i.ZERO: Vector2i.ZERO}
	var line: Array[Vector2i] = [Vector2i.ZERO]
	var k := 0
	while k < line.size():
		var c := line[k]
		k += 1
		var at := from + Vector2(c) * 0.5
		if _past(side, at) >= OUT_M - 0.25:
			var out := PackedVector2Array()
			while c != Vector2i.ZERO:
				out.append(from + Vector2(c) * 0.5)
				c = came[c]
			out.reverse()
			return out
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
			var n := c + d
			var p := from + Vector2(n) * 0.5
			if came.has(n) or absf((p - to).cross(ahead)) > SIDE_M or absf((p - to).dot(ahead)) > IN_M + OUT_M + 2.0:
				continue
			var near := Vector2(n).length() * 0.5 <= REAL_M
			if d.x != 0 and d.y != 0 and not (near and _his_body(at, p)):      # aslant only out of a nook, where his body has tried it
				continue
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, lv.world.ground_y_at(p.x, p.y) + 1.2, p.y))
			if not space.intersect_shape(q, 1).is_empty() and not (near and _his_body(at, p)):
				continue
			came[n] = c
			line.append(n)
	return PackedVector2Array()


## Whether his own body, a step over the ground, goes from `p` to `q`.
func _his_body(p: Vector2, q: Vector2) -> bool:
	var y := maxf(a.global_position.y, maxf(lv.world.ground_y_at(p.x, p.y), lv.world.ground_y_at(q.x, q.y))) + 0.3      # (he may stand on a root)
	return not a.test_move(Transform3D(a.global_transform.basis, Vector3(p.x, y, p.y)), Vector3(q.x - p.x, 0.0, q.y - p.y))


## {there, s, m: how far he went, held: what stopped the straight walk ("" nothing did, "? ..." nobody can say)}
func _walk(side: int, t: float) -> Dictionary:
	var to := _at(side, t, OUT_M)
	var out := {there = false, s = 0.0, m = 0.0, held = ""}
	var last := _flat()
	var was := last
	var way := PackedVector2Array()
	Input.action_press(&"move_forward")
	for n in int(MOST_S * 60.0):
		var here := _flat()
		out.m += here.distance_to(was)
		was = here
		if _past(side, here) > OUT_M - 0.6:
			out.there = true
			break
		while way.size() > 1 and here.distance_to(way[0]) < 0.35:
			way.remove_at(0)
		var d := (to if way.is_empty() else way[0]) - here
		lv.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
		await physics_frame
		out.s = float(n) / 60.0
		if n % 30 != 29:
			continue
		if _flat().distance_to(last) < 0.3:
			var said := ""
			for i in a.get_slide_collision_count():
				var c := a.get_slide_collision(i)
				if c.get_normal().y < 0.7:
					var who := _name_of(c.get_collider(), c.get_collider_shape_index())
					said = who if who != "" else "? %s at %s" % [str((c.get_collider() as Node).get_path()).right(60), c.get_position().snappedf(0.1)]
			if out.held == "" or said.begins_with("?"):
				out.held = said if said != "" else "? no body touches him at %s" % a.global_position.snappedf(0.1)
			way = _round(side, _flat(), to)
		last = _flat()
	Input.action_release(&"move_forward")
	return out


## Rays down through the plants, at four distances from the border: [rays, no ground met, ground elsewhere than its height], told by row.
func _rays(side: int, t0: float, sink := 0.0) -> Array:
	var got := [0, 0, 0]
	var space := root.get_world_3d().direct_space_state
	var t := t0 - 36.0
	while t <= t0 + 36.0:
		for o: float in [-1.0, -0.1, 0.1, 1.0]:
			var p := _at(side, clampf(t, -B + 1.5, B - 1.5), o)
			var lo := INF
			var hi := -INF
			for k in 25:                                  # its collision has a node every half metre, each the mean of the four cells there
				var h := lv.world.ground_y_at(p.x + float(k % 5 - 2) * 0.25, p.y + float(k / 5 - 2) * 0.25)
				lo = minf(lo, h)
				hi = maxf(hi, h)
			var skip: Array[RID] = [a.get_rid()]
			got[0] += 1
			var hit := {}
			for _hop in 12:
				hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, hi + 6.0 - sink, p.y), Vector3(p.x, lo - 3.0 - sink, p.y), 1, skip))
				if hit.is_empty() or _name_of(hit.collider, int(hit.shape)) == "":
					break
				skip.append(hit.rid)
			if hit.is_empty():
				got[1] += 1
				if sink == 0.0 and got[1] <= 3:
					print("     no ground at (%.1f, %.1f), its height there %.2f, live %s" % [p.x, p.y, lo, lv.world.region.collision_live(p.x, p.y)])
			elif (hit.position as Vector3).y < lo - 0.1 or (hit.position as Vector3).y > hi + 0.1:
				got[2] += 1
				if got[2] <= 3:
					print("     at (%.1f, %.1f) %s lies at %.2f, the ground's height %.2f to %.2f" % [p.x, p.y, (hit.collider as Node).name, (hit.position as Vector3).y, lo, hi])
		t += 0.75
	return got


func _land(rev: int) -> void:
	var tmp := OS.get_user_data_dir().path_join("border_walk")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = await Lib.open(self, tmp, {"seed": seed_v, "home_land_seed": seed_v, "home_land_rev": rev})
	a = lv.player_actor
	var o := ValleyOrientation.of(lv)
	if o != null:
		if ValleyOrientation.is_asking(lv):
			o.call("_on_road_choice", "skip")
		o.choose("skip")
	var sides: Array = [0, 1, 2, 3] if part == 0 else ([0, 1] if part % 2 == 1 else [2, 3])
	var name := "seed %d, ground %d, sides %s" % [seed_v, rev, sides]
	_ok(lv.world.region != null and lv.world.landscape.land_rev == rev, "%s: the country is on round it" % name)
	var walks := 0
	var there := 0
	var longest := 0.0
	var furthest := 0.0
	var held := {}
	var nameless: Array[String] = []
	var rays := [0, 0, 0]
	for side: int in sides:
		for t0 in FROM:
			var live := await _stand(side, t0, 36.0)
			if not live:
				nameless.append("side %d, %.0f: the country never came" % [side, t0])
				continue
			var r := _rays(side, t0)
			for k in 3:
				rays[k] += r[k]
			for b in BESIDE:
				var t: float = t0 + b
				await _stand(side, t, 4.0)
				for _i in 10:
					await physics_frame
				var w := await _walk(side, t)
				walks += 1
				there += int(w.there)
				longest = maxf(longest, w.s)
				furthest = maxf(furthest, float(w.m) - IN_M - OUT_M)
				if w.held != "":
					held[w.held] = int(held.get(w.held, 0)) + 1
				if String(w.held).begins_with("?"):
					nameless.append("side %d, %.0f: %s" % [side, t, w.held])
				if not w.there or talk:
					print("     side %d, %.0f: %s after %.1f s, at %s; %s" % [side, t, "out" if w.there else "NOT OUT", w.s, a.global_position.snappedf(0.1), "nothing in the way" if w.held == "" else "in the way " + w.held])
	_ok(walks == 18 * sides.size() and there == walks and furthest < DETOUR_M, "BW1 %s: %d of %d ways across the border are walked, the longest %.1f s, the greatest detour %.1f m" % [name, there, walks, longest, maxf(furthest, 0.0)])
	_ok(nameless.is_empty(), "BW2 %s: straight on, plants and things built hold him %s %s" % [name, str(held), str(nameless)])
	_ok(rays[0] > 2250 * sides.size() and rays[1] == 0 and rays[2] == 0, "BW3 %s: %d rays, %d meet no ground, %d meet it elsewhere than its height" % [name, rays[0], rays[1], rays[2]])
	if rev == ValleySession.GROUND_REV and part < 2:
		await _planted()
	await Lib.close(self, lv)


func _planted() -> void:
	await _stand(0, 0.0, 36.0)
	var none := _rays(0, 0.0, 60.0)
	_ok(none[1] == none[0], "BW3 planted: 60 m under the ground %d of %d rays meet none" % [none[1], none[0]])
	var free := await _walk(0, 0.0)
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 6.0, 60.0)
	s.shape = box
	b.add_child(s)
	root.add_child(b)
	b.global_position = Vector3(B + 1.0, lv.world.ground_y_at(B + 1.0, 0.0), 0.0)
	await _stand(0, 0.0, 4.0)
	var w := await _walk(0, 0.0)
	b.free()
	_ok(free.there and free.held == "" and not w.there and String(w.held).begins_with("?"), "BW2 planted: the way that was free is shut by a box nobody drew, and it is told: %s" % w.held)


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	talk = "verbose=1" in OS.get_cmdline_user_args()
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("seed="):
			seed_v = int(s.trim_prefix("seed="))
		elif s.begins_with("part="):
			part = int(s.trim_prefix("part="))
	for rev: int in [ValleySession.GROUND_REV, 1]:
		if part == 0 or (part <= 2) == (rev == ValleySession.GROUND_REV):
			await _land(rev)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
