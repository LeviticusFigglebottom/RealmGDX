extends SceneTree
## SP, the whole measure, rows D: what people say when asked (P31, S23, P33, G041, S14, G071 to G073 as far as a talk or the board tells).
## A new player from New Journey, by keys and clicks: the notice board is read, its laws too; then on two days he walks up to people of the
## town, up to `people` of them, and presses every topic they have; the same people again on the second day for their trade.
##   VO1  six people talked to on the first day      VO2  each names one trade on both days, and it is the one they are known by
##   VO3  of all sentences said by two or more mouths at most one in ten       VO4  no script error
##   godot --headless --path game --script res://tests/gauges/rows/d_voices.gd -- seed=2 preset=dark_age people=8 [plant=parrot]
## plant=parrot   the first one's answers are put into every mouth: VO3 must be red
## What the harness does that a player cannot: the seed is typed, clicks press the button without the pointer, he knows where everybody is.

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")
const AP := preload("res://tests/gauges/as_player.gd")
const CARD := preload("res://ui/kit/modal_card.gd")

var p: HL
var opt := {"seed": "2", "preset": "dark_age", "people": "8", "plant": ""}
var said := {}         # person -> {topic -> text}
var mouths := {}       # sentence -> {person: true}
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String, more: Variant = "") -> void:
	fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(more).left(1500)])


## A build with a window asks this by itself (ValleyArrival), headless it does not: "I know these roads", by its number key.
func own_way() -> String:
	ValleyOrientation.of(p.v).ask_road_choice()
	await p.frames(20)
	if not ValleyOrientation.is_asking(p.v):
		return "not asked"
	var words: String = p.screen_words(ValleyOrientation.of(p.v)._choice)
	for _i in 20:
		await p.idle(0.6)
		if not ValleyOrientation.is_asking(p.v):
			break
		await p.key(KEY_2)
	await p.frames(20)
	return "%s => still asking %s, step '%s', goal '%s'" % [words, ValleyOrientation.is_asking(p.v), ValleyOrientation.of(p.v).current_step_id(), p.goal()]


func _run() -> void:
	p = HL.new(self, "dvoice%s%s" % [opt.seed, opt.preset])
	AP.before()
	CARD.force = true
	var up: bool = await p.boot(int(opt.seed), "", KEY_2, true, String(opt.preset))
	AP.after()
	if not up or AP.wrong(p.v) != "":
		_ok("VO0", false, "New Journey, a player's own", AP.wrong(p.v) if up else "")
		quit(1)
		return
	print("ROAD %s" % await own_way())
	await p.close_all()
	await board()
	var first: Array = await round_of([], true)
	_ok("VO1", first.size() >= 6, "people talked to on the first day", first)
	await p.sleep_flagon("the first night")
	await p.to_daytime(9.0, 16.0)
	var again: Array = await round_of(first, false)
	var odd: Array = []
	for k: String in again:
		var one := String(said[k].get("topic:self", ""))
		var two := String(said[k].get("2topic:self", ""))
		print("TRADE %s | day 1: %s | day 2: %s" % [k, one, two])
		if two == "" or one == "":
			odd.append(k)
	_ok("VO2", again.size() >= 5 and odd.is_empty(), "asked about themselves on two days (the trades are read by hand from the TRADE lines)", odd)
	if opt.plant == "parrot":
		for k: String in first:
			for s: String in mouths.keys().slice(0, 40):
				mouths[s][k] = true
	var shared: Array = mouths.keys().filter(func(s: String) -> bool: return (mouths[s] as Dictionary).size() > 1)
	_ok("VO3", shared.size() * 10 <= mouths.size(), "%d of %d sentences from two or more mouths" % [shared.size(), mouths.size()], shared)
	_ok("VO4", p.trap.count == 0, "no script error", p.trap.lines)
	print("D VOICES seed %s %s: %d failed" % [opt.seed, opt.preset, fails])
	await p.finish()
	quit(fails)


func board() -> void:
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 1.8)
	await p.find_prompt(ValleyDeeds.NOTICE_BOARD_POS, "otice")
	await p.key(KEY_E)
	await p.frames(10)
	var sp: Dictionary = p.card_spec()
	print("BOARD %s | %s | facts %s | %s" % [sp.get("subtitle", ""), sp.get("body", ""), sp.get("facts", []), sp.get("notice", {})])
	for c: Dictionary in sp.get("choices", []):
		print("  ROW %s | %s | %s" % [c.id, c.text, c.get("hint", "")])
	for c: Dictionary in sp.get("choices", []):
		if String(c.id).contains("law"):
			await p.press_card(String(c.id))
			await p.frames(10)
			print("LAWS %s" % str(p.card_spec()).left(5000))
			break
	await p.close_all()


## Talks with up to `people` residents (or with those of `who`); the first time every topic, the second time their own trade.
func round_of(who: Array, all: bool) -> Array:
	var met: Array = []
	var res: ValleyResidents = p.v.ai_director.residents
	for pass_ in 4:
		var near: Array[ValleyResidents.Agent] = []
		for a: ValleyResidents.Agent in res.agents:
			if (who.is_empty() or a.key in who) and not (a.key in met) and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]:
				near.append(a)
		near.sort_custom(func(a: ValleyResidents.Agent, b: ValleyResidents.Agent) -> bool: return a.pos.distance_squared_to(p.pos()) < b.pos.distance_squared_to(p.pos()))
		for a: ValleyResidents.Agent in near:
			if met.size() >= int(opt.people) or p.chron() % 1440 > 20 * 60:
				return met
			if await greet(a.key):
				met.append(a.key)
				await ask(a.key, all)
				await p.close_all()
		if met.size() >= int(opt.people):
			break
		await p.wait_for(["wait_hour"])
	return met


func greet(key: String) -> bool:
	for _t in 2:
		var a := p.v.ai_director.residents.agent(key)
		if a == null or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
			return false
		if await p.go(a.pos, 1.7) > 6.0:
			return false
		for _k in 5:
			a = p.v.ai_director.residents.agent(key)
			if p.pos().distance_to(a.pos) > 2.4:
				await p.walk_keys(a.pos, 1.6, 6.0)
			p.look_at(a.pos)
			await p.frames(4)
			if p.prompt().contains(String(a.speaker).get_slice(" ", 0)):
				await p.key(KEY_E)
				await p.frames(12)
				if ValleyTalk.of(p.v).is_open() and ValleyTalk.of(p.v).talking_key == key:
					return true
				await p.close_all()
	return false


func ask(key: String, all: bool) -> void:
	var pn: DialoguePanel = ValleyTalk.of(p.v).panel
	if not said.has(key):
		said[key] = {}
	note(key, "opening" if all else "2opening", pn.speech_text())
	var todo: Array = ["topic:self"]
	if all:
		todo = pn._menu.map(func(m: Dictionary) -> String: return String(m.id)).filter(func(id: String) -> bool: return id.begins_with("topic:"))
		if todo.has("topic:self"):              # his own trade first, before the talk is worn out
			todo.erase("topic:self")
			todo.push_front("topic:self")
	for t: String in todo:
		if not is_instance_valid(pn) or not pn.visible:
			break
		var hit: Button = null
		for b: Button in pn.choice_buttons():
			var id := String(b.get_meta(&"choice_id", ""))
			if id == t and not b.disabled:
				hit = b
		if hit == null:
			for b: Button in pn.choice_buttons():
				if String(b.get_meta(&"choice_id", "")) == "topic:menu":
					b.pressed.emit()
					await p.frames(10)
					break
			for b: Button in pn.choice_buttons():
				if String(b.get_meta(&"choice_id", "")) == t and not b.disabled:
					hit = b
		if hit == null:
			continue
		hit.pressed.emit()
		await p.frames(12)
		note(key, t if all else "2" + t, pn.speech_text())


func note(key: String, t: String, text: String) -> void:
	var s := text.replace("\n", " ").strip_edges()
	said[key][t] = s
	print("SAID %s | %s | %s | %s" % [p.clock_str(), key, t, s])
	for one: String in s.replace("!", ".").replace("?", ".").split(".", false):
		var w := one.strip_edges().to_lower()
		if w.split(" ").size() >= 5:
			if not mouths.has(w):
				mouths[w] = {}
			mouths[w][key] = true
