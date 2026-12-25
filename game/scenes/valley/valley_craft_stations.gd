class_name ValleyCraftStations
extends Node
## Cloud W craft: the crafting card at the walked town's three stations (docs/cloud/w/reach/craft.md).
##   forge    the smithy's forge yard (ValleyWorld.smithy_pos: the hearth's west side, where the smith works it)
##   kitchen  the Flagon's yard kitchen (ValleyGroundedProps "flagon_kitchen")
##   bench    the wise-woman's bench by the north-west cottage (ValleyGroundedProps "wise_bench")
##   loom, wheel   (W crafts two) the weaver's loom and the potter's wheel, rows of data with their own words
##            (StationCraft.town_row); their by-hand way is one loop for both, and what is woven to wear can be put on here
## The interact key reaches each through ValleyEconomyBinding.REHOSTS (kind "craft"), so the prompt and the key ask
## the same InteractPick as everything else. The card speaks StationCraft only through SIM commands sent with the
## player's slot (ValleySession.submit_sim_command -> CommandBus -> ValleySimCommandRouter -> StationCraft):
##   simple    one choice: make the station's plain piece ("Forge a knife: 1 iron, 1 timber")
##   standard  pick the recipe, the material and the process (quench / fire / flame), then make it; at the forge he makes
##             it with his own hands at the anvil (ValleyAnvil: heat, strike, quench) and the card says what came of it
##   deep      the hands-on loop: the forge's heat, hammer and quench, the pot's heat, stir and pull, the still's
##             warm, cool, stir and decant
## The mode starts at the journey's `crafting.complexity` (simple by default) and the card can change it.
## Every card also offers the bounded sale to the station's buyer (and the bench sells herbs).
## Per player slot: the card belongs to the host's local slot; the picks are per slot. No singletons.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "ValleyCraftStations"
## The forge's use point from the smithy's landmark (m): the hearth's west side in the forge yard
## (VoxelCraft._forge_yard: hearth at +2.4..3.8 m east, -1.75..-0.1 m north of the yard's centre).
const FORGE_OFFSET := Vector3(1.2, 0.0, -2.4)

var host: Node = null
var card: InteractionCardPresenter = null
var open_station := ""
var house: Dictionary = {}          # {title, body, keeper}: the town's house the station is in (TownDuties); empty: the valley's own, in the open
var ordering := false               # the card shows the smith's order page
var mending := 0                    # the piece the card's mending page shows (ItemLedger id; 0 = another page)
var picks: Dictionary = {}          # slot -> {station: {recipe, material, process}}
var last_result: Dictionary = {}
var last_line := ""


static func of(p_host: Node) -> ValleyCraftStations:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd of:40")
	if n is ValleyCraftStations:
		return n as ValleyCraftStations
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd of:42")
	var c := ValleyCraftStations.new()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd of:43")
	c.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd of:44")
	c.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd of:45")
	p_host.add_child(c)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd of:46")
	return c


## Where a station is used from (on the ground), or null.
static func anchor_of(p_host: Node, station: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	if p_host == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd anchor_of:53")
	var w: Variant = p_host.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd anchor_of:54")
	if not (w is ValleyWorld):
		return null
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd anchor_of:56")
	var world := w as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd anchor_of:57")
	match station:
		"forge":
			if world.smithy_pos == Vector3.ZERO:
				return null
			var p := world.smithy_pos + FORGE_OFFSET
			p.y = world.ground_y_at(p.x, p.z)
			return p
		"kitchen":
			return ValleyGroundedProps.use_point_of(p_host, "flagon_kitchen")
		"bench":
			return ValleyGroundedProps.use_point_of(p_host, "wise_bench")
		"loom":
			return ValleyGroundedProps.use_point_of(p_host, "weavers_loom")
		"wheel":
			return ValleyGroundedProps.use_point_of(p_host, "potters_yard")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd anchor_of:72")
	return null


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _session:77")
	return s as ValleySession if s is ValleySession else null


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get(&"local_slot")) if host != null else 0


func _sc() -> StationCraft:
	var zzt := Time.get_ticks_usec()
	return StationCraft.of(_session())


func is_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return card != null and is_instance_valid(card) and card.is_open()


func pick(station: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var by: Dictionary = picks.get(_slot(), {})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd pick:94")
	if not by.has(station):
		by[station] = {"recipe": String((StationCraft.RECIPES[station] as Array)[0]["id"]),
			"material": String((StationCraft.MATERIALS[station] as Array)[0]["id"]),
			"process": String((StationCraft.PROCESS_CHOICES[station] as Array)[0]["id"])}
		picks[_slot()] = by
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd pick:99")
	return by[station]


## Opens the station's card for the local slot, at the valley's own station or `in_house` of another town. True when shown.
func open(station: String, in_house: Dictionary = {}) -> bool:
	var zzt := Time.get_ticks_usec()
	if not StationCraft.STATION_SPECS.has(station) or _session() == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd open:106")
	open_station = station
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd open:107")
	house = in_house
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd open:108")
	ordering = false
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd open:109")
	mending = 0
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd open:110")
	if card == null or not is_instance_valid(card):
		card = InteractionCardPresenter.new()
		card.name = "CraftCard"
		add_child(card)
		card.choice_selected.connect(_on_choice)
		card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd open:116")
	card.bind(host.get(&"hud_orchestrator"), _slot())
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd open:117")
	_present({})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd open:118")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd open:120")
	return card.is_open()


func close() -> void:
	var zzt := Time.get_ticks_usec()
	if card != null and is_instance_valid(card):
		card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd close:126")
	open_station = ""


func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	open_station = ""
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_dismissed:131")
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## The words for a recipe's needs: "1 iron, 1 timber"; a data station has its own words for its stuff.
static func needs_text(need: Dictionary, station := "") -> String:
	var zzt := Time.get_ticks_usec()
	var parts: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd needs_text:138")
	var own: Dictionary = (StationCraft.town_row(station).get("words", {}) as Dictionary).get("carry", {})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd needs_text:139")
	for g: String in (need.get("goods", {}) as Dictionary):
		parts.append("%d %s" % [int(need["goods"][g]), String(own.get(g, ValleySurfaces.display_name(StringName(g)).to_lower()))])
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd needs_text:141")
	for f: String in (need.get("flora", {}) as Dictionary):
		parts.append("%d %s" % [int(need["flora"][f]), String(own.get(f, f.replace("_", " ")))])
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd needs_text:143")
	return ", ".join(parts)


func _verb(station: String) -> String:
	var zzt := Time.get_ticks_usec()
	return {"forge": ScreenWords.w("valley.craft_stations.forge"), "kitchen": ScreenWords.w("valley.craft_stations.cook"), "bench": ScreenWords.w("valley.craft_stations.brew")}.get(station, StationCraft.town_word(station, "verb"))


## The name of the townsperson whose trade the station is, or `nobody` when there is none about.
func _keeper_name(station: String) -> String:
	var zzt := Time.get_ticks_usec()
	var key := String(StationCraft.town_row(station).get("keeper", ""))
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _keeper_name:153")
	var dl: Variant = _session().get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _keeper_name:154")
	if key != "" and dl is Object and (dl as Object).has_method(&"ensure"):
		var store: PersonStore = (dl as Object).call(&"ensure")
		var id := store.person_by_key(StringName(key)) if store != null else 0
		if id != 0:
			return store.display_name(id)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _keeper_name:159")
	return StationCraft.town_word(station, "nobody")


## Something off this station that he carries and could wear and does not: the dearest.
func _to_wear(station: String) -> ItemModel:
	var zzt := Time.get_ticks_usec()
	if StationCraft.town_word(station, "wear") == "":
		return null
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _to_wear:166")
	var it := _sc().best_piece(_session(), _slot(), station)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _to_wear:167")
	return it if it != null and not GearCatalog.slots_for(it).is_empty() else null


## The card's choices for the slot's mode and the open loop (ids are what _on_choice understands).
func choices(station: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:173")
	var sc := _sc()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:174")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:175")
	var mode := sc.mode_of(sess, slot)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:176")
	var pk := pick(station)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:177")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:178")
	if ordering and station == "forge":
		return _order_choices(sess, sc, slot)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:180")
	if mending != 0 and station == "forge":
		return _mend_choices(sess, sc, slot)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:182")
	var deep := sc.deep_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:183")
	if mode == "deep" and not deep.is_empty() and String(deep.get("station", "")) == station:
		match station:
			"forge":
				out.append({"id": "deep:heat", "text": ScreenWords.w("valley.craft_stations.work_the_bellows"), "hint": ScreenWords.w("valley.craft_stations.bring_the_billet_up_into_its")})
				out.append({"id": "deep:strike", "text": ScreenWords.w("valley.craft_stations.strike"), "hint": ScreenWords.w("valley.craft_stations.hit_when_the_swing_is_at_its")})
				out.append({"id": "deep:rest", "text": ScreenWords.w("valley.craft_stations.let_it_sit_on_the_anvil"), "hint": ScreenWords.w("valley.craft_stations.the_hammers_swing_moves_on_the")})
				out.append({"id": "deep:finish", "text": ScreenWords.w("valley.craft_stations.quench_it"), "hint": ScreenWords.w("valley.craft_stations.finish_the_piece_what_you")})
			"kitchen":
				out.append({"id": "deep:heat", "text": ScreenWords.w("valley.craft_stations.let_it_cook_a_while"), "hint": ScreenWords.w("valley.craft_stations.a_minute_over_the_fire")})
				out.append({"id": "deep:stir", "text": ScreenWords.w("valley.craft_stations.stir_the_pot"), "hint": ScreenWords.w("valley.craft_stations.keep_it_from_catching")})
				out.append({"id": "deep:finish", "text": ScreenWords.w("valley.craft_stations.take_it_off_the_fire"), "hint": ScreenWords.w("valley.craft_stations.too_soon_is_raw_too_late_is")})
			_ when StationCraft.is_town(station):
				for step: String in ["act", "up", "down", "finish"]:
					out.append({"id": "deep:" + step, "text": StationCraft.town_word(station, step), "hint": StationCraft.town_word(station, step + "_hint")})
			_:
				out.append({"id": "deep:warm", "text": ScreenWords.w("valley.craft_stations.feed_the_flame"), "hint": ScreenWords.w("valley.craft_stations.raise_the_stills_heat")})
				out.append({"id": "deep:cool", "text": ScreenWords.w("valley.craft_stations.damp_the_flame"), "hint": ScreenWords.w("valley.craft_stations.lower_the_stills_heat")})
				out.append({"id": "deep:stir", "text": ScreenWords.w("valley.craft_stations.stir_the_steep"), "hint": ScreenWords.w("valley.craft_stations.stirs_count_only_in_the_working")})
				out.append({"id": "deep:finish", "text": ScreenWords.w("valley.craft_stations.decant_it"), "hint": ScreenWords.w("valley.craft_stations.pour_off_what_you_have_made")})
		out.append({"id": "leave", "text": ScreenWords.w("valley.craft_stations.step_back_the_work_waits"), "hint": ""})
		return out
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:204")
	var r := StationCraft.recipe_of(station, String(pk["recipe"]))
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:205")
	var m := StationCraft.material_of(station, String(pk["material"]))
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:206")
	if station == "forge" and String(deep.get("station", "")) == station:
		var waits := String(StationCraft.recipe_of(station, String(deep["recipe"])).get("label", "it"))
		out.append({"id": "anvil:resume", "text": ScreenWords.w("valley.craft_stations.go_back_to_the_anvil"), "hint": ScreenWords.w("valley.craft_stations.waits_there_as_you_left_it", {"piece": _first_up(waits)}),
			"enabled": house.is_empty()})        # it lies on the anvil it was begun at
	elif mode == "simple":
		var r0: Dictionary = (StationCraft.RECIPES[station] as Array)[0]
		var m0: Dictionary = (StationCraft.MATERIALS[station] as Array)[0]
		var need0 := StationCraft.forge_need(sess, slot, station, StationCraft.needs(station, String(r0["id"]), String(m0["id"])))  # cloud SK
		var short0 := sc.shortfall(sess, slot, need0)
		out.append({"id": "make", "text": "%s %s (%s)" % [_verb(station), String(r0["label"]), _time_words(station)], "hint": ScreenWords.w("valley.craft_stations.takes") + needs_text(need0, station)
			+ ("" if short0.is_empty() else ScreenWords.w("valley.craft_stations.you_are_short")), "enabled": short0.is_empty()})
	else:
		var p := StationCraft.process_of(station, String(pk["process"]))
		out.append({"id": "cycle:recipe", "text": ScreenWords.w("valley.craft_stations.make", {"label": String(r["label"])}), "hint": ScreenWords.w("valley.craft_stations.change_what_you_make")})
		out.append({"id": "cycle:material", "text": ScreenWords.w("valley.craft_stations.from", {"label": String(m["label"])}), "hint": ScreenWords.w("valley.craft_stations.what_it_is_made_of_changes_its")})
		if mode == "standard" or StationCraft.is_town(station):
			out.append({"id": "cycle:process", "text": ScreenWords.w("valley.craft_stations.work", {"label": String(p["label"])}), "hint": StationCraft.town_word(station, "process_hint") if StationCraft.is_town(station) else ScreenWords.w("valley.craft_stations.how_you_work_it")})
		var need := StationCraft.forge_need(sess, slot, station, StationCraft.needs(station, String(pk["recipe"]), String(pk["material"]), String(pk["process"])))  # cloud SK
		var short := sc.shortfall(sess, slot, need)
		var by_hand := mode == "standard" and station == "forge" and house.is_empty()      # the hero's places at the anvil are the home smithy's (ValleyAnvil)
		out.append({"id": "anvil:begin" if by_hand else ("make" if mode == "standard" else "deep:begin"),
			"text": ScreenWords.w("valley.craft_stations.work_it_at_the_anvil", {"time_words": _time_words(station)}) if by_hand else ("%s it (%s)" % [_verb(station), _time_words(station, pk)]) if mode == "standard" else ScreenWords.w("valley.craft_stations.start_the_work_by_hand", {"time_words": _time_words(station, pk)}),
			"hint": ScreenWords.w("valley.craft_stations.takes") + needs_text(need, station) + ("" if short.is_empty() else ScreenWords.w("valley.craft_stations.you_are_short")), "enabled": short.is_empty()})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:229")
	var left := sc.supply_left_today(sess, slot, station)
	# Audit 1 round 2: once the buyer takes no more of your work today, the keeper sells you no more stock today.
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:231")
	var full := sc.buyer_full(sess, slot, station)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:232")
	out.append({"id": "buy", "text": ScreenWords.w("valley.craft_stations.buy", {"label": String((StationCraft.SUPPLY[station] as Dictionary)["label"]), "money": VoiceWords.money(sc.supply_price(sess, station))}),
		"hint": (ScreenWords.w("valley.craft_stations.takes_no_more_of_your_work", {"buyer": String(StationCraft.STATION_SPECS[station]["buyer"]).capitalize()})) if full
			else ScreenWords.w("valley.craft_stations.from_s_own_store_more_today", {"buyer": String(StationCraft.STATION_SPECS[station]["buyer"]), "left": int(left)}),
		"enabled": left > 0 and not full})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:236")
	var best := sc.best_piece(sess, slot, station)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:237")
	if best != null:
		var q := sc.quote(sess, slot, station, best)
		out.append({"id": "sell", "text": ScreenWords.w("valley.craft_stations.sell_your", {"buyer": String(StationCraft.STATION_SPECS[station]["buyer"]), "display_name": best.display_name, "price": VoiceWords.money(int(q["price"]))}),
			"hint": ScreenWords.w("valley.craft_stations.worth_but_all_his_coin", {"fair": VoiceWords.money(int(q["fair"]))}) if bool(q.get("short", false)) else ScreenWords.w("valley.craft_stations.fair_worth_the_buyer_pays_x", {"fair": int(q["fair"]), "glut_factor": "%.2f" % [float(q["glut_factor"])], "sold_today": int(q["sold_today"]), "sales_cap": int(q.get("sales_cap", StationCraft.SALES_PER_DAY))}),
			"enabled": int(q["sold_today"]) < int(q.get("sales_cap", StationCraft.SALES_PER_DAY)) and int(q["price"]) <= int(q["purse_left"])})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:242")
	var wearable := _to_wear(station)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:243")
	if wearable != null:
		var called := {"item": wearable.display_name.to_lower()}
		out.append({"id": "wear", "text": StationCraft.town_word(station, "wear").format(called), "hint": StationCraft.town_word(station, "wear_hint")})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:246")
	if station == "forge":
		_order_rows(out, sess, sc, slot)
		_mend_row(out, sess, sc, slot)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:249")
	if station == "kitchen":
		_eat_row(out, sess, slot)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:251")
	if station == "forge" and host != null and is_instance_valid(host):  # lane DG: the smith sells a mallet and a saw
		var tools := ValleyWorks.of(host).tool_choice(slot)
		if not tools.is_empty():
			out.append(tools)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:255")
	var scrap := sc.scrap_piece(sess, slot) if station == "forge" else null      # cloud SK act: smithing.act_melt
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:256")
	if scrap != null:
		var coal := sc.shortfall(sess, slot, {"goods": {"timber": 1}, "flora": {}})
		out.append({"id": "melt", "text": SkActs.words(sess, "act.smithing.melt", {"piece": scrap.display_name}), "hint": SkActs.words(sess, "act.smithing.melt.hint"),
			"enabled": coal.is_empty()})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:260")
	for md: String in StationCraft.MODES:
		if md != mode:
			out.append({"id": "mode:" + md, "text": {"simple": ScreenWords.w("valley.craft_stations.keep_it_simple"), "standard": ScreenWords.w("valley.craft_stations.choose_the_recipe_and_materials"), "deep": ScreenWords.w("valley.craft_stations.work_it_by_hand")}[md],
				"hint": {"simple": ScreenWords.w("valley.craft_stations.one_choice"), "standard": ScreenWords.w("valley.craft_stations.recipe_material_and_quench") if station == "forge" else ScreenWords.w("valley.craft_stations.recipe_material_and_process"), "deep": StationCraft.town_word(station, "deep_hint") if StationCraft.is_town(station) else ScreenWords.w("valley.craft_stations.the_hammer_the_pot_or_the_still")}[md]})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:264")
	out.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd choices:265")
	return out


func facts(station: String) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:270")
	var sc := _sc()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:271")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:272")
	var surf := sess.surfaces
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:273")
	var f: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:274")
	f.append({"k": ScreenWords.w("valley.craft_stations.way_of_working"), "v": sc.mode_of(sess, slot).capitalize()})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:275")
	f.append({"k": ScreenWords.w("valley.craft_stations.your_hand"), "v": "%d / %d" % [sc.skill_of(slot, station), StationCraft.SKILL_MAX]})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:276")
	match station:
		"forge":
			f.append({"k": ScreenWords.w("valley.road_encounters.you_carry"), "v": ScreenWords.w("valley.craft_stations.iron_timber_luxury", {"surf": int(surf.goods_of(slot, &"iron")), "surf2": int(surf.goods_of(slot, &"timber")), "surf3": int(surf.goods_of(slot, &"luxury"))})})
		"kitchen":
			f.append({"k": ScreenWords.w("valley.road_encounters.you_carry"), "v": ScreenWords.w("valley.craft_stations.meat_fish_grain_luxury", {"surf": int(surf.goods_of(slot, &"meat_fish")), "surf2": int(surf.goods_of(slot, &"grain")), "surf3": int(surf.goods_of(slot, &"luxury"))})})
		"bench":
			f.append({"k": ScreenWords.w("valley.road_encounters.you_carry"), "v": ScreenWords.w("valley.craft_stations.herbs_mushrooms", {"flora_count": int(StationCraft.flora_count(sess, slot, "herbs")), "flora_count2": int(StationCraft.flora_count(sess, slot, "mushrooms"))})})
		_:
			var held: PackedStringArray = []
			var own: Dictionary = (StationCraft.town_row(station)["words"] as Dictionary)["carry"]
			for good: String in own:
				held.append("%d %s" % [surf.goods_of(slot, StringName(good)) if ValleySurfaces.BASE_PRICES.has(StringName(good)) else StationCraft.flora_count(sess, slot, good), String(own[good])])
			f.append({"k": ScreenWords.w("valley.road_encounters.you_carry"), "v": ", ".join(held)})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:289")
	var b := sc.buyer_state(sess, slot, station)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:290")
	var purse := sc.buyer_purse(sess, station)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:291")
	if sc.keeper_on_levy(sess, station):
		f.append({"k": StationCraft.town_word(station, "keeper_fact"), "v": StationCraft.town_word(station, "away")} if StationCraft.is_town(station)
			else {"k": ScreenWords.w("valley.craft_stations.the_smith"), "v": ScreenWords.w("valley.craft_stations.away_with_the_levy_the")})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:294")
	f.append({"k": ScreenWords.w("valley.craft_stations.buyers_purse_today"), "v": "%d of %s" % [purse - int(b["spent_cp"]), VoiceWords.money(purse)]})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:295")
	var tel := sc.telemetry(sess, slot)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:296")
	if not tel.is_empty():
		match station:
			"forge":
				f.append({"k": ScreenWords.w("valley.craft_stations.the_iron"), "v": ScreenWords.w("valley.craft_stations.c_works_c", {"temp_c": int(tel["temp_c"]), "lo_c": int(tel["lo_c"]), "hi_c": int(tel["hi_c"])})})
				f.append({"k": ScreenWords.w("valley.craft_stations.the_swing"), "v": ScreenWords.w("valley.craft_stations.strikes", {"gauge": _gauge_bar(float(tel["gauge"])), "strikes": int(tel["strikes"]), "target": int(tel["target"])})})
			"kitchen":
				f.append({"k": ScreenWords.w("valley.craft_stations.the_pot"), "v": ScreenWords.w("valley.craft_stations.c_done_stirred", {"pot_c": int(tel["pot_c"]), "done": int(round(float(tel["done"]) * 100.0)), "stirs": int(tel["stirs"])})})
			_ when StationCraft.is_town(station):
				var at := int(tel["temp_c"])
				var how := "low" if at < int(tel["lo_c"]) else ("high" if at > int(tel["hi_c"]) else "in")
				f.append({"k": StationCraft.town_word(station, "gauge"), "v": "%s  %s" % [_gauge_bar(float(at) / 100.0, float(int(tel["lo_c"]) + int(tel["hi_c"])) / 200.0), StationCraft.town_word(station, how)]})
				f.append({"k": ScreenWords.w("valley.craft_stations.done"), "v": StationCraft.town_word(station, "count").format({"good": int(tel["good_stirs"]), "need": int(((StationCraft.town_row(station)["loop"]) as Dictionary)["need"]), "bad": int(tel["stirs"]) - int(tel["good_stirs"])})})
			_:
				f.append({"k": ScreenWords.w("valley.craft_stations.the_still"), "v": ScreenWords.w("valley.craft_stations.c_works_c_good_stirs", {"temp_c": int(tel["temp_c"]), "lo_c": int(tel["lo_c"]), "hi_c": int(tel["hi_c"]), "good_stirs": int(tel["good_stirs"])})})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd facts:310")
	return f


static func _gauge_bar(g: float, best := 0.5) -> String:
	var zzt := Time.get_ticks_usec()
	var n := 9
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _gauge_bar:315")
	var i := clampi(int(round(g * float(n - 1))), 0, n - 1)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _gauge_bar:316")
	var mark := int(round(best * float(n - 1)))
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _gauge_bar:317")
	var s := ""
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _gauge_bar:318")
	for k in n:
		s += "|" if k == i else ("+" if k == mark else "-")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _gauge_bar:320")
	return s


func _present(notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var st := open_station
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _present:325")
	if st == "" or card == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _present:327")
	var spec: Dictionary = StationCraft.STATION_SPECS[st]
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _present:328")
	var town := StationCraft.is_town(st)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _present:329")
	card.present({
		"title": String(house.get("title", spec["title"])),
		"subtitle": StationCraft.town_word(st, "subtitle") if town else {"forge": ScreenWords.w("valley.craft_stations.smithing"), "kitchen": ScreenWords.w("valley.craft_stations.cooking"), "bench": ScreenWords.w("valley.craft_stations.alchemy")}[st],
		"body": String(house["body"]) if house.has("body") else StationCraft.town_word(st, "body").format({"keeper": _keeper_name(st)}) if town else {"forge": ScreenWords.w("valley.craft_stations.the_hearth_glows_under_its_hood"),
			"kitchen": ScreenWords.w("valley.craft_stations.a_scrubbed_table_under_the"),
			"bench": ScreenWords.w("valley.craft_stations.bunches_of_herbs_hang_over_a")}[st],
		"facts": facts(st),
		"notice": notice,
		"choices": choices(st),
		"show_hints": true,
		"realm_material": "forge_iron",
	})


## Sends one SIM command with the player's slot and returns the router's result.
func send(op: StringName, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd send:346")
	var r := sess.submit_sim_command(_slot(), op, args)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd send:347")
	var res: Dictionary = r.get("result", {}) if r.get("result") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd send:348")
	if res.is_empty():
		res = {"ok": bool(r.get("ok", false)), "error": String(r.get("error", ""))}
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd send:350")
	last_result = res
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd send:351")
	return res


## The time a piece takes, for its button (lane N, QA audit 2): the one number the work passes (StationCraft.WORK_MINUTES).
## A data station's piece has its own hours (`pk`: the picked recipe and process).
static func _time_words(station: String, pk: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyLand.span_words(StationCraft.minutes_of(station, String(pk["recipe"]), String(pk["process"])) if not pk.is_empty() else int(StationCraft.WORK_MINUTES.get(station, 60)))


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var st := open_station
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:362")
	if st == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:364")
	var sc := _sc()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:365")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:366")
	var pk := pick(st)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:367")
	var res: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:368")
	if id == "leave":
		close()
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:371")
	if id == "works_tool":  # lane DG
		last_result = ValleyWorks.of(host).buy_tool(_slot())
		last_line = String(last_result["line"])
		_present({"title": String(StationCraft.STATION_SPECS[st]["title"]), "text": last_line})
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:376")
	if id.begins_with("mode:"):
		res = send(&"station_mode", {"station": st, "mode": id.substr(5)})
		_present({"title": ScreenWords.w("valley.craft_stations.way_of_working"), "text": ScreenWords.w("valley.craft_stations.you_will", {"way": {"simple": ScreenWords.w("valley.craft_stations.keep_it_simple_2"), "standard": ScreenWords.w("valley.craft_stations.choose_the_recipe_and_materials_2"), "deep": ScreenWords.w("valley.craft_stations.work_it_by_hand_2")}[id.substr(5)]})})
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:380")
	if id.begins_with("cycle:"):
		var what := id.substr(6)
		var table: Array = {"recipe": StationCraft.RECIPES, "material": StationCraft.MATERIALS, "process": StationCraft.PROCESS_CHOICES}[what][st]
		var cur := 0
		for i in table.size():
			if String(table[i]["id"]) == String(pk[what]):
				cur = i
		pk[what] = String(table[(cur + 1) % table.size()]["id"])
		_present({})
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:390")
	if id.begins_with("order:"):
		_on_order(id)
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:393")
	if id.begins_with("mend:"):
		_on_mend(id)
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:396")
	if id.begins_with("eat:"):
		_on_eat(int(id.substr(4)))
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:399")
	match id:
		"wear":
			var it := _to_wear(st)
			if it != null and bool(PlayerGear.of(sess, _slot()).equip(it.item_id).get("ok", false)):
				last_line = StationCraft.town_word(st, "worn").format({"item": it.display_name.to_lower()})
				_present({"title": ScreenWords.w("valley.craft_stations.done"), "text": last_line})
			return
		"anvil:begin", "anvil:resume":
			res = {"ok": true}
			if id == "anvil:begin":
				res = send(&"station_craft", {"station": st, "recipe": pk["recipe"], "material": pk["material"], "process": pk["process"], "mode": "standard", "step": "begin"})
			if bool(res.get("ok", false)):
				close()
				_to_anvil()
				return
		"make":
			res = send(&"station_craft", {"station": st, "recipe": pk["recipe"], "material": pk["material"], "process": pk["process"],
				"mode": sc.mode_of(sess, _slot()), "timing": 0.75})
		"sell":
			res = send(&"station_sell", {"station": st})
		"buy":
			res = send(&"station_buy", {"station": st})
		"melt":
			res = send(&"station_sell", {"station": st, "melt": true})
		_:
			if id.begins_with("deep:"):
				res = send(&"station_craft", {"station": st, "recipe": pk["recipe"], "material": pk["material"], "process": pk["process"], "mode": "deep", "step": id.substr(5)})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_choice:426")
	_say_made(st, id, res)


# ------------------------------------------------------------------ ordering from the smith

func _order_word(k: String, a: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String((StationCraft.orders_doc()["words"] as Dictionary).get(k, k)).format(a)


static func _days(minutes: int) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.count(int(ceil(float(minutes) / 1440.0)), "day") if minutes >= 1440 else ValleyLand.span_words(maxi(1, minutes))


static func _piece_of(recipe_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(StationCraft.recipe_of("forge", recipe_id).get("label", "it"))


## On the forge's card: the pieces he has for you, and the way to order one.
func _order_rows(out: Array, sess: ValleySession, sc: StationCraft, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	for o: Dictionary in sc.orders_of(sess, slot):
		var wait := StationCraft.order_wait(sess, o)
		var due := int(o["due_cp"])
		out.append({"id": "order:take:%d" % int(o["commission_id"]), "text": _order_word("take", {"piece": _piece_of(String((o["spec"] as Dictionary)["recipe"])), "due": VoiceWords.money(due)}),
			"hint": _order_word("not_ready", {"days": _days(wait)}) if wait > 0 else _order_word("ready_hint") + ("" if sess.surfaces.coin_of(slot) >= due else _order_word("poor")),
			"enabled": wait == 0 and sess.surfaces.coin_of(slot) >= due})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_rows:451")
	var no := sc.order_refusal(sess, slot)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_rows:452")
	out.append({"id": "order:open", "text": _order_word("open"), "hint": _order_word(no if no != "" else "open_hint"), "enabled": no == ""})


func _order_pick() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pk := pick("forge")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_pick:457")
	if not pk.has("quality"):
		pk["quality"] = String((StationCraft.orders_doc()["qualities"] as Array)[0]["id"])
		pk["order"] = String((StationCraft.RECIPES["forge"] as Array)[0]["id"])
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_pick:460")
	return pk


func _order_choices(sess: ValleySession, sc: StationCraft, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var pk := _order_pick()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_choices:465")
	var out: Array = [
		{"id": "order:piece", "text": _order_word("piece", {"piece": _piece_of(String(pk["order"]))}), "hint": _order_word("piece_hint")},
		{"id": "order:quality", "text": _order_word("quality", {"quality": String(StationCraft.order_quality(String(pk["quality"]))["label"])}), "hint": _order_word("quality_hint")}]
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_choices:468")
	var q := sc.order_quote(sess, slot, String(pk["order"]), String(pk["quality"]))
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_choices:469")
	if not q.is_empty():
		var can := sess.surfaces.coin_of(slot) >= int(q["deposit_cp"])
		out.append({"id": "order:place", "text": _order_word("place", {"price": VoiceWords.money(int(q["price_cp"])), "deposit": str(int(q["deposit_cp"]))}),
			"hint": _order_word("place_hint", {"days": _days(int(q["days"]) * 1440)}) + ("" if can else _order_word("poor")), "enabled": can and sc.order_refusal(sess, slot) == ""})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_choices:473")
	out.append({"id": "order:back", "text": _order_word("back"), "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_choices:474")
	out.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _order_choices:475")
	return out


func _on_order(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var pk := _order_pick()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_order:480")
	var res: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_order:481")
	match id:
		"order:open", "order:back":
			ordering = id == "order:open"
			_present({})
			return
		"order:piece", "order:quality":
			var table: Array = StationCraft.RECIPES["forge"] if id == "order:piece" else StationCraft.orders_doc()["qualities"]
			var key := "order" if id == "order:piece" else "quality"
			var ids := table.map(func(row: Dictionary) -> String: return String(row["id"]))
			pk[key] = ids[(ids.find(String(pk[key])) + 1) % ids.size()]
			_present({})
			return
		"order:place":
			res = send(&"station_order", {"station": "forge", "recipe": pk["order"], "quality": pk["quality"], "smith": String(house.get("keeper", ""))})
			ordering = not bool(res.get("ok", false))
			last_line = _order_word("ordered", {"deposit": VoiceWords.money(int(res.get("deposit_cp", 0))), "due": VoiceWords.money(int(res.get("due_cp", 0))),
				"piece": _first_up(_piece_of(String(pk["order"]))), "days": _days(int(res.get("days", 0)) * 1440)})
		_:
			res = send(&"station_collect", {"station": "forge", "order_id": int(id.get_slice(":", 2))})
			last_line = _order_word("taken", {"piece": String(res.get("display_name", "")), "band": String(res.get("band", "")), "due": VoiceWords.money(int(res.get("paid_cp", 0)))})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_order:501")
	if not bool(res.get("ok", false)):
		last_line = _order_word(String(res["error"])) if String(res["error"]) in ["away", "full"] else outcome_line("forge", id, res)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_order:503")
	_present({"title": ScreenWords.w("valley.craft_stations.done") if bool(res.get("ok", false)) else ScreenWords.w("valley.craft_stations.not_yet"), "text": last_line})


# ------------------------------------------------------------------ mending worn gear at the forge (MendRules)

func _mend_row(out: Array, sess: ValleySession, sc: StationCraft, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var worn := sc.mendable(sess, slot)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _mend_row:510")
	out.append({"id": "mend:open", "text": MendRules.word("open"), "enabled": not worn.is_empty(),
		"hint": MendRules.word("none") if worn.is_empty() else MendRules.word("open_hint", {"piece": worn[0].display_name, "state": MendRules.state_word(worn[0])})})


func _mend_choices(sess: ValleySession, sc: StationCraft, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _mend_choices:516")
	var it: ItemModel = sess.m9_world.item_ledger.get_item(slot, mending)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _mend_choices:517")
	if it != null:
		var q := sc.mend_quote(sess, slot, it)
		out.append({"id": "mend:next", "text": MendRules.word("piece", {"piece": it.display_name, "state": MendRules.state_word(it)}), "hint": MendRules.word("piece_hint")})
		if MendRules.wants_mending(it):
			var bars := int(q["bars"])
			var short := bars > sess.surfaces.goods_of(slot, &"iron")
			out.append({"id": "mend:self", "text": MendRules.word("self", {"time": ValleyLand.span_words(int(MendRules.doc()["minutes"]))}), "enabled": bool(q["can_self"]) and not short,
				"hint": MendRules.word("self_broken") if bool(q["broken"]) else MendRules.word("self_done") if not bool(q["can_self"]) else MendRules.word("self_short") if short
					else MendRules.word("self_hint", {"slips": ScreenWords.w("valley.craft_stations.slips_of_iron", {"slips": VoiceWords.count(int(q["slips"]), "slip")}), "pct": roundi(float(q["reach"]) * 100.0),
						"bar": MendRules.word("bar", {"n": sess.surfaces.goods_of(slot, &"iron")}) if bars > 0 else ""})})
			var can := sess.surfaces.coin_of(slot) >= int(q["smith_cp"])
			var away := sc.keeper_on_levy(sess, "forge")
			out.append({"id": "mend:smith", "text": MendRules.word("smith_broken" if bool(q["broken"]) else "smith", {"price": VoiceWords.money(int(q["smith_cp"]))}),
				"hint": MendRules.word("away" if away else "smith_hint" if can else "poor"), "enabled": can and not away})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _mend_choices:531")
	out.append({"id": "mend:back", "text": MendRules.word("back"), "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _mend_choices:532")
	out.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _mend_choices:533")
	return out


func _on_mend(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_mend:538")
	var worn := _sc().mendable(sess, _slot())
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_mend:539")
	match id:
		"mend:open", "mend:next":
			var ids := worn.map(func(i: ItemModel) -> int: return i.item_id)
			mending = int(ids[(ids.find(mending) + 1) % ids.size()]) if not ids.is_empty() else 0
			_present({})
			return
		"mend:back":
			mending = 0
			_present({})
			return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_mend:549")
	var res := send(&"station_mend", {"station": "forge", "item_id": mending, "by": id.get_slice(":", 1), "smith": String(house.get("keeper", ""))})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_mend:550")
	if bool(res.get("ok", false)):
		var land := ValleyLand.of(host)
		if land != null:
			land.pass_time(int(res["minutes"]))
		last_line = MendRules.word("did_" + String(res["by"]), {"piece": String(res["display_name"]), "from": roundi(float(res["from"]) * 100.0), "to": roundi(float(res["to"]) * 100.0),
			"price": VoiceWords.money(int(res["paid_cp"])), "time": ValleyLand.span_words(int(res["minutes"]))})
	else:
		last_line = MendRules.word("away") if String(res.get("error", "")) == "away" else outcome_line("forge", id, res)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_mend:558")
	_present({"title": ScreenWords.w("valley.craft_stations.done") if bool(res.get("ok", false)) else ScreenWords.w("valley.craft_stations.not_yet"), "text": last_line})


# ------------------------------------------------------------------ eating what he has cooked (TableRules)

## The freshest dish of his own making, to eat where he stands.
func _eat_row(out: Array, sess: ValleySession, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var led := sess.m9_world.item_ledger
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _eat_row:566")
	if not led.is_slot_active(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _eat_row:568")
	var best: ItemModel = null
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _eat_row:569")
	for it: ItemModel in led.list_items(slot):
		if TableRules.is_dish(it) and (best == null or int(it.craft_profile.get(TableRules.COOKED_KEY, 0)) > int(best.craft_profile.get(TableRules.COOKED_KEY, 0))):
			best = it
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _eat_row:572")
	if best != null:
		out.append({"id": "eat:%d" % best.item_id, "text": TableRules.word("eat", {"dish": best.display_name}), "hint": " ".join(PackedStringArray(TableRules.card_lines(led, best)))})


func _on_eat(iid: int) -> void:
	var zzt := Time.get_ticks_usec()
	var g: Variant = host.get(&"valley_gear")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_eat:578")
	var r: Dictionary = (g as ValleyGear).use(iid) if g is ValleyGear else {"ok": false, "error": ""}
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_eat:579")
	last_line = String(r.get("meal_line", "")) if bool(r.get("ok", false)) else String(r.get("error", ""))
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _on_eat:580")
	_present({"title": ScreenWords.w("valley.craft_stations.eaten") if bool(r.get("ok", false)) else ScreenWords.w("valley.craft_stations.not_yet"), "text": last_line})


static func _first_up(s: String) -> String:
	var zzt := Time.get_ticks_usec()
	return s.left(1).to_upper() + s.substr(1)


## He goes to the anvil with the open work; the card comes back with the piece when it is quenched.
func _to_anvil() -> void:
	var zzt := Time.get_ticks_usec()
	var a := ValleyAnvil.start(host)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _to_anvil:590")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _to_anvil:592")
	a.finished.connect(func(res: Dictionary) -> void:
		last_result = res
		if open("forge"):
			_say_made("forge", "anvil:finish", res))
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _to_anvil:596")
	a.left.connect(func() -> void:
		var hud: Variant = host.get(&"hud")
		if hud is ValleyHUD:
			(hud as ValleyHUD).show_toast(String((ValleyAnvil.doc()["words"] as Dictionary)["left"])))


## Puts what came of a choice on the card; a piece made takes its hours.
func _say_made(st: String, id: String, res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	last_line = outcome_line(st, id, res)
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _say_made:605")
	if bool(res.get("ok", false)) and res.has("fair_cp"):
		# Audit 1 round 2: a piece takes its hours; the walked clock runs them on (the land's own way of passing time).
		var mins := int(res.get("minutes", StationCraft.WORK_MINUTES.get(st, 60)))
		var land := ValleyLand.of(host) if host != null and is_instance_valid(host) else null
		if land != null:
			land.pass_time(mins)
			last_line += ScreenWords.w("valley.craft_stations.it_took", {"mins": (ScreenWords.w("valley.craft_stations.an_hour") if mins == 60 else ScreenWords.w("valley.craft_stations.hours", {"snappedf": str(snappedf(mins / 60.0, 0.5)).trim_suffix(".0")}))})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _say_made:612")
	if st == "kitchen" and bool(res.get("ok", false)) and res.has("fair_cp"):       # cloud W: what the dish will do, and how it keeps
		var led := _session().m9_world.item_ledger
		last_line += " " + " ".join(PackedStringArray(TableRules.card_lines(led, led.get_item(_slot(), int(res["item_id"])))))
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd _say_made:615")
	_present({"title": ScreenWords.w("valley.craft_stations.done") if bool(res.get("ok", false)) else ScreenWords.w("valley.craft_stations.not_yet"), "text": last_line})


static func outcome_line(station: String, id: String, res: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not bool(res.get("ok", false)):
		match String(res.get("error", "")):
			"short":
				var own: Dictionary = (StationCraft.town_row(station).get("words", {}) as Dictionary).get("carry", {})
				var short_of := (res.get("short", {}) as Dictionary).keys().map(func(k: Variant) -> String: return String(own.get(k, k)))
				return ScreenWords.w("valley.craft_stations.you_are_short_of") + ", ".join(PackedStringArray(short_of)).replace("_", " ") + "."
			"day cap":
				return ScreenWords.w("valley.craft_stations.that_is_all_they_will_take_from")
			"buyer purse":
				return ScreenWords.w("valley.craft_stations.they_have_spent_all_they_mean")
			"spoilt":
				return TableRules.word("spoilt_sale")
			"nothing to sell":
				return ScreenWords.w("valley.craft_stations.you_have_nothing_of_this_trade")
			"short of coin":
				return ScreenWords.w("valley.craft_stations.you_cannot_pay_for_it")
			"alembic_underheated":
				return ScreenWords.w("valley.craft_stations.the_still_is_too_cold_to_draw")
			"already working":
				return ScreenWords.w("valley.craft_stations.your_other_work_still_waits")
			"no_strikes_performed":
				return ScreenWords.w("valley.craft_stations.you_have_not_struck_the_iron")
			"nothing worked":
				return StationCraft.town_word(station, "empty")
		return ScreenWords.w("valley.craft_stations.that_did_not_work", {"error": String(res.get("error", "?"))})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd outcome_line:644")
	if res.has("price_cp") and id == "sell":
		return ScreenWords.w("valley.craft_stations.sold_for", {"price_cp": VoiceWords.money(int(res["price_cp"]))})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd outcome_line:646")
	if id == "buy":
		return ScreenWords.w("valley.craft_stations.you_buy_for", {"lot": String(res.get("lot", "it")), "price_cp": VoiceWords.money(int(res["price_cp"]))})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd outcome_line:648")
	if res.has("fair_cp"):
		return ScreenWords.w("valley.craft_stations.you_made_worth_about_the", {"display_name": String(res.get("display_name", "it")), "quality01": StationCraft._band_word(float(res.get("quality01", 0.0))), "fair_cp": VoiceWords.money(int(res["fair_cp"])), "cost_cp": int(res.get("cost_cp", 0))}) + (hammer_line(res) if id == "anvil:finish" else "")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd outcome_line:650")
	if res.has("strike"):
		var s: Dictionary = res["strike"]
		return ScreenWords.w("valley.craft_stations.strike_the_iron", {"grade": String(s.get("grade", "")), "heat_zone": ScreenWords.w("valley.craft_stations.in_its_heat") if bool(s.get("in_heat_window", false)) else String(s.get("heat_zone", ""))})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd outcome_line:653")
	if StationCraft.is_town(station) and id == "deep:begin":
		return StationCraft.town_word(station, "started")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd outcome_line:655")
	if StationCraft.is_town(station) and id == "deep:act":
		return StationCraft.town_word(station, "acted_well" if bool(res.get("fits", false)) else "acted_badly")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd outcome_line:657")
	if id == "deep:begin":
		return ScreenWords.w("valley.craft_stations.the_work_is_on_the_fire")
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd outcome_line:659")
	return "Done."


## What his hammer had to do with it: " 4 of 5 blows rang true."
static func hammer_line(res: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = (res.get("hammer", {}) as Dictionary).get("grades", {})
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd hammer_line:665")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd hammer_line:666")
	for k: String in g:
		n += int(g[k])
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd hammer_line:668")
	var good := int(g.get("perfect", 0)) + int(g.get("good", 0))
	zzt = LoadTrace.zz(zzt, "valley_craft_stations.gd hammer_line:669")
	return ScreenWords.w("valley.craft_stations.none_of_the_blows_rang_true", {"blows": n}) if good == 0 else ScreenWords.w("valley.craft_stations.of_the_blows_rang_true", {"good": good, "blows": n})
