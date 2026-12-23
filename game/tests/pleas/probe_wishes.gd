extends SceneTree
## A measure, no test: which wishes are stopped by whom, on which day, on Belorgard's own store with nobody touching it.
##   godot --headless --path game --script res://tests/pleas/probe_wishes.gd

const E := preload("res://people/people_enums.gd")
const People := preload("res://people/valley_people.gd")


func _initialize() -> void:
	var n := {}
	for seed: int in [1, 7, 11, 13, 21, 42]:
		var s: Object = People.build(seed * 7919 + 0x7A11, 200 * 1440 + 9 * 60)
		var seen := {}
		for d in 90:
			s.advance_ticks(1440)
			for sit: Dictionary in s.open_situations():
				if int(sit["kind"]) == E.situation_kind(&"ambition_blocked") and not seen.has(int(sit["id"])):
					seen[int(sit["id"])] = 1
					var t := String(s.token(int(sit["subkind"])))
					var k := "%s < %s" % [t, String((s.extra[int(sit["subjects"][0])] as Dictionary).get("key", ""))]
					n[k] = int(n.get(k, 0)) + 1
					print("seed %d day %d: %s (%s)" % [seed, d + 1, k, s.first_name(int(sit["wanting"][0]))])
	print(n)
	quit()
