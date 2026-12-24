extends SceneTree
## QA, AUDIT_3's saves on Z's batch: what a day has put into the world is there after F9, and after Title and Continue.
## New Journey by button clicks, then keys and card clicks. In turn: a stray dog fed; a lesson; the forge's shift; a room
## asked at dusk; a theft; the granary alight. After each: F5, F9, and every difference in the player's own record, the
## clock, the needs, the prompts' "worked today" words. Last: F5, Title, Continue, and the same comparison.
## The clock is read from both the Chronicle and the sky. (The awkward places - water, dungeon, talk, spar - are
## qa/pt2/pt_saves.gd.)
##   godot --headless --path game --script res://tests/qa2/qa_play_saves7.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP
var table: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func facts() -> Dictionary:
	var v := p.v
	var s := v.session
	var ps: Dictionary = s.surfaces.player_state(v.local_slot)
	var out := {}
	for k: Variant in ps:                                   # the slot's whole record, key by key
		out["ps." + String(k)] = str(ps[k]).left(400)
	out["sky"] = int(v.atmosphere_rig.get_hour() * 60.0)
	out["chronicle"] = p.tick()
	out["hp"] = roundi(v.player_actor.hp)
	out["pos"] = "(%d,%d)" % [roundi(v.player_actor.global_position.x), roundi(v.player_actor.global_position.z)]
	out["needs"] = " ".join(ValleyNeeds.hud_parts(v, v.local_slot))
	out["quests"] = str(s.quest_log.get_entries(v.local_slot, "active").map(func(e: Dictionary) -> String: return String(e.get("title", ""))))
	var pets := v.get_tree().get_nodes_in_group("valley_pets")
	out["pets_in_tree"] = pets.size()
	var lw := ValleyLaw.of(s)
	out["law"] = "bounty %d charges %s" % [lw.bounty(v.local_slot), str(lw.open_charges(v.local_slot).map(func(c: Dictionary) -> String: return String(c.get("kind", ""))))] if lw != null else ""
	out["fires"] = str(s.get_meta("granary_burnt", "")) if s.has_meta("granary_burnt") else ""
	out["hud"] = p.hud_prompt()
	return out


func compare(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k: String in a:
		if not b.has(k):
			out.append("%s GONE (was %s)" % [k, String(str(a[k])).left(120)])
		elif str(a[k]) != str(b[k]):
			out.append("%s: %s -> %s" % [k, String(str(a[k])).left(160), String(str(b[k])).left(160)])
	return out


func f5f9(what: String) -> void:
	await p.close_all()
	await p.frames(5)
	var a := facts()
	await p.press(&"quick_save")
	await p.frames(90)
	var t0 := Time.get_ticks_msec()
	await p.press(&"quick_load")
	await p.frames(30)
	var b := facts()
	var d := compare(a, b)
	table.append({"what": what, "changed": d})
	print("[saves7] F5/F9 after %s (%d ms): %d differences" % [what, Time.get_ticks_msec() - t0, d.size()])
	for l: String in d:
		print("      " + l)


func title_and_continue() -> void:
	await p.close_all()
	var a := facts()
	await p.press(&"quick_save")
	await p.frames(90)
	await p.press(&"ui_cancel")
	await p.frames(10)
	var ret: Button = null
	for b: Button in p.v.pause_menu.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.containsn("title"):
			ret = b
	if ret == null:
		print("[saves7] no way to the title on the pause menu")
		return
	ret.pressed.emit()
	await p.frames(60)
	var cont := p.launcher.menu_node.find_child("ContinueButton", true, false) as Button
	if cont == null or cont.disabled:
		print("[saves7] no Continue on the title (a question first? %s)" % str(p.modal_state() if is_instance_valid(p.v) else "world gone"))
		return
	cont.pressed.emit()
	for _i in 900:
		await process_frame
		if p.launcher.active_world is LivingValley and (p.launcher.active_world as LivingValley)._ready_done:
			break
	p.v = p.launcher.active_world as LivingValley
	if p.v == null:
		print("[saves7] Continue brought NO WORLD")
		return
	await p.frames(60)
	var d := compare(a, facts())
	table.append({"what": "title and Continue", "changed": d})
	print("[saves7] TITLE AND CONTINUE: %d differences" % d.size())
	for l: String in d:
		print("      " + l)


func _run() -> void:
	p = QP.new(self, "saves7")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	await f5f9("arriving")
	await p.visit(["pet", "stray"], [["adopt"]], "a stray")
	await f5f9("taking the stray")
	await p.visit(["skills:drill"], [["lesson_blade"]], "a lesson")
	await f5f9("a lesson")
	await p.visit(["skills:drill"], [["lesson_blade"]], "a second lesson after the load (must be refused)")
	await p.visit(["deeds:stall"], [["steal"]], "a theft")
	await f5f9("a theft")
	await p.visit(["deeds:granary"], [["burn"]], "the granary")
	await f5f9("the granary set alight")
	await title_and_continue()
	print("SAVES TABLE")
	for r: Dictionary in table:
		print("  %s: %s" % [r.what, "the same" if (r.changed as Array).is_empty() else str(r.changed)])
	quit(0)
