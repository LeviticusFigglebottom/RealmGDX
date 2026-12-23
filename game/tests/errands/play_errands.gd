extends SceneTree
## Cloud MQ, order V88, played: New Journey by its buttons, then keys only (story_play_lib.gd): W, E, the wait key, F5, F9, and a
## card's or a talk's buttons as clicks. He reads the notice board, takes what it asks, and goes where the goal line, the prompt
## and the map's pins send him; what is asked of him in talk he hears from whoever calls him over. Nothing is arranged.
##   PE1  the first evening the board holds one errand, and he takes it
##   PE2  F5 and F9 in the middle of it: it goes on where it was
##   PE3  within three days three different errands are met; each is taken, chosen in (ways a and b in turn) and ended
##   PE4  days later somebody has a word for him about one of them, and he hears it
##   PE5  no script error in all that play
##   godot --headless --path game --script res://tests/errands/play_errands.gd -- seed=11

const SP := preload("res://tests/stories/story_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: Variant
var seed_v := 11
var _failed := 0
var _checks := 0
var turn := 0                      # which way he takes next: a, b, a ...
var met: Array = []                # [id, day] as he first reads of each
var way_of := {}
var saved := false
var mid := {}
var first_day := 0
var heard := {}


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.trim_prefix("seed="))
	AudioServer.set_bus_mute(0, true)
	_play.call_deferred()


func _b() -> ValleyErrands:
	return p.v.session.quest_board.errand_book()


func _runs() -> Dictionary:
	return _b().shelf().slot(p.v.local_slot)["runs"]


func _state(id: String) -> String:
	return String((_runs().get(id, {}) as Dictionary).get("state", ""))


func _ended() -> Array:
	return ErrandShelf._sorted(_runs()).filter(func(id: String) -> bool: return _state(id) == "done")


func _hour() -> float:
	return float(posmod(p.chron(), 1440)) / 60.0


## The wait key until about `to` o'clock today, or tomorrow when that is past.
func _wait_till(to: float) -> void:
	if _hour() > to + 0.6:
		await _night()
	for _i in 14:
		if _hour() >= to - 0.2:
			return
		await p.close_all()
		await p.key(KEY_N)
		await p.frames(8)
		var want: Array = ["wait_hour"]
		for o: Dictionary in ValleyRest.wait_options(p.chron()):
			if String(o["id"]) != "wait_hour" and _hour() + float(o["minutes"]) / 60.0 <= to + 0.2:
				want.push_front(String(o["id"]))
		if await p._press_rest(want) == "":
			return


func _night() -> void:
	var today: int = p.day()
	for _k in 6:
		if p.day() > today:
			return
		await p.close_all()
		await p.key(KEY_N)
		await p.frames(8)
		await p._press_rest(["wait_dawn", "wait_dusk", "wait_midday", "wait_hour"])


## The hour a task names in its own words.
static func hour_in(goal: String) -> float:
	for w: Array in [["about eleven", 11.0], ["around noon", 11.5], ["before noon", 11.0], ["about three", 15.0], ["afternoon", 15.5], ["After six", 19.0], ["at dawn", 7.0], ["alms bench at noon", 12.5]]:
		if goal.contains(w[0]):
			return w[1]
	return 10.0


func _board() -> void:
	await p.close_all()
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 2.0)
	for off: Vector3 in [Vector3.ZERO, Vector3(-1.4, 0, 1.4), Vector3(1.4, 0, 1.4), Vector3(0, 0, 2.0)]:
		if off != Vector3.ZERO:
			await p.walk_keys(ValleyDeeds.NOTICE_BOARD_POS + off, 0.5, 4.0)
			p.look_at(ValleyDeeds.NOTICE_BOARD_POS)
			await p.frames(4)
		if p.prompt().contains("notice board"):
			break
	p.step("before the board")
	await p.key(KEY_E)
	await p.frames(6)
	for id: String in p.card_ids():
		if not id.begins_with("accept:errand_"):
			continue
		var e := id.trim_prefix("accept:errand_")
		_met(e)
		if id in p.card_enabled() and _live().size() < 2:
			p.step("the board: %s" % p.card_line())
			await p.press_card(id)
			p.step("takes it: %s" % e, _state(e))
	await p.close_all()


func _met(id: String) -> void:
	if not met.any(func(m: Array) -> bool: return m[0] == id):
		met.append([id, p.day() - first_day])


func _live() -> Array:
	return ErrandShelf._sorted(_runs()).filter(func(id: String) -> bool: return _state(id) == "taken")


## The pin the map carries for errand `id`, by its title.
func _pin_of(id: String) -> Vector3:
	var title := String(_b().row(id)["title"])
	for m: Dictionary in p.pins():
		if String(m["label"]).contains(title) and String(m["kind"]) != "rumour_faded" and String(m["kind"]) != "pin":
			return Vector3(m["x"], 0.0, m["z"])
	return Vector3.INF


## Chooses for errand `id` on what is open (a talk or a card): its own rows, as clicks. Returns what he pressed.
func _answer(id: String) -> Array:
	var out: Array = []
	for _n in 4:
		await p.frames(8)
		var ids: Array = []
		var talk := ValleyTalk.of(p.v)
		if talk.is_open() and talk.panel != null:
			for b: Button in talk.panel.choice_buttons():
				if String(b.get_meta(&"choice_id", "")).begins_with(ValleyErrandLife.PREFIX):
					ids.append(String(b.get_meta(&"choice_id", "")).trim_prefix(ValleyErrandLife.PREFIX))
		else:
			ids.assign(p.card_enabled())
		ids = ids.filter(func(x: String) -> bool: return x.ends_with("@" + id))
		if ids.is_empty():
			break
		var pick := ""
		for x: String in ids:
			if not x.contains(":") or not way_of.has(id) or x.contains(":" + String(way_of[id])) or ids.size() == 1:
				pick = x
				break
		if pick == "" :
			break                                     # the other way is said to somebody else
		if pick.begins_with("way:") and not way_of.has(id):
			var want: String = "a" if turn % 2 == 0 else "b"
			for x: String in ids:
				if x.begins_with("way:" + want):
					pick = x
		if talk.is_open():
			for b: Button in talk.panel.choice_buttons():
				if String(b.get_meta(&"choice_id", "")) == ValleyErrandLife.PREFIX + pick:
					p.step("clicks '%s'" % b.text)
					b.pressed.emit()
					break
			await p.frames(8)
			for l: Dictionary in talk.last_response.get("lines", []):
				p.step("they say", String(l["text"]))
		else:
			await p.press_card(pick)
			p.step("presses %s" % pick, p.card_line())
		out.append(pick)
		if pick.begins_with("way:"):
			way_of[id] = pick.get_slice("@", 0).get_slice(":", 1)
			turn += 1
	await p.close_all()
	return out


## Goes to the pin of `id` and does what the prompt there offers; people walk, so he looks again. True when something came of it.
func _go_and_do(id: String) -> bool:
	var run: Dictionary = _runs()[id]
	var was := [run["step"], run["state"], (run["later"] as Dictionary).get("state", "")]
	for _look in 5:
		var at := _pin_of(id)
		if at == Vector3.INF:
			p.step("no pin for %s" % id)
			return false
		var pl := ValleyErrandLife.PLACE_M
		await p.go(at, 1.7)
		await p.frames(20)
		var pr: String = p.prompt()
		var label := _label_here(id)
		if label != "" and not pr.contains(label):                                   # a place, or somebody beside something: a step about
			for off: Vector3 in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
				await p.walk_keys(at + off, 0.5, 4.0)
				p.look_at(at)
				await p.frames(6)
				pr = p.prompt()
				if pr.contains(label):
					break
		p.step("at the pin of %s (%.1f m)" % [id, SP._flat(p.pos(), at)])
		if label != "" and pr.contains(label) or label == "" and (pr.contains("Talk to") or pr.contains("Have a word")):
			await p.key(KEY_E)
			await p.frames(10)
			if ValleyTalk.of(p.v).is_open():
				for l: Dictionary in ValleyTalk.of(p.v).last_response.get("lines", []):
					if String(l.get("kind", "")) == "errand":
						heard[id] = String(l["text"])
						p.step("says", String(l["text"]))
			elif p.card_open():
				p.step("reads", p.card_line())
				if String((run["later"] as Dictionary).get("state", "")) != "":
					heard[id] = p.card_line()
			var pressed := await _answer(id)
			if pressed.is_empty() and int(run.get("guard", -1)) >= 0:
				await p.key(KEY_N)                                                    # the hour of his watch, by the wait key
				await p.frames(8)
				await p._press_rest(["wait_hour"])
				await p.idle(2.5)
				if p.card_open():
					p.step("the watch", p.card_line())
				await p.close_all()
		await p.close_all()
		run = _runs()[id]
		if was != [run["step"], run["state"], (run["later"] as Dictionary).get("state", "")]:
			return true
		await p.idle(1.0)
	return false


## The words of the prompt that a place of errand `id` puts up ("" for a person).
func _label_here(id: String) -> String:
	for q: Dictionary in _b().places(p.v.local_slot):
		if String(q["id"]) == id:
			return String(q["label"])
	return ""


func _gather() -> void:
	var rec: Dictionary = ValleyGroundedProps.of(p.v).placed.get("herbalist_glade", {})
	await p.go(rec["use"], 1.0)
	for _n in 3:
		await p.frames(6)
		await p.key(KEY_E)
		await p.frames(10)
		for i in 12:
			var btn: Button = p.v.wilderness_sites.get_action_button(i)
			if btn != null and String(btn.get_meta(&"choice_id", "")) == "gather_herbs" and not btn.disabled:
				btn.pressed.emit()
				break
		await p.frames(10)
		await p.close_all()
	p.step("picks herbs", str(StationCraft.flora_count(p.v.session, p.v.local_slot, "herbs")))


## One go at errand `id`: at the hour its task names, where its pin is.
func _work(id: String) -> void:
	var g: String = _b().goal_text(p.v.local_slot, _b().row(id))
	if id == "salve" and int(_runs()[id]["step"]) == 0 and StationCraft.flora_count(p.v.session, p.v.local_slot, "herbs") < 3:
		await _gather()
	if _label_here(id) == "" or g.contains("After six"):
		var h := hour_in(g)
		if absf(_hour() - h) > 1.0:
			await _wait_till(h)
	print("  . day %d %s: %s: %s" % [p.day() - first_day, p.clock_str(), id, g])
	await _go_and_do(id)


func _play() -> void:
	p = SP.new(self, "errands_%d" % seed_v)
	if not await p.boot(seed_v):
		_ok("PE0", false, "New Journey")
		quit(1)
		return
	first_day = p.day()
	await _board()
	_ok("PE1", met.size() == 1 and _live().size() == 1 and int(met[0][1]) == 0, "the first evening the board holds one errand, and it is his", [met, _live(), p.goal()])
	for _turn in 40:
		if _ended().size() >= 3 or p.day() - first_day > 6:
			break
		var seen_day: int = p.day()
		for id: String in _live():
			await _work(id)
			if not saved and _state(id) == "taken" and int(_runs()[id]["step"]) > 0:
				saved = true
				var before := JSON.stringify(_runs()[id])
				var goal_was: String = _b().goal_text(p.v.local_slot, _b().row(id))
				var ok: bool = await p.quick_save_load()
				var after := JSON.stringify(_runs().get(id, {}))
				_ok("PE2", ok and before == after and _b().goal_text(p.v.local_slot, _b().row(id)) == goal_was, "F5, F9 in the middle: it goes on where it was", [before, after])
		if p.day() == seen_day and _live().size() < 2:
			await _board()
			if _live().is_empty():
				await _night()
		elif _live().is_empty():
			await _night()
		if p.day() > seen_day:
			await _wait_till(8.0)
			await _board()
	var early := met.filter(func(m: Array) -> bool: return int(m[1]) < 3)
	var ways := {}
	for id: String in _ended():
		ways[String(_runs()[id]["way"])] = true
	_ok("PE3", early.size() >= 3 and _ended().size() >= 3 and ways.size() == 2, "three different errands met in three days, and ended, both kinds of way", [met, _ended(), way_of, p.day() - first_day])
	var got := ""
	for _n in 10:
		for id: String in _ended():
			if String((_runs()[id]["later"] as Dictionary).get("state", "")) == "due":
				for h: float in [10.0, 11.5, 15.0, 17.2]:
					await _wait_till(h)
					p.step("somebody has a word for him: %s" % id)
					await _go_and_do(id)
					if String((_runs()[id]["later"] as Dictionary)["state"]) == "told":
						got = id
						break
			if got != "":
				break
		if got != "":
			break
		await _night()
		await p.idle(1.5)
	_ok("PE4", got != "" and String(heard.get(got, "")) != "", "days later it is answered for", [got, way_of.get(got, ""), heard.get(got, ""), p.day() - first_day])
	_ok("PE5", p.trap.count == 0, "no error in the play", p.trap.lines.slice(0, 5))
	print("PLAY ERRANDS seed %d: %d/%d passed; keys %s" % [seed_v, _checks - _failed, _checks, str(p.keys_used)])
	await p.finish()
	quit(1 if _failed > 0 else 0)
