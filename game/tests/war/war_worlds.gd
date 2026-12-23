extends RefCounted
## The worlds the walked wars need (cloud U). A history changes whenever somebody makes it better, and a pinned seed then stands in
## another world: on 2026-12-23 the default past grew from 5 years to 100 and a dozen journeys failed with nothing wrong in the game.
## So a journey says what it needs (a crown that can win the war it begins, a town at peace) and the first world that has it is taken.
## Worlds are grown here exactly as New Journey grows them (JourneyKnobs), without the menu.

const Knobs := preload("res://core/journey_knobs.gd")
const DEFAULT := "old_empire"


## The Chronicle a New Journey of `preset`, `seed_val` and way `way` (experiences.json id) opens on.
static func grow(preset: String, seed_val: int, way := "ruler", wait := true) -> Object:
	var m := M6SchemaConfig.new()
	m.load_all()
	m.apply_preset(preset if preset != "" else DEFAULT)
	m.active_seed = seed_val
	var rules: Dictionary = JourneyExperiences.find(way).get("rules", {})
	for k: String in rules:
		m.set_knob(k, rules[k])
	var ch := _born(m, preset if preset != "" else DEFAULT, seed_val)
	if not wait:                             # "A Land at War" seeks its war by WarStart instead
		return ch
	var war: Dictionary = Knobs.wait_for_war(ch, m)
	if int(war.tick) > 0 and int(war.tick) < int(ch.call(&"get_tick")):
		ch = _born(m, preset if preset != "" else DEFAULT, seed_val)
		ch.call(&"run_to_tick", int(war.tick))
	return ch


static func _born(m: M6SchemaConfig, preset: String, seed_val: int) -> Object:
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create_with", DataRoot.preset_path(preset), seed_val, DataRoot.schema_path(), m.build_chronicle_sets())
	ch.call(&"run_years", Knobs.prologue_years(m))
	return ch


## To the day and hour a journey that begins in town `sid` opens on: a few days before the next holiday there, up to a season after
## the menu's world (JourneyStart.opening_start; a land at war opens on the day itself).
static func open(ch: Object, sid: int, at_war := false) -> Object:
	const Start := preload("res://scenes/valley/journey_start.gd")
	var at: Dictionary = Start.opening_start(int(ch.call(&"get_tick")), Knobs._culture_of(ch, sid), 0 if at_war else Start.DEFAULT_NEAR_HOLIDAY_DAYS)
	ch.call(&"run_to_tick", int(at["tick"]))
	return ch


## The first seed (`first`, then 1 to 20) whose crown `crown` (CrownPicker's row) fits `fits` (Chronicle, row). 0: none.
static func crown_where(preset: String, crown: String, fits: Callable, first := 11) -> int:
	for sd: int in [first] + range(1, 21):
		var ch := grow(preset, sd)
		for r: Dictionary in CrownPicker.pick(ch).rows:
			if String(r.id) == crown and bool(fits.call(open(ch, int(r.get("seat", 0))), r)):
				print("  the world: %s, seed %d (%s)" % [preset if preset != "" else DEFAULT, sd, crown])
				return sd
	return 0


## The first seed whose town a newcomer begins in (the largest) fits `fits` (Chronicle, get_settlements row). 0: none.
static func town_where(preset: String, way: String, fits: Callable, first := 11) -> int:
	for sd: int in [first] + range(1, 21):
		var ch := grow(preset, sd, way)
		var town := int(Knobs.first_town(ch).get("id", 0))
		open(ch, town, way == "war")
		var row: Array = (ch.call(&"get_settlements") as Array).filter(func(t: Dictionary) -> bool: return int(t.id) == town)
		if not row.is_empty() and bool(fits.call(ch, row[0])):
			print("  the world: %s, seed %d (a newcomer)" % [preset if preset != "" else DEFAULT, sd])
			return sd
	return 0


# ------------------------------------------------------------------ what a journey may need

## What the crown of `r` could declare, the most men first.
static func targets(ch: Object, r: Dictionary) -> Array:
	var ts: Array = ch.call(&"war_targets", int(r.ruler))
	ts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.enemy_levy) > int(b.enemy_levy))
	return ts


static func realm_of(ch: Object, r: Dictionary) -> Dictionary:
	for q: Dictionary in ch.call(&"get_realms"):
		if int(q.get("leader", 0)) == int(r.ruler) and bool(q.get("alive", false)):
			return q
	return {}


static func in_peace(ch: Object, r: Dictionary) -> bool:
	return int(realm_of(ch, r).get("wars", 1)) == 0


## At peace, and every neighbour he could make war on is well under his own host and at peace: the war he begins is one he wins.
static func can_win(ch: Object, r: Dictionary) -> bool:
	var ts := targets(ch, r).filter(func(t: Dictionary) -> bool: return bool(t.ok))
	return in_peace(ch, r) and not ts.is_empty() and ts.all(func(t: Dictionary) -> bool:
		return int(t.levy) * 2 >= int(t.enemy_levy) * 3 and _peaceful(ch, int(t.realm)))


## At peace, and the strongest neighbour well over his own: the war he begins on it is one he loses.
static func will_lose(ch: Object, r: Dictionary) -> bool:
	var ts := targets(ch, r)
	return in_peace(ch, r) and not ts.is_empty() and bool(ts[0].ok) and int(ts[0].enemy_levy) * 2 >= int(ts[0].levy) * 3 and _peaceful(ch, int(ts[0].realm))


## He is at peace, and in a league of small realms against a great one they could be called out by.
static func leagued(ch: Object, r: Dictionary) -> bool:
	return in_peace(ch, r) and targets(ch, r).any(func(t: Dictionary) -> bool: return not (t.get("league", []) as Array).is_empty() and bool(t.ok) and _peaceful(ch, int(t.realm)))


static func _peaceful(ch: Object, realm: int) -> bool:
	for q: Dictionary in ch.call(&"get_realms"):
		if int(q.id) == realm:
			return int(q.get("wars", 0)) == 0
	return false


## Quiet, and quiet still a fortnight on.
static func long_quiet(ch: Object, t: Dictionary) -> bool:
	if not all_quiet(ch, t):
		return false
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 14 * 1440)
	return all_quiet(ch, t)


## What WarStart.seek asks of M6WatchMode.
class Watch:
	extends RefCounted
	var ch: Object = null

	func step_days(days: int) -> void:
		ch.call(&"advance_days", days)


## A land at war ("A Land at War", its own realm) whose town stands aside: the nearest war there is other realms', their hosts face
## to face in the field. The seed, 0 for none.
static func field_of_others(first := 2) -> int:
	for sd: int in [first] + range(1, 21):
		var w := Watch.new()
		w.ch = grow("shattered_provinces", sd, "war", false)
		var sid := int(WarStart.seek(w)["town"])
		if sid == 0:
			continue
		open(w.ch, sid, true)
		var reader := WarStart.Reader.new()
		reader.session.chronicle = w.ch
		reader.session.active_settlement_id = sid
		var service := ValleyService.new()
		service.host = reader
		var bs := service.banners()
		service.free()
		reader.free()
		if bs.size() < 2 or int(bs[0].enemy) != 0:
			continue
		var called: Array = bs.filter(func(b: Dictionary) -> bool: return ValleyService.calls_to(b) != "")
		if not called.is_empty() and called.all(func(b: Dictionary) -> bool: return ValleyService.calls_to(b) == "field"):
			print("  the world: shattered_provinces, seed %d (two hosts in the field, neither the town's)" % sd)
			return sd
	return 0


## The realm of town `t` is at peace, and so is every realm: no drum can call a company from there.
static func all_quiet(ch: Object, t: Dictionary) -> bool:
	return int(t.get("owner", 0)) != 0 and (ch.call(&"get_realms") as Array).all(func(q: Dictionary) -> bool: return not bool(q.get("alive", false)) or int(q.get("wars", 0)) == 0)
