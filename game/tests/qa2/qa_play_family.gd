extends SceneTree
## QA, SP's V119: he courts, weds, has a child and plays on as the heir, by the talk's own buttons and the green's E.
## coin=N in his purse first (HARNESS). Every line said to him, day by day.
const QP := preload("res://tests/qa2/qa_play_common.gd")
var p: QP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func arg(k: String, d: String) -> String:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d


## What stands on the talk's panel: its buttons, and the words beside them.
func words() -> Array:
	var o: Array = []
	for n: Node in root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree():
			continue
		if c is Button and (c as Button).text.strip_edges() != "":
			o.append("[" + (c as Button).text.strip_edges() + "]")
		elif c is RichTextLabel and (c as RichTextLabel).get_parsed_text().strip_edges() != "":
			o.append((c as RichTextLabel).get_parsed_text().strip_edges().replace("\n", " "))
		elif c is Label and (c as Label).text.strip_edges().length() > 24:
			o.append((c as Label).text.strip_edges().replace("\n", " "))
	return o


## To the person by their living place, E, then the buttons in turn. What was clicked and what stood there after.
func with(key: String, clicks: Array) -> Dictionary:
	await p.close_all()
	var by: Dictionary = p.v.ai_director.residents.by_key
	if not by.has(key) or int(by[key].phase) != 0:
		return {"ok": false, "why": "%s is not about" % key}
	for _k in 6:
		await p.run_to(by[key].pos, 1.3)
		var to: Vector3 = by[key].pos - p.v.player_actor.global_position
		p.v.player_actor.face_yaw = atan2(-to.x, -to.z)
		p.v.player_ctrl.cam_yaw = atan2(-to.x, -to.z)
		await p.frames(4)
		if p.hud_prompt().containsn("talk to"):
			break
	var hud := p.hud_prompt()
	if not hud.containsn("talk to"):
		return {"ok": false, "why": "no word with %s: the HUD says '%s'" % [key, hud]}
	await p.press(&"interact")
	await p.frames(30)
	var out := {"ok": p.modal_state().contains("talk"), "hud": hud, "did": []}
	for c: String in clicks:
		var got := await p.click_button(c)
		await p.frames(20)
		(out["did"] as Array).append("%s => '%s' | %s" % [c, got, str(words().filter(func(w: String) -> bool: return not w.begins_with("["))).right(330)])
		if got == "":
			break
	out["menu"] = words().filter(func(w: String) -> bool: return w.begins_with("["))
	await p.close_all()
	return out


func _run() -> void:
	p = QP.new(self, "family")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(60)
	p.v.session.surfaces.credit_coin(p.v.local_slot, int(arg("coin", "3000")))
	p.v.session.purse.reconcile(p.v.local_slot)
	var key := arg("who", "")
	if key == "":                                   # whoever does not say no the first time
		for k: String in ["orin_forge", "vela_loom", "dain_copper", "maelis_coin", "tessa_road", "ser_aldric", "torwald_reed", "lyra_fenwick", "marta_quillfeather", "harl_tenpenny", "garren_pike", "odile_vane", "wendel_marsh"]:
			var r0 := await with(k, ["court"])
			print("FAMILY|asks %s|%s" % [k, str(r0).left(420)])
			if bool(r0.get("ok", false)) and str(r0.get("menu", "")).containsn("walk"):
				key = k
				break
		print("FAMILY|he courts '%s'" % key)
	var vf := ValleyFamily.of(p.v)
	var wed_day := -1
	var proposed := false
	for day in int(arg("days", "24")):
		for _h in 3:                                  # people are about from nine: he sits an hour or two by the rest key
			if p.hour() >= 9.0:
				break
			await p.press(&"rest_wait")
			await p.frames(10)
			var rq := ValleyRest.of(p.v)
			if rq != null and rq.card_open():
				rq._card.choice_selected.emit("wait_hour")
			await p.frames(20)
			await p.close_all()
		if wed_day < 0 and not proposed:
			var r := await with(key, ["court", "walk"])
			print("FAMILY|day %d %s|court, walk|%s" % [day + 1, p.clock(), str(r).left(900)])
			var r2 := await with(key, ["court", "marry"])
			var yes := (r2.get("did", []) as Array).any(func(x: String) -> bool: return x.begins_with("marry => 'Ask") or x.contains("to marry you' |"))
			print("FAMILY|day %d|propose|%s" % [day + 1, str(r2).left(900)])
			var r3 := await with(key, ["court", "give"])
			print("FAMILY|day %d|gift|%s" % [day + 1, str(r3).left(600)])
			proposed = yes
		elif wed_day < 0:
			await p.run_to(vf.green_pos, 0.5)
			await p.frames(10)
			var h := p.hud_prompt()
			await p.press(&"interact")
			await p.frames(20)
			var c := p.read_card()
			var got := await p.click_choice(["vows"])
			await p.frames(60)
			print("FAMILY|day %d %s|the green: HUD '%s', card %s: %s, clicked '%s', told %s" % [day + 1, p.clock(), h, c.get("title", ""), String(c.get("body", "")).left(300), got, str(p.new_toasts())])
			if got != "":
				wed_day = day
			elif day > 12:
				proposed = false
		else:
			var r4 := await with(key, ["family"])
			print("FAMILY|day %d %s|our family|%s" % [day + 1, p.clock(), str(r4).left(900)])
			if str(r4).containsn("hand") or str(r4).containsn("heir"):
				for w: String in ["hand", "heir"]:
					var r5 := await with(key, ["family", w])
					print("FAMILY|day %d|%s|%s | now %s, purse %d" % [day + 1, w, str(r5).left(900), str(p.v.session.surfaces.player_state(p.v.local_slot).get("person_name", "?")), p.purse()])
		var fam: Variant = p.v.session.livelihoods.family.state_of(p.v.local_slot)
		print("STATE|day %d|%s" % [day + 1, str(fam).left(700)])
		await p.sleep_flagon()
		print("TOLD|%s" % str(p.toast_lines.slice(-6)))
		if vf.successions > 0:
			print("FAMILY|the heir plays on: successions %d" % vf.successions)
			break
	print("FAMILY DONE %s births %d successions %d purse %d" % [p.clock(), vf.births, vf.successions, p.purse()])
	quit(0)
