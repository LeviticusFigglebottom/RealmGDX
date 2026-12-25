extends SceneTree
## Cloud WE, a driver and no gate: what lies under foot and hoof in the course of a year, hour by hour, in lands of every kind
## (docs/cloud/we/underfoot.md). Rules alone, no world. Each hour of the clock is of one kind only, the first that fits:
##   sleet        it rains or storms at under 3 degrees
##   slush        snow lies, it thaws, and the ground under it is wet enough to be mud
##   thaw         snow lies and it thaws, the ground still firm
##   deep snow    snow of 0.35 and more, frozen
##   thin snow    snow from 0.12 on, frozen
##   frozen ruts  no snow, the ground wet and frozen hard
##   mud          as a foot has it (WeatherActs.mire01)
##   damp earth   wetter than mud01 0.15 and no mud yet
## and for each what it does today: the pace of foot and horse, on earth and on stone, the word he is given, the sound of the step, how the
## soaked traveller is chilled.
## godot --headless --path game --script res://tests/we/we_underfoot.gd [-- seeds=1,5,15 lands=taiga,fen]

const LANDS := ["temperate_meadow", "highland_moor", "taiga", "fen", "badlands"]
const KINDS := ["sleet", "slush", "thaw", "deep snow", "thin snow", "frozen ruts", "mud", "damp earth", "good"]


static func kind_of(ws: WeatherClimateSim) -> String:
	var snow := WeatherActs.snow01(ws)
	var mud := WeatherActs.mud01(ws)
	var warm := ws.ambient_temp_dc > 0
	if ws.weather_state in ["rain", "storm"] and ws.ambient_temp_dc < 30:
		return "sleet"
	if snow >= 0.05 and warm and not ws.weather_state in ["snow", "blizzard"]:
		return "slush" if mud > 0.0 else "thaw"
	if snow >= 0.35:
		return "deep snow"
	if snow >= 0.12:
		return "thin snow"
	if ws.ground_ice_bps > 4000 and ws.ground_soak_bps > 2500:
		return "frozen ruts"
	if WeatherActs.mire01(ws) > 0.0:
		return "mud"
	return "damp earth" if mud >= float(WeatherActs.rules().get("damp_from", 0.15)) else "good"


func _initialize() -> void:
	var seeds := [1, 5, 15]
	var lands: Array = LANDS
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("seeds="):
			seeds = Array(s.get_slice("=", 1).split(",")).map(func(x: String) -> int: return int(x))
		elif s.begins_with("lands="):
			lands = Array(s.get_slice("=", 1).split(","))
	for land: String in lands:
		var sum := {}
		var hours := 0
		var by_season := {}
		for sd: int in seeds:
			var ws := WeatherClimateSim.new(sd, land, 480, true)
			ws.advance_ticks(1)
			for _h in WeatherClimateSim.DAYS_PER_YEAR * 24:
				ws.advance_ticks(60)
				hours += 1
				var k := kind_of(ws)
				var r: Array = sum.get(k, [0, 0.0, 0.0, 0.0, 0.0, {}, {}, 0.0, 0.0])
				r[0] += 1
				r[1] += WeatherActs.pace_him(ws, WeatherActs.FOOT)
				r[2] += WeatherActs.pace_him(ws, WeatherActs.MOUNT)
				r[3] += WeatherActs.pace_him(ws, WeatherActs.FOOT, true)
				r[4] += WeatherActs.pace_him(ws, WeatherActs.MOUNT, true)
				var why := String(WeatherActs.pace_why(ws, WeatherActs.MOUNT))
				r[5][why] = int(r[5].get(why, 0)) + 1
				var snd := String(WeatherActs.lies(ws)) if WeatherActs.lies(ws) != &"" else "earth"
				r[6][snd] = int(r[6].get(snd, 0)) + 1
				r[7] += WeatherActs.air_c(ws)
				r[8] += NeedsSim.chill_level(100.0, WeatherActs.air_c(ws), 0.0, 0.3)
				sum[k] = r
				var se := "%s %s" % [k, ws.season_on_day(ws.current_tick / 1440)]
				by_season[se] = int(by_season.get(se, 0)) + 1
		print("LAND %s, %d hours" % [land, hours])
		for k: String in KINDS:
			if not sum.has(k):
				continue
			var r: Array = sum[k]
			var n := float(r[0])
			var when := []
			for se: String in ["spring", "summer", "autumn", "winter"]:
				when.append("%d" % (int(by_season.get("%s %s" % [k, se], 0)) / seeds.size()))
			print("  %-11s %5.1f of 100 h | h a year by season sp/su/au/wi %s | pace foot %.2f horse %.2f, on stone %.2f %.2f | told %s | sounds %s | air %.1f C, chill when soaked %.0f" % [
				k, 100.0 * n / hours, "/".join(PackedStringArray(when)), r[1] / n, r[2] / n, r[3] / n, r[4] / n, r[5], r[6], r[7] / n, r[8] / n])
	quit(0)
