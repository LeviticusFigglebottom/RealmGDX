class_name ValleyRegard
extends RefCounted
## Cloud X rank (docs/cloud/x/rank.md): what a player slot IS to the people of the place it stands in, as one word, and
## how they speak to it. One shared reading; the talk (ValleyTalk), the greetings in the street (AmbientBarkGate's
## regard_line_fn), what people ask of it (ValleyTalk) and the doors (ValleyFactionHall, the Flagon's room) all read it.
##
## The word (`regard`), from the ledger's rank and present standing in the realm that holds the place (FactionLedger
## through ValleyRankVerbs.rep), the one wanted record (ValleyLaw.record) and the station a journey began with:
##   nobody       the town greets a stranger as it always did (the dialogue grammar)
##   born         a person of this place whose life the journey took up (New Journey's take-over), with no rank
##   known        an Initiate, or no rank and some standing
##   sworn, warden, elder, councillor
##   ruler        the realm's own ruler
##   fallen       the title is kept, but the standing is below what it asks
##   wanted       a price on his head comes before any rank; under a hood nobody knows him (nobody)
## Who speaks counts too: a kind (common, trader, guard, child, old), and their own opinion of the player, which may
## contradict the rank (sour).
##
## Words and numbers are data (data/progression/regard.json). A line is picked through the slot's LineMemory: none twice
## a day. What must be remembered (the rank and the fall the town has already spoken of, the day's asks, a promised
## shift) is ValleyRankVerbs' per-slot row ("regard"). Strictly per slot; no singletons; draws by RealmRng.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const DATA_PATH := "progression/regard.json"
const NOBODY := "nobody"
const BY_RANK := ["nobody", "known", "sworn", "warden", "elder", "councillor"]
const TALK_POOL := "regard.talk"
const STREET_POOL := "regard.street"
const NEWS_POOL := "regard.news"
const ASK_POOL := "regard.ask"

## Tests only (test_life_regard, the planted fault): true makes everybody a nobody, as before.
static var planted_nobody := false
static var _data: Dictionary = {}


static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = (raw as Dictionary) if raw is Dictionary else {"rules": {}}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd data:41")
	return _data


static func rule(key: String, dflt: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return (data().get("rules", {}) as Dictionary).get(key, dflt)


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((data().get("words", {}) as Dictionary).get(key, key)), args)


# ------------------------------------------------------------------ a keeper and a wanted man (SP S26)

## Tests only (test_life_wanted, the planted fault): every keeper serves a wanted man as before.
static var planted_blind := false


## How a keeper meets a man the watch holds a warrant for: "refuse", "dear", "warn", or "" when nothing is held against
## him (or his hood hides him). By the keeper's nature: greed sells dear, honesty and fear shut the stall, the rest warn.
static func keeper_manner(session: Object, slot: int, store: Object, person: int) -> String:
	var zzt := Time.get_ticks_usec()
	var law := ValleyLaw.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_regard.gd keeper_manner:62")
	if planted_blind or law == null or store == null or not (store.get(&"persons") as Dictionary).has(person) or not law.wanted_here(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_regard.gd keeper_manner:64")
	return manner_of((store.get(&"persons") as Dictionary)[person].traits as Array)


static func manner_of(traits: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var greedy := maxi(PeopleEnums.pole(traits, &"greedy"), PeopleEnums.pole(traits, &"deceitful"))
	zzt = LoadTrace.zz(zzt, "valley_regard.gd manner_of:69")
	var strict := maxi(PeopleEnums.pole(traits, &"honest"), PeopleEnums.pole(traits, &"timid"))
	zzt = LoadTrace.zz(zzt, "valley_regard.gd manner_of:70")
	if greedy > 0 and greedy >= strict:
		return "dear"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd manner_of:72")
	return "refuse" if strict > 0 and strict >= PeopleEnums.pole(traits, &"kind") else "warn"


static func keeper_line(manner: String, name: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((data().get("keepers", {}) as Dictionary).get(manner, "")).format({"name": name})


# ------------------------------------------------------------------ the reading

## The regard for a rep row ({rank_index, standing}). Pure: `station` is "", "born" or "ruler".
static func reading(rep: Dictionary, wanted := false, hidden := false, station := "") -> String:
	var zzt := Time.get_ticks_usec()
	if planted_nobody or hidden:
		return NOBODY
	zzt = LoadTrace.zz(zzt, "valley_regard.gd reading:85")
	if wanted:
		return "wanted"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd reading:87")
	if station == "ruler":
		return "ruler"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd reading:89")
	var idx := clampi(int(rep.get("rank_index", 0)), 0, BY_RANK.size() - 1)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd reading:90")
	if idx > 0:
		return "fallen" if is_fallen(rep) else String(BY_RANK[idx])
	zzt = LoadTrace.zz(zzt, "valley_regard.gd reading:92")
	if station == "born":
		return "born"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd reading:94")
	return "known" if int(rep.get("standing", 0)) >= int(rule("known_standing", 50)) else NOBODY


## The title is kept but the standing is below what it asks.
static func is_fallen(rep: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var idx := int(rep.get("rank_index", 0))
	zzt = LoadTrace.zz(zzt, "valley_regard.gd is_fallen:100")
	return idx > 0 and int(rep.get("standing", 0)) < RankPrivileges.rank_min_standing(idx)


## The station the slot's journey began with, in the realm that holds the place: "ruler", "born" or "".
static func station_of(session: Object, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var rv := ValleyRankVerbs.of(session)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd station_of:106")
	if rv == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_regard.gd station_of:108")
	var gs := session.get(&"game_session") as GameSession
	zzt = LoadTrace.zz(zzt, "valley_regard.gd station_of:109")
	var pid := int(gs.slots.person_of(slot)) if gs != null else 0
	zzt = LoadTrace.zz(zzt, "valley_regard.gd station_of:110")
	var lead := rv.leader_of(rv.home_faction(slot))
	zzt = LoadTrace.zz(zzt, "valley_regard.gd station_of:111")
	if pid != 0 and lead == pid:
		return "ruler"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd station_of:113")
	var j: Variant = session.get(&"journey")
	zzt = LoadTrace.zz(zzt, "valley_regard.gd station_of:114")
	if j is Dictionary:
		var bg: Variant = (j as Dictionary).get("background", {})
		var took := int((j as Dictionary).get("adopt_person", 0))
		if took <= 0 and bg is Dictionary:
			took = int((bg as Dictionary).get("adopt_person", 0))
		var home := int((bg as Dictionary).get("settlement_id", 0)) if bg is Dictionary else 0
		if home <= 0:
			home = int(session.get(&"active_settlement_id"))
		if took > 0 and took == pid and home == rv.place_of(slot):
			return "born"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd station_of:124")
	return ""


## Writes on the player's Person `pid` in `store` what the dialogue grammar reads of him (DialogueContext.listener):
## his rank and title, and that he is of this place, so that nobody asks him who he is. The town's people and the inn's.
static func mark(session: Object, slot: int, store: Object, pid: int) -> void:
	var zzt := Time.get_ticks_usec()
	var me: Dictionary = (store.get(&"extra") as Dictionary).get(pid, {}) if store != null and session != null else {}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd mark:131")
	if me.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_regard.gd mark:133")
	var rg := of(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd mark:134")
	me["rank"] = 5 if rg == "ruler" else maxi(0, BY_RANK.find(rg)) if rg != "known" or int(ValleyRankVerbs.of(session).rep(slot).get("rank_index", 0)) > 0 else 0
	zzt = LoadTrace.zz(zzt, "valley_regard.gd mark:135")
	me["rank_title"] = title(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd mark:136")
	me["local"] = not planted_nobody and station_of(session, slot) != ""


## What `slot` is to the people where it stands now.
static func of(session: Object, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if planted_nobody or session == null:
		return NOBODY
	zzt = LoadTrace.zz(zzt, "valley_regard.gd of:143")
	var rv := ValleyRankVerbs.of(session)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd of:144")
	if rv == null:
		return NOBODY
	zzt = LoadTrace.zz(zzt, "valley_regard.gd of:146")
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd of:147")
	var wanted := law != null and bool(law.record(slot).get("wanted", false))
	zzt = LoadTrace.zz(zzt, "valley_regard.gd of:148")
	return reading(rv.rep(slot), wanted, wanted and law.disguised(slot), station_of(session, slot))


## The rank to say aloud to the slot ("Warden"), "" when none holds now.
static func title(session: Object, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var rg := of(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd title:154")
	if rg == "ruler":
		return ScreenWords.w("valley.regard.my_liege")
	zzt = LoadTrace.zz(zzt, "valley_regard.gd title:156")
	return RankPrivileges.rank_label(BY_RANK.find(rg)) if BY_RANK.find(rg) >= 2 else ""


# ------------------------------------------------------------------ who speaks

## A speaker's kind from their role ("role.guard" or "guard") and age band.
static func kind_of(role: String, age: String) -> String:
	var zzt := Time.get_ticks_usec()
	var r := role.trim_prefix("role.")
	zzt = LoadTrace.zz(zzt, "valley_regard.gd kind_of:164")
	if age == "child" or r == "child":
		return "child"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd kind_of:166")
	if r == "guard":
		return "guard"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd kind_of:168")
	if age in ["elder", "old"]:
		return "old"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd kind_of:170")
	if r in ["merchant", "artisan", "tavernkeep", "blacksmith", "baker"]:
		return "trader"
	zzt = LoadTrace.zz(zzt, "valley_regard.gd kind_of:172")
	return "common"


## The pool of `group` ("talk" | "street") for this regard and speaker; [] when none (nobody).
static func pool(group: String, regard: String, kind: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = data().get(group, {})
	zzt = LoadTrace.zz(zzt, "valley_regard.gd pool:178")
	for _i in 3:
		var row: Dictionary = g.get(regard, {})
		if row.is_empty():
			return []
		var p: Variant = row.get(kind, row.get("common", []))
		if p is Array:
			return p
		var ref := String(p)
		if not ref.begins_with("@@"):
			return ((data().get("sour", {}) as Dictionary).get(group, {}) as Dictionary).get(ref.trim_prefix("@"), []) as Array
		regard = ref.trim_prefix("@@")
	zzt = LoadTrace.zz(zzt, "valley_regard.gd pool:189")
	return []


static func is_sour(opinion: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return opinion <= int(rule("sour_opinion", -20))


# ------------------------------------------------------------------ what they say

## The opening line of a talk with `npc` ({key, kind, opinion (-100..100)}): the news of a rise or a fall when the town
## has not spoken of it yet, else a greeting by the regard. "" for a nobody, and when this kind of speaker has nothing
## new to say to him today (the grammar's own greeting stands then).
static func opening(session: Object, slot: int, npc: int, kind: String, opinion: int, tags: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rg := of(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd opening:203")
	if rg == NOBODY:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd opening:205")
	var sour := is_sour(opinion)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd opening:206")
	var place := {"place": String(session.call(&"settlement_name")) if session.has_method(&"settlement_name") else ScreenWords.w("valley.court.the_town")}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd opening:207")
	var rv := ValleyRankVerbs.of(session)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd opening:208")
	if kind != "child" and rg != "wanted" and rg != "ruler":
		var news := rv.take_news(slot)
		if news != "":
			var nd: Dictionary = data().get("news", {})
			var np: Array = nd.get("sour_fall" if news == "fall" else "sour_rise", []) if sour else []
			if np.is_empty():
				np = nd.get(news, []) if news in ["fall", "recovery"] else (nd.get("rise", {}) as Dictionary).get(news, [])
			var nl := _pick(session, slot, NEWS_POOL, np, npc, tags)
			if nl != "":
				return {"text": nl.format(place), "regard": rg, "news": news}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd opening:218")
	var line := _pick(session, slot, TALK_POOL, pool("talk", rg, "sour" if sour else kind), npc, tags)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd opening:219")
	return {"text": line.format(place), "regard": rg, "news": ""} if line != "" else {}


## A word in passing, at most `max_chars` long; "" when the speaker says nothing of who he is this time (the draw), or
## has nothing new to say. `on_road`: a stranger met on the road, who knows only the great by sight.
static func street_line(session: Object, slot: int, who: int, kind: String, opinion: int, max_chars: int, tags: Array, on_road := false, to := "") -> String:
	var zzt := Time.get_ticks_usec()
	var rg := of(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd street_line:226")
	if rg == NOBODY or (on_road and not (rg in (rule("road_regards", []) as Array))):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_regard.gd street_line:228")
	var rv := ValleyRankVerbs.of(session)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd street_line:229")
	if not RealmRng.draw_chance(_seed(session), who, RealmRng.STREAM_CNT_TEXT, rv.now_tick(), 0x5E6A, float(rule("road_chance" if on_road else "street_chance", 0.5))):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_regard.gd street_line:231")
	var fits: Array = []
	zzt = LoadTrace.zz(zzt, "valley_regard.gd street_line:232")
	for l: Variant in (pool("street", "road", "common") if on_road else pool("street", rg, "sour" if is_sour(opinion) else kind)):
		if String(l).replace("{to}", to).length() <= max_chars and (to != "" or not String(l).contains("{to}")):
			fits.append(l)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd street_line:235")
	return _pick(session, slot, STREET_POOL, fits, who, tags).replace("{to}", to)


static func _seed(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	return int(session.get(&"world_seed")) if session.get(&"world_seed") != null else 1


## One line of `lines` the slot has not heard today, "" when they are spent.
static func _pick(session: Object, slot: int, pool_id: String, lines: Array, who: int, tags: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var m := LineMemory.of(session)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _pick:245")
	if m == null or lines.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _pick:247")
	return String(m.pick(slot, pool_id, lines, {"tags": tags, "speaker": who, "quiet_when_spent": true}).get("text", ""))


# ------------------------------------------------------------------ what they ask

static func ask_cfg(kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (data().get("asks", {}) as Dictionary).get(kind, {}) as Dictionary


static func ask_say(session: Object, slot: int, npc: int, kind: String, what: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var lines: Array = ask_cfg(kind).get(what, [])
	zzt = LoadTrace.zz(zzt, "valley_regard.gd ask_say:258")
	var t := _pick(session, slot, ASK_POOL, lines, npc, [])
	zzt = LoadTrace.zz(zzt, "valley_regard.gd ask_say:259")
	return (t if t != "" or lines.is_empty() else String(lines[0])).format(args)


## What `npc` would bring to the slot in this talk, {} when nothing: {kind, text, title, motion, motion_id}. One a talk,
## rules.asks_per_day a day, only to somebody they know and do not dislike. The board's own work is the caller's
## (`has_board`): it knows the notice.
static func ask_for(session: Object, slot: int, npc: int, kind: String, opinion: int, has_board: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rg := of(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd ask_for:267")
	if rg in [NOBODY, "wanted", "fallen", "ruler"] or kind == "child" or opinion <= int(rule("ask_opinion", -10)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd ask_for:269")
	var rv := ValleyRankVerbs.of(session)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd ask_for:270")
	if rv.asks_today(slot) >= int(rule("asks_per_day", 2)) or rv.has_asked(slot, npc):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd ask_for:272")
	var chances: Dictionary = rule("ask_chance", {})
	zzt = LoadTrace.zz(zzt, "valley_regard.gd ask_for:273")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_regard.gd ask_for:274")
	for a_v: Variant in (rule("ask_order", []) as Array):
		var a := String(a_v)
		i += 1
		if not RealmRng.draw_chance(_seed(session), npc, RealmRng.STREAM_CNT_TEXT, rv.today(), 0xA50 + i, float(chances.get(a, 0.0))):
			continue
		var got := {}
		match a:
			"watch":
				got = _ask_watch(rv, slot, rg, kind)
			"motion_put":
				got = _ask_put(session, slot, rg, kind, npc)
			"motion_back":
				got = _ask_back(session, slot, rg)
			"board":
				got = {"line_key": "lines"} if has_board else {}
		if got.is_empty():
			continue
		got["kind"] = a
		got["text"] = ask_say(session, slot, npc, a, String(got["line_key"]), {"title": String(got.get("title", ""))})
		return got
	zzt = LoadTrace.zz(zzt, "valley_regard.gd ask_for:294")
	return {}


## A guard short of a man asks the Warden (or an Elder) to stand a shift at the checkpoint by tomorrow night.
static func _ask_watch(rv: ValleyRankVerbs, slot: int, rg: String, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if kind != "guard" or not (rg in ["warden", "elder"]) or not rv.promise(slot).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_watch:301")
	return {"line_key": "lines"}


## Somebody asks an Elder to put a motion before the council: a trader the tariff, a guard the watch, others either.
static func _ask_put(session: Object, slot: int, rg: String, kind: String, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (rg in ["elder", "councillor"]):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_put:308")
	var c := ValleyCouncil.of(session)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_put:309")
	var fid := c.home(slot)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_put:310")
	var free: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_put:311")
	for k: String in ValleyCouncil.wired_motions():
		if ask_cfg("motion_put").has(k) and c.may_be_put(fid, k):
			free.append(k)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_put:314")
	if kind == "trader":
		free = free.filter(func(k: String) -> bool: return k == "lower_tariff")
	elif kind == "guard":
		free = free.filter(func(k: String) -> bool: return k == "fund_watch")
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_put:318")
	if free.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_put:320")
	var m := free[RealmRng.draw_int_range(_seed(session), npc, RealmRng.STREAM_CNT_TEXT, c.today(), 0xA60, 0, free.size() - 1)]
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_put:321")
	return {"line_key": m, "motion": m, "title": String((FactionLedger.MOTION_CATALOG[m] as Dictionary)["title"])}


## Somebody asks a sworn member to speak for a motion that lies before the council, while a councillor has not heard
## him on it.
static func _ask_back(session: Object, slot: int, rg: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if BY_RANK.find(rg) < 2:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_back:329")
	var c := ValleyCouncil.of(session)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_back:330")
	for m: Dictionary in c.open_motions(c.home(slot)):
		var mid := String(m["motion_id"])
		if c.unheard_councillor(slot, mid) != 0:
			return {"line_key": "lines", "motion_id": mid, "title": String(m.get("title", ""))}
	zzt = LoadTrace.zz(zzt, "valley_regard.gd _ask_back:334")
	return {}


# ------------------------------------------------------------------ the doors

## The Flagon's room for a slot: a Warden and up in good standing pays the realm's share (rules.room_share_bp).
static func room_terms(session: Object, slot: int, inn_id: StringName, rate: int) -> int:
	var zzt := Time.get_ticks_usec()
	if inn_id != FlagonRoom.INN_ID or room_rank(session, slot) == "":
		return rate
	zzt = LoadTrace.zz(zzt, "valley_regard.gd room_terms:343")
	return maxi(1, rate * clampi(int(rule("room_share_bp", 5000)), 0, 10000) / 10000)


## The rank the room is let on, "" when the slot pays as anyone does.
static func room_rank(session: Object, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var rg := of(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd room_rank:349")
	if rg == "ruler":
		return RankPrivileges.rank_label(5)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd room_rank:351")
	return RankPrivileges.rank_label(BY_RANK.find(rg)) if BY_RANK.find(rg) >= 3 else ""


## What is said about it: on the door's card ("room_card") or by Marta ("room_said"). "" when it does not hold.
static func room_words(session: Object, slot: int, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var rk := room_rank(session, slot)
	zzt = LoadTrace.zz(zzt, "valley_regard.gd room_words:357")
	return word(key, {"rank": rk}) if rk != "" else ""
