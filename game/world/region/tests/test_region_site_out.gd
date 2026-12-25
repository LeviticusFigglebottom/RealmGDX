extends SceneTree
## Cloud Y (GT7, 24 Dec: two SCRIPT ERRORs after many loads): a quarter's work that is thrown away may hold nodes a load has freed already.
##   RO1  _drop_site_out frees what is still there, passes over what is gone (planted: a freed kid, a freed node), and leaves it empty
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
	print("test_region_site_out: %d/1 passed" % int(ok))
	pager.free()
	quit(0 if ok else 1)
