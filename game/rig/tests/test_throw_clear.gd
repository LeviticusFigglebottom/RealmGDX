extends SceneTree
## A javelin laid back over the shoulder and thrown goes past the ear, not through head or helmet: from the arm going back until it
## has left the hand, level, 40 degrees up, 30 down and 35 to each side, for a bare head and every helmet and hat of the armouries. Measured on
## the drawn head as it is seen along the shaft: how far the nearest of it is from the shaft's middle.
##   TC1  the shaft keeps SHAFT_CLEAR from all of it
##   TC2  planted: the same shaft six voxels further in goes through every one of them
##   TC3  and the shaft still points where he throws
##   godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_throw_clear.gd

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const U := 16.0
const SHAFT_CLEAR := 0.75            # voxels from its middle: the shaft is half a voxel thick to each side
const CELL := 0.25
const SPAN := 97                     # 12 voxels to each side: the whole head is in it wherever it is
const TICKS := 60
const PLANT := 6.0
const HEAD_CELLS := 200             # the smallest bare head is 233 cells; with only a part of it in sight it was 138 at most: not looked at
var _seen := 0
var _butt := 0.0                    # where the shaft ends behind the hand
var _bad := 0
var _n := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(what: String, ok: bool, more: String) -> void:
	_n += 1
	_bad += 0 if ok else 1
	print("  [%s] %s -- %s" % ["PASS" if ok else "FAIL", what, more])


## Voxels between the shaft's middle and the nearest of his head beside it; y: were the shaft PLANT further in.
func _gap(a: RigActor, jav: Node3D) -> Vector2:
	var tip := (jav.get_node(^"Tip") as Node3D).global_position
	var base := jav.global_transform * Vector3(0.0, _butt, 0.0)          # (its marker "Base" is where the iron begins)
	var back := (tip - base).normalized()
	var side := back.cross(Vector3.UP).normalized()
	var view := Basis(side, back.cross(side).normalized(), back)
	if view.determinant() < 0.0:
		view.x = -view.x
	a.rig.figure._grids()
	var node := a.rig.bones[&"head"] as Node3D
	var inv := Transform3D(node.global_basis.orthonormalized(), node.global_position * U).affine_inverse()
	var seen: PackedFloat32Array = a.rig.figure.sculpt.depths([&"head"] as Array[StringName], &"head", inv * Transform3D(view, tip * U), CELL, SPAN, SPAN, tip.distance_to(base) * U)
	var near := INF
	var cells := PackedVector2Array()
	var mid := Vector2.ZERO
	for i in seen.size():
		if seen[i] < 90.0:
			var c := Vector2(i % SPAN - (SPAN - 1) * 0.5, i / SPAN - (SPAN - 1) * 0.5) * CELL
			cells.append(c)
			mid += c / 1000.0
			near = minf(near, c.length())
	_seen = maxi(_seen, cells.size())
	var in_there := INF
	var to := mid.normalized() * PLANT
	for c in cells:
		in_there = minf(in_there, c.distance_to(to))
	return Vector2(near, in_there)


## The whole throw: {gap, at, off, plant}.
func _throw(a: RigActor, yaw: float, up: float) -> Dictionary:
	var out := {gap = INF, at = "", off = INF, plant = INF}
	var jav := a.weapon
	a.anim.throwing = &"javelin"
	_butt = 0.0
	for m: MeshInstance3D in jav.find_children("*", "MeshInstance3D", true, false):
		var to := jav.global_transform.affine_inverse() * m.global_transform
		for v in m.mesh.get_faces():
			_butt = minf(_butt, (to * v).y)
	a.fsm.begin_attack(&"overhead", true)
	a.fsm.patient = true
	var gone := false
	for i in 200:
		if i == TICKS:
			a.fsm.release_attack()
		a.fsm.tick(1.0 / 60.0)
		if not a.fsm.is_attack():
			break
		a.anim.throwing = &"javelin"
		a.anim.aim_off = Vector2(yaw, up)
		a._pose(a.anim.evaluate(1.0 / 60.0))
		if a.fsm.state == ActionFSM.State.ACTIVE and a.anim.let_go():
			gone = true
		if a.fsm.state != ActionFSM.State.ACTIVE and i % 3 != 0:      # (held back he hardly moves; the arm's way forward is looked at whole)
			continue
		var g := _gap(a, jav)
		out.plant = minf(out.plant, g.y)
		if g.x < float(out.gap):
			out.gap = g.x
			out.at = "tick %d, %s" % [i, ActionFSM.State.keys()[a.fsm.state]]
		if i == TICKS - 3:
			out.off = rad_to_deg(jav.global_basis.y.angle_to(a.global_basis.orthonormalized() * RigAim.way(yaw, up)))
		if gone:
			break
	out["gone"] = gone
	return out


func _run() -> void:
	FigureModel.enabled = true
	await process_frame
	var look: Dictionary = GearCatalog.doc().get("gear_look", {})
	look = look.duplicate()
	for foe: String in ["kettle", "great_helm", "tall_hat"]:         # what guards, foes and townsmen wear, the broadest
		look[foe] = {"hat": foe, "hat_group": "gear_iron"}
	var hats: Array[String] = [""]
	for base: String in look:
		if str(look[base]).contains("\"hat\""):
			hats.append(base)
	var planted := 0.0
	for body: Array in [["masc", "average", "average"], ["masc", "heavy", "tall"], ["fem", "lean", "short"]]:
		for hat in (hats if body[1] == "average" else hats.slice(0, 4)):
			var w := {body = body[0], build = body[1], height = body[2], skin = "tan", hair = "short", dress = "man_at_arms", arch = "javelin", shield = ""}
			var a := Sheet.dressed(root, w)
			if hat != "":
				var kit := {"pieces": {}}
				WornLook._lay(kit, GearCatalog.doc().get("body", {}))
				WornLook._lay(kit, look[hat])
				for i in 600:
					if WornLook.dress(a.rig, kit):
						break
					await process_frame
			a.anim.ready = true
			for i in 20:
				a._pose(a.anim.evaluate(1.0 / 60.0))
			for i in 600:
				if a.rig.figure != null and a.rig.figure.ok:
					break
				await process_frame
			for way: Vector2 in [Vector2(0, 0), Vector2(0, 40), Vector2(0, -30), Vector2(35, 0), Vector2(-35, 0)]:
				_seen = 0
				var r := _throw(a, deg_to_rad(way.x), deg_to_rad(way.y))
				var who := "%s %s, %s, %.0f to the left, %.0f up" % [body[0], body[1], "bare head" if hat == "" else hat, way.x, way.y]
				_ok("TC1 %s: the shaft goes past his head" % who, bool(r.gone) and _seen > HEAD_CELLS and float(r.gap) >= SHAFT_CLEAR, "%.1f voxels (%s; %d cells of head)" % [r.gap, r.at, _seen])
				_ok("TC3 %s: and points where he throws" % who, float(r.off) < 6.0, "%.1f degrees off" % r.off)
				planted = maxf(planted, float(r.plant))
				for i in 60:
					a.fsm.tick(1.0 / 60.0)
					a._pose(a.anim.evaluate(1.0 / 60.0))
			a.queue_free()
			await process_frame
	_ok("TC2 planted: six voxels further in it goes through each of them", planted < SHAFT_CLEAR, "%.1f voxels" % planted)
	print("the shaft ends %.2f m behind the hand" % -_butt)
	print("test_throw_clear: %d of %d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)
