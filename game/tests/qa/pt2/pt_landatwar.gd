extends "res://tests/war/test_enlist_journey.gd"
## QA, SP's V10: "A Land at War" by its card on New Journey: one deed in the realm's war within three days, from what the screen says.
## He does what the goal line tells him (the notice board, then the Flagon: "Anyone need a hand?"), then the map table on the green
## ("How does the war stand?"), reading every word for the war; then he signs with the recruiting serjeant if anybody or anything has
## named him, waits for the drum at the inn, falls in, fights, and hears what is said of it. Three days in all.
## The means after the signing (walk, cards, the line's work) are U's own test player (test_enlist_journey.gd): its _fight steps the
## body to the nearest foe and strikes with the attack key. seed=N. Walking falls back on stepping where a fence stops him (printed).
const SPL := preload("res://tests/stories/story_play_lib.gd")
const WAR_WORDS := ["war", "host", "siege", "banner", "enlist", "serjeant", "drum", "army", "soldier", "muster", "captain", "roll", "march"]
var seen := {}
var learned: Array = []
var t0 := 0


func look(what: String, cap := 2600) -> void:
	var out: Array = []
	for c: Node in root.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		var t := ""
		if c is Label or c is Button:
			t = String(c.get("text"))
		elif c is RichTextLabel:
			t = (c as RichTextLabel).get_parsed_text()
		t = t.strip_edges().replace("\n", " ")
		if t.length() > 2 and not seen.has(t):
			seen[t] = true
			out.append(t)
			for w: String in WAR_WORDS:
				if RegEx.create_from_string("(?i)\\b%s" % w).search(t) != null:
					learned.append("%s: %s" % [what, t.left(260)])
					break
	print("[V10] %s | %s | %s" % [p.clock() if p != null and p.v != null else "title", what, " | ".join(out).left(cap)])


func hours() -> float:
	return (p.tick() - t0) / 60.0


func _run() -> void:
	var sd := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.trim_prefix("seed="))
	p = QP.new(self, "landatwar")
	var b: Dictionary = await p.boot("war", sd)
	v = p.v
	if v == null:
		print("[V10] BOOT FAILED %s" % str(b))
		quit(1)
		return
	v.enable_autosave = false
	t0 = p.tick()
	print("[V10] seed %d boot %s" % [sd, JSON.stringify(b)])
	await p.idle(3.0)
	look("on arrival")
	for page: StringName in [&"open_journal", &"open_map"]:
		await p.press(page)
		await p.idle(0.8)
		look("page %s" % page)
		await p.close_all()
	print("[V10] map marks: %s" % str(v._map_world_pins().map(func(x: Dictionary) -> String: return String(x.get("label", "")))))
	# 1: the goal line's first half: the notice board
	var at := ValleyDeeds.NOTICE_BOARD_POS
	await p.run_to(at, 1.4)
	QP.LJ.face(v, at)
	await _frames(6)
	await p.press(&"interact")
	await p.idle(0.8)
	look("the notice board")
	await p.close_all()
	# 2: its other half: ask at the Flagon
	var sp := SPL.new(self, "landatwar_inn")
	sp.launcher = p.launcher
	sp.v = v
	sp.t0_tick = p.tick()
	var said := await sp.ask_innkeeper("")
	v = p.launcher.get(&"active_world") as LivingValley
	p.v = v
	learned.append("the Flagon, 'Anyone need a hand?': " + said.left(400))
	print("[V10] %s Marta: %s" % [p.clock(), said])
	await p.idle(1.0)
	look("out of the Flagon")
	print("[V10] goal '%s' marks: %s" % [String(v.hud.goal_text()), str(v._map_world_pins().map(func(x: Dictionary) -> String: return String(x.get("label", ""))))])
	# 3: the map table on the green
	at = Vector3(-31.5, 0.0, -23.7)
	await p.run_to(at, 1.4)
	QP.LJ.face(v, at)
	await _frames(6)
	await p.press(&"interact")
	await p.idle(0.8)
	look("the map table")
	var got := await p.click_choice(["war stand"])
	await p.idle(0.8)
	look("the map table, '%s'" % got, 3500)
	for r: Dictionary in _buttons():
		print("[V10]   button %s on=%s '%s'" % [r.id, r.on, (r.b as Button).text])
	await p.close_all()
	print("[V10] %s WHAT HE KNOWS OF THE WAR AFTER %.1f HOURS:" % [p.clock(), hours()])
	for l: String in learned:
		print("[V10]   - %s" % l)
	# 4: the serjeant
	var open := await _to_post()
	print("[V10] %s the serjeant's post: HUD '%s' card open %s" % [p.clock(), _sv().last_prompt, open])
	look("the serjeant's card")
	print("[V10] banners %s" % str(_sv().banners()).left(900))
	await _close_cards()
	var rid := await _enlist("V10", 7)
	print("[V10] %s signed with realm %d, %.1f hours after arrival; state %s" % [p.clock(), rid, hours(), str(_st()).left(500)])
	look("after signing")
	print("[V10] F5/F9 %s, state after %s" % [await _save_load(), str(_st().get("status", ""))])
	# 5: until the drum, at most to the end of the third day
	var regard0 := _regard(rid)
	var purse0 := p.purse()
	while hours() < 72.0 and _sv().card_kind() != "call" and String(_st().status) == "serving":
		if _day() - int(_st().roll) >= 3:
			await _to_post()
			await _click("roll")
			await _close_cards()
		await _wait(func() -> bool: return _sv().card_kind() == "call" or not (_st().call as Dictionary).is_empty(), 12)
		if not (_st().call as Dictionary).is_empty():
			await _wait(func() -> bool: return _sv().card_kind() == "call" or (_st().call as Dictionary).is_empty(), 8, true)
		print("[V10] %s waiting for the drum (+%.0f h): told %s" % [p.clock(), hours(), str(_sv().log_lines.slice(-2).map(func(l: Dictionary) -> String: return String(l.text))).left(500)])
	if _sv().card_kind() != "call":
		look("the third day, no drum")
		print("[V10] NO DRUM WITHIN THREE DAYS (+%.0f h). told: %s" % [hours(), str(p.toast_lines.slice(-20)).left(2500)])
		at = Vector3(-31.5, 0.0, -23.7)
		await p.run_to(at, 1.4)
		QP.LJ.face(v, at)
		await _frames(6)
		await p.press(&"interact")
		await p.idle(0.5)
		await p.click_choice(["war stand"])
		await p.idle(0.5)
		look("the map table on the third day", 3500)
		quit(0)
		return
	look("the drum's card, +%.0f h" % hours())
	await _click("call_go")
	var opened := await _await_battle()
	print("[V10] %s the battle opened %s (+%.0f h)" % [p.clock(), opened, hours()])
	look("the battle")
	var h := await _fight()
	print("[V10] BATTLE %s" % str(h).left(900))
	for _i in 400:
		await _frames(1)
		if _sv().card_kind() == "notice":
			break
	look("after the battle")
	print("[V10] %s +%.0f h: marks %s battles %s kills %s rank %s, regard %d -> %d, purse %d -> %d" % [p.clock(), hours(), _st().get("marks"), _st().get("battles"), _st().get("kills"), _st().get("rank"), regard0, _regard(rid), purse0, p.purse()])
	await _click("go_on")
	await _close_cards()
	print("[V10] F5/F9 after: %s; battles %s" % [await _save_load(), str(_st().get("battles"))])
	await night_after()
	look("a day later")
	at = ValleyDeeds.NOTICE_BOARD_POS
	await p.run_to(at, 1.4)
	QP.LJ.face(v, at)
	await _frames(6)
	await p.press(&"interact")
	await p.idle(0.8)
	look("the notice board a day later")
	await p.close_all()
	await p.press(&"open_journal")
	await p.idle(0.8)
	look("the journal a day later")
	print("[V10] told in all: %s" % str(_sv().log_lines.map(func(l: Dictionary) -> String: return String(l.text))).left(3000))
	quit(0)


## The night after the battle, step by step: he goes back to the Flagon by keys and takes a bed; what the HUD and the cards say, and
## where he stands. (U's _wait went round and round here in the first run: no time passed.)
func night_after() -> void:
	print("[V10] %s after the battle he stands at %s; panel '%s'; battle %s; march %s" % [p.clock(), str(v.player_actor.global_position.round()), p.modal_state(), ValleyBattle.of(v).is_active(), str(_st().get("march"))])
	for t in 6:
		var e := FlagonDoor.of(v).entry()
		var door: Vector3 = e["door"]
		var od: Vector3 = e["out_dir"]
		await p.run_to(door + od * 2.0)
		QP.LJ.face(v, door + od * 6.0)
		await _frames(4)
		var hud: String = v.hud.prompt_text() if v.hud.is_prompt_visible() else ""
		await p.press(&"interact")
		await _frames(8)
		var rq := ValleyRest.of(v)
		var ids: Array = Array(rq.choice_ids()) if rq.card_open() else []
		print("[V10] %s E at the Flagon (%d), at %s: HUD '%s' | card %s %s | modal '%s' | toast %s" % [p.clock(), t, str(v.player_actor.global_position.round()), hud, str(rq.card_open()), str(ids), p.modal_state(), str(p.new_toasts())])
		if ids.has("sleep"):
			rq._card.choice_selected.emit("sleep")
			await _frames(30)
			print("[V10] %s slept: %s | toast %s" % [p.clock(), str(rq.last_result), str(p.new_toasts())])
			if hours() > 20.0 or posmod(p.tick(), 1440) < 720:
				return
		elif ids.has("wait_dusk") or ids.has("wait_hour"):
			rq._card.choice_selected.emit("wait_dusk" if ids.has("wait_dusk") else "wait_hour")
			await _frames(20)
		await _close_cards()
		await p.press(&"rest_wait")
		await _frames(8)
		print("[V10] %s the wait key: card %s %s | line '%s' | refusal '%s'" % [p.clock(), str(rq.card_open()), str(rq.choice_ids()) if rq.card_open() else "", rq.last_line, rq.wait_refusal()])
		if rq.card_open() and rq.choice_ids().has("wait_dawn"):
			rq._card.choice_selected.emit("wait_dawn")
			await _frames(30)
			print("[V10] %s waited till first light: %s" % [p.clock(), str(rq.last_result)])
			return
		await _close_cards()
