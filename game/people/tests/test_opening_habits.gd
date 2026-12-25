extends SceneTree
## SP S14: Wendel in the Flagon could not stop: 30 lines ("*Fidgets*", "*Whittles*") in 70 seconds. Ten minutes at the
## arrival, a third regular coming in after the first half minute: no line is asked for more than three times.
## Planted fault: the half minute's end not looked at, as the code was.
##   godot --headless --path game --script res://people/tests/test_opening_habits.gd

const SeedT := preload("res://people/inn_seed.gd")
const OpeningT := preload("res://people/opening.gd")
const DirectorT := preload("res://people/opening_director.gd")


func _initialize() -> void:
	var good := _ten_minutes(false)
	var bad := _ten_minutes(true)
	var ok: bool = int(good["most"]) <= 3 and int(good["lines"]) >= 2
	print("%s no line more than three times in ten minutes, and the arrival still has its habits  %s" % ["PASS" if ok else "FAIL", str(good)])
	var caught: bool = int(bad["most"]) > 3
	print("%s planted fault caught: without the half minute's end he cannot stop  %s" % ["PASS" if caught else "FAIL", str(bad)])
	quit(0 if ok and caught else 1)


func _ten_minutes(planted: bool) -> Dictionary:
	var s: Variant = SeedT.build(0x5EED)
	var pl: int = s.player_join(0, "Wayfarer", {"location": s.venue})
	var op: Dictionary = OpeningT.apply(s, pl, "preset", "sellsword")
	var dir: OpeningArrivalDirector = DirectorT.new(s, s.seed)
	dir.planted_no_window = planted
	dir.register_player(0, pl, op)
	var ids: Array[int] = []
	for k: StringName in OpeningArrivalDirector.SHOWCASE_KEYS:
		var id := int(s.person_by_key(k))
		if id != 0 and ids.size() < 3:
			ids.append(id)
	var count := {}
	var n := 0
	for i in 6000:
		var here := {}
		for k in ids.size():
			if k < 2 or i > 400:                 # the third comes in at 40 s
				here[ids[k]] = Vector3.ZERO
		for ev: Dictionary in dir.step_slot(0, 0.1, null, Vector3.ZERO, here):
			var line := "%d:%s" % [int(ev["speaker_id"]), String(ev["text"])]
			count[line] = int(count.get(line, 0)) + 1
			n += 1
	var most := 0
	for line: String in count:
		most = maxi(most, int(count[line]))
	return {"lines": n, "most": most, "regulars": ids.size()}
