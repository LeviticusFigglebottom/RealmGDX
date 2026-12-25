class_name CrownPicker
extends RefCounted
## "Rule a Realm" (data/config/experiences.json `ruler`) offers up to three realms of the living world, never made-up
## ones (docs/cloud/u/CROWNS.md):
##   great     whose ruler Rule a Realm has always taken over, the one who sits in the world's largest town; where
##             only a lord lives there, the ruler with the most men
##   beset     the one most neighbours outweigh, at least BESET_RATIO times in men each; among equals, the one its
##             strongest neighbour outweighs most; one that can feed its levy, if there is one
##   middling  the median realm by men, then people, among the rest that border another: of those one neighbour outweighs
##             when there are any, with two towns or more when one has them
## A neighbour bound by marriage or a league is no threat, and no war can be declared on it (Chronicle pacts): the beset and
## the middling crown are looked for first among realms with a neighbour who is not so bound (docs/cloud/u/PRESETS.md).
## A ruler who lives in another town of the realm than its capital is offered only where a crown would be missing: the
## journey begins where that ruler lives (`seat`).
## Read from the Chronicle alone (get_realms, get_settlements, get_notables, war_targets, get_realm_policy). No draws;
## every tie goes to the lower id; nothing is written. A crown the world does not have is left out and `missing` says why.
##
## Men are the numbers the war table prices a war with (Chronicle.war_targets): `men` is what the realm can raise and
## pay now, or the host it has out; `men_full` is every hand called out at home, paid or not.

const GREAT := "great"
const MIDDLING := "middling"
const BESET := "beset"
const IDS: Array[String] = [GREAT, MIDDLING, BESET]
## A neighbour besets a realm when the men it can send are at least this many times every hand the realm can call out.
const BESET_RATIO := 1.5
## A capital with fewer people than this does not fill the walked town (ValleyMap's own fallback for a town).
const MIN_PEOPLE := 45
const MIN_AGE := 16
## A beset crown keeps its levy in the field for ten days, where the world has such a one: with less there is no war to lose.
const FED_COIN_A_MAN := 10


## {ok, rows: [row in IDS order], missing: {id: words}}. `tell` is (key: String, params: Dictionary) -> String, the
## string table of whoever shows the words; without one the English table is read. Other slots' people are not offered.
static func pick(ch: Object, player_slot := 0, tell := Callable()) -> Dictionary:
	if ch == null or not ch.has_method(&"war_targets"):
		return {"ok": false, "rows": [], "missing": {}}
	if not tell.is_valid():
		var table := UiStrings.new()
		tell = func(key: String, params: Dictionary) -> String: return table.tr_key(key, params, key)
	var realms := survey(ch, player_slot)
	var free: Array = realms.filter(func(r: Dictionary) -> bool: return bool(r["playable"]))
	var got := {}
	got[GREAT] = _great(ch, free)
	var away: Array = realms.filter(func(r: Dictionary) -> bool: return bool(r["away"]))
	# A great crown that a neighbour outweighs is none: then the realm with the most men is offered, also when its ruler lives away from
	# the capital (its card says so). In an empire a hundred years old that is often the empire itself.
	if not (got[GREAT] as Dictionary).is_empty() and int(got[GREAT]["stronger"]) > 0:
		var most := _most_men(free + away)
		if int(most["men"]) > int(got[GREAT]["men"]):
			got[GREAT] = most
			_take(away, most)
	_take(free, got[GREAT])
	got[BESET] = _beset(free)
	_take(free, got[BESET])
	got[MIDDLING] = _middling(free)
	_take(free, got[MIDDLING])
	free.append_array(away)
	for id: String in IDS:                       # a crown none at home can wear: a ruler who lives away from the capital
		if (got[id] as Dictionary).is_empty():
			got[id] = _most_men(free) if id == GREAT else (_beset(free) if id == BESET else _middling(free))
			_take(free, got[id])
	# Of the two the harder pressed is the beset one, whichever was found first.
	var mid: Dictionary = got[MIDDLING]
	var hard: Dictionary = got[BESET]
	if not mid.is_empty() and not hard.is_empty() and int(mid["stronger"]) > 0 and float(mid["outweighed"]) > float(hard["outweighed"]) and int(mid["stronger"]) >= int(hard["stronger"]):
		got[MIDDLING] = hard
		got[BESET] = mid
	elif not mid.is_empty() and not hard.is_empty() and _heavier(mid, hard):
		# One neighbour weighs heavier on it than several on the beset one: another stands between them, if the world has one.
		var rest: Array = (free + [mid]).filter(func(r: Dictionary) -> bool: return int(r["stronger"]) <= 1 and not _heavier(r, hard) and not (r["neighbours"] as Array).is_empty())
		if not rest.is_empty():
			got[MIDDLING] = _middling(rest)
	var out := {"ok": true, "rows": [], "missing": {}}
	for id: String in IDS:
		var r: Dictionary = got[id]
		if r.is_empty():
			(out["missing"] as Dictionary)[id] = String(tell.call("new_game.reign.missing.%s" % id, {}))
			continue
		r = r.duplicate(true)
		r["id"] = id
		r["words"] = words(r, tell)
		(out["rows"] as Array).append(r)
	return out


## Every living realm as a row, ascending id: {realm, realm_name, capital, capital_name, ruler, ruler_name, towns,
## people, men, men_full, treasury, neighbours: [{realm, realm_name, men, men_full, at_war, pacted}], strongest,
## outweighed, stronger (how many neighbours outweigh it BESET_RATIO times), threats (those of them no pact binds), open (the
## neighbours a war can be declared on, or is being fought with), at_war_with: [names], playable (its ruler lives in the
## capital), away (in another of its towns), seat (the town the ruler lives in)}.
static func survey(ch: Object, player_slot := 0) -> Array:
	var towns := {}
	for s: Dictionary in ch.call(&"get_settlements"):
		towns[int(s["id"])] = s
	var people := {}
	for n: Dictionary in ch.call(&"get_notables", 0):
		people[int(n["id"])] = n
	var taken := {}
	for p: Dictionary in ch.call(&"players"):
		if int(p.get("slot", -1)) != player_slot:
			taken[int(p.get("person", 0))] = true
	var by_id := {}
	var borders := {}
	for r: Dictionary in ch.call(&"get_realms"):
		if not bool(r.get("alive", false)) or not towns.has(int(r.get("capital", 0))):
			continue
		var id := int(r["id"])
		var ruler := int(r.get("leader", 0))
		var who: Dictionary = people.get(ruler, {})
		var cap: Dictionary = towns[int(r["capital"])]
		var home := int(who.get("residence", 0))
		var grown := not who.is_empty() and String(who.get("role", "")) == "ruler" and int(who.get("age", 0)) >= MIN_AGE and not taken.has(ruler)
		by_id[id] = {
			"id": "", "realm": id, "realm_name": String(r.get("name", "")),
			"capital": int(r["capital"]), "capital_name": String(cap.get("name", "")), "capital_people": int(cap.get("population", 0)),
			"ruler": ruler, "ruler_name": String(r.get("leader_name", "")),
			"towns": int(r.get("settlements", 0)), "people": int(r.get("population", 0)),
			"men": 0, "men_full": 0, "treasury": floori(float(r.get("treasury", 0.0))),
			"neighbours": [], "strongest": {}, "outweighed": 0.0, "stronger": 0, "at_war_with": [], "at_war_ids": Array(r.get("at_war_with", [])),
			"threats": 0, "open": 0,
			"playable": grown and home == int(r["capital"]) and int(cap.get("population", 0)) >= MIN_PEOPLE,
			"away": grown and home != int(r["capital"]) and towns.has(home) and int(towns[home].get("owner", 0)) == id and int(towns[home].get("population", 0)) >= MIN_PEOPLE,
			"seat": home if towns.has(home) else int(r["capital"]),
		}
		borders[id] = ch.call(&"war_targets", ruler) if ruler > 0 else []
	# A realm's own row gives what it can pay for, its neighbours' rows every hand it has; a host already out counts instead.
	for id: int in by_id:
		var mine: Dictionary = by_id[id]
		for t: Dictionary in borders[id]:
			mine["men"] = int(t.get("levy", 0))
			if by_id.has(int(t["realm"])):
				by_id[int(t["realm"])]["men_full"] = int(t.get("enemy_levy", 0))
	for id: int in by_id:
		var host := int((ch.call(&"get_realm_policy", id) as Dictionary).get("army_troops", 0))
		if host > 0:
			by_id[id]["men"] = host
			by_id[id]["men_full"] = host
		elif int(by_id[id]["men"]) == 0:            # no ruler to ask, or no border: what its neighbours count
			by_id[id]["men"] = by_id[id]["men_full"]
	var out: Array = by_id.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["realm"]) < int(b["realm"]))
	for mine: Dictionary in out:
		for e: Variant in mine["at_war_ids"]:
			if by_id.has(int(e)):
				(mine["at_war_with"] as Array).append(String(by_id[int(e)]["realm_name"]))
		mine.erase("at_war_ids")
		for t: Dictionary in borders[mine["realm"]]:
			if not by_id.has(int(t["realm"])):
				continue
			var o: Dictionary = by_id[int(t["realm"])]
			var row := {"realm": int(o["realm"]), "realm_name": String(o["realm_name"]), "men": int(o["men"]), "men_full": int(o["men_full"]),
				"at_war": bool(t.get("at_war", false)), "pacted": bool(t.get("pacted", false))}
			(mine["neighbours"] as Array).append(row)
			if (mine["strongest"] as Dictionary).is_empty() or int(row["men"]) > int((mine["strongest"] as Dictionary)["men"]):
				mine["strongest"] = row
		if not (mine["strongest"] as Dictionary).is_empty():
			mine["outweighed"] = float(mine["strongest"]["men"]) / float(maxi(1, int(mine["men_full"])))
			mine["stronger"] = (mine["neighbours"] as Array).filter(func(o: Dictionary) -> bool:
				return float(o["men"]) >= BESET_RATIO * float(maxi(1, int(mine["men_full"])))).size()
			mine["threats"] = (mine["neighbours"] as Array).filter(func(o: Dictionary) -> bool:
				return not bool(o["pacted"]) and float(o["men"]) >= BESET_RATIO * float(maxi(1, int(mine["men_full"])))).size()
			mine["open"] = (mine["neighbours"] as Array).filter(func(o: Dictionary) -> bool: return bool(o["at_war"]) or not bool(o["pacted"])).size()
	return out


## The ruler who sits in the largest town (SpawnPicker's roster order: people, then the lower id), whom Rule a Realm took
## over before there was a choice. Where that town has no ruler at home: the ruler with the most men, then people.
static func _great(ch: Object, free: Array) -> Dictionary:
	var home := 0
	var most := -1
	for s: Dictionary in ch.call(&"get_settlements"):
		var n := int(s.get("population", 0))
		if n > most or (n == most and int(s["id"]) < home):
			most = n
			home = int(s["id"])
	for r: Dictionary in free:
		if int(r["capital"]) == home:
			return r
	return _most_men(free)


static func _most_men(free: Array) -> Dictionary:
	var best := {}
	for r: Dictionary in free:
		if best.is_empty() or int(r["men"]) > int(best["men"]) or (int(r["men"]) == int(best["men"]) and int(r["people"]) > int(best["people"])):
			best = r
	return best


static func _beset(free: Array) -> Dictionary:
	free = _or_all(free, func(r: Dictionary) -> bool: return int(r["threats"]) > 0)
	var fed: Array = free.filter(func(r: Dictionary) -> bool: return int(r["stronger"]) > 0 and int(r["treasury"]) >= FED_COIN_A_MAN * int(r["men_full"]))
	if not fed.is_empty():
		free = fed
	var best := {}
	for r: Dictionary in free:
		if int(r["stronger"]) > 0 and (best.is_empty() or int(r["stronger"]) > int(best["stronger"])
				or (int(r["stronger"]) == int(best["stronger"]) and float(r["outweighed"]) > float(best["outweighed"]))):
			best = r
	return best


static func _heavier(a: Dictionary, b: Dictionary) -> bool:
	return float(a["outweighed"]) > float(b["outweighed"]) or int(a["men_full"]) < int(b["men_full"])


static func _middling(free: Array) -> Dictionary:
	free = _or_all(free.filter(func(r: Dictionary) -> bool: return not (r["neighbours"] as Array).is_empty()), func(r: Dictionary) -> bool: return int(r["open"]) > 0)
	var one: Array = free.filter(func(r: Dictionary) -> bool: return int(r["stronger"]) == 1)
	if not one.is_empty():
		free = one
	var pool: Array = free.filter(func(r: Dictionary) -> bool: return int(r["towns"]) >= 2)
	if pool.is_empty():
		pool = free
	if pool.is_empty():
		return {}
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		for k: String in ["men_full", "people"]:
			if int(a[k]) != int(b[k]):
				return int(a[k]) < int(b[k])
		return int(a["realm"]) < int(b["realm"]))
	return pool[(pool.size() - 1) / 2]


## Those of `rows` that `want` holds for, or all of them when it holds for none.
static func _or_all(rows: Array, want: Callable) -> Array:
	var some := rows.filter(want)
	return rows if some.is_empty() else some


static func _take(free: Array, r: Dictionary) -> void:
	if not r.is_empty():
		free.erase(r)


## The card's words: {title, subtitle, lines: [what it has, its neighbour and what one takes on, its wars]}.
static func words(r: Dictionary, tell: Callable) -> Dictionary:
	var them: Dictionary = r["strongest"]
	var facts := {"realm": r["realm_name"], "ruler": r["ruler_name"], "towns": r["towns"], "people": number(int(r["people"])),
		"men": number(int(r["men"])), "treasury": number(int(r["treasury"])), "neighbour": them.get("realm_name", ""),
		"their_men": number(int(them.get("men", 0))), "stronger": r["stronger"]}
	var lines: Array[String] = [String(tell.call("new_game.reign.has_one" if int(r["towns"]) == 1 else "new_game.reign.has", facts)),
		String(tell.call("new_game.reign.neighbour.%s" % standing(r), facts))]
	if not (r["at_war_with"] as Array).is_empty():
		lines.append(String(tell.call("new_game.reign.war", {"enemies": ", ".join(r["at_war_with"])})))
	elif int(r["open"]) == 0 and not (r["neighbours"] as Array).is_empty():
		lines.append(String(tell.call("new_game.reign.bound", facts)))
	if int(r["seat"]) != int(r["capital"]):
		lines.append(String(tell.call("new_game.reign.away", facts)))
	var of := String(tell.call("new_game.reign.realm", facts))       # the Chronicle writes "the Kingdom of ..."
	return {"title": String(tell.call("new_game.reign.%s.title" % String(r["id"]), {})),
		"subtitle": of.left(1).to_upper() + of.substr(1), "lines": lines}


## How the strongest neighbour stands to the realm: none, stronger (it besets it; stronger_one when the realm has no
## town to give up but its capital, which no peace takes; several when more than one neighbour does), weaker (the other
## way round) or even.
static func standing(r: Dictionary) -> String:
	if (r["strongest"] as Dictionary).is_empty():
		return "none"
	if int(r["stronger"]) > 1:
		return "several"
	if float(r["outweighed"]) >= BESET_RATIO:
		return "stronger" if int(r["towns"]) > 1 else "stronger_one"
	return "weaker" if float(r["men"]) >= BESET_RATIO * float(r["strongest"]["men"]) else "even"


static func number(n: int) -> String:
	var s := str(absi(n))
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ",")
		i -= 3
	return ("-" if n < 0 else "") + s
