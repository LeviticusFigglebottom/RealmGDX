class_name TownElection
extends RefCounted
## Cloud CT, rows A51 and G159: the walked town's election day. Every fortnight (`cycle` in the theme's towns/election.json)
## two people of the town stand on the square; by the interact key the player hears them, speaks for or against one, buys a
## vote, votes where he has one, or stands himself. At the count's hour the winner takes the town's chair on its realm's
## council and carries out what was promised. It is named the evening before.
##
## This part owns the day and the hustings, and nothing else:
##   the vote      ElectionCampaignSim (session.election_sim, saved by the session): one campaign of the town's seat, held
##                 until the count's hour; every act goes through its ops (submit_sim_command), so the purse, the law and the
##                 realm hear of it as they do from the Ledger's page
##   the chair     FactionLedger.set_town_chair (a player who wins is raised by ValleyCausalRipples, as before)
##   the promise   ValleyCouncil.enact_pledge: the market's relief or the watch's pay, fading until the next choosing; a motion the
##                 council has passed goes before it
## Per slot in TownLifeLog part "election": {told: the last election day whose outcome this slot was told}.
## Nobody chooses under siege or in a plague (`stay_away`): the day is put off to the next. In another town (AwayTown) there are
## no hustings; a count that fell due meanwhile is held on coming home.
## RNG: RealmRng STREAM_TWN_LIFE, keys 0x7500.. (this part's namespace).

const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/election.json"
const PART := "election"
const SALT := 0x7500
const NODE := "TownElection"
const CHAIR_ID := 800000          # a chosen resident on the council: this and his place among `people`
const CLERK := "clerk"

## The planted fault (tests): true counts the votes and seats nobody, as it was before there was a chair to win.
static var planted_no_chair := false
## The planted fault (tests): true holds the home town's election in whatever town of the country he stands in.
static var planted_anywhere := false

var look: Dictionary = {}         # what stands now, for tests and the PC's pictures: {id: {pos, yaw}}
var _stands_key := ""
var _stands: Array = []           # [table, left, right] {pos, yaw}
var _drawn := ""
var _minute := -1
var _at := ""                     # whose card is open: CLERK or a candidate's id
var _sig := ""                    # what `_minute` was reckoned for
var _names_of: Dictionary = {}    # resident key -> {name, look}
var _names_for := 0


# ------------------------------------------------------------------ data

static func doc() -> Dictionary:
	return _ThemeData.int_table(DATA_SUB)


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


static func _hour(key: String) -> int:
	return int((doc().get("hours", {}) as Dictionary).get(key, 0))


static func _clock(key: String) -> String:
	return "%02d:00" % _hour(key)


# ------------------------------------------------------------------ the pure core

## The first election day on or after `day`.
static func next_day(day: int) -> int:
	var cy: Dictionary = doc().get("cycle", {}) as Dictionary
	var every := maxi(1, int(cy.get("every_days", 14)))
	return day + posmod(int(cy.get("offset", 0)) - day, every)


## Who stands and who votes on election day `day` (pure): one of each pledge's people, and `voters` of the others with a voice.
## `names`: {key: name} of who is in town. {candidates: [{id, key, name, platform_id}], electors: [{id, key, name, traits, opinions}]}
static func roll(seed: int, day: int, names: Dictionary) -> Dictionary:
	var d := doc()
	var people: Dictionary = d.get("people", {}) as Dictionary
	var keys: Array = people.keys()
	keys.sort()
	var lot := func(k: int, i: int) -> float: return RealmRng.draw_f01(seed, 1, RealmRng.STREAM_TWN_LIFE, SALT + k * 64 + i, day)
	var out := {"candidates": [], "electors": []}
	var taken := {}
	var pledges: Array = (d.get("pledges", {}) as Dictionary).keys()
	pledges.sort()
	for pi in pledges.size():
		var best := ""
		var best_lot := -1.0
		for i in keys.size():
			var k := String(keys[i])
			if String((people[k] as Dictionary).get("stands", "")) == String(pledges[pi]) and names.has(k) and float(lot.call(0, i)) > best_lot:
				best = k
				best_lot = float(lot.call(0, i))
		if best != "":
			taken[best] = true
			(out["candidates"] as Array).append({"id": best, "key": best, "name": String(names[best]), "platform_id": String(pledges[pi])})
	var rows: Array = []
	for i in keys.size():
		if names.has(keys[i]) and not taken.has(keys[i]):
			rows.append([float(lot.call(1, i)), i])
	rows.sort()
	var spread := int(d.get("opinion_bp", 0))
	for r: Array in rows.slice(0, int(d.get("voters", 7))):
		var i := int(r[1])
		var k := String(keys[i])
		var op := {}
		for ci in (out["candidates"] as Array).size():
			op[String(out["candidates"][ci]["id"])] = RealmRng.draw_int_range(seed, 100 + i, RealmRng.STREAM_TWN_LIFE, SALT + 256 + ci, day, -spread, spread)
		(out["electors"] as Array).append({"id": i + 1, "key": k, "name": String(names[k]), "traits": (people[k]["traits"] as Dictionary).duplicate(), "opinions": op})
	return out


## The plea (a platform of the sim's) that moves this voter most.
static func care_of(sim: ElectionCampaignSim, elector: Dictionary) -> String:
	var best := ""
	var best_fit := -INF
	for p: String in (doc().get("pleas", {}) as Dictionary).keys():
		var fit := ElectionCampaignSim._trait_fit(elector["traits"] as Dictionary, sim._platform_def(p).get("trait_weights", {}) as Dictionary)
		if fit > best_fit:
			best = p
			best_fit = fit
	return best


## What a vote costs, and how likely the voter tells of it (hundredths): the honest ask more and tell sooner.
static func offer_of(elector: Dictionary) -> Dictionary:
	var o: Dictionary = doc().get("offer", {}) as Dictionary
	var honest := maxi(0, int((elector["traits"] as Dictionary).get("honest", 0)))
	return {"price": int(o.get("base", 60)) + roundi(honest * float(o.get("per_honest", 0.0))),
		"told": clampi(int(o.get("told_base", 10)) + roundi(honest * float(o.get("told_per_honest", 0.0))), int(o.get("told_min", 0)), int(o.get("told_max", 100)))}


static func tells(seed: int, slot: int, day: int, elector: Dictionary) -> bool:
	return RealmRng.draw_int_range(seed, 200 + int(elector["id"]), RealmRng.STREAM_TWN_LIFE, SALT + 512 + slot, day, 0, 99) < int(offer_of(elector)["told"])


## What `slot` did to a counted (or running) vote: {acted, moved (votes that fell otherwise), turned (another would have won), other}.
static func swing(sim: ElectionCampaignSim, c: Dictionary, slot: int) -> Dictionary:
	var stood := (c["candidates"] as Dictionary).has("slot_%d" % slot)
	var acted := not sim.acts_of(c, slot).is_empty() or stood
	var with := sim.count(c)
	var bare := sim.count(c, slot)
	var moved := 0
	for e: Variant in (with["ballots"] as Dictionary).keys():
		moved += int(String(with["ballots"][e]["candidate_id"]) != String(bare["ballots"][e]["candidate_id"]))
	moved += int(String(sim.acts_of(c, slot).get("ballot", "")) != "")
	return {"acted": acted, "stood": stood, "moved": moved, "turned": acted and String(with["winner_id"]) != String(bare["winner_id"]), "other": String(bare["winner_id"])}


# ------------------------------------------------------------------ the campaign

## The people who stand and vote are the journey's home town's: nobody is chosen, cried or told of in another one. With the open country
## on, nobody is "away" (AwayTown), but the town he stands in is another all the same (QA AUDIT_10: Belorgard's two in Gwynestead).
static func _home(lv: Node) -> bool:
	return not AwayTown.is_away(lv) and (planted_anywhere or AwayTown.sid_of(lv) == AwayTown.home_of(lv))


static func _seat(s: Object) -> String:
	return "seat_%d" % maxi(1, int(s.get(&"active_settlement_id")))


static func _sim(lv: Node) -> ElectionCampaignSim:
	return (lv.get(&"session") as Object).call(&"ensure_election_sim", TownLife._slot(lv)) as ElectionCampaignSim


func _kept_away(tl: Object, lv: Node) -> bool:
	return (tl.call(&"crises_at", lv, TownLife.VALLEY_SID) as Array).any(func(x: Variant) -> bool: return x in (doc().get("stay_away", []) as Array))


## The town's people by key: {name, look}; only those the levy has not taken.
func _names(lv: Node) -> Dictionary:
	var ai: Variant = lv.get(&"ai_director")
	var t: Variant = (ai as Object).get(&"table") if ai is Object and is_instance_valid(ai) else null
	if not (t is ResidentScheduleTable):
		return {}
	var table := t as ResidentScheduleTable
	if _names_for != table.get_instance_id():
		_names_for = table.get_instance_id()
		_names_of = {}
		for p: Dictionary in table.people:
			_names_of[String(p["key"])] = {"name": String(p["speaker"]), "look": p["look"]}
	var out := {}
	for k: String in _names_of.keys():
		if not table.absent.has(k):
			out[k] = String(_names_of[k]["name"])
	return out


## The campaign of the town for election day `day`, opened when there is none yet. {} when it cannot be.
func campaign(tl: Object, lv: Node, day: int) -> Dictionary:
	var s: Object = lv.get(&"session")
	var sim := _sim(lv)
	var c := sim.town_campaign(_seat(s), day) if sim != null else {}
	if not c.is_empty() or sim == null:
		return c
	for o: Dictionary in sim.campaigns.values():      # put off to a later day: what was said and paid in it stands, no other opens
		if String(o["seat_id"]) == _seat(s) and String(o["state"]) == "open" and int(o.get("town_day", -1)) > day:
			return {}
	var r := roll(TownLife._seed(s), day, _names(lv))
	if (r["candidates"] as Array).size() < 2 or (r["electors"] as Array).is_empty():
		return {}
	var limits := (doc().get("limits", {}) as Dictionary).duplicate()
	limits["count_hour"] = _hour("count")
	sim.open_town_campaign(_seat(s), int(s.get(&"active_settlement_id")), r["electors"], r["candidates"], day, day - TownLife.today(lv), limits)
	return sim.town_campaign(_seat(s), day)


## Today's campaign (running or counted) while the hustings stand: on the day, from `hours.from` to `hours.until`.
func here(tl: Object, lv: Node) -> Dictionary:
	var day := TownLife.today(lv)
	var h := TownLife.hour_of(lv)
	if next_day(day) != day or h < _hour("from") or h >= _hour("until") or not _home(lv) or _kept_away(tl, lv):
		return {}
	return campaign(tl, lv, day)


## On the frame, once a game minute: counts what is due, opens what comes, tells the outcome, sets up the hustings.
func tick(tl: Object, lv: Node, _dt: float) -> void:
	var s: Object = lv.get(&"session")
	if s == null or lv.get(&"world") == null:
		return
	var m := ValleyOrientation.visible_minute(lv)
	var sig := "%d:%d" % [s.get_instance_id(), (s.get(&"election_sim") as Object).get_instance_id() if s.get(&"election_sim") != null else 0]
	if m == _minute and sig == _sig:
		return
	_minute = m
	_sig = sig
	refresh(tl, lv)


func refresh(tl: Object, lv: Node) -> void:
	var s: Object = lv.get(&"session")
	var day := TownLife.today(lv)
	var hour := TownLife.hour_of(lv)
	var soon := next_day(day)
	var near := soon == day or (soon == day + 1 and hour >= _hour("eve"))
	var staged: Variant = s.get(&"_staged_election_state")
	if _home(lv) and (near or s.get(&"election_sim") != null or (staged is Dictionary and not (staged as Dictionary).is_empty())):
		_count_due(tl, lv, day, hour)
		var c := campaign(tl, lv, soon)
		if not c.is_empty() and String(c["state"]) == "closed":
			_tell(lv, c)
		elif not c.is_empty() and near and not bool(c.get("cried", false)) and not _kept_away(tl, lv):
			c["cried"] = true
			ValleyCouncil.of(s)._proclaim(word("eve_title"), _eve_words(tl, lv, c, soon == day), "election:%d" % soon)
	_post(tl, lv)
	_draw(tl, lv)


## Counts every town campaign whose hour is past; one that falls due under siege or in a plague is put off to the next day.
func _count_due(tl: Object, lv: Node, day: int, hour: float) -> void:
	var s: Object = lv.get(&"session")
	var sim := _sim(lv)
	var ids := sim.campaigns.keys()
	ids.sort()
	for id_v: Variant in ids:
		var c: Dictionary = sim.campaigns[id_v]
		if not c.has("town_day") or String(c["state"]) != "open" or String(c["seat_id"]) != _seat(s):
			continue
		var d := int(c["town_day"])
		if d > day or (d == day and hour < _hour("count")):
			continue
		if _kept_away(tl, lv):
			c["town_day"] = next_day(day + 1)
			c["ballot_day"] = sim.current_day + int(c["town_day"]) - day
			c["cried"] = false
			continue
		_count(lv, sim, c)
		if String(c["state"]) == "closed":
			_tell(lv, c)


func _count(lv: Node, sim: ElectionCampaignSim, c: Dictionary) -> void:
	var s: Object = lv.get(&"session")
	var win: Dictionary = (c["candidates"] as Dictionary)[String(sim.count(c)["winner_id"])]
	var w_slot := int(win.get("slot", -1))
	c["held"] = false
	# The winner's own command where a player wins: the ripples raise the slot that asked.
	s.call(&"submit_sim_command", w_slot if w_slot >= 0 else TownLife._slot(lv), &"election_tally", {"campaign_id": int(c["id"])})
	if String(c["state"]) != "closed":
		c["held"] = true
		return
	var ledger := ValleyCouncil.of(s).ledger()
	var key := String(win["id"])
	var pl: Dictionary = (doc()["pledges"] as Dictionary).get(String(win["platform_id"]), {}) as Dictionary
	if ledger != null and not planted_no_chair:
		var who := {"slot": w_slot, "name": String(win["name"])}
		if w_slot < 0:
			who = {"id": CHAIR_ID + (doc()["people"] as Dictionary).keys().find(key), "name": String(win["name"]), "role": word("chair"),
				"traits": ((doc()["people"] as Dictionary)[key] as Dictionary)["traits"], "pledge": String(pl.get("motion", ""))}
		ledger.set_town_chair(int(c["settlement_id"]), who)
	var ref := "election:%d" % int(c["town_day"])
	c["kept"] = ValleyCouncil.of(s).enact_pledge(String(pl.get("motion", "")), ref, int((doc()["cycle"] as Dictionary).get("every_days", 14)))
	ValleyCouncil.of(s)._proclaim(_title(c, w_slot), _votes_line(c, w_slot) + " " + _follows(c), ref)
	var fame: Dictionary = doc().get("fame", {}) as Dictionary
	for sk: Variant in (c["by_slot"] as Dictionary).keys():
		var slot := int(str(sk))
		var a := sim.acts_of(c, slot)
		var sp: Dictionary = a.get("speech", {}) as Dictionary
		var n := 0
		if String(sp.get("candidate_id", "")) == key and bool(sp.get("against", false)):
			n = int(fame.get("spoke_against", 0))
		elif String(sp.get("candidate_id", "")) == key or String(a.get("ballot", "")) == key:
			n = int(fame.get("backed", 0))
		TownLifeLog.of(s).add_fame(slot, TownLife.VALLEY_SID, n)


## The outcome, once for each slot, as a line on the HUD.
func _tell(lv: Node, c: Dictionary) -> void:
	var slot := TownLife._slot(lv)
	var rec := TownLifeLog.of(lv.get(&"session")).part(slot, PART)
	if int(rec.get("told", -1)) == int(c["town_day"]):
		return
	rec["told"] = int(c["town_day"])
	var hud: Variant = lv.get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", outcome(lv, c))


# ------------------------------------------------------------------ words

static func _name(c: Dictionary, id: String, slot: int) -> String:
	return word("you") if slot >= 0 and id == "slot_%d" % slot else String(((c["candidates"] as Dictionary).get(id, {}) as Dictionary).get("name", ""))


static func _pledge(platform: String) -> Dictionary:
	return (doc().get("pledges", {}) as Dictionary).get(platform, {}) as Dictionary


func _town(tl: Object, lv: Node) -> String:
	return String((tl.call(&"town_of", lv, TownLife.VALLEY_SID) as Dictionary).get("name", ""))


func _eve_words(tl: Object, lv: Node, c: Dictionary, today: bool) -> String:
	var ids := (c["candidates"] as Dictionary).keys().filter(func(k: Variant) -> bool: return not String(k).begins_with("slot_"))
	ids.sort()
	if ids.size() < 2:
		return ""
	var a: Dictionary = c["candidates"][ids[0]]
	var b: Dictionary = c["candidates"][ids[1]]
	return word("today" if today else "eve", {"town": _town(tl, lv), "a": a["name"], "b": b["name"], "pa": _pledge(String(a["platform_id"])).get("short", ""),
		"pb": _pledge(String(b["platform_id"])).get("short", ""), "count": _clock("count")})


## "Tomorrow the town chooses ..." from `hours.eve` on the day before, "today" until the count, the outcome after; "" else.
func eve_line(tl: Object, lv: Node) -> String:
	var day := TownLife.today(lv)
	var soon := next_day(day)
	if not _home(lv) or _kept_away(tl, lv) or not (soon == day or (soon == day + 1 and TownLife.hour_of(lv) >= _hour("eve"))):
		return ""
	var c := campaign(tl, lv, soon)
	if c.is_empty():
		return ""
	return outcome(lv, c) if String(c["state"]) == "closed" else _eve_words(tl, lv, c, soon == day)


func extra_body(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	return eve_line(tl, lv) if String(biz.get("sid", "")) == TownLife.VALLEY_SID else ""


## "4 to 3", the most first.
static func votes_words(votes: Dictionary) -> String:
	var ns := votes.values().filter(func(n: Variant) -> bool: return int(n) > 0 or votes.size() < 3)
	ns.sort()
	ns.reverse()
	return word("to").join(PackedStringArray(ns.map(func(n: Variant) -> String: return str(int(n)))))


static func _title(c: Dictionary, slot: int) -> String:
	var w := String(c["winner_id"])
	return word("result_title_you") if w == "slot_%d" % slot else word("result_title", {"who": c["candidates"][w]["name"]})


static func _votes_line(c: Dictionary, slot: int) -> String:
	var w := String(c["winner_id"])
	var v := votes_words((c["tally"] as Dictionary)["votes"] as Dictionary)
	return word("result_you", {"votes": v}) if w == "slot_%d" % slot else word("result", {"who": c["candidates"][w]["name"], "votes": v})


## What follows in town: the promise carried out, or that the council has it in force already.
static func _follows(c: Dictionary) -> String:
	return VoiceWords.fill(String(_pledge(String(c["candidates"][String(c["winner_id"])]["platform_id"])).get("done" if bool(c.get("kept", true)) else "already", "")), {"part": word("part")})


## TownLife's price hook: where the council had the promise in force already, the winner eases the town's own shops instead, until
## the next choosing. Read from the counted campaign, nothing of its own is kept.
func price_bp(_tl: Object, lv: Node, biz: Dictionary) -> int:
	var s: Object = lv.get(&"session")
	var sim: ElectionCampaignSim = s.get(&"election_sim") as ElectionCampaignSim if s != null else null
	if sim == null or String(biz.get("sid", "")) != TownLife.VALLEY_SID:
		return 0
	var day := TownLife.today(lv)
	var last := {}
	for c: Dictionary in sim.campaigns.values():
		if String(c["seat_id"]) == _seat(s) and String(c["state"]) == "closed" and int(c.get("town_day", -1)) > int(last.get("town_day", -1)):
			last = c
	return int(doc().get("already_bp", 0)) if not last.is_empty() and not bool(last.get("kept", true)) and day < next_day(int(last["town_day"]) + 1) else 0


## What came of it for this slot: who won and by how much, what the slot's words and money did to it, what follows in town.
func outcome(lv: Node, c: Dictionary) -> String:
	var sim := _sim(lv)
	var slot := TownLife._slot(lv)
	var w := String(c["winner_id"])
	var out: Array[String] = [_votes_line(c, slot)]
	var sw := swing(sim, c, slot)
	if bool(sw["turned"]):
		out.append(word("how_turned", {"who": _name(c, String(sw["other"]), -1)}))
	elif bool(sw["acted"]):
		out.append(word("how_moved", {"n": int(sw["moved"])}) if int(sw["moved"]) > 0 else word("how_none"))
	var sp: Dictionary = sim.acts_of(c, slot).get("speech", {}) as Dictionary
	if String(sp.get("candidate_id", "")) == w and bool(sp.get("against", false)):
		out.append(word("how_against", {"who": _name(c, w, -1)}))
	out.append(_follows(c))
	return " ".join(PackedStringArray(out))


# ------------------------------------------------------------------ where they stand

## The hustings' three places, once for a journey: the table in the middle and a candidate on either side, facing the middle of
## the square, clear of walls, stalls and doors.
func stands(tl: Object, lv: Node) -> Array:
	var ai: Variant = lv.get(&"ai_director")
	if not (ai is Object) or not is_instance_valid(ai):
		return []
	var nav: Variant = (ai as Object).get(&"nav")
	var key := "%d:%s" % [(ai as Object).get_instance_id(), nav != null]
	if key == _stands_key:
		return _stands
	var fronts := TownVisitors._fronts(lv)
	if fronts.is_empty():
		return []
	_stands_key = key
	_stands = []
	var c := TownVisitors._middle(fronts)
	var taken: Array = ((tl.call(&"valley_town", lv) as Dictionary).get("places", []) as Array).map(func(p: Dictionary) -> Vector3: return p["pos"])
	taken.append_array(fronts)
	var gap := float(doc().get("apart_m", 2.6))
	for o: Array in (doc().get("at", []) as Array):
		var p := c + Vector3(float(o[0]), 0.0, float(o[1]))
		var to := Vector3(-float(o[0]), 0.0, -float(o[1])).normalized()
		var side := Vector3(to.z, 0.0, -to.x) * gap
		var row: Array = [p, p + side, p - side]
		var free := func(q: Vector3) -> bool:
			return not (nav != null and (int((nav as Object).call(&"box_index_at", Vector2(q.x, q.z), 1.1)) >= 0 or int((nav as Object).call(&"box_index_at", Vector2(q.x, q.z) + Vector2(to.x, to.z) * 1.5, 0.5)) >= 0)) \
				and not taken.any(func(t: Vector3) -> bool: return Vector2(t.x - q.x, t.z - q.z).length() < 3.0)
		if row.all(free):
			for q: Vector3 in row:
				_stands.append({"pos": q, "yaw": atan2(to.x, to.z)})
			break
	return _stands


## Who is to be met on the square now: [{id, pos, yaw}], the table and the two candidates.
func meets(tl: Object, lv: Node) -> Array:
	var c := here(tl, lv)
	var at := stands(tl, lv)
	if c.is_empty() or at.size() < 3:
		return []
	var out: Array = [{"id": CLERK, "pos": at[0]["pos"], "yaw": at[0]["yaw"]}]
	if String(c["state"]) == "open":
		var ids := (c["candidates"] as Dictionary).keys().filter(func(k: Variant) -> bool: return not String(k).begins_with("slot_"))
		ids.sort()
		for i in mini(ids.size(), at.size() - 1):
			out.append({"id": String(ids[i]), "pos": at[i + 1]["pos"], "yaw": at[i + 1]["yaw"]})
	return out


## The candidates leave their day's work for the hustings (their own bodies are indoors while they are drawn there), and those
## who vote come to the square. Only this part writes the table's `posted`.
func _post(tl: Object, lv: Node) -> void:
	var ai: Variant = lv.get(&"ai_director")
	var t: Variant = (ai as Object).get(&"table") if ai is Object and is_instance_valid(ai) else null
	if not (t is ResidentScheduleTable):
		return
	var posted := {}
	var c := here(tl, lv)
	if not c.is_empty() and String(c["state"]) == "open":
		for k: Variant in (c["candidates"] as Dictionary).keys():
			posted[String(k)] = {"zone": "homes", "activity": "at_home"}
		if TownLife.hour_of(lv) >= _hour("crowd"):
			var keys: Array = (doc()["people"] as Dictionary).keys()
			keys.sort()
			for e: Dictionary in (c["electors"] as Dictionary).values():
				posted[String(keys[int(e["id"]) - 1])] = {"zone": "market", "activity": "browsing"}
	var seated := TownCouncilHall.seated_resident(lv)          # the chosen councillor sits in the chamber this evening, not on his bench
	if seated != "":
		posted[seated] = {"zone": "homes", "activity": "at_home"}
	(t as ResidentScheduleTable).posted = posted


## The resident who holds the town's chair, by the id `_count` gave him ("" for the realm's own people and a player).
static func resident_of(councillor_id: int) -> String:
	var keys := (doc()["people"] as Dictionary).keys()
	var i := councillor_id - CHAIR_ID
	return String(keys[i]) if i >= 0 and i < keys.size() else ""


func _draw(tl: Object, lv: Node) -> void:
	var ms := meets(tl, lv)
	var key := ",".join(PackedStringArray(ms.map(func(m: Dictionary) -> String: return "%s@%s" % [m["id"], m["pos"]])))
	if key == _drawn:
		return
	_drawn = key
	look = {}
	var old := lv.get_node_or_null(NODE)
	if old != null:
		old.name = NODE + "Gone"
		old.queue_free()
	if ms.is_empty():
		return
	var h := StandIns.make(lv, NODE)
	var props: Dictionary = doc().get("stand", {}) as Dictionary
	for m: Dictionary in ms:
		var id := String(m["id"])
		var yaw := float(m["yaw"])
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		var at := StandIns.low_ground(lv.get(&"world"), m["pos"], 0.5)
		look[id] = {"pos": at, "yaw": yaw}
		var who: Dictionary = {"role": &"official", "wealth": &"common", "sex": &"m"}
		if id != CLERK:
			var lk: Dictionary = (_names_of.get(id, {}) as Dictionary).get("look", {}) as Dictionary
			who = {}
			for f: String in lk.keys():
				who[StringName(f)] = StringName(String(lk[f]))
			who[&"person_seed"] = TownLife._seed(lv.get(&"session")) * 7919 + (AiData.key_id(id) & 0xFFFFFF)     # the resident's own face
		# The clerk behind the table, a candidate up on a crate with a banner at their back.
		h.person(id, who, StandIns.low_ground(lv.get(&"world"), at - fwd * 0.9) if id == CLERK else at + Vector3(0.0, 0.5, 0.0), yaw, &"talk" if id != CLERK else &"idle_look")
		var ps: Array = props.get("table" if id == CLERK else "candidate", []) as Array
		var where := [Vector3.ZERO, Vector3(0.0, 0.75, 0.0)] if id == CLERK else [Vector3.ZERO, -fwd * 0.9]
		for i in mini(ps.size(), where.size()):
			h.prop(String(ps[i]), at + (where[i] as Vector3), yaw, i == 0)

# ------------------------------------------------------------------ the interact key (TownLife asks: a target "town:election:<id>")

func part_candidates(tl: Object, lv: Node, pos: Vector3) -> Array:
	var reach := float(doc().get("reach_m", 2.4))
	return meets(tl, lv).filter(func(m: Dictionary) -> bool: return Vector2(m["pos"].x - pos.x, m["pos"].z - pos.z).length() <= reach) \
		.map(func(m: Dictionary) -> Dictionary: return {"id": String(m["id"]), "pos": m["pos"], "reach": reach})


func part_prompt(tl: Object, lv: Node, id: String) -> String:
	var c := here(tl, lv)
	if c.is_empty():
		return ""
	if id == CLERK:
		return word("prompt_clerk", {"count": _clock("count")}) if String(c["state"]) == "open" else word("prompt_clerk_done", {"who": _name(c, String(c["winner_id"]), TownLife._slot(lv))})
	return word("prompt_candidate", {"who": _name(c, id, -1), "pledge": _pledge(String(c["candidates"][id]["platform_id"])).get("short", "")}) if (c["candidates"] as Dictionary).has(id) else ""


func part_open(tl: Object, lv: Node, id: String) -> void:
	_at = id
	_main(tl, lv, "")


# ------------------------------------------------------------------ the cards

## Why no more talking of prices and pledges just now: a fight, or the day is over ("" when it can go on).
func _now(tl: Object, lv: Node) -> Dictionary:
	return {} if ValleyRest.fight_refusal(lv, TownLife._slot(lv)) != "" else here(tl, lv)


func _has_vote(tl: Object, lv: Node) -> bool:
	if int(tl.call(&"rank_of", lv)) >= int(doc().get("vote_min_rank", 1)):
		return true
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var prog: Variant = s.get(&"progression")
	if prog is ProgressionWorld and not (prog as ProgressionWorld).property_deeds.get_slot_deeds(slot).is_empty():
		return true
	return (tl.call(&"businesses", lv) as Array).any(func(b: Dictionary) -> bool: return String(b["sid"]) == TownLife.VALLEY_SID and TownOwn.owns(TownLifeLog.of(s).part(slot, TownOwn.PART), String(b["bid"])))


func _show(tl: Object, lv: Node, spec: Dictionary) -> void:
	tl.call(&"open_part_page", lv, {"bid": "election:" + _at, "sid": TownLife.VALLEY_SID, "kind": "", "name": "", "keeper": ""}, PART, spec)


func _choice(id: String, text: String, hint := "", on := true) -> Dictionary:
	return {"id": PART + ":" + id if id != "leave" else id, "text": text, "enabled": on, "hint": hint}


func _straw(sim: ElectionCampaignSim, c: Dictionary, slot: int) -> String:
	var v: Dictionary = sim.count(c)["votes"]
	var ids := v.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(v[a]) > int(v[b]) or (int(v[a]) == int(v[b]) and String(a) < String(b)))
	return ", ".join(PackedStringArray(ids.map(func(k: Variant) -> String: return "%s %d" % [_name(c, String(k), slot), int(v[k])])))


func _did(sim: ElectionCampaignSim, c: Dictionary, slot: int) -> String:
	var a := sim.acts_of(c, slot)
	var out: Array[String] = []
	var sp: Dictionary = a.get("speech", {}) as Dictionary
	if not sp.is_empty():
		out.append(word("did_against" if bool(sp["against"]) else "did_speech", {"who": _name(c, String(sp["candidate_id"]), slot)}))
	for b: Dictionary in (a.get("bribes", []) as Array):
		out.append(word("did_bribe", {"who": String(((c["electors"] as Dictionary)[int(b["elector_id"])] as Dictionary)["name"])}))
	if String(a.get("ballot", "")) != "":
		out.append(word("did_vote", {"who": _name(c, String(a["ballot"]), slot)}))
	return ", ".join(PackedStringArray(out))


## The table's or a candidate's own page. After the count there is one page: what came of it.
func _main(tl: Object, lv: Node, said: String) -> void:
	var c := here(tl, lv)
	var slot := TownLife._slot(lv)
	if c.is_empty():
		tl.call(&"choose", lv, "leave")
		return
	var sim := _sim(lv)
	if String(c["state"]) == "closed":
		var w := String(c["winner_id"])
		_show(tl, lv, {"title": _title(c, slot), "subtitle": word("subtitle_clerk", {"town": _town(tl, lv)}), "body": outcome(lv, c),
			"facts": [{"k": word("fact_chair"), "v": word("fact_chair_v", {"who": _name(c, w, slot), "pledge": _pledge(String(c["candidates"][w]["platform_id"])).get("short", "")})}],
			"choices": [_choice("leave", word("leave"))], "show_hints": true})
		return
	var acts := sim.acts_of(c, slot)
	var me := "slot_%d" % slot
	var stood := (c["candidates"] as Dictionary).has(me)
	var facts: Array = [{"k": word("fact_now"), "v": _straw(sim, c, slot)}]
	if _did(sim, c, slot) != "":
		facts.append({"k": word("fact_yours"), "v": _did(sim, c, slot)})
	facts.append({"k": TownCatalog.word("fact_purse"), "v": VoiceWords.money(TownLife.money_of(lv.get(&"session"), slot))})  # theme-lint: ok (a key into the theme's words)
	var spec := {"facts": facts, "show_hints": true}
	var choices: Array = []
	var spoke := not (acts.get("speech", {}) as Dictionary).is_empty()
	var more := (acts.get("bribes", []) as Array).size() < int((c["limits"] as Dictionary).get("bribes", 0))
	var may := _has_vote(tl, lv)
	var voted := String(acts.get("ballot", "")) != ""
	var who := me if _at == CLERK else _at
	var nm := _name(c, who, slot)
	if _at == CLERK:
		spec["title"] = word("clerk_name")
		spec["subtitle"] = word("subtitle_clerk", {"town": _town(tl, lv)})
		spec["body"] = word("body_clerk_three" if stood else "body_clerk")
		choices.append(_choice("voters", word("voters")))
		if not stood:
			var need := int(sim.rules().get("min_stand_rank", 2))
			var ok := int(tl.call(&"rank_of", lv)) >= need
			for p: String in (doc()["pledges"] as Dictionary).keys():
				choices.append(_choice("stand:" + p, word("stand", {"pledge": _pledge(p)["short"]}), word("stand_hint") if ok else word("stand_no", {"rank": ValleyCouncil.rank_label(need)}), ok))
	else:
		spec["title"] = word("title_candidate", {"who": nm})
		spec["subtitle"] = word("subtitle", {"pledge": _pledge(String(c["candidates"][who]["platform_id"]))["short"]})
		spec["body"] = "\"%s\"" % String(_pledge(String(c["candidates"][who]["platform_id"]))["says"])
	if _at != CLERK or stood:
		var self_ := who == me
		choices.append(_choice("speak:for", word("for_self") if self_ else word("for", {"who": nm}), word("spoken") if spoke else word("for_hint"), not spoke))
		if not self_:
			choices.append(_choice("speak:against", word("against", {"who": nm}), word("spoken") if spoke else word("against_hint", {"who": nm}), not spoke))
		choices.append(_choice("offer", word("buy_self") if self_ else word("buy", {"who": nm}), word("buy_none") if not more else word("buy_hint_self" if self_ else "buy_hint", {"who": nm}), more))
		choices.append(_choice("vote", word("vote_self") if self_ else word("vote", {"who": nm}), word("vote_done") if voted else (word("vote_hint") if may else word("vote_no")), may and not voted))
	if _at == CLERK:
		choices.append(_choice("wait", word("wait"), word("wait_hint", {"count": _clock("count")})))
	choices.append(_choice("leave", word("leave")))
	if said != "":
		spec["body"] = said
	spec["choices"] = choices
	_show(tl, lv, spec)


func choose(tl: Object, lv: Node, _biz: Dictionary, choice: String) -> Dictionary:
	var id := choice.substr(PART.length() + 1)
	var c := _now(tl, lv)
	var slot := TownLife._slot(lv)
	if c.is_empty() or String(c["state"]) != "open":
		_main(tl, lv, "")
		return {"ok": false, "text": ""}
	var sim := _sim(lv)
	var who := "slot_%d" % slot if _at == CLERK else _at
	var out := {"ok": true, "text": ""}
	match id.get_slice(":", 0):
		"voters":
			_voters_page(tl, lv, sim, c)
			return out
		"speak":
			_speech_page(tl, lv, sim, c, id.get_slice(":", 1))
			return out
		"offer":
			_offer_page(tl, lv, sim, c, who)
			return out
		"plea":
			out = _speak(tl, lv, sim, c, who, id.get_slice(":", 2), id.get_slice(":", 1) == "against")
		"buy":
			out = _buy(tl, lv, sim, c, who, int(id.get_slice(":", 1)))
		"vote":
			if _has_vote(tl, lv):
				var r: Dictionary = _op(lv, &"election_vote", {"campaign_id": int(c["id"]), "candidate_id": who})
				out = {"ok": bool(r["ok"]), "text": word("voted") if bool(r["ok"]) else ""}
				_pass(tl, lv, "vote", bool(r["ok"]))
		"stand":
			var r2: Dictionary = _op(lv, &"election_stand", {"campaign_id": int(c["id"]), "platform_id": id.get_slice(":", 1), "rank": int(tl.call(&"rank_of", lv)), "display_name": word("You")})
			out = {"ok": bool(r2["ok"]), "text": word("stood") if bool(r2["ok"]) else ""}
		"wait":
			var left := _hour("count") * 60 - posmod(ValleyOrientation.visible_minute(lv), 1440)
			tl.call(&"_pass_time", lv, left)
	refresh(tl, lv)
	_main(tl, lv, String(out["text"]))
	return out


static func _op(lv: Node, op: StringName, args: Dictionary) -> Dictionary:
	return (lv.get(&"session") as Object).call(&"submit_sim_command", TownLife._slot(lv), op, args) as Dictionary


func _pass(tl: Object, lv: Node, what: String, went: bool) -> void:
	if went:
		tl.call(&"_pass_time", lv, int((doc().get("minutes", {}) as Dictionary).get(what, 0)))


func _voters_page(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary) -> void:
	var facts: Array = []
	var ballots: Dictionary = sim.count(c)["ballots"]
	for e: Dictionary in _electors(c):
		var top := String(ballots[int(e["id"])]["candidate_id"])
		var next := -INF
		for k: Variant in (c["candidates"] as Dictionary).keys():
			if String(k) != top:
				next = maxf(next, sim.score_candidate_for_elector(c, e, c["candidates"][k]))
		var lead := float(ballots[int(e["id"])]["score_bp"]) - next
		facts.append({"k": String(e["name"]), "v": word("fact_voter", {"who": _name(c, top, TownLife._slot(lv)), "how": word("sure" if lead > 250.0 else ("likely" if lead > 100.0 else "unsure")),
			"care": String(((doc()["pleas"] as Dictionary)[care_of(sim, e)] as Dictionary)["care"])})})
	_show(tl, lv, {"title": word("voters_title"), "subtitle": _straw(sim, c, TownLife._slot(lv)), "body": word("voters_body"), "facts": facts,
		"choices": [_choice("back", word("back")), _choice("leave", word("leave"))], "show_hints": true})


static func _electors(c: Dictionary) -> Array:
	var ids := (c["electors"] as Dictionary).keys()
	ids.sort()
	return ids.map(func(i: Variant) -> Dictionary: return c["electors"][i])


func _speech_page(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary, side: String) -> void:
	var n := {}
	for e: Dictionary in _electors(c):
		n[care_of(sim, e)] = int(n.get(care_of(sim, e), 0)) + 1
	var choices: Array = []
	for p: String in (doc()["pleas"] as Dictionary).keys():
		choices.append(_choice("plea:%s:%s" % [side, p], String(doc()["pleas"][p]["label"]), word("plea_hint", {"n": int(n.get(p, 0))})))
	choices.append(_choice("back", word("back")))
	_show(tl, lv, {"title": word("speech_title"), "subtitle": "", "body": word("speech_body"), "facts": [], "choices": choices, "show_hints": true})


func _speak(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary, who: String, plea: String, against: bool) -> Dictionary:
	if not (doc()["pleas"] as Dictionary).has(plea):
		return {"ok": false, "text": ""}
	var r := _op(lv, &"election_speech", {"campaign_id": int(c["id"]), "platform_id": plea, "for_candidate": who, "against": against})
	if not bool(r["ok"]):
		return {"ok": false, "text": ""}
	var d := int((r["result"] as Dictionary)["delta_bp"])
	var text := word("speech_great" if d >= 150 else ("speech_good" if d > 0 else "speech_flat")) + " " + word("moved", {"now": _straw(sim, c, TownLife._slot(lv))})
	_pass(tl, lv, "speech", true)
	return {"ok": true, "text": text, "delta_bp": d}


func _offer_page(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary, who: String) -> void:
	var slot := TownLife._slot(lv)
	var money := TownLife.money_of(lv.get(&"session"), slot)
	var ballots: Dictionary = sim.count(c)["ballots"]
	var had: Array = (sim.acts_of(c, slot).get("bribes", []) as Array).map(func(b: Dictionary) -> int: return int(b["elector_id"]))
	var choices: Array = []
	for e: Dictionary in _electors(c):
		var id := int(e["id"])
		if String(ballots[id]["candidate_id"]) == who or id in had:
			continue
		var o := offer_of(e)
		var told := int(o["told"])
		var short := money < int(o["price"])
		choices.append(_choice("buy:%d" % id, word("buy_row", {"who": e["name"], "price": int(o["price"])}), word("short") if short else word("told_low" if told < 25 else ("told_mid" if told < 40 else "told_high")), not short))
	choices.append(_choice("back", word("back")))
	_show(tl, lv, {"title": word("buy_title"), "subtitle": _straw(sim, c, slot), "body": word("buy_body"), "facts": [], "choices": choices, "show_hints": true})


func _buy(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary, who: String, elector_id: int) -> Dictionary:
	if not (c["electors"] as Dictionary).has(elector_id):
		return {"ok": false, "text": ""}
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var e: Dictionary = c["electors"][elector_id]
	var told := tells(TownLife._seed(s), slot, int(c["town_day"]), e)
	var r := _op(lv, &"election_bribe", {"campaign_id": int(c["id"]), "elector_id": elector_id, "offer_units": int(offer_of(e)["price"]), "witnesses": int(told), "for_candidate": who})
	if not bool(r["ok"]):
		return {"ok": false, "text": ""}
	if told:
		TownLifeLog.of(s).add_fame(slot, TownLife.VALLEY_SID, int((doc()["fame"] as Dictionary).get("found_out", 0)))
	var text := word("found_out" if told else "bought", {"who": e["name"]}) + " " + word("moved", {"now": _straw(sim, c, slot)})
	_pass(tl, lv, "offer", true)
	return {"ok": true, "text": text, "told": told}
