extends RefCounted
## The cups that go down when a hall runs for the door: one falls, clatters, rolls a little and lies there a while.

const MOST := 3
const LIES_S := 240.0
const RESTS := 0.045                 # its half thickness, lying on its side
const FALLS := 9.8

var cups: Array = []                 # {node, v, floor, turn, t, still}
var heard := 0                       # tests


func room() -> bool:
	return cups.size() < MOST


func let_fall(lv: Node3D, kind: StringName, at: Vector3, v: Vector3, floor_y: float) -> void:
	var n := AiProps.make_prop(kind)
	if n == null:
		return
	lv.add_child(n)
	n.global_position = at
	cups.append({"node": n, "v": v, "floor": floor_y, "turn": Vector3(v.z, 0.0, -v.x).normalized() if Vector2(v.x, v.z).length() > 0.1 else Vector3.RIGHT, "t": 0.0, "still": false})


func tick(dt: float, bank: SoundBank) -> void:
	for i in range(cups.size() - 1, -1, -1):
		var c: Dictionary = cups[i]
		c["t"] = float(c["t"]) + dt
		if not is_instance_valid(c["node"]) or float(c["t"]) > LIES_S:
			if is_instance_valid(c["node"]):
				(c["node"] as Node3D).queue_free()
			cups.remove_at(i)
			continue
		if bool(c["still"]):
			continue
		var n: Node3D = c["node"]
		var v: Vector3 = c["v"]
		v.y -= FALLS * dt
		n.global_position += v * dt
		n.global_rotate(c["turn"], dt * (3.0 + 2.0 * Vector2(v.x, v.z).length()))
		var least := float(c["floor"]) + RESTS
		if n.global_position.y <= least:
			n.global_position.y = least
			if v.y < -0.6:
				heard += 1
				if bank != null:
					bank.play_3d(&"mug_set", n.global_position, SoundBank.BUS_SFX, 0, 0, 1.15 + 0.1 * heard, 2.0)
			v = Vector3(v.x * 0.6, -v.y * 0.3 if v.y < -0.6 else 0.0, v.z * 0.6)
			if v.length() < 0.25:        # on its side, whichever way it rolled
				c["still"] = true
				var along := Vector3(n.global_basis.z.x, 0.0, n.global_basis.z.z)      # (a held thing's length is its z)
				along = along.normalized() if along.length() > 0.05 else Vector3.RIGHT
				var big := n.global_basis.get_scale()
				n.global_basis = Basis(Vector3.UP.cross(along).normalized(), Vector3.UP, along).orthonormalized().scaled_local(big)
		c["v"] = v
