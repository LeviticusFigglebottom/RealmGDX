class_name WarStart
extends RefCounted
## "A Land at War" begins in a war in every realm of the settings (docs/cloud/u/PRESETS.md). The preset's own years often end in
## peace: few realms, bound by marriage. So the history of such a journey runs on, a month at a time, until some town's
## recruiting serjeant has a banner whose company would be called out now, and the journey begins in that town. A town of a
## realm that is itself at war comes before one where a neighbour's serjeant recruits for his own war (13 of the seeds 1 to 14 began in a
## realm at peace beside a war, though in each of them a realm with towns was fighting in that very month): only there are the levy's
## muster, the host and the messenger his own. Among these the largest town.
## Read by ValleyService's own rules (banners_of, calls_to). Nothing here draws a number: the same seed, realm and rules
## give the same month and town.

const MONTH_DAYS := 30
const LOOK_AT_MIN := 14 * 60          # the world is looked at in the hour before a journey opens (15:00): at midnight, two hosts
                                      # still a day's march apart would be a battle fought before the player arrives
const MONTHS_CAP := 240                # twenty years: a world that has no war by then has none to give
const MIN_PEOPLE := CrownPicker.MIN_PEOPLE


## The planted fault (tests): true takes the largest town with any banner, as it was.
static var planted_any := false


class Reader:
	extends Node
	var session: World = World.new()
	var local_slot := 0


class World:
	extends RefCounted
	var chronicle: Object = null
	var active_settlement_id := 0


## The town to begin in, as the world stands: the largest whose serjeant has a company to call out. 0: none.
static func town(ch: Object) -> int:
	if not (ch.call(&"get_realms") as Array).any(func(r: Dictionary) -> bool: return bool(r.get("alive", false)) and int(r.get("army", 0)) != 0 and not Array(r.get("enemies", [])).is_empty()):
		return 0
	var reader := Reader.new()
	reader.session.chronicle = ch
	var service := ValleyService.new()
	service.host = reader
	var w := service._read()
	var towns: Array = (w.towns as Dictionary).values().filter(func(t: Dictionary) -> bool: return int(t.get("population", 0)) >= MIN_PEOPLE and int(t.get("owner", 0)) != 0)
	towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.population) > int(b.population) or (int(a.population) == int(b.population) and int(a.id) < int(b.id)))
	var found := 0
	for own: bool in [not planted_any, false]:
		for t: Dictionary in towns:
			w["sid"] = int(t.id)
			w["here"] = int(t.owner)
			w["town"] = t
			var banners := [service.war_of(w, int(t.owner))] if own else service.banners_of(w)
			if found == 0 and banners.any(func(b: Dictionary) -> bool: return ValleyService.calls_to(b) != ""):
				found = int(t.id)
	service.free()
	reader.free()
	return found


## Runs `watch` (M6WatchMode) on until there is such a town. {town, months}: town 0 when MONTHS_CAP months brought none.
static func seek(watch: Object) -> Dictionary:
	var ch: Object = watch.get(&"ch")
	var now := int(ch.call(&"get_tick"))
	ch.call(&"run_to_tick", now - posmod(now, 1440) + LOOK_AT_MIN + (0 if posmod(now, 1440) <= LOOK_AT_MIN else 1440))
	for month in MONTHS_CAP + 1:
		var at := town(ch)
		if at != 0:
			return {"town": at, "months": month}
		watch.call(&"step_days", MONTH_DAYS)
	return {"town": 0, "months": MONTHS_CAP}
