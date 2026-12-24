extends "res://tests/qa/qa_play_common.gd"
## Cloud W: what test_w_table_live and test_w_mend_live share: QA's own driver with a New Journey whose background or needs
## the player picks, the use of a town station's card, and the pack's page read and clicked. Not a test: preload it.


## New Journey by the wizard: `needs` picked in its rules ("" as offered), the first background whose card lists `thing`
## ("" the first there is).
func boot_life(needs: String, thing := "", seed_val := 11) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("w_table_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = FD.make_launcher(tree, tmp, tag)
	await frames(4)
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(seed_val)
	if needs != "" and not bool(menu.schema_config.set_knob("player.needs", needs).get("ok", false)):
		return {"ok": false, "error": "needs not offered"}
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return {"ok": false, "error": str(booted)}
	var picked := ""
	for s: Dictionary in menu.spawn_picker.inspect_settlements(menu.watch_mode.ch):
		for bg: Dictionary in menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, int(s["id"]), 0).get("backgrounds", []):
			if picked == "" and (thing == "" or ", ".join(PackedStringArray(bg.get("starting_gear", []))).containsn(thing)):
				picked = String(bg["id"])
		if picked != "":
			break
	if picked == "":
		return {"ok": false, "error": "no life with " + thing}
	menu.spawn_picker.select_background(0, picked)
	var cfg := menu.launch_new_world()
	await frames(8)
	for _i in 30:
		await tree.physics_frame
	v = launcher.active_world as LivingValley
	if v == null or v.session == null:
		return {"ok": false, "error": String(cfg.get("error", "no valley"))}
	v.enable_autosave = false
	start_tick = tick()
	return {"ok": true, "background": picked, "purse": purse()}


func close_journey() -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.return_to_menu()
		await frames(3)
		tree.root.remove_child(launcher)
		launcher.free()
		launcher = null
		v = null
		await frames(2)


func ledger() -> ItemLedger:
	return v.session.m9_world.item_ledger


## Walks up to a craft station and presses the interact key: true when its card is open.
func station(id: String) -> bool:
	await close_all()
	var at: Variant = ValleyCraftStations.anchor_of(v, id)
	if not at is Vector3:
		return false
	for off: Vector3 in [Vector3(0, 0, 1.2), Vector3(-1.2, 0, 0), Vector3(1.2, 0, 0), Vector3(0, 0, -1.2)]:
		await run_to((at as Vector3) + off)
		LJ.face(v, at)
		await frames(3)
		if String(v.interact_target().get("id", "")).ends_with("craft:" + id):
			break
	await press(&"interact")
	await frames(4)
	return card_open() and ValleyCraftStations.of(v).open_station == id


func row(id: String) -> Dictionary:
	for ch: Dictionary in read_card().get("choices", []):
		if String(ch.id) == id or (id.ends_with(":") and String(ch.id).begins_with(id)):
			return ch
	return {}


## Clicks the card's row of exactly this id ("eat:" = the first that begins so).
func choose(id: String) -> bool:
	var r := row(id)
	if r.is_empty() or not _press_on(card(), String(r.id)):
		return false
	keys_pressed += 1
	await frames(4)
	return true


## The pack's page opened by its key and a thing on it clicked. The page, or null.
func look_at_thing(iid: int) -> InventoryScreen:
	await close_all()
	await press(&"open_inventory")
	await frames(6)
	for n: Node in tree.root.find_children("*", "Control", true, false):
		if n is InventoryScreen and (n as InventoryScreen).is_visible_in_tree():
			var page := n as InventoryScreen
			var k: ItemSocket = page._sockets.get("pack:%d" % iid)
			if k == null:
				return null
			k.pressed.emit()
			await frames(2)
			return page
	return null


func tag_text(page: InventoryScreen) -> String:
	var out: Array = []
	visible_text(page._card_box, out)
	return " / ".join(PackedStringArray(out))


## The words now on the HUD: the notice, and the condition line under the bars.
func toast() -> String:
	return v.hud._status_toast_lbl.text


func condition() -> String:
	v._refresh_hud_if_dirty()
	return v.hud._condition_lbl.text
