extends "res://tests/qa/pt9/pv_saddle.gd"
## QA AUDIT_8 section 10: the crossbow taken up after the longbow points 56 degrees off the aim; taken up first it is dead on it.
## By the player's own keys: sword, longbow and crossbow on the quick bar (1, 2, 3; HARNESS puts them there), one after another in
## the order given (order=longbow,crossbow,...), each held at the aim. The angle is that of the thing as drawn (pr_arms.off_aim); the bolt's way is asked too.
##   godot --headless --fixed-fps 60 --path game --script res://tests/qa/pt9/pv_after_bow.gd -- pics=0 only=arming+shd.heater
const KEY_OF := {"sword": KEY_1, "longbow": KEY_2, "crossbow": KEY_3}


func one(_id: String) -> void:
	var g := p.v.valley_gear.gear
	var ids := {}
	for k: Array in [["sword", "wpn.blade.arming", 1], ["longbow", "wpn.ranged.longbow", 2], ["crossbow", "wpn.ranged.crossbow", 3]]:
		var it := GearMaker.make(g.ledger.data, k[1], GearMaker.context(p.v.session, 0, "middling", 700 + int(k[2])), {"tier": "steel"})
		ids[k[0]] = int(g.ledger.add_item(0, it).get("item_id", 0))
		g.set_quick(k[2], {"kind": "item", "item_id": ids[k[0]]})
	await p.teleport(Vector3(-1, 0, 32))
	var before := "nothing"
	var order := PackedStringArray(["crossbow", "sword", "crossbow", "longbow", "crossbow", "longbow", "sword", "crossbow"])
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("order="):
			order = s.trim_prefix("order=").split(",")
	for w: String in order:
		p.raw_key(KEY_OF[w], true)
		await sim(0.1)
		p.raw_key(KEY_OF[w], false)
		await sim(2.0)
		var held := g.in_hand()
		if w != "sword":
			await sim(0.5)
			p.v.player_ctrl.cam_pitch = 0.0
			p.mouse(MOUSE_BUTTON_LEFT, true)
			await sim(1.6)
			state("%s after %s (in hand: %s)" % [w, before, str(held.display_name) if held != null else "nothing"])
			p.mouse(MOUSE_BUTTON_LEFT, false)
			await sim(5.0)
		before = w
