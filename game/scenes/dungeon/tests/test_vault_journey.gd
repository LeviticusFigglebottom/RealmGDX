extends SceneTree
## Dungeons lane: the Sunken Vault gives something, once, and takes its time: through the real launcher, a journey from the
## valley down and home again, saved, loaded and gone down a second time.
##   VJ1  down there he has the purse and the pack he left with, on the font's panel too
##   VJ2  one health: his hurt is on the panels, the Warden's blow is his, the spring mends him
##   VJ3  five seals broken: four named things in the pack, with a weight, a price and a line of story; a coin offered is gone
##   VJ4  home: the same purse and the four things; a stall buys them; what they fetch is in proportion
##   VJ5  the road took its hours: four there, four back, and the time below
##   VJ6  saved and loaded: the four things and the mark are there
##   VJ7  a second visit: the coffer stands open and empty, and gives nothing twice
## Plant: `-- plant=handover` (the altar tells nobody) turns VJ3 red.
##   godot --headless --path game --script res://scenes/dungeon/tests/test_vault_journey.gd

const DoorTestT := preload("res://tests/slice_ws2/test_flagon_door.gd")

var _passed := 0
var _failed := 0
var _tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, cond: bool, detail: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", tag, detail])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _as_player(n: Node) -> void:
	if "player_session_override" in n:
		n.set("player_session_override", 1)


static func names(led: ItemLedger, slot: int) -> Array[String]:
	var out: Array[String] = []
	for it: ItemModel in led.list_items(slot):
		out.append(it.display_name)
	out.sort()
	return out


static func relics_in(led: ItemLedger, slot: int) -> Array[ItemModel]:
	var ids := DungeonPuzzleEngine.VAULT_TREASURE_TABLE.map(func(r: Dictionary) -> String: return "kit." + String(r["item_id"]))
	var out: Array[ItemModel] = []
	for it: ItemModel in led.list_items(slot):
		if it.base_id in ids:
			out.append(it)
	return out


static func break_seals(b: DungeonReliquaryBridge) -> void:
	b.action_align_rune_obelisk(0)
	for _i in 5:
		b.action_place_counterweight_crate(0, "plate_a")
	b.action_balance_sluice_sequence(0)
	b.action_ignite_brazier(0)
	b.action_align_mirror_relay(0)
	for st: String in b.puzzle_engine.get_mechanism_state("acoustic_bell_flagstones")["target_sequence"]:
		b.action_step_flagstone(0, st)


static func sky(v: LivingValley) -> int:
	return floori(float(v.session.chronicle.call(&"get_tick")) / 1440.0) * 1440 + floori(v.atmosphere_rig.get_hour() * 60.0)


func _run() -> void:
	print("== test_vault_journey ==")
	_tmp = OS.get_user_data_dir().path_join("vault_journey_tmp")
	DoorTestT._rm_tree(_tmp)
	DirAccess.make_dir_recursive_absolute(_tmp)
	var launcher := DoorTestT.make_launcher(self, _tmp, "vault")
	await _frames(3)
	(launcher.get("_world_host") as Node).child_entered_tree.connect(_as_player)
	var j: Dictionary = DoorTestT.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null:
		_ok("boot", false, String(j.get("error", "")))
		await _finish(launcher)
		return
	await _frames(5)
	var s := v.session
	s.surfaces.credit_coin(0, 150 - s.surfaces.coin_of(0))
	s.purse.reconcile(0)
	var had := names(s.m9_world.item_ledger, 0)
	var left_at := sky(v)

	var r := launcher.travel_to_realm("dungeon")
	await _frames(20)
	var d := launcher.active_world
	var vj := d.get("vault_journey") as VaultJourney
	_ok("VJ1", bool(r.get("ok", false)) and vj != null, "the vault knows the journey")
	if vj == null:
		await _finish(launcher)
		return
	var font := d.get("alcove_sanctuary") as DungeonAlchemyAlcove
	var warden := d.get("hazards_warden") as DungeonHazardsWarden
	var altar := d.get("reliquary_bridge") as DungeonReliquaryBridge
	var hero := d.get("vault_hero") as RigActor
	if OS.get_cmdline_user_args().has("plant=handover"):
		altar.vault_unsealed.disconnect(vj._on_unsealed)
	_ok("VJ1", vj.coin() == 150 and names(vj.ledger, 0) == had and int(font.purse_of(0)["silver_purse_pence"]) == 150,
		"purse %d (150), %d things (%d), the font counts %d" % [vj.coin(), names(vj.ledger, 0).size(), had.size(), int(font.purse_of(0)["silver_purse_pence"])])

	hero.hp = 37.0
	await _frames(2)
	var seen := int(warden.get_warden_duel_state(0)["player_hp_milli"])
	var seen_font := int(font._resolve_live_vitals(0)["hp_milli"])
	(warden.combat_director.get("_slots") as Dictionary)[0]["hp_milli"] = seen - 12000      # the Warden's blow
	await _frames(2)
	var hurt := hero.hp
	font.action_font_drink_spring(0)
	await _frames(2)
	_ok("VJ2", seen == 37000 and seen_font == 37000 and is_equal_approx(hurt, 25.0) and is_equal_approx(hero.hp, 70.0)
		and int(warden.get_warden_duel_state(0)["player_hp_milli"]) == 70000,
		"37 health reads %d and %d; a blow of 12 leaves %.0f; the spring gives 45: %.0f" % [seen / 1000, seen_font / 1000, hurt, hero.hp])

	break_seals(altar)
	font.action_font_offer_silver_coin(0)
	await _frames(2)
	var got := relics_in(vj.ledger, 0)
	var told: Array[String] = []
	var whole := got.size() == 4
	var worth := 0
	var table := 0
	for row: Dictionary in DungeonPuzzleEngine.VAULT_TREASURE_TABLE:
		table += int(row["value_pence"])
	for it: ItemModel in got:
		worth += GearCatalog.price_cp(it)
		whole = whole and it.display_name != "" and it.effective_weight_kg() > 0.0 and String((it.history[0] as Dictionary)["details"]).length() > 20
		told.append("%s %.2f kg %d" % [it.display_name, it.effective_weight_kg(), GearCatalog.price_cp(it)])
	var after_coin := vj.coin()
	_ok("VJ3", whole and worth == table and after_coin == 150 - DungeonAlchemyAlcove.SILVER_OFFERING_PENCE,
		"in the pack: %s; worth %d as the panel says %d; purse %d after an offering" % [", ".join(told), worth, table, after_coin])

	vj.set("_secs", 600.0)          # ten real minutes below: eight hours of the day
	r = launcher.travel_to_realm("valley")
	await _frames(10)
	v = launcher.active_world as LivingValley
	s = v.session
	var led: ItemLedger = s.m9_world.item_ledger
	got = relics_in(led, 0)
	_ok("VJ4", s.purse.coin(0) == after_coin and s.surfaces.coin_of(0) == after_coin and got.size() == 4 and names(led, 0).size() == had.size() + 4,
		"home: purse %d (%d), %d of the four, %d things (%d)" % [s.purse.coin(0), after_coin, got.size(), names(led, 0).size(), had.size() + 4])
	var gone := sky(v) - left_at
	_ok("VJ5", absi(gone - 960) <= 5, "gone %d minutes by sky and Chronicle (480 of road and 480 below)" % gone)

	var sv: Dictionary = v.action_quick_save(true)
	for it: ItemModel in got:
		led.remove_item(0, it.item_id)
	s.journey.erase(VaultJourney.MARK)
	var ld: Dictionary = v.action_quick_load(true)
	await _frames(5)
	s = v.session
	led = s.m9_world.item_ledger
	_ok("VJ6", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and relics_in(led, 0).size() == 4 and bool((s.journey.get(VaultJourney.MARK, {}) as Dictionary).get("taken", false)),
		"after a load: %d of the four, mark %s" % [relics_in(led, 0).size(), str(s.journey.get(VaultJourney.MARK))])

	r = launcher.travel_to_realm("dungeon")
	await _frames(20)
	d = launcher.active_world
	vj = d.get("vault_journey") as VaultJourney
	altar = d.get("reliquary_bridge") as DungeonReliquaryBridge
	var open := bool(altar.puzzle_engine.get_master_vault_state()["vault_unlocked"])
	break_seals(altar)
	await _frames(2)
	_ok("VJ7", open and relics_in(vj.ledger, 0).size() == 4, "the coffer is open (%s) and there are still %d of the four" % [str(open), relics_in(vj.ledger, 0).size()])
	r = launcher.travel_to_realm("valley")
	await _frames(10)
	v = launcher.active_world as LivingValley
	s = v.session
	led = s.m9_world.item_ledger
	var stall := ItemTrade.open(s, 0, "market")
	var smith := ItemTrade.open(s, 0, "smith")
	var before := s.purse.coin(0)
	var refused := true
	for it: ItemModel in relics_in(led, 0):
		refused = refused and smith.refuses(it) != ""
		stall.sell(it.item_id)
	var fetched := s.purse.coin(0) - before
	_ok("VJ4", relics_in(led, 0).is_empty() and refused and absi(fetched - 495) <= 4, "a stall gives %d for the four; the smith wants none of them" % fetched)
	await _finish(launcher)


func _finish(launcher: RealmLauncher) -> void:
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)
	DoorTestT._rm_tree(_tmp)
	print("SUMMARY test_vault_journey: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
