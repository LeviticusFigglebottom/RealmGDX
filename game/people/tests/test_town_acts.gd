extends SceneTree
## People act on the crisis their town feels (docs/VISION.md section 2.1): TownPressure's reason tokens
## (PersonStore.town_reasons) shift what people do, in both of the valley's schedules.
##   TA1  Belorgard's PersonStore (ValleyPeople, the inn-evening scoring of people/data/activities.json, `town` and
##        `town_only`): a week of each reason against the calm town; person-hours per activity move the right way
##        (siege: home up, the Flagon thins; fire and ruins: out at the burned place; famine and hunger: quarrels;
##        plenty: the Flagon fills)
##   TA2  the drawn residents (ResidentScheduleTable `town_acts` in data/ai/belorgard_residents.json): minutes per
##        zone and activity over an ordinary and a market day move the right way (siege: the market thins and people
##        stay in; fire: a crowd at the burning home; ruins: rebuilding it; famine and hunger: a queue at the granary
##        and quarrels on the square; plenty: the market fills by day, the Flagon's tables of an evening); the watch
##        keeps its posts
##   TA3  a calm town is unchanged: the store's schedules hour by hour match the same week scored with the town
##        terms stripped from the data; the table's plans match the base schedule minute by minute, and reasons no
##        rule names (war, unrest, want) change nothing
##   TA4  town_acts data is sound: reasons are TownPressure tokens, zones, activities and anchors exist
##   TA6  every activity a rule moves people into has ambient lines of its own (data/ai/ambient_barks.json)
##   TA7  hard times never empty the market: one keeper minds a stall (a first morning's errand is bought there)
##   TA5  planted faults: the town weights zeroed (store), the shares zeroed (table) and a rule naming an unknown
##        activity are each caught by the same judges
## Prints the measured shifts (the note for docs/WORLD_VITALITY.md).
##   godot --headless --path game --script res://people/tests/test_town_acts.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const SEED := 4242
const START := 120 * 1440 + 12 * 60
const DAYS := 7
const STEP_MIN := 10
const ROWS := {
	"siege": {"besieged": true},
	"famine": {"famine": true},
	"plague": {"plague": true},
	"fire": {"fire": true},
	"ruins": {"ruined": 2},
	"hunger": {"food_security": 0.3},
	"plenty": {"prosperity": 0.9},
}
const ORDER := ["siege", "famine", "plague", "fire", "ruins", "hunger", "plenty"]
const TOKENS := ["siege", "famine", "plague", "fire", "ruins", "war", "hunger", "unrest", "want", "plenty"]
## Reason tokens the valley adds to TownPressure's (not loosened: each is a real token with its own source).
## ValleySiegeLook.SHUT_TOKEN: lane N item 26, while a siege shuts the market (the keepers stay in).
## weather_wet, weather_hard: cloud WE, the sky's own tokens (ResidentScheduleTable.sky_turned, set by WeWeatherLife).
## sick, sick_in: cloud WE, one person's own (ResidentScheduleTable.sick, lent by ValleySickness).
const VALLEY_TOKENS := [ValleySiegeLook.SHUT_TOKEN, "weather_wet", "weather_hard", ResidentScheduleTable.SICK, ResidentScheduleTable.SICK_IN]

var u: Object


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	u = U.new("town_acts")
	# The reason tokens come from TownPressure itself, one cause per row.
	var reasons := {}
	for r: String in ORDER:
		reasons[r] = (TownPressure.from_settlement(ROWS[r], false).reasons as Array)
		u.check(reasons[r] == [r], "TownPressure names %s for its row" % r, str(reasons[r]))
	_store_part(reasons)
	_table_part(reasons)
	var none := _empty_markets(true)
	u.check(none.is_empty(), "TA7: in forty worlds, through siege, famine, fire and hunger, somebody minds a stall from eight to four", str(none))
	var planted := _empty_markets(false)
	u.check(not planted.is_empty(), "TA7: planted fault (nobody is kept back) is caught", str(planted.slice(0, 6)))
	quit(u.finish())


## "seed reason hour" where nobody stands behind any counter (`kept`: with the rules' `not_keys`, or without them).
func _empty_markets(kept: bool) -> Array:
	var bad: Array = []
	for sd in range(1, 41):
		var t := ResidentScheduleTable.new(sd, true)
		if not kept:
			t.set(&"_town_rules", (t.get(&"_town_rules") as Array).map(func(r: Dictionary) -> Dictionary:
				var c := r.duplicate()
				c.erase("not_keys")
				return c))
		for why: String in ["siege", "famine", "fire", "hunger"]:
			t.town_reasons = [why]
			for m in range(8 * 60, 16 * 60, 60):
				if not (t.get(&"people") as Array).any(func(p: Dictionary) -> bool: return String((t.at_person(p, m, false) as Dictionary).get("activity", "")) == "stall_front"):
					bad.append("%d %s %02d:00" % [sd, why, m / 60])
	return bad


# ------------------------------------------------------------------ the store (inn-evening scoring)

static func _strip_town(acts: Array) -> Array:
	var out: Array = []
	for a_v: Variant in acts:
		var a := (a_v as Dictionary).duplicate(true)
		if a.has("town_only"):
			continue
		a.erase("town")
		out.append(a)
	return out


static func _zero_town(acts: Array) -> Array:
	var out: Array = (acts as Array).duplicate(true)
	for a: Dictionary in out:
		var tw: Dictionary = a.get("town", {})
		for k: String in tw.keys():
			tw[k] = 0
	return out


## A week of Belorgard's people feeling `reasons`; person-hours per activity, and the trace (id:activity per hour).
func _store_week(reasons: Array, acts: Variant = null) -> Dictionary:
	var s: Object = ValleyPeople.build(SEED, START)
	if acts != null:
		s.activities = acts
	s.town_reasons = reasons.duplicate()
	var ids: Array = s.persons.keys()
	ids.sort()
	var hours := {}
	var trace := PackedStringArray()
	var total := 0
	for h in DAYS * 24:
		s.advance_to(START + (h + 1) * 60)
		for id: int in ids:
			if (int(s.persons[id].flags) & E.P_ALIVE) == 0:
				continue
			var act := String((s.schedule.get(id, {}) as Dictionary).get("activity", ""))
			hours[act] = int(hours.get(act, 0)) + 1
			total += 1
			trace.append("%d:%s" % [id, act])
	return {"hours": hours, "total": total, "trace": trace}


static func _pct(run: Dictionary, acts: Array) -> float:
	var n := 0
	for a: String in acts:
		n += int((run.hours as Dictionary).get(a, 0))
	return 100.0 * float(n) / maxf(1.0, float(run.total))


const FLAGON := ["drink", "talk", "dice", "strum"]


## The store's expectations for one reason: a list of what failed (empty = the shift is there).
static func _judge_store(reason: String, calm: Dictionary, run: Dictionary) -> Array:
	var bad: Array = []
	var d_home := _pct(run, ["go_home"]) - _pct(calm, ["go_home"])
	var d_flagon := _pct(run, FLAGON) - _pct(calm, FLAGON)
	match reason:
		"siege":
			if d_home < 8.0:
				bad.append("home +%.1f pts < 8" % d_home)
			if d_flagon > -8.0:
				bad.append("Flagon %.1f pts > -8" % d_flagon)
		"plague":
			if d_home < 5.0:
				bad.append("home +%.1f pts < 5" % d_home)
			if d_flagon > -5.0:
				bad.append("Flagon %.1f pts > -5" % d_flagon)
		"fire":
			if d_home < 6.0:
				bad.append("away (at the fire) +%.1f pts < 6" % d_home)
			if _pct(run, ["drink"]) >= _pct(calm, ["drink"]):
				bad.append("drink not down")
		"ruins":
			if d_home < 3.0:
				bad.append("away (at the ruin) +%.1f pts < 3" % d_home)
		"famine", "hunger":
			if _pct(calm, ["quarrel"]) != 0.0:
				bad.append("the calm town quarrels")
			if _pct(run, ["quarrel"]) < (4.0 if reason == "famine" else 2.0):
				bad.append("quarrel %.1f%% too low" % _pct(run, ["quarrel"]))
			if _pct(run, ["dice"]) >= _pct(calm, ["dice"]):
				bad.append("dice not down")
		"plenty":
			if d_flagon < 4.0:
				bad.append("Flagon +%.1f pts < 4" % d_flagon)
			if d_home > -3.0:
				bad.append("home %.1f pts > -3" % d_home)
	return bad


func _store_part(reasons: Dictionary) -> void:
	var calm := _store_week([])
	var base_acts: Array = ValleyPeople.build(SEED, START).activities
	var stripped := _store_week([], _strip_town(base_acts))
	u.check(calm.trace == stripped.trace and calm.trace.size() > 0,
		"TA3: the calm town's schedules match the week scored without the town terms, hour by hour", "%d person-hours" % calm.trace.size())
	var nothing := _store_week(["war", "unrest", "want"])
	u.check(nothing.trace == calm.trace, "TA3: reasons no activity names (war, unrest, want) change no schedule")
	var acts_all := ["go_home", "sleep", "drink", "talk", "dice", "strum", "quarrel", "serve", "patrol", "watch"]
	print("NOTE store person-hours %% over %d days (calm): %s" % [DAYS, _row(calm, acts_all)])
	var zeroed := _zero_town(base_acts)
	for r: String in ORDER:
		var run := _store_week(reasons[r])
		print("NOTE store %-6s %s" % [r, _delta_row(calm, run, acts_all)])
		var bad := _judge_store(r, calm, run)
		u.check(bad.is_empty(), "TA1: %s shifts the people's evening" % r, str(bad))
		# TA5: the same judge on the same reason with every town weight zeroed must fail.
		var fault := _store_week(reasons[r], zeroed)
		var fbad := _judge_store(r, calm, fault)
		u.check(not fbad.is_empty(), "TA5: planted fault (%s, town weights zeroed) is caught" % r, str(fbad))


static func _row(run: Dictionary, acts: Array) -> String:
	var parts := PackedStringArray()
	for a: String in acts:
		parts.append("%s %.1f" % [a, _pct(run, [a])])
	return ", ".join(parts)


static func _delta_row(calm: Dictionary, run: Dictionary, acts: Array) -> String:
	var parts := PackedStringArray()
	for a: String in acts:
		var d := _pct(run, [a]) - _pct(calm, [a])
		if absf(d) >= 0.05:
			parts.append("%s %+.1f" % [a, d])
	return ", ".join(parts)


# ------------------------------------------------------------------ the drawn residents (ResidentScheduleTable)

## Minutes per "zone/activity" (and per zone, per activity) over an ordinary and a market day; guards' plans apart.
static func _table_day(t: ResidentScheduleTable) -> Dictionary:
	var by_act := {}
	var by_zone := {}
	var guards := PackedStringArray()
	var trace := PackedStringArray()
	for market: bool in [false, true]:
		for m in range(0, 1440, STEP_MIN):
			for p: Dictionary in t.people:
				var plan := t.at_person(p, m, market)
				var act := String(plan.get("activity", ""))
				var zone := String(plan.get("zone", ""))
				by_act[act] = int(by_act.get(act, 0)) + STEP_MIN
				by_zone[zone] = int(by_zone.get(zone, 0)) + STEP_MIN
				trace.append("%s@%d:%s/%s" % [String(p["key"]), m, zone, act])
				if String(p.get("role", "")) == "guard":
					guards.append("%s@%d:%s/%s" % [String(p["key"]), m, zone, act])
	return {"act": by_act, "zone": by_zone, "guards": guards, "trace": trace}


static func _min(run: Dictionary, kind: String, key: String) -> int:
	return int((run[kind] as Dictionary).get(key, 0))


static func _judge_table(reason: String, calm: Dictionary, run: Dictionary) -> Array:
	var bad: Array = []
	if run.guards != calm.guards:      # the watch (not_roles guard) is never moved
		bad.append("the watch left its posts")
	match reason:
		"siege":
			if _min(run, "zone", "market") * 10 > _min(calm, "zone", "market") * 6:
				bad.append("market %d of %d min: not thinned below 60%%" % [_min(run, "zone", "market"), _min(calm, "zone", "market")])
			if _min(run, "act", "at_home") < _min(calm, "act", "at_home") + 600:
				bad.append("at home +%d min < 600" % (_min(run, "act", "at_home") - _min(calm, "act", "at_home")))
		"plague":
			if _min(run, "act", "stall_front") > _min(calm, "act", "stall_front") - 300 or _min(run, "act", "stall_front") < 600:
				bad.append("stall_front %d min of %d" % [_min(run, "act", "stall_front"), _min(calm, "act", "stall_front")])
			if _min(run, "act", "at_home") < _min(calm, "act", "at_home") + 600:
				bad.append("at home +%d min < 600" % (_min(run, "act", "at_home") - _min(calm, "act", "at_home")))
		"fire":
			if _min(run, "act", "fire_watch") < 600:
				bad.append("fire_watch %d min < 600" % _min(run, "act", "fire_watch"))
		"ruins":
			if _min(run, "act", "rebuilding") < 600:
				bad.append("rebuilding %d min < 600" % _min(run, "act", "rebuilding"))
		"famine", "hunger":
			var q := 600 if reason == "famine" else 300
			if _min(run, "act", "queuing") < q:
				bad.append("queuing %d min < %d" % [_min(run, "act", "queuing"), q])
			if _min(run, "act", "quarrelling") < q / 3:
				bad.append("quarrelling %d min < %d" % [_min(run, "act", "quarrelling"), q / 3])
		"plenty":
			if _min(run, "act", "seated_drinking") < _min(calm, "act", "seated_drinking") + 600:
				bad.append("Flagon tables +%d min < 600" % (_min(run, "act", "seated_drinking") - _min(calm, "act", "seated_drinking")))
			if _min(run, "act", "browsing") < _min(calm, "act", "browsing") + 300:
				bad.append("browsing +%d min < 300" % (_min(run, "act", "browsing") - _min(calm, "act", "browsing")))
	return bad


## TA4: the town_acts rules against the places data; a list of problems.
static func _check_rules(rules: Array, places: BelorgardPlaces, ruin_lot: String) -> Array:
	var bad: Array = []
	for i in rules.size():
		var r := rules[i] as Dictionary
		if not (String(r.get("reason", "")) in TOKENS or String(r.get("reason", "")) in VALLEY_TOKENS):
			bad.append("rule %d: reason %s is no TownPressure token" % [i, r.get("reason", "")])
		var act := String(r.get("activity", ""))
		var zone := String(r.get("zone", ""))
		if not places.activities.has(act):
			bad.append("rule %d: unknown activity %s" % [i, act])
		elif zone != "homes" and not places.zones.has(zone):
			bad.append("rule %d: unknown zone %s" % [i, zone])
		else:
			var ad: Dictionary = places.activities[act]
			var an := String(ad.get("anchor", ""))
			if an == "ruin" and (not bool(r.get("at_ruin", false)) or not places.homes.has(ruin_lot)):
				bad.append("rule %d: %s gathers at a ruin the rule does not name" % [i, act])
			elif an != "" and an != "ruin" and an != "home_door" and an != "home_seat" and not places.has_anchor(zone, an):
				bad.append("rule %d: %s has no %s anchor in %s" % [i, act, an, zone])
		for w: Variant in (r.get("when", []) as Array):
			if not places.activities.has(String(w)):
				bad.append("rule %d: `when` names unknown activity %s" % [i, w])
		if int(r.get("share_pm", 0)) <= 0 or int(r.get("share_pm", 0)) > 1000:
			bad.append("rule %d: share_pm out of 1..1000" % i)
	return bad


## The town_acts activities with no ambient lines of their own (AmbientBarkGate.pick_line would fall back to the
## hour's greeting).
static func _mute_activities(rules: Array, by_activity: Dictionary, places: Object) -> Array:
	var out: Array = []
	var acts: Dictionary = places.get(&"activities")
	for r: Dictionary in rules:
		var act := String(r.get("activity", ""))
		if bool((acts.get(act, {}) as Dictionary).get("indoors", false)):
			continue   # indoors nobody is heard from the street
		if act != "" and (by_activity.get(act, []) as Array).is_empty() and not (act in out):
			out.append(act)
	out.sort()
	return out


func _table_part(reasons: Dictionary) -> void:
	var places := BelorgardPlaces.new()
	places.setup(null)
	var t := ResidentScheduleTable.new(SEED, true)
	var rules: Array = t.get(&"_town_rules")
	var ruin_lot := String(t.get(&"_ruin_lot"))
	var rbad := _check_rules(rules, places, ruin_lot)
	u.check(rbad.is_empty() and rules.size() >= 6, "TA4: %d town_acts rules name real tokens, zones, activities and anchors" % rules.size(), str(rbad))
	var broken: Array = rules.duplicate(true)
	(broken[0] as Dictionary)["activity"] = "no_such_activity"
	u.check(not _check_rules(broken, places, ruin_lot).is_empty(), "TA5: planted fault (a rule naming an unknown activity) is caught")
	var barks: Dictionary = (DataRoot.load_json("ai/ambient_barks.json") as Dictionary).get("by_activity", {})
	var mute := _mute_activities(rules, barks, places)
	u.check(mute.is_empty(), "TA6: every crisis activity has lines of its own (no 'Good morning' in a famine queue)", str(mute))
	var fewer := barks.duplicate()
	fewer.erase("queuing")
	u.check(_mute_activities(rules, fewer, places) == ["queuing"], "TA6: planted fault (the queue's lines removed) is caught", str(_mute_activities(rules, fewer, places)))

	var calm := _table_day(t)
	var same := true
	for market: bool in [false, true]:
		for m in range(0, 1440, STEP_MIN):
			for p: Dictionary in t.people:
				if t.at_person(p, m, market) != t.at(String(p["row_key"]), m, market, int(p.get("shift_min", 0))):
					same = false
	u.check(same, "TA3: a calm town's drawn residents keep the base schedule minute by minute")
	t.town_reasons = ["war", "unrest", "want"]
	u.check(_table_day(t).trace == calm.trace, "TA3: reasons no rule names (war, unrest, want) move nobody")

	var acts_all := ["at_home", "browsing", "stall_front", "seated_drinking", "fire_watch", "rebuilding", "queuing", "quarrelling"]
	var zones_all := ["market", "homes", "granary", "inn_tables", "well"]
	print("NOTE residents minutes over an ordinary + a market day (calm): %s | %s" % [_mins(calm, "act", acts_all), _mins(calm, "zone", zones_all)])
	for r: String in ORDER:
		t.town_reasons = (reasons[r] as Array).duplicate()
		var run := _table_day(t)
		print("NOTE residents %-6s %s | %s" % [r, _dmins(calm, run, "act", acts_all), _dmins(calm, run, "zone", zones_all)])
		var bad := _judge_table(r, calm, run)
		u.check(bad.is_empty(), "TA2: %s moves the drawn residents" % r, str(bad))
		# TA5: every share zeroed, the same judge must fail.
		var keep: Array = t.get(&"_town_rules")
		var zeroed: Array = keep.duplicate(true)
		for z: Dictionary in zeroed:
			z["share_pm"] = 0
		t.set(&"_town_rules", zeroed)
		var fbad := _judge_table(r, calm, _table_day(t))
		t.set(&"_town_rules", keep)
		u.check(not fbad.is_empty(), "TA5: planted fault (%s, town_acts shares zeroed) is caught" % r, str(fbad))
	t.town_reasons = []


static func _mins(run: Dictionary, kind: String, keys: Array) -> String:
	var parts := PackedStringArray()
	for k: String in keys:
		parts.append("%s %d" % [k, _min(run, kind, k)])
	return ", ".join(parts)


static func _dmins(calm: Dictionary, run: Dictionary, kind: String, keys: Array) -> String:
	var parts := PackedStringArray()
	for k: String in keys:
		var d := _min(run, kind, k) - _min(calm, kind, k)
		if d != 0:
			parts.append("%s %+d" % [k, d])
	return ", ".join(parts)
