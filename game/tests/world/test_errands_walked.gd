extends SceneTree
## The lead's measure: three different errands reached by keys in three days (docs/cloud/mq/GENERATED.md). A player from the title's
## New Journey (tests/stories/story_play_lib.gd: W and Shift, E, clicks on rows; no teleport): each day he walks up to somebody
## out of doors, reads what they say first, asks, takes it, and passes the night.
##   EW0  the first evening's own matter goes before every errand; once he goes his own way they may ask
##   EW1  three days, three errands of three people, each taken in talk and written in the journal
##   EW2  one of them is ended by going to the one it is about and choosing: the journal says "completed"
##   EW3  days later (the clock put on by the test) what he did is named: by the one it touched, or by somebody sent after him
##   godot --headless --path game --script res://tests/world/test_errands_walked.gd      (about five minutes)

const Play := preload("res://tests/stories/story_play_lib.gd")
## The ones about the town by day, nearest the green first; who is out and still has something to ask is tried in turn.
const ABOUT := ["orin_forge", "wendel_marsh", "rowan_ash", "ser_aldric", "torwald_reed", "garren_pike", "lyra_fenwick", "odile_vane", "edyth_barrow"]

var _failed := 0
var _checks := 0
var p: Play


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(1200)])


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await _run()
	print("ERRANDS WALKED: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


func _talk() -> ValleyTalk:
	return ValleyTalk.of(p.v)


## Walks up to resident `key` by keys and opens the talk with E. What the panel then says, "" when it did not open.
func _greet(key: String) -> String:
	for tries in 4:
		var a := p.v.ai_director.residents.agent(key)
		if a == null or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
			return ""
		var e := FlagonDoor.of(p.v).entry()              # in the Flagon: he sees nobody through its wall
		if a.pos.distance_to(e["door"]) < 16.0 and (a.pos - (e["door"] as Vector3)).dot(e["out_dir"]) < 0.0:
			return ""
		await p.go(a.pos, 1.7)
		for turn in 8:                                  # they walk on; somebody else may stand nearer
			a = p.v.ai_director.residents.agent(key)
			if p.pos().distance_to(a.pos) > 2.4:
				await p.walk_keys(a.pos, 1.6, 8.0)
			p.look_at(a.pos)
			await p.frames(4)
			if p.prompt().contains(String(a.speaker).get_slice(" ", 0)):
				await p.key(KEY_E)
				await p.frames(12)
				if _talk().is_open() and _talk().talking_key == key:
					return _words(_talk().panel)
				await p.close_all()
	return ""


## All that stands written on the open panel (the library's eyes read the first 90 letters of a paragraph).
func _words(n: Node) -> String:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return ""
	var out := ""
	if n is RichTextLabel:
		out = (n as RichTextLabel).get_parsed_text().replace("\n", " ") + " | "
	elif n is Label:
		out = (n as Label).text + " | "
	for c: Node in n.get_children():
		out += _words(c)
	return out


func _click(prefix: String) -> String:
	for b: Button in _talk().panel.choice_buttons():
		var id := String(b.get_meta(&"choice_id", ""))
		if id.begins_with(prefix) and not b.disabled:
			b.pressed.emit()
			await p.frames(12)
			return id
	return ""


## Goes to the people of errand `r`, one after the other, and chooses its first way. True when the journal says "completed".
func _end(r: Dictionary, log: Array) -> bool:
	var id := String(r["id"])
	var stops: Array = [[r["ways"][0]["at"], "say:%s:%s" % [id, r["ways"][0]["id"]]]]
	if r.has("step") and not bool((p.v.session.quest_board.asked_state.get("0:" + id, {}) as Dictionary).get("step", false)):
		stops.push_front([r["step"]["at"], "say:%s:step" % id])
	if stops.any(func(s: Array) -> bool: return String(s[0]) == ValleyErrandTalk.HOSTESS):
		log.append("she is behind her bar by day, and this player does not go in")
		return false
	for s: Array in stops:
		var met := await _greet(String(s[0])) != ""
		var said := await _click(ValleyErrandTalk.PREFIX + String(s[1])) if met else ""
		log.append([s[0], said if met else "not about", _words(_talk().panel).left(200) if said != "" else ""])
		await p.close_all()
		if said == "":
			return false
	return String(p.v.session.quest_log.get_entry(0, ValleyErrands.quest_id_of(id)).get("status", "")) == "completed"


func _run() -> void:
	p = Play.new(self, "errands")
	p.own_way = false                                 # (EW0 lets the first evening go)
	if not await p.boot(11):
		_ok("EW1", false, "New Journey", "")
		return
	# The first evening's own matter holds every errand back till it is ended, refused or let go (OrientationLine.holds): this hero came
	# for the open world, and nobody asks him anything before that is said.
	var early: Array = ABOUT.filter(func(k: String) -> bool: return not p.v.session.quest_board.errand_book().asks(0, k).is_empty())
	ValleyOrientation.of(p.v).choose("skip")
	ValleyOrientation.pass_minutes(p.v, 12)            # (ten minutes the town leaves everybody alone: test_errands_wait)
	await p.idle(1.0)
	_ok("EW0", early.is_empty() and not OrientationLine.holds(p.v.session, 0), "while the first evening has him nobody asks an errand of him; the open world lets them", early)
	var taken: Array = []
	var days: Array = []
	for day in 3:
		var book := p.v.session.quest_board.errand_book()
		for round_ in 4:                                  # whoever is indoors at seven is met later in the day (a feast, a late riser)
			if taken.size() > day:
				break
			if round_ > 0:
				await p._hour_to(minf(float(posmod(p.chron(), 1440)) / 60.0 + 2.0, 17.0))
			for key: String in ABOUT:
				var r := book.asks(0, key)
				if r.is_empty():
					continue
				var words := await _greet(key)
				if words == "":
					continue
				var hinted: bool = words.contains(book.named(String(r["hook"])).trim_prefix("\"").trim_suffix("\"").left(30))
				await _click(ValleyErrandTalk.PREFIX + "ask")
				var got := await _click(ValleyErrandTalk.PREFIX + "take:")
				await p.close_all()
				if got != "" and String(p.v.session.quest_log.get_entry(0, ValleyErrands.quest_id_of(String(r["id"]))).get("status", "")) == "active":
					taken.append(String(r["id"]))
					days.append([p.day(), r["title"], "said first: %s" % hinted])
					print("  day %d: %s" % [p.day(), r["title"]])
					break
		if day < 2:
			var today := p.day()
			for t in 6:
				if p.day() > today and posmod(p.chron(), 1440) >= 6 * 60:
					break
				await p.sleep_flagon("the night of day %d" % today)
	_ok("EW1", taken.size() == 3 and p.day() <= 3 and days.all(func(d: Array) -> bool: return d[2] == "said first: true"), "three errands of three people in three days, by keys, each spoken of first by the one who has it", [days, p.keys_used])
	if taken.is_empty():
		return

	# He goes to whoever of the three is to be met out of doors now; when none of them is, he lets some hours go by.
	var book2 := p.v.session.quest_board.errand_book()
	var id := ""
	var log: Array = []
	for tries in 9:
		for t: String in taken:
			if id == "" and await _end(book2.row(t), log):
				id = t
		if id != "":
			break
		p.v.living_clock.advance_minutes(100)             # (the clock put on by the test: the wait key knows dawn and dusk, when they are all at home)
		p.v.living_clock.flush_jobs()
		await p.frames(10)
	_ok("EW2", id != "", "gone to the one it is about, and chosen", [id, log])
	if id == "":
		return
	var w: Dictionary = book2.row(id)["ways"][0]

	var a: Dictionary = w["after"]
	var now := p.chron()
	p.v.living_clock.advance_minutes((now / 1440 + int(a["days"])) * 1440 + 10 * 60 - now)
	p.v.living_clock.flush_jobs()
	await p.frames(10)
	var told := ""
	var want := book2.named(String(a["text"])).trim_prefix("\"").left(40)
	for hour in 4:
		for again in 2:                                   # one thing at a time (TalkMenu): what else there is to say waits for the next talk
			var st: Dictionary = p.v.session.quest_board.asked_state.get("0:" + id, {}) as Dictionary
			print("  after %s days, %s: %s" % [a["days"], p.clock_str(), JSON.stringify(st).left(300)])
			told += await _greet(String(a["who"]))
			print("    they had to say: %s" % JSON.stringify((_talk().last_response.get("lines", []) as Array).map(func(l: Dictionary) -> Array: return [l.get("kind"), l.get("his", false), String(l.get("text", "")).left(70)])))
			await p.close_all()
			if told.contains(want):
				break
		if told != "":
			break
		p.v.living_clock.advance_minutes(150)             # not about just now
		p.v.living_clock.flush_jobs()
		await p.frames(10)
	_ok("EW3", told.contains(want), "days later it is named what he did", [a["who"], want, told.left(900)])
	await p.finish()
