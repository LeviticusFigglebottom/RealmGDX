class_name TalkMenu
extends RefCounted
## What a talk's page shows: the one rule between whoever adds rows and lines to a talk and the panel that draws them. Hosts
## and their helpers go on offering rows (`menu`, which stays as it is for whoever answers a choice); TalkMenu makes the page:
##   first page     what he was sent for, their matter (two at most), their service, what is at stake, "I have some questions", Goodbye: six rows
##   second page    the questions that still have an answer he has not had today; "Never mind" goes back
##   as a talk opens   a greeting and one thing more, the most pressing; the rest waits for the next talk
##   names          nobody is asked about whom he has not met, been told of or read of (`names`: how, by whom, on which day)
## The table is data/dialogue/talk_menu.json, by the longest prefix of a row's id. An id it does not know is a question, so
## nothing gets lost, and an error in the test.
##
## Per player slot; what he knows and has asked is saved (GameSession subsystem PLYR, "talk_menu"). No singletons.
##
## A host gives `ctx`: {slot, npc, key, place, place_name, store, svc, pid, trade, world, log}: `key` who speaks, the same after a load; `place` the
## town's id; `store` / `svc` their PersonStore and DialogueService; `trade` what they do; `world` for the way to a door (TalkWays); `log` the quest log.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ValleyNames := preload("res://people/valley_names.gd")
const SUB_NAME := "talk_menu"
const META := &"talk_menu"
const SCHEMA_VERSION := 1
const PATH := "dialogue/talk_menu.json"
const PREFIX := "menu:"
const QUESTIONS := "menu:questions"
const BACK := "menu:back"
const MORE := "menu:more"
const SORRY := "menu:sorry"
const STRANGE := "menu:strange"
const WHO := "menu:who"
const WHERE := "menu:where"
const GROUP := "menu:group:"
const MOST := 6                       # rows on a page, the last of them the way out
const MOST_MATTERS := 2
const MOST_STAKES := 2

static var planted_house_behind := false     # tests only: as it was, "Our family" gave way to whatever else was wanted
static var planted_wants_first := false      # tests only: what they want stands before what he has to keep quiet
const MOST_NAMES := 2                 # people one is asked about at a time: those he heard of last
const KEEP_DAYS := 2                  # a line kept back is told within these days, or it is old
const MOST_KEPT := 4
const NAMES_MAX := 300
const SETS_MAX := 60                 # so many sentences with several names in them are remembered
const UNKNOWN := {"class": "question", "order": 5}
const ABOUT := "topic:self"
const GREETED := "greeted"
const HIS := "his_deed"            # what he himself did, to his face: before the news of it; what came of it is told so once by each
const LATELY := 16                    # so many greetings he remembers
const LIKED := 25                     # -100 to 100: from here on it is liking

static var _doc: Dictionary = {}
static var planted := ""              # tests only: "all" (no rule), "names" (strangers' names pass), "twice" (an answer is asked again), "sent" (what he came for waits its turn), "beginner" (a life taken over is offered a beginner's rows first)

var _slots: Dictionary = {}           # slot -> {names, words, asked, said, kept}
var _now: Dictionary = {}             # slot -> {key, view, skip, follow, offers}: the talk going on; not saved
var unknown: Dictionary = {}          # ids the table does not know, and kinds of line a talk opened with that have no rank (the test reads them)
var unranked: Dictionary = {}


# ------------------------------------------------------------------ the session's own

static func register(session: Object) -> TalkMenu:
	if session == null:
		return null
	var m: TalkMenu = session.get_meta(META) if session.has_meta(META) else null
	if m == null:
		m = TalkMenu.new()
		session.set_meta(META, m)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != m:
		(gs as Object).call(&"register_subsystem", SUB_NAME, m)
	return m


static func doc() -> Dictionary:
	if _doc.is_empty():
		var j: Variant = DataRoot.load_json(PATH)
		_doc = j if j is Dictionary else {"rows": {}}
	return _doc


## The table's row for `id`: the longest prefix; {} for one it does not know.
static func rule(id: String) -> Dictionary:
	var rows: Dictionary = doc()["rows"]
	if rows.has(id):
		return rows[id]
	var best := ""
	for k: String in rows:
		if k.length() > best.length() and id.begins_with(k):
			best = k
	return rows[best] if best != "" else {}


# ------------------------------------------------------------------ the page

## What the panel shows of `resp`: its lines and its page. `resp["menu"]` (all that is offered) is not touched.
func page(ctx: Dictionary, resp: Dictionary, opening: bool) -> Dictionary:
	var out := resp.duplicate()
	if resp.has("after"):                                # a scene has just ended: its last page is its own
		return out
	var slot := int(ctx["slot"])
	var now: Dictionary = _now.get(slot, {})
	if opening or String(now.get("key", "")) != _who(ctx):
		now = {"key": _who(ctx), "view": "first", "skip": 0, "follow": "", "offers": []}
		_now[slot] = now
	(ctx["svc"] as Object).set(&"journey_day", _day(ctx))
	_read_log(ctx)
	_met(ctx)
	if opening and planted != "all" and not bool(resp.get("closed", false)) and String(resp.get("scene", "")) == "":
		var g := TalkWords.grief(ctx)
		now["grief"] = {} if (resp.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) in ["threat", "arrest"]) else g
		if not (now["grief"] as Dictionary).is_empty():
			out["lines"] = [_of_grief(ctx, g, "his" if bool(g["his"]) else "opens")]
		else:
			out["lines"] = _with_its_question(ctx, _first_words(ctx, resp.get("lines", [])), resp)
	elif String(now.get("last", "")) == ABOUT and not opening:
		out["lines"] = _about(ctx, resp.get("lines", []))
	now["last"] = ""
	_note_said(ctx, out.get("lines", []))
	var menu: Array = resp.get("menu", [])
	if planted == "all" or bool(resp.get("closed", false)) or String(resp.get("scene", "")) != "" or menu.is_empty() or int(ctx["npc"]) <= 0:
		return out
	if _own_page(menu).size() != 1:                      # (a page with nothing on it but the way back is none: what was offered before still is)
		now["offers"] = menu
	menu = now["offers"]
	now["kinds"] = (out.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.get("kind", ""))) if opening else now.get("kinds", [])
	out["menu"] = _rows(ctx, now, menu)
	return out


func _rows(ctx: Dictionary, now: Dictionary, menu: Array) -> Array:
	var ids := menu.map(func(r: Dictionary) -> String: return String(r["id"]))
	var own := _own_page(menu)
	if own.size() > 1:
		return own
	var by := {"matter": [], "service": [], "stake": [], "heart": [], "house": [], "question": [], "answer": []}
	var settled := planted != "beginner" and not KnownHere.of(ctx["store"], int(ctx["pid"])).is_empty()
	for r: Dictionary in menu:
		var id := String(r["id"])
		var ru := rule(id)
		if ru.is_empty():
			unknown[id] = String(r.get("label", ""))
			ru = UNKNOWN
		if settled and String(ru["class"]) != "question" and (((doc()["a_life_taken_over"] as Dictionary)["questions"]) as Array).has(id):
			ru = ru.merged({"class": "question", "order": 9}, true)
		var sent := bool(r.get("sent", false)) and planted != "sent"
		# `anew`: whoever put the row there knows that this one has something new to tell of it, though he asked this morning.
		if by.has(String(ru["class"])) and (sent and bool(r.get("anew", false)) or _holds(ctx, now, r, ru)):
			var w := _worded(ctx, now, r, ru)
			var cl := String(ru["class"])
			if sent:                                                            # what he was sent here for (QuestGoal.sent_first) is their matter, and the first
				w["order"] = -1
				cl = "matter" if cl != "answer" else cl
			(by[cl] as Array).append(w)
	if not (by["answer"] as Array).is_empty():
		now["view"] = "first"
		return ((by["answer"] as Array) + TalkStakes.rows(self, ctx, menu)).map(_plain) + ([] if ids.any(func(i: String) -> bool: return i.begins_with("arrest:")) else [_bye(menu)])
	var grief: Dictionary = now.get("grief", {})
	if not grief.is_empty():                         # one who mourns is asked nothing, sold nothing and talked into nothing
		if bool(grief["his"]):
			return [{"id": "farewell", "label": ScreenWords.w("talk.menu.i_go")}]
		(by["matter"] as Array).sort_custom(_before)
		var his: Array = (by["matter"] as Array).slice(0, MOST_MATTERS)
		if not _was_asked(ctx, SORRY, {}):
			his.append({"id": SORRY, "label": ScreenWords.w("talk.menu.sorry", {"dead": (ctx["store"] as Object).call(&"first_name", int(grief["dead"]))})})
		return his.map(_plain) + [{"id": "farewell", "label": ScreenWords.w("talk.menu.in_peace")}]
	if planted_house_behind:
		by["heart"] = (by["house"] as Array) + (by["heart"] as Array)
		by["house"] = []
	var quiet := bool(ctx.get("asleep", false)) or TalkStakes.deaf(ctx)        # one who was asleep, or cannot stand him, answers no questions
	if quiet:
		by["question"] = []
		by["heart"] = []
	(by["stake"] as Array).append_array(TalkStakes.rows(self, ctx, menu))
	for k: String in by:
		(by[k] as Array).sort_custom(_before)
	var over: Array = (by["matter"] as Array).slice(MOST_MATTERS) + (by["stake"] as Array).slice(MOST_STAKES)
	var services := _grouped(by["service"])
	var stakes: Array = (by["stake"] as Array).slice(0, MOST_STAKES)
	# What stands between the two of them (they saw him steal) goes before whatever else they wanted of him.
	var between: Array = [] if planted_wants_first else stakes.filter(func(r: Dictionary) -> bool: return String(r["id"]).begins_with("attitude:"))
	var first: Array = between + (by["matter"] as Array).slice(0, MOST_MATTERS) + services.slice(0, 1) + stakes.filter(func(r: Dictionary) -> bool: return not between.has(r)) + (by["heart"] as Array)
	over.append_array(services.slice(1))
	var room := MOST - 2 - (by["house"] as Array).size()
	over.append_array(first.slice(room))
	first = first.slice(0, room) + (by["house"] as Array)      # (his own house has its place, whatever else they want of him)
	var view := String(now["view"])
	if view.begins_with(GROUP):
		var g := view.trim_prefix(GROUP)
		var its: Array = ((by["service"] as Array) + (by["question"] as Array)).filter(func(r: Dictionary) -> bool: return String(r["group"]) == g)
		if not its.is_empty():
			return _paged(now, its, "talk.menu.back")
		now["view"] = "first"
	if view == WHERE:
		var to: Array = TalkWays.rows(ctx)
		if not to.is_empty():
			return _paged(now, to, "talk.menu.back")
		now["view"] = "first"
	var asks: Array = over + (_questions(ctx, by["question"]) if not quiet else [])
	if view == QUESTIONS and asks.size() > 0:
		return _paged(now, asks, "talk.menu.back")
	now["view"] = "first"
	now["skip"] = 0
	if asks.size() == 1:
		first.append(asks[0])
	elif asks.size() > 1:
		first.append({"id": QUESTIONS, "label": ScreenWords.w("talk.menu.questions")})
	return first.map(_plain) + [_bye(menu)]


## A page of the host's own, which has its own way back (the work somebody offers, a courting): its rows and that one last, without
## what the helpers put on every page. [] when `menu` is none.
static func _own_page(menu: Array) -> Array:
	var back := menu.filter(func(r: Dictionary) -> bool: return String(r["id"]) in ["topic:menu", "family:back"])
	if back.is_empty():
		return []
	return menu.filter(func(r: Dictionary) -> bool: return not (String(rule(String(r["id"])).get("class", "")) in ["question", "service", "stake", "heart", "house", "page", "gone"])).map(_plain) + [_plain(back[0])]


## At most MOST rows with the way out; what does not fit comes after "Something else".
func _paged(now: Dictionary, rows: Array, back: String) -> Array:
	var room := MOST - 1
	var skip := int(now.get("skip", 0))
	if skip >= rows.size():
		skip = 0
		now["skip"] = 0
	var out: Array = []
	if rows.size() <= room:
		out = rows
	else:
		out = rows.slice(skip, skip + room - 1) + [{"id": MORE, "label": ScreenWords.w("talk.menu.more")}]
	return out.map(_plain) + [{"id": BACK, "label": ScreenWords.w(back)}]


static func _plain(r: Dictionary) -> Dictionary:
	return {"id": r["id"], "label": r["label"]}


static func _bye(menu: Array) -> Dictionary:
	for r: Dictionary in menu:
		if String(r["id"]) == "farewell":
			return {"id": "farewell", "label": ScreenWords.w("talk.scene.goodbye")}
	return {"id": "farewell", "label": ScreenWords.w("talk.scene.goodbye")}


static func _before(a: Dictionary, b: Dictionary) -> bool:
	return int(a["order"]) < int(b["order"]) if a["order"] != b["order"] else int(a["at"]) < int(b["at"])


## Rows of one group as one row that opens them; a group of one is that row.
func _grouped(rows: Array) -> Array:
	var out: Array = []
	var seen := {}
	for r: Dictionary in rows:
		var g := String(r["group"])
		var its: Array = rows.filter(func(x: Dictionary) -> bool: return String(x["group"]) == g) if g != "" else []
		if its.size() < 2:
			out.append(r)
		elif not seen.has(g):
			seen[g] = true
			out.append(r.merged({"id": GROUP + g, "label": ScreenWords.w(String((doc()["groups"] as Dictionary)[g]))}, true))
	return out


## The questions that have an answer now: one row for the news, whom he may ask about, whom one should know, the way somewhere.
func _questions(ctx: Dictionary, offered: Array) -> Array:
	var out: Array = []
	var news := false
	for r: Dictionary in offered:
		if bool(r["news"]):
			if news:
				continue
			news = true
		out.append(r)
	var n := 100
	for r: Dictionary in _people(ctx) + _who_row(ctx) + (TalkWays.first_row(ctx) if not _is_kid(ctx) else _kid_row(ctx)):
		var ru := rule(String(r["id"]))
		n += 1
		out.append(r.merged({"order": int(ru.get("order", 5)), "at": n, "group": "", "news": false}))
	out.sort_custom(_before)
	return _grouped(out)


## Whether a row the host offers stands on any page now.
func _holds(ctx: Dictionary, now: Dictionary, r: Dictionary, ru: Dictionary) -> bool:
	var id := String(r["id"])
	var cls := String(ru["class"])
	if ru.has("after") and String(now.get("chose", "")) != String(ru["after"]):
		return false
	if ru.has("not_with") and (now["offers"] as Array).any(func(o: Dictionary) -> bool: return String(o["id"]) == String(ru["not_with"])):
		return false
	if cls == "stake":
		return _at_stake(ctx, id) and not _was_asked(ctx, id, {})
	var kid := _is_kid(ctx)
	if cls in ["matter", "answer"]:
		return true
	if kid and not bool(ru.get("kid", false)):
		return false
	if ru.has("trades") and not (ru["trades"] as Array).has(String(ctx.get("trade", ""))):
		return false
	if bool(ru.get("liked", false)) and not _like_each_other(ctx):
		return false
	if bool(ru.get("free", false)) and _bound(ctx):
		return false
	if cls != "question":
		return true
	if String(ru.get("follows", "")) == "news" and String(now.get("follow", "")) != "news":
		return false
	if id.begins_with("people:"):                 # a page of the service's own; here those he knows of are asked about (_people)
		return false
	if _was_asked(ctx, id, ru):
		return false
	if id == "topic:rumours" and not _has_news(ctx):
		return false
	if planted == "names":
		return true
	return strangers_in(ctx, String(r.get("label", ""))).is_empty() and (not bool(ru.get("together", false)) or _heard_together(ctx, String(r.get("label", ""))))


## The service's own news, or what the town has to tell besides (`ctx["more_news"]`), which is one answer a day.
func _has_news(ctx: Dictionary) -> bool:
	return bool((ctx["svc"] as Object).call(&"has_news", int(ctx["pid"]), int(ctx["npc"]))) \
		or (bool(ctx.get("more_news", false)) and int((_of(int(ctx["slot"]))["asked"].get(_who(ctx), {}) as Dictionary).get("topic:rumours", -1)) != _day(ctx))


## The row as the page says it: its own words, else the table's; a row that answers a line which was not said now names what it is about.
func _worded(ctx: Dictionary, now: Dictionary, r: Dictionary, ru: Dictionary) -> Dictionary:
	var label := String(r.get("label", ""))
	if ru.has("say"):
		label = ScreenWords.w(String(ru["say"]))
	if String(r["id"]) == ABOUT and _is_kid(ctx):
		label = ScreenWords.w("talk.menu.doing_here")
	if String(ru["class"]) == "stake":
		label += " " + TalkStakes.odds_words(ctx, String(r["id"]).trim_prefix("attitude:"), true)
	if ru.has("tied") and not (ru["tied"] as Array).any(func(k: String) -> bool: return (now.get("kinds", []) as Array).has(k)):
		label = ScreenWords.w(String(ru["else"]))
	return {"id": r["id"], "label": label, "order": int(ru.get("order", 5)), "at": (now["offers"] as Array).find(r), "group": String(ru.get("group", "")), "news": bool(ru.get("news", false))}


func _at_stake(ctx: Dictionary, id: String) -> bool:
	return (ctx["svc"] as Object).call(&"at_stake", int(ctx["pid"]), int(ctx["npc"]), id.trim_prefix("attitude:"))


# ------------------------------------------------------------------ a choice

## A choice on the page. {} when the host has to answer it; else {lines, page}: the same talk goes on and nothing is added to it.
func choose(ctx: Dictionary, choice: String) -> Dictionary:
	var slot := int(ctx["slot"])
	var now: Dictionary = _now.get(slot, {})
	if now.is_empty() or String(now["key"]) != _who(ctx):
		return {}
	var ru := rule(choice)
	now["last"] = choice
	now["chose"] = choice
	if choice.begins_with(TalkStakes.PREFIX):
		return TalkStakes.take(self, ctx, choice, now["offers"])
	if not choice.begins_with(PREFIX):
		for r: Dictionary in now["offers"]:
			if String(r["id"]) == choice and String(ru.get("class", "")) == "stake":
				_mark_asked(ctx, choice, {})
		if String(ru.get("class", "")) == "question" or choice.begins_with("people:"):
			_mark_asked(ctx, choice, ru)
			now["follow"] = "news" if bool(ru.get("news", false)) else ""
			now["skip"] = 0
			if String(now["view"]).begins_with(GROUP):
				now["view"] = QUESTIONS
		elif String(ru.get("class", "")) != "service":
			now["view"] = "first"
		return {}
	var lines: Array = []
	now["follow"] = ""
	match choice:
		QUESTIONS:
			now["view"] = QUESTIONS
			now["skip"] = 0
			lines = [_one_of(ctx, "go_on_kid" if _is_kid(ctx) else "go_on")]
		BACK:
			var was := String(now["view"])
			now["view"] = QUESTIONS if was == WHERE or was.begins_with(GROUP) else "first"
			now["skip"] = 0
			lines = [_one_of(ctx, "never_mind")] if now["view"] == "first" else []
		MORE:
			now["skip"] = int(now.get("skip", 0)) + MOST - 2
		WHERE:
			now["view"] = WHERE
			now["skip"] = 0
			lines = [_one_of(ctx, "where_to")]
		SORRY:
			_mark_asked(ctx, SORRY, {})
			lines = [_of_grief(ctx, now["grief"], "sorry")]
			(ctx["svc"] as Object).call(&"_converse", int(ctx["pid"]), int(ctx["npc"]), 6, 30)
		STRANGE:
			_mark_asked(ctx, STRANGE, {})
			lines = [_next(ctx, "strange", TalkWords.doc()["strange"])]
		WHO:
			_mark_asked(ctx, WHO, {})
			lines = _whom_to_know(ctx)
		_:
			if choice.begins_with(GROUP):
				now["view"] = choice
				now["skip"] = 0
			elif choice.begins_with(WHERE + ":"):
				lines = TalkWays.answer(ctx, choice.trim_prefix(WHERE + ":"))
				now["view"] = QUESTIONS
	var said: Array = lines.map(func(t: Variant) -> Dictionary: return t if t is Dictionary else {"who": int(ctx["npc"]), "text": String(t), "kind": "topic"})
	return {"lines": said}


## Offered for the page now showing.
func offers(slot: int) -> Array:
	return (_now.get(slot, {}) as Dictionary).get("offers", [])


func view(slot: int) -> String:
	return String((_now.get(slot, {}) as Dictionary).get("view", ""))


## The same rule for a card one speaks through (a companion's): `choices` as InteractionCardPresenter takes them, the last the way
## out. At most MOST: what cannot be done now, and what does not fit, stands behind "Something else" (`more`: that page).
static func card(choices: Array, more: bool) -> Array:
	if choices.size() <= MOST or planted == "all":
		return choices
	var out_row: Dictionary = choices.back()
	var rest := choices.slice(0, -1)
	rest = rest.filter(func(c: Dictionary) -> bool: return bool(c.get("enabled", true))) + rest.filter(func(c: Dictionary) -> bool: return not bool(c.get("enabled", true)))
	var first := rest.slice(0, MOST - 2)
	if not more:
		return first + [{"id": CARD_MORE, "text": ScreenWords.w("talk.menu.more"), "hint": "", "enabled": true}, out_row]
	return rest.slice(MOST - 2) + [{"id": CARD_BACK, "text": ScreenWords.w("talk.menu.back"), "hint": "", "enabled": true}]


const CARD_MORE := "card:more"
const CARD_BACK := "card:back"


# ------------------------------------------------------------------ what is said as the talk opens

const FRESH := "fresh"            # what has just come over the place or over him (a house on fire, the ruler dead, he himself pulled out of the pond): before anything they want
const VOICE := "voice"            # what this one says of his own accord (SettlementVoice): made for him, so it goes before the talk everybody has (town)
const IDLE_RANK := 30             # from here on it is only talk, and whoever comes back the same day is greeted before it all the same
static var planted_standing := false  # planted fault: his new standing is lost where somebody has more to say
static var planted_thanks := false  # planted fault: their thanks for one gift go first at every talk, and what came of his errand is never said
static var planted_stale := false  # planted fault: fresh news sinks among the idle talk again


## A greeting, and the most pressing thing beside it. What is left waits (kept), unless it is made anew every time.
func _first_words(ctx: Dictionary, lines: Array) -> Array:
	var sf: Dictionary = doc()["said_first"]
	var rank: Dictionary = sf["rank"]
	var greets: Array = []
	var pieces: Array = []
	var me := _of(int(ctx["slot"]))
	var day := _day(ctx)
	var who := _who(ctx)
	var said: Dictionary = me["said"].get(who, {})
	var kid := _is_kid(ctx)
	for l: Dictionary in lines:
		var k := String(l.get("kind", ""))
		if kid and (sf["not_a_childs"] as Array).has(k) and not bool(l.get("kid", false)):      # (kid: a line made in a child's words)
			continue
		if (sf["greets"] as Array).has(k):
			greets.append(l)
			continue
		if not rank.has(k):                  # it would wait behind all idle talk, and mostly never be said (the condolences, a deed at a far place)
			unranked[k] = String(l["text"])
		if bool(l.get("fresh", false)) and not planted_stale:
			k = FRESH
		elif bool(l.get("voice", false)) and not planted_stale:
			k = VOICE
		elif bool(l.get("his", false)) and not planted_stale:      # it is told once only: never dropped, and kept when it must wait
			if String(l["kind"]) == "deed_consequence":
				k = HIS if not said.has(HIS) else k
			elif planted_thanks or day - int(said.get(_deed(l), -9)) > KEEP_DAYS:
				k = HIS                      # (the town's word for it is another each time: by each of them once, and not again while something may wait)
		var h := str(String(l["text"]).hash())
		if int(said.get(h, -1)) == day and (int(rank.get(k, 50)) > 20 or k in ["hook", "errand"] and not planted_asks_again):      # he has heard it from them today; what they want has its row
			continue
		if not pieces.is_empty() and (String(pieces[-1]["kind"]) == k and (k != HIS or _deed(pieces[-1]["lines"][0]) == _deed(l)) or (sf["together"] as Array).any(func(t: Array) -> bool: return t.has(k) and t.has(String(pieces[-1]["kind"])))) and not k in ["place", "town", FRESH]:
			(pieces[-1]["lines"] as Array).append(l)
			continue
		pieces.append({"kind": k, "lines": [l], "day": day, "rank": int(rank.get(k, 50))})
	for k: Dictionary in (me["kept"] as Dictionary).get(who, []):
		if day - int(k["day"]) <= KEEP_DAYS and int(k["day"]) <= day:
			var back := k.duplicate(true)
			for l: Dictionary in back["lines"]:
				l["who"] = int(ctx["npc"])
			pieces.append(back)
	(me["kept"] as Dictionary).erase(who)
	pieces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	var tie := greets.filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "personal_tie")
	if not tie.is_empty() and int(said.get(GREETED, -1)) != day and not greets.any(func(l: Dictionary) -> bool: return String(l.get("news", "")) != "") and _words(tie) + (_words(pieces[0]["lines"]) if not pieces.is_empty() else 0) > int(sf["most_words"]):
		greets = tie                     # what he is to them comes before anything they want: the rest is said the next time
		pieces.push_front({"kind": "personal_tie", "lines": [], "day": day, "rank": 0})
	# What they remember of him is said once only (TownMemory): it is never cut for length, and what else there is waits for the next talk.
	# So with his standing here (ValleyRegard): the news that he has risen or fallen, and the first greeting to what he has become since.
	var plain := greets.find_custom(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "greet")
	var stands := String((greets[plain] as Dictionary).get("regard", "nobody")) if plain >= 0 else ""
	var new_standing := not planted_standing and plain >= 0 and (String((greets[plain] as Dictionary).get("news", "")) != "" or String((me["stood"] as Dictionary).get(who, stands)) != stands)
	if plain >= 0:
		me["stood"][who] = stands
	var recalled := greets.filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "remember")
	if new_standing:
		recalled.append(greets[plain])
	if not recalled.is_empty():
		greets = recalled
		if not pieces.is_empty() and not String(pieces[0]["kind"]) in ["personal_tie", VOICE, FRESH] and (int(said.get(GREETED, -1)) == day or _words(recalled) + _words(pieces[0]["lines"]) > int(sf["most_words"])):
			pieces.push_front({"kind": "personal_tie", "lines": [], "day": day, "rank": 0})
	# News that one person of the place tells, and a word of their own: both, and the greeting gives way. So nobody is only a crier.
	var told := pieces.find_custom(func(p: Dictionary) -> bool: return String(p["kind"]) == "news") if not pieces.is_empty() and String(pieces[0]["kind"]) == VOICE else -1
	if told > 0 and recalled.is_empty() and _words(pieces[told]["lines"]) + _words(pieces[0]["lines"]) <= int(sf["most_words"]) + 10:
		greets = []
		pieces[0]["lines"] = (pieces[told]["lines"] as Array).slice(0, 1) + (pieces[0]["lines"] as Array)
		pieces.remove_at(told)
	if not pieces.is_empty() and String(pieces[0]["kind"]) == HIS:
		var told_him: Dictionary = (me["said"] as Dictionary).get_or_add(who, {})
		told_him[HIS] = day
		told_him[_deed(pieces[0]["lines"][0])] = day
	var one: Array = pieces[0]["lines"] if not pieces.is_empty() else []
	var rest: Array = pieces.slice(1).filter(func(p: Dictionary) -> bool: return not (sf["everyday"] as Array).has(String(p["kind"])))
	if not rest.is_empty():
		me["kept"][who] = rest.slice(0, MOST_KEPT).map(func(p: Dictionary) -> Dictionary:                # (without whose it is: a save in JSON does not hold a Person's number)
			return {"kind": p["kind"], "day": p["day"], "rank": p["rank"], "lines": (p["lines"] as Array).map(func(l: Dictionary) -> Dictionary:
				return {"text": String(l["text"]), "kind": String(l["kind"]), "feel": String(l.get("feel", ""))})})
	var again := int(said.get(GREETED, -1)) == day and not new_standing
	var idle := one.is_empty() or (int(pieces[0]["rank"]) >= IDLE_RANK and not planted_stale)
	var words_left := [(me["turn"] as Dictionary).duplicate(), (me["lately"] as Array).duplicate()]
	if idle or not again:
		greets = _greeting(ctx, greets, again)
	if again and idle:
		pass
	elif recalled.is_empty() and (again or not one.is_empty() and _words(greets) + _words(one) > int(sf["most_words"])):
		greets = greets.filter(func(l: Dictionary) -> bool: return bool(l.get("by_name", false)) and not again)
		if greets.is_empty():            # a greeting nobody heard is not used up: else the next one comes round too soon
			me["turn"] = words_left[0]
			me["lately"] = words_left[1]
	return greets.slice(0, maxi(1, recalled.size())) + one if not greets.is_empty() or not one.is_empty() else lines.slice(0, 1)


static var planted_asks_again := false   # planted fault: the same wish in the same words each time he comes by
static var planted_unasked := false      # planted fault: yes and no stand there, and nobody has said to what


## What of his a line speaks of: the deed it names, else its kind (what came of an errand, of a village).
static func _deed(l: Dictionary) -> String:
	return HIS + String(l.get("deed", l.get("kind", "")))


## What this one has kept back of a kind is not theirs to tell any more.
func forget_kept(ctx: Dictionary, kind: String) -> void:
	var kept: Dictionary = _of(int(ctx["slot"]))["kept"]
	if kept.has(_who(ctx)):
		kept[_who(ctx)] = (kept[_who(ctx)] as Array).filter(func(p: Dictionary) -> bool: return String(p["kind"]) != kind)


## Yes and no to what somebody asks of him (ValleyRegard.ask_for) are the whole page: so the question is said now, whatever else had to come first.
func _with_its_question(ctx: Dictionary, lines: Array, resp: Dictionary) -> Array:
	var ids: Array = (resp.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))
	var of_hook := func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "hook"
	if planted_unasked or not ids.has("regard:no") or ids.has("hook:ask") or lines.any(of_hook):
		return lines
	var kept: Dictionary = _of(int(ctx["slot"]))["kept"]
	if kept.has(_who(ctx)):
		kept[_who(ctx)] = (kept[_who(ctx)] as Array).filter(func(p: Dictionary) -> bool: return String(p["kind"]) != "hook")
	return lines + (resp.get("lines", []) as Array).filter(of_hook)


## The plain greeting in whole sentences (TalkWords). One that knows who he is (by name, by his standing) or is meant coldly stays.
func _greeting(ctx: Dictionary, greets: Array, again: bool) -> Array:
	if greets.is_empty() or int(ctx["npc"]) <= 0 or TalkWords.planted_glue:
		return greets
	var g: Dictionary = greets[0]
	var pid := int(ctx["pid"])
	if String(g["kind"]) != "greet" or bool(g.get("by_name", false)) or (_at_home(ctx) and not again) or (g.has("regard") and not again) or int((ctx["store"] as Object).call(&"opinion", int(ctx["npc"]), pid)) < TalkWords.COLD:
		return greets
	var from := TalkWords.greeting(ctx, bool((ctx["svc"] as Object).call(&"is_first_meeting", pid, int(ctx["npc"]))), again)
	var w := g.duplicate()
	w.erase("regard")                # (the words are not about his standing any more)
	w["text"] = _next(ctx, String(from[0]), from[1])
	return [w]


## The next of `all`; one count for the journey and list, and none he has heard lately (a sentence can stand in two lists), so that
## two neighbours do not say the same.
func _next(ctx: Dictionary, list: String, all: Array) -> String:
	var me := _of(int(ctx["slot"]))
	var turn: Dictionary = me["turn"]
	var late: Array = me["lately"]
	var at := int(turn.get(list, posmod(("%s|%s" % [list, ctx.get("place", "")]).hash(), all.size())))
	var best := all.size() * LATELY        # the first in turn that was not said lately; when all were, the one said longest ago
	var step := 0
	for i in all.size():
		var ago := late.rfind(String(all[(at + i) % all.size()]).hash())
		if ago < best:
			best = ago
			step = i
		if ago < 0:
			break
	at += step
	turn[list] = (at + 1) % all.size()
	var out := String(all[at % all.size()])
	late.append(out.hash())
	while late.size() > LATELY:
		late.pop_front()
	return out


## What they say of themselves: one thing a day, deeper each time. The valley's own people have words of their own.
func _about(ctx: Dictionary, lines: Array) -> Array:
	var own: Array = lines.filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "topic")
	if own.is_empty() or TalkWords.planted_glue or (String(ctx.get("place", "")) == "belorgard" and ValleyNames.hand_first_names().has(String((ctx["store"] as Object).call(&"first_name", int(ctx["npc"]))))):        # theme-lint: ok (the hub's id in a save)
		return lines
	var turn: Dictionary = _of(int(ctx["slot"]))["turn"]
	var k := "about|" + _who(ctx)
	var n := int(turn.get(k, 0))
	turn[k] = n + 1
	var l: Dictionary = (own[0] as Dictionary).duplicate()
	l["text"] = TalkWords.about(ctx, n, own)
	return [l]


static func _words(lines: Array) -> int:
	var n := 0
	for l: Dictionary in lines:
		n += String(l.get("text", "")).split(" ", false).size()
	return n


## One of the table's sentences: the next each time, from a place of this person's own, so two neighbours do not say the same.
func _one_of(ctx: Dictionary, list: String) -> String:
	var all: Array = doc()[list]
	var me := _of(int(ctx["slot"]))
	var k := "%s|%s" % [list, _who(ctx)]
	var at := int((me["turn"] as Dictionary).get(k, posmod(k.hash(), all.size())))
	me["turn"][k] = (at + 1) % all.size()
	return String(all[at % all.size()])


## `text` as it is said and not written: whole numbers under a hundred in words.
static func spoken(text: String) -> String:
	var ones: Array = doc()["numbers"]
	var tens: Array = doc()["tens"]
	var parts := text.split(" ")
	for i in parts.size():
		var bare := parts[i].rstrip(".,;:!?")
		if not bare.is_valid_int() or bare.length() > 2:
			continue
		var n := int(bare)
		var w: String = ones[n] if n < 20 else String(tens[n / 10]) + ("" if n % 10 == 0 else "-" + String(ones[n % 10]))
		var start := i == 0 or parts[i - 1].right(1) in [".", "!", "?"]
		parts[i] = (w.left(1).to_upper() + w.substr(1) if start else w) + parts[i].substr(bare.length())
	return " ".join(parts)


# ------------------------------------------------------------------ whom he knows of

## He has heard or read `text`: the people named in it can be asked about. `how`: "told" or "read"; `by` who said it, or what it stood in.
func heard(slot: int, text: String, how := "told", by := "", day := 0) -> void:
	var me := _of(slot)
	var names: Dictionary = me["names"]
	var here := names_in(text)
	if how != "met" and here.size() > 1:
		var sets: Array = me.get_or_add("sets", [])
		here.sort()
		if not sets.has(here):
			sets.append(here)
			if sets.size() > SETS_MAX:
				sets.pop_front()
	for w: String in here:
		if not names.has(w):
			while names.size() >= NAMES_MAX:
				names.erase(names.keys()[0])
			me["seq"] = int(me["seq"]) + 1
			names[w] = {"how": how, "by": by, "day": day, "seq": int(me["seq"])}


## The words of `text` that are names: capitals inside a sentence, and one at its start that is followed by another ("Harl Tenpenny").
static func names_in(text: String) -> Array:
	var out: Array = []
	var start := true
	var parts := text.replace("\n", " ").split(" ", false)
	for i in parts.size():
		var raw := parts[i]
		var w := raw.lstrip("\"'(*[").rstrip("\"').,;:!?*]")
		if w.ends_with("'s"):
			w = w.left(-2)
		var cap := w.length() > 1 and w[0] != w[0].to_lower() and w.substr(1) == w.substr(1).to_lower() and not w.contains("'")
		var next := parts[i + 1] if i + 1 < parts.size() else ""
		var pair := next.length() > 1 and next[0] != next[0].to_lower() and next[0].to_upper() == next[0]
		if cap and (not start or pair or _known_words().has(w)):
			out.append(w)
		start = raw.rstrip("\"')*").right(1) in [".", "!", "?", ":"]
	return out


## First names that begin a sentence alone ("Orin does, and so do I."): the valley's hand-written people.
static func _known_words() -> Dictionary:
	return ValleyNames.hand_first_names()


## The names in `label` he has never heard. The town he stands in and whoever he speaks with are no strangers.
func strangers_in(ctx: Dictionary, label: String) -> Array:
	var names: Dictionary = _of(int(ctx["slot"]))["names"]
	var out: Array = []
	for w: String in names_in(label):
		if not names.has(w) and not String(ctx.get("place_name", "")).split(" ").has(w) and not _title(w) and not _of_home(ctx, w):
			out.append(w)
	return out


## Whether he lives here himself (KnownHere: a journey in the life of one of the town).
static func _at_home(ctx: Dictionary) -> bool:
	return not KnownHere.of(ctx["store"], int(ctx["pid"])).is_empty()


## A name of his own town: he has known them all for years.
static func _of_home(ctx: Dictionary, w: String) -> bool:
	if not _at_home(ctx):
		return false
	var st: Object = ctx["store"]
	return (st.get(&"persons") as Dictionary).keys().any(func(id: int) -> bool: return String(st.call(&"display_name", id)).split(" ", false).has(w))


## His own: kin, wife or husband, and those of his house.
static func _his_own(ctx: Dictionary, id: int) -> bool:
	var st: Object = ctx["store"]
	var pid := int(ctx["pid"])
	return int(st.call(&"bonds", pid, id)) != 0 or int(st.call(&"bonds", id, pid)) != 0 or bool(st.call(&"same_household", pid, id))


## Whether somebody has spoken of all those named in `label` in one breath: what is between three people is asked by one who was told
## that there is something.
func _heard_together(ctx: Dictionary, label: String) -> bool:
	if _at_home(ctx):
		return true                          # (he was there when it began)
	var need := names_in(label).filter(func(w: String) -> bool: return not _title(w) and not String(ctx.get("place_name", "")).split(" ").has(w))
	return need.size() < 2 or (_of(int(ctx["slot"])).get("sets", []) as Array).any(func(s: Array) -> bool: return need.all(func(w: String) -> bool: return s.has(w)))


static func _title(w: String) -> bool:
	return (ValleyNames.canon().get("titles", []) as Array).has(w) or w in ["I", "I'll", "I've", "I'm"]


## How he has the name of `id`: {how, by, day, seq}, or {}.
func knows_of(ctx: Dictionary, id: int) -> Dictionary:
	var st: Object = ctx["store"]
	var names: Dictionary = _of(int(ctx["slot"]))["names"]
	if ((ctx["svc"] as Object).call(&"memory", int(ctx["pid"])) as Object).get(&"last_talk").has(id):
		return {"how": "met", "by": "", "day": 0, "seq": int((names.get(String(st.call(&"first_name", id)), {}) as Dictionary).get("seq", 0))}
	var first := String(st.call(&"first_name", id))
	if _at_home(ctx):
		return {"how": "met", "by": "", "day": 0, "seq": 1000000 if _his_own(ctx, id) else int((names.get(first, {}) as Dictionary).get("seq", 0))}
	if not names.has(first):
		return {}
	var full := _bare(String(st.call(&"display_name", id)))                   # two of one first name in the town: the whole name has to be known
	for w: String in full.split(" ", false):
		if w != first and w[0] != w[0].to_lower() and not names.has(w) and _shared(st, first, id):
			return {}
	return names[first]


static func _shared(st: Object, first: String, id: int) -> bool:
	for o: int in (st.get(&"persons") as Dictionary):
		if o != id and String(st.call(&"first_name", o)) == first:
			return true
	return false


## A name without its title.
static func _bare(full: String) -> String:
	var at := full.find(ValleyNames.first_of(full))
	return full.substr(maxi(at, 0))


## Rows for the two people he heard of last whom the speaker can speak of, and has not spoken of today.
func _people(ctx: Dictionary) -> Array:
	if _is_kid(ctx):
		return []
	var st: Object = ctx["store"]
	var found: Array = []
	for id: int in (st.get(&"persons") as Dictionary):
		var p: Dictionary = st.get(&"persons")[id]
		if id == int(ctx["npc"]) or bool(st.call(&"is_player", id)) or (int(p.flags) & PeopleEnums.P_ALIVE) == 0:
			continue
		var how := knows_of(ctx, id)
		if how.is_empty() or _was_asked(ctx, "people:%d" % id, {}) or (_at_home(ctx) and int(how["seq"]) == 0):
			continue
		if (st.call(&"rel", int(ctx["npc"]), id) as Dictionary).is_empty() and not (_at_home(ctx) and _his_own(ctx, id)):
			continue
		found.append([int(how["seq"]) + (0 if String(how["how"]) == "met" else 100000), id, how])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	return found.slice(0, MOST_NAMES).map(func(f: Array) -> Dictionary: return {"id": "people:%d" % int(f[1]), "label": _asked_of(ctx, int(f[1]), f[2])})


func _asked_of(ctx: Dictionary, id: int, how: Dictionary) -> String:
	var st: Object = ctx["store"]
	var names: Dictionary = _of(int(ctx["slot"]))["names"]
	var first := String(st.call(&"first_name", id))
	var full := _bare(String(st.call(&"display_name", id)))
	if String(how["how"]) != "met" and Array(full.split(" ", false)).any(func(w: String) -> bool: return w[0] != w[0].to_lower() and not names.has(w)):
		full = first                    # he heard "Orin", and no more
	var she := int((st.get(&"persons") as Dictionary)[id].sex) == 0
	var a := {"who": full, "first": first, "by": String(how.get("by", "")).get_slice(" ", 0)}
	var k := "met"
	if String(how["how"]) == "read":
		k = "read"
	elif String(how["how"]) == "told":
		k = "you" if String(how["by"]) == _speaker(ctx) else ("told" if String(how["by"]) != "" else "met")
	return ScreenWords.w("talk.menu.about_%s_%s" % [k, "her" if she else "him"], a)


func _speaker(ctx: Dictionary) -> String:
	return _bare(String((ctx["store"] as Object).call(&"display_name", int(ctx["npc"]))))


## "Who should I know here?" of those who see everybody, while they can still name one he has not heard of.
func _who_row(ctx: Dictionary) -> Array:
	if _is_kid(ctx) or not (doc()["knows_people"] as Array).has(String(ctx.get("trade", ""))) or _was_asked(ctx, WHO, {}) or _to_know(ctx).is_empty():
		return []
	return [{"id": WHO, "label": ScreenWords.w("talk.menu.who")}]


func _kid_row(ctx: Dictionary) -> Array:
	return [] if _was_asked(ctx, STRANGE, {}) else [{"id": STRANGE, "label": ScreenWords.w("talk.menu.strange")}]


func _of_grief(ctx: Dictionary, g: Dictionary, list: String) -> Dictionary:
	var text := _next(ctx, "grief|" + list, TalkWords.doc()["grief"][list])
	return {"who": int(ctx["npc"]), "text": text.format({"dead": (ctx["store"] as Object).call(&"first_name", int(g["dead"]))}), "kind": "grave", "feel": "stern" if list == "his" else "grief"}


func _to_know(ctx: Dictionary) -> Array:
	var st: Object = ctx["store"]
	var order: Array = doc()["who"]["order"]
	var out: Array = []
	for id: int in (st.get(&"persons") as Dictionary):
		var p: Dictionary = st.get(&"persons")[id]
		if id == int(ctx["npc"]) or bool(st.call(&"is_player", id)) or bool(st.call(&"is_visitor", id)) or (int(p.flags) & PeopleEnums.P_ALIVE) == 0 or not knows_of(ctx, id).is_empty() \
				or (st.call(&"rel", int(ctx["npc"]), id) as Dictionary).is_empty():      # (nobody is named whom he could not ask them about: _people)
			continue
		var t := trade(st, id)
		if order.has(t):
			out.append([order.find(t), id, t])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var one_each: Array = []
	for o: Array in out:
		if not one_each.any(func(x: Array) -> bool: return x[2] == o[2]):
			one_each.append(o)
	return one_each


func _whom_to_know(ctx: Dictionary) -> Array:
	var st: Object = ctx["store"]
	var out: Array = []
	for o: Array in _to_know(ctx).slice(0, 2):
		var lines: Array = doc()["who"][o[2]]
		var t := String(lines[posmod(("%s|%d" % [_who(ctx), int(o[1])]).hash(), lines.size())])
		if out.is_empty() and t.begins_with("And "):
			t = String(lines[0])
		out.append(t.format({"name": _bare(String(st.call(&"display_name", int(o[1]))))}))
	return out


## What `id` does, in the table's words: "smith", "innkeeper", "farmer" ...
static func trade(st: Object, id: int) -> String:
	var x: Dictionary = (st.get(&"extra") as Dictionary).get(id, {})
	var d := doc()
	if String(x.get("age_band", "")) == "child":
		return "child"
	var key := String(x.get("key", ""))
	if (d["trade_by_key"] as Dictionary).has(key):
		return String(d["trade_by_key"][key])
	var job := String(x.get("job", ""))
	if job == "":
		job = String(st.call(&"token", int((st.get(&"persons") as Dictionary)[id].role))).trim_prefix("role.")
	if job == "artisan":
		job = "blacksmith" if key.contains("forge") else "commoner"
	return String((d["trades"] as Dictionary).get(job, "commoner"))


static func _is_kid(ctx: Dictionary) -> bool:
	return String(((ctx["store"] as Object).get(&"extra") as Dictionary).get(int(ctx["npc"]), {}).get("age_band", "")) == "child"


## Both like the other well enough. What the hero feels nobody but the player knows: he has talked with them on another day already.
func _like_each_other(ctx: Dictionary) -> bool:
	var mem: Object = (ctx["svc"] as Object).call(&"memory", int(ctx["pid"]))
	return int((ctx["store"] as Object).call(&"opinion", int(ctx["npc"]), int(ctx["pid"]))) / 10 >= LIKED and bool(mem.call(&"met_before", int(ctx["npc"]), _their_day(ctx)))


## Whether they, or he, are promised to somebody else.
func _bound(ctx: Dictionary) -> bool:
	var st: Object = ctx["store"]
	var npc := int(ctx["npc"])
	var pid := int(ctx["pid"])
	for one: int in [npc, pid]:
		for r: Dictionary in st.call(&"relationships", one):
			if (int(r.bonds) & (PeopleEnums.B_SPOUSE | PeopleEnums.B_LOVER)) != 0 and int(r.to) != (pid if one == npc else npc):
				return true
	return false


# ------------------------------------------------------------------ what was asked and said

func _who(ctx: Dictionary) -> String:
	return "%s|%s" % [ctx.get("place", ""), ctx.get("key", "") if String(ctx.get("key", "")) != "" else str(ctx["npc"])]


## The journey's day (`now`, its minutes): the people of a place in the country keep no clock of their own.
static func _day(ctx: Dictionary) -> int:
	return floori(now_of(ctx) / 1440.0)


static func now_of(ctx: Dictionary) -> int:
	return int(ctx["now"]) if ctx.has("now") else int((ctx["store"] as Object).get(&"tick"))


## The day their own memory of talks is kept in.
static func _their_day(ctx: Dictionary) -> int:
	var st: Object = ctx["store"]
	return int(st.call(&"day_of", int(st.get(&"tick"))))


func _asked_key(ctx: Dictionary, ru: Dictionary) -> String:
	return "@%s" % ctx.get("place", "") if String(ru.get("once", "day")) == "place" else _who(ctx)


func _was_asked(ctx: Dictionary, id: String, ru: Dictionary) -> bool:
	return planted != "twice" and id != "topic:rumours" and int((_of(int(ctx["slot"]))["asked"].get(_asked_key(ctx, ru), {}) as Dictionary).get(id, -1)) == _day(ctx)


func _mark_asked(ctx: Dictionary, id: String, ru: Dictionary) -> void:
	if String(ru.get("once", "day")) == "stay" or (id == "topic:rumours" and bool((ctx["svc"] as Object).call(&"has_news", int(ctx["pid"]), int(ctx["npc"])))):      # (the news is asked for till it is told)
		return
	var asked: Dictionary = _of(int(ctx["slot"]))["asked"]
	var k := _asked_key(ctx, ru)
	var day := _day(ctx)
	(asked.get_or_add(k, {}) as Dictionary)[id] = day


func _met(ctx: Dictionary) -> void:
	if int(ctx["npc"]) <= 0:
		return
	heard(int(ctx["slot"]), "to %s and %s" % [_speaker(ctx), ctx.get("place_name", "")], "met", "", _day(ctx))


func _note_said(ctx: Dictionary, lines: Array) -> void:
	if int(ctx["npc"]) <= 0:
		return
	var slot := int(ctx["slot"])
	var day := _day(ctx)
	var me := _of(slot)
	if int(me["today"]) != day:                 # what was asked and said on another day is let go
		me["today"] = day
		for k: String in ["said", "asked"]:
			var all: Dictionary = me[k]
			for w: String in all.keys():
				all[w] = (all[w] as Dictionary).duplicate()
				for old: String in (all[w] as Dictionary).keys():
					if int(all[w][old]) != day and not old.begins_with(HIS):
						(all[w] as Dictionary).erase(old)
				if (all[w] as Dictionary).is_empty():
					all.erase(w)
	var said: Dictionary = me["said"].get_or_add(_who(ctx), {})
	said[GREETED] = day
	for l: Dictionary in lines:
		said[str(String(l.get("text", "")).hash())] = day
		heard(slot, String(l.get("text", "")), "told", _speaker(ctx), day)


## What stands in his journal he has read.
func _read_log(ctx: Dictionary) -> void:
	var ql: Object = ctx.get("log", null)
	if ql == null:
		return
	var me := _of(int(ctx["slot"]))
	for e: Dictionary in ql.call(&"get_entries", int(ctx["slot"]), "active"):
		var id := String(e.get("quest_id", ""))
		var text := "%s. %s" % [e.get("title", ""), " ".join(PackedStringArray(e.get("notes", [e.get("objective", "")])))]
		var h := text.hash()
		if int((me["log"] as Dictionary).get(id, 0)) != h:
			me["log"][id] = h
			heard(int(ctx["slot"]), text, "read", "", _day(ctx))


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func _of(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {"names": {}, "asked": {}, "said": {}, "kept": {}, "turn": {}, "log": {}, "tries": {}, "stood": {}, "lately": [], "seq": 0, "today": -1}
	return _slots[slot]


## What he tried to talk somebody into (TalkStakes).
func tries(slot: int) -> Dictionary:
	return _of(slot)["tries"]


func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)
	_now.erase(s)


## A save as JSON hands every number back as a float.
static func _ints(v: Variant) -> Variant:
	if v is float and v == floorf(v):
		return int(v)
	if v is Array:
		return (v as Array).map(_ints)
	if v is Dictionary:
		var o := {}
		for k: Variant in v:
			o[k] = _ints(v[k])
		return o
	return v


func to_dict(s: int = -1) -> Dictionary:
	if s < 0:
		return {}
	return {"schema_version": SCHEMA_VERSION}.merged(_of(s).duplicate(true))


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.talk_menu needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].talk_menu is not a Dictionary" % si}
	_slots.erase(si)
	_now.erase(si)
	var dd: Dictionary = d
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].talk_menu: bad schema" % si}
	var me := _of(si)
	for k: String in ["names", "asked", "said", "kept", "turn", "log", "tries", "stood"]:
		if dd.get(k) is Dictionary:
			me[k] = _ints(dd[k])
	if dd.get("lately") is Array:
		me["lately"] = _ints(dd["lately"])
	if dd.get("sets") is Array:
		me["sets"] = (dd["sets"] as Array).filter(func(x: Variant) -> bool: return x is Array)
	me["seq"] = int(dd.get("seq", 0))
	me["today"] = int(dd.get("today", -1))
	return {"ok": true, "error": ""}
