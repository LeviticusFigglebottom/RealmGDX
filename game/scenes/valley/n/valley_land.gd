class_name ValleyLand
extends Node3D
## Lane N part land (docs/cloud/n/reach/land.md): working the land around Belorgard as things the player walks up to
## and does, with tools, places, hours and seasons, each feeding the market within bounds (docs/VISION.md 2.1).
##
##   field    a strip of the barn's ploughland, let by the season: turn it, sow what the season allows, water it,
##            bring it in when ripe (FarmingFishingSim through the bus: farm_create_plot, farm_till, farm_plant,
##            farm_water, farm_harvest; the days grow it: LivingClock.day_rolled -> ValleySession.advance_world_days).
##   fishing  the mill race: buy a rod, cast (fish_cast: the river's seasonal table), dawn and dusk bite best, the
##            pool has a stock that the catch takes and the days give back; the catch keeps its freshness in the
##            creel (salt it, eat one, sell it).
##
## Cloud W, one inventory (docs/cloud/z/OWNERS.md): what the land gives the player is in the ItemLedger. The creel is
## the slot's Meat & Fish stacks that carry `fresh_tick` (the tick they were caught; src "n_land"), `fresh` or
## `salted`; their freshness is ItemLedger.compute_item_freshness, and a spoilt stack is thrown out at the day's turn.
## The rod, pick and bow are things in the pack (ItemLedger items `kit.<thing>`, GearMaker): has_tool reads the
## ledger, so a tool sold, lost or left in a chest no longer works. The strip's lease is a right, not a thing carried,
## and stays in the land's record (`rent_until`). Old saves (tools in valley_land, fish in FarmingFishingSim's
## `fish_creel`) move into the ledger once, on load.
##   quarry   a face of the old quarry: buy a pick, work the face for stone and now and then iron ore, while the
##            face's loose stock lasts; it comes back by the day.
##   hunt     the wood by the hunter's spoor post: buy a bow, hunt for meat; the wood's game is a stock as well.
##   pen      the farm's goat pen: buy hens and goats, feed them (your grain, or fodder), collect eggs and milk.
##   buyer    the produce buyer at the market cross: sells what you carry through the bus's canonical `sell`.
##
## Every sale of a good at Belorgard's market (here or anywhere else that sells through the bus) gluts that good: its
## price falls by market.glut_step_bp a unit, never more than market.glut_max_bp below the Chronicle board's own price
## and never outside economy.price_band. It eases over days (glut_keep_per_day), so who brings the same goods day after day
## gets less for them, down to about half, and who has a second trade does not; left alone, the price comes back.
## At the buyer's stand a neighbour's order may wait too (ValleyOrders): a good wanted by name, for a reason, by a day.
## Who has a strip, animals or a stall may hire hands for a wage (ValleyHands: the bench by the barn, the hands at work).
## Whose strip is kept going by a hand may have a stand of pines above Halungard as well (ValleyUpland).
## Numbers and words: data/ai/land.json. Saved with the journey: ValleyLandSave (ECON, `valley_land`).
##
## One node under LivingValley (`of()`), built from ValleyEconomyBinding.after_world_ready. The interact key reaches
## it through LivingValley.interact_candidates (kind "land"), so InteractPick weighs it with everything else. Per
## player slot; no singletons, no raw RNG (RealmRng), input only through the interact action.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "ValleyLand"
const LandOf := preload("res://world/region/land_of.gd")
const TICK_S := 0.5
const BP := 10000
const PLOT_ID := "strip"
const MAX_CATCH_UP_DAYS := 30
const KINDS := ["field", "pen", "fishing", "quarry", "hunt", "buyer"]
## What the places hold that grows back (each a section of the data with stock_max and regen_per_day).
const STOCKS: Array[String] = ["fishing", "pond", "quarry", "hunt"]
## The goods the land yields, in the order the buyer offers them.
const LAND_GOODS: Array[StringName] = [&"meat_fish", &"grain", &"cloth", &"stone", &"iron", &"luxury", &"timber"]
## The goods a sale at Belorgard's market gluts: every market good (audit 1 item 5, cloud W: the stalls buy them all).
const GLUT_GOODS: Array[StringName] = [&"meat_fish", &"grain", &"cloth", &"stone", &"iron", &"luxury", &"timber", &"tools_weapons"]
## RealmRng stream for this module's draws (the gather stream; keys keep the draws apart).
const STREAM := RealmRng.STREAM_PLR_GATHER

## Lane N weave: every choice made at a place, with its outcome (ValleyWeave hears the work, the catch, the sale).
signal worked(slot: int, choice_id: String, result: Dictionary)

var host: Node = null
var world: ValleyWorld = null
var visuals := true
## id -> {id, kind, label, pos: Vector3 (on the ground), reach, row}
var places: Dictionary = {}
## The world's side, shared by every slot: the places' stocks, the market's glut, the board's own multipliers.
var shared: Dictionary = {}
## slot -> the slot's record (see _new_slot).
var slots: Dictionary = {}
var last_toast := ""
var last_line := ""
var last_thanks := ""
var last_result: Dictionary = {}
var restored_echo: Dictionary = {}
var day_runs := 0
var hands: ValleyHands = null           # the hired hands (valley_hands.gd)
var upland: ValleyUpland = null         # the second plot, above Halungard (valley_upland.gd)
var angling: ValleyAngling = null       # the rod in hand (valley_angling.gd)
var hunt: ValleyHunt = null             # the valley's own beasts, hunted (valley_hunt.gd)

var _written_bp: Dictionary = {}     # good -> the multiplier this node last wrote to the market
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _card_place := ""
var card_choices: Array = []         # the choices on the card now (tests press the button at a choice's index)
var _accum := 0.0
var _seen_load := 0
var _clock: Object = null
var _surfaces_bound: Object = null


static func of(p_host: Node) -> ValleyLand:
	var _qt := ValleyLife.QB()
	var _qr: ValleyLand = of_q60(p_host)
	ValleyLife.QE("valley_land.of", _qt)
	return _qr


static func of_q60(p_host: Node) -> ValleyLand:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyLand:
		return n as ValleyLand
	var nb := ValleyLand.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func data() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = data_q60()
	ValleyLife.QE("valley_land.data", _qt)
	return _qr


static func data_q60() -> Dictionary:
	return AiData.load_doc("land")


static func cfg(section: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cfg_q60(section)
	ValleyLife.QE("valley_land.cfg", _qt)
	return _qr


static func cfg_q60(section: String) -> Dictionary:
	return data().get(section, {}) as Dictionary


static func line(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = line_q60(key)
	ValleyLife.QE("valley_land.line", _qt)
	return _qr


static func line_q60(key: String) -> String:
	return String((data().get("lines", {}) as Dictionary).get(key, ""))


static func tool_row(tool_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = tool_row_q60(tool_id)
	ValleyLife.QE("valley_land.tool_row", _qt)
	return _qr


static func tool_row_q60(tool_id: String) -> Dictionary:
	return (data().get("tools", {}) as Dictionary).get(tool_id, {}) as Dictionary


func _slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q60()
	ValleyLife.QE("valley_land._slot", _qt)
	return _qr


func _slot_q60() -> int:
	return int(host.get("local_slot")) if host != null else 0


## The land the strip or the bank lies in: the walked town's own, unless a pack's data names one.
func _land_of(place: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _land_of_q60(place)
	ValleyLife.QE("valley_land._land_of", _qt)
	return _qr


func _land_of_q60(place: Dictionary) -> String:
	var named := String(place.get("biome", ""))
	var sess := _session()
	return named if named != "" or sess == null else LandOf.here(sess)


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q60()
	ValleyLife.QE("valley_land._session", _qt)
	return _qr


func _session_q60() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var _qt := ValleyLife.QB()
	var _qr: RigActor = _actor_q60(slot)
	ValleyLife.QE("valley_land._actor", _qt)
	return _qr


func _actor_q60(slot: int) -> RigActor:
	if host == null or slot != _slot():
		return null
	var a: Variant = host.get("player_actor")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


# ------------------------------------------------------------------ building

var _stale := false                   # the ground under it is another (ValleyWorld.ground_is_another)


## Where the strip he works and the pen of his animals lie, as his save has it: they stay there, whatever the finder would say today.
const HIS := ["field", "pen"]
var kept_stands := {}                  # settlement id (text) -> {place id: [x, z in mm]}
var _seen_stands := -1


## Does he have the strip, or animals in the pen?
func _holds(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _holds_q60(slot)
	ValleyLife.QE("valley_land._holds", _qt)
	return _qr


func _holds_q60(slot: int) -> bool:
	var rec: Dictionary = slots.get(slot, {})
	return int(rec.get("rent_until", -1)) >= 0 or int(rec.get("hens", 0)) + int(rec.get("goats", 0)) > 0


func _stands() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _stands_q60()
	ValleyLife.QE("valley_land._stands", _qt)
	return _qr


func _stands_q60() -> Dictionary:
	var out := kept_stands.duplicate(true)
	if world != null and is_instance_valid(world) and not places.is_empty():
		var here := {}
		for id: String in HIS:
			if places.has(id):
				var p: Vector3 = places[id]["pos"]
				here[id] = [roundi(p.x * 1000.0), roundi(p.z * 1000.0)]
		out[str(world.settlement_id)] = here
	return out


func _on_ground() -> void:
	var _qt := ValleyLife.QB()
	_on_ground_q60()
	ValleyLife.QE("valley_land._on_ground", _qt)


func _on_ground_q60() -> void:
	_stale = true
	build.call_deferred(world, visuals)


## Places the land's places on `p_world` (idempotent per world), wires the save capture, the clock and the market
## listener, and puts back what the last load restored.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var _qt := ValleyLife.QB()
	build_q60(p_world, p_visuals)
	ValleyLife.QE("valley_land.build", _qt)


func build_q60(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world == null or p_world.landscape == null:
		return
	var sess := _session()
	var ad := ValleyLandSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_slot = Callable(self, &"capture_slot")
		ad.capture_shared = Callable(self, &"capture_shared")
	if not p_world.ground_is_another.is_connected(_on_ground):
		p_world.ground_is_another.connect(_on_ground)
	if ad != null and ad.load_seq != _seen_stands:
		_seen_stands = ad.load_seq
		var had := not kept_stands.is_empty()
		kept_stands = {}
		for d: Dictionary in ad.restored.values():
			for town: String in d.get("stands", {}):
				kept_stands[town] = {}
				for id: String in d["stands"][town]:
					kept_stands[town][id] = [int(d["stands"][town][id][0]), int(d["stands"][town][id][1])]
		_stale = _stale or had or not kept_stands.is_empty()
	elif _holds(_slot()):
		kept_stands = _stands()
	if p_world != world or places.is_empty() or _stale:
		_clear()
		_stale = false
		world = p_world
		visuals = p_visuals
		for row_v: Variant in (data().get("places", []) as Array):
			_place(row_v as Dictionary)
		hands = ValleyHands.new(self)
		upland = ValleyUpland.new(self)
		angling = ValleyAngling.new(self)
		hunt = ValleyHunt.make(self)
		_place(ValleyHands.data().get("place", {}) as Dictionary)
	_bind_clock()
	_bind_surfaces()
	if shared.is_empty():
		shared = _new_shared()
	if ad != null and ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		apply_restored_shared(ad.take_restored_shared())
		apply_restored(_slot(), ad.take_restored(_slot()))
		_migrate_old_tools(_slot())          # cloud W: an old save's tools and creel move into the ledger, once
		_sweep_sim_creel(_slot(), true)
	_ensure_slot(_slot())
	if sess != null and sess.livelihoods != null:
		sess.livelihoods.before_day = _hands_day
	_catch_up()
	hands.sync()


## A day of those who work for `slot`, here and above Halungard.
func _hands_day(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_hands_day_q60(slot)
	ValleyLife.QE("valley_land._hands_day", _qt)


func _hands_day_q60(slot: int) -> void:
	hands.day(slot)
	upland.day(slot)


func _clear() -> void:
	var _qt := ValleyLife.QB()
	_clear_q60()
	ValleyLife.QE("valley_land._clear", _qt)


func _clear_q60() -> void:
	for c in get_children():
		if c == _card:
			continue
		remove_child(c)
		c.free()
	places.clear()


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q60()
	ValleyLife.QE("valley_land._exit_tree", _qt)


func _exit_tree_q60() -> void:
	var sess := _session()
	var ad := ValleyLandSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_slot = Callable()
		ad.capture_shared = Callable()
	if _clock != null and is_instance_valid(_clock) and _clock.is_connected(&"chronicle_advanced", _on_chronicle_advanced):
		_clock.disconnect(&"chronicle_advanced", _on_chronicle_advanced)
	if _surfaces_bound != null and (_surfaces_bound as ValleySurfaces).command_applied.is_connected(_on_surface_command):
		(_surfaces_bound as ValleySurfaces).command_applied.disconnect(_on_surface_command)
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _bind_clock() -> void:
	var _qt := ValleyLife.QB()
	_bind_clock_q60()
	ValleyLife.QE("valley_land._bind_clock", _qt)


func _bind_clock_q60() -> void:
	var c: Variant = host.get(&"living_clock") if host != null else null
	if c is Object and is_instance_valid(c) and c != _clock and (c as Object).has_signal(&"chronicle_advanced"):
		if _clock != null and is_instance_valid(_clock) and _clock.is_connected(&"chronicle_advanced", _on_chronicle_advanced):
			_clock.disconnect(&"chronicle_advanced", _on_chronicle_advanced)
		_clock = c as Object
		_clock.connect(&"chronicle_advanced", _on_chronicle_advanced)


func _bind_surfaces() -> void:
	var _qt := ValleyLife.QB()
	_bind_surfaces_q60()
	ValleyLife.QE("valley_land._bind_surfaces", _qt)


func _bind_surfaces_q60() -> void:
	var sess := _session()
	var sf: ValleySurfaces = sess.surfaces if sess != null else null
	if sf == _surfaces_bound:
		return
	if _surfaces_bound != null and (_surfaces_bound as ValleySurfaces).command_applied.is_connected(_on_surface_command):
		(_surfaces_bound as ValleySurfaces).command_applied.disconnect(_on_surface_command)
		(_surfaces_bound as ValleySurfaces).sold_aside.disconnect(_on_sold_aside)
		(_surfaces_bound as ValleySurfaces).unit_mult = Callable()
	_surfaces_bound = sf
	if sf != null:
		sf.command_applied.connect(_on_surface_command)
		sf.sold_aside.connect(_on_sold_aside)
		sf.unit_mult = unit_bp


## Where a landmark (or "prop:<id>", a grounded prop's use point) stands, null when the valley has none.
func _landmark(near: String) -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = _landmark_q60(near)
	ValleyLife.QE("valley_land._landmark", _qt)
	return _qr


func _landmark_q60(near: String) -> Variant:
	if near.begins_with("prop:"):
		return ValleyGroundedProps.use_point_of(host, near.substr(5))
	var lm: Dictionary = world.landscape.landmarks
	return lm.get(near, null)


func _place(row: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_place_q60(row)
	ValleyLife.QE("valley_land._place", _qt)


func _place_q60(row: Dictionary) -> void:
	var at: Variant = _landmark(String(row.get("near", "")))
	if not (at is Vector3):
		push_warning("ValleyLand: no landmark %s for %s" % [String(row.get("near", "")), String(row.get("id", ""))])
		return
	var off: Array = row.get("offset", [0, 0])
	var want := Vector2((at as Vector3).x + float(off[0]), (at as Vector3).z + float(off[1]))
	var p2 := _find_ground(want, bool(row.get("water", false)))
	var id := String(row["id"])
	var kept: Dictionary = kept_stands.get(str(world.settlement_id), {})
	if kept.has(id):
		p2 = Vector2(float(kept[id][0]), float(kept[id][1])) / 1000.0
	var pos := Vector3(p2.x, world.ground_y_at(p2.x, p2.y), p2.y)
	places[id] = {"id": id, "kind": String(row.get("kind", id)), "label": String(row.get("label", id)), "pos": pos,
		"reach": float(row.get("reach_m", 2.6)), "row": row}
	var gp := ValleyGroundedProps.of(host)
	if gp.world == world:
		gp._keep.append(Vector3(p2.x, p2.y, 1.6))    # later props keep off the place
	if visuals:
		_draw_props(id, pos, row.get("props", []) as Array)
		_stand_keeper(id, pos, row.get("keeper", {}) as Dictionary)


## The holder of the bodies that stand at the land's places.
func keepers() -> StandIns:
	var _qt := ValleyLife.QB()
	var _qr: StandIns = keepers_q60()
	ValleyLife.QE("valley_land.keepers", _qt)
	return _qr


func keepers_q60() -> StandIns:
	if _keepers == null or not is_instance_valid(_keepers):
		_keepers = StandIns.new()
		_keepers.name = "LandKeepers"
		_keepers.host = host
		add_child(_keepers)
		_keeper_ids.clear()
	return _keepers


var _keepers: StandIns = null
var _keeper_ids: Array[String] = []

## Who the card speaks of (the farmer, the miller's boy, the buyer), beside the place's things while the day lasts.
func _stand_keeper(id: String, pos: Vector3, k: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_stand_keeper_q60(id, pos, k)
	ValleyLife.QE("valley_land._stand_keeper", _qt)


func _stand_keeper_q60(id: String, pos: Vector3, k: Dictionary) -> void:
	if not k.has("look") or not StandIns.shown():
		return
	keepers()
	var off: Array = k.get("at", [0.0, -1.2])
	var at := StandIns.low_ground(world, pos + Vector3(float(off[0]), 0.0, float(off[1])))
	_keepers.person(id, k.get("look", {}), at, StandIns.yaw_to(at, pos + Vector3(0.0, 0.0, 0.6)), &"idle_look", StringName(String(k.get("holds", ""))))
	if not _keeper_ids.has(id):
		_keeper_ids.append(id)


## The nearest standing spot to `want`: open ground (no road bed, building lot, site or tree), or for a fishing place
## a bank: dry ground within a couple of metres of open water.
func _find_ground(want: Vector2, bank: bool) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _find_ground_q60(want, bank)
	ValleyLife.QE("valley_land._find_ground", _qt)
	return _qr


func _find_ground_q60(want: Vector2, bank: bool) -> Vector2:
	var gp := ValleyGroundedProps.of(host)
	var can_ask := gp.world == world
	for ring in 25:
		var steps := maxi(1, ring * 8)
		for k in steps:
			var a := TAU * float(k) / float(steps)
			var p := want + Vector2(cos(a), sin(a)) * float(ring) * 0.75
			if not world.world_bounds.grow(-6.0).has_point(p):
				continue
			if bank:
				var e := world.river_edge_at(p.x, p.y)
				if e < 0.6 or e > 2.4 or world.terrain_y_at(p.x, p.y) < world.water_level_at(p.x, p.y) + 0.2:
					continue
				if can_ask and gp._blocked(p, {"road_min": 0.0}) not in ["", "water"]:
					continue
				return p
			if not can_ask or gp._blocked(p, {"road_min": 1.0}) == "":
				return p
	return want


func _draw_props(id: String, pos: Vector3, props: Array) -> void:
	var _qt := ValleyLife.QB()
	_draw_props_q60(id, pos, props)
	ValleyLife.QE("valley_land._draw_props", _qt)


func _draw_props_q60(id: String, pos: Vector3, props: Array) -> void:
	var parts: Array = []
	for p_v: Variant in props:
		var p: Array = p_v
		var xf := Transform3D(Basis(Vector3.UP, float(int(p[3])) * PI * 0.5), Vector3(float(p[1]), 0.0, float(p[2])))
		parts.append({"model": String(p[0]), "xf": xf})
	var me := AiVoxelModels.merged(parts)
	if me == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Land_%s" % id
	mi.mesh = me
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	add_child(mi)


func place_pos(id: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = place_pos_q60(id)
	ValleyLife.QE("valley_land.place_pos", _qt)
	return _qr


func place_pos_q60(id: String) -> Vector3:
	return (places.get(id, {}) as Dictionary).get("pos", Vector3.INF)


# ------------------------------------------------------------------ state

func _new_shared() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _new_shared_q60()
	ValleyLife.QE("valley_land._new_shared", _qt)
	return _qr


func _new_shared_q60() -> Dictionary:
	var stock := {}
	for k: String in STOCKS:
		stock[k] = int(cfg(k).get("stock_max", 0))
	return {"stock": stock, "glut": {}, "base_bp": {}, "day": _day()}


static func _new_slot() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _new_slot_q60()
	ValleyLife.QE("valley_land._new_slot", _qt)
	return _qr


static func _new_slot_q60() -> Dictionary:
	return {"rent_until": -1, "hens": 0, "goats": 0, "fed_day": -1, "eggs": 0, "milk": 0,
		"caught": 0, "dug": 0, "hunted": 0, "harvested": 0, "best_g": 0, "scraps": 0, "sold": {}}


func _ensure_slot(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _ensure_slot_q60(slot)
	ValleyLife.QE("valley_land._ensure_slot", _qt)
	return _qr


func _ensure_slot_q60(slot: int) -> Dictionary:
	if not slots.has(slot):
		slots[slot] = _new_slot()
	return slots[slot]


func slot_state(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = slot_state_q60(slot)
	ValleyLife.QE("valley_land.slot_state", _qt)
	return _qr


func slot_state_q60(slot: int) -> Dictionary:
	return _ensure_slot(slot).duplicate(true)


func has_tool(slot: int, tool_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_tool_q60(slot, tool_id)
	ValleyLife.QE("valley_land.has_tool", _qt)
	return _qr


func has_tool_q60(slot: int, tool_id: String) -> bool:
	if tool_id == "hoe":
		return rented(slot)
	return tool_item(slot, tool_id) != null


## The session's ItemLedger (the one inventory), or null outside a booted valley.
func _ledger() -> ItemLedger:
	var _qt := ValleyLife.QB()
	var _qr: ItemLedger = _ledger_q60()
	ValleyLife.QE("valley_land._ledger", _qt)
	return _qr


func _ledger_q60() -> ItemLedger:
	var s := _session()
	var m9: Variant = s.get(&"m9_world") if s != null else null
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	return led as ItemLedger if led is ItemLedger else null


func _ledger_on(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _ledger_on_q60(slot)
	ValleyLife.QE("valley_land._ledger_on", _qt)
	return _qr


func _ledger_on_q60(slot: int) -> bool:
	var led := _ledger()
	return led != null and led.is_slot_active(slot)


## The thing `tool_id` is in the pack (data tools.<id>.thing -> ItemLedger item `kit.<thing>`), carried, or null.
func tool_item(slot: int, tool_id: String) -> ItemModel:
	var _qt := ValleyLife.QB()
	var _qr: ItemModel = tool_item_q60(slot, tool_id)
	ValleyLife.QE("valley_land.tool_item", _qt)
	return _qr


func tool_item_q60(slot: int, tool_id: String) -> ItemModel:
	var thing := String(tool_row(tool_id).get("thing", ""))
	if thing == "" or not _ledger_on(slot):
		return null
	for it: ItemModel in _ledger().list_items(slot):
		if it.base_id == "kit." + thing or (tool_row(tool_id).has("weapon") and is_bow(it)):
			return it
	return null


## Cloud Y, the hunt: a bow that looses arrows, and is his own (a lender's practice bow is not).
static func is_bow(it: ItemModel) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_bow_q60(it)
	ValleyLife.QE("valley_land.is_bow", _qt)
	return _qr


static func is_bow_q60(it: ItemModel) -> bool:
	return GearCatalog.kind(it) == &"weapon" and GearCatalog.archetype_of(it) == "recurve_bow" and not it.craft_spec.has(ValleyGear.LOAN_KEY)


## The slot's own bow; a bundle bought from the warden before bows were real ones is strung for him. Null: he has none.
func string_bow(slot: int) -> ItemModel:
	var _qt := ValleyLife.QB()
	var _qr: ItemModel = string_bow_q60(slot)
	ValleyLife.QE("valley_land.string_bow", _qt)
	return _qr


func string_bow_q60(slot: int) -> ItemModel:
	var it := tool_item(slot, "bow")
	if it != null and not is_bow(it):
		_ledger().remove_item(slot, it.item_id)
		_mint_tool(slot, "bow")
		it = tool_item(slot, "bow")
	return it


## Makes the tool a thing the slot owns, into the pack (not the hand). False when there is no ledger to hold it.
func _mint_tool(slot: int, tool_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _mint_tool_q60(slot, tool_id)
	ValleyLife.QE("valley_land._mint_tool", _qt)
	return _qr


func _mint_tool_q60(slot: int, tool_id: String) -> bool:
	var thing := String(tool_row(tool_id).get("thing", ""))
	var s := _session()
	if thing == "" or s == null or not _ledger_on(slot):
		return false
	var led := _ledger()
	var g := PlayerGear.of(s, slot)
	var ctx := GearMaker.context(s, int(led.slot_state(slot).get("person_id", 0)), "poor", posmod(_tick_now(), 100000))
	var arm: Dictionary = tool_row(tool_id).get("weapon", {})          # cloud Y: the hunting bow is a bow, not a bundle
	var it := GearMaker.make(led.data, String(arm.get("base", "kit." + thing)), ctx, {"name": String(arm["name"]), "tier": String(arm["tier"])} if not arm.is_empty() else {})
	if it == null or g == null:
		return false
	if tool_row(tool_id).has("mark"):         # a real arm at a neighbour's price: the seller's mark, and no shop buys it
		it.craft_spec[ItemTrade.MARK_KEY] = String(tool_row(tool_id)["mark"])
	return bool(g.take_new(it, false).get("ok", false))


func rented(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = rented_q60(slot)
	ValleyLife.QE("valley_land.rented", _qt)
	return _qr


func rented_q60(slot: int) -> bool:
	return int(_ensure_slot(slot)["rent_until"]) >= _day()


func stock(kind: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = stock_q60(kind)
	ValleyLife.QE("valley_land.stock", _qt)
	return _qr


func stock_q60(kind: String) -> int:
	return int((shared.get("stock", {}) as Dictionary).get(kind, 0))


# ------------------------------------------------------------------ time

func _tick_now() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_now_q60()
	ValleyLife.QE("valley_land._tick_now", _qt)
	return _qr


func _tick_now_q60() -> int:
	var s := _session()
	return int(s.chronicle.call(&"get_tick")) if (s != null and s.chronicle != null) else 0


func _day() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _day_q60()
	ValleyLife.QE("valley_land._day", _qt)
	return _qr


func _day_q60() -> int:
	return _tick_now() / 1440


func _hour() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _hour_q60()
	ValleyLife.QE("valley_land._hour", _qt)
	return _qr


func _hour_q60() -> float:
	var rig: Variant = host.get(&"atmosphere_rig") if host != null else null
	if rig is AtmosphereRig and is_instance_valid(rig):
		return (rig as AtmosphereRig).get_hour()
	return float(posmod(_tick_now(), 1440)) / 60.0


## The season the valley's calendar shows (WeatherClimateSim), lower case; the farm's own reckoning without one.
func season() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = season_q60()
	ValleyLife.QE("valley_land.season", _qt)
	return _qr


func season_q60() -> String:
	var s := _session()
	var ws: Variant = s.get(&"weather_sim") if s != null else null
	if ws is WeatherClimateSim:
		return String((ws as WeatherClimateSim).season).to_lower()
	return FarmingFishingSim.season_for_day(_day())


## The livelihoods' day follows the Chronicle's (it is the day the farm ticks and the crops are sown on), shifted so
## its own season reckoning agrees with the calendar's.
func _sync_livelihoods_day(tick: int = -1) -> void:
	var _qt := ValleyLife.QB()
	_sync_livelihoods_day_q60(tick)
	ValleyLife.QE("valley_land._sync_livelihoods_day", _qt)


func _sync_livelihoods_day_q60(tick: int = -1) -> void:
	var s := _session()
	if s == null or s.livelihoods == null:
		return
	var d := (tick if tick >= 0 else _tick_now()) / 1440
	var want := FarmingFishingSim.SEASONS.find(season())
	var have := FarmingFishingSim.SEASONS.find(FarmingFishingSim.season_for_day(d))
	if want >= 0 and have >= 0 and want != have:
		d += posmod(want - have, 4) * FarmingFishingSim.DAYS_PER_SEASON
	s.livelihoods.current_day = d


func _on_chronicle_advanced(_from: int, to_tick: int, _days: int) -> void:
	var _qt := ValleyLife.QB()
	_on_chronicle_advanced_q60(_from, to_tick, _days)
	ValleyLife.QE("valley_land._on_chronicle_advanced", _qt)


func _on_chronicle_advanced_q60(_from: int, to_tick: int, _days: int) -> void:
	_sync_livelihoods_day(to_tick)


## The valley's time now in game minutes: the Chronicle's tick plus the minutes the living clock still owes it (the
## Chronicle steps by whole hours; the sky and the clock's carry hold the rest).
func now_minutes() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = now_minutes_q60()
	ValleyLife.QE("valley_land.now_minutes", _qt)
	return _qr


func now_minutes_q60() -> int:
	var clock: Variant = host.get(&"living_clock") if host != null else null
	var owed := 0
	if clock is LivingClock and is_instance_valid(clock):
		owed = int(floor((clock as LivingClock).pending_minutes()))
	return _tick_now() + owed


## Moves the valley's time on by `minutes` the way sleeping does: the one way time is passed on purpose
## (ValleyOrientation.pass_minutes: the living clock, the sky with it, the Chronicle's carry owed on the clock).
func pass_time(minutes: int) -> void:
	var _qt := ValleyLife.QB()
	pass_time_q60(minutes)
	ValleyLife.QE("valley_land.pass_time", _qt)


func pass_time_q60(minutes: int) -> void:
	if minutes <= 0 or host == null:
		return
	ValleyOrientation.pass_minutes(host, minutes)
	_catch_up()


## Counts the days that have passed since last time (however the time moved: the clock, sleep, travel, a deed's
## days): the places' stocks come back, the glut eases, the pen lays, the creel's spoilt fish are thrown out.
## The share (bp) of its usual growth a place gives in a season (data `seasons`), and what comes back on day `d`: whole
## units, the parts carried from day to day so that a season's days add up to its share.
static func season_bp(kind: String, se: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = season_bp_q60(kind, se)
	ValleyLife.QE("valley_land.season_bp", _qt)
	return _qr


static func season_bp_q60(kind: String, se: String) -> int:
	return int(((cfg("seasons").get("regen_bp", {}) as Dictionary).get(kind, {}) as Dictionary).get(se, BP))


static func regen_on(kind: String, se: String, d: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = regen_on_q60(kind, se, d)
	ValleyLife.QE("valley_land.regen_on", _qt)
	return _qr


static func regen_on_q60(kind: String, se: String, d: int) -> int:
	var a := int(cfg(kind).get("regen_per_day", 0)) * season_bp(kind, se)
	return ((d + 1) * a) / BP - (d * a) / BP


func season_words(kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = season_words_q60(kind)
	ValleyLife.QE("valley_land.season_words", _qt)
	return _qr


func season_words_q60(kind: String) -> String:
	var name_s := season().capitalize()
	var w: Dictionary = cfg("seasons").get("words", {})
	var bp := season_bp(kind, season())
	if bp >= int(cfg("seasons").get("good_from", 11500)):
		return String(w["good"]).format({"season": name_s})
	return String(w["poor"]).format({"season": name_s}) if bp <= int(cfg("seasons").get("poor_to", 8500)) else name_s


## The buyer's answer to "what is worth bringing": what her stalls are full of, what they want, the season and what comes
## after it. `glut`: Callable(good) -> bp; `price`: Callable(good) -> copper; `days`: to the next season (-1 unknown).
static func buyer_says(se: String, glut: Callable, price: Callable, days: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = buyer_says_q60(se, glut, price, days)
	ValleyLife.QE("valley_land.buyer_says", _qt)
	return _qr


static func buyer_says_q60(se: String, glut: Callable, price: Callable, days: int) -> String:
	var w: Dictionary = cfg("seasons").get("words", {})
	var out: Array[String] = []
	var worst := ""
	var best := ""
	var best_worth := 0
	# What a day's work brings, by what the season lets its place give (bp): she does not ask for ore by the lump.
	var gives := {"stone": season_bp("quarry", se), "meat_fish": maxi(season_bp("fishing", se), season_bp("hunt", se)), "grain": BP, "cloth": BP}
	for g: StringName in LAND_GOODS:
		var s := String(g)
		if int(glut.call(s)) >= int(cfg("market").get("notice_at_bp", 1200)) and (worst == "" or int(glut.call(s)) > int(glut.call(worst))):
			worst = s
		if gives.has(s) and int(glut.call(s)) <= 0:
			var worth := int(price.call(s)) * int(gives[s])
			if worth > best_worth:
				best = s
				best_worth = worth
	if worst != "":
		out.append(String(w["full"]).format({"good": ValleySurfaces.display_name(StringName(worst))}))
	if best != "":
		out.append(String(w["want"]).format({"good": ValleySurfaces.display_name(StringName(best)), "price": int(price.call(best))}))
	out.append(String((w["now"] as Dictionary).get(se, "")))
	out.append(String((w["next"] as Dictionary).get(se, "")))
	if days > 0 and days <= 30:
		var ss := FarmingFishingSim.SEASONS
		out.append(String(w["soon"]).format({"next": String(ss[(ss.find(se) + 1) % 4]).capitalize(), "days": VoiceWords.count(days, "day")}))
	return " ".join(out).replace("\" \"", " ")


## Days till the calendar's season turns, -1 where the season stands still.
func days_to_next_season() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = days_to_next_season_q60()
	ValleyLife.QE("valley_land.days_to_next_season", _qt)
	return _qr


func days_to_next_season_q60() -> int:
	var s := _session()
	var ws: Variant = s.get(&"weather_sim") if s != null else null
	if not (ws is WeatherClimateSim) or not (ws as WeatherClimateSim).knob_seasons:
		return -1
	return WeatherClimateSim.DAYS_PER_SEASON - posmod(posmod((ws as WeatherClimateSim).day, WeatherClimateSim.DAYS_PER_YEAR), WeatherClimateSim.DAYS_PER_SEASON)


func _catch_up() -> void:
	var _qt := ValleyLife.QB()
	_catch_up_q60()
	ValleyLife.QE("valley_land._catch_up", _qt)


func _catch_up_q60() -> void:
	if shared.is_empty():
		return
	_sync_livelihoods_day()
	var today := _day()
	var last := int(shared.get("day", today))
	if today <= last:
		shared["day"] = today if today < last else last
		return
	var n := mini(today - last, MAX_CATCH_UP_DAYS)
	for i in n:
		_one_day(last + i + 1)
	shared["day"] = today
	day_runs += n


func _one_day(d: int) -> void:
	var _qt := ValleyLife.QB()
	_one_day_q60(d)
	ValleyLife.QE("valley_land._one_day", _qt)


func _one_day_q60(d: int) -> void:
	var st: Dictionary = shared["stock"]
	var se := season()
	for k: String in STOCKS:
		var c := cfg(k)
		st[k] = mini(int(c.get("stock_max", 0)), int(st.get(k, 0)) + regen_on(k, se, d))
	var m := cfg("market")
	for town: Variant in (shared.get("glut_away", {}) as Dictionary).keys():
		var tg: Dictionary = shared["glut_away"][town]
		for tk: Variant in tg.keys():
			var ta := glut_after_day(int(tg[tk]), keep_of(m, String(tk), int(tg[tk])), int(m.get("glut_ease_min_bp", 1)))
			if ta == 0:
				tg.erase(tk)
			else:
				tg[tk] = ta
		if tg.is_empty():
			(shared["glut_away"] as Dictionary).erase(town)
	var glut: Dictionary = shared["glut"]
	for g: Variant in glut.keys():
		var before := int(glut[g])
		var after := glut_after_day(before, keep_of(m, String(g), before), int(m.get("glut_ease_min_bp", 1)))
		if after == 0:
			glut.erase(g)
		else:
			glut[g] = after
		if before >= int(m.get("notice_at_bp", 1200)) and after < int(m.get("notice_at_bp", 1200)):
			_toast(line("recovered") % ValleySurfaces.display_name(StringName(String(g))))
	var ses := _session()
	if ses != null and ses.surfaces != null and ses.surfaces.market.has("merchant_coin"):
		ses.surfaces.market["merchant_coin"] = purse_after_day(int(ses.surfaces.market["merchant_coin"]), int(m.get("purse_mean_cp", 2000)), int(m.get("purse_step_cp", 160)))
	var pc := cfg("pen")
	for sk: Variant in slots.keys():
		var rec: Dictionary = slots[sk]
		if int(rec["fed_day"]) >= d - 1 and int(rec["hens"]) + int(rec["goats"]) > 0:
			var keep := int(pc.get("keep_days", 3))
			var per := int(pc.get("per_measure", 1))     # one lone hen must be able to fill a basket
			rec["eggs"] = mini(int(rec["eggs"]) + int(rec["hens"]) * int(pc.get("egg_per_hen", 1)), maxi(int(rec["hens"]) * keep, per if int(rec["hens"]) > 0 else 0))
			rec["milk"] = mini(int(rec["milk"]) + int(rec["goats"]) * int(pc.get("milk_per_goat", 1)), maxi(int(rec["goats"]) * keep, per if int(rec["goats"]) > 0 else 0))
	for sk2: Variant in slots.keys():
		_throw_out_spoilt(int(sk2), d * 1440)
		_orders_day(int(sk2), d)


# ------------------------------------------------------------------ a neighbour's order (ValleyOrders)

## The day's turn of `slot`'s order: a promise not kept is told and remembered, a new wish is asked.
func _orders_day(slot: int, d: int) -> void:
	var _qt := ValleyLife.QB()
	_orders_day_q60(slot, d)
	ValleyLife.QE("valley_land._orders_day", _qt)


func _orders_day_q60(slot: int, d: int) -> void:
	var rec := _ensure_slot(slot)
	var o: Dictionary = rec.get("order", {})
	var seed_v := _seed()
	var s := _session()
	var got := ValleyOrders.turn(rec, d, ValleyOrders.candidates(String(rec.get("order_last", "")), season(), _asker_lives, func(g: String) -> int: return glut_bp(StringName(g))),
		func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(seed_v, 0x1A500 + slot, STREAM, d, salt, lo, hi),
		func(g: String) -> int: return s.surfaces.sell_price_at(slot, StringName(g), _in_season(base_bp(StringName(g)), StringName(g))) if s != null and s.surfaces != null else 0)
	match got:
		"lapsed":
			if o.has("sid") and s != null:
				TownLifeLog.of(s).add_fame(slot, "s%d" % int(o["sid"]), int(ValleyTownHouse.doc().get("fame_broken", -2)))
			else:
				_regard(slot, String(ValleyOrders.kind(String(o["id"])).get("who", "")), int(ValleyOrders.cfg().get("opinion_broken", -60)), 0)
			_order_news(slot, order_word("broken", o))
		"asked":
			_order_news(slot, order_word("news", rec["order"]))


func _seed() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _seed_q60()
	ValleyLife.QE("valley_land._seed", _qt)
	return _qr


func _seed_q60() -> int:
	var s := _session()
	return int(s.get(&"world_seed")) if (s != null and s.get(&"world_seed") != null) else 1


func _order_news(slot: int, text: String) -> void:
	var _qt := ValleyLife.QB()
	_order_news_q60(slot, text)
	ValleyLife.QE("valley_land._order_news", _qt)


func _order_news_q60(slot: int, text: String) -> void:
	if slot == _slot():
		_toast(text)
	var s := _session()
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "orders", "title": String((ValleyOrders.cfg().get("words", {}) as Dictionary).get("fact", "")), "body": text})
		s.surfaces.flush()


func _asker_id(key: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _asker_id_q60(key)
	ValleyLife.QE("valley_land._asker_id", _qt)
	return _qr


func _asker_id_q60(key: String) -> int:
	var s := _session()
	var dl: Variant = s.get(&"deeds") if s != null else null
	return int((dl as ValleyDeeds).person_by_key(key)) if dl is ValleyDeeds else 0


## Is the neighbour of that key among the living of the town?
func _asker_lives(key: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _asker_lives_q60(key)
	ValleyLife.QE("valley_land._asker_lives", _qt)
	return _qr


func _asker_lives_q60(key: String) -> bool:
	var res: ValleyResidents = _residents()
	if res == null or _asker_id(key) == 0:
		return false
	return res.agents.any(func(a: ValleyResidents.Agent) -> bool: return a.key == key)


func _residents() -> ValleyResidents:
	var _qt := ValleyLife.QB()
	var _qr: ValleyResidents = _residents_q60()
	ValleyLife.QE("valley_land._residents", _qt)
	return _qr


func _residents_q60() -> ValleyResidents:
	var ai: Variant = host.get(&"ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	return null


func asker_name(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = asker_name_q60(key)
	ValleyLife.QE("valley_land.asker_name", _qt)
	return _qr


func asker_name_q60(key: String) -> String:
	var s := _session()
	var id := _asker_id(key)
	return String((s.deeds.store as Object).call(&"display_name", id)) if id != 0 else key


## A kept or broken promise in the neighbour's opinion of the player's person.
func _regard(slot: int, key: String, opinion: int, familiarity: int) -> void:
	var _qt := ValleyLife.QB()
	_regard_q60(slot, key, opinion, familiarity)
	ValleyLife.QE("valley_land._regard", _qt)


func _regard_q60(slot: int, key: String, opinion: int, familiarity: int) -> void:
	var s := _session()
	var id := _asker_id(key)
	if s == null or id == 0:
		return
	(s.deeds.store as Object).call(&"nudge_rel", id, s.deeds.person_of(slot), opinion, familiarity)


func order_word(key: String, o: Dictionary, more: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = order_word_q60(key, o, more)
	ValleyLife.QE("valley_land.order_word", _qt)
	return _qr


func order_word_q60(key: String, o: Dictionary, more: Dictionary = {}) -> String:
	var w: Dictionary = ValleyOrders.cfg().get("words", {})
	var k := ValleyOrders.kind(String(o.get("id", "")))
	var left := int(o.get("until", 0)) - _day()
	var args := {"who": String(o["who"]) if o.has("who") else asker_name(String(k.get("who", ""))), "ask": String(k.get("ask", "")), "good": String(k.get("bunches", ValleySurfaces.display_name(StringName(String(k.get("good", "")))))),
		"qty": int(o.get("qty", 0)), "pay": VoiceWords.money(int(o.get("pay", 0))),
		"when": String(w["today"]) if left <= 0 else (String(w["tomorrow"]) if left == 1 else String(w["days"]).format({"n": left}))}
	args.merge(more, true)
	return String(w.get(key, key)).format(args)


## The resident key of whoever waits for `slot`'s order now, "" when nobody does (TownLives spares them).
func order_giver(slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = order_giver_q60(slot)
	ValleyLife.QE("valley_land.order_giver", _qt)
	return _qr


func order_giver_q60(slot: int) -> String:
	var o: Dictionary = _ensure_slot(slot).get("order", {})
	return "" if o.is_empty() else String(ValleyOrders.kind(String(o["id"])).get("who", ""))


## The order's lines on the buyer's card: {body, fact, choices}; {} when nobody wants anything.
func order_rows(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = order_rows_q60(slot)
	ValleyLife.QE("valley_land.order_rows", _qt)
	return _qr


func order_rows_q60(slot: int) -> Dictionary:
	var o: Dictionary = _ensure_slot(slot).get("order", {})
	if o.is_empty() or o.has("sid"):      # a country town's: at its own buyer (town_order_rows)
		return {}
	return _rows_of(slot, o)


func _rows_of(slot: int, o: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _rows_of_q60(slot, o)
	ValleyLife.QE("valley_land._rows_of", _qt)
	return _qr


func _rows_of_q60(slot: int, o: Dictionary) -> Dictionary:
	var have := _order_have(slot, o)
	var more := {"have": have}
	if int(o["taken"]) == 0:
		return {"body": order_word("ask", o), "choices": [{"id": "order:take", "text": order_word("take", o), "enabled": true, "hint": order_word("take_hint", o)}, {"id": "order:pass", "text": order_word("pass", o), "enabled": true, "hint": order_word("pass_hint", o)}],
			"fact": order_word("fact_v", o)}
	return {"body": order_word("taken", o, more), "fact": order_word("fact_v", o), "choices": [{"id": "order:give", "text": order_word("give", o),
		"enabled": have >= int(o["qty"]), "hint": "" if have >= int(o["qty"]) else order_word("give_short", o, more)}]}


## The neighbours' wishes at a country town's buyer (`here`: ValleyTownHouse.here_of; `askers`: {order kind: who of the town}):
## {body, fact, choices}, always with a body. A wish is asked when he asks for one, at that town's prices.
func town_order_rows(slot: int, here: Dictionary, askers: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = town_order_rows_q60(slot, here, askers)
	ValleyLife.QE("valley_land.town_order_rows", _qt)
	return _qr


func town_order_rows_q60(slot: int, here: Dictionary, askers: Dictionary) -> Dictionary:
	_catch_up()
	var rec := _ensure_slot(slot)
	var sid := int(here["id"])
	var said := ""
	var t: Dictionary = rec.get("thanks", {})
	if int(t.get("sid", 0)) == sid and _day() >= int(t["day"]):      # what came of the last one
		said = ValleyTownHouse.word("orders", "thanks", here).replace("{who}", String(t["who"])).replace("{after}", String(ValleyOrders.kind(String(t["id"])).get("after", "")))
		rec["thanks"] = {}
	var o: Dictionary = rec.get("order", {})
	if int(o.get("taken", 0)) == 1 and int(o.get("sid", 0)) != sid:
		return {"body": (said + "\n\n" + ValleyTownHouse.word("orders", "elsewhere", here)).strip_edges(), "fact": order_word("fact_v", o), "choices": []}
	if int(o.get("sid", 0)) != sid:
		var s := _session()
		var seed_v := _seed()
		var d := _day()
		ValleyOrders.ask_in_town(rec, d, sid, askers, func(g: String) -> int: return glut_bp_of_town(sid, StringName(g)),
			func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(seed_v, (0x1A500 + slot) ^ (sid * 7919), STREAM, d, salt, lo, hi),
			func(g: String) -> int: return s.surfaces.sell_price_at(slot, StringName(g), _town_board_bp(here, StringName(g))) if s != null and s.surfaces != null else 0)
		o = rec.get("order", {})
	if int(o.get("sid", 0)) != sid:
		return {"body": (said + "\n\n" + ValleyTownHouse.word("orders", "none", here)).strip_edges(), "fact": "", "choices": []}
	var rows := _rows_of(slot, o)
	rows["body"] = (said + "\n\n" + String(rows["body"])).strip_edges()
	return rows


## What the stalls of a country town ask for `good` now, over its usual price (its Chronicle's board, SettlementServices).
func _town_board_bp(here: Dictionary, good: StringName) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _town_board_bp_q60(here, good)
	ValleyLife.QE("valley_land._town_board_bp", _qt)
	return _qr


func _town_board_bp_q60(here: Dictionary, good: StringName) -> int:
	var s := _session()
	var rec := ValleyTownHouse.record(host, int(here["id"]))
	if rec.is_empty():
		return BP
	return int((s.surfaces.market_of(SettlementServices.open_market(s.surfaces, rec, s.chronicle)).get("price_mult_bp", {}) as Dictionary).get(good, BP))


func town_order(slot: int, here: Dictionary, what: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = town_order_q60(slot, here, what)
	ValleyLife.QE("valley_land.town_order", _qt)
	return _qr


func town_order_q60(slot: int, here: Dictionary, what: String) -> Dictionary:
	if int((_ensure_slot(slot).get("order", {}) as Dictionary).get("sid", 0)) != int(here["id"]):
		return {"ok": false, "line": ""}
	var out := _order(slot, what)
	worked.emit(slot, "order:" + what, out)
	return out


## What of `good` his pack must keep for a neighbour he has promised it to (0: nothing).
func promised(slot: int, good: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = promised_q60(slot, good)
	ValleyLife.QE("valley_land.promised", _qt)
	return _qr


func promised_q60(slot: int, good: String) -> int:
	var o: Dictionary = _ensure_slot(slot).get("order", {})
	if int(o.get("taken", 0)) != 1 or String(o["good"]) != good or ValleyOrders.kind(String(o["id"])).has("bunches"):
		return 0
	return int(o["qty"])


## What he could hand over for order `o`, in what it counts (measures, or bunches).
func _order_have(slot: int, o: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _order_have_q60(slot, o)
	ValleyLife.QE("valley_land._order_have", _qt)
	return _qr


func _order_have_q60(slot: int, o: Dictionary) -> int:
	var good := String(o["good"])
	return ValleyOrders.have(ValleyOrders.kind(String(o["id"])), _goods(slot, StringName(good)), int((_ensure_slot(slot).get("bunches", {}) as Dictionary).get(good, 0)))


func _order(slot: int, what: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _order_q60(slot, what)
	ValleyLife.QE("valley_land._order", _qt)
	return _qr


func _order_q60(slot: int, what: String) -> Dictionary:
	var rec := _ensure_slot(slot)
	var o: Dictionary = rec.get("order", {})
	if o.is_empty():
		return {"ok": false, "line": ""}
	if what == "take":
		if int(o["taken"]) == 1:
			return {"ok": false, "line": ""}
		o["taken"] = 1
		return {"ok": true, "line": order_word("took", o)}
	if what == "pass":
		if int(o["taken"]) == 1:
			return {"ok": false, "line": ""}
		ValleyOrders.pass_by(rec, _day())
		return {"ok": true, "line": order_word("passed", o)}
	var good := StringName(String(o["good"]))
	var have := _order_have(slot, o)
	if int(o["taken"]) != 1 or have < int(o["qty"]):
		return {"ok": false, "line": order_word("give_short", o, {"have": have})}
	var said := order_word("gave", o)
	var kept: Dictionary = rec.get("bunches", {})
	var out := ValleyOrders.hand_over(ValleyOrders.kind(String(o["id"])), int(o["qty"]), int(kept.get(String(good), 0)))
	if out.x > 0:
		_give(slot, good, -out.x)
	if out.y > 0:
		kept[String(good)] = out.y
		rec["bunches"] = kept
	else:
		kept.erase(String(good))
	_give_back(slot, int(o["pay"]))
	_regard(slot, String(ValleyOrders.kind(String(o["id"])).get("who", "")), int(ValleyOrders.cfg().get("opinion", 90)), int(ValleyOrders.cfg().get("familiarity", 20)))
	ValleyOrders.fulfil(rec, _day())
	return {"ok": true, "line": said, "paid": int(o["pay"]), "qty": int(o["qty"]), "good": String(good)}


## The neighbour he served, met in the street some days on, tells him what came of it. Once; forgotten after a while.
func _try_thanks(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_try_thanks_q60(slot)
	ValleyLife.QE("valley_land._try_thanks", _qt)


func _try_thanks_q60(slot: int) -> void:
	var rec := _ensure_slot(slot)
	var t: Dictionary = rec.get("thanks", {})
	if t.is_empty() or _day() < int(t["day"]) or (t.has("sid") and _day() <= int(t["day"]) + int(ValleyOrders.cfg().get("thanks_keep_days", 12))):
		return      # a country town's thanks wait at its buyer (town_order_rows)
	if _day() > int(t["day"]) + int(ValleyOrders.cfg().get("thanks_keep_days", 12)):
		rec["thanks"] = {}
		return
	var a := _actor(slot)
	var res := _residents()
	var k := ValleyOrders.kind(String(t["id"]))
	if a == null or res == null or res.gate == null:
		return
	for ag: ValleyResidents.Agent in res.agents:
		if ag.key != String(k.get("who", "")) or (ag.phase != ValleyResidents.PH_AT and ag.phase != ValleyResidents.PH_WALK):
			continue
		if Vector2(ag.pos.x - a.global_position.x, ag.pos.z - a.global_position.z).length() > float(ValleyOrders.cfg().get("reach_m", 6.0)):
			return
		rec["thanks"] = {}
		last_thanks = "%s: %s" % [ag.speaker, String(k["after"])]
		res.gate.say(ag.speaker, String(k["after"]), {"speaker_pos": ag.pos, "listener_pos": a.global_position, "listener_forward": -a.global_transform.basis.z,
			"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": ag.rig if (ag.drawn and ag.rig != null) else null,
			"head_height": ag.rig.height if ag.rig != null else 1.7})
		_order_news_quiet(slot, last_thanks)
		return


func _order_news_quiet(slot: int, text: String) -> void:
	var _qt := ValleyLife.QB()
	_order_news_quiet_q60(slot, text)
	ValleyLife.QE("valley_land._order_news_quiet", _qt)


func _order_news_quiet_q60(slot: int, text: String) -> void:
	var s := _session()
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "orders", "title": String((ValleyOrders.cfg().get("words", {}) as Dictionary).get("fact", "")), "body": text})


## The creel of `slot` as the pages that count a catch see it (the K ledger's homestead card, the livelihood card):
## the ledger's Meat & Fish stacks with a caught tick, {fresh, salted}. Zeros outside a session with a ledger.
static func ledger_creel(session: Object, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = ledger_creel_q60(session, slot)
	ValleyLife.QE("valley_land.ledger_creel", _qt)
	return _qr


static func ledger_creel_q60(session: Object, slot: int) -> Dictionary:
	var out := {"fresh": 0, "salted": 0}
	var m9: Variant = session.get(&"m9_world") if session != null else null
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	if not (led is ItemLedger) or not (led as ItemLedger).is_slot_active(slot):
		return out
	var good := String(cfg("fishing").get("good", "meat_fish"))
	for r: Dictionary in (led as ItemLedger).goods_rows(slot):
		if String(r.get("id", "")) == good and r.has("fresh_tick"):
			var k := "salted" if String(r.get("freshness_state", "fresh")) == "salted" else "fresh"
			out[k] = int(out[k]) + int(r.get("count", 0))
	return out


func _fish_good() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _fish_good_q60()
	ValleyLife.QE("valley_land._fish_good", _qt)
	return _qr


func _fish_good_q60() -> String:
	return String(cfg("fishing").get("good", "meat_fish"))


## The creel: the slot's stacks of the catch's good that carry the tick they were caught, on the body (copies).
func creel_rows(slot: int) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = creel_rows_q60(slot)
	ValleyLife.QE("valley_land.creel_rows", _qt)
	return _qr


func creel_rows_q60(slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _ledger_on(slot):
		return out
	for r: Dictionary in _ledger().goods_rows(slot):
		if String(r.get("id", "")) == _fish_good() and r.has("fresh_tick"):
			out.append(r)
	return out


## Fish in the creel, salted or not (a spoilt one is thrown out at the day's turn).
func creel_count(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = creel_count_q60(slot)
	ValleyLife.QE("valley_land.creel_count", _qt)
	return _qr


func creel_count_q60(slot: int) -> int:
	var n := 0
	for r: Dictionary in creel_rows(slot):
		n += int(r.get("count", 0))
	return n


func _spoil_days(salted: bool) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _spoil_days_q60(salted)
	ValleyLife.QE("valley_land._spoil_days", _qt)
	return _qr


func _spoil_days_q60(salted: bool) -> float:
	var fs := cfg("fishing")
	return float(fs.get("salted_spoil_days", 12.0)) if salted else float(fs.get("spoil_days", 2.0))


## How fresh a stack of the catch is at `at_tick` (now when -1): ItemLedger.compute_item_freshness over the days since
## its fresh_tick, with the stack's own keeping time (salted keeps longer). {ok, freshness, state: fresh..spoiled}.
func fish_freshness(row: Dictionary, at_tick: int = -1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = fish_freshness_q60(row, at_tick)
	ValleyLife.QE("valley_land.fish_freshness", _qt)
	return _qr


func fish_freshness_q60(row: Dictionary, at_tick: int = -1) -> Dictionary:
	var led := _ledger()
	if led == null or not row.has("fresh_tick"):
		return {"ok": false, "state": "fresh", "freshness": 1.0}
	var it := ItemModel.new()
	it.craft_profile = {"spoil_days": _spoil_days(String(row.get("freshness_state", "fresh")) == "salted")}
	var now := at_tick if at_tick >= 0 else _tick_now()
	var days := maxf(0.0, float(now - int(row["fresh_tick"])) / 1440.0)
	return led.compute_item_freshness(it, days, float(cfg("fishing").get("ambient_c", 15.0)))


## Every place the slot keeps goods: the body ("") and each chest or heap that holds some.
func _goods_places(slot: int) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = _goods_places_q60(slot)
	ValleyLife.QE("valley_land._goods_places", _qt)
	return _qr


func _goods_places_q60(slot: int) -> Array[String]:
	var out: Array[String] = [""]
	var conts: Dictionary = _ledger().slot_state(slot).get("containers", {})
	var ids := conts.keys()
	ids.sort()
	for cid: Variant in ids:
		if (conts[cid] as Dictionary).get("goods") is Dictionary:
			out.append(String(cid))
	return out


## Throws out the catch that has spoilt by `at_tick` (on the body and in chests); the purse loses what was carried.
func _throw_out_spoilt(slot: int, at_tick: int = -1) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _throw_out_spoilt_q60(slot, at_tick)
	ValleyLife.QE("valley_land._throw_out_spoilt", _qt)
	return _qr


func _throw_out_spoilt_q60(slot: int, at_tick: int = -1) -> int:
	if not _ledger_on(slot):
		return 0
	var led := _ledger()
	var good := _fish_good()
	var thrown := 0
	var based := false
	for cid: String in _goods_places(slot):
		var any := false
		for r: Dictionary in led.goods_rows(slot, cid):
			if String(r.get("id", "")) == good and String(fish_freshness(r, at_tick).get("state", "fresh")) == "spoiled":
				any = true
		if not any:
			continue
		if not based:
			_reconcile(slot)     # the purse's base first, so what is thrown out reaches the purse as a change
			based = true
		var keep: Array = []
		for r2: Dictionary in led.take_goods(slot, good, led.goods_count(slot, good, cid), cid):
			if String(fish_freshness(r2, at_tick).get("state", "fresh")) == "spoiled":
				thrown += int(r2.get("count", 0))
			else:
				keep.append(r2)
		led.put_goods_rows(slot, keep, cid)
	if thrown > 0:
		_reconcile(slot)
		if slot == _slot():
			_toast(line("spoilt"))
	return thrown


## Lands `n` fish in the creel: Meat & Fish in the ledger, marked with the tick they were caught.
func _land_catch(slot: int, n: int) -> void:
	var _qt := ValleyLife.QB()
	_land_catch_q60(slot, n)
	ValleyLife.QE("valley_land._land_catch", _qt)


func _land_catch_q60(slot: int, n: int) -> void:
	if n <= 0:
		return
	if not _ledger_on(slot):
		_give(slot, StringName(_fish_good()), n)
		return
	_reconcile(slot)    # the purse's base first, so the catch reaches the purse as a change
	_ledger().add_goods(slot, _fish_good(), n, {"freshness": "fresh", "fresh_tick": _tick_now(), "src": "n_land", "unit_kg": 0.5})
	_reconcile(slot)


## Salts up to `qty` fresh fish of the creel (the oldest first). Returns how many were salted.
func _salt_catch(slot: int, qty: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _salt_catch_q60(slot, qty)
	ValleyLife.QE("valley_land._salt_catch", _qt)
	return _qr


func _salt_catch_q60(slot: int, qty: int) -> int:
	return salt_in_ledger(_ledger(), slot, qty) if _ledger_on(slot) else 0


## The K page's "salt the catch" names a fish by its catch id; the valley's catch lies in the ledger, which has stacks
## and no such ids. This one stands for "a fresh fish of the ledger's creel".
const LEDGER_CATCH := 2147483001


## A fish salted from the K page: the rule and the price of the bank's own card (a copper of salt a fish).
static func salt_one(session: Object, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = salt_one_q60(session, slot)
	ValleyLife.QE("valley_land.salt_one", _qt)
	return _qr


static func salt_one_q60(session: Object, slot: int) -> Dictionary:
	var m9: Variant = session.get(&"m9_world") if session != null else null
	var led: ItemLedger = (m9 as Object).get(&"item_ledger") as ItemLedger if m9 is Object else null
	var surf: ValleySurfaces = session.get(&"surfaces") as ValleySurfaces if session != null else null
	if led == null or not led.is_slot_active(slot) or surf == null or int(ledger_creel(session, slot)["fresh"]) <= 0:
		return {"ok": false, "error": "unknown_catch"}
	if surf.coin_of(slot) < 1:
		return {"ok": false, "error": "insufficient_coin"}
	if salt_in_ledger(led, slot, 1) != 1:
		return {"ok": false, "error": "unknown_catch"}
	surf.credit_coin(slot, -1)
	return {"ok": true, "catch_id": LEDGER_CATCH, "salted": true}


static func salt_in_ledger(led: ItemLedger, slot: int, qty: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = salt_in_ledger_q60(led, slot, qty)
	ValleyLife.QE("valley_land.salt_in_ledger", _qt)
	return _qr


static func salt_in_ledger_q60(led: ItemLedger, slot: int, qty: int) -> int:
	if qty <= 0:
		return 0
	var good := String(cfg("fishing").get("good", "meat_fish"))
	var left := qty
	var back: Array = []
	for r: Dictionary in led.take_goods(slot, good, led.goods_count(slot, good)):
		var cnt := int(r.get("count", 0))
		if left > 0 and r.has("fresh_tick") and String(r.get("freshness_state", "fresh")) == "fresh":
			var k := mini(left, cnt)
			var salted := r.duplicate(true)
			salted["count"] = k
			salted["freshness_state"] = "salted"
			back.append(salted)
			left -= k
			if cnt > k:
				var rest := r.duplicate(true)
				rest["count"] = cnt - k
				back.append(rest)
		else:
			back.append(r)
	led.put_goods_rows(slot, back)
	return qty - left


func _unsalted(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _unsalted_q60(slot)
	ValleyLife.QE("valley_land._unsalted", _qt)
	return _qr


func _unsalted_q60(slot: int) -> int:
	var n := 0
	for r: Dictionary in creel_rows(slot):
		if String(r.get("freshness_state", "fresh")) == "fresh":
			n += int(r.get("count", 0))
	return n


## FarmingFishingSim keeps its own creel (other scenes read it); in the valley the catch lives in the ledger, so any
## fish there move into it and leave the sim. `credited`: a save from before the move, whose fish were counted in the
## purse's Meat & Fish already (they are re-marked, not added); otherwise (a cast through the ledger page) they are new.
func _sweep_sim_creel(slot: int, credited: bool) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _sweep_sim_creel_q60(slot, credited)
	ValleyLife.QE("valley_land._sweep_sim_creel", _qt)
	return _qr


func _sweep_sim_creel_q60(slot: int, credited: bool) -> int:
	var s := _session()
	if s == null or s.livelihoods == null or not _ledger_on(slot) or not s.livelihoods.farming_fishing.has_slot(slot):
		return 0
	var creel: Array = s.livelihoods.farming_fishing.ensure_slot(slot).get("fish_creel", [])
	if creel.is_empty():
		return 0
	var led := _ledger()
	var good := _fish_good()
	var fish: Array[Dictionary] = []
	for f_v: Variant in creel:
		var f: Dictionary = f_v if f_v is Dictionary else {}
		if f.is_empty() or bool(f.get("spoiled", false)):
			continue
		var salted := bool(f.get("salted", false))
		# The old freshness (1 caught .. 0 spoilt) read back on the ledger's curve: spoilt below a quarter, the decay
		# rate CraftProfile.compute_freshness gives at the land's ambient heat.
		var amb := float(cfg("fishing").get("ambient_c", 15.0))
		var tm := maxf(0.1, 1.0 + 0.07 * (amb - 10.0))
		var age_days := 0.75 * (1.0 - clampf(float(f.get("freshness", 1.0)), 0.0, 1.0)) * _spoil_days(salted) / tm
		fish.append({"freshness": "salted" if salted else "fresh", "fresh_tick": _tick_now() - int(age_days * 1440.0),
			"src": "n_land", "unit_kg": 0.5})
	creel.clear()
	_reconcile(slot)
	if credited:
		led.take_goods(slot, good, mini(fish.size(), led.goods_count(slot, good, "", 0)), "", 0)
	for o: Dictionary in fish:
		led.add_goods(slot, good, 1, o)
	_reconcile(slot)
	return fish.size()


## A journey saved before the tools were things: each tool the land's record held becomes a thing in the pack, once.
func _migrate_old_tools(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_migrate_old_tools_q60(slot)
	ValleyLife.QE("valley_land._migrate_old_tools", _qt)


func _migrate_old_tools_q60(slot: int) -> void:
	var rec := _ensure_slot(slot)
	var old: Dictionary = rec.get("tools", {}) if rec.get("tools") is Dictionary else {}
	if old.is_empty() or not _ledger_on(slot):
		return
	var keep := {}
	for t: Variant in old.keys():
		if bool(old[t]) and not has_tool(slot, String(t)) and not _mint_tool(slot, String(t)):
			keep[t] = true
	if keep.is_empty():
		rec.erase("tools")
	else:
		rec["tools"] = keep


# ------------------------------------------------------------------ the market

func _band() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _band_q60()
	ValleyLife.QE("valley_land._band", _qt)
	return _qr


func _band_q60() -> float:
	var s := _session()
	var ov: Variant = s.game_session.config_overrides if (s != null and s.game_session != null) else null
	if ov is Dictionary and (ov as Dictionary).has("economy.price_band"):
		return clampf(float((ov as Dictionary)["economy.price_band"]), 2.0, 8.0)
	return 4.0


## The market's multiplier (bp) for a board mean `base` with `glut` bp off it, kept within economy.price_band
## (1/band .. band) and the surfaces' own floor and ceiling.
static func glutted_bp(base: int, glut: int, band: float) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = glutted_bp_q60(base, glut, band)
	ValleyLife.QE("valley_land.glutted_bp", _qt)
	return _qr


static func glutted_bp_q60(base: int, glut: int, band: float) -> int:
	var lo := maxi(ValleySurfaces.MIN_PRICE_MULT_BP, int(ceil(float(BP) / band)))
	var hi := mini(ValleySurfaces.MAX_PRICE_MULT_BP, int(floor(float(BP) * band)))
	# Cloud W (AUDIT_2 #3): a negative glut is a dearth (the player bought the stalls bare): the price rises.
	return clampi(int(round(float(base) * float(BP - clampi(glut, -BP, BP)) / float(BP))), lo, hi)


## (whole measures, bunches over) in `bunches` when a measure takes `per`.
static func whole_measures(bunches: int, per: int) -> Vector2i:
	var _qt := ValleyLife.QB()
	var _qr: Vector2i = whole_measures_q60(bunches, per)
	ValleyLife.QE("valley_land.whole_measures", _qt)
	return _qr


static func whole_measures_q60(bunches: int, per: int) -> Vector2i:
	return Vector2i(bunches / maxi(per, 1), bunches % maxi(per, 1))


## The market's purse a day on: at most `step` nearer to `mean`, from either side (data market.purse_*). It paid for every
## sale and was never filled again, so a town that had bought 2000 copper's worth could buy nothing more for good.
static func purse_after_day(coin: int, mean: int, step: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = purse_after_day_q60(coin, mean, step)
	ValleyLife.QE("valley_land.purse_after_day", _qt)
	return _qr


static func purse_after_day_q60(coin: int, mean: int, step: int) -> int:
	return coin + clampi(mean - coin, -maxi(step, 0), maxi(step, 0))


## The glut a day later: it eases by `decay` (a share kept), by at least `least` bp, and always falls while there is any.
static func glut_after_day(before: int, decay: float, least: int = 1) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = glut_after_day_q60(before, decay, least)
	ValleyLife.QE("valley_land.glut_after_day", _qt)
	return _qr


static func glut_after_day_q60(before: int, decay: float, least: int = 1) -> int:
	if before < 0:   # a dearth eases the same way, towards the board's mean
		return -glut_after_day(-before, decay, least)
	return maxi(0, mini(before - maxi(least, 1), int(floor(float(before) * clampf(decay, 0.0, 1.0)))))


## The market's step for `g` (data/ai/land.json market): a thin market (luxury) moves more a unit than a staple.
static func step_of(m: Dictionary, key: String, g: String, fallback: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = step_of_q60(m, key, g, fallback)
	ValleyLife.QE("valley_land.step_of", _qt)
	return _qr


static func step_of_q60(m: Dictionary, key: String, g: String, fallback: int) -> int:
	var by: Variant = m.get(key + "_by_good", {})
	if by is Dictionary and (by as Dictionary).has(g):
		return int((by as Dictionary)[g])
	return int(m.get(key, fallback))


## The share of `g`'s glut left a day later: `glut_keep_per_day` (by good) for a glut the player sold into the stalls,
## `decay_per_day` for a dearth he bought them into (`glut` < 0).
static func keep_of(m: Dictionary, g: String, glut: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = keep_of_q60(m, g, glut)
	ValleyLife.QE("valley_land.keep_of", _qt)
	return _qr


static func keep_of_q60(m: Dictionary, g: String, glut: int) -> float:
	var ease := float(m.get("decay_per_day", 0.5))
	if glut < 0:
		return ease
	var by: Variant = m.get("glut_keep_per_day_by_good", {})
	if by is Dictionary and (by as Dictionary).has(g):
		return float((by as Dictionary)[g])
	return float(m.get("glut_keep_per_day", ease))


## The glut of `g` after one more unit is sold, or bought: the one step both the price path and the ledger walk. A unit
## bought out of a glut clears it by the step that made it, a unit sold into a dearth eases it by the step that made that,
## and neither goes past the board's mean: so going to and fro leads back over the same prices.
static func glut_step(m: Dictionary, g: String, glut: int, buying: bool) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = glut_step_q60(m, g, glut, buying)
	ValleyLife.QE("valley_land.glut_step", _qt)
	return _qr


static func glut_step_q60(m: Dictionary, g: String, glut: int, buying: bool) -> int:
	glut = maxi(glut, -step_of(m, "dearth_max_bp", g, 3000))      # what is over the bound (shown_dearth) is not there
	var sell_step := step_of(m, "glut_step_bp", g, 300)
	var buy_step := step_of(m, "dearth_step_bp", g, 300)
	if buying:
		return maxi(0, glut - sell_step) if glut > 0 else maxi(glut - buy_step, -step_of(m, "dearth_max_bp", g, 3000))
	return mini(0, glut + buy_step) if glut < 0 else mini(glut + sell_step, step_of(m, "glut_max_bp", g, 3000))


## As price_path for goods sold in town `sid` whose board stands at `board_bp`: with the glut the player left there
## (ValleyShare: a load sold by the carter).
func town_path(sid: int, good: StringName, qty: int, board_bp: int) -> PackedInt32Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedInt32Array = town_path_q60(sid, good, qty, board_bp)
	ValleyLife.QE("valley_land.town_path", _qt)
	return _qr


func town_path_q60(sid: int, good: StringName, qty: int, board_bp: int) -> PackedInt32Array:
	return path_of(market_for(String(good), _in_season(board_bp, good), sid), String(good), _in_season(board_bp, good), glut_bp_of_town(sid, good) if good in GLUT_GOODS else 0, qty, false, _band())


## Sells `qty` of `good` for the player in a town he is not in, as far as `coin` goes there: {sold, sum}. The stalls of
## that town are the fuller for it (the same glut the waystone's price word and his own next visit read).
func sell_in_town(sid: int, good: StringName, qty: int, board_bp: int, coin: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = sell_in_town_q60(sid, good, qty, board_bp, coin)
	ValleyLife.QE("valley_land.sell_in_town", _qt)
	return _qr


func sell_in_town_q60(sid: int, good: StringName, qty: int, board_bp: int, coin: int) -> Dictionary:
	var s := _session()
	if s != null:
		_glut_follow_town(s)
	var r := ValleyShare.sale(String(good), town_path(sid, good, qty, board_bp), coin)
	if int(r["sold"]) > 0 and good in GLUT_GOODS:
		var here := sid == int(shared.get("glut_sid", 0))
		var away: Dictionary = shared.get("glut_away", {})
		var tg: Dictionary = shared["glut"] if here else away.get(str(sid), {})
		tg[String(good)] = _glut_after(market_for(String(good), _in_season(board_bp, good), sid), String(good), int(tg.get(String(good), 0)), int(r["sold"]), false)
		if int(tg[String(good)]) == 0:
			tg.erase(String(good))
		if here:
			_apply_market()
		else:
			away[str(sid)] = tg
			shared["glut_away"] = away
	return r


## The multiplier of `g` as it stands and after each of `qty` units sold (or bought) one after another.
static func path_of(m: Dictionary, g: String, base: int, glut: int, qty: int, buying: bool, band: float) -> PackedInt32Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedInt32Array = path_of_q60(m, g, base, glut, qty, buying, band)
	ValleyLife.QE("valley_land.path_of", _qt)
	return _qr


static func path_of_q60(m: Dictionary, g: String, base: int, glut: int, qty: int, buying: bool, band: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var at := glut
	out.append(glutted_bp(base, at, band))
	for _i in qty:
		at = glut_step(m, g, at, buying)
		out.append(glutted_bp(base, at, band))
	return out


## The market's multiplier for `good` with the glut taken off the board's own price, within the band.
func _apply_market() -> void:
	var _qt := ValleyLife.QB()
	_apply_market_q60()
	ValleyLife.QE("valley_land._apply_market", _qt)


func _apply_market_q60() -> void:
	var s := _session()
	if s == null or s.surfaces == null:
		return
	_glut_follow_town(s)
	var mk: Dictionary = s.surfaces.market
	var mult: Dictionary = mk.get("price_mult_bp", {})
	var base: Dictionary = shared.get("base_bp", {})
	var glut: Dictionary = shared.get("glut", {})
	var band := _band()
	for g: StringName in GLUT_GOODS:
		if not mult.has(g) and int(glut.get(String(g), 0)) == 0 and not _written_bp.has(g):
			continue
		var cur := int(mult.get(g, BP))
		if not _written_bp.has(g) or cur != int(_written_bp[g]):
			base[String(g)] = cur                  # the board (or a load) set it: that is the mean
		var b := int(base.get(String(g), cur))
		var eff := glutted_bp(_in_season(b, g), int(glut.get(String(g), 0)), band)
		mult[g] = eff
		_written_bp[g] = eff
		var left := day_stock_left(String(g))
		if left >= 0 and mk.get("stock") is Dictionary:
			var stock: Dictionary = mk["stock"]
			stock[g] = mini(int(stock.get(g, 0)), left)
	shared["base_bp"] = base
	mk["price_mult_bp"] = mult


## Cloud W (audit 1 item 5): a glut is the town's own. When the market the player stands in is another town's (the
## valley's board follows the settlement the player travelled to), the glut of the town left waits in `glut_away` and
## the new town's own comes back, so a price learnt for that town is the price met there.
func _glut_follow_town(s: ValleySession) -> void:
	var _qt := ValleyLife.QB()
	_glut_follow_town_q60(s)
	ValleyLife.QE("valley_land._glut_follow_town", _qt)


func _glut_follow_town_q60(s: ValleySession) -> void:
	var sid := int(s.active_settlement_id)
	if not shared.has("glut_sid"):
		shared["glut_sid"] = sid
		return
	var was := int(shared.get("glut_sid", sid))
	if was == sid:
		return
	var away: Dictionary = shared.get("glut_away", {})
	if not (shared.get("glut", {}) as Dictionary).is_empty():
		away[str(was)] = shared["glut"]
	shared["glut"] = away.get(str(sid), {})
	away.erase(str(sid))
	shared["glut_away"] = away
	shared["glut_sid"] = sid
	shared["base_bp"] = {}
	_written_bp.clear()


## ValleySurfaces.unit_mult: the board once `k` units of one trade are done, at the market of the town he stands in and at the
## country's own stalls alike.
func unit_bp(op: StringName, good: StringName, market_id: StringName, mult_bp: int, k: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = unit_bp_q60(op, good, market_id, mult_bp, k)
	ValleyLife.QE("valley_land.unit_bp", _qt)
	return _qr


func unit_bp_q60(op: StringName, good: StringName, market_id: StringName, mult_bp: int, k: int) -> int:
	if shared.is_empty() or not (good in GLUT_GOODS):
		return mult_bp
	var home := market_id == &""
	if home and k == 0:
		return mult_bp                                   # the board has the glut in it already (_apply_market)
	var s := _session()
	var sid := town_of(market_id) if not home else int(s.active_settlement_id) if s != null else int(shared.get("glut_sid", 0))
	var base := mult_bp
	if home and sid == int(shared.get("glut_sid", sid)) and int(_written_bp.get(good, -1)) == mult_bp:
		base = _in_season(base_bp(good), good)      # as _apply_market wrote the board: the season, then his glut
	return glutted_bp(base, _glut_after(market_for(String(good), base, sid), String(good), glut_bp_of_town(sid, good), k, op == &"buy"), _band())


## The settlement a country market (SettlementServices) belongs to.
func town_of(market_id: StringName) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = town_of_q60(market_id)
	ValleyLife.QE("valley_land.town_of", _qt)
	return _qr


func town_of_q60(market_id: StringName) -> int:
	var m: Dictionary = (_surfaces_bound as ValleySurfaces).market_of(market_id) if _surfaces_bound != null else {}
	var sid := int(m.get("settlement", 0))
	return sid if sid != 0 else RealmRng.hash_string(String(market_id)) & 0x7FFFFFFF


## Every applied sale and purchase through the bus, at the market of the town the player stands in or at a country town's
## stall (args.market): the good gluts, or grows dear, there.
func _on_surface_command(rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_surface_command_q60(rec)
	ValleyLife.QE("valley_land._on_surface_command", _qt)


func _on_surface_command_q60(rec: Dictionary) -> void:
	var op := StringName(rec.get("op", &""))
	if op not in [&"sell", &"buy"]:
		return
	var a: Dictionary = rec.get("args", {})
	_traded(int(rec.get("player_slot", 0)), op, String(a.get("good", a.get("item", ""))), int(a.get("qty", 1)), StringName(str(a.get("market", ""))))


func _on_sold_aside(slot: int, good: StringName, qty: int, market_id: StringName = &"") -> void:
	var _qt := ValleyLife.QB()
	_on_sold_aside_q60(slot, good, qty, market_id)
	ValleyLife.QE("valley_land._on_sold_aside", _qt)


func _on_sold_aside_q60(slot: int, good: StringName, qty: int, market_id: StringName = &"") -> void:
	_traded(slot, &"sell", String(good), qty, market_id)


func _traded(slot: int, op: StringName, g: String, qty: int, market_id: StringName) -> void:
	var _qt := ValleyLife.QB()
	_traded_q60(slot, op, g, qty, market_id)
	ValleyLife.QE("valley_land._traded", _qt)


func _traded_q60(slot: int, op: StringName, g: String, qty: int, market_id: StringName) -> void:
	if shared.is_empty() or not (StringName(g) in GLUT_GOODS) or qty <= 0:
		return
	if _session() != null:
		_glut_follow_town(_session())
	var here := int(shared.get("glut_sid", 0))
	var sid := here if market_id == &"" else town_of(market_id)
	var base := _in_season(base_bp(StringName(g)), StringName(g))
	if market_id != &"":
		base = int((_surfaces_bound as ValleySurfaces).market_of(market_id).get("price_mult_bp", {}).get(StringName(g), BP))
	var glut: Dictionary = shared["glut"]
	if sid != here:
		var away: Dictionary = shared.get("glut_away", {})
		shared["glut_away"] = away
		if not away.has(str(sid)):
			away[str(sid)] = {}
		glut = away[str(sid)]
	var before := int(glut.get(g, 0))
	var after := _glut_after(market_for(g, base, sid), g, before, qty, op == &"buy")
	glut[g] = after
	if after == 0:
		glut.erase(g)
	if op == &"sell":
		var sold: Dictionary = _ensure_slot(slot)["sold"]
		sold[g] = int(sold.get(g, 0)) + qty
	_apply_market()     # a sold fish leaves the ledger through the purse (ValleyPurse.reconcile: the oldest first)
	var at := int(cfg("market").get("notice_at_bp", 1200))
	if op == &"sell" and sid == here and before < at and after >= at and slot == _slot():
		_toast(line("glut") % ValleySurfaces.display_name(StringName(g)))


static func _glut_after(m: Dictionary, g: String, before: int, qty: int, buying: bool) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _glut_after_q60(m, g, before, qty, buying)
	ValleyLife.QE("valley_land._glut_after", _qt)
	return _qr


static func _glut_after_q60(m: Dictionary, g: String, before: int, qty: int, buying: bool) -> int:
	var at := before
	for _i in qty:
		var next := glut_step(m, g, at, buying)
		if next == at:
			break
		at = next
	return at


func glut_bp(good: StringName) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = glut_bp_q60(good)
	ValleyLife.QE("valley_land.glut_bp", _qt)
	return _qr


func glut_bp_q60(good: StringName) -> int:
	return int((shared.get("glut", {}) as Dictionary).get(String(good), 0))


## Is the town in want of `g`: does the Chronicle's own board ask market.short_at_bp of its base price or more? Asked of the
## day_stock_goods (grain) and want_goods (stone) alone: cloth or luxury may stand that high in any good year.
func in_want(g: String, board_bp := -1) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = in_want_q60(g, board_bp)
	ValleyLife.QE("valley_land.in_want", _qt)
	return _qr


func in_want_q60(g: String, board_bp := -1) -> bool:
	var asks := board_bp if board_bp >= 0 else int((shared.get("base_bp", {}) as Dictionary).get(g, BP))
	var m := cfg("market")
	return (g in (m.get("day_stock_goods", []) as Array) or g in (m.get("want_goods", []) as Array)) and asks >= int(cfg("market").get("short_at_bp", 15000))


## The market's steps for `g` as things stand: a town in want pays its price for the first measures only (cloud W). The price
## path and the ledger read the same steps here, so nobody gains by selling a hungry town its grain and buying it back.
## In a place of the open country (`sid`) what it lives by and what it sends for go by the cartload, in smaller steps (LandWorth).
func market_for(g: String, board_bp := -1, sid := 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = market_for_q60(g, board_bp, sid)
	ValleyLife.QE("valley_land.market_for", _qt)
	return _qr


func market_for_q60(g: String, board_bp := -1, sid := 0) -> Dictionary:
	var m := cfg("market")
	var asks := board_bp if board_bp >= 0 else base_bp(StringName(g))
	var share := LandWorth.load_share(_session(), sid, g)
	return shown_dearth(want_steps(m, g) if in_want(g, board_bp) else (load_steps(m, g, share) if share < 1.0 else m), g, asks, _band())


## The market's steps for `g`, both ways, at `share` of themselves.
static func load_steps(m: Dictionary, g: String, share: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = load_steps_q60(m, g, share)
	ValleyLife.QE("valley_land.load_steps", _qt)
	return _qr


static func load_steps_q60(m: Dictionary, g: String, share: float) -> Dictionary:
	var out := m.duplicate()
	for k: String in ["glut_step_bp", "dearth_step_bp"]:
		var by: Dictionary = (m.get(k + "_by_good", {}) as Dictionary).duplicate()
		by[g] = maxi(1, roundi(float(step_of(m, k, g, 300)) * share))
		out[k + "_by_good"] = by
	return out


## A town in want goes by short_glut_step_bp both ways: what he sells it stills the want, what he buys (or had bought before
## the want came) makes it dearer, by one step, so to and fro leads over the same prices.
static func want_steps(m: Dictionary, g: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = want_steps_q60(m, g)
	ValleyLife.QE("valley_land.want_steps", _qt)
	return _qr


static func want_steps_q60(m: Dictionary, g: String) -> Dictionary:
	var out := m.duplicate()
	for k: Array in [["glut_step_bp_by_good", "short_glut_step_bp", 1500], ["dearth_step_bp_by_good", "short_glut_step_bp", 1500], ["glut_max_bp_by_good", "short_glut_max_bp", 8000]]:
		var by: Dictionary = (m.get(k[0], {}) as Dictionary).duplicate()
		by[g] = int(m.get(k[1], k[2]))
		out[k[0]] = by
	return out


static var planted_hidden_dearth := false     # tests: a dearth above the price's ceiling counts, as before


## No dearth beyond what the price can show. Above the ceiling (glutted_bp) it was hidden: he bought the stalls bare, burnt the
## granary, and the first twenty measures he sold back only worked off a dearth nobody saw, each at the full famine price.
static func shown_dearth(m: Dictionary, g: String, base: int, band: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = shown_dearth_q60(m, g, base, band)
	ValleyLife.QE("valley_land.shown_dearth", _qt)
	return _qr


static func shown_dearth_q60(m: Dictionary, g: String, base: int, band: float) -> Dictionary:
	var most := step_of(m, "dearth_max_bp", g, 3000)
	var hi := mini(ValleySurfaces.MAX_PRICE_MULT_BP, int(floor(float(BP) * band)))
	var room := maxi(0, int(ceil(float(hi) * float(BP) / float(maxi(base, 1)))) - BP)
	if planted_hidden_dearth or room >= most:
		return m
	var out := m.duplicate()
	var by: Dictionary = (m.get("dearth_max_bp_by_good", {}) as Dictionary).duplicate()
	by[g] = room
	out["dearth_max_bp_by_good"] = by
	return out


## How many more of `g` the stalls sell today (market.day_stock_goods: until its dearth is full); -1: no such bound.
func day_stock_left(g: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = day_stock_left_q60(g)
	ValleyLife.QE("valley_land.day_stock_left", _qt)
	return _qr


func day_stock_left_q60(g: String) -> int:
	var m := cfg("market")
	if in_want(g) or not (g in (m.get("day_stock_goods", []) as Array)):
		return -1
	var dearth := maxi(0, -int((shared.get("glut", {}) as Dictionary).get(g, 0)))
	return maxi(0, step_of(m, "dearth_max_bp", g, 3000) - dearth) / maxi(1, step_of(m, "dearth_step_bp", g, 300))


## Cloud W (AUDIT_2 #3): the glut (negative: dearth) the player left on `good` in town `sid`: the market he stands in
## for the town he is in, else what waits in glut_away for that town.
func glut_bp_of_town(sid: int, good: StringName) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = glut_bp_of_town_q60(sid, good)
	ValleyLife.QE("valley_land.glut_bp_of_town", _qt)
	return _qr


func glut_bp_of_town_q60(sid: int, good: StringName) -> int:
	if sid == int(shared.get("glut_sid", sid)):
		return glut_bp(good)
	var tg: Variant = (shared.get("glut_away", {}) as Dictionary).get(str(sid), {})
	return int((tg as Dictionary).get(String(good), 0)) if tg is Dictionary else 0


## What a unit sold in town `sid` now would go at (bp), on a board of `board_bp` there with the player's own glut or dearth.
func town_mult_bp(sid: int, good: StringName, board_bp: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = town_mult_bp_q60(sid, good, board_bp)
	ValleyLife.QE("valley_land.town_mult_bp", _qt)
	return _qr


func town_mult_bp_q60(sid: int, good: StringName, board_bp: int) -> int:
	var base := _in_season(board_bp, good)
	return glutted_bp(base, _glut_after(market_for(String(good), base, sid), String(good), glut_bp_of_town(sid, good), 1, false), _band())


## Cloud WE: the board's price in this season (ValleyWeSeasons.worth), the same for him who buys and him who sells.
func _in_season(board_bp: int, good: StringName) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _in_season_q60(board_bp, good)
	ValleyLife.QE("valley_land._in_season", _qt)
	return _qr


func _in_season_q60(board_bp: int, good: StringName) -> int:
	return roundi(float(board_bp) * ValleyWeSeasons.worth(_session(), String(good)))


func base_bp(good: StringName) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = base_bp_q60(good)
	ValleyLife.QE("valley_land.base_bp", _qt)
	return _qr


func base_bp_q60(good: StringName) -> int:
	return int((shared.get("base_bp", {}) as Dictionary).get(String(good), BP))


# ------------------------------------------------------------------ the interact key

## The places in reach of `pos`, as InteractPick candidates (LivingValley.interact_candidates).
func interact_candidates(pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q60(pos)
	ValleyLife.QE("valley_land.interact_candidates", _qt)
	return _qr


func interact_candidates_q60(pos: Vector3) -> Array:
	var out: Array = []
	for id: String in places.keys():
		var p: Dictionary = places[id]
		var at: Vector3 = p["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() > float(p["reach"]) + 0.5:
			continue
		out.append({"id": "land:" + id, "kind": "land", "ref": id, "label": String(p["label"]), "words": words_for(_slot(), id),
			"pos": Vector3(at.x, pos.y, at.z), "reach": float(p["reach"]), "fixed": true})
	return out


## The HUD's words for a candidate of ours: what the key does there (play review item 30), not the place's name.
static func prompt_for(t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = prompt_for_q60(t)
	ValleyLife.QE("valley_land.prompt_for", _qt)
	return _qr


static func prompt_for_q60(t: Dictionary) -> String:
	return "[@interact] %s" % String(t.get("words", t.get("label", ScreenWords.w("valley.land.look"))))


## What the interact key does at `place_id` for `slot` now (data places[].prompt): the player's own work once the
## place is his to work (a rod, a pick, a bow, the strip's lease, animals in the pen); else the keeper's trade while the
## keeper is there; else a look over the place, saying when the keeper is back.
func words_for(slot: int, place_id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = words_for_q60(slot, place_id)
	ValleyLife.QE("valley_land.words_for", _qt)
	return _qr


func words_for_q60(slot: int, place_id: String) -> String:
	var p: Dictionary = places.get(place_id, {})
	var row: Dictionary = p.get("row", {})
	var pw: Dictionary = row.get("prompt", {})
	if pw.is_empty():
		return String(p.get("label", ScreenWords.w("valley.land.look")))
	var own := false
	match String(p.get("kind", "")):
		"field":
			own = rented(slot)
		"fishing":
			if angling.out_for(slot):
				return angling.words()
			own = has_tool(slot, "rod")
		"quarry":
			own = has_tool(slot, "pick")
		"hunt":
			own = has_tool(slot, "bow")
		"pen":
			var rec := _ensure_slot(slot)
			own = int(rec["hens"]) + int(rec["goats"]) > 0
		"hiring":
			own = not keeper_here(place_id) and _ensure_slot(slot).has("hands") and not (hands.rec_of(slot)["list"] as Array).is_empty()
		"share":
			own = ValleyShare.of(host).has_load(slot) and keeper_here(place_id)
	if own and pw.has("own"):
		return String(pw["own"])
	if keeper_here(place_id) and pw.has("trade"):
		return String(pw["trade"])
	if _keeper_row(place_id).is_empty():
		return String(pw.get("shut", p.get("label", ScreenWords.w("valley.land.look"))))
	return "%s (%s)" % [String(pw.get("shut", p.get("label", ScreenWords.w("valley.land.look")))), keeper_back_hint(place_id).to_lower()]


# ------------------------------------------------------------------ the keepers' hours (play review item 12)

## The keeper's row of `place_id` (data places[].keeper).
func _keeper_row(place_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _keeper_row_q60(place_id)
	ValleyLife.QE("valley_land._keeper_row", _qt)
	return _qr


func _keeper_row_q60(place_id: String) -> Dictionary:
	return ((places.get(place_id, {}) as Dictionary).get("row", {}) as Dictionary).get("keeper", {}) as Dictionary


## Is the place's keeper there now (the sky's hour within the keeper's `hours`)? A place with no keeper always is.
func keeper_here(place_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = keeper_here_q60(place_id)
	ValleyLife.QE("valley_land.keeper_here", _qt)
	return _qr


func keeper_here_q60(place_id: String) -> bool:
	var k := _keeper_row(place_id)
	if k.is_empty():
		return true
	var hrs: Array = k.get("hours", [0, 24])
	var h := _hour()
	return h >= float(hrs[0]) and h < float(hrs[1])


const _HOUR_WORDS := ["midnight", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven",
	"noon", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"]


func _back_at(place_id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _back_at_q60(place_id)
	ValleyLife.QE("valley_land._back_at", _qt)
	return _qr


func _back_at_q60(place_id: String) -> String:
	var hrs: Array = _keeper_row(place_id).get("hours", [6, 20])
	return String(_HOUR_WORDS[posmod(int(hrs[0]), 24)])


## "The buyer has gone home; come back after six."
func keeper_gone_line(place_id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = keeper_gone_line_q60(place_id)
	ValleyLife.QE("valley_land.keeper_gone_line", _qt)
	return _qr


func keeper_gone_line_q60(place_id: String) -> String:
	return line("keeper_gone") % [String(_keeper_row(place_id).get("who", ScreenWords.w("valley.land.the_keeper"))), _back_at(place_id)]


## "The buyer is back at six" (a shut button's hint).
func keeper_back_hint(place_id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = keeper_back_hint_q60(place_id)
	ValleyLife.QE("valley_land.keeper_back_hint", _qt)
	return _qr


func keeper_back_hint_q60(place_id: String) -> String:
	return line("keeper_gone_hint") % [String(_keeper_row(place_id).get("who", ScreenWords.w("valley.land.the_keeper"))), _back_at(place_id)]


## A choice that is a trade with the keeper (buying, renting, seed, fodder, selling): only while the keeper is there.
## The player's own work at the place (till, water, cast, dig, hunt, feed from his grain, collect, eat) goes on.
static func is_trade(choice_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_trade_q60(choice_id)
	ValleyLife.QE("valley_land.is_trade", _qt)
	return _qr


static func is_trade_q60(choice_id: String) -> bool:
	return choice_id.begins_with("buy:") or choice_id.begins_with("sow:") or choice_id.begins_with("sell:") \
		or choice_id.begins_with("order:") or choice_id.begins_with("hire:") or choice_id.begins_with("share:") or choice_id in ["rent", "fodder", "ask"]


var _card_keeper_was := true

## An open card whose keeper goes home while it is open closes (the buyer's: nothing is left on it) or loses its
## trades (the others: the player's own work stays), with the keeper's going said.
func _watch_keeper() -> void:
	var _qt := ValleyLife.QB()
	_watch_keeper_q60()
	ValleyLife.QE("valley_land._watch_keeper", _qt)


func _watch_keeper_q60() -> void:
	if not card_open():
		return
	var here := keeper_here(_card_place)
	if here == _card_keeper_was:
		return
	_card_keeper_was = here
	if here:
		_present({})
		return
	var gone := keeper_gone_line(_card_place)
	if String((places.get(_card_place, {}) as Dictionary).get("kind", "")) == "buyer":
		_card.dismiss()
		_toast(gone)
		return
	_present({"title": String((places.get(_card_place, {}) as Dictionary).get("label", "")), "text": gone})


## The interact key on a candidate of ours: the place's card.
func interact(t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q60(t)
	ValleyLife.QE("valley_land.interact", _qt)
	return _qr


func interact_q60(t: Dictionary) -> bool:
	var id := String(t.get("ref", ""))
	if not places.has(id):
		return false
	if angling.out_for(_slot()):
		angling.press()
		return true
	if id.begins_with(ValleyHunt.PREFIX):
		last_result = hunt.dress(_slot(), id)
		last_line = String(last_result["line"])
		_toast(last_line)
		worked.emit(_slot(), "dress", last_result)
		return true
	open_card(_slot(), id)
	return true


# ------------------------------------------------------------------ the card

func open_card(slot: int, place_id: String) -> void:
	var _qt := ValleyLife.QB()
	open_card_q60(slot, place_id)
	ValleyLife.QE("valley_land.open_card", _qt)


func open_card_q60(slot: int, place_id: String) -> void:
	_catch_up()
	_card_slot = slot
	_card_place = place_id
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "LandCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get("hud_orchestrator"), slot)
	_card_keeper_was = keeper_here(place_id)
	_present({})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q60()
	ValleyLife.QE("valley_land.card_open", _qt)
	return _qr


func card_open_q60() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func card() -> InteractionCardPresenter:
	var _qt := ValleyLife.QB()
	var _qr: InteractionCardPresenter = card_q60()
	ValleyLife.QE("valley_land.card", _qt)
	return _qr


func card_q60() -> InteractionCardPresenter:
	return _card


## The index of choice `id` on the card now (-1 when it is not offered or not enabled).
func choice_index(id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = choice_index_q60(id)
	ValleyLife.QE("valley_land.choice_index", _qt)
	return _qr


func choice_index_q60(id: String) -> int:
	for i in card_choices.size():
		var c: Dictionary = card_choices[i]
		if String(c["id"]) == id:
			return i if bool(c.get("enabled", true)) else -1
	return -1


func _present(notice: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_q60(notice)
	ValleyLife.QE("valley_land._present", _qt)


func _present_q60(notice: Dictionary) -> void:
	var p: Dictionary = places.get(_card_place, {})
	var spec := card_spec(_card_slot, _card_place)
	spec["notice"] = notice
	card_choices = spec["choices"]
	if p.is_empty() and not _card_place.begins_with(ValleyHands.HAND) and _card_place != ValleyUpland.PLACE:
		return
	_card.present(spec)


func _on_card_choice(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q60(choice_id)
	ValleyLife.QE("valley_land._on_card_choice", _qt)


func _on_card_choice_q60(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	if choice_id.begins_with(ValleyHands.HAND) or choice_id == ValleyUpland.PLACE:      # from the bench to one of the hands, from the loader to the pines
		_card_place = choice_id
		_present({})
		return
	var out := choose(_card_slot, _card_place, choice_id)
	last_result = out
	last_line = String(out.get("line", ""))
	if bool(out.get("angling", false)):
		_card.dismiss()                    # the float is to be watched, not a card
		_toast(last_line)
		return
	if bool(out.get("gone", false)) or bool(out.get("close", false)):
		_card.dismiss()
		_toast(last_line)
		return
	if _card_keeper_was and not keeper_here(_card_place):   # the work ran past the keeper's hours
		_card_keeper_was = false
		last_line += " " + keeper_gone_line(_card_place)
		if String((places.get(_card_place, {}) as Dictionary).get("kind", "")) == "buyer":
			_card.dismiss()
			_toast(last_line)
			return
	_present({"title": String((places.get(_card_place, {}) as Dictionary).get("label", "")), "text": last_line})


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q60()
	ValleyLife.QE("valley_land._on_card_dismissed", _qt)


func _on_card_dismissed_q60() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _purse(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _purse_q60(slot)
	ValleyLife.QE("valley_land._purse", _qt)
	return _qr


func _purse_q60(slot: int) -> int:
	var s := _session()
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return 0
	if s.purse != null:
		s.purse.reconcile(slot)
	return s.surfaces.coin_of(slot)


func _goods(slot: int, good: StringName) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _goods_q60(slot, good)
	ValleyLife.QE("valley_land._goods", _qt)
	return _qr


func _goods_q60(slot: int, good: StringName) -> int:
	var s := _session()
	return s.surfaces.goods_of(slot, good) if (s != null and s.surfaces != null) else 0


func _pay(slot: int, cp: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _pay_q60(slot, cp)
	ValleyLife.QE("valley_land._pay", _qt)
	return _qr


func _pay_q60(slot: int, cp: int) -> bool:
	var s := _session()
	if cp <= 0:
		return true
	if s == null or s.surfaces == null or _purse(slot) < cp:
		return false
	s.surfaces.credit_coin(slot, -cp)
	_reconcile(slot)
	return true


## Puts `qty` of `good` in the slot's pack, or takes it out (`qty` < 0: a meal, an order handed over).
func _give(slot: int, good: StringName, qty: int) -> void:
	var _qt := ValleyLife.QB()
	_give_q60(slot, good, qty)
	ValleyLife.QE("valley_land._give", _qt)


func _give_q60(slot: int, good: StringName, qty: int) -> void:
	var s := _session()
	if qty == 0 or s == null or s.surfaces == null:
		return
	s.surfaces.credit_goods(slot, good, qty)
	_reconcile(slot)


## lane DG: goods out of the pack (a block set into the ground).
func _take_good(slot: int, good: StringName, qty: int) -> void:
	var _qt := ValleyLife.QB()
	_take_good_q60(slot, good, qty)
	ValleyLife.QE("valley_land._take_good", _qt)


func _take_good_q60(slot: int, good: StringName, qty: int) -> void:
	var s := _session()
	if qty > 0 and s != null and s.surfaces != null:
		s.surfaces.credit_goods(slot, good, -qty)
		_reconcile(slot)


func _reconcile(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_reconcile_q60(slot)
	ValleyLife.QE("valley_land._reconcile", _qt)


func _reconcile_q60(slot: int) -> void:
	var s := _session()
	if s == null:
		return
	if s.purse != null:
		s.purse.reconcile(slot)
	var deeds: Variant = s.get(&"deeds")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


## The hero's stamina for work: true (and spent) when there is `cost` in hand.
func _work(slot: int, cost: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _work_q60(slot, cost)
	ValleyLife.QE("valley_land._work", _qt)
	return _qr


func _work_q60(slot: int, cost: float) -> bool:
	var a := _actor(slot)
	if a == null or a.vitals == null:
		return true
	if a.vitals.stamina < cost or a.vitals.winded > 0.0:
		return false
	return a.vitals.spend(cost)


func _sim(slot: int, op: StringName, args: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _sim_q60(slot, op, args)
	ValleyLife.QE("valley_land._sim", _qt)
	return _qr


func _sim_q60(slot: int, op: StringName, args: Dictionary) -> Dictionary:
	var s := _session()
	if s == null:
		return {"ok": false, "error": "no session"}
	_sync_livelihoods_day()
	var r := s.submit_sim_command(slot, op, args)
	return r.get("result", {}) as Dictionary if bool(r.get("ok", false)) else {"ok": false, "error": String(r.get("error", "refused"))}


func _plot(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _plot_q60(slot)
	ValleyLife.QE("valley_land._plot", _qt)
	return _qr


func _plot_q60(slot: int) -> Dictionary:
	var s := _session()
	if s == null or s.livelihoods == null:
		return {}
	return (s.livelihoods.farming_fishing.ensure_slot(slot).get("plots", {}) as Dictionary).get(PLOT_ID, {}) as Dictionary


## The crops this season allows (their preferred seasons hold it; nothing frost-tender in winter).
func crops_in_season() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = crops_in_season_q60()
	ValleyLife.QE("valley_land.crops_in_season", _qt)
	return _qr


func crops_in_season_q60() -> Array:
	var se := season()
	var out: Array = []
	var ids := FarmingFishingSim.CROPS.keys()
	ids.sort()
	for cid: String in ids:
		var c: Dictionary = FarmingFishingSim.CROPS[cid]
		if se in (c["preferred_seasons"] as Array) and not (se == "winter" and bool(c["frost_sensitive"])):
			out.append(cid)
	return out


## The game minutes choice `choice_id` spends (play review item 13): the one number the button says and the work
## passes (data: field till/plant/water/harvest, fishing cast, quarry dig, hunt, pen feed/collect, eat).
static func minutes_of(choice_id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = minutes_of_q60(choice_id)
	ValleyLife.QE("valley_land.minutes_of", _qt)
	return _qr


static func minutes_of_q60(choice_id: String) -> int:
	var fc := cfg("field")
	var pc := cfg("pen")
	match choice_id:
		"till":
			return int(fc.get("till_min", 60))
		"water":
			return int(fc.get("water_min", 15))
		"harvest":
			return int(fc.get("harvest_min", 45))
		"cast":
			return int(cfg("fishing").get("cast_min", 20))
		"eat":
			return int((cfg("eat").get("meat_fish", {}) as Dictionary).get("minutes", 20))
		"dig":
			return int(cfg("quarry").get("dig_min", 45))
		"hunt":
			return int(cfg("hunt").get("hunt_min", 120))
		"feed", "fodder":
			return int(pc.get("feed_min", 15))
		"collect":
			return int(pc.get("collect_min", 15))
	if choice_id.begins_with("sow:"):
		return int(fc.get("plant_min", 30))
	if choice_id.begins_with("eat:"):
		return int((cfg("eat").get(choice_id.substr(4), {}) as Dictionary).get("minutes", 20))
	return 0


## "20 minutes", "1 hour", "2 hours", "1 hour 30 minutes".
static func span_words(minutes: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = span_words_q60(minutes)
	ValleyLife.QE("valley_land.span_words", _qt)
	return _qr


static func span_words_q60(minutes: int) -> String:
	var h := minutes / 60
	var m := minutes % 60
	var hw := ScreenWords.w("valley.land.hour", {"h": int(h), "h2": "" if h == 1 else "s"})
	var mw := ScreenWords.w("valley.land.minute", {"m": int(m), "m2": "" if m == 1 else "s"})
	if h == 0:
		return mw
	return hw if m == 0 else hw + " " + mw


## A button's words with the time its work takes: "Turn the soil (1 hour)", "Sow Wheat (4 for the seed, 30 minutes)".
static func with_time(text: String, minutes: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = with_time_q60(text, minutes)
	ValleyLife.QE("valley_land.with_time", _qt)
	return _qr


static func with_time_q60(text: String, minutes: int) -> String:
	if minutes <= 0:
		return text
	if text.ends_with(")"):
		return text.substr(0, text.length() - 1) + ", " + span_words(minutes) + ")"
	return "%s (%s)" % [text, span_words(minutes)]


static func _stock_word(n: int, mx: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _stock_word_q60(n, mx)
	ValleyLife.QE("valley_land._stock_word", _qt)
	return _qr


static func _stock_word_q60(n: int, mx: int) -> String:
	if n <= 0:
		return ScreenWords.w("valley.land.none_left")
	if n * 3 < mx:
		return ScreenWords.w("valley.land.thin")
	if n * 3 < mx * 2:
		return ScreenWords.w("valley.land.fair")
	return ScreenWords.w("valley.land.plenty")


## The card for `place_id` as `slot` would see it now: {title, subtitle, body, facts, choices}.
func card_spec(slot: int, place_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_spec_q60(slot, place_id)
	ValleyLife.QE("valley_land.card_spec", _qt)
	return _qr


func card_spec_q60(slot: int, place_id: String) -> Dictionary:
	var p: Dictionary = places.get(place_id, {})
	var kind := String(p.get("kind", ""))
	var rec := _ensure_slot(slot)
	var purse := _purse(slot)
	var facts: Array = [{"k": ScreenWords.w("valley.land.season"), "v": season_words(kind)}, {"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": "%d" % purse}]
	var choices: Array = []
	var body := String((p.get("row", {}) as Dictionary).get("doc", ""))
	if kind == "hiring" or place_id.begins_with(ValleyHands.HAND):
		var hc3 := hands.card(slot, place_id.trim_prefix(ValleyHands.HAND) if kind != "hiring" else "")
		body = String(hc3["body"])
		facts = [facts[1]] + (hc3["facts"] as Array)
		choices = hc3["choices"]
		if kind == "hiring" and not keeper_here(place_id):
			body = keeper_gone_line(place_id)
	if place_id == ValleyUpland.PLACE:
		var uc := upland.card(slot)
		body = String(uc["body"])
		facts = uc["facts"]
		choices = uc["choices"]
	match kind:
		"field":
			var fc := cfg("field")
			if not rented(slot):
				body = line("field_unrented")
				var rent := int(fc.get("rent_cp", 20))
				choices.append({"id": "rent", "text": ScreenWords.w("valley.land.rent_the_strip_for_the_season", {"rent": rent}), "enabled": purse >= rent,
					"hint": ScreenWords.w("valley.land.the_hoe_comes_with_it") if purse >= rent else line("short") % [purse, rent]})
			else:
				var pl := _plot(slot)
				var cid := String(pl.get("crop_id", ""))
				var cname := String((FarmingFishingSim.CROPS.get(cid, {}) as Dictionary).get("name", cid))
				facts.append({"k": ScreenWords.w("valley.land.strip_let_for"), "v": ScreenWords.w("valley.land.more_days", {"rent_until": int((int(rec["rent_until"]) - _day() + 1))})})
				if pl.is_empty() or not bool(pl.get("tilled", false)) and not bool(pl.get("alive", false)):
					body = line("field_untilled") if cid == "" else line("field_dead") % cname
					choices.append({"id": "till", "text": ScreenWords.w("valley.land.turn_the_soil"), "enabled": true, "hint": ScreenWords.w("valley.land.hard_work_it_tires_you")})
				elif bool(pl.get("alive", false)) and int(pl.get("stage", -1)) >= 3:
					body = line("field_ripe") % cname
					choices.append({"id": "harvest", "text": ScreenWords.w("valley.land.bring_in_the", {"cname": cname}), "enabled": true, "hint": ScreenWords.w("valley.land.it_goes_into_your_goods_for_the")})
				elif bool(pl.get("alive", false)):
					body = line("field_growing") % [cname, int(round(float(pl.get("growth_progress", 0.0)) * 100.0))]
					facts.append({"k": ScreenWords.w("valley.land.soil"), "v": ScreenWords.w("valley.land.moist", {"soil_moisture": int(round(float(pl.get("soil_moisture", 0.0)) * 100.0))})})
					choices.append({"id": "water", "text": ScreenWords.w("valley.land.water_the_strip_from_the_ditch"), "enabled": true, "hint": ScreenWords.w("valley.land.a_dry_strip_grows_slowly_and")})
				elif cid != "":
					body = line("field_dead") % cname
					choices.append({"id": "till", "text": ScreenWords.w("valley.land.clear_it_and_turn_the_soil"), "enabled": true, "hint": ScreenWords.w("valley.land.hard_work_it_tires_you")})
				else:
					body = line("field_empty")
					var seeds: Dictionary = fc.get("seed_cp", {})
					for c_id: String in crops_in_season():
						var cost := int(seeds.get(c_id, 4))
						var cd: Dictionary = FarmingFishingSim.CROPS[c_id]
						choices.append({"id": "sow:" + c_id, "text": ScreenWords.w("valley.land.sow_for_the_seed", {"name": String(cd["name"]), "cost": int(cost)}),
							"enabled": purse >= cost, "hint": ScreenWords.w("valley.land.ripe_in_about_days_with_water", {"growth_days": int(cd["growth_days"])})})
					if choices.is_empty():
						choices.append({"id": "none", "text": ScreenWords.w("valley.land.nothing_will_grow_in_this"), "enabled": false, "hint": ""})
				if _goods(slot, &"grain") > 0:
					choices.append(_eat_row(slot, &"grain"))  # lane N weave: eat your own grain
			choices = hands.shed_rows(slot) + choices
		"fishing":
			var fs := cfg("fishing")
			facts.append({"k": ScreenWords.w("valley.land.the_pool"), "v": _stock_word(stock(stock_key(place_id)), int(cfg(stock_key(place_id)).get("stock_max", 8)))})
			facts.append({"k": ScreenWords.w("valley.land.the_fish"), "v": ScreenWords.w("valley.land.rising") if bite_mult() >= 0.99 else (ScreenWords.w("valley.land.biting") if bite_mult() >= 0.7 else ScreenWords.w("valley.land.sluggish"))})
			facts.append({"k": ScreenWords.w("valley.land.your_creel"), "v": ScreenWords.w("valley.land.fish", {"creel_count": int(creel_count(slot))})})
			if not has_tool(slot, "rod"):
				var tr := tool_row("rod")
				body = line("fish_need_rod")
				if _keeper_row(place_id).is_empty():      # nobody sells anything here
					choices.append({"id": "none", "text": line("rod"), "enabled": false, "hint": line("fish_no_rod")})
				else:
					choices.append({"id": "buy:rod", "text": ScreenWords.w("valley.land.buy", {"name": String(tr.get("name", "a rod")), "price_cp": int(tr.get("price_cp", 12))}),
						"enabled": purse >= int(tr.get("price_cp", 12)), "hint": String(tr.get("seller", ""))})
			else:
				var bar := cast_bar(slot, place_id)
				choices.append({"id": "rod", "text": line("rod"), "enabled": bar == "", "hint": line("rod_hint") if bar == "" else bar})
				choices.append({"id": "cast", "text": line("lay"), "enabled": bar == "", "hint": line("lay_hint") if bar == "" else bar})
			if creel_count(slot) > 0 and _goods(slot, &"meat_fish") > 0:
				choices.append({"id": "eat", "text": ScreenWords.w("valley.land.cook_a_fish_on_the_bank_and_eat"), "enabled": true, "hint": ScreenWords.w("valley.land.a_meal_if_you_are_hungry")})
				var unsalted := _unsalted(slot)
				if unsalted > 0:
					choices.append({"id": "salt", "text": ScreenWords.w("valley.land.salt_your_catch_for_the_salt", {"unsalted": int(unsalted)}), "enabled": purse >= unsalted,
						"hint": ScreenWords.w("valley.land.salted_fish_keep_for_days")})
		"quarry":
			var qc := cfg("quarry")
			facts.append({"k": ScreenWords.w("valley.land.loose_stone"), "v": _stock_word(stock("quarry"), int(qc.get("stock_max", 12)))})
			if not has_tool(slot, "pick"):
				var tq := tool_row("pick")
				body = line("quarry_need_pick")
				choices.append({"id": "buy:pick", "text": ScreenWords.w("valley.land.buy", {"name": String(tq.get("name", "a pick")), "price_cp": int(tq.get("price_cp", 30))}),
					"enabled": purse >= int(tq.get("price_cp", 30)), "hint": String(tq.get("seller", ""))})
			else:
				choices.append({"id": "dig", "text": ScreenWords.w("valley.land.work_the_face"), "enabled": true, "hint": ScreenWords.w("valley.land.hard_work_it_tires_you")})
			if not has_tool(slot, "spade"):          # lane DG: a spade for the open ground (ValleyEarthHand)
				var ts := tool_row("spade")
				choices.append({"id": "buy:spade", "text": ScreenWords.w("valley.land.buy", {"name": String(ts["name"]), "price_cp": int(ts["price_cp"])}),
					"enabled": purse >= int(ts["price_cp"]), "hint": String(ts["seller"])})
			if keeper_here(place_id):                # lane DG: he knows where the ore comes to the day (ValleyEarth.lodes)
				choices.append({"id": "ask:ore", "text": ValleyEarth.word("ask_ore"), "enabled": true, "hint": ""})
		"hunt":
			var hc := cfg("hunt")
			facts.append({"k": ScreenWords.w("valley.land.game_in_the_wood"), "v": _stock_word(stock("hunt"), int(hc.get("stock_max", 6)))})
			var wood_law := RealmLawLife.hunt_fact(host, slot)      # cloud U laws: whose game it is
			if not wood_law.is_empty():
				facts.append(wood_law)
			if not has_tool(slot, "bow"):
				var tb := tool_row("bow")
				body = line("hunt_need_bow")
				choices.append({"id": "buy:bow", "text": ScreenWords.w("valley.land.buy", {"name": String(tb.get("name", "a bow")), "price_cp": int(tb.get("price_cp", 45))}),
					"enabled": purse >= int(tb.get("price_cp", 45)), "hint": String(tb.get("seller", ""))})
			else:
				choices.append({"id": "hunt", "text": ScreenWords.w("valley.land.hunt_the_wood"), "enabled": true, "hint": ScreenWords.w("valley.land.the_deer_feed_at_dawn_and_dusk")})
			if keeper_here(place_id):
				choices.insert(0, WildHunt.ask_row())   # cloud Y: the way into the real hunt, first
		"pen":
			var pc := cfg("pen")
			var hens := int(rec["hens"])
			var goats := int(rec["goats"])
			facts.append({"k": ScreenWords.w("valley.land.your_animals"), "v": ScreenWords.w("valley.land.hens_goats", {"hens": hens, "goats": goats})})
			facts.append({"k": ScreenWords.w("valley.land.waiting"), "v": ScreenWords.w("valley.land.eggs_milk", {"eggs": int(rec["eggs"]), "milk": int(rec["milk"])})})
			if hens + goats == 0:
				body = line("pen_empty")
			if hens < int(pc.get("max_hens", 4)):
				var hc2 := int(pc.get("hen_cp", 15))
				choices.append({"id": "buy:hen", "text": ScreenWords.w("valley.land.buy_a_hen", {"hc2": hc2}), "enabled": purse >= hc2, "hint": ScreenWords.w("valley.land.an_egg_a_day_while_she_is_fed")})
			if goats < int(pc.get("max_goats", 2)):
				var gc := int(pc.get("goat_cp", 60))
				choices.append({"id": "buy:goat", "text": ScreenWords.w("valley.land.buy_a_goat", {"gc": gc}), "enabled": purse >= gc, "hint": ScreenWords.w("valley.land.milk_every_day_while_she_is_fed")})
			if hens + goats > 0:
				var fed := int(rec["fed_day"]) >= _day()
				facts.append({"k": ScreenWords.w("valley.land.fed_today"), "v": ScreenWords.w("valley.land.yes") if fed else ScreenWords.w("valley.land.no")})
				if not fed:
					if _goods(slot, &"grain") >= int(pc.get("feed_grain", 1)):
						choices.append({"id": "feed", "text": ScreenWords.w("valley.land.feed_them_a_measure_of_your"), "enabled": true, "hint": ""})
					var fcp := int(pc.get("fodder_cp", 3))
					choices.append({"id": "fodder", "text": ScreenWords.w("valley.land.buy_fodder_from_the_farmer_and", {"fcp": fcp}), "enabled": purse >= fcp, "hint": ""})
			if int(rec["eggs"]) + int(rec["milk"]) > 0:
				var per := maxi(1, int(pc.get("per_measure", 1)))
				var full := int(rec["eggs"]) + int(rec["milk"]) >= per
				choices.append({"id": "collect", "text": ScreenWords.w("valley.land.collect_eggs_and_milk", {"eggs": int(rec["eggs"]), "milk": int(rec["milk"])}), "enabled": full,
					"hint": ScreenWords.w("valley.land.for_the_market") if full else line("pen_wait") % per})
			if _goods(slot, &"meat_fish") > 0:
				choices.append(_eat_row(slot, &"meat_fish"))  # lane N weave: eat your own eggs and meat
			if not rented(slot):
				choices = hands.shed_rows(slot) + choices
		"buyer":
			var s := _session()
			for g: StringName in LAND_GOODS:
				var have := _goods(slot, g)
				if have <= 0:
					continue                       # play review item 15: only what is in the pack
				var unit := s.surfaces.sell_price_for(slot, g) if (s != null and s.surfaces != null) else 0
				var gl := glut_bp(g)
				var n := s.surfaces.units_for(slot, &"sell", g, have, int(s.surfaces.market.get("merchant_coin", 0))) if s.surfaces.exchange == null else have
				facts.append({"k": ValleySurfaces.display_name(g), "v": ScreenWords.w("valley.land.for_the_next_glutted" if gl >= int(cfg("market").get("notice_at_bp", 1200)) else "valley.land.for_the_next", {"unit": unit})})
				choices.append({"id": "sell:" + String(g), "text": ScreenWords.w("valley.land.sell_for", {"have": maxi(n, 1), "display_name": ValleySurfaces.display_name(g), "s": s.surfaces.trade_total(slot, &"sell", g, maxi(n, 1))}), "enabled": unit > 0, "hint": line("glut_hint") if gl >= int(cfg("market").get("notice_at_bp", 1200)) else ""})
			var ord := order_rows(slot)
			if not ord.is_empty():
				facts.append({"k": String((ValleyOrders.cfg().get("words", {}) as Dictionary).get("fact", "")), "v": String(ord["fact"])})
				choices = (ord["choices"] as Array) + choices
				body = String(ord["body"])
			var game := WildHunt.buyer_row(self, slot)    # cloud Y: hides and game, the hunt's one buyer
			if not game.is_empty():
				choices.append(game)
			var sw: Dictionary = cfg("seasons").get("words", {})
			if ord.is_empty():
				body = String((sw.get("now", {}) as Dictionary).get(season(), body))
			choices.append({"id": "ask", "text": String(sw.get("ask", "")), "enabled": keeper_here(place_id), "hint": String(sw.get("ask_hint", ""))})
			if not keeper_here(place_id):
				body = keeper_gone_line(place_id)
		"share":
			var sh := ValleyShare.of(host).rows(slot)
			body = String(sh["body"]) if keeper_here(place_id) else keeper_gone_line(place_id)
			facts.append_array(sh["facts"] as Array)
			choices.append_array(sh["choices"] as Array)
	var here := keeper_here(place_id)
	for c: Dictionary in choices:
		var cid := String(c["id"])
		c["text"] = with_time(String(c["text"]), minutes_of(cid))
		if not here and is_trade(cid):
			c["enabled"] = false
			c["hint"] = keeper_back_hint(place_id)
	choices.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "enabled": true, "hint": ""})
	var title := String(p.get("label", ""))
	if place_id.begins_with(ValleyHands.HAND):
		title = hands.full_name(place_id.trim_prefix(ValleyHands.HAND))
	elif place_id == ValleyUpland.PLACE:
		title = ValleyUpland.word("label")
	return {"title": title, "subtitle": String(_session().settlement_name()), "body": body, "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": "forge_iron"}


## How well the fish bite at this hour (data fishing.bite_by_hour).
func bite_mult() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = bite_mult_q60()
	ValleyLife.QE("valley_land.bite_mult", _qt)
	return _qr


func bite_mult_q60() -> float:
	var h := _hour()
	for r_v: Variant in (cfg("fishing").get("bite_by_hour", []) as Array):
		var r: Array = r_v
		if h >= float(r[0]) and h < float(r[1]):
			return float(r[2])
	return 1.0


func _draw(slot: int, salt: int, p: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _draw_q60(slot, salt, p)
	ValleyLife.QE("valley_land._draw", _qt)
	return _qr


func _draw_q60(slot: int, salt: int, p: float) -> bool:
	var s := _session()
	var seed_v := int(s.get(&"world_seed")) if (s != null and s.get(&"world_seed") != null) else 1
	return RealmRng.draw_chance(seed_v, 0x1A4D0 + slot, STREAM, now_minutes(), salt, p)


## 0..1, drawn like the rest (what part of one more New Journey's rule on gathering brings).
func _part(slot: int, salt: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _part_q60(slot, salt)
	ValleyLife.QE("valley_land._part", _qt)
	return _qr


func _part_q60(slot: int, salt: int) -> float:
	return float(_draw_int(slot, salt, 0, 999)) / 1000.0


func _draw_int(slot: int, salt: int, lo: int, hi: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _draw_int_q60(slot, salt, lo, hi)
	ValleyLife.QE("valley_land._draw_int", _qt)
	return _qr


func _draw_int_q60(slot: int, salt: int, lo: int, hi: int) -> int:
	var s := _session()
	var seed_v := int(s.get(&"world_seed")) if (s != null and s.get(&"world_seed") != null) else 1
	return RealmRng.draw_int_range(seed_v, 0x1A4D0 + slot, STREAM, now_minutes(), salt, lo, hi)


## Does `choice_id` at `place_id` for `slot` (what the card's button does). {ok, line, ...}.
func choose(slot: int, place_id: String, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q60(slot, place_id, choice_id)
	ValleyLife.QE("valley_land.choose", _qt)
	return _qr


func choose_q60(slot: int, place_id: String, choice_id: String) -> Dictionary:
	var out := _choose(slot, place_id, choice_id)
	worked.emit(slot, choice_id, out)  # lane N weave: residents' remarks, work as exertion
	return out


func _choose(slot: int, place_id: String, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _choose_q60(slot, place_id, choice_id)
	ValleyLife.QE("valley_land._choose", _qt)
	return _qr


func _choose_q60(slot: int, place_id: String, choice_id: String) -> Dictionary:
	_catch_up()
	if is_trade(choice_id) and not keeper_here(place_id):
		return {"ok": false, "line": keeper_gone_line(place_id)}
	var rec := _ensure_slot(slot)
	if choice_id.begins_with("buy:"):
		return _buy(slot, choice_id.substr(4))
	if choice_id == "ask:ore":                   # lane DG
		return {"ok": true, "line": ValleyEarth.of(host).tell_ore(slot)}
	if choice_id.begins_with("order:"):
		return _order(slot, choice_id.substr(6))
	if choice_id == "shed" or choice_id.begins_with("hire:") or place_id.begins_with(ValleyHands.HAND):
		return hands.choose(slot, choice_id)
	if place_id == ValleyUpland.PLACE:
		return upland.choose(slot, choice_id)
	if choice_id.begins_with("share:"):
		return ValleyShare.of(host).choose(slot, choice_id)
	match choice_id:
		"ask":
			var sa := _session()
			return {"ok": true, "line": buyer_says(season(), func(g: String) -> int: return glut_bp(StringName(g)),
				func(g2: String) -> int: return sa.surfaces.sell_price_for(slot, StringName(g2)) if sa != null and sa.surfaces != null else 0, days_to_next_season())}
		"rent":
			var fc := cfg("field")
			if rented(slot):
				return {"ok": false, "line": ScreenWords.w("valley.land.the_strip_is_yours_already")}
			if not _pay(slot, int(fc.get("rent_cp", 20))):
				return {"ok": false, "line": line("short") % [_purse(slot), int(fc.get("rent_cp", 20))]}
			if _plot(slot).is_empty():
				_sim(slot, &"farm_create_plot", {"plot_id": PLOT_ID, "biome_id": _land_of(fc)})
			rec["rent_until"] = _day() + int(fc.get("rent_days", 90)) - 1
			return {"ok": true, "line": ScreenWords.w("valley.land.the_farmer_spits_on_his_palm")}
		"till":
			var fc2 := cfg("field")
			if not rented(slot):
				return {"ok": false, "line": line("field_unrented")}
			if not _work(slot, float(fc2.get("till_stamina", 25))):
				return {"ok": false, "line": line("tired")}
			var r := _sim(slot, &"farm_till", {"plot_id": PLOT_ID})
			if not bool(r.get("ok", false)):
				return {"ok": false, "line": ScreenWords.w("valley.land.the_soil_will_not_take_the_hoe", {"error": String(r.get("error", ""))})}
			pass_time(minutes_of("till"))
			return {"ok": true, "line": ScreenWords.w("valley.land.after_with_the_hoe_the_strip", {"span_words": span_words(minutes_of("till"))})}
		"water":
			var r2 := _sim(slot, &"farm_water", {"plot_id": PLOT_ID})
			pass_time(minutes_of("water"))
			return {"ok": bool(r2.get("ok", false)), "line": ScreenWords.w("valley.land.you_carry_pails_from_the_ditch")}
		"harvest":
			var fc3 := cfg("field")
			if not _work(slot, float(fc3.get("harvest_stamina", 15))):
				return {"ok": false, "line": line("tired")}
			var r3 := _sim(slot, &"farm_harvest", {"plot_id": PLOT_ID})
			if not bool(r3.get("ok", false)):
				return {"ok": false, "line": ScreenWords.w("valley.land.not_yet", {"error": String(r3.get("error", ""))})}
			var good := StringName(good_of(r3))
			var cut := int(r3.get("yield", 1))
			var qty := measures_cut(rec, r3)
			var over := int((rec.get("bunches", {}) as Dictionary).get(String(good), 0))
			if qty > 0:
				_give(slot, good, qty)
			rec["harvested"] = int(rec["harvested"]) + qty
			pass_time(minutes_of("harvest"))
			if qty == 0:
				return {"ok": true, "good": String(good), "qty": 0, "line": line("field_kept") % [cut, String(r3.get("crop_name", "")), per_measure(String(good)), over]}
			return {"ok": true, "good": String(good), "qty": qty,
				"line": ScreenWords.w("valley.land.you_bring_in_of_it_goes_with", {"cut": cut, "crop_name": String(r3.get("crop_name", "")), "qty": qty, "display_name": ValleySurfaces.display_name(good)}) + (line("field_over") % over if over > 0 else "")}
		"cast":
			return _cast(slot, place_id)
		"rod":
			return angling.begin(slot, place_id)
		"eat":
			if creel_count(slot) <= 0 or _goods(slot, &"meat_fish") <= 0:
				return {"ok": false, "line": ScreenWords.w("valley.land.you_have_no_fish_to_cook")}
			_give(slot, &"meat_fish", -1)    # the purse takes it out of the ledger, the oldest first
			_sim(slot, &"eat", {"item": "fish", "nutrition": float((cfg("eat").get("meat_fish", {}) as Dictionary).get("nutrition", 40.0))})  # lane N weave: the bus wants the item (it refused the meal before)
			pass_time(minutes_of("eat"))
			return {"ok": true, "line": ScreenWords.w("valley.land.you_cook_a_fish_over_a_few")}
		"salt":
			var want := mini(_unsalted(slot), _purse(slot))     # a copper of salt a fish
			if want <= 0 or not _pay(slot, want):
				return {"ok": false, "line": ScreenWords.w("valley.land.you_rub_salt_into_0_fish_they")}
			var n := _salt_catch(slot, want)
			if n < want:
				_give_back(slot, want - n)
			return {"ok": n > 0, "salted": n, "line": ScreenWords.w("valley.land.you_rub_salt_into_fish_they", {"n": n})}
		"dig":
			return _dig(slot)
		"hunt":
			return _hunt(slot)
		WildHunt.ASK:
			return WildHunt.ask(self, slot) if keeper_here(place_id) else {"ok": false, "line": keeper_gone_line(place_id)}
		WildHunt.SELL:
			return WildHunt.sell(self, slot)
		"feed", "fodder":
			var pc := cfg("pen")
			if int(rec["hens"]) + int(rec["goats"]) <= 0:
				return {"ok": false, "line": ScreenWords.w("valley.land.you_have_no_animals_here")}
			if choice_id == "feed":
				if _goods(slot, &"grain") < int(pc.get("feed_grain", 1)):
					return {"ok": false, "line": ScreenWords.w("valley.land.you_carry_no_grain")}
				_give(slot, &"grain", -int(pc.get("feed_grain", 1)))
			elif not _pay(slot, int(pc.get("fodder_cp", 3))):
				return {"ok": false, "line": line("short") % [_purse(slot), int(pc.get("fodder_cp", 3))]}
			rec["fed_day"] = _day()
			pass_time(minutes_of(choice_id))
			return {"ok": true, "line": ScreenWords.w("valley.land.the_hens_scratch_at_the_feed")}
		"collect":
			if int(rec["eggs"]) + int(rec["milk"]) <= 0:
				return {"ok": false, "line": ScreenWords.w("valley.land.nothing_to_collect_yet")}
			var got := gather_pen(rec)
			var measures := int(got[0])
			if measures <= 0:
				return {"ok": false, "line": line("pen_wait") % maxi(1, int(cfg("pen").get("per_measure", 1)))}
			_give(slot, StringName(String(cfg("pen").get("good", "meat_fish"))), measures)
			pass_time(minutes_of("collect"))
			return {"ok": true, "qty": measures, "line": line("pen_collected") % [got[1], got[2], VoiceWords.count(measures, "basket")]}
	if choice_id.begins_with("sow:"):
		return _sow(slot, choice_id.substr(4))
	if choice_id.begins_with("eat:"):
		return _eat_own(slot, StringName(choice_id.substr(4)))
	if choice_id.begins_with("sell:"):
		return _sell(slot, StringName(choice_id.substr(5)))
	return {"ok": false, "line": ""}


## The market good a crop (or a cut of it) counts as.
static func good_of(cut: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = good_of_q60(cut)
	ValleyLife.QE("valley_land.good_of", _qt)
	return _qr


static func good_of_q60(cut: Dictionary) -> String:
	return String((cfg("field").get("goods", {}) as Dictionary).get(String(cut.get("goods_tag", "grain")), "grain"))


static func per_measure(good: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = per_measure_q60(good)
	ValleyLife.QE("valley_land.per_measure", _qt)
	return _qr


static func per_measure_q60(good: String) -> int:
	return maxi(1, int((cfg("field").get("per_measure", {}) as Dictionary).get(good, 1)))


## A crop cut (FarmingFishingSim.harvest_plot's answer) by the owner of `rec` or his hired hand: the whole measures it fills;
## what does not fill one hangs in the barn (rec.bunches) until the next harvest.
static func measures_cut(rec: Dictionary, cut: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = measures_cut_q60(rec, cut)
	ValleyLife.QE("valley_land.measures_cut", _qt)
	return _qr


static func measures_cut_q60(rec: Dictionary, cut: Dictionary) -> int:
	var good := good_of(cut)
	var kept: Dictionary = rec.get("bunches", {})
	var hung := whole_measures(int(kept.get(good, 0)) + int(cut.get("yield", 1)), per_measure(good))
	if hung.y > 0:
		kept[good] = hung.y
		rec["bunches"] = kept
	else:
		kept.erase(good)
	return hung.x


## Takes from the pen what fills whole measures (data pen.per_measure; the milk first: it will not keep) and leaves the
## rest. [measures, eggs, milk].
static func gather_pen(rec: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = gather_pen_q60(rec)
	ValleyLife.QE("valley_land.gather_pen", _qt)
	return _qr


static func gather_pen_q60(rec: Dictionary) -> Array:
	var per := maxi(1, int(cfg("pen").get("per_measure", 1)))
	var measures := (int(rec["eggs"]) + int(rec["milk"])) / per
	var milk := mini(int(rec["milk"]), measures * per)
	var eggs := measures * per - milk
	rec["milk"] = int(rec["milk"]) - milk
	rec["eggs"] = int(rec["eggs"]) - eggs
	return [measures, eggs, milk]


func _buy(slot: int, what: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _buy_q60(slot, what)
	ValleyLife.QE("valley_land._buy", _qt)
	return _qr


func _buy_q60(slot: int, what: String) -> Dictionary:
	var rec := _ensure_slot(slot)
	if what in ["hen", "goat"]:
		var pc := cfg("pen")
		var key := "hens" if what == "hen" else "goats"
		if int(rec[key]) >= int(pc.get("max_" + key, 2)):
			return {"ok": false, "line": ScreenWords.w("valley.land.the_pen_holds_as_many_as_it_can")}
		var cost := int(pc.get(what + "_cp", 15))
		if not _pay(slot, cost):
			return {"ok": false, "line": line("short") % [_purse(slot), cost]}
		rec[key] = int(rec[key]) + 1
		if int(rec["fed_day"]) < _day() - 1:
			rec["fed_day"] = _day() - 1      # the farmer fed it this morning: it is hungry by tomorrow
		return {"ok": true, "line": ScreenWords.w("valley.land.the_farmer_drives_your_new_into", {"what": what})}
	var tr := tool_row(what)
	if tr.is_empty():
		return {"ok": false, "line": ""}
	if has_tool(slot, what):
		return {"ok": false, "line": ScreenWords.w("valley.land.you_have_one_already")}
	var price := int(tr.get("price_cp", 10))
	if not _pay(slot, price):
		return {"ok": false, "line": line("short") % [_purse(slot), price]}
	if not _mint_tool(slot, what):
		_give_back(slot, price)
		return {"ok": false, "line": ScreenWords.w("valley.land.there_is_nowhere_to_carry_it")}
	return {"ok": true, "line": ScreenWords.w("valley.land.sells_you", {"seller": String(tr.get("seller", ScreenWords.w("valley.land.the_seller"))), "name": String(tr.get("name", what))})}


func _sow(slot: int, crop_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _sow_q60(slot, crop_id)
	ValleyLife.QE("valley_land._sow", _qt)
	return _qr


func _sow_q60(slot: int, crop_id: String) -> Dictionary:
	if not (crop_id in crops_in_season()):
		return {"ok": false, "line": ScreenWords.w("valley.land.that_will_not_grow_in", {"season": season()})}
	var cost := int((cfg("field").get("seed_cp", {}) as Dictionary).get(crop_id, 4))
	if not _pay(slot, cost):
		return {"ok": false, "line": line("short") % [_purse(slot), cost]}
	var r := _sim(slot, &"farm_plant", {"plot_id": PLOT_ID, "crop_id": crop_id, "season": season()})
	if not bool(r.get("ok", false)):
		_give_back(slot, cost)
		return {"ok": false, "line": ScreenWords.w("valley.land.the_seed_will_not_go_in", {"error": String(r.get("error", ""))})}
	pass_time(minutes_of("sow:" + crop_id))
	return {"ok": true, "line": ScreenWords.w("valley.land.you_sow_the_strip_with_keep_it", {"name": String((FarmingFishingSim.CROPS[crop_id] as Dictionary)["name"])})}


## Lane N weave: a meal from the slot's own goods (grain at the field; eggs, milk or meat at the pen) through the
## same eat op as the fish on the bank (player.needs = full takes it off hunger).
func _eat_own(slot: int, good: StringName) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _eat_own_q60(slot, good)
	ValleyLife.QE("valley_land._eat_own", _qt)
	return _qr


func _eat_own_q60(slot: int, good: StringName) -> Dictionary:
	var ec: Dictionary = cfg("eat").get(String(good), {})
	if ec.is_empty() or _goods(slot, good) <= 0:
		return {"ok": false, "line": line("nothing_to_eat")}
	_give(slot, good, -1)
	var r := _sim(slot, &"eat", {"item": String(good), "nutrition": float(ec.get("nutrition", 30.0))})
	pass_time(minutes_of("eat:" + String(good)))
	return {"ok": true, "ate": String(good), "hunger": float(r.get("hunger", -1.0)), "line": line("ate_" + String(good))}


func _eat_row(slot: int, good: StringName) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _eat_row_q60(slot, good)
	ValleyLife.QE("valley_land._eat_row", _qt)
	return _qr


func _eat_row_q60(slot: int, good: StringName) -> Dictionary:
	return {"id": "eat:" + String(good), "text": line("eat_" + String(good)), "enabled": _goods(slot, good) > 0, "hint": line("eat_hint")}


func _give_back(slot: int, cp: int) -> void:
	var _qt := ValleyLife.QB()
	_give_back_q60(slot, cp)
	ValleyLife.QE("valley_land._give_back", _qt)


func _give_back_q60(slot: int, cp: int) -> void:
	var s := _session()
	if s != null and s.surfaces != null:
		s.surfaces.credit_coin(slot, cp)
		_reconcile(slot)


## The stock a fishing place draws on (data places[].stock; the race's own is "fishing").
func stock_key(place_id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = stock_key_q60(place_id)
	ValleyLife.QE("valley_land.stock_key", _qt)
	return _qr


func stock_key_q60(place_id: String) -> String:
	return String(((places.get(place_id, {}) as Dictionary).get("row", {}) as Dictionary).get("stock", "fishing"))


## Why no line goes out at `place_id` now ("" when one may).
func cast_bar(slot: int, place_id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = cast_bar_q60(slot, place_id)
	ValleyLife.QE("valley_land.cast_bar", _qt)
	return _qr


func cast_bar_q60(slot: int, place_id: String) -> String:
	if not has_tool(slot, "rod"):
		return line("fish_need_rod")
	var row: Dictionary = (places.get(place_id, {}) as Dictionary).get("row", {})
	return line("fish_frozen") if bool(row.get("freezes", false)) and season() == "winter" else ""


## The chance that a fish rises to one cast: the hour, and how much is left in the water.
func rise_chance(place_id: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = rise_chance_q60(place_id)
	ValleyLife.QE("valley_land.rise_chance", _qt)
	return _qr


func rise_chance_q60(place_id: String) -> float:
	return bite_mult() * (0.5 if stock(stock_key(place_id)) < int(cfg("fishing").get("thin_below", 3)) else 1.0)


## A line laid and waited for: the hour and the stock first (a fish that would not rise now never reaches the hook),
## then the sim's own chance.
func _cast(slot: int, place_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _cast_q60(slot, place_id)
	ValleyLife.QE("valley_land._cast", _qt)
	return _qr


func _cast_q60(slot: int, place_id: String) -> Dictionary:
	var bar := cast_bar(slot, place_id)
	if bar != "":
		return {"ok": false, "line": bar}
	if not _work(slot, float(cfg("fishing").get("cast_stamina", 6))):
		return {"ok": false, "line": line("tired")}
	var left := stock(stock_key(place_id))
	pass_time(minutes_of("cast"))
	if left <= 0:
		return {"ok": true, "caught": 0, "line": line("fish_out")}
	if not _draw(slot, 1, rise_chance(place_id)):
		return {"ok": true, "caught": 0, "line": line("fish_thin") if left < int(cfg("fishing").get("thin_below", 3)) else line("fish_none")}
	return land_fish(slot, place_id, false)


## A fish at the hook at `place_id`: `struck` in time it is landed for certain, else by the sim's chance. It comes out
## of the water's stock into the creel; the biggest one is remembered.
func land_fish(slot: int, place_id: String, struck: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = land_fish_q60(slot, place_id, struck)
	ValleyLife.QE("valley_land.land_fish", _qt)
	return _qr


func land_fish_q60(slot: int, place_id: String, struck: bool) -> Dictionary:
	var fs := cfg("fishing")
	var key := stock_key(place_id)
	var left := stock(key)
	if left <= 0:
		return {"ok": true, "caught": 0, "line": line("fish_out")}
	var row: Dictionary = (places.get(place_id, {}) as Dictionary).get("row", {})
	var args := {"biome_id": _land_of(fs), "water_body": String(row.get("water_body", fs.get("water_body", "river"))),
		"gear_id": String(tool_row("rod").get("gear", "rod_worm")), "season": season(), "weather": {"ice_hole": true, "struck": struck}}
	var r := _sim(slot, &"fish_cast", args)
	if not bool(r.get("ok", false)) or not bool(r.get("caught", false)):
		return {"ok": true, "caught": 0, "line": line("fish_none")}
	var items: Array = r.get("items", [])
	var n := mini(items.size(), left)
	(shared["stock"] as Dictionary)[key] = left - n
	var rec := _ensure_slot(slot)
	rec["caught"] = int(rec["caught"]) + n
	_drop_from_sim_creel(slot, items)     # the sim's copy goes: the ledger holds the catch
	_land_catch(slot, n)
	var names: Array[String] = []
	var best := 0
	for it: Variant in items.slice(0, n):
		var kg := float((it as Dictionary).get("weight_kg", 0.0))
		names.append("%s (%.1f kg)" % [String((it as Dictionary).get("name", "")), kg])
		best = maxi(best, int(round(kg * 1000.0)))
	var said := line("angle_landed") % ", ".join(names) if struck else ScreenWords.w("valley.land.the_float_dips_you_land", {"join": ", ".join(names)})
	if best > int(rec.get("best_g", 0)):
		if int(rec.get("best_g", 0)) > 0:
			said += " " + line("angle_best")
		rec["best_g"] = best
	return {"ok": true, "caught": n, "line": said}


func _drop_from_sim_creel(slot: int, items: Array) -> void:
	var _qt := ValleyLife.QB()
	_drop_from_sim_creel_q60(slot, items)
	ValleyLife.QE("valley_land._drop_from_sim_creel", _qt)


func _drop_from_sim_creel_q60(slot: int, items: Array) -> void:
	var s := _session()
	if s == null or s.livelihoods == null or not _ledger_on(slot):
		return
	var ids := {}
	for it: Variant in items:
		ids[int((it as Dictionary).get("catch_id", -1))] = true
	var creel: Array = s.livelihoods.farming_fishing.ensure_slot(slot).get("fish_creel", [])
	for i in range(creel.size() - 1, -1, -1):
		if creel[i] is Dictionary and ids.has(int((creel[i] as Dictionary).get("catch_id", -2))):
			creel.remove_at(i)


func _dig(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _dig_q60(slot)
	ValleyLife.QE("valley_land._dig", _qt)
	return _qr


func _dig_q60(slot: int) -> Dictionary:
	var qc := cfg("quarry")
	if not has_tool(slot, "pick"):
		return {"ok": false, "line": line("quarry_need_pick")}
	if not _work(slot, float(qc.get("dig_stamina", 30))):
		return {"ok": false, "line": line("tired")}
	var st: Dictionary = shared["stock"]
	var left := int(st.get("quarry", 0))
	pass_time(minutes_of("dig"))
	if left <= 0:
		return {"ok": true, "qty": 0, "line": line("quarry_out")}
	var rng: Array = qc.get("stone", [1, 2])
	var stone := mini(JourneyWilds.gathered(_session(), _draw_int(slot, 2, int(rng[0]), int(rng[1])), _part(slot, 6)), left)
	var iron := 1 if (left - stone > 0 and _draw(slot, 3, float(qc.get("iron_chance", 0.25)))) else 0
	st["quarry"] = left - stone - iron
	_give(slot, &"stone", stone)
	_give(slot, &"iron", iron)
	_ensure_slot(slot)["dug"] = int(_ensure_slot(slot)["dug"]) + stone + iron
	return {"ok": true, "qty": stone + iron, "line": ScreenWords.w("valley.land.the_face_gives_of_stone", {"count": VoiceWords.count(stone, "block"), "iron": ScreenWords.w("valley.land.and_a_lump_of_ore") if iron > 0 else ""})}


func _hunt(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _hunt_q60(slot)
	ValleyLife.QE("valley_land._hunt", _qt)
	return _qr


func _hunt_q60(slot: int) -> Dictionary:
	var hc := cfg("hunt")
	if not has_tool(slot, "bow"):
		return {"ok": false, "line": line("hunt_need_bow")}
	if not _work(slot, float(hc.get("hunt_stamina", 35))):
		return {"ok": false, "line": line("tired")}
	var st: Dictionary = shared["stock"]
	var left := int(st.get("hunt", 0))
	var h := _hour()
	var p := float(hc.get("hit_chance", 0.55)) * (float(hc.get("night_mult", 0.5)) if (h < 5.0 or h >= 21.0) else 1.0)
	pass_time(minutes_of("hunt"))
	if left <= 0:
		return {"ok": true, "qty": 0, "line": line("hunt_out")}
	if not _draw(slot, 4, p):
		return {"ok": true, "qty": 0, "line": line("hunt_none")}
	var mr: Array = hc.get("meat", [2, 4])
	var meat := JourneyWilds.gathered(_session(), _draw_int(slot, 5, int(mr[0]), int(mr[1])), _part(slot, 7))
	st["hunt"] = left - 1
	_give(slot, &"meat_fish", meat)
	_ensure_slot(slot)["hunted"] = int(_ensure_slot(slot)["hunted"]) + 1
	var by_law := RealmLawLife.took_game(host, slot)
	return {"ok": true, "qty": meat, "line": ScreenWords.w("valley.land.your_arrow_takes_a_young_deer", {"meat": int(meat)}) + (" " + by_law if by_law != "" else "")}


func _sell(slot: int, good: StringName) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _sell_q60(slot, good)
	ValleyLife.QE("valley_land._sell", _qt)
	return _qr


func _sell_q60(slot: int, good: StringName) -> Dictionary:
	var s := _session()
	var have := _goods(slot, good)
	if s == null or s.surfaces == null or have <= 0 or not (good in LAND_GOODS):
		return {"ok": false, "line": ScreenWords.w("valley.land.you_have_none_to_sell")}
	var c0 := _purse(slot)
	var glut0 := glut_bp(good)
	var carried := have
	if s.surfaces.exchange == null:          # a theme that barters pays in goods: no purse to run dry
		have = s.surfaces.units_for(slot, &"sell", good, have, int(s.surfaces.market.get("merchant_coin", 0)))     # as many as the purse stretches to
	if have <= 0:
		return {"ok": false, "line": line("buyer_broke")}
	s.surfaces.submit(slot, &"sell", {source = &"market", good = good, qty = have})
	s.surfaces.flush()
	_reconcile(slot)
	var got := s.surfaces.coin_of(slot) - c0
	if got <= 0:
		return {"ok": false, "line": line("buyer_broke")}
	var unit := roundi(float(got) / float(have))
	var said := ScreenWords.w("valley.land.the_buyer_weighs_it_and_counts", {"got": int(got), "have": int(have), "display_name": ValleySurfaces.display_name(good),
		"lot_words": ScreenWords.w("valley.land.unit_each" if unit * have == got else "valley.land.about_unit_each", {"unit": unit})})
	if have < carried:
		said += " " + line("buyer_part") % [have, carried]
	if glut_bp(good) >= int(cfg("market").get("notice_at_bp", 1200)):
		said += " " + line("buyer_glut") % [ValleySurfaces.display_name(good), s.surfaces.sell_price_for(slot, good)]
		if glut0 < int(cfg("market").get("notice_at_bp", 1200)):      # once a glut, not at every sale into it
			s.surfaces.submit(slot, &"add_journal", {"kind": "prices", "title": ScreenWords.w("valley.land.prices", {"display_name": ValleySurfaces.display_name(good)}),
				"body": line("glut") % ValleySurfaces.display_name(good)})
			s.surfaces.flush()
	return {"ok": true, "qty": have, "unit": unit, "paid": got, "line": said}


func _toast(text: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q60(text)
	ValleyLife.QE("valley_land._toast", _qt)


func _toast_q60(text: String) -> void:
	if text == "":
		return
	last_toast = text
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q60(dt)
	ValleyLife.QE("valley_land._process", _qt)


func _process_q60(dt: float) -> void:
	if angling != null:
		angling.step(dt)
	_accum += dt
	if _accum < TICK_S or world == null:
		return
	_accum = 0.0
	_catch_up()
	_apply_market()
	for sk: Variant in slots.keys():
		_sweep_sim_creel(int(sk), false)      # a cast made through the ledger page lands in the ledger too
	if _keepers != null and is_instance_valid(_keepers):
		for id: String in _keeper_ids:
			_keepers.set_person_shown(id, keeper_here(id))
	hands.sync()
	_watch_keeper()
	if slots.has(_slot()):
		_try_thanks(_slot())


# ------------------------------------------------------------------ saving

## The slot's record for ValleyLandSave (whole numbers only).
func capture_slot(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = capture_slot_q60(slot)
	ValleyLife.QE("valley_land.capture_slot", _qt)
	return _qr


func capture_slot_q60(slot: int) -> Dictionary:
	if not slots.has(slot):
		return {}
	var out := ValleyLandSave.make_slot(slots[slot] as Dictionary)
	if _holds(slot):
		out["stands"] = _stands()
	return out


func capture_shared() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = capture_shared_q60()
	ValleyLife.QE("valley_land.capture_shared", _qt)
	return _qr


func capture_shared_q60() -> Dictionary:
	_apply_market()
	return ValleyLandSave.make_shared(shared)


func apply_restored_shared(d: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	apply_restored_shared_q60(d)
	ValleyLife.QE("valley_land.apply_restored_shared", _qt)


func apply_restored_shared_q60(d: Dictionary) -> void:
	_written_bp.clear()
	if d.is_empty():
		shared = _new_shared()
		return
	shared = ValleyLandSave.read_shared(d)
	var s := _session()
	if s != null and s.surfaces != null:
		var mult: Dictionary = s.surfaces.market.get("price_mult_bp", {})
		for g: StringName in GLUT_GOODS:
			if mult.has(g):
				_written_bp[g] = int(mult[g])      # what the save holds is our own (glutted) price, not a new mean


func apply_restored(slot: int, d: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	apply_restored_q60(slot, d)
	ValleyLife.QE("valley_land.apply_restored", _qt)


func apply_restored_q60(slot: int, d: Dictionary) -> void:
	slots.erase(slot)
	if angling != null:
		angling.slot = -1                  # no line is out in a save
		angling._hide_float()
	if not d.is_empty():
		slots[slot] = ValleyLandSave.read_slot(d)
	restored_echo[slot] = capture_slot(slot)
