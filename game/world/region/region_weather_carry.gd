class_name RegionWeatherCarry
extends RefCounted
## Weather continuity across the region's biome borders (docs/cloud/l/FAUNA.md section 6). LivingValley asks it which
## biome the weather sim should follow for its viewer, once per apply (every 2 s while a change is pending):
##   - the dominant biome where the viewer stands counts only once its blend weight reaches `switch_weight` and has
##     stayed so for `settle_s` (no flip-flop on a seam);
##   - then, when the front now blowing has odds in the new biome, the weather biome changes with no re-roll (the
##     front carries on; the new biome's Markov row takes the next turn, so it ends when it naturally would);
##   - when it has none there, the front holds for `hold_s` before the new biome's own roll replaces it (or sooner,
##     the moment the sim's own turn brings a state the new biome has).
## The sky, light and fog tints cross over `fade_s` (AtmosphereRig, `tint_fade_s` on the snapshot).
## Data: data/themes/fantasy/lands/weather_carry.json. No randomness here: the sim's own seeded chain decides.

const DATA_REL := "lands/weather_carry.json"   # under the active theme (ThemeData)

var rules := {}
var weather_biome := ""                # the biome the weather sim follows
var pending := ""                      # the biome the viewer has crossed into, not yet followed
var pending_s := 0.0
var switches := 0                      # carried over (no re-roll)
var rerolls := 0                       # the old front gave way after hold_s


func _init(p_rules: Dictionary = {}) -> void:
	if p_rules.is_empty():
		var raw: Variant = ThemeData.load_json(DATA_REL)
		p_rules = raw as Dictionary if raw is Dictionary else {}
	rules = p_rules


## A journey was opened: the weather goes on where its save left it, in the land it had come to.
func adopt(biome: String) -> void:
	weather_biome = biome
	pending = ""
	pending_s = 0.0


func fade_s() -> float:
	return float(rules.get("fade_s", 6.0))


## True when he did not walk here but was set down (a waystone, a teleport: farther than any gallop since the last look)
## in the middle of another land. No front came over the border with him: that land's own weather is there at once, the
## one the travellers told of and he saw from afar, and not the last land's for forty minutes more.
func set_down(dominant: String, weight: float, from: Vector3, to: Vector3, dt: float) -> bool:
	if not from.is_finite() or dominant == "" or weather_biome == "" or dominant == weather_biome:
		return false
	if weight < float(rules.get("switch_weight", 0.6)) or Vector2(to.x - from.x, to.z - from.z).length() < 60.0 + 25.0 * maxf(dt, 0.0):
		return false
	weather_biome = dominant
	pending = ""
	pending_s = 0.0
	return true


## `dominant` and `weight`: the biome with the most weight where the viewer stands and that weight; `state`: the sim's
## weather now; `allowed`: (biome, state) -> bool, whether that state has odds in that biome; `dt`: real seconds since
## the last call. Returns {biome, resync}: resync false = set the sim's biome without a re-roll.
func decide(dominant: String, weight: float, state: String, allowed: Callable, dt: float) -> Dictionary:
	if weather_biome == "" or dominant == "":
		weather_biome = dominant if weather_biome == "" else weather_biome
		pending = ""
		return {"biome": weather_biome, "resync": true}
	if dominant == weather_biome:
		pending = ""
		pending_s = 0.0
		return {"biome": weather_biome, "resync": false}
	if weight < float(rules.get("switch_weight", 0.6)):
		return {"biome": weather_biome, "resync": false}
	if pending != dominant:
		pending = dominant
		pending_s = 0.0
	else:
		pending_s += maxf(dt, 0.0)
	if pending_s < float(rules.get("settle_s", 4.0)):
		return {"biome": weather_biome, "resync": false}
	var carry := state == "" or not allowed.is_valid() or bool(allowed.call(dominant, state))
	if carry:
		weather_biome = dominant
		pending = ""
		switches += 1
		return {"biome": weather_biome, "resync": false}
	if pending_s >= float(rules.get("hold_s", 90.0)):
		weather_biome = dominant
		pending = ""
		rerolls += 1
		return {"biome": weather_biome, "resync": true}
	return {"biome": weather_biome, "resync": false}
