extends SceneTree
## B8 modding kit, end to end from player commands (docs/MODDING.md, docs/cloud/t/REACH_MODS.md).
## The worked example pack tools/mod_lint/examples/heathland_kit adds, as data only, one biome, one culture, one
## building, one quest (an errand), one item and one spell. This test:
##   M1  puts the pack in an isolated mods folder (REALM_MODS_DIR) and turns it on in the Mod Manager's model (the
##       title's Mods link: SettingsModsSaveModel), which writes enabled.json; restarting the game loads the pack
##   M2  New Journey (WorldSetupModel: the realm's rules, then the boot options) boots the valley (ValleySession)
##   M3  biome: in the biome registry, the region's worldgen inputs, and the country the New Journey's
##       "biomes.enabled" choice plans
##   M4  culture: an origin culture on the New Journey's settlement picker, in the settlement planner's registry, chosen
##       for the heath's hamlets, and its holidays set the opening's start day
##   M5  building: in the structure registry, raised as its model by that model's builder, and placed by the
##       settlement planner in the heath's outlying settlements
##   M6  quest: the errand is posted on Belorgard's notice board, taken into the journal, and handed in with the
##       goods bought at the market (the canonical buy)
##   M7  item: the errand's reward hoard puts the pack's item in the player's inventory (ItemLedger)
##   M8  spell: the errand teaches the pack's spell: it joins the player's spells, is selected with the spell key's
##       cycle and is cast through MagicSystem's validation
##   M9  with the pack turned off again (Mod Manager, restart), none of the six is there
##   godot --headless --path game --script res://tests/modkit/test_modkit_pack_e2e.gd

const U := preload("res://people/tests/t_util.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const _JourneyStart := preload("res://scenes/valley/journey_start.gd")
const PACK := "heathland_kit"
const BIOME := "ember_heath"
const CULTURE := "heathkin"
const BUILDING := "peat_shed"
const MODEL := "barn"
const ERRAND := "peat_for_the_hearth"
const ITEM := "heath_charm"
const SPELL := "peat_spark"

var u: Object = null
var _mods := ""


func _initialize() -> void:
	u = U.new("modkit_pack_e2e")
	_run()
	quit(u.finish())


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for d: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(d), dst.path_join(d))


func _restart() -> void:
	# What a restart of the game does to the data: the pack set and every cache built from data are read again.
	DataPacks.reset()
	DataRoot.clear_cache()
	StructureRegistry.clear_cache()
	SettlementPlanner.clear_cache()


func _manager() -> SettingsModsSaveModel:
	var mm := SettingsModsSaveModel.new(null, 0, null, true, _mods)
	return mm


func _run() -> void:
	var src := ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path()
	_mods = OS.get_user_data_dir().path_join("modkit_e2e_mods")
	_copy_tree(src, _mods.path_join(PACK))
	OS.set_environment("REALM_MODS_DIR", _mods)
	OS.set_environment("REALM_NO_MODS", "")
	_restart()
	u.check(not DataRoot.load_json("quests/errands.json").get("errands", []).any(func(r: Dictionary) -> bool: return String(r.id) == ERRAND),
		"M1 a pack in the mods folder does nothing until it is turned on")

	# M1 the Mod Manager turns it on; the list is kept on disk; the next start loads it
	var mm := _manager()
	var cards: Array = mm.mod_pack_cards()
	var listed := cards.any(func(c: Dictionary) -> bool: return String(c.get("id", "")) == PACK)
	u.check(listed, "M1 the Mod Manager lists the pack in the mods folder", cards.size())
	var on := mm.set_pack_enabled(PACK, true)
	var keep := mm.write_enabled_manifest()
	u.check(bool(on.get("ok", false)) and bool(keep.get("ok", false)) and FileAccess.file_exists(_mods.path_join("enabled.json")),
		"M1 turned on in the Mod Manager and kept in enabled.json", [on.get("message", ""), keep.get("message", "")])
	_restart()
	var layer_ids: Array = DataPacks.layers().map(func(l: Dictionary) -> String: return String(l.get("id", "")))
	u.check(layer_ids.has("pack:" + PACK), "M1 after a restart the pack is a data layer", layer_ids)
	var rep: Dictionary = DataPacks.report()
	u.check(int(rep.get("errors", 0)) == 0, "M1 the pack loads with no refused file or row", rep.get("errors", 0))

	# M2 New Journey: the realm's rules (the heath as the country's only surface biome), then the boot
	var ws := WorldSetupModel.new(0)
	ws.set_seed(4242)
	var ov := ws.set_override("biomes.enabled", [BIOME])
	u.check(bool(ov.get("ok", false)), "M2 New Journey takes the pack's biome in the realm's rules", ov)
	var opts := ws.build_boot_opts()
	opts["opening_start"] = false
	var s := ValleySession.new()
	var boot := s.boot(opts)
	u.check(bool(boot.get("ok", false)), "M2 the journey boots into the valley", boot.get("error", ""))
	if not bool(boot.get("ok", false)):
		return

	# M3 biome
	u.check(Array(BiomeLoader.canonical_biome_ids()).has(BIOME), "M3 the biome is in the biome registry")
	var bl := BiomeLoader.new()
	u.check(String(bl.load_biome(BIOME).get("id", "")) == BIOME, "M3 the biome file loads through the layered loader")
	var inputs_ids: Array = RegionPlanInputs.load_biomes().map(func(b: Dictionary) -> String: return String(b.id))
	u.check(inputs_ids.has(BIOME), "M3 the region's worldgen inputs offer the biome", inputs_ids.size())
	var setls: Array = s.chronicle.call(&"get_settlements")
	var plan := RegionDesign.make_plan(int(opts.seed), setls, int(s.active_settlement_id), ws.overrides)
	u.check(not plan.has("error"), "M3 the country plans with the pack's biome", plan.get("error", ""))
	var pb: Array = (plan.get("biomes", {}) as Dictionary).get("ids", [])
	var hb: Array = (plan.get("hamlets", []) as Array).map(func(h: Dictionary) -> String: return String(h.get("biome", "")))
	# The hub keeps Belorgard's own ground (the valley around the arrival town); the country beyond takes the choice.
	u.check(pb.has(BIOME) and hb.count(BIOME) >= 1, "M3 New Journey's biome choice plans hamlets of the country on the heath", [pb, hb])

	# M4 culture
	var sp := M6SpawnPicker.new()
	var origins: Array = (sp.get(&"_cultures_ordered") as Array).map(func(c: Dictionary) -> String: return String(c.get("id", "")))
	u.check(origins.has(CULTURE), "M4 the culture is an origin on the New Journey's settlement picker", origins)
	var reg_cultures: Array = SettlementPlanner.cultures().map(func(c: Dictionary) -> String: return String(c.id))
	u.check(reg_cultures.has(CULTURE), "M4 the culture is in the settlement planner's culture registry")
	var picked := SettlementPlanner.culture_of({"biome": BIOME}, {}, int(opts.seed), 1)
	u.check(picked == CULTURE, "M4 a heath hamlet the Chronicle does not name is the pack's culture", picked)
	var hol := _JourneyStart.core_holidays(CULTURE)
	u.check(not hol.is_empty(), "M4 the culture's holidays set an opening start day", hol.size())

	# M5 building
	var cat := StructureRegistry.load_catalog()
	u.check(cat.has(StringName(BUILDING)), "M5 the building type is in the structure registry")
	u.check(StructureRegistry.model_of(StringName(BUILDING)) == StringName(MODEL)
			and StructureRegistry.builder_for(StringName(BUILDING)) == StructureRegistry.builder_for(StringName(MODEL)) and StructureRegistry.builder_for(StringName(BUILDING)) != &"",
		"M5 the type is raised by its model's builder", StructureRegistry.builder_for(StringName(BUILDING)))
	var bplan: Variant = StructureRegistry.plan_for(StringName(BUILDING), {"seed": 7})
	u.check(bplan is Dictionary and not (bplan as Dictionary).is_empty() and String((bplan as Dictionary).get("registry_type_id", "")) == BUILDING,
		"M5 the type plans as a building of its own id")
	var placed := _planned_buildings(plan, int(opts.seed))
	u.check(placed.size() > 0 and placed.all(func(b: Dictionary) -> bool: return String(b.model) == MODEL),
		"M5 the settlement planner places the building in the heath's settlements, raised as its model", placed.size())

	# M6 quest, M7 item, M8 spell
	var bd: ValleyQuestBoard = s.quest_board
	var qid := ValleyErrands.quest_id_of(ERRAND)
	var notice := _notice(bd, qid)
	u.check(not notice.is_empty() and String(notice.get("source", "")) == "errand" and String(notice.title) != "",
		"M6 the errand is posted on the notice board", notice.get("title", ""))
	var acc := bd.accept(0, qid)
	u.check(bool(acc.get("ok", false)) and String(s.quest_log.get_entry(0, qid).get("status", "")) == "active",
		"M6 taken from the board into the journal", acc)
	u.check(not bool(_notice(bd, qid).get("ready", true)) and not bool(bd.turn_in(0, qid).get("ok", true)),
		"M6 it cannot be handed in before the goods are in the pack")
	var coin0 := s.surfaces.coin_of(0)
	var goods0 := s.surfaces.goods_of(0, &"timber")
	s.surfaces.submit(0, &"buy", {source = &"market", good = &"timber", qty = 2})
	s.surfaces.flush()
	u.check(s.surfaces.goods_of(0, &"timber") == goods0 + 2, "M6 the goods are bought at the market (the canonical buy)")
	u.check(bool(_notice(bd, qid).get("ready", false)), "M6 the board offers to take the goods")
	var items0 := _item_keys(s)
	var done := bd.turn_in(0, qid)
	u.check(bool(done.get("ok", false)) and String(s.quest_log.get_entry(0, qid).get("status", "")) == "completed",
		"M6 handed in at the board: the journal entry is completed", done)
	u.check(s.surfaces.goods_of(0, &"timber") == goods0 and s.surfaces.coin_of(0) > coin0 - 1000,
		"M6 the goods leave the pack and the coin is paid", [s.surfaces.coin_of(0), coin0])
	u.check(_notice(bd, qid).is_empty(), "M6 a finished errand leaves the board")
	var items1 := _item_keys(s)
	u.check(items1.count(ITEM) == items0.count(ITEM) + 1, "M7 the pack's item is in the player's inventory", items1)
	var caster := ValleySpellCaster.new().setup({})
	caster.bind_session(s)
	caster.register_player(0, 9001)
	var names: Array = caster.spells_of(0).map(func(e: Dictionary) -> String: return String(e.bolt))
	u.check(names.has(SPELL) and caster.data.spell(SPELL).size() > 0, "M8 the spell is learned and joins the player's spells", names)
	var sel := {}
	for _i in names.size():
		sel = caster.cycle_spell(0, 1)
		if String(sel.get("bolt", "")) == SPELL:
			break
	u.check(String(sel.get("bolt", "")) == SPELL and String(sel.get("name", "")) != SPELL, "M8 the spell key's cycle selects it by its name", sel.get("name", ""))
	var cast := caster.cast(0, Vector3(0, 1, 0), Vector3(0, 1, 6))
	u.check(String(cast.get("spell", "")) == SPELL and String(cast.get("why", "")).find("unknown spell") < 0,
		"M8 cast: MagicSystem knows the spell", cast)
	caster.free()

	# M9 off again: none of the six
	mm = _manager()
	mm.set_pack_enabled(PACK, false)
	mm.write_enabled_manifest()
	_restart()
	u.check(not Array(BiomeLoader.canonical_biome_ids()).has(BIOME) and not StructureRegistry.load_catalog().has(StringName(BUILDING))
			and not SettlementPlanner.cultures().any(func(c: Dictionary) -> bool: return String(c.id) == CULTURE)
			and not ValleyErrands.new(null).rows().any(func(r: Dictionary) -> bool: return String(r.get("id", "")) == ERRAND) and MagicData.new().load_all().spell(SPELL).is_empty()
			and CraftingData.new().loot_items.get(ITEM) == null,
		"M9 turned off in the Mod Manager, after a restart none of the six is there")


func _notice(bd: ValleyQuestBoard, qid: String) -> Dictionary:
	for n: Dictionary in bd.notices(0):
		if String(n.quest_id) == qid:
			return n
	return {}


func _item_keys(s: ValleySession) -> Array:
	var out: Array = []
	var led: ItemLedger = s.m9_world.item_ledger
	for it: ItemModel in led.list_items(0):
		out.append(String(it.base_id))
	return out


## The buildings the settlement planner places in the country's outlying settlements (as RegionSites.plan asks it).
func _planned_buildings(plan: Dictionary, seed_v: int) -> Array:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed_v)
	var d := RegionDesign.new()
	d.setup(bel, seed_v, plan, true)
	var out: Array = []
	for rec: Dictionary in d.settlement_recs:
		for b: Dictionary in rec.get("buildings", []):
			if String(b.get("type", "")) == BUILDING:
				out.append(b)
	return out
