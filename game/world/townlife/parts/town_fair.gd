class_name TownFair
extends RefCounted
## Cloud CT, row A110: the fair. Once in each season the walked town's market day nearest that season's feast is a fair, spoken
## of for days before: more of the visiting traders come (TownVisitors), each with one rare thing sold on no other day (their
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

static var _year_asked: Array = [0, 0, 0, null]
static var _year_said := ""

var look: Dictionary = {}         # what stands now, for tests and the PC's pictures: {game: {pos, yaw}}
var _spots_key := ""
var _spots: Dictionary = {}
var _drawn := ""
var _odds: Dictionary = {}        # "me:them:habit" -> [read, blind], in tenths


# ------------------------------------------------------------------ data

static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _ThemeData.int_table(DATA_SUB)


static var _years := {}
static var _years_doc := {}
static var _years_rhythm := {}


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


static func _hour(key: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int((doc().get("hours", {}) as Dictionary).get(key, 0))


static func _clock(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "%02d:00" % _hour(key)


static func _big(s: String) -> String:
	var zzt := Time.get_ticks_usec()
	return s.left(1).to_upper() + s.substr(1)


static func _draw(seed: int, ent: int, key: int, day: int) -> float:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT + key, day)


# ------------------------------------------------------------------ the day (pure)

## The fairs of the calendar year that holds `day`, in order: [{day, season (0..3), name}]. Each season's is the market day nearest
## its feast (the culture's first holiday there with one of `calendar.activities`), or nearest the season's middle where it has none.
static func fairs_of_year(seed: int, town: Dictionary, cid: String, day: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var dpy := int((TownRhythm.doc().get("calendar", {}) as Dictionary).get("days_per_year", 360))
	# Asked in every frame by the traders and the games. A year's fairs hang on the year, the people's feasts, the town's market day
	# (all that the seed and the town do here) and the tables themselves (a theme, a mod).
	zzt = LoadTrace.zz(zzt, "town_fair.gd fairs_of_year:80")
	if not is_same(_years_doc, doc()) or not is_same(_years_rhythm, TownRhythm.doc()) or _years.size() > 200:
		_years.clear()
		_years_doc = doc()
		_years_rhythm = TownRhythm.doc()
	zzt = LoadTrace.zz(zzt, "town_fair.gd fairs_of_year:84")
	var key := "%d:%s:%d" % [floori(float(day) / dpy), cid, TownRhythm.market_offset(seed, town)]
	zzt = LoadTrace.zz(zzt, "town_fair.gd fairs_of_year:85")
	if not _years.has(key):
		_years[key] = _work_out_year(seed, town, cid, day)
	zzt = LoadTrace.zz(zzt, "town_fair.gd fairs_of_year:87")
	return (_years[key] as Array).duplicate(true)


static func _work_out_year(seed: int, town: Dictionary, cid: String, day: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var rh: Dictionary = TownRhythm.doc()
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:92")
	var cal: Dictionary = rh.get("calendar", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:93")
	var dpy := int(cal.get("days_per_year", 360))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:94")
	var dps := int(cal.get("days_per_season", 90))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:95")
	var every := int((rh.get("market", {}) as Dictionary).get("every_days", 7))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:96")
	if cid == "" or TownRhythm._culture(cid).is_empty():
		cid = String(rh.get("default_culture", ""))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:98")
	var names: Dictionary = TownRhythm._culture_words(cid).get("holidays", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:99")
	var my: Dictionary = doc().get("calendar", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:100")
	var year := floori(float(day) / dpy)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:101")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:102")
	for si in 4:
		var target := si * dps + roundi(dps * float(my.get("middle", 0.5)))
		var title := String((doc().get("seasons", []) as Array)[si])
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
					title = word("named", {"feast": _big(nm.trim_prefix("the ").trim_prefix("The "))})
		var d := year * dpy + target
		var off := posmod(TownRhythm.market_offset(seed, town) - d, every)      # the next market day on or after the feast
		out.append({"day": d + off if off * 2 <= every else d + off - every, "season": si, "name": title})
	zzt = LoadTrace.zz(zzt, "town_fair.gd _work_out_year:123")
	return out


## The first fair on or after `day`: {day, season, name}.
static func next_fair(seed: int, town: Dictionary, cid: String, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dpy := int((TownRhythm.doc().get("calendar", {}) as Dictionary).get("days_per_year", 360))
	zzt = LoadTrace.zz(zzt, "town_fair.gd next_fair:129")
	for y in [day, day + dpy]:
		for f: Dictionary in fairs_of_year(seed, town, cid, y):
			if int(f["day"]) >= day:
				return f
	zzt = LoadTrace.zz(zzt, "town_fair.gd next_fair:133")
	return {}


## The fair on `day`, {} when that day is none.
static func fair_on(seed: int, town: Dictionary, cid: String, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var f := next_fair(seed, town, cid, day)
	zzt = LoadTrace.zz(zzt, "town_fair.gd fair_on:139")
	return f if int(f.get("day", -1)) == day else {}


## The walked town's fair on `day` ({} on another day, in another town, or when siege or plague keeps people away).
static func here_on(tl: Object, lv: Node, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var f := coming(tl, lv, day)
	zzt = LoadTrace.zz(zzt, "town_fair.gd here_on:145")
	return f if int(f.get("day", -1)) == day else {}


## The walked town's next fair from `day` on; {} abroad and while siege or plague keeps people away.
static func coming(tl: Object, lv: Node, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var town: Dictionary = tl.call(&"town_of", lv, TownLife.VALLEY_SID) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_fair.gd coming:151")
	if town.is_empty() or TownVisitors._kept_away(tl.call(&"crises_at", lv, TownLife.VALLEY_SID) as Array):
		return {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd coming:153")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_fair.gd coming:154")
	var f := next_fair(TownLife._seed(s), town, String(s.call(&"settlement_culture")) if s.has_method(&"settlement_culture") else "", day)
	zzt = LoadTrace.zz(zzt, "town_fair.gd coming:155")
	return as_kept(f, year_of(s))


## What this year leaves of a fair, by the same reasons as the feast's (TownFeast: PR's third blind reading found a harvest fair on
## the board over a harvest kept behind barred doors): "hunger" | "fire" | "siege", "dark" where the nights are hungry, "" as ever.
## Asked in every frame, answered once an hour of the Chronicle: its list of towns is long.
static func year_of(session: Object) -> String:
	var zzt := Time.get_ticks_usec()
	var ch := TownFeast._chronicle(session)
	zzt = LoadTrace.zz(zzt, "town_fair.gd year_of:163")
	var hour := floori(float(int(ch.call(&"get_tick"))) / 60.0) if ch != null else -1
	zzt = LoadTrace.zz(zzt, "town_fair.gd year_of:164")
	var town: Variant = session.get(&"active_settlement_id")
	zzt = LoadTrace.zz(zzt, "town_fair.gd year_of:165")
	if _year_asked[0] == session.get_instance_id() and _year_asked[1] == (ch.get_instance_id() if ch != null else 0) and _year_asked[2] == hour and _year_asked[3] == town:
		return _year_said
	zzt = LoadTrace.zz(zzt, "town_fair.gd year_of:167")
	var why := TownFeast.trouble(TownFeast._town(session, ch)) if ch != null else ""
	zzt = LoadTrace.zz(zzt, "town_fair.gd year_of:168")
	_year_asked = [session.get_instance_id(), ch.get_instance_id() if ch != null else 0, hour, town]
	zzt = LoadTrace.zz(zzt, "town_fair.gd year_of:169")
	_year_said = why if why != "" else ("dark" if TownWorld.is_hungry(JK.overrides_of(session)) else "")
	zzt = LoadTrace.zz(zzt, "town_fair.gd year_of:170")
	return _year_said


## The fair `f` in such a year: none in hunger, fire or siege; where the nights are hungry it is a day's trade under the season's own
## name, over well before dusk, and never the feast's, which nobody keeps in the open.
static func as_kept(f: Dictionary, year: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if f.is_empty() or year == "":
		return f
	zzt = LoadTrace.zz(zzt, "town_fair.gd as_kept:178")
	if year != "dark":
		return {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd as_kept:180")
	var out := f.duplicate()
	zzt = LoadTrace.zz(zzt, "town_fair.gd as_kept:181")
	out["name"] = String((doc().get("seasons", []) as Array)[int(f["season"])])
	zzt = LoadTrace.zz(zzt, "town_fair.gd as_kept:182")
	out["dark"] = true
	zzt = LoadTrace.zz(zzt, "town_fair.gd as_kept:183")
	return out


# ------------------------------------------------------------------ the butts (pure)

static func _mark(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for m: Dictionary in ((doc()["butts"] as Dictionary)["marks"] as Array):
		if String(m["id"]) == id:
			return m
	zzt = LoadTrace.zz(zzt, "town_fair.gd _mark:192")
	return {}


## The chance to hit mark `m` at skill `level` in wind `w` (0 still .. 2 gusting).
static func hit_chance(m: Dictionary, level: float, w: int) -> float:
	var zzt := Time.get_ticks_usec()
	var b: Dictionary = doc()["butts"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd hit_chance:198")
	var p := (float(m["base"]) + float(m["per"]) * level / (level + float(b["half"]))) * float((b["wind"] as Array)[clampi(w, 0, 2)])
	zzt = LoadTrace.zz(zzt, "town_fair.gd hit_chance:199")
	return clampf(p, 0.0, float(b["most"]))


## The wind on arrow `n` of the fair's day; waited for, it is a step calmer.
static func wind_of(seed: int, day: int, n: int, waited := false) -> int:
	var zzt := Time.get_ticks_usec()
	var w := mini(2, floori(_draw(seed, 1, n, day) * 3.0))
	zzt = LoadTrace.zz(zzt, "town_fair.gd wind_of:205")
	return maxi(0, w - 1) if waited else w


## What of the town have shot: [{key, name, n}], the best first. They aim as people do: for the gold, and for the white on the last.
static func field(seed: int, day: int, names: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var b: Dictionary = doc()["butts"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd field:211")
	var keys: Array = (b["rivals"] as Dictionary).keys().filter(func(k: Variant) -> bool: return names.has(k))
	zzt = LoadTrace.zz(zzt, "town_fair.gd field:212")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "town_fair.gd field:213")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "town_fair.gd field:214")
	for i in keys.size():
		rows.append([_draw(seed, 10 + i, 20, day), String(keys[i]), i])
	zzt = LoadTrace.zz(zzt, "town_fair.gd field:216")
	rows.sort()
	zzt = LoadTrace.zz(zzt, "town_fair.gd field:217")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_fair.gd field:218")
	for r: Array in rows.slice(0, int(b["field"])):
		var pts := 0
		for n in int(b["arrows"]):
			var m := _mark("ring" if n == int(b["arrows"]) - 1 else "inner")
			if _draw(seed, 10 + int(r[2]), 21 + n, day) < hit_chance(m, float(b["rivals"][r[1]]), wind_of(seed, day, n)):
				pts += int(m["points"])
		out.append({"key": r[1], "name": String(names[r[1]]), "n": pts})
	zzt = LoadTrace.zz(zzt, "town_fair.gd field:225")
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["n"]) > int(y["n"]) or (int(x["n"]) == int(y["n"]) and String(x["key"]) < String(y["key"])))
	zzt = LoadTrace.zz(zzt, "town_fair.gd field:226")
	return out


## Whether the slot's arrow `n` at mark `m` hits: the chance shown, thrown.
static func hits(seed: int, slot: int, day: int, n: int, p: float) -> bool:
	var zzt := Time.get_ticks_usec()
	return _draw(seed, 100 + slot, 30 + n, day) < p


static func total(shots: Array) -> int:
	var zzt := Time.get_ticks_usec()
	return shots.reduce(func(a: int, x: Variant) -> int: return a + int(x), 0)


# ------------------------------------------------------------------ the ring (pure but for the arena's config)

## Who stands in the ring that day: {id, name, power, habit}, never the one who holds the butts.
static func opponent(seed: int, day: int, names: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rv: Dictionary = (doc()["ring"] as Dictionary)["rivals"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd opponent:243")
	var best := field(seed, day, names)
	zzt = LoadTrace.zz(zzt, "town_fair.gd opponent:244")
	var keys: Array = rv.keys().filter(func(k: Variant) -> bool: return names.has(k) and (best.is_empty() or String(best[0]["key"]) != String(k)))
	zzt = LoadTrace.zz(zzt, "town_fair.gd opponent:245")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "town_fair.gd opponent:246")
	if keys.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd opponent:248")
	var k := String(keys[mini(keys.size() - 1, floori(_draw(seed, 2, 40, day) * keys.size()))])
	zzt = LoadTrace.zz(zzt, "town_fair.gd opponent:249")
	return {"id": k, "name": String(names[k]), "power": int(rv[k]["power"]), "habit": String(rv[k]["habit"])}


static func ring_cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return TownCatalog.kind("arena").get("arena", {}) as Dictionary


## How often, in tenths, a bout of `me` against `them` of `habit` is won by one who answers the habit, and by one who strikes blind:
## bouts fought out by the arena's own rules (the same each time they are asked for).
static func ring_odds(me: int, them: int, habit: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var cfg := ring_cfg()
	zzt = LoadTrace.zz(zzt, "town_fair.gd ring_odds:260")
	var moves: Array = (cfg["duel"] as Dictionary)["moves"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd ring_odds:261")
	var counter := String(((cfg["habits"] as Dictionary)[habit] as Dictionary)["counter"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd ring_odds:262")
	var won := [0, 0]
	zzt = LoadTrace.zz(zzt, "town_fair.gd ring_odds:263")
	for way in 2:
		for i in TRIES:
			var d := TownArena.new_duel(1, 0, "fair", i, cfg, {"id": "x", "name": "", "power": them, "habit": habit}, me, "unarmed", "class", 0)
			while not bool(d["over"]):
				var mv := counter if way == 0 else String(moves[mini(moves.size() - 1, floori(_draw(1, 3, 50 + int(d["round"]), i) * moves.size()))])
				TownArena.duel_round(d, mv, cfg, 1)
			won[way] += int(d["won"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd ring_odds:270")
	return won.map(func(n: int) -> int: return clampi(roundi(10.0 * n / TRIES), 1, 9))


# ------------------------------------------------------------------ the slot's fair

## The slot's record at the fair of `day`: begun anew at each fair, the wins kept.
static func record(log: TownLifeLog, slot: int, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := log.part(slot, PART)
	zzt = LoadTrace.zz(zzt, "town_fair.gd record:278")
	if int(r.get("day", -1)) != day:
		var wins: Dictionary = (r.get("wins", {}) as Dictionary).duplicate()
		r.clear()
		r.merge({"day": day, "paid": false, "waited": false, "shots": [], "ring_paid": false, "ring_won": false, "duel": {}, "told": false, "wins": wins})
	zzt = LoadTrace.zz(zzt, "town_fair.gd record:282")
	r["day"] = int(r["day"])                               # JSON's numbers come back as floats
	zzt = LoadTrace.zz(zzt, "town_fair.gd record:283")
	r["shots"] = (r["shots"] as Array).map(func(x: Variant) -> int: return int(x))
	zzt = LoadTrace.zz(zzt, "town_fair.gd record:284")
	for g: Variant in (r["wins"] as Dictionary).keys():
		r["wins"][g] = int(r["wins"][g])
	zzt = LoadTrace.zz(zzt, "town_fair.gd record:286")
	for k: Variant in (r["duel"] as Dictionary).keys():
		if r["duel"][k] is float:
			r["duel"][k] = int(r["duel"][k])
		elif r["duel"][k] is Dictionary:                    # the last round, as it was told
			for q: Variant in (r["duel"][k] as Dictionary).keys():
				if r["duel"][k][q] is float:
					r["duel"][k][q] = int(r["duel"][k][q])
	zzt = LoadTrace.zz(zzt, "town_fair.gd record:293")
	return r


func _names(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "town_fair.gd _names:298")
	var t: Variant = (ai as Object).get(&"table") if ai is Object and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "town_fair.gd _names:299")
	var out := {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd _names:300")
	if t is ResidentScheduleTable:
		for p: Dictionary in (t as ResidentScheduleTable).people:
			if not (t as ResidentScheduleTable).absent.has(String(p["key"])):
				out[String(p["key"])] = String(p["speaker"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd _names:304")
	return out


static func _level(lv: Node, skill: String) -> float:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = (lv.get(&"session") as Object).get(&"progression")
	zzt = LoadTrace.zz(zzt, "town_fair.gd _level:309")
	return float((prog as ProgressionWorld).weapon_skills.get_skill(TownLife._slot(lv), skill).get("level", 0)) if prog is ProgressionWorld else 0.0


## A little of the skill is learned at it, as at any practice against a partner.
static func _learn(lv: Node, skill: String, action: String) -> void:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = (lv.get(&"session") as Object).get(&"progression")
	zzt = LoadTrace.zz(zzt, "town_fair.gd _learn:315")
	if prog is ProgressionWorld:
		(prog as ProgressionWorld).weapon_skills.record_combat_use(TownLife._slot(lv), skill, action, {"target_kind": "sparring_partner"})


func _power(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return TownArena.power_from(_level(lv, String((doc()["ring"] as Dictionary)["skill"])), TownLifeLog.of(lv.get(&"session")).buffs_at(TownLife._slot(lv), TownLife.now_min(lv)), ring_cfg())


## The fair going on now, {} outside its day and hours.
func now(tl: Object, lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := TownLife.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd now:326")
	return here_on(tl, lv, TownLife.today(lv)) if h >= _hour("from") and h < _hour("until") else {}


# ------------------------------------------------------------------ what the town says of it

## From `soon_days` before; "" else. The evening before and the day itself say more.
func extra_body(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if String(biz.get("sid", "")) != TownLife.VALLEY_SID or bool(biz.get("visiting", false)):
		return ""
	zzt = LoadTrace.zz(zzt, "town_fair.gd extra_body:335")
	var day := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd extra_body:336")
	var f := coming(tl, lv, day)
	zzt = LoadTrace.zz(zzt, "town_fair.gd extra_body:337")
	var left := int(f.get("day", 1 << 40)) - day
	zzt = LoadTrace.zz(zzt, "town_fair.gd extra_body:338")
	if left == 0:
		return word("today", {"fair": f["name"], "until": _clock("until")}) if TownLife.hour_of(lv) < _hour("until") else _prizes(lv, f)
	zzt = LoadTrace.zz(zzt, "town_fair.gd extra_body:340")
	var el: Object = (tl.get(&"handlers") as Dictionary).get("election", null)      # the town chooses first, one thing at a time
	zzt = LoadTrace.zz(zzt, "town_fair.gd extra_body:341")
	if el != null and String(el.call(&"eve_line", tl, lv)) != "":
		return ""
	zzt = LoadTrace.zz(zzt, "town_fair.gd extra_body:343")
	return word("soon_dark" if bool(f.get("dark", false)) else "soon", {"Fair": _big(String(f["name"])), "days": left}) if left <= int(doc().get("soon_days", 3)) and (left > 1 or TownLife.hour_of(lv) < _hour("eve")) else ""


## TownVisitors' line for the evening before, when the market of `day` is a fair.
static func eve_words(f: Dictionary, who: String) -> String:
	var zzt := Time.get_ticks_usec()
	return word("eve", {"fair": f["name"], "who": who, "from": _clock("from")})


## The fair as the notice board has it: {k, v}, {} when none is near.
static func notice(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd notice:354")
	var tl: Object = vl.provider("townlife") if vl != null else null
	zzt = LoadTrace.zz(zzt, "town_fair.gd notice:355")
	if tl == null:
		return {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd notice:357")
	var day := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd notice:358")
	var f := coming(tl, lv, day)
	zzt = LoadTrace.zz(zzt, "town_fair.gd notice:359")
	var left := int(f.get("day", 1 << 40)) - day
	zzt = LoadTrace.zz(zzt, "town_fair.gd notice:360")
	if left > int(doc().get("soon_days", 3)):
		return {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd notice:362")
	return {"k": _big(String(f["name"])), "v": word("board_dark" if bool(f.get("dark", false)) else "board", {"days": left}) if left > 0 else word("board_today", {"until": _clock("until")})}


## Who took the prizes: the player's own, or one of the town.
func _prizes(lv: Node, f: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_fair.gd _prizes:368")
	var day := int(f["day"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd _prizes:369")
	var rec := record(TownLifeLog.of(s), TownLife._slot(lv), day)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _prizes:370")
	var names := _names(lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _prizes:371")
	var best := field(TownLife._seed(s), day, names)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _prizes:372")
	var opp := opponent(TownLife._seed(s), day, names)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _prizes:373")
	if best.is_empty() or opp.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_fair.gd _prizes:375")
	return word("prizes", {"Fair": _big(String(f["name"])), "butts": word("you") if _took_butts(rec, best) else best[0]["name"], "ring": word("you") if bool(rec["ring_won"]) else opp["name"]})


static func _took_butts(rec: Dictionary, best: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	return (rec["shots"] as Array).size() >= int((doc()["butts"] as Dictionary)["arrows"]) and total(rec["shots"]) > int(best[0]["n"])


# ------------------------------------------------------------------ where the games stand

## Room for the butts and for the ring, once for a journey: the first of the data's places clear of walls, stalls, doors, the
## traders' stands and one another. {game: {pos, yaw}}, each facing the middle of the square.
func spots(tl: Object, lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:388")
	if not (ai is Object) or not is_instance_valid(ai):
		return {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:390")
	var nav: Variant = (ai as Object).get(&"nav")
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:391")
	var key := "%d:%s" % [(ai as Object).get_instance_id(), nav != null]
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:392")
	if key == _spots_key:
		return _spots
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:394")
	var fronts := TownVisitors._fronts(lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:395")
	if fronts.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:397")
	_spots_key = key
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:398")
	_spots = {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:399")
	var c := TownVisitors._middle(fronts)
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:400")
	var taken: Array = ((tl.call(&"valley_town", lv) as Dictionary).get("places", []) as Array).map(func(p: Dictionary) -> Vector3: return p["pos"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:401")
	taken.append_array(fronts)
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:402")
	taken.append_array(((tl.get(&"handlers") as Dictionary)["visitors"] as TownVisitors).spots(tl, lv).slice(0, int(doc().get("traders", 4))))
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:403")
	var room := float(doc().get("room_m", 2.0))
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:404")
	var apart := float(doc().get("apart_m", 5.0))
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:405")
	for o: Array in (doc().get("at", []) as Array):
		if _spots.size() == GAMES.size():
			break
		var p := c + Vector3(float(o[0]), 0.0, float(o[1]))
		if (nav != null and int((nav as Object).call(&"box_index_at", Vector2(p.x, p.z), room)) >= 0) or taken.any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < apart):
			continue
		taken.append(p)
		_spots[GAMES[_spots.size()]] = {"pos": p, "yaw": atan2(c.x - p.x, c.z - p.z)}
	zzt = LoadTrace.zz(zzt, "town_fair.gd spots:413")
	return _spots


func tick(tl: Object, lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if lv.get(&"session") == null or lv.get(&"world") == null:
		return
	zzt = LoadTrace.zz(zzt, "town_fair.gd tick:419")
	var f := now(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd tick:420")
	var at := spots(tl, lv) if not f.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd tick:421")
	var key := "%d:%s" % [int(f.get("day", -1)), str(at)] if not at.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "town_fair.gd tick:422")
	if key != _drawn:
		_draw_games(lv, at)
		_drawn = key
	zzt = LoadTrace.zz(zzt, "town_fair.gd tick:425")
	_tell(tl, lv)


## Once, when the games are over and he was at one of them: who took the prizes.
func _tell(tl: Object, lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if TownLife.hour_of(lv) < _hour("until"):
		return
	zzt = LoadTrace.zz(zzt, "town_fair.gd _tell:432")
	var log := TownLifeLog.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _tell:433")
	var raw := log.slot(TownLife._slot(lv))["parts"] as Dictionary
	zzt = LoadTrace.zz(zzt, "town_fair.gd _tell:434")
	if not raw.has(PART) or int((raw[PART] as Dictionary).get("day", -1)) != TownLife.today(lv) or bool((raw[PART] as Dictionary).get("told", true)):
		return
	zzt = LoadTrace.zz(zzt, "town_fair.gd _tell:436")
	(raw[PART] as Dictionary)["told"] = true
	zzt = LoadTrace.zz(zzt, "town_fair.gd _tell:437")
	var f := here_on(tl, lv, TownLife.today(lv))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _tell:438")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "town_fair.gd _tell:439")
	if not f.is_empty() and hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", _prizes(lv, f))


func _draw_games(lv: Node, at: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	look = {}
	zzt = LoadTrace.zz(zzt, "town_fair.gd _draw_games:445")
	var old := lv.get_node_or_null(NODE)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _draw_games:446")
	if old != null:
		old.name = NODE + "Gone"
		old.queue_free()
	zzt = LoadTrace.zz(zzt, "town_fair.gd _draw_games:449")
	if at.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_fair.gd _draw_games:451")
	var h := StandIns.make(lv, NODE)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _draw_games:452")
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
	var zzt := Time.get_ticks_usec()
	if now(tl, lv).is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "town_fair.gd part_candidates:468")
	var reach := float(doc().get("reach_m", 3.0))
	zzt = LoadTrace.zz(zzt, "town_fair.gd part_candidates:469")
	var at := spots(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd part_candidates:470")
	return at.keys().filter(func(g: String) -> bool: return Vector2(at[g]["pos"].x - pos.x, at[g]["pos"].z - pos.z).length() <= reach) \
		.map(func(g: String) -> Dictionary: return {"id": g, "pos": at[g]["pos"], "reach": reach})


func part_prompt(tl: Object, lv: Node, g: String) -> String:
	var zzt := Time.get_ticks_usec()
	var f := now(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd part_prompt:476")
	if f.is_empty() or not (g in GAMES):
		return ""
	zzt = LoadTrace.zz(zzt, "town_fair.gd part_prompt:478")
	var rec := record(TownLifeLog.of(lv.get(&"session")), TownLife._slot(lv), int(f["day"]))
	zzt = LoadTrace.zz(zzt, "town_fair.gd part_prompt:479")
	var tried := bool(rec["paid"] if g == "butts" else rec["ring_paid"]) and not planted_twice
	zzt = LoadTrace.zz(zzt, "town_fair.gd part_prompt:480")
	return word("prompt_%s%s" % [g, "_done" if tried else ""], {"entry": int(doc()["entry"])})


func part_open(tl: Object, lv: Node, g: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not now(tl, lv).is_empty() and g in GAMES:
		_page(tl, lv, g, "")


# ------------------------------------------------------------------ the cards

func _show(tl: Object, lv: Node, g: String, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	tl.call(&"open_part_page", lv, {"bid": PART + ":" + g, "sid": TownLife.VALLEY_SID, "kind": "", "name": "", "keeper": ""}, PART, spec)


static func _choice(id: String, text: String, hint := "", on := true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": PART + ":" + id if id != "leave" else id, "text": text, "enabled": on, "hint": hint}


func _enter_choice(lv: Node, g: String, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var entry := int(doc()["entry"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd _enter_choice:500")
	var short := TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < entry
	zzt = LoadTrace.zz(zzt, "town_fair.gd _enter_choice:501")
	return _choice(g + ":enter", word(key, {"entry": entry}), word("short") if short else word("enter_hint"), not short)


func _page(tl: Object, lv: Node, g: String, said: String) -> void:
	var zzt := Time.get_ticks_usec()
	var f := now(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:506")
	if f.is_empty():
		tl.call(&"choose", lv, "leave")
		return
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:509")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:510")
	var day := int(f["day"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:511")
	var rec := record(TownLifeLog.of(s), TownLife._slot(lv), day)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:512")
	var spec := _butts_page(lv, rec, day) if g == "butts" else _ring_page(lv, rec, day)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:513")
	spec["title"] = word("title_" + g)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:514")
	spec["subtitle"] = word("sub", {"Fair": _big(String(f["name"]))})
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:515")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:516")
	if said != "":
		spec["body"] = said
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:518")
	(spec["choices"] as Array).append(_choice("leave", word("leave")))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _page:519")
	_show(tl, lv, g, spec)


func _butts_page(lv: Node, rec: Dictionary, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var seed := TownLife._seed(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:524")
	var b: Dictionary = doc()["butts"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:525")
	var best := field(seed, day, _names(lv))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:526")
	var shots: Array = rec["shots"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:527")
	var n := shots.size()
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:528")
	var left := int(b["arrows"]) - n
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:529")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:530")
	if not best.is_empty():
		facts.append({"k": word("fact_beat"), "v": word("fact_beat_v", {"who": best[0]["name"], "n": int(best[0]["n"])})})
		facts.append({"k": word("fact_field"), "v": ", ".join(PackedStringArray(best.slice(1).map(func(r: Dictionary) -> String: return "%s %d" % [r["name"], r["n"]])))})
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:533")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:534")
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
	zzt = LoadTrace.zz(zzt, "town_fair.gd _butts_page:546")
	return {"body": word("done") if bool(rec["paid"]) and left == 0 else word("body_butts", {"sum": int((doc()["prize"] as Dictionary)["sum"])}), "facts": facts, "choices": choices}


## A chance in words' tenths, to the half ("4.5 in 10" reads as "4 or 5"): never told better than it is.
static func tenths(p: float) -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(floori(p * 10.0 + 0.0001), 0, 10)


func _ring_page(lv: Node, rec: Dictionary, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var opp := opponent(TownLife._seed(lv.get(&"session")), day, _names(lv))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _ring_page:556")
	if opp.is_empty():
		return {"body": word("done"), "facts": [], "choices": []}
	zzt = LoadTrace.zz(zzt, "town_fair.gd _ring_page:558")
	var d: Dictionary = rec["duel"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd _ring_page:559")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "town_fair.gd _ring_page:560")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_fair.gd _ring_page:561")
	var body := word("body_ring", {"opp": opp["name"], "habit": word("habit_" + String(opp["habit"])), "sum": int((doc()["prize"] as Dictionary)["sum"])})
	zzt = LoadTrace.zz(zzt, "town_fair.gd _ring_page:562")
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
	zzt = LoadTrace.zz(zzt, "town_fair.gd _ring_page:577")
	return {"body": body, "facts": facts, "choices": choices}


func choose(tl: Object, lv: Node, _biz: Dictionary, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := choice.split(":")
	zzt = LoadTrace.zz(zzt, "town_fair.gd choose:582")
	var g := String(a[1]) if a.size() > 2 else ""
	zzt = LoadTrace.zz(zzt, "town_fair.gd choose:583")
	var f := now(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd choose:584")
	if f.is_empty() or not (g in GAMES) or ValleyRest.fight_refusal(lv, TownLife._slot(lv)) != "":
		tl.call(&"choose", lv, "leave")
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_fair.gd choose:587")
	var rec := record(TownLifeLog.of(lv.get(&"session")), TownLife._slot(lv), int(f["day"]))
	zzt = LoadTrace.zz(zzt, "town_fair.gd choose:588")
	var out := _enter(tl, lv, rec, g) if String(a[2]) == "enter" else (_shoot(tl, lv, rec, a) if g == "butts" else _wrestle(tl, lv, rec, a))
	zzt = LoadTrace.zz(zzt, "town_fair.gd choose:589")
	_page(tl, lv, g, String(out["text"]))
	zzt = LoadTrace.zz(zzt, "town_fair.gd choose:590")
	return out


func _enter(tl: Object, lv: Node, rec: Dictionary, g: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var key := "paid" if g == "butts" else "ring_paid"
	zzt = LoadTrace.zz(zzt, "town_fair.gd _enter:595")
	var entry := int(doc()["entry"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd _enter:596")
	if (bool(rec[key]) and not planted_twice) or TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < entry:
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_fair.gd _enter:598")
	tl.call(&"pay", lv, -entry)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _enter:599")
	rec[key] = true
	zzt = LoadTrace.zz(zzt, "town_fair.gd _enter:600")
	if g == "butts":
		rec["shots"] = []
	else:
		var opp := opponent(TownLife._seed(lv.get(&"session")), int(rec["day"]), _names(lv))
		rec["duel"] = TownArena.new_duel(TownLife._seed(lv.get(&"session")), TownLife._slot(lv), PART, int(rec["day"]), ring_cfg(), opp, _power(lv), "unarmed", "class", 0)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _enter:605")
	return {"ok": true, "text": ""}


func _shoot(tl: Object, lv: Node, rec: Dictionary, a: PackedStringArray) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b: Dictionary = doc()["butts"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:610")
	var seed := TownLife._seed(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:611")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:612")
	var day := int(rec["day"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:613")
	var shots: Array = rec["shots"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:614")
	var n := shots.size()
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:615")
	if not bool(rec["paid"]) or n >= int(b["arrows"]):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:617")
	var waited := int(rec.get("waited_at", -1)) == n
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:618")
	if String(a[2]) == "wait":
		if bool(rec["waited"]) or wind_of(seed, day, n) == 0:
			return {"ok": false, "text": ""}
		rec["waited"] = true
		rec["waited_at"] = n
		return {"ok": true, "text": word("waited")}
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:624")
	var m := _mark(String(a[3]) if a.size() > 3 else "")
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:625")
	if m.is_empty():
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:627")
	var hit := hits(seed, slot, day, n, hit_chance(m, _level(lv, String(b["skill"])), wind_of(seed, day, n, waited)))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:628")
	shots.append(int(m["points"]) if hit else 0)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:629")
	rec["shots"] = shots
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:630")
	if hit:
		_learn(lv, String(b["skill"]), "range_shot")
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:632")
	var text := word("hit_" + String(m["id"]), {"points": int(m["points"])}) if hit else word("miss%d" % mini(n, 2))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:633")
	if shots.size() == int(b["arrows"]):
		var best := field(seed, day, _names(lv))
		var won := _took_butts(rec, best)
		text += " " + (word("won_butts", {"n": total(shots), "sum": int(doc()["prize"]["sum"])}) if won else word("lost_butts", {"n": total(shots), "who": best[0]["name"], "best": int(best[0]["n"])}))
		_over(tl, lv, rec, "butts", won)
	zzt = LoadTrace.zz(zzt, "town_fair.gd _shoot:638")
	return {"ok": true, "text": text, "hit": hit}


func _wrestle(tl: Object, lv: Node, rec: Dictionary, a: PackedStringArray) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = rec["duel"]
	zzt = LoadTrace.zz(zzt, "town_fair.gd _wrestle:643")
	if not bool(rec["ring_paid"]) or d.is_empty() or bool(d["over"]) or a.size() < 4:
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_fair.gd _wrestle:645")
	var r := TownArena.duel_round(d, String(a[3]), ring_cfg(), TownLife._seed(lv.get(&"session")))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _wrestle:646")
	if not bool(r.get("ok", false)):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_fair.gd _wrestle:648")
	var dealt := int(r["dealt"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd _wrestle:649")
	var taken := int(r["taken"])
	zzt = LoadTrace.zz(zzt, "town_fair.gd _wrestle:650")
	if dealt > 0:
		_learn(lv, String((doc()["ring"] as Dictionary)["skill"]), "light_hit")
	zzt = LoadTrace.zz(zzt, "town_fair.gd _wrestle:652")
	var text := word("round", {"mine": word("move_" + String(r["mine"])), "opp": d["opp_name"], "theirs": word("move_" + String(r["theirs"])),
		"what": word("what_both" if dealt > 0 and taken > 0 else ("what_me" if dealt > 0 else ("what_them" if taken > 0 else "what_none")))})
	zzt = LoadTrace.zz(zzt, "town_fair.gd _wrestle:654")
	if bool(r["over"]):
		text += " " + word("won_ring" if bool(r["won"]) else "lost_ring", {"opp": d["opp_name"], "sum": int(doc()["prize"]["sum"])})
		rec["ring_won"] = bool(r["won"])
		_over(tl, lv, rec, "ring", bool(r["won"]))
	zzt = LoadTrace.zz(zzt, "town_fair.gd _wrestle:658")
	return {"ok": true, "text": text, "round": r}


## The end of a game: its time, and the prize for who won it.
func _over(tl: Object, lv: Node, rec: Dictionary, g: String, won: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if won:
		var pz: Dictionary = doc()["prize"]
		var slot := TownLife._slot(lv)
		var log := TownLifeLog.of(lv.get(&"session"))
		tl.call(&"pay", lv, int(pz["sum"]))
		log.add_bag(slot, String((doc()[g] as Dictionary)["keep"]), 1)
		log.add_fame(slot, TownLife.VALLEY_SID, int(pz["fame"]))
		(rec["wins"] as Dictionary)[g] = int((rec["wins"] as Dictionary).get(g, 0)) + 1
	zzt = LoadTrace.zz(zzt, "town_fair.gd _over:671")
	tl.call(&"_pass_time", lv, int((doc()["minutes"] as Dictionary)[g]))
