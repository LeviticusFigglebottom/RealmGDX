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
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_land.gd of:92")
	if n is ValleyLand:
		return n as ValleyLand
	zzt = LoadTrace.zz(zzt, "valley_land.gd of:94")
	var nb := ValleyLand.new()
	zzt = LoadTrace.zz(zzt, "valley_land.gd of:95")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_land.gd of:96")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_land.gd of:97")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_land.gd of:98")
	return nb


static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return AiData.load_doc("land")


static func cfg(section: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return data().get(section, {}) as Dictionary


static func line(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((data().get("lines", {}) as Dictionary).get(key, ""))


static func tool_row(tool_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (data().get("tools", {}) as Dictionary).get(tool_id, {}) as Dictionary


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


## The land the strip or the bank lies in: the walked town's own, unless a pack's data names one.
func _land_of(place: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var named := String(place.get("biome", ""))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _land_of:124")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _land_of:125")
	return named if named != "" or sess == null else LandOf.here(sess)


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _session:130")
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var zzt := Time.get_ticks_usec()
	if host == null or slot != _slot():
		return null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _actor:136")
	var a: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _actor:137")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


# ------------------------------------------------------------------ building

var _stale := false                   # the ground under it is another (ValleyWorld.ground_is_another)


## Where the strip he works and the pen of his animals lie, as his save has it: they stay there, whatever the finder would say today.
const HIS := ["field", "pen"]
var kept_stands := {}                  # settlement id (text) -> {place id: [x, z in mm]}
var _seen_stands := -1


## Does he have the strip, or animals in the pen?
func _holds(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = slots.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _holds:154")
	return int(rec.get("rent_until", -1)) >= 0 or int(rec.get("hens", 0)) + int(rec.get("goats", 0)) > 0


func _stands() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := kept_stands.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stands:159")
	if world != null and is_instance_valid(world) and not places.is_empty():
		var here := {}
		for id: String in HIS:
			if places.has(id):
				var p: Vector3 = places[id]["pos"]
				here[id] = [roundi(p.x * 1000.0), roundi(p.z * 1000.0)]
		out[str(world.settlement_id)] = here
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stands:166")
	return out


func _on_ground() -> void:
	var zzt := Time.get_ticks_usec()
	_stale = true
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_ground:171")
	build.call_deferred(world, visuals)


## Places the land's places on `p_world` (idempotent per world), wires the save capture, the clock and the market
## listener, and puts back what the last load restored.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null or p_world.landscape == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:179")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:180")
	var ad := ValleyLandSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:181")
	if ad != null:
		ad.capture_slot = Callable(self, &"capture_slot")
		ad.capture_shared = Callable(self, &"capture_shared")
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:184")
	if not p_world.ground_is_another.is_connected(_on_ground):
		p_world.ground_is_another.connect(_on_ground)
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:186")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:198")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:210")
	_bind_clock()
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:211")
	_bind_surfaces()
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:212")
	if shared.is_empty():
		shared = _new_shared()
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:214")
	if ad != null and ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		apply_restored_shared(ad.take_restored_shared())
		apply_restored(_slot(), ad.take_restored(_slot()))
		_migrate_old_tools(_slot())          # cloud W: an old save's tools and creel move into the ledger, once
		_sweep_sim_creel(_slot(), true)
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:220")
	_ensure_slot(_slot())
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:221")
	if sess != null and sess.livelihoods != null:
		sess.livelihoods.before_day = _hands_day
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:223")
	_catch_up()
	zzt = LoadTrace.zz(zzt, "valley_land.gd build:224")
	hands.sync()


## A day of those who work for `slot`, here and above Halungard.
func _hands_day(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	hands.day(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hands_day:230")
	upland.day(slot)


func _clear() -> void:
	var zzt := Time.get_ticks_usec()
	for c in get_children():
		if c == _card:
			continue
		remove_child(c)
		c.free()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _clear:239")
	places.clear()


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _exit_tree:244")
	var ad := ValleyLandSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _exit_tree:245")
	if ad != null:
		ad.capture_slot = Callable()
		ad.capture_shared = Callable()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _exit_tree:248")
	if _clock != null and is_instance_valid(_clock) and _clock.is_connected(&"chronicle_advanced", _on_chronicle_advanced):
		_clock.disconnect(&"chronicle_advanced", _on_chronicle_advanced)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _exit_tree:250")
	if _surfaces_bound != null and (_surfaces_bound as ValleySurfaces).command_applied.is_connected(_on_surface_command):
		(_surfaces_bound as ValleySurfaces).command_applied.disconnect(_on_surface_command)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _exit_tree:252")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _bind_clock() -> void:
	var zzt := Time.get_ticks_usec()
	var c: Variant = host.get(&"living_clock") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _bind_clock:258")
	if c is Object and is_instance_valid(c) and c != _clock and (c as Object).has_signal(&"chronicle_advanced"):
		if _clock != null and is_instance_valid(_clock) and _clock.is_connected(&"chronicle_advanced", _on_chronicle_advanced):
			_clock.disconnect(&"chronicle_advanced", _on_chronicle_advanced)
		_clock = c as Object
		_clock.connect(&"chronicle_advanced", _on_chronicle_advanced)


func _bind_surfaces() -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _bind_surfaces:267")
	var sf: ValleySurfaces = sess.surfaces if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _bind_surfaces:268")
	if sf == _surfaces_bound:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _bind_surfaces:270")
	if _surfaces_bound != null and (_surfaces_bound as ValleySurfaces).command_applied.is_connected(_on_surface_command):
		(_surfaces_bound as ValleySurfaces).command_applied.disconnect(_on_surface_command)
		(_surfaces_bound as ValleySurfaces).sold_aside.disconnect(_on_sold_aside)
		(_surfaces_bound as ValleySurfaces).unit_mult = Callable()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _bind_surfaces:274")
	_surfaces_bound = sf
	zzt = LoadTrace.zz(zzt, "valley_land.gd _bind_surfaces:275")
	if sf != null:
		sf.command_applied.connect(_on_surface_command)
		sf.sold_aside.connect(_on_sold_aside)
		sf.unit_mult = unit_bp


## Where a landmark (or "prop:<id>", a grounded prop's use point) stands, null when the valley has none.
func _landmark(near: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	if near.begins_with("prop:"):
		return ValleyGroundedProps.use_point_of(host, near.substr(5))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _landmark:285")
	var lm: Dictionary = world.landscape.landmarks
	zzt = LoadTrace.zz(zzt, "valley_land.gd _landmark:286")
	return lm.get(near, null)


func _place(row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var at: Variant = _landmark(String(row.get("near", "")))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:291")
	if not (at is Vector3):
		push_warning("ValleyLand: no landmark %s for %s" % [String(row.get("near", "")), String(row.get("id", ""))])
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:294")
	var off: Array = row.get("offset", [0, 0])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:295")
	var want := Vector2((at as Vector3).x + float(off[0]), (at as Vector3).z + float(off[1]))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:296")
	var p2 := _find_ground(want, bool(row.get("water", false)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:297")
	var id := String(row["id"])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:298")
	var kept: Dictionary = kept_stands.get(str(world.settlement_id), {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:299")
	if kept.has(id):
		p2 = Vector2(float(kept[id][0]), float(kept[id][1])) / 1000.0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:301")
	var pos := Vector3(p2.x, world.ground_y_at(p2.x, p2.y), p2.y)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:302")
	places[id] = {"id": id, "kind": String(row.get("kind", id)), "label": String(row.get("label", id)), "pos": pos,
		"reach": float(row.get("reach_m", 2.6)), "row": row}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:304")
	var gp := ValleyGroundedProps.of(host)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:305")
	if gp.world == world:
		gp._keep.append(Vector3(p2.x, p2.y, 1.6))    # later props keep off the place
	zzt = LoadTrace.zz(zzt, "valley_land.gd _place:307")
	if visuals:
		_draw_props(id, pos, row.get("props", []) as Array)
		_stand_keeper(id, pos, row.get("keeper", {}) as Dictionary)


## The holder of the bodies that stand at the land's places.
func keepers() -> StandIns:
	var zzt := Time.get_ticks_usec()
	if _keepers == null or not is_instance_valid(_keepers):
		_keepers = StandIns.new()
		_keepers.name = "LandKeepers"
		_keepers.host = host
		add_child(_keepers)
		_keeper_ids.clear()
	zzt = LoadTrace.zz(zzt, "valley_land.gd keepers:320")
	return _keepers


var _keepers: StandIns = null
var _keeper_ids: Array[String] = []

## Who the card speaks of (the farmer, the miller's boy, the buyer), beside the place's things while the day lasts.
func _stand_keeper(id: String, pos: Vector3, k: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not k.has("look") or not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stand_keeper:330")
	keepers()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stand_keeper:331")
	var off: Array = k.get("at", [0.0, -1.2])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stand_keeper:332")
	var at := StandIns.low_ground(world, pos + Vector3(float(off[0]), 0.0, float(off[1])))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stand_keeper:333")
	_keepers.person(id, k.get("look", {}), at, StandIns.yaw_to(at, pos + Vector3(0.0, 0.0, 0.6)), &"idle_look", StringName(String(k.get("holds", ""))))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stand_keeper:334")
	if not _keeper_ids.has(id):
		_keeper_ids.append(id)


## The nearest standing spot to `want`: open ground (no road bed, building lot, site or tree), or for a fishing place
## a bank: dry ground within a couple of metres of open water.
func _find_ground(want: Vector2, bank: bool) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var gp := ValleyGroundedProps.of(host)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _find_ground:342")
	var can_ask := gp.world == world
	zzt = LoadTrace.zz(zzt, "valley_land.gd _find_ground:343")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd _find_ground:359")
	return want


func _draw_props(id: String, pos: Vector3, props: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var parts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_props:364")
	for p_v: Variant in props:
		var p: Array = p_v
		var xf := Transform3D(Basis(Vector3.UP, float(int(p[3])) * PI * 0.5), Vector3(float(p[1]), 0.0, float(p[2])))
		parts.append({"model": String(p[0]), "xf": xf})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_props:368")
	var me := AiVoxelModels.merged(parts)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_props:369")
	if me == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_props:371")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_props:372")
	mi.name = "Land_%s" % id
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_props:373")
	mi.mesh = me
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_props:374")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_props:375")
	mi.position = pos
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_props:376")
	add_child(mi)


func place_pos(id: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return (places.get(id, {}) as Dictionary).get("pos", Vector3.INF)


# ------------------------------------------------------------------ state

func _new_shared() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var stock := {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _new_shared:387")
	for k: String in STOCKS:
		stock[k] = int(cfg(k).get("stock_max", 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _new_shared:389")
	return {"stock": stock, "glut": {}, "base_bp": {}, "day": _day()}


static func _new_slot() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"rent_until": -1, "hens": 0, "goats": 0, "fed_day": -1, "eggs": 0, "milk": 0,
		"caught": 0, "dug": 0, "hunted": 0, "harvested": 0, "best_g": 0, "scraps": 0, "sold": {}}


func _ensure_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(slot):
		slots[slot] = _new_slot()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _ensure_slot:400")
	return slots[slot]


func slot_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _ensure_slot(slot).duplicate(true)


func has_tool(slot: int, tool_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if tool_id == "hoe":
		return rented(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd has_tool:410")
	return tool_item(slot, tool_id) != null


## The session's ItemLedger (the one inventory), or null outside a booted valley.
func _ledger() -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _ledger:416")
	var m9: Variant = s.get(&"m9_world") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _ledger:417")
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _ledger:418")
	return led as ItemLedger if led is ItemLedger else null


func _ledger_on(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var led := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _ledger_on:423")
	return led != null and led.is_slot_active(slot)


## The thing `tool_id` is in the pack (data tools.<id>.thing -> ItemLedger item `kit.<thing>`), carried, or null.
func tool_item(slot: int, tool_id: String) -> ItemModel:
	var zzt := Time.get_ticks_usec()
	var thing := String(tool_row(tool_id).get("thing", ""))
	zzt = LoadTrace.zz(zzt, "valley_land.gd tool_item:429")
	if thing == "" or not _ledger_on(slot):
		return null
	zzt = LoadTrace.zz(zzt, "valley_land.gd tool_item:431")
	for it: ItemModel in _ledger().list_items(slot):
		if it.base_id == "kit." + thing or (tool_row(tool_id).has("weapon") and is_bow(it)):
			return it
	zzt = LoadTrace.zz(zzt, "valley_land.gd tool_item:434")
	return null


## Cloud Y, the hunt: a bow that looses arrows, and is his own (a lender's practice bow is not).
static func is_bow(it: ItemModel) -> bool:
	var zzt := Time.get_ticks_usec()
	return GearCatalog.kind(it) == &"weapon" and GearCatalog.archetype_of(it) == "recurve_bow" and not it.craft_spec.has(ValleyGear.LOAN_KEY)


## The slot's own bow; a bundle bought from the warden before bows were real ones is strung for him. Null: he has none.
func string_bow(slot: int) -> ItemModel:
	var zzt := Time.get_ticks_usec()
	var it := tool_item(slot, "bow")
	zzt = LoadTrace.zz(zzt, "valley_land.gd string_bow:445")
	if it != null and not is_bow(it):
		_ledger().remove_item(slot, it.item_id)
		_mint_tool(slot, "bow")
		it = tool_item(slot, "bow")
	zzt = LoadTrace.zz(zzt, "valley_land.gd string_bow:449")
	return it


## Makes the tool a thing the slot owns, into the pack (not the hand). False when there is no ledger to hold it.
func _mint_tool(slot: int, tool_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var thing := String(tool_row(tool_id).get("thing", ""))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:455")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:456")
	if thing == "" or s == null or not _ledger_on(slot):
		return false
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:458")
	var led := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:459")
	var g := PlayerGear.of(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:460")
	var ctx := GearMaker.context(s, int(led.slot_state(slot).get("person_id", 0)), "poor", posmod(_tick_now(), 100000))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:461")
	var arm: Dictionary = tool_row(tool_id).get("weapon", {})          # cloud Y: the hunting bow is a bow, not a bundle
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:462")
	var it := GearMaker.make(led.data, String(arm.get("base", "kit." + thing)), ctx, {"name": String(arm["name"]), "tier": String(arm["tier"])} if not arm.is_empty() else {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:463")
	if it == null or g == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:465")
	if tool_row(tool_id).has("mark"):         # a real arm at a neighbour's price: the seller's mark, and no shop buys it
		it.craft_spec[ItemTrade.MARK_KEY] = String(tool_row(tool_id)["mark"])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _mint_tool:467")
	return bool(g.take_new(it, false).get("ok", false))


func rented(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(_ensure_slot(slot)["rent_until"]) >= _day()


func stock(kind: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int((shared.get("stock", {}) as Dictionary).get(kind, 0))


# ------------------------------------------------------------------ time

func _tick_now() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _tick_now:482")
	return int(s.chronicle.call(&"get_tick")) if (s != null and s.chronicle != null) else 0


func _day() -> int:
	var zzt := Time.get_ticks_usec()
	return _tick_now() / 1440


func _hour() -> float:
	var zzt := Time.get_ticks_usec()
	var rig: Variant = host.get(&"atmosphere_rig") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hour:491")
	if rig is AtmosphereRig and is_instance_valid(rig):
		return (rig as AtmosphereRig).get_hour()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hour:493")
	return float(posmod(_tick_now(), 1440)) / 60.0


## The season the valley's calendar shows (WeatherClimateSim), lower case; the farm's own reckoning without one.
func season() -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd season:499")
	var ws: Variant = s.get(&"weather_sim") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd season:500")
	if ws is WeatherClimateSim:
		return String((ws as WeatherClimateSim).season).to_lower()
	zzt = LoadTrace.zz(zzt, "valley_land.gd season:502")
	return FarmingFishingSim.season_for_day(_day())


## The livelihoods' day follows the Chronicle's (it is the day the farm ticks and the crops are sown on), shifted so
## its own season reckoning agrees with the calendar's.
func _sync_livelihoods_day(tick: int = -1) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sync_livelihoods_day:509")
	if s == null or s.livelihoods == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sync_livelihoods_day:511")
	var d := (tick if tick >= 0 else _tick_now()) / 1440
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sync_livelihoods_day:512")
	var want := FarmingFishingSim.SEASONS.find(season())
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sync_livelihoods_day:513")
	var have := FarmingFishingSim.SEASONS.find(FarmingFishingSim.season_for_day(d))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sync_livelihoods_day:514")
	if want >= 0 and have >= 0 and want != have:
		d += posmod(want - have, 4) * FarmingFishingSim.DAYS_PER_SEASON
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sync_livelihoods_day:516")
	s.livelihoods.current_day = d


func _on_chronicle_advanced(_from: int, to_tick: int, _days: int) -> void:
	var zzt := Time.get_ticks_usec()
	_sync_livelihoods_day(to_tick)


## The valley's time now in game minutes: the Chronicle's tick plus the minutes the living clock still owes it (the
## Chronicle steps by whole hours; the sky and the clock's carry hold the rest).
func now_minutes() -> int:
	var zzt := Time.get_ticks_usec()
	var clock: Variant = host.get(&"living_clock") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd now_minutes:527")
	var owed := 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd now_minutes:528")
	if clock is LivingClock and is_instance_valid(clock):
		owed = int(floor((clock as LivingClock).pending_minutes()))
	zzt = LoadTrace.zz(zzt, "valley_land.gd now_minutes:530")
	return _tick_now() + owed


## Moves the valley's time on by `minutes` the way sleeping does: the one way time is passed on purpose
## (ValleyOrientation.pass_minutes: the living clock, the sky with it, the Chronicle's carry owed on the clock).
func pass_time(minutes: int) -> void:
	var zzt := Time.get_ticks_usec()
	if minutes <= 0 or host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd pass_time:538")
	ValleyOrientation.pass_minutes(host, minutes)
	zzt = LoadTrace.zz(zzt, "valley_land.gd pass_time:539")
	_catch_up()


## Counts the days that have passed since last time (however the time moved: the clock, sleep, travel, a deed's
## days): the places' stocks come back, the glut eases, the pen lays, the creel's spoilt fish are thrown out.
## The share (bp) of its usual growth a place gives in a season (data `seasons`), and what comes back on day `d`: whole
## units, the parts carried from day to day so that a season's days add up to its share.
static func season_bp(kind: String, se: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int(((cfg("seasons").get("regen_bp", {}) as Dictionary).get(kind, {}) as Dictionary).get(se, BP))


static func regen_on(kind: String, se: String, d: int) -> int:
	var zzt := Time.get_ticks_usec()
	var a := int(cfg(kind).get("regen_per_day", 0)) * season_bp(kind, se)
	zzt = LoadTrace.zz(zzt, "valley_land.gd regen_on:552")
	return ((d + 1) * a) / BP - (d * a) / BP


func season_words(kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	var name_s := season().capitalize()
	zzt = LoadTrace.zz(zzt, "valley_land.gd season_words:557")
	var w: Dictionary = cfg("seasons").get("words", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd season_words:558")
	var bp := season_bp(kind, season())
	zzt = LoadTrace.zz(zzt, "valley_land.gd season_words:559")
	if bp >= int(cfg("seasons").get("good_from", 11500)):
		return String(w["good"]).format({"season": name_s})
	zzt = LoadTrace.zz(zzt, "valley_land.gd season_words:561")
	return String(w["poor"]).format({"season": name_s}) if bp <= int(cfg("seasons").get("poor_to", 8500)) else name_s


## The buyer's answer to "what is worth bringing": what her stalls are full of, what they want, the season and what comes
## after it. `glut`: Callable(good) -> bp; `price`: Callable(good) -> copper; `days`: to the next season (-1 unknown).
static func buyer_says(se: String, glut: Callable, price: Callable, days: int) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = cfg("seasons").get("words", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:568")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:569")
	var worst := ""
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:570")
	var best := ""
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:571")
	var best_worth := 0
	# What a day's work brings, by what the season lets its place give (bp): she does not ask for ore by the lump.
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:573")
	var gives := {"stone": season_bp("quarry", se), "meat_fish": maxi(season_bp("fishing", se), season_bp("hunt", se)), "grain": BP, "cloth": BP}
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:574")
	for g: StringName in LAND_GOODS:
		var s := String(g)
		if int(glut.call(s)) >= int(cfg("market").get("notice_at_bp", 1200)) and (worst == "" or int(glut.call(s)) > int(glut.call(worst))):
			worst = s
		if gives.has(s) and int(glut.call(s)) <= 0:
			var worth := int(price.call(s)) * int(gives[s])
			if worth > best_worth:
				best = s
				best_worth = worth
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:583")
	if worst != "":
		out.append(String(w["full"]).format({"good": ValleySurfaces.display_name(StringName(worst))}))
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:585")
	if best != "":
		out.append(String(w["want"]).format({"good": ValleySurfaces.display_name(StringName(best)), "price": int(price.call(best))}))
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:587")
	out.append(String((w["now"] as Dictionary).get(se, "")))
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:588")
	out.append(String((w["next"] as Dictionary).get(se, "")))
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:589")
	if days > 0 and days <= 30:
		var ss := FarmingFishingSim.SEASONS
		out.append(String(w["soon"]).format({"next": String(ss[(ss.find(se) + 1) % 4]).capitalize(), "days": VoiceWords.count(days, "day")}))
	zzt = LoadTrace.zz(zzt, "valley_land.gd buyer_says:592")
	return " ".join(out).replace("\" \"", " ")


## Days till the calendar's season turns, -1 where the season stands still.
func days_to_next_season() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd days_to_next_season:598")
	var ws: Variant = s.get(&"weather_sim") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd days_to_next_season:599")
	if not (ws is WeatherClimateSim) or not (ws as WeatherClimateSim).knob_seasons:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_land.gd days_to_next_season:601")
	return WeatherClimateSim.DAYS_PER_SEASON - posmod(posmod((ws as WeatherClimateSim).day, WeatherClimateSim.DAYS_PER_YEAR), WeatherClimateSim.DAYS_PER_SEASON)


func _catch_up() -> void:
	var zzt := Time.get_ticks_usec()
	if shared.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _catch_up:607")
	_sync_livelihoods_day()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _catch_up:608")
	var today := _day()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _catch_up:609")
	var last := int(shared.get("day", today))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _catch_up:610")
	if today <= last:
		shared["day"] = today if today < last else last
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _catch_up:613")
	var n := mini(today - last, MAX_CATCH_UP_DAYS)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _catch_up:614")
	for i in n:
		_one_day(last + i + 1)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _catch_up:616")
	shared["day"] = today
	zzt = LoadTrace.zz(zzt, "valley_land.gd _catch_up:617")
	day_runs += n


func _one_day(d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = shared["stock"]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:622")
	var se := season()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:623")
	for k: String in STOCKS:
		var c := cfg(k)
		st[k] = mini(int(c.get("stock_max", 0)), int(st.get(k, 0)) + regen_on(k, se, d))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:626")
	var m := cfg("market")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:627")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:637")
	var glut: Dictionary = shared["glut"]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:638")
	for g: Variant in glut.keys():
		var before := int(glut[g])
		var after := glut_after_day(before, keep_of(m, String(g), before), int(m.get("glut_ease_min_bp", 1)))
		if after == 0:
			glut.erase(g)
		else:
			glut[g] = after
		if before >= int(m.get("notice_at_bp", 1200)) and after < int(m.get("notice_at_bp", 1200)):
			_toast(line("recovered") % ValleySurfaces.display_name(StringName(String(g))))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:647")
	var ses := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:648")
	if ses != null and ses.surfaces != null and ses.surfaces.market.has("merchant_coin"):
		ses.surfaces.market["merchant_coin"] = purse_after_day(int(ses.surfaces.market["merchant_coin"]), int(m.get("purse_mean_cp", 2000)), int(m.get("purse_step_cp", 160)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:650")
	var pc := cfg("pen")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:651")
	for sk: Variant in slots.keys():
		var rec: Dictionary = slots[sk]
		if int(rec["fed_day"]) >= d - 1 and int(rec["hens"]) + int(rec["goats"]) > 0:
			var keep := int(pc.get("keep_days", 3))
			var per := int(pc.get("per_measure", 1))     # one lone hen must be able to fill a basket
			rec["eggs"] = mini(int(rec["eggs"]) + int(rec["hens"]) * int(pc.get("egg_per_hen", 1)), maxi(int(rec["hens"]) * keep, per if int(rec["hens"]) > 0 else 0))
			rec["milk"] = mini(int(rec["milk"]) + int(rec["goats"]) * int(pc.get("milk_per_goat", 1)), maxi(int(rec["goats"]) * keep, per if int(rec["goats"]) > 0 else 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _one_day:658")
	for sk2: Variant in slots.keys():
		_throw_out_spoilt(int(sk2), d * 1440)
		_orders_day(int(sk2), d)


# ------------------------------------------------------------------ a neighbour's order (ValleyOrders)

## The day's turn of `slot`'s order: a promise not kept is told and remembered, a new wish is asked.
func _orders_day(slot: int, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rec := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _orders_day:668")
	var o: Dictionary = rec.get("order", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _orders_day:669")
	var seed_v := _seed()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _orders_day:670")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _orders_day:671")
	var got := ValleyOrders.turn(rec, d, ValleyOrders.candidates(String(rec.get("order_last", "")), season(), _asker_lives, func(g: String) -> int: return glut_bp(StringName(g))),
		func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(seed_v, 0x1A500 + slot, STREAM, d, salt, lo, hi),
		func(g: String) -> int: return s.surfaces.sell_price_at(slot, StringName(g), _in_season(base_bp(StringName(g)), StringName(g))) if s != null and s.surfaces != null else 0)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _orders_day:674")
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
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _seed:687")
	return int(s.get(&"world_seed")) if (s != null and s.get(&"world_seed") != null) else 1


func _order_news(slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if slot == _slot():
		_toast(text)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order_news:693")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order_news:694")
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "orders", "title": String((ValleyOrders.cfg().get("words", {}) as Dictionary).get("fact", "")), "body": text})
		s.surfaces.flush()


func _asker_id(key: String) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _asker_id:701")
	var dl: Variant = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _asker_id:702")
	return int((dl as ValleyDeeds).person_by_key(key)) if dl is ValleyDeeds else 0


## Is the neighbour of that key among the living of the town?
func _asker_lives(key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var res: ValleyResidents = _residents()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _asker_lives:708")
	if res == null or _asker_id(key) == 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_land.gd _asker_lives:710")
	return res.agents.any(func(a: ValleyResidents.Agent) -> bool: return a.key == key)


func _residents() -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get(&"ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _residents:715")
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	zzt = LoadTrace.zz(zzt, "valley_land.gd _residents:717")
	return null


func asker_name(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd asker_name:722")
	var id := _asker_id(key)
	zzt = LoadTrace.zz(zzt, "valley_land.gd asker_name:723")
	return String((s.deeds.store as Object).call(&"display_name", id)) if id != 0 else key


## A kept or broken promise in the neighbour's opinion of the player's person.
func _regard(slot: int, key: String, opinion: int, familiarity: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _regard:729")
	var id := _asker_id(key)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _regard:730")
	if s == null or id == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _regard:732")
	(s.deeds.store as Object).call(&"nudge_rel", id, s.deeds.person_of(slot), opinion, familiarity)


func order_word(key: String, o: Dictionary, more: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = ValleyOrders.cfg().get("words", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd order_word:737")
	var k := ValleyOrders.kind(String(o.get("id", "")))
	zzt = LoadTrace.zz(zzt, "valley_land.gd order_word:738")
	var left := int(o.get("until", 0)) - _day()
	zzt = LoadTrace.zz(zzt, "valley_land.gd order_word:739")
	var args := {"who": String(o["who"]) if o.has("who") else asker_name(String(k.get("who", ""))), "ask": String(k.get("ask", "")), "good": String(k.get("bunches", ValleySurfaces.display_name(StringName(String(k.get("good", "")))))),
		"qty": int(o.get("qty", 0)), "pay": VoiceWords.money(int(o.get("pay", 0))),
		"when": String(w["today"]) if left <= 0 else (String(w["tomorrow"]) if left == 1 else String(w["days"]).format({"n": left}))}
	zzt = LoadTrace.zz(zzt, "valley_land.gd order_word:742")
	args.merge(more, true)
	zzt = LoadTrace.zz(zzt, "valley_land.gd order_word:743")
	return String(w.get(key, key)).format(args)


## The resident key of whoever waits for `slot`'s order now, "" when nobody does (TownLives spares them).
func order_giver(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var o: Dictionary = _ensure_slot(slot).get("order", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd order_giver:749")
	return "" if o.is_empty() else String(ValleyOrders.kind(String(o["id"])).get("who", ""))


## The order's lines on the buyer's card: {body, fact, choices}; {} when nobody wants anything.
func order_rows(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o: Dictionary = _ensure_slot(slot).get("order", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd order_rows:755")
	if o.is_empty() or o.has("sid"):      # a country town's: at its own buyer (town_order_rows)
		return {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd order_rows:757")
	return _rows_of(slot, o)


func _rows_of(slot: int, o: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var have := _order_have(slot, o)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _rows_of:762")
	var more := {"have": have}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _rows_of:763")
	if int(o["taken"]) == 0:
		return {"body": order_word("ask", o), "choices": [{"id": "order:take", "text": order_word("take", o), "enabled": true, "hint": order_word("take_hint", o)}, {"id": "order:pass", "text": order_word("pass", o), "enabled": true, "hint": order_word("pass_hint", o)}],
			"fact": order_word("fact_v", o)}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _rows_of:766")
	return {"body": order_word("taken", o, more), "fact": order_word("fact_v", o), "choices": [{"id": "order:give", "text": order_word("give", o),
		"enabled": have >= int(o["qty"]), "hint": "" if have >= int(o["qty"]) else order_word("give_short", o, more)}]}


## The neighbours' wishes at a country town's buyer (`here`: ValleyTownHouse.here_of; `askers`: {order kind: who of the town}):
## {body, fact, choices}, always with a body. A wish is asked when he asks for one, at that town's prices.
func town_order_rows(slot: int, here: Dictionary, askers: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_catch_up()
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:774")
	var rec := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:775")
	var sid := int(here["id"])
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:776")
	var said := ""
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:777")
	var t: Dictionary = rec.get("thanks", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:778")
	if int(t.get("sid", 0)) == sid and _day() >= int(t["day"]):      # what came of the last one
		said = ValleyTownHouse.word("orders", "thanks", here).replace("{who}", String(t["who"])).replace("{after}", String(ValleyOrders.kind(String(t["id"])).get("after", "")))
		rec["thanks"] = {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:781")
	var o: Dictionary = rec.get("order", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:782")
	if int(o.get("taken", 0)) == 1 and int(o.get("sid", 0)) != sid:
		return {"body": (said + "\n\n" + ValleyTownHouse.word("orders", "elsewhere", here)).strip_edges(), "fact": order_word("fact_v", o), "choices": []}
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:784")
	if int(o.get("sid", 0)) != sid:
		var s := _session()
		var seed_v := _seed()
		var d := _day()
		ValleyOrders.ask_in_town(rec, d, sid, askers, func(g: String) -> int: return glut_bp_of_town(sid, StringName(g)),
			func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(seed_v, (0x1A500 + slot) ^ (sid * 7919), STREAM, d, salt, lo, hi),
			func(g: String) -> int: return s.surfaces.sell_price_at(slot, StringName(g), _town_board_bp(here, StringName(g))) if s != null and s.surfaces != null else 0)
		o = rec.get("order", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:792")
	if int(o.get("sid", 0)) != sid:
		return {"body": (said + "\n\n" + ValleyTownHouse.word("orders", "none", here)).strip_edges(), "fact": "", "choices": []}
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:794")
	var rows := _rows_of(slot, o)
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:795")
	rows["body"] = (said + "\n\n" + String(rows["body"])).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order_rows:796")
	return rows


## What the stalls of a country town ask for `good` now, over its usual price (its Chronicle's board, SettlementServices).
func _town_board_bp(here: Dictionary, good: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _town_board_bp:802")
	var rec := ValleyTownHouse.record(host, int(here["id"]))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _town_board_bp:803")
	if rec.is_empty():
		return BP
	zzt = LoadTrace.zz(zzt, "valley_land.gd _town_board_bp:805")
	return int((s.surfaces.market_of(SettlementServices.open_market(s.surfaces, rec, s.chronicle)).get("price_mult_bp", {}) as Dictionary).get(good, BP))


func town_order(slot: int, here: Dictionary, what: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if int((_ensure_slot(slot).get("order", {}) as Dictionary).get("sid", 0)) != int(here["id"]):
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order:811")
	var out := _order(slot, what)
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order:812")
	worked.emit(slot, "order:" + what, out)
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_order:813")
	return out


## What of `good` his pack must keep for a neighbour he has promised it to (0: nothing).
func promised(slot: int, good: String) -> int:
	var zzt := Time.get_ticks_usec()
	var o: Dictionary = _ensure_slot(slot).get("order", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd promised:819")
	if int(o.get("taken", 0)) != 1 or String(o["good"]) != good or ValleyOrders.kind(String(o["id"])).has("bunches"):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd promised:821")
	return int(o["qty"])


## What he could hand over for order `o`, in what it counts (measures, or bunches).
func _order_have(slot: int, o: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var good := String(o["good"])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order_have:827")
	return ValleyOrders.have(ValleyOrders.kind(String(o["id"])), _goods(slot, StringName(good)), int((_ensure_slot(slot).get("bunches", {}) as Dictionary).get(good, 0)))


func _order(slot: int, what: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:832")
	var o: Dictionary = rec.get("order", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:833")
	if o.is_empty():
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:835")
	if what == "take":
		if int(o["taken"]) == 1:
			return {"ok": false, "line": ""}
		o["taken"] = 1
		return {"ok": true, "line": order_word("took", o)}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:840")
	if what == "pass":
		if int(o["taken"]) == 1:
			return {"ok": false, "line": ""}
		ValleyOrders.pass_by(rec, _day())
		return {"ok": true, "line": order_word("passed", o)}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:845")
	var good := StringName(String(o["good"]))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:846")
	var have := _order_have(slot, o)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:847")
	if int(o["taken"]) != 1 or have < int(o["qty"]):
		return {"ok": false, "line": order_word("give_short", o, {"have": have})}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:849")
	var said := order_word("gave", o)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:850")
	var kept: Dictionary = rec.get("bunches", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:851")
	var out := ValleyOrders.hand_over(ValleyOrders.kind(String(o["id"])), int(o["qty"]), int(kept.get(String(good), 0)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:852")
	if out.x > 0:
		_give(slot, good, -out.x)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:854")
	if out.y > 0:
		kept[String(good)] = out.y
		rec["bunches"] = kept
	else:
		kept.erase(String(good))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:859")
	_give_back(slot, int(o["pay"]))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:860")
	_regard(slot, String(ValleyOrders.kind(String(o["id"])).get("who", "")), int(ValleyOrders.cfg().get("opinion", 90)), int(ValleyOrders.cfg().get("familiarity", 20)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:861")
	ValleyOrders.fulfil(rec, _day())
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order:862")
	return {"ok": true, "line": said, "paid": int(o["pay"]), "qty": int(o["qty"]), "good": String(good)}


## The neighbour he served, met in the street some days on, tells him what came of it. Once; forgotten after a while.
func _try_thanks(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rec := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _try_thanks:868")
	var t: Dictionary = rec.get("thanks", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _try_thanks:869")
	if t.is_empty() or _day() < int(t["day"]) or (t.has("sid") and _day() <= int(t["day"]) + int(ValleyOrders.cfg().get("thanks_keep_days", 12))):
		return      # a country town's thanks wait at its buyer (town_order_rows)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _try_thanks:871")
	if _day() > int(t["day"]) + int(ValleyOrders.cfg().get("thanks_keep_days", 12)):
		rec["thanks"] = {}
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _try_thanks:874")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _try_thanks:875")
	var res := _residents()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _try_thanks:876")
	var k := ValleyOrders.kind(String(t["id"]))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _try_thanks:877")
	if a == null or res == null or res.gate == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _try_thanks:879")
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
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _order_news_quiet:895")
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "orders", "title": String((ValleyOrders.cfg().get("words", {}) as Dictionary).get("fact", "")), "body": text})


## The creel of `slot` as the pages that count a catch see it (the K ledger's homestead card, the livelihood card):
## the ledger's Meat & Fish stacks with a caught tick, {fresh, salted}. Zeros outside a session with a ledger.
static func ledger_creel(session: Object, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"fresh": 0, "salted": 0}
	zzt = LoadTrace.zz(zzt, "valley_land.gd ledger_creel:903")
	var m9: Variant = session.get(&"m9_world") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd ledger_creel:904")
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd ledger_creel:905")
	if not (led is ItemLedger) or not (led as ItemLedger).is_slot_active(slot):
		return out
	zzt = LoadTrace.zz(zzt, "valley_land.gd ledger_creel:907")
	var good := String(cfg("fishing").get("good", "meat_fish"))
	zzt = LoadTrace.zz(zzt, "valley_land.gd ledger_creel:908")
	for r: Dictionary in (led as ItemLedger).goods_rows(slot):
		if String(r.get("id", "")) == good and r.has("fresh_tick"):
			var k := "salted" if String(r.get("freshness_state", "fresh")) == "salted" else "fresh"
			out[k] = int(out[k]) + int(r.get("count", 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd ledger_creel:912")
	return out


func _fish_good() -> String:
	var zzt := Time.get_ticks_usec()
	return String(cfg("fishing").get("good", "meat_fish"))


## The creel: the slot's stacks of the catch's good that carry the tick they were caught, on the body (copies).
func creel_rows(slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_land.gd creel_rows:922")
	if not _ledger_on(slot):
		return out
	zzt = LoadTrace.zz(zzt, "valley_land.gd creel_rows:924")
	for r: Dictionary in _ledger().goods_rows(slot):
		if String(r.get("id", "")) == _fish_good() and r.has("fresh_tick"):
			out.append(r)
	zzt = LoadTrace.zz(zzt, "valley_land.gd creel_rows:927")
	return out


## Fish in the creel, salted or not (a spoilt one is thrown out at the day's turn).
func creel_count(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd creel_count:933")
	for r: Dictionary in creel_rows(slot):
		n += int(r.get("count", 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd creel_count:935")
	return n


func _spoil_days(salted: bool) -> float:
	var zzt := Time.get_ticks_usec()
	var fs := cfg("fishing")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _spoil_days:940")
	return float(fs.get("salted_spoil_days", 12.0)) if salted else float(fs.get("spoil_days", 2.0))


## How fresh a stack of the catch is at `at_tick` (now when -1): ItemLedger.compute_item_freshness over the days since
## its fresh_tick, with the stack's own keeping time (salted keeps longer). {ok, freshness, state: fresh..spoiled}.
func fish_freshness(row: Dictionary, at_tick: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var led := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_land.gd fish_freshness:947")
	if led == null or not row.has("fresh_tick"):
		return {"ok": false, "state": "fresh", "freshness": 1.0}
	zzt = LoadTrace.zz(zzt, "valley_land.gd fish_freshness:949")
	var it := ItemModel.new()
	zzt = LoadTrace.zz(zzt, "valley_land.gd fish_freshness:950")
	it.craft_profile = {"spoil_days": _spoil_days(String(row.get("freshness_state", "fresh")) == "salted")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd fish_freshness:951")
	var now := at_tick if at_tick >= 0 else _tick_now()
	zzt = LoadTrace.zz(zzt, "valley_land.gd fish_freshness:952")
	var days := maxf(0.0, float(now - int(row["fresh_tick"])) / 1440.0)
	zzt = LoadTrace.zz(zzt, "valley_land.gd fish_freshness:953")
	return led.compute_item_freshness(it, days, float(cfg("fishing").get("ambient_c", 15.0)))


## Every place the slot keeps goods: the body ("") and each chest or heap that holds some.
func _goods_places(slot: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = [""]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _goods_places:959")
	var conts: Dictionary = _ledger().slot_state(slot).get("containers", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _goods_places:960")
	var ids := conts.keys()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _goods_places:961")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _goods_places:962")
	for cid: Variant in ids:
		if (conts[cid] as Dictionary).get("goods") is Dictionary:
			out.append(String(cid))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _goods_places:965")
	return out


## Throws out the catch that has spoilt by `at_tick` (on the body and in chests); the purse loses what was carried.
func _throw_out_spoilt(slot: int, at_tick: int = -1) -> int:
	var zzt := Time.get_ticks_usec()
	if not _ledger_on(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _throw_out_spoilt:972")
	var led := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _throw_out_spoilt:973")
	var good := _fish_good()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _throw_out_spoilt:974")
	var thrown := 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _throw_out_spoilt:975")
	var based := false
	zzt = LoadTrace.zz(zzt, "valley_land.gd _throw_out_spoilt:976")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd _throw_out_spoilt:993")
	if thrown > 0:
		_reconcile(slot)
		if slot == _slot():
			_toast(line("spoilt"))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _throw_out_spoilt:997")
	return thrown


## Lands `n` fish in the creel: Meat & Fish in the ledger, marked with the tick they were caught.
func _land_catch(slot: int, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	if n <= 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _land_catch:1004")
	if not _ledger_on(slot):
		_give(slot, StringName(_fish_good()), n)
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _land_catch:1007")
	_reconcile(slot)    # the purse's base first, so the catch reaches the purse as a change
	zzt = LoadTrace.zz(zzt, "valley_land.gd _land_catch:1008")
	_ledger().add_goods(slot, _fish_good(), n, {"freshness": "fresh", "fresh_tick": _tick_now(), "src": "n_land", "unit_kg": 0.5})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _land_catch:1009")
	_reconcile(slot)


## Salts up to `qty` fresh fish of the creel (the oldest first). Returns how many were salted.
func _salt_catch(slot: int, qty: int) -> int:
	var zzt := Time.get_ticks_usec()
	return salt_in_ledger(_ledger(), slot, qty) if _ledger_on(slot) else 0


## The K page's "salt the catch" names a fish by its catch id; the valley's catch lies in the ledger, which has stacks
## and no such ids. This one stands for "a fresh fish of the ledger's creel".
const LEDGER_CATCH := 2147483001


## A fish salted from the K page: the rule and the price of the bank's own card (a copper of salt a fish).
static func salt_one(session: Object, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m9: Variant = session.get(&"m9_world") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_one:1025")
	var led: ItemLedger = (m9 as Object).get(&"item_ledger") as ItemLedger if m9 is Object else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_one:1026")
	var surf: ValleySurfaces = session.get(&"surfaces") as ValleySurfaces if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_one:1027")
	if led == null or not led.is_slot_active(slot) or surf == null or int(ledger_creel(session, slot)["fresh"]) <= 0:
		return {"ok": false, "error": "unknown_catch"}
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_one:1029")
	if surf.coin_of(slot) < 1:
		return {"ok": false, "error": "insufficient_coin"}
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_one:1031")
	if salt_in_ledger(led, slot, 1) != 1:
		return {"ok": false, "error": "unknown_catch"}
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_one:1033")
	surf.credit_coin(slot, -1)
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_one:1034")
	return {"ok": true, "catch_id": LEDGER_CATCH, "salted": true}


static func salt_in_ledger(led: ItemLedger, slot: int, qty: int) -> int:
	var zzt := Time.get_ticks_usec()
	if qty <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_in_ledger:1040")
	var good := String(cfg("fishing").get("good", "meat_fish"))
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_in_ledger:1041")
	var left := qty
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_in_ledger:1042")
	var back: Array = []
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_in_ledger:1043")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_in_ledger:1058")
	led.put_goods_rows(slot, back)
	zzt = LoadTrace.zz(zzt, "valley_land.gd salt_in_ledger:1059")
	return qty - left


func _unsalted(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _unsalted:1064")
	for r: Dictionary in creel_rows(slot):
		if String(r.get("freshness_state", "fresh")) == "fresh":
			n += int(r.get("count", 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _unsalted:1067")
	return n


## FarmingFishingSim keeps its own creel (other scenes read it); in the valley the catch lives in the ledger, so any
## fish there move into it and leave the sim. `credited`: a save from before the move, whose fish were counted in the
## purse's Meat & Fish already (they are re-marked, not added); otherwise (a cast through the ledger page) they are new.
func _sweep_sim_creel(slot: int, credited: bool) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1075")
	if s == null or s.livelihoods == null or not _ledger_on(slot) or not s.livelihoods.farming_fishing.has_slot(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1077")
	var creel: Array = s.livelihoods.farming_fishing.ensure_slot(slot).get("fish_creel", [])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1078")
	if creel.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1080")
	var led := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1081")
	var good := _fish_good()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1082")
	var fish: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1083")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1095")
	creel.clear()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1096")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1097")
	if credited:
		led.take_goods(slot, good, mini(fish.size(), led.goods_count(slot, good, "", 0)), "", 0)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1099")
	for o: Dictionary in fish:
		led.add_goods(slot, good, 1, o)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1101")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sweep_sim_creel:1102")
	return fish.size()


## A journey saved before the tools were things: each tool the land's record held becomes a thing in the pack, once.
func _migrate_old_tools(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rec := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _migrate_old_tools:1108")
	var old: Dictionary = rec.get("tools", {}) if rec.get("tools") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _migrate_old_tools:1109")
	if old.is_empty() or not _ledger_on(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _migrate_old_tools:1111")
	var keep := {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _migrate_old_tools:1112")
	for t: Variant in old.keys():
		if bool(old[t]) and not has_tool(slot, String(t)) and not _mint_tool(slot, String(t)):
			keep[t] = true
	zzt = LoadTrace.zz(zzt, "valley_land.gd _migrate_old_tools:1115")
	if keep.is_empty():
		rec.erase("tools")
	else:
		rec["tools"] = keep


# ------------------------------------------------------------------ the market

func _band() -> float:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _band:1125")
	var ov: Variant = s.game_session.config_overrides if (s != null and s.game_session != null) else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _band:1126")
	if ov is Dictionary and (ov as Dictionary).has("economy.price_band"):
		return clampf(float((ov as Dictionary)["economy.price_band"]), 2.0, 8.0)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _band:1128")
	return 4.0


## The market's multiplier (bp) for a board mean `base` with `glut` bp off it, kept within economy.price_band
## (1/band .. band) and the surfaces' own floor and ceiling.
static func glutted_bp(base: int, glut: int, band: float) -> int:
	var zzt := Time.get_ticks_usec()
	var lo := maxi(ValleySurfaces.MIN_PRICE_MULT_BP, int(ceil(float(BP) / band)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd glutted_bp:1135")
	var hi := mini(ValleySurfaces.MAX_PRICE_MULT_BP, int(floor(float(BP) * band)))
	# Cloud W (AUDIT_2 #3): a negative glut is a dearth (the player bought the stalls bare): the price rises.
	zzt = LoadTrace.zz(zzt, "valley_land.gd glutted_bp:1137")
	return clampi(int(round(float(base) * float(BP - clampi(glut, -BP, BP)) / float(BP))), lo, hi)


## (whole measures, bunches over) in `bunches` when a measure takes `per`.
static func whole_measures(bunches: int, per: int) -> Vector2i:
	var zzt := Time.get_ticks_usec()
	return Vector2i(bunches / maxi(per, 1), bunches % maxi(per, 1))


## The market's purse a day on: at most `step` nearer to `mean`, from either side (data market.purse_*). It paid for every
## sale and was never filled again, so a town that had bought 2000 copper's worth could buy nothing more for good.
static func purse_after_day(coin: int, mean: int, step: int) -> int:
	var zzt := Time.get_ticks_usec()
	return coin + clampi(mean - coin, -maxi(step, 0), maxi(step, 0))


## The glut a day later: it eases by `decay` (a share kept), by at least `least` bp, and always falls while there is any.
static func glut_after_day(before: int, decay: float, least: int = 1) -> int:
	var zzt := Time.get_ticks_usec()
	if before < 0:   # a dearth eases the same way, towards the board's mean
		return -glut_after_day(-before, decay, least)
	zzt = LoadTrace.zz(zzt, "valley_land.gd glut_after_day:1155")
	return maxi(0, mini(before - maxi(least, 1), int(floor(float(before) * clampf(decay, 0.0, 1.0)))))


## The market's step for `g` (data/ai/land.json market): a thin market (luxury) moves more a unit than a staple.
static func step_of(m: Dictionary, key: String, g: String, fallback: int) -> int:
	var zzt := Time.get_ticks_usec()
	var by: Variant = m.get(key + "_by_good", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd step_of:1161")
	if by is Dictionary and (by as Dictionary).has(g):
		return int((by as Dictionary)[g])
	zzt = LoadTrace.zz(zzt, "valley_land.gd step_of:1163")
	return int(m.get(key, fallback))


## The share of `g`'s glut left a day later: `glut_keep_per_day` (by good) for a glut the player sold into the stalls,
## `decay_per_day` for a dearth he bought them into (`glut` < 0).
static func keep_of(m: Dictionary, g: String, glut: int) -> float:
	var zzt := Time.get_ticks_usec()
	var ease := float(m.get("decay_per_day", 0.5))
	zzt = LoadTrace.zz(zzt, "valley_land.gd keep_of:1170")
	if glut < 0:
		return ease
	zzt = LoadTrace.zz(zzt, "valley_land.gd keep_of:1172")
	var by: Variant = m.get("glut_keep_per_day_by_good", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd keep_of:1173")
	if by is Dictionary and (by as Dictionary).has(g):
		return float((by as Dictionary)[g])
	zzt = LoadTrace.zz(zzt, "valley_land.gd keep_of:1175")
	return float(m.get("glut_keep_per_day", ease))


## The glut of `g` after one more unit is sold, or bought: the one step both the price path and the ledger walk. A unit
## bought out of a glut clears it by the step that made it, a unit sold into a dearth eases it by the step that made that,
## and neither goes past the board's mean: so going to and fro leads back over the same prices.
static func glut_step(m: Dictionary, g: String, glut: int, buying: bool) -> int:
	var zzt := Time.get_ticks_usec()
	glut = maxi(glut, -step_of(m, "dearth_max_bp", g, 3000))      # what is over the bound (shown_dearth) is not there
	zzt = LoadTrace.zz(zzt, "valley_land.gd glut_step:1183")
	var sell_step := step_of(m, "glut_step_bp", g, 300)
	zzt = LoadTrace.zz(zzt, "valley_land.gd glut_step:1184")
	var buy_step := step_of(m, "dearth_step_bp", g, 300)
	zzt = LoadTrace.zz(zzt, "valley_land.gd glut_step:1185")
	if buying:
		return maxi(0, glut - sell_step) if glut > 0 else maxi(glut - buy_step, -step_of(m, "dearth_max_bp", g, 3000))
	zzt = LoadTrace.zz(zzt, "valley_land.gd glut_step:1187")
	return mini(0, glut + buy_step) if glut < 0 else mini(glut + sell_step, step_of(m, "glut_max_bp", g, 3000))


## As price_path for goods sold in town `sid` whose board stands at `board_bp`: with the glut the player left there
## (ValleyShare: a load sold by the carter).
func town_path(sid: int, good: StringName, qty: int, board_bp: int) -> PackedInt32Array:
	var zzt := Time.get_ticks_usec()
	return path_of(market_for(String(good), _in_season(board_bp, good)), String(good), _in_season(board_bp, good), glut_bp_of_town(sid, good) if good in GLUT_GOODS else 0, qty, false, _band())


## Sells `qty` of `good` for the player in a town he is not in, as far as `coin` goes there: {sold, sum}. The stalls of
## that town are the fuller for it (the same glut the waystone's price word and his own next visit read).
func sell_in_town(sid: int, good: StringName, qty: int, board_bp: int, coin: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd sell_in_town:1200")
	if s != null:
		_glut_follow_town(s)
	zzt = LoadTrace.zz(zzt, "valley_land.gd sell_in_town:1202")
	var r := ValleyShare.sale(String(good), town_path(sid, good, qty, board_bp), coin)
	zzt = LoadTrace.zz(zzt, "valley_land.gd sell_in_town:1203")
	if int(r["sold"]) > 0 and good in GLUT_GOODS:
		var here := sid == int(shared.get("glut_sid", 0))
		var away: Dictionary = shared.get("glut_away", {})
		var tg: Dictionary = shared["glut"] if here else away.get(str(sid), {})
		tg[String(good)] = _glut_after(market_for(String(good), _in_season(board_bp, good)), String(good), int(tg.get(String(good), 0)), int(r["sold"]), false)
		if int(tg[String(good)]) == 0:
			tg.erase(String(good))
		if here:
			_apply_market()
		else:
			away[str(sid)] = tg
			shared["glut_away"] = away
	zzt = LoadTrace.zz(zzt, "valley_land.gd sell_in_town:1215")
	return r


## The multiplier of `g` as it stands and after each of `qty` units sold (or bought) one after another.
static func path_of(m: Dictionary, g: String, base: int, glut: int, qty: int, buying: bool, band: float) -> PackedInt32Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedInt32Array()
	zzt = LoadTrace.zz(zzt, "valley_land.gd path_of:1221")
	var at := glut
	zzt = LoadTrace.zz(zzt, "valley_land.gd path_of:1222")
	out.append(glutted_bp(base, at, band))
	zzt = LoadTrace.zz(zzt, "valley_land.gd path_of:1223")
	for _i in qty:
		at = glut_step(m, g, at, buying)
		out.append(glutted_bp(base, at, band))
	zzt = LoadTrace.zz(zzt, "valley_land.gd path_of:1226")
	return out


## The market's multiplier for `good` with the glut taken off the board's own price, within the band.
func _apply_market() -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1232")
	if s == null or s.surfaces == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1234")
	_glut_follow_town(s)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1235")
	var mk: Dictionary = s.surfaces.market
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1236")
	var mult: Dictionary = mk.get("price_mult_bp", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1237")
	var base: Dictionary = shared.get("base_bp", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1238")
	var glut: Dictionary = shared.get("glut", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1239")
	var band := _band()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1240")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1254")
	shared["base_bp"] = base
	zzt = LoadTrace.zz(zzt, "valley_land.gd _apply_market:1255")
	mk["price_mult_bp"] = mult


## Cloud W (audit 1 item 5): a glut is the town's own. When the market the player stands in is another town's (the
## valley's board follows the settlement the player travelled to), the glut of the town left waits in `glut_away` and
## the new town's own comes back, so a price learnt for that town is the price met there.
func _glut_follow_town(s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var sid := int(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1263")
	if not shared.has("glut_sid"):
		shared["glut_sid"] = sid
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1266")
	var was := int(shared.get("glut_sid", sid))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1267")
	if was == sid:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1269")
	var away: Dictionary = shared.get("glut_away", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1270")
	if not (shared.get("glut", {}) as Dictionary).is_empty():
		away[str(was)] = shared["glut"]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1272")
	shared["glut"] = away.get(str(sid), {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1273")
	away.erase(str(sid))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1274")
	shared["glut_away"] = away
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1275")
	shared["glut_sid"] = sid
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1276")
	shared["base_bp"] = {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_follow_town:1277")
	_written_bp.clear()


## ValleySurfaces.unit_mult: the board once `k` units of one trade are done, at the market of the town he stands in and at the
## country's own stalls alike.
func unit_bp(op: StringName, good: StringName, market_id: StringName, mult_bp: int, k: int) -> int:
	var zzt := Time.get_ticks_usec()
	if shared.is_empty() or not (good in GLUT_GOODS):
		return mult_bp
	zzt = LoadTrace.zz(zzt, "valley_land.gd unit_bp:1285")
	var home := market_id == &""
	zzt = LoadTrace.zz(zzt, "valley_land.gd unit_bp:1286")
	if home and k == 0:
		return mult_bp                                   # the board has the glut in it already (_apply_market)
	zzt = LoadTrace.zz(zzt, "valley_land.gd unit_bp:1288")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd unit_bp:1289")
	var sid := town_of(market_id) if not home else int(s.active_settlement_id) if s != null else int(shared.get("glut_sid", 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd unit_bp:1290")
	var base := mult_bp
	zzt = LoadTrace.zz(zzt, "valley_land.gd unit_bp:1291")
	if home and sid == int(shared.get("glut_sid", sid)) and int(_written_bp.get(good, -1)) == mult_bp:
		base = _in_season(base_bp(good), good)      # as _apply_market wrote the board: the season, then his glut
	zzt = LoadTrace.zz(zzt, "valley_land.gd unit_bp:1293")
	return glutted_bp(base, _glut_after(market_for(String(good), base), String(good), glut_bp_of_town(sid, good), k, op == &"buy"), _band())


## The settlement a country market (SettlementServices) belongs to.
func town_of(market_id: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	var m: Dictionary = (_surfaces_bound as ValleySurfaces).market_of(market_id) if _surfaces_bound != null else {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_of:1299")
	var sid := int(m.get("settlement", 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_of:1300")
	return sid if sid != 0 else RealmRng.hash_string(String(market_id)) & 0x7FFFFFFF


## Every applied sale and purchase through the bus, at the market of the town the player stands in or at a country town's
## stall (args.market): the good gluts, or grows dear, there.
func _on_surface_command(rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var op := StringName(rec.get("op", &""))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_surface_command:1307")
	if op not in [&"sell", &"buy"]:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_surface_command:1309")
	var a: Dictionary = rec.get("args", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_surface_command:1310")
	_traded(int(rec.get("player_slot", 0)), op, String(a.get("good", a.get("item", ""))), int(a.get("qty", 1)), StringName(str(a.get("market", ""))))


func _on_sold_aside(slot: int, good: StringName, qty: int, market_id: StringName = &"") -> void:
	var zzt := Time.get_ticks_usec()
	_traded(slot, &"sell", String(good), qty, market_id)


func _traded(slot: int, op: StringName, g: String, qty: int, market_id: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	if shared.is_empty() or not (StringName(g) in GLUT_GOODS) or qty <= 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1320")
	if _session() != null:
		_glut_follow_town(_session())
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1322")
	var here := int(shared.get("glut_sid", 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1323")
	var sid := here if market_id == &"" else town_of(market_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1324")
	var base := _in_season(base_bp(StringName(g)), StringName(g))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1325")
	if market_id != &"":
		base = int((_surfaces_bound as ValleySurfaces).market_of(market_id).get("price_mult_bp", {}).get(StringName(g), BP))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1327")
	var glut: Dictionary = shared["glut"]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1328")
	if sid != here:
		var away: Dictionary = shared.get("glut_away", {})
		shared["glut_away"] = away
		if not away.has(str(sid)):
			away[str(sid)] = {}
		glut = away[str(sid)]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1334")
	var before := int(glut.get(g, 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1335")
	var after := _glut_after(market_for(g, base), g, before, qty, op == &"buy")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1336")
	glut[g] = after
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1337")
	if after == 0:
		glut.erase(g)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1339")
	if op == &"sell":
		var sold: Dictionary = _ensure_slot(slot)["sold"]
		sold[g] = int(sold.get(g, 0)) + qty
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1342")
	_apply_market()     # a sold fish leaves the ledger through the purse (ValleyPurse.reconcile: the oldest first)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1343")
	var at := int(cfg("market").get("notice_at_bp", 1200))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _traded:1344")
	if op == &"sell" and sid == here and before < at and after >= at and slot == _slot():
		_toast(line("glut") % ValleySurfaces.display_name(StringName(g)))


static func _glut_after(m: Dictionary, g: String, before: int, qty: int, buying: bool) -> int:
	var zzt := Time.get_ticks_usec()
	var at := before
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_after:1350")
	for _i in qty:
		var next := glut_step(m, g, at, buying)
		if next == at:
			break
		at = next
	zzt = LoadTrace.zz(zzt, "valley_land.gd _glut_after:1355")
	return at


func glut_bp(good: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	return int((shared.get("glut", {}) as Dictionary).get(String(good), 0))


## Is the town in want of `g`: does the Chronicle's own board ask market.short_at_bp of its base price or more? Asked of the
## day_stock_goods (grain) and want_goods (stone) alone: cloth or luxury may stand that high in any good year.
func in_want(g: String, board_bp := -1) -> bool:
	var zzt := Time.get_ticks_usec()
	var asks := board_bp if board_bp >= 0 else int((shared.get("base_bp", {}) as Dictionary).get(g, BP))
	zzt = LoadTrace.zz(zzt, "valley_land.gd in_want:1366")
	var m := cfg("market")
	zzt = LoadTrace.zz(zzt, "valley_land.gd in_want:1367")
	return (g in (m.get("day_stock_goods", []) as Array) or g in (m.get("want_goods", []) as Array)) and asks >= int(cfg("market").get("short_at_bp", 15000))


## The market's steps for `g` as things stand: a town in want pays its price for the first measures only (cloud W). The price
## path and the ledger read the same steps here, so nobody gains by selling a hungry town its grain and buying it back.
func market_for(g: String, board_bp := -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m := cfg("market")
	zzt = LoadTrace.zz(zzt, "valley_land.gd market_for:1374")
	var asks := board_bp if board_bp >= 0 else base_bp(StringName(g))
	zzt = LoadTrace.zz(zzt, "valley_land.gd market_for:1375")
	return shown_dearth(want_steps(m, g) if in_want(g, board_bp) else m, g, asks, _band())


## A town in want goes by short_glut_step_bp both ways: what he sells it stills the want, what he buys (or had bought before
## the want came) makes it dearer, by one step, so to and fro leads over the same prices.
static func want_steps(m: Dictionary, g: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := m.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_land.gd want_steps:1382")
	for k: Array in [["glut_step_bp_by_good", "short_glut_step_bp", 1500], ["dearth_step_bp_by_good", "short_glut_step_bp", 1500], ["glut_max_bp_by_good", "short_glut_max_bp", 8000]]:
		var by: Dictionary = (m.get(k[0], {}) as Dictionary).duplicate()
		by[g] = int(m.get(k[1], k[2]))
		out[k[0]] = by
	zzt = LoadTrace.zz(zzt, "valley_land.gd want_steps:1386")
	return out


static var planted_hidden_dearth := false     # tests: a dearth above the price's ceiling counts, as before


## No dearth beyond what the price can show. Above the ceiling (glutted_bp) it was hidden: he bought the stalls bare, burnt the
## granary, and the first twenty measures he sold back only worked off a dearth nobody saw, each at the full famine price.
static func shown_dearth(m: Dictionary, g: String, base: int, band: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var most := step_of(m, "dearth_max_bp", g, 3000)
	zzt = LoadTrace.zz(zzt, "valley_land.gd shown_dearth:1396")
	var hi := mini(ValleySurfaces.MAX_PRICE_MULT_BP, int(floor(float(BP) * band)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd shown_dearth:1397")
	var room := maxi(0, int(ceil(float(hi) * float(BP) / float(maxi(base, 1)))) - BP)
	zzt = LoadTrace.zz(zzt, "valley_land.gd shown_dearth:1398")
	if planted_hidden_dearth or room >= most:
		return m
	zzt = LoadTrace.zz(zzt, "valley_land.gd shown_dearth:1400")
	var out := m.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_land.gd shown_dearth:1401")
	var by: Dictionary = (m.get("dearth_max_bp_by_good", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_land.gd shown_dearth:1402")
	by[g] = room
	zzt = LoadTrace.zz(zzt, "valley_land.gd shown_dearth:1403")
	out["dearth_max_bp_by_good"] = by
	zzt = LoadTrace.zz(zzt, "valley_land.gd shown_dearth:1404")
	return out


## How many more of `g` the stalls sell today (market.day_stock_goods: until its dearth is full); -1: no such bound.
func day_stock_left(g: String) -> int:
	var zzt := Time.get_ticks_usec()
	var m := cfg("market")
	zzt = LoadTrace.zz(zzt, "valley_land.gd day_stock_left:1410")
	if in_want(g) or not (g in (m.get("day_stock_goods", []) as Array)):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_land.gd day_stock_left:1412")
	var dearth := maxi(0, -int((shared.get("glut", {}) as Dictionary).get(g, 0)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd day_stock_left:1413")
	return maxi(0, step_of(m, "dearth_max_bp", g, 3000) - dearth) / maxi(1, step_of(m, "dearth_step_bp", g, 300))


## Cloud W (AUDIT_2 #3): the glut (negative: dearth) the player left on `good` in town `sid`: the market he stands in
## for the town he is in, else what waits in glut_away for that town.
func glut_bp_of_town(sid: int, good: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	if sid == int(shared.get("glut_sid", sid)):
		return glut_bp(good)
	zzt = LoadTrace.zz(zzt, "valley_land.gd glut_bp_of_town:1421")
	var tg: Variant = (shared.get("glut_away", {}) as Dictionary).get(str(sid), {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd glut_bp_of_town:1422")
	return int((tg as Dictionary).get(String(good), 0)) if tg is Dictionary else 0


## What a unit sold in town `sid` now would go at (bp), on a board of `board_bp` there with the player's own glut or dearth.
func town_mult_bp(sid: int, good: StringName, board_bp: int) -> int:
	var zzt := Time.get_ticks_usec()
	var base := _in_season(board_bp, good)
	zzt = LoadTrace.zz(zzt, "valley_land.gd town_mult_bp:1428")
	return glutted_bp(base, _glut_after(market_for(String(good), base), String(good), glut_bp_of_town(sid, good), 1, false), _band())


## Cloud WE: the board's price in this season (ValleyWeSeasons.worth), the same for him who buys and him who sells.
func _in_season(board_bp: int, good: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(float(board_bp) * ValleyWeSeasons.worth(_session(), String(good)))


func base_bp(good: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	return int((shared.get("base_bp", {}) as Dictionary).get(String(good), BP))


# ------------------------------------------------------------------ the interact key

## The places in reach of `pos`, as InteractPick candidates (LivingValley.interact_candidates).
func interact_candidates(pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_land.gd interact_candidates:1445")
	for id: String in places.keys():
		var p: Dictionary = places[id]
		var at: Vector3 = p["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() > float(p["reach"]) + 0.5:
			continue
		out.append({"id": "land:" + id, "kind": "land", "ref": id, "label": String(p["label"]), "words": words_for(_slot(), id),
			"pos": Vector3(at.x, pos.y, at.z), "reach": float(p["reach"]), "fixed": true})
	zzt = LoadTrace.zz(zzt, "valley_land.gd interact_candidates:1452")
	return out


## The HUD's words for a candidate of ours: what the key does there (play review item 30), not the place's name.
static func prompt_for(t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "[@interact] %s" % String(t.get("words", t.get("label", ScreenWords.w("valley.land.look"))))


## What the interact key does at `place_id` for `slot` now (data places[].prompt): the player's own work once the
## place is his to work (a rod, a pick, a bow, the strip's lease, animals in the pen); else the keeper's trade while the
## keeper is there; else a look over the place, saying when the keeper is back.
func words_for(slot: int, place_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = places.get(place_id, {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd words_for:1465")
	var row: Dictionary = p.get("row", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd words_for:1466")
	var pw: Dictionary = row.get("prompt", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd words_for:1467")
	if pw.is_empty():
		return String(p.get("label", ScreenWords.w("valley.land.look")))
	zzt = LoadTrace.zz(zzt, "valley_land.gd words_for:1469")
	var own := false
	zzt = LoadTrace.zz(zzt, "valley_land.gd words_for:1470")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd words_for:1488")
	if own and pw.has("own"):
		return String(pw["own"])
	zzt = LoadTrace.zz(zzt, "valley_land.gd words_for:1490")
	if keeper_here(place_id) and pw.has("trade"):
		return String(pw["trade"])
	zzt = LoadTrace.zz(zzt, "valley_land.gd words_for:1492")
	if _keeper_row(place_id).is_empty():
		return String(pw.get("shut", p.get("label", ScreenWords.w("valley.land.look"))))
	zzt = LoadTrace.zz(zzt, "valley_land.gd words_for:1494")
	return "%s (%s)" % [String(pw.get("shut", p.get("label", ScreenWords.w("valley.land.look")))), keeper_back_hint(place_id).to_lower()]


# ------------------------------------------------------------------ the keepers' hours (play review item 12)

## The keeper's row of `place_id` (data places[].keeper).
func _keeper_row(place_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ((places.get(place_id, {}) as Dictionary).get("row", {}) as Dictionary).get("keeper", {}) as Dictionary


## Is the place's keeper there now (the sky's hour within the keeper's `hours`)? A place with no keeper always is.
func keeper_here(place_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var k := _keeper_row(place_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd keeper_here:1507")
	if k.is_empty():
		return true
	zzt = LoadTrace.zz(zzt, "valley_land.gd keeper_here:1509")
	var hrs: Array = k.get("hours", [0, 24])
	zzt = LoadTrace.zz(zzt, "valley_land.gd keeper_here:1510")
	var h := _hour()
	zzt = LoadTrace.zz(zzt, "valley_land.gd keeper_here:1511")
	return h >= float(hrs[0]) and h < float(hrs[1])


const _HOUR_WORDS := ["midnight", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven",
	"noon", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"]


func _back_at(place_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var hrs: Array = _keeper_row(place_id).get("hours", [6, 20])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _back_at:1520")
	return String(_HOUR_WORDS[posmod(int(hrs[0]), 24)])


## "The buyer has gone home; come back after six."
func keeper_gone_line(place_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return line("keeper_gone") % [String(_keeper_row(place_id).get("who", ScreenWords.w("valley.land.the_keeper"))), _back_at(place_id)]


## "The buyer is back at six" (a shut button's hint).
func keeper_back_hint(place_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return line("keeper_gone_hint") % [String(_keeper_row(place_id).get("who", ScreenWords.w("valley.land.the_keeper"))), _back_at(place_id)]


## A choice that is a trade with the keeper (buying, renting, seed, fodder, selling): only while the keeper is there.
## The player's own work at the place (till, water, cast, dig, hunt, feed from his grain, collect, eat) goes on.
static func is_trade(choice_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return choice_id.begins_with("buy:") or choice_id.begins_with("sow:") or choice_id.begins_with("sell:") \
		or choice_id.begins_with("order:") or choice_id.begins_with("hire:") or choice_id.begins_with("share:") or choice_id in ["rent", "fodder", "ask"]


var _card_keeper_was := true

## An open card whose keeper goes home while it is open closes (the buyer's: nothing is left on it) or loses its
## trades (the others: the player's own work stays), with the keeper's going said.
func _watch_keeper() -> void:
	var zzt := Time.get_ticks_usec()
	if not card_open():
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _watch_keeper:1547")
	var here := keeper_here(_card_place)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _watch_keeper:1548")
	if here == _card_keeper_was:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _watch_keeper:1550")
	_card_keeper_was = here
	zzt = LoadTrace.zz(zzt, "valley_land.gd _watch_keeper:1551")
	if here:
		_present({})
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _watch_keeper:1554")
	var gone := keeper_gone_line(_card_place)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _watch_keeper:1555")
	if String((places.get(_card_place, {}) as Dictionary).get("kind", "")) == "buyer":
		_card.dismiss()
		_toast(gone)
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _watch_keeper:1559")
	_present({"title": String((places.get(_card_place, {}) as Dictionary).get("label", "")), "text": gone})


## The interact key on a candidate of ours: the place's card.
func interact(t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("ref", ""))
	zzt = LoadTrace.zz(zzt, "valley_land.gd interact:1565")
	if not places.has(id):
		return false
	zzt = LoadTrace.zz(zzt, "valley_land.gd interact:1567")
	if angling.out_for(_slot()):
		angling.press()
		return true
	zzt = LoadTrace.zz(zzt, "valley_land.gd interact:1570")
	if id.begins_with(ValleyHunt.PREFIX):
		last_result = hunt.dress(_slot(), id)
		last_line = String(last_result["line"])
		_toast(last_line)
		worked.emit(_slot(), "dress", last_result)
		return true
	zzt = LoadTrace.zz(zzt, "valley_land.gd interact:1576")
	open_card(_slot(), id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd interact:1577")
	return true


# ------------------------------------------------------------------ the card

func open_card(slot: int, place_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	_catch_up()
	zzt = LoadTrace.zz(zzt, "valley_land.gd open_card:1584")
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_land.gd open_card:1585")
	_card_place = place_id
	zzt = LoadTrace.zz(zzt, "valley_land.gd open_card:1586")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "LandCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_land.gd open_card:1592")
	_card.bind(host.get("hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd open_card:1593")
	_card_keeper_was = keeper_here(place_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd open_card:1594")
	_present({})
	zzt = LoadTrace.zz(zzt, "valley_land.gd open_card:1595")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func card() -> InteractionCardPresenter:
	var zzt := Time.get_ticks_usec()
	return _card


## The index of choice `id` on the card now (-1 when it is not offered or not enabled).
func choice_index(id: String) -> int:
	var zzt := Time.get_ticks_usec()
	for i in card_choices.size():
		var c: Dictionary = card_choices[i]
		if String(c["id"]) == id:
			return i if bool(c.get("enabled", true)) else -1
	zzt = LoadTrace.zz(zzt, "valley_land.gd choice_index:1613")
	return -1


func _present(notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = places.get(_card_place, {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _present:1618")
	var spec := card_spec(_card_slot, _card_place)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _present:1619")
	spec["notice"] = notice
	zzt = LoadTrace.zz(zzt, "valley_land.gd _present:1620")
	card_choices = spec["choices"]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _present:1621")
	if p.is_empty() and not _card_place.begins_with(ValleyHands.HAND) and _card_place != ValleyUpland.PLACE:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _present:1623")
	_card.present(spec)


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_card_choice:1630")
	if choice_id.begins_with(ValleyHands.HAND) or choice_id == ValleyUpland.PLACE:      # from the bench to one of the hands, from the loader to the pines
		_card_place = choice_id
		_present({})
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_card_choice:1634")
	var out := choose(_card_slot, _card_place, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_card_choice:1635")
	last_result = out
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_card_choice:1636")
	last_line = String(out.get("line", ""))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_card_choice:1637")
	if bool(out.get("angling", false)):
		_card.dismiss()                    # the float is to be watched, not a card
		_toast(last_line)
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_card_choice:1641")
	if bool(out.get("gone", false)) or bool(out.get("close", false)):
		_card.dismiss()
		_toast(last_line)
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_card_choice:1645")
	if _card_keeper_was and not keeper_here(_card_place):   # the work ran past the keeper's hours
		_card_keeper_was = false
		last_line += " " + keeper_gone_line(_card_place)
		if String((places.get(_card_place, {}) as Dictionary).get("kind", "")) == "buyer":
			_card.dismiss()
			_toast(last_line)
			return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _on_card_choice:1652")
	_present({"title": String((places.get(_card_place, {}) as Dictionary).get("label", "")), "text": last_line})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _purse(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _purse:1662")
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _purse:1664")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _purse:1666")
	return s.surfaces.coin_of(slot)


func _goods(slot: int, good: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _goods:1671")
	return s.surfaces.goods_of(slot, good) if (s != null and s.surfaces != null) else 0


func _pay(slot: int, cp: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _pay:1676")
	if cp <= 0:
		return true
	zzt = LoadTrace.zz(zzt, "valley_land.gd _pay:1678")
	if s == null or s.surfaces == null or _purse(slot) < cp:
		return false
	zzt = LoadTrace.zz(zzt, "valley_land.gd _pay:1680")
	s.surfaces.credit_coin(slot, -cp)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _pay:1681")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _pay:1682")
	return true


## Puts `qty` of `good` in the slot's pack, or takes it out (`qty` < 0: a meal, an order handed over).
func _give(slot: int, good: StringName, qty: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _give:1688")
	if qty == 0 or s == null or s.surfaces == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _give:1690")
	s.surfaces.credit_goods(slot, good, qty)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _give:1691")
	_reconcile(slot)


## lane DG: goods out of the pack (a block set into the ground).
func _take_good(slot: int, good: StringName, qty: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _take_good:1697")
	if qty > 0 and s != null and s.surfaces != null:
		s.surfaces.credit_goods(slot, good, -qty)
		_reconcile(slot)


func _reconcile(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _reconcile:1704")
	if s == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _reconcile:1706")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _reconcile:1708")
	var deeds: Variant = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _reconcile:1709")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


## The hero's stamina for work: true (and spent) when there is `cost` in hand.
func _work(slot: int, cost: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _work:1716")
	if a == null or a.vitals == null:
		return true
	zzt = LoadTrace.zz(zzt, "valley_land.gd _work:1718")
	if a.vitals.stamina < cost or a.vitals.winded > 0.0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_land.gd _work:1720")
	return a.vitals.spend(cost)


func _sim(slot: int, op: StringName, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sim:1725")
	if s == null:
		return {"ok": false, "error": "no session"}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sim:1727")
	_sync_livelihoods_day()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sim:1728")
	var r := s.submit_sim_command(slot, op, args)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sim:1729")
	return r.get("result", {}) as Dictionary if bool(r.get("ok", false)) else {"ok": false, "error": String(r.get("error", "refused"))}


func _plot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _plot:1734")
	if s == null or s.livelihoods == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _plot:1736")
	return (s.livelihoods.farming_fishing.ensure_slot(slot).get("plots", {}) as Dictionary).get(PLOT_ID, {}) as Dictionary


## The crops this season allows (their preferred seasons hold it; nothing frost-tender in winter).
func crops_in_season() -> Array:
	var zzt := Time.get_ticks_usec()
	var se := season()
	zzt = LoadTrace.zz(zzt, "valley_land.gd crops_in_season:1742")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_land.gd crops_in_season:1743")
	var ids := FarmingFishingSim.CROPS.keys()
	zzt = LoadTrace.zz(zzt, "valley_land.gd crops_in_season:1744")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_land.gd crops_in_season:1745")
	for cid: String in ids:
		var c: Dictionary = FarmingFishingSim.CROPS[cid]
		if se in (c["preferred_seasons"] as Array) and not (se == "winter" and bool(c["frost_sensitive"])):
			out.append(cid)
	zzt = LoadTrace.zz(zzt, "valley_land.gd crops_in_season:1749")
	return out


## The game minutes choice `choice_id` spends (play review item 13): the one number the button says and the work
## passes (data: field till/plant/water/harvest, fishing cast, quarry dig, hunt, pen feed/collect, eat).
static func minutes_of(choice_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	var fc := cfg("field")
	zzt = LoadTrace.zz(zzt, "valley_land.gd minutes_of:1756")
	var pc := cfg("pen")
	zzt = LoadTrace.zz(zzt, "valley_land.gd minutes_of:1757")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd minutes_of:1776")
	if choice_id.begins_with("sow:"):
		return int(fc.get("plant_min", 30))
	zzt = LoadTrace.zz(zzt, "valley_land.gd minutes_of:1778")
	if choice_id.begins_with("eat:"):
		return int((cfg("eat").get(choice_id.substr(4), {}) as Dictionary).get("minutes", 20))
	zzt = LoadTrace.zz(zzt, "valley_land.gd minutes_of:1780")
	return 0


## "20 minutes", "1 hour", "2 hours", "1 hour 30 minutes".
static func span_words(minutes: int) -> String:
	var zzt := Time.get_ticks_usec()
	var h := minutes / 60
	zzt = LoadTrace.zz(zzt, "valley_land.gd span_words:1786")
	var m := minutes % 60
	zzt = LoadTrace.zz(zzt, "valley_land.gd span_words:1787")
	var hw := ScreenWords.w("valley.land.hour", {"h": int(h), "h2": "" if h == 1 else "s"})
	zzt = LoadTrace.zz(zzt, "valley_land.gd span_words:1788")
	var mw := ScreenWords.w("valley.land.minute", {"m": int(m), "m2": "" if m == 1 else "s"})
	zzt = LoadTrace.zz(zzt, "valley_land.gd span_words:1789")
	if h == 0:
		return mw
	zzt = LoadTrace.zz(zzt, "valley_land.gd span_words:1791")
	return hw if m == 0 else hw + " " + mw


## A button's words with the time its work takes: "Turn the soil (1 hour)", "Sow Wheat (4 for the seed, 30 minutes)".
static func with_time(text: String, minutes: int) -> String:
	var zzt := Time.get_ticks_usec()
	if minutes <= 0:
		return text
	zzt = LoadTrace.zz(zzt, "valley_land.gd with_time:1798")
	if text.ends_with(")"):
		return text.substr(0, text.length() - 1) + ", " + span_words(minutes) + ")"
	zzt = LoadTrace.zz(zzt, "valley_land.gd with_time:1800")
	return "%s (%s)" % [text, span_words(minutes)]


static func _stock_word(n: int, mx: int) -> String:
	var zzt := Time.get_ticks_usec()
	if n <= 0:
		return ScreenWords.w("valley.land.none_left")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stock_word:1806")
	if n * 3 < mx:
		return ScreenWords.w("valley.land.thin")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stock_word:1808")
	if n * 3 < mx * 2:
		return ScreenWords.w("valley.land.fair")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _stock_word:1810")
	return ScreenWords.w("valley.land.plenty")


## The card for `place_id` as `slot` would see it now: {title, subtitle, body, facts, choices}.
func card_spec(slot: int, place_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = places.get(place_id, {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1816")
	var kind := String(p.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1817")
	var rec := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1818")
	var purse := _purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1819")
	var facts: Array = [{"k": ScreenWords.w("valley.land.season"), "v": season_words(kind)}, {"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": "%d" % purse}]
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1820")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1821")
	var body := String((p.get("row", {}) as Dictionary).get("doc", ""))
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1822")
	if kind == "hiring" or place_id.begins_with(ValleyHands.HAND):
		var hc3 := hands.card(slot, place_id.trim_prefix(ValleyHands.HAND) if kind != "hiring" else "")
		body = String(hc3["body"])
		facts = [facts[1]] + (hc3["facts"] as Array)
		choices = hc3["choices"]
		if kind == "hiring" and not keeper_here(place_id):
			body = keeper_gone_line(place_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1829")
	if place_id == ValleyUpland.PLACE:
		var uc := upland.card(slot)
		body = String(uc["body"])
		facts = uc["facts"]
		choices = uc["choices"]
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1834")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1988")
	var here := keeper_here(place_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1989")
	for c: Dictionary in choices:
		var cid := String(c["id"])
		c["text"] = with_time(String(c["text"]), minutes_of(cid))
		if not here and is_trade(cid):
			c["enabled"] = false
			c["hint"] = keeper_back_hint(place_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1995")
	choices.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1996")
	var title := String(p.get("label", ""))
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:1997")
	if place_id.begins_with(ValleyHands.HAND):
		title = hands.full_name(place_id.trim_prefix(ValleyHands.HAND))
	elif place_id == ValleyUpland.PLACE:
		title = ValleyUpland.word("label")
	zzt = LoadTrace.zz(zzt, "valley_land.gd card_spec:2001")
	return {"title": title, "subtitle": String(_session().settlement_name()), "body": body, "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": "forge_iron"}


## How well the fish bite at this hour (data fishing.bite_by_hour).
func bite_mult() -> float:
	var zzt := Time.get_ticks_usec()
	var h := _hour()
	zzt = LoadTrace.zz(zzt, "valley_land.gd bite_mult:2008")
	for r_v: Variant in (cfg("fishing").get("bite_by_hour", []) as Array):
		var r: Array = r_v
		if h >= float(r[0]) and h < float(r[1]):
			return float(r[2])
	zzt = LoadTrace.zz(zzt, "valley_land.gd bite_mult:2012")
	return 1.0


func _draw(slot: int, salt: int, p: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw:2017")
	var seed_v := int(s.get(&"world_seed")) if (s != null and s.get(&"world_seed") != null) else 1
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw:2018")
	return RealmRng.draw_chance(seed_v, 0x1A4D0 + slot, STREAM, now_minutes(), salt, p)


## 0..1, drawn like the rest (what part of one more New Journey's rule on gathering brings).
func _part(slot: int, salt: int) -> float:
	var zzt := Time.get_ticks_usec()
	return float(_draw_int(slot, salt, 0, 999)) / 1000.0


func _draw_int(slot: int, salt: int, lo: int, hi: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_int:2028")
	var seed_v := int(s.get(&"world_seed")) if (s != null and s.get(&"world_seed") != null) else 1
	zzt = LoadTrace.zz(zzt, "valley_land.gd _draw_int:2029")
	return RealmRng.draw_int_range(seed_v, 0x1A4D0 + slot, STREAM, now_minutes(), salt, lo, hi)


## Does `choice_id` at `place_id` for `slot` (what the card's button does). {ok, line, ...}.
func choose(slot: int, place_id: String, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := _choose(slot, place_id, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd choose:2035")
	worked.emit(slot, choice_id, out)  # lane N weave: residents' remarks, work as exertion
	zzt = LoadTrace.zz(zzt, "valley_land.gd choose:2036")
	return out


func _choose(slot: int, place_id: String, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_catch_up()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2041")
	if is_trade(choice_id) and not keeper_here(place_id):
		return {"ok": false, "line": keeper_gone_line(place_id)}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2043")
	var rec := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2044")
	if choice_id.begins_with("buy:"):
		return _buy(slot, choice_id.substr(4))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2046")
	if choice_id == "ask:ore":                   # lane DG
		return {"ok": true, "line": ValleyEarth.of(host).tell_ore(slot)}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2048")
	if choice_id.begins_with("order:"):
		return _order(slot, choice_id.substr(6))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2050")
	if choice_id == "shed" or choice_id.begins_with("hire:") or place_id.begins_with(ValleyHands.HAND):
		return hands.choose(slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2052")
	if place_id == ValleyUpland.PLACE:
		return upland.choose(slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2054")
	if choice_id.begins_with("share:"):
		return ValleyShare.of(host).choose(slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2056")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2155")
	if choice_id.begins_with("sow:"):
		return _sow(slot, choice_id.substr(4))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2157")
	if choice_id.begins_with("eat:"):
		return _eat_own(slot, StringName(choice_id.substr(4)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2159")
	if choice_id.begins_with("sell:"):
		return _sell(slot, StringName(choice_id.substr(5)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _choose:2161")
	return {"ok": false, "line": ""}


## The market good a crop (or a cut of it) counts as.
static func good_of(cut: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String((cfg("field").get("goods", {}) as Dictionary).get(String(cut.get("goods_tag", "grain")), "grain"))


static func per_measure(good: String) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, int((cfg("field").get("per_measure", {}) as Dictionary).get(good, 1)))


## A crop cut (FarmingFishingSim.harvest_plot's answer) by the owner of `rec` or his hired hand: the whole measures it fills;
## what does not fill one hangs in the barn (rec.bunches) until the next harvest.
static func measures_cut(rec: Dictionary, cut: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var good := good_of(cut)
	zzt = LoadTrace.zz(zzt, "valley_land.gd measures_cut:2177")
	var kept: Dictionary = rec.get("bunches", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd measures_cut:2178")
	var hung := whole_measures(int(kept.get(good, 0)) + int(cut.get("yield", 1)), per_measure(good))
	zzt = LoadTrace.zz(zzt, "valley_land.gd measures_cut:2179")
	if hung.y > 0:
		kept[good] = hung.y
		rec["bunches"] = kept
	else:
		kept.erase(good)
	zzt = LoadTrace.zz(zzt, "valley_land.gd measures_cut:2184")
	return hung.x


## Takes from the pen what fills whole measures (data pen.per_measure; the milk first: it will not keep) and leaves the
## rest. [measures, eggs, milk].
static func gather_pen(rec: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var per := maxi(1, int(cfg("pen").get("per_measure", 1)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd gather_pen:2191")
	var measures := (int(rec["eggs"]) + int(rec["milk"])) / per
	zzt = LoadTrace.zz(zzt, "valley_land.gd gather_pen:2192")
	var milk := mini(int(rec["milk"]), measures * per)
	zzt = LoadTrace.zz(zzt, "valley_land.gd gather_pen:2193")
	var eggs := measures * per - milk
	zzt = LoadTrace.zz(zzt, "valley_land.gd gather_pen:2194")
	rec["milk"] = int(rec["milk"]) - milk
	zzt = LoadTrace.zz(zzt, "valley_land.gd gather_pen:2195")
	rec["eggs"] = int(rec["eggs"]) - eggs
	zzt = LoadTrace.zz(zzt, "valley_land.gd gather_pen:2196")
	return [measures, eggs, milk]


func _buy(slot: int, what: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _buy:2201")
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
	zzt = LoadTrace.zz(zzt, "valley_land.gd _buy:2213")
	var tr := tool_row(what)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _buy:2214")
	if tr.is_empty():
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _buy:2216")
	if has_tool(slot, what):
		return {"ok": false, "line": ScreenWords.w("valley.land.you_have_one_already")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _buy:2218")
	var price := int(tr.get("price_cp", 10))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _buy:2219")
	if not _pay(slot, price):
		return {"ok": false, "line": line("short") % [_purse(slot), price]}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _buy:2221")
	if not _mint_tool(slot, what):
		_give_back(slot, price)
		return {"ok": false, "line": ScreenWords.w("valley.land.there_is_nowhere_to_carry_it")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _buy:2224")
	return {"ok": true, "line": ScreenWords.w("valley.land.sells_you", {"seller": String(tr.get("seller", ScreenWords.w("valley.land.the_seller"))), "name": String(tr.get("name", what))})}


func _sow(slot: int, crop_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (crop_id in crops_in_season()):
		return {"ok": false, "line": ScreenWords.w("valley.land.that_will_not_grow_in", {"season": season()})}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sow:2230")
	var cost := int((cfg("field").get("seed_cp", {}) as Dictionary).get(crop_id, 4))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sow:2231")
	if not _pay(slot, cost):
		return {"ok": false, "line": line("short") % [_purse(slot), cost]}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sow:2233")
	var r := _sim(slot, &"farm_plant", {"plot_id": PLOT_ID, "crop_id": crop_id, "season": season()})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sow:2234")
	if not bool(r.get("ok", false)):
		_give_back(slot, cost)
		return {"ok": false, "line": ScreenWords.w("valley.land.the_seed_will_not_go_in", {"error": String(r.get("error", ""))})}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sow:2237")
	pass_time(minutes_of("sow:" + crop_id))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sow:2238")
	return {"ok": true, "line": ScreenWords.w("valley.land.you_sow_the_strip_with_keep_it", {"name": String((FarmingFishingSim.CROPS[crop_id] as Dictionary)["name"])})}


## Lane N weave: a meal from the slot's own goods (grain at the field; eggs, milk or meat at the pen) through the
## same eat op as the fish on the bank (player.needs = full takes it off hunger).
func _eat_own(slot: int, good: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ec: Dictionary = cfg("eat").get(String(good), {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _eat_own:2245")
	if ec.is_empty() or _goods(slot, good) <= 0:
		return {"ok": false, "line": line("nothing_to_eat")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _eat_own:2247")
	_give(slot, good, -1)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _eat_own:2248")
	var r := _sim(slot, &"eat", {"item": String(good), "nutrition": float(ec.get("nutrition", 30.0))})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _eat_own:2249")
	pass_time(minutes_of("eat:" + String(good)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _eat_own:2250")
	return {"ok": true, "ate": String(good), "hunger": float(r.get("hunger", -1.0)), "line": line("ate_" + String(good))}


func _eat_row(slot: int, good: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": "eat:" + String(good), "text": line("eat_" + String(good)), "enabled": _goods(slot, good) > 0, "hint": line("eat_hint")}


func _give_back(slot: int, cp: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _give_back:2259")
	if s != null and s.surfaces != null:
		s.surfaces.credit_coin(slot, cp)
		_reconcile(slot)


## The stock a fishing place draws on (data places[].stock; the race's own is "fishing").
func stock_key(place_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((places.get(place_id, {}) as Dictionary).get("row", {}) as Dictionary).get("stock", "fishing"))


## Why no line goes out at `place_id` now ("" when one may).
func cast_bar(slot: int, place_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not has_tool(slot, "rod"):
		return line("fish_need_rod")
	zzt = LoadTrace.zz(zzt, "valley_land.gd cast_bar:2273")
	var row: Dictionary = (places.get(place_id, {}) as Dictionary).get("row", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd cast_bar:2274")
	return line("fish_frozen") if bool(row.get("freezes", false)) and season() == "winter" else ""


## The chance that a fish rises to one cast: the hour, and how much is left in the water.
func rise_chance(place_id: String) -> float:
	var zzt := Time.get_ticks_usec()
	return bite_mult() * (0.5 if stock(stock_key(place_id)) < int(cfg("fishing").get("thin_below", 3)) else 1.0)


## A line laid and waited for: the hour and the stock first (a fish that would not rise now never reaches the hook),
## then the sim's own chance.
func _cast(slot: int, place_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bar := cast_bar(slot, place_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _cast:2286")
	if bar != "":
		return {"ok": false, "line": bar}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _cast:2288")
	if not _work(slot, float(cfg("fishing").get("cast_stamina", 6))):
		return {"ok": false, "line": line("tired")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _cast:2290")
	var left := stock(stock_key(place_id))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _cast:2291")
	pass_time(minutes_of("cast"))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _cast:2292")
	if left <= 0:
		return {"ok": true, "caught": 0, "line": line("fish_out")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _cast:2294")
	if not _draw(slot, 1, rise_chance(place_id)):
		return {"ok": true, "caught": 0, "line": line("fish_thin") if left < int(cfg("fishing").get("thin_below", 3)) else line("fish_none")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _cast:2296")
	return land_fish(slot, place_id, false)


## A fish at the hook at `place_id`: `struck` in time it is landed for certain, else by the sim's chance. It comes out
## of the water's stock into the creel; the biggest one is remembered.
func land_fish(slot: int, place_id: String, struck: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fs := cfg("fishing")
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2303")
	var key := stock_key(place_id)
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2304")
	var left := stock(key)
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2305")
	if left <= 0:
		return {"ok": true, "caught": 0, "line": line("fish_out")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2307")
	var row: Dictionary = (places.get(place_id, {}) as Dictionary).get("row", {})
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2308")
	var args := {"biome_id": _land_of(fs), "water_body": String(row.get("water_body", fs.get("water_body", "river"))),
		"gear_id": String(tool_row("rod").get("gear", "rod_worm")), "season": season(), "weather": {"ice_hole": true, "struck": struck}}
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2310")
	var r := _sim(slot, &"fish_cast", args)
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2311")
	if not bool(r.get("ok", false)) or not bool(r.get("caught", false)):
		return {"ok": true, "caught": 0, "line": line("fish_none")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2313")
	var items: Array = r.get("items", [])
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2314")
	var n := mini(items.size(), left)
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2315")
	(shared["stock"] as Dictionary)[key] = left - n
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2316")
	var rec := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2317")
	rec["caught"] = int(rec["caught"]) + n
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2318")
	_drop_from_sim_creel(slot, items)     # the sim's copy goes: the ledger holds the catch
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2319")
	_land_catch(slot, n)
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2320")
	var names: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2321")
	var best := 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2322")
	for it: Variant in items.slice(0, n):
		var kg := float((it as Dictionary).get("weight_kg", 0.0))
		names.append("%s (%.1f kg)" % [String((it as Dictionary).get("name", "")), kg])
		best = maxi(best, int(round(kg * 1000.0)))
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2326")
	var said := line("angle_landed") % ", ".join(names) if struck else ScreenWords.w("valley.land.the_float_dips_you_land", {"join": ", ".join(names)})
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2327")
	if best > int(rec.get("best_g", 0)):
		if int(rec.get("best_g", 0)) > 0:
			said += " " + line("angle_best")
		rec["best_g"] = best
	zzt = LoadTrace.zz(zzt, "valley_land.gd land_fish:2331")
	return {"ok": true, "caught": n, "line": said}


func _drop_from_sim_creel(slot: int, items: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _drop_from_sim_creel:2336")
	if s == null or s.livelihoods == null or not _ledger_on(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _drop_from_sim_creel:2338")
	var ids := {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _drop_from_sim_creel:2339")
	for it: Variant in items:
		ids[int((it as Dictionary).get("catch_id", -1))] = true
	zzt = LoadTrace.zz(zzt, "valley_land.gd _drop_from_sim_creel:2341")
	var creel: Array = s.livelihoods.farming_fishing.ensure_slot(slot).get("fish_creel", [])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _drop_from_sim_creel:2342")
	for i in range(creel.size() - 1, -1, -1):
		if creel[i] is Dictionary and ids.has(int((creel[i] as Dictionary).get("catch_id", -2))):
			creel.remove_at(i)


func _dig(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var qc := cfg("quarry")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2349")
	if not has_tool(slot, "pick"):
		return {"ok": false, "line": line("quarry_need_pick")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2351")
	if not _work(slot, float(qc.get("dig_stamina", 30))):
		return {"ok": false, "line": line("tired")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2353")
	var st: Dictionary = shared["stock"]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2354")
	var left := int(st.get("quarry", 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2355")
	pass_time(minutes_of("dig"))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2356")
	if left <= 0:
		return {"ok": true, "qty": 0, "line": line("quarry_out")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2358")
	var rng: Array = qc.get("stone", [1, 2])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2359")
	var stone := mini(JourneyWilds.gathered(_session(), _draw_int(slot, 2, int(rng[0]), int(rng[1])), _part(slot, 6)), left)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2360")
	var iron := 1 if (left - stone > 0 and _draw(slot, 3, float(qc.get("iron_chance", 0.25)))) else 0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2361")
	st["quarry"] = left - stone - iron
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2362")
	_give(slot, &"stone", stone)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2363")
	_give(slot, &"iron", iron)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2364")
	_ensure_slot(slot)["dug"] = int(_ensure_slot(slot)["dug"]) + stone + iron
	zzt = LoadTrace.zz(zzt, "valley_land.gd _dig:2365")
	return {"ok": true, "qty": stone + iron, "line": ScreenWords.w("valley.land.the_face_gives_of_stone", {"count": VoiceWords.count(stone, "block"), "iron": ScreenWords.w("valley.land.and_a_lump_of_ore") if iron > 0 else ""})}


func _hunt(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hc := cfg("hunt")
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2370")
	if not has_tool(slot, "bow"):
		return {"ok": false, "line": line("hunt_need_bow")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2372")
	if not _work(slot, float(hc.get("hunt_stamina", 35))):
		return {"ok": false, "line": line("tired")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2374")
	var st: Dictionary = shared["stock"]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2375")
	var left := int(st.get("hunt", 0))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2376")
	var h := _hour()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2377")
	var p := float(hc.get("hit_chance", 0.55)) * (float(hc.get("night_mult", 0.5)) if (h < 5.0 or h >= 21.0) else 1.0)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2378")
	pass_time(minutes_of("hunt"))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2379")
	if left <= 0:
		return {"ok": true, "qty": 0, "line": line("hunt_out")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2381")
	if not _draw(slot, 4, p):
		return {"ok": true, "qty": 0, "line": line("hunt_none")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2383")
	var mr: Array = hc.get("meat", [2, 4])
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2384")
	var meat := JourneyWilds.gathered(_session(), _draw_int(slot, 5, int(mr[0]), int(mr[1])), _part(slot, 7))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2385")
	st["hunt"] = left - 1
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2386")
	_give(slot, &"meat_fish", meat)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2387")
	_ensure_slot(slot)["hunted"] = int(_ensure_slot(slot)["hunted"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2388")
	var by_law := RealmLawLife.took_game(host, slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _hunt:2389")
	return {"ok": true, "qty": meat, "line": ScreenWords.w("valley.land.your_arrow_takes_a_young_deer", {"meat": int(meat)}) + (" " + by_law if by_law != "" else "")}


func _sell(slot: int, good: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2394")
	var have := _goods(slot, good)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2395")
	if s == null or s.surfaces == null or have <= 0 or not (good in LAND_GOODS):
		return {"ok": false, "line": ScreenWords.w("valley.land.you_have_none_to_sell")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2397")
	var c0 := _purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2398")
	var glut0 := glut_bp(good)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2399")
	var carried := have
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2400")
	if s.surfaces.exchange == null:          # a theme that barters pays in goods: no purse to run dry
		have = s.surfaces.units_for(slot, &"sell", good, have, int(s.surfaces.market.get("merchant_coin", 0)))     # as many as the purse stretches to
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2402")
	if have <= 0:
		return {"ok": false, "line": line("buyer_broke")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2404")
	s.surfaces.submit(slot, &"sell", {source = &"market", good = good, qty = have})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2405")
	s.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2406")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2407")
	var got := s.surfaces.coin_of(slot) - c0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2408")
	if got <= 0:
		return {"ok": false, "line": line("buyer_broke")}
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2410")
	var unit := roundi(float(got) / float(have))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2411")
	var said := ScreenWords.w("valley.land.the_buyer_weighs_it_and_counts", {"got": int(got), "have": int(have), "display_name": ValleySurfaces.display_name(good),
		"lot_words": ScreenWords.w("valley.land.unit_each" if unit * have == got else "valley.land.about_unit_each", {"unit": unit})})
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2413")
	if have < carried:
		said += " " + line("buyer_part") % [have, carried]
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2415")
	if glut_bp(good) >= int(cfg("market").get("notice_at_bp", 1200)):
		said += " " + line("buyer_glut") % [ValleySurfaces.display_name(good), s.surfaces.sell_price_for(slot, good)]
		if glut0 < int(cfg("market").get("notice_at_bp", 1200)):      # once a glut, not at every sale into it
			s.surfaces.submit(slot, &"add_journal", {"kind": "prices", "title": ScreenWords.w("valley.land.prices", {"display_name": ValleySurfaces.display_name(good)}),
				"body": line("glut") % ValleySurfaces.display_name(good)})
			s.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _sell:2421")
	return {"ok": true, "qty": have, "unit": unit, "paid": got, "line": said}


func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _toast:2427")
	last_toast = text
	zzt = LoadTrace.zz(zzt, "valley_land.gd _toast:2428")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_land.gd _toast:2429")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if angling != null:
		angling.step(dt)
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2436")
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2437")
	if _accum < TICK_S or world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2439")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2440")
	_catch_up()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2441")
	_apply_market()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2442")
	for sk: Variant in slots.keys():
		_sweep_sim_creel(int(sk), false)      # a cast made through the ledger page lands in the ledger too
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2444")
	if _keepers != null and is_instance_valid(_keepers):
		for id: String in _keeper_ids:
			_keepers.set_person_shown(id, keeper_here(id))
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2447")
	hands.sync()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2448")
	_watch_keeper()
	zzt = LoadTrace.zz(zzt, "valley_land.gd _process:2449")
	if slots.has(_slot()):
		_try_thanks(_slot())


# ------------------------------------------------------------------ saving

## The slot's record for ValleyLandSave (whole numbers only).
func capture_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_land.gd capture_slot:2459")
	var out := ValleyLandSave.make_slot(slots[slot] as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_land.gd capture_slot:2460")
	if _holds(slot):
		out["stands"] = _stands()
	zzt = LoadTrace.zz(zzt, "valley_land.gd capture_slot:2462")
	return out


func capture_shared() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_apply_market()
	zzt = LoadTrace.zz(zzt, "valley_land.gd capture_shared:2467")
	return ValleyLandSave.make_shared(shared)


func apply_restored_shared(d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_written_bp.clear()
	zzt = LoadTrace.zz(zzt, "valley_land.gd apply_restored_shared:2472")
	if d.is_empty():
		shared = _new_shared()
		return
	zzt = LoadTrace.zz(zzt, "valley_land.gd apply_restored_shared:2475")
	shared = ValleyLandSave.read_shared(d)
	zzt = LoadTrace.zz(zzt, "valley_land.gd apply_restored_shared:2476")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_land.gd apply_restored_shared:2477")
	if s != null and s.surfaces != null:
		var mult: Dictionary = s.surfaces.market.get("price_mult_bp", {})
		for g: StringName in GLUT_GOODS:
			if mult.has(g):
				_written_bp[g] = int(mult[g])      # what the save holds is our own (glutted) price, not a new mean


func apply_restored(slot: int, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	slots.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_land.gd apply_restored:2486")
	if angling != null:
		angling.slot = -1                  # no line is out in a save
		angling._hide_float()
	zzt = LoadTrace.zz(zzt, "valley_land.gd apply_restored:2489")
	if not d.is_empty():
		slots[slot] = ValleyLandSave.read_slot(d)
	zzt = LoadTrace.zz(zzt, "valley_land.gd apply_restored:2491")
	restored_echo[slot] = capture_slot(slot)
