extends SceneTree
## Cloud SK, the character sheet as a player meets it (docs/cloud/sk/SHEET.md): New Journey by its buttons, K opens the
## Character page, and what it says is read off the drawn labels. Two of the three journeys are begun by the creator's own
## cards (sword and shield, staff); the third takes over a merchant or craftsman of the town through the menu's own calls.
## Seeded, said here: one outlaw is set down two paces from the hero, on open ground; every blow is his own.
##   SHL1  K: name, where he comes from, trade, "You are whole", best skills with levels, purse and numbers stand in the
##         labels, the health number is the body's, and nothing raw is among them (planted: the sheet not handed over)
##   SHL2  by keys: the arrows still reach the list on the left, the scroll key brings the last line of the numbers into view
##   SHL3  the outlaw's blows land; K again: the health words and number have changed and are the body's
##   SHL4  quick save, healed, quick load: the page says what the save held
##   SHL5  a staff-bearer and a taken-over person each read as themselves
## Run: godot --headless --path game --script res://tests/sk/test_sk_sheet_live.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const Rules := preload("res://tests/sk/test_sk_sheet.gd")

var checks := 0
var fails := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _page() -> CharacterScreen:
	for n: Node in root.find_children("CharacterScreen", "", true, false):
		if n is CharacterScreen and (n as CharacterScreen).is_visible_in_tree():
			return n
	return null


## K, and the lines that then stand on the right-hand side of the page, in order.
func _open() -> Array:
	await J.press(self, &"open_character")
	await J.frames(self, 20)
	return _lines()


func _lines() -> Array:
	var p := _page()
	var box := p.find_child("RightBox", true, false) if p != null else null
	return box.get_children().filter(func(n: Node) -> bool: return n is Label).map(func(n: Node) -> String: return (n as Label).text) if box != null else []


func _close() -> void:
	if _page() != null:
		await J.press(self, &"open_character")
		await J.frames(self, 10)


func _tell(tag: String, lines: Array) -> void:
	for l: String in lines:
		print("SHEET %s | %s" % [tag, l])


## The lines of the sheet alone: from its first title to the last number.
func _sheet_part(lines: Array) -> Array:
	var m := ValleyEconomyBinding.of(v).character_sheet()
	var n := 0
	for c: Dictionary in m.cards():
		n += 1 + (c["lines"] as Array).size()
	return lines.slice(0, n)


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_sheet", "blade")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("SHL1", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	await J.frames(self, 30)
	var said := await _open()
	var text := " | ".join(PackedStringArray(said))
	_tell("made", said)
	var body := v.player_actor.vitals
	var c := CreatorRules.creator_for(v.session, v.local_slot)
	var dirty := _sheet_part(said).filter(func(l: String) -> bool: return Rules.bad(l) != "")
	var page := _page()
	var good := page != null and text.contains("You grew up") and text.contains("sword and shield") and text.contains("You are whole.") and text.contains("Health: %d of %d" % [ceili(body.hp), roundi(body.max_hp)]) \
		and text.contains("Blades") and text.contains("(level ") and text.contains("in your purse") and text.contains("Time to answer after a parry: ") and text.contains("Armour your blows go through") \
		and page._title_lbl.text == String(c["name"]) and dirty.is_empty() and not text.contains("Riposte") and not text.contains("AP ")
	var fn := page.sheet_fn if page != null else Callable()
	var without: Array = []
	if page != null:
		page.sheet_fn = Callable()
		page.refresh()
		without = _lines()
		page.sheet_fn = fn
		page.refresh()
	_gate("SHL1", good and not " ".join(PackedStringArray(without)).contains("You are whole"), "K says who he is and how he is, in words", "%d lines, raw: %s; planted: %d lines without" % [said.size(), dirty, without.size()])
	if page == null:
		await _end(j)
		return

	var reached := false
	for _i in 30:
		var f := root.get_viewport().gui_get_focus_owner()
		if f != null and (String(f.name).begins_with("SkillBtn_") or String(f.name).begins_with("Skill_")):
			reached = true
			break
		await J.press(self, &"ui_down")
		await J.frames(self, 2)
	var part := _sheet_part(_lines())
	var last: Label = null
	for n: Node in page.find_child("RightBox", true, false).get_children():
		if n is Label and (n as Label).text == part[-1]:
			last = n
	var sc := page.find_child("RightScroll", true, false) as ScrollContainer
	var pressed := 0
	while pressed < 40 and last.get_global_rect().end.y > sc.get_global_rect().end.y + 1.0:
		await J.press(self, &"menu_scroll_down")
		pressed += 1
	_gate("SHL2", reached and last.get_global_rect().end.y <= sc.get_global_rect().end.y + 1.0 and last.get_global_rect().position.y >= sc.get_global_rect().position.y - 1.0,
		"the keys reach the list and the last number", "list %s, %d presses of the scroll key; last line '%s'" % [reached, pressed, last.text])
	await _close()

	var enc := v.combat_encounters
	var fwd := Vector3(sin(v.player_actor.face_yaw), 0.0, cos(v.player_actor.face_yaw))
	enc.spawn_battle_fighter({"id": "sheet_outlaw", "display_name": "Outlaw", "kind": "bandit", "faction": "x", "archetype": "arming_sword",
		"material_tier": "iron", "shield_kind": "", "hp": 400.0, "poise": 400.0, "armor_dr": 0.0, "attack_damage": 24.0, "attack_poise": 5.0,
		"windup_sec": 0.45, "active_sec": 0.15, "recover_sec": 0.5, "move_speed": 3.0, "pos": LJ.ground(v, v.player_actor.global_position + fwd * 2.0), "side": "b",
		"brain_id": "bandit_skirmisher", "with_trail": false})
	var man: Dictionary = enc._fighters[-1]
	man["aggro"] = true
	man["state"] = "chase"
	var end := Time.get_ticks_msec() + 60000
	while body.hp > body.max_hp * 0.65 and Time.get_ticks_msec() < end:
		await physics_frame
	enc.remove_battle_fighter("sheet_outlaw")
	await J.frames(self, 30)
	var hurt := await _open()
	var htext := " | ".join(PackedStringArray(hurt))
	_tell("hurt", hurt)
	var h := ValleyEconomyBinding.of(v).character_sheet().health_card()
	_gate("SHL3", body.hp < body.max_hp * 0.7 and not htext.contains("You are whole.") and htext.contains(String(h["lines"][0])) and htext.contains("Health: %d of %d" % [ceili(body.hp), roundi(body.max_hp)]) and h["state"] in ["hurt", "badly"],
		"after a real blow the page says he is hurt", "%.1f of %.1f: %s" % [body.hp, body.max_hp, h["lines"][0]])
	await _close()

	var kept := body.hp
	await J.press(self, &"quick_save")
	await J.frames(self, 20)
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	var healed := await _open()
	await _close()
	await J.press(self, &"quick_load")
	await J.frames(self, 40)
	var back := await _open()
	var btext := " | ".join(PackedStringArray(back))
	_gate("SHL4", " | ".join(PackedStringArray(healed)).contains("You are whole.") and btext.contains(String(h["lines"][0])) and btext.contains("Health: %d of" % ceili(kept)) and btext.contains(String(said[1])),
		"the save gives back what he was", "kept %.1f, now %.1f" % [kept, v.player_actor.vitals.hp])
	await _close()
	await LJ.finish(self, j)

	j = await J.begin(self, "sk_sheet_staff", "staff")
	v = j.get("v")
	var staff: Array = []
	if bool(j.get("ok", false)):
		v.enable_autosave = false
		await J.frames(self, 30)
		staff = await _open()
		_tell("staff", staff)
	var stext := " | ".join(PackedStringArray(staff))
	var sdirty := _sheet_part(staff).filter(func(l: String) -> bool: return Rules.bad(l) != "") if not staff.is_empty() else ["none"]
	await _close()
	await LJ.finish(self, j)

	j = await _take_over("sk_sheet_taken")
	v = j.get("v")
	var taken: Array = []
	var nm := ""
	if v != null:
		v.enable_autosave = false
		await J.frames(self, 30)
		nm = String((v.session.journey["background"] as Dictionary)["character_name"])
		taken = await _open()
		_tell("taken", taken)
	var ttext := " | ".join(PackedStringArray(taken))
	var tdirty := _sheet_part(taken).filter(func(l: String) -> bool: return Rules.bad(l) != "") if not taken.is_empty() else ["none"]
	_gate("SHL5", stext.contains("fire and water with a staff") and stext.contains("Elements") and stext.contains("Will: ") and sdirty.is_empty()
		and nm != "" and ttext.contains("You took over the life of " + nm) and not ttext.contains("You grew up") and tdirty.is_empty(),
		"a staff-bearer and a taken-over person read as themselves", "raw: %s %s; %s, a %s" % [sdirty, tdirty, nm, j.get("role", "")])
	await _close()
	await _end(j)


## A journey that takes over a merchant, else a craftsman, else whoever stands highest in the town (the menu's own calls).
func _take_over(tag: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("life_tmp_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, tag)
	await J.frames(self, 4)
	var menu := launcher.menu_node
	menu.ensure_initialized()
	menu.set_world_seed(11)
	menu.select_experience("sandbox")
	menu.prepare_spawn_picker()
	var all: Array = menu.spawn_picker.takeover_candidates(menu.watch_mode.ch, int(menu.spawn_picker.get_slot_state(0).get("settlement_id", 0)), 0)
	var pick: Dictionary = all[0]
	for role: String in ["artisan", "merchant"]:
		for n: Dictionary in all:
			if String(n.get("role", "")) == role:
				pick = n
	menu.choose_takeover(int(pick["id"]))
	menu.launch_new_world()
	for _i in 60:
		await physics_frame
	return {"ok": true, "launcher": launcher, "v": launcher.active_world as LivingValley, "tmp": tmp, "role": String(pick.get("role", ""))}


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_sheet_live: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 5 else 0)
