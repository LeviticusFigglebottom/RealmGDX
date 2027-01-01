extends SceneTree
## Items lane: the whole loop a player lives, on a real session and ledger with no scene:
##   IL1  equip, compare, shield and two-handed weapon, the quick bar he fills himself, stow, cycle, a full bar left alone
##   IL2  stacks, weight, eating, a dressing; worn weapons lose their edge and break; a whetstone keeps the edge
##   IL3  the fallen carry what they fought with; loot piece by piece; coin into the one purse; chest and ground keep things
##   IL4  buy and sell at a smith and a stall; sold stays sold this week, bought back; no coin, no goods; stolen refused
##   IL5  every weapon the combat data defines can be found: on a rack somewhere, on a foe, or in a hoard
##   IL6  save, load: the same things in the same places, the bar, the hands, the chest, the heap, the shop
##   IL7  a save from before the quick bar keeps that hero's four weapons as real things
##   IL8  what is worn turns blows and is drawn on the body; two player slots never touch each other's things
##   IL9  every weapon with a model of its own is drawn as itself, with what its hold needs
##   godot --headless --path game --script res://items/tests/test_item_loop.gd

const U := preload("res://people/tests/t_util.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var u = U.new("item_loop")
	var c := CreatorRules.default_creator()
	c["discipline"] = "blade"
	c = CreatorRules.finalize(c)
	var s := ValleySession.new()
	var bo := s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 2, "creator": c, "player_slots": [0, 1]})
	u.check(bool(bo.get("ok", false)), "boot", bo.get("error", ""))
	var led: ItemLedger = s.m9_world.item_ledger
	var g := PlayerGear.of(s, 0)
	var lo := WeaponLoadoutController.new(0)
	g.sync_loadout(lo)

	# IL1
	var sword := g.in_hand()
	var dagger := g.item(int(g.quick(2)["item_id"]))
	u.check(lo.get_active_slot() == 1 and String(lo.get_active_loadout()["shield_kind"]) == "heater_shield" and String(lo.get_active_moveset()["stance_id"]) == "shield_guard",
		"IL1 sword in the right hand, shield on the arm", lo.get_active_loadout().get("shield_kind"))
	var me := int(led.slot_state(0)["person_id"])
	var great := GearMaker.make(led.data, "wpn.heavy.great_axe", GearMaker.context(s, me))
	var gid := int(g.take_new(great)["item_id"])
	u.check(g.in_hand() == sword and g.quick_cell_of(gid) == 4, "IL1 a new weapon goes to a free cell and does not push the sword out of hand", g.quick_cell_of(gid))
	g.press(4)
	g.sync_loadout(lo)
	u.check(g.in_hand() == great and lo.get_active_slot() == 4 and String(lo.get_active_loadout()["shield_kind"]) == "" and g.worn("off_hand") != null,
		"IL1 two hands on the great axe; the shield is not lost", lo.get_active_loadout().get("archetype"))
	g.press(1)
	g.sync_loadout(lo)
	u.check(g.in_hand() == sword and String(lo.get_active_loadout()["shield_kind"]) == "heater_shield", "IL1 back to the sword, back comes the shield")
	u.check(String(g.press(1)["do"]) == "stow" and g.in_hand() == null, "IL1 the same key again puts it away")
	g.press(1)
	u.check(g.cycle(1) == 2 and g.in_hand() == dagger and g.cycle(1) == 4 and g.cycle(1) == 1, "IL1 the swap key walks the weapons on the bar and skips the bread")
	g.set_quick(6, {"kind": "item", "item_id": dagger.item_id})
	u.check(g.quick(2).is_empty() and g.quick_cell_of(dagger.item_id) == 6, "IL1 a thing moved to another cell is on one cell only")
	g.set_quick(7, {"kind": "spell", "name": "Flame"})
	u.check(String(g.press(7)["do"]) == "spell", "IL1 a spell stands on the bar too")
	u.check(not bool(g.equip(sword.item_id, "head:over").get("ok", true)) and not bool(g.equip(led.list_items(0).filter(func(i: ItemModel) -> bool: return i.base_id == "kit.bread")[0].item_id, "main_hand").get("ok", true)), "IL1 a sword is no hat")
	var rows := GearCatalog.stat_rows(great)
	u.check(g.rival_of(great) == sword and float(rows[0]["value"]) > float(GearCatalog.stat_rows(sword)[0]["value"]), "IL1 the card can set the axe against the sword: it hits harder", rows[0])
	var told := ItemCard.against_lines(great, sword)
	u.check(told.size() == 3 and told[0].contains("arming sword") and told[1].contains("Better") and told[1].contains("hits harder") and told[2].contains("Worse") and told[2].contains("heavier"),
		"IL1 and says so in words: better in this, worse in that", told)
	u.check(ItemCard.against_lines(sword, sword).size() == 1, "IL1 a thing like his own is called just as good", ItemCard.against_lines(sword, sword))
	var raw: Array = []
	for it: ItemModel in led.list_items(0):
		for r: Dictionary in GearCatalog.stat_rows(it):
			if String(r["label"]).contains(".") or String(r["text"]).contains("{") or String(r["text"]).contains("items.stat") or String(r["text"]) == "":
				raw.append([it.base_id, r["label"], r["text"]])
	u.check(raw.is_empty(), "IL1 every line of a card is said in words", raw)

	# IL2
	var kg0 := float(led.slot_state(0)["encumbrance_kg"])
	var loaf: ItemModel
	for i in 3:
		loaf = GearMaker.make(led.data, "bread", GearMaker.context(s, me, "middling", i))
		loaf.display_name = "Heel of bread"
		g.take_new(loaf)
	var st := g.stacks().filter(func(x: Dictionary) -> bool: return (x["item"] as ItemModel).base_id == "kit.bread")
	var n := int((st[0] as Dictionary)["count"]) if not st.is_empty() else 0
	u.check(n >= 3 and float(led.slot_state(0)["encumbrance_kg"]) > kg0 + 0.8, "IL2 bread lies in one stack (%d) and weighs what it weighs" % n, led.slot_state(0)["encumbrance_kg"])
	g.set_quick(3, {"kind": "item", "item_id": loaf.item_id})
	var ate := g.press(3)
	u.check(bool(ate.get("ok", false)) and float(ate["food"]) > 0.0 and led.get_item(0, loaf.item_id) == null and not g.quick(3).is_empty(), "IL2 one is eaten and the next takes its place on the bar", ate)
	var hits := int(sword.condition["max_durability_hits"])
	var d0 := float(GearCatalog.moveset(sword)["base_damage"])
	led.submit_command(0, "wear_item", {"item_id": sword.item_id, "hits_lost": int(hits * 0.75)})
	u.check(String(sword.condition["state"]) == "damaged" and float(GearCatalog.moveset(sword)["base_damage"]) < d0, "IL2 a badly worn sword bites less")
	var stone := GearMaker.make(led.data, "whetstone", GearMaker.context(s, me))
	g.take_new(stone)
	# Cloud W (spec P26, MendRules): a stone made any wreck whole for nothing, so nobody needed a forge. It keeps the edge of a
	# blade in good order; one that is worn is mended at a forge (tests/w_travel/test_w_mend_live.gd). So: refused, then used.
	u.check(not bool(g.use_item(stone.item_id).get("ok", true)) and String(sword.condition["state"]) == "damaged", "IL2 a whetstone does not mend a badly worn sword")
	led.submit_command(0, "repair_item", {"item_id": sword.item_id})
	led.submit_command(0, "wear_item", {"item_id": sword.item_id, "hits_lost": int(hits * 0.3)})
	u.check(bool(g.use_item(stone.item_id).get("ok", false)) and int(sword.condition["durability_hits"]) == hits and g.item(stone.item_id) != null, "IL2 the whetstone brings the edge back and is not used up")

	# IL3
	var drop := {"id": "loot_1", "source_id": "bandit_skirmisher", "archetype": "flanged_mace", "material_tier": "iron", "shield_kind": "buckler", "foe_no": 99, "name": "Crag Skirmisher"}
	var body := LootBody.of_drop(s, drop)
	var bases := body.items.map(func(i: ItemModel) -> String: return i.base_id)
	u.check(String(bases[0]) == ItemSources.foe_weapon("flanged_mace", 99, s.world_seed) and "shd.buckler" in bases and body.coin_cp > 0, "IL3 he has the weapon he fought with, his buckler and some coin", bases)
	var coin0 := s.purse.coin(0)
	var first := body.items[0]
	var left := body.items.size()
	body.take(first, 0)
	u.check(body.items.size() == left - 1 and g.item(first.item_id) == first and s.purse.coin(0) == coin0, "IL3 one thing taken, the rest left lying")
	var got := body.take_all(0)
	u.check(body.empty() and s.purse.coin(0) == coin0 + int(got["coin_cp"]) and int(s.surfaces.coin_of(0)) == s.purse.coin(0), "IL3 the coin goes into the one purse", got)
	var chest := LootBody.home_chest(s, 0, s.active_settlement_id)
	var kg1 := float(led.slot_state(0)["encumbrance_kg"])
	chest.put(gid, 0)
	u.check(float(led.slot_state(0)["encumbrance_kg"]) < kg1 and not led.list_items(0).has(great) and chest.items.has(great) and g.quick_cell_of(gid) == 0 and not bool(g.equip(gid).get("ok", true)),
		"IL3 what lies in the chest weighs nothing, leaves the bar and cannot be drawn from afar")
	g.drop(first.item_id, {"settlement": "x", "mm": [1000, 0, 2000]})
	u.check(g.heaps().size() == 1 and not led.list_items(0).has(first), "IL3 a thing laid down lies on the ground")

	# IL4
	var shop := ItemTrade.open(s, 0, "smith")
	var names := shop.stock.map(func(i: ItemModel) -> String: return i.base_id)
	u.check(shop.stock.size() >= 6 and str(names) == str(ItemTrade.open(s, 0, "smith").stock.map(func(i: ItemModel) -> String: return i.base_id)), "IL4 the smith's rack is the same rack when you look again (%d things)" % shop.stock.size(), names)
	s.surfaces.credit_coin(0, -s.surfaces.coin_of(0))
	s.purse.adopt(0)
	u.check(String(shop.buy(shop.stock[0]).get("why", "")) == "coin", "IL4 no coin, no sword")
	s.surfaces.credit_coin(0, 2000)
	s.purse.adopt(0)
	var want := shop.stock[0]
	var cost := shop.ask(want)
	var b := shop.buy(want)
	u.check(bool(b.get("ok", false)) and s.purse.coin(0) == 2000 - cost and g.item(int(b["item_id"])) != null and shop.stock.size() == names.size() - 1
			and not want.is_stolen(), "IL4 bought for %d coin, and it is off the rack" % cost, b)
	var pay := shop.pays(want)
	var sl := shop.sell(int(b["item_id"]))
	u.check(bool(sl.get("ok", false)) and pay < cost and s.purse.coin(0) == 2000 - cost + pay and shop.stock.size() == names.size(), "IL4 sold back for %d: he must live too, and it hangs there again" % pay)
	u.check(shop.refuses(g.stacks().filter(func(x: Dictionary) -> bool: return (x["item"] as ItemModel).base_id == "kit.bread")[0]["item"]) != "" and ItemTrade.open(s, 0, "market").stock.size() >= 10, "IL4 a smith does not buy bread; the market stall has food, cloth and tools")

	# IL5
	var found := {}
	for place in 60:
		for week in 3:
			for kp: String in ["smith", "market"]:
				for e: Dictionary in ItemSources.shop_plan(kp, 100 + place, week, 1, [120, 900, 9000][place % 3]):
					found[String(e["base"])] = "shop"
	for arch: String in ItemSources.doc()["foes"]:
		for foe in 24:
			found[ItemSources.foe_weapon(arch, foe, 1)] = "foe"
	var none: Array[String] = []
	for r: Dictionary in WeaponLoadoutController.get_all_weapon_entries():
		if not found.has(String(r["id"])) and not String(r["id"]) in ["wpn.unarmed.fists", "wpn.unarmed.gauntlet", "wpn.thrown.rock"] and not ItemSources.held_back(String(r["id"])):
			none.append(String(r["id"]))
	u.check(none.is_empty(), "IL5 every weapon can be found somewhere (%d kinds seen)" % found.size(), none)
	# What does nothing yet is nowhere to be had: not on a board, not in a fisher's hands. Planted: with the list empty it is.
	var had := func() -> Array:
		var seen := {}
		for place in 60:
			for e: Dictionary in ItemSources.shop_plan("market", 100 + place, 0, 1, 9000):
				seen[String(e["base"])] = true
		for p in 300:
			for e: Dictionary in StartGear.weapons_for("fisher", 1, 100 + p, "coastal_fen"):
				seen[String(e["base"])] = true
		return ["wpn.thrown.net", "wpn.thrown.flask"].filter(func(id: String) -> bool: return seen.has(id))
	var sizes := [ItemSources.shop_plan("market", 103, 0, 1, 9000).size()]
	var none_had: Array = had.call()
	var list: Array = ItemSources.doc()["held_back"]
	ItemSources.doc()["held_back"] = []
	var open_had: Array = had.call()
	sizes.append(ItemSources.shop_plan("market", 103, 0, 1, 9000).size())
	ItemSources.doc()["held_back"] = list
	u.check(none_had.is_empty() and list.size() == 2, "IL5 net and flask are held back until they work", none_had)
	u.check(open_had.size() == 2, "IL5 planted: off the list, both are to be had", open_had)
	u.check(sizes[0] == sizes[1], "IL5 and the boards keep their places", sizes)
	var small := {}
	for place in 40:
		for e: Dictionary in ItemSources.shop_plan("smith", 100 + place, 0, 1, 120):
			small[String(e["base"])] = true
	u.check(not small.has("wpn.blade.great") and not small.has("arm.cuirass"), "IL5 a hamlet's smith has no greatsword or cuirass")

	# IL6
	g.equip(sword.item_id)
	var before := RealmRng.canonical_json(led.to_slot_save_dict(0))
	var path := OS.get_user_data_dir().path_join("item_loop.rlmsav")
	var sv := s.save_valley(path)
	var s2 := ValleySession.new()
	s2.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 0})
	var ld := s2.load_valley(path)
	var g2 := PlayerGear.of(s2, 0)
	u.check(bool(sv.get("ok", false)) and bool(ld.get("ok", false)), "IL6 saved and loaded", [sv.get("error", ""), ld.get("error", "")])
	u.check(RealmRng.canonical_json(s2.m9_world.item_ledger.to_slot_save_dict(0)) == before, "IL6 the ledger comes back byte for byte")
	var lo2 := WeaponLoadoutController.new(0)
	g2.sync_loadout(lo2)
	u.check(g2.in_hand() != null and g2.in_hand().item_id == sword.item_id and lo2.get_active_slot() == 1 and String(g2.quick(7).get("name", "")) == "Flame" and g2.quick_cell_of(dagger.item_id) == 6
			and LootBody.home_chest(s2, 0, s2.active_settlement_id).items.size() == 1 and g2.heaps().size() == 1, "IL6 hands, bar, chest and heap are as they were left")
	u.check(ItemTrade.open(s2, 0, "smith").stock.size() == shop.stock.size(), "IL6 the smith remembers what he sold this week")

	# IL7
	var old := ItemLedger.new(led.data, 1)
	old.join_player(0, 7, "Old")
	old.add_item(0, GearMaker.make(led.data, "wpn.blade.arming", {"seed": 1, "person": 7}), "main_hand")
	var og := PlayerGear.new(old, 0)
	var made := og.adopt_old_loadout({"active_slot": 3, "slots": {"1": {"weapon_id": "wpn.blade.arming", "material_tier": "steel", "shield_id": "shd.heater"},
		"2": {"weapon_id": "wpn.heavy.great_axe", "material_tier": "iron", "shield_id": ""}, "3": {"weapon_id": "wpn.ranged.longbow", "material_tier": "iron", "shield_id": ""}, "4": {"weapon_id": "wpn.blunt.staff", "archetype": "spell_staff", "material_tier": "masterwork_gilt", "shield_id": ""}}}, {"seed": 1, "person": 7})
	u.check(made == 4 and og.in_hand().base_id == "wpn.ranged.longbow" and og.quick_cell_of(og.worn("main_hand").item_id) == 3 and old.list_items(0).size() == 5, "IL7 an old journey's hero keeps his four arms and shield as real things", made)

	# IL8
	var bare := PlayerGear.of(s, 1)
	u.check(g.turned("torso", "cut") > 0.1 and bare.turned("torso", "cut") == 0.0 and g.turned("torso", "cut") < 0.86, "IL8 the gambeson turns part of a cut; a tunic does not (%.2f)" % g.turned("torso", "cut"))
	var kit := WornLook.kit_of(g)
	u.check(kit["tunic"] == &"gear_madder" and (kit["pieces"] as Dictionary).get("arms") == "quilt" and int(kit["pieces"]["boots"]) == 3, "IL8 the body is drawn in the arming coat and boots he wears", kit)
	g.unequip("torso:under")
	u.check(WornLook.kit_of(g)["tunic"] != &"gear_madder", "IL8 taken off, it is gone from the body")
	var h1 := led.slot_hash(1)
	g.press(1)
	g.press(6)
	u.check(led.slot_hash(1) == h1 and str(bare.stacks().size()) != "0", "IL8 the second player's things have not moved")
	_models(u)
	quit(u.finish())


## Every weapon there is can be drawn as itself, and carries what its hold needs.
func _models(u: RefCounted) -> void:
	var missing: Array[String] = []
	var n_items := 0
	var models: Dictionary = WeaponMeshFactory.MODEL_OF.duplicate()
	models["wpn.blunt.staff"] = "quarterstaff"          # GearCatalog.weapon_view: a plain staff, not a caster's
	for id: String in models:
		var model := String(models[id])
		if model == "":
			continue
		n_items += 1
		var n := ItemModels.build(model, "steel")
		var mi := n.get_node_or_null("Mesh") as MeshInstance3D
		var it := VoxelGear.item(model)
		var ok := mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0
		ok = ok and (not bool(it.get("butt", false)) or (float(n.get_meta(&"butt_m", 0.0)) > 0.0 and is_equal_approx(float(n.get_meta(&"butt_m")), -mi.mesh.get_aabb().position.z)))
		ok = ok and bool(it.get("hang", false)) == (n.get_node_or_null("Hang") != null)
		if n is VoxelGear.BowRig:
			var bow := n as VoxelGear.BowRig
			bow.set_draw_amount(1.0)
			ok = ok and bow.mesh_inst.mesh == VoxelGear._mesh(model, "steel", bow.frames.size() - 1)
		if not ok:
			missing.append("%s (%s)" % [id, model])
		n.free()
	u.check(missing.is_empty() and n_items == 30, "IL9 %d weapons are drawn as themselves; hafts stand, cord hangs, each bow draws as itself" % n_items, missing)
