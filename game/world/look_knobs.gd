class_name LookKnobs
extends RefCounted
## The New Journey rules that change how the country round Belorgard looks (schema tier "tone", "culture", ...), as the
## generators read them: only the rules a player moved off their default are in the dictionary, so a default journey
## passes {} everywhere, keys every prefab as before and draws the same pixels.
## Pure and static; carried in the settlement knobs (SettlementPlanner.journey_inputs -> RegionDesign.settlement_knobs["look"]).

## schema key -> [key here, default]
const KEYS := {
	"content.flora_density": ["flora", 1.0],
	"content.clutter": ["clutter", 1.0],
	"content.variety": ["variety", 1.0],
	"content.age_bias": ["age", 0.0],
	"content.storeys_max": ["storeys", 2.0],
	"culture.style_spread": ["spread", 1.0],
	"culture.biome_adaptation": ["adapt", 0.8],
	"settlement.district_contrast": ["contrast", 1.0],
	"people.uniqueness_strictness": ["strict", 1.0],
}
## The ones a building's own growth reads (the part's style carries them, and its prefab key).
const OF_BUILDING := ["clutter", "variety", "age", "storeys", "spread", "adapt"]


static func from(over: Dictionary) -> Dictionary:
	var out := {}
	for key: String in KEYS:
		var row: Array = KEYS[key]
		if over.has(key):
			var v := snappedf(float(over[key]), 0.01)
			if not is_equal_approx(v, float(row[1])):
				out[row[0]] = v
	return out


## The rules' value, or its default.
static func num(k: Dictionary, name: String) -> float:
	if k.has(name):
		return float(k[name])
	for key: String in KEYS:
		if String(KEYS[key][0]) == name:
			return float(KEYS[key][1])
	return 0.0


static func of_design(design: Object) -> Dictionary:
	var sk: Variant = design.get("settlement_knobs") if is_instance_valid(design) else null
	var k: Variant = (sk as Dictionary).get("look", {}) if sk is Dictionary else {}
	return k if k is Dictionary else {}


static func of_building(k: Dictionary) -> Dictionary:
	var out := {}
	for n: String in OF_BUILDING:
		if k.has(n):
			out[n] = k[n]
	return out


## The part of a prefab's key: "" when no rule was moved.
static func tag(k: Dictionary) -> String:
	if k.is_empty():
		return ""
	var ns := k.keys()
	ns.sort()
	var out := "|k"
	for n: Variant in ns:
		out += ":%s=%.2f" % [String(n), float(k[n])]
	return out


## A building's condition under content.age_bias, for its seed: 255 new .. 0 ruin on the grammar's scale (-1: leave it).
## Above 0 a growing share of the houses is weathered, each further gone; at 1 every house is old. Never a ruin.
static func condition_of(k: Dictionary, seed_v: int) -> int:
	var a := num(k, "age")
	if a <= 0.0 or VoxelVolume.hash3(seed_v, 71, 5) >= 0.25 + 0.75 * a:
		return -1
	return int(190.0 - 150.0 * a * (0.6 + 0.4 * VoxelVolume.hash3(seed_v, 73, 9)))
