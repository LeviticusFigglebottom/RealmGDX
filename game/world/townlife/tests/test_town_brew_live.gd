extends SceneTree
## Cloud CT part `brew` (TownBrew), live from New Journey: renting an alchemist's bench brews through the town's real
## station crafting (StationCraft, simple mode) with the player's slot.
##   BOOT    Title -> New Journey boots the walked valley; the townlife provider has the brew part registered
##   BUY     with no herbs, the act buys the bench keeper's lot first (station_buy), out of the purse
##   BREW    station_craft makes a real item in the slot's ItemLedger; the act's effects charge the rent once
##   APPLY   TownLife applies the effects: the purse drops by exactly the rent, friendship rises
##   SHORT   with no herbs and no coin for them, the act refuses and charges nothing
## Exit code = failures.
##   godot --headless --path game --script res://world/townlife/tests/test_town_brew_live.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

var _passed := 0
var _failed := 0
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s %s" % [gate, label, detail])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s %s" % [gate, label, detail])


func _frames(n: int = 2) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _make_launcher() -> RealmLauncher:
	var saves := _tmp_root.path_join("saves")
	var prefs := _tmp_root.path_join("prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	root.add_child(launcher)
	return launcher


func _journey(launcher: RealmLauncher) -> LivingValley:
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	if not bool(menu.start_watch_world(5).get("ok", false)):
		return null
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	if roster.is_empty():
		return null
	var sid := int((roster[0] as Dictionary)["id"])
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	var bg_id := ""
	for bg: Dictionary in (gen.get("backgrounds", []) as Array):
		if String(bg.get("archetype", "")) == "history_forged":
			bg_id = String(bg["id"])
			break
	if bg_id == "":
		return null
	menu.spawn_picker.select_background(0, bg_id)
	var cfg := menu.launch_new_world()
	await _frames(4)
	if not bool(cfg.get("ok", false)):
		return null
	return launcher.active_world as LivingValley


func _set_purse(lv: LivingValley, cp: int) -> void:
	var s := lv.session
	s.surfaces.credit_coin(lv.local_slot, cp - s.surfaces.coin_of(lv.local_slot))
	s.purse.reconcile(lv.local_slot)
	if s.deeds != null:
		s.deeds.reconcile_purse(lv.local_slot)


func _herbs(lv: LivingValley) -> int:
	var sg: Variant = StationCraft._gather(lv.session, lv.local_slot)
	return (sg as SgSession).get_slot_item_qty(lv.local_slot, "herbs") if sg != null else -1


func _run() -> void:
	_tmp_root = OS.get_user_data_dir().path_join("town_brew_live_tmp")
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var launcher := _make_launcher()
	await _frames(3)
	var lv: LivingValley = await _journey(launcher)
	_ok("BOOT", "New Journey boots the walked valley", lv != null and lv.session != null)
	if lv == null:
		quit(1)
		return
	await _frames(4)
	lv.enable_autosave = false
	var vl := ValleyLife.of(lv)
	var tl: TownLife = vl.provider("townlife") as TownLife if vl != null else null
	_ok("BOOT", "the townlife provider has the brew part", tl != null and tl.handlers.has("brew"))
	if tl == null:
		quit(1)
		return
	var biz := {"bid": "brewtest:alchemist", "kind": "alchemist", "sid": "brewtest", "index": 0, "name": "Bench", "keeper": "K",
		"wealth": 2, "culture": "", "family": "", "pos": Vector3.ZERO}
	var act: Dictionary = TownModel.act_by_id(biz, "rent_bench")["act"]
	var rent := int(act.get("cost", 0))
	var slot := lv.local_slot
	var led := lv.session.m9_world.item_ledger
	_set_purse(lv, 500)
	var h0 := _herbs(lv)
	var made0 := int((StationCraft.of(lv.session).made_by_slot.get(slot, {}) as Dictionary).get("bench", 0))
	var coin0 := lv.session.surfaces.coin_of(slot)
	var st := tl.state_of(lv, biz)
	var f0 := int(st.get("friend", 0))
	var res: Dictionary = tl.handlers["brew"].call(&"handle", tl, lv, biz, act, {"money": coin0})
	print("    ", res)
	var coin1 := lv.session.surfaces.coin_of(slot)
	var made1 := int((StationCraft.of(lv.session).made_by_slot.get(slot, {}) as Dictionary).get("bench", 0))
	_ok("BUY", "short of herbs, the keeper's lot is bought out of the purse", h0 >= 2 or coin1 < coin0, "herbs %d coin %d -> %d" % [h0, coin0, coin1])
	_ok("BREW", "a brewed item lands in the ledger", bool(res.get("ok", false)) and made1 == made0 + 1 and led.get_item(slot, int(res.get("item_id", 0))) != null, str(res.get("text", "")))
	var effs: Array = res.get("effects", []) as Array
	_ok("BREW", "the rent is one coin effect", effs.size() > 0 and int((effs[0] as Dictionary).get("coin", 0)) == -rent)
	tl.apply_effects(lv, biz, st, effs)
	var coin2 := lv.session.surfaces.coin_of(slot)
	_ok("APPLY", "the purse drops by the rent", coin1 - coin2 == rent, "%d -> %d" % [coin1, coin2])
	_ok("APPLY", "friendship rises", int(st.get("friend", 0)) > f0)
	# SHORT: no herbs, no coin.
	var sg: Variant = StationCraft._gather(lv.session, slot)
	if sg != null:
		var items: Dictionary = ((sg as SgSession).ledgers_by_slot[slot] as Dictionary).items
		items.erase("herbs")
	_set_purse(lv, rent)
	var made2 := int((StationCraft.of(lv.session).made_by_slot.get(slot, {}) as Dictionary).get("bench", 0))
	var r2: Dictionary = tl.handlers["brew"].call(&"handle", tl, lv, biz, act, {"money": rent})
	_ok("SHORT", "no herbs and no coin for them: refused, nothing charged", not bool(r2.get("ok", true)) and (r2.get("effects", [1]) as Array).is_empty()
		and lv.session.surfaces.coin_of(slot) == rent and int((StationCraft.of(lv.session).made_by_slot.get(slot, {}) as Dictionary).get("bench", 0)) == made2, str(r2.get("text", "")))
	print("town brew live: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)
