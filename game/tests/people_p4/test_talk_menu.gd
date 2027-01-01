extends SceneTree
## The talk's page (TalkMenu, docs in the file): what a player reads of all that a talk offers, with the real people of the town and of
## a settlement, meeting after meeting.
##   MU1  no page has more than six rows; the way out is the last of them; no row is there twice
##   MU2  no row names anybody he has not met, been told of or read of; two people asked about at most
##   MU3  no (Charm), (Bribe), (Threaten) about nothing; no small talk; a child is asked what a child knows
##   MU4  a question answered is gone for the day; nobody gives the same answer twice in a day
##   MU5  every row that does something (a bed, a lesson, a licence, the map, the stable, work) can still be reached
##   MU6  as a talk opens: a greeting and one thing more, or news and a word of their own; what is left is said another time
##   MU7  the way to a door: told by what one passes, and marked where the door is
##   MU8  the table knows every row
##   MU9  what he has heard and asked is the same after a save and a load; an old journey (nothing saved) opens
##   MU10 planted: without the rule the pages are what they were (MU1, MU2 red); strangers' names; an answer asked twice
##   MU14 a child speaks of the town in a child's words
##   MU15 another page shows only what is said now
##   MU13 in the country a question comes back the next day, and its answer is another
##   MU12 greetings are whole sentences, and none comes twice within eight
##   MU11 the Flagon's own room goes by the same rule
##   MU16 the first talk of a new journey, with each of the town: every name in every row was said to him, stands in his journal, or is
##        the town's or the speaker's own; and what is between people is asked only of what somebody told him
##   MU18 one who took over a person of the town: nobody speaks to him as to a stranger, and he can ask by name about his own at once
##   MU19 whoever speaks of another's trouble says first what is wrong, then where to go; planted: only the place
##   MU20 one past, one teacher: the resident of the tie names the one the first card names
##   MU22 a word of their own names what it is about (the fire, the town's cheese); five rows with long words stand whole on the page
##   MU17 work is asked for as people ask: what it is about, one row that asks, then the work itself with its days in plain words, taken
##        or not; no title read aloud, no brackets, never two rows for one errand
##   godot --headless --path game --script res://tests/people_p4/test_talk_menu.gd -- [out=PATH] [part=words|inn|town|country]

const LC := preload("res://tests/life/life_country.gd")
const KEYS := ["marta_quillfeather", "orin_forge", "maelis_coin", "vela_loom", "tessa_road", "wendel_marsh", "harl_tenpenny", "odile_vane", "ser_aldric", "torwald_reed", "rowan_ash", "edyth_barrow"]
const ACTS := ["flagon:room", "teach:", "school:ask", "tutor:ask", "raised:learn", "hunt:licence", "rumours:map", "rumours:tales", "maud:trade", "needs:", "hook:", "errand:ask", "stories:ask", "family:household"]

var _passed := 0
var _failed := 0
var c: RefCounted
var out: FileAccess = null
var bad := {}                # gate -> what was wrong, the first few
var met := 0
var pages := 0
var most := 0
var hellos: Array = []       # the plain greetings, in the order he heard them
var longest: Array = []      # the page with the most to read (for whoever draws the panel)


const TownTalk := preload("res://dialogue/town_talk.gd")
var raw := RegEx.create_from_string("\\b(situation|event|deed|role|job|fact)\\.[A-Za-z_]+")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _arg(k: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			return a.substr(k.length() + 1)
	return ""


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail).left(900)])


func _wrong(gid: String, what: Variant) -> void:
	var l: Array = bad.get_or_add(gid, [])
	if l.size() < 6:
		l.append(str(what).left(260))


func _gate(gid: String, what: String) -> void:
	_ok(gid, not bad.has(gid), what, bad.get(gid, ""))
	bad.erase(gid)


static func ids(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return String(r["id"]))


## One page as it stands: its rules.
func _judge(talk: ResidentTalk, who: String) -> void:
	var rows: Array = talk.last_response.get("page", [])
	if rows.is_empty() or bool(talk.last_response.get("closed", false)):
		return
	pages += 1
	most = maxi(most, rows.size())
	var words := said(talk.last_response) + rows.map(func(r: Dictionary) -> String: return "[%s]" % r["label"])
	if " ".join(PackedStringArray(words)).length() > " ".join(PackedStringArray(longest)).length() and who != "planted":
		longest = words
	for w: String in words:
		if raw.search(w) != null:
			_wrong("MU3", [who, "a name of the program's", w])
	var i := ids(rows)
	if rows.size() > 6 or not (i[-1] in ["farewell", "menu:back", "topic:menu", "family:back"]):
		_wrong("MU1", [who, i])
	for x: String in i:
		if i.count(x) > 1:
			_wrong("MU1", [who, "twice", x])
		if x in ["topic:people", "topic:smalltalk", "attitude:charm"] or (x.begins_with("attitude:") and not bool(talk._service().at_stake(talk._player_person(), talk.talking, x.trim_prefix("attitude:")))):
			_wrong("MU3", [who, x])
	var ctx := talk.menu_ctx()
	for r: Dictionary in rows:
		var cls := String(TalkMenu.rule(String(r["id"])).get("class", ""))
		if cls == "question" and not String(r["id"]).begins_with("menu:where"):
			var st := talk.menus().strangers_in(ctx, String(r["label"]))
			if not st.is_empty():
				_wrong("MU2", [who, r["label"], st])
	if i.filter(func(x: String) -> bool: return x.begins_with("people:")).size() > 2:
		_wrong("MU2", [who, i])
	if TalkMenu._is_kid(ctx):
		for x: String in i:
			if TalkMenu.rule(x).get("class", "") in ["question", "service", "stake", "heart", "house"] and not bool(TalkMenu.rule(x).get("kid", false)) and x != "menu:questions":
				_wrong("MU3", ["child", who, x])


func _write(d: Dictionary) -> void:
	if out != null:
		out.store_line(JSON.stringify(d))
		out.flush()


static func said(r: Dictionary) -> Array:
	return (r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"]))


## All rows that can be reached by turning pages alone, and the pages.
func _reach(talk: ResidentTalk, who: String) -> Dictionary:
	var seen := {}
	var todo: Array = [[]]
	var done := {}
	while not todo.is_empty() and done.size() < 24:
		var path: Array = todo.pop_front()
		talk.choose("menu:back")
		talk.choose("menu:back")
		for p: String in path:
			talk.choose(p)
		_judge(talk, who)
		for r: Dictionary in talk.last_response["page"]:
			var id := String(r["id"])
			seen[id] = String(r["label"])
			var turn := id in ["menu:questions", "menu:more", "menu:where"] or id.begins_with("menu:group:")
			var next := path + [id]
			if turn and not done.has(str(next)) and path.count("menu:more") < 4:
				done[str(next)] = true
				todo.append(next)
	talk.choose("menu:back")
	talk.choose("menu:back")
	return seen


## One meeting: every page judged, every question asked till none is left.
func _meet(talk: ResidentTalk, npc: int, who: String, day: int, heard: Dictionary) -> void:
	var r := talk.talk_to(npc)
	if r.is_empty() or bool(r.get("closed", false)):
		talk.close()
		return
	met += 1
	var rec := {"who": who, "day": day, "opens": said(r), "page": (r["page"] as Array).map(func(x: Dictionary) -> String: return String(x["label"])), "asked": []}
	var kinds: Array = (r["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["kind"]))
	_hello(r)
	var other := {}
	for k: String in kinds:
		if not (k in ["greet", "personal_tie", "remember"]):
			other["hook" if k == "request" else k] = true
	if other.size() > (2 if other.has("news") and other.has("place") and not kinds.has("greet") else 1) or kinds.count("greet") > 1:      # (or news and a word of their own, without a greeting)
		_wrong("MU6", [who, kinds])
	_judge(talk, who)
	var seen := _reach(talk, who)
	for o: Dictionary in r["menu"]:
		var id := String(o["id"])
		if ACTS.any(func(a: String) -> bool: return id.begins_with(a)) and not seen.has(id) and not (id == "stories:ask" and talk.menus()._was_asked(talk.menu_ctx(), id, {})):
			if seen.has("hook:ask") and id in ["hook:accept", "hook:later", "errand:ask"]:
				continue                         # (one errand at a time, and taken once it is told: MU17)
			_wrong("MU5", [who, id, seen.keys()])
	for guard in 30:
		if not talk.is_open():
			break
		if ids(talk.last_response["page"]).has("menu:questions"):
			talk.choose("menu:questions")
			_judge(talk, who)
		var q := ""
		for x: Dictionary in talk.last_response["page"]:
			var id := String(x["id"])
			var ru := TalkMenu.rule(id)
			if (String(ru.get("class", "")) == "question" and String(ru.get("once", "day")) != "stay" and not id.begins_with("menu:where")) or id.begins_with("people:"):
				q = id
				rec["asked"].append([x["label"]])
				break
		if q == "" and ids(talk.last_response["page"]).has("topic:menu"):
			talk.choose("topic:menu")                    # (a page of its own: back to the questions)
			continue
		if q == "":
			if ids(talk.last_response["page"]).has("menu:more") and guard < 20:
				talk.choose("menu:more")
				continue
			break
		var a := talk.choose(q)
		var text := " ".join(PackedStringArray(said(a)))
		rec["asked"][-1].append(text)
		var k := "%s|%d|%s" % [who, day, text]
		if heard.has(k) and text != "":
			_wrong("MU4", [who, q, heard[k], text])
		if text.strip_edges() == "" and talk.is_open():
			_wrong("MU4", [who, q, "no answer"])
		heard[k] = q
		if not q.begins_with("topic:rumours") and ids(talk.last_response.get("page", [])).has(q):
			_wrong("MU4", [who, q, "still there"])
		_judge(talk, who)
	_write(rec)
	talk.close()
	await process_frame


func _hello(r: Dictionary) -> void:
	for l: Dictionary in r.get("lines", []):
		if String(l["kind"]) == "greet" and not l.has("regard") and not bool(l.get("by_name", false)):
			hellos.append(String(l["text"]))


## What is wrong with the greetings: one of one or two words, or one heard again within the last eight.
func _judge_hellos() -> Array:
	var wrong: Array = []
	for i in hellos.size():
		if hellos.slice(maxi(i - 8, 0), i).has(hellos[i]):
			wrong.append(["again", hellos[i]])
		elif String(hellos[i]).split(" ", false).size() < 3 and not (TalkWords.doc()["again_today"]["any"] as Array).has(hellos[i]):
			wrong.append(["no sentence", hellos[i]])
	return wrong


func _run() -> void:
	if _arg("out") != "":
		out = FileAccess.open(_arg("out"), FileAccess.WRITE)
	var part := _arg("part")
	if part == "" or part == "words":
		await _subjects()
	if part == "" or part == "inn":
		await _inn()
	if part == "inn" or part == "words":
		print("TALK MENU: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed])
		quit(1 if _failed > 0 else 0)
		return
	LC.LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS            # the rooms a player has, not the shared drivers' old ones
	c = LC.new()
	if not await c.boot_seed(self, "talk_menu", 1, {}):
		_ok("MU1", false, "setup: a journey")
	if part != "country":
		await _town()
	if part != "town":
		await _country()
	_ok("MU8", TalkMenu.register(c.v.session).unknown.is_empty(), "the table knows every row", TalkMenu.register(c.v.session).unknown)
	_ok("MU8", TalkMenu.register(c.v.session).unranked.is_empty(), "every kind of line a talk opened with has its rank", TalkMenu.register(c.v.session).unranked)
	var ranks: Dictionary = TalkMenu.doc()["said_first"]["rank"]
	_ok("MU8", ["family", "remembrance", "horse", "keepsake", "villain_word", "place_word", "lives"].all(func(k: String) -> bool: return int(ranks.get(k, 50)) < int(ranks["voice"])), "what concerns him, his house or the dead goes before idle talk")
	print("TALK MENU: %s (%d checks, %d failed; %d talks, %d pages, %d rows at most)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed, met, pages, most])
	print("THE LONGEST PAGE: ", longest)
	await c.end("TALK MENU")
	quit(1 if _failed > 0 else 0)


## The Flagon's own room: everybody in it, their pages turned by the panel's own buttons.
func _inn() -> void:
	# The room behind the door, as journeys begun before the hall still have it; in the hall Marta is one of the town's people (part=town).
	var sc: Node = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.call(&"apply_session_config", {"via": "door", "interior": "sunken_flagon", "interior_minute": 1200, "interior_day_tick": 0, "local_place": "Belorgard"})
	root.add_child(sc)
	for _i in 60:
		await process_frame
	var n := 0
	var turned := 0
	var wrong: Array = []
	for id: int in sc.bubble.npcs:
		sc.panel.close()
		sc.call(&"talk_to", id)
		await process_frame
		for step in 3:
			var rows: Array = sc.panel.choice_buttons().map(func(b: Button) -> String: return String(b.get_meta(&"choice_id")))
			if rows.is_empty():
				break
			n += 1
			_write({"who": "inn %s" % sc.bubble.store.display_name(id), "day": 0, "opens": [sc.panel.speech_text()], "page": sc.panel.choice_buttons().map(func(b: Button) -> String: return b.text), "asked": []})
			if rows.size() > 6 or not (rows[-1] in ["farewell", "menu:back"]) or rows.has("attitude:charm") or rows.has("topic:smalltalk"):
				wrong.append([sc.bubble.store.display_name(id), rows])
			var next: String = ["menu:questions", "topic:self", "menu:back"][step]
			var at := rows.find(next)
			if at < 0:
				break
			sc.panel.choice_buttons()[at].pressed.emit()
			turned += 1
			await process_frame
	_ok("MU11", n >= 12 and turned >= 6 and wrong.is_empty(), "in the Flagon's room the same page", [n, turned, wrong])
	sc.queue_free()
	await process_frame
	await process_frame


func _town() -> void:
	var v: LivingValley = c.v
	var talk := ValleyTalk.of(v)
	var dl: ValleyDeeds = v.session.deeds
	dl.ensure()
	await c.pass_to_hour(10.0)
	var folk: Array = KEYS.map(func(k: String) -> Array: return [k, dl.person_by_key(k)])
	folk.append(["maud", talk.maud_person()])
	var seen := {}
	for a: ValleyResidents.Agent in talk._residents().agents:
		var kind := "%s/%s" % [a.person.get("role", ""), a.age]
		if dl.person_by_key(a.key) == 0 and int(seen.get(kind, 0)) < 1:
			var id := talk.enter(a)
			if id != 0:
				seen[kind] = 1
				folk.append([a.key + " " + kind, id])
	var heard := {}
	for n in 4:
		if n == 2:
			await c.pass_to_hour(9.0)
		for f: Array in folk:
			talk.talking_key = ""
			await _meet(talk, int(f[1]), String(f[0]), 0 if n < 2 else 1, heard)
	for g: Array in [["MU1", "six rows at most, the way out last (town)"], ["MU2", "nobody he has not heard of (town)"], ["MU3", "nothing about nothing (town)"],
			["MU4", "an answer once a day (town)"], ["MU5", "everything that does something is reached (town)"], ["MU6", "a greeting and one thing (town)"]]:
		_gate(g[0], g[1])
	_greeted("town")
	_ways(talk, dl.person_by_key("orin_forge"), "inn")
	hellos.clear()
	TalkWords.planted_glue = true
	for n in 2:
		await c.pass_to_hour(9.0)
		for f: Array in folk:
			talk.talking_key = ""
			_hello(talk.talk_to(int(f[1])))
			talk.close()
	TalkWords.planted_glue = false
	_ok("MU10", not _judge_hellos().is_empty(), "planted: the old greetings, and MU12 is red", _judge_hellos().slice(0, 4))
	var kids: Array = folk.filter(func(f: Array) -> bool: return String(f[0]).ends_with("/child"))
	var words: Array = []
	for f: Array in kids:
		for k in 6:
			var l := TownTalk.line(dl.store, talk._service().get(&"grammar"), int(f[1]), 0, "talk", 7919 * k + 1)
			if not l.is_empty():                             # (nothing to say is no fault)
				words.append(String(l["symbol"]))
	_ok("MU14", words.size() > 0 and words.all(func(w: String) -> bool: return w.begins_with("town.child.")), "a child speaks of the town in a child's words", [kids.size(), words.slice(0, 3)])
	var pn: Object = talk.panel
	talk.talking_key = ""
	talk.talk_to(dl.person_by_key("orin_forge"))
	talk.choose("menu:questions")
	var now_said: Array = said(talk.last_response)
	_ok("MU15", String(pn.call(&"speech_text")).split("\n").size() == now_said.size(), "on another page only what is said now stands there", [pn.call(&"speech_text"), now_said])
	talk.close()
	hellos.clear()
	await _strangers(talk, folk)
	await _of_the_town(talk, folk)
	_what_is_wrong(talk)
	_fresh(talk, dl)
	_one_teacher(talk)
	await _work(talk, dl)
	_saved(talk)
	_planted(talk, dl)


## MU21. A house on fire, a ruler dead, he himself out of the pond: said before anything they want; and idle talk does not cost him the greeting.
func _fresh(talk: ResidentTalk, dl: ValleyDeeds) -> void:
	var npc := dl.person_by_key("orin_forge")
	var got: Array = []
	for stale: bool in [false, true]:
		TalkMenu.planted_stale = stale
		talk.menus().from_dict(0, {})
		talk.talking_key = ""
		talk.talk_to(npc)
		talk.close()                       # (greeted today)
		talk.talking = npc
		var ctx := talk.menu_ctx()
		var long := "They say " + "a word and ".repeat(12) + "no more."
		var of := func(lines: Array) -> Array: return talk.menus()._first_words(ctx, lines).map(func(l: Dictionary) -> String: return String(l["kind"]) + ("!" if bool(l.get("fresh", false)) else ""))
		got.append([of.call([{"who": npc, "text": "Good day to you.", "kind": "greet"}, {"who": npc, "text": "I need a hand.", "kind": "hook"}, {"who": npc, "text": "The mill is on fire.", "kind": "place", "fresh": true}])])
		talk.menus()._of(int(ctx["slot"]))["kept"].clear()          # (what they wanted would be said now, in its turn)
		got[-1].append(of.call([{"who": npc, "text": "Good day to you.", "kind": "greet"}, {"who": npc, "text": long, "kind": "news"}]))
		talk.menus()._of(int(ctx["slot"]))["kept"].clear()
		got[-1].append(of.call([{"who": npc, "text": "I need a hand.", "kind": "hook"}, {"who": npc, "text": "We know who put the torch to it.", "kind": "town", "his": true}]))
		talk.menus()._of(int(ctx["slot"]))["kept"].clear()
		(talk.menus()._of(int(ctx["slot"]))["said"] as Dictionary).clear()           # (he has not yet been told by them what he did)
		for _twice in 2:
			got[-1].append(of.call([{"who": npc, "text": "The granary is on fire.", "kind": "town", "fresh": true}, {"who": npc, "text": "Since you put the torch to it, grain is dear.", "kind": "deed_consequence", "his": true}]))
			talk.menus()._of(int(ctx["slot"]))["kept"].clear()
	TalkMenu.planted_stale = false
	# He has risen here since they last spoke: that greeting is heard, whatever else they have to say; the day after it is a greeting like any.
	var rose: Array = []
	for lost: bool in [false, true]:
		TalkMenu.planted_standing = lost
		talk.menus().from_dict(0, {})
		var ctx := talk.menu_ctx()
		var need := "I need " + "a hand and ".repeat(14) + "a cart."
		var first := func(more: Dictionary) -> Array: return talk.menus()._first_words(ctx, [{"who": npc, "text": "Good day to you.", "kind": "greet"}.merged(more, true), {"who": npc, "text": need, "kind": "hook"}]).map(func(l: Dictionary) -> String: return String(l["kind"]) + String(l.get("regard", "")))
		rose.append([first.call({}), first.call({"text": "Warden, now.", "regard": "warden", "news": "warden"}), first.call({"text": "Warden.", "regard": "warden", "news": ""})])
	TalkMenu.planted_standing = false
	var put: Array = []
	for unasked: bool in [false, true]:
		TalkMenu.planted_unasked = unasked
		talk.menus().from_dict(0, {})
		var r := talk.menus().page(talk.menu_ctx(), {"speaker": "Orin", "lines": [{"who": npc, "text": "The mill is on fire.", "kind": "place", "fresh": true}, {"who": npc, "text": "Will you stand a shift for us?", "kind": "hook"}],
			"menu": [{"id": "regard:yes", "label": "Yes."}, {"id": "regard:no", "label": "No."}, {"id": "farewell", "label": "Goodbye."}]}, true)
		put.append([said(r).size(), (r["menu"] as Array).map(func(x: Dictionary) -> String: return String(x["id"]))])
	TalkMenu.planted_unasked = false
	var wish: Array = []                       # the same wish at his second visit that day: the row is enough
	for asks: bool in [false, true]:
		TalkMenu.planted_asks_again = asks
		talk.menus().from_dict(0, {})
		for _visit in 2:
			var r := talk.menus().page(talk.menu_ctx(), {"speaker": "Orin", "lines": [{"who": npc, "text": "Good day to you.", "kind": "greet"}, {"who": npc, "text": "Would you carry a word for me?", "kind": "hook"}],
				"menu": [{"id": "hook:ask", "label": "You wanted something of me."}, {"id": "farewell", "label": "Goodbye."}]}, true)
			wish.append([said(r).has("Would you carry a word for me?"), ids(r["menu"]).has("hook:ask"), said(r).size() > 0])
	for asks: bool in [false, true]:           # and so with one who has an errand for him
		TalkMenu.planted_asks_again = asks
		talk.menus().from_dict(0, {})
		for _visit in 2:
			var r := talk.menus().page(talk.menu_ctx(), {"speaker": "Orin", "lines": [{"who": npc, "text": "Good day to you.", "kind": "greet"}, {"who": npc, "text": "Can you ask a man for money?", "kind": "errand"}],
				"menu": [{"id": "errand:ask", "label": "What is it?"}, {"id": "farewell", "label": "Goodbye."}]}, true)
			wish.append([said(r).has("Can you ask a man for money?"), ids(r["menu"]).has("errand:ask"), said(r).size() > 0])
	TalkMenu.planted_asks_again = false
	var came: Array = []                       # what came of his errand, and their thanks for a gift, worded anew each time: three talks in one day, then one a day
	for always: bool in [false, true]:
		TalkMenu.planted_thanks = always
		for a_day: int in [0, 1]:
			talk.menus().from_dict(0, {})
			var at := []
			for visit in 3:
				var ctx := talk.menu_ctx()
				ctx["now"] = TalkMenu.now_of(ctx) + visit * a_day * 1440
				var lines: Array = [{"who": npc, "text": "Good day to you.", "kind": "greet"}, {"who": npc, "text": ["You gave when it mattered.", "People still speak of what you gave.", "You've been generous to us."][visit], "kind": "town", "his": true, "deed": "gave"}]
				if visit == 0:
					lines.append({"who": npc, "text": "You never said a word to Rowan about the oats. Take this grain.", "kind": "errand"})
				var heard := said(talk.menus().page(ctx, {"speaker": "Orin", "lines": lines, "menu": [{"id": "farewell", "label": "Goodbye."}]}, true))
				at.append("gift" if heard.any(func(t: String) -> bool: return t.contains("gave") or t.contains("generous")) else "errand" if heard.any(func(t: String) -> bool: return t.contains("oats")) else "")
			came.append(at)
	TalkMenu.planted_thanks = false
	_ok("MU21", came[0].slice(0, 2) == ["gift", "errand"] and came[1].slice(0, 2) == ["gift", "errand"], "thanked for a gift, he hears by the second talk what came of his errand, the same day or the next", came.slice(0, 2))
	talk.menus().from_dict(0, {})              # as the game gives it, the errand's word is his too: each of the two alone, both by the second talk
	var both: Array = []
	for visit in 2:
		var lines: Array = [{"who": npc, "text": "You gave when it mattered %d." % visit, "kind": "town", "his": true, "deed": "gave"}]
		if visit == 0:
			lines.append({"who": npc, "text": "You never said a word about the oats.", "kind": "errand", "his": true})
		both.append(said(talk.menus().page(talk.menu_ctx(), {"speaker": "Orin", "lines": lines, "menu": [{"id": "farewell", "label": "Goodbye."}]}, true)))
	_ok("MU21", both.all(func(x: Array) -> bool: return x.size() == 1) and both[0][0] != both[1][0] and str(both).contains("oats") and str(both).contains("gave"), "the gift and the errand, one at a time", both)
	_ok("MU21", not came[2].has("errand") and not came[3].has("errand"), "planted: the thanks go first every time, and it is never said", came.slice(2))
	var home: Array = []                       # the one he is wed to, with two matters, a bed, goods and something at stake beside: and as one who cannot stand him
	for behind: bool in [false, true]:
		TalkMenu.planted_house_behind = behind
		for asleep: bool in [false, true]:
			talk.menus().from_dict(0, {})
			var ctx := talk.menu_ctx()
			ctx["asleep"] = asleep
			home.append(ids(talk.menus().page(ctx, {"speaker": "Orin", "lines": [], "menu": [{"id": "hook:turn_in", "label": "It is done."}, {"id": "horse:x", "label": "About the horse."}, {"id": "flagon:room", "label": "A bed."},
				{"id": "stake:x", "label": "About the door."}, {"id": "stake:y", "label": "About the wall."}, {"id": "topic:rumours", "label": "What is new?"}, {"id": "topic:self", "label": "How are you?"}, {"id": "family:household", "label": "Our family."}, {"id": "farewell", "label": "Goodbye."}]}, true)["menu"]))
	TalkMenu.planted_house_behind = false
	_ok("MU21", home.slice(0, 2).all(func(m: Array) -> bool: return m.has("family:household") and m.size() <= TalkMenu.MOST) and not home[3].has("family:household"),
		"whoever is married finds his own house on the first page, also when nothing else is asked of them now; planted: gone with the rest", home)
	var tops: Array = []                       # a matter he put by stands first on the page, the same day, the day after, and when the book has been saved and read
	talk.menus().from_dict(0, {})
	for visit in 3:
		var ctx := talk.menu_ctx()
		ctx["now"] = TalkMenu.now_of(ctx) + maxi(visit - 1, 0) * 1440
		if visit == 2:
			talk.menus().from_dict(0, JSON.parse_string(JSON.stringify(talk.menus().to_dict(0))))
		tops.append(ids(talk.menus().page(ctx, {"speaker": "Orin", "lines": [{"who": npc, "text": "Would you carry a word for me?", "kind": "hook"}], "menu": [{"id": "topic:rumours", "label": "What is new?"}, {"id": "hook:turn_in", "label": "It is done."},
			{"id": "hook:ask", "label": "You wanted something of me."}, {"id": TalkScenes.KEPT + "x", "label": "About your boy."}, {"id": "farewell", "label": "Goodbye."}]}, true)["menu"])[0])
	_ok("MU21", tops.all(func(t: String) -> bool: return t == TalkScenes.KEPT + "x"), "a matter he put by is the first row whenever he comes", tops)
	talk.talking = 0
	talk.menus().from_dict(0, {})
	_ok("MU21", got[0][0].has("place!") and not got[0][0].has("hook") and got[0][1] == ["greet", "news"] and got[0][2] == ["town"] and got[0][3] == ["deed_consequence"] and got[0][4] == ["town!"], "what has just come over the place is said first; idle talk leaves the greeting its place", got[0])
	_ok("MU21", not got[1][0].has("place!") and got[1][1] != ["greet", "news"] and got[1][2] != ["town"], "planted: fresh news sinks", got[1])
	_ok("MU21", rose[0] == [["hook"], ["greetwarden"], ["hook"]] and rose[1][1] == ["hook"], "that he has risen here is said, and not lost where somebody has more to say; planted: lost", rose)
	_ok("MU21", wish == [[true, true, true], [false, true, true], [true, true, true], [true, true, true], [true, true, true], [false, true, true], [true, true, true], [true, true, true]], "what somebody wants is said once a day, and its row stays; planted: the same words each time he comes by", wish)
	_ok("MU21", put[0][0] == 2 and put[1][0] == 1 and (put[0][1] as Array).has("regard:no"), "yes and no never stand there without the question; planted: only the news is said", put)


## MU16. The names are gathered here from what stood on the panel, not from the menu's own book.
func _strangers(talk: ResidentTalk, folk: Array) -> void:
	var seen: Array = []
	var wrong := await _first_talks(talk, folk, seen)
	_ok("MU16", seen.size() >= 12 and wrong.is_empty(), "a new journey, the first talk with each of them: no name without a source", [seen.size(), wrong.slice(0, 6)])
	_write({"first_talks": seen})
	TalkMenu.planted = "names"
	for f: Array in folk:                    # (planted: what the menu would show had it no rule, with somebody asked about whom he never heard of)
		talk.menus()._of(0)["names"].clear()
	var bad_ones := await _first_talks(talk, folk, [])
	TalkMenu.planted = ""
	_ok("MU16", not bad_ones.is_empty(), "planted: strangers' names pass, and it is red", bad_ones.slice(0, 3))


func _first_talks(talk: ResidentTalk, folk: Array, seen: Array) -> Array:
	var wrong: Array = []
	var svc := talk._service()
	var pid := talk._player_person()
	for f: Array in folk:
		talk.close()
		talk.menus().from_dict(0, {})
		(svc.get(&"memories") as Dictionary).erase(pid)
		(svc.get(&"sessions") as Dictionary).clear()
		talk.talking_key = ""
		var r := talk.talk_to(int(f[1]))
		if r.is_empty() or bool(r.get("closed", false)):
			continue
		var ctx := talk.menu_ctx()
		var known: Array = TalkMenu.names_in("to %s and %s" % [TalkMenu._bare(String((ctx["store"] as Object).call(&"display_name", int(f[1])))), ctx.get("place_name", "")])
		for e: Dictionary in ((ctx["log"] as Object).call(&"get_entries", 0, "active") if ctx.get("log", null) != null else []):
			known.append_array(TalkMenu.names_in("%s. %s" % [e.get("title", ""), " ".join(PackedStringArray(e.get("notes", [e.get("objective", "")])))]))
		var told: Array = said(r)
		for t: String in told:
			known.append_array(TalkMenu.names_in(t))
		var rows: Array = []
		var reached := _reach(talk, "first")
		for id: String in reached:
			rows.append(reached[id])
			if id.begins_with("menu:where:"):
				continue                         # (a way to a door: what one passes, and the sign over it)
			for w: String in TalkMenu.names_in(String(reached[id])):
				if not known.has(w) and not TalkMenu._title(w):
					wrong.append([f[0], reached[id], w])
					break
			if id == "matters:folk" and not told.any(func(t: String) -> bool: return TalkMenu.names_in(String(reached[id])).all(func(w: String) -> bool: return TalkMenu.names_in(t).has(w))):
				wrong.append([f[0], reached[id], "nobody told him of it"])
		seen.append({"who": f[0], "said": told, "rows": rows})
		if not seen[-1]["said"].is_empty() and TalkMenu.planted == "":
			print("    first: ", seen[-1])
		talk.close()
		await process_frame
	return wrong


## MU18. The journey's own mark (KnownHere.apply), and Orin as his brother.
func _of_the_town(talk: ResidentTalk, folk: Array) -> void:
	var st: Object = talk._store()
	var pid := talk._player_person()
	var strange := RegEx.create_from_string("(?i)stranger|new face|new here|traveller|wanderer|outlander|don't know you|not from round|lost\\?")
	var orin := int(st.call(&"person_by_key", &"orin_forge"))
	var was: Dictionary = (st.get(&"rels") as Dictionary).duplicate(true)
	var results: Array = []
	for home: bool in [true, false]:
		if home:
			KnownHere.apply(st, pid, {"background": {"archetype": "adopt_notable", "adopt_person": 7, "station": "home", "sex": "m"}})
			st.call(&"nudge_rel", pid, orin, 400, 100, PeopleEnums.B_KIN)
			st.call(&"nudge_rel", orin, pid, 400, 100, PeopleEnums.B_KIN)
		else:
			(st.get(&"extra") as Dictionary)[pid].erase("known_here")
		var wrong: Array = []
		var asked := 0
		for f: Array in folk:
			talk.close()
			talk.menus().from_dict(0, {})
			(talk._service().get(&"memories") as Dictionary).erase(pid)
			talk.talking_key = ""
			var r := talk.talk_to(int(f[1]))
			for t: String in said(r):
				if strange.search(t) != null:
					wrong.append([f[0], t])
			var rows := _reach(talk, "home")
			if rows.has("menu:who") or rows.has("menu:where"):
				wrong.append([f[0], "asks like one who has just come"])
			asked += int(rows.has("people:%d" % orin))
			talk.close()
			await process_frame
		results.append([asked, wrong.size(), wrong.slice(0, 5)])
	# The rows of a first journey (who could teach me?): first for a newcomer, among the questions of one who has lived here all along.
	var ways: Array = []
	for how: Array in [[true, ""], [true, "beginner"], [false, ""]]:
		if how[0]:
			KnownHere.apply(st, pid, {"background": {"archetype": "adopt_notable", "adopt_person": 7, "station": "rule", "sex": "f"}})
		else:
			(st.get(&"extra") as Dictionary)[pid].erase("known_here")
		TalkMenu.planted = how[1]
		talk.close()
		talk.menus().from_dict(0, {})
		talk.talk_to(orin)
		var page: Dictionary = talk.menus().page(talk.menu_ctx(), {"speaker": "Orin", "lines": [], "menu": [{"id": "scene:keep:ways_marta", "label": "Who here could teach me something?"},
			{"id": "scene:keep:wilkin_marta", "label": "About your boy."}, {"id": "topic:self", "label": "What do you do here?"}, {"id": "farewell", "label": "Goodbye."}]}, true)
		ways.append(ids(page["menu"]))
		talk.close()
	TalkMenu.planted = ""
	_ok("MU18", not (ways[0] as Array).has("scene:keep:ways_marta") and (ways[0] as Array).has("menu:questions") and (ways[0] as Array).has("scene:keep:wilkin_marta") and (ways[2] as Array).has("scene:keep:ways_marta"),
		"who took over a life has a beginner's row among his questions, a newcomer has it first", ways)
	_ok("MU18", (ways[1] as Array).has("scene:keep:ways_marta"), "planted: the beginner's row stands on his first page", ways[1])
	st.set(&"rels", was)
	_ok("MU18", results[0][0] >= 3 and results[0][1] == 0, "one of the town: known to all, and asks by name about his brother from the first moment", results[0])
	_ok("MU18", results[1][1] > 0, "planted: without the mark he is a stranger to them", results[1])


## MU19. Every kind of trouble of the Chronicle, every story's notice, every job below; and the board as it hangs now.
func _what_is_wrong(talk: ValleyTalk) -> void:
	var bare: Array = []
	for d: Dictionary in DataRoot.load_json("quests/situation_kinds.json")["kinds"]:
		var k := String(d["id"])
		for q: Dictionary in [{"quest_id": "q", "situation_kind": k}, {"quest_id": "q2", "situation_kind": k, "giver_name": "Orin Forge", "subject_names": ["Wat Reed"], "good_name": "salt", "origin_name": "Halafell", "settlement_name": "Belorgard"}]:
			var t := ValleyQuestBoard.matter_of(q, "")
			if t == "" or t.contains("{") or not t.ends_with("."):
				bare.append([k, t])
	for f: String in ["beams", "count", "drum", "halls", "petition"]:
		if String(DataRoot.load_json("stories/lines/%s.json" % f)["lead"]["notice"].get("matter", "")) == "":
			bare.append(f)
	for j: Dictionary in ThemeData.table("quests/ways_down.json")["jobs"]:
		if String((j["notice"] as Dictionary).get("matter", "")) == "":
			bare.append(j["id"])
	var npc: int = c.v.session.deeds.person_by_key("torwald_reed")
	var told: Array = []
	var planted := 0
	for n: Dictionary in ValleyOrientation.of(c.v)._session().quest_board.notices(c.v.local_slot):
		if String(n["source"]) == ValleyHamlets.NAME:            # (its aim says why itself)
			continue
		var m := String(n.get("matter", ""))
		talk._offer[npc] = n
		var said_now := String((talk._hook_terms(npc)["lines"] as Array)[0]["text"])
		told.append(said_now)
		if m == "" or not said_now.begins_with(TalkMenu.spoken(m)):
			bare.append([n["quest_id"], said_now])
		n["matter"] = ""
		planted += int(not String((talk._hook_terms(npc)["lines"] as Array)[0]["text"]).begins_with(TalkMenu.spoken(m)))
		talk._offer.erase(npc)
	for t: String in told:
		print("    ", t)
	_ok("MU19", bare.is_empty() and not told.is_empty() and planted == told.size(), "what is wrong comes first, for every kind of trouble; planted: without it only the way there is left", [told.size(), planted, bare.slice(0, 6)])


## MU22. A word of their own names what it is about, and a page with long rows uses the height it has.
func _subjects() -> void:
	var mute: Array = []
	var pr: Array = (DataRoot.load_json("themes/fantasy/towns/prides.json") as Dictionary)["prides"]
	var d: Dictionary = TalkMenu.doc()["subject"]
	var n := 0
	for glue: bool in [false, true]:
		TalkWords.planted_glue = glue
		var left := 0
		for row: Dictionary in SettlementVoice.doc()["rows"]:
			if not row.has("matter") or not d.has(String(row["matter"])):
				continue
			for kid: bool in [false, true]:
				var got := TalkWords.with_subject({"text": row["t"], "matter": row["matter"]}, kid, n)
				n += 1
				var names := RegEx.create_from_string("(?i)" + String(d[row["matter"]]["names"]))
				left += int(names.search(got) == null and not (d[row["matter"]]["say"] as Array).any(func(s: String) -> bool: return got.begins_with(s)) and not (d[row["matter"]]["kid"] as Array).any(func(s: String) -> bool: return got.begins_with(s)))
		for p: Dictionary in pr:
			for row: Dictionary in p["say"]:
				var got := TalkWords.with_subject({"text": String(row["t"]).replace("{town}", "Ham"), "known": p.get("ours", p["known"])}, (row["who"] as Array).has("child"), n)
				n += 1
				left += int(not got.contains(String(p.get("ours", p["known"])).trim_prefix("its ")) or got.contains("{"))
		mute.append(left)
	TalkWords.planted_glue = false
	# A sentence that begins with "it", "that", "he", "they" or "I was" needs something said before it, unless it names the thing itself: these do, each
	# of them read. A new one that is not here is red until somebody has read it.
	var opens := RegEx.create_from_string(TalkWords.OPENS)
	var itself := ["It smells best outside {shop}", "It's nearly dark", "They want a hand at {shop}", "I was born at {home}", "It's quiet.", "They're counting heads for the tax", "They pay better for {goods}", "They're biting", "They work me at {work}",
		"They say you could row", "They struck ore here", "It's {you}", "That's the horse you bought", "It's been {ago} and I still count", "They never found who was at {what}", "They're looking for somebody", "They're after a thief", "I was asked my business",
		"It's you!", "They've a chain in {near}", "That red of {near}'s", "They've a cheese in {near}", "They had a thief in {near}", "That's OUR post", "They listen to a goat", "It's the war.",
		"It was you.", "They found {what} at first light", "They had {beast} among"]
	var loose: Array = []
	for glue: bool in [false, true]:
		TalkWords.planted_glue = glue
		var all: Array = (SettlementVoice.doc()["rows"] as Array) + (SettlementVoice.doc()["remember"] as Array)
		for p: Dictionary in pr:
			all = all + (p["say"] as Array).map(func(r: Dictionary) -> Dictionary: return {"t": r["t"], "known": p["known"]}) + (p["near"] as Array).map(func(s: String) -> Dictionary: return {"t": s})
		loose.append(all.map(func(r: Dictionary) -> String: return TalkWords.with_subject({"text": r["t"], "matter": r.get("matter", ""), "known": r.get("known", "")}, false, 0)).filter(func(s: String) -> bool: return opens.search(s) != null and not itself.any(func(x: String) -> bool: return s.begins_with(x))))
	TalkWords.planted_glue = false
	_ok("MU22", loose[0].is_empty() and loose[1].size() > 15, "no gossip begins with a word for a thing nobody has named; planted: without the rule it does", [loose[0], loose[1].size()])
	_ok("MU22", n > 200 and mute[0] == 0 and mute[1] > 80, "a stranger is told what a word of their own is about; planted: without the rule he is not", [n, mute])
	var p2 := DialoguePanel.new()
	root.add_child(p2)
	p2.sits_low = true
	p2.show_response({"npc": 5, "player": p2.player_id, "speaker": "Orin", "lines": [{"who": 5, "text": "Not a day ago you walked off with my purse.", "kind": "deed"}], "menu": [
		{"id": "a", "label": "You wanted something of me."}, {"id": "b", "label": "Pay him to forget what you took from him (59 coppers) [even: it's a good deal of money]"},
		{"id": "c", "label": "Make him afraid to speak of what you took from him [even: he isn't easily frightened]"}, {"id": "d", "label": "I have some questions."}, {"id": "farewell", "label": "Goodbye."}]})
	for _i in 4:
		await process_frame
	var more: Label = p2.get(&"_more")
	var btns := p2.choice_buttons()
	var list: Control = p2.get(&"_choices")
	_ok("MU22", btns.size() == 5 and not more.visible, "five rows, two of them long, stand whole on the first page that is shown", [btns.size(), more.visible, list.size, (p2.get(&"_choice_scroll") as Control).size])
	var cols: Array = []
	for plant: bool in [false, true]:             # six short questions: one under the other, as they fit
		DialoguePanel.planted_two_columns = plant
		p2.show_response({"npc": 5, "player": p2.player_id, "speaker": "Orin", "lines": [{"who": 5, "text": "Ask, then."}], "menu": ["What's the news?", "Is there any work?", "How do I find the smith?", "Who is Wilkin?", "What's this town like?"].map(
			func(s: String) -> Dictionary: return {"id": s, "label": s}) + [{"id": "farewell", "label": "Goodbye."}]})
		for _i in 4:
			await process_frame
		cols.append([p2.choice_buttons().size(), (p2.get(&"_choices") as Control).get(&"columns"), more.visible])
	DialoguePanel.planted_two_columns = false
	_ok("MU22", cols == [[6, 1, false], [6, 2, false]], "six questions that fit stand in one column; planted: two", cols)
	p2.show_response({"npc": 5, "player": p2.player_id, "speaker": "Orin", "lines": [{"who": 5, "text": "Not a day ago you walked off with my purse."}], "menu": [
		{"id": "a", "label": "You wanted something of me."}, {"id": "b", "label": "Pay him to forget what you took from him (59 coppers) [even: it's a good deal of money]"},
		{"id": "c", "label": "Make him afraid to speak of what you took from him [even: he isn't easily frightened]"}, {"id": "d", "label": "I have some questions."}, {"id": "farewell", "label": "Goodbye."}]})
	p2.text_scale = 1.75                         # the largest letters: longer than its column, and the keys reach every row
	p2.call(&"_fit")
	for _i in 4:
		await process_frame
	var sc: ScrollContainer = p2.get(&"_choice_scroll")
	var hid: Array = []
	for b2: Button in p2.choice_buttons():
		b2.grab_focus()
		for _i in 3:
			await process_frame
		if not sc.get_global_rect().grow(1.5).encloses(b2.get_global_rect()):
			hid.append([b2.text.left(20), b2.get_global_rect(), sc.get_global_rect()])
	_ok("MU22", more.visible and hid.is_empty(), "with the largest letters the list is longer than its column, and the keys bring every row whole into it", [more.visible, more.text, hid])
	p2.queue_free()


## MU20.
func _one_teacher(talk: ValleyTalk) -> void:
	var o := ValleyOpening.of(c.v)
	var st: Object = talk._store()
	var npc: int = c.v.session.deeds.person_by_key("edyth_barrow")
	var journey: Dictionary = c.v.session.journey
	var was: Variant = journey.get("opening")
	var said_so := {}
	for kind: String in ["mentor", "kin", "debt_owed", "debt_due", "rival", "heirloom"]:
		for who: String in ["Delia of Osiagard", String(st.call(&"display_name", npc))]:
			journey["opening"] = {"kind": kind, "partner_name": who}
			var r := o._beside({"npc": npc, "personal_tie": {"kind": kind, "partner": npc}, "lines": [{"who": npc, "kind": "personal_tie", "text": "I taught you once."}]})
			said_so[kind + "|" + who.get_slice(" ", 0)] = String(r["lines"][0]["text"])
	if was == null:
		journey.erase("opening")
	else:
		journey["opening"] = was
	var good := said_so.keys().all(func(k: String) -> bool: return said_so[k].contains("Delia") if k.ends_with("|Delia") else said_so[k] == "I taught you once.")
	_ok("MU20", good, "whoever knows him beside the one of his card names that one, and claims nothing of theirs", said_so)


## MU17.
func _work(talk: ResidentTalk, dl: ValleyDeeds) -> void:
	var asked := 0
	var wrong: Array = []
	var words: Array = []
	for k: String in KEYS:
		talk.close()
		talk.talking_key = ""
		var r := talk.talk_to(dl.person_by_key(k))
		if r.is_empty() or not ids(r["menu"]).has("hook:ask"):
			continue
		asked += 1
		var on: Array = ids(r["page"])
		var first: Array = said(r)
		if on.has("hook:accept") or on.has("errand:ask") or on.has("hook:later") or not on.has("hook:ask"):
			wrong.append([k, on])
		r = talk.choose("hook:ask")
		var terms: Array = said(r)
		words.append([k, first, terms])
		if ids(r["page"]) != ["hook:accept", "hook:later", "farewell"]:
			wrong.append([k, ids(r["page"])])
		for t: String in first + terms:
			if t.contains("(") or t.contains("\"") or RegEx.create_from_string("[0-9]").search(t) != null or t.contains("days to do it in") or t.contains("{"):
				wrong.append([k, t])
		if terms.size() != 1 or terms[0].length() < 30:
			wrong.append([k, terms])
		r = talk.choose("hook:later")
		if ids(r["menu"]).has("errand:ask") and not ids(r["page"]).has("errand:ask"):
			wrong.append([k, "the other errand is out of reach", ids(r["page"])])
		if ids(r["page"]).has("hook:ask") or ids(r["page"]).has("hook:accept") or said(r) == []:
			wrong.append([k, "later", ids(r["page"])])
	talk.close()
	_ok("MU17", asked >= 3 and wrong.is_empty(), "work is asked for in two steps and in plain words", [asked, wrong.slice(0, 5)])
	_write({"work": words})
	for w: Array in words:
		print("    ", w)
	await process_frame


func _greeted(where: String) -> void:
	var all := {}
	for h: String in hellos:
		all[h] = true
	_ok("MU12", hellos.size() > 5 and _judge_hellos().is_empty(), "greetings are sentences, and none comes twice within eight (%s)" % where, [hellos.size(), all.size(), _judge_hellos().slice(0, 5)])


func _country() -> void:
	var talk := SettlementTalk.of(c.v)
	var heard := {}
	for rc: Dictionary in SettlementServices.design_of(c.v).settlement_recs.slice(0, 2):
		await c.pass_to_hour(10.0)
		await c.into(rc)
		talk = SettlementTalk.of(c.v)
		var by := {}
		for t: SettlementCrowd.Town in talk.crowd().towns:
			if String(t.rec["id"]) == String(rc["id"]):
				for a: SettlementCrowd.Agent in t.agents:
					by.get_or_add("%s/%s" % [a.r.get("role", ""), a.age], a.key)
		for n in 2:
			for k: String in by:
				var id := talk._person_for({"key": by[k]})
				if id == 0:
					continue
				talk.talking_key = by[k]
				await _meet(talk, id, "%s %s" % [by[k], k], n * 0, heard)
		_ways(talk, talk._person_for({"key": by.values()[0]}), "", by.values()[0])
	_greeted("country")
	var one := ""
	for a: SettlementCrowd.Agent in talk.crowd().drawn_agents():
		if one == "" and a.age == "adult" and not talk._asleep(a.key) and talk._person_for({"key": a.key}) != 0:
			one = a.key
	var asked := [one]
	for n in 2:
		talk.talking_key = one
		talk.talk_to(talk._person_for({"key": one}))
		asked.append(_reach(talk, "country").has("topic:self"))
		talk.choose("topic:self")
		asked.append_array(said(talk.last_response))
		asked.append(_reach(talk, "country").has("topic:self"))
		talk.close()
		if n == 0:
			await c.pass_to_hour(9.0)
	_ok("MU13", asked.size() == 7 and asked[1] and not asked[3] and asked[4] and asked[2] != asked[5], "in the country too: asked today, asked again tomorrow, and it is another answer", asked)
	for g: Array in [["MU1", "six rows at most (country)"], ["MU2", "nobody he has not heard of (country)"], ["MU3", "nothing about nothing (country)"],
			["MU4", "an answer once a day (country)"], ["MU5", "everything that does something is reached (country)"], ["MU6", "a greeting and one thing (country)"]]:
		_gate(g[0], g[1])


func _ways(talk: ResidentTalk, npc: int, want: String, key := "") -> void:
	if key != "":
		talk.talking_key = key
	talk.talk_to(npc)
	var ctx := talk.menu_ctx()
	var to := TalkWays.places(ctx)
	if to.is_empty():
		_ok("MU7", key != "", "nowhere to go here", talk._place_id())
		talk.close()
		return
	var k: String = want if want != "" else to.keys()[0]
	var a := talk.choose("menu:where:" + k)
	var pins: Array = MapKnowledge.of(c.v.session).slot(0)["pins"]
	var at: Vector2 = to[k]["at"]
	var right: bool = not pins.is_empty() and Vector2(float(pins[-1]["pos"][0]), float(pins[-1]["pos"][1])).distance_to(at) < 1.5
	_ok("MU7", right and not said(a).is_empty() and not String(said(a)[0]).contains("{"), "the way to the %s, and the mark at its door" % k, [said(a), pins.size()])
	TalkWays.planted = true
	talk.choose("menu:where:" + k)
	pins = MapKnowledge.of(c.v.session).slot(0)["pins"]
	_ok("MU10", Vector2(float(pins[-1]["pos"][0]), float(pins[-1]["pos"][1])).distance_to(at) > 1.5 or at.distance_to(Vector2(c.v.player_actor.global_position.x, c.v.player_actor.global_position.z)) < 2.0, "planted: the mark elsewhere is seen", pins[-1])
	TalkWays.planted = false
	talk.close()


func _saved(talk: ResidentTalk) -> void:
	var tm := talk.menus()
	var d: Dictionary = JSON.parse_string(JSON.stringify(tm.to_dict(0)))
	var other := TalkMenu.new()
	var r := other.from_dict(0, d)
	_ok("MU9", bool(r["ok"]) and JSON.stringify(other.to_dict(0)) == JSON.stringify(tm.to_dict(0)) and not (d["names"] as Dictionary).is_empty(), "saved and loaded: the same names, the same asked", [(d["names"] as Dictionary).size(), JSON.stringify(d).length()])
	_ok("MU9", bool(TalkMenu.new().from_dict(0, {})["ok"]), "an old journey has nothing of it, and opens")


func _planted(talk: ResidentTalk, dl: ValleyDeeds) -> void:
	var plain := 0                       # one with no scene of a story running: there the scene's rows stand alone, planted or not
	for k: String in KEYS:
		var id := dl.person_by_key(k)
		if plain == 0 and id != 0 and not (talk.talk_to(id).get("page", []) as Array).any(func(r: Dictionary) -> bool: return String(r["id"]).begins_with("scene:")):
			plain = id
		talk.close()
	bad.clear()
	TalkMenu.planted = "all"
	talk.talk_to(plain)
	_judge(talk, "planted")
	_ok("MU10", bad.has("MU1") and bad.has("MU3"), "planted: no rule, and MU1 and MU3 are red", bad.keys())
	talk.close()
	bad.clear()
	TalkMenu.planted = "twice"
	talk.talk_to(plain)
	talk.choose("topic:self")
	var again := _reach(talk, "planted")
	_ok("MU10", again.has("topic:self"), "planted: a question answered stands there again", again.keys())
	talk.close()
	TalkMenu.planted = ""
	bad.clear()
