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
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd of:81")
	if n is ValleyEconomyBinding:
		var b := n as ValleyEconomyBinding
		b._sync_session()
		return b
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd of:85")
	var nb := ValleyEconomyBinding.new()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd of:86")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd of:87")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd of:88")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd of:89")
	nb._sync_session()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd of:90")
	return nb


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _sync_session() -> void:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sync_session:99")
	if s is ValleySession and s != session:
		session = s as ValleySession
		caravans = ValleyCaravanParties.new(session, Callable(self, &"_traffic_roster"))
		news = ValleyEconomyNews.new(session)
		caravans.eta_source = news
		news.day_news.connect(_on_day_news)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sync_session:105")
	_bind_news_clock()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sync_session:106")
	if session != null and session.player_save != null:
		session.player_save.capture_slot = Callable(self, &"capture_player_slot")
		session.player_save.capture_shared = Callable(self, &"capture_shared")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sync_session:109")
	if session != null and session.surfaces != null and not session.surfaces.command_applied.is_connected(_on_surface_command):
		session.surfaces.command_applied.connect(_on_surface_command)


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	if news != null:
		news.unbind_clock()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _exit_tree:116")
	if session != null and session.player_save != null:
		session.player_save.capture_slot = Callable()
		session.player_save.capture_shared = Callable()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _exit_tree:119")
	if session != null and session.surfaces != null and session.surfaces.command_applied.is_connected(_on_surface_command):
		session.surfaces.command_applied.disconnect(_on_surface_command)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _exit_tree:121")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


# ------------------------------------------------------------------ hub binding

func ledger() -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	return session.m9_world.item_ledger if (session != null and session.m9_world != null) else null


func crafting_data() -> CraftingData:
	var zzt := Time.get_ticks_usec()
	return session.m9_world.craft_data if (session != null and session.m9_world != null) else null


## The keys WorldHudOrchestrator.bind_world needs to bind the hub's pages to this journey (merged into its ctx).
func hub_ctx() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hub_ctx:139")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hub_ctx:140")
	session.ensure_hub_models(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hub_ctx:141")
	if session.purse != null:
		session.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hub_ctx:143")
	if host != null and host.has_method(&"_ensure_gear"):
		host.call(&"_ensure_gear")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hub_ctx:145")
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
	var zzt := Time.get_ticks_usec()
	return SkillTreeModel.new(session, _slot()) if session != null else null


## The character sheet of the local player (cloud SK, docs/cloud/sk/SHEET.md), reading his body as it is now.
func character_sheet() -> CharacterSheetModel:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd character_sheet:173")
	var m := CharacterSheetModel.new(session, _slot())
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd character_sheet:174")
	m.body_fn = hero_body
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd character_sheet:175")
	return m


## The local hero's body this moment, for the sheet: {hp, max_hp, down, stamina, max_stamina, family (of what he holds, ""
## when no weapon skill answers for it), pierce (the share of armour his weapon goes through), mods and moves (what his skills
## and companions do to it, as put on the body), breath (stamina's comeback against a rested one), will, max_will (casters)}.
func hero_body() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := host.get(&"player_actor") as RigActor if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hero_body:183")
	if a == null or not is_instance_valid(a) or a.vitals == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hero_body:185")
	var v := a.vitals
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hero_body:186")
	var usual := float((CombatData.vitals().get("stamina", {}) as Dictionary).get("regen_per_s", 24.0))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hero_body:187")
	var out := {"hp": v.hp, "max_hp": v.max_hp, "down": a.is_down(), "stamina": v.stamina, "max_stamina": v.max_stamina,
		"family": SkWeaponFx.family_in_hand(host, _slot()), "mods": a.skill_mods.duplicate(), "moves": a.athletic_mods.duplicate(),
		"breath": v.regen_per_s / maxf(0.01, usual) * float(a.athletic_mods.get("wind_mult", 1.0)) * float(a.skill_mods.get("stamina_regen_mult", 1.0))}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hero_body:190")
	var lo := host.get(&"weapon_loadout") as WeaponLoadoutController
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hero_body:191")
	if String(out["family"]) != "" and lo != null and String(lo.get_active_loadout().get("archetype", "")) != "spell_staff":     # (a staff's row is its bolt's)
		var plain := 0.25 if String(out["family"]) == "ranged" else 0.10       # as the blow and the arrow have it (DungeonFight, LivingValley)
		out["pierce"] = clampf(float(lo.get_active_moveset().get("armor_pierce", plain)) + float(a.skill_mods.get("pierce_add", 0.0)), 0.0, 0.9)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hero_body:194")
	var b := SkillBook.of(session)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hero_body:195")
	if b != null and b.has_slot(_slot()) and b.level(_slot(), "elements") + b.level(_slot(), "mysteries") > 0 and host.has_method(&"_valley_spells"):
		var w: Dictionary = (host.call(&"_valley_spells") as ValleySpellCaster).will_of(a.actor_id)
		out["will"] = float(w.cur)
		out["max_will"] = float(w.max)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd hero_body:199")
	return out


## The realm treasury the local slot commands: {realm, treasury, tax} when its person rules the realm they are sworn
## to (Chronicle get_realm_policy through the session's DirectiveDesk), else {}.
func realm_treasury() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null or session.chronicle == null or not session.chronicle.has_method(&"get_realm_policy"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd realm_treasury:207")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd realm_treasury:208")
	var pd := session.plot_desk() if session.chronicle.has_method(&"submit_plot") else null
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd realm_treasury:209")
	if pd == null or not pd.is_ruler(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd realm_treasury:211")
	var rs := session.directive_desk().realm_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd realm_treasury:212")
	if int(rs.get("faction", 0)) == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd realm_treasury:214")
	return {"realm": String(rs.get("name", "")), "treasury": int(float(rs.get("treasury", 0.0))),
		"tax": "%.1f" % (float(rs.get("tax_rate", 0.0)) * 100.0)}


## The Market's state, kept as one Dictionary the Market page holds by reference and updated in place from
## ValleySurfaces (merchant purse, stock) after every trade.
func market_state() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return _market_state
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:223")
	var sid := session.active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:224")
	var pb := session.price_board(sid)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:225")
	var goods: Array = []
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:226")
	var sm: Dictionary = session.surfaces.market if session.surfaces != null else {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:227")
	var why: Dictionary = news.price_reasons(sid) if news != null else {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:228")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:248")
	var sname := session.settlement_name(sid)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:249")
	_market_state.clear()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:250")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:264")
	var rcol := RealmCollectors.of(session)   # lane M: the bridge toll and the refugees' food prices, with reasons
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:265")
	if rcol != null:
		_market_state["quote"] = rcol.market_line(_slot())
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:267")
	_wire_market()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd market_state:268")
	return _market_state


func _bind_news_clock() -> void:
	var zzt := Time.get_ticks_usec()
	if news == null or host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _bind_news_clock:274")
	var clk: Variant = host.get("living_clock")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _bind_news_clock:275")
	if clk is Object and is_instance_valid(clk) and news.clock != clk:
		news.bind_clock(clk as Object)


## Lane M: after the clock's midnight the Market page shows today's board (not yesterday's snapshot) with reasons.
func _on_day_news(_summary: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	refresh_market_after_midnight()


func refresh_market_after_midnight() -> void:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return
	# The clock's own &"prices" job runs this same sync a few frames later; run it now so the page is today's.
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd refresh_market_after_midnight:288")
	session._sync_market_prices_from_chronicle(session.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd refresh_market_after_midnight:289")
	market_state()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd refresh_market_after_midnight:290")
	var sh := _screens_host()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd refresh_market_after_midnight:291")
	if sh != null and sh.is_screen_built(&"market"):
		var ms := sh.get_screen(&"market") as MarketScreen
		if ms != null:
			ms.refresh()


func _screens_host() -> PlayerScreensHost:
	var zzt := Time.get_ticks_usec()
	var orch: Variant = host.get("hud_orchestrator") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _screens_host:299")
	if orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).screens_host != null:
		return (orch as WorldHudOrchestrator).screens_host
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _screens_host:301")
	return null


func _wire_market() -> void:
	var zzt := Time.get_ticks_usec()
	var sh := _screens_host()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _wire_market:306")
	if sh == null:
		return
	# P1 perf: the Market page is built on first open; it is wired then (or now, if built).
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _wire_market:309")
	sh.with_screen(&"market", func(s: Control) -> void: _wire_market_page(s as MarketScreen), "wire")


func _wire_market_page(ms: MarketScreen) -> void:
	var zzt := Time.get_ticks_usec()
	if ms == null:
		return
	# The bus executes the trade on ValleySurfaces (the one purse); the page must not also change the ledger.
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _wire_market_page:316")
	ms.apply_local_trade = false
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _wire_market_page:317")
	if _wired_market != ms:
		_wired_market = ms
		if not ms.trade_command_emitted.is_connected(_on_trade_command):
			ms.trade_command_emitted.connect(_on_trade_command)


## Runs before the Market page redraws: executes the queued trade now and mirrors the purse.
func _on_trade_command(slot: int, cmd: GameCommand) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or session.game_session == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:327")
	var args: Dictionary = cmd.args
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:328")
	var before := session.surfaces.coin_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:329")
	session.game_session.bus.flush()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:330")
	var total := int(args.get("total_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:331")
	var kind := String(args.get("item_kind", "commodity"))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:332")
	var is_market_good := ValleySurfaces.BASE_PRICES.has(StringName(str(args.get("item", ""))))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:333")
	if cmd.op == &"sell" and (kind == "item" or not is_market_good):
		_sell_outside_market_goods(slot, args, total)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:335")
	if session.purse != null:
		session.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:337")
	market_state()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_trade_command:338")
	last_trade = {"op": String(cmd.op), "item": args.get("item"), "total_cp": total, "purse_before": before,
		"purse_after": session.surfaces.coin_of(slot)}


## A crafted or looted ItemModel (or a commodity that is not one of the eight market goods) sold at the stall:
## ValleySurfaces does not trade those, so the item leaves the ledger here and the stall pays from its purse.
func _sell_outside_market_goods(slot: int, args: Dictionary, total: int) -> void:
	var zzt := Time.get_ticks_usec()
	var led := ledger()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sell_outside_market_goods:346")
	if led == null or not led.is_slot_active(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sell_outside_market_goods:348")
	var sm: Dictionary = session.surfaces.market
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sell_outside_market_goods:349")
	if int(sm.get("merchant_coin", 0)) < total:
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sell_outside_market_goods:351")
	var st: Dictionary = led.slot_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sell_outside_market_goods:352")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sell_outside_market_goods:374")
	st["coin"] = int(st.get("coin", 0)) + total
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _sell_outside_market_goods:375")
	sm["merchant_coin"] = int(sm.get("merchant_coin", 0)) - total


func _on_surface_command(_rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if session != null and session.purse != null:
		session.purse.reconcile(_slot())


# ------------------------------------------------------------------ world wiring

## Called once the world, the player and the roadside systems exist (after boot, Continue and quick load):
## wires combat and puts back what the last load restored.
func after_world_ready() -> void:
	var zzt := Time.get_ticks_usec()
	var lt0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:389")
	_sync_session()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:390")
	if news != null:
		news.reset()   # a fresh look after boot, Continue or a quick load: today's prices, the caravans on the roads
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:392")
	LoadTrace.add("economy.sync_session", lt0)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:393")
	var ce: Variant = host.get("combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:394")
	if ce is ValleyCombatEncounters:
		var enc := ce as ValleyCombatEncounters
		if not enc.combat_hit.is_connected(_on_combat_hit):
			enc.combat_hit.connect(_on_combat_hit)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:398")
	var lt := Time.get_ticks_usec()       # P1 perf: load-trace spans for the parts of this phase
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:399")
	apply_restored()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:400")
	LoadTrace.add("economy.apply_restored", lt)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:401")
	lt = Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:402")
	ValleyEarth.of(host).build(host.get("world") as ValleyWorld)  # lane DG: the ground hands have changed, before anything stands on it
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:403")
	LoadTrace.add("economy.earth", lt)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:404")
	lt = Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:405")
	if ThemeTown.runs("props"):      # B5: a theme with a town of its own names the systems that run in it (ThemeTown)
		ValleyGroundedProps.of(host).build(host.get("world") as ValleyWorld)  # props lane: grounded props for Q5
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:407")
	LoadTrace.add("economy.grounded_props", lt)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:408")
	lt = Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:409")
	ValleyLife.of(host).loaded(host)       # cloud WE: what the life providers held of the journey before
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:410")
	ValleyWeIce.of(host).on_loaded()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:411")
	ValleyWeRoads.of(host).on_loaded()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:412")
	host.set(&"_carry_at", Vector3.INF)      # where he stands now is where he saved, not a place he was set down in
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:413")
	ValleyWeWater.of(host).on_loaded()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:414")
	if ThemeTown.runs("mounts"):
		ValleyMounts.of(host).build(host.get("world") as ValleyWorld)  # prod-mount: the stable, the horse, riding
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:416")
	LoadTrace.add("economy.mounts", lt)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:417")
	if ThemeTown.runs("land"):
		ValleyLand.of(host).build(host.get("world") as ValleyWorld)  # lane N land: the strip, the race, the quarry, the wood, the pen, the buyer
		ValleyShare.of(host).build()  # lane N share: the player's goods on the carts
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:420")
	ValleyNeeds.of(host).build(host.get("world") as ValleyWorld)  # lane N needs: well, river, hatch, healer, the fever
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:421")
	if ThemeTown.runs("homestead"):
		ValleyHomestead.of(host).build(host.get("world") as ValleyWorld)  # lane N home: the plot, the build, the home and shop
		ValleyHouseInside.of(host).build(host.get("world") as ValleyWorld)  # lane N V118: the finished house, walked into
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:424")
	if ThemeTown.runs("works"):
		ValleyWorks.of(host).build(host.get("world") as ValleyWorld)  # lane DG: what the player builds piece by piece (after the plots)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:426")
	if ThemeTown.runs("water"):
		ValleyWater.of(host).build(host.get("world") as ValleyWorld)  # lane N water: the jetty's boats, swimming, horse gear
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:428")
	if ThemeTown.runs("family"):
		ValleyFamily.of(host).build(host.get("world") as ValleyWorld)  # lane N family: courtship, the heir, pets, dice, the barrel
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:430")
	if ThemeTown.runs("weave"):
		ValleyWeave.of(host).build(host.get("world") as ValleyWorld)  # lane N weave: the family at home, remarks, work as exertion
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:432")
	if ThemeTown.runs("hamlet"):
		ValleyHamlet.of(host).build(host.get("world") as ValleyWorld)  # lane DG: the player's place, its people and its hearth's card
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:434")
	ValleyRest.of(host)  # lane N time: the wait key (rest_wait) and the Flagon asks before a room
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:435")
	ValleyWaking.of(host).build()  # lane N waking: a night in the open that a party near it breaks
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:436")
	ValleyBandView.of(host)  # lane N review: the band in words, aside from the one met, no follower's E in a fight
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:437")
	ArrivalCardT.of(host).call(&"watch", host.get("world"))  # b1 safety: the loading card over a long arrival hold
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd after_world_ready:438")
	if session != null and session.purse != null:
		session.purse.reconcile(_slot())


func _traffic_roster() -> Array:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get("ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _traffic_roster:444")
	if ai is AiDirector and (ai as AiDirector).traffic != null and is_instance_valid((ai as AiDirector).traffic):
		return ValleyGroundedProps.of(host).fix_roster((ai as AiDirector).traffic.roster())  # wrecks by the verge
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _traffic_roster:446")
	return []


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:452")
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:453")
	if _accum < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:455")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:456")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:457")
	_wire_market()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:458")
	_wire_barrow()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:459")
	if session.purse != null:
		session.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:461")
	var actor: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:462")
	if caravans != null and ThemeTown.runs("caravans") and actor is Node3D and is_instance_valid(actor):
		for out: Dictionary in caravans.tick({slot: (actor as Node3D).global_position}):
			_toast(_outcome_line(out))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _process:465")
	if actor is Node3D and is_instance_valid(actor):
		follow_place({slot: (actor as Node3D).global_position})


## b1 safety (region on only): where a player stands says which hamlet he is at. Per slot `pos_by_slot` ({slot: world
## position}): the hamlet whose ground holds the position (ValleyWorld.hamlet_containing: Belorgard's page, or a
## hamlet's plan pad), else the last one; written to `session.slot_locations[slot]`. The host's own slot also moves
## `session.active_settlement_id` and the market's prices with it (one market a session: see SAFETY.md). With the
## region off nothing is read or written, as before. Returns {slot: settlement_id} for the slots whose hamlet changed.
func follow_place(pos_by_slot: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var changed := {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd follow_place:476")
	var w := host.get("world") as ValleyWorld if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd follow_place:477")
	if w == null or w.region == null or session == null or session.valley_map == null:
		return changed
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd follow_place:479")
	var roster: Array = session.valley_map.hamlets
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd follow_place:480")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd follow_place:495")
	return changed


# ------------------------------------------------------------------ skills from use

func _on_combat_hit(hit: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or session.progression == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:503")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:504")
	if not session.progression.has_slot(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:506")
	var lo: Variant = host.get("weapon_loadout")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:507")
	var weapon_id := WeaponLoadoutController.UNARMED_ID
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:508")
	if lo is WeaponLoadoutController:
		weapon_id = String((lo as WeaponLoadoutController).get_active_loadout().get("weapon_id", weapon_id))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:510")
	var action := "light_hit"
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:511")
	var src := String(hit.get("source", "melee"))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:512")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:524")
	var tk := String(hit.get("target_kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:525")
	var target_kind := "training_dummy" if tk == "dummy" else ("sparring_partner" if (tk == "duelist" or bool(hit.get("spar_yielded", false))) else "live_foe")
	# Play review 24 (lane N fights): the foe and the game day bound the gain (WeaponSkills._bound_live_gain).
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:527")
	var day := int(session._current_chronicle_tick()) / 1440 if session.has_method(&"_current_chronicle_tick") else -1
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:528")
	var bound := {"target_id": String(hit.get("target_id", ""))}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:529")
	if day >= 0:
		bound["day"] = day
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_combat_hit:531")
	last_skill_use = record_use(slot, weapon_id, action, target_kind, bound)


## One weapon-skill use for `slot` (falls back to the weapon's family when the item table does not know its id).
## `bound`: WeaponSkills' optional target_id and day (one fight is not three levels).
func record_use(slot: int, weapon_id: String, action: String, target_kind: String = "live_foe", bound: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null or session.progression == null:
		return {"ok": false, "error": "no progression"}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd record_use:539")
	var ws := session.progression.weapon_skills
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd record_use:540")
	var key := weapon_id
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd record_use:541")
	if ws.resolve_skill_family(key) == "":
		var fb: Dictionary = WeaponLoadoutController.FALLBACK_WEAPONS.get(weapon_id, {})
		key = String(fb.get("family", "blade"))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd record_use:544")
	var res := ws.record_combat_use(slot, key, action, bound.merged({"target_kind": target_kind}))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd record_use:545")
	res["weapon"] = weapon_id
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd record_use:546")
	res["action_kind"] = action
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd record_use:547")
	return res


# ------------------------------------------------------------------ loot through LootRoller

## Everything a fallen outlaw had, into `slot`'s ledger and purse (LootBody): what he fought with, what he wore that is
## worth taking, the coin and spoil of his pack. The search page takes piece by piece instead.
func award_bandit_loot(slot: int, drop: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var led := ledger()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:556")
	if led == null or not led.is_slot_active(slot):
		return {"ok": false, "error": "no ledger"}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:558")
	var body := LootBody.of_drop(session, drop)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:559")
	body.coin_cp = ValleyCompanionLife.loot_coin(host, slot, body.coin_cp)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:560")
	var got := body.take_all(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:561")
	var out := {"ok": true, "source_id": String(drop.get("source_id", drop.get("id", "bandit"))), "weapon_item_id": 0, "items": got["item_ids"],
		"hoard": {"ok": true, "coin_cp": got["coin_cp"], "commodities_count": got["spoil"], "item_ids": got["item_ids"]}}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:563")
	for iid: int in got["item_ids"]:
		var it := led.get_item(slot, iid)
		if int(out["weapon_item_id"]) == 0 and GearCatalog.kind(it) == &"weapon":
			out["weapon_item_id"] = iid
			out["weapon_name"] = it.display_name
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:568")
	var names: Array = got["names"]
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:569")
	var more := ScreenWords.w("valley.economy_binding.and_other_things", {"names": int((names.size() - 2))}) if names.size() > 3 else ""
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:570")
	out["line"] = ScreenWords.w("valley.economy_binding.you_take", {"coin_cp": VoiceWords.money(int(got["coin_cp"])), "join": ", ".join(PackedStringArray(names.slice(0, 2 if more != "" else 3))), "more": more}) if not names.is_empty() else ScreenWords.w("valley.economy_binding.you_take_2", {"coin_cp": VoiceWords.money(int(got["coin_cp"]))})
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:571")
	last_loot_award = out.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_bandit_loot:572")
	return out


## WS8 keeps the barrow's kill loot (rolled through LootRoller) per slot on the bestiary; this puts each roll
## into that slot's item ledger as it happens. The bestiary is rebuilt with the world, so this re-wires lazily.
func _wire_barrow() -> void:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get("world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _wire_barrow:579")
	if not (w is ValleyWorld):
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _wire_barrow:581")
	for b: Variant in (w as ValleyWorld).all_bestiaries():   # the barrow's and each site level's (Stage 3 C8)
		if b is DungeonBestiary and is_instance_valid(b) and not (b as DungeonBestiary).loot_rolled.is_connected(_on_barrow_loot):
			(b as DungeonBestiary).loot_rolled.connect(_on_barrow_loot)


func _on_barrow_loot(loot: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var r := award_hoard_result(int(loot.get("slot", _slot())), loot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_barrow_loot:588")
	last_loot_award = r


## Puts one LootRoller.roll_hoard result ({ok, coin_cp, commodities, items}) into `slot`'s ledger and the purse.
func award_hoard_result(slot: int, loot: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var led := ledger()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:594")
	if led == null or not led.is_slot_active(slot) or not bool(loot.get("ok", false)):
		return {"ok": false, "error": "no ledger or no loot"}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:596")
	var st: Dictionary = led.slot_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:597")
	var ids: Array = []
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:598")
	var found: Array = loot.get("items", [])
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:599")
	for i in found.size():
		var it: Variant = found[i]
		if it is ItemModel:
			it = ItemSources.real_thing(it as ItemModel, led.data, String(loot.get("hoard_id", "")), GearMaker.context(session, int(loot.get("occupant_no", 0))))
			found[i] = it                 # what he is told he takes is what he gets (DungeonBestiary._loot_text)
			var add := PlayerGear.new(led, slot).take_new(it as ItemModel)
			if bool(add.get("ok", false)):
				ids.append(int(add["item_id"]))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:607")
	var comms: Dictionary = st["commodities"]
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:608")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:618")
	var coin := ValleyCompanionLife.loot_coin(host, slot, int(loot.get("coin_cp", 0)))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:619")
	st["coin"] = int(st.get("coin", 0)) + coin
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:620")
	if session.purse != null:
		session.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd award_hoard_result:622")
	return {"ok": true, "slot": slot, "item_ids": ids, "coin_cp": coin,
		"source": String(loot.get("occupant_id", ""))}


# ------------------------------------------------------------------ interaction (carts and re-hosted props)

## The interact key's hook: a cart on the road or a re-hosted prop within reach. True when it handled the key.
## `within_m`: only take a cart or re-hosted prop closer than this (the caller passes the distance of a nearer
## interactable it would otherwise open, e.g. a legacy waystone kiosk the player stands at).
func try_interact(pos: Vector3, within_m: float = INF) -> bool:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd try_interact:634")
	if caravans != null:
		var p := caravans.nearest(pos, minf(ValleyCaravanParties.MEET_RADIUS_M, within_m))
		if not p.is_empty():
			open_caravan_card(int(p["traffic_id"]))
			return true
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd try_interact:639")
	var rh := nearest_rehost(pos, minf(REHOST_RADIUS_M, within_m))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd try_interact:640")
	if not rh.is_empty():
		return open_rehost(rh)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd try_interact:642")
	return false


func _rehost_anchor(anchor: String, near: Vector3) -> Variant:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get("world")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _rehost_anchor:647")
	if not (w is ValleyWorld):
		return null
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _rehost_anchor:649")
	var world := w as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _rehost_anchor:650")
	if anchor.begins_with("prop:"):
		return ValleyGroundedProps.use_point_of(host, anchor.substr(5))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _rehost_anchor:652")
	if anchor.begins_with("craft:"):
		return ValleyCraftStations.anchor_of(host, anchor.substr(6))  # cloud W craft
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _rehost_anchor:654")
	if anchor.begins_with("waystone:"):
		return ValleyWaystoneStones.stone_of(host, anchor.substr(9))  # polish-r4
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _rehost_anchor:656")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _rehost_anchor:670")
	return null


## Where each re-hosted mechanic stands now ({kind, id, prop, pos}).
func rehost_points(near: Vector3 = Vector3.ZERO) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd rehost_points:676")
	for r: Dictionary in ScreenWords.said(REHOSTS):
		var at: Variant = _rehost_anchor(String(r["anchor"]), near)
		if at is Vector3:
			var rec := r.duplicate(true)
			rec["pos"] = at
			out.append(rec)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd rehost_points:682")
	return out


func nearest_rehost(pos: Vector3, radius_m: float = REHOST_RADIUS_M) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd nearest_rehost:687")
	var bd := radius_m
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd nearest_rehost:688")
	for r: Dictionary in rehost_points(pos):
		var at: Vector3 = r["pos"]
		var d := Vector2(at.x - pos.x, at.z - pos.z).length()
		if d <= bd:
			bd = d
			best = r
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd nearest_rehost:694")
	return best


func open_rehost(rh: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var id := String(rh["id"])
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd open_rehost:699")
	if WildHunt.led(host, id):       # cloud Y: the spoor post and the blind say where the game stands, as the warden does
		return true
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd open_rehost:701")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd open_rehost:716")
	return false


func open_caravan_card(traffic_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	_card_tid = traffic_id
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd open_caravan_card:721")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CaravanCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd open_caravan_card:727")
	_card.bind(host.get("hud_orchestrator"), _slot())
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd open_caravan_card:728")
	_present_card({})
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd open_caravan_card:729")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _present_card(notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var p := caravans.get_party(_card_tid)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _present_card:735")
	if p.is_empty():
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _present_card:738")
	var dest := int(p["destination"])
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _present_card:739")
	var carters: Array = p["carters"]
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _present_card:740")
	var facts: Array[Dictionary] = [
		{"k": ScreenWords.w("valley.economy_binding.bound_for"), "v": session.settlement_name(dest) if dest != 0 else ScreenWords.w("valley.caravan_parties.the_next_market")},
		{"k": ScreenWords.w("valley.economy_binding.guards"), "v": str(int(p["troops"]))},
		{"k": ScreenWords.w("valley.economy_binding.due"), "v": ChronicleFormat.capitalize_first(String(p.get("eta_text", ""))) if String(p.get("eta_text", "")) != "" else ScreenWords.w("valley.economy_binding.no_word")},
		{"k": ScreenWords.w("valley.economy_binding.carter"), "v": String(carters[0]) if not carters.is_empty() else ScreenWords.w("valley.economy_binding.a_weathered_carter")},
	]
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _present_card:746")
	for l: Dictionary in GrainCarts.of(session).on_cart(_card_tid, _slot()):       # cloud MQ: his own sacks ride on it
		facts.append({"k": GrainCarts.word("load_fact"), "v": GrainCarts.word("load_fact_v", ValleyCarters._args(l))})
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _present_card:748")
	var gives: Array[Dictionary] = ValleyCarters.choices(host, _slot()) if String(p["status"]) != "raided" and session.deeds.pack_grain(_slot()) > 0 else ([] as Array[Dictionary])
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _present_card:749")
	var escorting := not caravans.escort_of(_slot()).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _present_card:750")
	var raided := String(p["status"]) == "raided"
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _present_card:751")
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
	var zzt := Time.get_ticks_usec()
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_card_choice:772")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_card_choice:773")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _on_card_choice:791")
	_present_card({"title": _outcome_title(out), "text": _outcome_line(out)})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


static func _outcome_title(out: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	match String(out.get("outcome", "")):
		"met": return "News from the Road"
		"escort_started": return "On the Road Together"
		"escort_completed": return "Safely Delivered"
		"escort_abandoned": return "Left Behind"
		"raid_plundered": return "The Cart is Yours"
		"raid_repelled": return "Driven Off"
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _outcome_title:807")
	return ScreenWords.w("valley.economy_binding.the_carters_shake_their_heads")


func _outcome_line(out: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not bool(out.get("ok", false)):
		return String(out.get("error", ScreenWords.w("valley.economy_binding.nothing_comes_of_it")))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _outcome_line:813")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _outcome_line:827")
	return ""


func _toast(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _toast:833")
	var h: Variant = host.get("hud")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd _toast:834")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


# ------------------------------------------------------------------ saves

## PlayerAdapter capture: the local slot's position, facing, place and loadout, read when a save is collected.
func capture_player_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if host == null or slot != _slot():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:844")
	var actor: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:845")
	if not (actor is Node3D) or not is_instance_valid(actor):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:847")
	var a := actor as Node3D
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:848")
	var yaw := float(a.get("face_yaw")) if a.get("face_yaw") != null else a.rotation.y
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:849")
	var lo_d := {}      # items lane: what he holds and wears and the quick bar are the ledger's (LDGR); a second list here could only disagree
	# b1 safety: the world position is the truth. In the paged country the hamlet is read off it, and so is "in the
	# dungeon"; the valley of one hamlet (region off) writes what it always wrote.
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:852")
	var w := host.get("world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:853")
	if w != null and w.region != null:
		var rec := ValleyEconomySave.make_player_slot(a.global_position, yaw, w.hamlet_index_at(a.global_position),
			ValleyWorld.in_dungeon(a.global_position), lo_d, "country")
		var mouth := SettlementEntrances.to_save(host) if ValleyWorld.in_dungeon(a.global_position) else {}
		if not mouth.is_empty():
			rec["mouth"] = mouth        # ENTRANCES.md: the mouth this player went in by, for the way out after a load
		_add_vitals(rec, a)
		return rec
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:861")
	var rec1 := ValleyEconomySave.make_player_slot(a.global_position, yaw, int(host.get("_hamlet_idx")),
		bool(host.get("_in_dungeon")), lo_d)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:863")
	_add_vitals(rec1, a)
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_player_slot:864")
	return rec1


func _add_vitals(rec: Dictionary, a: Node3D) -> void:
	var zzt := Time.get_ticks_usec()
	if a is RigActor and (a as RigActor).vitals != null:
		rec["vitals"] = ValleyEconomySave.make_vitals((a as RigActor).vitals, (a as RigActor).is_down())


func capture_shared() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:874")
	var re: Variant = host.get("road_encounters")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:875")
	if re is ValleyRoadEncounters and is_instance_valid(re):
		out["road_encounters_state"] = (re as ValleyRoadEncounters).export_state_dict()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:877")
	var ws: Variant = host.get("wilderness_sites")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:878")
	if ws is ValleyWildernessSites and is_instance_valid(ws):
		out["wilderness_sites_state"] = (ws as ValleyWildernessSites).export_state_dict()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:880")
	var st: Variant = host.get("activity_stations")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:881")
	if st is ValleyActivityStations and is_instance_valid(st):
		out["activity_stations_state"] = (st as ValleyActivityStations).export_state_dict()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:883")
	if caravans != null:
		out["caravans_state"] = caravans.export_state_dict()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:885")
	var lc: Variant = host.get("living_clock")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:886")
	if lc is LivingClock and is_instance_valid(lc):
		var cl := (lc as LivingClock).minutes_to_save()
		if not cl.is_empty():
			out["clock"] = cl
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd capture_shared:890")
	return out


## b1 safety: a record made in the barrow (schema 1 records are migrated to the same place) wakes the player at the
## saved place inside it. The barrow's faction is restored byte-exact (DungeonBarrowSave) and stays so until it first
## steps (its AI runs at 10 Hz): only then does it sense a player standing in its halls, as the running game would.
## False is the old behaviour (wake at the hamlet), kept for tools and tests (test_region_safety R4/O4).
static var restore_into_dungeon := true


## Puts back what the last load restored: roadside state, loadout, then the player's place (ValleyWorld.restore_place:
## the barrow, the hamlet's surface, or the country; where the record does not fit, the player keeps the arrival spawn).
func apply_restored() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var res := {"shared": false, "loadout": false, "position": false}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:904")
	if session == null or session.player_save == null:
		return res
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:906")
	var sh := session.player_save.take_restored_shared()
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:907")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:925")
	var d := session.player_save.take_restored_slot(_slot())
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:926")
	if d.is_empty():
		return res
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:928")
	var vg: Variant = host.get("valley_gear")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:929")
	if vg is ValleyGear and is_instance_valid(vg):
		(vg as ValleyGear).sync(false)
		if d.get("loadout") is Dictionary:      # a journey from before the quick bar: its four weapons become his own things
			var pid := int((vg as ValleyGear).ledger().slot_state(_slot()).get("person_id", 0)) if (vg as ValleyGear).ledger() != null else 0
			(vg as ValleyGear).gear.adopt_old_loadout(d["loadout"], GearMaker.context(session, pid))
		if host.get("world") is ValleyWorld:
			(vg as ValleyGear).settle_heaps((host.get("world") as ValleyWorld).settled)
		(vg as ValleyGear).sync(true)
		res["loadout"] = true
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:938")
	var actor: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:939")
	if d.get("vitals") is Dictionary and actor is RigActor and is_instance_valid(actor) and (actor as RigActor).vitals != null:
		ValleyEconomySave.restore_vitals(d["vitals"], (actor as RigActor).vitals, LivingValley.UP_AFTER_FALL)
	# b1 safety: where the record puts the player is the world's answer (ValleyWorld.restore_place), and setting him
	# down is an arrival (ValleyWorld.arrive holds him until the ground there is live). A record made in the barrow
	# goes back into the barrow, at the same place.
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:944")
	var w := host.get("world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:945")
	var place := w.restore_place(d, int(host.get("_hamlet_idx"))) if w != null else {
		"ok": int(d.get("hamlet_idx", -1)) == int(host.get("_hamlet_idx")) and not bool(d.get("in_dungeon", false)),
		"pos": ValleyEconomySave.player_pos(d), "in_dungeon": false, "why": ""}
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:948")
	if bool(place["ok"]) and bool(place["in_dungeon"]) and not restore_into_dungeon:
		place["ok"] = false
		place["why"] = "it was made in the barrow and restore_into_dungeon is off: the player wakes at the hamlet"
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:951")
	if bool(place["ok"]) and bool(place["in_dungeon"]) and w != null and w.region != null:
		SettlementEntrances.from_save(host, d.get("mouth"))      # ENTRANCES.md: the way out of this dungeon is its mouth
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:953")
	if bool(place["ok"]) and bool(place["in_dungeon"]) != bool(host.get("_in_dungeon")):
		if host.has_method(&"action_toggle_dungeon"):
			host.call(&"action_toggle_dungeon", true)
		place["ok"] = bool(place["in_dungeon"]) == bool(host.get("_in_dungeon"))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:957")
	if not bool(place["ok"]) and String(place["why"]) != "":
		print("ValleyEconomyBinding: the saved place was not restored (%s); the player keeps the arrival spawn" % String(place["why"]))
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:959")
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
	zzt = LoadTrace.zz(zzt, "valley_economy_binding.gd apply_restored:975")
	return res
