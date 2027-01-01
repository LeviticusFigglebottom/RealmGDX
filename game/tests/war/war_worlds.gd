extends RefCounted
## The worlds the walked wars need (cloud U). A history changes whenever somebody makes it better, and a pinned seed then stands in
## another world: on 2026-12-23 the default past grew from 5 years to 100 and a dozen journeys failed with nothing wrong in the game.
## So a journey says what it needs (a crown that can win the war it begins, a town at peace) and the first world that has it is taken.
## Worlds are grown here exactly as New Journey grows them (JourneyKnobs), without the menu.

const Knobs := preload("res://core/journey_knobs.gd")
const DEFAULT := "old_empire"
const WAR_KIND := 6                       # DirectiveDesk.KINDS, "declare_war"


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
	# As WatchMode.start_world makes the menu's, to the last rule: the live cadence, and the peoples of this preset (test_war_worlds_same).
	var tell := CultureRegistry.told(preset, LiveCadence.with_live_sets(m.build_chronicle_sets()), DataRoot.schema_path())
	ch.call(&"create_with", DataRoot.preset_path(preset), seed_val, String(tell["schema"]), tell["sets"])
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
## `joined`: he takes the crown before the days to the opening pass, as the wizard has it, and it opens at once where he would lose it.
static func crown_where(preset: String, crown: String, fits: Callable, first := 11, joined := false) -> int:
	for sd: int in [first] + range(1, 21):
		var ch := grow(preset, sd)
		for r: Dictionary in CrownPicker.pick(ch).rows:
			if String(r.id) == crown and bool(fits.call(open(ch, int(r.get("seat", 0)), joined and _sits_uneasy(ch, r)), r)):
				print("  the world: %s, seed %d (%s)" % [preset if preset != "" else DEFAULT, sd, crown])
				return sd
	return 0


static func _sits_uneasy(ch: Object, r: Dictionary) -> bool:
	ch.call(&"player_join", 0, int(r.get("seat", 0)), int(r.ruler))
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
	const Start := preload("res://scenes/valley/journey_start.gd")
	return not Knobs.holds_until_opening(ch, int(r.get("seat", 0)), int(r.ruler), Start.DEFAULT_NEAR_HOLIDAY_DAYS, DataRoot.schema_path())


## A neighbour's court turns to the crown of `r` before any war does or a league's rider, within `days`. Spends `ch`.
static func embassy_first(ch: Object, r: Dictionary, days := 700) -> bool:
	ch.call(&"player_join", 0, int(r.get("seat", 0)), int(r.ruler))
	for _d in days:
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1440)
		if not (ch.call(&"embassies", int(r.ruler)) as Array).is_empty():
			return in_peace(ch, r) and (ch.call(&"war_calls", int(r.ruler)) as Array).is_empty()
		if not in_peace(ch, r) or not (ch.call(&"war_calls", int(r.ruler)) as Array).is_empty():
			return false
	return false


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


## Somebody plots against the ruler of the newcomer's town, and `days` later still does (town_where; spends `ch`). Worlds' histories change
## with the Chronicle, so the plots' tests ask for their world and name no seed.
static func plotted(ch: Object, row: Dictionary, days := 14) -> bool:
	ch.call(&"player_join", 0, int(row.id), 0)
	var me := 0
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
	for p: Dictionary in ch.call(&"players"):
		me = int(p.get("person", me)) if int(p.get("slot", -1)) == 0 else me
	var plot := int((ch.call(&"plot_state", me) as Dictionary).get("plot", 0))
	if me == 0 or plot == 0:
		return false
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + days * 1440)
	return int((ch.call(&"plot_state", me) as Dictionary).get("plot", 0)) == plot


## The same, with at least four sworn to it: the blow has a fair chance.
static func plotted_well(ch: Object, row: Dictionary) -> bool:
	if not plotted(ch, row):
		return false
	for p: Dictionary in ch.call(&"players"):
		if int(p.get("slot", -1)) == 0:
			return int((ch.call(&"plot_state", int(p.get("person", 0))) as Dictionary).get("members", 0)) >= 4
	return false


## SETUP (S27): every other living realm makes war on the realm of town `sid`, the hosts of its enemies count `men`, and `ch` runs until
## one of them lies before the town (at most `days`). The days it took, -1 when none came.
static func besiege(ch: Object, sid: int, men: int, days := 70, by_small := false) -> int:
	var owner := int(row_of(ch, sid).get("owner", 0))
	for r: Dictionary in ch.call(&"get_realms"):
		if bool(r.get("alive", false)) and int(r.id) != owner and int(r.get("leader", 0)) != 0:
			ch.call(&"debug_declare_war", int(r.id), owner)
	for q in days * 4:
		if by_small:
			small_hosts(ch, owner, men)
		else:
			enemy_hosts(ch, owner, men)
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 360)
		var row := row_of(ch, sid)
		if int(row.get("owner", 0)) != owner:
			return -1
		if bool(row.get("besieged", false)):
			return q / 4
	return -1


## SETUP: every host that is not realm `owner`'s counts `men`.
static func enemy_hosts(ch: Object, owner: int, men: int) -> void:
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) == "army" and int(p.get("owner", 0)) != owner:
			ch.call(&"debug_set_host_troops", int(p.id), men)


## SETUP: of the enemies of `owner` only those of the fewest towns have a host worth the name: they have room to keep a town they take
## (a realm at its land's limit sacks it and goes). `few`: what the others count.
static func small_hosts(ch: Object, owner: int, men: int, few := 40) -> void:
	var towns := {}
	for t: Dictionary in ch.call(&"get_settlements"):
		towns[int(t.owner)] = int(towns.get(int(t.owner), 0)) + 1
	var least := 9999
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) == "army" and int(p.get("owner", 0)) != owner:
			least = mini(least, int(towns.get(int(p.owner), 9999)))
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) == "army" and int(p.get("owner", 0)) != owner:
			ch.call(&"debug_set_host_troops", int(p.id), men if int(towns.get(int(p.owner), 9999)) <= least + 1 else few)


## The most towns a realm of this world keeps (World::towns_allowed); past it a stormed town is sacked and left. Of the peopled towns
## `share` (the preset's politics.max_realm_share).
static func towns_allowed(ch: Object, share: float) -> int:
	var n := (ch.call(&"get_settlements") as Array).filter(func(t: Dictionary) -> bool: return int(t.get("population", 0)) > 0).size()
	return maxi(1, floori(float(n) * share + 0.01))


static func share_of(preset: String) -> float:
	var m := M6SchemaConfig.new()
	m.load_all()
	m.apply_preset(preset)
	return float(m.get_value("politics.max_realm_share"))


## SETUP: of the enemies of `owner` only those who would keep the town have a host worth the name. How many there are.
static func keepers(ch: Object, owner: int, men: int, share: float, few := 40) -> int:
	var towns := {}
	for t: Dictionary in ch.call(&"get_settlements"):
		towns[int(t.owner)] = int(towns.get(int(t.owner), 0)) + 1
	var most := towns_allowed(ch, share)
	var n := 0
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) == "army" and int(p.get("owner", 0)) != owner:
			var room := int(towns.get(int(p.owner), 0)) < most
			n += 1 if room else 0
			ch.call(&"debug_set_host_troops", int(p.id), men if room else few)
	return n


## SETUP: of the enemies of `owner` only the `nth` smallest realm's hosts count `men`, all others `few`.
static func one_host(ch: Object, owner: int, men: int, nth: int, few := 40) -> void:
	var towns := {}
	for t: Dictionary in ch.call(&"get_settlements"):
		towns[int(t.owner)] = int(towns.get(int(t.owner), 0)) + 1
	var armies: Array = (ch.call(&"get_parties") as Array).filter(func(p: Dictionary) -> bool: return String(p.get("kind", "")) == "army" and int(p.get("owner", 0)) != owner)
	var realms: Array = []
	for p: Dictionary in armies:
		if not int(p.owner) in realms:
			realms.append(int(p.owner))
	realms.sort_custom(func(a: int, b: int) -> bool: return [int(towns.get(a, 0)), a] < [int(towns.get(b, 0)), b])
	for p: Dictionary in armies:
		ch.call(&"debug_set_host_troops", int(p.id), men if not realms.is_empty() and int(p.owner) == int(realms[nth % realms.size()]) else few)


static func row_of(ch: Object, sid: int) -> Dictionary:
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t.id) == sid:
			return t
	return {}


## The first seed of `preset` whose largest town, where a newcomer begins, can be besieged so.
static func home_besieged(preset: String, men: int, first := 7) -> int:
	for sd: int in [first] + range(1, 21):
		var ch := grow(preset, sd, "")
		if besiege(ch, int(Knobs.first_town(ch).get("id", 0)), men) >= 0:
			print("  the world: %s, seed %d (his town under siege)" % [preset, sd])
			return sd
	return 0


## The same, with the player joined to it as his journey does, and an enemy with room takes the town within 25 days and keeps it (a realm
## at the limit its land sets sacks a town and goes: cloud PR).
static func home_falls(preset: String, men: int, first := 7) -> int:
	var share := share_of(preset)
	for sd: int in [first] + range(1, 31):
		var ch := grow(preset, sd, "")
		var town := int(Knobs.first_town(ch).get("id", 0))
		open(ch, town)
		ch.call(&"player_join", 0, town, 0)
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
		var owner := int(row_of(ch, town).get("owner", 0))
		if besiege(ch, town, men, 70, true) < 0:
			continue
		for _q in 25 * 4:
			if keepers(ch, owner, men, share) == 0:
				break
			ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 360)
			if int(row_of(ch, town).get("owner", 0)) != owner:
				print("  the world: %s, seed %d (his town besieged, and taken)" % [preset, sd])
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


## Leagued, and when the great one attacks the first of his partners the call to arms reaches him. Spends `ch`.
static func called_to_arms(ch: Object, r: Dictionary) -> bool:
	if not leagued(ch, r):
		return false
	for t: Dictionary in ch.call(&"war_targets", int(r.ruler)):
		if (t.get("league", []) as Array).is_empty():
			continue
		ch.call(&"player_join", 0, int(r.get("seat", 0)), int(r.ruler))
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1)
		ch.call(&"debug_declare_war", int(t.realm), int(t.league[0].realm))
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 2)
		return not (ch.call(&"war_calls", int(r.ruler)) as Array).is_empty()
	return false


## The war a great crown begins and wins with something to see: neighbours who answer for the enemy, twice their men on his own side, and
## two hours or more on the road before the hosts meet. Spends `ch`.
static func march_and_win(ch: Object, r: Dictionary) -> bool:
	if not can_win(ch, r):
		return false
	var men := 0
	for t: Dictionary in ch.call(&"war_targets", int(r.ruler)):
		if bool(t.ok):
			men = int(t.levy) - 2 * (int(t.enemy_levy) + DirectiveDesk.answer_men(t.get("answer", [])))
			break
	var f := fought(ch, r, false)
	return men >= 0 and bool(f.ok) and bool(f.won) and int(f.hours) >= 2 and int(f.answer) > 0


## A war won whose hosts lie further apart than the distance they fight at (politics.battle_meet_km): whoever marches with the host sees
## hours pass on the road. Spends `ch`.
static func long_road(ch: Object, r: Dictionary) -> bool:
	if not in_peace(ch, r):
		return false
	var f := fought(ch, r, false)
	return bool(f.ok) and bool(f.won) and int(f.hours) >= 2 and float(f.apart_km) > float(RealmKnobs.FALLBACK[RealmKnobs.BATTLE_MEET_KM]) + 0.2


## The same war lost, and it does not end there: within `days` of the battle a host of theirs lies before his own town, and lies there
## still `stay` days on. The enemy makes its peace when it likes (under the walls it dictates one, the first night even), so a journey
## about the siege asks for a world where it does not. A realm whose host is gone holds out six days at most (politics.war_siege_days).
## Spends `ch`.
static func march_lose_and_siege(ch: Object, r: Dictionary, days := 12, stay := 4) -> bool:
	if not will_lose(ch, r):
		return false
	var f := fought(ch, r, true)
	if not bool(f.ok) or bool(f.won) or int(f.hours) < 2:
		return false
	var since := -1
	for q in (days + stay) * 4:
		var on := bool(row_of(ch, int(r.get("seat", 0))).get("besieged", false))
		if (ch.call(&"war_terms", int(r.ruler)) as Array).is_empty() or (since >= 0 and not on) or (since < 0 and not on and q >= days * 4):
			return false
		if on and since < 0:
			since = q
		if since >= 0 and q - since >= stay * 4:
			return true
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 360)
	return false


## The war a small crown begins and loses, whoever is leagued with it, with the coin to buy its peace.
## The hosts are two hours or more on the road. Spends `ch`.
static func march_and_lose(ch: Object, r: Dictionary) -> bool:
	if not will_lose(ch, r):
		return false
	var t: Dictionary = targets(ch, r)[0]
	if int(t.treasury) < 5000 or int(t.enemy_levy) < 2 * (int(t.levy) + DirectiveDesk.answer_men(t.get("league", []))):
		return false
	var f := fought(ch, r, true)
	return bool(f.ok) and not bool(f.won) and int(f.hours) >= 2


## At peace, and a neighbour he beats holds one of the towns nearest to his seat (with the open country on those are its places): the war is
## begun against it, and his host lies before one of them, for half a day at least. Spends `ch`.
static func prey_next_door(ch: Object, r: Dictionary) -> bool:
	if not in_peace(ch, r):
		return false
	var by: Array = towns_near(ch, int(r.get("seat", 0)))
	for t: Dictionary in targets(ch, r):
		if bool(t.ok) and int(t.settlement) in by and int(t.enemy_levy) * 3 <= int(t.levy) * 2 and _peaceful(ch, int(t.realm)):
			ch.call(&"player_join", 0, int(r.get("seat", 0)), int(r.ruler))
			ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1)
			if not bool(ch.call(&"submit_directive", int(r.ruler), 0, WAR_KIND, int(t.settlement), 1)):
				return false
			for _q in 40 * 24:
				ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
				if by.any(func(sid: int) -> bool: return bool(row_of(ch, sid).get("besieged", false)) and int(row_of(ch, sid).get("owner", 0)) == int(t.realm)):
					ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 720)
					return by.any(func(sid: int) -> bool: return bool(row_of(ch, sid).get("besieged", false)))
			return false
	return false


## At peace, with a neighbour to send envoys to and a third realm that no pact binds: it can attack a friend.
static func has_outsider(ch: Object, r: Dictionary) -> bool:
	var me := int(realm_of(ch, r).get("id", 0))
	return in_peace(ch, r) and not targets(ch, r).is_empty() and (ch.call(&"get_realms") as Array).any(func(q: Dictionary) -> bool:
		return int(q.id) != me and bool(q.get("alive", false)) and int(q.get("leader", 0)) != 0 and int(q.get("wars", 0)) == 0 and Array(q.get("pacts", [])).is_empty())


## The war crown `r` would begin (the journeys' own choice: the first row that can be clicked, or the one that calls out the most
## men), fought once in `ch` by the Chronicle alone: {ok, hours from the march at eight to the first battle, won, answer: men of the
## neighbours who stand with the enemy}. `ch` is spent by it.
static func fought(ch: Object, r: Dictionary, strongest: bool) -> Dictionary:
	ch.call(&"player_join", 0, int(r.get("seat", 0)), int(r.ruler))
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1)
	var ts: Array = (ch.call(&"war_targets", int(r.ruler)) as Array).filter(func(t: Dictionary) -> bool: return bool(t.ok))
	if ts.is_empty():
		return {"ok": false}
	if strongest:
		ts = targets(ch, r).filter(func(t: Dictionary) -> bool: return bool(t.ok))
	var t: Dictionary = ts[0]
	if not bool(ch.call(&"submit_directive", int(r.ruler), 0, WAR_KIND, int(t.settlement), 1)):
		return {"ok": false}
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
	var out := {"ok": not (ch.call(&"war_terms", int(r.ruler)) as Array).is_empty(), "hours": -1, "won": false, "apart_km": 0.0, "answer": DirectiveDesk.answer_men(t.get("answer", []))}
	var now := int(ch.call(&"get_tick"))
	var march := now - posmod(now, 1440) + 1440 + 480
	for h in 72:
		ch.call(&"run_to_tick", march + h * 60)
		if h == 0:
			out["apart_km"] = _apart_km(ch, int(r.ruler))
		for w: Dictionary in ch.call(&"war_terms", int(r.ruler)):
			if int(w.won) + int(w.lost) > 0:
				out["hours"] = h
				out["won"] = int(w.won) > 0
				return out
	return out


## How far the two hosts of the ruler's first war are from each other.
static func _apart_km(ch: Object, ruler: int) -> float:
	var wars: Array = ch.call(&"war_terms", ruler)
	if wars.is_empty():
		return 0.0
	var ours := {}
	for q: Dictionary in ch.call(&"get_realms"):
		if int(q.get("leader", 0)) == ruler:
			ours = ch.call(&"party", int(q.get("army", 0)))
	var theirs: Dictionary = ch.call(&"party", int(wars[0].enemy_army))
	if ours.is_empty() or theirs.is_empty():
		return 0.0
	return Vector2(float(ours.x) - float(theirs.x), float(ours.z) - float(theirs.z)).length() / 1000.0 / RealmBattle.VOX_PER_M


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


## The towns nearest to `home`, nearest first (the open country takes its towns from these).
static func towns_near(ch: Object, home: int, count := 3) -> Array:
	var h := row_of(ch, home)
	var rows: Array = (ch.call(&"get_settlements") as Array).filter(func(t: Dictionary) -> bool: return int(t.id) != home and not bool(t.get("ruined", false)))
	var d := func(t: Dictionary) -> float: return Vector2(float(t.x) - float(h.x), float(t.z) - float(h.z)).length()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return d.call(a) < d.call(b))
	return rows.slice(0, count).map(func(t: Dictionary) -> int: return int(t.id))


## The first seed of `preset` where one of the three towns nearest a newcomer's can be besieged so, home still standing; 0 none.
static func country_besieged(preset: String, men: int, first := 7) -> int:
	for sd: int in [first] + range(1, 21):
		var ch := grow(preset, sd, "")
		var home := int(Knobs.first_town(ch).get("id", 0))
		for sid: int in towns_near(ch, home):
			if besiege(ch, sid, men, 30) >= 0:
				print("  the world: %s, seed %d, town %d" % [preset, sd, sid])
				return sd
	return 0


## Somebody means to have his crown, and somebody would tell him of it: the same plot stands for `days` days, and on each of them there is
## one who would warn him (a plotter alone, whom nobody knows of, warns no ruler). Spends `ch`.
static func warned(ch: Object, r: Dictionary, days := 9) -> bool:
	var plot := 0
	for d in days:
		var st: Dictionary = ch.call(&"plot_state", int(r.ruler))
		if not bool(st.get("is_ruler", false)) or int(st.get("plot", 0)) == 0 or plot != 0 and int(st.plot) != plot:
			return false
		plot = int(st.plot)
		if PlotThread.warner(ch.call(&"plot_people", int(r.ruler)), ch.call(&"plot_targets", int(r.ruler), 4, 0)).is_empty():
			return false
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1440)
	return true
