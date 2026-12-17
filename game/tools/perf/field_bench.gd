extends SceneTree
## Micro-bench of the valley field's hot calls (b-load): serial cost per call on the main thread, and the design
## grid's rows run serially vs on the WorkerThreadPool.
##   godot --headless --path game --script res://tools/perf/field_bench.gd

func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var lb := ValleyLandscapeBuilder.new()
	lb.seed_val = 1
	lb._build_splines_and_buckets()
	var n := 20000
	var t := Time.get_ticks_usec()
	var acc := 0.0
	for i in n:
		acc += lb.sample_height(float(i % 500) - 250.0, float(i / 500) * 3.0 - 200.0)
	print("field_bench: sample_height %.2f us/call" % [float(Time.get_ticks_usec() - t) / n])
	t = Time.get_ticks_usec()
	for i in n:
		acc += ValleyLandscapeBuilder._vnoise(float(i) * 0.37, float(i) * 0.11, 7)
	print("field_bench: _vnoise %.2f us/call" % [float(Time.get_ticks_usec() - t) / n])
	t = Time.get_ticks_usec()
	for i in n:
		acc += lb._query_river_info(float(i % 500) - 250.0, float(i / 500) * 3.0 - 200.0).x
	print("field_bench: river %.2f us/call" % [float(Time.get_ticks_usec() - t) / n])
	var f := VoxelTerrainField.new()
	f.landscape = lb
	f.seed_val = 1
	f._prepare_road_beds()
	var rows: Array = []
	rows.resize(VoxelTerrainField.DG)
	t = Time.get_ticks_usec()
	for j in 40:
		f._design_row_task(j * 12, rows)
	var ser := float(Time.get_ticks_usec() - t) / 40.0
	print("field_bench: design row serial %.1f ms/row (%.1f us/sample)" % [ser / 1000.0, ser / VoxelTerrainField.DG])
	t = Time.get_ticks_usec()
	var grp := WorkerThreadPool.add_group_task(func(k: int) -> void: f._design_row_task(k * 3, rows), 160, -1, true, "bench")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var par := float(Time.get_ticks_usec() - t) / 160.0
	print("field_bench: design row pool %.1f ms/row wall (threads=%d, speedup %.2fx)" % [par / 1000.0, OS.get_processor_count(), ser / par])
	print("field_bench: acc ", acc)
	quit()
