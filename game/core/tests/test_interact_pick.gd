extends SceneTree
## InteractPick: the interact key goes to what the player looks at (headless, instant).
##   godot --headless --path game --script res://core/tests/test_interact_pick.gd
## The player stands at the origin looking along -z unless a case says otherwise.

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run()
	print("test_interact_pick: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		printerr("  [FAIL] " + msg)
		print("  [FAIL] " + msg)


static func _c(id: String, pos: Vector3, fixed: bool, reach: float = 4.2) -> Dictionary:
	return {"id": id, "pos": pos, "reach": reach, "fixed": fixed}


static func _id(d: Dictionary) -> String:
	return String(d.get("id", ""))


func _run() -> void:
	var o := Vector3.ZERO
	var fwd := Vector3(0, 0, -1)
	var board := _c("board", Vector3(0, 0, -1.4), true)

	# A resident between the player and the board, dead centre: the board.
	_ok(_id(InteractPick.choose([board, _c("res", Vector3(0.1, 0, -0.7), false, 2.8)], o, fwd)) == "board",
		"a resident in front of the board does not take the key")
	# A resident beside the board: the board.
	_ok(_id(InteractPick.choose([board, _c("res", Vector3(0.7, 0, -1.2), false, 2.8)], o, fwd)) == "board",
		"a resident beside the board does not take the key")
	# Turned to the resident, the board 90 degrees off: the resident.
	_ok(_id(InteractPick.choose([board, _c("res", Vector3(1.5, 0, 0), false, 2.8)], o, Vector3(1, 0, 0))) == "res",
		"looking at a resident with the board off to the side talks")
	# Two residents: the one nearer the centre of the view, not the nearer one.
	_ok(_id(InteractPick.choose([_c("a", Vector3(0.0, 0, -2.0), false, 2.8), _c("b", Vector3(-0.9, 0, -0.9), false, 2.8)], o, fwd)) == "a",
		"between two people the one looked at wins over the one closer")
	# Behind the player and out of close reach: nobody.
	_ok(InteractPick.choose([_c("res", Vector3(0, 0, 2.0), false, 2.8)], o, fwd).is_empty(),
		"a resident 2 m behind is not in reach")
	# A resident at the player's elbow, any side: in reach.
	_ok(_id(InteractPick.choose([_c("res", Vector3(0, 0, 1.0), false, 2.8)], o, fwd)) == "res",
		"a resident at the elbow (1 m, behind) is in reach")
	# A board the player stands against, facing away: still usable.
	_ok(_id(InteractPick.choose([_c("board", Vector3(0, 0, 1.4), true)], o, fwd)) == "board",
		"a board the player stands against can be used facing away")
	# Out of reach: nothing.
	_ok(InteractPick.choose([_c("board", Vector3(0, 0, -5.0), true)], o, fwd).is_empty(), "a board 5 m away is out of reach")
	# Too far above or below: nothing.
	_ok(InteractPick.choose([_c("board", Vector3(0, 3.0, -1.0), true)], o, fwd).is_empty(), "a board 3 m up is not in reach")

	# Stickiness: two stalls 12 degrees apart either side of the centre, the view swings slowly across both.
	var l := _c("left", Vector3(-sin(deg_to_rad(6.0)) * 2.0, 0, -cos(deg_to_rad(6.0)) * 2.0), true)
	var r := _c("right", Vector3(sin(deg_to_rad(6.0)) * 2.0, 0, -cos(deg_to_rad(6.0)) * 2.0), true)
	var pick := InteractPick.new()
	var swaps := 0
	var last := ""
	for k in 13:  # -3 degrees .. +3 degrees and back: jitter about the middle
		var a := deg_to_rad(3.0 * sin(float(k) * 0.9))
		var got := _id(pick.pick([l, r], o, Vector3(sin(a), 0, -cos(a))))
		if last != "" and got != last:
			swaps += 1
		last = got
	_ok(swaps == 0, "a small jitter about the middle of two stalls does not flicker the prompt (swaps=%d)" % swaps)
	var far := deg_to_rad(15.0)
	_ok(_id(pick.pick([l, r], o, Vector3(sin(far), 0, -cos(far)))) == "right" or last == "right",
		"a real turn toward the other stall moves the key there")
	# Per slot: two picks keep their own memory.
	var p0 := InteractPick.new()
	var p1 := InteractPick.new()
	p0.pick([l, r], o, Vector3(-0.2, 0, -1))
	p1.pick([l, r], o, Vector3(0.2, 0, -1))
	_ok(p0.held_id == "left" and p1.held_id == "right", "each player slot keeps its own last choice")
	_wishes(o, fwd)


## A place's lesser wish (bias) against what he looks at. Planted: the wishes count wherever he looks.
func _wishes(o: Vector3, fwd: Vector3) -> void:
	var door := _c("door", Vector3(0, 0, -1.15), true, 1.7)
	var fire := _c("fire", Vector3(0.1, 0, -2.5), true, 2.6)
	fire["bias_deg"] = 12.0
	var chest := _c("chest", Vector3(0, 0, -1.2), true)
	var out_door := _c("out", Vector3(0.9, 0, 0.3), true)
	out_door["bias_deg"] = 120.0
	var horse := _c("horse", Vector3(0, 0, -1.5), false)
	var friend := _c("friend", Vector3(0.8, 0, -0.5), false)
	friend["bias_deg"] = 70.0
	var bed := _c("bed", Vector3(0.1, 0, -1.3), true)
	var seat := _c("seat", Vector3(-0.7, 0, 0.2), true)
	seat["bias_deg"] = 120.0
	var cases := {"the door, not the fire beyond it": [door, fire, "fire"], "the chest, not the way out beside him": [chest, out_door, "out"],
		"the horse, not the friend at his elbow": [horse, friend, "friend"], "the bed, not the seat at his side": [bed, seat, "seat"]}
	for words: String in cases:
		var k: Array = cases[words]
		var got := _id(InteractPick.choose([k[1], k[0]], o, fwd, String(k[2])))
		InteractPick.planted_wishes = true
		var before := _id(InteractPick.choose([k[1], k[0]], o, fwd, String(k[2])))
		InteractPick.planted_wishes = false
		_ok(got == String(k[0]["id"]) and before == String(k[2]), "he looks at it: %s (planted: %s)" % [words, before])
	_ok(_id(InteractPick.choose([chest, out_door], o, Vector3(0.9, 0, 0.3))) == "out", "turned to the way out: the way out")
	_ok(_id(InteractPick.choose([bed, out_door], o, Vector3(0.6, 0, -1))) == "out", "looking straight at neither: the place's wish counts")
	var step := _c("step", Vector3(0.5, 0, 0.5), true)
	step["bias_deg"] = InteractPick.HARD_DEG
	_ok(_id(InteractPick.choose([chest, step], o, fwd)) == "step", "a hard word still goes first")
	_ok(_id(InteractPick.choose([door, _c("res", Vector3(0, 0, -0.6), false, 2.8)], o, fwd)) == "door", "a passer-by before the door he looks at does not take the key")
	# A person or a body he looks straight at, a box or a board 15 degrees beside it: not the fixed thing for standing still.
	var body := _c("body", Vector3(0, 0, -1.3), false, 2.8)
	var box := _c("box", Vector3(sin(deg_to_rad(15.0)), 0, -cos(deg_to_rad(15.0))) * 1.2, true)
	InteractPick.planted_fixed = true
	var kept := _id(InteractPick.choose([body, box], o, fwd))
	InteractPick.planted_fixed = false
	_ok(_id(InteractPick.choose([body, box], o, fwd)) == "body" and _id(InteractPick.choose([body, box], o, fwd, "box")) == "body" and kept == "box",
		"he looks at the body, not the box beside it, the box held or not (planted: %s)" % kept)
	_ok(_id(InteractPick.choose([body, box], o, box["pos"])) == "box", "turned to the box: the box")
	# Somebody by a shrine: the shrine nearer and a few degrees beside them (QA audit 13 row 9: "Kneel", eleven times of eleven).
	var by_it := _c("rowan", Vector3(0, 0, -2.2), false, 2.8)
	var shrine := _c("shrine", Vector3(sin(deg_to_rad(8.0)), 0, -cos(deg_to_rad(8.0))) * 1.4, true, 2.6)
	shrine["bias_deg"] = 40.0
	InteractPick.planted_things_first = true
	var knelt := _id(InteractPick.choose([by_it, shrine], o, fwd))
	InteractPick.planted_things_first = false
	_ok(_id(InteractPick.choose([by_it, shrine], o, fwd)) == "rowan" and _id(InteractPick.choose([by_it, shrine], o, fwd, "shrine")) == "rowan" and knelt == "shrine", "he looks at somebody by the shrine: them (planted: %s)" % knelt)
	_ok(_id(InteractPick.choose([by_it, shrine], o, shrine["pos"])) == "shrine", "turned to the shrine: the shrine")
	shrine["bias_deg"] = InteractPick.HARD_DEG
	_ok(_id(InteractPick.choose([by_it, shrine], o, fwd)) == "shrine", "a hard word goes before somebody he looks at")
	by_it["fixed"] = true
	by_it["person"] = true
	shrine["bias_deg"] = 40.0
	_ok(_id(InteractPick.choose([by_it, shrine], o, fwd)) == "rowan", "somebody who stands at their post is no less a person")
	# Two pieces of one room, each with a wish by nearness (HomeVisits): 23 degrees beside the one he looks at stands one nearer.
	var far_shelf := _c("far", Vector3(0, 0, -1.4), true)
	far_shelf["bias_deg"] = 6.0
	var near_shelf := _c("near", Vector3(sin(deg_to_rad(23.0)), 0, -cos(deg_to_rad(23.0))) * 0.64, true)
	near_shelf["bias_deg"] = 52.0
	InteractPick.planted_middle = true
	var nearer := _id(InteractPick.choose([far_shelf, near_shelf], o, fwd))
	InteractPick.planted_middle = false
	_ok(_id(InteractPick.choose([far_shelf, near_shelf], o, fwd)) == "far" and nearer == "near", "of two shelves the one he looks at, not the nearer beside it (planted: %s)" % nearer)
	_ok(_id(InteractPick.choose([far_shelf, near_shelf], o, near_shelf["pos"])) == "near", "turned to the nearer: the nearer")
	var caller := _c("caller", Vector3(0.35, 0, -0.9), false, 3.0)
	caller["bias_deg"] = 120.0
	var hard := _id(InteractPick.choose([horse, caller], o, fwd))
	caller["waits"] = true
	_ok(_id(InteractPick.choose([horse, caller], o, fwd)) == "horse" and hard == "caller", "who has called his name waits while he looks at another thing (planted: %s)" % hard)
	_ok(_id(InteractPick.choose([_c("near", Vector3(-0.7, 0, -0.7), true), caller], o, Vector3(-0.05, 0, -1))) == "caller", "looking at nothing else, he hears the caller first")
	# Two stalls, two people in reach: the services and the talk choose by the same look.
	var near_stall := {"id": "near", "pos": Vector3(1.0, 0, 0)}
	var seen_stall := {"id": "seen", "pos": Vector3(0, 0, -2.0)}
	_ok(String(SettlementServices.nearest([near_stall, seen_stall], o, 3.0, fwd).get("id", "")) == "seen", "of two stalls the one he looks at")
	_ok(String(SettlementServices.nearest([near_stall, seen_stall], o, 3.0).get("id", "")) == "near", "planted, without his look: the nearer")
	var talk := Two.new()
	_ok(String(talk.nearest(o, fwd).get("key", "")) == "seen" and is_equal_approx(float(talk.nearest(o, fwd)["distance_m"]), 2.0), "of two people the one he looks at")
	_ok(String(talk.nearest(o, Vector3.ZERO).get("key", "")) == "near", "planted, without his look: the nearer one")
	talk.free()
	var vg := ValleyGear.new()
	vg.gear = Heaps.new()
	_ok(String(vg.heap_near(o, fwd).get("id", "")) == "seen", "of two heaps the one he looks at")
	_ok(String(vg.heap_near(o).get("id", "")) == "near", "planted, without his look: the nearer heap")
	vg.free()


class Two extends ResidentTalk:
	func _candidates() -> Array:
		return [{"key": "near", "pos": Vector3(1.0, 0, -0.5)}, {"key": "seen", "pos": Vector3(0, 0, -2.0)}]


class Heaps extends PlayerGear:
	func heaps() -> Array[Dictionary]:
		return [{"id": "near", "place": {"mm": [900, 0, 0]}, "items": []}, {"id": "seen", "place": {"mm": [0, 0, -1700]}, "items": []}]
