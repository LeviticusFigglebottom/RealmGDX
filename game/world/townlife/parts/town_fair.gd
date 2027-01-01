class_name TownFair
extends RefCounted
## Cloud CT, row A110: the fair. Once in each season, on the first day of that season's feast (without one, on the market day
## nearest the season's middle), the walked town has a fair, spoken of for days before: more of the visiting traders come (TownVisitors), each with one rare thing sold on no other day (their
## file's `rare` row, TownModel.rows_of), and two games stand on the square by the interact key.
##   the butts   three arrows, each at a mark of the player's choosing (more points, longer odds), with the wind as it is or once
##               waited for; what must be beaten is what the town's own people have shot, by the same rules
##   the ring    a bout by the arena's own rules (TownArena.new_duel, duel_round) against one of the town, whose habit is told
## The odds on the buttons are the odds that are thrown: the player's own level of the skill (the weapon skills the arena reads).
## One try each at each fair for a few coppers; a bounded prize, a keepsake and a name. Who does not win sees one of the town win.
##
## The day is no calendar of its own: TownRhythm's holidays of the town's culture and its market days (`fair_on`, pure).
## Nothing of it under siege or in a plague (the traders' `stay_away`), nor when hunger or fire keeps the town from its feast; where
## the nights are hungry it goes by the season's own name and is a thing of the day (`as_kept`). Everything drawn is a function of the seed and the day,
## so a load finds the same wind, arrows and rivals. Per slot in TownLifeLog part "fair": {day (the fair's), shots [points],
## paid, waited, ring_paid, ring_won, duel (the arena's), told, wins {butts, ring}}.
## RNG: RealmRng STREAM_TWN_LIFE, keys 0x7600.. (this part's namespace); the bout's rounds are the arena's.

const _ThemeData = preload("res://themes/theme_data.gd")
const JK := preload("res://core/journey_knobs.gd")
const DATA_SUB := "towns/fair.json"
const PART := "fair"
const SALT := 0x7600
const NODE := "TownFair"
const GAMES: Array[String] = ["butts", "ring"]
const TRIES := 240          # bouts fought out to say an honest chance

## The planted fault (tests): true lets a second try be paid for at the same fair.
static var planted_twice := false
## The planted fault (tests): the fair on the market day nearest the feast, under the feast's name (AUDIT_11 row 6: over before it began).
static var planted_market := false

static var _year_asked: Array = [0, 0, 0, null]
static var _year_said := ""

var look: Dictionary = {}         # what stands now, for tests and the PC's pictures: {game: {pos, yaw}}
var _spots_key := ""
var _spots: Dictionary = {}
var _drawn := ""
var _odds: Dictionary = {}        # "me:them:habit" -> [read, blind], in tenths


# ------------------------------------------------------------------ data

static func doc() -> Dictionary:
	return _ThemeData.int_table(DATA_SUB)


static var _years := {}
static var _years_doc := {}
static var _years_rhythm := {}
static var _y_last_year := -1
static var _y_last_cid := ""
static var _y_last_off := -1
static var _y_last_arr: Array = []
static var _come_doc := {}
static var _come_rhythm := {}
static var _come_s_id := 0
static var _come_seed := 0
static var _come_day := -1
static var _come_town_sid := ""
static var _come_market := -1
static var _come_cid := ""
static var _come_year := ""
static var _come_crises: Array = []
static var _come_res: Dictionary = {}
static var _come_has := false


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


static func _hour(key: String) -> int:
	return int((doc().get("hours", {}) as Dictionary).get(key, 0))


static func _clock(key: String) -> String:
	return "%02d:00" % _hour(key)


static func _big(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _draw(seed: int, ent: int, key: int, day: int) -> float:
	return RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT + key, day)


# ------------------------------------------------------------------ the day (pure)

## The fairs of the calendar year that holds `day`, in order: [{day, season (0..3), name}]. Each season's is the first day of its
## feast (the culture's first holiday there with one of `calendar.activities`), under the feast's name. Where the season has none, or
## the town chooses its council on that day or the next, it is the first market day from it on, under the season's own name: before the
## feast it never stands, for no people. Read only.
static func _fairs_of_year_ro(seed: int, town: Dictionary, cid: String, day: int) -> Array:
	var rh := TownRhythm.doc()
	var d := doc()
	var dpy := int((rh.get("calendar", {}) as Dictionary).get("days_per_year", 360))
	# Asked in every frame by the traders and the games. A year's fairs hang on the year, the people's feasts, the town's market day
	# (all that the seed and the town do here) and the tables themselves (a theme, a mod).
	if not is_same(_years_doc, d) or not is_same(_years_rhythm, rh) or _years.size() > 200:
		_years.clear()
		_years_doc = d
		_years_rhythm = rh
		_y_last_year = -1
		_y_last_arr = []
	var yr := floori(float(day) / float(dpy))
	var moff := TownRhythm.market_offset(seed, town)
	if yr == _y_last_year and moff == _y_last_off and cid == _y_last_cid and not _y_last_arr.is_empty() and not _years.is_empty():
		return _y_last_arr
	var key := "%d:%s:%d" % [yr, cid, moff]
	if not _years.has(key):
		_years[key] = _work_out_year(seed, town, cid, day)
	_y_last_year = yr
	_y_last_cid = cid
	_y_last_off = moff
	_y_last_arr = _years[key] as Array
	return _y_last_arr


static func fairs_of_year(seed: int, town: Dictionary, cid: String, day: int) -> Array:
	return _fairs_of_year_ro(seed, town, cid, day).duplicate(true)


static func _work_out_year(seed: int, town: Dictionary, cid: String, day: int) -> Array:
	var rh: Dictionary = TownRhythm.doc()
	var cal: Dictionary = rh.get("calendar", {}) as Dictionary
	var dpy := int(cal.get("days_per_year", 360))
	var dps := int(cal.get("days_per_season", 90))
	var every := int((rh.get("market", {}) as Dictionary).get("every_days", 7))
	if cid == "" or TownRhythm._culture(cid).is_empty():
		cid = String(rh.get("default_culture", ""))
	var names: Dictionary = TownRhythm._culture_words(cid).get("holidays", {}) as Dictionary
	var my: Dictionary = doc().get("calendar", {}) as Dictionary
	var year := floori(float(day) / dpy)
	var out: Array = []
	for si in 4:
		var target := si * dps + roundi(dps * float(my.get("middle", 0.5)))
		var title := season_name(cid, si)
		var feast := ""
		var found := false
		for act: Variant in (my.get("activities", []) as Array):
			for h_v: Variant in (TownRhythm._culture(cid).get("holidays", []) as Array):
				var h: Dictionary = h_v
				var anchor: Dictionary = h.get("anchor", {}) as Dictionary
				if found or String(anchor.get("type", "")) != "season" or not (act in (h.get("activities", []) as Array)):
					continue
				var at := TownRhythm.anchor_day(anchor, dpy, dps) - 1
				if at / dps != si:
					continue
				found = true
				target = at
				var nm := String((names.get(String(h.get("id", "")), {}) as Dictionary).get("name", ""))
				if nm != "":
					feast = word("named", {"feast": _big(nm.trim_prefix("the ").trim_prefix("The "))})
		var d := year * dpy + target
		if feast != "" and (planted_market or TownElection.next_day(d) > d + 1):
			title = feast
			if not planted_market:
				out.append({"day": d, "season": si, "name": title})
				continue
		var off := posmod(TownRhythm.market_offset(seed, town) - d, every)      # the next market day on or after the feast
		# A feast in a season's last days (the fjordfolk's winter nights, day 86 of 90) may have its fair in the first days of the next
		# season; it stays that feast's own.
		out.append({"day": d + off, "season": si, "name": title})
	for f: Dictionary in out:
		f["plain"] = season_name(cid, int(f["season"]))
	return out


## What a season's fair is called where no feast names it: the people's own word (cloud WE: WePeopleSeasons), else the one all share.
static func season_name(cid: String, si: int) -> String:
	var own := WePeopleSeasons.fair(cid, si)
	return own if own != "" else String((doc().get("seasons", []) as Array)[si])


## The first fair on or after `day`: {day, season, name}.
static func next_fair(seed: int, town: Dictionary, cid: String, day: int) -> Dictionary:
	var dpy := int((TownRhythm.doc().get("calendar", {}) as Dictionary).get("days_per_year", 360))
	if posmod(day, dpy) < int((TownRhythm.doc().get("market", {}) as Dictionary).get("every_days", 7)):
		for f: Dictionary in _fairs_of_year_ro(seed, town, cid, day - dpy):      # last year's winter feast may have its fair now
			if int(f["day"]) >= day:
				return f.duplicate()
	for f: Dictionary in _fairs_of_year_ro(seed, town, cid, day):
		if int(f["day"]) >= day:
			return f.duplicate()
	for f: Dictionary in _fairs_of_year_ro(seed, town, cid, day + dpy):
		if int(f["day"]) >= day:
			return f.duplicate()
	return {}


## The fair on `day`, {} when that day is none.
static func fair_on(seed: int, town: Dictionary, cid: String, day: int) -> Dictionary:
	var f := next_fair(seed, town, cid, day)
	return f if int(f.get("day", -1)) == day else {}


## The walked town's fair on `day` ({} on another day, in another town, or when siege or plague keeps people away).
static func here_on(tl: Object, lv: Node, day: int) -> Dictionary:
	var f := coming(tl, lv, day)
	return f if int(f.get("day", -1)) == day else {}


## The walked town's next fair from `day` on; {} abroad and while siege or plague keeps people away.
static func coming(tl: Object, lv: Node, day: int) -> Dictionary:
	var town: Dictionary = tl.call(&"town_of", lv, TownLife.VALLEY_SID) as Dictionary
	if town.is_empty():
		return {}
	var crises: Array = tl.call(&"crises_at", lv, TownLife.VALLEY_SID) as Array
	if TownVisitors._kept_away(crises):
		return {}
	var s: Object = lv.get(&"session")
	var s_id := s.get_instance_id() if s != null else 0
	var seed := TownLife._seed(s)
	var cid := String(s.call(&"settlement_culture")) if s != null and s.has_method(&"settlement_culture") else ""
	var yr := year_of(s)
	var t_sid := String(town.get("sid", ""))
	var market := TownRhythm.market_offset(seed, town)      # (all that a fair takes of the town)
	var d := doc()
	var rh := TownRhythm.doc()
	if _come_has and _come_day == day and _come_s_id == s_id and _come_seed == seed and _come_town_sid == t_sid and _come_market == market and _come_cid == cid and _come_year == yr and is_same(_come_doc, d) and is_same(_come_rhythm, rh) and (crises.is_empty() and _come_crises.is_empty() or crises == _come_crises):
		return _come_res
	var f := next_fair(seed, town, cid, day)
	var res := as_kept(f, yr)
	_come_has = true
	_come_doc = d
	_come_rhythm = rh
	_come_s_id = s_id
	_come_seed = seed
	_come_day = day
	_come_town_sid = t_sid
	_come_market = market
	_come_cid = cid
	_come_year = yr
	_come_crises = crises.duplicate()
	_come_res = res
	return res


## What this year leaves of a fair, by the same reasons as the feast's (TownFeast: PR's third blind reading found a harvest fair on
## the board over a harvest kept behind barred doors): "hunger" | "fire" | "siege", "dark" where the nights are hungry, "" as ever.
## Asked in every frame, answered once an hour of the Chronicle: its list of towns is long.
static func year_of(session: Object) -> String:
	var ch := TownFeast._chronicle(session)
	var hour := floori(float(int(ch.call(&"get_tick"))) / 60.0) if ch != null else -1
	var town: Variant = session.get(&"active_settlement_id")
	if _year_asked[0] == session.get_instance_id() and _year_asked[1] == (ch.get_instance_id() if ch != null else 0) and _year_asked[2] == hour and _year_asked[3] == town:
		return _year_said
	var why := TownFeast.trouble(TownFeast._town(session, ch)) if ch != null else ""
	_year_asked = [session.get_instance_id(), ch.get_instance_id() if ch != null else 0, hour, town]
	_year_said = why if why != "" else ("dark" if TownWorld.is_hungry(JK.overrides_of(session)) else "")
	return _year_said


## The fair `f` in such a year: none in hunger, fire or siege; where the nights are hungry it is a day's trade under the season's own
## name, over well before dusk, and never the feast's, which nobody keeps in the open.
static func as_kept(f: Dictionary, year: String) -> Dictionary:
	if f.is_empty() or year == "":
		return f
	if year != "dark":
		return {}
	var out := f.duplicate()
	out["name"] = String(f.get("plain", (doc().get("seasons", []) as Array)[int(f["season"])]))
	out["dark"] = true
	return out


# ------------------------------------------------------------------ the butts (pure)

static func _mark(id: String) -> Dictionary:
	for m: Dictionary in ((doc()["butts"] as Dictionary)["marks"] as Array):
		if String(m["id"]) == id:
			return m
	return {}


## The chance to hit mark `m` at skill `level` in wind `w` (0 still .. 2 gusting).
static func hit_chance(m: Dictionary, level: float, w: int) -> float:
	var b: Dictionary = doc()["butts"]
	var p := (float(m["base"]) + float(m["per"]) * level / (level + float(b["half"]))) * float((b["wind"] as Array)[clampi(w, 0, 2)])
	return clampf(p, 0.0, float(b["most"]))


## The wind on arrow `n` of the fair's day; waited for, it is a step calmer.
static func wind_of(seed: int, day: int, n: int, waited := false) -> int:
	var w := mini(2, floori(_draw(seed, 1, n, day) * 3.0))
	return maxi(0, w - 1) if waited else w


## What of the town have shot: [{key, name, n}], the best first. They aim as people do: for the gold, and for the white on the last.
static func field(seed: int, day: int, names: Dictionary) -> Array:
	var b: Dictionary = doc()["butts"]
	var keys: Array = (b["rivals"] as Dictionary).keys().filter(func(k: Variant) -> bool: return names.has(k))
	keys.sort()
	var rows: Array = []
	for i in keys.size():
		rows.append([_draw(seed, 10 + i, 20, day), String(keys[i]), i])
	rows.sort()
	var out: Array = []
	for r: Array in rows.slice(0, int(b["field"])):
		var pts := 0
		for n in int(b["arrows"]):
			var m := _mark("ring" if n == int(b["arrows"]) - 1 else "inner")
			if _draw(seed, 10 + int(r[2]), 21 + n, day) < hit_chance(m, float(b["rivals"][r[1]]), wind_of(seed, day, n)):
				pts += int(m["points"])
		out.append({"key": r[1], "name": String(names[r[1]]), "n": pts})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["n"]) > int(y["n"]) or (int(x["n"]) == int(y["n"]) and String(x["key"]) < String(y["key"])))
	return out


## Whether the slot's arrow `n` at mark `m` hits: the chance shown, thrown.
static func hits(seed: int, slot: int, day: int, n: int, p: float) -> bool:
	return _draw(seed, 100 + slot, 30 + n, day) < p


static func total(shots: Array) -> int:
	return shots.reduce(func(a: int, x: Variant) -> int: return a + int(x), 0)


# ------------------------------------------------------------------ the ring (pure but for the arena's config)

## Who stands in the ring that day: {id, name, power, habit}, never the one who holds the butts.
static func opponent(seed: int, day: int, names: Dictionary) -> Dictionary:
	var rv: Dictionary = (doc()["ring"] as Dictionary)["rivals"]
	var best := field(seed, day, names)
	var keys: Array = rv.keys().filter(func(k: Variant) -> bool: return names.has(k) and (best.is_empty() or String(best[0]["key"]) != String(k)))
	keys.sort()
	if keys.is_empty():
		return {}
	var k := String(keys[mini(keys.size() - 1, floori(_draw(seed, 2, 40, day) * keys.size()))])
	return {"id": k, "name": String(names[k]), "power": int(rv[k]["power"]), "habit": String(rv[k]["habit"])}


static func ring_cfg() -> Dictionary:
	return TownCatalog.kind("arena").get("arena", {}) as Dictionary


## How often, in tenths, a bout of `me` against `them` of `habit` is won by one who answers the habit, and by one who strikes blind:
## bouts fought out by the arena's own rules (the same each time they are asked for).
static func ring_odds(me: int, them: int, habit: String) -> Array:
	var cfg := ring_cfg()
	var moves: Array = (cfg["duel"] as Dictionary)["moves"]
	var counter := String(((cfg["habits"] as Dictionary)[habit] as Dictionary)["counter"])
	var won := [0, 0]
	for way in 2:
		for i in TRIES:
			var d := TownArena.new_duel(1, 0, "fair", i, cfg, {"id": "x", "name": "", "power": them, "habit": habit}, me, "unarmed", "class", 0)
			while not bool(d["over"]):
				var mv := counter if way == 0 else String(moves[mini(moves.size() - 1, floori(_draw(1, 3, 50 + int(d["round"]), i) * moves.size()))])
				TownArena.duel_round(d, mv, cfg, 1)
			won[way] += int(d["won"])
	return won.map(func(n: int) -> int: return clampi(roundi(10.0 * n / TRIES), 1, 9))


# ------------------------------------------------------------------ the slot's fair

## The slot's record at the fair of `day`: begun anew at each fair, the wins kept.
static func record(log: TownLifeLog, slot: int, day: int) -> Dictionary:
	var r := log.part(slot, PART)
	if int(r.get("day", -1)) != day:
		var wins: Dictionary = (r.get("wins", {}) as Dictionary).duplicate()
		r.clear()
		r.merge({"day": day, "paid": false, "waited": false, "shots": [], "ring_paid": false, "ring_won": false, "duel": {}, "told": false, "wins": wins})
	r["day"] = int(r["day"])                               # JSON's numbers come back as floats
	r["shots"] = (r["shots"] as Array).map(func(x: Variant) -> int: return int(x))
	for g: Variant in (r["wins"] as Dictionary).keys():
		r["wins"][g] = int(r["wins"][g])
	for k: Variant in (r["duel"] as Dictionary).keys():
		if r["duel"][k] is float:
			r["duel"][k] = int(r["duel"][k])
		elif r["duel"][k] is Dictionary:                    # the last round, as it was told
			for q: Variant in (r["duel"][k] as Dictionary).keys():
				if r["duel"][k][q] is float:
					r["duel"][k][q] = int(r["duel"][k][q])
	return r


func _names(lv: Node) -> Dictionary:
	var ai: Variant = lv.get(&"ai_director")
	var t: Variant = (ai as Object).get(&"table") if ai is Object and is_instance_valid(ai) else null
	var out := {}
	if t is ResidentScheduleTable:
		for p: Dictionary in (t as ResidentScheduleTable).people:
			if not (t as ResidentScheduleTable).absent.has(String(p["key"])):
				out[String(p["key"])] = String(p["speaker"])
	return out


static func _level(lv: Node, skill: String) -> float:
	var prog: Variant = (lv.get(&"session") as Object).get(&"progression")
	return float((prog as ProgressionWorld).weapon_skills.get_skill(TownLife._slot(lv), skill).get("level", 0)) if prog is ProgressionWorld else 0.0


## A little of the skill is learned at it, as at any practice against a partner.
static func _learn(lv: Node, skill: String, action: String) -> void:
	var prog: Variant = (lv.get(&"session") as Object).get(&"progression")
	if prog is ProgressionWorld:
		(prog as ProgressionWorld).weapon_skills.record_combat_use(TownLife._slot(lv), skill, action, {"target_kind": "sparring_partner"})


func _power(lv: Node) -> int:
	return TownArena.power_from(_level(lv, String((doc()["ring"] as Dictionary)["skill"])), TownLifeLog.of(lv.get(&"session")).buffs_at(TownLife._slot(lv), TownLife.now_min(lv)), ring_cfg())


## The fair going on now, {} outside its day and hours.
func now(tl: Object, lv: Node) -> Dictionary:
	var h := TownLife.hour_of(lv)
	return here_on(tl, lv, TownLife.today(lv)) if h >= _hour("from") and h < _hour("until") else {}


# ------------------------------------------------------------------ what the town says of it

## From `soon_days` before; "" else. The evening before and the day itself say more.
func extra_body(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	if String(biz.get("sid", "")) != TownLife.VALLEY_SID or bool(biz.get("visiting", false)):
		return ""
	var day := TownLife.today(lv)
	var f := coming(tl, lv, day)
	var left := int(f.get("day", 1 << 40)) - day
	if left == 0:
		return word("today", {"fair": f["name"], "until": _clock("until")}) if TownLife.hour_of(lv) < _hour("until") else _prizes(lv, f)
	var el: Object = (tl.get(&"handlers") as Dictionary).get("election", null)      # the town chooses first, one thing at a time
	if el != null and String(el.call(&"eve_line", tl, lv)) != "":
		return ""
	return word("soon_dark" if bool(f.get("dark", false)) else "soon", {"Fair": _big(String(f["name"])), "days": left}) if left <= int(doc().get("soon_days", 3)) and (left > 1 or TownLife.hour_of(lv) < _hour("eve")) else ""


## TownVisitors' line for the evening before, when the market of `day` is a fair.
static func eve_words(f: Dictionary, who: String) -> String:
	return word("eve", {"fair": f["name"], "who": who, "from": _clock("from")})


## The fair as the notice board has it: {k, v}, {} when none is near.
static func notice(lv: Node) -> Dictionary:
	var vl := ValleyLife.of(lv)
	var tl: Object = vl.provider("townlife") if vl != null else null
	if tl == null:
		return {}
	var day := TownLife.today(lv)
	var f := coming(tl, lv, day)
	var left := int(f.get("day", 1 << 40)) - day
	if left > int(doc().get("soon_days", 3)):
		return {}
	return {"k": _big(String(f["name"])), "v": word("board_dark" if bool(f.get("dark", false)) else "board", {"days": left}) if left > 0 else word("board_today", {"until": _clock("until")})}


## Who took the prizes: the player's own, or one of the town.
func _prizes(lv: Node, f: Dictionary) -> String:
	var s: Object = lv.get(&"session")
	var day := int(f["day"])
	var rec := record(TownLifeLog.of(s), TownLife._slot(lv), day)
	var names := _names(lv)
	var best := field(TownLife._seed(s), day, names)
	var opp := opponent(TownLife._seed(s), day, names)
	if best.is_empty() or opp.is_empty():
		return ""
	return word("prizes", {"Fair": _big(String(f["name"])), "butts": word("you") if _took_butts(rec, best) else best[0]["name"], "ring": word("you") if bool(rec["ring_won"]) else opp["name"]})


static func _took_butts(rec: Dictionary, best: Array) -> bool:
	return (rec["shots"] as Array).size() >= int((doc()["butts"] as Dictionary)["arrows"]) and total(rec["shots"]) > int(best[0]["n"])


# ------------------------------------------------------------------ where the games stand

## Room for the butts and for the ring, once for a journey: the first of the data's places clear of walls, stalls, doors, the
## traders' stands and one another. {game: {pos, yaw}}, each facing the middle of the square.
func spots(tl: Object, lv: Node) -> Dictionary:
	var ai: Variant = lv.get(&"ai_director")
	if not (ai is Object) or not is_instance_valid(ai):
		return {}
	var nav: Variant = (ai as Object).get(&"nav")
	var key := "%d:%s" % [(ai as Object).get_instance_id(), nav != null]
	if key == _spots_key:
		return _spots
	var fronts := TownVisitors._fronts(lv)
	if fronts.is_empty():
		return {}
	_spots_key = key
	_spots = {}
	var c := TownVisitors._middle(fronts)
	var taken: Array = ((tl.call(&"valley_town", lv) as Dictionary).get("places", []) as Array).map(func(p: Dictionary) -> Vector3: return p["pos"])
	taken.append_array(fronts)
	taken.append_array(((tl.get(&"handlers") as Dictionary)["visitors"] as TownVisitors).spots(tl, lv).slice(0, int(doc().get("traders", 4))))
	var room := float(doc().get("room_m", 2.0))
	var apart := float(doc().get("apart_m", 5.0))
	for o: Array in (doc().get("at", []) as Array):
		if _spots.size() == GAMES.size():
			break
		var p := c + Vector3(float(o[0]), 0.0, float(o[1]))
		if (nav != null and int((nav as Object).call(&"box_index_at", Vector2(p.x, p.z), room)) >= 0) or taken.any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < apart):
			continue
		taken.append(p)
		_spots[GAMES[_spots.size()]] = {"pos": p, "yaw": atan2(c.x - p.x, c.z - p.z)}
	return _spots


func tick(tl: Object, lv: Node, _dt: float) -> void:
	if lv.get(&"session") == null or lv.get(&"world") == null:
		return
	var f := now(tl, lv)
	var at := spots(tl, lv) if not f.is_empty() else {}
	var key := "%d:%s" % [int(f.get("day", -1)), str(at)] if not at.is_empty() else ""
	if key != _drawn:
		_draw_games(lv, at)
		_drawn = key
	_tell(tl, lv)


## Once, when the games are over and he was at one of them: who took the prizes.
func _tell(tl: Object, lv: Node) -> void:
	if TownLife.hour_of(lv) < _hour("until"):
		return
	var log := TownLifeLog.of(lv.get(&"session"))
	var raw := log.slot(TownLife._slot(lv))["parts"] as Dictionary
	if not raw.has(PART) or int((raw[PART] as Dictionary).get("day", -1)) != TownLife.today(lv) or bool((raw[PART] as Dictionary).get("told", true)):
		return
	(raw[PART] as Dictionary)["told"] = true
	var f := here_on(tl, lv, TownLife.today(lv))
	var hud: Variant = lv.get(&"hud")
	if not f.is_empty() and hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", _prizes(lv, f))


func _draw_games(lv: Node, at: Dictionary) -> void:
	look = {}
	var old := lv.get_node_or_null(NODE)
	if old != null:
		old.name = NODE + "Gone"
		old.queue_free()
	if at.is_empty():
		return
	var h := StandIns.make(lv, NODE)
	for g: String in at.keys():
		var yaw := float(at[g]["yaw"])
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		var p := StandIns.low_ground(lv.get(&"world"), at[g]["pos"], 1.0)
		look[g] = {"pos": p, "yaw": yaw}
		h.person(g, {"role": &"guard" if g == "butts" else &"smith", "wealth": &"common"}, p + Vector3(fwd.z, 0.0, -fwd.x) * 1.6, yaw, &"idle_look")
		var ps: Array = (doc()["stand"] as Dictionary)[g]
		for i in ps.size():
			h.prop(String(ps[i]), p - fwd * (0.8 + 1.6 * i), yaw, i == 0)


# ------------------------------------------------------------------ the interact key (TownLife: a target "town:fair:<game>")

func part_candidates(tl: Object, lv: Node, pos: Vector3) -> Array:
	if now(tl, lv).is_empty():
		return []
	var reach := float(doc().get("reach_m", 3.0))
	var at := spots(tl, lv)
	return at.keys().filter(func(g: String) -> bool: return Vector2(at[g]["pos"].x - pos.x, at[g]["pos"].z - pos.z).length() <= reach) \
		.map(func(g: String) -> Dictionary: return {"id": g, "pos": at[g]["pos"], "reach": reach})


func part_prompt(tl: Object, lv: Node, g: String) -> String:
	var f := now(tl, lv)
	if f.is_empty() or not (g in GAMES):
		return ""
	var rec := record(TownLifeLog.of(lv.get(&"session")), TownLife._slot(lv), int(f["day"]))
	var tried := bool(rec["paid"] if g == "butts" else rec["ring_paid"]) and not planted_twice
	return word("prompt_%s%s" % [g, "_done" if tried else ""], {"entry": int(doc()["entry"])})


func part_open(tl: Object, lv: Node, g: String) -> void:
	if not now(tl, lv).is_empty() and g in GAMES:
		_page(tl, lv, g, "")


# ------------------------------------------------------------------ the cards

func _show(tl: Object, lv: Node, g: String, spec: Dictionary) -> void:
	tl.call(&"open_part_page", lv, {"bid": PART + ":" + g, "sid": TownLife.VALLEY_SID, "kind": "", "name": "", "keeper": ""}, PART, spec)


static func _choice(id: String, text: String, hint := "", on := true) -> Dictionary:
	return {"id": PART + ":" + id if id != "leave" else id, "text": text, "enabled": on, "hint": hint}


func _enter_choice(lv: Node, g: String, key: String) -> Dictionary:
	var entry := int(doc()["entry"])
	var short := TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < entry
	return _choice(g + ":enter", word(key, {"entry": entry}), word("short") if short else word("enter_hint"), not short)


func _page(tl: Object, lv: Node, g: String, said: String) -> void:
	var f := now(tl, lv)
	if f.is_empty():
		tl.call(&"choose", lv, "leave")
		return
	var s: Object = lv.get(&"session")
	var day := int(f["day"])
	var rec := record(TownLifeLog.of(s), TownLife._slot(lv), day)
	var spec := _butts_page(lv, rec, day) if g == "butts" else _ring_page(lv, rec, day)
	spec["title"] = word("title_" + g)
	spec["subtitle"] = word("sub", {"Fair": _big(String(f["name"]))})
	spec["show_hints"] = true
	if said != "":
		spec["body"] = said
	(spec["choices"] as Array).append(_choice("leave", word("leave")))
	_show(tl, lv, g, spec)


func _butts_page(lv: Node, rec: Dictionary, day: int) -> Dictionary:
	var seed := TownLife._seed(lv.get(&"session"))
	var b: Dictionary = doc()["butts"]
	var best := field(seed, day, _names(lv))
	var shots: Array = rec["shots"]
	var n := shots.size()
	var left := int(b["arrows"]) - n
	var facts: Array = []
	if not best.is_empty():
		facts.append({"k": word("fact_beat"), "v": word("fact_beat_v", {"who": best[0]["name"], "n": int(best[0]["n"])})})
		facts.append({"k": word("fact_field"), "v": ", ".join(PackedStringArray(best.slice(1).map(func(r: Dictionary) -> String: return "%s %d" % [r["name"], r["n"]])))})
	var choices: Array = []
	if bool(rec["paid"]) and left > 0:
		var wind := wind_of(seed, day, n, int(rec["waited_at"]) == n if rec.has("waited_at") else false)
		facts.append({"k": word("fact_yours"), "v": word("fact_yours_v", {"n": total(shots), "left": left})})
		facts.append({"k": word("fact_wind"), "v": word("wind%d" % wind)})
		for m: Dictionary in (b["marks"] as Array):
			choices.append(_choice("butts:mark:" + String(m["id"]), word("mark_" + String(m["id"])), word("mark_hint", {"points": int(m["points"]), "odds": tenths(hit_chance(m, _level(lv, String(b["skill"])), wind))})))
		if not bool(rec["waited"]):
			choices.append(_choice("butts:wait", word("wait"), word("wait_hint"), wind > 0))
	elif bool(rec["paid"]) and not planted_twice:
		facts.append({"k": word("fact_yours"), "v": word("fact_yours_done", {"n": total(shots)})})
	else:
		choices.append(_enter_choice(lv, "butts", "enter"))
	return {"body": word("done") if bool(rec["paid"]) and left == 0 else word("body_butts", {"sum": int((doc()["prize"] as Dictionary)["sum"])}), "facts": facts, "choices": choices}


## A chance in words' tenths, to the half ("4.5 in 10" reads as "4 or 5"): never told better than it is.
static func tenths(p: float) -> int:
	return clampi(floori(p * 10.0 + 0.0001), 0, 10)


func _ring_page(lv: Node, rec: Dictionary, day: int) -> Dictionary:
	var opp := opponent(TownLife._seed(lv.get(&"session")), day, _names(lv))
	if opp.is_empty():
		return {"body": word("done"), "facts": [], "choices": []}
	var d: Dictionary = rec["duel"]
	var facts: Array = []
	var choices: Array = []
	var body := word("body_ring", {"opp": opp["name"], "habit": word("habit_" + String(opp["habit"])), "sum": int((doc()["prize"] as Dictionary)["sum"])})
	if bool(rec["ring_paid"]) and not d.is_empty() and not bool(d["over"]):
		var cd: Dictionary = ring_cfg()["duel"]
		facts.append({"k": word("fact_grip"), "v": word("fact_grip_v", {"me": maxi(0, int(d["hp"])), "opp": opp["name"], "them": maxi(0, int(d["opp_hp"]))})})
		body = word("round_of", {"n": int(d["round"]) + 1, "of": int(cd["rounds"])}) + ". " + word("habit_" + String(opp["habit"]))
		for mv: Variant in (cd["moves"] as Array):
			choices.append(_choice("ring:move:" + String(mv), word("move_" + String(mv)), word("hint_" + String(mv))))
	elif bool(rec["ring_paid"]) and not planted_twice:
		body = word("done")
	else:
		var me := _power(lv)
		var k := "%d:%d:%s" % [me, opp["power"], opp["habit"]]
		if not _odds.has(k):
			_odds[k] = ring_odds(me, int(opp["power"]), String(opp["habit"]))
		facts.append({"k": word("fact_odds"), "v": word("fact_odds_v", {"read": _odds[k][0], "blind": _odds[k][1]})})
		choices.append(_enter_choice(lv, "ring", "enter_ring"))
	return {"body": body, "facts": facts, "choices": choices}


func choose(tl: Object, lv: Node, _biz: Dictionary, choice: String) -> Dictionary:
	var a := choice.split(":")
	var g := String(a[1]) if a.size() > 2 else ""
	var f := now(tl, lv)
	if f.is_empty() or not (g in GAMES) or ValleyRest.fight_refusal(lv, TownLife._slot(lv)) != "":
		tl.call(&"choose", lv, "leave")
		return {"ok": false, "text": ""}
	var rec := record(TownLifeLog.of(lv.get(&"session")), TownLife._slot(lv), int(f["day"]))
	var out := _enter(tl, lv, rec, g) if String(a[2]) == "enter" else (_shoot(tl, lv, rec, a) if g == "butts" else _wrestle(tl, lv, rec, a))
	_page(tl, lv, g, String(out["text"]))
	return out


func _enter(tl: Object, lv: Node, rec: Dictionary, g: String) -> Dictionary:
	var key := "paid" if g == "butts" else "ring_paid"
	var entry := int(doc()["entry"])
	if (bool(rec[key]) and not planted_twice) or TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < entry:
		return {"ok": false, "text": ""}
	tl.call(&"pay", lv, -entry)
	rec[key] = true
	if g == "butts":
		rec["shots"] = []
	else:
		var opp := opponent(TownLife._seed(lv.get(&"session")), int(rec["day"]), _names(lv))
		rec["duel"] = TownArena.new_duel(TownLife._seed(lv.get(&"session")), TownLife._slot(lv), PART, int(rec["day"]), ring_cfg(), opp, _power(lv), "unarmed", "class", 0)
	return {"ok": true, "text": ""}


func _shoot(tl: Object, lv: Node, rec: Dictionary, a: PackedStringArray) -> Dictionary:
	var b: Dictionary = doc()["butts"]
	var seed := TownLife._seed(lv.get(&"session"))
	var slot := TownLife._slot(lv)
	var day := int(rec["day"])
	var shots: Array = rec["shots"]
	var n := shots.size()
	if not bool(rec["paid"]) or n >= int(b["arrows"]):
		return {"ok": false, "text": ""}
	var waited := int(rec.get("waited_at", -1)) == n
	if String(a[2]) == "wait":
		if bool(rec["waited"]) or wind_of(seed, day, n) == 0:
			return {"ok": false, "text": ""}
		rec["waited"] = true
		rec["waited_at"] = n
		return {"ok": true, "text": word("waited")}
	var m := _mark(String(a[3]) if a.size() > 3 else "")
	if m.is_empty():
		return {"ok": false, "text": ""}
	var hit := hits(seed, slot, day, n, hit_chance(m, _level(lv, String(b["skill"])), wind_of(seed, day, n, waited)))
	shots.append(int(m["points"]) if hit else 0)
	rec["shots"] = shots
	if hit:
		_learn(lv, String(b["skill"]), "range_shot")
	var text := word("hit_" + String(m["id"]), {"points": int(m["points"])}) if hit else word("miss%d" % mini(n, 2))
	if shots.size() == int(b["arrows"]):
		var best := field(seed, day, _names(lv))
		var won := _took_butts(rec, best)
		text += " " + (word("won_butts", {"n": total(shots), "sum": int(doc()["prize"]["sum"])}) if won else word("lost_butts", {"n": total(shots), "who": best[0]["name"], "best": int(best[0]["n"])}))
		_over(tl, lv, rec, "butts", won)
	return {"ok": true, "text": text, "hit": hit}


func _wrestle(tl: Object, lv: Node, rec: Dictionary, a: PackedStringArray) -> Dictionary:
	var d: Dictionary = rec["duel"]
	if not bool(rec["ring_paid"]) or d.is_empty() or bool(d["over"]) or a.size() < 4:
		return {"ok": false, "text": ""}
	var r := TownArena.duel_round(d, String(a[3]), ring_cfg(), TownLife._seed(lv.get(&"session")))
	if not bool(r.get("ok", false)):
		return {"ok": false, "text": ""}
	var dealt := int(r["dealt"])
	var taken := int(r["taken"])
	if dealt > 0:
		_learn(lv, String((doc()["ring"] as Dictionary)["skill"]), "light_hit")
	var text := word("round", {"mine": word("move_" + String(r["mine"])), "opp": d["opp_name"], "theirs": word("move_" + String(r["theirs"])),
		"what": word("what_both" if dealt > 0 and taken > 0 else ("what_me" if dealt > 0 else ("what_them" if taken > 0 else "what_none")))})
	if bool(r["over"]):
		text += " " + word("won_ring" if bool(r["won"]) else "lost_ring", {"opp": d["opp_name"], "sum": int(doc()["prize"]["sum"])})
		rec["ring_won"] = bool(r["won"])
		_over(tl, lv, rec, "ring", bool(r["won"]))
	return {"ok": true, "text": text, "round": r}


## The end of a game: its time, and the prize for who won it.
func _over(tl: Object, lv: Node, rec: Dictionary, g: String, won: bool) -> void:
	if won:
		var pz: Dictionary = doc()["prize"]
		var slot := TownLife._slot(lv)
		var log := TownLifeLog.of(lv.get(&"session"))
		tl.call(&"pay", lv, int(pz["sum"]))
		log.add_bag(slot, String((doc()[g] as Dictionary)["keep"]), 1)
		log.add_fame(slot, TownLife.VALLEY_SID, int(pz["fame"]))
		(rec["wins"] as Dictionary)[g] = int((rec["wins"] as Dictionary).get(g, 0)) + 1
	tl.call(&"_pass_time", lv, int((doc()["minutes"] as Dictionary)[g]))
