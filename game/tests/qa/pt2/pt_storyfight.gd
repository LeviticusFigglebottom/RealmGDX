extends SceneTree
## QA, SP's S09: a fight inside a great line, by blows. "What You Left Behind" from New Journey (MQ's own player finds the way:
## story_play_lib.gd, keys and clicks), up to the collector on the bridge; F5 before "Draw, then."; then the fight by real mouse and keys
## (pt_lib.duel), won or lost; what the town and the goal say after; F9 and the same fight without lifting a hand, so he loses; F9 and
## F5/F9 in the middle of it. style=guard|parry|mash|dodge. Nothing is put in place by the test.
const SPL := preload("res://tests/stories/story_play_lib.gd")
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
const TITLE := "What You Left Behind"
const WANT := ["listen", "time", "truth", "thank", "forgive"]
const AVOID := ["refuse", "wait", "pay", "pay_full", "fight", "again", "hand_over", "cast_out", "bribe", "lie", "story:leave", "close", "cost", "through", "go", "talk"]
const ON := ["say", "stand", "bury", "back"]


class AtTheBridge extends SPL:
	var stop_at := ""                 # a card with this button on it is left open for the test
	var at_card := false

	func answer_card(title: String, want: Array, avoid: Array, depth := 4) -> Array:
		if stop_at != "" and card_open() and stop_at in card_enabled():
			at_card = true
			return []
		return await super(title, want, avoid, depth)


var p: AtTheBridge
var pt: PT
var style := "guard"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func say(what: String, x: Variant = "") -> void:
	print("[S09] %s | %s | %s" % [p.clock_str(), what, str(x)])


func _hist() -> String:
	var run: Dictionary = StoryEngine.of(p.v.session).run_of(p.v.local_slot, "past")
	return "state %s stage %s ending '%s' fight %s history %s" % [run.get("state", ""), run.get("stage", ""), run.get("ending", ""), str(run.get("fight", {})), str((run.get("history", []) as Array).slice(-4))]


func _toasts(n0: int) -> String:
	return str(pt.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))


## E on the one who waits, the card read, "fight" pressed. The fighter's row in the fight ({} when none stands there).
func _draw() -> Dictionary:
	if not p.card_open():
		await p.key(KEY_E)
		await p.frames(10)
	say("the card", "%s | buttons %s" % [str(p.card_spec().get("body", "")).left(600), str(p.card_enabled())])
	var b := "fight" if "fight" in p.card_enabled() else "again"
	if not (b in p.card_enabled()):
		return {}
	await p.press_card(b)
	await p.frames(6)
	var vs := ValleyLife.of(p.v).provider(ValleyStories.NAME) as ValleyStories
	var st: Dictionary = p.v.combat_encounters.get_target_status(vs.fight_id()) if vs.fight_id() != "" else {}
	say("'%s' clicked" % b, "fighter '%s' %s; card still open %s; lock-on list %s" % [vs.fight_id(), str(st).left(400), p.card_open(), str(pt.foes().map(func(f: Dictionary) -> String: return "%s hp %s hostile %s" % [f.get("name", ""), f.get("hp", ""), f.get("hostile", "")]))])
	return st


func _after(what: String, n0: int) -> void:
	await pt.idle(3.0)
	say(what, "%s | goal '%s' | pins %s | hp %.0f purse %d | told %s" % [_hist(), p.goal(), str(p.pins().map(func(x: Dictionary) -> String: return String(x.label))), p.v.player_actor.hp, p.purse(), _toasts(n0)])


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("style="):
			style = a.trim_prefix("style=")
	p = AtTheBridge.new(self, "storyfight")
	if not await p.boot(11, ""):
		quit(1)
		return
	pt = PT.new(self, "storyfight")
	pt.v = p.v
	pt.t0_tick = pt.tick()
	p.stop_at = "fight"
	for k in 30:                                     # play_line walks from meeting to meeting; the bridge's card stops it
		await p.play_line("past", TITLE, WANT, AVOID, 1)
		if p.at_card or p.journal_state("past") in ["completed", "moot"]:
			break
	pt.v = p.v
	if not p.at_card:
		say("NOT REACHED the fight", _hist())
		quit(1)
		return
	say("reached", _hist())
	await p.close_all()
	say("weapon in hand and pack", "%s" % JSON.stringify(pt.items()))
	say("F5 before the fight", await pt.save_key())
	# 1: won by blows (up to three tries; a lost one is F9 and again)
	var won := false
	for t in 4:
		var n0 := pt.toasts.size()
		var how: String = [style, "dodge", "parry", "mash"][t]
		var foe := await _draw()
		if foe.is_empty():
			say("no foe stood there", "")
			break
		var r := await pt.duel(how, 90.0, "the collector, try %d" % (t + 1))
		say("try %d (%s)" % [t + 1, how], "foe hits %s, foe hp taken %s, his own hurts %s, kills %s, downed %s, %s s" % [r.foe_hits, r.foe_hp_taken, r.hurt_hp, r.kills, r.downed, r.secs])
		won = int(r.kills) > 0 and not bool(r.downed)
		await _after("after try %d" % (t + 1), n0)
		if won:
			break
		say("F9", await pt.load_key())
		p.v = p.launcher.get(&"active_world") as LivingValley
		pt.v = p.v
		say("after F9", _hist())
	if won:                                          # the line goes on from there, to its end
		p.stop_at = ""
		await p.play_line("past", TITLE, ON, ["pay", "cost", "story:leave", "close", "refuse"], 8)
		await _after("the line after the win", pt.toasts.size() - 5)
		await p.key(KEY_J)
		await pt.idle(1.0)
		say("journal page", pt.screen_text(900))
		await p.close_all()
	# 2: lost: he stands and is struck
	say("F9 to before the fight", await pt.load_key())
	p.v = p.launcher.get(&"active_world") as LivingValley
	pt.v = p.v
	await p.frames(20)
	say("after F9", "%s | prompt '%s'" % [_hist(), p.prompt()])
	var n1 := pt.toasts.size()
	if not (await _draw()).is_empty():
		var seq := int(p.v._defeat_seq)
		var hp0 := p.v.player_actor.hp
		await pt.idle(4.0)
		say("F5 in the middle of it", await pt.save_key())
		var end := Time.get_ticks_msec() + 120000
		while int(p.v._defeat_seq) == seq and Time.get_ticks_msec() < end:
			await pt.frames(1)
		say("he did not lift a hand", "hp %.0f -> %.0f, defeats %d -> %d, %s" % [hp0, p.v.player_actor.hp, seq, int(p.v._defeat_seq), str(p.v.last_defeat).left(400)])
		await pt.idle(5.0)
		await _after("after he lost", n1)
		say("card open by itself", p.card_line() if p.card_open() else "none; %s" % pt.panel())
		await p.close_all()
		# on from the loss: the green, one more try
		p.stop_at = "again"
		p.at_card = false
		await p.play_line("past", TITLE, [], AVOID, 3)
		if p.at_card:
			var n2 := pt.toasts.size()
			await _draw()
			var r2 := await pt.duel(style, 90.0, "one more try")
			say("one more try", "foe hits %s, hurts %s, kills %s, downed %s" % [r2.foe_hits, r2.hurt_hp, r2.kills, r2.downed])
			await _after("after it", n2)
		else:
			say("the way on from the loss was not found", "%s | goal %s" % [_hist(), p.goal()])
		say("F9 (saved in the middle of the fight)", await pt.load_key())
		p.v = p.launcher.get(&"active_world") as LivingValley
		pt.v = p.v
		await pt.idle(4.0)
		var vs := ValleyLife.of(p.v).provider(ValleyStories.NAME) as ValleyStories
		say("in the middle of the fight after F9", "fighter '%s', foes %s | %s | goal '%s' | prompt '%s' | pins %s" % [vs.fight_id(), str(pt.foes().map(func(f: Dictionary) -> String: return String(f.get("name", "")))), _hist(), p.goal(), p.prompt(), str(p.pins().map(func(x: Dictionary) -> String: return String(x.label)))])
	print("[S09] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
