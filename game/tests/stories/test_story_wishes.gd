extends SceneTree
## Cloud PR gate: things worth wanting (StoryWishes), in the walked valley from New Journey by its buttons.
##   SY01 on his first two days nobody speaks of any, whatever he has in his purse; nor of what he can't pay
##   SY02 then one at most a day, two days apart, by somebody with a name, with the price and the place; each once and never again
##   SY03 INTERFACE's shape: {id, title, price, who, told_tick, where, sid, pos, lacks, had}; reading it changes nothing
##   SY04 bought it says so (a house by its deed), and what is bought before is never told
##   SY05 laid aside it is gone, and not told again; all of it through a save
##   SY06 a seat is not sold: price 0, and what he lacks in one sentence
##   SY07 a story that is over says who has a word for him, and where; the row of one begun for a cause says why
##   SY08 PLANTED: without the note that it was told the same wish comes again; 0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/stories/test_story_wishes.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const SP := preload("res://tests/stories/story_play_lib.gd")
const KEYS := ["id", "title", "price", "who", "told_tick", "where", "sid", "pos", "lacks", "had"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var u: Object = U.new("story_wishes")
	var p: Variant = SP.new(self, "story_wishes")
	if not await p.boot(1, "", KEY_1, true, "old_empire"):
		u.check(false, "SY00 New Journey by its buttons")
		quit(u.finish())
		return
	await p.idle(3.0)
	var v: LivingValley = p.v
	var s: Object = v.session
	var e := StoryEngine.of(s)
	var mn := ValleyManor.of(s)
	var slot: int = v.local_slot
	mn.purse_move(slot, 1500 - mn.purse_of(slot))
	var first := StoryWishes.poll(v)
	# he has been here for eight days: the quiet is over, and nothing of a story is on today
	e.slots[slot]["born"] = e.day - 8
	e.slots[slot]["asked"] = true
	for lid: String in e.runs(slot).keys():
		e.runs(slot).erase(lid)
	e.slots[slot]["lead"] = ""
	mn.purse_move(slot, 3 - mn.purse_of(slot))
	var poor := StoryWishes.poll(v)
	u.check(first == "" and poor == "" and StoryWishes.wishes(s, slot).is_empty(), "SY01 not on the first days, and not what he can't pay", [first, poor])
	mn.purse_move(slot, 1500 - mn.purse_of(slot))
	var d0 := e.day
	var told: Array = []
	for k in 24:
		e.day = d0 + k
		e.now_min = e.day * StoryEngine.TICKS_PER_DAY + 600
		var t := StoryWishes.poll(v)
		if t != "":
			told.append([k, t])
		if StoryWishes.poll(v) != "":
			told.append([k, "twice a day"])
	var ids: Array = told.map(func(x: Array) -> String: return x[1])
	var gaps := range(1, told.size()).all(func(i: int) -> bool: return int(told[i][0]) - int(told[i - 1][0]) >= StoryWishes.GAP_DAYS)
	var w := StoryWishes.wishes(s, slot)
	u.check(ids.size() >= 4 and "house" in ids and "plot" in ids and "horse" in ids and "holding" in ids and gaps and ids.all(func(x: String) -> bool: return ids.count(x) == 1)
		and w.all(func(r: Dictionary) -> bool: return String(r["who"]) != "" and String(r["where"]) != "" and not (String(r["title"]) + String(r["where"])).contains("{") and not String(r["title"]).contains("wishes.")), "SY02 one after another, each once, by somebody with a name", [told, w])
	var before := str(e.to_dict(slot))
	var shape := w.all(func(r: Dictionary) -> bool: return r.keys() == KEYS and r["price"] is int and r["told_tick"] is int and r["sid"] == "valley" and (r["pos"] == null or (r["pos"] as Vector3).is_finite()))
	u.check(shape and str(e.to_dict(slot)) == before and w.filter(func(r: Dictionary) -> bool: return r["pos"] is Vector3).size() >= 4, "SY03 the page's shape, read without a trace", w)
	var h := ValleyHomes.of(s)
	var cheap := StoryWishes._house_for(h, slot)
	var bid := 0
	for site: String in h.site_ids():
		if String(h.house(site)["label"]) == String(cheap["where"]):
			bid = int(h.house(site)["bid"])
	var bought := h.buy(slot, bid)
	var row := func(id: String) -> Dictionary:
		var f := StoryWishes.wishes(s, slot).filter(func(r: Dictionary) -> bool: return r["id"] == id)
		return f[0] if not f.is_empty() else {}
	u.check(bool(bought.get("ok", false)) and bool(row.call("house").get("had", false)) and not bool(row.call("holding").get("had", true)), "SY04 bought, and it says so", [bought, row.call("house")])
	var aside := StoryWishes.lay_aside(s, slot, "horse")
	var twice := StoryWishes.lay_aside(s, slot, "horse")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(e.to_dict(slot)))
	var was := str(StoryWishes.wishes(s, slot))
	e.from_dict(slot, kept)
	var again: Array = []
	for k in range(30, 40):
		e.day = d0 + k
		e.now_min = e.day * StoryEngine.TICKS_PER_DAY + 600
		var t := StoryWishes.poll(v)
		if t != "":
			again.append(t)
	u.check(aside and not twice and row.call("horse").is_empty() and str(StoryWishes.wishes(s, slot)) == was and again.is_empty(), "SY05 laid aside, and all as it was through a save", [aside, twice, again, was])
	var lacks := StoryWishes.lacks(s, slot, "seat")
	var o := StoryWishes._offer(v, slot, "seat")
	u.check(lacks != "" and not lacks.contains("{") and StoryWishes.lacks(s, slot, "house") == "" and (o.is_empty() or int(o["price"]) == 0), "SY06 a seat is not sold: it says what he lacks", [lacks, o])
	var snap := ValleyStories.snapshot(s)
	e._begin_run(snap, slot, "petition", e.day, {"id": "bread_long", "place": int(snap["home"]), "event": 0, "dist": 0.0})
	var begun: Array = e.journal(slot).filter(func(j: Dictionary) -> bool: return j["line"] == "petition")
	e.run_of(slot, "petition")["state"] = "active"
	begun = e.journal(slot).filter(func(j: Dictionary) -> bool: return j["line"] == "petition")
	e._finish(slot, e.run_of(slot, "petition"), "counted", e.day)
	e.drain(slot)
	e.run_of(slot, "petition")["morning"] = "waiting"
	var over: Array = e.journal(slot).filter(func(j: Dictionary) -> bool: return j["line"] == "petition")
	var wf: Dictionary = over[0]["word_from"]
	u.check(String(begun[0]["cause_text"]) != "" and (begun[0]["word_from"] as Dictionary).is_empty() and String(wf.get("name", "")) != "" and String(wf.get("where", "")) != "" and wf.get("pos") is Vector3 and wf.get("sid") == "valley",
		"SY07 why it began, and who has a word for him", [begun[0]["cause_text"], wf])
	(e.slots[slot]["wishes"] as Dictionary).erase("holding")
	e.day += 5
	e.runs(slot).erase("petition")
	var planted := StoryWishes.poll(v)
	u.check(planted == "holding" and p.trap.count == 0, "SY08 PLANTED: forgotten, it is told again; 0 SCRIPT ERROR", [planted, p.trap.lines])
	await p.finish()
	quit(u.finish())
