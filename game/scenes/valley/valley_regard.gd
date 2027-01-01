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
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = (raw as Dictionary) if raw is Dictionary else {"rules": {}}
	return _data


static func rule(key: String, dflt: Variant) -> Variant:
	return (data().get("rules", {}) as Dictionary).get(key, dflt)


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((data().get("words", {}) as Dictionary).get(key, key)), args)


# ------------------------------------------------------------------ a keeper and a wanted man (SP S26)

## Tests only (test_life_wanted, the planted fault): every keeper serves a wanted man as before.
static var planted_blind := false


## How a keeper meets a man the watch holds a warrant for: "refuse", "dear", "warn", or "" when nothing is held against
## him (or his hood hides him). By the keeper's nature: greed sells dear, honesty and fear shut the stall, the rest warn.
static func keeper_manner(session: Object, slot: int, store: Object, person: int) -> String:
	var law := ValleyLaw.of(session) if session != null else null
	if planted_blind or law == null or store == null or not (store.get(&"persons") as Dictionary).has(person) or not law.wanted_here(slot):
		return ""
	return manner_of((store.get(&"persons") as Dictionary)[person].traits as Array)


static func manner_of(traits: Array) -> String:
	var greedy := maxi(PeopleEnums.pole(traits, &"greedy"), PeopleEnums.pole(traits, &"deceitful"))
	var strict := maxi(PeopleEnums.pole(traits, &"honest"), PeopleEnums.pole(traits, &"timid"))
	if greedy > 0 and greedy >= strict:
		return "dear"
	return "refuse" if strict > 0 and strict >= PeopleEnums.pole(traits, &"kind") else "warn"


static func keeper_line(manner: String, name: String) -> String:
	return String((data().get("keepers", {}) as Dictionary).get(manner, "")).format({"name": name})


# ------------------------------------------------------------------ the reading

## The regard for a rep row ({rank_index, standing}). Pure: `station` is "", "born" or "ruler".
static func reading(rep: Dictionary, wanted := false, hidden := false, station := "") -> String:
	if planted_nobody or hidden:
		return NOBODY
	if wanted:
		return "wanted"
	if station == "ruler":
		return "ruler"
	var idx := clampi(int(rep.get("rank_index", 0)), 0, BY_RANK.size() - 1)
	if idx > 0:
		return "fallen" if is_fallen(rep) else String(BY_RANK[idx])
	if station == "born":
		return "born"
	return "known" if int(rep.get("standing", 0)) >= int(rule("known_standing", 50)) else NOBODY


## The title is kept but the standing is below what it asks.
static func is_fallen(rep: Dictionary) -> bool:
	var idx := int(rep.get("rank_index", 0))
	return idx > 0 and int(rep.get("standing", 0)) < RankPrivileges.rank_min_standing(idx)


## The station the slot's journey began with, in the realm that holds the place: "ruler", "born" or "".
static func station_of(session: Object, slot: int) -> String:
	var rv := ValleyRankVerbs.of(session)
	if rv == null:
		return ""
	var gs := session.get(&"game_session") as GameSession
	var pid := int(gs.slots.person_of(slot)) if gs != null else 0
	var lead := rv.leader_of(rv.home_faction(slot))
	if pid != 0 and lead == pid:
		return "ruler"
	var j: Variant = session.get(&"journey")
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
	return ""


## Writes on the player's Person `pid` in `store` what the dialogue grammar reads of him (DialogueContext.listener):
## his rank and title, and that he is of this place, so that nobody asks him who he is. The town's people and the inn's.
static func mark(session: Object, slot: int, store: Object, pid: int) -> void:
	var me: Dictionary = (store.get(&"extra") as Dictionary).get(pid, {}) if store != null and session != null else {}
	if me.is_empty():
		return
	var rg := of(session, slot)
	me["rank"] = 5 if rg == "ruler" else maxi(0, BY_RANK.find(rg)) if rg != "known" or int(ValleyRankVerbs.of(session).rep(slot).get("rank_index", 0)) > 0 else 0
	me["rank_title"] = title(session, slot)
	me["local"] = not planted_nobody and station_of(session, slot) != ""


## What `slot` is to the people where it stands now.
static func of(session: Object, slot: int) -> String:
	if planted_nobody or session == null:
		return NOBODY
	var rv := ValleyRankVerbs.of(session)
	if rv == null:
		return NOBODY
	var law := ValleyLaw.of(session)
	var wanted := law != null and bool(law.record(slot).get("wanted", false))
	return reading(rv.rep(slot), wanted, wanted and law.disguised(slot), station_of(session, slot))


## The rank to say aloud to the slot ("Warden"), "" when none holds now.
static func title(session: Object, slot: int) -> String:
	var rg := of(session, slot)
	if rg == "ruler":
		return ScreenWords.w("valley.regard.my_liege")
	return RankPrivileges.rank_label(BY_RANK.find(rg)) if BY_RANK.find(rg) >= 2 else ""


# ------------------------------------------------------------------ who speaks

## A speaker's kind from their role ("role.guard" or "guard") and age band.
static func kind_of(role: String, age: String) -> String:
	var r := role.trim_prefix("role.")
	if age == "child" or r == "child":
		return "child"
	if r == "guard":
		return "guard"
	if age in ["elder", "old"]:
		return "old"
	if r in ["merchant", "artisan", "tavernkeep", "blacksmith", "baker"]:
		return "trader"
	return "common"


## The pool of `group` ("talk" | "street") for this regard and speaker; [] when none (nobody).
static func pool(group: String, regard: String, kind: String) -> Array:
	var g: Dictionary = data().get(group, {})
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
	return []


static func is_sour(opinion: int) -> bool:
	return opinion <= int(rule("sour_opinion", -20))


# ------------------------------------------------------------------ what they say

## The opening line of a talk with `npc` ({key, kind, opinion (-100..100)}): the news of a rise or a fall when the town
## has not spoken of it yet, else a greeting by the regard. "" for a nobody, and when this kind of speaker has nothing
## new to say to him today (the grammar's own greeting stands then).
static func opening(session: Object, slot: int, npc: int, kind: String, opinion: int, tags: Array) -> Dictionary:
	var rg := of(session, slot)
	if rg == NOBODY:
		return {}
	var sour := is_sour(opinion)
	var place := {"place": String(session.call(&"settlement_name")) if session.has_method(&"settlement_name") else ScreenWords.w("valley.court.the_town")}
	var rv := ValleyRankVerbs.of(session)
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
	var line := _pick(session, slot, TALK_POOL, pool("talk", rg, "sour" if sour else kind), npc, tags)
	return {"text": line.format(place), "regard": rg, "news": ""} if line != "" else {}


## A word in passing, at most `max_chars` long; "" when the speaker says nothing of who he is this time (the draw), or
## has nothing new to say. `on_road`: a stranger met on the road, who knows only the great by sight.
static func street_line(session: Object, slot: int, who: int, kind: String, opinion: int, max_chars: int, tags: Array, on_road := false, to := "") -> String:
	var rg := of(session, slot)
	if rg == NOBODY or (on_road and not (rg in (rule("road_regards", []) as Array))):
		return ""
	var rv := ValleyRankVerbs.of(session)
	if not RealmRng.draw_chance(_seed(session), who, RealmRng.STREAM_CNT_TEXT, rv.now_tick(), 0x5E6A, float(rule("road_chance" if on_road else "street_chance", 0.5))):
		return ""
	var fits: Array = []
	for l: Variant in (pool("street", "road", "common") if on_road else pool("street", rg, "sour" if is_sour(opinion) else kind)):
		if String(l).replace("{to}", to).length() <= max_chars and (to != "" or not String(l).contains("{to}")):
			fits.append(l)
	return _pick(session, slot, STREET_POOL, fits, who, tags).replace("{to}", to)


static func _seed(session: Object) -> int:
	return int(session.get(&"world_seed")) if session.get(&"world_seed") != null else 1


## One line of `lines` the slot has not heard today, "" when they are spent.
static func _pick(session: Object, slot: int, pool_id: String, lines: Array, who: int, tags: Array) -> String:
	var m := LineMemory.of(session)
	if m == null or lines.is_empty():
		return ""
	return String(m.pick(slot, pool_id, lines, {"tags": tags, "speaker": who, "quiet_when_spent": true}).get("text", ""))


# ------------------------------------------------------------------ what they ask

static func ask_cfg(kind: String) -> Dictionary:
	return (data().get("asks", {}) as Dictionary).get(kind, {}) as Dictionary


static func ask_say(session: Object, slot: int, npc: int, kind: String, what: String, args: Dictionary = {}) -> String:
	var lines: Array = ask_cfg(kind).get(what, [])
	var t := _pick(session, slot, ASK_POOL, lines, npc, [])
	return (t if t != "" or lines.is_empty() else String(lines[0])).format(args)


## What `npc` would bring to the slot in this talk, {} when nothing: {kind, text, title, motion, motion_id}. One a talk,
## rules.asks_per_day a day, only to somebody they know and do not dislike. The board's own work is the caller's
## (`has_board`): it knows the notice.
static func ask_for(session: Object, slot: int, npc: int, kind: String, opinion: int, has_board: bool) -> Dictionary:
	var rg := of(session, slot)
	if rg in [NOBODY, "wanted", "fallen", "ruler"] or kind == "child" or opinion <= int(rule("ask_opinion", -10)):
		return {}
	var rv := ValleyRankVerbs.of(session)
	if rv.asks_today(slot) >= int(rule("asks_per_day", 2)) or rv.has_asked(slot, npc):
		return {}
	var chances: Dictionary = rule("ask_chance", {})
	var i := 0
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
	return {}


## A guard short of a man asks the Warden (or an Elder) to stand a shift at the checkpoint by tomorrow night.
static func _ask_watch(rv: ValleyRankVerbs, slot: int, rg: String, kind: String) -> Dictionary:
	if kind != "guard" or not (rg in ["warden", "elder"]) or not rv.promise(slot).is_empty():
		return {}
	return {"line_key": "lines"}


## Somebody asks an Elder to put a motion before the council: a trader the tariff, a guard the watch, others either.
static func _ask_put(session: Object, slot: int, rg: String, kind: String, npc: int) -> Dictionary:
	if not (rg in ["elder", "councillor"]):
		return {}
	var c := ValleyCouncil.of(session)
	var fid := c.home(slot)
	var free: Array[String] = []
	for k: String in ValleyCouncil.wired_motions():
		if ask_cfg("motion_put").has(k) and c.may_be_put(fid, k):
			free.append(k)
	if kind == "trader":
		free = free.filter(func(k: String) -> bool: return k == "lower_tariff")
	elif kind == "guard":
		free = free.filter(func(k: String) -> bool: return k == "fund_watch")
	if free.is_empty():
		return {}
	var m := free[RealmRng.draw_int_range(_seed(session), npc, RealmRng.STREAM_CNT_TEXT, c.today(), 0xA60, 0, free.size() - 1)]
	return {"line_key": m, "motion": m, "title": String((FactionLedger.MOTION_CATALOG[m] as Dictionary)["title"])}


## Somebody asks a sworn member to speak for a motion that lies before the council, while a councillor has not heard
## him on it.
static func _ask_back(session: Object, slot: int, rg: String) -> Dictionary:
	if BY_RANK.find(rg) < 2:
		return {}
	var c := ValleyCouncil.of(session)
	for m: Dictionary in c.open_motions(c.home(slot)):
		var mid := String(m["motion_id"])
		if c.unheard_councillor(slot, mid) != 0:
			return {"line_key": "lines", "motion_id": mid, "title": String(m.get("title", ""))}
	return {}


# ------------------------------------------------------------------ the doors

## The Flagon's room for a slot: a Warden and up in good standing pays the realm's share (rules.room_share_bp).
static func room_terms(session: Object, slot: int, inn_id: StringName, rate: int) -> int:
	var first := OrientationLine.of(session) if inn_id == FlagonRoom.INN_ID else null
	if first != null and first.room_is_free(slot):
		return 0                                         # "Sleep here, and put your purse away."
	if inn_id != FlagonRoom.INN_ID:
		return rate
	if on_the_roll(session, slot):
		return 0                                         # "A bed, a wage and a place in the line": the realm pays the bed
	if room_rank(session, slot) != "":
		rate = maxi(1, rate * clampi(int(rule("room_share_bp", 5000)), 0, 10000) / 10000)
	return TalkStakes.bed(session, slot, rate)          # what he talked her down to tonight


## Cloud PR (five lives, point 2): does he serve in the host of the realm this town belongs to, and does it pay its men? The serjeant signs men on
## with "a bed, a wage and a place in the line", and the wage of ten did not pay the bed of twelve. While the pay is late the bed is late as well.
static func on_the_roll(session: Object, slot: int) -> bool:
	var lg := ServiceLog.of(session)
	var st: Dictionary = lg.slot(slot) if lg != null else {}
	if String(st.get("status", "")) != ServiceTerms.SERVING or bool(st.get("late", false)) or int(st.get("realm", 0)) == 0:
		return false
	for t: Dictionary in (session.get(&"chronicle") as Object).call(&"get_settlements"):
		if int(t["id"]) == int(session.get(&"active_settlement_id")):
			return int(t["owner"]) == int(st["realm"])
	return false


## The rank the room is let on, "" when the slot pays as anyone does.
static func room_rank(session: Object, slot: int) -> String:
	var rg := of(session, slot)
	if rg == "ruler":
		return RankPrivileges.rank_label(5)
	return RankPrivileges.rank_label(BY_RANK.find(rg)) if BY_RANK.find(rg) >= 3 else ""


## What is said about it: on the door's card ("room_card") or by Marta ("room_said"). "" when it does not hold.
static func room_words(session: Object, slot: int, key: String) -> String:
	var first := OrientationLine.of(session)
	if on_the_roll(session, slot) and not (first != null and first.room_is_free(slot)):
		return word(key + "_roll", {"realm": String(ServiceLog.of(session).slot(slot)["realm_name"])})
	var rk := room_rank(session, slot)
	return word(key, {"rank": rk}) if rk != "" else ""
