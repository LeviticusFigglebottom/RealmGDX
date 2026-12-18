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
## Pure: no state but the last plan's answer per menu instance.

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


## `roster`: M6SpawnPicker.inspect_settlements, the journey's home first. `settlements`: the Chronicle's own records. `knobs`: SchemaConfig.knobs_by_key.
func open(roster: Array, settlements: Array, world_seed: int, overrides: Dictionary, knobs: Dictionary) -> Array[Dictionary]:
	if roster.is_empty():
		return []
	var home: Dictionary = roster[0]
	var key := "%d|%d|%s|%s" % [world_seed, int(home.get("id", 0)), JSON.stringify(overrides, "", true), knobs.size()]
	if key == _key:
		return _open.duplicate(true)
	var raw: Variant = DataRoot.load_json(DATA_REL)
	var data: Dictionary = raw if raw is Dictionary else {}
	var out: Array[Dictionary] = []
	for d: Variant in data.get("places", []):
		var e: Dictionary = (d as Dictionary).duplicate(true)
		e["settlement_id"] = int(home.get("id", 0))
		e["name"] = ValleyMap.HOME_NAME
		e["biome"] = String(home.get("biome", ""))
		out.append(e)
	var c: Dictionary = data.get("country", {})
	var is_open: bool = bool(c.get("open", false)) if country_open == null else bool(country_open)
	if is_open and knobs.has(KNOB):
		var by_id := {}
		for r: Dictionary in roster:
			by_id[int(r.get("id", 0))] = r
		for h: Variant in _hamlets(settlements, world_seed, int(home.get("id", 0)), overrides):
			var hd: Dictionary = h
			var sid := int(hd.get("settlement_id", 0))
			if bool(hd.get("hub", false)) or not by_id.has(sid) or sid == int(home.get("id", 0)):
				continue
			var biome := String(hd.get("biome", (by_id[sid] as Dictionary).get("biome", "")))
			# The kind by the settlement's tier now (a hamlet that grew is a village when the journey jumps in later).
			var kinds: Array = c.get("kind_by_tier", [])
			var tier := int(hd.get("tier", (by_id[sid] as Dictionary).get("tier", -1)))
			var kind := String(kinds[clampi(tier, 0, kinds.size() - 1)]) if tier >= 0 and not kinds.is_empty() else String(c.get("kind", "Village"))
			var line := String(c.get("line", "%s"))
			line = line % [kind.to_lower(), biome.replace("_", " ")] if line.count("%s") == 2 else line % biome.replace("_", " ")
			out.append({"place": String(hd.get("id", "")), "settlement_id": sid, "name": String((by_id[sid] as Dictionary).get("name", "")),
				"kind": kind, "line": line,
				"arrive": String(c.get("arrive", "")), "picture": "", "sights": [], "biome": biome})
	_key = key
	_open = out
	return out.duplicate(true)


func _hamlets(settlements: Array, world_seed: int, home_id: int, overrides: Dictionary) -> Array:
	if plan_hamlets.is_valid():
		return plan_hamlets.call()
	if not region_on() or not ResourceLoader.exists(REGION_SCRIPT):
		return []
	var plan: Variant = (load(REGION_SCRIPT) as GDScript).call(&"make_plan", world_seed, settlements, home_id, overrides)
	return (plan as Dictionary).get("hamlets", []) if plan is Dictionary and not (plan as Dictionary).has("error") else []


## Whether a journey's world has the country round Belorgard. ValleyWorld.region_on() is asked when it is there; until
## then the same switch valley_world.gd reads.
static func region_on() -> bool:
	var s := load(VALLEY_WORLD) as GDScript
	if s != null:
		for m: Dictionary in s.get_script_method_list():
			if String(m["name"]) == "region_on":
				return bool(s.call(&"region_on"))
	return OS.get_environment("REALM_REGION") == "1"
