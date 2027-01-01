extends SceneTree
## Cloud PR, brief item 6: the material for the blind test. An ordinary curious newcomer lives three days in one world, by
## keys, from New Journey, with the way to begin left open and the history as long as the menu has it. The routine is the
## same in every world. A tool, NOT a CI test (it asserts nothing and is in no list).
##
##   godot --headless --path game --script res://tests/pr/pr_play_blind.gd -- --preset=dark_age --seed=11 --tag=r1 --out=/dir
##   python3 -I tools/pr_worlds/blind_dossier.py /dir/r1.json /elsewhere/world_A.md
##
## The routine. Day 1 (he arrives in the afternoon): the arrival card is read and its first answer given; he looks round;
## walks to the market; speaks to the first two strangers; reads the board and takes its first open offer; the stall's
## prices, the wares, a loaf; four more people; journal, chronicle, map; the evening's talk; a bed at the Flagon. Day 2: the board, five people,
## the stall, the errand tried, a road by day and back, the same road after dark, bed. Day 3: the board, the stall, five
## people, another road, the pages, the last evening's talk, bed; the morning of day 4 ends it.
##
## Writes <out>/<tag>.json: `meta` (never for the blind reader), `log` = [{day, at, kind, src, text}] and nothing in it but what
## was on the screen or was said in his hearing; `probe`: what the code knows (for the report, never for the blind reader).
##
## Whoever calls his name in the street is answered, on whatever day it happens.
##
## Where the errand leads to a way down (WaysDown), he speaks with the one who asked on the first evening and goes down on the
## second day: past whoever sits at the door, in by E, along the passages by held keys (the driver reads the way from the
## barrow's own paths, as test_wide_country_down does), striking what comes near with the left button, on his own health; he takes up
## what he was sent for, comes up by the stair, undoes his knot, tells it, and hears what the town says that evening. At most
## DOWN_S real seconds below; beaten or too late, he tries once more on the third morning.
##
## How his body moved is counted in `how`: "keys" (W held, the camera turned), "step" (walked on by the driver where the keys
## stuck at a wall or a crowd), "tp" (set down). He is SET DOWN: before the notice board, a stall or the Flagon's door when he
## stands more than 45 m off (the walk was done once already), and back in the market at a road walk's end by night when the
## hour is past. Every other metre is walked. Cards are answered by their buttons (`pressed`), as a click does.
## The Flagon is the hall in the town (RoomsSwitch): he goes in by its open door, asks for his bed at the bar's end, and speaks with
## whoever sits there. In a journey with the old rooms he asks on the step and the threshold is held shut for him.
## Real time: about 20 minutes a run; 1.25 s a game minute.

const QP := preload("res://tests/pr/pr_play_hands.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const ScreenWordsT := preload("res://ui/kit/screen_words.gd")
const DOWN_S := 420.0
const QUESTIONS := ["ruler", "rumours", "town", "work", "prices", "self"]

var opt := {"preset": "old_empire", "tag": "r0", "out": "user://", "seed": "11", "road_s": "200", "days": "3"}
var p: QP
var v: LivingValley
var out := {"meta": {}, "probe": {}, "log": []}
var day := 1
var talked := {}
var spoke_names := {}
var took := ""                 # the errand's title
var took_line := ""            # when what he took on is somebody's affair in the town ("Ask so-and-so, by the fountain")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	_run.call_deferred()


func _raw(n: int) -> void:
	for _i in n:
		await process_frame


# ------------------------------------------------------------------ the paper

func note(kind: String, src: String, text: String) -> void:
	text = text.strip_edges().replace("\n", " / ")
	if text != "":
		out.log.append({"day": _day(), "at": _clock(), "kind": kind, "src": src, "text": text})


## The hour as the player's card says it, day counted by midnights since he came.
func _clock() -> String:
	return p.clock_str().split(" ")[1] if v != null else ""


func _day() -> int:
	return int(p.clock_str().split(" ")[0].trim_prefix("d")) if v != null else 1


func _texts(n: Node, into: Array, cap: int, twice := false) -> void:
	if n == null or into.size() >= cap:
		return
	if (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible):
		return
	var t := ""
	if n is Label:
		t = (n as Label).atr((n as Label).text)
	elif n is RichTextLabel:
		t = (n as RichTextLabel).atr((n as RichTextLabel).get_parsed_text())
	elif n is Button:
		t = (n as Button).atr((n as Button).text)
		if t != "" and (n as Button).disabled:
			t += " (cannot be pressed)"
	t = t.strip_edges().replace("\n", " ")
	if (t.length() > 1 or twice) and t != "" and (twice or not into.has(t)):      # a card may say one value of two things
		into.append(t)
	for c: Node in n.get_children():
		_texts(c, into, cap, twice)


func card_words() -> Array:
	var w: Array = []
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if QP.LJ.StallHand.is_open(v):
		_texts(QP.LJ.StallHand.window(v), w, 80, true)
	elif card != null and bool(card.call(&"is_open")):
		_texts(card, w, 80, true)
	return w


## Words on the whole screen now that were not there on the resting screen.
var _rest := {}


func screen_words(cap := 160) -> Array:
	var all: Array = []
	_texts(p.j.launcher, all, 700)
	return all.filter(func(t: String) -> bool: return not _rest.has(t)).slice(0, cap)


func words_now() -> Array:
	var w := card_words()
	return w if not w.is_empty() else screen_words()


func show(src: String, w: Array) -> void:
	note("card", src, " | ".join(PackedStringArray(w)))
	p.log_row(src, " | ".join(PackedStringArray(w)).left(700))


# ------------------------------------------------------------------ ears: every frame

var _toast_n := 0
var _goal_n := 0
var _prompt_n := 0
var _bark := {}
var _heard := {}
var _banner := ""
var _hp := -1.0
var _coin := -1
var _foe := ""


func _ears() -> void:
	if v != null and p.j.get("launcher") != null and p.j.launcher.active_world != v:
		print("BLIND LOST: he walked into another place (the inn's door) at %s" % p.clock_str())
		quit(3)
		return
	if v == null or not is_instance_valid(v) or v.hud == null or v.player_actor == null or not is_instance_valid(v.player_actor):
		return
	while _toast_n < p.toasts.size():
		note("notice", "", String(p.toasts[_toast_n].text))
		_toast_n += 1
	while _goal_n < p.goal_log.size():
		note("goal", "", String(p.goal_log[_goal_n].text))
		_goal_n += 1
	while _prompt_n < p.prompt_log.size():
		note("prompt", "", String(p.prompt_log[_prompt_n].text))
		_prompt_n += 1
	if v.ai_director != null and v.ai_director.gate != null:
		var r: Dictionary = v.ai_director.gate.last_record
		if not r.is_empty() and not is_same(r, _bark):
			_bark = r
			_hear(String(r.speaker), String(r.text))
	if v.hud.is_location_banner_visible():
		var w: Array = []
		_texts(v.hud.get(&"_location_banner"), w, 4)
		var b := ", ".join(PackedStringArray(w))
		if b != _banner and b != "":
			_banner = b
			note("place", "", b)
	var h := float(v.player_actor.hp)
	if _hp >= 0.0 and h < _hp - 0.4:
		var f := p.nearest_foe(14.0)
		var by := String(f.get("name", f.get("label", "")))
		note("hurt", by, "%d" % roundi(_hp - h))
	if h < 0.5 and _hp >= 0.5 and v.player_actor.downed_t < 0.0 and not v.player_actor.dead:
		p.log_row("he stands at no health", "hp %s, last hit %s, defeats %d" % [str(h), str(v.player_actor.last_hit).left(400), int(v.get(&"_defeat_seq"))])
	_hp = h
	var tp: Variant = v.hud.get(&"_target_panel")
	if tp is Control and (tp as Control).visible:
		var tw: Array = []
		_texts(tp, tw, 3)
		if not tw.is_empty() and String(tw[0]) != _foe:
			_foe = String(tw[0])
			note("foe", "", ", ".join(PackedStringArray(tw)))
	var c := p.purse()
	if _coin >= 0 and c != _coin:
		note("purse", "", "%+d, now %d" % [c - _coin, c])
	_coin = c


func _hear(who: String, line: String) -> void:
	if line == "" or _heard.has(who + line):
		return
	_heard[who + line] = true
	note("heard", who, line)


# ------------------------------------------------------------------ hands

func press(action: StringName) -> void:
	for down: bool in [true, false]:
		Input.parse_input_event(QP.LJ.action_event(action, down))
		await p.frames(2)


func close() -> void:
	if p.card_ids().has("refuse") and p.card_ids().has("pay"):      # somebody of the realm's at the bridge or with the roll: he pays, as a man on his way does
		show("Somebody of the realm's", card_words())
		if await p.press_card("pay"):
			await p.frames(12)
			note("act", "", "I paid what the realm asked.")
	for id: String in p.card_ids():                 # the watch wants an answer, and no Esc is one
		if id.begins_with("arrest:"):
			show("The watch", card_words())
			var pick := QP.choose(p.card_ids(), ["pay", "word", "quiet", "go"], ["resist", "fight", "bribe"])
			if pick == "" or not await p.press_card(pick):
				for other: String in p.card_ids():
					if not other.contains("resist") and await p.press_card(other):
						pick = other
						break
			await p.frames(20)
			note("act", "", "I answered the watch: " + pick)
			break
	if p.card_ids().has("wait_out") and await p.press_card("wait_out"):      # in the cell: he sits it out
		await p.frames(60)
		note("act", "", "I sat in the lock-up till they let me go.")
	if await p.close_all() == 99:
		p.log_row("Esc x6", "STUCK: " + p.panel(), "key")
		note("fault", "", "the window would not close with Esc: " + p.panel())


func _far(to: Vector3) -> float:
	var q := v.player_actor.global_position
	return Vector2(to.x - q.x, to.z - q.z).length()


## Out of the Flagon's hall he goes by its door, not at the wall that stands before what he wants.
func _out_of_the_hall(to: Vector3) -> void:
	var ls := v.world.landscape
	if not FlagonDoor.of(v).own_hall() or v._in_dungeon or not bool(ls.call(&"in_tavern", v.player_actor.global_position)) or bool(ls.call(&"in_tavern", to)):
		return
	var e := FlagonDoor.of(v).entry()
	await p.walk_keys((e["door"] as Vector3) - (e["out_dir"] as Vector3) * 1.4, 0.5, 8.0)
	await p.walk_keys((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 2.0, 0.5, 5.0)


## Walks there by keys; set down 6 m short when it is more than 45 m off and `walk` is not asked.
func come(to: Vector3, stop: float, walk := false) -> void:
	p.stop_on_prompt = false
	await _out_of_the_hall(to)
	if not walk and _far(to) > 45.0:
		var q := v.player_actor.global_position
		var d := Vector3(q.x - to.x, 0, q.z - to.z).normalized()
		await p.teleport(to + d * 6.0)
	await p.go(to, stop)


func use(kind: String, at: Vector3, stop := 1.6) -> bool:
	await come(at, stop, day == 1)
	for k in 9:
		p.look_at(at)
		await p.frames(3)
		if String(v.interact_target().get("kind", "")) == kind and p.hud_prompt() != "":
			await p.key("E")
			await p.frames(8)
			return v._is_any_modal_open()
		var a := TAU * k / 8.0
		await p.walk_keys(at + Vector3(sin(a), 0, cos(a)) * stop, 0.5, 2.0)
	return false


func look_round() -> void:
	p.doing = "looking round"
	for k in 8:
		var a := TAU * k / 8.0
		p.look_at(v.player_actor.global_position + Vector3(sin(a), 0, cos(a)) * 10.0)
		await p.idle(0.8)


## What stands in the square and by the road: he reads each once, and takes the first answer offered; on later days he comes
## back to whoever asked something of him.
func read_square(again := false) -> void:
	p.doing = "looking at what stands in the square"
	for t: Dictionary in ValleyTownSights.things(v):
		if again and not bool(t["row"].get("custom", false)):
			continue
		var at := Vector3((t["pos"] as Vector3).x, v.player_actor.global_position.y, (t["pos"] as Vector3).z)
		await come(at, 1.6, day == 1)
		var pr := ""
		for k in 7:
			p.look_at(at)
			await p.frames(4)
			pr = p.hud_prompt()
			if String(v.interact_target().get("thing", "")) == String(t["id"]):
				break
			var a := TAU * k / 6.0
			await p.walk_keys(at + Vector3(sin(a), 0, cos(a)) * 1.7, 0.5, 2.0)
		if String(v.interact_target().get("thing", "")) != String(t["id"]):
			continue
		await p.key("E")
		await p.frames(8)
		show("In the square (%s)" % pr, card_words())
		for id: String in p.card_ids():
			var b: Button = v.hud_orchestrator.interaction_card.call(&"choice_button", id) as Button
			if id != "close" and not (again and id == "tie") and b != null and not b.disabled:      # home again he ties no new one
				var said := b.text
				if await p.press_card(id):
					note("act", "", "I chose: " + said)
					await p.frames(8)
					show("In the square, then", card_words())
				break
		await close()


func read_board(take: bool) -> void:
	p.doing = "reading the notice board"
	if not await use("deeds_board", ValleyDeeds.NOTICE_BOARD_POS):
		note("act", "", "I stood before the notice board and could not read it.")
		return
	show("The notice board", card_words())
	if take and took == "":
		var before := _marks()
		for id: String in p.card_ids():
			if id.begins_with("accept:") and await p.press_card(id):
				await p.frames(8)
				for n: Dictionary in v.session.quest_board.notices(v.local_slot):
					if "accept:" + String(n.quest_id) == id:
						took = String(n.title)
				if id.begins_with("accept:story:"):
					took_line = id.trim_prefix("accept:story:")
				note("act", "", "I took on: " + took)
				await p.idle(2.5)                      # the map is written once a second
				for k: String in _marks():
					if not before.has(k):
						_followed[k] = false
				break
	await close()


func read_stall(buy: bool) -> void:
	p.doing = "at a stall"
	var dp := v._deeds_presenter()
	var shut := ""
	for i in 4:
		var at := dp.stall_front_at(i, v.player_actor.global_position.y)
		if at.x == 0.0 and at.z == 0.0:
			break
		var n0 := p.toasts.size()
		if await use("deeds_stall", at, 1.2):
			show("A market stall", card_words())
			if buy and await p.press_card("wares"):
				await p.frames(10)
				await _wares()
			await close()
			return
		for t: Dictionary in p.toasts.slice(n0):
			shut = String(t.text)
	note("act", "", "No stall would serve me.")
	await close()


## The wares: every thing for sale with its price, read off the window, then a loaf bought with its own button.
func _wares() -> void:
	var w: ExchangeWindow = v.valley_gear._exchange if v.valley_gear != null else null
	if w == null or not is_instance_valid(w) or w.shop == null:
		note("act", "", "The wares would not open.")
		return
	var rows := {}
	for it: ItemModel in w.their_things():
		rows["%s %d" % [it.display_name, w.shop.ask(it)]] = true
	var bits: Array = []
	_texts(w, bits, 40)
	show("The wares", bits.slice(0, 6) + ["; ".join(PackedStringArray(rows.keys()))])
	for it: ItemModel in w.their_things():
		var nm := it.display_name.to_lower()
		if nm.contains("bread") or nm.contains("loaf"):
			for k: Variant in (w._socks as Dictionary).values():      # he presses the ware, then the button
				if is_instance_valid(k) and (k as ItemSocket).item == it:
					(k as ItemSocket).pressed.emit()
			await p.frames(2)
			var b := w.find_child("ActButton", true, false) as Button
			if b != null:
				b.pressed.emit()
				await p.frames(6)
				note("act", "", "I bought %s. %s" % [it.display_name, w._line.text])
				return
	note("act", "", "There was no bread among them.")


func _panel() -> Node:
	for n: Node in p.j.launcher.find_children("*", "", true, false):
		if n.has_method(&"speech_text") and n.has_method(&"choice_buttons") and bool(n.get(&"visible")):
			return n
	return null


## Would the straight way to `to` bring him to the Flagon's threshold?
func _by_the_door(to: Vector3) -> bool:
	if FlagonDoor.of(v).own_hall():
		return false                       # an open door into a hall of the town: there is no other place behind it
	var door: Vector3 = FlagonDoor.of(v).entry()["door"]
	var at := v.player_actor.global_position
	var near := Geometry2D.get_closest_point_to_segment(Vector2(door.x, door.z), Vector2(at.x, at.z), Vector2(to.x, to.z))
	return to.distance_to(door) < 6.0 or near.distance_to(Vector2(door.x, door.z)) < 3.5


## Speaks with up to `n` people he has not spoken with today, the nearest first.
func talk_round(n: int, max_s: float) -> void:
	var t0 := Time.get_ticks_msec()
	var done := 0
	var missed := {}
	while done < n and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		var best := {}
		var bd := 90.0
		for pass_n in 2:                       # new faces first, then whoever is there
			for c: Dictionary in ValleyTalk.of(v)._candidates():
				if talked.has(c.key) or missed.has(c.key) or (pass_n == 0 and spoke_names.has(c.key)):
					continue
				if _by_the_door(c.pos):
					continue                       # under the inn's door or roof, or past it: walking up to him would take us in
				var d := _far(c.pos)
				if d < bd:
					bd = d
					best = c
			if not best.is_empty():
				break
		if best.is_empty():
			break
		await answer_caller()
		p.doing = "going to speak with " + String(best.name)
		missed[best.key] = true
		p.stop_on_prompt = false
		await p.go(best.pos, 1.8)
		for _again in 2:
			for c: Dictionary in ValleyTalk.of(v)._candidates():
				if c.key == best.key:
					await p.walk_keys(c.pos, 1.5, 5.0)
					p.look_at(c.pos)
			await p.frames(3)
			if String(v.interact_target().get("kind", "")) == "talk":
				break
		# Somebody else may stand nearer: E speaks to him whom the words name, and it is he who has been spoken to.
		var who := String(v.interact_target().get("id", "")).trim_prefix("talk:")
		if String(v.interact_target().get("kind", "")) != "talk" or not p.hud_prompt().containsn("talk") or talked.has(who):
			p.log_row("wanted to speak with " + String(best.name), "E would use: " + str(v.interact_target().get("id", "")) + " " + p.hud_prompt())
			continue
		await p.key("E")
		await p.frames(8)
		if not ValleyTalk.of(v).is_open():
			await close()
			continue
		await _converse(who)
		done += 1


func _converse(key: String) -> void:
	var dp := _panel()
	if dp == null:
		await close()
		return
	talked[key] = true
	spoke_names[key] = true
	var nm := (dp.get(&"_name") as Label).text
	var said := {}
	var tried := {}
	var q := ""
	for _q in 6:
		var fresh: Array = []
		for l: String in String(tr(String(dp.call(&"speech_text")))).split("\n", false):
			l = l.strip_edges()
			if l != "" and l != q and not said.has(l):
				said[l] = true
				fresh.append(l)
		note("said", nm, ("[I asked: %s] " % q if q != "" else "") + " ".join(PackedStringArray(fresh)))
		if q == "":
			_of_my_doing(nm, " ".join(PackedStringArray(fresh)))
		p.log_row("talk with " + nm, q + " => " + " ".join(PackedStringArray(fresh)).left(500), "click")
		var next: Button = null
		for want: String in QUESTIONS:
			for b: Button in dp.call(&"choice_buttons"):
				var id := String(b.get_meta(&"choice_id", ""))
				if next == null and not tried.has(id) and not b.disabled and id == "topic:" + want:
					next = b
		if next == null:
			break
		tried[String(next.get_meta(&"choice_id", ""))] = true
		q = next.text
		next.pressed.emit()
		await p.frames(8)
		if not ValleyTalk.of(v).is_open():
			break
	await close()


## What the town says to him, unasked, of what he did or left undone about a way down stands in the paper whatever the draw lets go:
## a paper whose story has an end must not lose the end by lot. The game's own words, every one of them that he hears.
func _of_my_doing(who: String, speech: String) -> void:
	for id: String in WaysDown.state(v.session, v.local_slot).get("jobs", {}):
		var r := WaysDown.run_of(v.session, v.local_slot, id)
		var e: Dictionary = (WaysDown.job(id)["ends"] as Dictionary).get(String(r.get("end", "")), {})
		for l: String in (e.get("town", []) as Array) + ((e.get("next", {}) as Dictionary).get("town", []) as Array):
			var t := WaysDown.say(v.session, id, l)
			if speech.contains(t):
				note("act", "", "%s said, unasked: \"%s\"" % [who, t])


func read_pages() -> void:
	for a: Array in [[&"open_journal", "The journal"], [&"open_chronicle_book", "The chronicle book"], [&"open_chronicle", "The chronicle"], [&"open_map", "The map"]]:
		p.doing = "opening " + String(a[1])
		await press(a[0])
		await p.frames(12)
		if v._is_any_modal_open():
			show(String(a[1]), screen_words())
		else:
			note("act", "", "%s did not open." % a[1])
		await close()


## Whoever has called his name in the street is gone to and heard, and answered as a civil man would.
func answer_caller() -> void:
	var rec: Dictionary = TownKin.record(v)
	if _answered or not p.toasts.any(func(t: Dictionary) -> bool: return String(t.text).contains("calls your name")):
		return
	p.doing = "answering a call"
	for _k in 4:
		var at := TownKin.where(v, rec)
		if not at.is_finite():
			return
		if _far(at) > 2.5:
			await come(at, 1.5)
		p.look_at(at)
		await p.frames(4)
		var pr := p.hud_prompt()
		if not pr.contains(String(rec.get("caller", "~"))):
			continue
		await p.key("E")
		await p.frames(10)
		if not v._is_any_modal_open():
			continue
		_answered = true
		var w := card_words()
		show("Somebody who called my name", w)
		var pick := QP.choose(p.card_ids(), ["pay", "accept", "later"], ["leave", "refuse"])
		if pick != "" and await p.press_card(pick):
			await p.frames(10)
			note("act", "", {"pay": "I paid what was asked.", "accept": "I said I would.", "later": "I put it off."}.get(pick, "I answered."))
			var after := card_words().filter(func(t: String) -> bool: return not w.has(t))
			if not after.is_empty():
				show("Then", after)
		await close()
		return


var _answered := false


# ------------------------------------------------------------------ the errand

## What he took on is tried: he goes by its mark on the map when it lies within a walk (900 m), else he asks at the place.
func try_errand() -> void:
	if took == "":
		return
	if took_line != "":
		await follow_errand()
		return
	p.doing = "trying the errand"
	var pin := {}
	for q: Dictionary in v.session.surfaces.player_state(v.local_slot).get("map_pins", []):
		if String(q.get("label", "")).contains(took):
			pin = q
	var at: Vector2i = pin.get("pos", Vector2i.ZERO)
	p.log_row("the errand's mark", str(pin))
	if pin.is_empty() and not _followed.is_empty():
		await follow_marks()
		return
	if pin.is_empty():
		note("act", "", "My errand has no mark on the map.")
		return
	var to := Vector3(at.x, 0, at.y)
	if _far(to) > 900.0:
		note("act", "", "The mark for my errand lies far off, days away. I did not go.")
		return
	var from := _far(to)
	if from > 130.0:
		await p.teleport(to + (v.player_actor.global_position - to).normalized() * 60.0)
	for _k in 5:
		p.stop_on_prompt = _out_of_town()          # in the streets a prompt stands at every step
		await p.seek(to, 3.0, 25.0)
		if p.fresh_prompt() != "" and _out_of_town():
			await _meet()
		if _far(to) <= 4.0:
			break
	p.stop_on_prompt = false
	if _far(to) > 6.0:
		await p.go(to, 3.0)
	note("act", "", "I went to the mark of my errand (%d m from where I stood). %s" % [roundi(from), "I could do there: " + p.hud_prompt() if p.hud_prompt() != "" else "There was nothing there for me to do."])
	await p.idle(4.0)


## The marks on his map now, {what it says: where}: the pins of what he knows (MapKnowledge), which the page draws.
func _marks() -> Dictionary:
	var out := {}
	for m: Dictionary in MapKnowledge.of(v.session).world_pins(v.local_slot, int(v.session.chronicle.call(&"get_tick"))):
		out[String(m["label"])] = Vector3(float(m["x"]), 0.0, float(m["z"]))
	return out


var _followed := {}            # mark -> whether he has been there


func _is_door(pr: String) -> bool:
	return ["enter", "go down", "go in", "climb"].any(func(x: String) -> bool: return pr.containsn(x))


## Before what stands at `at`: the words the screen has for it ("" = none). `want`: words they must have.
func _stand_before(at: Vector3, want := "") -> String:
	await come(at, 1.8)
	for k in 9:
		if v._is_any_modal_open():                 # the bridge's warden, or whoever else steps up
			await close()
		p.look_at(at)
		await p.frames(4)
		var pr := p.hud_prompt()
		if pr != "" and not pr.contains("Flagon") and (want == "" or pr.contains(want)):
			return pr
		var a := TAU * k / 8.0
		await p.walk_keys(at + Vector3(sin(a), 0, cos(a)) * 1.8, 0.5, 2.0)
	return ""


var goes_along := true             # "You go with them and are there in 2 days": the days between pass behind the card


## The answers he passes over while another is left.
func _puts_off() -> Array:
	return ["leave", "close", "later", "give_up"] + ([] if goes_along else ["story:along"])


## E, and the card heard out: the first answer that is no "later", until none is left.
func _hear_out(src: String) -> void:
	await p.key("E")
	await p.frames(10)
	var known: Array = []
	for _d in 5:
		var w := card_words()
		if w.is_empty():
			break
		show(src, w.filter(func(t: String) -> bool: return t.length() < 12 or not known.has(t)))
		known = w
		var pick := ""
		var said := ""
		for id: String in p.card_ids():
			var b: Button = v.hud_orchestrator.interaction_card.call(&"choice_button", id) as Button
			if pick == "" and b != null and not b.disabled and not id in ["no", "refuse"] and not _puts_off().any(func(x: String) -> bool: return id.contains(x)):
				pick = id
				said = b.text
		if pick == "" or not await p.press_card(pick):
			break
		note("act", "", "I said: " + said)
		await p.frames(10)
	await close()


## What he took on put a mark on his map: he goes there, speaks with whoever stands there and takes the first answer that is
## no "later"; what that brings on the map he follows too, down under the hills and home again. `asker_only`: no further than to
## whoever asked (the first evening).
func follow_marks(asker_only := false) -> void:
	p.doing = "following the errand's mark"
	for _k in 6:
		var next := ""
		var marks := _marks()
		for k: String in _followed:
			if not _followed[k] and marks.has(k) and (not asker_only or ValleyWaysDown.of(v).spots(v).any(func(x: Dictionary) -> bool: return _flat(x["pos"], marks[k]) < 2.0)):
				next = k
				break
		if next == "":
			break
		_followed[next] = true
		var at: Vector3 = marks[next]
		var far := _far(at)
		if far > 900.0:
			note("act", "", "The mark (%s) lies %d m off. I did not go." % [next, roundi(far)])
			continue
		if _down_on == day and _flat(at, v.world.barrow_pos) < 4.0:
			continue                                  # the same door by another mark, and he has been
		if far > 130.0:
			await p.teleport(at + (v.player_actor.global_position - at).normalized() * 60.0)
		await folk_round(at, 25.0)
		if stands_his_ground and not p.nearest_foe(30.0).is_empty():
			await _clear(next)
		var pr := await _stand_before(at)
		if pr == "":
			note("act", "", "I went to the mark on my map (%s), and there was nothing there for me to do." % next)
			continue
		if _is_door(pr):
			note("act", "", "I followed the mark on my map (%s) and stood before it: %s" % [next, pr])
			if WaysDown.job_state(v.session, v.local_slot, "lamp") == "taken" and _flat(at, v.world.barrow_pos) < 4.0:
				await go_down()
		else:
			await _hear_out("At the mark on my map (%s)" % pr)
		var now := _marks()
		for k: String in now:
			if not marks.has(k) and not _followed.has(k):
				_followed[k] = false


var stands_his_ground := false      # a fighter: what bars the place his mark names is fought


## Fights whatever is near till nothing is, he is down, or he has had enough (under a quarter of his health he goes).
func _clear(what: String) -> void:
	for _k in 6:
		if p.nearest_foe(30.0).is_empty() or v.player_actor.hp < 25.0:
			break
		var r := await p.fight(40.0, what)
		note("act", "", "I fought (%s). Health %d before, %d after%s." % [what, r.hp0, r.hp1, "; I was beaten down" if r.downed else ""])
		if r.downed:
			break


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


var _down_on := -1             # the day he was last under the hills
var _greeted := {}


## Whoever stands about because of what he took on, near `at`: each is heard out, and again when they have something new to say.
func folk_round(at := Vector3.ZERO, within := 70.0) -> void:
	for f: Dictionary in ValleyWaysDown.of(v).folk(v):
		var k := str([f["folk"], WaysDown.folk_body(v.session, v.local_slot, String(f["id"]), String(f["folk"]))])
		if _greeted.has(k) or _flat(f["pos"], at) > within:
			continue
		var pr := await _stand_before(f["pos"], WaysDown.say(v.session, String(f["id"]), String(f["row"]["prompt"])).trim_prefix("[@interact] "))
		if pr == "":
			p.log_row("wanted to speak with " + String(f["folk"]), "no words for it, HUD '%s'" % p.hud_prompt())
			continue
		_greeted[k] = true
		await _hear_out("Somebody stood there (%s)" % pr)
		_greeted[str([f["folk"], WaysDown.folk_body(v.session, v.local_slot, String(f["id"]), String(f["folk"]))])] = true


## Down by the door he stands at, to what he was sent for, and up again.
func go_down() -> void:
	p.doing = "under the hills"
	var n0 := p.toasts.size()
	var t0 := Time.get_ticks_msec()
	var hp0 := v.player_actor.hp
	_down_on = day
	await p.key("E")
	await p.frames(40)
	if not v._in_dungeon:
		note("act", "", "I pressed the key and did not get down.")
		return
	note("act", "", "I went down.")
	for t: Dictionary in p.toasts.slice(n0):
		note("act", "", "On the screen: \"%s\"" % t.text)
	p.log_row("down", "", "key")
	var from := v.world.dungeon_entrance_world()
	var at := ValleyWaysDown.lamp_pos(v.world)
	var left := await _by_the_ways(at, 1.4, t0)
	var pr := p.hud_prompt()
	if v._in_dungeon and left <= 2.2 and pr != "":
		n0 = p.toasts.size()
		await p.key("E")
		await p.frames(20)
		note("act", "", "I pressed the key (%s)." % pr)
		for t: Dictionary in p.toasts.slice(n0):
			note("act", "", "On the screen: \"%s\"" % t.text)
	elif v._in_dungeon:
		note("act", "", "I did not get as far as what I came for, and turned round.")
	if v._in_dungeon:
		left = await _by_the_ways(from, 1.0, t0 + 120000)
		p.look_at(from)
		await p.frames(4)
		if left <= 2.0:
			n0 = p.toasts.size()
			await p.key("E")
			await p.frames(40)
			if not v._in_dungeon:
				note("act", "", "I came up again. Health %d before, %d after." % [roundi(hp0), roundi(v.player_actor.hp)])
	if v._in_dungeon:
		note("fault", "", "I am still below.")
	p.log_row("up", "below %d s, in dungeon %s" % [(Time.get_ticks_msec() - t0) / 1000, str(v._in_dungeon)], "key")
	await p.idle(2.5)
	await close()
	if not v._in_dungeon and WaysDown.job_state(v.session, v.local_slot, "lamp") == "found":
		await folk_round(v.world.barrow_pos, 25.0)      # who sat there as he went in sees him come up
	if bool(TownSights.record(v.session, v.local_slot).get("tied", false)):
		await read_square(true)


## Along the barrow's own ways by held keys, striking what comes near. Metres still to go.
func _by_the_ways(to: Vector3, stop: float, since: int) -> float:
	var w := v.world
	var seq := int(v.get(&"_defeat_seq"))
	var zero := w.dungeon_world_pos(Vector3.ZERO)
	while v._in_dungeon and _flat(v.player_actor.global_position, to) > stop and Time.get_ticks_msec() - since < int(DOWN_S * 1000.0):
		if int(v.get(&"_defeat_seq")) != seq or v.player_actor.downed_t >= 0.0 or v.player_actor.dead:
			note("act", "", "I was beaten down in the dark.")
			await p.idle(12.0)
			break
		if not p.nearest_foe(3.2).is_empty():
			var hp0 := v.player_actor.hp
			var t1 := Time.get_ticks_msec()
			while not p.nearest_foe(3.4).is_empty() and Time.get_ticks_msec() - t1 < 25000 and v.player_actor.downed_t < 0.0 and int(v.get(&"_defeat_seq")) == seq:
				p.look_at(p.nearest_foe(3.4)["pos"])
				await p.click_left(3)
				await p.frames(8)
			note("act", "", "I fought below. Health %d before, %d after." % [roundi(hp0), roundi(v.player_actor.hp)])
			continue
		var next := to
		for q: Vector3 in w.dungeon_bestiary.paths.way((v.player_actor.global_position - zero) * 16.0, (to - zero) * 16.0):
			var at := w.dungeon_world_pos(q + Vector3(0.5, 0.0, 0.5))
			if _flat(v.player_actor.global_position, at) > 1.6:
				next = at
				break
		await p.walk_keys(next, 0.7, 1.5)
	return _flat(v.player_actor.global_position, to) if v._in_dungeon else 999.0


func _ended_below() -> bool:
	return WaysDown.state(v.session, v.local_slot).get("jobs", {}).values().any(func(r: Dictionary) -> bool: return String(r["state"]) == "done" and int(r["day"]) == WaysDown.today(v.session))


## The notice said whom to ask and where, and the screen says who asks for him next: he goes there, hears it out and gives the
## first answer that takes him on (never "later" or "leave it"). At most four people at a time; whom he misses he misses.
var every_story := false          # keeps the appointments of every line that has begun, not only of what he took on himself


## What he has said he will do with his own hands (loaves to hand out, barrels to carry): the mark shows each piece, he goes there and does it by key.
func with_own_hands() -> void:
	var stories: Object = ValleyLife.of(v).provider("stories")
	for _i in 12:
		var mine: Array = (stories.call(&"works", v) as Array).filter(func(w: Dictionary) -> bool: return every_story or String(w["line"]) == took_line)
		if mine.is_empty():
			return
		var ask := String(StoryEngine.hands_of(StoryEngine.of(v.session).run_of(v.local_slot, String(mine[0]["line"]))).get("prompt", "")).trim_prefix("[@interact] ")
		var at: Vector3 = mine[0]["pos"][0]
		await close()
		await come(at, 1.4)
		for k in 9:
			p.look_at(at)
			await p.frames(4)
			if p.hud_prompt().contains(ask):
				break
			var a := TAU * k / 8.0
			await p.walk_keys(at + Vector3(sin(a), 0, cos(a)) * 1.4, 0.5, 2.0)
		if not p.hud_prompt().contains(ask):
			note("act", "", "A piece of my work is there, and I cannot get at it: %s." % ask)
			return
		await p.key("E")
		await p.frames(8)
		note("act", "", "I did it: %s." % ask)


func follow_errand() -> void:
	if took_line == "" and not every_story:
		return
	p.doing = "following the errand"
	var stories: Object = ValleyLife.of(v).provider("stories")
	var heard := {}
	for _k in 6:
		await with_own_hands()
		var spot := {}
		for s: Dictionary in stories.call(&"spots", v):
			if spot.is_empty() and String(s.get("line", "")) != "" and (every_story or String(s["line"]) == took_line) and not heard.has(String(s["at"]) + str(s.get("who", {}))):
				spot = s
		if spot.is_empty():
			break
		var at: Vector3 = spot["pos"]
		var line := String(spot["line"])
		heard[String(spot["at"]) + str(spot.get("who", {}))] = true
		await come(at, 1.6)
		var ok := false
		for k in 9:
			p.look_at(at)
			await p.frames(4)
			if String(v.interact_target().get("id", "")).ends_with(line) and p.hud_prompt() != "":
				ok = true
				break
			var a := TAU * k / 8.0
			await p.walk_keys(at + Vector3(sin(a), 0, cos(a)) * 1.8, 0.5, 2.0)
		if not ok:
			note("act", "", "I went to where %s should be and could not speak with them." % String((spot.get("who", {}) as Dictionary).get("name", "somebody")))
			continue
		var pr := p.hud_prompt()
		await p.key("E")
		await p.frames(10)
		var before: Array = []
		for _d in 5:
			var w := card_words()
			if w.is_empty():
				break
			show("My errand (%s)" % pr, w.filter(func(t: String) -> bool: return t.length() < 12 or not before.has(t)))
			before = w
			var pick := ""
			var said := ""
			for id: String in p.card_ids():
				var b: Button = v.hud_orchestrator.interaction_card.call(&"choice_button", id) as Button
				if pick == "" and b != null and not b.disabled and not id in ["no", "refuse"] and not _puts_off().any(func(x: String) -> bool: return id.contains(x)):
					pick = id
					said = b.text
			if pick == "":
				break
			if not await p.press_card(pick):
				break
			note("act", "", "I said: " + said)
			await p.frames(10)
		await close()


# ------------------------------------------------------------------ the roads

func _out_of_town() -> bool:
	return Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).length() > 55.0


func road_walk(which: int, max_s: float, until_min := -1) -> void:
	var spl: Dictionary = v.world.landscape.get(&"road_splines")
	var ids: Array = spl.keys().filter(func(id: Variant) -> bool:
		return Array(spl[id]).any(func(q: Vector2) -> bool: return q.length() > 130.0))
	ids.sort()
	if ids.is_empty():
		return
	var id := String(ids[which % ids.size()])
	var pts: Array = Array(spl[id])
	if (pts[0] as Vector2).length() > (pts[-1] as Vector2).length():
		pts.reverse()
	var way: Array = []
	for q: Vector2 in pts:
		if way.is_empty() or (way[-1] as Vector2).distance_to(q) > 12.0:
			way.append(q)
	var t0 := Time.get_ticks_msec()
	var i := 0
	var step := 1
	var far := 0.0
	var lost := 0
	note("act", "", "I took a road out of town.")
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0) and lost < 25:
		if until_min >= 0 and p.tick() >= until_min:
			break
		var to := Vector3((way[i] as Vector2).x, 0, (way[i] as Vector2).y)
		p.doing = "on the road %s, toward (%d,%d)" % [id, int(to.x), int(to.z)]
		p.stop_on_prompt = _out_of_town()
		var left := await p.walk_keys(to, 3.0, 30.0, true)
		if _out_of_town() and p.fresh_prompt() != "":
			if _is_door(p.hud_prompt()):          # a hole in the ground is no errand of the road's
				p.tried_prompts[p.hud_prompt()] = p.played_min()
				continue
			await _meet()
			continue
		if v._is_any_modal_open():
			show("On the road", words_now())
			await close()
		if _out_of_town() and not p.nearest_foe(18.0).is_empty():
			var r := await p.fight(25.0, "on the road")
			note("act", "", "I fought. Health %d before, %d after%s." % [r.hp0, r.hp1, "; I was beaten down" if r.downed else ""])
		if left > 6.0:
			left = await p.seek(to, 3.0, 12.0)
			if left > 6.0:
				lost += 1
				await p.go(to, 3.0)
		far = maxf(far, Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).length())
		if i + step < 0 or i + step >= way.size() or (step < 0 and (way[i] as Vector2).length() < 95.0):
			step = -step
		i = clampi(i + step, 0, way.size() - 1)
	p.stop_on_prompt = false
	note("act", "", "I turned back to town. I had been %d m out." % roundi(far))
	p.log_row("the road " + id, "far %d m, stuck %d" % [roundi(far), lost], "keys")


func _meet() -> void:
	var pr := p.hud_prompt()
	await p.interact("(on the road)")
	note("met", pr, "")
	if ValleyTalk.of(v).is_open():
		await _converse("road:" + pr)
		return
	if not v._is_any_modal_open():
		return
	var w := words_now()
	show("On the road (%s)" % pr, w)
	var ids := p.card_ids()
	var pick := QP.choose(ids, ["talk", "ask", "listen", "news", "help", "share", "pay", "give", "wait"], ["fight", "attack", "steal", "rob", "kill", "burn", "enter", "descend", "sell", "buy", "travel", "ride"])
	if pick != "":
		var said := ""
		var card: Control = v.hud_orchestrator.interaction_card
		for k in 12:
			var b: Button = card.call(&"choice_button_at", k) as Button
			if b != null and String(b.get_meta(&"choice_id", "")) == pick:
				said = b.text
		await p.press_card(pick)
		await p.frames(10)
		note("act", "", "I answered: " + said)
		var after := card_words().filter(func(t: String) -> bool: return not w.has(t))
		if not after.is_empty():
			show("Then", after)
	await close()


# ------------------------------------------------------------------ the Flagon

func _at_flagon() -> bool:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	if FlagonDoor.of(v).own_hall():      # in by the open door; the bed is asked for at the bar's end
		if (v.player_actor.global_position - door).dot(od) > -0.5:
			await come(door + od * 2.0, 0.6)
			await p.walk_keys(door - od * 1.4, 0.4, 5.0)
		var bar := FlagonDoor.of(v).rest_point(Vector3.ZERO)
		var words: String = String(ScreenWordsT.w("valley.hall.prompt_bed")).to_lower()
		for _t in 3:
			await p.walk_keys(bar, 0.4, 6.0)
			p.look_at(FlagonHall.of(v).at("bed"))
			await p.frames(45)
			if p.hud_prompt().to_lower().contains(words):
				return true
		p.how["step"] += 1
		return await QP.LJ.stand_for_rest(self, v, 4)      # a crowd in the way: the driver's own steps
	await come(door + od * 2.0, 0.6)
	for k in 10:
		p.look_at(door + od * 10.0)
		await p.frames(3)
		if p.hud_prompt().containsn("rest"):
			return true
		var a := TAU * k / 9.0
		await p.walk_keys(door + od * 2.0 + Vector3(sin(a), 0, cos(a)) * 1.5, 0.4, 3.0)
	return false


## E at the Flagon and `what` on its card ("wait_hour", "wait_dusk", "sleep"). Minutes passed.
func flagon(what: String) -> int:
	var t0 := p.tick()
	if not await _at_flagon():
		note("act", "", "I found no way to ask for a bed at the Flagon.")
		return 0
	await p.key("E")
	await p.frames(10)
	var rq := ValleyRest.of(v)
	if rq.card_open():
		if what == "sleep":
			show("The Sunken Flagon", card_words())
		if rq.choice_ids().has(what):
			rq._card.choice_selected.emit(what)
			await p.frames(12)
	await close()
	return p.tick() - t0


## Sits in the common room until the clock says `hour`.
func wait_until(hour: float) -> void:
	for _k in 14:
		var m := posmod(p.tick(), 1440)
		if m >= int(hour * 60.0) or m < 5 * 60:
			return
		if await flagon("wait_dusk" if hour >= 18.0 and m < 16 * 60 else "wait_hour") < 5:
			await p.idle(5.0)


func bed() -> void:
	p.doing = "to bed"
	await wait_until(20.0)
	for _k in 4:
		var c0 := p.purse()
		if await flagon("sleep") >= 200:
			note("act", "", "I slept at the Flagon for %d copper and woke at %s." % [c0 - p.purse(), _clock()])
			break
	day += 1
	talked.clear()
	await p.frames(180)
	var up := card_words()
	if not up.is_empty():                   # something was waiting to be told to him as he woke
		show("As I got up", up)
		await close()
	state()


func state() -> void:
	note("state", "", "Purse %d, health %d%s. My errands: %s" % [p.purse(), roundi(v.player_actor.hp), ", " + p.needs() if p.needs() != "" else "", ", ".join(PackedStringArray(p.quests())) if not p.quests().is_empty() else "none"])


# ------------------------------------------------------------------ what the code knows

func probe(label: String) -> void:
	var s := v.session
	var ch: Object = s.chronicle
	var town := {}
	for x: Variant in ch.call(&"get_settlements"):
		if int((x as Dictionary).get("id", 0)) == s.active_settlement_id:
			town = (x as Dictionary).duplicate()
	out.probe[label] = {"date": String(ch.call(&"get_date")), "town": town, "realms": ch.call(&"get_realms"), "n_settlements": (ch.call(&"get_settlements") as Array).size(),
		"prices": ch.call(&"get_settlement_prices", s.active_settlement_id), "situations": ch.call(&"get_active_situations", s.active_settlement_id),
		"overrides": s.game_session.config_overrides, "purse": p.purse(), "hp": roundi(v.player_actor.hp), "how": p.how.duplicate(), "items": p.items(), "clock": p.clock_str()}


func write_all() -> void:
	out["how"] = p.how
	out["errors"] = {"count": p.trap.count, "lines": p.trap.lines}
	out["stuck"] = p.stuck_spots
	DirAccess.make_dir_recursive_absolute(String(opt.out))
	var f := FileAccess.open(String(opt.out).path_join(String(opt.tag) + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " ", false))
	f.close()


# ------------------------------------------------------------------ the three days

func _boot() -> bool:
	var tmp := OS.get_user_data_dir().path_join("blind_" + String(opt.tag))
	DirAccess.make_dir_recursive_absolute(tmp)
	ValleyArrival.ask_without_window = true
	FD.rooms = RoomsSwitch.NEW_JOURNEYS      # what a journey of today gets: the evening in the town's own hall
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, String(opt.tag))
	FlagonDoor.one_verb = true
	await _raw(4)
	var menu := launcher.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await _raw(3)
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = int(opt.seed)
	await _raw(2)
	var card := menu.find_child("RealmCard_" + String(opt.preset), true, false)
	var b := card.find_child("Choose", true, false) as Button if card != null else null
	if b == null:
		print("BLIND BOOT FAILED: no world card")
		return false
	b.pressed.emit()
	await _raw(3)
	var page: Array = []
	_texts(menu, page, 200)
	out.meta = {"preset": String(menu.get(&"schema_config").active_preset_id), "seed": opt.seed, "new_journey_text": page}
	var t0 := Time.get_ticks_msec()
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	await _raw(8)
	for _i in 30:
		await physics_frame
	out.meta["boot_ms"] = Time.get_ticks_msec() - t0
	v = launcher.active_world as LivingValley
	if v == null or v.session == null:
		var st := menu.find_child("WizardStatusLabel", true, false) as Label
		print("BLIND BOOT FAILED: %s" % (st.text if st != null else "no valley"))
		return false
	p.v = v
	p.j = {"ok": true, "launcher": launcher, "v": v, "tmp": tmp}
	p.t0_tick = p.tick()
	process_frame.connect(_ears)
	if not FlagonDoor.of(v).own_hall():
		FlagonDoor.of(v).set_physics_process(false)
	var t1 := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t1 < 60000:
		await p.frames(1)
	if ValleyOrientation.is_asking(v):
		await p.idle(2.0)              # he reads it; the card is deaf to a key for its first moments
		var panel: RoadChoicePanel = ValleyOrientation.of(v)._choice
		var w: Array = []
		_texts(panel, w, 40)
		show("The card on my arrival", w)
		note("act", "", "I gave the first answer.")
		panel.buttons[0].pressed.emit()
		await p.frames(20)
	await p.frames(90)
	p._prev = p.state()
	return true


func _run() -> void:
	p = QP.new(self, String(opt.tag))
	var wall := Time.get_ticks_msec()
	if not await _boot():
		quit(1)
		return
	if v._is_any_modal_open():
		show("Another card", words_now())
		await close()
	var rest: Array = []
	_texts(p.j.launcher, rest, 700)
	for t: String in rest:
		_rest[t] = true
	note("act", "", "What stands on my screen: " + " | ".join(PackedStringArray(rest.slice(0, 30))))
	probe("arrival")
	state()
	var road_s := float(opt.road_s)
	# ---- the first day
	await look_round()
	p.doing = "walking to the town"
	await p.go(Vector3(0, 0, -8), 3.0)
	await read_square()
	await talk_round(2, 90.0)
	await read_board(true)
	await read_stall(true)
	await talk_round(4, 120.0)
	await read_pages()
	probe("day1")
	write_all()
	await wait_until(18.0)
	await p.go(Vector3(0, 0, -8), 3.0)
	await talk_round(2, 60.0)
	await follow_errand()
	await follow_marks(true)
	print("== DAY 1 done %s, wall %d s" % [p.clock_str(), (Time.get_ticks_msec() - wall) / 1000])
	await bed()
	# ---- the second
	await read_board(true)
	await read_square(true)
	await talk_round(5, 130.0)
	await wait_until(8.0)
	await read_stall(true)
	await answer_caller()
	await try_errand()
	await road_walk(0, road_s)
	await wait_until(20.0)
	var due := StoryEngine.of(v.session)
	if took_line != "" and String(due.stage_of(due.run_of(v.local_slot, took_line)).get("hours", "")) == "night":
		await wait_until(21.3)
	await p.frames(240)
	await folk_round()
	if _ended_below():                     # the evening of the day it ended: what the town makes of it
		await read_board(false)
		await talk_round(3, 90.0)
	await follow_errand()                  # who is told that somebody waits for him after dark goes there before he walks out
	note("act", "", "I went out again after dark, at %s." % _clock())
	await road_walk(0, road_s * 1.4, p.tick() - posmod(p.tick(), 1440) + 23 * 60)
	probe("day2")
	write_all()
	print("== DAY 2 done %s, wall %d s" % [p.clock_str(), (Time.get_ticks_msec() - wall) / 1000])
	await bed()
	# ---- the third
	await read_board(true)
	await read_square(true)
	await talk_round(4, 120.0)
	await wait_until(8.0)
	await read_stall(true)
	await follow_errand()
	if WaysDown.job_state(v.session, v.local_slot, "lamp") == "taken":      # beaten or late the day before: once more
		for k: String in _marks():
			_followed[k] = _followed.get(k, false) and _flat(_marks()[k], v.world.barrow_pos) > 4.0
		await follow_marks()
	await folk_round()
	await road_walk(1, road_s)
	await read_pages()
	await wait_until(18.5)
	await p.go(Vector3(0, 0, -8), 3.0)
	await talk_round(3, 90.0)
	await answer_caller()
	await follow_errand()
	await folk_round()
	if took_line == "" and not WaysDown.state(v.session, v.local_slot).get("jobs", {}).is_empty():      # how the rail and the board have it now
		await read_square(true)
		await read_board(false)
	probe("day3")
	await bed()
	write_all()
	print("== DONE %s: wall %d s, errors %d, how %s, clock %s" % [opt.tag, (Time.get_ticks_msec() - wall) / 1000, p.trap.count, str(p.how), p.clock_str()])
	await p.finish()
	quit(0)
