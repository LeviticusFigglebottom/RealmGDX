class_name StationCraft
extends RefCounted
## Crafting at the walked town's real stations (cloud W part craft, docs/cloud/w/reach/craft.md): the smithy's forge,
## the Flagon's yard kitchen and the wise-woman's bench. One authority per ValleySession (`StationCraft.of`), driven
## only by the SIM commands below, sent with the player's slot through the CommandBus (ValleySession.
## submit_sim_command; ValleySimCommandRouter hands them here):
##
##   station_mode   {station, mode}                  simple | standard | deep, remembered per slot (default: the
##                                                   `crafting.complexity` knob, simple when unset)
##   station_craft  {station, recipe, material, finish, step}
##                  simple/standard: one call makes the thing; deep: step = begin | heat | strike | stir | warm |
##                  cool | finish; {dt} seconds of it at the anvil (the forge's hammer loop through SimpleCraftSim forge_start/step/strike/quench,
##                  the kitchen's pot loop through cook_start/step/stir/pull, the bench's brew loop through
##                  M9AlchemyForge.brew_alchemy in deep mode). Standard at the forge takes the same steps, played
##                  live at the anvil (ValleyAnvil): the hammer's precision is standard's timing, and the heat the
##                  iron was struck at is the heat it was worked at.
##   station_sell   {station}                        the station's buyer takes your best piece of its trade
##   station_order  {station, recipe, quality}       a piece ordered from the forge's own smith: part paid now, booked
##                                                   with the M13 commissions (EnchantingReservedCrafts), saved with them
##   station_collect {station, order_id}             fetched there once it is ready, the rest paid
##   station_mend   {station, item_id, by}           worn gear mended at the forge: `self` for slips of iron, back to what
##                                                   his hand can do; `smith` for coin, whole (MendRules)
##   station_buy    {station}                        the bench's keeper sells a bunch of herbs (bounded)
##
## What goes in matters: materials come out of the player's own goods (ValleySurfaces: iron, timber, grain,
## meat_fish, luxury) or gathered flora (ItemLedger goods: herbs, mushrooms), and the material, the quench, the
## seasoning and the hands-on loop all feed CraftProfile, so the item's quality, stats and value change with them.
## The thing made is a real ItemModel in the slot's ItemLedger (saved in LDGR).
##
## W crafts two: the weaver's loom and the potter's wheel are rows of data (themes/<id>/crafting/town_stations.json, merged
## into the tables below when the class loads): what they make is minted by the reserved crafts (EnchantingReservedCrafts,
## its fibres, clays, dyes and glazes), and hand_work_cp says what an hour of careful or rough work at them is worth.
## Their by-hand way is one loop (_loop_step): hold a measure between its marks while the work slips it.
##
## Bounded exits into the economy (VISION 2.1):
##   - a buyer pays the piece's fair value (what its inputs cost in the town where it was made, the price paid for
##     them, scaled by its quality and material: 0.35x botched .. 1.6x masterwork), times the buyer's glut. Audit 1
##     round 2 (QA): the worth was measured at the realm's base prices while the inputs were bought at the town's,
##     so at Belorgard's dear iron every knife lost 100 copper and its card named a cost nobody paid. The town's
##     buyer's day purse grows with what the trade's materials cost in the town (price_index);
##   - each sale raises the buyer's glut by one; glut falls by GLUT_DECAY_PER_DAY each day (the loop back), and
##     the glut factor never drops under GLUT_FLOOR, so prices sag as you sell and recover when you stop;
##   - a slot sells at most SALES_PER_DAY pieces a day to each buyer, and each buyer has a day's purse
##     (BUYER_PURSE_CP): once spent, it buys no more until tomorrow. Profit per day is therefore capped.
## Per player slot (no singletons); the buyers' glut is per settlement (world state). Saved through Adapter
## (`valley_craft`, ECON chunk, mixed scope).

const SCHEMA_VERSION := 1
const NODE_META := &"w_station_craft"
const MODES: Array[String] = ["simple", "standard", "deep"]
const TOWN_STATIONS := "crafting/town_stations.json"
## The tables a theme's town stations add to are filled at the first question, never at the class's load: a class of the
## circle ThemeData stands in may load this one before ThemeData's own statics are there.
static var _tables := {}
static var _all_stations: Array[String] = []
static var STATIONS: Array[String]:
	get:
		if _all_stations.is_empty():
			_all_stations = _stations()
		return _all_stations
const OPS: Array[StringName] = [&"station_mode", &"station_craft", &"station_sell", &"station_buy", &"station_order", &"station_collect", &"station_mend"]
const ORDERS_DATA := "ai/valley_smith_orders.json"

const SALES_PER_DAY := 3
const GLUT_DECAY_PER_DAY := 2
const GLUT_FLOOR := 0.4
const TOWN_BAND := Vector2(0.6, 1.6)
## A buyer's day purse at the town's ordinary prices; it follows the town's price index for its trade half the way
## (buyer_purse), so that stuff brought from a cheap town does not make a dear one's buyer a mint (test_w_no_money_loop NL5).
const _BUYER_PURSE_CP_HOME := {"forge": 140, "kitchen": 90, "bench": 120}
static var BUYER_PURSE_CP: Dictionary:
	get: return _table("purse_cp", _BUYER_PURSE_CP_HOME)
## What each station's keeper sells you from their own store (bounded a day): the smith a bar of iron and a sack of
## charcoal, the innkeeper a cut of meat and a measure of grain, the wise-woman a bunch of herbs. At the town's price
## plus SUPPLY_MARKUP, so buying a lot to sell its work back is never a free loop.
const _SUPPLY_HOME := {
	"forge": {"label": "a bar of iron and a sack of charcoal", "goods": {"iron": 1, "timber": 1}, "per_day": 4},
	"kitchen": {"label": "a cut of meat and a measure of grain", "goods": {"meat_fish": 1, "grain": 1}, "per_day": 4},
	"bench": {"label": "a bunch of herbs", "flora": {"herbs": 2}, "per_day": 3},
}
static var SUPPLY: Dictionary:
	get: return _table("supply", _SUPPLY_HOME)
const SUPPLY_MARKUP := 1.1
const SKILL_START := 30
const SKILL_MAX := 80
const SKILL_PER_CRAFT := 2
## In-game minutes a piece takes at each station (audit 1 round 2: making took no time). The walked clock runs them
## on (ValleyLand.pass_time) when the piece is made.
## At the loom and the wheel a recipe has its own hours (minutes_of); this is its first recipe's.
const _WORK_MINUTES_HOME := {"forge": 120, "kitchen": 60, "bench": 90}
static var WORK_MINUTES: Dictionary:
	get: return _table("minutes", _WORK_MINUTES_HOME)
const TICKS_PER_DAY := 1440
## The most seconds one anvil step may carry: the billet and the swing are read between steps, not run by the sender.
const ANVIL_DT_MAX_S := 30.0

## Each station: its CraftingData station and heat, the buyer, and the market good whose town price its trade
## follows. `domain` is the ItemLedger craft (forge_item / cook_dish / brew_potion).
const _STATION_SPECS_HOME := {
	"forge": {"title": "The Smithy's Forge", "station": "st.forge", "hs": "hs.charcoal", "domain": "forge",
		"buyer": "the smith", "trade_good": "tools_weapons", "kinds": ["weapon", "tool", "armour"]},
	"kitchen": {"title": "The Flagon's Yard Kitchen", "station": "st.kitchen", "hs": "hs.wood_fire", "domain": "cook",
		"buyer": "the innkeeper", "trade_good": "meat_fish", "kinds": ["dish", "drink", "meal"]},
	"bench": {"title": "The Wise-Woman's Bench", "station": "st.alembic", "hs": "hs.charcoal", "domain": "alchemy",
		"buyer": "the wise-woman", "trade_good": "luxury", "kinds": ["potion", "tonic", "remedy"]},
}
static var STATION_SPECS: Dictionary:
	get: return _table("spec", _STATION_SPECS_HOME)

## Recipes: what is made and the goods it always takes (`goods` from ValleySurfaces, `flora` from ItemLedger goods).
const _RECIPES_HOME := {
	"forge": [
		{"id": "knife", "label": "a knife", "base": "wpn.short.knife", "goods": {"iron": 1, "timber": 1}},
		{"id": "hatchet", "label": "a hatchet", "base": "wpn.heavy.hatchet", "goods": {"iron": 1, "timber": 2}},
		{"id": "blade", "label": "an arming blade", "base": "wpn.blade.arming", "goods": {"iron": 2, "timber": 2}},
	],
	"kitchen": [
		{"id": "stew", "label": "a pot of stew", "template": "dish.stew", "goods": {"meat_fish": 1, "grain": 1}},
		{"id": "bread", "label": "a loaf of bread", "template": "dish.bread", "goods": {"grain": 2}},
		{"id": "pie", "label": "a meat pie", "template": "dish.pie", "goods": {"meat_fish": 1, "grain": 1}},
	],
	"bench": [
		{"id": "draught", "label": "a healing draught", "process": "alch.steep", "base": "base.water", "flora": {"herbs": 2}},
		{"id": "decoction", "label": "a strong decoction", "process": "alch.decoct", "base": "base.water", "flora": {"herbs": 3}},
	],
}
static var RECIPES: Dictionary:
	get: return _table("recipes", _RECIPES_HOME)

## Materials: the choice that changes what the thing is made of, and what it costs on top of the recipe.
## forge: `inputs` are CraftingData material shares; kitchen/bench: ingredient shares.
const _MATERIALS_HOME := {
	"forge": [
		{"id": "bloom", "label": "plain bloom iron", "inputs": [["ferrous.bloom", 1.0]], "goods": {}},
		{"id": "carbon", "label": "iron worked with charcoal (steeled)", "inputs": [["ferrous.bloom", 0.875], ["add.carbon", 0.125]], "goods": {"timber": 1}},
		{"id": "silver", "label": "iron with a pinch of silver", "inputs": [["ferrous.bloom", 0.9375], ["add.silver_dust", 0.0625]], "goods": {"luxury": 1}},
	],
	"kitchen": [
		{"id": "plain", "label": "plain, with salt", "extra": [["salt", 0.1]], "goods": {}},
		{"id": "spiced", "label": "spiced, with honey", "extra": [["spice.warm", 0.1], ["honey", 0.1]], "goods": {"luxury": 1}},
	],
	"bench": [
		{"id": "herbs", "label": "garden herbs", "inputs": [["herb.mild", 0.5], ["herb.bitter", 0.5]], "flora": {}},
		{"id": "mushroom", "label": "herbs and wood mushroom", "inputs": [["herb.bitter", 0.5], ["herb.mild", 0.25], ["mushroom.common", 0.25]], "flora": {"mushrooms": 1}},
	],
}
static var MATERIALS: Dictionary:
	get: return _table("materials", _MATERIALS_HOME)

## Standard mode's process choice: forge quench, kitchen fire, bench fire.
const _PROCESS_CHOICES_HOME := {
	"forge": [
		{"id": "oil", "label": "quench in oil", "quench": "q.oil", "temper": "t.straw"},
		{"id": "water", "label": "quench in water", "quench": "q.water", "temper": "t.none"},
		{"id": "brine", "label": "quench in brine, blue temper", "quench": "q.brine", "temper": "t.blue"},
	],
	"kitchen": [
		{"id": "steady", "label": "a steady fire", "hs": "hs.wood_fire", "core_temp_c": null},
		{"id": "hot", "label": "a hot, quick fire", "hs": "hs.charcoal", "core_temp_c": null},
	],
	"bench": [
		{"id": "gentle", "label": "a gentle flame", "temp_frac": 0.5},
		{"id": "fierce", "label": "a fierce flame", "temp_frac": 1.35},
	],
}
static var PROCESS_CHOICES: Dictionary:
	get: return _table("processes", _PROCESS_CHOICES_HOME)

## Ingredient ids for the kitchen's goods.
const GOOD_INGREDIENT := {"meat_fish": "meat.domestic", "grain": "grain.hardy"}
## Price of a good in copper when the market has none (ValleySurfaces.BASE_PRICES), and of a gathered flora unit.
const FLORA_COST_CP := 6
## Gathered flora is ItemLedger goods on the body (cloud W ledger: one inventory, one count). A recipe's flora word
## counts the walked gather's own stacks (`herbs`) and the botany stacks of that kind (`herb.mild|fresh|common`, the
## herbalist glade's picks), so the K sheet, the carry weight and the bench all read the same stacks.
const FLORA_PREFIX := {"herbs": "herb.", "mushrooms": "mushroom."}
## What the walked forage picks (ValleySession.perform_gather_action) and the weight of one bunch.
const FORAGE_FLORA: Array[String] = ["herbs", "mushrooms", "wild_berries", "resin_bark"]
const FLORA_UNIT_KG := 0.1
const HEAVY_FLORA := {"clay": 1.0}      # a lump of clay is no bunch of herbs
const SRC_GATHER := "w_gather"
const SRC_BENCH := "w_bench"

static var planted_loose_cap := false     # the planted fault of test_w_crafts_two_live: the loom and the wheel's buyers forget the day's count and purse
static var planted_deaf_hammer := false   # the planted fault of test_w_forge_game_live: the piece does not hear the blows
var mode_by_slot: Dictionary = {}       # slot -> mode chosen at a station ("" = the knob's default)
var day_by_slot: Dictionary = {}        # slot -> day index of the counters below
var sales_by_slot: Dictionary = {}      # slot -> {station: n sold today}
var bought_by_slot: Dictionary = {}     # slot -> {station: lots bought from its keeper today}
var skill_by_slot: Dictionary = {}      # slot -> {station: practice 30..80}
var made_by_slot: Dictionary = {}       # slot -> {station: n made}
var deep_by_slot: Dictionary = {}       # slot -> {station, recipe, material, ...} an open hands-on loop
var buyers: Dictionary = {}             # settlement id (String) -> {station: {glut, spent_cp, day}}
var last_by_slot: Dictionary = {}       # slot -> last result (not saved)
var slips_by_slot: Dictionary = {}      # slot -> slips of iron left of a cut bar (MendRules)
static var planted_free_mend := false   # the planted fault of test_w_mend_live: the smith forgets to take his coin


## The session's crafting authority (one per ValleySession, kept on its meta).
static func of(session: Object) -> StationCraft:
	if session == null:
		return null
	if session.has_meta(NODE_META):
		var have: Variant = session.get_meta(NODE_META)
		if have is StationCraft:
			return have as StationCraft
	var sc := StationCraft.new()
	session.set_meta(NODE_META, sc)
	return sc


static func register_ops() -> void:
	CommandOps.register(&"station_mode", CommandOps.Route.SIM, ["station", "mode"])
	CommandOps.register(&"station_craft", CommandOps.Route.SIM, ["station"])
	CommandOps.register(&"station_sell", CommandOps.Route.SIM, ["station"])
	CommandOps.register(&"station_buy", CommandOps.Route.SIM, ["station"])
	CommandOps.register(&"station_order", CommandOps.Route.SIM, ["station", "recipe", "quality"])
	CommandOps.register(&"station_collect", CommandOps.Route.SIM, ["station", "order_id"])
	CommandOps.register(&"station_mend", CommandOps.Route.SIM, ["station", "item_id", "by"])


# ------------------------------------------------------------------ the town stations out of data (W crafts two)

static func town_doc() -> Dictionary:
	return ThemeData.table(TOWN_STATIONS)


static func town_row(station: String) -> Dictionary:
	return (town_doc().get("stations", {}) as Dictionary).get(station, {})


## True at the stations that are rows of data and mint through the reserved crafts (the loom, the wheel).
static func is_town(station: String) -> bool:
	return not town_row(station).is_empty()


static func town_word(station: String, key: String) -> String:
	return String((town_row(station).get("words", {}) as Dictionary).get(key, ""))


static func _stations() -> Array[String]:
	var out: Array[String] = ["forge", "kitchen", "bench"]
	for st: Variant in town_doc().get("order", []):
		out.append(String(st))
	return out


static func _table(what: String, base: Dictionary) -> Dictionary:
	if not _tables.has(what):
		_tables[what] = _with(what, base.duplicate(true))
	return _tables[what]


## `base` with the data stations' own rows of `what` added.
static func _with(what: String, base: Dictionary) -> Dictionary:
	for st_v: Variant in town_doc().get("order", []):
		var row := town_row(String(st_v))
		match what:
			"spec":
				base[st_v] = {"title": row["title"], "domain": "town", "buyer": row["buyer"], "trade_good": row["trade_good"], "kinds": row["kinds"]}
			"minutes":
				base[st_v] = int(((row["recipes"] as Array)[0] as Dictionary)["minutes"])
			"purse_cp":
				base[st_v] = int(row["purse_cp"])
			_:
				base[st_v] = row[what]
	return base


## The hours a piece takes, in minutes: the station's, or at a data station its recipe's and its process's together.
static func minutes_of(station: String, recipe_id: String, process_id: String = "") -> int:
	if not is_town(station):
		return int(WORK_MINUTES.get(station, 60))
	return int(recipe_of(station, recipe_id).get("minutes", WORK_MINUTES[station])) + int(process_of(station, process_id).get("minutes", 0))


## How careful a piece of quality `q` is, 0..1, by the data's marks: the first care counts most.
static func care_of(q: float) -> float:
	var pay: Dictionary = town_doc()["pay"]
	return sqrt(clampf(inverse_lerp(float(pay["q_lo"]), float(pay["q_hi"]), q), 0.0, 1.0))


## What a piece off the loom or the wheel is worth: its stuff, and the hours in it, both by how careful the work is.
static func hand_work_cp(cost_cp: int, minutes: int, q: float) -> int:
	var pay: Dictionary = town_doc()["pay"]
	var care := care_of(q)
	return maxi(1, roundi(float(cost_cp) * lerpf(float(pay["rough"]), float(pay["best"]), care)) + hours_cp(minutes, q))


## The part of that which is the hours in it: what a full shelf takes off (quote).
static func hours_cp(minutes: int, q: float) -> int:
	return roundi(float((town_doc()["pay"] as Dictionary)["hour_cp"]) * float(minutes) / 60.0 * care_of(q))


# ------------------------------------------------------------------ reads (card, tests)

static func recipe_of(station: String, id: String) -> Dictionary:
	for r: Dictionary in RECIPES.get(station, []):
		if String(r["id"]) == id:
			return r
	return {}


static func material_of(station: String, id: String) -> Dictionary:
	for m: Dictionary in MATERIALS.get(station, []):
		if String(m["id"]) == id:
			return m
	return {}


static func process_of(station: String, id: String) -> Dictionary:
	for p: Dictionary in PROCESS_CHOICES.get(station, []):
		if String(p["id"]) == id:
			return p
	return {}


## The mode a slot works in at the stations: its own choice, else the journey's `crafting.complexity`, else simple.
func mode_of(session: Object, slot: int) -> String:
	var m := String(mode_by_slot.get(slot, ""))
	if m in MODES:
		return m
	var ov: Dictionary = _overrides(session)
	var k := String(ov.get("crafting.complexity", "simple")).strip_edges().to_lower()
	return k if k in MODES else "simple"


func skill_of(slot: int, station: String) -> int:
	return int((skill_by_slot.get(slot, {}) as Dictionary).get(station, SKILL_START))


## Cloud SK: a smithing perk's value for the slot (SkillBook.fx at the forge; identity with no book).
static func sk_fx(session: Object, slot: int, key: String) -> float:
	var b := _sk_book(session)   # never creates a book (a session without one keeps no skill_book subsystem)
	return b.fx(slot, key) if b != null else (1.0 if key.ends_with("_mult") else 0.0)


## The hand (0..100) a piece is worked with: the station's practice, plus the smithing tree's at the forge (cloud SK).
func hand_of(session: Object, slot: int, station: String) -> float:
	var h := float(skill_of(slot, station))
	if station == "forge":
		h += sk_fx(session, slot, "smithing.hands_add")
	return clampf(h, 0.0, 100.0)


## What a piece really takes from the slot: at the forge the smithing tree may save fuel (timber), never below one
## (cloud SK). Elsewhere `need` as it is.
static func forge_need(session: Object, slot: int, station: String, need: Dictionary) -> Dictionary:
	var save := int(sk_fx(session, slot, "smithing.thrift_add")) if station == "forge" else 0
	var goods: Dictionary = need.get("goods", {})
	if save <= 0 or int(goods.get("timber", 0)) <= 1:
		return need
	var out := need.duplicate(true)
	out["goods"]["timber"] = maxi(1, int(goods["timber"]) - save)
	return out


## Pieces a day the station's buyer takes from the slot (the forge's buyer more for a known smith; cloud SK).
static func sales_cap(session: Object, slot: int, station: String) -> int:
	# cloud SK: the trade tree's extra sales at any buyer (sales_cap_for) plus the smithing tree's at the forge
	return sales_cap_for(_sk_book(session), slot) + (int(sk_fx(session, slot, "smithing.sales_add")) if station == "forge" else 0)


## cloud SK: the strength a bench brew comes out with, x the tree's medicine.brew_potency_mult (identity 1 at the
## other stations, without a book or without the perk). The potency is the draught's quality and so its worth.
static func tree_potency_mult(b: SkillBook, slot: int, station: String) -> float:
	return b.fx(slot, "medicine.brew_potency_mult") if b != null and station == "bench" else 1.0


func deep_state(slot: int) -> Dictionary:
	return (deep_by_slot.get(slot, {}) as Dictionary).duplicate(true)


## Everything a recipe + material takes: {goods: {good: n}, flora: {id: n}}.
static func needs(station: String, recipe_id: String, material_id: String, process_id: String = "") -> Dictionary:
	var r := recipe_of(station, recipe_id)
	var m := material_of(station, material_id)
	var goods: Dictionary = (r.get("goods", {}) as Dictionary).duplicate()
	for g: String in (m.get("goods", {}) as Dictionary):
		goods[g] = int(goods.get(g, 0)) + int(m["goods"][g])
	var flora: Dictionary = (r.get("flora", {}) as Dictionary).duplicate()
	for f: String in (m.get("flora", {}) as Dictionary):
		flora[f] = int(flora.get(f, 0)) + int(m["flora"][f])
	var p := process_of(station, process_id)       # the dye or the glaze (only the data stations' processes take stuff)
	for g2: String in (p.get("goods", {}) as Dictionary):
		goods[g2] = int(goods.get(g2, 0)) + int(p["goods"][g2])
	for f2: String in (p.get("flora", {}) as Dictionary):
		flora[f2] = int(flora.get(f2, 0)) + int(p["flora"][f2])
	return {"goods": goods, "flora": flora}


## Which of `needs` the slot is short of ({} when it has everything).
func shortfall(session: Object, slot: int, need: Dictionary) -> Dictionary:
	var out := {}
	var surf := _surfaces(session)
	for g: String in (need.get("goods", {}) as Dictionary):
		var have := surf.goods_of(slot, StringName(g)) if surf != null else 0
		if have < int(need["goods"][g]):
			out[g] = int(need["goods"][g]) - have
	for f: String in (need.get("flora", {}) as Dictionary):
		var have_f := flora_count(session, slot, f)
		if have_f < int(need["flora"][f]):
			out[f] = int(need["flora"][f]) - have_f
	return out


## The copper the inputs cost at the realm's ordinary prices (ValleySurfaces.BASE_PRICES). Not a piece's worth any
## more (town_cost is: what was paid); kept for callers that ask for the ordinary price.
static func base_cost(need: Dictionary) -> int:
	var c := 0
	for g: String in (need.get("goods", {}) as Dictionary):
		c += int(ValleySurfaces.BASE_PRICES.get(StringName(g), 10)) * int(need["goods"][g])
	for f: String in (need.get("flora", {}) as Dictionary):
		c += FLORA_COST_CP * int(need["flora"][f])
	return maxi(1, c)


## What the inputs cost at this town's prices today (shown on the card): the bar a piece's fair worth is measured
## against.
func town_cost(session: Object, need: Dictionary) -> int:
	var surf := _surfaces(session)
	var c := 0
	for g: String in (need.get("goods", {}) as Dictionary):
		c += (surf.buy_price(StringName(g)) if surf != null else int(ValleySurfaces.BASE_PRICES.get(StringName(g), 10))) * int(need["goods"][g])
	for f: String in (need.get("flora", {}) as Dictionary):
		c += FLORA_COST_CP * int(need["flora"][f])
	return maxi(1, c)


## A buyer's purse for today at this town: the ordinary purse raised (or lowered) by half of what the trade's materials cost
## here above the realm's ordinary prices (price_index), so a buyer in a dear town can pay for a piece in its dear money.
func buyer_purse(session: Object, station: String) -> int:
	var full := float(BUYER_PURSE_CP[station]) * (1.0 + price_index(session, station)) * 0.5
	return int(round(full * (LEVIED_PURSE_SHARE if keeper_on_levy(session, station) else 1.0)))


## The smith the realm's levy can call away (RealmWatch.LEVY_JOBS); the innkeeper and the wise-woman are never taken.
const LEVIED_KEEPER := {"forge": "orin_forge"}
const LEVIED_PURSE_SHARE := 0.5         # the journeyman who minds the forge meanwhile buys from half a purse


func keeper_on_levy(session: Object, station: String) -> bool:
	var key := String(LEVIED_KEEPER.get(station, town_row(station).get("keeper", "")))
	if key == "" or not RealmWatch.on_levy(session, key):
		return false
	return at_home(session, int(session.get(&"active_settlement_id")))      # another town's house has its own keeper


## True in the home town, whose keepers are known by name (data); every other town's are its houses' own (TownDuties).
static func at_home(session: Object, settlement_id: int) -> bool:
	var vm: Variant = session.get(&"valley_map")
	return not (vm is ValleyMap) or (vm as ValleyMap).hamlets.is_empty() or int((vm as ValleyMap).hamlets[0]["settlement_id"]) == settlement_id


## Who takes orders and mends at the forge of the town the slot is in: {key, maker_id, name, guild}. `called`: the name of the
## keeper of the house there, when it is not the home smithy.
func smith_here(session: Object, slot: int, called := "") -> Dictionary:
	var maker: Dictionary = orders_doc()["maker"]
	var sid := _settlement(session, slot)
	if at_home(session, sid):
		return maker
	var nm := called if called != "" else String(session.call(&"settlement_name", sid))
	return {"key": "town_smith", "maker_id": hash("%d:%s" % [sid, nm]) & 0x7FFFFFFF, "name": nm, "guild": maker["guild"]}


## What the station's own stock (SUPPLY goods) costs in this town against the realm's ordinary prices, 0.25..4 (the
## surfaces' own floor and ceiling); the trade's Chronicle index (town_factor) for a stock of flora only.
func price_index(session: Object, station: String) -> float:
	var g: Dictionary = (SUPPLY.get(station, {}) as Dictionary).get("goods", {})
	if g.is_empty():
		return town_factor(session, station)
	return clampf(float(town_cost(session, {"goods": g, "flora": {}})) / float(base_cost({"goods": g, "flora": {}})), 0.25, 4.0)


## A buyer's state at the slot's settlement after the day's decay: {glut, spent_cp, day}.
func buyer_state(session: Object, slot: int, station: String) -> Dictionary:
	_roll_day(session, slot)
	var sk := str(_settlement(session, slot))
	var town: Dictionary = buyers.get(sk, {})
	return (town.get(station, {"glut": 0, "spent_cp": 0, "day": _day(session)}) as Dictionary).duplicate()


## The town's price index for a station's trade (the Chronicle's living price, clamped to TOWN_BAND).
func town_factor(session: Object, station: String) -> float:
	var surf := _surfaces(session)
	if surf == null:
		return 1.0
	var g := StringName(String((STATION_SPECS[station] as Dictionary)["trade_good"]))
	var bp := int((surf.market.get("price_mult_bp", {}) as Dictionary).get(g, ValleySurfaces.BP))
	return clampf(float(bp) / float(ValleySurfaces.BP), TOWN_BAND.x, TOWN_BAND.y)


static func glut_factor(glut: int) -> float:
	return maxf(GLUT_FLOOR, 1.0 / (1.0 + 0.35 * float(maxi(0, glut))))


## What the station's buyer would pay for `item` now ({} if they would not take it).
func quote(session: Object, slot: int, station: String, item: ItemModel) -> Dictionary:
	if item == null:
		return {}
	var fair := fair_value(item)
	var b := buyer_state(session, slot, station)
	var tf := town_factor(session, station)
	var bk := _sk_book(session)   # cloud SK: the slot's trade perks
	var gf := glut_factor(glut_seen(bk, slot, int(b["glut"])))
	# The town's prices are in the piece's worth already (W: fair is measured against town_cost), so not counted again.
	if is_town(station):       # the stuff in it is paid for whatever stands on his shelf; the glut is on the hours
		var made: Variant = item.craft_profile.get("w_station") if item.craft_profile is Dictionary else null
		var work := int((made as Dictionary).get("hours_cp", fair)) if made is Dictionary else fair
		gf = float(fair - work + roundi(float(work) * gf)) / float(maxi(1, fair))
	var price := maxi(1, int(round(float(fair) * gf * (sk_fx(session, slot, "smithing.sale_mult") if station == "forge" else 1.0))))  # cloud SK
	# Cloud W: a dish that has stood for days feeds less (TableRules.food_share), and the innkeeper pays for what it feeds.
	var share := TableRules.food_share(_ledger(session), item, _tick(session))
	if share < 1.0:
		price = maxi(1, int(round(float(price) * share)))
	# A piece worth more than his day's purse is not turned away for good: he offers the purse, if that is half its worth or more.
	var left := buyer_purse(session, station) - int(b["spent_cp"])
	var short := price > left and left * 2 >= price
	if short:
		price = left
	return {"fair": fair, "short": short, "town": snappedf(tf, 0.001), "glut": int(b["glut"]), "glut_factor": snappedf(gf, 0.001), "price": price,
		"purse_left": left,
		"sold_today": int((sales_by_slot.get(slot, {}) as Dictionary).get(station, 0)),
		"sales_cap": sales_cap(session, slot, station)}


## Cloud SK: the session's skill book if the valley registered one (never creates it: a session without the trees
## keeps every number the data's).
static func _sk_book(session: Object) -> SkillBook:
	var gs: Variant = session.get(&"game_session") if session != null else null
	return (gs as GameSession).get_subsystem(SkillBook.SUB_NAME) as SkillBook if gs is GameSession else null


## Cloud SK: pieces a buyer takes from `slot` a day: SALES_PER_DAY, more with the trade perk.
static func sales_cap_for(bk: SkillBook, slot: int) -> int:
	if bk == null or not bk.has_slot(slot):
		return SALES_PER_DAY
	return SALES_PER_DAY + roundi(bk.fx(slot, "trade.station_sales_add"))


## Cloud SK: the glut a buyer counts against `slot` (fewer with the trade perk; the town's glut itself is unchanged).
static func glut_seen(bk: SkillBook, slot: int, glut: int) -> int:
	if bk == null or not bk.has_slot(slot):
		return glut
	return int(floor(float(glut) * bk.fx(slot, "trade.glut_mult")))


## An item's fair value: what its inputs cost, scaled by its quality (0.35x botched .. 1.6x masterwork) and by
## what it is made of (the CraftProfile's value multiplier for forged work). Stored on the item when it is made.
static func fair_value(item: ItemModel) -> int:
	var prof: Dictionary = item.craft_profile if item.craft_profile is Dictionary else {}
	var w: Dictionary = prof.get("w_station", {}) if prof.get("w_station") is Dictionary else {}
	if w.has("fair_cp"):
		return int(w["fair_cp"])
	# Not made at a station (off somebody's boards, or a find): never more than those boards pay for it.
	return maxi(1, mini(int(round(float(prof.get("value_cp", 12)))), floori(float(GearCatalog.price_cp(item)) * ItemTrade.SHOP_PAYS)))


static func quality01(domain: String, prof: Dictionary) -> float:
	if domain == "alchemy":
		var pot := float(prof.get("potency", 0.0))
		return clampf(pot / 0.12, 0.0, 1.0)   # a village still's potions run 0.03..0.12 (potency_cap 0.6 is for rare reagents)
	var stats: Dictionary = prof.get("stats", {}) if prof.get("stats") is Dictionary else {}
	var q := float(stats.get("quality", prof.get("quality", 128)))
	return clampf(q / 255.0, 0.0, 1.0)


## Cloud W (spec P80): herbs are cheap and the brewer's hour and a half is most of a draught, yet only the herbs were paid
## for. At the bench the work is worth up to BREW_WORK_CP, by how near the brew comes to the best its recipe gives
## (BREW_CARE: the quality of a careless hand and of a careful one). Rough work earns none of it and still loses.
const BREW_WORK_CP := 30
const BREW_CARE := {"draught": Vector2(0.40, 0.48), "decoction": Vector2(0.64, 0.75)}
static var planted_unpaid := false      # tests: herbs alone are paid for, as before


static func brew_work_cp(station: String, recipe_id: String, q: float) -> int:
	if station != "bench" or planted_unpaid or not BREW_CARE.has(recipe_id):
		return 0
	var c: Vector2 = BREW_CARE[recipe_id]
	return roundi(BREW_WORK_CP * clampf((q - c.x) / (c.y - c.x), 0.0, 1.0))


static func value_from(domain: String, prof: Dictionary, cost_cp: int) -> int:
	var q := quality01(domain, prof)
	var mat := 1.0
	if domain == "forge":
		var stats: Dictionary = prof.get("stats", {}) if prof.get("stats") is Dictionary else {}
		mat = clampf(float(stats.get("value_mult", 0.85)) / 0.85, 0.8, 1.6)
	return maxi(1, int(round(float(cost_cp) * (0.35 + 1.25 * q) * mat)))


# ------------------------------------------------------------------ the commands

func handle(session: Object, cmd: GameCommand) -> Dictionary:
	var res: Dictionary
	match cmd.op:
		&"station_mode":
			res = _cmd_mode(session, cmd.slot, cmd.args)
		&"station_craft":
			res = _cmd_craft(session, cmd.slot, cmd.args)
		&"station_sell":
			res = _cmd_sell(session, cmd.slot, cmd.args)
		&"station_buy":
			res = _cmd_buy(session, cmd.slot, cmd.args)
		&"station_order":
			res = _cmd_order(session, cmd.slot, cmd.args)
		&"station_collect":
			res = _cmd_collect(session, cmd.slot, cmd.args)
		&"station_mend":
			res = _cmd_mend(session, cmd.slot, cmd.args)
		_:
			res = {"ok": false, "error": "unknown station op"}
	last_by_slot[cmd.slot] = res
	return res


## The station whose buyer takes items of `kind` ("" when no craft buyer in town does).
static func station_for_kind(kind: String) -> String:
	for st: String in STATION_SPECS.keys():
		if kind in ((STATION_SPECS[st] as Dictionary)["kinds"] as Array):
			return st
	return ""


## Sells `item_id` to `station`'s buyer by the walked stations' bounded rules (used by the Crafting page's sale too).
func sell_item(session: Object, slot: int, station: String, item_id: int) -> Dictionary:
	var res := _cmd_sell(session, slot, {"station": station, "item_id": item_id})
	last_by_slot[slot] = res
	return res


func _cmd_mode(session: Object, slot: int, a: Dictionary) -> Dictionary:
	var m := String(a.get("mode", "")).strip_edges().to_lower()
	if not (m in MODES):
		return {"ok": false, "error": "unknown mode", "mode": m}
	mode_by_slot[slot] = m
	return {"ok": true, "mode": m, "station": String(a.get("station", ""))}


func _cmd_craft(session: Object, slot: int, a: Dictionary) -> Dictionary:
	var station := String(a.get("station", ""))
	if not STATION_SPECS.has(station):
		return {"ok": false, "error": "unknown station"}
	var mode := String(a.get("mode", mode_of(session, slot)))
	if not (mode in MODES):
		mode = "simple"
	var recipe_id := String(a.get("recipe", String((RECIPES[station] as Array)[0]["id"])))
	var material_id := String(a.get("material", String((MATERIALS[station] as Array)[0]["id"])))
	if mode == "simple":
		# Simple: one choice. The first recipe and the plainest material, the process best for your skill.
		recipe_id = String((RECIPES[station] as Array)[0]["id"])
		material_id = String((MATERIALS[station] as Array)[0]["id"])
	if recipe_of(station, recipe_id).is_empty() or material_of(station, material_id).is_empty():
		return {"ok": false, "error": "unknown recipe or material"}
	if mode == "deep" or (mode == "standard" and station == "forge" and a.has("step")):
		return _deep(session, slot, station, recipe_id, material_id, a, mode)
	var proc_id := String(a.get("process", String((PROCESS_CHOICES[station] as Array)[0]["id"])))
	if mode == "simple" or process_of(station, proc_id).is_empty():
		proc_id = String((PROCESS_CHOICES[station] as Array)[0]["id"])
	var need := needs(station, recipe_id, material_id, proc_id)
	var take := forge_need(session, slot, station, need)   # cloud SK: fuel saved
	var short := shortfall(session, slot, take)
	if not short.is_empty():
		return {"ok": false, "error": "short", "short": short, "station": station}
	var timing := clampf(float(a.get("timing", 0.75)), 0.0, 1.0)
	var cost := town_cost(session, need)
	var made := _make(session, slot, station, recipe_id, material_id, proc_id, mode, {"timing": timing})
	if not bool(made.get("ok", false)):
		return made
	_take(session, slot, take)
	return _finish_made(session, slot, station, made, cost, mode, recipe_id, material_id)


## Builds the ledger spec for a recipe and makes the item. `hands`: {timing} (standard), {skill_override,
## quality_note} (deep). Does not take the materials.
func _make(session: Object, slot: int, station: String, recipe_id: String, material_id: String, proc_id: String,
		mode: String, hands: Dictionary) -> Dictionary:
	var spec_s: Dictionary = STATION_SPECS[station]
	var r := recipe_of(station, recipe_id)
	var m := material_of(station, material_id)
	var p := process_of(station, proc_id)
	var skill := hand_of(session, slot, station)   # cloud SK: the smithing tree's hand at the forge
	if mode == "standard" or (mode == "simple" and is_town(station)):   # the loom and the wheel: one press is steady work
		skill = 0.5 * skill + 0.5 * 100.0 * float(hands.get("timing", 0.75))
	if hands.has("skill_override"):
		skill = float(hands["skill_override"])
	skill = clampf(skill, 0.0, 100.0)
	var led := _ledger(session)
	if led == null:
		return {"ok": false, "error": "no item ledger"}
	if not led.is_slot_active(slot):
		led.on_join_slot(slot, 1000 + slot, 0)
	var origin := _origin(session, slot)
	var res: Dictionary
	match String(spec_s["domain"]):
		"town":
			res = _make_town(session, slot, station, r, m, p, skill, origin)
		"forge":
			var spec := _forge_spec(r, m, p, skill, origin)
			if hands.has("peak_c"):
				spec["measured"] = {"peak_c": float(hands["peak_c"])}
			res = led.submit_command(slot, "forge_item", spec)
		"cook":
			var inputs_c: Array = []
			var main_share := 1.0
			var extras: Array = m.get("extra", [])
			for e: Array in extras:
				main_share -= float(e[1])
			var goods: Dictionary = r.get("goods", {})
			var n_goods := 0
			for g: String in goods:
				n_goods += int(goods[g])
			for g2: String in goods:
				inputs_c.append({"ingredient": String(GOOD_INGREDIENT.get(g2, "grain.hardy")), "share": main_share * float(goods[g2]) / float(maxi(1, n_goods))})
			for e2: Array in extras:
				inputs_c.append({"ingredient": String(e2[0]), "share": float(e2[1])})
			var spec_c := {
				"template": String(r["template"]), "inputs": inputs_c, "station": String(spec_s["station"]),
				"hs": String(p.get("hs", spec_s["hs"])), "skill": skill, "station_present": true,
				"settlement": origin["settlement"], "biome": origin["biome"],
			}
			if origin["culture"] != "":
				spec_c["eater_culture"] = origin["culture"]
			if hands.has("core_temp_c"):
				spec_c["core_temp_c"] = float(hands["core_temp_c"])
			res = led.submit_command(slot, "cook_dish", spec_c)
		_:
			var inputs_a: Array = []
			for pr2: Array in (m["inputs"] as Array):
				inputs_a.append({"ingredient": String(pr2[0]), "share": float(pr2[1])})
			var af := _alchemy(session)
			var a_spec := {"base": String(r["base"]), "process": String(r["process"]), "delivery": "drink", "inputs": inputs_a,
				"station": String(spec_s["station"]), "skill": skill, "station_present": true,
				"settlement": origin["settlement"], "biome": origin["biome"]}
			if af != null:
				if not af.has_slot(slot):
					af.register_slot(slot, {"person_id": 1000 + slot})
				var proc_row: Dictionary = af.craft_data.alchemy_processes.get(String(r["process"]), {}) if af.craft_data != null else {}
				var hc: Array = proc_row.get("heat_c", [60, 90])
				var lo := float(hc[0])
				var hi := float(hc[1])
				var frac := float(p.get("temp_frac", 0.5))
				a_spec["mode"] = "deep" if mode == "deep" else ("standard" if mode == "standard" else "simple")
				a_spec["measured_temp_c"] = float(hands.get("measured_temp_c", lo + (hi - lo) * frac))
				a_spec["timing_score"] = float(hands.get("timing", 0.75))
				if mode == "simple":
					a_spec.erase("mode")
					a_spec["mode"] = "simple"
				res = af.brew_alchemy(slot, a_spec)
				if bool(res.get("ok", false)):
					# The brew's mode adjustment (temperature fit, timing) is the potion's potency: keep it on the item.
					var it: ItemModel = led.get_item(slot, int(res["item_id"]))
					if it != null:
						var pp: Dictionary = it.craft_profile.duplicate(true)
						pp["potency"] = float((res["profile"] as Dictionary).get("potency", pp.get("potency", 0.0)))
						# cloud SK: medicine.brew_potency_mult (tree_potency_mult), within the forge's potency cap.
						pp["potency"] = snappedf(minf(0.6, float(pp["potency"]) * tree_potency_mult(LoreSk.book(session), slot, station)), 0.001)
						pp["complexity_mode"] = mode
						it.craft_profile = pp
						res["profile"] = pp
			else:
				res = led.submit_command(slot, "brew_potion", a_spec)
	return res


## A piece off the loom or the wheel: the reserved craft mints it into the slot's ledger with its fibre, dye, clay or glaze,
## and it is called what a player would call it. A woven coat or cloak is the wearable thing itself, in its own colour.
func _make_town(session: Object, slot: int, station: String, r: Dictionary, m: Dictionary, p: Dictionary, skill: float, origin: Dictionary) -> Dictionary:
	var crafts := _commissions(session, slot)
	var led := _ledger(session)
	if crafts == null or crafts.item_ledger != led:
		return {"ok": false, "error": "no workshop"}
	var spec := {"biome": origin["biome"]}
	for part: Dictionary in [r, m, p]:
		spec.merge(part.get("spec", {}))
	if origin["culture"] != "":
		spec["culture"] = origin["culture"]
	var res := crafts.craft_reserved_item(slot, String(town_row(station)["craft"]), spec, {"skill": skill, "settlement": origin["settlement"]})
	if not bool(res.get("ok", false)):
		return res
	var it: ItemModel = res["item"]
	res.erase("item")
	var words := {"process": String(p["name"]), "material": String(m["name"])}
	var called := String(r["name"]).format(words)
	it.display_name = called.left(1).to_upper() + called.substr(1)
	it.crafted_tick = _tick(session)
	it.crafted_year = led.current_year
	if r.has("base"):
		it.base_id = String(r["base"])
	if r.has("cut"):
		it.craft_spec[GearCatalog.CUT_KEY] = String(r["cut"]).format(words)
	if r.has("kg"):
		it.weight_kg = float(r["kg"])
	if p.has("dye"):
		_dye(it, String(p["dye"]))
	led.call(&"_recompute_encumbrance", led.slot_state(slot))
	res["process"] = String(p["id"])
	res["display_name"] = it.display_name
	return res


## Lays a dye of the reserved crafts' own catalogue on a woven thing: its colour, how fast it holds, and the finer look of it.
static func _dye(it: ItemModel, dye: String) -> void:
	var row: Dictionary = EnchantingReservedCrafts.DYE_CATALOG[dye]
	it.parts["dye"] = dye
	it.craft_spec["dye"] = dye
	var prof: Dictionary = it.craft_profile
	prof["dye_id"] = dye
	prof["palette_hexes"] = (row["hexes"] as Array).duplicate()
	prof["colorfastness"] = float(row["fastness"])
	var stats: Dictionary = prof["stats"]
	stats["quality"] = mini(255, int(stats["quality"]) + roundi(float(row["prestige"]) * 0.6))


## What the ledger's forge is told to make: the recipe's piece of the material, worked by `skill` with the process.
static func _forge_spec(r: Dictionary, m: Dictionary, p: Dictionary, skill: float, origin: Dictionary) -> Dictionary:
	var spec_s: Dictionary = STATION_SPECS["forge"]
	var inputs: Array = []
	for pr: Array in (m["inputs"] as Array):
		inputs.append({"material": String(pr[0]), "share": float(pr[1])})
	var spec := {
		"base": String(r["base"]), "inputs": inputs,
		"process": {"hs": String(spec_s["hs"]), "bellows": true, "quench": String(p.get("quench", "q.oil")),
			"temper": String(p.get("temper", "t.straw")), "folds": 0, "skill": skill, "tool_q": 0.5,
			"station": String(spec_s["station"])},
		"station_present": true, "settlement": origin["settlement"], "biome": origin["biome"],
	}
	if origin["culture"] != "":
		spec["culture"] = origin["culture"]
	return spec


func _finish_made(session: Object, slot: int, station: String, made: Dictionary, cost: int, mode: String,
		recipe_id: String, material_id: String, extra: Dictionary = {}) -> Dictionary:
	var led := _ledger(session)
	var iid := int(made.get("item_id", 0))
	var it: ItemModel = led.get_item(slot, iid) if led != null else null
	if it == null:
		return {"ok": false, "error": "the made item is not in the ledger"}
	TableRules.stamp(it, _tick(session))     # a dish keeps from the hour it was cooked
	var domain := String((STATION_SPECS[station] as Dictionary)["domain"])
	var prof: Dictionary = it.craft_profile.duplicate(true)
	var q := quality01(domain, prof)
	var process_id := String(made.get("process", ""))
	var minutes := minutes_of(station, recipe_id, process_id)
	var fair := hand_work_cp(cost, minutes, q) if domain == "town" else value_from(domain, prof, cost) + brew_work_cp(station, recipe_id, q)
	prof["w_station"] = {"station": station, "mode": mode, "recipe": recipe_id, "material": material_id,
		"cost_cp": cost, "fair_cp": fair, "quality01_x1000": int(round(q * 1000.0))}
	if domain == "town":
		(prof["w_station"] as Dictionary).merge({"process": process_id, "hours_cp": hours_cp(minutes, q)})
	for k: String in extra:
		(prof["w_station"] as Dictionary)[k] = extra[k]
	it.craft_profile = prof
	var sk: Dictionary = skill_by_slot.get(slot, {})
	sk[station] = mini(SKILL_MAX, int(sk.get(station, SKILL_START)) + SKILL_PER_CRAFT)
	skill_by_slot[slot] = sk
	var mk: Dictionary = made_by_slot.get(slot, {})
	mk[station] = int(mk.get(station, 0)) + 1
	made_by_slot[slot] = mk
	_reconcile(session, slot)
	var label := String(recipe_of(station, recipe_id).get("label", "it"))
	_notice(session, slot, station, "You made %s at %s (%s, worth about %d copper)." % [label, String(STATION_SPECS[station]["title"]).to_lower(),
		_band_word(q), fair])
	return {"ok": true, "station": station, "mode": mode, "recipe": recipe_id, "material": material_id, "item_id": iid,
		"quality01": snappedf(q, 0.001), "fair_cp": fair, "cost_cp": cost, "display_name": it.display_name, "minutes": minutes}


# ------------------------------------------------------------------ deep: the hands-on loops

func _deep(session: Object, slot: int, station: String, recipe_id: String, material_id: String, a: Dictionary, mode := "deep") -> Dictionary:
	var step := String(a.get("step", "begin"))
	var d: Dictionary = deep_by_slot.get(slot, {})
	if step == "begin":
		if not d.is_empty():
			return {"ok": false, "error": "already working", "deep": d.duplicate(true)}
		var town_proc := process_of(station, String(a.get("process", ""))) if is_town(station) else {}
		if is_town(station) and town_proc.is_empty():
			town_proc = (PROCESS_CHOICES[station] as Array)[0]
		var need := needs(station, recipe_id, material_id, String(town_proc.get("id", "")))
		var take := forge_need(session, slot, station, need)   # cloud SK: fuel saved
		var short := shortfall(session, slot, take)
		if not short.is_empty():
			return {"ok": false, "error": "short", "short": short, "station": station}
		var cost := town_cost(session, need)
		d = {"station": station, "recipe": recipe_id, "material": material_id, "cost_cp": cost, "steps": 0}
		var proc := process_of(station, String(a.get("process", ""))) if mode == "standard" else {}
		if mode == "standard":
			if proc.is_empty():
				proc = (PROCESS_CHOICES[station] as Array)[0]
			d["mode"] = "standard"
			d["process"] = String(proc["id"])
		match station:
			"forge":
				var cc := _cc(session, slot)
				if cc == null:
					return {"ok": false, "error": "no hammer loop"}
				var m := material_of(station, material_id)
				var r := recipe_of(station, recipe_id)
				var st := cc.craft.start_forge_session(slot, {"material_id": String((m["inputs"] as Array)[0][0]), "base_id": String(r["base"]),
					"station_id": "st.forge", "heat_source_id": "hs.charcoal", "quench_id": String(proc.get("quench", "q.oil")), "temper_id": String(proc.get("temper", "t.straw")),
					"skill": hand_of(session, slot, station), "tool_q": 0.5, "bellows": true,
					"target_strikes": 5 + int(sk_fx(session, slot, "smithing.strikes_add"))}, _tick(session))  # cloud SK
				if not bool(st.get("ok", false)):
					cc.craft.forge_sessions_by_slot.erase(slot)
					return st
			"kitchen":
				var cc2 := _cc(session, slot)
				if cc2 == null:
					return {"ok": false, "error": "no cook loop"}
				var r2 := recipe_of(station, recipe_id)
				var tpl := String(r2["template"])
				var st2 := cc2.craft.start_cook_session(slot, {"template_id": tpl, "method_id": _method_of(session, tpl),
					"station_id": "st.kitchen", "heat_source_id": "hs.wood_fire", "skill": float(skill_of(slot, station))}, _tick(session))
				if not bool(st2.get("ok", false)):
					return st2
				var goods: Dictionary = r2.get("goods", {})
				for g: String in goods:
					cc2.craft.add_cook_ingredient(slot, String(GOOD_INGREDIENT.get(g, "grain.hardy")), 0.3)
				for e: Array in (material_of(station, material_id).get("extra", []) as Array):
					cc2.craft.add_cook_ingredient(slot, String(e[0]), float(e[1]))
			_ when is_town(station):
				var lp: Dictionary = town_row(station)["loop"]
				d.merge({"process": String(town_proc["id"]), "temp_c": float(lp["start"]), "lo_c": float(lp["lo"]), "hi_c": float(lp["hi"]), "stirs": 0, "good_stirs": 0})
			_:
				var af := _alchemy(session)
				var proc_row: Dictionary = af.craft_data.alchemy_processes.get(String(recipe_of(station, recipe_id)["process"]), {}) if af != null and af.craft_data != null else {}
				var hc: Array = proc_row.get("heat_c", [60, 90])
				d["lo_c"] = float(hc[0])
				d["hi_c"] = float(hc[1])
				d["temp_c"] = 20.0
				d["stirs"] = 0
				d["good_stirs"] = 0
		_take(session, slot, take)
		deep_by_slot[slot] = d
		_reconcile(session, slot)
		return {"ok": true, "step": "begin", "deep": d.duplicate(true), "telemetry": _telemetry(session, slot)}
	if d.is_empty() or String(d.get("station", "")) != station:
		return {"ok": false, "error": "nothing on the fire"}
	d["steps"] = int(d.get("steps", 0)) + 1
	var out: Dictionary
	match station:
		"forge":
			out = _deep_forge(session, slot, d, step, a)
		"kitchen":
			out = _deep_kitchen(session, slot, d, step)
		_ when is_town(station):
			out = _loop_step(session, slot, station, d, step)
		_:
			out = _deep_bench(session, slot, d, step)
	if bool(out.get("ok", false)) and not bool(out.get("finished", false)):
		out["telemetry"] = _telemetry(session, slot)
	return out


func _deep_forge(session: Object, slot: int, d: Dictionary, step: String, a: Dictionary) -> Dictionary:
	var cc := _cc(session, slot)
	var standard := String(d.get("mode", "deep")) == "standard"
	var dt := float(a.get("dt", 6.0 if step == "heat" else 1.0))
	if step in ["heat", "rest"] and (not is_finite(dt) or dt <= 0.0):
		return {"ok": false, "error": "bad time"}
	dt = minf(dt, ANVIL_DT_MAX_S)
	match step:
		"heat":
			return cc.craft.step_forge(slot, dt, "bellows")
		"rest":
			return cc.craft.step_forge(slot, dt, "anvil")
		"strike":
			if standard and forge_struck(session, slot):      # so many blows and the shape is there: no washing out a miss
				return {"ok": false, "error": "shape is there"}
			return cc.craft.hammer_strike(slot)
		"finish":
			var q := cc.craft.quench_and_finish(slot)
			if not bool(q.get("ok", false)):
				return q
			var res_item: Dictionary = q["item"]
			# The hammer loop's precision becomes the hands that made the ledger item (40 % practice, 60 % hammer).
			var hp := float(res_item.get("hammer_precision_score", 0.0))
			var eff := clampf(100.0 * (0.4 * hand_of(session, slot, "forge") / 100.0 + 0.6 * hp), 0.0, 100.0)
			var mode := "standard" if standard else "deep"
			var hands := {"timing": 1.0} if planted_deaf_hammer else {"timing": hp, "peak_c": _mean_heat(res_item.get("strikes", []))} if standard else {"skill_override": eff}
			var made := _make(session, slot, "forge", String(d["recipe"]), String(d["material"]), String(d.get("process", "oil")), mode, hands)
			deep_by_slot.erase(slot)
			if not bool(made.get("ok", false)):
				return made
			var fin := _finish_made(session, slot, "forge", made, int(d["cost_cp"]), mode, String(d["recipe"]), String(d["material"]),
				{"hammer_precision_x1000": int(round(hp * 1000.0)), "strikes": int(res_item.get("total_strikes", 0))})
			fin["finished"] = true
			fin["hammer"] = {"precision": hp, "grades": res_item.get("grade_counts", {}), "quality_u8": int(res_item.get("quality_u8", 0))}
			return fin
	return {"ok": false, "error": "unknown forge step"}


func _deep_kitchen(session: Object, slot: int, d: Dictionary, step: String) -> Dictionary:
	var cc := _cc(session, slot)
	match step:
		"heat":
			return cc.craft.step_cook(slot, 60.0, 0.72)
		"stir":
			return cc.craft.stir_pot(slot)
		"finish":
			var p := cc.craft.pull_dish(slot)
			if not bool(p.get("ok", false)):
				return p
			var dish: Dictionary = p["dish"]
			var qd := float(int(dish.get("quality_u8", 0))) / 255.0
			var eff := clampf(100.0 * (0.4 * float(skill_of(slot, "kitchen")) / 100.0 + 0.6 * qd), 0.0, 100.0)
			var hands := {"skill_override": eff}
			if String(dish.get("doneness", "")) == "underdone":
				hands["core_temp_c"] = 45.0
			elif bool(dish.get("charred", false)):
				hands["core_temp_c"] = 340.0        # past CraftProfile's "burnt" (1.4 x the top of a stew's 220 C): 160 came out as done
			var made := _make(session, slot, "kitchen", String(d["recipe"]), String(d["material"]), "steady", "deep", hands)
			deep_by_slot.erase(slot)
			if not bool(made.get("ok", false)):
				return made
			var fin := _finish_made(session, slot, "kitchen", made, int(d["cost_cp"]), "deep", String(d["recipe"]), String(d["material"]),
				{"doneness": String(dish.get("doneness", "")), "pot_quality_u8": int(dish.get("quality_u8", 0))})
			fin["finished"] = true
			return fin
	return {"ok": false, "error": "unknown kitchen step"}


func _deep_bench(session: Object, slot: int, d: Dictionary, step: String) -> Dictionary:
	var lo := float(d["lo_c"])
	var hi := float(d["hi_c"])
	match step:
		"warm":
			d["temp_c"] = minf(float(d["temp_c"]) + 25.0, 400.0)
		"cool":
			d["temp_c"] = maxf(float(d["temp_c"]) - 10.0, 20.0)
		"stir":
			d["stirs"] = int(d["stirs"]) + 1
			var t := float(d["temp_c"])
			if t >= lo and t <= hi:
				d["good_stirs"] = int(d["good_stirs"]) + 1
		"finish":
			var timing := clampf(float(d["good_stirs"]) / 3.0, 0.0, 1.0) * clampf(1.0 - 0.15 * maxf(0.0, float(int(d["stirs"]) - int(d["good_stirs"]))), 0.3, 1.0)
			var made := _make(session, slot, "bench", String(d["recipe"]), String(d["material"]), "gentle", "deep",
				{"measured_temp_c": float(d["temp_c"]), "timing": timing})
			if not bool(made.get("ok", false)):
				# An underheated alembic spoils nothing yet: the reagents stay in the still; warm it and try again.
				return made
			deep_by_slot.erase(slot)
			var fin := _finish_made(session, slot, "bench", made, int(d["cost_cp"]), "deep", String(d["recipe"]), String(d["material"]),
				{"temp_c": int(round(float(d["temp_c"]))), "timing_x1000": int(round(timing * 1000.0))})
			fin["finished"] = true
			return fin
		_:
			return {"ok": false, "error": "unknown bench step"}
	deep_by_slot[slot] = d
	return {"ok": true, "step": step, "temp_c": float(d["temp_c"]), "in_window": float(d["temp_c"]) >= lo and float(d["temp_c"]) <= hi}


## A step at the loom or the wheel: the measure (thread or wheel) is brought up or down, a pass taken at it counts as good
## when it lies between its marks, and every pass slips it. As many good passes as the data asks is work done as well as it
## can be; crooked ones spoil it, and what is not woven is not there.
func _loop_step(session: Object, slot: int, station: String, d: Dictionary, step: String) -> Dictionary:
	var lp: Dictionary = town_row(station)["loop"]
	var v := float(d["temp_c"])
	var fits := v >= float(d["lo_c"]) and v <= float(d["hi_c"])
	match step:
		"up":
			v = minf(v + float(lp["up"]), 100.0)
		"down":
			v = maxf(v - float(lp["down"]), 0.0)
		"act":
			d["stirs"] = int(d["stirs"]) + 1
			d["good_stirs"] = int(d["good_stirs"]) + int(fits)
			v = maxf(v - float(lp["slip"]), 0.0)
		"finish":
			if int(d["stirs"]) == 0:
				return {"ok": false, "error": "nothing worked"}
			var timing := clampf(float(d["good_stirs"]) / float(lp["need"]), 0.0, 1.0) * clampf(1.0 - 0.15 * float(int(d["stirs"]) - int(d["good_stirs"])), 0.3, 1.0)
			var made := _make(session, slot, station, String(d["recipe"]), String(d["material"]), String(d["process"]), "deep",
				{"skill_override": 100.0 * (0.4 * hand_of(session, slot, station) / 100.0 + 0.6 * timing)})
			if not bool(made.get("ok", false)):
				return made
			deep_by_slot.erase(slot)
			var fin := _finish_made(session, slot, station, made, int(d["cost_cp"]), "deep", String(d["recipe"]), String(d["material"]),
				{"timing_x1000": int(round(timing * 1000.0))})
			fin["finished"] = true
			return fin
		_:
			return {"ok": false, "error": "unknown step"}
	d["temp_c"] = v
	deep_by_slot[slot] = d
	return {"ok": true, "step": step, "fits": fits}


## True once the open forge work has had its blows.
func forge_struck(session: Object, slot: int) -> bool:
	var t := _telemetry(session, slot)
	return t.has("target") and int(t["strikes"]) >= int(t["target"])


## The iron's mean heat over its blows: what it was worked at.
static func _mean_heat(strikes: Array) -> float:
	var sum := 0.0
	for s: Dictionary in strikes:
		sum += float(s.get("billet_temp_c", 0.0))
	return sum / float(maxi(1, strikes.size()))


## The open loop's live numbers for the card: forge {temp, window, gauge, strikes}, kitchen {pot, doneness},
## bench {temp, window, good stirs}.
func _telemetry(session: Object, slot: int) -> Dictionary:
	var d: Dictionary = deep_by_slot.get(slot, {})
	if d.is_empty():
		return {}
	match String(d["station"]):
		"forge":
			var fs := _cc(session, slot).craft.get_forge_session(slot)
			return {"temp_c": int(round(float(fs.get("billet_temp_c", 0.0)))), "lo_c": int(fs.get("work_c_lo", 0)), "hi_c": int(fs.get("work_c_hi", 0)),
				"gauge": snappedf(float(fs.get("gauge_pos", 0.0)), 0.01), "strikes": (fs.get("strikes", []) as Array).size(), "target": int(fs.get("target_strikes", 5)),
				"billet_temp_c": float(fs.get("billet_temp_c", 25.0)), "source_max_c": float(fs.get("source_max_c", 1100.0)),
				"optimal_c": float(fs.get("optimal_c", 1000.0)), "gauge_phase": float(fs.get("gauge_phase", 0.0)), "gauge_speed": float(fs.get("gauge_speed", 1.25))}
		"kitchen":
			var ks := _cc(session, slot).craft.get_cook_session(slot)
			return {"pot_c": int(round(float(ks.get("pot_temp_c", 0.0)))), "done": snappedf(float(ks.get("doneness_progress", 0.0)), 0.01), "stirs": int(ks.get("stir_count", 0))}
	return {"temp_c": int(round(float(d["temp_c"]))), "lo_c": int(d["lo_c"]), "hi_c": int(d["hi_c"]), "good_stirs": int(d["good_stirs"]), "stirs": int(d["stirs"])}   # the still, the loom and the wheel


func telemetry(session: Object, slot: int) -> Dictionary:
	return _telemetry(session, slot)


# ------------------------------------------------------------------ selling and buying

## The slot's most valuable piece of a station's trade that it made and still holds ({} if none).
func best_piece(session: Object, slot: int, station: String) -> ItemModel:
	var led := _ledger(session)
	if led == null or not led.is_slot_active(slot):
		return null
	var kinds: Array = (STATION_SPECS[station] as Dictionary)["kinds"]
	var equipped := {}
	var eq: Variant = led.slot_state(slot).get("equipment", {})
	if eq is Dictionary:
		for k: Variant in (eq as Dictionary):
			equipped[int((eq as Dictionary)[k])] = true
	var best: ItemModel = null
	var best_v := -1
	for it: ItemModel in led.list_items(slot):
		if equipped.has(it.item_id) or not (String(it.template_kind) in kinds):
			continue
		var w: Variant = it.craft_profile.get("w_station") if it.craft_profile is Dictionary else null
		if not (w is Dictionary) or String((w as Dictionary).get("station", "")) != station or String((w as Dictionary).get("mode", "")) == "ordered":
			continue
		if TableRules.spoilt(led, it, _tick(session)):
			continue
		var v := fair_value(it)
		if v > best_v or (v == best_v and best != null and it.item_id < best.item_id):
			best_v = v
			best = it
	return best


## cloud SK act (smithing.act_melt): the poorest metal weapon or shield he carries and does not wear, for the melt (null:
## none). Stolen things and other people's are not for his hammer.
func scrap_piece(session: Object, slot: int) -> ItemModel:
	var led := _ledger(session)
	if led == null or not led.is_slot_active(slot) or sk_fx(session, slot, "smithing.act_melt") < 1.0:
		return null
	var on: Array = (led.slot_state(slot).get("equipment", {}) as Dictionary).values().map(func(x: Variant) -> int: return int(x))
	var best: ItemModel = null
	for it: ItemModel in led.list_items(slot):
		if GearCatalog.kind(it) != &"weapon" or on.has(it.item_id) or led.is_away(slot, it.item_id) or it.is_stolen() \
				or not GearCatalog.tier_of(it) in ["iron", "steel", "bronze"]:
			continue
		if best == null or fair_value(it) < fair_value(best) or (fair_value(it) == fair_value(best) and it.item_id < best.item_id):
			best = it
	return best


## Broken up in the fire: the piece is gone, and its iron is his (MELT_IRON), for a sack of his charcoal.
const MELT_IRON := 1

func _melt(session: Object, slot: int) -> Dictionary:
	var it := scrap_piece(session, slot)
	if it == null:
		return {"ok": false, "error": "nothing to melt"}
	var need := {"goods": {"timber": 1}, "flora": {}}
	var short := shortfall(session, slot, need)
	if not short.is_empty():
		return {"ok": false, "error": "short", "short": short}
	_take(session, slot, need)
	_remove_item(_ledger(session), slot, it.item_id)
	_surfaces(session).credit_goods(slot, &"iron", MELT_IRON)
	_reconcile(session, slot)
	return {"ok": true, "station": "forge", "melted": it.display_name, "melted_id": it.item_id, "iron": MELT_IRON}


func _cmd_sell(session: Object, slot: int, a: Dictionary) -> Dictionary:
	var station := String(a.get("station", ""))
	if bool(a.get("melt", false)) and station == "forge":
		return _melt(session, slot)              # cloud SK act: not to the buyer, into the fire
	if not STATION_SPECS.has(station):
		return {"ok": false, "error": "unknown station"}
	var led := _ledger(session)
	var it: ItemModel = null
	if int(a.get("item_id", 0)) != 0 and led != null:
		it = led.get_item(slot, int(a["item_id"]))
	else:
		it = best_piece(session, slot, station)
	if it == null:
		return {"ok": false, "error": "nothing to sell"}
	var kinds: Array = (STATION_SPECS[station] as Dictionary)["kinds"]
	if not (String(it.template_kind) in kinds):
		return {"ok": false, "error": "not this buyer's trade"}
	if it.is_stolen():
		return {"ok": false, "error": "stolen"}
	if TableRules.spoilt(led, it, _tick(session)):
		return {"ok": false, "error": "spoilt"}
	var q := quote(session, slot, station, it)
	var loose := planted_loose_cap and is_town(station)
	if int(q["sold_today"]) >= sales_cap(session, slot, station) and not loose:  # cloud SK: SALES_PER_DAY + the trade and smithing trees'
		return {"ok": false, "error": "day cap", "quote": q}
	if int(q["price"]) > int(q["purse_left"]) and not loose:
		return {"ok": false, "error": "buyer purse", "quote": q}
	var price := int(q["price"])
	_remove_item(led, slot, it.item_id)
	var surf := _surfaces(session)
	surf.credit_coin(slot, price)
	var sk := str(_settlement(session, slot))
	var town: Dictionary = buyers.get(sk, {})
	var b: Dictionary = town.get(station, {"glut": 0, "spent_cp": 0, "day": _day(session)})
	b["glut"] = int(b["glut"]) + 1
	b["spent_cp"] = int(b["spent_cp"]) + price
	town[station] = b
	buyers[sk] = town
	var sales: Dictionary = sales_by_slot.get(slot, {})
	sales[station] = int(sales.get(station, 0)) + 1
	sales_by_slot[slot] = sales
	_reconcile(session, slot)
	_notice(session, slot, station, "%s bought your %s for %d copper." % [String(STATION_SPECS[station]["buyer"]).capitalize(), it.display_name, price])
	return {"ok": true, "station": station, "sold_item_id": it.item_id, "price_cp": price, "quote": q,
		"glut_after": int(b["glut"]), "purse_left": buyer_purse(session, station) - int(b["spent_cp"])}


func _cmd_buy(session: Object, slot: int, a: Dictionary) -> Dictionary:
	var station := String(a.get("station", ""))
	if not SUPPLY.has(station):
		return {"ok": false, "error": "nothing for sale here"}
	var left := supply_left_today(session, slot, station)
	if left <= 0 or buyer_full(session, slot, station):
		return {"ok": false, "error": "day cap"}
	var price := supply_price(session, station)
	var surf := _surfaces(session)
	if surf == null or surf.coin_of(slot) < price:
		return {"ok": false, "error": "short of coin", "price_cp": price}
	var sup: Dictionary = SUPPLY[station]
	var led := _ledger(session)
	if not (sup.get("flora", {}) as Dictionary).is_empty() and (led == null or not led.is_slot_active(slot)):
		return {"ok": false, "error": "no item ledger"}
	surf.credit_coin(slot, -price)
	for g: String in (sup.get("goods", {}) as Dictionary):
		surf.credit_goods(slot, StringName(g), int(sup["goods"][g]))
	for f: String in (sup.get("flora", {}) as Dictionary):
		add_flora(session, slot, f, int(sup["flora"][f]), SRC_BENCH)
	var bb: Dictionary = bought_by_slot.get(slot, {})
	bb[station] = int(bb.get(station, 0)) + 1
	bought_by_slot[slot] = bb
	_reconcile(session, slot)
	return {"ok": true, "station": station, "price_cp": price, "left_today": left - 1, "lot": String(sup["label"])}


## A keeper's lot at this town's prices plus SUPPLY_MARKUP.
func supply_price(session: Object, station: String) -> int:
	var sup: Dictionary = SUPPLY[station]
	var c := float(town_cost(session, {"goods": sup.get("goods", {}), "flora": {}})) if not (sup.get("goods", {}) as Dictionary).is_empty() else 0.0
	for f: String in (sup.get("flora", {}) as Dictionary):
		c += float(FLORA_COST_CP * int(sup["flora"][f])) * town_factor(session, station)
	return maxi(1, int(round(c * SUPPLY_MARKUP)))


## True when the station's buyer takes no more of the slot's work today: the day's sales are made, or the buyer's
## day purse cannot pay for another lot's worth of work. Then the keeper sells no more stock today (audit 1 round 2).
func buyer_full(session: Object, slot: int, station: String) -> bool:
	_roll_day(session, slot)
	if int((sales_by_slot.get(slot, {}) as Dictionary).get(station, 0)) >= SALES_PER_DAY:
		return true
	var b := buyer_state(session, slot, station)
	return buyer_purse(session, station) - int(b["spent_cp"]) < supply_price(session, station)


func supply_left_today(session: Object, slot: int, station: String) -> int:
	_roll_day(session, slot)
	return int((SUPPLY[station] as Dictionary)["per_day"]) - int((bought_by_slot.get(slot, {}) as Dictionary).get(station, 0))


# ------------------------------------------------------------------ ordering from the smith

static func orders_doc() -> Dictionary:
	var d: Variant = DataRoot.load_json(ORDERS_DATA)
	return d if d is Dictionary else {}


static func order_quality(id: String) -> Dictionary:
	for q: Dictionary in orders_doc().get("qualities", []):
		if String(q["id"]) == id:
			return q
	return {}


static func _commissions(session: Object, slot: int) -> EnchantingReservedCrafts:
	var m13: Variant = session.get(&"m13_session") if session != null else null
	var c: EnchantingReservedCrafts = (m13 as M13Session).crafts if m13 is M13Session else null
	return c if c != null and c.active_slots().has(slot) else null


## The slot's orders at the forge of the town it is in, not yet fetched: [{commission_id, spec, due_cp, ready_tick, ...}].
func orders_of(session: Object, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cm := _commissions(session, slot)
	if cm == null:
		return out
	for c: Dictionary in cm.open_commissions(slot, String(smith_here(session, slot)["key"])):
		if int(c.get("settlement_id", 0)) == _settlement(session, slot):
			out.append(c)
	return out


## Minutes until an order is ready (0: it waits).
static func order_wait(session: Object, order: Dictionary) -> int:
	return maxi(0, int(order["ready_tick"]) - _tick(session))


## Why the smith takes no order now ("" when he does): away | full.
func order_refusal(session: Object, slot: int) -> String:
	if keeper_on_levy(session, "forge"):
		return "away"
	return "full" if orders_of(session, slot).size() >= int(orders_doc()["most_waiting"]) else ""


## The piece as the smith makes it, not yet anybody's: the ledger's own forge rule with his hand. null when it cannot be.
func _ordered_piece(session: Object, slot: int, recipe_id: String, quality_id: String, cost_cp: int, called := "") -> ItemModel:
	var doc := orders_doc()
	var r := recipe_of("forge", recipe_id)
	var q := order_quality(quality_id)
	var led := _ledger(session)
	if r.is_empty() or q.is_empty() or led == null or led.data == null or not led.is_slot_active(slot):
		return null
	var origin := _origin(session, slot)
	var spec := _forge_spec(r, material_of("forge", String(doc["material"])), process_of("forge", String(doc["process"])), float(q["skill"]), origin)
	var prof := CraftProfile.derive_forge(led.data, spec)
	if not bool(prof.get("ok", false)):
		return null
	var maker := smith_here(session, slot, called)
	var me := int(led.slot_state(slot).get("person_id", 0))
	var it := ItemModel.create_forged(led.data, 0, spec, prof, {"maker_id": int(maker["maker_id"]), "maker_name": String(maker["name"]),
		"origin_settlement": origin["settlement"], "origin_biome": origin["biome"], "year": led.current_year, "tick": _tick(session),
		"owner_of_record": me, "holder_id": me})
	var pr: Dictionary = it.craft_profile
	pr["w_station"] = {"station": "forge", "mode": "ordered", "recipe": recipe_id, "material": String(doc["material"]), "cost_cp": cost_cp,
		"fair_cp": value_from("forge", prof, cost_cp), "quality01_x1000": int(round(quality01("forge", prof) * 1000.0))}
	return it


## What the smith asks for a piece now: {price_cp, deposit_cp, due_cp, days, cost_cp}, {} when it cannot be made.
func order_quote(session: Object, slot: int, recipe_id: String, quality_id: String) -> Dictionary:
	var doc := orders_doc()
	var need := needs("forge", recipe_id, String(doc["material"]))
	var cost := town_cost(session, need)
	var it := _ordered_piece(session, slot, recipe_id, quality_id, cost)
	if it == null:
		return {}
	var q := order_quality(quality_id)
	var price := ceili(maxf(maxf(float(fair_value(it)), float(cost) * SUPPLY_MARKUP) * float(q["markup"]), float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_ASKS))
	var dep := ceili(float(price) * float(doc["deposit_share"]))
	return {"price_cp": price, "deposit_cp": dep, "due_cp": price - dep, "days": int(q["days"]), "cost_cp": cost}


func _cmd_order(session: Object, slot: int, a: Dictionary) -> Dictionary:
	if String(a.get("station", "")) != "forge":
		return {"ok": false, "error": "nobody takes orders here"}
	var cm := _commissions(session, slot)
	if cm == null:
		return {"ok": false, "error": "no order book"}
	var why := order_refusal(session, slot)
	if why != "":
		return {"ok": false, "error": why}
	var recipe_id := String(a.get("recipe", ""))
	var quality_id := String(a.get("quality", ""))
	var q := order_quote(session, slot, recipe_id, quality_id)
	if q.is_empty():
		return {"ok": false, "error": "unknown piece or quality"}
	var surf := _surfaces(session)
	if surf == null or surf.coin_of(slot) < int(q["deposit_cp"]):
		return {"ok": false, "error": "short of coin", "price_cp": int(q["deposit_cp"])}
	surf.credit_coin(slot, -int(q["deposit_cp"]))
	var maker := smith_here(session, slot, String(a.get("smith", "")))
	var now := _tick(session)
	var cid := cm.open_commission(slot, {"master_id": String(maker["key"]), "master_name": String(maker["name"]), "guild": String(maker["guild"]),
		"settlement": String(session.call(&"settlement_name", _settlement(session, slot))), "settlement_id": _settlement(session, slot), "culture": String(_origin(session, slot)["culture"]),
		"craft": "smithing", "spec": {"recipe": recipe_id, "quality": quality_id}, "inscription": "",
		"fee_paid": int(q["deposit_cp"]), "due_cp": int(q["due_cp"]), "cost_cp": int(q["cost_cp"]),
		"placed_tick": now, "ready_tick": now + int(q["days"]) * TICKS_PER_DAY})
	_reconcile(session, slot)
	q.merge({"ok": true, "order_id": cid, "recipe": recipe_id, "quality": quality_id})
	return q


func _cmd_collect(session: Object, slot: int, a: Dictionary) -> Dictionary:
	var order: Dictionary = {}
	for o: Dictionary in orders_of(session, slot):
		if int(o["commission_id"]) == int(a.get("order_id", 0)):
			order = o
	if String(a.get("station", "")) != "forge" or order.is_empty():
		return {"ok": false, "error": "no such order"}
	if order_wait(session, order) > 0:
		return {"ok": false, "error": "not ready", "minutes": order_wait(session, order)}
	var due := int(order.get("due_cp", 0))
	var surf := _surfaces(session)
	if surf == null or surf.coin_of(slot) < due:
		return {"ok": false, "error": "short of coin", "price_cp": due}
	var sp: Dictionary = order["spec"]
	var it := _ordered_piece(session, slot, String(sp["recipe"]), String(sp["quality"]), int(order["cost_cp"]), String(order.get("master_name", "")))
	if it == null:
		return {"ok": false, "error": "the piece cannot be made"}
	surf.credit_coin(slot, -due)
	var iid := int(_ledger(session).add_item(slot, it).get("item_id", 0))
	_commissions(session, slot).close_commission(slot, int(order["commission_id"]), iid)
	_reconcile(session, slot)
	return {"ok": true, "station": "forge", "ordered": true, "order_id": int(order["commission_id"]), "item_id": iid, "paid_cp": due,
		"display_name": it.display_name, "recipe": String(sp["recipe"]), "band": _band_word(quality01("forge", it.craft_profile))}


# ------------------------------------------------------------------ mending worn gear (MendRules)

## What the slot carries that wants mending, the worst first.
func mendable(session: Object, slot: int) -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	var led := _ledger(session)
	if led != null and led.is_slot_active(slot):
		out.assign(led.list_items(slot).filter(func(i: ItemModel) -> bool: return MendRules.wants_mending(i)))
		out.sort_custom(func(a: ItemModel, b: ItemModel) -> bool:
			var x := MendRules.share_left(a)
			var y := MendRules.share_left(b)
			return x < y if not is_equal_approx(x, y) else a.item_id < b.item_id)
	return out


## What mending `it` takes: {slips, bars (to cut now), have, reach 0..1, can_self, smith_cp, broken}.
func mend_quote(session: Object, slot: int, it: ItemModel) -> Dictionary:
	var per_bar := int(MendRules.doc()["slips_per_bar"])
	var n := MendRules.slips_for(it)
	var have := int(slips_by_slot.get(slot, 0))
	var reach := MendRules.reach_of(hand_of(session, slot, "forge"))
	return {"slips": n, "have": have, "bars": ceili(float(maxi(0, n - have)) / float(per_bar)), "reach": reach, "broken": MendRules.broken(it),
		"can_self": not MendRules.broken(it) and (MendRules.share_left(it) + 0.005 < reach or MendRules.eaten(it)),
		"smith_cp": MendRules.smith_price(it, float(town_cost(session, {"goods": {"iron": 1}, "flora": {}})) / float(per_bar))}


func _cmd_mend(session: Object, slot: int, a: Dictionary) -> Dictionary:
	var led := _ledger(session)
	var it: ItemModel = led.get_item(slot, int(a.get("item_id", 0))) if led != null and led.is_slot_active(slot) else null
	if String(a.get("station", "")) != "forge" or it == null or led.is_away(slot, it.item_id) or not MendRules.wants_mending(it):
		return {"ok": false, "error": "nothing to mend"}
	var by_smith := String(a.get("by", "self")) == "smith"
	var q := mend_quote(session, slot, it)
	var surf := _surfaces(session)
	var args := {"item_id": it.item_id, "settlement": _origin(session, slot)["settlement"]}
	if by_smith:
		if keeper_on_levy(session, "forge"):
			return {"ok": false, "error": "away"}
		if surf == null or surf.coin_of(slot) < int(q["smith_cp"]):
			return {"ok": false, "error": "short of coin", "price_cp": int(q["smith_cp"])}
		var maker := smith_here(session, slot, String(a.get("smith", "")))
		args.merge({"smith_id": int(maker["maker_id"]), "smith_name": String(maker["name"]), "remake": true})
	else:
		if not bool(q["can_self"]):
			return {"ok": false, "error": "broken" if bool(q["broken"]) else "good enough"}
		var short := shortfall(session, slot, {"goods": {"iron": int(q["bars"])}, "flora": {}})
		if not short.is_empty():
			return {"ok": false, "error": "short", "short": short, "station": "forge"}
		args["reach"] = float(q["reach"])
	var from := MendRules.share_left(it)
	led.current_tick = _tick(session)
	var r := led.submit_command(slot, "repair_item", args)
	if not bool(r.get("ok", false)):
		return r
	var paid := 0
	if by_smith:
		paid = int(q["smith_cp"])
		if not planted_free_mend:
			surf.credit_coin(slot, -paid)
	else:
		surf.credit_goods(slot, &"iron", -int(q["bars"]))
		slips_by_slot[slot] = int(q["have"]) + int(q["bars"]) * int(MendRules.doc()["slips_per_bar"]) - int(q["slips"])
		var sk: Dictionary = skill_by_slot.get(slot, {})
		sk["forge"] = mini(SKILL_MAX, int(sk.get("forge", SKILL_START)) + 1)      # half a piece's practice
		skill_by_slot[slot] = sk
	_reconcile(session, slot)
	return {"ok": true, "station": "forge", "mended": true, "by": "smith" if by_smith else "self", "item_id": it.item_id, "display_name": it.display_name,
		"from": snappedf(from, 0.001), "to": snappedf(MendRules.share_left(it), 0.001), "paid_cp": paid, "bars": 0 if by_smith else int(q["bars"]),
		"slips_left": int(slips_by_slot.get(slot, 0)), "minutes": int(MendRules.doc()["minutes"])}


# ------------------------------------------------------------------ helpers

func _take(session: Object, slot: int, need: Dictionary) -> void:
	var surf := _surfaces(session)
	for g: String in (need.get("goods", {}) as Dictionary):
		surf.credit_goods(slot, StringName(g), -int(need["goods"][g]))
	for f: String in (need.get("flora", {}) as Dictionary):
		take_flora(session, slot, f, int(need["flora"][f]))


## True when the ledger goods `id` answer to the recipe's flora word `f` (herbs: `herbs` and every `herb.*`).
static func is_flora_of(f: String, id: String) -> bool:
	return id == f or (FLORA_PREFIX.has(f) and id.begins_with(String(FLORA_PREFIX[f])))


## How much of the flora `f` the slot carries: ItemLedger goods on the body (the one count).
static func flora_count(session: Object, slot: int, f: String) -> int:
	var led := _ledger(session)
	if led == null or not led.is_slot_active(slot):
		return 0
	var n := 0
	for r: Dictionary in led.goods_rows(slot):
		if is_flora_of(f, String(r.get("id", ""))):
			n += int(r.get("count", 0))
	return n


## Takes `n` of the flora `f` out of the ledger: the plain stacks first, then the botany stacks by id; within an id
## honest before stolen, oldest first (ItemLedger.take_goods). Returns the rows taken.
static func take_flora(session: Object, slot: int, f: String, n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var led := _ledger(session)
	if led == null or n <= 0:
		return out
	var ids: Array[String] = []
	for r: Dictionary in led.goods_rows(slot):
		var id := String(r.get("id", ""))
		if is_flora_of(f, id) and not ids.has(id):
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return (a == f) if (a == f) != (b == f) else a < b)
	var rem := n
	for id: String in ids:
		if rem <= 0:
			break
		for row: Dictionary in led.take_goods(slot, id, rem):
			rem -= int(row.get("count", 0))
			out.append(row)
	return out


## Puts `n` picked (or bought) flora `id` into the slot's ledger as goods, marked with the tick it was picked.
## Returns the count placed (0 when the slot has no ledger).
static func add_flora(session: Object, slot: int, id: String, n: int, src: String = SRC_GATHER) -> int:
	var led := _ledger(session)
	if led == null or not led.is_slot_active(slot):
		return 0
	return led.add_goods(slot, id, n, {"unit_kg": float(HEAVY_FLORA.get(id, FLORA_UNIT_KG)), "fresh_tick": _tick(session), "src": src})


## Old saves: the walked forage's picks were counted in the gather sim's slot records (`items`). Moves them into the
## ledger once and takes them out of `items` (the gather sim keeps no second count). Returns the count moved.
static func migrate_gather_flora(session: Object, slot: int, items: Dictionary) -> int:
	var led := _ledger(session)
	if led == null or not led.is_slot_active(slot):
		return 0
	var moved := 0
	for id: String in FORAGE_FLORA:
		var q := int(items.get(id, 0))
		if q > 0:
			moved += add_flora(session, slot, id, q, SRC_GATHER)
		items.erase(id)
	return moved


static func _remove_item(led: ItemLedger, slot: int, item_id: int) -> void:
	var st := led.slot_state(slot)
	var conts: Variant = st.get("containers", {})
	if conts is Dictionary:
		for ck: Variant in (conts as Dictionary):
			var c_v: Variant = (conts as Dictionary)[ck]
			if c_v is Dictionary and (c_v as Dictionary).get("items") is Array:
				((c_v as Dictionary)["items"] as Array).erase(item_id)
	(st.get("items", {}) as Dictionary).erase(item_id)
	led.call(&"_recompute_encumbrance", st)


func _roll_day(session: Object, slot: int) -> void:
	var day := _day(session)
	if int(day_by_slot.get(slot, -1)) != day:
		day_by_slot[slot] = day
		sales_by_slot[slot] = {}
		bought_by_slot[slot] = {}
	var sk := str(_settlement(session, slot))
	var town: Dictionary = buyers.get(sk, {})
	for st: String in town:
		var b: Dictionary = town[st]
		var gone := day - int(b.get("day", day))
		if gone > 0:
			b["glut"] = maxi(0, int(b["glut"]) - GLUT_DECAY_PER_DAY * gone)
			b["spent_cp"] = 0
			b["day"] = day


static func _band_word(q: float) -> String:
	if q >= 0.8:
		return "masterwork"
	if q >= 0.65:
		return "fine work"
	if q >= 0.45:
		return "sound work"
	if q >= 0.3:
		return "rough work"
	return "botched"


func _notice(session: Object, slot: int, station: String, line: String) -> void:
	var nf: Variant = session.get(&"notice_feed")
	if nf == null:
		return
	if not nf.call(&"has_slot", slot):
		nf.call(&"register_slot", slot)
	var sid := _settlement(session, slot)
	# A notice the world has no event for (NoticeFeed.push_notice): on screen, in the journal, on the town's board.
	nf.call(&"push_notice", slot, "event.CraftWork", {"tick": _tick(session), "settlement_id": sid, "player_caused": true,
		"importance": 0.4, "station_id": "craft_" + station, "text": line})


func _method_of(session: Object, tpl: String) -> String:
	var led := _ledger(session)
	if led != null and led.data != null:
		var row: Dictionary = led.data.dish_templates.get(tpl, {})
		return String(row.get("method", "cook.boil")).split("|")[0]
	return "cook.boil"


func _origin(session: Object, slot: int) -> Dictionary:
	var sid := _settlement(session, slot)
	var name := String(session.call(&"recorded_name", sid)) if session.has_method(&"recorded_name") else ""
	var biome := String(session.call(&"active_hamlet_biome")) if session.has_method(&"active_hamlet_biome") else "fen"
	var cul := String(session.call(&"settlement_culture", sid)) if session.has_method(&"settlement_culture") else ""
	var led := _ledger(session)
	if cul != "" and led != null and led.data != null and not led.data.cuisines.has(cul):
		cul = ""
	return {"settlement": name, "biome": biome if biome != "" else "fen", "culture": cul}


static func _overrides(session: Object) -> Dictionary:
	var gs: Variant = session.get(&"game_session") if session != null else null
	if gs is GameSession and (gs as GameSession).config_overrides is Dictionary:
		return (gs as GameSession).config_overrides
	return {}


static func _surfaces(session: Object) -> ValleySurfaces:
	var s: Variant = session.get(&"surfaces") if session != null else null
	return s as ValleySurfaces if s is ValleySurfaces else null


static func _ledger(session: Object) -> ItemLedger:
	var m9: Variant = session.get(&"m9_world") if session != null else null
	return (m9 as M9WorldState).item_ledger.keep_time(session.get(&"chronicle")) if m9 is M9WorldState and (m9 as M9WorldState).item_ledger != null else null


static func _alchemy(session: Object) -> M9AlchemyForge:
	var m9: Variant = session.get(&"m9_world") if session != null else null
	return (m9 as M9WorldState).alchemy_forge if m9 is M9WorldState else null


static func _cc(session: Object, slot: int) -> CcSession:
	if session.has_method(&"ensure_hub_models"):
		session.call(&"ensure_hub_models", slot)
	var cc: Variant = session.get(&"hub_cc")
	if not (cc is CcSession):
		return null
	var c := cc as CcSession
	if not c.is_slot_active(slot):
		c.on_join_slot(slot, 1000 + slot, 0)
	return c


static func _settlement(session: Object, slot: int) -> int:
	var locs: Variant = session.get(&"slot_locations")
	if locs is Dictionary and (locs as Dictionary).has(slot):
		return int((locs as Dictionary)[slot])
	return int(session.get(&"active_settlement_id"))


static func _tick(session: Object) -> int:
	return int(session.call(&"_current_chronicle_tick")) if session.has_method(&"_current_chronicle_tick") else 0


static func _day(session: Object) -> int:
	return int(floor(float(_tick(session)) / float(TICKS_PER_DAY)))


static func _reconcile(session: Object, slot: int) -> void:
	var p: Variant = session.get(&"purse")
	if p is ValleyPurse:
		(p as ValleyPurse).reconcile(slot)
	var dl: Variant = session.get(&"deeds")
	if dl != null and dl.has_method(&"reconcile_purse"):
		dl.call(&"reconcile_purse", slot)


# ------------------------------------------------------------------ save (ECON, `valley_craft`)

func slot_to_dict(slot: int) -> Dictionary:
	var out := {
		"schema_version": SCHEMA_VERSION,
		"mode": String(mode_by_slot.get(slot, "")),
		"day": int(day_by_slot.get(slot, -1)),
		"sales": (sales_by_slot.get(slot, {}) as Dictionary).duplicate(),
		"bought": (bought_by_slot.get(slot, {}) as Dictionary).duplicate(),
		"skill": (skill_by_slot.get(slot, {}) as Dictionary).duplicate(),
		"made": (made_by_slot.get(slot, {}) as Dictionary).duplicate(),
		"deep": (deep_by_slot.get(slot, {}) as Dictionary).duplicate(true),
	}
	if int(slips_by_slot.get(slot, 0)) > 0:       # written only when he has some: an older journey has none
		out["slips"] = int(slips_by_slot[slot])
	return out


func slot_from_dict(slot: int, d: Dictionary) -> String:
	slips_by_slot.erase(slot)
	if d.is_empty():
		mode_by_slot.erase(slot)
		day_by_slot.erase(slot)
		sales_by_slot.erase(slot)
		bought_by_slot.erase(slot)
		skill_by_slot.erase(slot)
		made_by_slot.erase(slot)
		deep_by_slot.erase(slot)
		return ""
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	var m := String(d.get("mode", ""))
	if m != "" and not (m in MODES):
		return "unknown mode"
	for key: String in ["sales", "bought", "skill", "made", "deep"]:
		if not (d.get(key, {}) is Dictionary):
			return "%s must be a Dictionary" % key
	mode_by_slot[slot] = m
	day_by_slot[slot] = int(d.get("day", -1))
	sales_by_slot[slot] = _int_map(d.get("sales", {}))
	bought_by_slot[slot] = _int_map(d.get("bought", {}))
	var sk := _int_map(d.get("skill", {}))
	for k: String in sk:
		sk[k] = clampi(int(sk[k]), 0, SKILL_MAX)
	skill_by_slot[slot] = sk
	made_by_slot[slot] = _int_map(d.get("made", {}))
	if CraftingData.is_finite_number(d.get("slips", 0)) and int(d.get("slips", 0)) > 0:
		slips_by_slot[slot] = mini(int(d["slips"]), int(MendRules.doc()["slips_per_bar"]))
	var dp: Dictionary = (d.get("deep", {}) as Dictionary).duplicate(true)
	if dp.is_empty():
		deep_by_slot.erase(slot)
	else:
		for ik: String in ["steps", "cost_cp", "stirs", "good_stirs"]:
			if dp.has(ik):
				dp[ik] = int(dp[ik])
		deep_by_slot[slot] = dp
	return ""


func shared_to_dict() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "buyers": buyers.duplicate(true)}


func shared_from_dict(d: Dictionary) -> String:
	if d.is_empty():
		buyers = {}
		return ""
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	var b: Variant = d.get("buyers", {})
	if not (b is Dictionary):
		return "buyers must be a Dictionary"
	var out := {}
	for town: Variant in (b as Dictionary):
		var t: Variant = (b as Dictionary)[town]
		if not (t is Dictionary):
			return "a town's buyers must be a Dictionary"
		var tt := {}
		for st: Variant in (t as Dictionary):
			var row: Variant = (t as Dictionary)[st]
			if not (row is Dictionary) or not STATION_SPECS.has(String(st)):
				return "unknown buyer %s" % str(st)
			tt[String(st)] = {"glut": maxi(0, int((row as Dictionary).get("glut", 0))),
				"spent_cp": maxi(0, int((row as Dictionary).get("spent_cp", 0))), "day": int((row as Dictionary).get("day", 0))}
		out[String(town)] = tt
	buyers = out
	return ""


static func _int_map(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k: Variant in (v as Dictionary):
			out[String(k)] = int((v as Dictionary)[k])
	return out


## The GameSession subsystem adapter (`valley_craft`): ECON chunk, mixed scope (buyers per town shared, each
## slot's mode, practice, day counters and open hands-on loop per slot). Typed canonical JSON, no var_to_bytes.
class Adapter extends RefCounted:
	var session: Object = null

	func _init(p_session: Object) -> void:
		session = p_session

	func save_chunk_tag() -> String:
		return "ECON"

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		return StationCraft.of(session).shared_to_dict()

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_craft shared section is not a Dictionary"}
		var err := StationCraft.of(session).shared_from_dict(d as Dictionary)
		return {"ok": err == "", "error": err}

	func to_dict(slot: int) -> Dictionary:
		return StationCraft.of(session).slot_to_dict(slot)

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_craft[%d] is not a Dictionary" % slot}
		var err := StationCraft.of(session).slot_from_dict(slot, d as Dictionary)
		return {"ok": err == "", "error": ("valley_craft[%d]: %s" % [slot, err]) if err != "" else ""}


## ValleySession._register_session_subsystems.
static func register_save(session: Object) -> void:
	var gs: Variant = session.get(&"game_session") if session != null else null
	if gs is GameSession:
		(gs as GameSession).register_subsystem("valley_craft", Adapter.new(session))
