extends "res://tests/life/test_life_inheritance.gd"
## LOOK_1 no. 4: the first thing the pack said was "Too heavy to swim well" about the kit the game had just given, on dry land.
##   SW0 New Journey as it begins: the kit is over the limit (else this proves nothing), the pack opened by its key says no word of swimming
##   SW0b nor does plate on his back, there
##   SW1 at the water's edge it is said of what he wears
##   SW2 planted fault: without the world's answer the old words stand on the green


## The key as the player's keyboard sends it: the pages' host reads it, not the valley.
func _key_i() -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_I
		ev.physical_keycode = KEY_I
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(6)


func _pack_warns() -> bool:
	await _key_i()
	await _frames(20)
	var hit := root.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.contains("in deep water it will pull you under"))
	var scr := root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is InventoryScreen and (n as InventoryScreen).is_visible_in_tree())
	_kg = (scr[0] as InventoryScreen).get_encumbrance_kg() if not scr.is_empty() else 0.0
	await _key_i()
	await _frames(10)
	return hit

var _kg := 0.0


func _run() -> void:
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "pack_swim_words")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("SW0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j, base)
		return
	await _frames(40)
	var said := await _pack_warns()
	_gate("SW0", _kg > InventoryScreen.SWIM_WEIGHT_THRESHOLD_KG and not said, "on the green the given kit says nothing of swimming", "%.1f kg" % _kg)
	# STAGED: one thing he wears weighs as much as plate (only what is worn drags him down, never what the pack holds).
	var led: ItemLedger = v.session.m9_world.item_ledger
	for id_v: Variant in (led.slot_state(v.local_slot)["equipment"] as Dictionary).values():
		var it := led.get_item(v.local_slot, int(id_v)) if int(id_v) != 0 else null
		if it != null:
			it.weight_kg = 18.0
			break
	_gate("SW0b", not await _pack_warns(), "nor of plate on his back, on the green")
	var fn := InventoryScreen.water_near_fn
	InventoryScreen.water_near_fn = Callable()
	var old := await _pack_warns()
	InventoryScreen.water_near_fn = fn
	_gate("SW2", fn.is_valid() and old, "planted fault caught: without the world's answer it is said on the green")
	LJ.stand(v, ValleyWater.of(v).post_pos)
	await _frames(20)
	_gate("SW1", await _pack_warns(), "by the boatwright's jetty it is said")
	await _end(j, base)
