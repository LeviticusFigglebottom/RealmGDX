class_name JourneyPlaces
extends RefCounted
## The places a New Journey may begin in, and what is said of each: the one query the New Journey page asks. A place
## the player would not really arrive in is never in the answer.
##
##   open(roster, settlements, seed, overrides, knobs) -> [{place, settlement_id, name, kind, line, arrive, picture, sights, biome}]
##
## The first is always the hub (Belorgard), from data/world/journey_starts.json. The region's other hamlets join by
## themselves when the world can start there: the data says so (`country.open`), the knob `start.place` is in the schema, the region is on, and the
## region plan (world/region/region_design.gd) lists them. `place` is the value that knob takes.
##
## It also knows the land each place of the chosen world stands in (`land_of`), before the world is made: the home basin's by the
## same rule the journey is begun with, the country's by its plan. The plan takes seconds, so the page asks with `wait` false: it is made
## in the background, `arrived` says when, and until then nothing is said of those places.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
signal arrived                         # the plan asked for with `wait` false is made

const LandOf := preload("res://world/region/land_of.gd")
const HomeLandT := preload("res://world/region/home_land.gd")
const Knobs := preload("res://core/journey_knobs.gd")
const DATA_REL := "world/journey_starts.json"
const REGION_SCRIPT := "res://world/region/region_design.gd"
const VALLEY_WORLD := "res://scenes/valley/valley_world.gd"
const HUB := "hub"
## The rule that names the start (data/config/schema.json, a player-scope knob: never in the Chronicle's hash).
const KNOB := "start.place"
## Tests say here whether the game can start in the country's hamlets; null reads `country.open` from the data.
var country_open: Variant = null

var _key := ""
var _open: Array[Dictionary] = []
## Tests hand in the plan's hamlets here; empty asks the region itself.
var plan_hamlets: Callable = Callable()
var _world := ""                       # the world `_hams` is the plan of
var _hams: Variant = null              # its hamlets; null: not made yet
var _asked := ""                       # the world being planned in the background
var _tasks: Array[int] = []            # the plans being made
var _rows_of := ""                     # the world last planned, and the settlements' numbers it was planned from
var _rows: Array = []
var _home_land := ""
var _climate := "temperate"


## The world the page is about: its preset, the rules the player changed, its seed.
func about(preset: String, own: Dictionary, world_seed: int) -> void:
	var rules := Knobs.world_rules(preset, own)
	_climate = String(rules.get(HomeLandT.KNOB, "temperate"))
	_home_land = HomeLandT.begin(preset, Knobs.own_rows(preset, own), rules, world_seed)


## The land of a settlement of that world; `word` is the Chronicle's own for it. "" while it is not known.
func land_of(settlement_id: int, home_id: int, word: String) -> String:
	if settlement_id == home_id:
		return _home_land if _home_land != "" else LandOf.MEADOW
	if settlement_id != 0 and (plan_hamlets.is_valid() or region_on()):
		if _hams == null:
			return ""
		for h: Variant in _hams as Array:
			if int((h as Dictionary).get("settlement_id", 0)) == settlement_id:
				return String((h as Dictionary).get("biome", ""))
	return LandOf.of_word(word, _climate)


## `roster`: M6SpawnPicker.inspect_settlements, the journey's home first. `settlements`: the Chronicle's own records. `knobs`: SchemaConfig.knobs_by_key.
func open(roster: Array, settlements: Array, world_seed: int, overrides: Dictionary, knobs: Dictionary, wait := true) -> Array[Dictionary]:
	if roster.is_empty():
		return []
	var home: Dictionary = roster[0]
	var world := "%d|%d|%s|%s" % [world_seed, int(home.get("id", 0)), JSON.stringify(overrides, "", true), _home_land]
	var key := "%s|%d" % [world, knobs.size()]
	if key == _key:
		return _open.duplicate(true)
	var raw: Variant = DataRoot.load_json(DATA_REL)
	var data: Dictionary = raw if raw is Dictionary else {}
	var out: Array[Dictionary] = []
	for d: Variant in data.get("places", []):
		var e: Dictionary = (d as Dictionary).duplicate(true)
		e["settlement_id"] = int(home.get("id", 0))
		e["name"] = ValleyMap.HOME_NAME
		var place := String(e.get("place", ""))
		for k: String in ["kind", "line", "arrive"]:
			e[k] = ScreenWords.row("new_game.start.%s.%s" % [place, k], String(e.get(k, "")))
		for i in (e.get("sights", []) as Array).size():
			var s: Dictionary = e["sights"][i]
			s["title"] = ScreenWords.row("new_game.start.%s.sight%d.title" % [place, i], String(s["title"]))
			s["text"] = ScreenWords.row("new_game.start.%s.sight%d.text" % [place, i], String(s["text"]))
		var worn: Variant = (e.get("lands", {}) as Dictionary).get(_home_land)
		if worn is String:                                 # the basin wears another land than the one of the picture
			e["line"] = ScreenWords.row("new_game.start.%s.land.%s" % [place, _home_land], String(worn))
			var own := String(e.get("picture", "")).get_basename() + "_%s.jpg" % _home_land
			e["picture"] = own if ResourceLoader.exists(own) else ""
		e.erase("lands")
		e["biome"] = _home_land if _home_land != "" else LandOf.MEADOW
		out.append(e)
	var c: Dictionary = data.get("country", {})
	var is_open: bool = bool(c.get("open", false)) if country_open == null else bool(country_open)
	var known := true
	if is_open and knobs.has(KNOB):
		known = _plan(world, settlements, world_seed, int(home.get("id", 0)), overrides, wait)
	if known and is_open and knobs.has(KNOB):
		var by_id := {}
		for r: Dictionary in roster:
			by_id[int(r.get("id", 0))] = r
		for h: Variant in _hams as Array:
			var hd: Dictionary = h
			var sid := int(hd.get("settlement_id", 0))
			if bool(hd.get("hub", false)) or not by_id.has(sid) or sid == int(home.get("id", 0)):
				continue
			var biome := String(hd.get("biome", (by_id[sid] as Dictionary).get("biome", "")))
			# The kind by the settlement's tier now (a hamlet that grew is a village when the journey jumps in later).
			var kinds: Array = c.get("kind_by_tier", [])
			var tier := int(hd.get("tier", (by_id[sid] as Dictionary).get("tier", -1)))
			var rung := clampi(tier, 0, kinds.size() - 1)
			var kind := ScreenWords.row("new_game.start.country.kind%d" % rung, String(kinds[rung])) if tier >= 0 and not kinds.is_empty() else String(c.get("kind", ScreenWords.w("new_game.village")))
			var line := ScreenWords.row("new_game.start.country.line", String(c.get("line", "%s")))
			line = line % [kind.to_lower(), biome.replace("_", " ")] if line.count("%s") == 2 else line % biome.replace("_", " ")
			out.append({"place": String(hd.get("id", "")), "settlement_id": sid, "name": String((by_id[sid] as Dictionary).get("name", "")),
				"kind": kind, "line": line,
				"arrive": ScreenWords.row("new_game.start.country.arrive", String(c.get("arrive", ""))), "picture": "", "sights": [], "biome": biome})
	_key = key if known else ""
	_open = out
	return out.duplicate(true)


## Has the hamlets of `world`'s plan ready in `_hams`; false: they are being made and `arrived` will say so.
func _plan(world: String, settlements: Array, world_seed: int, home_id: int, overrides: Dictionary, wait: bool) -> bool:
	if world == _world and _hams != null:
		return true
	if plan_hamlets.is_valid():
		_take(world, plan_hamlets.call())
		return true
	if not region_on() or not ResourceLoader.exists(REGION_SCRIPT):
		_take(world, [])
		return true
	var script := load(REGION_SCRIPT) as GDScript
	_rows_of = "%d|%d" % [world_seed, home_id]
	_rows = settlements.duplicate(true)
	if wait:
		_take(world, _of(script.call(&"make_plan", world_seed, settlements, home_id, overrides, _home_land, RegionSwitch.for_new())))
		return true
	_hams = null
	if _asked == world:
		return false
	_asked = world
	_tasks.append(WorkerThreadPool.add_task(_work.bind(script, [world_seed, settlements.duplicate(true), home_id, overrides.duplicate(true), _home_land, RegionSwitch.for_new()], world, weakref(self)), false, "start places"))      # l10n: ok (the name of a worker's task)
	return false


## The worker's part. It knows this page only weakly: the player may be gone from it, or from the game, before the plan is made.
static func _work(script: GDScript, asked: Array, world: String, page: WeakRef) -> void:
	_deliver.call_deferred(page, world, _of(script.callv(&"make_plan", asked)))


static func _deliver(page: WeakRef, world: String, hams: Array) -> void:
	var p: Variant = page.get_ref()
	if p != null:
		(p as Object).call(&"_made", world, hams)


func _made(world: String, hams: Array) -> void:
	_tasks = _tasks.filter(func(id: int) -> bool:
		if not WorkerThreadPool.is_task_completed(id):
			return true
		WorkerThreadPool.wait_for_task_completion(id)
		return false)
	if world != _asked:                    # the player has chosen another world since
		return
	_asked = ""
	_take(world, hams)
	arrived.emit()


## A plan still being made is waited for (a second or two): the game must not end under its worker.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for id: int in _tasks:
			WorkerThreadPool.wait_for_task_completion(id)


## The numbers the country of this world and home was planned from here, [] when it was not: the journey is laid from the same (weeks go
## by before it opens, people are born, and it would be another plan than the one he chose his place on).
func rows_for(world_seed: int, home_id: int) -> Array:
	return _rows if _rows_of == "%d|%d" % [world_seed, home_id] else []


func _take(world: String, hams: Array) -> void:
	_world = world
	_hams = hams


static func _of(plan: Variant) -> Array:
	return (plan as Dictionary).get("hamlets", []) if plan is Dictionary and not (plan as Dictionary).has("error") else []


## Whether a journey's world has the country round Belorgard. ValleyWorld.region_on() is asked when it is there; until
## then the same switch valley_world.gd reads.
static func region_on() -> bool:
	var s := load(VALLEY_WORLD) as GDScript
	if s != null:
		for m: Dictionary in s.get_script_method_list():
			if String(m["name"]) == "region_on":
				return bool(s.call(&"region_on"))
	return DataRoot.country_on()
