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
	var zzt := Time.get_ticks_usec()
	return _ThemeData.int_table(DATA_SUB)


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


static func _hour(key: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int((doc().get("hours", {}) as Dictionary).get(key, 0))


static func _clock(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "%02d:00" % _hour(key)


# ------------------------------------------------------------------ the pure core

## The first election day on or after `day`.
static func next_day(day: int) -> int:
	var zzt := Time.get_ticks_usec()
	var cy: Dictionary = doc().get("cycle", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_election.gd next_day:65")
	var every := maxi(1, int(cy.get("every_days", 14)))
	zzt = LoadTrace.zz(zzt, "town_election.gd next_day:66")
	return day + posmod(int(cy.get("offset", 0)) - day, every)


## Who stands and who votes on election day `day` (pure): one of each pledge's people, and `voters` of the others with a voice.
## `names`: {key: name} of who is in town. {candidates: [{id, key, name, platform_id}], electors: [{id, key, name, traits, opinions}]}
static func roll(seed: int, day: int, names: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := doc()
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:73")
	var people: Dictionary = d.get("people", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:74")
	var keys: Array = people.keys()
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:75")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:76")
	var lot := func(k: int, i: int) -> float: return RealmRng.draw_f01(seed, 1, RealmRng.STREAM_TWN_LIFE, SALT + k * 64 + i, day)
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:77")
	var out := {"candidates": [], "electors": []}
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:78")
	var taken := {}
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:79")
	var pledges: Array = (d.get("pledges", {}) as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:80")
	pledges.sort()
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:81")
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
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:92")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:93")
	for i in keys.size():
		if names.has(keys[i]) and not taken.has(keys[i]):
			rows.append([float(lot.call(1, i)), i])
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:96")
	rows.sort()
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:97")
	var spread := int(d.get("opinion_bp", 0))
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:98")
	for r: Array in rows.slice(0, int(d.get("voters", 7))):
		var i := int(r[1])
		var k := String(keys[i])
		var op := {}
		for ci in (out["candidates"] as Array).size():
			op[String(out["candidates"][ci]["id"])] = RealmRng.draw_int_range(seed, 100 + i, RealmRng.STREAM_TWN_LIFE, SALT + 256 + ci, day, -spread, spread)
		(out["electors"] as Array).append({"id": i + 1, "key": k, "name": String(names[k]), "traits": (people[k]["traits"] as Dictionary).duplicate(), "opinions": op})
	zzt = LoadTrace.zz(zzt, "town_election.gd roll:105")
	return out


## The plea (a platform of the sim's) that moves this voter most.
static func care_of(sim: ElectionCampaignSim, elector: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var best := ""
	zzt = LoadTrace.zz(zzt, "town_election.gd care_of:111")
	var best_fit := -INF
	zzt = LoadTrace.zz(zzt, "town_election.gd care_of:112")
	for p: String in (doc().get("pleas", {}) as Dictionary).keys():
		var fit := ElectionCampaignSim._trait_fit(elector["traits"] as Dictionary, sim._platform_def(p).get("trait_weights", {}) as Dictionary)
		if fit > best_fit:
			best = p
			best_fit = fit
	zzt = LoadTrace.zz(zzt, "town_election.gd care_of:117")
	return best


## What a vote costs, and how likely the voter tells of it (hundredths): the honest ask more and tell sooner.
static func offer_of(elector: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o: Dictionary = doc().get("offer", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_election.gd offer_of:123")
	var honest := maxi(0, int((elector["traits"] as Dictionary).get("honest", 0)))
	zzt = LoadTrace.zz(zzt, "town_election.gd offer_of:124")
	return {"price": int(o.get("base", 60)) + roundi(honest * float(o.get("per_honest", 0.0))),
		"told": clampi(int(o.get("told_base", 10)) + roundi(honest * float(o.get("told_per_honest", 0.0))), int(o.get("told_min", 0)), int(o.get("told_max", 100)))}


static func tells(seed: int, slot: int, day: int, elector: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_int_range(seed, 200 + int(elector["id"]), RealmRng.STREAM_TWN_LIFE, SALT + 512 + slot, day, 0, 99) < int(offer_of(elector)["told"])


## What `slot` did to a counted (or running) vote: {acted, moved (votes that fell otherwise), turned (another would have won), other}.
static func swing(sim: ElectionCampaignSim, c: Dictionary, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var stood := (c["candidates"] as Dictionary).has("slot_%d" % slot)
	zzt = LoadTrace.zz(zzt, "town_election.gd swing:135")
	var acted := not sim.acts_of(c, slot).is_empty() or stood
	zzt = LoadTrace.zz(zzt, "town_election.gd swing:136")
	var with := sim.count(c)
	zzt = LoadTrace.zz(zzt, "town_election.gd swing:137")
	var bare := sim.count(c, slot)
	zzt = LoadTrace.zz(zzt, "town_election.gd swing:138")
	var moved := 0
	zzt = LoadTrace.zz(zzt, "town_election.gd swing:139")
	for e: Variant in (with["ballots"] as Dictionary).keys():
		moved += int(String(with["ballots"][e]["candidate_id"]) != String(bare["ballots"][e]["candidate_id"]))
	zzt = LoadTrace.zz(zzt, "town_election.gd swing:141")
	moved += int(String(sim.acts_of(c, slot).get("ballot", "")) != "")
	zzt = LoadTrace.zz(zzt, "town_election.gd swing:142")
	return {"acted": acted, "stood": stood, "moved": moved, "turned": acted and String(with["winner_id"]) != String(bare["winner_id"]), "other": String(bare["winner_id"])}


# ------------------------------------------------------------------ the campaign

static func _home(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return not AwayTown.is_away(lv)


static func _seat(s: Object) -> String:
	var zzt := Time.get_ticks_usec()
	return "seat_%d" % maxi(1, int(s.get(&"active_settlement_id")))


static func _sim(lv: Node) -> ElectionCampaignSim:
	var zzt := Time.get_ticks_usec()
	return (lv.get(&"session") as Object).call(&"ensure_election_sim", TownLife._slot(lv)) as ElectionCampaignSim


func _kept_away(tl: Object, lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return (tl.call(&"crises_at", lv, TownLife.VALLEY_SID) as Array).any(func(x: Variant) -> bool: return x in (doc().get("stay_away", []) as Array))


## The town's people by key: {name, look}; only those the levy has not taken.
func _names(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "town_election.gd _names:166")
	var t: Variant = (ai as Object).get(&"table") if ai is Object and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "town_election.gd _names:167")
	if not (t is ResidentScheduleTable):
		return {}
	zzt = LoadTrace.zz(zzt, "town_election.gd _names:169")
	var table := t as ResidentScheduleTable
	zzt = LoadTrace.zz(zzt, "town_election.gd _names:170")
	if _names_for != table.get_instance_id():
		_names_for = table.get_instance_id()
		_names_of = {}
		for p: Dictionary in table.people:
			_names_of[String(p["key"])] = {"name": String(p["speaker"]), "look": p["look"]}
	zzt = LoadTrace.zz(zzt, "town_election.gd _names:175")
	var out := {}
	zzt = LoadTrace.zz(zzt, "town_election.gd _names:176")
	for k: String in _names_of.keys():
		if not table.absent.has(k):
			out[k] = String(_names_of[k]["name"])
	zzt = LoadTrace.zz(zzt, "town_election.gd _names:179")
	return out


## The campaign of the town for election day `day`, opened when there is none yet. {} when it cannot be.
func campaign(tl: Object, lv: Node, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:185")
	var sim := _sim(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:186")
	var c := sim.town_campaign(_seat(s), day) if sim != null else {}
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:187")
	if not c.is_empty() or sim == null:
		return c
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:189")
	for o: Dictionary in sim.campaigns.values():      # put off to a later day: what was said and paid in it stands, no other opens
		if String(o["seat_id"]) == _seat(s) and String(o["state"]) == "open" and int(o.get("town_day", -1)) > day:
			return {}
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:192")
	var r := roll(TownLife._seed(s), day, _names(lv))
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:193")
	if (r["candidates"] as Array).size() < 2 or (r["electors"] as Array).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:195")
	var limits := (doc().get("limits", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:196")
	limits["count_hour"] = _hour("count")
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:197")
	sim.open_town_campaign(_seat(s), int(s.get(&"active_settlement_id")), r["electors"], r["candidates"], day, day - TownLife.today(lv), limits)
	zzt = LoadTrace.zz(zzt, "town_election.gd campaign:198")
	return sim.town_campaign(_seat(s), day)


## Today's campaign (running or counted) while the hustings stand: on the day, from `hours.from` to `hours.until`.
func here(tl: Object, lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var day := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd here:204")
	var h := TownLife.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd here:205")
	if next_day(day) != day or h < _hour("from") or h >= _hour("until") or not _home(lv) or _kept_away(tl, lv):
		return {}
	zzt = LoadTrace.zz(zzt, "town_election.gd here:207")
	return campaign(tl, lv, day)


## On the frame, once a game minute: counts what is due, opens what comes, tells the outcome, sets up the hustings.
func tick(tl: Object, lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_election.gd tick:213")
	if s == null or lv.get(&"world") == null:
		return
	zzt = LoadTrace.zz(zzt, "town_election.gd tick:215")
	var m := ValleyOrientation.visible_minute(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd tick:216")
	var sig := "%d:%d" % [s.get_instance_id(), (s.get(&"election_sim") as Object).get_instance_id() if s.get(&"election_sim") != null else 0]
	zzt = LoadTrace.zz(zzt, "town_election.gd tick:217")
	if m == _minute and sig == _sig:
		return
	zzt = LoadTrace.zz(zzt, "town_election.gd tick:219")
	_minute = m
	zzt = LoadTrace.zz(zzt, "town_election.gd tick:220")
	_sig = sig
	zzt = LoadTrace.zz(zzt, "town_election.gd tick:221")
	refresh(tl, lv)


func refresh(tl: Object, lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_election.gd refresh:226")
	var day := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd refresh:227")
	var hour := TownLife.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd refresh:228")
	var soon := next_day(day)
	zzt = LoadTrace.zz(zzt, "town_election.gd refresh:229")
	var near := soon == day or (soon == day + 1 and hour >= _hour("eve"))
	zzt = LoadTrace.zz(zzt, "town_election.gd refresh:230")
	var staged: Variant = s.get(&"_staged_election_state")
	zzt = LoadTrace.zz(zzt, "town_election.gd refresh:231")
	if _home(lv) and (near or s.get(&"election_sim") != null or (staged is Dictionary and not (staged as Dictionary).is_empty())):
		_count_due(tl, lv, day, hour)
		var c := campaign(tl, lv, soon)
		if not c.is_empty() and String(c["state"]) == "closed":
			_tell(lv, c)
		elif not c.is_empty() and near and not bool(c.get("cried", false)) and not _kept_away(tl, lv):
			c["cried"] = true
			ValleyCouncil.of(s)._proclaim(word("eve_title"), _eve_words(tl, lv, c, soon == day), "election:%d" % soon)
	zzt = LoadTrace.zz(zzt, "town_election.gd refresh:239")
	_post(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd refresh:240")
	_draw(tl, lv)


## Counts every town campaign whose hour is past; one that falls due under siege or in a plague is put off to the next day.
func _count_due(tl: Object, lv: Node, day: int, hour: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_election.gd _count_due:246")
	var sim := _sim(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _count_due:247")
	var ids := sim.campaigns.keys()
	zzt = LoadTrace.zz(zzt, "town_election.gd _count_due:248")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "town_election.gd _count_due:249")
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
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:268")
	var win: Dictionary = (c["candidates"] as Dictionary)[String(sim.count(c)["winner_id"])]
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:269")
	var w_slot := int(win.get("slot", -1))
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:270")
	c["held"] = false
	# The winner's own command where a player wins: the ripples raise the slot that asked.
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:272")
	s.call(&"submit_sim_command", w_slot if w_slot >= 0 else TownLife._slot(lv), &"election_tally", {"campaign_id": int(c["id"])})
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:273")
	if String(c["state"]) != "closed":
		c["held"] = true
		return
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:276")
	var ledger := ValleyCouncil.of(s).ledger()
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:277")
	var key := String(win["id"])
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:278")
	var pl: Dictionary = (doc()["pledges"] as Dictionary).get(String(win["platform_id"]), {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:279")
	if ledger != null and not planted_no_chair:
		var who := {"slot": w_slot, "name": String(win["name"])}
		if w_slot < 0:
			who = {"id": CHAIR_ID + (doc()["people"] as Dictionary).keys().find(key), "name": String(win["name"]), "role": word("chair"),
				"traits": ((doc()["people"] as Dictionary)[key] as Dictionary)["traits"], "pledge": String(pl.get("motion", ""))}
		ledger.set_town_chair(int(c["settlement_id"]), who)
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:285")
	var ref := "election:%d" % int(c["town_day"])
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:286")
	c["kept"] = ValleyCouncil.of(s).enact_pledge(String(pl.get("motion", "")), ref, int((doc()["cycle"] as Dictionary).get("every_days", 14)))
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:287")
	ValleyCouncil.of(s)._proclaim(_title(c, w_slot), _votes_line(c, w_slot) + " " + _follows(c), ref)
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:288")
	var fame: Dictionary = doc().get("fame", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_election.gd _count:289")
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
	var zzt := Time.get_ticks_usec()
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _tell:304")
	var rec := TownLifeLog.of(lv.get(&"session")).part(slot, PART)
	zzt = LoadTrace.zz(zzt, "town_election.gd _tell:305")
	if int(rec.get("told", -1)) == int(c["town_day"]):
		return
	zzt = LoadTrace.zz(zzt, "town_election.gd _tell:307")
	rec["told"] = int(c["town_day"])
	zzt = LoadTrace.zz(zzt, "town_election.gd _tell:308")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "town_election.gd _tell:309")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", outcome(lv, c))


# ------------------------------------------------------------------ words

static func _name(c: Dictionary, id: String, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return word("you") if slot >= 0 and id == "slot_%d" % slot else String(((c["candidates"] as Dictionary).get(id, {}) as Dictionary).get("name", ""))


static func _pledge(platform: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (doc().get("pledges", {}) as Dictionary).get(platform, {}) as Dictionary


func _town(tl: Object, lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	return String((tl.call(&"town_of", lv, TownLife.VALLEY_SID) as Dictionary).get("name", ""))


func _eve_words(tl: Object, lv: Node, c: Dictionary, today: bool) -> String:
	var zzt := Time.get_ticks_usec()
	var ids := (c["candidates"] as Dictionary).keys().filter(func(k: Variant) -> bool: return not String(k).begins_with("slot_"))
	zzt = LoadTrace.zz(zzt, "town_election.gd _eve_words:329")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "town_election.gd _eve_words:330")
	if ids.size() < 2:
		return ""
	zzt = LoadTrace.zz(zzt, "town_election.gd _eve_words:332")
	var a: Dictionary = c["candidates"][ids[0]]
	zzt = LoadTrace.zz(zzt, "town_election.gd _eve_words:333")
	var b: Dictionary = c["candidates"][ids[1]]
	zzt = LoadTrace.zz(zzt, "town_election.gd _eve_words:334")
	return word("today" if today else "eve", {"town": _town(tl, lv), "a": a["name"], "b": b["name"], "pa": _pledge(String(a["platform_id"])).get("short", ""),
		"pb": _pledge(String(b["platform_id"])).get("short", ""), "count": _clock("count")})


## "Tomorrow the town chooses ..." from `hours.eve` on the day before, "today" until the count, the outcome after; "" else.
func eve_line(tl: Object, lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var day := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd eve_line:341")
	var soon := next_day(day)
	zzt = LoadTrace.zz(zzt, "town_election.gd eve_line:342")
	if not _home(lv) or _kept_away(tl, lv) or not (soon == day or (soon == day + 1 and TownLife.hour_of(lv) >= _hour("eve"))):
		return ""
	zzt = LoadTrace.zz(zzt, "town_election.gd eve_line:344")
	var c := campaign(tl, lv, soon)
	zzt = LoadTrace.zz(zzt, "town_election.gd eve_line:345")
	if c.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_election.gd eve_line:347")
	return outcome(lv, c) if String(c["state"]) == "closed" else _eve_words(tl, lv, c, soon == day)


func extra_body(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return eve_line(tl, lv) if String(biz.get("sid", "")) == TownLife.VALLEY_SID else ""


## "4 to 3", the most first.
static func votes_words(votes: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var ns := votes.values().filter(func(n: Variant) -> bool: return int(n) > 0 or votes.size() < 3)
	zzt = LoadTrace.zz(zzt, "town_election.gd votes_words:357")
	ns.sort()
	zzt = LoadTrace.zz(zzt, "town_election.gd votes_words:358")
	ns.reverse()
	zzt = LoadTrace.zz(zzt, "town_election.gd votes_words:359")
	return word("to").join(PackedStringArray(ns.map(func(n: Variant) -> String: return str(int(n)))))


static func _title(c: Dictionary, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var w := String(c["winner_id"])
	zzt = LoadTrace.zz(zzt, "town_election.gd _title:364")
	return word("result_title_you") if w == "slot_%d" % slot else word("result_title", {"who": c["candidates"][w]["name"]})


static func _votes_line(c: Dictionary, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var w := String(c["winner_id"])
	zzt = LoadTrace.zz(zzt, "town_election.gd _votes_line:369")
	var v := votes_words((c["tally"] as Dictionary)["votes"] as Dictionary)
	zzt = LoadTrace.zz(zzt, "town_election.gd _votes_line:370")
	return word("result_you", {"votes": v}) if w == "slot_%d" % slot else word("result", {"who": c["candidates"][w]["name"], "votes": v})


## What follows in town: the promise carried out, or that the council has it in force already.
static func _follows(c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String(_pledge(String(c["candidates"][String(c["winner_id"])]["platform_id"])).get("done" if bool(c.get("kept", true)) else "already", "")), {"part": word("part")})


## TownLife's price hook: where the council had the promise in force already, the winner eases the town's own shops instead, until
## the next choosing. Read from the counted campaign, nothing of its own is kept.
func price_bp(_tl: Object, lv: Node, biz: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_election.gd price_bp:382")
	var sim: ElectionCampaignSim = s.get(&"election_sim") as ElectionCampaignSim if s != null else null
	zzt = LoadTrace.zz(zzt, "town_election.gd price_bp:383")
	if sim == null or String(biz.get("sid", "")) != TownLife.VALLEY_SID:
		return 0
	zzt = LoadTrace.zz(zzt, "town_election.gd price_bp:385")
	var day := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd price_bp:386")
	var last := {}
	zzt = LoadTrace.zz(zzt, "town_election.gd price_bp:387")
	for c: Dictionary in sim.campaigns.values():
		if String(c["seat_id"]) == _seat(s) and String(c["state"]) == "closed" and int(c.get("town_day", -1)) > int(last.get("town_day", -1)):
			last = c
	zzt = LoadTrace.zz(zzt, "town_election.gd price_bp:390")
	return int(doc().get("already_bp", 0)) if not last.is_empty() and not bool(last.get("kept", true)) and day < next_day(int(last["town_day"]) + 1) else 0


## What came of it for this slot: who won and by how much, what the slot's words and money did to it, what follows in town.
func outcome(lv: Node, c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var sim := _sim(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd outcome:396")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd outcome:397")
	var w := String(c["winner_id"])
	zzt = LoadTrace.zz(zzt, "town_election.gd outcome:398")
	var out: Array[String] = [_votes_line(c, slot)]
	zzt = LoadTrace.zz(zzt, "town_election.gd outcome:399")
	var sw := swing(sim, c, slot)
	zzt = LoadTrace.zz(zzt, "town_election.gd outcome:400")
	if bool(sw["turned"]):
		out.append(word("how_turned", {"who": _name(c, String(sw["other"]), -1)}))
	elif bool(sw["acted"]):
		out.append(word("how_moved", {"n": int(sw["moved"])}) if int(sw["moved"]) > 0 else word("how_none"))
	zzt = LoadTrace.zz(zzt, "town_election.gd outcome:404")
	var sp: Dictionary = sim.acts_of(c, slot).get("speech", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_election.gd outcome:405")
	if String(sp.get("candidate_id", "")) == w and bool(sp.get("against", false)):
		out.append(word("how_against", {"who": _name(c, w, -1)}))
	zzt = LoadTrace.zz(zzt, "town_election.gd outcome:407")
	out.append(_follows(c))
	zzt = LoadTrace.zz(zzt, "town_election.gd outcome:408")
	return " ".join(PackedStringArray(out))


# ------------------------------------------------------------------ where they stand

## The hustings' three places, once for a journey: the table in the middle and a candidate on either side, facing the middle of
## the square, clear of walls, stalls and doors.
func stands(tl: Object, lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:417")
	if not (ai is Object) or not is_instance_valid(ai):
		return []
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:419")
	var nav: Variant = (ai as Object).get(&"nav")
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:420")
	var key := "%d:%s" % [(ai as Object).get_instance_id(), nav != null]
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:421")
	if key == _stands_key:
		return _stands
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:423")
	var fronts := TownVisitors._fronts(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:424")
	if fronts.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:426")
	_stands_key = key
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:427")
	_stands = []
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:428")
	var c := TownVisitors._middle(fronts)
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:429")
	var taken: Array = ((tl.call(&"valley_town", lv) as Dictionary).get("places", []) as Array).map(func(p: Dictionary) -> Vector3: return p["pos"])
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:430")
	taken.append_array(fronts)
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:431")
	var gap := float(doc().get("apart_m", 2.6))
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:432")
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
	zzt = LoadTrace.zz(zzt, "town_election.gd stands:444")
	return _stands


## Who is to be met on the square now: [{id, pos, yaw}], the table and the two candidates.
func meets(tl: Object, lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var c := here(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd meets:450")
	var at := stands(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd meets:451")
	if c.is_empty() or at.size() < 3:
		return []
	zzt = LoadTrace.zz(zzt, "town_election.gd meets:453")
	var out: Array = [{"id": CLERK, "pos": at[0]["pos"], "yaw": at[0]["yaw"]}]
	zzt = LoadTrace.zz(zzt, "town_election.gd meets:454")
	if String(c["state"]) == "open":
		var ids := (c["candidates"] as Dictionary).keys().filter(func(k: Variant) -> bool: return not String(k).begins_with("slot_"))
		ids.sort()
		for i in mini(ids.size(), at.size() - 1):
			out.append({"id": String(ids[i]), "pos": at[i + 1]["pos"], "yaw": at[i + 1]["yaw"]})
	zzt = LoadTrace.zz(zzt, "town_election.gd meets:459")
	return out


## The candidates leave their day's work for the hustings (their own bodies are indoors while they are drawn there), and those
## who vote come to the square. Only this part writes the table's `posted`.
func _post(tl: Object, lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "town_election.gd _post:466")
	var t: Variant = (ai as Object).get(&"table") if ai is Object and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "town_election.gd _post:467")
	if not (t is ResidentScheduleTable):
		return
	zzt = LoadTrace.zz(zzt, "town_election.gd _post:469")
	var posted := {}
	zzt = LoadTrace.zz(zzt, "town_election.gd _post:470")
	var c := here(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _post:471")
	if not c.is_empty() and String(c["state"]) == "open":
		for k: Variant in (c["candidates"] as Dictionary).keys():
			posted[String(k)] = {"zone": "homes", "activity": "at_home"}
		if TownLife.hour_of(lv) >= _hour("crowd"):
			var keys: Array = (doc()["people"] as Dictionary).keys()
			keys.sort()
			for e: Dictionary in (c["electors"] as Dictionary).values():
				posted[String(keys[int(e["id"]) - 1])] = {"zone": "market", "activity": "browsing"}
	zzt = LoadTrace.zz(zzt, "town_election.gd _post:479")
	var seated := TownCouncilHall.seated_resident(lv)          # the chosen councillor sits in the chamber this evening, not on his bench
	zzt = LoadTrace.zz(zzt, "town_election.gd _post:480")
	if seated != "":
		posted[seated] = {"zone": "homes", "activity": "at_home"}
	zzt = LoadTrace.zz(zzt, "town_election.gd _post:482")
	(t as ResidentScheduleTable).posted = posted


## The resident who holds the town's chair, by the id `_count` gave him ("" for the realm's own people and a player).
static func resident_of(councillor_id: int) -> String:
	var zzt := Time.get_ticks_usec()
	var keys := (doc()["people"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "town_election.gd resident_of:488")
	var i := councillor_id - CHAIR_ID
	zzt = LoadTrace.zz(zzt, "town_election.gd resident_of:489")
	return String(keys[i]) if i >= 0 and i < keys.size() else ""


func _draw(tl: Object, lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var ms := meets(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:494")
	var key := ",".join(PackedStringArray(ms.map(func(m: Dictionary) -> String: return "%s@%s" % [m["id"], m["pos"]])))
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:495")
	if key == _drawn:
		return
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:497")
	_drawn = key
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:498")
	look = {}
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:499")
	var old := lv.get_node_or_null(NODE)
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:500")
	if old != null:
		old.name = NODE + "Gone"
		old.queue_free()
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:503")
	if ms.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:505")
	var h := StandIns.make(lv, NODE)
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:506")
	var props: Dictionary = doc().get("stand", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_election.gd _draw:507")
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
	var zzt := Time.get_ticks_usec()
	var reach := float(doc().get("reach_m", 2.4))
	zzt = LoadTrace.zz(zzt, "town_election.gd part_candidates:531")
	return meets(tl, lv).filter(func(m: Dictionary) -> bool: return Vector2(m["pos"].x - pos.x, m["pos"].z - pos.z).length() <= reach) \
		.map(func(m: Dictionary) -> Dictionary: return {"id": String(m["id"]), "pos": m["pos"], "reach": reach})


func part_prompt(tl: Object, lv: Node, id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var c := here(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd part_prompt:537")
	if c.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_election.gd part_prompt:539")
	if id == CLERK:
		return word("prompt_clerk", {"count": _clock("count")}) if String(c["state"]) == "open" else word("prompt_clerk_done", {"who": _name(c, String(c["winner_id"]), TownLife._slot(lv))})
	zzt = LoadTrace.zz(zzt, "town_election.gd part_prompt:541")
	return word("prompt_candidate", {"who": _name(c, id, -1), "pledge": _pledge(String(c["candidates"][id]["platform_id"])).get("short", "")}) if (c["candidates"] as Dictionary).has(id) else ""


func part_open(tl: Object, lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	_at = id
	zzt = LoadTrace.zz(zzt, "town_election.gd part_open:546")
	_main(tl, lv, "")


# ------------------------------------------------------------------ the cards

## Why no more talking of prices and pledges just now: a fight, or the day is over ("" when it can go on).
func _now(tl: Object, lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {} if ValleyRest.fight_refusal(lv, TownLife._slot(lv)) != "" else here(tl, lv)


func _has_vote(tl: Object, lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if int(tl.call(&"rank_of", lv)) >= int(doc().get("vote_min_rank", 1)):
		return true
	zzt = LoadTrace.zz(zzt, "town_election.gd _has_vote:559")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_election.gd _has_vote:560")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _has_vote:561")
	var prog: Variant = s.get(&"progression")
	zzt = LoadTrace.zz(zzt, "town_election.gd _has_vote:562")
	if prog is ProgressionWorld and not (prog as ProgressionWorld).property_deeds.get_slot_deeds(slot).is_empty():
		return true
	zzt = LoadTrace.zz(zzt, "town_election.gd _has_vote:564")
	return (tl.call(&"businesses", lv) as Array).any(func(b: Dictionary) -> bool: return String(b["sid"]) == TownLife.VALLEY_SID and TownOwn.owns(TownLifeLog.of(s).part(slot, TownOwn.PART), String(b["bid"])))


func _show(tl: Object, lv: Node, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	tl.call(&"open_part_page", lv, {"bid": "election:" + _at, "sid": TownLife.VALLEY_SID, "kind": "", "name": "", "keeper": ""}, PART, spec)


func _choice(id: String, text: String, hint := "", on := true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": PART + ":" + id if id != "leave" else id, "text": text, "enabled": on, "hint": hint}


func _straw(sim: ElectionCampaignSim, c: Dictionary, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var v: Dictionary = sim.count(c)["votes"]
	zzt = LoadTrace.zz(zzt, "town_election.gd _straw:577")
	var ids := v.keys()
	zzt = LoadTrace.zz(zzt, "town_election.gd _straw:578")
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(v[a]) > int(v[b]) or (int(v[a]) == int(v[b]) and String(a) < String(b)))
	zzt = LoadTrace.zz(zzt, "town_election.gd _straw:579")
	return ", ".join(PackedStringArray(ids.map(func(k: Variant) -> String: return "%s %d" % [_name(c, String(k), slot), int(v[k])])))


func _did(sim: ElectionCampaignSim, c: Dictionary, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var a := sim.acts_of(c, slot)
	zzt = LoadTrace.zz(zzt, "town_election.gd _did:584")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_election.gd _did:585")
	var sp: Dictionary = a.get("speech", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_election.gd _did:586")
	if not sp.is_empty():
		out.append(word("did_against" if bool(sp["against"]) else "did_speech", {"who": _name(c, String(sp["candidate_id"]), slot)}))
	zzt = LoadTrace.zz(zzt, "town_election.gd _did:588")
	for b: Dictionary in (a.get("bribes", []) as Array):
		out.append(word("did_bribe", {"who": String(((c["electors"] as Dictionary)[int(b["elector_id"])] as Dictionary)["name"])}))
	zzt = LoadTrace.zz(zzt, "town_election.gd _did:590")
	if String(a.get("ballot", "")) != "":
		out.append(word("did_vote", {"who": _name(c, String(a["ballot"]), slot)}))
	zzt = LoadTrace.zz(zzt, "town_election.gd _did:592")
	return ", ".join(PackedStringArray(out))


## The table's or a candidate's own page. After the count there is one page: what came of it.
func _main(tl: Object, lv: Node, said: String) -> void:
	var zzt := Time.get_ticks_usec()
	var c := here(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:598")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:599")
	if c.is_empty():
		tl.call(&"choose", lv, "leave")
		return
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:602")
	var sim := _sim(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:603")
	if String(c["state"]) == "closed":
		var w := String(c["winner_id"])
		_show(tl, lv, {"title": _title(c, slot), "subtitle": word("subtitle_clerk", {"town": _town(tl, lv)}), "body": outcome(lv, c),
			"facts": [{"k": word("fact_chair"), "v": word("fact_chair_v", {"who": _name(c, w, slot), "pledge": _pledge(String(c["candidates"][w]["platform_id"])).get("short", "")})}],
			"choices": [_choice("leave", word("leave"))], "show_hints": true})
		return
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:609")
	var acts := sim.acts_of(c, slot)
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:610")
	var me := "slot_%d" % slot
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:611")
	var stood := (c["candidates"] as Dictionary).has(me)
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:612")
	var facts: Array = [{"k": word("fact_now"), "v": _straw(sim, c, slot)}]
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:613")
	if _did(sim, c, slot) != "":
		facts.append({"k": word("fact_yours"), "v": _did(sim, c, slot)})
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:615")
	facts.append({"k": TownCatalog.word("fact_purse"), "v": VoiceWords.money(TownLife.money_of(lv.get(&"session"), slot))})  # theme-lint: ok (a key into the theme's words)
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:616")
	var spec := {"facts": facts, "show_hints": true}
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:617")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:618")
	var spoke := not (acts.get("speech", {}) as Dictionary).is_empty()
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:619")
	var more := (acts.get("bribes", []) as Array).size() < int((c["limits"] as Dictionary).get("bribes", 0))
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:620")
	var may := _has_vote(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:621")
	var voted := String(acts.get("ballot", "")) != ""
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:622")
	var who := me if _at == CLERK else _at
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:623")
	var nm := _name(c, who, slot)
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:624")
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
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:638")
	if _at != CLERK or stood:
		var self_ := who == me
		choices.append(_choice("speak:for", word("for_self") if self_ else word("for", {"who": nm}), word("spoken") if spoke else word("for_hint"), not spoke))
		if not self_:
			choices.append(_choice("speak:against", word("against", {"who": nm}), word("spoken") if spoke else word("against_hint", {"who": nm}), not spoke))
		choices.append(_choice("offer", word("buy_self") if self_ else word("buy", {"who": nm}), word("buy_none") if not more else word("buy_hint_self" if self_ else "buy_hint", {"who": nm}), more))
		choices.append(_choice("vote", word("vote_self") if self_ else word("vote", {"who": nm}), word("vote_done") if voted else (word("vote_hint") if may else word("vote_no")), may and not voted))
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:645")
	if _at == CLERK:
		choices.append(_choice("wait", word("wait"), word("wait_hint", {"count": _clock("count")})))
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:647")
	choices.append(_choice("leave", word("leave")))
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:648")
	if said != "":
		spec["body"] = said
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:650")
	spec["choices"] = choices
	zzt = LoadTrace.zz(zzt, "town_election.gd _main:651")
	_show(tl, lv, spec)


func choose(tl: Object, lv: Node, _biz: Dictionary, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var id := choice.substr(PART.length() + 1)
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:656")
	var c := _now(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:657")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:658")
	if c.is_empty() or String(c["state"]) != "open":
		_main(tl, lv, "")
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:661")
	var sim := _sim(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:662")
	var who := "slot_%d" % slot if _at == CLERK else _at
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:663")
	var out := {"ok": true, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:664")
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
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:689")
	refresh(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:690")
	_main(tl, lv, String(out["text"]))
	zzt = LoadTrace.zz(zzt, "town_election.gd choose:691")
	return out


static func _op(lv: Node, op: StringName, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (lv.get(&"session") as Object).call(&"submit_sim_command", TownLife._slot(lv), op, args) as Dictionary


func _pass(tl: Object, lv: Node, what: String, went: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if went:
		tl.call(&"_pass_time", lv, int((doc().get("minutes", {}) as Dictionary).get(what, 0)))


func _voters_page(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "town_election.gd _voters_page:705")
	var ballots: Dictionary = sim.count(c)["ballots"]
	zzt = LoadTrace.zz(zzt, "town_election.gd _voters_page:706")
	for e: Dictionary in _electors(c):
		var top := String(ballots[int(e["id"])]["candidate_id"])
		var next := -INF
		for k: Variant in (c["candidates"] as Dictionary).keys():
			if String(k) != top:
				next = maxf(next, sim.score_candidate_for_elector(c, e, c["candidates"][k]))
		var lead := float(ballots[int(e["id"])]["score_bp"]) - next
		facts.append({"k": String(e["name"]), "v": word("fact_voter", {"who": _name(c, top, TownLife._slot(lv)), "how": word("sure" if lead > 250.0 else ("likely" if lead > 100.0 else "unsure")),
			"care": String(((doc()["pleas"] as Dictionary)[care_of(sim, e)] as Dictionary)["care"])})})
	zzt = LoadTrace.zz(zzt, "town_election.gd _voters_page:715")
	_show(tl, lv, {"title": word("voters_title"), "subtitle": _straw(sim, c, TownLife._slot(lv)), "body": word("voters_body"), "facts": facts,
		"choices": [_choice("back", word("back")), _choice("leave", word("leave"))], "show_hints": true})


static func _electors(c: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var ids := (c["electors"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "town_election.gd _electors:721")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "town_election.gd _electors:722")
	return ids.map(func(i: Variant) -> Dictionary: return c["electors"][i])


func _speech_page(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary, side: String) -> void:
	var zzt := Time.get_ticks_usec()
	var n := {}
	zzt = LoadTrace.zz(zzt, "town_election.gd _speech_page:727")
	for e: Dictionary in _electors(c):
		n[care_of(sim, e)] = int(n.get(care_of(sim, e), 0)) + 1
	zzt = LoadTrace.zz(zzt, "town_election.gd _speech_page:729")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_election.gd _speech_page:730")
	for p: String in (doc()["pleas"] as Dictionary).keys():
		choices.append(_choice("plea:%s:%s" % [side, p], String(doc()["pleas"][p]["label"]), word("plea_hint", {"n": int(n.get(p, 0))})))
	zzt = LoadTrace.zz(zzt, "town_election.gd _speech_page:732")
	choices.append(_choice("back", word("back")))
	zzt = LoadTrace.zz(zzt, "town_election.gd _speech_page:733")
	_show(tl, lv, {"title": word("speech_title"), "subtitle": "", "body": word("speech_body"), "facts": [], "choices": choices, "show_hints": true})


func _speak(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary, who: String, plea: String, against: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (doc()["pleas"] as Dictionary).has(plea):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_election.gd _speak:739")
	var r := _op(lv, &"election_speech", {"campaign_id": int(c["id"]), "platform_id": plea, "for_candidate": who, "against": against})
	zzt = LoadTrace.zz(zzt, "town_election.gd _speak:740")
	if not bool(r["ok"]):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_election.gd _speak:742")
	var d := int((r["result"] as Dictionary)["delta_bp"])
	zzt = LoadTrace.zz(zzt, "town_election.gd _speak:743")
	var text := word("speech_great" if d >= 150 else ("speech_good" if d > 0 else "speech_flat")) + " " + word("moved", {"now": _straw(sim, c, TownLife._slot(lv))})
	zzt = LoadTrace.zz(zzt, "town_election.gd _speak:744")
	_pass(tl, lv, "speech", true)
	zzt = LoadTrace.zz(zzt, "town_election.gd _speak:745")
	return {"ok": true, "text": text, "delta_bp": d}


func _offer_page(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary, who: String) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _offer_page:750")
	var money := TownLife.money_of(lv.get(&"session"), slot)
	zzt = LoadTrace.zz(zzt, "town_election.gd _offer_page:751")
	var ballots: Dictionary = sim.count(c)["ballots"]
	zzt = LoadTrace.zz(zzt, "town_election.gd _offer_page:752")
	var had: Array = (sim.acts_of(c, slot).get("bribes", []) as Array).map(func(b: Dictionary) -> int: return int(b["elector_id"]))
	zzt = LoadTrace.zz(zzt, "town_election.gd _offer_page:753")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_election.gd _offer_page:754")
	for e: Dictionary in _electors(c):
		var id := int(e["id"])
		if String(ballots[id]["candidate_id"]) == who or id in had:
			continue
		var o := offer_of(e)
		var told := int(o["told"])
		var short := money < int(o["price"])
		choices.append(_choice("buy:%d" % id, word("buy_row", {"who": e["name"], "price": int(o["price"])}), word("short") if short else word("told_low" if told < 25 else ("told_mid" if told < 40 else "told_high")), not short))
	zzt = LoadTrace.zz(zzt, "town_election.gd _offer_page:762")
	choices.append(_choice("back", word("back")))
	zzt = LoadTrace.zz(zzt, "town_election.gd _offer_page:763")
	_show(tl, lv, {"title": word("buy_title"), "subtitle": _straw(sim, c, slot), "body": word("buy_body"), "facts": [], "choices": choices, "show_hints": true})


func _buy(tl: Object, lv: Node, sim: ElectionCampaignSim, c: Dictionary, who: String, elector_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (c["electors"] as Dictionary).has(elector_id):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:769")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:770")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:771")
	var e: Dictionary = c["electors"][elector_id]
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:772")
	var told := tells(TownLife._seed(s), slot, int(c["town_day"]), e)
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:773")
	var r := _op(lv, &"election_bribe", {"campaign_id": int(c["id"]), "elector_id": elector_id, "offer_units": int(offer_of(e)["price"]), "witnesses": int(told), "for_candidate": who})
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:774")
	if not bool(r["ok"]):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:776")
	if told:
		TownLifeLog.of(s).add_fame(slot, TownLife.VALLEY_SID, int((doc()["fame"] as Dictionary).get("found_out", 0)))
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:778")
	var text := word("found_out" if told else "bought", {"who": e["name"]}) + " " + word("moved", {"now": _straw(sim, c, slot)})
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:779")
	_pass(tl, lv, "offer", true)
	zzt = LoadTrace.zz(zzt, "town_election.gd _buy:780")
	return {"ok": true, "text": text, "told": told}
