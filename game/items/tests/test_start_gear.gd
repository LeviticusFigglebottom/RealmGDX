extends SceneTree
## Items lane: what a player owns on the first morning, by who they are (owner, 2026-12-21: no default weapons).
##   SG1  every row of start_gear.json and items.json is something GearMaker can make, and wears where it says
##   SG2  eight kinds of start boot a real ValleySession and own exactly what they should: a blade, a bow, a staff and a
##        sword-and-spark character, a ready-made one, a taken-over beggar, scribe, soldier and ruler, a made-up life from
##        its card, and a traveller nobody described
##   SG3  the beggar and the scribe own no weapon, fight with fists, and a first weapon found goes to the empty hand
##   SG4  the same person owns the same things in the same world; another person of the role need not
##   SG5  the card's words are the things (a take-over gives what New Journey's page said)
##   godot --headless --path game --script res://items/tests/test_start_gear.gd

const U := preload("res://people/tests/t_util.gd")


func _initialize() -> void:
	_go.call_deferred()


static func owned(led: ItemLedger, slot := 0) -> Array[String]:
	var out: Array[String] = []
	for it: ItemModel in led.list_items(slot):
		out.append(it.base_id)
	out.sort()
	return out


static func arms(led: ItemLedger, slot := 0) -> Array[String]:
	return owned(led, slot).filter(func(b: String) -> bool: return b.begins_with("wpn.") or b.begins_with("shd."))


func _boot(opts: Dictionary) -> ValleySession:
	var s := ValleySession.new()
	var o := {"preset": "old_empire", "seed": 1, "jump_in_year": 2}
	o.merge(opts, true)
	var r := s.boot(o)
	if not bool(r.get("ok", false)):
		push_error("boot: %s" % str(r.get("error", "")))
	return s


func _go() -> void:
	var u = U.new("start_gear")
	var data := CraftingData.new()

	# SG1
	var bad: Array[String] = []
	var plans: Array = [StartGear.plan_wayfarer()]
	for d: String in StartGear.doc()["dress"]:
		plans.append((StartGear.doc()["dress"][d] as Array).map(func(r: Variant) -> Dictionary: return StartGear._entry(r)))
	for role: String in StartGear.doc()["roles"]:
		for p in 6:
			plans.append(StartGear.plan_takeover(role, 1, 100 + p, "steppe" if p % 2 else "coastal_fen"))
	for n: String in StartGear.doc()["names"]:
		if n != "_doc":
			plans.append(StartGear.plan_background([n]))
	var made := 0
	for p: Array in plans:
		for e: Dictionary in p:
			var it := GearMaker.make(data, String(e["base"]), {"seed": 1, "person": 5}, e["opts"])
			if it == null:
				bad.append(String(e["base"]))
				continue
			made += 1
			if bool((e["opts"] as Dictionary).get("wear", false)) and GearCatalog.slots_for(it).is_empty():
				bad.append("%s wears nowhere" % String(e["base"]))
	for sec: String in ["wear", "things"]:
		for id: String in GearCatalog.doc()[sec]:
			if GearMaker.make(data, id, {}) == null:
				bad.append(id)
	for row: Dictionary in WeaponLoadoutController.get_all_weapon_entries() + WeaponLoadoutController.get_all_shield_entries():
		var it := GearMaker.make(data, String(row["id"]), {"seed": 3, "person": 9})
		if it == null or (GearCatalog.kind(it) == &"weapon" and String(GearCatalog.moveset(it).get("archetype", "")) == ""):
			bad.append(String(row["id"]))
	for r_v: Variant in CombatData.combat("armour_pieces").get("pieces", []):
		var it := GearMaker.make(data, String((r_v as Dictionary)["id"]), {"seed": 3, "person": 9})
		if it == null or GearCatalog.slots_for(it).is_empty() or WornLook.look_of(it).is_empty():
			bad.append(String((r_v as Dictionary)["id"]))
	u.check(bad.is_empty() and made > 200, "SG1 every start, garment, thing, weapon, shield and armour piece can be made and worn (%d made)" % made, bad)

	# SG2 creator starts
	var want := {
		"blade": ["shd.heater", "wpn.blade.arming", "wpn.short.dagger"],
		"bow": ["wpn.ranged.longbow", "wpn.short.dagger"],
		"staff": ["wpn.blunt.staff", "wpn.short.dagger"],
		"hybrid": ["wpn.blade.arming", "wpn.blunt.staff"],
	}
	var hand := {"blade": "wpn.blade.arming", "bow": "wpn.ranged.longbow", "staff": "wpn.blunt.staff", "hybrid": "wpn.blade.arming"}
	for disc: String in want:
		var c := CreatorRules.default_creator()
		c["discipline"] = disc
		c = CreatorRules.finalize(c)
		var s := _boot({"creator": c, "background": CreatorJourney.background_with_creator({"id": "x", "archetype": "market_craft", "character_name": "T"}, c)})
		var led: ItemLedger = s.m9_world.item_ledger
		var g := PlayerGear.of(s, 0)
		u.check(str(arms(led)) == str(want[disc]), "SG2 %s owns exactly its discipline's arms" % disc, arms(led))
		u.check(g.in_hand() != null and g.in_hand().base_id == String(hand[disc]) and g.quick_cell_of(g.in_hand().item_id) == 1, "SG2 %s starts with it in hand, on cell 1" % disc, g.quick(1))
		var kit_ok := true
		for k: Variant in c["derived"]["kit"]:
			kit_ok = kit_ok and (owned(led).has("kit." + String(k)) or String(k) in ["gambeson", "leather_jack"])
		u.check(kit_ok and g.worn("legs:mid") != null and g.worn("feet:mid") != null, "SG2 %s has its kit in the pack and its clothes on" % disc, owned(led))
		if disc == "staff":
			u.check(GearCatalog.is_focus(g.in_hand()), "SG2 the hedge-staff answers to spells")
		s.release()
	var pc := CreatorRules.pregen_creator("hunter")
	var sp := _boot({"creator": pc})
	u.check(str(arms(sp.m9_world.item_ledger)) == str(want["bow"]) and owned(sp.m9_world.item_ledger).has("kit.smoked_venison"), "SG2 the ready-made hunter has her bow, knife and venison", owned(sp.m9_world.item_ledger))
	sp.release()

	# SG2 take-overs: real people of the world
	var probe := _boot({})
	var by_role := {}
	for n: Dictionary in probe.chronicle.call(&"get_notables", 0):
		if int(n.get("age", 0)) >= 16 and int(n.get("residence", 0)) != 0 and not by_role.has(String(n["role"])):
			by_role[String(n["role"])] = n
	u.check(true, "roles living in this world: %s" % str(by_role.keys()))
	var wayf := owned(probe.m9_world.item_ledger)
	u.check(str(arms(probe.m9_world.item_ledger)) == str(["wpn.short.knife"]) and wayf.has("kit.bread") and PlayerGear.of(probe, 0).worn("cloak:cloak") != null,
		"SG2 a traveller nobody described owns a bread knife and no other weapon", wayf)
	probe.release()
	for role: String in ["beggar", "scholar", "soldier", "ruler"]:
		var pid := int((by_role.get(role, {}) as Dictionary).get("id", 0))
		var plan := StartGear.plan_takeover(role, 1, pid if pid != 0 else 4242, "temperate_meadow", "")
		var opts := {"background": {"id": "t", "takeover": true, "role": role, "things": plan, "starting_coin": StartGear.coin_of(role), "archetype": "adopt_notable"}}
		if pid != 0:
			opts["adopt_person"] = pid
			opts["settlement_id"] = int((by_role[role] as Dictionary)["residence"])
		var s := _boot(opts)
		var led: ItemLedger = s.m9_world.item_ledger
		var want_ids: Array[String] = []
		for e: Dictionary in plan:
			var b := String(e["base"])
			want_ids.append(b if b.contains(".") else "kit." + b)
			if bool((e["opts"] as Dictionary).get("arrows", false)):
				want_ids.append("kit." + ItemSources.shots_for(b))
		want_ids.sort()
		u.check(str(owned(led)) == str(want_ids), "SG2 the %s owns exactly the plan (%d things)" % [role, want_ids.size()], [owned(led), want_ids])
		u.check(s.purse.coin(0) == StartGear.coin_of(role) * 10, "SG2 the %s has their own purse (%d cp)" % [role, s.purse.coin(0)])
		var a := arms(led)
		match role:
			"beggar", "scholar":
				u.check(a.is_empty(), "SG3 the %s owns no weapon" % role, a)
				var g := PlayerGear.of(s, 0)
				var lo := WeaponLoadoutController.new(0)
				g.sync_loadout(lo)
				var mv := lo.get_active_moveset()
				u.check(not lo.is_armed() and lo.build_active_weapon_node() == null and String(mv["family"]) == "unarmed" and (mv["combo_steps"] as Array).size() == 3
						and not CombatProfiles.resolve("unarmed", "tp").is_empty(), "SG3 the %s fights with fists: three blows, no sword drawn" % role, mv.get("archetype"))
				var axe := GearMaker.make(led.data, "wpn.heavy.hatchet", GearMaker.context(s, 77))
				var got := g.take_new(axe)
				g.sync_loadout(lo)
				u.check(bool(got.get("ok", false)) and lo.is_armed() and String(lo.get_active_loadout()["weapon_id"]) == "wpn.heavy.hatchet" and g.quick_cell_of(axe.item_id) > 0,
					"SG3 a first weapon picked up goes to the empty hand and the quick bar", lo.get_active_loadout().get("weapon_id"))
			"soldier":
				u.check(not a.is_empty() and PlayerGear.of(s, 0).in_hand() != null, "SG2 the soldier is armed", a)
			"ruler":
				u.check(a.size() >= 1 and PlayerGear.of(s, 0).worn("ring_0") != null, "SG2 the ruler has arms and the signet", a)
		s.release()

	# SG2 a made-up life from its card
	var card := ["Notched Spear", "Boiled Leather Jerkin", "Signal Horn", "Whetstone"]
	var sb := _boot({"background": {"id": "b", "starting_gear": card, "starting_coin": 7, "archetype": "history_forged"}})
	var gb := PlayerGear.of(sb, 0)
	u.check(str(arms(sb.m9_world.item_ledger)) == str(["wpn.polearm.spear"]) and gb.worn("torso:mid") != null and gb.in_hand() != null and gb.in_hand().display_name == "notched spear"
			and String(gb.in_hand().condition["state"]) == "worn" and sb.purse.coin(0) == 70, "SG2 a made-up life has the spear, jerkin, horn and stone its card names", owned(sb.m9_world.item_ledger))
	sb.release()

	# SG4, SG5
	var p1 := StartGear.plan_takeover("guard", 9, 501, "temperate_meadow")
	u.check(str(p1) == str(StartGear.plan_takeover("guard", 9, 501, "temperate_meadow")), "SG4 the same guard owns the same things")
	var kinds := {}
	for p in 40:
		kinds[str(StartGear.weapons_for("guard", 9, 500 + p))] = true
	u.check(kinds.size() >= 4, "SG4 guards are not all armed alike (%d ways among 40)" % kinds.size())
	var armed := 0
	for p in 100:
		armed += 0 if StartGear.weapons_for("priest", 9, 900 + p).is_empty() else 1
	u.check(armed > 30 and armed < 85, "SG4 some priests carry a staff or mace, some nothing (%d of 100)" % armed)
	var w := StartGear.words(StartGear.plan_takeover("beggar", 1, 7))
	u.check("ragged tunic" in w and "wooden bowl" in w, "SG5 the card says it in words", w)
	quit(u.finish())
