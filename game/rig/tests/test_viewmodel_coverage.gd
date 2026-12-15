extends SceneTree
## VOXEL_GEAR_SPEC gate G-9: the first-person view model covers at most 15 % of a 16:9 screen for every
## weapon, at rest and on guard, and leaves the crosshair clear. Builds each of the twelve archetypes (the
## one-handed ones with and without the heater shield), poses the kit's ready and block frames and
## rasterises the real triangles with ViewModel.coverage(). Headless:
##   godot --headless --path game --script res://rig/tests/test_viewmodel_coverage.gd [-- out=<file.json>]

const LIMIT := 0.15
const GRID := Vector2i(160, 90)

var _fail := 0
var _n := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fail += 1
		print("  FAILED ", what)


func _run() -> void:
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var cam := Camera3D.new()
	cam.fov = 62.0
	root.add_child(cam)
	cam.make_current()
	var rows: Array = []
	var worst := 0.0
	for arch: String in WeaponMeshFactory.list_archetypes():
		var probe := WeaponMeshFactory.build_weapon(arch)
		var one_handed := ViewModel.kit_for(probe, &"blade", true) == &"shield"
		probe.free()
		for with_shield: bool in ([false, true] if one_handed else [false]):
			var vm := ViewModel.new(null, GearLayers.hero_desc(&"soldier"), null, null)
			root.add_child(vm)
			vm.attach_to_camera(cam, true)
			var w := WeaponMeshFactory.build_weapon(arch)
			vm.set_weapon(w, w.get_meta(&"family", &"blade"))
			if with_shield:
				vm.set_shield(WeaponMeshFactory.build_shield("heater_shield"))
			for state: StringName in [&"ready", &"block"]:
				if state == &"block" and vm.fp_kit == &"bow":
					if w.has_method(&"set_draw_amount"):
						w.call(&"set_draw_amount", 1.0)      # the bow's second frame is the full draw
				vm._cur = {}
				vm._cur_l = {}
				vm.update_pose(0.0, {}, &"ready" if vm.fp_kit == &"bow" else state)
				await process_frame
				var cov: Dictionary = vm.coverage(GRID)
				var cells: PackedByteArray = cov.cells
				var all := 0
				var low := 0
				var mid := 0
				for gy in GRID.y:
					for gx in GRID.x:
						if cells[gy * GRID.x + gx] == 0:
							continue
						all += 1
						if gy < GRID.y / 3:
							low += 1
						if gy >= 30 and gy < 60 and gx >= 53 and gx < 107:
							mid += 1
				var frac := float(all) / float(GRID.x * GRID.y)
				worst = maxf(worst, frac)
				var label := "%s%s %s" % [arch, " + heater" if with_shield else "", "drawn" if (state == &"block" and vm.fp_kit == &"bow") else String(state)]
				var row := {"weapon": arch, "shield": with_shield, "kit": String(vm.fp_kit), "frame": label,
					"cover_pct": snappedf(frac * 100.0, 0.1), "lower_third_share_pct": snappedf(100.0 * low / maxf(all, 1.0), 0.1),
					"middle_ninth_pct": snappedf(100.0 * mid / 1620.0, 0.1), "crosshair_clear": not ViewModel.covered(cov, Vector2.ZERO)}
				rows.append(row)
				print("  %-38s kit %-9s cover %5.1f%%  lower third %5.1f%%  middle ninth %5.1f%%  crosshair %s" % [
					label, row.kit, row.cover_pct, row.lower_third_share_pct, row.middle_ninth_pct, "clear" if row.crosshair_clear else "COVERED"])
				_check(frac > 0.01, "%s: the view model is on screen (%.1f%%)" % [label, frac * 100.0])
				_check(frac <= LIMIT, "%s: covers %.1f%% (limit 15%%)" % [label, frac * 100.0])
				_check(row.crosshair_clear, "%s: the crosshair is clear" % label)
			vm.queue_free()
			await process_frame
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify({"limit_pct": LIMIT * 100.0, "worst_pct": snappedf(worst * 100.0, 0.1), "rows": rows}, "\t"))
		f.close()
	cam.queue_free()
	print("VIEWMODEL COVERAGE (G-9): %d checks, %d failed, worst %.1f%%" % [_n, _fail, worst * 100.0])
	quit(_fail)
