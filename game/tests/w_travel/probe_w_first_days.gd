extends SceneTree
## Cloud W (the lead, 31 December): what a newcomer owns, what the first two days cost him, and what a better blade costs by the third.
## Reads only: a session of each world as the creator's plain man begins it, no scene. The opening's pay is game/quests/data/orientation.json.
##   FD_SEEDS=11,2 godot --headless --path game --script res://tests/w_travel/probe_w_first_days.gd


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var seeds := (OS.get_environment("FD_SEEDS") if OS.get_environment("FD_SEEDS") != "" else "11,2").split(",")
	for preset: String in ["old_empire", "dark_age", "free_cities"]:
		for sd: String in seeds:
			var s := ValleySession.new()
			var c := CreatorRules.default_creator()
			s.boot({"preset": preset, "seed": int(sd), "jump_in_year": 2, "creator": CreatorRules.finalize(c), "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living"}})
			var sf := s.surfaces
			var g := PlayerGear.of(s, 0)
			var mine: Array = []
			var best := 0
			for it: ItemModel in g.ledger.list_items(0):
				mine.append("%s (%d)" % [it.display_name, GearCatalog.price_cp(it)])
				if GearCatalog.kind(it) == &"weapon":
					best = maxi(best, GearCatalog.price_cp(it))
			var smith := ItemTrade.open(s, 0, "smith")
			var stall := ItemTrade.open(s, 0, "market")
			var blades: Array = []
			for it: ItemModel in smith.stock:
				if GearCatalog.kind(it) == &"weapon" and GearCatalog.price_cp(it) > best:
					blades.append([smith.ask(it), it.display_name])
			blades.sort()
			var wear: Array = []
			for it: ItemModel in smith.stock + stall.stock:
				if GearCatalog.kind(it) in [&"armour", &"shield", &"weapon"]:
					var worn := g.rival_of(it)
					if worn == null or GearCatalog.price_cp(it) > GearCatalog.price_cp(worn):
						wear.append([smith.ask(it), it.display_name, worn.display_name if worn != null else "nothing"])
			wear.sort()
			var rack: Array = smith.stock.filter(func(x: ItemModel) -> bool: return GearCatalog.kind(x) == &"weapon").map(func(x: ItemModel) -> String: return "%s %d" % [x.display_name, smith.ask(x)])
			print("FD2 %s %s | better to wear or carry than what he has: %s | all arms on the rack: %s" % [preset, sd, str(wear.slice(0, 6)), str(rack)])
			var food: Array = []
			for it: ItemModel in stall.stock:
				if GearCatalog.kind(it) in [&"food", &"provision", &"drink"] or it.base_id.begins_with("kit.bread") or it.base_id == "bread":
					food.append([stall.ask(it), it.display_name])
			food.sort()
			print("FD %s %s | purse %d | owns %s | bed %d | food off the stall %s | bread corn %d | better blades %s | a shift at the forge %d in %d h" % [preset, sd, sf.coin_of(0), ", ".join(PackedStringArray(mine)), sf.room_rate(&"sunken_flagon", 0),
				str(food.slice(0, 3)), sf.buy_price_for(0, &"grain"), str(blades.slice(0, 4)), int(ValleySurfaces.WORKPLACES[&"smithy"]["wage"]), int(ValleySurfaces.WORKPLACES[&"smithy"]["hours"])])
	quit(0)
