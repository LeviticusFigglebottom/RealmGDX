class_name ValleyCraftStations
extends Node
## Cloud W craft: the crafting card at the walked town's three stations (docs/cloud/w/reach/craft.md).
##   forge    the smithy's forge yard (ValleyWorld.smithy_pos: the hearth's west side, where the smith works it)
##   kitchen  the Flagon's yard kitchen (ValleyGroundedProps "flagon_kitchen")
##   bench    the wise-woman's bench by the north-west cottage (ValleyGroundedProps "wise_bench")
## The interact key reaches each through ValleyEconomyBinding.REHOSTS (kind "craft"), so the prompt and the key ask
## the same InteractPick as everything else. The card speaks StationCraft only through SIM commands sent with the
## player's slot (ValleySession.submit_sim_command -> CommandBus -> ValleySimCommandRouter -> StationCraft):
##   simple    one choice: make the station's plain piece ("Forge a knife: 1 iron, 1 timber")
##   standard  pick the recipe, the material and the process (quench / fire / flame), then make it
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
var picks: Dictionary = {}          # slot -> {station: {recipe, material, process}}
var last_result: Dictionary = {}
var last_line := ""


static func of(p_host: Node) -> ValleyCraftStations:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyCraftStations:
		return n as ValleyCraftStations
	var c := ValleyCraftStations.new()
	c.name = NODE_NAME
	c.host = p_host
	p_host.add_child(c)
	return c


## Where a station is used from (on the ground), or null.
static func anchor_of(p_host: Node, station: String) -> Variant:
	if p_host == null:
		return null
	var w: Variant = p_host.get(&"world")
	if not (w is ValleyWorld):
		return null
	var world := w as ValleyWorld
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
	return null


func _session() -> ValleySession:
	var s: Variant = host.get(&"session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _slot() -> int:
	return int(host.get(&"local_slot")) if host != null else 0


func _sc() -> StationCraft:
	return StationCraft.of(_session())


func is_open() -> bool:
	return card != null and is_instance_valid(card) and card.is_open()


func pick(station: String) -> Dictionary:
	var by: Dictionary = picks.get(_slot(), {})
	if not by.has(station):
		by[station] = {"recipe": String((StationCraft.RECIPES[station] as Array)[0]["id"]),
			"material": String((StationCraft.MATERIALS[station] as Array)[0]["id"]),
			"process": String((StationCraft.PROCESS_CHOICES[station] as Array)[0]["id"])}
		picks[_slot()] = by
	return by[station]


## Opens the station's card for the local slot. True when shown.
func open(station: String) -> bool:
	if not StationCraft.STATION_SPECS.has(station) or _session() == null:
		return false
	open_station = station
	if card == null or not is_instance_valid(card):
		card = InteractionCardPresenter.new()
		card.name = "CraftCard"
		add_child(card)
		card.choice_selected.connect(_on_choice)
		card.dismissed.connect(_on_dismissed)
	card.bind(host.get(&"hud_orchestrator"), _slot())
	_present({})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	return card.is_open()


func close() -> void:
	if card != null and is_instance_valid(card):
		card.dismiss()
	open_station = ""


func _on_dismissed() -> void:
	open_station = ""
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## The words for a recipe's needs: "1 iron, 1 timber".
static func needs_text(need: Dictionary) -> String:
	var parts: PackedStringArray = []
	for g: String in (need.get("goods", {}) as Dictionary):
		parts.append("%d %s" % [int(need["goods"][g]), ValleySurfaces.display_name(StringName(g)).to_lower()])
	for f: String in (need.get("flora", {}) as Dictionary):
		parts.append("%d %s" % [int(need["flora"][f]), f.replace("_", " ")])
	return ", ".join(parts)


func _verb(station: String) -> String:
	return {"forge": ScreenWords.w("valley.craft_stations.forge"), "kitchen": ScreenWords.w("valley.craft_stations.cook"), "bench": ScreenWords.w("valley.craft_stations.brew")}[station]


## The card's choices for the slot's mode and the open loop (ids are what _on_choice understands).
func choices(station: String) -> Array:
	var sess := _session()
	var sc := _sc()
	var slot := _slot()
	var mode := sc.mode_of(sess, slot)
	var pk := pick(station)
	var out: Array = []
	var deep := sc.deep_state(slot)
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
			_:
				out.append({"id": "deep:warm", "text": ScreenWords.w("valley.craft_stations.feed_the_flame"), "hint": ScreenWords.w("valley.craft_stations.raise_the_stills_heat")})
				out.append({"id": "deep:cool", "text": ScreenWords.w("valley.craft_stations.damp_the_flame"), "hint": ScreenWords.w("valley.craft_stations.lower_the_stills_heat")})
				out.append({"id": "deep:stir", "text": ScreenWords.w("valley.craft_stations.stir_the_steep"), "hint": ScreenWords.w("valley.craft_stations.stirs_count_only_in_the_working")})
				out.append({"id": "deep:finish", "text": ScreenWords.w("valley.craft_stations.decant_it"), "hint": ScreenWords.w("valley.craft_stations.pour_off_what_you_have_made")})
		out.append({"id": "leave", "text": ScreenWords.w("valley.craft_stations.step_back_the_work_waits"), "hint": ""})
		return out
	var r := StationCraft.recipe_of(station, String(pk["recipe"]))
	var m := StationCraft.material_of(station, String(pk["material"]))
	if mode == "simple":
		var r0: Dictionary = (StationCraft.RECIPES[station] as Array)[0]
		var m0: Dictionary = (StationCraft.MATERIALS[station] as Array)[0]
		var need0 := StationCraft.forge_need(sess, slot, station, StationCraft.needs(station, String(r0["id"]), String(m0["id"])))  # cloud SK
		var short0 := sc.shortfall(sess, slot, need0)
		out.append({"id": "make", "text": "%s %s (%s)" % [_verb(station), String(r0["label"]), _time_words(station)], "hint": ScreenWords.w("valley.craft_stations.takes") + needs_text(need0)
			+ ("" if short0.is_empty() else ScreenWords.w("valley.craft_stations.you_are_short")), "enabled": short0.is_empty()})
	else:
		var p := StationCraft.process_of(station, String(pk["process"]))
		out.append({"id": "cycle:recipe", "text": ScreenWords.w("valley.craft_stations.make", {"label": String(r["label"])}), "hint": ScreenWords.w("valley.craft_stations.change_what_you_make")})
		out.append({"id": "cycle:material", "text": ScreenWords.w("valley.craft_stations.from", {"label": String(m["label"])}), "hint": ScreenWords.w("valley.craft_stations.what_it_is_made_of_changes_its")})
		if mode == "standard":
			out.append({"id": "cycle:process", "text": ScreenWords.w("valley.craft_stations.work", {"label": String(p["label"])}), "hint": ScreenWords.w("valley.craft_stations.how_you_work_it")})
		var need := StationCraft.forge_need(sess, slot, station, StationCraft.needs(station, String(pk["recipe"]), String(pk["material"])))  # cloud SK
		var short := sc.shortfall(sess, slot, need)
		out.append({"id": "make" if mode == "standard" else "deep:begin", "text": ("%s it (%s)" % [_verb(station), _time_words(station)]) if mode == "standard" else ScreenWords.w("valley.craft_stations.start_the_work_by_hand", {"time_words": _time_words(station)}),
			"hint": ScreenWords.w("valley.craft_stations.takes") + needs_text(need) + ("" if short.is_empty() else ScreenWords.w("valley.craft_stations.you_are_short")), "enabled": short.is_empty()})
	var left := sc.supply_left_today(sess, slot, station)
	# Audit 1 round 2: once the buyer takes no more of your work today, the keeper sells you no more stock today.
	var full := sc.buyer_full(sess, slot, station)
	out.append({"id": "buy", "text": ScreenWords.w("valley.craft_stations.buy", {"label": String((StationCraft.SUPPLY[station] as Dictionary)["label"]), "money": VoiceWords.money(sc.supply_price(sess, station))}),
		"hint": (ScreenWords.w("valley.craft_stations.takes_no_more_of_your_work", {"buyer": String(StationCraft.STATION_SPECS[station]["buyer"]).capitalize()})) if full
			else ScreenWords.w("valley.craft_stations.from_s_own_store_more_today", {"buyer": String(StationCraft.STATION_SPECS[station]["buyer"]), "left": int(left)}),
		"enabled": left > 0 and not full})
	var best := sc.best_piece(sess, slot, station)
	if best != null:
		var q := sc.quote(sess, slot, station, best)
		out.append({"id": "sell", "text": ScreenWords.w("valley.craft_stations.sell_your", {"buyer": String(StationCraft.STATION_SPECS[station]["buyer"]), "display_name": best.display_name, "price": VoiceWords.money(int(q["price"]))}),
			"hint": ScreenWords.w("valley.craft_stations.fair_worth_the_buyer_pays_x", {"fair": int(q["fair"]), "glut_factor": "%.2f" % [float(q["glut_factor"])], "sold_today": int(q["sold_today"]), "sales_cap": int(q.get("sales_cap", StationCraft.SALES_PER_DAY))}),
			"enabled": int(q["sold_today"]) < int(q.get("sales_cap", StationCraft.SALES_PER_DAY)) and int(q["price"]) <= int(q["purse_left"])})
	var scrap := sc.scrap_piece(sess, slot) if station == "forge" else null      # cloud SK act: smithing.act_melt
	if scrap != null:
		var coal := sc.shortfall(sess, slot, {"goods": {"timber": 1}, "flora": {}})
		out.append({"id": "melt", "text": SkActs.words(sess, "act.smithing.melt", {"piece": scrap.display_name}), "hint": SkActs.words(sess, "act.smithing.melt.hint"),
			"enabled": coal.is_empty()})
	for md: String in StationCraft.MODES:
		if md != mode:
			out.append({"id": "mode:" + md, "text": {"simple": ScreenWords.w("valley.craft_stations.keep_it_simple"), "standard": ScreenWords.w("valley.craft_stations.choose_the_recipe_and_materials"), "deep": ScreenWords.w("valley.craft_stations.work_it_by_hand")}[md],
				"hint": {"simple": ScreenWords.w("valley.craft_stations.one_choice"), "standard": ScreenWords.w("valley.craft_stations.recipe_material_and_process"), "deep": ScreenWords.w("valley.craft_stations.the_hammer_the_pot_or_the_still")}[md]})
	out.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": ""})
	return out


func facts(station: String) -> Array[Dictionary]:
	var sess := _session()
	var sc := _sc()
	var slot := _slot()
	var surf := sess.surfaces
	var f: Array[Dictionary] = []
	f.append({"k": ScreenWords.w("valley.craft_stations.way_of_working"), "v": sc.mode_of(sess, slot).capitalize()})
	f.append({"k": ScreenWords.w("valley.craft_stations.your_hand"), "v": "%d / %d" % [sc.skill_of(slot, station), StationCraft.SKILL_MAX]})
	match station:
		"forge":
			f.append({"k": ScreenWords.w("valley.road_encounters.you_carry"), "v": ScreenWords.w("valley.craft_stations.iron_timber_luxury", {"surf": int(surf.goods_of(slot, &"iron")), "surf2": int(surf.goods_of(slot, &"timber")), "surf3": int(surf.goods_of(slot, &"luxury"))})})
		"kitchen":
			f.append({"k": ScreenWords.w("valley.road_encounters.you_carry"), "v": ScreenWords.w("valley.craft_stations.meat_fish_grain_luxury", {"surf": int(surf.goods_of(slot, &"meat_fish")), "surf2": int(surf.goods_of(slot, &"grain")), "surf3": int(surf.goods_of(slot, &"luxury"))})})
		"bench":
			f.append({"k": ScreenWords.w("valley.road_encounters.you_carry"), "v": ScreenWords.w("valley.craft_stations.herbs_mushrooms", {"flora_count": int(StationCraft.flora_count(sess, slot, "herbs")), "flora_count2": int(StationCraft.flora_count(sess, slot, "mushrooms"))})})
	var b := sc.buyer_state(sess, slot, station)
	var purse := sc.buyer_purse(sess, station)
	if sc.keeper_on_levy(sess, station):
		f.append({"k": ScreenWords.w("valley.craft_stations.the_smith"), "v": ScreenWords.w("valley.craft_stations.away_with_the_levy_the")})
	f.append({"k": ScreenWords.w("valley.craft_stations.buyers_purse_today"), "v": "%d of %s" % [purse - int(b["spent_cp"]), VoiceWords.money(purse)]})
	var tel := sc.telemetry(sess, slot)
	if not tel.is_empty():
		match station:
			"forge":
				f.append({"k": ScreenWords.w("valley.craft_stations.the_iron"), "v": ScreenWords.w("valley.craft_stations.c_works_c", {"temp_c": int(tel["temp_c"]), "lo_c": int(tel["lo_c"]), "hi_c": int(tel["hi_c"])})})
				f.append({"k": ScreenWords.w("valley.craft_stations.the_swing"), "v": ScreenWords.w("valley.craft_stations.strikes", {"gauge": _gauge_bar(float(tel["gauge"])), "strikes": int(tel["strikes"]), "target": int(tel["target"])})})
			"kitchen":
				f.append({"k": ScreenWords.w("valley.craft_stations.the_pot"), "v": ScreenWords.w("valley.craft_stations.c_done_stirred", {"pot_c": int(tel["pot_c"]), "done": int(round(float(tel["done"]) * 100.0)), "stirs": int(tel["stirs"])})})
			_:
				f.append({"k": ScreenWords.w("valley.craft_stations.the_still"), "v": ScreenWords.w("valley.craft_stations.c_works_c_good_stirs", {"temp_c": int(tel["temp_c"]), "lo_c": int(tel["lo_c"]), "hi_c": int(tel["hi_c"]), "good_stirs": int(tel["good_stirs"])})})
	return f


static func _gauge_bar(g: float) -> String:
	var n := 9
	var i := clampi(int(round(g * float(n - 1))), 0, n - 1)
	var s := ""
	for k in n:
		s += "|" if k == i else ("+" if k == n / 2 else "-")
	return s


func _present(notice: Dictionary) -> void:
	var st := open_station
	if st == "" or card == null:
		return
	var spec: Dictionary = StationCraft.STATION_SPECS[st]
	card.present({
		"title": String(spec["title"]),
		"subtitle": ScreenWords.w("valley.craft_stations.forging_cooking_and_brewing") if st == "" else {"forge": ScreenWords.w("valley.craft_stations.smithing"), "kitchen": ScreenWords.w("valley.craft_stations.cooking"), "bench": ScreenWords.w("valley.craft_stations.alchemy")}[st],
		"body": {"forge": ScreenWords.w("valley.craft_stations.the_hearth_glows_under_its_hood"),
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
	var sess := _session()
	var r := sess.submit_sim_command(_slot(), op, args)
	var res: Dictionary = r.get("result", {}) if r.get("result") is Dictionary else {}
	if res.is_empty():
		res = {"ok": bool(r.get("ok", false)), "error": String(r.get("error", ""))}
	last_result = res
	return res


## The time a piece takes, for its button (lane N, QA audit 2): the one number the work passes (StationCraft.WORK_MINUTES).
static func _time_words(station: String) -> String:
	return ValleyLand.span_words(int(StationCraft.WORK_MINUTES.get(station, 60)))


func _on_choice(id: String) -> void:
	var st := open_station
	if st == "":
		return
	var sc := _sc()
	var sess := _session()
	var pk := pick(st)
	var res: Dictionary = {}
	if id == "leave":
		close()
		return
	if id.begins_with("mode:"):
		res = send(&"station_mode", {"station": st, "mode": id.substr(5)})
		_present({"title": ScreenWords.w("valley.craft_stations.way_of_working"), "text": ScreenWords.w("valley.craft_stations.you_will", {"way": {"simple": ScreenWords.w("valley.craft_stations.keep_it_simple_2"), "standard": ScreenWords.w("valley.craft_stations.choose_the_recipe_and_materials_2"), "deep": ScreenWords.w("valley.craft_stations.work_it_by_hand_2")}[id.substr(5)]})})
		return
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
	match id:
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
				res = send(&"station_craft", {"station": st, "recipe": pk["recipe"], "material": pk["material"], "mode": "deep", "step": id.substr(5)})
	last_line = outcome_line(st, id, res) if not res.has("melted") else SkActs.words(sess, "act.smithing.melt.done", {"piece": String(res["melted"])})
	if bool(res.get("ok", false)) and res.has("fair_cp"):
		# Audit 1 round 2: a piece takes its hours; the walked clock runs them on (the land's own way of passing time).
		var mins := int(StationCraft.WORK_MINUTES.get(st, 60))
		var land := ValleyLand.of(host) if host != null and is_instance_valid(host) else null
		if land != null:
			land.pass_time(mins)
			last_line += ScreenWords.w("valley.craft_stations.it_took", {"mins": (ScreenWords.w("valley.craft_stations.an_hour") if mins == 60 else ScreenWords.w("valley.craft_stations.hours", {"snappedf": str(snappedf(mins / 60.0, 0.5)).trim_suffix(".0")}))})
	_present({"title": ScreenWords.w("valley.craft_stations.done") if bool(res.get("ok", false)) else ScreenWords.w("valley.craft_stations.not_yet"), "text": last_line})


static func outcome_line(station: String, id: String, res: Dictionary) -> String:
	if not bool(res.get("ok", false)):
		match String(res.get("error", "")):
			"short":
				return ScreenWords.w("valley.craft_stations.you_are_short_of") + ", ".join(PackedStringArray((res.get("short", {}) as Dictionary).keys())).replace("_", " ") + "."
			"day cap":
				return ScreenWords.w("valley.craft_stations.that_is_all_they_will_take_from")
			"buyer purse":
				return ScreenWords.w("valley.craft_stations.they_have_spent_all_they_mean")
			"nothing to sell":
				return ScreenWords.w("valley.craft_stations.you_have_nothing_of_this_trade")
			"short of coin":
				return ScreenWords.w("valley.craft_stations.you_cannot_pay_for_it")
			"alembic_underheated":
				return ScreenWords.w("valley.craft_stations.the_still_is_too_cold_to_draw")
			"no_strikes_performed":
				return ScreenWords.w("valley.craft_stations.you_have_not_struck_the_iron")
		return ScreenWords.w("valley.craft_stations.that_did_not_work", {"error": String(res.get("error", "?"))})
	if res.has("price_cp") and id == "sell":
		return ScreenWords.w("valley.craft_stations.sold_for", {"price_cp": VoiceWords.money(int(res["price_cp"]))})
	if id == "buy":
		return ScreenWords.w("valley.craft_stations.you_buy_for", {"lot": String(res.get("lot", "it")), "price_cp": VoiceWords.money(int(res["price_cp"]))})
	if res.has("fair_cp"):
		return ScreenWords.w("valley.craft_stations.you_made_worth_about_the", {"display_name": String(res.get("display_name", "it")), "quality01": StationCraft._band_word(float(res.get("quality01", 0.0))), "fair_cp": VoiceWords.money(int(res["fair_cp"])), "cost_cp": int(res.get("cost_cp", 0))})
	if res.has("strike"):
		var s: Dictionary = res["strike"]
		return ScreenWords.w("valley.craft_stations.strike_the_iron", {"grade": String(s.get("grade", "")), "heat_zone": ScreenWords.w("valley.craft_stations.in_its_heat") if bool(s.get("in_heat_window", false)) else String(s.get("heat_zone", ""))})
	if id == "deep:begin":
		return ScreenWords.w("valley.craft_stations.the_work_is_on_the_fire")
	return "Done."
