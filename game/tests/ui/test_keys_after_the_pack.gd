extends "res://tests/ui/test_keys_come_back.gd"
## Playtest 3, A9, the cause: whoever put something on, or took it off, in the pack at the inn could not walk or talk any more; the
## mouse and the menus went on. The pack sent its command under the slot's next number, the hero's own source went on counting for
## itself, and the bus refused every command he sent from then on. Real keys and clicks.
##   KP1  after a thing from the pack is put on or taken in hand, he walks and the bus has refused him nothing
##   KP2  after it is taken off again
##   KP3  E, too: the word he says to somebody of the house is taken
##   godot --headless --path game --script res://tests/ui/test_keys_after_the_pack.gd


func _tag_button(r: Rect2) -> String:
	var at := r.get_center()
	await _click(at)
	var inv: InventoryScreen = _hud().screens_host.inventory_screen
	var act := inv.find_child("EquipActionButton", true, false) as Button
	if act == null or act.disabled:
		return ""
	var iid := int(inv.get(&"_selected_item_id"))
	if GearCatalog.slots_for(inv.get_selected_item()).is_empty():
		return ""
	var before := inv.gear.slot_of(iid)
	act.pressed.emit()
	await _frames(4)
	return "%s (%s)" % [act.text if is_instance_valid(act) else "", iid] if inv.gear.slot_of(iid) != before else ""


func _alone() -> void:
	var inv: InventoryScreen
	print("  at the start he has: %s" % str((w.item_ledger.slot_state(0) as Dictionary).get("equipment")))
	for k in 2:
		await _key(KEY_I)
		await _frames(6)
		inv = _hud().screens_host.inventory_screen
		var did := ""
		var box := inv.get(&"_bag_list") as Node
		for i in box.get_child_count():                  # (each click fills the pack anew: ask for the child each time)
			var n: Control = box.get_child(i) as Control if i < box.get_child_count() else null
			if did == "" and n is BaseButton and not n.is_queued_for_deletion():
				did = await _tag_button(n.get_global_rect())
		_ok("KP%d" % (k + 1), did != "", "something in the pack is put on or changed", did)
		await _check("KP%d" % (k + 1), "after \"%s\" from the pack" % did)
		_ok("KP%d" % (k + 1), _refusals() == "", "the bus refuses him nothing", _refusals())
		_row += 1
	await _shut()
	for k5 in 3:
		w.spell = (k5 + 1) % 3
		await _key([KEY_5, KEY_6, KEY_7][k5])
		_ok("KP4", int(w.spell) == k5, "key %d readies the spell that stands there" % (k5 + 5), str(w.spell))
	var who := 0
	for id: int in w.bubble.npcs.keys():
		if (w.bubble.npcs[id] as Node).call(&"is_present"):
			who = id
			break
	var why := String(w.send(&"dialogue_choice", {"npc": who, "choice": "open"}))
	await _ticks(3)
	_ok("KP3", why == "" and w.panel.visible, "and somebody of the house answers him", why)
