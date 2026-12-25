class_name ValleyMemory
extends RefCounted
## Cloud Y, two places near home that this world's own history puts there (orders A96 and G143; docs/cloud/y/PLACES.md, "Two places
## the past has left"; data/surfacing/dark_places.json holds every word and number):
##
##   the picture stone   one dated event of the Chronicle, the one that touched this town most, cut in low relief: the figures,
##                       towers, flames, crowns and the realms' own arms are put together from the event's kind and parts
##                       (scenic_forms_dark.gd). It is chosen once, and kept with the save: a stone does not change its mind.
##   the dark place      a field, a gibbet, a lime pit or a burnt farm, by what war, law, sickness or fire did here lately. It is
##                       there because of one event, stands as it was left until somebody puts it right, robs it or carries word
##                       to a named person in town, and is taken by another cause when its own is over.
##
## Both are rows of ValleyPlaces.plan_list (found, prompted, carded and pinned as every valley place is); ValleyPlaces calls
## refresh (the day's turn), after (an act was taken) and tick (twice a second). State: WildPlacesStore, the places' own dictionaries
## (shared) and a slot's `used` (what he read, asked and carried). Both events are handed to the Chronicle book (KEPT).

const REL := "surfacing/dark_places.json"
const POI := "dk:"
const STONE := "dk:stone"
const DARK := "dk:dark"
const TEMPLATE := "memory"
const KEPT := &"kept_events"             # meta on the Chronicle: [[event index, mark]], read by ChronicleBook.build_book_data
const GIVE := "word:dark"
const TICKS_PER_YEAR := 518400
const TICKS_PER_DAY := 1440
const OWN_HAND := 1
const WORD := 2
const ROBBED := 3
const LAPSED := 5
const SCAN := 6000                       # the newest events looked through for a cause
const K_PEACE := 5
const K_WAR := 4

var stand: MemoryStand = null
var rows: Array = []                     # the plan's rows of these two
var _bodies: StandIns = null
var _body_key := ""


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return WildPlaces.load_json(REL)


static func words(k: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return doc().get(k, {})


# ------------------------------------------------------------------ where they stand

## What the planner sets down after the valley's natives and before the Chronicle's own sites: neither moves the other.
static func own_places(sid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var pl := words("place")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd own_places:53")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd own_places:54")
	for poi: String in [STONE, DARK]:
		out.append({"id": "wp:%s:%d" % [poi, sid & 0xFFFFFF], "poi": poi, "radius": float((pl["radius"] as Dictionary)[poi.trim_prefix(POI)]),
			"road_m": pl["road_m"], "town_m": pl["town_m"], "apart_m": float(pl["apart_m"])})
	zzt = LoadTrace.zz(zzt, "valley_memory.gd own_places:57")
	return out


## Turns each to its road: `yaw`, and `mid`, the middle of the ground it takes (the row's own point is where one stands).
static func face_roads(places: Array, landscape: Object) -> void:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in places:
		if not String(r["poi"]).begins_with(POI):
			continue
		var at: Vector3 = r["pos"]
		var road: Vector2 = ValleySight.road_for(landscape, at)[0]
		r["yaw"] = atan2(road.x - at.x, road.y - at.z) if road.is_finite() else 0.0
		r["mid"] = at - Vector3(0.0, 0.0, 5.0 if String(r["poi"]) == DARK else 2.1).rotated(Vector3.UP, float(r["yaw"]))


# ------------------------------------------------------------------ what the Chronicle has to tell

## The events a stone could tell or a dark place come of, read from the Chronicle's lines: [{index, kind, year, month, tick, told,
## near, own, realms, r0, r1, town, name, other, n, ...}], oldest first.
static func events(ch: Object, sid: int, seed_v: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var spec := words("events")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:77")
	var home := {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:78")
	var at := {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:79")
	for r: Dictionary in ch.call(&"get_settlements"):
		at[int(r["id"])] = Vector2(float(r.get("x", 0)), float(r.get("z", 0)))
		if int(r["id"]) == sid:
			home = r
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:83")
	var owner := int(home.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:84")
	var hx := Vector2(float(home.get("x", 0)), float(home.get("z", 0)))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:85")
	var reads := {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:86")
	for k: String in spec:
		if k.is_valid_int():
			reads[int(k)] = RegEx.create_from_string(String(spec[k]["read"]))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:89")
	var nr := words("near")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:90")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:91")
	var n := int(ch.call(&"event_count")) if ch.has_method(&"event_count") else 0
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:92")
	for e: Dictionary in ch.call(&"events_since", maxi(0, n - SCAN), 0.0, false):
		var kind := int(e["kind"])
		if not reads.has(kind) or bool(e.get("secret", false)):
			continue
		var raw := RegEx.create_from_string("^[A-Z]{3,}(?: [A-Z]{3,})?\\s{1,}(?=\\S)").sub(ChronicleFormat.tell_twin(String(e.get("text", "")).strip_edges()), "")
		var m: RegExMatch = (reads[kind] as RegEx).search(ChronicleFormat.collapse_spaces(raw))
		if m == null:
			continue
		var tick := int(e["tick"])
		var row := {"index": int(e["index"]), "kind": kind, "tick": tick, "year": int(floorf(float(tick) / TICKS_PER_YEAR)), "told": ChronicleFormat.told(String(e["text"])),
			"season": WildNests.season_of_day(int(float(tick) / TICKS_PER_DAY)), "town": "", "name": "", "other": "", "r0": "", "r1": "", "n": ""}
		for g: String in m.names:
			row[g] = m.get_string(g)
		if String((spec[str(kind)] as Dictionary).get("role", row.get("role", ""))) != String(row.get("role", "")):
			continue
		var realms: Array = []
		for a: Dictionary in e.get("actors", []):
			if _is_realm(int(a["id"])) and not realms.has(int(a["id"])):
				realms.append(int(a["id"]))
		for q: int in e.get("realms", PackedInt64Array()):
			if not realms.has(q):
				realms.append(q)
		row["realms"] = realms
		var where := int(e.get("place", 0))
		if not at.has(where):
			where = int(e.get("home", 0))
		var d := hx.distance_to(at[where]) if at.has(where) else float(nr["half_vox"]) * 2.0
		var by_way := 1.0 / (1.0 + d / float(nr["half_vox"]))
		row["at_home"] = int(e.get("place", 0)) == sid or int(e.get("place", 0)) == int(home.get("province", -1))
		row["own"] = owner != 0 and realms.has(owner)
		row["near"] = float(nr["home"]) if bool(row["at_home"]) else (float(nr["own"]) * (0.5 + 0.5 * by_way) if bool(row["own"]) else float(nr["other"]) * by_way)
		out.append(row)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd events:124")
	return out


static func _is_realm(id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return (id >> 56) == 5


## The event the stone tells: what weighs most, by its kind and how near it came. `but`: the dark place's own, told there already.
static func stone_event(evs: Array, but: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var spec := words("events")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd stone_event:134")
	var scenes: Dictionary = words("stone")["scenes"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd stone_event:135")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd stone_event:136")
	var top := 0.0
	zzt = LoadTrace.zz(zzt, "valley_memory.gd stone_event:137")
	for e: Dictionary in evs:
		var sc := String((spec[str(int(e["kind"]))] as Dictionary).get("scene", ""))
		if sc == "" or int(e["index"]) == but:
			continue
		var w := float((scenes[sc] as Dictionary)["weight"]) * float(e["near"])
		if w > top + 0.0001:
			top = w
			best = e
	zzt = LoadTrace.zz(zzt, "valley_memory.gd stone_event:145")
	return best


## What the dark place comes of now, or {}: the heaviest cause still fresh. `but`: an event whose place has been put right.
static func dark_event(evs: Array, now: int, but := -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var spec := words("events")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd dark_event:151")
	var nr := words("near")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd dark_event:152")
	for loose in 2:                                  # when nothing is fresh, the newest of what there was
		var best := {}
		var top := float(nr["min"]) if loose == 0 else 0.0
		for e: Dictionary in evs:
			var d: Dictionary = (spec[str(int(e["kind"]))] as Dictionary).get("dark", {})
			if d.is_empty() or int(e["index"]) == but:
				continue
			var age := float(now - int(e["tick"])) / TICKS_PER_DAY
			if loose == 0 and (age > float(d["fresh_days"]) or (bool(d.get("needs_war", false)) and peace_after(evs, e) >= 0)):
				continue
			if loose == 1 and String(d["form"]) == "field":
				continue                                 # nobody leaves the dead of an old war lying
			var w := float(d["weight"]) * float(e["near"]) / (1.0 + maxf(age, 0.0) / float(nr["fade_days"]))
			if w > top + 0.0001:
				top = w
				best = e
		if not best.is_empty():
			return best
	zzt = LoadTrace.zz(zzt, "valley_memory.gd dark_event:170")
	return {}


## The tick on which the two hosts of `e` made peace after it, or -1.
static func peace_after(evs: Array, e: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var two: Array = e["realms"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd peace_after:176")
	for q: Dictionary in evs:
		if int(q["kind"]) == K_PEACE and int(q["tick"]) >= int(e["tick"]) and two.size() >= 2 and (q["realms"] as Array).has(two[0]) and (q["realms"] as Array).has(two[1]):
			return int(q["tick"])
	zzt = LoadTrace.zz(zzt, "valley_memory.gd peace_after:179")
	return -1


## A realm's charge and its two colours, as the Codex draws them: {charge, tints: [field, charge]}.
static func arms_of(ch: Object, realm: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r["id"]) != realm:
			continue
		var cul := ""
		if int(r.get("capital", 0)) != 0 and ch.has_method(&"get_site_descriptor"):
			var sd: Variant = ch.call(&"get_site_descriptor", int(r["capital"]))
			if sd is Dictionary and (sd as Dictionary).has("culture"):
				cul = HeraldryGenerator.culture_id_from_index(int((sd as Dictionary)["culture"]))
		var a := HeraldryGenerator.generate_for_faction(r, int(ch.call(&"get_seed")), cul)
		return {"charge": String(a["charge"]), "tints": [HeraldryGenerator.tincture_color(String(a["field_primary"])).to_html(false), HeraldryGenerator.tincture_color(String(a["charge_tincture"])).to_html(false)]}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd arms_of:194")
	return {"charge": "star", "tints": ["6a4a3a", "c8b890"]}


## The event as it is kept with the place: plain text and whole numbers, so that a save holds it and the stone never changes.
static func keep(ch: Object, e: Dictionary, sid: int, seed_v: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd keep:200")
	for k: String in ["index", "kind", "year", "tick", "told", "season", "town", "name", "other", "r0", "r1", "n"]:
		out[k] = e[k]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd keep:202")
	out["told"] = RegEx.create_from_string("\\s*\\((?:pop|strike|after)[^)]*\\)").sub(String(out["told"]), "")      # the clerk's figures are the book's
	zzt = LoadTrace.zz(zzt, "valley_memory.gd keep:203")
	var realms: Array = e["realms"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd keep:204")
	for i in mini(2, realms.size()):
		var a := arms_of(ch, int(realms[i]))
		out["a%d" % i] = String(a["charge"])
		out["t%d" % i] = "%s,%s" % [a["tints"][0], a["tints"][1]]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd keep:208")
	if not out.has("a0"):                            # a fire, a hunger: no realm in it, so the arms are the town's own lord's
		for r: Dictionary in ch.call(&"get_settlements"):
			if int(r["id"]) == sid and int(r.get("owner", 0)) != 0:
				var a := arms_of(ch, int(r["owner"]))
				out["a0"] = String(a["charge"])
				out["t0"] = "%s,%s" % [a["tints"][0], a["tints"][1]]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd keep:214")
	out["pick"] = absi(RealmRng.hash_string("%d:%d:%d" % [seed_v, int(e["index"]), sid & 0xFFFFFF])) & 0x3FFFFFFF
	zzt = LoadTrace.zz(zzt, "valley_memory.gd keep:215")
	return out


static func roman(year: int) -> String:
	var zzt := Time.get_ticks_usec()
	var out := ""
	zzt = LoadTrace.zz(zzt, "valley_memory.gd roman:220")
	var left := year
	zzt = LoadTrace.zz(zzt, "valley_memory.gd roman:221")
	for row: Array in [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while left >= int(row[0]):
			out += String(row[1])
			left -= int(row[0])
	zzt = LoadTrace.zz(zzt, "valley_memory.gd roman:225")
	return out


# ------------------------------------------------------------------ the day's turn

static func pst_of(pl: ValleyPlaces, lv: Node, r: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return pl.store(lv).place(String(r["id"]))


func row_of(poi: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in rows:
		if String(r["poi"]) == poi:
			return r
	zzt = LoadTrace.zz(zzt, "valley_memory.gd row_of:238")
	return {}


static func scene_of(ev: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String((words("events").get(str(int(ev.get("kind", 0))), {}) as Dictionary).get("scene", ""))


static func kind_of(ev: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((words("events").get(str(int(ev.get("kind", 0))), {}) as Dictionary).get("dark", {}) as Dictionary).get("form", ""))


## Reads the day: what each place tells, what has come to an end there, what a slot may do; then the forms and the bodies.
func refresh(lv: Node, pl: ValleyPlaces) -> void:
	var zzt := Time.get_ticks_usec()
	rows = pl.plan_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]).begins_with(POI))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:252")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:253")
	var st := pl.store(lv)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:254")
	if rows.is_empty() or s == null or s.chronicle == null or st == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:256")
	pl.wp.templates[TEMPLATE] = {"states": [], "choices": []}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:257")
	var ch: Object = s.chronicle
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:258")
	var sid := int(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:259")
	var today := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:260")
	var now := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:261")
	var dark := row_of(DARK)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:262")
	var stone := row_of(STONE)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:263")
	var dp: Dictionary = pst_of(pl, lv, dark) if not dark.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:264")
	var evs: Array = []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:265")
	var seed_v := int(s.world_seed)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:266")
	var pw := words("place")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:267")
	if not dark.is_empty():
		var over := int(dp.get("stage", 0)) >= 1 and today - int(dp.get("done", today)) >= int(pw["stay_days"])
		var alone := int(dp.get("stage", 0)) == 0 and today - int(dp.get("since", today)) >= int(pw["alone_days"])
		var ev: Dictionary = dp.get("event", {})
		var war: bool = kind_of(ev) == "field" and int(dp.get("stage", 0)) == 0
		if ev.is_empty() or over or alone or war:
			evs = events(ch, sid, seed_v)
		if ev.is_empty() or over or alone:
			var e := dark_event(evs, now, int(ev.get("index", -1)))
			if not e.is_empty():
				for k: Variant in dp.keys():
					dp.erase(k)
				dp["event"] = keep(ch, e, sid, seed_v)
				dp["stage"] = 0
				dp["since"] = today
			elif alone:
				_put_right(lv, pl, dark, dp, LAPSED)
		elif dp.has("sent") and today > int(dp["sent"]) and int(dp["stage"]) != 1:
			_put_right(lv, pl, dark, dp, WORD)
		elif war:
			for q: Dictionary in evs:
				if int(q["index"]) == int(ev["index"]):
					var p := peace_after(evs, q)
					if p >= 0 and now - p >= int(pw["peace_days"]) * TICKS_PER_DAY and today > int(dp["since"]):
						_put_right(lv, pl, dark, dp, LAPSED)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:292")
	if not stone.is_empty():
		var sp := pst_of(pl, lv, stone)
		if (sp.get("event", {}) as Dictionary).is_empty():
			if evs.is_empty():
				evs = events(ch, sid, seed_v)
			var e := stone_event(evs, int((dp.get("event", {}) as Dictionary).get("index", -1)))
			if not e.is_empty():
				sp["event"] = keep(ch, e, sid, seed_v)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:300")
	var kept: Array = []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:301")
	for r: Dictionary in rows.duplicate():
		var ev: Dictionary = pst_of(pl, lv, r).get("event", {})
		if ev.is_empty():                             # a world with nothing to tell: no place
			pl.plan_list.erase(r)
			rows.erase(r)
			continue
		kept.append([int(ev["index"]), String((words("kept"))[String(r["poi"]).trim_prefix(POI)])])
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:308")
	ch.set_meta(KEPT, kept)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:309")
	_say(lv, pl)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd refresh:310")
	_sig = _state_sig(lv, pl)


var _sig := 0


func _state_sig(lv: Node, pl: ValleyPlaces) -> int:
	var zzt := Time.get_ticks_usec()
	var all: Array = []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _state_sig:318")
	for r: Dictionary in rows:
		var p := pst_of(pl, lv, r)
		all.append(p)
		all.append(_flags(lv, pl, p) if p.has("event") else {})
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _state_sig:322")
	return hash(all)


## A load, another slot's act, an act of his own: what stands there is told anew when what is known of it has changed.
func freshen(lv: Node, pl: ValleyPlaces) -> void:
	var zzt := Time.get_ticks_usec()
	if not rows.is_empty() and _state_sig(lv, pl) != _sig:
		refresh(lv, pl)


## The dark place is put right: by his own hands, by word carried to town, or without him.
func _put_right(lv: Node, pl: ValleyPlaces, r: Dictionary, dp: Dictionary, how: int) -> void:
	var zzt := Time.get_ticks_usec()
	dp["stage"] = 1
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _put_right:334")
	dp["how"] = how
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _put_right:335")
	dp["done"] = ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _put_right:336")
	if how == WORD or how == LAPSED:
		_spread(lv, pl, r, dp, "word" if how == WORD else "lapse")


func _spread(lv: Node, pl: ValleyPlaces, r: Dictionary, p: Dictionary, key: String) -> void:
	var zzt := Time.get_ticks_usec()
	var said: Dictionary = (words("kinds")[kind_of(p["event"])] if String(r["poi"]) == DARK else words("stone")).get("rumour", {})
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _spread:342")
	var line := WildPlaces.cap(WildPlaces.fill(String(said.get(key, "")), vars_of(lv, p["event"])))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _spread:343")
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _spread:345")
	var day := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _spread:346")
	pl.store(lv).add_log(day, key, String(r["id"]), line)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _spread:347")
	pl._rumour(lv, "memory:%s:%s:%d" % [String(r["poi"]), key, day], line)


# ------------------------------------------------------------------ the words

## Everything a text may name of an event.
static func vars_of(lv: Node, ev: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:355")
	for k: String in ["town", "other", "r0", "r1", "n", "year", "told", "name"]:
		out[k] = str(ev.get(k, ""))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:357")
	var s := lv.get(&"session") as ValleySession if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:358")
	out["home"] = String(s.settlement_name(int(s.active_settlement_id))) if s != null else ""
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:359")
	var arms: Dictionary = words("stone")["arms"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:360")
	out["a0"] = String(arms.get(String(ev.get("a0", "")), "a star"))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:361")
	out["a1"] = String(arms.get(String(ev.get("a1", "")), "a bare shield")) if String(ev.get("a1", "")) != String(ev.get("a0", "-")) else String(words("stone")["same_arms"])
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:362")
	var st: Dictionary = words("stone")["strokes"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:363")
	out["roman"] = roman(int(ev.get("year", 0)))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:364")
	out["strokes"] = WildPlaces.fill(String(st["0"] if int(ev.get("year", 0)) <= 0 else st["n"]), out)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:365")
	out["look"] = WildPlaces.fill(String((words("stone")["scenes"].get(scene_of(ev), {}) as Dictionary).get("look", "")), out)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:366")
	var kind: Dictionary = words("kinds").get(kind_of(ev), {})
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:367")
	if not kind.is_empty():
		var pick := int(ev.get("pick", 0))
		var names: Dictionary = kind["names"]
		out["kin"] = String((names["kin"] as Array)[posmod(pick, (names["kin"] as Array).size())])
		out["who"] = out["name"] if String(out["name"]) != "" else (String((names["who"] as Array)[posmod(pick >> 6, (names["who"] as Array).size())]) if names.has("who") else "")
		out["person"] = String((kind["person"] as Array)[1])
		var own_deed := String((words("events")[str(int(ev["kind"]))] as Dictionary).get("deed", ""))
		out["deed"] = WildPlaces.fill(own_deed, out) if own_deed != "" else (String((kind["deeds"] as Array)[posmod(pick >> 12, (kind["deeds"] as Array).size())]) if kind.has("deeds") else "")
		out["cause"] = WildPlaces.cap(WildPlaces.fill(String((kind["cause"] as Dictionary).get(str(int(ev["kind"])), "")), out))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd vars_of:376")
	return out


static func _flags(lv: Node, pl: ValleyPlaces, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var used: Dictionary = pl.store(lv).slot(ValleyPlaces._slot(lv))["used"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _flags:381")
	var ix := int((p["event"] as Dictionary)["index"])
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _flags:382")
	return {"read": used.has("dk:read|%d" % ix), "asked": used.has("dk:word|%d" % ix), "clean": p.has("clean"), "struck": p.has("struck")}


## The acts open to this slot at a place now, as the data has them.
static func acts_of(lv: Node, pl: ValleyPlaces, poi: String, p: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var all: Array = words("stone")["acts"] if poi == STONE else (words("kinds")[kind_of(p["event"])]["acts"] as Dictionary)[str(int(p.get("stage", 0)))]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd acts_of:388")
	var f := _flags(lv, pl, p)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd acts_of:389")
	var hub := _home_town(lv)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd acts_of:390")
	return all.filter(func(a: Dictionary) -> bool:
		if a.has("needs") and not bool(f[a["needs"]]):
			return false
		if bool(a.get("token", false)) and not hub:           # the people a word is carried to live in the home town
			return false
		for u: String in a.get("unless", []):
			if bool(f[u]):
				return false
		return true)


static func _home_town(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _home_town:403")
	return s != null and s.valley_map != null and int(s.valley_map.hub_settlement_id()) == int(s.active_settlement_id)


## Writes both places' entries for the card, the prompt, the journal and the map, as things stand now.
func _say(lv: Node, pl: ValleyPlaces) -> void:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in rows:
		var poi := String(r["poi"])
		var p := pst_of(pl, lv, r)
		var v := vars_of(lv, p["event"])
		var w: Dictionary = words("stone") if poi == STONE else words("kinds")[kind_of(p["event"])]
		var stage := str(int(p.get("stage", 0)))
		var line := ""
		var who := {}
		if poi == STONE:
			line = String((w["line"] as Dictionary)["struck" if p.has("struck") else ("clean" if p.has("clean") else "grown")])
			who = {"default": String((w["who"] as Dictionary)["kept" if tended(p, ValleyPlaces.today(lv)) else "none"])}
		else:
			line = String((w["line"] as Dictionary)[stage])
			for k: String in (w["who"] as Dictionary)[stage]:
				who[k] = WildPlaces.fill(String((w["who"] as Dictionary)[stage][k]), v)
		var more: Array = []
		for a: Dictionary in acts_of(lv, pl, poi, p):
			var eff := {} if bool(a.get("leave", false)) else {"act": 1}
			for k: String in ["heal", "hurt", "reveal", "item"]:
				if a.has(k):
					eff[k] = a[k]
			if a.has("cost"):
				eff["cost_cp"] = int(a["cost"])
			if a.has("boon"):
				eff["boon"] = String(a["boon"][0])
				eff["boon_days"] = int(a["boon"][1])
			if bool(a.get("daily", false)):
				eff["once_per_day"] = true
			more.append({"id": String(a["id"]), "text": WildPlaces.fill(String(a["text"]), v), "hint": WildPlaces.cap(WildPlaces.fill(String(a["hint"]), v)),
				"effect": eff, "result": WildPlaces.fill(String(a["result"]), v) + (" {boon_note}" if a.has("boon") else "")})
		(pl.wp.places as Dictionary)[poi] = {"template": TEMPLATE, "title": String(w["title"]), "prompt": String(w["prompt"]), "line": WildPlaces.fill(line, v), "occupants": who, "more": more}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _say:439")
	_set_stand(lv, pl)


## Does somebody keep the stone (from the day after the moss came off)?
static func tended(p: Dictionary, today: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return p.has("clean") and not p.has("struck") and today > int(p["clean"])


# ------------------------------------------------------------------ what he does there

## ValleyPlaces._place_choice, after the act's own part (purse, body, pack, boon, reveal) is done.
func after(lv: Node, pl: ValleyPlaces, id: String, choice_id: String, r: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var row := pl.plan_row(id)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:452")
	var poi := String(row.get("poi", ""))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:453")
	var p := pst_of(pl, lv, row)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:454")
	var act := {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:455")
	for a: Dictionary in acts_of(lv, pl, poi, p):
		if String(a["id"]) == choice_id:
			act = a
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:458")
	if act.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:460")
	var day := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:461")
	var ev: Dictionary = p["event"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:462")
	var used: Dictionary = pl.store(lv).slot(ValleyPlaces._slot(lv))["used"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:463")
	if String(act.get("note", "")) == "read":
		used["dk:read|%d" % int(ev["index"])] = day
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:465")
	if bool(act.get("token", false)):
		used["dk:word|%d" % int(ev["index"])] = day
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:467")
	for k: String in act.get("sets", {}):
		p[k] = day
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:469")
	if act.has("stage"):
		p["stage"] = int(act["stage"])
		p["how"] = int(act["how"])
		p["done"] = day
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:473")
	if act.has("rumour"):
		_spread(lv, pl, row, p, String(act["rumour"]))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:475")
	var eff := {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:476")
	for k: String in ["money", "minutes", "standing"]:
		if act.has(k):
			eff[k] = act[k]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:479")
	if act.has("law_by_day") and pl.wp.in_hours("day", ValleyPlaces.hour(lv)):      # by day somebody sees, and the captain hears of it
		eff["law"] = String(act["law_by_day"])
		eff["law_report"] = "torwald_reed"
		eff["law_mag"] = 0.6
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:483")
	_apply(lv, poi, eff, row["pos"])
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:484")
	if String(act.get("opens", "")) == "annals":
		r["close"] = true
		open_book.call_deferred(lv, int(ev["index"]))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd after:487")
	refresh(lv, pl)


static func _apply(lv: Node, tag: String, eff: Dictionary, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var wild := ValleyLife.of(lv).provider("wild") as WildEncounters
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _apply:492")
	if wild != null and not eff.is_empty():
		wild.apply_effects(lv, ValleyPlaces._slot(lv), {"kind": tag.replace(":", "_"), "vars": {}, "pos": at}, "", eff)


## Opens the Chronicle book at the leaf where the event stands.
static func open_book(lv: Node, index: int) -> void:
	var zzt := Time.get_ticks_usec()
	if lv == null or not is_instance_valid(lv) or not lv.has_method(&"action_toggle_book"):    # theme-lint: ok (a method or field name of the host)
		return
	zzt = LoadTrace.zz(zzt, "valley_memory.gd open_book:500")
	lv.call(&"action_toggle_book")    # theme-lint: ok (a method or field name of the host)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd open_book:501")
	var hud: Object = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd open_book:502")
	var book: Variant = hud.get(&"_book_ctrl") if hud != null else null    # theme-lint: ok (a method or field name of the host)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd open_book:503")
	if book is Object and is_instance_valid(book) and (book as Object).has_method(&"show_event"):
		(book as Object).call(&"show_event", index)


# ------------------------------------------------------------------ in town

static func _self(lv: Node) -> ValleyMemory:
	var zzt := Time.get_ticks_usec()
	var pl := ValleyLife.of(lv).provider("places") as ValleyPlaces if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _self:511")
	return pl.memory if pl != null else null


## May this slot give the word he carries to the Person `npc`? {} or {row, p, kind}.
static func word_for(lv: Node, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var me := _self(lv)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd word_for:517")
	if me == null or npc == 0 or not _home_town(lv):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd word_for:519")
	var r := me.row_of(DARK)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd word_for:520")
	var pl := ValleyLife.of(lv).provider("places") as ValleyPlaces
	zzt = LoadTrace.zz(zzt, "valley_memory.gd word_for:521")
	if r.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd word_for:523")
	var p := pst_of(pl, lv, r)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd word_for:524")
	var kind: Dictionary = words("kinds")[kind_of(p["event"])]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd word_for:525")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_memory.gd word_for:526")
	if int(p.get("stage", 0)) != 0 or p.has("sent") or not bool(_flags(lv, pl, p)["asked"]) or int(s.deeds.person_by_key(String((kind["person"] as Array)[0]))) != npc:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd word_for:528")
	return {"row": r, "p": p, "kind": kind}


## ValleyTalk._decorate hook: the person the word is for is offered it; anybody, once a day, may speak of what came of a place.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lv: Node = talk.get(&"host") as Node if talk != null else null
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_decorate:534")
	if lv == null or bool(out.get("closed", false)) or _self(lv) == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_decorate:536")
	var w := word_for(lv, npc)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_decorate:537")
	if not w.is_empty():
		var menu: Array = (out.get("menu", []) as Array).duplicate()
		if not menu.any(func(m: Dictionary) -> bool: return String(m.get("id", "")) == GIVE):
			menu.insert(0, {"id": GIVE, "label": String((w["kind"]["give"] as Dictionary)["label"])})
			out["menu"] = menu
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_decorate:542")
	if opening:
		var t := _self(lv).town_line(lv)
		if t != "":
			var lines: Array = (out.get("lines", []) as Array).duplicate()
			lines.append({"who": npc, "text": t, "kind": "memory"})
			out["lines"] = lines
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_decorate:548")
	return out


## What a townsman says of it: from the day after, for a few days, one line a day.
func town_line(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var pl := ValleyLife.of(lv).provider("places") as ValleyPlaces
	zzt = LoadTrace.zz(zzt, "valley_memory.gd town_line:554")
	var day := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd town_line:555")
	var used: Dictionary = pl.store(lv).slot(ValleyPlaces._slot(lv))["used"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd town_line:556")
	if int(used.get("dk:talk", -1)) == day or not _home_town(lv):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_memory.gd town_line:558")
	var best := ""
	zzt = LoadTrace.zz(zzt, "valley_memory.gd town_line:559")
	var newest := -1
	zzt = LoadTrace.zz(zzt, "valley_memory.gd town_line:560")
	for r: Dictionary in rows:
		var p := pst_of(pl, lv, r)
		var v := vars_of(lv, p["event"])
		var said: Array = []
		var on := -1
		if String(r["poi"]) == STONE:
			on = maxi(int(p.get("clean", -1)), int(p.get("struck", -1)))
			said = (words("stone")["talk"] as Dictionary)["struck" if p.has("struck") else "clean"]
		elif int(p.get("stage", 0)) > 0:
			on = int(p.get("done", -1))
			said = (words("kinds")[kind_of(p["event"])]["talk"] as Dictionary).get(str(int(p.get("how", 0))), [])
		if on >= 0 and day > on and day - on <= int(words("place")["talk_days"]) and on > newest and not said.is_empty():
			newest = on
			best = WildPlaces.cap(WildPlaces.fill(String(said[posmod(day - on - 1, said.size())]), v))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd town_line:574")
	if best != "":
		used["dk:talk"] = day
	zzt = LoadTrace.zz(zzt, "valley_memory.gd town_line:576")
	return best


## ValleyTalk._scene_choice hook: the word is given; they go out that night.
static func talk_choice(talk: Object, _choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lv: Node = talk.get(&"host") as Node
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_choice:582")
	var npc := int(talk.get(&"talking"))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_choice:583")
	var w := word_for(lv, npc)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_choice:584")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_choice:585")
	if not w.is_empty():
		var g: Dictionary = w["kind"]["give"]
		(w["p"] as Dictionary)["sent"] = ValleyPlaces.today(lv)
		lines.append({"who": npc, "text": String(g["says"]), "kind": "memory"})
		_apply(lv, DARK, {"standing": String(g["standing"])}, (w["row"] as Dictionary)["pos"])
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_choice:590")
	var svc: Object = talk.call(&"_service")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_choice:591")
	var pid := int(talk.call(&"_player_person"))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_choice:592")
	var menu: Array = []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_choice:593")
	if svc != null:
		var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		menu = svc.call(&"_menu", pid, npc, c, (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {}))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd talk_choice:596")
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": lines, "menu": menu, "closed": false, "outcome": "word_given" if not w.is_empty() else ""}


# ------------------------------------------------------------------ on the roads

## A field nobody has cleared draws looters to the road beside it (ValleyPlaces.encounter_hooks); beaten there, they stay away.
func hooks(lv: Node, pl: ValleyPlaces, pos: Vector3, radius: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var r := row_of(DARK)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd hooks:604")
	if r.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd hooks:606")
	var p := pst_of(pl, lv, r)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd hooks:607")
	var at: Vector3 = r["pos"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd hooks:608")
	if kind_of(p["event"]) != "field" or int(p.get("stage", 0)) != 0 or int(p.get("cleared_until", -1)) > ValleyPlaces.today(lv) or Vector2(at.x - pos.x, at.z - pos.z).length() > radius:
		return []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd hooks:610")
	return [{"kind": "looters", "weight": 1.2, "source": ValleyPlaces.PROVIDER, "ref": String(r["id"]), "facts": {"place": String(words("kinds")["field"]["title"])}}]


# ------------------------------------------------------------------ the forms and the bodies

static func seen_m(r: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	return float((MemoryStand.Dark.DARK[String(r["form"])] as Dictionary)["seen"]) if r.has("form") else 0.0


static func tall_m(r: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	return float((MemoryStand.Dark.DARK[String(r["form"])] as Dictionary)["tall"]) if r.has("form") else 0.0


## What the forms are shaped from, now.
static func spec_of(poi: String, p: Dictionary, today: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ev: Dictionary = p["event"]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd spec_of:626")
	var tints: Array = []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd spec_of:627")
	for k: String in ["t0", "t1"]:
		tints.append_array(String(ev.get(k, "")).split(",", false))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd spec_of:629")
	var out := {"stage": int(p.get("stage", 0)), "tints": tints}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd spec_of:630")
	if poi == STONE:
		var n := int(String(ev.get("n", "0"))) if String(ev.get("n", "")).is_valid_int() else 0
		var arms: Array = []
		for k: String in ["a0", "a1"]:
			if String(ev.get(k, "")) != "":
				arms.append(String(ev[k]))
		out.merge({"scene": scene_of(ev), "arms": arms, "season": String(ev.get("season", "summer")), "many": 2 if n >= 36 else (1 if n >= 25 else 0),
			"year": int(ev["year"]), "clean": p.has("clean") or p.has("struck"), "struck": p.has("struck"), "posy": tended(p, today)})
		out["relief"] = MemoryStand.Dark.marks_of(doc()["relief"], out)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd spec_of:639")
	return out


func _set_stand(lv: Node, pl: ValleyPlaces) -> void:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _set_stand:644")
	if w == null or not lv.is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _set_stand:646")
	var today := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _set_stand:647")
	if not is_instance_valid(stand):
		stand = MemoryStand.new()
		stand.name = "MemoryPlaces"
		lv.add_child(stand)
		stand.setup(w, [], 0, bool(w.build_visuals_enabled) and StandIns.shown())
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _set_stand:652")
	for r: Dictionary in rows:
		var p := pst_of(pl, lv, r)
		r["form"] = "told_stone" if String(r["poi"]) == STONE else String(words("kinds")[kind_of(p["event"])]["form"])
		stand.show_as(r, spec_of(String(r["poi"]), p, today), int((lv.get(&"session") as ValleySession).world_seed))
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _set_stand:656")
	stand.keep_only(rows.map(func(r: Dictionary) -> String: return String(r["id"])))


func tick(lv: Node, pl: ValleyPlaces, night: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_instance_valid(stand):
		return
	zzt = LoadTrace.zz(zzt, "valley_memory.gd tick:662")
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_memory.gd tick:663")
	var eyes: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "valley_memory.gd tick:664")
	if a != null and is_instance_valid(a):
		eyes.append(a.global_position)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd tick:666")
	stand.tend(eyes, night)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd tick:667")
	freshen(lv, pl)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd tick:668")
	_sync_bodies(lv, pl)


## Who is there in the flesh: by day at the field, the pit and the farm, at the edges of the day under the gibbet.
func _sync_bodies(lv: Node, pl: ValleyPlaces) -> void:
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:675")
	var r := row_of(DARK)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:676")
	var b := {}
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:677")
	var key := ""
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:678")
	if not r.is_empty():
		var p := pst_of(pl, lv, r)
		var h := ValleyPlaces.hour(lv)
		b = (words("kinds")[kind_of(p["event"])]["stand"] as Dictionary).get(str(int(p.get("stage", 0))), {})
		var there := (h >= 5.0 and h < 8.0) or (h >= 17.0 and h < 21.0) if String(b.get("hours", "")) == "dusk" else (h >= 7.0 and h < 20.0)
		if b.is_empty() or not there or not stand.is_up(String(r["id"])):
			b = {}
		else:
			key = "%d:%d" % [int((p["event"] as Dictionary)["index"]), int(p["stage"])]
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:687")
	if key == _body_key and (key == "" or is_instance_valid(_bodies)):
		return
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:689")
	_body_key = key
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:690")
	if is_instance_valid(_bodies):
		_bodies.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:692")
	_bodies = null
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:693")
	if key == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:695")
	_bodies = StandIns.make(lv, "MemoryPeople")
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:696")
	var yaw := float(r["yaw"])
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:697")
	var at := (r["pos"] as Vector3) + Vector3(float(b["at"][0]), 0.0, float(b["at"][1]) - 1.0).rotated(Vector3.UP, yaw)
	zzt = LoadTrace.zz(zzt, "valley_memory.gd _sync_bodies:698")
	_bodies.person("kin_" + key, b["look"], StandIns.low_ground(lv.get(&"world"), at), yaw + 2.6, &"idle_look", StringName(String(b.get("holds", ""))))
