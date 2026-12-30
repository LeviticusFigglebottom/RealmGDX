extends SceneTree
## Writes rig/arm_ways_table.gd: the way of hand and elbow through every cut (arm_ways_finder.gd). Some two minutes. To be run anew after a
## change to a swing's keys or timing, to a stance, or to the arm's solver.
##   godot --headless --fixed-fps 60 --path game --script res://tools/rig/arm_ways_bake.gd [-- say=<part of a key>]

const Finder := preload("res://tools/rig/arm_ways_finder.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var finder := Finder.new()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("say="):
			finder.say = a.substr(4)
	ArmWays.on = false
	var stage := Node3D.new()
	root.add_child(stage)
	finder.find_all(stage)
	var keys := finder.out_ways.keys()
	keys.sort()
	var txt := "extends RefCounted\n## Written by tools/rig/arm_ways_bake.gd; do not edit.\nconst STEP := %d\nconst WAYS := {\n" % Finder.Table.STEP
	for k: String in keys:
		txt += "\t\"%s\": %s,\n" % [k, str(finder.out_ways[k])]
	var f := FileAccess.open("res://rig/arm_ways_table.gd", FileAccess.WRITE)
	txt += "}\n## What each was found from: fist and line of the weapon at nine moments (test_arm_ways: is the table old?)\nconst OF := {\n"
	for k: String in keys:
		txt += "\t\"%s\": %s,\n" % [k, str(finder.of[k])]
	f.store_string(txt + "}\n")
	f.close()
	print("ARM WAYS: %d cuts written" % keys.size())
	quit()
