class_name PlaceAskers
extends RefCounted
## Cloud MQ (docs/cloud/mq/LEDGER_ERRANDS.md): who wants a dungeon place ended, and the word between him and the player. Every reason a place
## has (dungeons/site_text.json `reasons`) is asked by one person who lives in the town or the village near it, chosen once and kept: they say
## it in talk, or a notice signed with their name sends him to them; he goes back to them when it is over.
##
##   tend(slot)            once in a while: the ends and the deaths since the last look, and at most one new asker a day
##   opens / rows / answer what a person says of himself, what he can say to them, what they answer (PlaceAskerTalk puts it into the talk)
##   board_rows / accept   the notices (ValleyQuestBoard)
##   ended(session, site)  how a place has ended: the one reader of it
##
## A matter: {site, reason, kind, key, pid, name, first, home, hours, sid, town, place, lost, times, door, day, told, tick, due, state, how, late, again}.
##   state  wants (will say so in talk), posted (a notice), sent (he has read it), refused, lapsed, taken, ended (by him: to be told),
##          before (he ended it unasked), others (somebody else did), paid, closed
## Words and numbers: data/quests/place_askers.json, with a theme's own over it (themes/<theme>/quests/place_askers.json).
##
## No node, no clock, no draw but RealmRng. A GameSession subsystem ("place_askers", PLYR, per slot). MULTIPLAYER_READY by slot.

const SUB_NAME := "place_askers"
const SCHEMA_VERSION := 1
const REL := "quests/place_askers.json"
const QUEST := "place_ask:"
const DAY := 1440
const HOW_ENDED := "res://world/dungeons/db/db_boss_end.gd"
const OPEN: Array[String] = ["wants", "posted", "sent", "taken", "ended"]
const KEYS: Array[String] = ["site", "reason", "kind", "key", "pid", "name", "first", "home", "hours", "sid", "town", "place", "lost", "times", "door", "day", "told", "tick", "due", "state", "how", "late", "again"]

## Who pays. True: the asker, in the town, and nothing is credited below (ValleyCausalRipples 3B asks this). False, as until 1 January 2027: the
## coin is credited as the place ends, and the asker has words alone. The one switch for both, so that nobody is paid twice or not at all.
static var pays_in_town := true

## Tests only, the planted faults.
static var planted_all_at_once := false      # no day between two askers, and no most
static var planted_nobody := false           # a matter without anybody who has it
static var planted_undying := false          # nobody notices that the asker is dead
static var planted_forgets := false          # the save does not say that it is paid
static var planted_no_hold := false          # the first evening keeps nobody back

static var _data: Dictionary = {}
static var _data_theme := ""

var villages := Callable()                   # (settlement id) -> {rec, cast} of a village that is laid out, {} for none (PlaceAskerTalk)
var way := Callable()                        # (site id) -> the way there from home in a word, "" when nobody knows
var _slots: Dictionary = {}                  # slot -> {day (of the last new asker), mouth (the day somebody last told him of a new one themselves), n (how many), begun, matters: {site id -> matter}}
var _session_ref: WeakRef = null

var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null


# ------------------------------------------------------------------ the data

static func data() -> Dictionary:
	if _data.is_empty() or _data_theme != ThemeData.active_id():
		_data_theme = ThemeData.active_id()
		var base: Variant = DataRoot.load_json(REL)
		var own_rel := ThemeData.rel(REL)
		var own: Variant = DataRoot.load_json(own_rel) if FileAccess.file_exists(DataRoot.path(own_rel)) else {}
		_data = ThemeData.merge_over(base if base is Dictionary else {}, own if own is Dictionary else {})
	return _data


static func rule(key: String) -> int:
	return int((data().get("rules", {}) as Dictionary).get(key, 0))


static func reason_def(id: String) -> Dictionary:
	return (data().get("reasons", {}) as Dictionary).get(id, {})


static func word(key: String, args: Dictionary = {}) -> String:
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


## What an asker of `kind` says for `key`; a kind without words of its own speaks as its `as` does.
static func kind_word(kind: String, key: String, args: Dictionary = {}) -> String:
	var k: Dictionary = (data().get("kinds", {}) as Dictionary).get(kind, {})
	if not k.has(key) and k.has("as"):
		k = (data()["kinds"] as Dictionary).get(String(k["as"]), {})
	return String(k.get(key, "")).format(args)


# ------------------------------------------------------------------ the subsystem

static func register(p_session: Object) -> PlaceAskers:
	var gs: Object = p_session.get(&"game_session") as Object if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	if cur is PlaceAskers:
		(cur as PlaceAskers).session = p_session
		return cur as PlaceAskers
	var b := PlaceAskers.new()
	b.session = p_session
	gs.call(&"register_subsystem", SUB_NAME, b)
	return b


static func of(p_session: Object) -> PlaceAskers:
	return register(p_session)


func state(slot: int) -> Dictionary:
	return _slots.get_or_add(slot, {"day": -1, "mouth": -1, "n": 0, "begun": 0, "matters": {}})


func matters(slot: int) -> Dictionary:
	return state(slot)["matters"]


func matter(slot: int, site_id: String) -> Dictionary:
	return (((_slots.get(slot, {}) as Dictionary).get("matters", {})) as Dictionary).get(site_id, {})


static func quest_id(m: Dictionary) -> String:
	return QUEST + String(m["site"]) + ("" if int(m["times"]) == 0 else "#%d" % int(m["times"]))


func by_quest(slot: int, qid: String) -> Dictionary:
	return matter(slot, qid.trim_prefix(QUEST).get_slice("#", 0)) if qid.begins_with(QUEST) else {}


func open_count(slot: int) -> int:
	return matters(slot).values().filter(func(m: Dictionary) -> bool: return String(m["state"]) in OPEN).size()


func _tick() -> int:
	return int(session.chronicle.call(&"get_tick"))


func today() -> int:
	return _tick() / DAY


func _roster() -> Dictionary:
	var r: Variant = session.get(&"site_dungeon_roster") if session != null else null      # (never built from here: the country's own plan has to be there first)
	return r if r is Dictionary else {}


func _plan(site_id: String) -> Dictionary:
	return (_roster().get("plans_by_site_id", {}) as Dictionary).get(site_id, {})


func _near(site_id: String) -> Dictionary:
	return (_roster().get("near_by_site_id", {}) as Dictionary).get(site_id, {})


# ------------------------------------------------------------------ how a place has ended

## {site_id, lord: whether it has one, how: "" (he is up) | "slain" | "gone" | "sealed" (shut in: no end yet), tag, by: [slots], cleared, took_cp: what
## he was given to let the lord go}. DB's own reader (DbBossEnd.ended) where there is one; until then what the save says today, in the same form.
static func ended(p_session: Object, site_id: String) -> Dictionary:
	var lords := _lord_packs(p_session, site_id)
	var out := {"site_id": site_id, "lord": not lords.is_empty(), "how": "", "tag": "", "by": [], "cleared": false, "took_cp": 0}
	var save := SiteDungeonSave.of(p_session)
	if save == null or SiteAfter.is_hostile(String(SiteAfterLive.row(p_session, site_id).get("state", ""))):
		return out                                     # (taken again since: the old end is no end of this one)
	var theirs: Variant = load(HOW_ENDED) if ResourceLoader.exists(HOW_ENDED) else null
	var got: Variant = (theirs as Script).call(&"ended", p_session, site_id) if theirs is Script and (theirs as Script).has_method(&"ended") else null
	out.merge(got if got is Dictionary else _as_saved(save, site_id, _plan_in(p_session, site_id), lords), true)
	if not bool(out["lord"]) and bool(out["cleared"]) and String(out["how"]) == "":      # a place without a lord, and nothing left in it
		out["how"] = "slain"
		out["by"] = save.slots.keys().filter(func(slot: int) -> bool: return not (save.slot_state(slot, site_id)["packs_slain"] as Array).is_empty())
	return out


static func _as_saved(save: SiteDungeonSave, site_id: String, plan: Dictionary, lords: Array) -> Dictionary:
	var st := save.site_state(site_id)
	var tags := save.boss_end_tags(site_id)
	var out := {"how": "", "tag": "", "cleared": int(st["cleared"]) != 0, "took_cp": 0}
	for t: String in tags:
		if not t.begins_with("sealed@"):
			out["tag"] = t
	if int(st["boss_slain"]) != 0:
		out["how"] = "slain"
	elif String(out["tag"]) != "":
		out["how"] = "gone"
		for e: Dictionary in DbBossBook.pick(plan).get("endings", []):
			if String(e.get("id", "")) == String(out["tag"]):
				out["took_cp"] = maxi(0, -int(e.get("cost_cp", 0)))
	elif not tags.is_empty():
		out["how"] = "sealed"
	out["by"] = save.slots.keys().filter(func(slot: int) -> bool: return String(out["how"]) in ["slain", "gone"] and (save.slot_state(slot, site_id)["packs_slain"] as Array).any(func(k: String) -> bool: return k in lords))
	return out


static func _plan_in(p_session: Object, site_id: String) -> Dictionary:
	var r: Variant = p_session.get(&"site_dungeon_roster")
	return ((r as Dictionary).get("plans_by_site_id", {}) as Dictionary).get(site_id, {}) if r is Dictionary else {}


static func _lord_packs(p_session: Object, site_id: String) -> Array:
	return ((_plan_in(p_session, site_id).get("occupants", {}) as Dictionary).get("packs", []) as Array).filter(func(p: Dictionary) -> bool: return String(p.get("role", "")) == "boss").map(SiteDungeonSave.pack_key)


static func _over(e: Dictionary) -> bool:
	return String(e["how"]) in ["slain", "gone"]


## The end as the asker sees it: "slain", "gone", or "bought" where he was given money to let the lord go.
static func _how(e: Dictionary) -> String:
	return "bought" if int(e["took_cp"]) > 0 else String(e["how"])


# ------------------------------------------------------------------ who lives there

func home_sid() -> int:
	return AwayTown.home_of(session)


## The living of settlement `sid`: [{key, pid, name, first, band, job, office, home, hours}]. [] where nobody is known: the village is not laid out.
func folk(sid: int) -> Array:
	if sid == home_sid():
		return _townsfolk()
	var v: Dictionary = villages.call(sid) if villages.is_valid() else {}
	if v.is_empty():
		return []
	var rec: Dictionary = v["rec"]
	var types := {}
	for b: Dictionary in rec["buildings"]:
		types[String(b["id"])] = String(b["type"])
	return ((v["cast"] as Dictionary)["residents"] as Array).filter(func(r: Dictionary) -> bool: return not r.has("visitor") and not r.has("watch")).map(func(r: Dictionary) -> Dictionary:
		return {"key": String(r["id"]), "pid": str(int(r.get("person", 0))), "name": String(r["name"]), "first": String(r["name"]).get_slice(" ", 0), "band": String(r["age_band"]),
			"job": String(types.get(String(r["work"]), r["role"])) if String(types.get(String(r["work"]), "")) in rule_list("shrines") else String(r["role"]),
			"office": r.has("office"), "home": String(r["home"]), "hours": HamletBook.hours_of(r, rec)})


static func rule_list(key: String) -> Array:
	return (data().get("rules", {}) as Dictionary).get(key, [])


func _townsfolk() -> Array:
	var d: ValleyDeeds = session.deeds
	var st: Object = d.ensure()
	var out: Array = []
	var ids: Array = st.persons.keys()
	ids.sort()
	for id: int in ids:
		var x: Dictionary = st.extra.get(id, {})
		var key := String(x.get("key", ""))
		if key == "" or String(x.get("job", "")) == "" or key.begins_with(TownLives.LATE) or not TownLives._townsman(st, id) or d.person_by_key(key) != id:
			continue
		out.append({"key": key, "pid": str(id), "name": String(st.display_name(id)), "first": String(st.first_name(id)), "band": String(x.get("age_band", "adult")),
			"job": String(x["job"]), "office": false, "home": str(int(x.get("home", 0))), "hours": []})
	return out


## Whoever of `people` has a matter of this kind: the first row of the table `picks` from `kind` on that anybody fits who is not of `busy`
## (no one has two matters while another is left). {person, kind}, {} when there is nobody grown.
func choose(people: Array, kind: String, jobs: Array, busy: Array, key: int) -> Dictionary:
	var grown: Array = people.filter(func(p: Dictionary) -> bool: return String(p["band"]) in ["adult", "elder"])
	var order: Array = data()["order"]
	for of_these: Array in [grown.filter(func(p: Dictionary) -> bool: return not (String(p["key"]) in busy)), grown]:
		for k: String in order.slice(maxi(0, order.find(kind))):
			for want: Dictionary in (data()["picks"] as Dictionary)[k]:
				var some: Array = of_these.filter(func(p: Dictionary) -> bool: return _fits(p, want, jobs))
				if not some.is_empty():
					return {"person": some[RealmRng.draw_int_range(int(session.world_seed), key, RealmRng.STREAM_QST_TWIST, 80, 0, 0, some.size() - 1)], "kind": k}
	return {}


static func _fits(p: Dictionary, want: Dictionary, jobs: Array) -> bool:
	if want.has("office") and not bool(p["office"]):
		return false
	if want.has("band") and String(p["band"]) != String(want["band"]):
		return false
	if want.has("trade") and not (String(p["job"]) in jobs):
		return false
	if want.has("not") and (bool(p["office"]) or String(p["job"]) in want["not"]):
		return false
	return not want.has("jobs") or String(p["job"]) in want["jobs"]


func _seat(m: Dictionary, p: Dictionary) -> void:
	for k: String in ["key", "pid", "name", "first", "home", "hours"]:
		m[k] = p[k]


## Is the one who asked alive? Whoever has their post now is somebody else.
func _lives(m: Dictionary, people: Array) -> bool:
	return people.any(func(p: Dictionary) -> bool: return String(p["key"]) == String(m["key"]) and String(p["name"]) == String(m["name"]) and (String(p["pid"]) == String(m["pid"]) or String(m["pid"]) == "0"))


## The asker is dead: an heir of the house, somebody near to them, whoever governs. False when nobody is left to ask.
func _pass_on(m: Dictionary, people: Array) -> bool:
	var next: Dictionary = {}
	for p: Dictionary in people:
		if next.is_empty() and String(p["band"]) in ["adult", "elder"] and (String(p["key"]) == String(m["key"]) or (String(m["sid"]).to_int() != home_sid() and String(p["home"]) == String(m["home"]))):
			next = p
	if next.is_empty() and String(m["sid"]).to_int() == home_sid():
		for k: String in TownLives._close_to(session.deeds.store, String(m["pid"]).to_int())[0]:
			for p: Dictionary in people:
				if next.is_empty() and String(p["key"]) == k and String(p["band"]) != "child":
					next = p
	if next.is_empty():
		for want: Dictionary in (data()["picks"] as Dictionary)["govern"]:
			for p: Dictionary in people:
				if next.is_empty() and String(p["band"]) in ["adult", "elder"] and _fits(p, want, []):
					next = p
	if next.is_empty():
		return false
	m["late"] = m["name"]
	_seat(m, next)
	return true


# ------------------------------------------------------------------ the days

## Nobody has a new matter for him yet: the first evening, or the first minutes of a journey.
func held(slot: int) -> bool:
	if planted_no_hold:
		return false
	return OrientationLine.holds(session, slot) or (session.get(&"quest_board") != null and session.quest_board.errand_book().too_early(slot))


func tend(slot: int) -> void:
	if session == null or session.get(&"chronicle") == null or session.get(&"quest_log") == null or session.get(&"deeds") == null or _roster().is_empty() or AwayTown.is_away(session):
		return
	var st := state(slot)
	if int(st["begun"]) == 0:
		_begin(slot, st)
	var who := {}                                      # settlement id -> its people, read once
	for site: String in matters(slot).keys():
		_look(slot, matters(slot)[site], who)
	_unasked(slot, who)
	_from_the_page(slot, who)
	if int(st["day"]) < today() or planted_all_at_once:
		_new(slot, st, who)


## The first look of a journey, also of an old save: what has ended by now was paid for below and is nobody's any more.
func _begin(slot: int, st: Dictionary) -> void:
	st["begun"] = 1
	for site: String in _been(slot):
		if _over(ended(session, site)) and paid_below(slot, site, -1):
			st.get_or_add("old", []).append(site)


func _people(who: Dictionary, sid: int) -> Array:
	if not who.has(sid):
		who[sid] = folk(sid)
	return who[sid]


func _look(slot: int, m: Dictionary, who: Dictionary) -> void:
	var s := String(m["state"])
	if s in ["paid", "closed"]:
		return
	var people := _people(who, String(m["sid"]).to_int())
	var was_written := not _entry(slot, m).is_empty()
	if not planted_undying and not people.is_empty() and not _lives(m, people):
		if not _pass_on(m, people):
			m["state"] = "closed"
			session.quest_log.mark_moot(slot, quest_id(m), _tick(), "dead", word("nobody_left", _args(m)))
			return
		if was_written:
			session.quest_log.add_paragraph(slot, quest_id(m), word("heir_note", _args(m)), word("aim_tell", _args(m)) if s == "ended" else (word("aim_see", _args(m)) if s == "sent" else ""))
			_task(slot, m)
	var e := ended(session, String(m["site"]))
	if s in ["ended", "before", "others"]:
		return
	if _over(e):
		m["how"] = _how(e)
		if slot in (e["by"] as Array):
			m["state"] = "ended" if s == "taken" else "before"
			if was_written:
				session.quest_log.add_paragraph(slot, quest_id(m), word("ended_note", _args(m)), word("aim_tell", _args(m)))
				_task(slot, m)
		else:
			m["state"] = "others" if s in ["taken", "sent"] else "closed"
			session.quest_log.mark_moot(slot, quest_id(m), _tick(), "others", word("others_note", _args(m)))
		return
	if s == "taken" and int(m["due"]) >= 0 and today() > int(m["due"]):
		m["state"] = "closed"
		session.quest_log.fail_quest(slot, quest_id(m), _tick(), String(reason_def(String(m["reason"])).get("late", "")).format(_args(m)))
	elif (s in ["wants", "posted", "refused"] and today() - int(m["day"]) >= rule("stays_days")) or (s == "sent" and today() - int(m["day"]) >= rule("sent_days")):
		m["state"] = "lapsed"
		if s == "sent":
			session.quest_log.fail_quest(slot, quest_id(m), _tick(), word("lapsed_note", _args(m)))


## Places he has ended that nobody had asked him about: whoever would have asked thanks him when he comes by.
func _unasked(slot: int, who: Dictionary) -> void:
	for site: String in _been(slot):
		if matters(slot).has(site) or site in (state(slot).get("old", []) as Array):
			continue
		var e := ended(session, site)
		if _over(e) and slot in (e["by"] as Array):
			var m := _make(slot, site, who)
			if not m.is_empty():
				m["state"] = "before"
				m["how"] = _how(e)


## Taken from the Ledger's page, before there were askers or since: the town it names has somebody whose matter it is.
func _from_the_page(slot: int, who: Dictionary) -> void:
	var save := SiteDungeonSave.of(session)
	for site: String in _been(slot):
		if save.stage(slot, site) == "open" and not matters(slot).has(site) and not _over(ended(session, site)):
			var m := _make(slot, site, who)
			if not m.is_empty():
				_take(slot, m)


## The places of the country in which something has changed or of which he has a page: few, where the country has many.
func _been(slot: int) -> Array:
	var save := SiteDungeonSave.of(session)
	var ids: Array = save.shared.keys()
	for id: String in (save.slots.get(slot, {}) as Dictionary):
		if not (id in ids):
			ids.append(id)
	ids.sort()
	return ids.filter(func(id: String) -> bool: return not _plan(id).is_empty())


func _ids() -> Array:
	var ids: Array = (_roster().get("plans_by_site_id", {}) as Dictionary).keys()
	ids.sort()
	return ids


## The place that somebody wants ended next: the shallowest first, those by his own town before the rest, then the nearest.
func _next_site(slot: int, who: Dictionary) -> String:
	var best := ""
	var best_row: Array = []
	for site: String in _ids():
		var m := matter(slot, site)
		var near := _near(site)
		if (not m.is_empty() and not _comes_back(m)) or not (data()["reasons"] as Dictionary).has(_reason(site)) or String(ended(session, site)["how"]) != "":
			continue
		var sid := SiteDungeonStory._near_id(near)
		if sid == 0 or (_people(who, sid).is_empty() and not planted_nobody):
			continue
		var row := [0 if m.is_empty() else 1, int(_plan(site).get("tier", 1)), 0 if sid == home_sid() else 1, float(near.get("way_m", 0.0)), site]
		if best == "" or row < best_row:
			best = site
			best_row = row
	return best


## A matter that may be asked again: nobody took it up, or the place has been taken again since it was settled.
func _comes_back(m: Dictionary) -> bool:
	if String(m["state"]) == "lapsed":
		return today() - int(m["day"]) >= rule("again_days")
	return String(m["state"]) in ["paid", "closed"] and int(SiteAfterLive.row(session, String(m["site"])).get("clears", 0)) >= 1


func _reason(site: String) -> String:
	return String((_plan(site).get("story", {}) as Dictionary).get("reason", ""))


func _new(slot: int, st: Dictionary, who: Dictionary) -> void:
	if held(slot) or (int(st.get("mouth", -1)) == today() and not planted_all_at_once) or (open_count(slot) >= rule("most_open") and not planted_all_at_once):
		return
	var site := _next_site(slot, who)
	if site == "":
		return
	var m := matter(slot, site)
	if m.is_empty():
		m = _make(slot, site, who)
	else:
		m["times"] = int(m["times"]) + 1                # (the journal may hold the page of the first time)
		m["how"] = ""
		m["again"] = _cleared_before(site)
	if m.is_empty():
		return
	st["day"] = today()
	st["n"] = int(st["n"]) + 1
	m["day"] = today()
	m["due"] = -1
	m["told"] = -1
	# Whoever lives in a village is not met on the square at home: their notice hangs there. At home it is now the one way, now the other.
	m["door"] = "board" if String(m["sid"]).to_int() != home_sid() or int(st["n"]) % 2 == 0 else "talk"
	m["state"] = "posted" if m["door"] == "board" else "wants"
	SitePreset.heard(session, slot, _plan(site))


## The matter of `site` with its asker, {} when nobody there could have it.
func _make(slot: int, site: String, who: Dictionary) -> Dictionary:
	var near := _near(site)
	var sid := SiteDungeonStory._near_id(near)
	var reason := _reason(site)
	var def := reason_def(reason)
	var people := _people(who, sid) if sid != 0 else []
	if def.is_empty() or (people.is_empty() and not planted_nobody):
		return {}
	var busy: Array = matters(slot).values().filter(func(o: Dictionary) -> bool: return String(o["state"]) in OPEN).map(func(o: Dictionary) -> String: return String(o["key"]))
	var key := RealmRng.hash_string("place_ask:" + site) & 0x7fffffff
	var got := choose(people, String(def["by"]), def.get("jobs", []), busy, key)
	if got.is_empty() and not planted_nobody:
		return {}
	var town := String(near.get("name", ""))
	var m := {"site": site, "reason": reason, "kind": String(got.get("kind", def["by"])), "sid": str(sid), "town": town if town != "" else String(session.settlement_name(sid)),
		"place": SiteDungeonStory.name(_plan(site), near), "lost": _lost_name(near, String(def.get("lost", "m")), key, people), "times": 0, "door": "talk", "day": today(), "told": -1, "tick": _tick(),
		"due": -1, "state": "wants", "how": "", "late": "", "again": _cleared_before(site), "key": "", "pid": "0", "name": "", "first": "", "home": "", "hours": []}
	if not got.is_empty():
		_seat(m, got["person"])
	matters(slot)[site] = m
	return m


## 1 where the place had been cleared once before it was this one's business, else 0.
func _cleared_before(site: String) -> int:
	return int(int(SiteAfterLive.row(session, site).get("clears", 0)) - int(_over(ended(session, site))) >= 1)


## A name for whoever the matter is about, by the country's own rules and nobody's who lives there.
func _lost_name(near: Dictionary, sex: String, key: int, people: Array) -> String:
	var culture := String(near.get("culture", ""))
	var out := ""
	for i in 8:
		out = SettlementPeople._name(culture if culture != "" else "hearthfolk", "given_f" if sex == "f" else "given_m", int(session.world_seed), key % 100000 + 40000 + i).replace("~", "")
		if not people.any(func(p: Dictionary) -> bool: return String(p["first"]) == out):
			break
	return out


# ------------------------------------------------------------------ the money

## Was this place paid for below (ValleyCausalRipples 3B) at or after `since`? The deed history keeps it, in old saves as well.
func paid_below(slot: int, site: String, since: int) -> bool:
	return (session.deed_history as Array).any(func(d: Dictionary) -> bool: return String(d.get("site_id", "")) == site and int(d.get("slot", -1)) == slot and int(d.get("bounty_cp", 0)) > 0 and int(d.get("tick", 0)) >= since)


## What the place is worth to them (loot_rules.json caps.bounty): for its lord and for its peace; for one taken again the thanks alone.
func worth(m: Dictionary) -> int:
	if int(m["again"]) > 0:
		return int(SiteAfter.cap("reclear_thanks_cp"))
	return SiteLoot.bounty_cp(_plan(String(m["site"])), true, true)


## What is handed over now that it has ended as it did.
func due_pay(slot: int, m: Dictionary) -> int:
	if not pays_in_town or not (String(m["state"]) in ["ended", "before"]) or paid_below(slot, String(m["site"]), int(m["tick"]) if String(m["state"]) == "ended" else -1):
		return 0
	var full := worth(m)
	if String(m["how"]) == "bought":                   # he let the lord go for money: the peace is paid for, the lord is not
		full = mini(full, SiteLoot.bounty_cp(_plan(String(m["site"])), false, true))
	return full / 2 if String(m["state"]) == "before" else full


func _hand_over(slot: int, sum: int) -> void:
	if sum > 0:
		session.surfaces.credit_coin(slot, sum)  # theme-lint: ok (ValleySurfaces API name)
		if session.get(&"purse") != null:  # theme-lint: ok (ValleySession member name)
			session.purse.reconcile(slot)  # theme-lint: ok (ValleySession member name)


# ------------------------------------------------------------------ the words

func _args(m: Dictionary) -> Dictionary:
	var site := String(m["site"])
	var plan := _plan(site)
	var dir := String(way.call(site)) if way.is_valid() else ""
	return {"place": m["place"], "near": m["town"], "town": m["town"], "name": m["name"], "first": m["first"], "late": m["late"], "lost": m["lost"],
		"boss": SiteDungeonStory._boss_word(plan) if not plan.is_empty() else "", "pay": VoiceWords.money(worth(m)) if not plan.is_empty() else "", "way": word("way", {"dir": dir}) if dir != "" else ""}


func say(m: Dictionary, key: String, more: Dictionary = {}) -> String:
	return kind_word(String(m["kind"]), key, _args(m).merged(more, true))


## The whole of it: what happened, what would end it, how big and how dangerous it is (DB's words), the day where there is one, and the pay.
func asks_text(slot: int, m: Dictionary) -> String:
	var a := _args(m)
	var def := reason_def(String(m["reason"]))
	var site := String(m["site"])
	var lord := not _lord_packs(session, site).is_empty()
	var size := DelveDanger.reading(_plan(site), DelveLive.setting_of(session), DelveLive.players_of(session), DelveLive.skill_of(session, slot), word("it"))
	var out: Array = [String(def["ask"]).format(a) if int(m["again"]) == 0 else say(m, "again"), say(m, "end") if lord else say(m, "end_all"), String(size["rumour"]), say(m, "pay")]
	if def.has("due_says") and int(m["again"]) == 0:
		out.insert(2, String(def["due_says"]).format(a))
	return " ".join(out.filter(func(t: String) -> bool: return t != ""))


# ------------------------------------------------------------------ in the talk

func _of(slot: int, key: String) -> Array:
	return matters(slot).values().filter(func(m: Dictionary) -> bool: return key != "" and String(m["key"]) == key) if _slots.has(slot) else []


## Whether they speak of it of themselves. What he has not heard of yet waits on a day that has brought him another new matter, by a notice or by
## somebody's own mouth: one on a day, and never both.
func _may_speak(slot: int, m: Dictionary) -> bool:
	if not (String(m["state"]) in ["wants", "posted"]) or held(slot):
		return false
	if int(m["told"]) >= 0:
		return true
	return int(state(slot).get("mouth", -1)) != today() and not matters(slot).values().any(func(o: Dictionary) -> bool: return String(o["door"]) == "board" and int(o["day"]) == today())


## What `key` says as he comes up to them, once: {text, paid, title}. {} for nothing. `quiet`: they have said something of their own already.
func opens(slot: int, key: String, quiet := false) -> Dictionary:
	for m: Dictionary in _of(slot, key):
		if String(m["state"]) in ["before", "others"]:
			return _settle(slot, m)
	for m: Dictionary in _of(slot, key):
		if not quiet and _may_speak(slot, m) and int(m["told"]) != today():
			if int(m["told"]) < 0:
				state(slot)["mouth"] = today()
			m["told"] = today()
			m["state"] = "wants"                       # (the notice comes down: they have said it themselves)
			m["door"] = "talk"
			return {"text": say(m, "hook"), "paid": 0, "title": ""}
	return {}


## What he can say to `key` of it: [{id, label}]. `asked`: the site just explained, to be taken or not.
func rows(slot: int, key: String, asked := "") -> Array:
	var out: Array = []
	for m: Dictionary in _of(slot, key):
		var site := String(m["site"])
		var a := {"place": m["place"]}
		match String(m["state"]):
			"ended":
				out.push_front({"id": "done:" + site, "label": word("row_done", a)})
			"taken":
				out.append({"id": "hand:" + site, "label": word("row_hand", a)})
			"wants", "sent", "refused":
				if site == asked:
					out.push_front({"id": "no:" + site, "label": word("row_no")})
					out.push_front({"id": "take:" + site, "label": word("row_take")})
				elif String(m["state"]) == "sent" or (int(m["told"]) >= 0 and not held(slot)):      # (nobody is asked about what he has not heard of)
					out.append({"id": "ask:" + site, "label": word("row_read" if String(m["state"]) == "sent" else "row_ask", a)})
	return out


## One of `rows` said: {text, asked, paid, title}; {} when it is not open.
func answer(slot: int, key: String, choice: String) -> Dictionary:
	var what := choice.get_slice(":", 0)
	var site := choice.substr(what.length() + 1)
	var m := matter(slot, site)
	if m.is_empty() or String(m["key"]) != key or not rows(slot, key, site if what in ["take", "no"] else "").any(func(r: Dictionary) -> bool: return r["id"] == choice):
		return {}
	match what:
		"ask":
			return {"text": asks_text(slot, m), "asked": site, "paid": 0, "title": ""}
		"no":
			if String(m["state"]) != "sent":
				m["state"] = "refused"
			return {"text": say(m, "no"), "asked": "", "paid": 0, "title": ""}
		"take":
			return {"text": say(m, "yes") if _take(slot, m) else say(m, "no"), "asked": "", "paid": 0, "title": ""}
		"hand":
			return {"text": say(m, "hand"), "asked": "", "paid": 0, "title": ""}
		"done":
			return _settle(slot, m).merged({"asked": ""})
	return {}


## He tells them, or comes by after it: their words, the money, the page closed. A matter is settled once.
func _settle(slot: int, m: Dictionary) -> Dictionary:
	var s := String(m["state"])
	var sum := due_pay(slot, m)
	var key := "hard" if String(m["how"]) == "bought" else ("gone" if String(m["how"]) == "gone" else "slain")
	var said := say(m, {"before": "before", "others": "other"}.get(s, key))
	if s == "before" and key == "hard":
		said = say(m, "hard")
	if String(m["late"]) != "":
		said = say(m, "heir") + " " + said
	if sum > 0:
		said += " " + say(m, "paid", {"pay": VoiceWords.money(sum)})
	_hand_over(slot, sum)
	var note := word("paid_note", _args(m).merged({"pay": VoiceWords.money(sum)}, true)) if sum > 0 else word("told_note", _args(m))
	if s != "others":
		session.quest_log.complete_quest(slot, quest_id(m), _tick(), note, [], true, slot)
	m["state"] = "paid" if s != "others" else "closed"
	return {"text": said, "paid": sum, "title": note if sum > 0 else ""}


# ------------------------------------------------------------------ the journal and the board

func _entry(slot: int, m: Dictionary) -> Dictionary:
	var e: Dictionary = session.quest_log.accepted_entry(slot, quest_id(m))
	return e if String(e.get("status", "")) == "active" else {}


func _title(m: Dictionary) -> String:
	return SiteDungeonStory.journal_title(_plan(String(m["site"])), _near(String(m["site"])))


func _write(slot: int, m: Dictionary, aim: String, text: String) -> void:
	if _entry(slot, m).is_empty():
		session.quest_log.accept_quest(slot, {"quest_id": quest_id(m), "giver_name": m["name"], "state": "active", "state_token": "open", "quest_kind": "place_ask", "settlement_id": String(m["sid"]).to_int(),
			"settlement_name": m["town"], "player_linked": true, "surfaces": {"title": _title(m), "objective": aim, "journal_full": text}, "clock": {"clock_kind": "none", "days_remaining": 0}}, _tick())
	else:
		session.quest_log.add_paragraph(slot, quest_id(m), text, aim)
	_task(slot, m, text)


## The card of it (PlayerQuestLog.TASK). `why` stays what they said when he took it.
func _task(slot: int, m: Dictionary, why := "") -> void:
	var def := reason_def(String(m["reason"]))
	var a := _args(m)
	var t := {"who": String(m["name"]), "scale": int(def.get("scale", 0)), "due": int(m["due"]) if String(m["state"]) == "taken" else -1, "gain": word("gain", a),
		"aim": word({"sent": "aim_see", "ended": "aim_tell", "before": "aim_tell"}.get(String(m["state"]), "aim_end" if not _lord_packs(session, String(m["site"])).is_empty() else "aim_end_all"), a)}
	if why != "":
		t["why"] = why
	if int(t["due"]) >= 0:
		t.merge({"due_what": String(def["due_what"]).format(a), "if_late": String(def["if_late"]).format(a)})
	session.quest_log.set_task(slot, quest_id(m), t)


func _take(slot: int, m: Dictionary) -> bool:
	var site := String(m["site"])
	if SiteDungeonSave.of(session).stage(slot, site) != "open" \
			and not bool((session.submit_sim_command(slot, &"site_dungeon_progress", {"site_id": site, "action": "take_errand"}) as Dictionary).get("ok", false)):
		return false
	m["state"] = "taken"
	m["tick"] = _tick()
	var days := int(reason_def(String(m["reason"])).get("due", 0)) if int(m["again"]) == 0 else 0
	m["due"] = today() + days if days > 0 else -1
	var a := _args(m)
	_write(slot, m, word("aim_end" if not _lord_packs(session, site).is_empty() else "aim_end_all", a), asks_text(slot, m))
	session.quest_log.pin_quest(slot, quest_id(m))
	return true


## ValleyQuestBoard.notices: the notices of today and those he has read.
func board_rows(slot: int) -> Array:
	var out: Array = []
	for m: Dictionary in matters(slot).values() if _slots.has(slot) else []:
		if String(m["state"]) in ["posted", "sent"] and not _plan(String(m["site"])).is_empty():
			out.append({"quest_id": quest_id(m), "source": SUB_NAME, "title": _title(m), "offer": say(m, "notice"), "objective": word("aim_see", _args(m)), "clock": word("posted", _args(m)), "days_remaining": 3,
				"stage": "simmer", "settlement_id": String(m["sid"]).to_int(), "settlement_name": m["town"], "local": true, "accepted": String(m["state"]) == "sent"})
	return out


## ValleyQuestBoard.accept: the notice read, the journal says whom to see.
func accept(slot: int, qid: String) -> Dictionary:
	var m := by_quest(slot, qid)
	if m.is_empty() or String(m["state"]) != "posted":
		return {"ok": false, "error": "no such notice", "quest_id": qid}
	m["state"] = "sent"
	m["day"] = today()
	_write(slot, m, word("aim_see", _args(m)), say(m, "notice"))
	session.quest_log.pin_quest(slot, qid)
	return {"ok": true, "quest_id": qid, "source": SUB_NAME}


## Whom he may come to see in the villages, and their hours (SettlementCrowd.call_out): {resident key: hours}, added to `out`.
func bidden(slot: int, out: Dictionary) -> Dictionary:
	for m: Dictionary in matters(slot).values() if _slots.has(slot) else []:
		if String(m["state"]) in OPEN + ["before", "others"] and not (m["hours"] as Array).is_empty():
			out.get_or_add(String(m["key"]), m["hours"])
	return out


# ------------------------------------------------------------------ the data's faults

## Every reason of `reasons` (site_text.json) has an ask, a kind that is in the table, and every kind has all its words. "" filled names are caught.
static func validate(d: Dictionary, reasons: Array) -> Array[String]:
	var errs: Array[String] = []
	var kinds: Dictionary = d.get("kinds", {})
	for id: String in reasons:
		var r: Dictionary = (d.get("reasons", {}) as Dictionary).get(id, {})
		if String(r.get("ask", "")) == "" or not String(r.get("ask", "")).contains("{place}"):
			errs.append("%s: nobody asks, or not where" % id)
		if not kinds.has(String(r.get("by", ""))):
			errs.append("%s: nobody's kind: %s" % [id, r.get("by", "")])
		if String(r.get("by", "")) == "trade" and (r.get("jobs", []) as Array).is_empty():
			errs.append("%s: no trade" % id)
		if r.has("due") and not r.has_all(["due_says", "due_what", "if_late", "late"]):
			errs.append("%s: a day, and not what falls on it" % id)
	for id: String in (d.get("reasons", {}) as Dictionary):
		if not (id in reasons):
			errs.append("%s: no place has this reason" % id)
	for k: String in kinds:
		for w: String in d.get("kind_words", []):
			if String((kinds[k] as Dictionary).get(w, (kinds.get(String((kinds[k] as Dictionary).get("as", "")), {}) as Dictionary).get(w, ""))) == "":
				errs.append("%s: no word for %s" % [k, w])
		if not (k in (d.get("order", []) as Array)) or not (d.get("picks", {}) as Dictionary).has(k):
			errs.append("%s: in no row of the table" % k)
	return errs


# ------------------------------------------------------------------ save (PLYR, per slot; docs/SAVES.md)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _at: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


## Before a load: a save from before this must not keep the journey being left.
static func begin_load(p_session: Object) -> void:
	var b := PlaceAskers.of(p_session)
	if b != null:
		b._slots.clear()


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s):
		return {}
	var st := state(s).duplicate(true)
	if planted_forgets:
		for m: Dictionary in (st["matters"] as Dictionary).values():
			m["state"] = "ended" if String(m["state"]) == "paid" else String(m["state"])
	return {"schema_version": SCHEMA_VERSION, "state": st}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.place_askers needs a slot"}
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].place_askers is not a Dictionary" % int(s)}
	_slots.erase(int(s))
	var dd: Dictionary = d
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("state") is Dictionary) or not ((dd["state"] as Dictionary).get("matters") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].place_askers: bad schema" % int(s)}
	var st: Dictionary = PleaBook._whole(dd["state"])      # JSON brings whole numbers back as floats
	var kept := {}
	for site: String in (st["matters"] as Dictionary):
		var m: Variant = st["matters"][site]
		if m is Dictionary and (m as Dictionary).has_all(KEYS) and not reason_def(String((m as Dictionary)["reason"])).is_empty():
			kept[site] = m
	_slots[int(s)] = {"day": int(st.get("day", -1)), "mouth": int(st.get("mouth", -1)), "n": int(st.get("n", 0)), "begun": int(st.get("begun", 0)), "matters": kept}
	if st.get("old") is Array:
		_slots[int(s)]["old"] = st["old"]
	return {"ok": true, "error": ""}
