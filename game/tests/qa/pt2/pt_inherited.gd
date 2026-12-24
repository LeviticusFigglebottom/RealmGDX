extends "res://tests/qa/pt2/pt_lostfriend.gd"
## QA, SP's A42, second part: can he go in? Alden made loyal as in pt_lostfriend.gd; the killing blow is aimed by the test, in town
## (HARNESS). Then the door by held W while Alden lives, with the will unread, and as its owner: how far past the threshold he comes,
## and what is over his head there. The journal's own lines about it; what the townsfolk within reach say; the bed at night.

func through_the_door(label: String) -> void:
	var hs := _homes().house(SITE)
	var door := hs["door"] as Vector3
	var out := hs["out"] as Vector3
	await pt.go(door + out * 2.5, 0.5)
	await pt.walk_keys(door - out * 2.5, 0.3, 6.0)
	var q := v.player_actor.global_position
	var rq := PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.9, 0), q + Vector3(0, 12, 0))
	rq.exclude = [v.player_actor.get_rid()]
	var roof := v.get_world_3d().direct_space_state.intersect_ray(rq)
	say("W at the door (%s)" % label, "%.1f m %s the threshold, %.1f m from the house's middle; over his head: %s; HUD '%s'; in the way: %s" % [absf((q - door).dot(out)), "past" if (q - door).dot(out) < 0.0 else "short of",
		Vector2(q.x - hs["centre"].x, q.z - hs["centre"].z).length(), "a roof %.1f m up" % ((roof["position"] as Vector3).y - q.y) if not roof.is_empty() else "the open sky", pt.hud_prompt(), pt._what_blocks(door - out * 2.5).left(260)])
	await pt.go(door + out * 2.5, 0.5)


func _run() -> void:
	pt = PT.new(self, "inherited")
	if not await pt.boot_clicks("sandbox", int(arg("seed", "11"))):
		quit(1)
		return
	v = pt.v
	v.enable_autosave = false
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	await _frames(40)
	await through_the_door("Alden lives there")
	for day in 4:
		await _town("give")
		if day == 0:
			await _town("join")
		if _approval() >= CompanionParty.LOYAL_THRESHOLD:
			break
		await _town("sleep")
	var n := (v.session.surfaces.player_state(v.local_slot).get("journal", []) as Array).size()
	say("loyal", _approval())
	say("HARNESS: the killing blow aimed by the test, in town", await _kill_alden())
	await pt.idle(3.0)
	var j: Array = v.session.surfaces.player_state(v.local_slot).get("journal", [])
	say("journal lines that name him", str(j.filter(func(e: Dictionary) -> bool: return str(e).contains("Alden")).map(func(e: Dictionary) -> String: return "%s: %s" % [e.get("title", ""), e.get("body", "")])))
	await pt.key("J")
	await pt.idle(0.6)
	for b: Button in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.begins_with("Rumours"):
			b.pressed.emit()
			break
	await pt.idle(0.6)
	var words: Array = []
	for c: Node in root.find_children("*", "", true, false):
		if c is CanvasItem and (c as CanvasItem).is_visible_in_tree() and (c is Label or c is RichTextLabel or c is Button):
			words.append(String(c.get("text")))
	say("the journal's notices on screen", str(words.filter(func(t: String) -> bool: return t.contains("Alden") or t.contains("house"))).left(900))
	await pt.close_all()
	await through_the_door("the will unread")
	await at_door("the will")
	await pt.press_card("home_claim")
	await pt.idle(0.5)
	await pt.close_all()
	await through_the_door("his own")
	await at_door("his own, by day")
	await pt.close_all()
	for _k in 16:
		if ValleyOrientation.may_sleep(v):
			break
		await pt.key("N")
		await pt.idle(0.3)
		var rq := ValleyRest.of(v)
		if rq.card_open():
			rq._card.choice_selected.emit("wait_dusk" if rq.choice_ids().has("wait_dusk") else "wait_hour")
		await pt.idle(0.5)
		await pt.close_all()
	await at_door("his own, by night")
	say("he goes to bed there", await pt.press_card("home_rest"))
	await pt.idle(2.0)
	say("after the night", "%s hp %.0f; told %s" % [pt.place(), v.player_actor.hp, _door_life().last_text])
	print("[A42] errors %d %s" % [pt.trap.count, str(pt.trap.lines)])
	quit(0)
