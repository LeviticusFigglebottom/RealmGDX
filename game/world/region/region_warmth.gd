class_name RegionWarmth
extends RefCounted
## The mean warmth of a place of the region (degrees C), as the planner had it when it chose the lands: the climate knob, the
## fall from south to north, the land's own spots of cold and warm, and the height. The plan keeps the knobs and the ground,
## not the warmth; this makes it again from them, so an old plan has it too. Pure in the plan; may be asked on a worker.
## test_fauna_life holds it against the planner's own table.

const Planner := preload("res://world/region/region_planner.gd")

var mean_c := 9.0
var spread := 1.0
var axis := "north_south"
var half := 1.0
var _rc := {}
var _noise: Planner.LatticeNoise = null
var _base := 40.0
var _scale := 6.0
var _lapse := 6.5
var _grad := 3.0
var _noise_c := 1.25
var _river_y := 0.0
var _elev := PackedFloat32Array()
var _n := 0
var _cell := 1.0


func _init(plan: Dictionary) -> void:
	var knobs: Dictionary = (plan.get("inputs", {}) as Dictionary).get("knobs", {}) as Dictionary
	mean_c = float(knobs.get("climate_c", 9.0))
	spread = clampf(float(knobs.get("climate_spread", 1.0)), 0.0, 3.0)
	axis = String(knobs.get("climate_axis", "north_south"))
	half = float((plan["bounds"] as Dictionary)["half_m"])
	_rc = (DataRoot.load_json("world/region_rules.json") as Dictionary).get("climate", {}) as Dictionary
	_base = float(_rc["altitude_base_m"])
	_scale = float(_rc["altitude_scale"])
	_lapse = float(_rc["lapse_c_per_km"])
	_grad = float(_rc["gradient_c"])
	_noise_c = float(_rc["noise_c"])
	_noise = Planner.LatticeNoise.new(int(plan["seed"]), RealmRng.STREAM_WG_CLIMATE, 1, half, 700.0)
	var sy: PackedFloat32Array = (plan["river"] as Dictionary)["surface_y"]
	_river_y = float(sy[sy.size() - 1])
	var e: Dictionary = plan["elevation"]
	_elev = e["data"]
	_n = int(e["n"])
	_cell = float(e["cell_m"])


func at(p: Vector2) -> float:
	var i := clampi(roundi((p.x + half) / _cell), 0, _n - 1)
	var j := clampi(roundi((p.y + half) / _cell), 0, _n - 1)
	var g := p.y / half
	if axis == "radial":
		g = 1.0 - 2.0 * minf(p.length() / half, 1.0)
	elif axis == "noise":
		var across: float = _noise.at(p.y, p.x)
		g = across * 2.0 - 1.0
	var spot: float = _noise.at(p.x, p.y)
	var up := maxf(float(_elev[j * _n + i]) - _river_y, 0.0) * _scale
	return mean_c + spread * (_grad * g + _noise_c * (spot * 2.0 - 1.0)) - _lapse * up / 1000.0
