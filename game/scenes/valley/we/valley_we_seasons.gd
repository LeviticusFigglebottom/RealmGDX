class_name ValleyWeSeasons
extends RefCounted
## The seasons in the hand (cloud WE; docs/cloud/we/roads.md, numbers in data/world/weather_acts.json `season`): what the
## stalls ask in each, and how warm he is dressed. The season is the calendar's own (WeatherClimateSim). Pure reads.
## A season moves what a thing is worth, for buying and selling alike, so no stall ever pays more than it asks.


static func season(from: Variant) -> String:
	var zzt := Time.get_ticks_usec()
	var ws := WeatherActs.sim_of(from)
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd season:10")
	return ws.season.to_lower() if ws != null else ""


static func _table(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (WeatherActs.rules().get("season", {}) as Dictionary).get(key, {})


## What `good` is worth now against its price over the year (1.0), by the knob weather.consequences.
static func worth(from: Variant, good: String) -> float:
	var zzt := Time.get_ticks_usec()
	var ws := WeatherActs.sim_of(from)
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd worth:20")
	if ws == null or not ws.systems_weather_enabled:
		return 1.0
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd worth:22")
	var v := float((_table(season(ws)) as Dictionary).get(good, 1.0))
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd worth:23")
	return maxf(0.5, 1.0 + (v - 1.0) * ws.knob_consequences)


## The same for a thing on a stall: a warm garment, fruit, salted meat; 1.0 for all else.
static func worth_of(from: Variant, it: ItemModel) -> float:
	var zzt := Time.get_ticks_usec()
	return worth(from, _row_of(it))


static func _row_of(it: ItemModel) -> String:
	var zzt := Time.get_ticks_usec()
	if int(GearCatalog.wear_row(it.base_id).get("warmth", 0)) >= int(WeatherActs.rules().get("season", {}).get("warm_from", 2)):
		return "warm_clothes"
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd _row_of:34")
	return it.base_id.trim_prefix("kit.")


## What a keeper reckons it at when HE buys it. He knows it was cheap at its season: his price rises only so far that a
## thing bought at its cheapest and laid by never sells for more than nine tenths of what it cost (`asks`, `pays`: his
## own rates). Nobody lives by a loft full of apples.
static func worth_paid(from: Variant, id: String, asks: float, pays: float) -> float:
	var zzt := Time.get_ticks_usec()
	return minf(worth(from, id), lowest(from, id) * asks / maxf(pays, 0.01) * 0.9)


static func paid_for(from: Variant, it: ItemModel, asks: float, pays: float) -> float:
	var zzt := Time.get_ticks_usec()
	return worth_paid(from, _row_of(it), asks, pays)


## The least it is worth in any season of the year.
static func lowest(from: Variant, id: String) -> float:
	var zzt := Time.get_ticks_usec()
	var ws := WeatherActs.sim_of(from)
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd lowest:51")
	if ws == null or not ws.systems_weather_enabled:
		return 1.0
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd lowest:53")
	var lo := INF
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd lowest:54")
	for se: String in ["spring", "summer", "autumn", "winter"]:
		lo = minf(lo, float((_table(se) as Dictionary).get(id, 1.0)))
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd lowest:56")
	return maxf(0.5, 1.0 + (lo - 1.0) * ws.knob_consequences)


## How much of the cold his clothes keep off (NeedsSim insulation), from the warmth of each worn piece as the pack shows
## it. Never less than anyone had before clothes counted.
static func insulation(session: Object, slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var gear := PlayerGear.of(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd insulation:63")
	if gear == null or not gear.active():
		return 0.15
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd insulation:65")
	var sum := 0
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd insulation:66")
	for where: String in WornLook.ORDER:
		var it := gear.worn(where)
		if it != null:
			sum += int(GearCatalog.wear_row(it.base_id).get("warmth", 0))
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd insulation:70")
	var c: Dictionary = _table("clothes")
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd insulation:71")
	return clampf(float(c.get("base", 0.0)) + float(c.get("per_warmth", 0.05)) * float(sum), 0.15, float(c.get("most", 0.6)))


## The word a new season is told with.
static func told(from: Variant) -> String:
	var zzt := Time.get_ticks_usec()
	var se := season(from)
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd told:77")
	return ValleyRoadTravel.word("season_" + se) if se != "" else ""


## Belorgard's feast today by the town's own rhythm ("" when there is none).
static func feast(host: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var tl := ValleyLife.of(host).provider("townlife") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd feast:83")
	if tl == null or not tl.has_method(&"rhythm_at"):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd feast:85")
	var rh: Dictionary = tl.call(&"rhythm_at", host, TownLife.VALLEY_SID)
	zzt = LoadTrace.zz(zzt, "valley_we_seasons.gd feast:86")
	return String(rh.get("feast_name", "")) if String(rh.get("feast", "")) != "" else ""
