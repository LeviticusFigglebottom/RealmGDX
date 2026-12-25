extends SceneTree
## Fall-through regression test: loads the rig village exactly as the export does and runs
## tests/fall_sweep.gd over the whole region (grid, edges, 15 m drops, random walk/jump spam).
## Run: godot --headless --fixed-fps 60 --path spikes/rig --script res://tests/test_fall.gd [-- minutes=N] [legacy]
## `legacy` reproduces proto-0.1 (collision for 288 x 256 voxels only): it must FAIL; the default must PASS.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var scene: Node = load("res://scenes/rig/rig_village.tscn").instantiate()
	root.add_child(scene)
	var sweep: Node = load("res://tests/fall_sweep.gd").new()
	sweep.set("village", scene)
	scene.add_child(sweep)
	var fails: int = await sweep.finished
	print("FALL TEST: %s" % ("PASS" if fails == 0 else "FAIL (%d falls)" % fails))
	quit(1 if fails > 0 else 0)
