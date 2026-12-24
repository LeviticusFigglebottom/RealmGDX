extends SceneTree
## WS7 gates (docs/slice/ws7-economy/README.md), on the real Living Valley scene, headless:
##   HUB    every hub page is bound to this journey's own models and shows real data on a fresh journey;
##   PURSE  a Market buy then sell changes the coin the Market shows and every other surface identically, and it
##          equals the item ledger and the authoritative ValleySurfaces purse;
##   SKILL  a landed hit is a weapon-skill use; LOOT a bandit drop is rolled through LootRoller into the ledger;
##   CARAV  a caravan Party on the road can be met, escorted and raided through the interaction API;
##   Q5     the re-hosted mechanics stand on grounded props;
##   SAVE   save -> quit -> Continue restores position, loadout, item ledger and quest log byte-exact, and the
##          autosave carries the road and wilderness state.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_ws7_economy.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var _tmp: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_ws7_economy_" + tag)
	_rm(base)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp.append(base)
	return base


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _spawn_valley(saves: String, prefs: String, cfg: Dictionary = {}) -> LivingValley:
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: LivingValley = ps.instantiate() as LivingValley
	sc.autosave_root = saves
	sc.prefs_dir = prefs
	sc.enable_autosave = false
	if not cfg.is_empty():
		sc.apply_session_config(cfg)
	root.add_child(sc)
	return sc


func _teardown(sc: LivingValley) -> void:
	if sc == null or not is_instance_valid(sc):
		return
	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(4)


func _run() -> void:
	print("== WS7 economy, items and progression bound in the valley ==")
	var saves := _temp_dir("saves")
	var prefs := _temp_dir("prefs")
	var sc := _spawn_valley(saves, prefs)
	await _frames(3)
	var slot := sc.local_slot
	var econ := ValleyEconomyBinding.of(sc)
	var sess := sc.session
	var host := sc.hud_orchestrator.screens_host

	_gate_hub(sc, econ, sess, host, slot)
	_gate_purse(sc, econ, sess, host, slot)
	_gate_skill_and_loot(sc, econ, sess, slot)
	_gate_caravans(sc, econ, sess, slot)
	await _gate_rehost(sc, econ)
	var save_path := saves.path_join("ws7_continue.rlmsav")
	var before := _prepare_and_save(sc, econ, sess, slot, save_path)
	await _teardown(sc)

	var sc2 := _spawn_valley(saves, prefs, {"save_path": save_path, "enable_autosave": false})
	await _frames(3)
	_gate_continue(sc2, before, slot)
	await _teardown(sc2)
	_ok("ORPHANS", "no orphan nodes after both valleys are freed",
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	for d: String in _tmp:
		_rm(d)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


# ------------------------------------------------------------------ HUB

func _gate_hub(_sc: LivingValley, _econ: ValleyEconomyBinding, sess: ValleySession, host: PlayerScreensHost, slot: int) -> void:
	var purse := sess.purse.coin(slot)
	_ok("HUB", "fresh journey purse is the starting purse", purse == 120, "purse=%d" % purse)
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		(host.get_screen(sid) as Control).call("refresh")
	var jr := host.journal_screen
	var jn := jr.get_active_quests().size() + jr.get_rumour_notice_items().size() + jr.get_chronicle_summary().size()
	_ok("HUB", "journal: quests, rumours or the chronicle summary", jn > 0, "rows=%d" % jn)
	var inv := host.inventory_screen
	_ok("HUB", "inventory: the starting sword is in the satchel and the purse is the real one",
		inv.get_visible_items().size() >= 1 and int(inv.get("_cached_coin")) == purse,
		"items=%d coin=%d" % [inv.get_visible_items().size(), int(inv.get("_cached_coin"))])
	_ok("HUB", "map: the valley's sites", host.map_screen.get_sites().size() > 0, "sites=%d" % host.map_screen.get_sites().size())
	var mk := host.market_screen
	_ok("HUB", "market: goods on the slate, the player's real purse and the stall's purse",
		mk.get_goods_rows().size() > 0 and mk.get_player_coin() == purse and mk.get_merchant_coin() > 0,
		"goods=%d coin=%d stall=%d" % [mk.get_goods_rows().size(), mk.get_player_coin(), mk.get_merchant_coin()])
	_ok("HUB", "crafting: blueprints from CraftingData", host.crafting_screen.get_all_blueprints().size() > 0,
		"blueprints=%d" % host.crafting_screen.get_all_blueprints().size())
	var ch := host.chronicle_screen
	_ok("HUB", "chronicle: the book has entries", not ch.get_book_data().is_empty() and ch.get_page_count() > 0,
		"pages=%d" % ch.get_page_count())
	var cs := host.character_screen
	_ok("HUB", "character: bound to ProgressionWorld with weapon skills",
		cs.get_error() == "" and cs.get_weapon_skills_summary().size() > 0 and cs.get_factions_summary().size() > 0,
		"skills=%d factions=%d err='%s'" % [cs.get_weapon_skills_summary().size(), cs.get_factions_summary().size(), cs.get_error()])
	var cp := host.companions_screen
	_ok("HUB", "companions: bound, the real purse, companions and houses in the world",
		cp.get_error() == "" and int(cp.get("_cached_coin")) == purse and sess.progression.companion_party.catalog.size() > 0
		and sess.progression.property_deeds.properties.size() > 0,
		"coin=%d catalog=%d houses=%d" % [int(cp.get("_cached_coin")), sess.progression.companion_party.catalog.size(), sess.progression.property_deeds.properties.size()])
	var cc := host.council_screen
	var cn := cc.get_bank_summary().size() + cc.get_council_motions().size() + cc.get_succession_summary().size()
	_ok("HUB", "council: counting houses or council business", cc.get_error() == "" and cn > 0, "rows=%d err='%s'" % [cn, cc.get_error()])
	var cr := host.crime_screen
	_ok("HUB", "crime: bound to the slot's crime ledger", cr.get_error() == "" and sess.hub_cc != null and sess.hub_cc.is_slot_active(slot),
		"err='%s'" % cr.get_error())


# ------------------------------------------------------------------ PURSE

func _readings(host: PlayerScreensHost, sess: ValleySession, slot: int) -> Dictionary:
	host.market_screen.refresh()
	host.inventory_screen.refresh()
	host.companions_screen.refresh()
	var r := sess.purse.readings(slot)
	r["market"] = host.market_screen.get_player_coin()
	r["inventory"] = int(host.inventory_screen.get("_cached_coin"))
	r["companions"] = int(host.companions_screen.get("_cached_coin"))
	return r


static func _all_equal(r: Dictionary) -> bool:
	var v := int(r["authority"])
	for k: Variant in r.keys():
		if int(r[k]) != v:
			return false
	return true


func _gate_purse(_sc: LivingValley, econ: ValleyEconomyBinding, sess: ValleySession, host: PlayerScreensHost, slot: int) -> void:
	var mk := host.market_screen
	var r0 := _readings(host, sess, slot)
	var good := ""
	var price := 0
	for row: Dictionary in mk.get_goods_rows():
		if int(row["stock"]) > 0 and int(row["price_cp"]) <= int(r0["authority"]) / 2:
			good = String(row["id"])
			price = int(row["price_cp"])
			break
	var buy := mk.buy_good(good, 2)
	var r1 := _readings(host, sess, slot)
	_ok("PURSE", "buy: the purse falls by the slate price on every surface",
		bool(buy.get("ok", false)) and int(r1["authority"]) == int(r0["authority"]) - price * 2 and _all_equal(r1),
		"%s x2 @%d: %s -> %s" % [good, price, str(r0), str(r1)])
	_ok("PURSE", "buy: the goods are in the ledger and in the market ledger alike",
		sess.surfaces.goods_of(slot, StringName(good)) == 2 and int(((sess.m9_world.item_ledger.slot_state(slot)["commodities"] as Dictionary).get(ValleyPurse.stack_key(StringName(good)), {}) as Dictionary).get("count", 0)) == 2)
	var sell := mk.sell_entry("comm:" + ValleyPurse.stack_key(StringName(good)), 1)
	var r2 := _readings(host, sess, slot)
	var gain := sess.surfaces.sell_price(StringName(good))
	_ok("PURSE", "sell: the purse rises by the stall's price on every surface",
		bool(sell.get("ok", false)) and int(r2["authority"]) == int(r1["authority"]) + gain and _all_equal(r2),
		"%s -> %s (+%d)" % [str(r1), str(r2), gain])
	var led := sess.m9_world.item_ledger
	var sword: ItemModel = PlayerGear.of(sess, slot).in_hand()
	var stall0 := int(sess.surfaces.market.merchant_coin)
	var item_sell := mk.sell_entry("item:%d" % (sword.item_id if sword != null else 0), 1)
	var r3 := _readings(host, sess, slot)
	_ok("PURSE", "selling a crafted item pays from the stall into the one purse",
		bool(item_sell.get("ok", false)) and int(r3["authority"]) > int(r2["authority"]) and _all_equal(r3)
		and led.get_item(slot, sword.item_id if sword != null else 0) == null
		and int(sess.surfaces.market.merchant_coin) == stall0 - (int(r3["authority"]) - int(r2["authority"])),
		"%s -> %s" % [str(r2), str(r3)])
	_ok("PURSE", "the market page shows the stall's live purse", mk.get_merchant_coin() == int(sess.surfaces.market.merchant_coin),
		"page=%d stall=%d" % [mk.get_merchant_coin(), int(sess.surfaces.market.merchant_coin)])
	# A change made in a mirror (loot coin into the ledger) is kept once and reaches every surface.
	led.slot_state(slot)["coin"] = int(led.slot_state(slot)["coin"]) + 7
	sess.purse.reconcile(slot)
	var r4 := _readings(host, sess, slot)
	_ok("PURSE", "a ledger-side change is carried into the purse exactly once", int(r4["authority"]) == int(r3["authority"]) + 7 and _all_equal(r4),
		str(r4))
	_ok("PURSE", "the valley market page trades through the bus, not a local copy", not mk.apply_local_trade)
	var _unused := econ


# ------------------------------------------------------------------ SKILL / LOOT

func _gate_skill_and_loot(sc: LivingValley, econ: ValleyEconomyBinding, sess: ValleySession, slot: int) -> void:
	var ws := sess.progression.weapon_skills
	sc.action_equip_weapon_in_slot(1, "arming_sword", "steel", "")
	var xp0 := int(ws.get_skill(slot, "blade").get("xp", 0))
	econ._on_combat_hit({"hit": true, "target_kind": "bandit", "source": "melee", "defeated": false})
	econ._on_combat_hit({"hit": true, "target_kind": "bandit", "source": "melee", "defeated": true})
	var xp1 := int(ws.get_skill(slot, "blade").get("xp", 0))
	_ok("SKILL", "landed hits with the arming sword raise the blade skill", xp1 > xp0 and String(econ.last_skill_use.get("action_kind", "")) == "kill",
		"xp %d -> %d" % [xp0, xp1])
	var xp_d0 := int(ws.get_skill(slot, "blade").get("xp", 0))
	for _i in 40:
		econ._on_combat_hit({"hit": true, "target_kind": "dummy", "source": "melee"})
	var xp_d1 := int(ws.get_skill(slot, "blade").get("xp", 0))
	_ok("SKILL", "the training dummy's anti-cheese cap holds", xp_d1 - xp_d0 <= WeaponSkills.DUMMY_XP_CAP, "dummy xp +%d" % (xp_d1 - xp_d0))

	var led := sess.m9_world.item_ledger
	var n0 := led.list_items(slot).size()
	var c0 := sess.purse.coin(slot)
	var aw := econ.award_bandit_loot(slot, {"id": "loot_halberd_1", "source_id": "bandit_scout_1", "archetype": "halberd", "material_tier": "steel"})
	var hoard: Dictionary = aw.get("hoard", {})
	_ok("LOOT", "a bandit drop is rolled through LootRoller into the ledger (weapon with provenance + the outlaw's pack)",
		bool(aw.get("ok", false)) and int(aw.get("weapon_item_id", 0)) != 0 and bool(hoard.get("ok", false))
		and led.list_items(slot).size() >= n0 + 1,
		"items %d -> %d, hoard=%s" % [n0, led.list_items(slot).size(), str(hoard)])
	var c1 := sess.purse.coin(slot)
	_ok("LOOT", "the pack's coin reaches the one purse", c1 == c0 + int(hoard.get("coin_cp", 0)) and _all_equal(sess.purse.readings(slot)),
		"purse %d -> %d (+%d)" % [c0, c1, int(hoard.get("coin_cp", 0))])
	var it: ItemModel = led.get_item(slot, int(aw.get("weapon_item_id", 0)))
	_ok("LOOT", "the looted weapon carries its maker and origin", it != null and it.display_name != "" and String(it.get("maker_name")) != "",
		it.display_name if it != null else "missing")
	# WS8 barrow kills roll LootRoller hoards per slot; the binding puts them in the slot's ledger.
	var roll := LootRoller.roll_hoard(led.data, "crypt_hoard", sess.world_seed, 0x3B07, "underdeep", "Hollowbone Barrow", 300, 10, {})
	var n1 := led.list_items(slot).size()
	var c2 := sess.purse.coin(slot)
	var bl := econ.award_hoard_result(slot, {"ok": bool(roll.get("ok", false)), "slot": slot, "occupant_id": "barrow_wight_1",
		"coin_cp": int(roll.get("coin_cp", 0)), "items": roll.get("items", []), "commodities": roll.get("commodities", [])})
	_ok("LOOT", "a barrow kill's LootRoller hoard lands in the slot's ledger and purse",
		bool(roll.get("ok", false)) and bool(bl.get("ok", false)) and led.list_items(slot).size() == n1 + (roll.get("items", []) as Array).size()
		and sess.purse.coin(slot) == c2 + int(roll.get("coin_cp", 0)) and _all_equal(sess.purse.readings(slot)),
		"items %d -> %d, coin +%d" % [n1, led.list_items(slot).size(), int(roll.get("coin_cp", 0))])
	var w := sc.world
	if w != null and w.dungeon_bestiary != null:
		econ._wire_barrow()
		_ok("LOOT", "the live barrow bestiary's loot_rolled is wired to the ledger", w.dungeon_bestiary.loot_rolled.is_connected(econ._on_barrow_loot))
	var _u := sc


# ------------------------------------------------------------------ CARAVANS

var _fake_roster: Array = []


func _roster() -> Array:
	return _fake_roster.duplicate(true)


func _gate_caravans(sc: LivingValley, econ: ValleyEconomyBinding, sess: ValleySession, slot: int) -> void:
	var live := econ.caravans.parties()
	print("  (info) live AI carts bound as caravan Parties: %d" % live.size())
	var cv := ValleyCaravanParties.new(sess, Callable(self, &"_roster"))
	var base := Vector3(10.0, 0.0, 10.0)
	_fake_roster = [
		{"id": 101, "type": "cart", "pos": base, "s": 100.0, "road": "east_road", "wagon": false, "names": ["Hobb Carter"]},
		{"id": 102, "type": "cart", "pos": base + Vector3(40, 0, 0), "s": 50.0, "road": "west_road", "wagon": true, "names": ["Maud Wain"]},
		{"id": 103, "type": "cart", "pos": base + Vector3(80, 0, 0), "s": 20.0, "road": "north_road", "wagon": false, "names": ["Ty Ostler"]},
		{"id": 104, "type": "traveller", "pos": base, "s": 0.0, "road": "east_road", "names": ["Walker"]},
	]
	var ps := cv.parties()
	_ok("CARAV", "every cart on the road is a caravan Party (walkers are not)", ps.size() == 3, "parties=%d" % ps.size())
	var near := cv.nearest(base + Vector3(2, 0, 1))
	_ok("CARAV", "the interact range finds the cart beside the player", int(near.get("traffic_id", 0)) == 101)
	# integ-fix-c: a camped cart is neither drawn nor placed, so RoadTraffic leaves its pos where it last rolled, or
	# at the origin (the village green) if it has camped since the load; it must not answer the key there. A raided
	# cart's wreck is not moving either, but stands by the verge (fix_roster marks it), so it still answers.
	var green := Vector3.ZERO
	_fake_roster.append({"id": 105, "type": "cart", "pos": green, "s": 0.0, "road": "east_road", "wagon": false, "names": ["Abel Camp"], "moving": false})
	# The wreck goes through the live ValleyGroundedProps.fix_roster (the path ValleyEconomyBinding._traffic_roster
	# takes), so the check covers the marker it sets, not a hand-written one.
	var gp := ValleyGroundedProps.new()
	gp.wrecks[106] = {"pos": base + Vector3(0, 0, -40), "yaw": 0.0, "node": null}
	var raided := {"id": 106, "type": "cart", "pos": base + Vector3(60, 0, 0), "s": 70.0, "road": "east_road", "wagon": false, "names": ["Wat Wreck"], "moving": true}
	_fake_roster.append(gp.fix_roster([raided])[0])
	gp.free()
	var camped_hit := cv.nearest(green + Vector3(1, 0, 1))
	var wreck_hit := cv.nearest(base + Vector3(1, 0, -39))
	_ok("CARAV", "a camped cart (not placed, pos at the origin) does not answer the interact key on the village green",
		camped_hit.is_empty(), "nearest=%d" % int(camped_hit.get("traffic_id", 0)))
	_ok("CARAV", "a raided cart's wreck by the verge still answers it", int(wreck_hit.get("traffic_id", 0)) == 106,
		"nearest=%d" % int(wreck_hit.get("traffic_id", 0)))
	_fake_roster.resize(4)
	# The same in the live valley: no camped cart answers where it was left.
	var camped := 0
	var answered: Array[int] = []
	for r: Dictionary in econ._traffic_roster():
		if String(r.get("type", "")) in ValleyCaravanParties.CART_TYPES and not bool(r.get("moving", true)) and not bool(r.get("wreck", false)):
			camped += 1
			var hit := econ.caravans.nearest(r["pos"] as Vector3)
			if int(hit.get("traffic_id", 0)) == int(r["id"]):
				answered.append(int(r["id"]))
	_ok("CARAV", "live valley: no camped cart answers the key at the spot it was left", answered.is_empty(),
		"camped carts=%d answered=%s" % [camped, str(answered)])

	var met := cv.meet(slot, 101)
	_ok("CARAV", "meet: the carters give news of cargo, destination and guards",
		bool(met.get("ok", false)) and String(met.get("outcome", "")) == "met" and (met.get("news", []) as Array).size() >= 2,
		str(met.get("news", [])))

	var purse0 := sess.purse.coin(slot)
	var esc := cv.begin_escort(slot, 101)
	var ended: Array[Dictionary] = []
	for i in 12:
		_fake_roster[0]["s"] = 100.0 + float(i + 1) * 10.0
		_fake_roster[0]["pos"] = base + Vector3(float(i + 1) * 10.0, 0, 0)
		ended.append_array(cv.tick({slot: (_fake_roster[0]["pos"] as Vector3) + Vector3(3, 0, 0)}))
	var done: Dictionary = ended[0] if not ended.is_empty() else {}
	_ok("CARAV", "escort: walking beside the cart for the stretch completes it and pays into the one purse",
		bool(esc.get("ok", false)) and String(done.get("outcome", "")) == "escort_completed"
		and sess.purse.coin(slot) == purse0 + ValleyCaravanParties.ESCORT_FEE_CP and _all_equal(sess.purse.readings(slot)),
		"%s purse %d -> %d" % [str(done), purse0, sess.purse.coin(slot)])
	_ok("CARAV", "escort: the Chronicle took the escort deed when the cart is a Chronicle caravan",
		int(done.get("caravan_id", 0)) == 0 or bool(done.get("chronicle_deed_ok", false)), "caravan=%d" % int(done.get("caravan_id", 0)))

	var esc2 := cv.begin_escort(slot, 102)
	var lost := cv.tick({slot: (_fake_roster[1]["pos"] as Vector3) + Vector3(200, 0, 0)})
	_ok("CARAV", "escort: wandering off abandons it", bool(esc2.get("ok", false)) and not lost.is_empty() and String(lost[0].get("outcome", "")) == "escort_abandoned")

	var led := sess.m9_world.item_ledger
	var items0 := led.list_items(slot).size()
	var comm0 := (led.slot_state(slot)["commodities"] as Dictionary).size()
	var bounty0 := int(sess.surfaces.player_state(slot).get("bounty", 0))
	var hash0 := String(sess.chronicle.call(&"state_hash"))
	var raid := cv.raid(slot, 102, {"power": 1000.0})
	var loot: Dictionary = raid.get("loot", {})
	_ok("CARAV", "raid: a strong raider plunders the cart; the spoils roll through LootRoller into the ledger",
		String(raid.get("outcome", "")) == "raid_plundered" and bool(loot.get("ok", false))
		and (led.list_items(slot).size() > items0 or (led.slot_state(slot)["commodities"] as Dictionary).size() > comm0 or int(loot.get("coin_cp", 0)) > 0),
		str(raid))
	var law := ValleyLaw.of(sess)
	var b_after := int(sess.surfaces.player_state(slot).get("bounty", 0))
	_ok("CARAV", "raid: the raider is wanted for it, one act and one charge", b_after > bounty0 and b_after - bounty0 == int(raid.get("bounty_cp", 0))
		and (law.cc(slot).trials.crimes_by_slot.get(slot, []) as Array).filter(func(c: Dictionary) -> bool: return not bool(c.get("resolved", false))).size() == 1,
		"bounty %d -> %d, raid says %d, record %s" % [bounty0, b_after, int(raid.get("bounty_cp", 0)), str(law.record(slot))])
	_ok("CARAV", "raid: the Chronicle took the raid deed when the cart is a Chronicle caravan",
		int(raid.get("caravan_id", 0)) == 0 or bool(raid.get("chronicle_deed_ok", false)),
		"caravan=%d" % int(raid.get("caravan_id", 0)))
	var rid := int(raid.get("caravan_id", 0))
	if rid != 0:
		sess.chronicle.call(&"advance_days", 1)
		var snap: Dictionary = sess.chronicle.call(&"view").call(&"party", rid)
		var cargo_left := 0.0
		for v: Variant in snap.get("cargo", PackedFloat32Array()):
			cargo_left += float(v)
		_ok("CARAV", "raid: a day on, the Chronicle's caravan is emptied and turned for home",
			String(sess.chronicle.call(&"state_hash")) != hash0 and (snap.is_empty() or cargo_left <= 0.0 or String(snap.get("status", "")) == "idle"),
			"status=%s cargo=%.2f" % [str(snap.get("status", "gone")), cargo_left])
		_ok("CARAV", "raid: the raided cart stays bound to its Party", int(cv.get_party(102).get("caravan_id", 0)) == rid
			and String(cv.get_party(102).get("status", "")) == "raided")
	_ok("CARAV", "raid: a stripped cart cannot be raided twice", not bool(cv.raid(slot, 102, {"power": 1000.0}).get("ok", true)))
	var hp0 := int(sess.surfaces.player_state(slot).get("hp", 100))
	var pre_weak := cv.export_state_dict()
	var weak := cv.raid(slot, 103, {"power": 0.0001})
	_ok("CARAV", "raid: a weak raider is driven off, wounded, with nothing taken",
		String(weak.get("outcome", "")) == "raid_repelled" and int(sess.surfaces.player_state(slot).get("hp", 100)) < hp0
		and cv.get_party(103)["status"] != "raided", str(weak))
	# Deterministic: the same raid on a fresh copy gives the same draw.
	var cv2 := ValleyCaravanParties.new(sess, Callable(self, &"_roster"))
	cv2.import_state_dict(pre_weak)
	var again := cv2.raid(slot, 103, {"power": 0.0001})
	_ok("CARAV", "raid outcomes are a seeded draw (same Party, slot and attempt -> same roll)",
		float(again.get("roll", -1.0)) == float(weak.get("roll", -2.0)), "%s vs %s" % [str(again.get("roll")), str(weak.get("roll"))])
	var st := cv.export_state_dict()
	var cv3 := ValleyCaravanParties.new(sess, Callable(self, &"_roster"))
	_ok("CARAV", "caravan state round-trips through the save dict",
		cv3.import_state_dict(st) and RealmRng.canonical_json(cv3.export_state_dict()) == RealmRng.canonical_json(st))
	var _u := sc


# ------------------------------------------------------------------ Q5

func _gate_rehost(sc: LivingValley, econ: ValleyEconomyBinding) -> void:
	var pts := econ.rehost_points(sc.player_actor.global_position)
	_ok("Q5", "every re-hosted mechanic has a grounded prop in the valley", pts.size() == ValleyEconomyBinding.REHOSTS.size(),
		"%d/%d" % [pts.size(), ValleyEconomyBinding.REHOSTS.size()])
	var opened := 0
	for p: Dictionary in pts:
		var at: Vector3 = p["pos"]
		var hit := econ.nearest_rehost(at + Vector3(0.5, 0, 0.5))
		if String(hit.get("id", "")) == String(p["id"]) and econ.open_rehost(hit):
			opened += 1
		await _frames(1)  # the card focuses its first choice on the next frame
		sc.action_close_activity_station(false)
		sc.action_close_wilderness_site(false)
		sc.action_close_road_encounter(false)  # props lane: road encounters are re-hosted too
	_ok("Q5", "standing at each prop, the key works its mechanic", opened == pts.size(), "%d/%d" % [opened, pts.size()])
	_ok("Q5", "no floating kiosk props are built", not sc.show_legacy_kiosk_props)


# ------------------------------------------------------------------ SAVE / CONTINUE

func _state_of(sc: LivingValley, slot: int) -> Dictionary:
	var sess := sc.session
	sc.valley_gear.sync()          # the scene looks at the ledger once a frame; this reads it now
	return {
		"player": RealmRng.canonical_json(sess.player_save.to_dict(slot)),
		"ledger": RealmRng.canonical_json(sess.m9_world.item_ledger.to_dict(slot)),
		"quest_log": RealmRng.canonical_json(sess.quest_log.to_save_dict()),
		"purse": sess.purse.coin(slot),
		"pos": sc.player_actor.global_position,
		"loadout": RealmRng.canonical_json(sc.weapon_loadout.export_state_dict()),
	}


func _prepare_and_save(sc: LivingValley, econ: ValleyEconomyBinding, sess: ValleySession, slot: int, path: String) -> Dictionary:
	# Somewhere other than the spawn, facing somewhere else, with a changed loadout and a changed satchel.
	var p := sc.player_actor.global_position + Vector3(3.25, 0.0, -2.5)
	sc.player_actor.global_position = p
	sc.player_actor.face_yaw = 1.234
	sc.action_equip_weapon_in_slot(2, "halberd", "silvered", "")
	sc.action_select_weapon_slot(2)
	econ.award_bandit_loot(slot, {"id": "loot_mace_9", "source_id": "bandit_brute_9", "archetype": "flanged_mace"})
	var q_ok := sess.quest_log.accept_quest(slot, {
		"quest_id": "ws7_test_errand", "situation_id": 77, "quest_kind": "rumour", "situation_kind": "settlement_visit",
		"settlement_id": sess.active_settlement_id, "settlement_name": sess.settlement_name(), "giver_name": "A carter",
		"state": "active", "state_token": "open",
		"clock": {"clock_kind": "standard", "days_remaining": 3, "urgency_tier": "calm", "stage": "simmer", "urgency": 0.25},
		"surfaces": {"title": "A Word for the Miller", "objective": "Carry the carter's message to the mill."},
	}, int(sess.chronicle.call(&"get_tick")))
	sc.quick_save_base = path
	var before := _state_of(sc, slot)
	var qs := sc.action_quick_save(true)
	_ok("SAVE", "the quick save writes", bool(qs.get("ok", false)) and q_ok, String(qs.get("error", "")))
	var env := SaveGame.validate_file(path)
	var tags: Array = []
	for ch: Variant in (env.get("envelope", {}) as Dictionary).get("chunks", []):
		tags.append(String((ch as Dictionary).get("tag", "")))
	_ok("SAVE", "the save carries the item ledger (LDGR), progression (PROG) and the player (TRVL)",
		tags.has("LDGR") and tags.has("PROG") and tags.has("TRVL"), str(tags))
	# The autosave path (AutosaveManager -> GameSession.save_to_file) carries the same: road and wilderness too.
	var auto_path := path.get_base_dir().path_join("ws7_auto.rlmsav")
	var asv := sess.game_session.save_to_file(auto_path, {"keep_backup": false})
	var s2 := ValleySession.new()
	var ld := s2.load_valley(auto_path)
	var sh := s2.player_save.take_restored_shared()
	_ok("SAVE", "an autosave carries road, wilderness, station and caravan state",
		bool(asv.get("ok", false)) and bool(ld.get("ok", false)) and sh.get("road_encounters_state") is Dictionary
		and not (sh["road_encounters_state"] as Dictionary).is_empty() and sh.get("wilderness_sites_state") is Dictionary
		and not (sh["wilderness_sites_state"] as Dictionary).is_empty() and sh.has("caravans_state"),
		"keys=%s" % str(sh.keys()))
	_ok("SAVE", "a fresh session reading the save gets the same ledger",
		s2.m9_world != null and RealmRng.canonical_json(s2.m9_world.item_ledger.to_dict(slot)) == String(before["ledger"]))
	return before


func _gate_continue(sc: LivingValley, before: Dictionary, slot: int) -> void:
	var after := _state_of(sc, slot)
	_ok("SAVE", "Continue: position and facing byte-exact", String(after["player"]) == String(before["player"]),
		"%s vs %s" % [String(before["player"]).substr(0, 120), String(after["player"]).substr(0, 120)])
	_ok("SAVE", "Continue: weapon loadout byte-exact", String(after["loadout"]) == String(before["loadout"]))
	_ok("SAVE", "Continue: item ledger byte-exact", String(after["ledger"]) == String(before["ledger"]),
		"%d vs %d chars" % [String(before["ledger"]).length(), String(after["ledger"]).length()])
	_ok("SAVE", "Continue: quest log byte-exact", String(after["quest_log"]) == String(before["quest_log"]))
	_ok("SAVE", "Continue: the purse and every mirror agree", int(after["purse"]) == int(before["purse"]) and _all_equal(sc.session.purse.readings(slot)),
		"%d vs %d" % [int(before["purse"]), int(after["purse"])])
	_ok("SAVE", "Continue: the player stands where the save was made, not at the road spawn",
		(after["pos"] as Vector3).distance_to(before["pos"] as Vector3) < 0.002, "%s vs %s" % [str(before["pos"]), str(after["pos"])])
