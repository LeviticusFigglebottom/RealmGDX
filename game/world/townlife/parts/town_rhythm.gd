class_name TownRhythm
extends RefCounted
## Cloud CT: a town's rhythm, the part `rhythm` (docs/cloud/ct/TOWN_LIFE.md section 4). Market days, rest days,
## feasts, the curfew, the bells and the watch's shifts, every word and hour from the theme's `towns/rhythm.json`.
##
## The core is pure: `day_of(seed, town, day, hour, crises)` is a function of the world seed, the town record
## (TownModel's: sid, entity, tier, culture), the valley day and hour and the town's crises, so every client and every
## reload agrees. TownLife reads it through `rhythm_at` (hours over a kind's, after its crisis hours); `tick` rings the
## bells on the HUD in the town the player walks (Belorgard); `extra_choices` / `choose` offer one small thing to do on
## a market day or a feast. RNG: RealmRng STREAM_TWN_LIFE, keys 0x7200.. (this part's namespace).

## Planted fault (tests): the bells by the season's table, whatever the sun does.
static var planted_clock := false      # op_lint: static ok, a test's

const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/rhythm.json"
const PART := "rhythm"
const SALT_MARKET := 0x7201
const SALT_OBS := 0x7210
const SALT_STALL := 0x7230
const SALT_KEPT := 0x7300
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
const HOLIDAYS := "culture.holiday_density"
const OBSERVANCES := "culture.minor_observances"
const N_RHYTHM := 0x31
const BELL_LATE_MIN := 150.0     # a bell that rang longer ago than this, while he slept or waited, is not told any more
const BELL_M := 250.0            # so far past a town's edge its bell carries
const FX_PAY := "coin"  # theme-lint: ok (TownLife effect key, TownCatalog.EFFECT_KEYS)

static var _docs: Dictionary = {}

var _last_min := -1.0
var _rung: Dictionary = {}       # "day:bell" -> true, today's only
var _cache_key := ""
var _cache: Dictionary = {}


# ------------------------------------------------------------------ data

static func doc() -> Dictionary:
	return _load("rhythm", func() -> Variant: return _ThemeData.load_json(DATA_SUB))


static func _load(key: String, f: Callable) -> Dictionary:
	if not _docs.has(key):
		var v: Variant = f.call()
		_docs[key] = v if v is Dictionary else {}
	return _docs[key] as Dictionary


static func _observances() -> Dictionary:
	return _load("obs", func() -> Variant: return DataRoot.load_json("cultures/_observances.json"))


static func _observance_words() -> Dictionary:
	return _load("obs_words", func() -> Variant: return _ThemeData.load_json("cultures/_observances.json"))


static func _culture(cid: String) -> Dictionary:
	return _load("c:" + cid, func() -> Variant: return DataRoot.load_json("cultures/%s.json" % cid))


static func _culture_words(cid: String) -> Dictionary:
	return _load("cw:" + cid, func() -> Variant: return _ThemeData.load_json("cultures/%s.json" % cid))


static func _clock() -> Dictionary:
	return _load("clock", func() -> Variant: return AiData.load_doc("valley_clock"))


# ------------------------------------------------------------------ the pure core

## The town's day at `day` (valley day index) and `hour` (0..24): {market_day, market_name, stalls, feast (id or ""),
## feast_name, rest_day, curfew (bool), curfew_from (hour or -1), hours {kind: {open, close[, shut]}} (only the kinds
## the rhythm changes; TownModel.hours_of lays them over a kind's crisis hours), bell (rung this hour or ""), bells
## [{id, hour, words}], watch {shift, words, posts, kinds, change}, season, day_of_year, culture}.
## `curfew_on` (bool): whether a curfew stands, where somebody proclaims it (the walked town: ValleyNight); null: the crises say.
static func day_of(seed: int, town: Dictionary, day: int, hour: float, crises: Array = [], year_shift := 0, curfew_on: Variant = null) -> Dictionary:
	var d := doc()
	var cid := String(town.get("culture", ""))
	if cid == "" or _culture(cid).is_empty():
		cid = String(d.get("default_culture", ""))
	var ti := maxi(0, TownCatalog.tier_index(String(town.get("tier", "village"))))
	var cal: Dictionary = d.get("calendar", {}) as Dictionary
	var dpy := maxi(1, int(cal.get("days_per_year", 360)))
	var dps := maxi(1, int(cal.get("days_per_season", 90)))
	var doy := posmod(day + year_shift, dpy) + 1      # cloud WE: a journey begun in another season has its feasts there too
	var si := clampi((doy - 1) / dps, 0, 3)
	var seasons: Array = cal.get("seasons", []) as Array
	var season := String(seasons[si]) if si < seasons.size() else ""
	var ent := int(town.get("entity", 0))
	var weights: Dictionary = (_observances().get("culture_weights", {}) as Dictionary).get(cid, {}) as Dictionary

	# market day
	var mk: Dictionary = d.get("market", {}) as Dictionary
	var every := maxi(1, int(mk.get("every_days", 7)))
	var m_off := market_offset(seed, town)
	var market := ti >= TownCatalog.tier_index(String(mk.get("tier_min", "village"))) and posmod(day, every) == m_off
	# rest day: a culture that keeps a weekly rite rests after_market days after its market day
	var rs: Dictionary = d.get("rest", {}) as Dictionary
	var after := int(((rs.get("by_culture", {}) as Dictionary).get(cid, {}) as Dictionary).get("after_market", rs.get("after_market", 1)))
	var r_every := maxi(1, int(rs.get("every_days", 7)))
	var rest := float(weights.get(String(rs.get("observance", "")), 0)) > 0.0 and posmod(day, r_every) == posmod(m_off + after, r_every) and not market
	# feast: a calendar holiday with a feast's activities, else a kept observance's day
	var fe := feast_of(seed, town, cid, day, doy)
	# curfew
	var cf: Dictionary = d.get("curfew", {}) as Dictionary
	var curfew := false
	for c: Variant in crises:
		if c in (cf.get("crises", []) as Array):
			curfew = true
	if curfew_on is bool:
		curfew = curfew_on
	var cf_from := int(cf.get("from", 21)) if curfew else -1
	var cf_until := int(cf.get("until", 6))

	# hours, over each kind's (crisis hours first)
	var hours: Dictionary = {}
	for kid: String in TownCatalog.kind_ids():
		var base := TownModel.hours_of({"kind": kid}, crises)
		var h := base.duplicate()
		if market:
			h = widen(h, (mk.get("widen", {}) as Dictionary).get(kid, null))
		if String(fe.get("id", "")) != "":
			h = widen(h, ((d.get("feast", {}) as Dictionary).get("long", {}) as Dictionary).get(kid, null))
		if rest:
			if kid in (rs.get("shut", []) as Array) and String(fe.get("id", "")) == "":
				h["shut"] = true
			h = widen(h, (rs.get("open_long", {}) as Dictionary).get(kid, null))
		if curfew and kid in (cf.get("shut", []) as Array):
			h = curb(h, cf_from, cf_until)
		if h != base:
			hours[kid] = h

	# bells
	var bl: Dictionary = d.get("bells", {}) as Dictionary
	var bw: Dictionary = (bl.get("words_by_culture", {}) as Dictionary).get(cid, bl.get("words", {})) as Dictionary      # (whose hours are told by a horn or a drum)
	var dawn := _by_season(bl.get("dawn", 6), si)
	var dusk := _by_season(bl.get("dusk", 18), si)
	if not is_nan(DayLight.today) and not planted_clock:      # lane N: they ring at the sun's own hours, the dusk bell before the curfew's
		dawn = roundi(DayLight.rise_h())
		dusk = mini(roundi(DayLight.set_h()), int(bl.get("dusk_latest", 20)))
	var bells: Array = [
		{"id": "dawn", "hour": dawn}, {"id": "noon", "hour": _by_season(bl.get("noon", 12), si)}, {"id": "dusk", "hour": dusk}]
	if curfew:
		bells.append({"id": "curfew", "hour": cf_from})
	var tname := String(town.get("name", ""))
	var tv := {"town": tname if tname != "" else String((d.get("words", {}) as Dictionary).get("town_unnamed", ""))}
	var ih := int(floor(fposmod(hour, 24.0)))
	var bell := ""
	for b: Dictionary in bells:
		b["words"] = TownModel.fill(String(bw.get(String(b["id"]), "")), tv)
		if int(b["hour"]) == ih:
			bell = String(b["id"])

	# the watch: day shift from dawn to dusk, doubled in a curfew
	var wt: Dictionary = d.get("watch", {}) as Dictionary
	var shift := "day" if ih >= dawn and ih < dusk else "night"
	var posts: Array = wt.get("posts", [1]) as Array
	var n_posts := int(posts[mini(ti, posts.size() - 1)]) if not posts.is_empty() else 0
	if curfew:
		n_posts *= maxi(1, int(wt.get("double", 2)))
	var watch := {"shift": shift, "words": String((wt.get("words", {}) as Dictionary).get(shift, "")), "posts": n_posts,
		"kinds": (wt.get("kinds", []) as Array).duplicate(), "change": ih == dawn or ih == dusk}

	var stalls: Array = mk.get("stalls", [0]) as Array
	return {"market_day": market, "market_name": _obs_name(String(mk.get("observance", "")), cid),
		"stalls": int(stalls[mini(ti, stalls.size() - 1)]) if market and not stalls.is_empty() else 0,
		"feast": String(fe.get("id", "")), "feast_name": String(fe.get("name", "")), "feast_from": String(fe.get("from", "")),
		"rest_day": rest, "curfew": curfew, "curfew_from": cf_from, "hours": hours, "bell": bell, "bells": bells,
		"watch": watch, "season": season, "day_of_year": doy, "culture": cid}


## The town's market day in the week (0..every-1): Belorgard keeps the valley clock's, any other town a seeded one.
static func market_offset(seed: int, town: Dictionary) -> int:
	var every := maxi(1, int((doc().get("market", {}) as Dictionary).get("every_days", 7)))
	if bool(town.get("clock_market", String(town.get("sid", "")) == TownLife.VALLEY_SID)):
		var ck := _clock()
		if int(ck.get("market_day_every_days", every)) == every:
			return posmod(int(ck.get("market_day_offset", 0)), every)
	return RealmRng.draw_int_range(seed, int(town.get("entity", 0)), RealmRng.STREAM_TWN_LIFE, SALT_MARKET, N_RHYTHM, 0, every - 1)


## New Journey's rules on feast days, laid on the town's record (`feast_rules`) for the pure core; the record as it is
## when the journey says nothing of them.
static func with_feast_rules(town: Dictionary, ov: Dictionary) -> Dictionary:
	if not ov.has(HOLIDAYS) and not ov.has(OBSERVANCES):
		return town
	var out := town.duplicate()
	out["feast_rules"] = {"holidays": clampf(float(ov.get(HOLIDAYS, 1.0)), 0.0, 2.0), "observances": clampf(float(ov.get(OBSERVANCES, 1.0)), 0.0, 2.0)}
	return out


## The feast at the town on `day` ({id, name, from: holiday|observance} or {}): the culture's calendar holidays whose
## activities include a feast's, then the observances in feast.observances the culture keeps (one day in their cycle,
## drawn per town).
static func feast_of(seed: int, town: Dictionary, cid: String, day: int, doy: int) -> Dictionary:
	var fd: Dictionary = doc().get("feast", {}) as Dictionary
	if String(town.get("feast_kept", "")) == "none":          # hunger, siege or fire (TownFeast): no feast this year, nor a fair
		return {}
	var hol := holiday_on(cid, doy, seed, town)
	var often := float((town.get("feast_rules", {}) as Dictionary).get("observances", 1.0))
	if not hol.is_empty():
		return {"id": hol.id, "name": hol.name, "from": "holiday"}
	if TownCatalog.tier_index(String(town.get("tier", "village"))) < TownCatalog.tier_index(String(fd.get("observance_tier_min", "village"))):
		return {}
	if often <= 0.0:                                 # culture.minor_observances: how often the small feast days come round
		return {}
	var weights: Dictionary = (_observances().get("culture_weights", {}) as Dictionary).get(cid, {}) as Dictionary
	var cyc: Dictionary = _observances().get("cycle_days", {}) as Dictionary
	var i := 0
	for o_v: Variant in (fd.get("observances", []) as Array):
		var oid := String(o_v)
		i += 1
		if float(weights.get(oid, 0)) <= 0.0:
			continue
		var n := maxi(1, int(round(float(maxi(1, int(cyc.get(oid, 14)))) / often)))
		var off := RealmRng.draw_int_range(seed, int(town.get("entity", 0)), RealmRng.STREAM_TWN_LIFE, SALT_OBS + i, N_RHYTHM, 0, n - 1)
		if posmod(day, n) == off:
			return {"id": oid, "name": _obs_name(oid, cid), "from": "observance"}
	return {}


## The culture's calendar holiday with a feast's activities on day-of-year `doy` (1-based): {id, name, lean (what it is
## called in a hungry year, "" when the culture has no word), nth (0 on its first day)} or {}.
static func holiday_on(cid: String, doy: int, seed := 0, town: Dictionary = {}) -> Dictionary:
	var d := doc()
	if cid == "" or _culture(cid).is_empty():
		cid = String(d.get("default_culture", ""))
	var acts: Array = (d.get("feast", {}) as Dictionary).get("activities", []) as Array
	var holidays := float((town.get("feast_rules", {}) as Dictionary).get("holidays", 1.0))
	var cal: Dictionary = d.get("calendar", {}) as Dictionary
	var dpy := maxi(1, int(cal.get("days_per_year", 360)))
	var cw: Dictionary = _culture_words(cid).get("holidays", {}) as Dictionary
	for h_v: Variant in (_culture(cid).get("holidays", []) as Array):
		if not (h_v is Dictionary):
			continue
		var h: Dictionary = h_v
		var fun := false
		for a: Variant in (h.get("activities", []) as Array):
			if a in acts:
				fun = true
		var anchor: Dictionary = h.get("anchor", {}) as Dictionary if h.get("anchor", null) is Dictionary else {}
		if not fun or String(anchor.get("type", "")) != "season":
			continue
		# culture.holiday_density: at 0 the core holidays alone, up to 1 a part of the others (each kept or not for good),
		# above it every holiday goes on longer.
		if holidays < 1.0 and not bool(h.get("core", false)) and RealmRng.draw_f01(seed, int(town.get("entity", 0)), RealmRng.STREAM_TWN_LIFE, SALT_KEPT + RealmRng.hash_string(String(h.get("id", ""))) % 1000, N_RHYTHM) >= holidays:
			continue
		var start := anchor_day(anchor, dpy, int(cal.get("days_per_season", 90)))
		var dur := maxi(1, int(round(float(maxi(1, int(h.get("duration_days", 1)))) * maxf(1.0, holidays))))
		if posmod(doy - start, dpy) < dur:
			var hid := String(h.get("id", ""))
			var words: Dictionary = cw.get(hid, {}) as Dictionary
			return {"id": hid, "name": String(words.get("name", hid)), "lean": String(words.get("lean_name", "")), "nth": posmod(doy - start, dpy)}
	return {}


## The 1-based day of the year a season anchor falls on (the rule of journey_start.gd and the calendar HUD).
static func anchor_day(anchor: Dictionary, dpy: int, dps: int) -> int:
	if anchor.has("year_frac"):
		return clampi(int(round(clampf(float(anchor["year_frac"]), 0.0, 0.9999) * float(dpy))) + 1, 1, dpy)
	var seasons: Array = (doc().get("calendar", {}) as Dictionary).get("seasons", []) as Array
	var sidx := maxi(0, seasons.find(String(anchor.get("season", "")).to_lower()))
	return clampi(sidx * dps + int(round(clampf(float(anchor.get("at", 0.5)), 0.0, 0.9999) * float(dps))) + 1, 1, dpy)


static func _obs_name(oid: String, cid: String) -> String:
	var nm: Dictionary = (_observance_words().get("names", {}) as Dictionary).get(oid, {}) as Dictionary
	return String(nm.get(cid, nm.get("default", oid)))


static func _by_season(v: Variant, si: int) -> int:
	if v is Array:
		var a: Array = v
		return int(a[clampi(si, 0, a.size() - 1)]) if not a.is_empty() else 0
	return int(v)


## `h` opened `w[0]` hours earlier and closed `w[1]` hours later (a span of 23 hours or more is always open). An
## always-open or shut kind, or no widen pair, is left as it is.
static func widen(h: Dictionary, w: Variant) -> Dictionary:
	if not (w is Array) or (w as Array).size() < 2 or bool(h.get("shut", false)):
		return h
	var o := int(h.get("open", 0))
	var c := int(h.get("close", 24))
	if o == c or (o <= 0 and c >= 24):
		return h
	var span := posmod(c - o, 24)
	var early := int((w as Array)[0])
	var late := int((w as Array)[1])
	var out := h.duplicate()
	if span + early + late >= 23:
		out["open"] = 0
		out["close"] = 24
		return out
	out["open"] = posmod(o - early, 24)
	out["close"] = posmod(o - early + span + early + late, 24)
	if int(out["close"]) == 0:
		out["close"] = 24
	return out


## `h` under a curfew from `from` to `until`: closes at `from`; a kind that opens inside the curfew stays shut.
static func curb(h: Dictionary, from: int, until: int) -> Dictionary:
	var out := h.duplicate()
	var o := int(h.get("open", 0))
	var c := int(h.get("close", 24))
	var always := o == c or (o <= 0 and c >= 24)
	if always:
		out["open"] = until
		out["close"] = from
		return out
	var in_curfew := o >= from or o < until
	if in_curfew:
		out["shut"] = true
		return out
	var span := posmod(c - o, 24)
	if o + span > from:
		out["close"] = from
	return out


# ------------------------------------------------------------------ TownLife's part

## The town's rhythm now (TownLife.rhythm_at): today's day_of for `sid`, cached for the hour.
## The days the calendar's season stands off the plain count of days (time.start_season).
static func year_shift(s: Object) -> int:
	var ws := WeatherActs.sim_of(s)
	return ws._season_offset * WeatherClimateSim.DAYS_PER_SEASON if ws != null else 0


func rhythm_at(tl: Object, lv: Node, sid: String) -> Dictionary:
	if tl == null or lv == null:
		return {}
	var town: Dictionary = tl.call(&"town_of", lv, sid) as Dictionary
	if town.is_empty():
		return {}
	var day := TownLife.today(lv)
	var hour := TownLife.hour_of(lv)
	var crises: Array = tl.call(&"crises_at", lv, sid) as Array
	var s: Object = lv.get(&"session")
	var seed := TownLife._seed(s)
	var cf: Variant = ValleyNight.stands(s) and ValleyNight.town_of(s) == 0 if sid == TownLife.VALLEY_SID else null      # cloud X night: the one curfew, proclaimed with its end
	var tf := TownFeast.at(s, day) if sid == TownLife.VALLEY_SID and s != null else {}
	var kept := String(tf.get("kept", "")) if String(tf.get("near", "")) == "today" else ""
	var ov: Dictionary = _JourneyKnobs.overrides_of(s) if s != null else {}
	var key := "%d:%s:%d:%d:%s:%s:%s:%s:%s" % [seed, sid, day, int(floor(hour)), ",".join(PackedStringArray(crises)), kept, ov.get(HOLIDAYS), ov.get(OBSERVANCES), str(cf)]
	if key == _cache_key:
		return _cache
	if String(town.get("culture", "")) == "" and s != null and s.has_method(&"settlement_culture"):
		town = town.duplicate()
		town["culture"] = String(s.call(&"settlement_culture"))
	town = with_feast_rules(town, ov)
	if kept != "":
		town = town.duplicate()
		town["feast_kept"] = kept
	_cache = day_of(seed, town, day, hour, crises, year_shift(s), cf)
	_cache["feast_kept"] = kept if String(_cache.get("feast_from", "")) == "holiday" else ""
	_cache_key = key
	return _cache


## The town whose bells he hears: the one he is in or just outside, "" out in the country, where none carries.
static func in_earshot(lv: Node) -> String:
	var pa: Variant = lv.get(&"player_actor")
	if not WildEncounters.is_country(lv) or not (pa is Node3D) or not is_instance_valid(pa):
		return TownLife.VALLEY_SID
	var at := WildEncounters.town_at(lv, (pa as Node3D).global_position)
	if not bool(at["in_town"]) and float(at["town_m"]) > BELL_M:
		return ""
	for t: Dictionary in WildEncounters.towns(lv):
		if int(t["settlement_id"]) == int(at["town_sid"]) and (t["pos"] as Vector2).length() >= 1.0:
			return "s%d" % int(at["town_sid"])
	return TownLife.VALLEY_SID


## The bells on the HUD: when the valley clock crosses a bell's hour in the town the player walks, its
## words once per bell per day; after a jump (a night's sleep) only the latest bell crossed.
func tick(tl: Object, lv: Node, _dt: float) -> void:
	if tl == null or lv == null:
		return
	var now := TownLife.now_min(lv)
	if _last_min < 0.0 or now < _last_min:
		_last_min = now
		return
	if floori(now / 60.0) == floori(_last_min / 60.0):
		_last_min = now
		return
	var sid := in_earshot(lv)
	var town: Dictionary = {} if sid == "" else with_feast_rules(tl.call(&"town_of", lv, sid) as Dictionary, _JourneyKnobs.overrides_of(lv.get(&"session") as Object) if lv.get(&"session") is Object else {})
	if town.is_empty() or sid != TownLife.VALLEY_SID and CityDay.has_day(town):      # a town with a day of its own rings by itself (TownCity._bell)
		_last_min = now
		return
	var crises: Array = tl.call(&"crises_at", lv, sid) as Array
	var s: Object = lv.get(&"session")
	var seed := TownLife._seed(s)
	var curfew := ValleyNight.stands(s) and ValleyNight.town_of(s) == int(town.get("settlement_id", 0))
	if String(town.get("culture", "")) == "" and s != null and s.has_method(&"settlement_culture"):
		town = town.duplicate()
		town["culture"] = String(s.call(&"settlement_culture"))
	var ring := bells_crossed(seed, town, _last_min, now, crises, _rung, curfew if sid == TownLife.VALLEY_SID or curfew else null)
	_last_min = now
	var today := floori(now / 1440.0)
	for k: String in _rung.keys():
		if int(k.get_slice(":", 0)) < today - 1:
			_rung.erase(k)
	if ring.is_empty() or now - float(ring["_m"]) > BELL_LATE_MIN:
		return
	# The first hour's notice budget (docs/cloud/AUDIT1_ORDERS.md item 7): the bells are this system's words, so they
	# stay silent until the player has first used one of the town's businesses.
	var slot := TownLife._slot(lv)
	if s == null or (TownLifeLog.of(s).slot(slot)["biz"] as Dictionary).is_empty():
		return
	var hud: Variant = lv.get(&"hud")
	if String(ring["id"]) == "dusk" and sid == TownLife.VALLEY_SID:
		var eve := eve_words(tl, lv)
		if eve != "":
			ring["words"] = eve
	if hud is Object and hud != null and (hud as Object).has_method(&"show_toast") and String(ring.get("words", "")) != "":
		(hud as Object).call(&"show_toast", String(ring["words"]))


## Whose eve the dusk bell speaks of, one line and never two: the election before the market. A fair is a market day and is told
## in the market's line (TownVisitors.eve_line).
const EVES: Array[String] = ["election", "visitors"]

static func eve_words(tl: Object, lv: Node) -> String:
	for hn: String in EVES:
		var h: Object = (tl.get(&"handlers") as Dictionary).get(hn, null)
		var line := String(h.call(&"eve_line", tl, lv)) if h != null else ""
		if line != "":
			return line
	return ""


## The bell to ring between minutes `from_min` (exclusive) and `to_min` (inclusive): the latest one crossed that is not
## in `rung` ("day:id"); marks every crossed bell rung. {} when none.
static func bells_crossed(seed: int, town: Dictionary, from_min: float, to_min: float, crises: Array, rung: Dictionary, curfew_on: Variant = null) -> Dictionary:
	var out: Dictionary = {}
	var d0 := maxi(floori(from_min / 1440.0), floori(to_min / 1440.0) - 1)
	for d in range(d0, floori(to_min / 1440.0) + 1):
		var r := day_of(seed, town, d, 0.0, crises, 0, curfew_on)
		for b: Dictionary in (r["bells"] as Array):
			var m := float(d) * 1440.0 + float(int(b["hour"])) * 60.0
			var k := "%d:%s" % [d, String(b["id"])]
			if m > from_min and m <= to_min and not rung.has(k):
				rung[k] = true
				if out.is_empty() or m >= float(out.get("_m", 0.0)):
					out = b.duplicate()
					out["_m"] = m
	return out


## One choice on a business's card on a market day or a feast: work a stall, join the feast. Once a day each.
func extra_choices(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> Array:
	var rh := rhythm_at(tl, lv, String(biz.get("sid", "")))
	if rh.is_empty() or not bool(tl.call(&"is_open_now", lv, biz)):
		return []
	var d := doc()
	var kid := String(biz.get("kind", ""))
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var rec := TownLifeLog.of(s).part(slot, PART)
	var day := TownLife.today(lv)
	var money_w := String(TownCatalog.top().get("money_word", ""))
	var fd: Dictionary = (d.get("feast", {}) as Dictionary).get("act", {}) as Dictionary
	if String(rh.get("feast", "")) != "" and kid in (fd.get("kinds", []) as Array):
		var id := "%s:feast:%s" % [PART, String(biz["bid"])]
		var cost := feast_cost(fd, String(rh.get("feast_kept", "")) == "rich")
		var why := _why_not(rec, id, day, cost, TownLife.money_of(s, slot))
		return [{"id": id, "text": TownModel.fill(String(fd.get("label", "")), {"feast": String(rh.get("feast_name", "")), "cost": cost, "money": money_w}),
			"enabled": why == "", "hint": String(fd.get("hint", "")) if why == "" else why}]
	var md: Dictionary = (d.get("market", {}) as Dictionary).get("act", {}) as Dictionary
	if bool(rh.get("market_day", false)) and kid in (md.get("kinds", []) as Array):
		var id2 := "%s:market:%s" % [PART, String(biz["bid"])]
		var why2 := _why_not(rec, id2, day, 0, 1)
		return [{"id": id2, "text": TownModel.fill(String(md.get("label", "")), {"market": String(rh.get("market_name", ""))}),
			"enabled": why2 == "", "hint": String(md.get("hint", "")) if why2 == "" else why2}]
	return []


## A seat at the feast: `cost_rich` in a year of plenty, when the town pays for the most of it.
static func feast_cost(fd: Dictionary, rich: bool) -> int:
	return int(fd.get("cost_rich", fd.get("cost", 0))) if rich else int(fd.get("cost", 0))


static func _why_not(rec: Dictionary, id: String, day: int, cost: int, money: int) -> String:
	var w: Dictionary = doc().get("words", {}) as Dictionary
	if int((rec.get("done", {}) as Dictionary).get(id, -1)) == day:
		return String(w.get("done_today", ""))
	if cost > money:
		return TownModel.fill(String(w.get("short", "")), {"cost": cost, "money": String(TownCatalog.top().get("money_word", ""))})
	return ""


## The effects of joining the feast or working the stall (pure): {effects, text}. `day` picks the line; the stall's
## takings are drawn for the slot, the business and the day.
static func act_effects(seed: int, slot: int, biz: Dictionary, what: String, day: int, rich := false) -> Dictionary:
	var d := doc()
	var eff: Array = []
	var text := ""
	if what == "feast":
		var fd: Dictionary = (d.get("feast", {}) as Dictionary).get("act", {}) as Dictionary
		var cost := feast_cost(fd, rich)
		if cost > 0:
			eff.append({FX_PAY: -cost})
		for k: String in ["eat", "drink", "buff", "friend", "fame"]:
			if fd.has(k):
				eff.append({k: fd[k]})
		var ts: Array = fd.get("texts_rich" if rich and fd.has("texts_rich") else "texts", []) as Array
		text = String(ts[posmod(day + int(biz.get("index", 0)), ts.size())]) if not ts.is_empty() else ""
	elif what == "market":
		var md: Dictionary = (d.get("market", {}) as Dictionary).get("act", {}) as Dictionary
		var cr: Array = md.get("takings", [1, 1]) as Array
		var ent := absi(("%d:%s" % [slot, String(biz.get("bid", ""))]).hash())
		var coin := RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT_STALL, posmod(day, 1 << 20), int(cr[0]), int(cr[1]))
		eff.append({FX_PAY: coin})
		for k: String in ["tire", "friend", "fame"]:
			if md.has(k):
				eff.append({k: md[k]})
		var ts2: Array = md.get("texts", []) as Array
		text = TownModel.fill(String(ts2[posmod(day + int(biz.get("index", 0)), ts2.size())]), {"n": coin}) if not ts2.is_empty() else ""
	return {"effects": eff, "text": text}


## The answer to `rhythm:feast:<bid>` / `rhythm:market:<bid>`: the effects through TownLife (the one purse, the
## needs, the buffs), once a day, then the main card again with the line.
func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var parts := id.split(":", true, 2)
	if parts.size() < 3 or tl == null or lv == null:
		return {"ok": false, "text": ""}
	var what := String(parts[1])
	var avail := extra_choices(tl, lv, biz, {})
	var ok := false
	for c: Dictionary in avail:
		if String(c.get("id", "")) == id and bool(c.get("enabled", false)):
			ok = true
	if not ok:
		return {"ok": false, "text": ""}
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var day := TownLife.today(lv)
	var res := act_effects(TownLife._seed(s), slot, biz, what, day,
		String(rhythm_at(tl, lv, String(biz.get("sid", ""))).get("feast_kept", "")) == "rich")
	var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
	tl.call(&"_pass_time", lv, 60)            # an hour at the stall, or at the feast's tables
	var applied: Array = tl.call(&"apply_effects", lv, biz, st, res["effects"]) as Array
	TownLifeLog.of(s).set_biz(slot, String(biz["bid"]), st)
	var rec := TownLifeLog.of(s).part(slot, PART)
	if not (rec.get("done", null) is Dictionary):
		rec["done"] = {}
	(rec["done"] as Dictionary)[id] = day
	var text := String(res["text"])
	if tl.has_method(&"present_main"):
		tl.call(&"present_main", lv, text)
	return {"ok": true, "text": text, "applied": applied, "what": what}
