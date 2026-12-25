class_name ValleyEconomyBinding
extends Node
## WS7: binds the valley's per-slot economy, items and progression into the Living Valley, the way the hamlet
## and the inn already bind theirs, with one-line hooks from living_valley.gd:
##   - hub_ctx(): ItemLedger, CraftingData, ProgressionWorld, the Council's counting houses and the Crime page's
##     session for WorldHudOrchestrator.bind_world, so Inventory, Crafting, Market, Character, Companions,
##     Council and Crime show this journey's own data.
##   - One purse: Market trades go through the CommandBus to ValleySurfaces (the authority), and ValleyPurse
##     mirrors the result into every other ledger before the page redraws.
##   - Skills from use: each hit the player lands is a WeaponSkills use of the weapon in hand.
##   - Loot through LootRoller: a picked-up bandit drop becomes a real ItemModel (roll_npc_weapon) plus the
##     outlaw's pack (the "camp_loot" hoard) in the item ledger.
##   - Caravans: the AI carts are the Chronicle's caravan Parties (ValleyCaravanParties): meet, escort, raid.
##   - Q5 re-hosting: the hidden stations' and wild sites' mechanics open from grounded props that exist in the
##     valley (REHOSTS); the rest are listed as props owed in docs/slice/ws7-economy/README.md.
##   - Saves: the player's position, facing and loadout, and the roadside systems' state, ride in every save
##     (ValleyEconomySave.PlayerAdapter) and are put back after Continue or a quick load.
## Per player slot (the host's local_slot); no singletons.

const NODE_NAME := "ValleyEconomyBinding"
const TICK_S := 0.25
const REHOST_RADIUS_M := 2.6
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ArrivalCardT := preload("res://ui/arrival_card.gd")   # b1 safety: the card over a long arrival hold
const BANDIT_HOARD := "camp_loot"

## Q5: legacy mechanics re-hosted on grounded voxel props that already stand in the valley.
## anchor: "smithy" = the forge (ValleyWorld.smithy_pos), "campfire" = the nearest roadside campfire,
## "quarry" = the old quarry (quarry_pos).
const REHOSTS: Array[Dictionary] = [
	{"kind": "station", "id": "royal_stables", "anchor": "smithy", "prop": "valley.economy_binding.the_forges_farrier_anvil", "prompt": "valley.economy_binding.see_the_farrier"},
	{"kind": "station", "id": "travellers_hearth", "anchor": "campfire", "prop": "valley.economy_binding.a_roadside_campfire", "prompt": "valley.economy_binding.sit_by_the_travellers_fire"},
	# The wayside shrine is not here: it is a wild place with its own words and card (cloud Y's ValleyPlaces, "wayshrine"),
	# and the reading of the sky is on that card. Two prompts for one stone was QA audit 2 #7.
	{"kind": "site", "id": "quarry_outcrop", "anchor": "quarry", "prop": "valley.economy_binding.the_old_quarry_face", "prompt": "valley.economy_binding.look_over_the_old_quarry"},
	# Props lane: the mechanics that had no grounded prop now stand on their own (ValleyGroundedProps, anchor
	# "prop:<id>" = that prop's use point).
	{"kind": "station", "id": "sparring_ring", "anchor": "prop:sparring_ring", "prop": "valley.economy_binding.the_drill_rings_tilting_pell", "prompt": "valley.economy_binding.practise_at_the_pell"},
	{"kind": "station", "id": "guild_strongbox", "anchor": "prop:guild_strongbox", "prop": "valley.economy_binding.the_guilds_practice_strongbox", "prompt": "valley.economy_binding.try_the_practice_strongbox"},
	{"kind": "station", "id": "war_council_table", "anchor": "prop:war_council_table", "prop": "valley.economy_binding.the_retinues_map_table", "prompt": "valley.economy_binding.study_the_map_table_the_band"},
	{"kind": "station", "id": "hunters_trailhead", "anchor": "prop:hunters_trailhead", "prop": "valley.economy_binding.the_hunters_spoor_post", "prompt": "valley.economy_binding.read_the_spoor_post"},
	{"kind": "site", "id": "herbalist_glade", "anchor": "prop:herbalist_glade", "prop": "valley.economy_binding.the_herbalists_beds", "prompt": "valley.economy_binding.tend_the_herb_beds"},
	{"kind": "site", "id": "wildlife_tracking_blind", "anchor": "prop:hunters_blind", "prop": "valley.economy_binding.the_hunters_blind", "prompt": "valley.economy_binding.watch_from_the_hunters_blind"},
	{"kind": "encounter", "id": "road_patrol", "anchor": "prop:road_patrol", "prop": "valley.economy_binding.the_road_watchs_checkpoint", "prompt": "valley.economy_binding.speak_with_the_road_watch"},
	{"kind": "encounter", "id": "wandering_minstrel", "anchor": "prop:wandering_minstrel", "prop": "valley.economy_binding.the_minstrels_stool", "prompt": "valley.economy_binding.hear_the_minstrel"},
	# polish-r4: the five waystones (ValleyPillarHub) on their standing stones (ValleyWaystoneStones, anchor
	# "waystone:<id>" = the stone; only in the default game, the legacy kiosks keep their own interact).
	{"kind": "waystone", "id": "grand_guild_post", "anchor": "waystone:grand_guild_post", "prop": "valley.economy_binding.the_guild_waystone", "prompt": "valley.economy_binding.read_the_guild_waystone"},
	{"kind": "waystone", "id": "civic_cathedral_board", "anchor": "waystone:civic_cathedral_board", "prop": "valley.economy_binding.the_abbey_waystone", "prompt": "valley.economy_binding.read_the_abbey_waystone"},
	{"kind": "waystone", "id": "admiralty_wayfarer_post", "anchor": "waystone:admiralty_wayfarer_post", "prop": "valley.economy_binding.the_wayfarers_waystone", "prompt": "valley.economy_binding.read_the_wayfarers_waystone"},
	{"kind": "waystone", "id": "assize_exchequer_pillar", "anchor": "waystone:assize_exchequer_pillar", "prop": "valley.economy_binding.the_assize_waystone", "prompt": "valley.economy_binding.read_the_assize_waystone"},
	{"kind": "waystone", "id": "apothecary_physick_post", "anchor": "waystone:apothecary_physick_post", "prop": "valley.economy_binding.the_physick_waystone", "prompt": "valley.economy_binding.read_the_physick_waystone"},
	# Cloud W craft: forging, cooking and alchemy at the town's stations (ValleyCraftStations, StationCraft).
	{"kind": "craft", "id": "forge", "anchor": "craft:forge", "prop": "valley.economy_binding.the_smithys_forge", "prompt": "valley.economy_binding.work_at_the_forge"},
	{"kind": "craft", "id": "kitchen", "anchor": "prop:flagon_kitchen", "prop": "valley.economy_binding.the_flagons_yard_kitchen", "prompt": "valley.economy_binding.cook_at_the_yard_kitchen"},
	{"kind": "craft", "id": "bench", "anchor": "prop:wise_bench", "prop": "valley.economy_binding.the_wise_womans_bench", "prompt": "valley.economy_binding.brew_at_the_wise_womans_bench"},
	# W crafts two: the loom and the potter's wheel.
	{"kind": "craft", "id": "loom", "anchor": "prop:weavers_loom", "prop": "valley.economy_binding.the_weavers_loom", "prompt": "valley.economy_binding.weave_at_the_loom"},
	{"kind": "craft", "id": "wheel", "anchor": "prop:potters_yard", "prop": "valley.economy_binding.the_potters_wheel", "prompt": "valley.economy_binding.work_at_the_potters_wheel"},
]

var host: Node = null
var session: ValleySession = null
var caravans: ValleyCaravanParties = null
## Lane M: prices with reasons, caravan ETAs and arrivals, small economy news on the LivingClock's midnight.
var news: ValleyEconomyNews = null
var last_skill_use: Dictionary = {}
var last_loot_award: Dictionary = {}
var last_trade: Dictionary = {}

var _market_state: Dictionary = {}
var _accum := 0.0
var _card: InteractionCardPresenter = null
var _card_tid := 0
var _wired_market: Object = null


## The binding under `p_host` (a LivingValley), created on first use.
static func of(p_host: Node) -> ValleyEconomyBinding:
	var _qt := ValleyLife.QB()
	var _qr: ValleyEconomyBinding = of_q73(p_host)
	ValleyLife.QE("valley_economy_binding.of", _qt)
	return _qr


static func of_q73(p_host: Node) -> ValleyEconomyBinding:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyEconomyBinding:
		var b := n as ValleyEconomyBinding
		b._sync_session()
		return b
	var nb := ValleyEconomyBinding.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	nb._sync_session()
	return nb


func _slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q73()
	ValleyLife.QE("valley_economy_binding._slot", _qt)
	return _qr


func _slot_q73() -> int:
	return int(host.get("local_slot")) if host != null else 0


func _sync_session() -> void:
	var _qt := ValleyLife.QB()
	_sync_session_q73()
	ValleyLife.QE("valley_economy_binding._sync_session", _qt)


func _sync_session_q73() -> void:
	var s: Variant = host.get("session") if host != null else null
	if s is ValleySession and s != session:
		session = s as ValleySession
		caravans = ValleyCaravanParties.new(session, Callable(self, &"_traffic_roster"))
		news = ValleyEconomyNews.new(session)
		caravans.eta_source = news
		news.day_news.connect(_on_day_news)
	_bind_news_clock()
	if session != null and session.player_save != null:
		session.player_save.capture_slot = Callable(self, &"capture_player_slot")
		session.player_save.capture_shared = Callable(self, &"capture_shared")
	if session != null and session.surfaces != null and not session.surfaces.command_applied.is_connected(_on_surface_command):
		session.surfaces.command_applied.connect(_on_surface_command)


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q73()
	ValleyLife.QE("valley_economy_binding._exit_tree", _qt)


func _exit_tree_q73() -> void:
	if news != null:
		news.unbind_clock()
	if session != null and session.player_save != null:
		session.player_save.capture_slot = Callable()
		session.player_save.capture_shared = Callable()
	if session != null and session.surfaces != null and session.surfaces.command_applied.is_connected(_on_surface_command):
		session.surfaces.command_applied.disconnect(_on_surface_command)
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


# ------------------------------------------------------------------ hub binding

func ledger() -> ItemLedger:
	var _qt := ValleyLife.QB()
	var _qr: ItemLedger = ledger_q73()
	ValleyLife.QE("valley_economy_binding.ledger", _qt)
	return _qr


func ledger_q73() -> ItemLedger:
	return session.m9_world.item_ledger if (session != null and session.m9_world != null) else null


func crafting_data() -> CraftingData:
	var _qt := ValleyLife.QB()
	var _qr: CraftingData = crafting_data_q73()
	ValleyLife.QE("valley_economy_binding.crafting_data", _qt)
	return _qr


func crafting_data_q73() -> CraftingData:
	return session.m9_world.craft_data if (session != null and session.m9_world != null) else null


## The keys WorldHudOrchestrator.bind_world needs to bind the hub's pages to this journey (merged into its ctx).
func hub_ctx() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = hub_ctx_q73()
	ValleyLife.QE("valley_economy_binding.hub_ctx", _qt)
	return _qr


func hub_ctx_q73() -> Dictionary:
	if session == null:
		return {}
	var slot := _slot()
	session.ensure_hub_models(slot)
	if session.purse != null:
		session.purse.reconcile(slot)
	if host != null and host.has_method(&"_ensure_gear"):
		host.call(&"_ensure_gear")
	return {
		"ledger": ledger(),
		"gear_host": host.get(&"valley_gear") if host != null else null,     # cloud W: without it a thing eaten off the page was gone and did nothing
		"crafting_data": crafting_data(),
		"craft_station": "st.guild_forge",
		"require_materials": true,
		"progression_world": session.progression,
		"m8_econ": session.hub_m8,
		"cc_session": session.hub_cc,
		"political_actions": session.hub_political,  # P5: the Council page's verbs (rank-gated, council_seat)
		"notables_sim": session.hub_notables,
		"market_state": market_state(),
		"skill_trees": skill_trees,           # cloud SK: the Character page's attribute points and perk choices
		"character_sheet": character_sheet,   # cloud SK: who he is and how he is, in words (the Character page's Overview)
		"realm_treasury": realm_treasury,     # the Treasury & Council page's badge: the vault a ruler commands
		"enable_m7_tabs": true,
	}


## The skill trees' screen model of the local player (cloud SK), for the Character page.
func skill_trees() -> SkillTreeModel:
	var _qt := ValleyLife.QB()
	var _qr: SkillTreeModel = skill_trees_q73()
	ValleyLife.QE("valley_economy_binding.skill_trees", _qt)
	return _qr


func skill_trees_q73() -> SkillTreeModel:
	return SkillTreeModel.new(session, _slot()) if session != null else null


## The character sheet of the local player (cloud SK, docs/cloud/sk/SHEET.md), reading his body as it is now.
func character_sheet() -> CharacterSheetModel:
	var _qt := ValleyLife.QB()
	var _qr: CharacterSheetModel = character_sheet_q73()
	ValleyLife.QE("valley_economy_binding.character_sheet", _qt)
	return _qr


func character_sheet_q73() -> CharacterSheetModel:
	if session == null:
		return null
	var m := CharacterSheetModel.new(session, _slot())
	m.body_fn = hero_body
	return m


## The local hero's body this moment, for the sheet: {hp, max_hp, down, stamina, max_stamina, family (of what he holds, ""
## when no weapon skill answers for it), pierce (the share of armour his weapon goes through), mods and moves (what his skills
## and companions do to it, as put on the body), breath (stamina's comeback against a rested one), will, max_will (casters)}.
func hero_body() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = hero_body_q73()
	ValleyLife.QE("valley_economy_binding.hero_body", _qt)
	return _qr


func hero_body_q73() -> Dictionary:
	var a := host.get(&"player_actor") as RigActor if host != null else null
	if a == null or not is_instance_valid(a) or a.vitals == null:
		return {}
	var v := a.vitals
	var usual := float((CombatData.vitals().get("stamina", {}) as Dictionary).get("regen_per_s", 24.0))
	var out := {"hp": v.hp, "max_hp": v.max_hp, "down": a.is_down(), "stamina": v.stamina, "max_stamina": v.max_stamina,
		"family": SkWeaponFx.family_in_hand(host, _slot()), "mods": a.skill_mods.duplicate(), "moves": a.athletic_mods.duplicate(),
		"breath": v.regen_per_s / maxf(0.01, usual) * float(a.athletic_mods.get("wind_mult", 1.0)) * float(a.skill_mods.get("stamina_regen_mult", 1.0))}
	var lo := host.get(&"weapon_loadout") as WeaponLoadoutController
	if String(out["family"]) != "" and lo != null and String(lo.get_active_loadout().get("archetype", "")) != "spell_staff":     # (a staff's row is its bolt's)
		var plain := 0.25 if String(out["family"]) == "ranged" else 0.10       # as the blow and the arrow have it (DungeonFight, LivingValley)
		out["pierce"] = clampf(float(lo.get_active_moveset().get("armor_pierce", plain)) + float(a.skill_mods.get("pierce_add", 0.0)), 0.0, 0.9)
	var b := SkillBook.of(session)
	if b != null and b.has_slot(_slot()) and b.level(_slot(), "elements") + b.level(_slot(), "mysteries") > 0 and host.has_method(&"_valley_spells"):
		var w: Dictionary = (host.call(&"_valley_spells") as ValleySpellCaster).will_of(a.actor_id)
		out["will"] = float(w.cur)
		out["max_will"] = float(w.max)
	return out


## The realm treasury the local slot commands: {realm, treasury, tax} when its person rules the realm they are sworn
## to (Chronicle get_realm_policy through the session's DirectiveDesk), else {}.
func realm_treasury() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = realm_treasury_q73()
	ValleyLife.QE("valley_economy_binding.realm_treasury", _qt)
	return _qr


func realm_treasury_q73() -> Dictionary:
	if session == null or session.chronicle == null or not session.chronicle.has_method(&"get_realm_policy"):
		return {}
	var slot := _slot()
	var pd := session.plot_desk() if session.chronicle.has_method(&"submit_plot") else null
	if pd == null or not pd.is_ruler(slot):
		return {}
	var rs := session.directive_desk().realm_state(slot)
	if int(rs.get("faction", 0)) == 0:
		return {}
	return {"realm": String(rs.get("name", "")), "treasury": int(float(rs.get("treasury", 0.0))),
		"tax": "%.1f" % (float(rs.get("tax_rate", 0.0)) * 100.0)}


## The Market's state, kept as one Dictionary the Market page holds by reference and updated in place from
## ValleySurfaces (merchant purse, stock) after every trade.
func market_state() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = market_state_q73()
	ValleyLife.QE("valley_economy_binding.market_state", _qt)
	return _qr


func market_state_q73() -> Dictionary:
	if session == null:
		return _market_state
	var sid := session.active_settlement_id
	var pb := session.price_board(sid)
	var goods: Array = []
	var sm: Dictionary = session.surfaces.market if session.surfaces != null else {}
	var why: Dictionary = news.price_reasons(sid) if news != null else {}
	for r: Dictionary in pb.get("goods", []):
		var gid := String(r.get("theme_id", "grain"))
		var gsn := StringName(gid)
		var rs: Dictionary = why.get(gid, {})
		goods.append({
			"id": gid,
			"label": String(r.get("label", gid.capitalize())),
			"base_cp": int(ValleySurfaces.BASE_PRICES.get(gsn, 12)),
			# cloud SK: the local slot's own prices (its trade perks), as the stall will charge and pay them.
			"price_cp": session.surfaces.buy_price_for(_slot(), gsn) if session.surfaces != null else int(r.get("shop_buy_cp", 12)),
			# WS5b: the stall's payout itself, so the Market page shows exactly what a sale pays (no 1 cp rounding gap).
			"sell_cp": session.surfaces.sell_price_for(_slot(), gsn) if session.surfaces != null else 0,
			"index_ratio": float(r.get("index_ratio", 1.0)),
			"stock": int((sm.get("stock", {}) as Dictionary).get(gsn, 0)),
			# Lane M: the change since yesterday, the smoothed price and the Chronicle's reason (last_shock_event).
			"trend_pct": float(rs.get("trend_pct", 0.0)),
			"trend_text": String(rs.get("trend_text", "")),
			"price_smoothed": float(rs.get("price_smoothed", float(r.get("price", 1.0)))),
			"cause": String(rs.get("cause", "")),
		})
	var sname := session.settlement_name(sid)
	_market_state.clear()
	_market_state.merge({
		"settlement_id": sid,
		"merchant_id": 3001 + int(host.get("_hamlet_idx")) if host != null else 3001,
		"market_name": ScreenWords.w("valley.economy_binding.market_slate", {"sname": sname}),
		"merchant_name": ScreenWords.w("valley.economy_binding.factor", {"sname": sname}),
		"culture": session.settlement_culture(sid),
		"licence": ScreenWords.w("valley.economy_binding.valley_charter", {"sname": sname}),
		"is_market_day": true,
		"is_fence": false,
		"closed": session.surfaces != null and session.surfaces.market_closed_reason != "",
		"merchant_coin": int(sm.get("merchant_coin", 0)),
		"goods": goods,
		"total_of": func(op: StringName, gid: String, qty: int) -> int: return session.surfaces.trade_total(_slot(), op, StringName(gid), qty),
	}, true)
	var rcol := RealmCollectors.of(session)   # lane M: the bridge toll and the refugees' food prices, with reasons
	if rcol != null:
		_market_state["quote"] = rcol.market_line(_slot())
	_wire_market()
	return _market_state


func _bind_news_clock() -> void:
	var _qt := ValleyLife.QB()
	_bind_news_clock_q73()
	ValleyLife.QE("valley_economy_binding._bind_news_clock", _qt)


func _bind_news_clock_q73() -> void:
	if news == null or host == null:
		return
	var clk: Variant = host.get("living_clock")
	if clk is Object and is_instance_valid(clk) and news.clock != clk:
		news.bind_clock(clk as Object)


## Lane M: after the clock's midnight the Market page shows today's board (not yesterday's snapshot) with reasons.
func _on_day_news(_summary: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_day_news_q73(_summary)
	ValleyLife.QE("valley_economy_binding._on_day_news", _qt)


func _on_day_news_q73(_summary: Dictionary) -> void:
	refresh_market_after_midnight()


func refresh_market_after_midnight() -> void:
	var _qt := ValleyLife.QB()
	refresh_market_after_midnight_q73()
	ValleyLife.QE("valley_economy_binding.refresh_market_after_midnight", _qt)


func refresh_market_after_midnight_q73() -> void:
	if session == null:
		return
	# The clock's own &"prices" job runs this same sync a few frames later; run it now so the page is today's.
	session._sync_market_prices_from_chronicle(session.active_settlement_id)
	market_state()
	var sh := _screens_host()
	if sh != null and sh.is_screen_built(&"market"):
		var ms := sh.get_screen(&"market") as MarketScreen
		if ms != null:
			ms.refresh()


func _screens_host() -> PlayerScreensHost:
	var _qt := ValleyLife.QB()
	var _qr: PlayerScreensHost = _screens_host_q73()
	ValleyLife.QE("valley_economy_binding._screens_host", _qt)
	return _qr


func _screens_host_q73() -> PlayerScreensHost:
	var orch: Variant = host.get("hud_orchestrator") if host != null else null
	if orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).screens_host != null:
		return (orch as WorldHudOrchestrator).screens_host
	return null


func _wire_market() -> void:
	var _qt := ValleyLife.QB()
	_wire_market_q73()
	ValleyLife.QE("valley_economy_binding._wire_market", _qt)


func _wire_market_q73() -> void:
	var sh := _screens_host()
	if sh == null:
		return
	# P1 perf: the Market page is built on first open; it is wired then (or now, if built).
	sh.with_screen(&"market", func(s: Control) -> void: _wire_market_page(s as MarketScreen), "wire")


func _wire_market_page(ms: MarketScreen) -> void:
	var _qt := ValleyLife.QB()
	_wire_market_page_q73(ms)
	ValleyLife.QE("valley_economy_binding._wire_market_page", _qt)


func _wire_market_page_q73(ms: MarketScreen) -> void:
	if ms == null:
		return
	# The bus executes the trade on ValleySurfaces (the one purse); the page must not also change the ledger.
	ms.apply_local_trade = false
	if _wired_market != ms:
		_wired_market = ms
		if not ms.trade_command_emitted.is_connected(_on_trade_command):
			ms.trade_command_emitted.connect(_on_trade_command)


## Runs before the Market page redraws: executes the queued trade now and mirrors the purse.
func _on_trade_command(slot: int, cmd: GameCommand) -> void:
	var _qt := ValleyLife.QB()
	_on_trade_command_q73(slot, cmd)
	ValleyLife.QE("valley_economy_binding._on_trade_command", _qt)


func _on_trade_command_q73(slot: int, cmd: GameCommand) -> void:
	if session == null or session.game_session == null:
		return
	var args: Dictionary = cmd.args
	var before := session.surfaces.coin_of(slot)
	session.game_session.bus.flush()
	var total := int(args.get("total_cp", 0))
	var kind := String(args.get("item_kind", "commodity"))
	var is_market_good := ValleySurfaces.BASE_PRICES.has(StringName(str(args.get("item", ""))))
	if cmd.op == &"sell" and (kind == "item" or not is_market_good):
		_sell_outside_market_goods(slot, args, total)
	if session.purse != null:
		session.purse.reconcile(slot)
	market_state()
	last_trade = {"op": String(cmd.op), "item": args.get("item"), "total_cp": total, "purse_before": before,
		"purse_after": session.surfaces.coin_of(slot)}


## A crafted or looted ItemModel (or a commodity that is not one of the eight market goods) sold at the stall:
## ValleySurfaces does not trade those, so the item leaves the ledger here and the stall pays from its purse.
func _sell_outside_market_goods(slot: int, args: Dictionary, total: int) -> void:
	var _qt := ValleyLife.QB()
	_sell_outside_market_goods_q73(slot, args, total)
	ValleyLife.QE("valley_economy_binding._sell_outside_market_goods", _qt)


func _sell_outside_market_goods_q73(slot: int, args: Dictionary, total: int) -> void:
	var led := ledger()
	if led == null or not led.is_slot_active(slot):
		return
	var sm: Dictionary = session.surfaces.market
	if int(sm.get("merchant_coin", 0)) < total:
		return
	var st: Dictionary = led.slot_state(slot)
	if String(args.get("item_kind", "")) == "item":
		var iid := int(args.get("item", 0))
		if not (st["items"] as Dictionary).has(iid):
			return
		(st["items"] as Dictionary).erase(iid)
		var eq: Dictionary = st.get("equipment", {})
		for ek: Variant in eq.keys():
			if int(eq[ek]) == iid:
				eq[ek] = 0
		var conts: Dictionary = st.get("containers", {})
		for ck: Variant in conts.keys():
			((conts[ck] as Dictionary).get("item_ids", []) as Array).erase(iid)
	else:
		var key := "%s|fresh|common" % String(args.get("item", ""))
		var comms: Dictionary = st.get("commodities", {})
		if not comms.has(key):
			return
		var rem := int((comms[key] as Dictionary).get("count", 0)) - int(args.get("qty", 1))
		if rem <= 0:
			comms.erase(key)
		else:
			(comms[key] as Dictionary)["count"] = rem
	st["coin"] = int(st.get("coin", 0)) + total
	sm["merchant_coin"] = int(sm.get("merchant_coin", 0)) - total


func _on_surface_command(_rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_surface_command_q73(_rec)
	ValleyLife.QE("valley_economy_binding._on_surface_command", _qt)


func _on_surface_command_q73(_rec: Dictionary) -> void:
	if session != null and session.purse != null:
		session.purse.reconcile(_slot())


# ------------------------------------------------------------------ world wiring

## Called once the world, the player and the roadside systems exist (after boot, Continue and quick load):
## wires combat and puts back what the last load restored.
func after_world_ready() -> void:
	var _qt := ValleyLife.QB()
	after_world_ready_q73()
	ValleyLife.QE("valley_economy_binding.after_world_ready", _qt)


func after_world_ready_q73() -> void:
	var lt0 := Time.get_ticks_usec()
	_sync_session()
	if news != null:
		news.reset()   # a fresh look after boot, Continue or a quick load: today's prices, the caravans on the roads
	LoadTrace.add("economy.sync_session", lt0)
	var ce: Variant = host.get("combat_encounters")
	if ce is ValleyCombatEncounters:
		var enc := ce as ValleyCombatEncounters
		if not enc.combat_hit.is_connected(_on_combat_hit):
			enc.combat_hit.connect(_on_combat_hit)
	var lt := Time.get_ticks_usec()       # P1 perf: load-trace spans for the parts of this phase
	apply_restored()
	LoadTrace.add("economy.apply_restored", lt)
	lt = Time.get_ticks_usec()
	ValleyEarth.of(host).build(host.get("world") as ValleyWorld)  # lane DG: the ground hands have changed, before anything stands on it
	LoadTrace.add("economy.earth", lt)
	lt = Time.get_ticks_usec()
	if ThemeTown.runs("props"):      # B5: a theme with a town of its own names the systems that run in it (ThemeTown)
		ValleyGroundedProps.of(host).build(host.get("world") as ValleyWorld)  # props lane: grounded props for Q5
	LoadTrace.add("economy.grounded_props", lt)
	lt = Time.get_ticks_usec()
	ValleyLife.of(host).loaded(host)       # cloud WE: what the life providers held of the journey before
	ValleyWeIce.of(host).on_loaded()
	ValleyWeRoads.of(host).on_loaded()
	host.set(&"_carry_at", Vector3.INF)      # where he stands now is where he saved, not a place he was set down in
	ValleyWeWater.of(host).on_loaded()
	if ThemeTown.runs("mounts"):
		ValleyMounts.of(host).build(host.get("world") as ValleyWorld)  # prod-mount: the stable, the horse, riding
	LoadTrace.add("economy.mounts", lt)
	if ThemeTown.runs("land"):
		ValleyLand.of(host).build(host.get("world") as ValleyWorld)  # lane N land: the strip, the race, the quarry, the wood, the pen, the buyer
		ValleyShare.of(host).build()  # lane N share: the player's goods on the carts
	ValleyNeeds.of(host).build(host.get("world") as ValleyWorld)  # lane N needs: well, river, hatch, healer, the fever
	if ThemeTown.runs("homestead"):
		ValleyHomestead.of(host).build(host.get("world") as ValleyWorld)  # lane N home: the plot, the build, the home and shop
		ValleyHouseInside.of(host).build(host.get("world") as ValleyWorld)  # lane N V118: the finished house, walked into
	if ThemeTown.runs("works"):
		ValleyWorks.of(host).build(host.get("world") as ValleyWorld)  # lane DG: what the player builds piece by piece (after the plots)
	if ThemeTown.runs("water"):
		ValleyWater.of(host).build(host.get("world") as ValleyWorld)  # lane N water: the jetty's boats, swimming, horse gear
	if ThemeTown.runs("family"):
		ValleyFamily.of(host).build(host.get("world") as ValleyWorld)  # lane N family: courtship, the heir, pets, dice, the barrel
	if ThemeTown.runs("weave"):
		ValleyWeave.of(host).build(host.get("world") as ValleyWorld)  # lane N weave: the family at home, remarks, work as exertion
	if ThemeTown.runs("hamlet"):
		ValleyHamlet.of(host).build(host.get("world") as ValleyWorld)  # lane DG: the player's place, its people and its hearth's card
	ValleyRest.of(host)  # lane N time: the wait key (rest_wait) and the Flagon asks before a room
	ValleyWaking.of(host).build()  # lane N waking: a night in the open that a party near it breaks
	ValleyBandView.of(host)  # lane N review: the band in words, aside from the one met, no follower's E in a fight
	ArrivalCardT.of(host).call(&"watch", host.get("world"))  # b1 safety: the loading card over a long arrival hold
	if session != null and session.purse != null:
		session.purse.reconcile(_slot())


func _traffic_roster() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _traffic_roster_q73()
	ValleyLife.QE("valley_economy_binding._traffic_roster", _qt)
	return _qr


func _traffic_roster_q73() -> Array:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).traffic != null and is_instance_valid((ai as AiDirector).traffic):
		return ValleyGroundedProps.of(host).fix_roster((ai as AiDirector).traffic.roster())  # wrecks by the verge
	return []


func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q73(dt)
	ValleyLife.QE("valley_economy_binding._process", _qt)


func _process_q73(dt: float) -> void:
	if session == null:
		return
	_accum += dt
	if _accum < TICK_S:
		return
	_accum = 0.0
	var slot := _slot()
	_wire_market()
	_wire_barrow()
	if session.purse != null:
		session.purse.reconcile(slot)
	var actor: Variant = host.get("player_actor")
	if caravans != null and ThemeTown.runs("caravans") and actor is Node3D and is_instance_valid(actor):
		for out: Dictionary in caravans.tick({slot: (actor as Node3D).global_position}):
			_toast(_outcome_line(out))
	if actor is Node3D and is_instance_valid(actor):
		follow_place({slot: (actor as Node3D).global_position})


## b1 safety (region on only): where a player stands says which hamlet he is at. Per slot `pos_by_slot` ({slot: world
## position}): the hamlet whose ground holds the position (ValleyWorld.hamlet_containing: Belorgard's page, or a
## hamlet's plan pad), else the last one; written to `session.slot_locations[slot]`. The host's own slot also moves
## `session.active_settlement_id` and the market's prices with it (one market a session: see SAFETY.md). With the
## region off nothing is read or written, as before. Returns {slot: settlement_id} for the slots whose hamlet changed.
func follow_place(pos_by_slot: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = follow_place_q73(pos_by_slot)
	ValleyLife.QE("valley_economy_binding.follow_place", _qt)
	return _qr


func follow_place_q73(pos_by_slot: Dictionary) -> Dictionary:
	var changed := {}
	var w := host.get("world") as ValleyWorld if host != null else null
	if w == null or w.region == null or session == null or session.valley_map == null:
		return changed
	var roster: Array = session.valley_map.hamlets
	for slot: int in pos_by_slot.keys():
		var idx := w.hamlet_containing(pos_by_slot[slot] as Vector3)
		if idx < 0 and session.valley_map.hamlet_by_settlement(int(session.slot_locations.get(slot, session.active_settlement_id))).is_empty() \
				and not ValleyWorld.in_dungeon(pos_by_slot[slot] as Vector3):
			idx = w.hamlet_index_at(pos_by_slot[slot] as Vector3)   # PLACES.md: a place no hamlet of this country (an old save's): the nearest
		if idx < 0 or idx >= roster.size():
			continue                              # between hamlets, or in the barrow: still at the last one
		var sid := int((roster[idx] as Dictionary).get("settlement_id", 0))
		if sid == 0 or (int(session.slot_locations.get(slot, 0)) == sid and (slot != _slot() or session.active_settlement_id == sid)):
			continue
		session.slot_locations[slot] = sid
		changed[slot] = sid
		if slot == _slot() and session.active_settlement_id != sid:
			session.active_settlement_id = sid
			session.sync_place()                   # this hamlet's prices, quests and deeds (as travel does for them all)
	return changed


# ------------------------------------------------------------------ skills from use

func _on_combat_hit(hit: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_combat_hit_q73(hit)
	ValleyLife.QE("valley_economy_binding._on_combat_hit", _qt)


func _on_combat_hit_q73(hit: Dictionary) -> void:
	if session == null or session.progression == null:
		return
	var slot := _slot()
	if not session.progression.has_slot(slot):
		return
	var lo: Variant = host.get("weapon_loadout")
	var weapon_id := WeaponLoadoutController.UNARMED_ID
	if lo is WeaponLoadoutController:
		weapon_id = String((lo as WeaponLoadoutController).get_active_loadout().get("weapon_id", weapon_id))
	var action := "light_hit"
	var src := String(hit.get("source", "melee"))
	if bool(hit.get("defeated", false)):
		action = "kill"
	elif bool(hit.get("guard_broken", false)):
		action = "guard_break"
	elif bool(hit.get("staggered", false)):
		action = "stagger"
	elif src != "melee":
		action = "headshot" if bool(hit.get("is_headshot", false)) else "range_shot"
	else:
		var sw: Variant = host.get("last_melee_swing")
		if sw is Dictionary and bool((sw as Dictionary).get("heavy", false)):
			action = "heavy_hit"
	var tk := String(hit.get("target_kind", ""))
	var target_kind := "training_dummy" if tk == "dummy" else ("sparring_partner" if (tk == "duelist" or bool(hit.get("spar_yielded", false))) else "live_foe")
	# Play review 24 (lane N fights): the foe and the game day bound the gain (WeaponSkills._bound_live_gain).
	var day := int(session._current_chronicle_tick()) / 1440 if session.has_method(&"_current_chronicle_tick") else -1
	var bound := {"target_id": String(hit.get("target_id", ""))}
	if day >= 0:
		bound["day"] = day
	last_skill_use = record_use(slot, weapon_id, action, target_kind, bound)


## One weapon-skill use for `slot` (falls back to the weapon's family when the item table does not know its id).
## `bound`: WeaponSkills' optional target_id and day (one fight is not three levels).
func record_use(slot: int, weapon_id: String, action: String, target_kind: String = "live_foe", bound: Dictionary = {}) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = record_use_q73(slot, weapon_id, action, target_kind, bound)
	ValleyLife.QE("valley_economy_binding.record_use", _qt)
	return _qr


func record_use_q73(slot: int, weapon_id: String, action: String, target_kind: String = "live_foe", bound: Dictionary = {}) -> Dictionary:
	if session == null or session.progression == null:
		return {"ok": false, "error": "no progression"}
	var ws := session.progression.weapon_skills
	var key := weapon_id
	if ws.resolve_skill_family(key) == "":
		var fb: Dictionary = WeaponLoadoutController.FALLBACK_WEAPONS.get(weapon_id, {})
		key = String(fb.get("family", "blade"))
	var res := ws.record_combat_use(slot, key, action, bound.merged({"target_kind": target_kind}))
	res["weapon"] = weapon_id
	res["action_kind"] = action
	return res


# ------------------------------------------------------------------ loot through LootRoller

## Everything a fallen outlaw had, into `slot`'s ledger and purse (LootBody): what he fought with, what he wore that is
## worth taking, the coin and spoil of his pack. The search page takes piece by piece instead.
func award_bandit_loot(slot: int, drop: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = award_bandit_loot_q73(slot, drop)
	ValleyLife.QE("valley_economy_binding.award_bandit_loot", _qt)
	return _qr


func award_bandit_loot_q73(slot: int, drop: Dictionary) -> Dictionary:
	var led := ledger()
	if led == null or not led.is_slot_active(slot):
		return {"ok": false, "error": "no ledger"}
	var body := LootBody.of_drop(session, drop)
	body.coin_cp = ValleyCompanionLife.loot_coin(host, slot, body.coin_cp)
	var got := body.take_all(slot)
	var out := {"ok": true, "source_id": String(drop.get("source_id", drop.get("id", "bandit"))), "weapon_item_id": 0, "items": got["item_ids"],
		"hoard": {"ok": true, "coin_cp": got["coin_cp"], "commodities_count": got["spoil"], "item_ids": got["item_ids"]}}
	for iid: int in got["item_ids"]:
		var it := led.get_item(slot, iid)
		if int(out["weapon_item_id"]) == 0 and GearCatalog.kind(it) == &"weapon":
			out["weapon_item_id"] = iid
			out["weapon_name"] = it.display_name
	var names: Array = got["names"]
	var more := ScreenWords.w("valley.economy_binding.and_other_things", {"names": int((names.size() - 2))}) if names.size() > 3 else ""
	out["line"] = ScreenWords.w("valley.economy_binding.you_take", {"coin_cp": VoiceWords.money(int(got["coin_cp"])), "join": ", ".join(PackedStringArray(names.slice(0, 2 if more != "" else 3))), "more": more}) if not names.is_empty() else ScreenWords.w("valley.economy_binding.you_take_2", {"coin_cp": VoiceWords.money(int(got["coin_cp"]))})
	last_loot_award = out.duplicate(true)
	return out


## WS8 keeps the barrow's kill loot (rolled through LootRoller) per slot on the bestiary; this puts each roll
## into that slot's item ledger as it happens. The bestiary is rebuilt with the world, so this re-wires lazily.
func _wire_barrow() -> void:
	var _qt := ValleyLife.QB()
	_wire_barrow_q73()
	ValleyLife.QE("valley_economy_binding._wire_barrow", _qt)


func _wire_barrow_q73() -> void:
	var w: Variant = host.get("world") if host != null else null
	if not (w is ValleyWorld):
		return
	for b: Variant in (w as ValleyWorld).all_bestiaries():   # the barrow's and each site level's (Stage 3 C8)
		if b is DungeonBestiary and is_instance_valid(b) and not (b as DungeonBestiary).loot_rolled.is_connected(_on_barrow_loot):
			(b as DungeonBestiary).loot_rolled.connect(_on_barrow_loot)


func _on_barrow_loot(loot: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_barrow_loot_q73(loot)
	ValleyLife.QE("valley_economy_binding._on_barrow_loot", _qt)


func _on_barrow_loot_q73(loot: Dictionary) -> void:
	var r := award_hoard_result(int(loot.get("slot", _slot())), loot)
	last_loot_award = r


## Puts one LootRoller.roll_hoard result ({ok, coin_cp, commodities, items}) into `slot`'s ledger and the purse.
func award_hoard_result(slot: int, loot: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = award_hoard_result_q73(slot, loot)
	ValleyLife.QE("valley_economy_binding.award_hoard_result", _qt)
	return _qr


func award_hoard_result_q73(slot: int, loot: Dictionary) -> Dictionary:
	var led := ledger()
	if led == null or not led.is_slot_active(slot) or not bool(loot.get("ok", false)):
		return {"ok": false, "error": "no ledger or no loot"}
	var st: Dictionary = led.slot_state(slot)
	var ids: Array = []
	var found: Array = loot.get("items", [])
	for i in found.size():
		var it: Variant = found[i]
		if it is ItemModel:
			it = ItemSources.real_thing(it as ItemModel, led.data, String(loot.get("hoard_id", "")), GearMaker.context(session, int(loot.get("occupant_no", 0))))
			found[i] = it                 # what he is told he takes is what he gets (DungeonBestiary._loot_text)
			var add := PlayerGear.new(led, slot).take_new(it as ItemModel)
			if bool(add.get("ok", false)):
				ids.append(int(add["item_id"]))
	var comms: Dictionary = st["commodities"]
	for c: Variant in loot.get("commodities", []):
		if not (c is Dictionary):
			continue
		var key := "%s|fresh|common" % String((c as Dictionary).get("id", ""))
		var n := int((c as Dictionary).get("count", 1))
		if comms.get(key) is Dictionary:
			(comms[key] as Dictionary)["count"] = int((comms[key] as Dictionary).get("count", 0)) + n
		else:
			comms[key] = {"id": String((c as Dictionary).get("id", "")), "count": n, "freshness_state": "fresh",
				"quality_band": "common", "unit_kg": 0.25}
	var coin := ValleyCompanionLife.loot_coin(host, slot, int(loot.get("coin_cp", 0)))
	st["coin"] = int(st.get("coin", 0)) + coin
	if session.purse != null:
		session.purse.reconcile(slot)
	return {"ok": true, "slot": slot, "item_ids": ids, "coin_cp": coin,
		"source": String(loot.get("occupant_id", ""))}


# ------------------------------------------------------------------ interaction (carts and re-hosted props)

## The interact key's hook: a cart on the road or a re-hosted prop within reach. True when it handled the key.
## `within_m`: only take a cart or re-hosted prop closer than this (the caller passes the distance of a nearer
## interactable it would otherwise open, e.g. a legacy waystone kiosk the player stands at).
func try_interact(pos: Vector3, within_m: float = INF) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = try_interact_q73(pos, within_m)
	ValleyLife.QE("valley_economy_binding.try_interact", _qt)
	return _qr


func try_interact_q73(pos: Vector3, within_m: float = INF) -> bool:
	if session == null:
		return false
	if caravans != null:
		var p := caravans.nearest(pos, minf(ValleyCaravanParties.MEET_RADIUS_M, within_m))
		if not p.is_empty():
			open_caravan_card(int(p["traffic_id"]))
			return true
	var rh := nearest_rehost(pos, minf(REHOST_RADIUS_M, within_m))
	if not rh.is_empty():
		return open_rehost(rh)
	return false


func _rehost_anchor(anchor: String, near: Vector3) -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = _rehost_anchor_q73(anchor, near)
	ValleyLife.QE("valley_economy_binding._rehost_anchor", _qt)
	return _qr


func _rehost_anchor_q73(anchor: String, near: Vector3) -> Variant:
	var w: Variant = host.get("world")
	if not (w is ValleyWorld):
		return null
	var world := w as ValleyWorld
	if anchor.begins_with("prop:"):
		return ValleyGroundedProps.use_point_of(host, anchor.substr(5))
	if anchor.begins_with("craft:"):
		return ValleyCraftStations.anchor_of(host, anchor.substr(6))  # cloud W craft
	if anchor.begins_with("waystone:"):
		return ValleyWaystoneStones.stone_of(host, anchor.substr(9))  # polish-r4
	match anchor:
		"smithy":
			return world.smithy_pos
		"quarry":
			return world.quarry_pos
		"campfire":
			var best: Variant = null
			var bd := INF
			for c: Vector3 in world.campfires:
				var d := c.distance_to(near)
				if d < bd:
					bd = d
					best = c
			return best
	return null


## Where each re-hosted mechanic stands now ({kind, id, prop, pos}).
func rehost_points(near: Vector3 = Vector3.ZERO) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = rehost_points_q73(near)
	ValleyLife.QE("valley_economy_binding.rehost_points", _qt)
	return _qr


func rehost_points_q73(near: Vector3 = Vector3.ZERO) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in ScreenWords.said(REHOSTS):
		var at: Variant = _rehost_anchor(String(r["anchor"]), near)
		if at is Vector3:
			var rec := r.duplicate(true)
			rec["pos"] = at
			out.append(rec)
	return out


func nearest_rehost(pos: Vector3, radius_m: float = REHOST_RADIUS_M) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = nearest_rehost_q73(pos, radius_m)
	ValleyLife.QE("valley_economy_binding.nearest_rehost", _qt)
	return _qr


func nearest_rehost_q73(pos: Vector3, radius_m: float = REHOST_RADIUS_M) -> Dictionary:
	var best: Dictionary = {}
	var bd := radius_m
	for r: Dictionary in rehost_points(pos):
		var at: Vector3 = r["pos"]
		var d := Vector2(at.x - pos.x, at.z - pos.z).length()
		if d <= bd:
			bd = d
			best = r
	return best


func open_rehost(rh: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = open_rehost_q73(rh)
	ValleyLife.QE("valley_economy_binding.open_rehost", _qt)
	return _qr


func open_rehost_q73(rh: Dictionary) -> bool:
	var id := String(rh["id"])
	if WildHunt.led(host, id):       # cloud Y: the spoor post and the blind say where the game stands, as the warden does
		return true
	match String(rh["kind"]):
		"station":
			var r1: Variant = host.call(&"action_open_activity_station", id)
			return r1 is Dictionary and bool((r1 as Dictionary).get("ok", false))
		"site":
			var r2: Variant = host.call(&"action_open_wilderness_site", id)
			return r2 is Dictionary and bool((r2 as Dictionary).get("ok", false))
		"encounter":
			var r3: Variant = host.call(&"action_open_road_encounter", id)
			return r3 is Dictionary and bool((r3 as Dictionary).get("ok", false))
		"craft":  # cloud W craft: the crafting card (ValleyCraftStations)
			return ValleyCraftStations.of(host).open(id)
		"waystone":  # polish-r4: the waystone speaks on the interaction card (ValleyPillarHub)
			var r4: Variant = host.call(&"action_interact_waystone", id, false)
			return r4 is Dictionary and bool((r4 as Dictionary).get("ok", false))
	return false


func open_caravan_card(traffic_id: int) -> void:
	var _qt := ValleyLife.QB()
	open_caravan_card_q73(traffic_id)
	ValleyLife.QE("valley_economy_binding.open_caravan_card", _qt)


func open_caravan_card_q73(traffic_id: int) -> void:
	_card_tid = traffic_id
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CaravanCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get("hud_orchestrator"), _slot())
	_present_card({})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _present_card(notice: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_card_q73(notice)
	ValleyLife.QE("valley_economy_binding._present_card", _qt)


func _present_card_q73(notice: Dictionary) -> void:
	var p := caravans.get_party(_card_tid)
	if p.is_empty():
		_card.dismiss()
		return
	var dest := int(p["destination"])
	var carters: Array = p["carters"]
	var facts: Array[Dictionary] = [
		{"k": ScreenWords.w("valley.economy_binding.bound_for"), "v": session.settlement_name(dest) if dest != 0 else ScreenWords.w("valley.caravan_parties.the_next_market")},
		{"k": ScreenWords.w("valley.economy_binding.guards"), "v": str(int(p["troops"]))},
		{"k": ScreenWords.w("valley.economy_binding.due"), "v": ChronicleFormat.capitalize_first(String(p.get("eta_text", ""))) if String(p.get("eta_text", "")) != "" else ScreenWords.w("valley.economy_binding.no_word")},
		{"k": ScreenWords.w("valley.economy_binding.carter"), "v": String(carters[0]) if not carters.is_empty() else ScreenWords.w("valley.economy_binding.a_weathered_carter")},
	]
	for l: Dictionary in GrainCarts.of(session).on_cart(_card_tid, _slot()):       # cloud MQ: his own sacks ride on it
		facts.append({"k": GrainCarts.word("load_fact"), "v": GrainCarts.word("load_fact_v", ValleyCarters._args(l))})
	var gives: Array[Dictionary] = ValleyCarters.choices(host, _slot()) if String(p["status"]) != "raided" and session.deeds.pack_grain(_slot()) > 0 else ([] as Array[Dictionary])
	var escorting := not caravans.escort_of(_slot()).is_empty()
	var raided := String(p["status"]) == "raided"
	_card.present({
		"title": ScreenWords.w("valley.economy_binding.a_caravan_on_the_road") if not bool(p["wagon"]) else ScreenWords.w("valley.economy_binding.a_tilt_wagon_on_the_road"),
		"subtitle": ScreenWords.w("valley.economy_binding.road", {"road": String(p["road"]).replace("_", " ").capitalize()}),
		"body": ScreenWords.w("valley.economy_binding.mules_lean_into_the_traces_and") if not raided
			else ScreenWords.w("valley.economy_binding.the_cart_stands_stripped_by_the"),
		"facts": facts,
		"notice": notice,
		"choices": [
			{"id": "meet", "text": ScreenWords.w("valley.economy_binding.hail_the_carters"), "hint": ScreenWords.w("valley.economy_binding.hear_their_news_their_cargo_and"), "enabled": not raided},
			{"id": "trade", "text": ScreenWords.w("valley.economy_binding.trade_for_salt_and_news"), "hint": ScreenWords.w("valley.economy_binding.the_salt_factors_barter_and"), "enabled": not raided},
			{"id": "escort", "text": ScreenWords.w("valley.economy_binding.walk_with_them"), "hint": ScreenWords.w("valley.economy_binding.keep_beside_the_cart_for_a"), "enabled": not raided and not escorting},
			{"id": "raid", "text": ScreenWords.w("valley.economy_binding.fall_on_the_cart"), "hint": ScreenWords.w("valley.economy_binding.take_what_it_carries_the_guards"), "enabled": not raided, "harm": true},
			{"id": "leave", "text": ScreenWords.w("valley.economy_binding.let_them_pass"), "hint": "", "enabled": true},
		] + gives,
		"show_hints": true,
		"realm_material": "forge_iron",
	})


func _on_card_choice(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q73(choice_id)
	ValleyLife.QE("valley_economy_binding._on_card_choice", _qt)


func _on_card_choice_q73(choice_id: String) -> void:
	var slot := _slot()
	var out: Dictionary = {}
	match choice_id:
		"meet":
			out = caravans.meet(slot, _card_tid)
		"trade":
			_card.dismiss()
			host.call(&"action_open_road_encounter", "salt_caravan")
			return
		"escort":
			out = caravans.begin_escort(slot, _card_tid)
		"raid":
			out = caravans.raid(slot, _card_tid)
		_ when choice_id.begins_with("send:"):
			var sent := ValleyCarters.send(host, slot, int(choice_id.trim_prefix("send:")), _card_tid)
			_present_card({"title": GrainCarts.word("load_fact"), "text": String(sent.get("text", sent.get("error", "")))})
			return
		_:
			_card.dismiss()
			return
	_present_card({"title": _outcome_title(out), "text": _outcome_line(out)})


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q73()
	ValleyLife.QE("valley_economy_binding._on_card_dismissed", _qt)


func _on_card_dismissed_q73() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


static func _outcome_title(out: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _outcome_title_q73(out)
	ValleyLife.QE("valley_economy_binding._outcome_title", _qt)
	return _qr


static func _outcome_title_q73(out: Dictionary) -> String:
	match String(out.get("outcome", "")):
		"met": return "News from the Road"
		"escort_started": return "On the Road Together"
		"escort_completed": return "Safely Delivered"
		"escort_abandoned": return "Left Behind"
		"raid_plundered": return "The Cart is Yours"
		"raid_repelled": return "Driven Off"
	return ScreenWords.w("valley.economy_binding.the_carters_shake_their_heads")


func _outcome_line(out: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _outcome_line_q73(out)
	ValleyLife.QE("valley_economy_binding._outcome_line", _qt)
	return _qr


func _outcome_line_q73(out: Dictionary) -> String:
	if not bool(out.get("ok", false)):
		return String(out.get("error", ScreenWords.w("valley.economy_binding.nothing_comes_of_it")))
	match String(out.get("outcome", "")):
		"met":
			return " ".join(PackedStringArray(out.get("news", [])))
		"escort_started":
			return ScreenWords.w("valley.economy_binding.stay_beside_the_cart_they_will")
		"escort_completed":
			return ScreenWords.w("valley.economy_binding.the_carters_press_into_your", {"fee_cp": VoiceWords.money(int(out.get("fee_cp", 0)))})
		"escort_abandoned":
			return ScreenWords.w("valley.economy_binding.you_fell_too_far_behind_the")
		"raid_plundered":
			var loot: Dictionary = out.get("loot", {})
			return ScreenWords.w("valley.economy_binding.you_took_and_what_the_cart", {"coin_cp": VoiceWords.money(int(loot.get("coin_cp", 0)))})
		"raid_repelled":
			return ScreenWords.w("valley.economy_binding.the_guards_closed_ranks_and")
	return ""


func _toast(line: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q73(line)
	ValleyLife.QE("valley_economy_binding._toast", _qt)


func _toast_q73(line: String) -> void:
	if line == "":
		return
	var h: Variant = host.get("hud")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


# ------------------------------------------------------------------ saves

## PlayerAdapter capture: the local slot's position, facing, place and loadout, read when a save is collected.
func capture_player_slot(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = capture_player_slot_q73(slot)
	ValleyLife.QE("valley_economy_binding.capture_player_slot", _qt)
	return _qr


func capture_player_slot_q73(slot: int) -> Dictionary:
	if host == null or slot != _slot():
		return {}
	var actor: Variant = host.get("player_actor")
	if not (actor is Node3D) or not is_instance_valid(actor):
		return {}
	var a := actor as Node3D
	var yaw := float(a.get("face_yaw")) if a.get("face_yaw") != null else a.rotation.y
	var lo_d := {}      # items lane: what he holds and wears and the quick bar are the ledger's (LDGR); a second list here could only disagree
	# b1 safety: the world position is the truth. In the paged country the hamlet is read off it, and so is "in the
	# dungeon"; the valley of one hamlet (region off) writes what it always wrote.
	var w := host.get("world") as ValleyWorld
	if w != null and w.region != null:
		var rec := ValleyEconomySave.make_player_slot(a.global_position, yaw, w.hamlet_index_at(a.global_position),
			ValleyWorld.in_dungeon(a.global_position), lo_d, "country")
		var mouth := SettlementEntrances.to_save(host) if ValleyWorld.in_dungeon(a.global_position) else {}
		if not mouth.is_empty():
			rec["mouth"] = mouth        # ENTRANCES.md: the mouth this player went in by, for the way out after a load
		_add_vitals(rec, a)
		return rec
	var rec1 := ValleyEconomySave.make_player_slot(a.global_position, yaw, int(host.get("_hamlet_idx")),
		bool(host.get("_in_dungeon")), lo_d)
	_add_vitals(rec1, a)
	return rec1


func _add_vitals(rec: Dictionary, a: Node3D) -> void:
	var _qt := ValleyLife.QB()
	_add_vitals_q73(rec, a)
	ValleyLife.QE("valley_economy_binding._add_vitals", _qt)


func _add_vitals_q73(rec: Dictionary, a: Node3D) -> void:
	if a is RigActor and (a as RigActor).vitals != null:
		rec["vitals"] = ValleyEconomySave.make_vitals((a as RigActor).vitals, (a as RigActor).is_down())


func capture_shared() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = capture_shared_q73()
	ValleyLife.QE("valley_economy_binding.capture_shared", _qt)
	return _qr


func capture_shared_q73() -> Dictionary:
	var out := {}
	var re: Variant = host.get("road_encounters")
	if re is ValleyRoadEncounters and is_instance_valid(re):
		out["road_encounters_state"] = (re as ValleyRoadEncounters).export_state_dict()
	var ws: Variant = host.get("wilderness_sites")
	if ws is ValleyWildernessSites and is_instance_valid(ws):
		out["wilderness_sites_state"] = (ws as ValleyWildernessSites).export_state_dict()
	var st: Variant = host.get("activity_stations")
	if st is ValleyActivityStations and is_instance_valid(st):
		out["activity_stations_state"] = (st as ValleyActivityStations).export_state_dict()
	if caravans != null:
		out["caravans_state"] = caravans.export_state_dict()
	var lc: Variant = host.get("living_clock")
	if lc is LivingClock and is_instance_valid(lc):
		var cl := (lc as LivingClock).minutes_to_save()
		if not cl.is_empty():
			out["clock"] = cl
	return out


## b1 safety: a record made in the barrow (schema 1 records are migrated to the same place) wakes the player at the
## saved place inside it. The barrow's faction is restored byte-exact (DungeonBarrowSave) and stays so until it first
## steps (its AI runs at 10 Hz): only then does it sense a player standing in its halls, as the running game would.
## False is the old behaviour (wake at the hamlet), kept for tools and tests (test_region_safety R4/O4).
static var restore_into_dungeon := true


## Puts back what the last load restored: roadside state, loadout, then the player's place (ValleyWorld.restore_place:
## the barrow, the hamlet's surface, or the country; where the record does not fit, the player keeps the arrival spawn).
func apply_restored() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = apply_restored_q73()
	ValleyLife.QE("valley_economy_binding.apply_restored", _qt)
	return _qr


func apply_restored_q73() -> Dictionary:
	var res := {"shared": false, "loadout": false, "position": false}
	if session == null or session.player_save == null:
		return res
	var sh := session.player_save.take_restored_shared()
	if not sh.is_empty():
		var re: Variant = host.get("road_encounters")
		if sh.get("road_encounters_state") is Dictionary and not (sh["road_encounters_state"] as Dictionary).is_empty() and re is ValleyRoadEncounters:
			(re as ValleyRoadEncounters).import_state_dict(sh["road_encounters_state"])
		var ws: Variant = host.get("wilderness_sites")
		if sh.get("wilderness_sites_state") is Dictionary and not (sh["wilderness_sites_state"] as Dictionary).is_empty() and ws is ValleyWildernessSites:
			(ws as ValleyWildernessSites).import_state_dict(sh["wilderness_sites_state"])
		var st: Variant = host.get("activity_stations")
		if sh.get("activity_stations_state") is Dictionary and not (sh["activity_stations_state"] as Dictionary).is_empty() and st is ValleyActivityStations:
			var took := (st as ValleyActivityStations).import_state_dict(sh["activity_stations_state"])
			if not bool(took.get("ok", false)):
				push_warning("the stations' state was not taken back: %s" % String(took.get("error", "")))
		if sh.get("caravans_state") is Dictionary and caravans != null:
			caravans.import_state_dict(sh["caravans_state"])
		var lc: Variant = host.get("living_clock")
		if sh.get("clock") is Dictionary and lc is LivingClock and is_instance_valid(lc):
			(lc as LivingClock).restore_minutes(sh["clock"])
		res["shared"] = true
	var d := session.player_save.take_restored_slot(_slot())
	if d.is_empty():
		return res
	var vg: Variant = host.get("valley_gear")
	if vg is ValleyGear and is_instance_valid(vg):
		(vg as ValleyGear).sync(false)
		if d.get("loadout") is Dictionary:      # a journey from before the quick bar: its four weapons become his own things
			var pid := int((vg as ValleyGear).ledger().slot_state(_slot()).get("person_id", 0)) if (vg as ValleyGear).ledger() != null else 0
			(vg as ValleyGear).gear.adopt_old_loadout(d["loadout"], GearMaker.context(session, pid))
		if host.get("world") is ValleyWorld:
			(vg as ValleyGear).settle_heaps((host.get("world") as ValleyWorld).settled)
		(vg as ValleyGear).sync(true)
		res["loadout"] = true
	var actor: Variant = host.get("player_actor")
	if d.get("vitals") is Dictionary and actor is RigActor and is_instance_valid(actor) and (actor as RigActor).vitals != null:
		ValleyEconomySave.restore_vitals(d["vitals"], (actor as RigActor).vitals, LivingValley.UP_AFTER_FALL)
	# b1 safety: where the record puts the player is the world's answer (ValleyWorld.restore_place), and setting him
	# down is an arrival (ValleyWorld.arrive holds him until the ground there is live). A record made in the barrow
	# goes back into the barrow, at the same place.
	var w := host.get("world") as ValleyWorld
	var place := w.restore_place(d, int(host.get("_hamlet_idx"))) if w != null else {
		"ok": int(d.get("hamlet_idx", -1)) == int(host.get("_hamlet_idx")) and not bool(d.get("in_dungeon", false)),
		"pos": ValleyEconomySave.player_pos(d), "in_dungeon": false, "why": ""}
	if bool(place["ok"]) and bool(place["in_dungeon"]) and not restore_into_dungeon:
		place["ok"] = false
		place["why"] = "it was made in the barrow and restore_into_dungeon is off: the player wakes at the hamlet"
	if bool(place["ok"]) and bool(place["in_dungeon"]) and w != null and w.region != null:
		SettlementEntrances.from_save(host, d.get("mouth"))      # ENTRANCES.md: the way out of this dungeon is its mouth
	if bool(place["ok"]) and bool(place["in_dungeon"]) != bool(host.get("_in_dungeon")):
		if host.has_method(&"action_toggle_dungeon"):
			host.call(&"action_toggle_dungeon", true)
		place["ok"] = bool(place["in_dungeon"]) == bool(host.get("_in_dungeon"))
	if not bool(place["ok"]) and String(place["why"]) != "":
		print("ValleyEconomyBinding: the saved place was not restored (%s); the player keeps the arrival spawn" % String(place["why"]))
	if bool(place["ok"]) and actor is CharacterBody3D and is_instance_valid(actor):
		var a := actor as CharacterBody3D
		if w != null:
			w.arrive(a, place["pos"] as Vector3)
		else:
			a.global_position = place["pos"] as Vector3
		a.velocity = Vector3.ZERO
		var yaw := ValleyEconomySave.player_yaw(d)
		if a.get("face_yaw") != null:
			a.set("face_yaw", yaw)
		var ctrl: Variant = host.get("player_ctrl")
		if ctrl != null and is_instance_valid(ctrl) and (ctrl as Object).get("cam_yaw") != null:
			(ctrl as Object).set("cam_yaw", wrapf(yaw + PI, -PI, PI))
		res["position"] = true
		if host is LivingValley:
			(host as LivingValley)._load_grace_t = LivingValley.LOAD_GRACE_S      # he sees where he stands before anybody strikes
	return res
