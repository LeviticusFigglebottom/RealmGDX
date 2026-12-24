class_name PoiSky
extends RefCounted
## Cloud WE: what weather, season and water do to the 88 kinds of place (docs/cloud/we/places.md). One source: the sky and the ground
## of the land a place lies in (WeatherActs, WeatherClimateSim). `of` reads it on the main thread, in coarse steps, so that a body is
## grown again only when something about it has turned; `lay` puts it on any body, on a worker, without its script knowing;
## `ice`, `level`, `still` are one line for a script that wants more. Who goes in, what stands still, what cannot be done and what is
## said of it: data/surfacing/place_weather.json, a row a kind. A pure function of the ground: a save and a load give the same.

const DATA := "surfacing/place_weather.json"
const STEPS: Array[String] = ["storm", "flood", "snow", "frost", "dry", "thaw", "wet"]      # of several the first is spoken of
## A mild dry day: what a spec made by hand has.
const MILD := {"live": false, "acts": false, "snow": 0, "frost": false, "wet": 0, "flood": 0, "dry": false, "thaw": false, "storm": false, "state": "clear", "falls": "", "air_c": 15, "season": "summer"}
const SNOW_AMOUNT: Array[float] = [0.0, 0.45, 0.85, 1.0]

static var _data: Dictionary = {}
static var _kept: Dictionary = {}        # land -> its sky, for one hour of one sim (main thread)
static var _kept_for := ""


static func data() -> Dictionary:
	if _data.is_empty():
		var d: Variant = DataRoot.load_json(DATA)
		_data = d if d is Dictionary else {"kinds": {}, "templates": {}}
	return _data


static func row(kind: String) -> Dictionary:
	return (data()["kinds"] as Dictionary).get(kind, {})


# ------------------------------------------------------------------ the sky over a place (main thread)

## The sky and the ground of `land` now: MILD's keys. `from` is what WeatherActs takes (a session, a sim).
static func of(from: Variant, land: String) -> Dictionary:
	var ws := WeatherActs.sim_of(from)
	if ws == null or land == "":
		return MILD
	@warning_ignore("integer_division")
	var now := "%d %d %s %s %s" % [ws.get_instance_id(), ws.current_tick / 60, ws.weather_state, ws.surface_land(), ws.dry_spell]
	if now != _kept_for:
		_kept_for = now
		_kept.clear()
	if not _kept.has(land):
		_kept[land] = _read(ws, land)
	return _kept[land]


static func _read(ws: WeatherClimateSim, land: String) -> Dictionary:
	var g := ws.ground_seen(land)
	var st := WeatherActs.state(ws) if land == ws.surface_land() else ws.land_state_now(land)
	var warm := float(ws.day_warmth_dc(land, st)) / 10.0
	var river := WeatherActs.river01(ws)
	var snow := float(g[1]) / 10000.0
	var soak := float(g[0]) / 10000.0
	var out := MILD.duplicate()
	out["live"] = true
	out["acts"] = WeatherActs.strength(ws) > 0.0
	out["snow"] = 0 if snow < 0.12 else (1 if snow < 0.4 else (2 if snow < 0.75 else 3))
	out["frost"] = int(g[2]) >= FROST_BPS
	out["wet"] = 0 if soak < 0.3 else (1 if soak < 0.65 else 2)
	out["flood"] = 0 if river < 0.35 else (1 if river < 0.7 else 2)
	out["dry"] = ws.dry_spell
	out["thaw"] = warm > 2.0 and (int(out["snow"]) > 0 or int(g[2]) > 600)
	if bool(out["frost"]) and not bool(out["thaw"]):       # a river that is shut runs over nothing
		out["flood"] = 0
	out["storm"] = st in ["storm", "blizzard", "sandstorm"]
	out["state"] = st
	out["falls"] = "rain" if st in ["rain", "storm"] else ("snow" if st in ["snow", "blizzard"] else "")
	out["air_c"] = roundi(warm)                          # the middle of the day's: for clothes, not for his own warmth (WeatherActs.air_c)
	out["season"] = ws.season_on_day(ws.day).to_lower()
	return out


const FROST_BPS := 2500                   # from here still water is closed over


## What a body is grown from: only what is drawn of it. A storm or the season grows no body anew, but where its row asks for it.
static func sig(kind: String, sky: Dictionary) -> int:
	var parts: Array = [sky["live"], sky["snow"], sky["frost"], sky["wet"], sky["flood"], sky["dry"]]
	for k: String in row(kind).get("draws", []):
		parts.append(sky[k])
	return hash(parts)


# ------------------------------------------------------------------ what it does to a place

static func is_so(sky: Dictionary, cond: String) -> bool:
	match cond:
		"snow":
			return int(sky["snow"]) >= 2
		"wet":
			return int(sky["wet"]) >= 1
		"flood":
			return int(sky["flood"]) >= 1
	return bool(sky.get(cond, false))


## The first of STEPS that holds over this place and that its row has a word for ("" none).
static func leads(kind: String, sky: Dictionary) -> String:
	var said: Dictionary = row(kind).get("say", {})
	for s in STEPS:
		if said.has(s) and is_so(sky, s):
			return s
	return ""


## The one sentence its card says of the weather there ("" when there is nothing to say).
static func words(kind: String, sky: Dictionary) -> String:
	var s := leads(kind, sky)
	return String((row(kind)["say"] as Dictionary)[s]) if s != "" and bool(sky["live"]) else ""


## Why `choice` of its card cannot be done now ("" it can). Always said, and never for longer than the weather lasts.
static func shut(kind: String, choice: String, sky: Dictionary) -> String:
	if not bool(sky["acts"]):
		return ""
	var by: Dictionary = row(kind).get("shut", {})
	for s in STEPS:
		if by.has(s) and (by[s] as Dictionary).has(choice) and is_so(sky, s):
			return String((by[s] as Dictionary)[choice])
	return ""


## Do its people go in from this? Those with a roof over their work, or a duty in it, stay (`stays`).
static func gone_in(kind: String, sky: Dictionary) -> bool:
	if not bool(sky["acts"]) or bool(row(kind).get("stays", false)):
		return false
	if bool(sky["storm"]):
		return true
	return (WeatherActs.rules().get("shelter", {}) as Dictionary).get(String(sky["state"]), "") == "hard"


## Do its sails, wheels and booms stand (`still`: the conditions that stop them)?
static func still(kind: String, sky: Dictionary) -> bool:
	if not bool(sky["acts"]):
		return false
	for s: String in row(kind).get("still", []):
		if is_so(sky, s):
			return true
	return false


# ------------------------------------------------------------------ on a body (any thread: data and canvas only)

static func sky(spec: Dictionary) -> Dictionary:
	return spec.get("sky", MILD)


## Is standing water closed over with ice?
static func ice(spec: Dictionary) -> bool:
	return bool(sky(spec)["frost"])


## The height of running water over the floor now, from `usual` (metres): up in a flood, down in a drought.
static func level(spec: Dictionary, usual: float) -> float:
	var s := sky(spec)
	return usual + [0.0, 0.125, 0.25][int(s["flood"])] - (0.125 if bool(s["dry"]) and int(s["flood"]) == 0 else 0.0)


## After a kind's own draw and the land's pass: today's snow on every top, ice under the eaves, a yard dark with wet.
static func lay(c: PoiCanvas, spec: Dictionary) -> void:
	var s := sky(spec)
	if not bool(s["live"]):
		return
	if int(s["wet"]) >= 2 and int(s["snow"]) == 0:
		_wet_ground(c)
	if bool(s["frost"]):
		_icicles(c, 0.10 + 0.06 * float(int(s["snow"])))
	if int(s["snow"]) > 0:
		_snow(c, SNOW_AMOUNT[int(s["snow"])])


## Snow on every top, one voxel, by the clod: whole patches of one shade, so that a wide roof is a few faces and not thousands.
static func _snow(c: PoiCanvas, share: float) -> void:
	var shades := c.ids("snow")
	if shades.is_empty():
		return
	var hot := {}
	for r: String in ["ember", "lamp", "glow", "crystal", "water"]:
		for v: int in c.ids(r):
			hot[v] = true
	var b := PoiCanvas.BORDER
	for k in range(b, c.sz - b):
		for i in range(b, c.sx - b):
			var t := c.vol.get_column_top(i, k)
			if t < c.gy or t >= c.sy - 3 or hot.has(c.vol.get_voxel(i, t, k)):
				continue
			@warning_ignore("integer_division")
			if share < 1.0 and c.h((i + (k / 7) % 3) / 5, (k + (i / 9) % 2) / 5, 19) > share:
				continue
			@warning_ignore("integer_division")
			c.vol.set_voxel(i, t + 1, k, shades[int(c.h(i / 14, k / 14, 23) * shades.size()) % shades.size()])


## Trodden earth and paths in patches the shade of wet soil.
static func _wet_ground(c: PoiCanvas) -> void:
	var dry := {}
	for r: String in ["path", "soil"]:
		for v: int in c.ids(r):
			dry[v] = true
	var wet := c.ids("dark")
	if wet.is_empty():
		return
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var t := c.vol.get_column_top(i, k)
			@warning_ignore("integer_division")
			if t >= c.gy - 1 and t <= c.gy + 1 and dry.has(c.vol.get_voxel(i, t, k)) and c.h(i / 5, k / 5, 41) < 0.45:
				c.vol.set_voxel(i, t, k, wet[0])


## Ice along the edges of roofs and ledges: under the outermost voxel of what hangs free two metres and more over the ground.
static func _icicles(c: PoiCanvas, share: float) -> void:
	var shades := c.ids("snow")
	if shades.is_empty():
		return
	var free := 14
	var b := PoiCanvas.BORDER + 1
	var hung: Array[Vector3i] = []
	for k in range(b, c.sz - b):
		for i in range(b, c.sx - b):
			if c.h(i, k, 43) >= share:
				continue
			var t := c.vol.get_column_top(i, k)
			if t < c.gy + free + 2:
				continue
			var y := t
			while y > c.gy and c.vol.get_voxel(i, y, k) != 0:
				y -= 1
			if t - y > 8 or c.vol.get_voxel(i, y - free, k) != 0 or c.vol.get_voxel(i, y - 4, k) != 0:
				continue                              # a wall, or no room for a man under it
			var edge := false
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				edge = edge or c.vol.get_column_top(i + d.x, k + d.y) < y - 3
			if edge:
				hung.append(Vector3i(i, y, k))
	for q in hung:
		for n in 1 + int(c.h(q.x, q.z, 47) * 2.99):
			c.vol.set_voxel(q.x, q.y - n, q.z, shades[0])
