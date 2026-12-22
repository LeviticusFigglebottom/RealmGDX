extends "res://tools/visual_audit/capture_contact_sheet.gd"
## Items lane frames from the live valley, one windowed run: the quick bar on the HUD, the inventory page, a body, a rack
## and a chest open, things on the ground, and the same body in what different people own, third and first person.
##   godot --path game --script res://tools/visual_audit/items_frames.gd -- out=<dir> [parts=hud,page,wide,people,fists,exchange,ground,caster]

const PEOPLE := ["blade", "bow", "staff", "hybrid", "beggar", "farmer", "guard", "soldier", "ruler", "wayfarer"]
var _parts := "hud,page,wide,people,fists,exchange,ground,caster"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("parts="):
			_parts = a.substr(6)
	super()


func _part(p: String) -> bool:
	return p in _parts.split(",", false)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	_note("gpu: %s | %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	await _set_res(Vector2i(1920, 1080))
	var c := CreatorRules.pregen_creator("sellsword")
	HeroLook.set_creator_for_slot(0, c)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.set("session_config", {"creator": c, "preset": "old_empire", "seed": 1})
	root.add_child(_lv)
	await _seconds(6.0)
	(_pc() as Object).set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	await _set_hour(11)
	await _place(4.0, -8.0, Vector2(-6.0, -20.0))
	var orient: Variant = _lv.get("hud_orchestrator").get("onboarding_overlay")
	if orient is CanvasItem:
		(orient as CanvasItem).visible = false
	if _part("hud"):
		await _save("hud_blade")
		_vg().press(2)
		await _seconds(0.8)
		await _save("hud_dagger")
		_vg().press(1)
		await _seconds(0.4)
	if _part("page"):
		await _page_shots("page")
	if _part("exchange"):
		await _exchange_shots()
	if _part("ground"):
		var g := _vg().gear
		for it: ItemModel in g.ledger.list_items(0):
			if it.base_id in ["wpn.blade.arming", "shd.heater", "kit.bread"]:
				_vg().drop(it.item_id)
		await _seconds(0.6)
		await _orbit_cam(0.35, 2.6, 1.6, 0.2)
		await _save("ground_heap")
		for h: Dictionary in g.heaps():
			_vg().take_heap(String(h["id"]))
	if _part("people"):
		for who: String in PEOPLE:
			await _become(who)
			await _orbit_cam(-0.55, 2.7)
			await _save("body_%s_front" % who)
			if who in ["blade", "beggar", "soldier", "ruler"]:
				await _orbit_cam(PI - 0.4, 2.9)
				await _save("body_%s_back" % who)
			if who in ["blade", "farmer", "soldier"]:
				await _fp("fp_%s" % who)
	if _part("caster"):
		await _become("staff")
		for sp: String in ValleyGear.SPELLS:
			_vg().gear.quick_spell(sp)
		await _page_shots("page_staff")
	if _part("fists"):
		await _become("beggar")
		await _fp("fists_fp")
		(_actor().get("fsm") as Object).call("set_block", true)
		await _seconds(0.5)
		await _orbit_cam(-0.5, 2.6)
		await _save("fists_guard")
		(_actor().get("fsm") as Object).call("set_block", false)
		await _seconds(0.3)
		for dir: StringName in [&"right", &"left", &"overhead"]:
			await _orbit_cam(-0.9, 2.4)
			(_actor().get("fsm") as Object).call("begin_attack", dir, false)
			await _seconds(0.22)
			await _save("fists_%s" % dir)
			await _seconds(0.8)
	if _part("wide"):
		await _become("soldier")
		await _set_res(Vector2i(2560, 1080))
		await _seconds(0.5)
		await _save("hud_wide")
		await _page_shots("page_wide")
	_finish()


func _vg() -> ValleyGear:
	return _lv.get("valley_gear") as ValleyGear


## The same body steps into another life: what they own is all this slot has.
func _become(who: String) -> void:
	var led := _vg().ledger()
	for it: ItemModel in led.list_items(0):
		led.remove_item(0, it.item_id)
	var plan: Array
	if who in ["blade", "bow", "staff", "hybrid"]:
		var c := CreatorRules.default_creator()
		c["discipline"] = who
		plan = StartGear.plan_creator(CreatorRules.finalize(c))
	elif who == "wayfarer":
		plan = StartGear.plan_wayfarer()
	else:
		plan = StartGear.plan_takeover(who, 1, 4242, "temperate_meadow")
	StartGear.grant_into(led, 0, plan, GearMaker.context(_lv.get("session"), 4242, "middling"))
	await _place(4.0, -8.0, Vector2(-6.0, -20.0))
	await _seconds(1.2)


func _fp(name: String) -> void:
	var pc: Variant = _pc()
	pc.set("camera_override", false)
	pc.call("set_view", &"fp")
	pc.set("cam_pitch", -0.12)
	await _seconds(0.9)
	await _save(name)
	pc.call("set_view", &"tp")
	await _seconds(0.3)


func _page_shots(name: String) -> void:
	var orch: Object = _lv.get("hud_orchestrator")
	var host: Object = orch.get("screens_host")
	host.call("toggle_screen", &"inventory")
	await _seconds(1.6)
	await _save(name)
	var inv: InventoryScreen = host.get("inventory_screen")
	var g := _vg().gear
	for it: ItemModel in g.ledger.list_items(0):
		if g.slot_of(it.item_id) == "" and GearCatalog.kind(it) == &"weapon":
			inv.select_item(it.item_id)
			break
	await _seconds(0.4)
	await _save(name + "_compare")
	host.call("toggle_screen", &"inventory")
	await _seconds(0.4)


func _exchange_shots() -> void:
	var s: ValleySession = _lv.get("session")
	s.surfaces.credit_coin(0, 600)
	s.purse.reconcile(0)
	var vg := _vg()
	vg.search_body({"id": "shot", "source_id": "bandit_skirmisher", "archetype": "battle_axe", "material_tier": "iron", "shield_kind": "buckler", "foe_no": 31, "name": "Crag Skirmisher"})
	await _seconds(0.7)
	(vg._exchange._first() as Control).grab_focus()
	await _seconds(0.3)
	await _save("exchange_body")
	vg._exchange.close()
	await _seconds(0.3)
	var w := vg.open_shop("smith")
	await _seconds(0.7)
	w._choose(w.their_things()[1], false)
	await _seconds(0.3)
	await _save("exchange_smith")
	w.close()
	await _seconds(0.3)
	vg.open_shop("market")
	await _seconds(0.7)
	await _save("exchange_market")
	vg._exchange.close()
	await _seconds(0.3)
	vg._stand_chest()
	var cp := vg._chest_pos
	if cp.is_finite():
		await _place(cp.x + 0.2, cp.z + 1.5, Vector2(cp.x, cp.z))
		await _orbit_cam(0.9, 3.2, 1.6, 0.5)
		await _save("guest_chest")
	await _place(4.0, -8.0, Vector2(-6.0, -20.0))
