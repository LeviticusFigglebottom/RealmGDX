extends SceneTree
## Cloud WE, a driver and no gate: from where on wet ground should be mud to him (docs/cloud/we/underfoot.md). Rules alone, no world.
## For each land and each threshold: of 100 hours of the year how many are mud (sleet, snow and thaw come first, as in we_underfoot.gd), how many
## stretches of it a year and how long, how many hours before one began rain last fell, and after how many of the real rains it lay.
## godot --headless --path game --script res://tests/we/we_mud_from.gd [-- seeds=1,5,15 lands=taiga,fen from=0.15,0.3]

const Under := preload("res://tests/we/we_underfoot.gd")
const RAIN_H := 6                  # a real rain: so many hours of it without a dry one


func _initialize() -> void:
	var seeds := [1, 5, 15]
	var lands: Array = Under.LANDS
	var froms := [0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.6, 0.65, 0.7]
	for s: String in OS.get_cmdline_user_args():
		var v := s.get_slice("=", 1).split(",")
		if s.begins_with("seeds="):
			seeds = Array(v).map(func(x: String) -> int: return int(x))
		elif s.begins_with("lands="):
			lands = Array(v)
		elif s.begins_with("from="):
			froms = Array(v).map(func(x: String) -> float: return float(x))
	for land: String in lands:
		var hours := 0
		var rows := {}
		for f: float in froms:
			rows[f] = {"h": 0, "runs": 0, "late": 0, "after": 0, "first": 0}
		var rains := 0
		for sd: int in seeds:
			var ws := WeatherClimateSim.new(sd, land, 480, true)
			ws.advance_ticks(1)
			var wet := 0                       # hours of rain on end
			var since := 999                   # hours since rain last fell
			var on := {}
			var marked := {}
			for _h in WeatherClimateSim.DAYS_PER_YEAR * 24:
				ws.advance_ticks(60)
				hours += 1
				var falls := ws.weather_state in ["rain", "storm"]
				var ended := wet >= RAIN_H and not falls
				wet = wet + 1 if falls else 0
				since = 0 if falls else since + 1
				if ended:
					rains += 1
				if wet == 1:
					marked.clear()
				var mud := WeatherActs.mud01(ws)
				var free := not Under.kind_of(ws) in ["sleet", "slush", "thaw", "deep snow", "thin snow"]
				for f: float in froms:
					var r: Dictionary = rows[f]
					var is_mud := mud >= f
					if is_mud:
						marked[f] = true
					if ended and marked.has(f):
						r["after"] += 1
					if is_mud and free:
						r["h"] += 1
						if not on.get(f, false):
							r["runs"] += 1
							r["late"] += 1 if since > 1 else 0
					on[f] = is_mud and free
		print("LAND %s: %d real rains a year" % [land, rains / seeds.size()])
		for f: float in froms:
			var r: Dictionary = rows[f]
			print("  from %.2f: %5.1f of 100 h | %3d stretches a year of %4.1f h | begun without rain %d | after %3.0f of 100 real rains" % [f, 100.0 * float(r["h"]) / hours,
				int(r["runs"]) / seeds.size(), float(r["h"]) / maxi(1, int(r["runs"])), int(r["late"]) / seeds.size(), 100.0 * float(r["after"]) / maxi(1, rains)])
	quit(0)
