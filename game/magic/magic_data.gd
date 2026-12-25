class_name MagicData
extends RefCounted
## Read-only view of data/magic/*.json (MAGIC.md §2). Core ids only; nouns live in data/themes/fantasy/magic/.

var spells: Dictionary = {}        # id -> spell row (spells.json)
var forms: Dictionary = {}         # id -> form row
var substances: Dictionary = {}    # id -> substance row
var budgets: Dictionary = {}
var costs: Dictionary = {}
var ranks: Array = []              # progression.json ranks
var schema_mapping: Dictionary = {}


func load_all() -> MagicData:
	for s: Dictionary in (MatterRegistry.read_json("magic/spells.json") as Dictionary).spells:
		spells[s.id] = s
	for f: Dictionary in (MatterRegistry.read_json("magic/forms.json") as Dictionary).forms:
		forms[f.id] = f
	var sub: Dictionary = MatterRegistry.read_json("magic/substances.json")
	for s: Dictionary in sub.substances:
		substances[s.id] = s
	schema_mapping = sub.get("schema_mapping", {})
	budgets = MatterRegistry.read_json("magic/budgets.json")
	costs = MatterRegistry.read_json("magic/costs.json")
	ranks = (MatterRegistry.read_json("magic/progression.json") as Dictionary).get("ranks", [])
	return self


func spell(id: String) -> Dictionary:
	return spells.get(id, {})


func form(id: String) -> Dictionary:
	return forms.get(id, {})


func rank_cap(rank: int) -> int:
	for r: Dictionary in ranks:
		if int(r.rank) == rank:
			return int(r.max_cells_per_cast)
	return 20000


## The v1 M2 set (GAME_PLAN §6 M2: Flame, Tide and Storm bolts and touch).
func m2_spells() -> Array:
	var out := []
	for id: String in spells:
		var s: Dictionary = spells[id]
		if s.substance in ["heat", "water", "charge"] and s.form in ["bolt", "touch"] and (s.modifiers as Array).is_empty():
			out.append(id)
	out.sort()
	return out
