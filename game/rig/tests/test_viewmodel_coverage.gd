extends SceneTree
## Gate G-9 as the owner's direction of 2026-12-17 has it (first person handled like Skyrim: near and large). For every
## weapon, the one-handed ones alone and with each shield:
##   circle  at rest, in the hand and relaxed, nothing is inside a circle of 0.12 of the view's height round the aim point
##   cover   at rest the view model covers at most REST of the screen, REST_SHIELD with a shield
##   aim     on guard and at full draw the aim point itself is clear: the sight line stays open over the rim
##   foe     on guard behind a strapped shield the chest and arms of a man two metres ahead are clear (FOE_BOX)
##   seen    it is on the screen at all
##   edge    the fist is at or under the bottom edge of the view or in its lowest quarter, never in the middle distance
## Poses the kit's frames and rasterises the real triangles with ViewModel.coverage(). Headless:
##   godot --headless --path game --script res://rig/tests/test_viewmodel_coverage.gd [-- models=1 (the rest of the armoury) out=<file.json>]

const REST := 0.25
const REST_SHIELD := 0.45
const CIRCLE := 0.12
## His chest and arms from the shoulders to the belt, two metres off, in fractions of the view (he stands 1.8 m, the eye at 1.55).
const FOE_BOX := Rect2(0.42, 0.44, 0.16, 0.21)
## Every board there is, the four with a model of their own too (the live tower shield hid the foe while the kite passed here).
const BOARDS := ["", "heater_shield", "kite_shield", "buckler", "round_shield", "tower_shield", "barrel_lid", "plank_door"]
const SIDE_SEEN := 0.06         # a board turned to a side: at least this much of the view ...
const SIDE_COVER := 0.35        # ... and at most this much of the foe behind it
const FOE_COVER := 0.08         # as much of it as may be hidden
const GRID := Vector2i(160, 90)

var _fail := 0
var _n := 0
var _planting := false        # a fault stands on purpose: _check only notes that it was seen
var _seen := 0
var _worst := 0.0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	if _planting:
		_seen += 0 if ok else 1
		return
	_n += 1
	if not ok:
		_fail += 1
		print("  FAILED ", what)


func _run() -> void:
	FigureModel.enabled = true                  # headless runs switch them off; the player sees the sculpted hands
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var cam := Camera3D.new()
	cam.fov = 62.0
	root.add_child(cam)
	cam.make_current()
	# his own description, as the game hands it over: without the body's measures the view keeps its coarse arms
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(root, Vector3(0, 0, 40), 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	var desc: Dictionary = actor.rig.desc
	var rows: Array = []
	var arms := WeaponMeshFactory.list_archetypes()
	var models := "models=1" in OS.get_cmdline_user_args()
	if models:
		arms.clear()
		for e: Array in GearHolds.every_weapon():
			if e[0] != e[1]:
				arms.append(e[0])
	for arch: String in arms:
		var probe := GearHolds.make(arch)
		var one_handed := ViewModel.kit_for(probe, &"blade", true) == &"shield"
		probe.free()
		for board: String in ([""] if not one_handed else BOARDS if arch == "arming_sword" else ["", "heater_shield", "kite_shield", "buckler"]):
			var vm := ViewModel.new(null, desc, null, null)
			root.add_child(vm)
			vm.attach_to_camera(cam, true)
			var w := GearHolds.make(arch)
			vm.set_weapon(w, w.get_meta(&"family", &"blade"))
			if board != "":
				var own: Variant = WeaponMeshFactory.SHIELD_MODEL_OF.find_key(board)      # as the game makes it, by its item
				vm.set_shield(WeaponMeshFactory.build_shield_item(String(own), "kite_shield") if own != null else WeaponMeshFactory.build_shield(board))
			var there: bool = await _hands_in(vm)
			_check(there, "%s: the sculpted hands are in" % arch)
			for state: StringName in [&"ready", &"relaxed", &"block"]:
				if state == &"block" and vm.fp_kit == &"bow":
					if w.has_method(&"set_draw_amount"):
						w.call(&"set_draw_amount", 1.0)      # the bow's second frame is the full draw
				vm._cur = {}
				vm._cur_l = {}
				vm._board = {}
				vm.update_pose(0.0, {}, &"ready" if vm.fp_kit == &"bow" and state == &"block" else state)
				await process_frame
				rows.append(_judge(vm, "%s%s" % [arch, " + " + board if board != "" else ""], state, board != ""))
				if rows.size() == 1 and not models:
					_planted(vm, w)
				if state == &"block" and board == "heater_shield" and arch == "arming_sword":
					var was := vm.shield.position
					vm.shield.position.y += 0.10
					vm.shield.position.x += 0.10
					_check(_faults(vm, &"block", "arming_sword + heater_shield") > 0, "planted fault not seen: a board raised over the foe's chest")
					vm.shield.position = was
			vm.queue_free()
			await process_frame
	_side_guards()
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify({"limit_pct": REST * 100.0, "limit_shield_pct": REST_SHIELD * 100.0, "worst_pct": snappedf(_worst * 100.0, 0.1), "rows": rows}, "\t"))
		f.close()
	actor.queue_free()
	cam.queue_free()
	print("VIEWMODEL COVERAGE (G-9): %d checks, %d failed, worst %.1f%%" % [_n, _fail, _worst * 100.0])
	quit(_fail)


## Directional style: turned to a side the board is still seen, and the foe behind it still read.
func _side_guards() -> void:
	for board: String in BOARDS:
		if board == "":
			continue
		var s := VoxelGear.build_shield(board)
		var mesh := (s.get_node("Mesh") as MeshInstance3D).mesh
		var c := (s.get_node("ShieldCenter") as Node3D).position
		var flat := PackedVector2Array()
		for v in mesh.get_faces():
			flat.append(Vector2(v.x, v.y))
		var hull := Geometry2D.convex_hull(flat)
		var z := mesh.get_aabb().get_center().z
		for side: StringName in [&"left", &"right", &"overhead", &"thrust"]:
			var r := ViewStances.board(StringName(board), &"block", side)
			var bas := ViewStances.board_basis(r.turn)
			var seen := PackedVector2Array()
			for h in hull:
				var q: Vector3 = (r.centre as Vector3) + bas * (Vector3(h.x, h.y, z) - c)
				seen.append(Vector2(q.x / maxf(-q.z, 0.02) / ViewStances.TX * 0.5 + 0.5, 0.5 - q.y / maxf(-q.z, 0.02) / ViewStances.TY * 0.5))
			var all := 0
			var hid := 0
			var of := 0
			for gy in GRID.y:
				for gx in GRID.x:
					var p := Vector2((gx + 0.5) / GRID.x, (gy + 0.5) / GRID.y)
					var on := Geometry2D.is_point_in_polygon(p, seen)
					all += int(on)
					if FOE_BOX.has_point(p):
						of += 1
						hid += int(on)
			var frac := float(all) / float(GRID.x * GRID.y)
			print("  side guard %-14s %-9s cover %5.1f%%  foe hidden %3.0f%%" % [board, side, frac * 100.0, 100.0 * hid / of])
			_check(frac >= SIDE_SEEN, "%s guarding %s: %.1f%% of the view, the board is not seen (at least %.0f%%)" % [board, side, frac * 100.0, SIDE_SEEN * 100.0])
			_check(float(hid) / of <= SIDE_COVER, "%s guarding %s: %.0f%% of the foe hidden (limit %.0f%%)" % [board, side, 100.0 * hid / of, SIDE_COVER * 100.0])
		s.free()


func _judge(vm: ViewModel, what: String, state: StringName, shielded: bool) -> Dictionary:
	var cov: Dictionary = vm.coverage(GRID)
	var cells: PackedByteArray = cov.cells
	var all := 0
	var mid := 0
	for gy in GRID.y:
		for gx in GRID.x:
			if cells[gy * GRID.x + gx] == 0:
				continue
			all += 1
			# in fractions of the view's height from the aim point
			var off := Vector2((gx + 0.5) / GRID.x - 0.5, (gy + 0.5) / GRID.y - 0.5) * Vector2(16.0 / 9.0, 1.0)
			if off.length() < CIRCLE:
				mid += 1
	var frac := float(all) / float(GRID.x * GRID.y)
	var rest := state != &"block"
	var label := "%s %s" % [what, "drawn" if (state == &"block" and vm.fp_kit == &"bow") else String(state)]
	var aim := not ViewModel.covered(cov, Vector2.ZERO)
	if not _planting:
		if rest:
			_worst = maxf(_worst, frac)
		print("  %-44s kit %-9s cover %5.1f%%  in the circle %3d cells  aim point %s" % [label, vm.fp_kit, frac * 100.0, mid, "clear" if aim else "COVERED"])
	_check(frac > (0.004 if state == &"relaxed" else 0.01), "%s: the view model is on screen (%.1f%%)" % [label, frac * 100.0])
	_check(aim, "%s: the aim point is clear" % label)
	if state == &"block" and shielded:
		var hid := 0
		var of := 0
		for gy in GRID.y:
			for gx in GRID.x:
				if FOE_BOX.has_point(Vector2((gx + 0.5) / GRID.x, 1.0 - (gy + 0.5) / GRID.y)):
					of += 1
					hid += cells[gy * GRID.x + gx]
		_check(float(hid) / of <= FOE_COVER, "%s: %.0f%% of the foe's chest and arms hidden (limit %.0f%%)" % [label, 100.0 * hid / of, FOE_COVER * 100.0])
	if rest:
		var limit := REST_SHIELD if shielded else REST
		_check(frac <= limit, "%s: covers %.1f%% (limit %.0f%%)" % [label, frac * 100.0, limit * 100.0])
		_check(mid == 0, "%s: %d cells inside the clear circle (%.2f of the height)" % [label, mid, CIRCLE])
		var fist: Vector3 = vm._cur.grip if vm.fp_kit != &"bow" else vm._cur_l.grip
		var v := 0.5 - fist.y / (-fist.z * ViewStances.TY) * 0.5
		_check(v >= 0.75, "%s: the fist is %.2f of the way down (at least 0.75)" % [label, v])
	return {"weapon": what.get_slice(" + ", 0), "shield": what.get_slice(" + ", 1) if shielded else "", "kit": String(vm.fp_kit), "frame": label, "cover_pct": snappedf(frac * 100.0, 0.1), "circle_cells": mid, "crosshair_clear": aim}


## Does it fail when it should? Three faults made on purpose; each must be seen by as many checks as it breaks.
func _planted(vm: ViewModel, w: Node3D) -> void:
	var was := w.transform
	var cur: Dictionary = vm._cur.duplicate()
	w.scale = Vector3.ONE * 12.0
	var big := _faults(vm)
	w.transform = was
	vm._cur.grip = Vector3(0.0, 0.0, -0.6)
	var high := _faults(vm)
	vm._cur = cur
	var shown := vm.arm_r.visible
	vm.arm_r.visible = false
	vm.arm_l.visible = false
	var none := _faults(vm)
	vm.arm_r.visible = shown
	_check(big >= 2, "planted fault not seen: a weapon twelve times its size (%d checks fell)" % big)
	_check(high == 1, "planted fault not seen: the fist in the middle of the view (%d checks fell)" % high)
	_check(none >= 1, "planted fault not seen: nothing on the screen (%d checks fell)" % none)


func _faults(vm: ViewModel, state := &"ready", what := "planted") -> int:
	_planting = true
	_seen = 0
	_judge(vm, what, state, what.contains("+"))
	_planting = false
	return _seen


## The sculpted hands are made on another thread; what is judged must be what the player sees.
func _hands_in(vm: ViewModel) -> bool:
	for i in 600:
		if vm.arm_r.has_node("Hand") and vm.arm_l.has_node("Hand"):
			return true
		await process_frame
		OS.delay_msec(10)
	return false
