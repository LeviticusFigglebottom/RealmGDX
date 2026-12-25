class_name TownFalls
extends RefCounted
## Cloud PR: towns that changed hands in living memory, told by name in a land of shifting borders (TownWorld `borders`),
## after TownFates' model: the Chronicle's own SettlementCaptured and Annexed events, the walked town's first, then the
## nearest, each town once and by its last fall. `of` gives rows a talk tells as TownFates' (the `fate` scope of
## world.json's fate.taken.* lines); `top` the one that everybody knows (TownWorld's fell_* facts). Pure reads, no draws.

const KIND_CAPTURED := 7           # chronicle/src/core_tokens.h EK_SETTLEMENT_CAPTURED
const KIND_ANNEXED := 8            # EK_ANNEXED: the place is the lost realm's capital
const MEMORY_YEARS := 60
const MOST := 4
const DAYS_PER_YEAR := 360
const TICKS_PER_DAY := 1440
## get_fates' own importance scale begins above this; a captured town is recorded at 0.3 and more.
const MIN_IMPORTANCE := 0.29

static var _cache := {}            # Chronicle instance id -> {n, last, rows}


## Every fall in the Chronicle's log, oldest first: {town, realm, was, tick, event, how}. Read once, then only its new end.
static func falls(ch: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	var n := int(ch.call(&"event_count"))
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:23")
	var key := ch.get_instance_id()
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:24")
	var c: Dictionary = _cache.get(key, {})
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:25")
	if not c.is_empty():
		var seam: Array = ch.call(&"events_since", int(c["n"]) - 1, 0.0, false).slice(0, 1) if n >= int(c["n"]) and n - int(c["n"]) < 4096 and int(c["n"]) > 0 else []
		if seam.is_empty() or _stamp(seam[0]) != String(c["last"]):
			c = {}                  # another history under the same object: read it anew
		elif int(c["n"]) == n:
			return c["rows"]
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:31")
	var rows: Array = c.get("rows", [])
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:32")
	for ev: Dictionary in ch.call(&"events_since", int(c.get("n", 0)), MIN_IMPORTANCE, false):
		var k := int(ev.get("kind", 0))
		if k != KIND_CAPTURED and k != KIND_ANNEXED:
			continue
		var by := 0
		var was := 0
		for a: Dictionary in ev.get("actors", []):
			if int(a["role"]) == 0 and by == 0:
				by = int(a["id"])
			elif int(a["role"]) == 1 and was == 0:
				was = int(a["id"])
		rows.append({"town": int(ev.get("place", 0)), "realm": by, "was": was, "tick": int(ev.get("tick", 0)), "event": int(ev.get("id", 0)), "how": "taken" if k == KIND_CAPTURED else "signed"})
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:44")
	var last := ""
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:45")
	if n > 0:
		var tail: Array = ch.call(&"events_since", n - 1, 0.0, false)
		last = _stamp(tail[0]) if not tail.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:48")
	if _cache.size() > 8:
		_cache.clear()
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:50")
	_cache[key] = {"n": n, "last": last, "rows": rows}
	zzt = LoadTrace.zz(zzt, "town_falls.gd falls:51")
	return rows


## The stamp of the `n`th event, to know whether a history read before is still this one ("" without one).
static func last_stamp(ch: Object, n: int) -> String:
	var zzt := Time.get_ticks_usec()
	var tail: Array = ch.call(&"events_since", n - 1, 0.0, false).slice(0, 1) if n > 0 else []
	zzt = LoadTrace.zz(zzt, "town_falls.gd last_stamp:57")
	return _stamp(tail[0]) if not tail.is_empty() else ""


static func _stamp(ev: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "%d|%d|%d|%s" % [int(ev.get("id", 0)), int(ev.get("tick", 0)), int(ev.get("place", 0)), String(ev.get("text", ""))]


## The falls people here still tell, the walked town's own first, then the nearest town's: TownFates' rows.
static func of(session: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	var ch: Variant = session.get(&"chronicle") if session != null else null
	zzt = LoadTrace.zz(zzt, "town_falls.gd of:67")
	if not (ch is Object) or not is_instance_valid(ch) or not (ch as Object).has_method(&"events_since") or not (ch as Object).has_method(&"get_realms") \
			or not bool(TownWorld.of_session(session).get("borders", false)):
		return []
	zzt = LoadTrace.zz(zzt, "town_falls.gd of:70")
	var towns := {}
	zzt = LoadTrace.zz(zzt, "town_falls.gd of:71")
	for t: Dictionary in (ch as Object).call(&"get_settlements"):
		towns[int(t["id"])] = t
	zzt = LoadTrace.zz(zzt, "town_falls.gd of:73")
	var realms := {}
	zzt = LoadTrace.zz(zzt, "town_falls.gd of:74")
	for r: Dictionary in (ch as Object).call(&"get_realms"):
		realms[int(r["id"])] = String(r.get("name", ""))
	zzt = LoadTrace.zz(zzt, "town_falls.gd of:76")
	return pick(falls(ch as Object), towns, realms, int(session.get(&"active_settlement_id")), int((ch as Object).call(&"get_tick")), session)


static func pick(rows: Array, towns: Dictionary, realms: Dictionary, sid: int, now: int, session: Object = null) -> Array:
	var zzt := Time.get_ticks_usec()
	var here: Dictionary = towns.get(sid, {})
	zzt = LoadTrace.zz(zzt, "town_falls.gd pick:81")
	var last := {}
	zzt = LoadTrace.zz(zzt, "town_falls.gd pick:82")
	for r: Dictionary in rows:                      # oldest first: a town's last fall is the one that counts
		if towns.has(int(r["town"])) and String(realms.get(int(r["realm"]), "")) != "" and String(realms.get(int(r["was"]), "")) != "" and int(r["realm"]) != int(r["was"]):
			last[int(r["town"])] = r
	zzt = LoadTrace.zz(zzt, "town_falls.gd pick:85")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_falls.gd pick:86")
	for t: int in last:
		var r: Dictionary = last[t]
		var days := (now - int(r["tick"])) / TICKS_PER_DAY
		if days > MEMORY_YEARS * DAYS_PER_YEAR or int((towns[t] as Dictionary).get("ruined", 0)) != 0 or int((towns[t] as Dictionary).get("owner", 0)) != int(r["realm"]):
			continue
		var d := Vector2(float(int(towns[t].get("x", 0)) - int(here.get("x", 0))), float(int(towns[t].get("z", 0)) - int(here.get("z", 0)))).length() if not here.is_empty() else 0.0
		var nm := String(session.call(&"settlement_name", t)) if session != null and session.has_method(&"settlement_name") and t == sid else String((towns[t] as Dictionary).get("name", ""))
		out.append({"what": "taken", "line": "%s.%s" % [String(r["how"]), "here" if t == sid else "near"], "days": days, "ago": ago(days), "event": int(r["event"]), "town": nm,
			"realm": String(realms[int(r["realm"])]), "conqueror": String(realms[int(r["realm"])]), "old_realm": String(realms[int(r["was"])]), "ruler": "", "old_ruler": "",
			"home": t == sid, "far": d, "always": true})
	zzt = LoadTrace.zz(zzt, "town_falls.gd pick:96")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return bool(a["home"]) if bool(a["home"]) != bool(b["home"]) else (float(a["far"]) < float(b["far"]) if float(a["far"]) != float(b["far"]) else int(a["event"]) > int(b["event"])))
	zzt = LoadTrace.zz(zzt, "town_falls.gd pick:98")
	return out.slice(0, MOST)


## The fall everybody here knows of, as TownWorld's facts: {fell_town, fell_to, fell_from, fell_ago}, {} without one.
static func top(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rows := of(session)
	zzt = LoadTrace.zz(zzt, "town_falls.gd top:104")
	if rows.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_falls.gd top:106")
	return {"fell_town": rows[0]["town"], "fell_to": rows[0]["realm"], "fell_from": rows[0]["old_realm"], "fell_ago": rows[0]["ago"], "fell_here": bool(rows[0]["home"])}


## How long since, as somebody says it who was there or whose mother was.
static func ago(days: int) -> String:
	var zzt := Time.get_ticks_usec()
	if days <= 270:
		return TownFates.ago(days)
	zzt = LoadTrace.zz(zzt, "town_falls.gd ago:113")
	var y := maxi(1, roundi(float(days) / DAYS_PER_YEAR))
	zzt = LoadTrace.zz(zzt, "town_falls.gd ago:114")
	if y == 1:
		return "last year"
	zzt = LoadTrace.zz(zzt, "town_falls.gd ago:116")
	if y <= 12:
		return "%s years ago" % TownWorld.NUMBERS[y]
	zzt = LoadTrace.zz(zzt, "town_falls.gd ago:118")
	if y <= 25:
		return "twenty years ago" if y >= 17 else "fifteen years ago"
	zzt = LoadTrace.zz(zzt, "town_falls.gd ago:120")
	return "in my father's day" if y <= 42 else "in my grandmother's day"
