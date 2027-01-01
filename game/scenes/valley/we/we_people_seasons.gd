class_name WePeopleSeasons
extends RefCounted
## How each people lives its year (cloud WE; docs/cloud/we/peoples_seasons.md): what they eat, wear, fear and feast in each season, and
## what they say of the weather. Words and wares: data/themes/<theme>/cultures/_seasons.json, the only place that names a people.
##   TALK   "What will the weather do?": after the answer one line of it, each once a day (WeWeatherLife.talk_choice)
##   SHOPS  a dish and a garment sold in that season alone (TownModel.rows_of; TownLife.state_of says which season it is)
##   FAIR   the name of a season's fair where the people has no feast of its own to hold it on (TownFair.season_name)
## The season is the calendar's own (ValleyWeSeasons.season). Pure reads; a people or a theme without a row has nothing of this.

const SUB := "cultures/_seasons.json"
const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]
const SAID: Array[String] = ["eats", "wears", "fears", "feasts"]
const POOL := "people_season"
const AHEAD_H := 12                     # as far as the weather is foretold (WeWeatherLife.answer)


static func doc() -> Dictionary:
	return ThemeData.table(SUB)


static func row(cid: String, season: String) -> Dictionary:
	return ((doc().get("peoples", {}) as Dictionary).get(cid, {}) as Dictionary).get(season, {}) as Dictionary


## What one of them says of the season: {eats, wears, fears, feasts}, only what is written.
static func said(cid: String, season: String) -> Dictionary:
	var r := row(cid, season)
	var out := {}
	for k: String in SAID:
		if String(r.get(k, "")) != "":
			out[k] = String(r[k])
	return out


## What one of them says of a state of the sky; "" where their land has no word for it.
static func of_weather(cid: String, state: String) -> String:
	return String(row(cid, "weather").get(String((doc().get("weather_of", {}) as Dictionary).get(state, "")), ""))


## The season's ware of `biz` (a dish at a cookshop, a garment at a tailor's) as TownModel's stock rows; [] in any other house, while no
## season is told to it, and in the troubles of not_in. A trader from away sells what he brought.
static func wares(biz: Dictionary, crises: Array = []) -> Array:
	var season := String(biz.get("season", ""))
	if season == "" or bool(biz.get("visiting", false)):
		return []
	var d := doc()
	var cid := String(biz.get("culture", ""))
	var r := row(cid if cid != "" else String(biz.get("season_of", "")), season)
	var out: Array = []
	for what: String in ["dish", "wear"]:
		var not_in: Array = (d.get("not_in", {}) as Dictionary).get(what, []) as Array
		if r.get(what, null) is Dictionary and String(biz.get("kind", "")) in (d.get(what + "_at", []) as Array) and not crises.any(func(c: Variant) -> bool: return c in not_in):
			out.append((r[what] as Dictionary).duplicate(true))
	return out


## Tells `biz` the season it stands in, and the people of a town whose record names none (Belorgard: the session's).
static func tell(session: Object, biz: Dictionary) -> void:
	biz["season"] = ValleyWeSeasons.season(session)
	if String(biz.get("culture", "")) == "" and session != null and session.has_method(&"settlement_culture"):
		biz["season_of"] = String(session.call(&"settlement_culture"))


## What the fair of season `si` (0 spring) is called among them where no feast gives it a name; "" for the name all share.
static func fair(cid: String, si: int) -> String:
	return String(row(cid, SEASONS[clampi(si, 0, 3)]).get("fair", ""))


## The people of the place `talk` is held in.
static func people_of(talk: ResidentTalk, host: Object) -> String:
	if talk is SettlementTalk:
		return String((talk as SettlementTalk)._place_rec().get("culture", ""))
	var s: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	return String((s as Object).call(&"settlement_culture")) if s is Object and is_instance_valid(s) and (s as Object).has_method(&"settlement_culture") else ""


## The line `npc` adds to the weather's answer: of the sky that stands or is coming while that is unsaid, then of the season; "" when he
## has heard all of it today. Without a memory (a bare host) it goes by the day.
static func line(from: Variant, cid: String, npc: int, lm: LineMemory, slot: int) -> String:
	var coming := WeWeatherLife.coming_said(from, AHEAD_H)
	var sky := of_weather(cid, String(coming.get("state", WeatherActs.state(from))))
	var rows: Array = said(cid, ValleyWeSeasons.season(from)).values()
	for pool: Array in [[sky] if sky != "" else [], rows]:
		if pool.is_empty():
			continue
		if lm == null:
			return String(pool[posmod(npc, pool.size())])
		var t := String(lm.pick(slot, POOL, pool, {"speaker": npc, "quiet_when_spent": true}).get("text", ""))
		if t != "":
			return t
	return ""
