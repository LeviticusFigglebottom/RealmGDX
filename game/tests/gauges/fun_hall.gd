extends RefCounted
## The town's own Flagon by keys, for the fun gauge: in by the open door, to a person or the bar round the tables and the
## people, and out again. flood() and leg() are QA's (game/tests/qa/pt14/pz_hall.gd, their branch claude/cloud-qa-r29).

const EYES := preload("res://tests/gauges/fun_eyes.gd")
const STEP := 0.15

var p: EYES                        # the player's hands and eyes


func _init(player: EYES) -> void:
	p = player


static func own(v: LivingValley) -> bool:
	return FlagonDoor.of(v).own_hall()


func in_by_the_door() -> bool:
	if in_hall():
		return true
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.go(door + od * 3.0, 0.6)
	await p.walk_keys(door - od * 1.6, 0.4, 8.0)
	await p.settle()
	return in_hall()


func out_by_the_door() -> void:
	if not in_hall():
		return
	var e := FlagonDoor.of(p.v).entry()
	await leg((e["door"] as Vector3) - (e["out_dir"] as Vector3) * 0.9, 0.4)
	await p.walk_keys((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 3.0, 0.5, 8.0)


## Before Marta, with her words on the key.
func to_marta() -> bool:
	for _t in 5:
		var at := who_pos("marta")
		if not at.is_finite():
			await p.pass_s(5.0)
			continue
		await leg(at, 1.6)
		p.look_at(who_pos("marta"))
		await p.wait_frames(20)
		if p.hud_prompt().contains("Marta"):
			return true
	return false


func to_the_bed_words() -> void:
	await leg(FlagonDoor.of(p.v).rest_point(Vector3.ZERO), 0.35)
	p.look_at(FlagonHall.of(p.v).at("bed"))
	await p.wait_frames(20)


func in_hall() -> bool:
	return bool(p.v.world.landscape.call(&"in_tavern", p.v.player_actor.global_position))


func guests() -> Array:
	return p.v.ai_director.residents.agents.filter(func(g: ValleyResidents.Agent) -> bool: return bool(p.v.world.landscape.call(&"in_tavern", g.pos)))


func who_pos(k: String) -> Vector3:
	for g: ValleyResidents.Agent in guests():
		if String(g.key).contains(k):
			return g.pos
	return Vector3.INF


## Everywhere he can come from here on his feet, over steps, round the people: cell -> [place, from].
func flood(cap_n := 9000) -> Dictionary:
	var a := p.v.player_actor
	var sp := a.get_world_3d().direct_space_state
	var gs: Array = guests().map(func(g: ValleyResidents.Agent) -> Vector3: return g.pos)
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS + 0.02
	cap.height = 1.3
	var o := a.global_position
	var out := {Vector2i.ZERO: [o, Vector2i.ZERO]}
	var line: Array[Vector2i] = [Vector2i.ZERO]
	var i := 0
	while i < line.size() and i < cap_n:
		var c := line[i]
		i += 1
		var from: Vector3 = out[c][0]
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := c + n
			if out.has(k):
				continue
			var q := Vector3(o.x + k.x * STEP, from.y, o.z + k.y * STEP)
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.45, 0), q - Vector3(0, 0.45, 0), 1, [a.get_rid()]))
			if hit.is_empty():
				continue
			q.y = (hit.position as Vector3).y
			if not bool(p.v.world.landscape.call(&"in_tavern", Vector3(q.x, o.y, q.z))):
				continue
			if gs.any(func(g: Vector3) -> bool: return absf(g.y - q.y) < 1.2 and Vector2(g.x - q.x, g.z - q.z).length() < 0.5):
				continue
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = cap
			qp.collision_mask = 1
			qp.exclude = [a.get_rid()]
			qp.transform = Transform3D(Basis.IDENTITY, q + Vector3(0, 0.3 + 0.65, 0))
			if sp.intersect_shape(qp, 1).is_empty():
				out[k] = [q, c]
				line.append(k)
	return out


## He walks there round what stands in his way, by the W key.
func leg(to: Vector3, stop: float) -> void:
	var a := p.v.player_actor
	var left := INF
	for _t in 2:
		var fl := flood()
		var end := Vector2i.ZERO
		var near := INF
		for c: Vector2i in fl:
			var q: Vector3 = fl[c][0]
			var d := Vector2(q.x - to.x, q.z - to.z).length() + (absf(q.y - to.y) if absf(q.y - to.y) > 0.8 else 0.0)
			if d < near:
				near = d
				end = c
		var pts: Array[Vector3] = []
		while end != Vector2i.ZERO:
			pts.push_front(fl[end][0])
			end = fl[end][1]
		var cut := pts.size()
		for i in pts.size():
			if Vector2(pts[i].x - to.x, pts[i].z - to.z).length() < stop and absf(pts[i].y - to.y) < 0.8:
				cut = i + 1
				break
		pts = pts.slice(0, cut)
		var k := 0
		var t := 0
		var last := a.global_position
		var here := 0
		p.raw_key(KEY_W, true)
		while k < pts.size() and t < 60 * 20 and here < 3 and not p.v._is_any_modal_open():
			for j in range(mini(k + 6, pts.size() - 1), k - 1, -1):
				if Vector2(pts[j].x - a.global_position.x, pts[j].z - a.global_position.z).length() < 0.28:
					k = j + 1
					break
			if k >= pts.size():
				break
			var d2 := pts[mini(k + 1, pts.size() - 1)] - a.global_position
			p.v.player_ctrl.cam_yaw = atan2(-d2.x, -d2.z)
			await p.tree.physics_frame
			t += 1
			if t % 30 == 0:
				if last.distance_to(a.global_position) < 0.12:
					here += 1
					k += 2
				last = a.global_position
		p.raw_key(KEY_W, false)
		await p.pass_s(0.2)
		if p.v._is_any_modal_open():
			await p.close_all()
		left = Vector2(a.global_position.x - to.x, a.global_position.z - to.z).length()
		if left < stop + 0.4:
			break
	p.look_at(to)
