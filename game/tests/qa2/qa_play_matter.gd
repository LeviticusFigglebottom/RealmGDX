extends "res://tests/qa2/qa_play_quarrel.gd"
## QA, row 12, the whole arc: he has heard that Torwald and Maelis quarrel and goes to them, as anybody would: speaks to
## both and to whoever stands with them, takes up the work one side offers (side=torwald|maelis), asks the others for
## their names, waits for the day both named, and listens a week later. By keys, talk's own buttons and nights at the
## Flagon. QA_DAYS days (12).
var side := "torwald"


func with_key(key: String) -> void:
	await p.close_all()
	var by: Dictionary = p.v.ai_director.residents.by_key
	if not by.has(key) or int(by[key].phase) != 0:
		print("[drawn] %s | %s is not about" % [p.clock(), key])
		return
	for k in 5:
		await p.run_to(by[key].pos, 1.3)
		var to: Vector3 = by[key].pos - p.v.player_actor.global_position
		p.v.player_actor.face_yaw = atan2(-to.x, -to.z)
		p.v.player_ctrl.cam_yaw = atan2(-to.x, -to.z)
		await p.frames(5)
		var h := p.hud_prompt()
		if h != "":
			if k == 0 or not h.containsn("talk to"):
				print("[drawn] %s | by %s the HUD says '%s'" % [p.clock(), key, h.replace("\n", " ")])
			if h.containsn("talk to") or h.containsn("torwald") or h.containsn("maelis"):
				break
	await p.press(&"interact")
	await p.frames(25)
	hear(key)
	var c := p.read_card()
	if String(c.get("title", "")) != "":
		print("[drawn]    a card: %s: %s | %s" % [c.title, String(c.get("body", "")).replace("\n", " ").left(500), str((c.get("choices", []) as Array).map(func(x: Dictionary) -> String: return ("" if bool(x.on) else "(off)") + String(x.id) + "=" + String(x.text) + " {" + String(x.hint).left(100) + "}")).left(900)])
		for x: Dictionary in c.get("choices", []):
			var t := (String(x.id) + " " + String(x.text)).to_lower()
			if bool(x.on) and not ["steal", "lift", "buy", "sell", "act:", "own:", "court"].any(func(w: String) -> bool: return t.contains(w)) and (t.contains(side) or t.contains("work") or t.contains("name") or t.contains("paper") or t.contains("ask")) and not t.contains("leave"):
				print("[drawn]    clicks '%s'" % await p.click_choice([String(x.id)]))
				await p.frames(20)
				hear(key)
	if p.modal_state().contains("talk"):                 # only in a talk: a stall's card is not an answer
		await chase(key)
	await p.close_all()
	hear("after " + key)


## Stands about in the square for some minutes with his eyes open: who comes, what they say, what the key offers there.
func stand_about() -> void:
	await p.run_to(Vector3(0, 0, -14), 1.0)
	var seen := {}
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 75000:
		await p.frames(20)
		hear("the square")
		p.v.player_actor.face_yaw += 0.35
		var h := p.hud_prompt()
		if h != "" and not seen.has(h):
			seen[h] = true
			print("[drawn] %s | in the square the HUD says '%s'" % [p.clock(), h.replace("\n", " ")])
			if ["torwald", "maelis", "quarrel", "word", "both"].any(func(w: String) -> bool: return h.containsn(w)):
				await p.press(&"interact")
				await p.frames(25)
				hear("the two")
				var c := p.read_card()
				print("[drawn]    a card: %s: %s | %s" % [c.get("title", ""), String(c.get("body", "")).replace("\n", " ").left(600), str((c.get("choices", []) as Array).map(func(x: Dictionary) -> String: return ("" if bool(x.on) else "(off)") + String(x.id) + "=" + String(x.text) + " {" + String(x.hint).left(120) + "}")).left(1200)])
				var mine: Array = (c.get("choices", []) as Array).filter(func(x: Dictionary) -> bool: return bool(x.on) and (String(x.id) + String(x.text)).containsn(side))
				if not mine.is_empty():
					print("[drawn]    clicks '%s'" % await p.click_choice([String(mine[-1].id)]))
					await p.frames(30)
					hear("the two")
				await p.close_all()


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("side="):
			side = s.trim_prefix("side=")
	about.append_array(["name", "paper", "sign", "word for", "vote"])
	p = QP.new(self, "matter")
	if not bool((await p.boot("sandbox")).get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.sleep_flagon()
	hear("the first morning")
	for day in int(OS.get_environment("QA_DAYS")) if OS.has_environment("QA_DAYS") else 12:
		print("[drawn] ==== day %d, %s, purse %d" % [day + 2, p.clock(), p.purse()])
		for _h in 3:
			if p.hour() >= 9.0:
				break
			await p.press(&"rest_wait")
			await p.frames(10)
			var rq := ValleyRest.of(p.v)
			if rq != null and rq.card_open():
				rq._card.choice_selected.emit("wait_hour")
			await p.frames(20)
			await p.close_all()
		await stand_about()
		for key: String in ["torwald_reed", "maelis_coin", "harl_tenpenny", "orin_forge", "tessa_road", "ser_aldric", "vela_loom", "odile_vane", "wendel_marsh"]:
			if p.hour() > 18.0:
				break
			await with_key(key)
		await p.sleep_flagon()
		hear("the morning")
	print("[drawn] END %s: %d different sentences, purse %d" % [p.clock(), heard.size(), p.purse()])
	quit(0)
