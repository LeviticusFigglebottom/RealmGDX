extends SceneTree
## The min-spec sign-off alone (game/polish/min_spec_signoff.gd), one line a run: to compare two engines, or to see how far one stopwatch
## reading scatters on a busy PC. In a release engine: tools/perf/in_release.py.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var r := MinSpecSignoff.run_full_signoff(140014)
	print("MINSPEC_RUN ok %s mesh_ms %s collision_ms %s day_ms %s schedule_ms %s skin_ms %s cue_ms %s" % [r["ok"], r["voxel_volume"]["mesh_ms"], r["voxel_volume"]["collision_ms"],
		r["chronicle"]["ms_per_day"], r["region_schedules"]["max_step_ms"], r["ui_skins"]["cold_avg_ms"], r["procedural_foley"]["avg_cue_ms"]])
	quit()
