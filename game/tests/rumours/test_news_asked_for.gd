extends SceneTree
## Cloud U: "Heard any rumours?" and the names in it, in the walked valley on a newcomer's first afternoon.
##   NA1  an answer never has more lines than the talk's page holds; planted, all there is in one breath: it runs off the page
##   NA2  who wants the realm's chair is named to him by the first he asks for news, once, and the save keeps that it was said
##   NA3  the first who speaks to him of the town's quarrel names all whom it is between; planted: a name is left out
##   godot --headless --fixed-fps 60 --path game --script res://tests/rumours/test_news_asked_for.gd

const LJ := preload("res://tests/life/life_journey.gd")

var fails := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	fails += 0 if ok else 1
	print("%s %s %s | %s" % ["PASS" if ok else "FAIL", id, what, str(detail)])


## The longest answer there can be: an opening word, so many of the service's own, and what is put to them.
static func _longest() -> int:
	var worst := 0
	for told: int in 4:
		var lines: Array = [{"kind": "topic"}]
		for _i in told:
			lines.append({"kind": "rumour"})
		worst = maxi(worst, lines.size() + ValleyRumours.news_room(lines))
	return worst


func _run() -> void:
	var fits := _longest()
	ValleyRumours.planted_all_at_once = true
	var flood := _longest()
	ValleyRumours.planted_all_at_once = false
	_gate("NA1", fits == DialoguePanel.MAX_LINES and flood > DialoguePanel.MAX_LINES, "an answer fits the page; planted, it runs off", [fits, flood])

	var j: Dictionary = await LJ.begin(self, "news_asked_for")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("NA0", false, "New Journey boots the valley", String(j.get("error", "")))
		quit(1)
		return
	for _i in 30:
		await process_frame
	ValleyLawLife.pass_minutes(v, posmod(13 * 60 - FlagonDoor.valley_minute_of_day(v), 1440))
	await process_frame
	var talk := ValleyTalk.of(v)
	var ask := func(key: String) -> Array:
		talk.talk_to(talk._person_for({"key": key}))
		var out: Array = []
		if not (talk.last_response.get("menu", []) as Array).any(func(m: Dictionary) -> bool: return String(m["id"]) == "topic:rumours"):
			talk.close()
			return out                       # a scene of their own owns the page (Marta on the first evening): nobody can ask them now
		for _i in 3:
			out.append((talk.choose("topic:rumours")["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"])).filter(func(t: String) -> bool: return t != ""))
		talk.close()
		return out
	var claim := ValleyMatters.claimant(v.session)
	var t := TownMatters.of(v.session)
	var said: Array = []
	for key: String in ["orin_forge", "marta_quillfeather", "harl_tenpenny", "tessa_road", "rowan_ash"]:
		said.append(ask.call(key))
	said = said.filter(func(a: Array) -> bool: return not a.is_empty())
	var most := 0
	for a: Array in said:
		for one: Array in a:
			most = maxi(most, one.size())
	_gate("NA1", said.size() >= 4 and most >= 2 and most <= DialoguePanel.MAX_LINES, "%d people asked three times each: no answer is longer" % said.size(), most)
	var who := String(claim.get("who", ""))
	var told: Array = said.map(func(a: Array) -> int: return a.filter(func(one: Array) -> bool: return " ".join(one).contains(who)).size())
	_gate("NA2", who != "" and int(told[0]) == 1 and int(told.reduce(func(x: int, y: int) -> int: return x + y)) == 1, "the first he asks tells him, and only once", [who, told, said[0]])
	var back := TownMatters.new()
	back.load_shared_dict(JSON.parse_string(JSON.stringify(t.save_shared_dict())))
	_gate("NA2", str(back.claim_told) == str(t.claim_told) and not t.claim_told.is_empty(), "kept by the save", back.claim_told)

	var vm := ValleyLife.of(v).provider(ValleyMatters.NAME) as ValleyMatters
	var firsts := func() -> Array:                       # each of them as if he were the first to speak of it: how many names he leaves out
		var out: Array = []
		var names := ValleyMatters.names(String(t.cur["id"]))
		var count := t.count
		for a: ValleyResidents.Agent in (v.ai_director.residents as ValleyResidents).agents:
			if TownMatters.side_of(String(t.cur["id"]), a.key) != "":
				continue
			vm._folk_said.erase(ValleyMatters._folk_key(t, a.key))
			t.cur["told"] = false
			t.count += 1                              # HARNESS: another of the sentences each time
			var r := {"npc": 1, "lines": [], "menu": []}
			talk.talking_key = a.key
			var text := " ".join((ValleyMatters.talk_decorate(talk, r, 1, true)["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
			if text != "":
				out.append(TownMatters.sides(String(t.cur["id"])).filter(func(s: String) -> bool: return not text.contains(String(names[s]))).size())
		t.count = count
		return out
	if t.cur.is_empty():
		_gate("NA3", false, "the town has a quarrel on", "none")
	else:
		var good: Array = firsts.call()
		ValleyMatters.planted_nameless = true
		var bad: Array = firsts.call()
		ValleyMatters.planted_nameless = false
		_gate("NA3", good.size() >= 5 and good.all(func(n: int) -> bool: return n == 0) and bad.any(func(n: int) -> bool: return n > 0), "the first who speaks of it names them all; planted, one is left out", [good, bad])
	talk.talking_key = ""
	await LJ.finish(self, j)
	quit(1 if fails > 0 else 0)
