class_name WildScent
extends RefCounted
## Cloud Y, the hunt: the wind between a man and a beast (data/surfacing/hunt.json `scent`, `nose_m`). Pure. The wind is
## the world's own (WeatherClimateSim: the azimuth it blows FROM, its speed, rain); how far a beast HEARS a man by his gait
## is WildlifeHerds' (data/ai/wildlife.json). Directions are flat: x east, y south (the world's z).


## The wind now: {to: where it blows (unit), mps, wet, from_deg}. No weather sim: a calm.
static func wind_of(ws: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if ws == null or not is_instance_valid(ws) or ws.get(&"wind_azimuth_deg") == null:
		return {"to": Vector2.ZERO, "mps": 0.0, "wet": false, "from_deg": 0}
	zzt = LoadTrace.zz(zzt, "wild_scent.gd wind_of:12")
	var deg := int(ws.get(&"wind_azimuth_deg"))
	zzt = LoadTrace.zz(zzt, "wild_scent.gd wind_of:13")
	var az := deg_to_rad(float(deg))
	zzt = LoadTrace.zz(zzt, "wild_scent.gd wind_of:14")
	return {"to": Vector2(-sin(az), cos(az)), "mps": float(ws.get(&"wind_speed_dkts")) * 0.0514,
		"wet": String(ws.get(&"weather_state")) in ["rain", "storm", "snow", "blizzard"], "from_deg": deg}


## How far off a beast with `nose` metres of nose has the scent of a man at `man_to_beast` from it, in this wind.
static func reach(rules: Dictionary, nose: float, man_to_beast: Vector2, wind: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var mps := float(wind["mps"])
	zzt = LoadTrace.zz(zzt, "wild_scent.gd reach:21")
	var wet := float(rules["wet"]) if bool(wind["wet"]) else 1.0
	zzt = LoadTrace.zz(zzt, "wild_scent.gd reach:22")
	if mps < float(rules["calm_mps"]):
		return minf(float(rules["calm_m"]), nose * 0.5) * wet
	zzt = LoadTrace.zz(zzt, "wild_scent.gd reach:24")
	var along := man_to_beast.normalized().dot(wind["to"] as Vector2)
	zzt = LoadTrace.zz(zzt, "wild_scent.gd reach:25")
	var cone := float(rules["cone_dot"])
	zzt = LoadTrace.zz(zzt, "wild_scent.gd reach:26")
	if along < cone:
		return 0.0
	zzt = LoadTrace.zz(zzt, "wild_scent.gd reach:28")
	var mid := clampf((along - cone) / maxf(0.01, float(rules["full_dot"]) - cone), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "wild_scent.gd reach:29")
	return nose * clampf(mps / float(rules["fresh_mps"]), float(rules["least"]), 1.0) * lerpf(float(rules["edge"]), 1.0, mid) * wet


static func smells(rules: Dictionary, nose: float, man: Vector2, beast: Vector2, wind: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return man.distance_to(beast) <= reach(rules, nose, beast - man, wind)


## What the wind does for a man who goes from `man` to `beast`: "none", "back" (it goes before him), "face", "side".
static func stance(rules: Dictionary, man: Vector2, beast: Vector2, wind: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if float(wind["mps"]) < float(rules["calm_mps"]):
		return "none"
	zzt = LoadTrace.zz(zzt, "wild_scent.gd stance:40")
	var along := (beast - man).normalized().dot(wind["to"] as Vector2)
	zzt = LoadTrace.zz(zzt, "wild_scent.gd stance:41")
	return "back" if along >= float(rules["cone_dot"]) else ("face" if along <= -float(rules["cone_dot"]) else "side")
