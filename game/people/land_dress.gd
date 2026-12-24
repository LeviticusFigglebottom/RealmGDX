extends RefCounted
## What the land and its weather ask of everybody's dress (people lane): cloak, hood, fur and boots where it is cold, a cloak and a
## hood in the rain, head cloth and loose cloth where it is hot and dry. This is the one rule; whoever asks CrowdRigFactory for a
## body gives the person a `climate` by it, and FigureGarb dresses him for it (garb.json, `climates`).
##
##   person[&"climate"] = LandDress.of("taiga")                         # who lives there
##   person[&"climate"] = LandDress.of(from_biome, to_biome)            # a traveller: dressed for the colder of the two
##   person[&"climate"] = LandDress.of(biome, "", {snow = 1, rain = 0.0})   # and for today's sky

const COLD_C := 3.0                 # the middle of the land's year, degrees: at or under it is a cold land
const HOT_C := 14.5                 # at or over it, and dry: a dry land
const DRY := 0.46                   # the middle of its rainfall, 0 to 1
const SNOW := 0.3                   # snow on the ground (0 to 1) that everybody is dressed for
const WET := 0.5                    # rain of today that a cloak is put on for


static func of(biome: String, other := "", sky := {}) -> StringName:
	var a := _land(biome)
	var b := _land(other) if other != "" else a
	if a == &"cold" or b == &"cold" or float(sky.get("snow", 0.0)) >= SNOW:
		return &"cold"
	if float(sky.get("rain", 0.0)) >= WET or bool(sky.get("storm", false)):
		return &"wet"
	return &"dry" if a == &"dry" and b == &"dry" else &""


## The sky over a place (PoiSky.of) in the words of `of`.
static func seen(sky: Dictionary) -> Dictionary:
	var falls := String(sky.get("falls", ""))
	return {"snow": 1.0 if falls == "snow" or int(sky.get("snow", 0)) >= 2 else 0.0, "rain": 1.0 if falls == "rain" else 0.0}


static func _land(biome: String) -> StringName:
	var p: Dictionary = PoiStyle._json("biomes/%s.json" % biome).get("placement", {})
	var t: Array = p.get("temperature_c", [])
	if t.size() < 2:
		return &""
	var c := (float(t[0]) + float(t[1])) * 0.5
	if c <= COLD_C:
		return &"cold"
	var r: Array = p.get("rainfall", [0.5, 0.5])
	return &"dry" if c >= HOT_C and (float(r[0]) + float(r[1])) * 0.5 <= DRY else &""
