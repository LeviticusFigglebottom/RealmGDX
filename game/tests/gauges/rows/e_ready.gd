extends "res://tests/gauges/rows/e_base.gd"
## Rows P03, A101: each ready-made character by the buttons of New Journey (Who you are, the card, the pages, Begin), and what he stands in
## the valley with: name, purse, kit, skills and weapon beside what the summary page said. A Button press is a click.
##   Y0 CONTROL: the summary of one is not what another stands with (a check that passes for any pair would be worthless).


func press_named(n: String) -> bool:
	for b: Node in root.find_children(n, "Button", true, false):
		if (b as Button).is_visible_in_tree() and not (b as Button).disabled:
			(b as Button).pressed.emit()
			await frames_(8)
			return true
	return false


func frames_(n: int) -> void:
	for _i in n:
		await process_frame


func words(n: Node) -> String:
	var out: Array = []
	for c: Node in n.find_children("*", "Control", true, false):
		if (c as Control).is_visible_in_tree() and (c is Label or c is Button) and String(c.get("text")).strip_edges() != "":
			out.append(String(c.get("text")).strip_edges())
	return " | ".join(out)


func _go() -> void:
	ModalCard.force = true
	FD.rooms = RoomsSwitch.NEW_JOURNEYS
	var tmp := OS.get_user_data_dir().path_join("e_ready")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "e_ready")
	FlagonDoor.one_verb = true
	await frames_(6)
	var names: Array = []
	var stood: Array = []
	for pid: String in ["sellsword", "hunter", "witch", "smuggler", "scholar", "drover"]:
		var menu := la.menu_node
		if not await press_named("NewGameButton"):
			print("E no New Journey button")
			break
		await press_named("WizardNextButton")
		await press_named("WizardNextButton")
		if menu.current_screen != "creator":
			await press_named("WizardNextButton")
		var took := await press_named("Pregen_" + pid)
		var cc := menu.find_child("CharacterCreatorView", true, false) as CharacterCreator
		var c := cc.result()
		var der := CreatorRules.resolve(c)
		var page_words := words(cc)
		print("E %s: card pressed %s, page '%s', the summary says: %s" % [pid, took, cc.page, page_words.left(1500)])
		print("E %s derived: %s" % [pid, JSON.stringify(der).left(900)])
		cc.begin_requested.emit(c)
		await frames_(60)
		var v := la.active_world as LivingValley
		if v == null:
			row("Y_" + pid, false, "the valley opens", String((menu.find_child("WizardStatusLabel", true, false) as Label).text))
			continue
		var led: ItemLedger = v.session.m9_world.item_ledger
		var its: Array = led.list_items(v.local_slot).map(func(it: ItemModel) -> String: return it.display_name)
		var sk: Dictionary = v.session.progression.weapon_skills.get_all_skills(v.local_slot) if v.session.progression != null else {}
		var a := v.player_actor
		var hand := String(a.weapon.get_meta(&"archetype", a.weapon.name)) if a.weapon != null and is_instance_valid(a.weapon) else "nothing"
		var purse := int(v.session.surfaces.coin_of(v.local_slot))
		print("E %s STANDS: name '%s', purse %d, things %s, in hand %s / family %s, skills %s" % [pid, String((v.session.journey.get("background", {}) as Dictionary).get("character_name", "")), purse, str(its), hand, a.family, str(sk).left(700)])
		names.append(String(c.get("name", "")))
		stood.append(str(its) + str(purse) + a.family)
		var kit: Array = der.get("kit", [])
		var miss: Array = kit.filter(func(k: Variant) -> bool: return not its.any(func(n: String) -> bool: return n == String(CreatorRules.kit_item(String(k)).get("name", "?"))))
		row("Y_" + pid, took and miss.is_empty() and String((v.session.journey.get("background", {}) as Dictionary).get("character_name", "")) == String(c.get("name", "")), "stands in the valley with the name and the kit of the card", "missing %s; coin said %s" % [str(miss), str(der.get("coin_cp"))])
		v = null
		la.return_to_menu()
		await frames_(30)
	row("Y0", stood.size() >= 2 and stood[0] != stood[1], "CONTROL: two of them do not stand there alike", str(stood.size()))
	print("E DONE %d passed, %d failed, script errors %d %s" % [passed, failed, trap.count, str(trap.lines).left(1500)])
	quit(1 if failed > 0 else 0)
