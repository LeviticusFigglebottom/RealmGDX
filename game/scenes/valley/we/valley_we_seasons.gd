class_name ValleyWeSeasons
extends RefCounted
## The seasons in the hand (cloud WE; docs/cloud/we/roads.md, numbers in data/world/weather_acts.json `season`): what the
## stalls ask in each, and how warm he is dressed. The season is the calendar's own (WeatherClimateSim). Pure reads.
## A season moves what a thing is worth, for buying and selling alike, so no stall ever pays more than it asks.


static func season(from: Variant) -> String:
	var ws := WeatherActs.sim_of(from)
	return ws.season.to_lower() if ws != null else ""


static func _table(key: String) -> Dictionary:
	return (WeatherActs.rules().get("season", {}) as Dictionary).get(key, {})


## What `good` is worth now against its price over the year (1.0), by the knob weather.consequences.
static func worth(from: Variant, good: String) -> float:
	var ws := WeatherActs.sim_of(from)
	if ws == null or not ws.systems_weather_enabled:
		return 1.0
	var v := float((_table(season(ws)) as Dictionary).get(good, 1.0))
	return maxf(0.5, 1.0 + (v - 1.0) * ws.knob_consequences)


## The same for a thing on a stall: a warm garment, fruit, salted meat; 1.0 for all else.
static func worth_of(from: Variant, it: ItemModel) -> float:
	return worth(from, _row_of(it))


static func _row_of(it: ItemModel) -> String:
	if int(GearCatalog.wear_row(it.base_id).get("warmth", 0)) >= int(WeatherActs.rules().get("season", {}).get("warm_from", 2)):
		return "warm_clothes"
	return it.base_id.trim_prefix("kit.")


## What a keeper reckons it at when HE buys it. He knows it was cheap at its season: his price rises only so far that a
## thing bought at its cheapest and laid by never sells for more than nine tenths of what it cost (`asks`, `pays`: his
## own rates). Nobody lives by a loft full of apples.
static func worth_paid(from: Variant, id: String, asks: float, pays: float) -> float:
	return minf(worth(from, id), lowest(from, id) * asks / maxf(pays, 0.01) * 0.9)


static func paid_for(from: Variant, it: ItemModel, asks: float, pays: float) -> float:
	return worth_paid(from, _row_of(it), asks, pays)


## The least it is worth in any season of the year.
static func lowest(from: Variant, id: String) -> float:
	var ws := WeatherActs.sim_of(from)
	if ws == null or not ws.systems_weather_enabled:
		return 1.0
	var lo := INF
	for se: String in ["spring", "summer", "autumn", "winter"]:
		lo = minf(lo, float((_table(se) as Dictionary).get(id, 1.0)))
	return maxf(0.5, 1.0 + (lo - 1.0) * ws.knob_consequences)


## How much of the cold his clothes keep off (NeedsSim insulation), from the warmth of each worn piece as the pack shows
## it. Never less than anyone had before clothes counted.
static func insulation(session: Object, slot: int) -> float:
	var gear := PlayerGear.of(session, slot)
	if gear == null or not gear.active():
		return 0.15
	var sum := 0
	for where: String in WornLook.ORDER:
		var it := gear.worn(where)
		if it != null:
			sum += int(GearCatalog.wear_row(it.base_id).get("warmth", 0))
	var c: Dictionary = _table("clothes")
	return clampf(float(c.get("base", 0.0)) + float(c.get("per_warmth", 0.05)) * float(sum), 0.15, float(c.get("most", 0.6)))


## The word a new season is told with.
static func told(from: Variant) -> String:
	var se := season(from)
	return ValleyRoadTravel.word("season_" + se) if se != "" else ""


## Belorgard's feast today by the town's own rhythm ("" when there is none).
static func feast(host: Node) -> String:
	var tl := ValleyLife.of(host).provider("townlife") if host != null else null
	if tl == null or not tl.has_method(&"rhythm_at"):
		return ""
	var rh: Dictionary = tl.call(&"rhythm_at", host, TownLife.VALLEY_SID)
	return String(rh.get("feast_name", "")) if String(rh.get("feast", "")) != "" else ""
