extends RefCounted
## Somebody who sleeps out of doors: on their back by the fire, eyes shut, under a blanket that lies over the body and breathes with it.
## StandIns asks for it (`kind` asleep); the figure is the same as by day, so that who sleeps there is who worked there.

const CELL := 1.0 / 32.0            # the blanket's grain
const BACK := 0.14                  # m from the middle of a trunk to its back: he lies on it
const TINTS := [["6b4a3a", "c9b48a"], ["4d5a48", "b8a878"], ["57506a", "a99c86"], ["7a3b31", "d0bd92"], ["5c5347", "9a7f55"]]      # wool, and its stripe
const HEAD_TURN := 0.5              # rad: nobody sleeps with the nose straight up

static var _mat: StandardMaterial3D = null      # op_lint: static ok, one material without state


static func lay(w: Dictionary, rig: CrowdRig) -> void:
	if not w.has("bed"):
		var sd := int((w["person"] as Dictionary).get(&"person_seed", 0))
		var side := 1.0 if (sd & 1) == 1 else -1.0
		# his yaw is the way his feet point; the spot is under his middle
		var turn := Basis(Vector3.UP, float(w["yaw"])) * Basis(Vector3.RIGHT, -PI * 0.5)
		rig.global_basis = turn
		rig.global_position = (w["pos"] as Vector3) + Vector3.UP * BACK + Basis(Vector3.UP, float(w["yaw"])) * Vector3(0.0, 0.0, rig.height * 0.5)
		rig.set_pose({&"head": Vector3(0.08, HEAD_TURN * side, 0.0), &"upper_arm_l": Vector3(0.0, 0.0, 0.06), &"upper_arm_r": Vector3(0.0, 0.0, -0.06)})
		rig.set_mood(&"asleep")
		var b := MeshInstance3D.new()
		b.name = "Blanket"
		b.mesh = blanket(rig.height, sd)
		rig.add_child(b)
		w["bed"] = b
	var breath := sin(float(w["t"]) * TAU / 4.6)
	(w["bed"] as Node3D).scale = Vector3(1.0, 1.0, 1.0 + 0.035 * breath)


static func up(w: Dictionary, rig: CrowdRig) -> void:
	if is_instance_valid(w["bed"]):
		(w["bed"] as Node).queue_free()
	w.erase("bed")
	rig.set_mood(&"rest")
	rig.global_basis = Basis(Vector3.UP, float(w["yaw"]))
	rig.global_position = w["pos"]


## Over the body in the figure's own frame: x across, y from the soles up, z out of the chest. It falls to the ground on both sides
## and lies there a hand's breadth.
static func height_at(x: float, y: float, tall: float, sd: int) -> float:
	var u := y / tall
	var top := lerpf(0.13, 0.215, smoothstep(0.34, 0.62, u))         # thighs, belly, chest
	top = maxf(top, 0.27 * (1.0 - smoothstep(0.02, 0.13, absf(u - 0.045))))        # the toes stand up
	var half := lerpf(0.20, 0.31, smoothstep(0.2, 0.62, u))
	var fold := 0.012 * sin(y * 21.0 + x * 9.0 + float(sd % 13)) + 0.008 * sin(x * 31.0 - y * 8.0 + float(sd % 7))
	var over := 1.0 - pow(clampf(absf(x) / half, 0.0, 1.0), 2.6)
	var valley := 0.03 * exp(-pow(x / 0.05, 2.0)) * (1.0 - smoothstep(0.36, 0.5, u))        # between the legs it sinks in
	return -BACK + 0.022 + (top + BACK - 0.022 - valley + fold) * over + (fold * 0.6 + 0.008) * (1.0 - over)


static func blanket(tall: float, sd: int) -> ArrayMesh:
	var y0 := -0.10
	var y1 := tall * 0.74
	var nx := 28
	var ny := int((y1 - y0) / CELL)
	var tint: Array = TINTS[absi(sd / 7) % TINTS.size()]
	var wool := Color(String(tint[0]))
	var stripe := Color(String(tint[1]))
	var h := PackedFloat32Array()
	h.resize((nx + 2) * (ny + 2))
	h.fill(-BACK)
	var w := nx + 2
	for j in ny:
		for i in nx:
			var z := height_at((float(i) + 0.5 - nx * 0.5) * CELL, y0 + (float(j) + 0.5) * CELL, tall, sd)
			h[(j + 1) * w + i + 1] = maxf(roundf(z / CELL * 2.0) * CELL * 0.5, -BACK + CELL * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(1, ny + 1):
		var from_top := ny - j
		var band := from_top in [3, 4, 5, 8] or j in [4, 5, 6, 9]
		for i in range(1, nx + 1):
			var z := h[j * w + i]
			var die := float(absi(hash(i * 7919 + j * 104729 + sd)) % 1000) / 1000.0
			var c := (stripe if band else wool).lightened(0.05 * die).darkened(0.07 * (1.0 - die))
			if from_top == 0:
				c = c.lightened(0.10)                      # the hem, turned over once
			var a := Vector3((i - 1 - nx * 0.5) * CELL, y0 + (j - 1) * CELL, z)
			_quad(st, a, a + Vector3(CELL, 0, 0), a + Vector3(CELL, CELL, 0), a + Vector3(0, CELL, 0), Vector3.BACK, c)
			for e: Array in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var low := h[(j + int(e[1])) * w + i + int(e[0])]
				if low < z - 0.0001:
					var n := Vector3(float(e[0]), float(e[1]), 0.0)
					var t := Vector3(-n.y, n.x, 0.0)
					var m := a + Vector3(CELL, CELL, 0.0) * 0.5 + n * CELL * 0.5
					var p := m - t * CELL * 0.5
					var q := m + t * CELL * 0.5
					_quad(st, Vector3(p.x, p.y, low), Vector3(q.x, q.y, low), q, p, n, c.darkened(0.08))
	var mesh := st.commit()
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 1.0
	mesh.surface_set_material(0, _mat)
	return mesh


## Seen from the side `n` points to (Godot's front faces are clockwise).
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	for p: Vector3 in [a, c, b, a, d, c]:
		st.set_normal(n)
		st.set_color(col)
		st.add_vertex(p)
