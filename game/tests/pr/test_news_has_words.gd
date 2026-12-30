extends SceneTree
## Cloud PR gate (the blind reading of six worlds, 2026-12-23: "Something bad happened. What, I couldn't tell you", in every
## world, for ever): news is told in words of its own, or not at all.
##   NW1  every kind of event the people take in as news is told, over forty tellings, in a line written for it
##   NW2  a caravan that never came in is told as one (its kind is renamed on the way to the talk)
##   NW3  in the speaker's own town it happened "here"; elsewhere the place is named
##   NW4  nobody says "poor souls" to a feast or a peace; to a famine they may
##   NW5  PLANTED: a kind nobody has words for would be told as "something happened", and is not taken in
##   NW6  a caravan on its way home is not told as "of X bound for X, near X"
##   NW7  what he did for somebody whose notice he took is told with that one's name, for every kind and every end; PLANTED: without
##        the name the town says he accused the tavern
##   godot --headless --path game --script res://tests/pr/test_news_has_words.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const People := preload("res://people/valley_people.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")

var st: Object
var gr: Object
var who := 0


func _initialize() -> void:
	_go.call_deferred()


## Forty tellings of an event of `kind` at `place` (0: the town of the speakers).
func _told(kind: StringName, place := 0) -> Array:
	var ev: int = st.emit_event(kind, [], place if place != 0 else int(st.settlement_id), 65536, &"prophet" if kind == &"InjectorStarted" else &"chronicle")
	st.add_info(who, ev, 1, 190, 0, 0, 100)
	var row := {}
	for r: Dictionary in st.info_of(who):
		if int(r.event) == ev:
			row = r
	var c: Dictionary = Ctx.world(st, {})
	c.speaker = Ctx.speaker(st, who)
	c.fact = Ctx.fact(st, who, row, 0, gr)
	var out := []
	for i in 40:
		out.append(String(gr.realise("rumour.line", c, 100 + i, {"transforms": false})))
	return out


func _wordless(lines: Array) -> bool:
	return lines.any(func(l: String) -> bool: return l.to_lower().contains("something bad happened") or l.to_lower().contains("something happened"))


func _go() -> void:
	await process_frame
	var u = U.new("news_has_words")
	st = People.build(7, 1440 * 400, {})
	gr = Svc.new(st).grammar
	for id: int in st.persons.keys():
		if who == 0 and String(st.token(int(st.persons[id].get("role", 0)))).begins_with("role."):
			who = id
	var bad := []
	var n := 0
	for k: StringName in E.EVENT_KINDS:
		if k in ValleyDeeds.NEWS_SKIP or not gr.names_kind("rumour.body", "event.%s" % k):
			continue
		n += 1
		if _wordless(_told(k)):
			bad.append(k)
	u.check(n >= 20 and bad.is_empty(), "NW1 every kind of news has words of its own", [n, bad])
	var lost := _told(&"CaravanLost")
	u.check(not _wordless(lost) and lost.any(func(l: String) -> bool: return l.contains("caravan") or l.contains("carts") or l.contains("wagon")), "NW2 a caravan lost is told as one", lost.slice(0, 2))
	var far := 0
	for pid: int in st.places.keys():
		if far == 0 and pid != int(st.settlement_id) and String(st.places[pid].get("name", "")) != "":
			far = pid
	var here := _told(&"Drought")
	var there := _told(&"Drought", far)
	var name_far := String(st.places[far].get("name", ""))
	u.check(here.all(func(l: String) -> bool: return l.contains(" here")) and there.all(func(l: String) -> bool: return l.contains(name_far)), "NW3 here is here, there is named", [here[0], there[0]])
	var sour := func(l: String) -> bool: return l.contains("Poor souls") or l.contains("Serves them right") or l.contains("Gods help us")
	var famine := []
	for id: int in st.persons.keys():
		who = id
		famine.append_array(_told(&"Famine"))
		if (_told(&"Feast") + _told(&"Peace")).any(sour):
			bad.append(id)
	u.check(bad.is_empty() and famine.any(sour), "NW4 nobody pities a feast", bad)
	u.check(not gr.names_kind("rumour.body", "event.GuildSchism") and _wordless(_told(&"GuildSchism")), "NW5 planted: a kind without words says only that something happened")
	_homeward(u)
	_whom(u)
	quit(u.finish())


func _homeward(u: Object) -> void:
	var line := "DELAY     a caravan of Elorthas bound for %s is held up near %s by mud: 1 day late"
	var home := PeopleTies.news_words(line % ["Elorthas", "Elorthas"])
	var out := PeopleTies.news_words(line % ["Draegard", "Draegard"])
	u.check(home.count("Elorthas") == 1 and home.contains("on its way home") and out.contains("of Elorthas bound for Draegard"), "NW6 a caravan going home says so", [home, out])


func _whom(u: Object) -> void:
	var nobody := []
	var kinds: Dictionary = PleaBook.data()["kinds"]
	for scene: String in kinds:
		var people := {}
		for role: String in kinds[scene]["people"]:
			people[role] = {"name": "Name of %s" % role}
		for end: String in kinds[scene]["ends"]:
			if ValleyPleas._whom({"scene": scene, "people": people}, kinds[scene]["ends"][end]) == "":
				nobody.append(scene + "/" + end)
	u.check(kinds.size() >= 8 and nobody.is_empty(), "NW7 every end is about somebody", nobody)
	var dl := ValleyDeeds.new()
	dl.ensure()
	st = dl.store
	gr = dl.dialogue.grammar
	var hero := int(dl.join_slot(0))
	var other := 0
	for id: int in st.persons.keys():
		if other == 0 and id != hero and String(st.token(int(st.persons[id].get("role", 0)))).begins_with("role."):
			other = id
	var told := func(whom: String) -> Array:
		var rec: Dictionary = dl.record(0, &"Accuse", {"subkind": "plea", "whom": whom})
		st.add_info(other, int(rec["event"]), 1, 190, 0, 0, 100)
		var c: Dictionary = Ctx.build(st, other, hero, dl.dialogue.memory(hero))
		var row: Dictionary = st.info_row(other, int(rec["event"]))
		return [String(Ctx.fact(st, other, row, hero, gr).get("target", "")), String(dl.dialogue.deed_line(hero, other, row, c))]
	var with: Array = told.call("Osric Vane")
	var without: Array = told.call("")
	var kept: Dictionary = st.names.duplicate(true)
	u.check(String(with[0]) == "Osric Vane" and String(with[1]).contains("Osric") and kept.values().any(func(x: Dictionary) -> bool: return x.get("name", "") == "Osric Vane"), "NW7 the town names whom he spoke against", with)
	u.check(String(without[0]) != "" and not String(without[0]).contains("Osric") and st.places.values().any(func(x: Dictionary) -> bool: return String(x.get("name", "")) == String(without[0])), "NW7 planted: without a name he is said to have accused a house", without)
