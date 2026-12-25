extends SceneTree
## Cloud Y (GT7, 24 Dec: two SCRIPT ERRORs after many loads): a quarter's work that is thrown away may hold nodes a load has freed already.
##   RO1  _drop_site_out frees what is still there, passes over what is gone (planted: a freed kid, a freed node), and leaves it empty
##   RO2  a step whose node is gone by its end (_step_unhang gives it to a worker, which may be done with it at once) is counted like any
##        other, and the next has its turn
## Run: godot --headless --path game --script res://world/region/tests/test_region_site_out.gd


func _init() -> void:
	var gone := Node.new()
	var there := Node.new()
	var body := Node3D.new()
	var run := RegionPager.SiteRun.new()
	run.out = {"kids": [gone, there], "node": body, "body": null}
	gone.free()
	body.free()
	var pager := RegionPager.new()
	pager._drop_site_out(run)
	var ok := run.out.is_empty() and not is_instance_valid(there)
	print("%s RO1 what a load has freed is passed over, the rest is freed  [empty %s, freed %s]" % ["PASS" if ok else "FAIL", run.out.is_empty(), not is_instance_valid(there)])
	var node := Node.new()
	var run2 := RegionPager.SiteRun.new()
	pager._misc_steps.append(_lets_go.bind(node))
	pager._misc_steps.append(_nothing.bind(run2))
	var turn := pager._turn
	for _i in 2:                              # (at least one step a call)
		pager._run_steps(Time.get_ticks_usec())
	var ok2 := not is_instance_valid(node) and pager._turn == turn + 2 and run2.did == 1 and pager._misc_steps.is_empty()
	print("%s RO2 a step that lets its node go is counted, and the next has its turn  [turns %d of 2, the place's own count %d]" % ["PASS" if ok2 else "FAIL", pager._turn - turn, run2.did])
	print("test_region_site_out: %d/2 passed" % (int(ok) + int(ok2)))
	pager.free()
	quit(0 if ok and ok2 else 1)


func _lets_go(n: Node) -> void:
	n.free()


func _nothing(_run: RegionPager.SiteRun) -> void:
	pass
