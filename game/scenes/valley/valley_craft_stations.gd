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
		"loom":
			return ValleyGroundedProps.use_point_of(p_host, "weavers_loom")
		"wheel":
			return ValleyGroundedProps.use_point_of(p_host, "potters_yard")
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


## Opens the station's card for the local slot, at the valley's own station or `in_house` of another town. True when shown.
func open(station: String, in_house: Dictionary = {}) -> bool:
	if not StationCraft.STATION_SPECS.has(station) or _session() == null:
		return false
	open_station = station
	house = in_house
	ordering = false
	mending = 0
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


## The words for a recipe's needs: "1 iron, 1 timber"; a data station has its own words for its stuff.
static func needs_text(need: Dictionary, station := "") -> String:
	var parts: PackedStringArray = []
	var own: Dictionary = (StationCraft.town_row(station).get("words", {}) as Dictionary).get("carry", {})
	for g: String in (need.get("goods", {}) as Dictionary):
		parts.append("%d %s" % [int(need["goods"][g]), String(own.get(g, ValleySurfaces.display_name(StringName(g)).to_lower()))])
	for f: String in (need.get("flora", {}) as Dictionary):
		parts.append("%d %s" % [int(need["flora"][f]), String(own.get(f, f.replace("_", " ")))])
	return ", ".join(parts)


func _verb(station: String) -> String:
	return {"forge": "Forge", "kitchen": "Cook", "bench": "Brew"}.get(station, StationCraft.town_word(station, "verb"))


## The name of the townsperson whose trade the station is, or `nobody` when there is none about.
func _keeper_name(station: String) -> String:
	var key := String(StationCraft.town_row(station).get("keeper", ""))
	var dl: Variant = _session().get(&"deeds")
	if key != "" and dl is Object and (dl as Object).has_method(&"ensure"):
		var store: PersonStore = (dl as Object).call(&"ensure")
		var id := store.person_by_key(StringName(key)) if store != null else 0
		if id != 0:
			return store.display_name(id)
	return StationCraft.town_word(station, "nobody")


## Something off this station that he carries and could wear and does not: the dearest.
func _to_wear(station: String) -> ItemModel:
	if StationCraft.town_word(station, "wear") == "":
		return null
	var it := _sc().best_piece(_session(), _slot(), station)
	return it if it != null and not GearCatalog.slots_for(it).is_empty() else null


## The card's choices for the slot's mode and the open loop (ids are what _on_choice understands).
func choices(station: String) -> Array:
	var sess := _session()
	var sc := _sc()
	var slot := _slot()
	var mode := sc.mode_of(sess, slot)
	var pk := pick(station)
	var out: Array = []
	if ordering and station == "forge":
		return _order_choices(sess, sc, slot)
	if mending != 0 and station == "forge":
		return _mend_choices(sess, sc, slot)
	var deep := sc.deep_state(slot)
	if mode == "deep" and not deep.is_empty() and String(deep.get("station", "")) == station:
		match station:
			"forge":
				out.append({"id": "deep:heat", "text": "Work the bellows", "hint": "Bring the billet up into its working heat"})
				out.append({"id": "deep:strike", "text": "Strike", "hint": "Hit when the swing is at its centre and the iron is in its heat"})
				out.append({"id": "deep:rest", "text": "Let it sit on the anvil", "hint": "The hammer's swing moves on; the iron cools"})
				out.append({"id": "deep:finish", "text": "Quench it", "hint": "Finish the piece: what you struck is what you get"})
			"kitchen":
				out.append({"id": "deep:heat", "text": "Let it cook a while", "hint": "A minute over the fire"})
				out.append({"id": "deep:stir", "text": "Stir the pot", "hint": "Keep it from catching"})
				out.append({"id": "deep:finish", "text": "Take it off the fire", "hint": "Too soon is raw; too late is burnt"})
			_ when StationCraft.is_town(station):
				for step: String in ["act", "up", "down", "finish"]:
					out.append({"id": "deep:" + step, "text": StationCraft.town_word(station, step), "hint": StationCraft.town_word(station, step + "_hint")})
			_:
				out.append({"id": "deep:warm", "text": "Feed the flame", "hint": "Raise the still's heat"})
				out.append({"id": "deep:cool", "text": "Damp the flame", "hint": "Lower the still's heat"})
				out.append({"id": "deep:stir", "text": "Stir the steep", "hint": "Stirs count only in the working heat"})
				out.append({"id": "deep:finish", "text": "Decant it", "hint": "Pour off what you have made"})
		out.append({"id": "leave", "text": "Step back (the work waits)", "hint": ""})
		return out
	var r := StationCraft.recipe_of(station, String(pk["recipe"]))
	var m := StationCraft.material_of(station, String(pk["material"]))
	if station == "forge" and String(deep.get("station", "")) == station:
		var waits := String(StationCraft.recipe_of(station, String(deep["recipe"])).get("label", "it"))
		out.append({"id": "anvil:resume", "text": "Go back to the anvil", "hint": "%s waits there as you left it, and cold" % _first_up(waits),
			"enabled": house.is_empty()})        # it lies on the anvil it was begun at
	elif mode == "simple":
		var r0: Dictionary = (StationCraft.RECIPES[station] as Array)[0]
		var m0: Dictionary = (StationCraft.MATERIALS[station] as Array)[0]
		var need0 := StationCraft.forge_need(sess, slot, station, StationCraft.needs(station, String(r0["id"]), String(m0["id"])))  # cloud SK
		var short0 := sc.shortfall(sess, slot, need0)
		out.append({"id": "make", "text": "%s %s (%s)" % [_verb(station), String(r0["label"]), _time_words(station)], "hint": "Takes " + needs_text(need0, station)
			+ ("" if short0.is_empty() else " (you are short)"), "enabled": short0.is_empty()})
	else:
		var p := StationCraft.process_of(station, String(pk["process"]))
		out.append({"id": "cycle:recipe", "text": "Make: %s" % String(r["label"]), "hint": "Change what you make"})
		out.append({"id": "cycle:material", "text": "From: %s" % String(m["label"]), "hint": "What it is made of changes its quality and worth"})
		if mode == "standard" or StationCraft.is_town(station):
			out.append({"id": "cycle:process", "text": "Work: %s" % String(p["label"]), "hint": StationCraft.town_word(station, "process_hint") if StationCraft.is_town(station) else "How you work it"})
		var need := StationCraft.forge_need(sess, slot, station, StationCraft.needs(station, String(pk["recipe"]), String(pk["material"]), String(pk["process"])))  # cloud SK
		var short := sc.shortfall(sess, slot, need)
		var by_hand := mode == "standard" and station == "forge" and house.is_empty()      # the hero's places at the anvil are the home smithy's (ValleyAnvil)
		out.append({"id": "anvil:begin" if by_hand else ("make" if mode == "standard" else "deep:begin"),
			"text": "Work it at the anvil (%s)" % _time_words(station) if by_hand else ("%s it (%s)" % [_verb(station), _time_words(station, pk)]) if mode == "standard" else "Start the work by hand (%s)" % _time_words(station, pk),
			"hint": "Takes " + needs_text(need, station) + ("" if short.is_empty() else " (you are short)"), "enabled": short.is_empty()})
	var left := sc.supply_left_today(sess, slot, station)
	# Audit 1 round 2: once the buyer takes no more of your work today, the keeper sells you no more stock today.
	var full := sc.buyer_full(sess, slot, station)
	out.append({"id": "buy", "text": "Buy %s (%s)" % [String((StationCraft.SUPPLY[station] as Dictionary)["label"]), VoiceWords.money(sc.supply_price(sess, station))],
		"hint": ("%s takes no more of your work today; come back tomorrow" % String(StationCraft.STATION_SPECS[station]["buyer"]).capitalize()) if full
			else "From %s's own store: %d more today" % [String(StationCraft.STATION_SPECS[station]["buyer"]), left],
		"enabled": left > 0 and not full})
	var best := sc.best_piece(sess, slot, station)
	if best != null:
		var q := sc.quote(sess, slot, station, best)
		out.append({"id": "sell", "text": "Sell %s your %s (%s)" % [String(StationCraft.STATION_SPECS[station]["buyer"]), best.display_name, VoiceWords.money(int(q["price"]))],
			"hint": ("It is worth %s, but that is all the coin he has for your work today." % VoiceWords.money(int(q["fair"]))) if bool(q.get("short", false)) else "Fair worth %d; the buyer pays x%.2f; %d sold here today of %d" % [int(q["fair"]), float(q["glut_factor"]), int(q["sold_today"]), int(q.get("sales_cap", StationCraft.SALES_PER_DAY))],
			"enabled": int(q["sold_today"]) < int(q.get("sales_cap", StationCraft.SALES_PER_DAY)) and int(q["price"]) <= int(q["purse_left"])})
	var wearable := _to_wear(station)
	if wearable != null:
		var called := {"item": wearable.display_name.to_lower()}
		out.append({"id": "wear", "text": StationCraft.town_word(station, "wear").format(called), "hint": StationCraft.town_word(station, "wear_hint")})
	if station == "forge":
		_order_rows(out, sess, sc, slot)
		_mend_row(out, sess, sc, slot)
	if station == "kitchen":
		_eat_row(out, sess, slot)
	if station == "forge" and host != null and is_instance_valid(host):  # lane DG: the smith sells a mallet and a saw
		var tools := ValleyWorks.of(host).tool_choice(slot)
		if not tools.is_empty():
			out.append(tools)
	var scrap := sc.scrap_piece(sess, slot) if station == "forge" else null      # cloud SK act: smithing.act_melt
	if scrap != null:
		var coal := sc.shortfall(sess, slot, {"goods": {"timber": 1}, "flora": {}})
		out.append({"id": "melt", "text": SkActs.words(sess, "act.smithing.melt", {"piece": scrap.display_name}), "hint": SkActs.words(sess, "act.smithing.melt.hint"),
			"enabled": coal.is_empty()})
	for md: String in StationCraft.MODES:
		if md != mode:
			out.append({"id": "mode:" + md, "text": {"simple": "Keep it simple", "standard": "Choose the recipe and materials", "deep": "Work it by hand"}[md],
				"hint": {"simple": "One choice", "standard": "Recipe, material and quench, and your own hammer at the anvil" if station == "forge" else "Recipe, material and process", "deep": StationCraft.town_word(station, "deep_hint") if StationCraft.is_town(station) else "The hammer, the pot or the still, step by step"}[md]})
	out.append({"id": "leave", "text": "Leave", "hint": ""})
	return out


func facts(station: String) -> Array[Dictionary]:
	var sess := _session()
	var sc := _sc()
	var slot := _slot()
	var surf := sess.surfaces
	var f: Array[Dictionary] = []
	f.append({"k": "Way of working", "v": sc.mode_of(sess, slot).capitalize()})
	f.append({"k": "Your hand", "v": "%d / %d" % [sc.skill_of(slot, station), StationCraft.SKILL_MAX]})
	match station:
		"forge":
			f.append({"k": "You carry", "v": "%d iron, %d timber, %d luxury" % [surf.goods_of(slot, &"iron"), surf.goods_of(slot, &"timber"), surf.goods_of(slot, &"luxury")]})
		"kitchen":
			f.append({"k": "You carry", "v": "%d meat & fish, %d grain, %d luxury" % [surf.goods_of(slot, &"meat_fish"), surf.goods_of(slot, &"grain"), surf.goods_of(slot, &"luxury")]})
		"bench":
			f.append({"k": "You carry", "v": "%d herbs, %d mushrooms" % [StationCraft.flora_count(sess, slot, "herbs"), StationCraft.flora_count(sess, slot, "mushrooms")]})
		_:
			var held: PackedStringArray = []
			var own: Dictionary = (StationCraft.town_row(station)["words"] as Dictionary)["carry"]
			for good: String in own:
				held.append("%d %s" % [surf.goods_of(slot, StringName(good)) if ValleySurfaces.BASE_PRICES.has(StringName(good)) else StationCraft.flora_count(sess, slot, good), String(own[good])])
			f.append({"k": "You carry", "v": ", ".join(held)})
	var b := sc.buyer_state(sess, slot, station)
	var purse := sc.buyer_purse(sess, station)
	if sc.keeper_on_levy(sess, station):
		f.append({"k": StationCraft.town_word(station, "keeper_fact"), "v": StationCraft.town_word(station, "away")} if StationCraft.is_town(station)
			else {"k": "The smith", "v": "Away with the levy. The journeyman minds the forge and buys from half a purse."})
	f.append({"k": "Buyer's purse today", "v": "%d of %s" % [purse - int(b["spent_cp"]), VoiceWords.money(purse)]})
	var tel := sc.telemetry(sess, slot)
	if not tel.is_empty():
		match station:
			"forge":
				f.append({"k": "The iron", "v": "%d C (works %d-%d C)" % [int(tel["temp_c"]), int(tel["lo_c"]), int(tel["hi_c"])]})
				f.append({"k": "The swing", "v": "%s  strikes %d/%d" % [_gauge_bar(float(tel["gauge"])), int(tel["strikes"]), int(tel["target"])]})
			"kitchen":
				f.append({"k": "The pot", "v": "%d C, %d%% done, stirred %d" % [int(tel["pot_c"]), int(round(float(tel["done"]) * 100.0)), int(tel["stirs"])]})
			_ when StationCraft.is_town(station):
				var at := int(tel["temp_c"])
				var how := "low" if at < int(tel["lo_c"]) else ("high" if at > int(tel["hi_c"]) else "in")
				f.append({"k": StationCraft.town_word(station, "gauge"), "v": "%s  %s" % [_gauge_bar(float(at) / 100.0, float(int(tel["lo_c"]) + int(tel["hi_c"])) / 200.0), StationCraft.town_word(station, how)]})
				f.append({"k": "Done", "v": StationCraft.town_word(station, "count").format({"good": int(tel["good_stirs"]), "need": int(((StationCraft.town_row(station)["loop"]) as Dictionary)["need"]), "bad": int(tel["stirs"]) - int(tel["good_stirs"])})})
			_:
				f.append({"k": "The still", "v": "%d C (works %d-%d C)  good stirs %d" % [int(tel["temp_c"]), int(tel["lo_c"]), int(tel["hi_c"]), int(tel["good_stirs"])]})
	return f


static func _gauge_bar(g: float, best := 0.5) -> String:
	var n := 9
	var i := clampi(int(round(g * float(n - 1))), 0, n - 1)
	var mark := int(round(best * float(n - 1)))
	var s := ""
	for k in n:
		s += "|" if k == i else ("+" if k == mark else "-")
	return s


func _present(notice: Dictionary) -> void:
	var st := open_station
	if st == "" or card == null:
		return
	var spec: Dictionary = StationCraft.STATION_SPECS[st]
	var town := StationCraft.is_town(st)
	card.present({
		"title": String(house.get("title", spec["title"])),
		"subtitle": StationCraft.town_word(st, "subtitle") if town else {"forge": "Smithing", "kitchen": "Cooking", "bench": "Alchemy"}[st],
		"body": String(house["body"]) if house.has("body") else StationCraft.town_word(st, "body").format({"keeper": _keeper_name(st)}) if town else {"forge": "The hearth glows under its hood; the anvil stands ready on its stump and the trough is full.",
			"kitchen": "A scrubbed table under the Flagon's eaves, a pail of water, stores in a barrel and a crate.",
			"bench": "Bunches of herbs hang over a worn table; a small still sits on a charcoal pan beside the lantern."}[st],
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
## A data station's piece has its own hours (`pk`: the picked recipe and process).
static func _time_words(station: String, pk: Dictionary = {}) -> String:
	return ValleyLand.span_words(StationCraft.minutes_of(station, String(pk["recipe"]), String(pk["process"])) if not pk.is_empty() else int(StationCraft.WORK_MINUTES.get(station, 60)))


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
	if id == "works_tool":  # lane DG
		last_result = ValleyWorks.of(host).buy_tool(_slot())
		last_line = String(last_result["line"])
		_present({"title": String(StationCraft.STATION_SPECS[st]["title"]), "text": last_line})
		return
	if id.begins_with("mode:"):
		res = send(&"station_mode", {"station": st, "mode": id.substr(5)})
		_present({"title": "Way of working", "text": "You will %s." % {"simple": "keep it simple", "standard": "choose the recipe and materials", "deep": "work it by hand"}[id.substr(5)]})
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
	if id.begins_with("order:"):
		_on_order(id)
		return
	if id.begins_with("mend:"):
		_on_mend(id)
		return
	if id.begins_with("eat:"):
		_on_eat(int(id.substr(4)))
		return
	match id:
		"wear":
			var it := _to_wear(st)
			if it != null and bool(PlayerGear.of(sess, _slot()).equip(it.item_id).get("ok", false)):
				last_line = StationCraft.town_word(st, "worn").format({"item": it.display_name.to_lower()})
				_present({"title": "Done", "text": last_line})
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
	_say_made(st, id, res)


# ------------------------------------------------------------------ ordering from the smith

func _order_word(k: String, a: Dictionary = {}) -> String:
	return String((StationCraft.orders_doc()["words"] as Dictionary).get(k, k)).format(a)


static func _days(minutes: int) -> String:
	return VoiceWords.count(int(ceil(float(minutes) / 1440.0)), "day") if minutes >= 1440 else ValleyLand.span_words(maxi(1, minutes))


static func _piece_of(recipe_id: String) -> String:
	return String(StationCraft.recipe_of("forge", recipe_id).get("label", "it"))


## On the forge's card: the pieces he has for you, and the way to order one.
func _order_rows(out: Array, sess: ValleySession, sc: StationCraft, slot: int) -> void:
	for o: Dictionary in sc.orders_of(sess, slot):
		var wait := StationCraft.order_wait(sess, o)
		var due := int(o["due_cp"])
		out.append({"id": "order:take:%d" % int(o["commission_id"]), "text": _order_word("take", {"piece": _piece_of(String((o["spec"] as Dictionary)["recipe"])), "due": VoiceWords.money(due)}),
			"hint": _order_word("not_ready", {"days": _days(wait)}) if wait > 0 else _order_word("ready_hint") + ("" if sess.surfaces.coin_of(slot) >= due else _order_word("poor")),
			"enabled": wait == 0 and sess.surfaces.coin_of(slot) >= due})
	var no := sc.order_refusal(sess, slot)
	out.append({"id": "order:open", "text": _order_word("open"), "hint": _order_word(no if no != "" else "open_hint"), "enabled": no == ""})


func _order_pick() -> Dictionary:
	var pk := pick("forge")
	if not pk.has("quality"):
		pk["quality"] = String((StationCraft.orders_doc()["qualities"] as Array)[0]["id"])
		pk["order"] = String((StationCraft.RECIPES["forge"] as Array)[0]["id"])
	return pk


func _order_choices(sess: ValleySession, sc: StationCraft, slot: int) -> Array:
	var pk := _order_pick()
	var out: Array = [
		{"id": "order:piece", "text": _order_word("piece", {"piece": _piece_of(String(pk["order"]))}), "hint": _order_word("piece_hint")},
		{"id": "order:quality", "text": _order_word("quality", {"quality": String(StationCraft.order_quality(String(pk["quality"]))["label"])}), "hint": _order_word("quality_hint")}]
	var q := sc.order_quote(sess, slot, String(pk["order"]), String(pk["quality"]))
	if not q.is_empty():
		var can := sess.surfaces.coin_of(slot) >= int(q["deposit_cp"])
		out.append({"id": "order:place", "text": _order_word("place", {"price": VoiceWords.money(int(q["price_cp"])), "deposit": str(int(q["deposit_cp"]))}),
			"hint": _order_word("place_hint", {"days": _days(int(q["days"]) * 1440)}) + ("" if can else _order_word("poor")), "enabled": can and sc.order_refusal(sess, slot) == ""})
	out.append({"id": "order:back", "text": _order_word("back"), "hint": ""})
	out.append({"id": "leave", "text": "Leave", "hint": ""})
	return out


func _on_order(id: String) -> void:
	var pk := _order_pick()
	var res: Dictionary = {}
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
	if not bool(res.get("ok", false)):
		last_line = _order_word(String(res["error"])) if String(res["error"]) in ["away", "full"] else outcome_line("forge", id, res)
	_present({"title": "Done" if bool(res.get("ok", false)) else "Not yet", "text": last_line})


# ------------------------------------------------------------------ mending worn gear at the forge (MendRules)

func _mend_row(out: Array, sess: ValleySession, sc: StationCraft, slot: int) -> void:
	var worn := sc.mendable(sess, slot)
	out.append({"id": "mend:open", "text": MendRules.word("open"), "enabled": not worn.is_empty(),
		"hint": MendRules.word("none") if worn.is_empty() else MendRules.word("open_hint", {"piece": worn[0].display_name, "state": MendRules.state_word(worn[0])})})


func _mend_choices(sess: ValleySession, sc: StationCraft, slot: int) -> Array:
	var out: Array = []
	var it: ItemModel = sess.m9_world.item_ledger.get_item(slot, mending)
	if it != null:
		var q := sc.mend_quote(sess, slot, it)
		out.append({"id": "mend:next", "text": MendRules.word("piece", {"piece": it.display_name, "state": MendRules.state_word(it)}), "hint": MendRules.word("piece_hint")})
		if MendRules.wants_mending(it):
			var bars := int(q["bars"])
			var short := bars > sess.surfaces.goods_of(slot, &"iron")
			out.append({"id": "mend:self", "text": MendRules.word("self", {"time": ValleyLand.span_words(int(MendRules.doc()["minutes"]))}), "enabled": bool(q["can_self"]) and not short,
				"hint": MendRules.word("self_broken") if bool(q["broken"]) else MendRules.word("self_done") if not bool(q["can_self"]) else MendRules.word("self_short") if short
					else MendRules.word("self_hint", {"slips": VoiceWords.count(int(q["slips"]), "slip") + " of iron", "pct": roundi(float(q["reach"]) * 100.0),
						"bar": MendRules.word("bar", {"n": sess.surfaces.goods_of(slot, &"iron")}) if bars > 0 else ""})})
			var can := sess.surfaces.coin_of(slot) >= int(q["smith_cp"])
			var away := sc.keeper_on_levy(sess, "forge")
			out.append({"id": "mend:smith", "text": MendRules.word("smith_broken" if bool(q["broken"]) else "smith", {"price": VoiceWords.money(int(q["smith_cp"]))}),
				"hint": MendRules.word("away" if away else "smith_hint" if can else "poor"), "enabled": can and not away})
	out.append({"id": "mend:back", "text": MendRules.word("back"), "hint": ""})
	out.append({"id": "leave", "text": "Leave", "hint": ""})
	return out


func _on_mend(id: String) -> void:
	var sess := _session()
	var worn := _sc().mendable(sess, _slot())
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
	var res := send(&"station_mend", {"station": "forge", "item_id": mending, "by": id.get_slice(":", 1), "smith": String(house.get("keeper", ""))})
	if bool(res.get("ok", false)):
		var land := ValleyLand.of(host)
		if land != null:
			land.pass_time(int(res["minutes"]))
		last_line = MendRules.word("did_" + String(res["by"]), {"piece": String(res["display_name"]), "from": roundi(float(res["from"]) * 100.0), "to": roundi(float(res["to"]) * 100.0),
			"price": VoiceWords.money(int(res["paid_cp"])), "time": ValleyLand.span_words(int(res["minutes"]))})
	else:
		last_line = MendRules.word("away") if String(res.get("error", "")) == "away" else outcome_line("forge", id, res)
	_present({"title": "Done" if bool(res.get("ok", false)) else "Not yet", "text": last_line})


# ------------------------------------------------------------------ eating what he has cooked (TableRules)

## The freshest dish of his own making, to eat where he stands.
func _eat_row(out: Array, sess: ValleySession, slot: int) -> void:
	var led := sess.m9_world.item_ledger
	if not led.is_slot_active(slot):
		return
	var best: ItemModel = null
	for it: ItemModel in led.list_items(slot):
		if TableRules.is_dish(it) and (best == null or int(it.craft_profile.get(TableRules.COOKED_KEY, 0)) > int(best.craft_profile.get(TableRules.COOKED_KEY, 0))):
			best = it
	if best != null:
		out.append({"id": "eat:%d" % best.item_id, "text": TableRules.word("eat", {"dish": best.display_name}), "hint": " ".join(PackedStringArray(TableRules.card_lines(led, best)))})


func _on_eat(iid: int) -> void:
	var g: Variant = host.get(&"valley_gear")
	var r: Dictionary = (g as ValleyGear).use(iid) if g is ValleyGear else {"ok": false, "error": ""}
	last_line = String(r.get("meal_line", "")) if bool(r.get("ok", false)) else String(r.get("error", ""))
	_present({"title": "Eaten" if bool(r.get("ok", false)) else "Not yet", "text": last_line})


static func _first_up(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


## He goes to the anvil with the open work; the card comes back with the piece when it is quenched.
func _to_anvil() -> void:
	var a := ValleyAnvil.start(host)
	if a == null:
		return
	a.finished.connect(func(res: Dictionary) -> void:
		last_result = res
		if open("forge"):
			_say_made("forge", "anvil:finish", res))
	a.left.connect(func() -> void:
		var hud: Variant = host.get(&"hud")
		if hud is ValleyHUD:
			(hud as ValleyHUD).show_toast(String((ValleyAnvil.doc()["words"] as Dictionary)["left"])))


## Puts what came of a choice on the card; a piece made takes its hours.
func _say_made(st: String, id: String, res: Dictionary) -> void:
	last_line = outcome_line(st, id, res)
	if bool(res.get("ok", false)) and res.has("fair_cp"):
		# Audit 1 round 2: a piece takes its hours; the walked clock runs them on (the land's own way of passing time).
		var mins := int(res.get("minutes", StationCraft.WORK_MINUTES.get(st, 60)))
		var land := ValleyLand.of(host) if host != null and is_instance_valid(host) else null
		if land != null:
			land.pass_time(mins)
			last_line += " It took %s." % ("an hour" if mins == 60 else "%s hours" % str(snappedf(mins / 60.0, 0.5)).trim_suffix(".0"))
	if st == "kitchen" and bool(res.get("ok", false)) and res.has("fair_cp"):       # cloud W: what the dish will do, and how it keeps
		var led := _session().m9_world.item_ledger
		last_line += " " + " ".join(PackedStringArray(TableRules.card_lines(led, led.get_item(_slot(), int(res["item_id"])))))
	_present({"title": "Done" if bool(res.get("ok", false)) else "Not yet", "text": last_line})


static func outcome_line(station: String, id: String, res: Dictionary) -> String:
	if not bool(res.get("ok", false)):
		match String(res.get("error", "")):
			"short":
				var own: Dictionary = (StationCraft.town_row(station).get("words", {}) as Dictionary).get("carry", {})
				var short_of := (res.get("short", {}) as Dictionary).keys().map(func(k: Variant) -> String: return String(own.get(k, k)))
				return "You are short of " + ", ".join(PackedStringArray(short_of)).replace("_", " ") + "."
			"day cap":
				return "That is all they will take from you today."
			"buyer purse":
				return "They have spent all they mean to spend today."
			"spoilt":
				return TableRules.word("spoilt_sale")
			"nothing to sell":
				return "You have nothing of this trade to sell."
			"short of coin":
				return "You cannot pay for it."
			"alembic_underheated":
				return "The still is too cold to draw anything. Feed the flame."
			"already working":
				return "Your other work still waits for you. Finish that first."
			"no_strikes_performed":
				return "You have not struck the iron yet."
			"nothing worked":
				return StationCraft.town_word(station, "empty")
		return "That did not work (%s)." % String(res.get("error", "?"))
	if res.has("price_cp") and id == "sell":
		return "Sold for %s." % VoiceWords.money(int(res["price_cp"]))
	if id == "buy":
		return "You buy %s for %s." % [String(res.get("lot", "it")), VoiceWords.money(int(res["price_cp"]))]
	if res.has("fair_cp"):
		return "You made %s: %s, worth about %s (the materials cost %d).%s" % [String(res.get("display_name", "it")),
			StationCraft._band_word(float(res.get("quality01", 0.0))), VoiceWords.money(int(res["fair_cp"])), int(res.get("cost_cp", 0)),
			hammer_line(res) if id == "anvil:finish" else ""]
	if res.has("strike"):
		var s: Dictionary = res["strike"]
		return "Strike: %s, the iron %s." % [String(s.get("grade", "")), "in its heat" if bool(s.get("in_heat_window", false)) else String(s.get("heat_zone", ""))]
	if StationCraft.is_town(station) and id == "deep:begin":
		return StationCraft.town_word(station, "started")
	if StationCraft.is_town(station) and id == "deep:act":
		return StationCraft.town_word(station, "acted_well" if bool(res.get("fits", false)) else "acted_badly")
	if id == "deep:begin":
		return "The work is on the fire."
	return "Done."


## What his hammer had to do with it: " 4 of 5 blows rang true."
static func hammer_line(res: Dictionary) -> String:
	var g: Dictionary = (res.get("hammer", {}) as Dictionary).get("grades", {})
	var n := 0
	for k: String in g:
		n += int(g[k])
	var good := int(g.get("perfect", 0)) + int(g.get("good", 0))
	return " %s of %d blows rang true." % ["None" if good == 0 else str(good), n]
