extends SceneTree
## Cloud T (docs/cloud/t/SEVEN_LIVES.md): the first hour of an existing life, played from the title by keys and mouse alone. One life a run:
## `-- life=noble | ruler | merchant | craft | guard | priest | beggar` (X's seven, data/themes/fantasy/lives/own_life.json); the runner's list has
## one thin file a life (test_seven_lives_<life>.gd), since its rows take no words of their own.
##   SL1  the title, New Journey, the seed typed, the person chosen on the page, Begin: every button pressed by the pointer
##   SL2  he wakes where that life wakes, and something on the screen says who he is
##   SL3  he is called, or told, one matter, within CALLED_S of waking; who spoke and when is written down
##   SL4  he says yes by the number that stands before that row
##   SL5  a goal line and a mark stand, and they mean the same place
##   SL6  he gets to the mark by W; time and metres are written down
##   SL7  he does what is asked there as far as the first hour holds: after E and his answers the goal moves on, leg after leg, till the matter is done HOUR_S is up, or the line itself says "tomorrow"
##   SL8  he comes back to whoever sent him, and they say a word of it
##   SL9  PLANTED and watched: no frame of the whole hour set him further than a man steps; the watch sees a body set three metres aside
##   SL0  no SCRIPT ERROR
## The hands are keys_walker.gd: keys through Input.parse_input_event, the camera by mouse motion, the page's rows by their numbers; he is set
## nowhere, no function of the game is called that acts, the clock is left alone. He reads the prompt, the page's words and rows, the goal line,
## the mark (ValleyHUD.goal, which the banner, the compass and the map draw) and sees where whoever stands before him is. He sees what is solid
## round him without turning his head: that is more than a player sees in a house, and less on a hill.
## What the run checks against (ValleyOwnLife's record, the journal) is read, never written.
## `seed=N` another world (3). `plant=leap`: once on his way he is set four metres on: SL9 must be red. `plant=mark`: the mark is read 25 m beside
## the place it has: SL5 must be red, where the line names somebody.
##   godot --headless --fixed-fps 60 --path game --script res://tests/life/test_seven_lives_by_keys.gd -- life=guard

const KW := preload("res://tests/life/keys_walker.gd")
const Facts := preload("res://world/ownlife/own_life_facts.gd")
const CALLED_S := 45.0
const WAIT_S := 300.0                 # so long he waits for a mark: four hours of the valley's clock
const HOUR_S := 900.0                 # his first hour at the keys is cut here: fifteen minutes of play are five hours of the valley's clock
const FORBIDDEN := ["teleport" + "_player(", "actor.global_position" + " =", ".pressed" + ".emit", "choice_selected" + ".emit", "advance_" + "minutes", "advance_to" + "_hour", "cam_yaw" + " =", "LJ" + ".walk_to", "LJ" + ".stand", "action" + "_press("]
const LIVES := {
	"noble": {"folk": "rule", "words": ["noble"]},
	"ruler": {"way": "ruler"},
	"merchant": {"folk": "trades", "words": ["merchant"]},
	"craft": {"folk": "trades", "words": ["artisan", "smith", "craft"]},
	"guard": {"folk": "watch", "words": ["guard", "soldier"]},
	"priest": {"folk": "learned", "words": ["priest"]},
	"beggar": {"folk": "poor", "words": ["beggar"]},
}
const NOT_HIS := ["leave", "close", "farewell", "bye", "refuse", "no", "later", "steal", "attack", "charm", "bribe", "threat", "lift", "seize", "accept", "laws"]       # (seize: he takes nobody's loom while there is another way)

var life := "noble"
var seed_val := 3
var plant := ""
var p: KW
var _n := 0
var _fails := 0
var _rows: Array = []
var _name := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")                          # the country, as the shipped game has it
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("life="):
			life = a.trim_prefix("life=")
		elif a.begins_with("seed="):
			seed_val = int(a.trim_prefix("seed="))
		elif a.begins_with("plant="):
			plant = a.trim_prefix("plant=")
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> bool:
	_n += 1
	_fails += int(not good)
	_rows.append([id, good, what])
	print("  %s %s %s: %s -- %s" % ["PASS" if good else "FAIL", id, life, what, str(detail).left(900)])
	return good


func _rec() -> Dictionary:
	return ValleyOwnLife.record(p.v)


func _run() -> void:
	p = KW.new(self, "seven_" + life)
	var bad: Array = []
	for f: String in ["res://tests/life/keys_walker.gd", "res://tests/life/test_seven_lives_by_keys.gd"]:
		var src := FileAccess.get_file_as_string(f)
		for w: String in FORBIDDEN:
			if src.contains(w):
				bad.append("%s in %s" % [w, f.get_file()])
	var w0 := KW.Watch.new()
	w0.see(Vector3.ZERO)
	var steps := w0.see(Vector3(0.12, 0.0, 0.0)) == ""
	_ok("SL9a", bad.is_empty() and steps and w0.see(Vector3(3.12, 0.0, 0.0)) == "leap", "PLANTED: the watch passes a step and catches a body set three metres aside; no hand of this run is a forbidden one", bad)
	await _play()
	_end()


func _end() -> void:
	p.let_all_go()
	_ok("SL9", p.watch.leaps.is_empty() and p.watch.walked > 1.0, "nothing set him anywhere: %.0f m on his own feet, %d doors of the game's own" % [p.watch.walked, p.watch.doors.size()], p.watch.leaps)
	_ok("SL0", p.errors.lines.is_empty(), "no script of the game went wrong", p.errors.lines)
	print("ENGINE ERRORS (no verdict): %s" % str(p.errors.others))
	print("STUCK %d: %s" % [p.stuck.size(), str(p.stuck)])
	print("PAGES that opened by themselves: %s" % str(p.pages))
	print("GOALS: %s" % str(p.goals))
	print("CLICKS that failed: %s" % str(p.bad_clicks))
	print("KEYS: %d presses %s, %d clicks; %.0f s of play" % [p.presses, str(p.keys_used), p.clicks, p.secs()])
	print("TABLE %s seed %d | %s" % [life, seed_val, " | ".join(PackedStringArray(_rows.map(func(r: Array) -> String: return "%s %s" % [r[0], "ok" if r[1] else "RED"])))])
	print("SEVEN LIVES %s: %d/%d passed" % [life, _n - _fails, _n])
	OS.remove_logger(p.trap)
	OS.remove_logger(p.errors)
	quit(1 if _fails > 0 else 0)


func _play() -> void:
	var l: Dictionary = LIVES.get(life, {})
	var b: Dictionary = await p.begin_as(l.get("words", []), String(l.get("folk", "")), seed_val, String(l.get("way", "")))
	if not _ok("SL1", bool(b["ok"]) and int(b.get("seed", -1)) == seed_val and p.bad_clicks.is_empty(), "from the title into the life by the buttons", b):
		return
	# ---- he wakes
	var t_in := p.secs()
	for _i in 1800:
		if not _rec().is_empty():
			break
		await process_frame
	if _rec().is_empty():
		_ok("SL2", false, "he wakes in that life", "no life began within 30 s; journey.own_life '%s'" % str((p.v.session.journey as Dictionary).get("own_life", "-")))
		return
	await p.idle(0.7)
	p.watching = true
	p.watch.was = p.pos()
	p.watch.walked = 0.0
	var t0 := p.secs()
	var r := _rec()
	var me := p.pos()
	_name = String(((p.v.session.journey as Dictionary).get("background", {}) as Dictionary).get("character_name", ""))
	print("  WAKES %s at %s, %.1f s after the load, clock %s; record %s" % [_name, me.snappedf(0.1), t0 - t_in, p.clock_str(), str(r)])
	var where := _wakes_right(r, me)
	if life == "ruler":                                              # New Journey's card told him what his treasury holds: is it so? (INFO)
		for rm: Dictionary in p.v.session.chronicle.get_realms():
			if int(rm["leader"]) == int(p.v.session.journey.get("person_id", 0)):
				print("  INFO his realm %s: treasury %s; the card said: %s" % [rm["name"], rm.get("treasury"), b.get("crown", "")])
	# ---- he is called: he stands and looks round, as somebody who has just woken does
	var heard := ""
	var t_call := -1.0
	var t_open := -1.0
	var who := String(r["caller"])
	while p.secs() - t0 < CALLED_S and not p.open():
		await process_frame
		var c := p.talk().first.calling(ValleyOwnLife.KEY)
		if c != "" and t_call < 0.0:
			t_call = p.secs() - t0
			print("  CALLED at %.1f s: '%s'" % [t_call, c])
		if t_call >= 0.0 and p.secs() - t0 > t_call + 4.0:
			break
	var fig: Node3D = ValleyOwnLife.of(p.v).figure
	var walked_to := 0.0
	if not p.open() and is_instance_valid(fig):
		walked_to = KW.flat(p.pos(), fig.global_position)
		print("  the caller stands %.1f m off at %s; prompt '%s', goal '%s'" % [walked_to, fig.global_position.snappedf(0.1), p.prompt(), p.goal()])
		await p.walk(fig.global_position, 1.7, 30.0, false)
		await p.look_to(fig.global_position)
		await p.idle(2.5)
		if not p.open():
			print("  he stands before them, prompt '%s'" % p.prompt())
			await p.key(KEY_E)
			await p.idle(1.0)
	if p.open():
		t_open = p.secs() - t0
		await p.idle(1.0)
		heard = p.page_words()
	print("  HEARD at %.1f s, from '%s': %s" % [t_open, p.talk().talking_key, heard])
	for q: Dictionary in p.rows():
		print("    ROW %d %s: %s" % [q["n"], q["id"], q["text"]])
	var named := ""
	for t: String in p.words_seen:
		if float(p.words_seen[t]) >= t_in and (t.contains(_name.get_slice(" ", 0)) or t.to_lower().contains("you live as") or (l.get("words", ["ruler", "liege", "crown"]) as Array).any(func(w: String) -> bool: return t.to_lower().contains(w))):
			named = "%.0f s: %s" % [float(p.words_seen[t]) - t0, t]
			break
	_ok("SL2", where[0] and named != "", "he wakes %s, and the screen says who he is" % where[1], "%s at %s | told: '%s'" % [_name, me.snappedf(0.1), named])
	r = _rec()
	var title := String(r.get("title", ""))
	var matter := String(r.get("matter", ""))
	_ok("SL3", heard != "" and p.talk().talking_key == ValleyOwnLife.KEY and matter != "" and t_open <= CALLED_S, "%s calls at %.0f s and tells him of '%s' at %.0f s (he walked %.1f m to them)" % [who, t_call, title, t_open, walked_to], heard)
	if heard == "":
		await p.close_all()
		return
	# ---- yes
	var yes := p.rows().filter(func(q: Dictionary) -> bool: return String(q["id"]).ends_with("yes"))
	var yes_words := ""
	if not yes.is_empty():
		yes_words = String(yes[0]["text"])
		await p.take(yes[0])
		print("  he says '%s'; answer: %s" % [yes_words, p.page_words()])
	r = _rec()
	_ok("SL4", String(r.get("answer", "")) == "yes", "yes, by key: '%s'" % yes_words, [r, p.rows().map(func(q: Dictionary) -> String: return q["text"])])
	await p.idle(1.5)
	await p.close_all()
	await p.idle(3.0)
	if String(r.get("answer", "")) != "yes":
		return
	# ---- the goal and the mark
	var g := p.goal()
	var m := p.mark()
	var same := _same_place(g, m + Vector3(25.0, 0.0, 0.0) if plant == "mark" else m)
	_ok("SL5", g != "" and m.is_finite() and same[0], "goal line and mark: '%s'" % g, "mark %s, %.0f m off; %s; prompt '%s'" % [m.snappedf(0.1), KW.flat(p.pos(), m), same[1], p.prompt()])
	if not m.is_finite():
		await _wait_for_a_mark(t0)
	# ---- there, and what is asked
	if plant == "leap":
		p.v.world.call("teleport" + "_player", p.v.player_actor, p.pos() + Vector3(4.0, 0.2, 0.0))
	var first := true
	var did: Array = []
	var moved := false
	var g_first := g
	var not_today := false
	var off := 0
	for leg in 14:
		not_today = moved and RegEx.create_from_string("\\btomorrow\\b|\\bin \\w+ (days|sleeps)\\b").search(p.goal()) != null
		if not_today or p.secs() - t0 > HOUR_S or _done(matter):
			break
		g = p.goal()
		m = p.mark()
		if g == "" or not m.is_finite():
			print("  LEG %d: the goal '%s' has no mark; he waits a little" % [leg, g])
			await p.idle(6.0)
			if p.goal() == g and not p.mark().is_finite():
				did.append("no mark for '%s'" % g)
				break
			continue
		var d := KW.flat(p.pos(), m)
		p.till_goal_moves = true
		var w := await _go(p.mark, 1.9, maxf(60.0, d * 0.8), g)
		p.till_goal_moves = false
		print("  LEG %d '%s': %.0f m as the crow flies, %.0f m walked in %.0f s, %.1f m left %s" % [leg, g, d, w["m"], w["s"], w["left"], w["why"]])
		if first:
			_ok("SL6", float(w["left"]) <= 3.5 or p.goal() != g, "he is at the mark after %.0f s, %.0f m walked (%.0f m straight)" % [w["s"], w["m"], d], w)
			first = false
		if p.goal() != g:
			moved = true
			did.append("'%s' done by being there" % g)
			continue
		if float(w["left"]) > 6.0 and not p.open():
			off += 1                              # he is not there yet: what the key offers here is somebody else's business
			if off >= 3:
				did.append("could not get to '%s'" % g)
				break
			continue
		if p.mark().is_finite():
			await p.look_to(p.mark())
		await p.idle(0.8)
		if not p.open() and p.prompt() == "":
			await p.walk(p.mark, 1.1, 5.0, false)
			await p.idle(0.8)
		var pr := p.prompt()
		if not p.open():
			if pr == "":
				did.append("at '%s' nothing to press" % g)
				print("  NOTHING TO PRESS at %s, mark %s: %s" % [p.pos().snappedf(0.1), p.mark().snappedf(0.1), p._what_blocks(p.pos(), p.mark())])
				await p.idle(8.0)
				if p.goal() == g and p.prompt() == "":
					break
				continue
			await p.key(KEY_E)
			await p.idle(1.0)
		did.append("E on '%s'" % pr)
		print("  AT THE MARK of '%s' the key says '%s'" % [g, pr])
		if p.open() and p.rows().is_empty() and not p.talk().is_open():
			await _at_a_page(g, did)
		else:
			await _answer(did, matter)
		await p.idle(1.5)
		if p.goal() != g:
			moved = true
		elif did.count("E on '%s'" % pr) >= 3:
			print("  three times E on '%s' and the goal stays '%s'" % [pr, g])
			break
	if first:
		_ok("SL6", _done(matter), "he is at the mark", "no leg was walked")
	var late := p.secs() - t0 > HOUR_S
	_ok("SL7", _done(matter) or moved and (late or not_today), "what was asked: %s (%.0f s since he woke)" % ["DONE" if _done(matter) else ("all that today holds, the line itself says when: '%s'" % p.goal()) if not_today else ("the goal went from '%s' to '%s'" % [g_first, p.goal()] if moved else "the goal never moved"), p.secs() - t0], [did, p.stuck])
	if not moved and _done(matter):
		print("  INFO done without the goal line having moved")
	await _journal()
	await _back(_rec(), fig)


## The line stands and no mark with it. He does what anybody would: goes and looks where the line says ("at a market stall": he sees the stalls
## on the square), stands there and waits. How long, and what the clock says when the mark comes, is written down; the clock is left to run.
func _wait_for_a_mark(t0: float) -> void:
	await _journal()
	var t := p.secs()
	if p.goal().contains("market stall"):
		var near := Vector3.INF
		for f: Vector3 in KW.Goal._fronts(p.v):
			if not near.is_finite() or KW.flat(f, p.pos()) < KW.flat(near, p.pos()):
				near = f
		if near.is_finite():
			var w: Dictionary = await p.walk(near, 1.5, 60.0)
			print("  NO MARK: he goes to the nearest stall, %.0f m in %.0f s, %.1f m left; the key says '%s', the clock %s" % [w["m"], w["s"], w["left"], p.prompt(), p.clock_str()])
	while not p.mark().is_finite() and p.secs() - t < WAIT_S:
		await p.idle(2.0)
		if p.open():
			p.pages.append("%.0f s, waiting: %s" % [p.secs(), p.page_words().left(200)])
			print("  A PAGE OPENS while he waits: %s" % p.page_words().left(500))
			await p.close_all()
	print("  INFO the mark %s %.0f s after he had said yes, %.0f s since he woke, the clock %s; goal '%s'" % ["came" if p.mark().is_finite() else "did not come in", p.secs() - t, p.secs() - t0, _clock(), p.goal()])


func _clock() -> String:
	return "%.1f h" % TownLife.hour_of(p.v)


## The counter or the board that is open, worked with the pointer: what the goal line names is bought, or the button that speaks of it pressed.
func _at_a_page(g: String, did: Array) -> void:
	if KW.LJ.StallHand.is_open(p.v):
		var m := RegEx.create_from_string("Buy (\\d+)? ?.*?of (\\w+)").search(g)
		var why := await p.buy(m.get_string(2) if m != null else g.get_slice(" ", 1), maxi(1, int(m.get_string(1))) if m != null else 1)
		did.append("bought" if why == "" else why)
		print("  AT THE COUNTER: %s" % ("bought" if why == "" else why))
	else:
		print("  A PAGE: %s" % " | ".join(p.screen()).left(1500))
		for b: Button in p.buttons():
			var t := (b.text + " " + p.screen_words(b)).to_lower()
			if ["hand over", "hand in", "deliver", "turn in", "bring", "give"].any(func(x: String) -> bool: return t.contains(x)):
				did.append("'%s'" % b.text)
				print("  he presses '%s'" % t)
				await p.click(b)
				await p.idle(1.0)
				break
	await p.close_all()


## To the mark; whatever opens on the way is read and put away, and he goes on.
func _go(to: Variant, stop: float, max_s: float, g: String) -> Dictionary:
	var sum := {"left": INF, "s": 0.0, "m": 0.0, "why": ""}
	for _k in 6:
		var w: Dictionary = await p.walk(to, stop, max_s - float(sum["s"]))
		sum = {"left": w["left"], "s": float(sum["s"]) + float(w["s"]), "m": float(sum["m"]) + float(w["m"]), "why": w["why"]}
		if w["why"] != "page":
			break
		await p.idle(1.0)
		p.pages.append("%.0f s at %s: %s" % [p.secs(), p.pos().snappedf(0.1), p.page_words().left(200)])
		print("  A PAGE OPENS on the way: %s | rows %s" % [p.page_words().left(600), str(p.rows().map(func(q: Dictionary) -> String: return q["text"]))])
		if p.goal() != g and p.goal() != "":
			break
		await p.close_all()
	return sum


## The open page read and answered: what he was sent for first (the row with the mark of his errand), else the first row that is not a way out.
func _answer(did: Array, matter: String) -> void:
	var taken := {}
	for _t in 9:
		if not p.open():
			return
		if _done(matter):                          # he has what he came for, and takes on nothing else
			await p.close_all()
			return
		var ws := p.page_words()
		var rs := p.rows()
		print("  PAGE %s: %s" % [p.talk().talking_key if p.talk().is_open() else "card", ws.left(700)])
		for q: Dictionary in rs:
			print("    ROW %d %s: %s" % [q["n"], q["id"], q["text"]])
		var keys: Array = KW.Goal.row_keys(String(KW.Goal.tracked(p.v, p.v.local_slot).get("quest_id", "")))
		var pick := {}
		for q: Dictionary in rs:
			var id := String(q["id"])
			if taken.has(q["text"]) or NOT_HIS.any(func(x: String) -> bool: return id.get_slice(":", id.get_slice_count(":") - 1).begins_with(x) or id.begins_with(x)):
				continue
			if id.begins_with("duty:") or keys.any(func(k: String) -> bool: return id.begins_with(k)):
				pick = q
				break
			if pick.is_empty() and (not p.talk().is_open() or id.begins_with("do:") or id.contains("hook:turn_in") or id.contains("scene") or id.begins_with("row:")):
				pick = q
		if pick.is_empty():
			await p.close_all()
			return
		taken[pick["text"]] = true
		did.append("'%s'" % pick["text"])
		print("  he takes '%s'" % pick["text"])
		await p.take(pick)
		await p.idle(0.8)
	await p.close_all()


func _done(matter: String) -> bool:
	if matter == "duty":
		var d := TownDuty.record(p.v)
		return not d.is_empty() and int(d["done"]) == TownLife.today(p.v)
	return String(p.v.session.quest_log.get_entry(p.v.local_slot, matter).get("status", "")) == "completed"


func _journal() -> void:
	await p.key(KEY_J)
	await p.idle(1.0)
	print("  JOURNAL: %s" % " | ".join(p.screen()).left(1400))
	await p.close_all()


## Back to where he was told of it: whoever told him stands there by day.
func _back(r: Dictionary, was: Node3D) -> void:
	await p.close_all()
	var fig: Node3D = ValleyOwnLife.of(p.v).figure
	if not is_instance_valid(fig):
		_ok("SL8", false, "he comes back to %s" % r["caller"], "they are nowhere, at %s (was %s)" % [p.clock_str(), str(is_instance_valid(was))])
		return
	var t := p.secs()
	var at := func() -> Vector3: return ValleyOwnLife.of(p.v).figure.global_position if is_instance_valid(ValleyOwnLife.of(p.v).figure) else Vector3.INF
	var w := await _go(at, 1.8, maxf(60.0, KW.flat(p.pos(), fig.global_position) * 0.7), "~")
	var at2: Vector3 = at.call()
	if at2.is_finite():
		await p.look_to(at2)
	await p.idle(1.0)
	var pr := p.prompt()
	if not p.open():
		await p.key(KEY_E)
		await p.idle(1.2)
	var words := p.page_words() if p.talk().is_open() and p.talk().talking_key == ValleyOwnLife.KEY else ""
	print("  BACK: prompt '%s': %s" % [pr, p.page_words()])
	for q: Dictionary in p.rows():
		print("    ROW %d %s: %s" % [q["n"], q["id"], q["text"]])
	# He asks what there is to ask that is new, in case the word of it waits behind a row.
	for q: Dictionary in p.rows():
		if String(q["id"]).contains("own_life_ask"):
			await p.take(q)
			words += " " + p.page_words()
			print("  he asks: %s" % p.page_words())
			for q2: Dictionary in p.rows():
				print("    ROW %d %s: %s" % [q2["n"], q2["id"], q2["text"]])
			break
	var title := String(r.get("title", ""))
	var news := words != "" and (title != "" and words.contains(title) or _speaks_of(words, r))
	_ok("SL8", float(w["left"]) < 3.5 and news, "%s, who sent him, says a word of it when he comes back (%.0f m, %.0f s; %.0f s after waking %s)" % [r["caller"], w["m"], w["s"], t, "done" if _done(String(r["matter"])) else "not done"],
		"%.1f m left %s; prompt '%s'; words '%s'" % [w["left"], w["why"], pr, words])
	await p.close_all()


## Does what they say name anything of the matter: its title's or its offer's own names.
func _speaks_of(words: String, r: Dictionary) -> bool:
	var e: Dictionary = p.v.session.quest_log.get_entry(p.v.local_slot, String(r["matter"]))
	for w: String in (String(e.get("title", "")) + " " + String(e.get("giver_name", ""))).split(" ", false):
		if w.length() > 4 and w[0] == w[0].to_upper() and words.contains(w):
			return true
	return ["thank", "well done", "you went", "you've been", "back already", "done it"].any(func(x: String) -> bool: return words.to_lower().contains(x))


## Is he where that life wakes (docs/cloud/x/OWN_LIFE.md; the same questions as test_own_life OL1, read and not staged).
func _wakes_right(r: Dictionary, me: Vector3) -> Array:
	var l := ValleyOwnLife.life(r)
	if String(r["home"]) != "":
		var f := (ValleyLife.of(p.v).provider("property") as ValleyHomesLife).room.frame(p.v, String(r["home"]))
		return [ValleyHouseRoom.in_house(f, me), "in his own house (%s)" % r["home"]]
	if l.has("shop"):
		var shop := TownOwn.start_shop(ValleyLife.of(p.v).provider("townlife"), p.v)
		if not shop.is_empty():
			return [me.distance_to(shop["pos"]) < 3.0, "before his shop (%s)" % shop.get("name", "?")]
	if l.has("wakes_at"):
		return [me.distance_to(TownDuty._spot(p.v, {"at": l["wakes_at"]})) < 2.5, "at the %s" % l["wakes_at"][0]]
	return [false, "nowhere that belongs to that life"]


## Do line and mark mean one place: whoever the line names stands at the mark; a line that names nobody is taken by the nearest thing and said so.
func _same_place(g: String, m: Vector3) -> Array:
	if not m.is_finite():
		return [false, "no mark"]
	var near := ""
	var d := INF
	for a: ValleyResidents.Agent in p.v.ai_director.residents.agents:
		var full := g.contains(a.speaker) or Array(a.speaker.split(" ")).any(func(w: String) -> bool: return w.length() > 3 and g.contains(w))
		if full and a.phase != ValleyResidents.PH_AWAY:
			if KW.flat(a.pos, m) <= 3.0:
				return [true, "%s is at the mark" % a.speaker]
			return [false, "the line names %s, %.0f m from the mark" % [a.speaker, KW.flat(a.pos, m)]]
		if KW.flat(a.pos, m) < d:
			d = KW.flat(a.pos, m)
			near = a.speaker
	return [true, "the line names nobody of the town; nearest to the mark is %s, %.0f m (the place itself is not checked here)" % [near, d]]
