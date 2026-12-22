extends SceneTree
## CultureDress.people_cultures() is in text order, the same in every run and on every machine: resolve_id(int) picks by
## position in it. Run: godot --headless --path game --script res://rig/figure/tests/test_culture_order.gd


func _init() -> void:
	var bad := 0
	var got: Array[StringName] = CultureDress.people_cultures()
	var names: Array = []
	for c: StringName in got:
		names.append(String(c))
	var want := names.duplicate()
	want.sort()
	if names.size() < 10:
		bad += 1
		print("FAIL: only %d cultures were found" % names.size())
	if names != want:
		bad += 1
		print("FAIL: order %s, wanted %s" % [names, want])
	for i in names.size():
		if CultureDress.resolve_id(i) != StringName(want[i]):
			bad += 1
			print("FAIL: resolve_id(%d) is %s, wanted %s" % [i, CultureDress.resolve_id(i), want[i]])
	# the cache gives the same order again, and a caller's sort of its copy does not disturb it
	var copy := CultureDress.people_cultures()
	copy.reverse()
	var again: Array = []
	for c: StringName in CultureDress.people_cultures():
		again.append(String(c))
	if again != want:
		bad += 1
		print("FAIL: the second call gave %s" % [again])
	print("culture order: %s" % [names])
	print("test_culture_order: %d cultures, %d failed" % [names.size(), bad])
	quit(1 if bad > 0 else 0)
