extends SceneTree
## QA play audit, round 3 (AUDIT_2): AUDIT_1 items 3 (E does what the prompt says), 4 (forge, barrel, pet and horse
## bonds) and the sleep part of 8, by a player from New Journey by button clicks (Title -> New Journey -> Begin
## Journey, the seed typed 11, nothing else chosen). By keys through Input.parse_input_event, W held with the camera
## turned (qa_play_lib go/walk_keys), card buttons clicked. Where a thing stands is read from the game (the player's
## eyes: he sees the barrel, the hound, the forge); getting there is by keys, and stepping round to find the prompt is
## by keys too (`ring`).
##
##   BARREL  E under "[E] Step up on the performer's barrel": what opens, an act: clock, purse, stamina; a second act.
##   DOG     the stray hound: E, adopt; E on "See to Patch", feed once, twice, thrice (a full dog: refused?)
##   FORGE   E under "Work at the Smithy" three times: clock, purse, smithing; the prompt's words after
##   STABLE  the farrier's card: groom twice: bond, clock, the button's state
##   E-RULE  E on spots by the Flagon where the HUD shows nothing: nothing must happen; E under "Rest at the Tavern":
##           asked first? hours slept? A second rest the same morning?
##
## Run: godot --headless --path game --script res://tests/qa/qa_play_bonds3.gd   (about 8 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func stamina(p: QP) -> float:
	var a := p.v.player_actor
	return float(a.get(&"stamina")) if a.get(&"stamina") != null else -1.0


## Step round `center` by keys (radius r) until the HUD's words hold `needle`. "" when none.
func ring(p: QP, center: Vector3, r: float, needle: String) -> String:
	if p.hud_prompt().containsn(needle):
		return p.hud_prompt()
	for k in 12:
		var a := TAU * float(k) / 12.0
		await p.walk_keys(center + Vector3(sin(a), 0.0, cos(a)) * r, 0.5, 4.0)
		p.look_at(center)
		await p.frames(4)
		if p.hud_prompt().containsn(needle):
			return p.hud_prompt()
	return ""


func toast_now(p: QP) -> String:
	var lbl: Label = p.v.hud.get(&"_status_toast_lbl")
	return lbl.text.replace("\n", " / ") if lbl != null else ""


## One E and what came of it: {prompt, pick, panel, card, dclock, dpurse, toast}.
func press_e(p: QP, note: String) -> Dictionary:
	var pr := p.hud_prompt()
	var pick := String(p.v.interact_target().get("id", ""))
	var t0 := p.tick()
	var c0 := p.purse()
	var ts0 := p.toasts.size()
	await p.key("E")
	await p.frames(12)
	var new_t: Array = []
	for i in range(ts0, p.toasts.size()):
		new_t.append(String((p.toasts[i] as Dictionary).text))
	var r := {"prompt": pr, "pick": pick, "panel": p.panel(), "card": p.card_text(), "dclock": p.tick() - t0, "dpurse": p.purse() - c0, "toasts": new_t}
	p.log_row("E %s under '%s'" % [note, pr], str(r), "key")
	return r


func click(p: QP, id: String, note: String) -> Dictionary:
	var t0 := p.tick()
	var c0 := p.purse()
	var s0 := stamina(p)
	var ts0 := p.toasts.size()
	var ok := await p.press_card(id)
	await p.frames(12)
	var new_t: Array = []
	for i in range(ts0, p.toasts.size()):
		new_t.append(String((p.toasts[i] as Dictionary).text))
	var r := {"ok": ok, "dclock": p.tick() - t0, "dpurse": p.purse() - c0, "stamina": "%.0f->%.0f" % [s0, stamina(p)], "toasts": new_t, "card": p.card_text(), "ids": str(p.card_ids())}
	p.log_row("click '%s' %s" % [id, note], str(r), "click")
	return r


func _run() -> void:
	var p := QP.new(self, "bonds3")
	var wall := Time.get_ticks_msec()
	if not await p.boot_clicks(""):
		quit(1)
		return
	var vf := ValleyFamily.of(p.v)
	var slot := p.v.local_slot
	p.log_row("arrive (clicks: New Journey, Begin Journey)", "GOAL '%s' | barrel %s hound %s smithy %s" % [p.goal(), str(vf.stage_pos.round()),
		str((vf.stray_pos.get("hound", Vector3.ZERO) as Vector3).round()), str(p.v.world.smithy_pos.round())])

	# ---------------- BARREL
	p.doing = "to the performer's barrel"
	var via := await p.go(vf.stage_pos, 1.2)
	var pr := await ring(p, vf.stage_pos, 1.4, "barrel")
	p.log_row("at the barrel", "HUD '%s' | found by ring '%s'" % [p.hud_prompt(), pr], via)
	var r := await press_e(p, "(barrel)")
	var acts: Array = []
	for id: String in p.card_ids():
		if id.begins_with("act:"):
			acts.append(id)
	p.log_row("BARREL card", "ids %s | card %s" % [str(p.card_ids()), p.card_text()])
	if not acts.is_empty():
		await click(p, acts[0], "(first act)")
		if acts.size() > 1:
			await click(p, acts[1], "(second act, same night)")
		await click(p, acts[0], "(first act again)")
	await p.close_all()
	r = await press_e(p, "(barrel again after Esc)")
	if not p.card_ids().is_empty() and not acts.is_empty():
		await click(p, acts[0], "(first act, third time)")
	await p.close_all()

	# ---------------- DOG
	p.doing = "to the stray hound"
	var hpos: Vector3 = vf.stray_pos.get("hound", Vector3.ZERO)
	via = await p.go(hpos, 1.0)
	pr = await ring(p, hpos, 1.2, "hound")
	p.log_row("at the stray hound", "HUD '%s'" % p.hud_prompt(), via)
	r = await press_e(p, "(stray hound)")
	if p.card_ids().has("adopt"):
		await click(p, "adopt", "(take him home)")
	await p.close_all()
	var hound := func() -> Dictionary: return vf.pets(slot).get("hound", {}) as Dictionary
	p.log_row("hound state", str(hound.call()))
	for feed_i in 3:
		# Turn round until "See to Patch" shows (he trots ahead at heel), then E.
		var got := false
		for _try in 8:
			var me := p.v.player_actor.global_position
			var hp := vf.pet_world_pos(slot, "hound")
			var away := Vector3(me.x - hp.x, 0, me.z - hp.z)
			away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
			p.look_at(me + away * 4.0)
			for _f in 90:
				await p.frames(1)
				if p.hud_prompt().contains("Patch"):
					got = true
					break
			if got:
				break
		if not got:
			p.log_row("could not get 'See to Patch' on the HUD by turning round", "HUD '%s' dist %.1f" % [p.hud_prompt(), vf.pet_world_pos(slot, "hound").distance_to(p.v.player_actor.global_position)])
			break
		r = await press_e(p, "(Patch, feed %d)" % (feed_i + 1))
		var h0: Dictionary = hound.call()
		var feed_id := ""
		for id: String in p.card_ids():
			if id.begins_with("feed"):
				feed_id = id
		if feed_id != "":
			await click(p, feed_id, "(feed %d; hunger %s loyalty %s before)" % [feed_i + 1, str(h0.get("hunger")), str(h0.get("loyalty"))])
			var h1: Dictionary = hound.call()
			p.log_row("FEED %d" % (feed_i + 1), "hunger %s -> %s, loyalty %s -> %s" % [str(h0.get("hunger")), str(h1.get("hunger")), str(h0.get("loyalty")), str(h1.get("loyalty"))])
		else:
			p.log_row("no feed button on Patch's card", str(p.card_ids()))
		await p.close_all()

	# ---------------- FORGE
	p.doing = "to the forge"
	var sm: Vector3 = p.v.world.smithy_pos
	via = await p.go(sm, 4.5)
	pr = await ring(p, sm, 4.5, "Work at the Smithy")
	p.log_row("at the forge", "HUD '%s'" % p.hud_prompt(), via)
	for i in 3:
		var s0 := p.skills()
		r = await press_e(p, "(forge %d)" % (i + 1))
		p.log_row("FORGE %d" % (i + 1), "skills %s | HUD after '%s'" % [p.diff_state({"skills": s0}, {"skills": p.skills()}), p.hud_prompt()])
		await p.close_all()

	# ---------------- STABLE (the farrier at the forge)
	p.doing = "to the farrier"
	via = await p.go(sm, 1.6)
	pr = await ring(p, sm, 1.6, "farrier")
	p.log_row("at the farrier", "HUD '%s'" % p.hud_prompt(), via)
	r = await press_e(p, "(farrier)")
	for i in 2:
		if p.card_ids().has("groom_destrier"):
			await click(p, "groom_destrier", "(groom %d)" % (i + 1))
		else:
			p.log_row("groom %d: no groom button" % (i + 1), str(p.card_ids()))
	await p.close_all()

	# ---------------- E-RULE by the Flagon
	p.doing = "E where the HUD shows nothing, by the Flagon"
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var blank_tries := 0
	var blank_acts := 0
	for k in 10:
		var a := TAU * float(k) / 10.0
		var spot := door + od * 6.0 + Vector3(sin(a), 0, cos(a)) * 3.5
		await p.go(spot, 0.8, false)
		await p.frames(3)
		if p.hud_prompt() == "" and not p.v._is_any_modal_open():
			blank_tries += 1
			r = await press_e(p, "(no words on the HUD, spot %d)" % k)
			if int(r.dclock) > 5 or int(r.dpurse) != 0 or String(r.panel) != "":
				blank_acts += 1
			await p.close_all()
		else:
			p.log_row("spot %d by the Flagon" % k, "HUD '%s' (not blank: no E)" % p.hud_prompt())
	p.log_row("E-RULE blank spots", "%d presses where the HUD was blank, %d did something" % [blank_tries, blank_acts])

	# ---------------- the WAIT key (N, rest_wait; lane N time, 8ad22a4b)
	var rq := ValleyRest.of(p.v)
	for wn in 2:
		var t_w := p.tick()
		var sky_w := p.sky_played
		await p.key("N")
		await p.frames(10)
		var wids: PackedStringArray = rq.choice_ids() if rq.card_open() else p.card_ids()
		p.log_row("WAIT %d: key N" % (wn + 1), "ValleyRest card open %s ids %s | card '%s' | toasts %s | clock %+d" % [str(rq.card_open()), str(wids), p.card_text(), str(p.toasts.slice(maxi(0, p.toasts.size() - 2)).map(func(t: Dictionary) -> String: return String(t.text))), p.tick() - t_w], "key")
		if wids.has("wait_hour"):
			rq._card.choice_selected.emit("wait_hour")
			await p.frames(10)
			p.log_row("WAIT %d: clicked 'wait_hour'" % (wn + 1), "clock %+d sky %+d | %s" % [p.tick() - t_w, p.sky_played - sky_w, p.card_text()], "click")
		await p.close_all()

	# ---------------- SLEEP under the rest's words (the Flagon asks first now?), then again at once, then by day
	for n in 3:
		p.doing = "to the rest's words"
		await p.go(door + od * 2.0, 0.6, false)
		p.look_at(door + od * 10.0)
		await p.frames(3)
		pr = await ring(p, door, 2.0, "Rest")
		var t0 := p.tick()
		var s0 := p.sky_played
		var c0 := p.purse()
		r = await press_e(p, "(rest %d at %s)" % [n + 1, p.clock_str()])
		var ids: PackedStringArray = rq.choice_ids() if rq.card_open() else p.card_ids()
		p.log_row("REST %d: asked first? ValleyRest card %s ids %s" % [n + 1, str(rq.card_open()), str(ids)], "card '%s'" % p.card_text())
		var want := ""
		for w: String in ["sleep", "wait_dusk"]:
			if want == "" and ids.has(w):
				want = w
		if want != "":
			if rq.card_open():
				rq._card.choice_selected.emit(want)
			else:
				await p.press_card(want)
			await p.frames(12)
			p.log_row("REST %d: clicked '%s'" % [n + 1, want], "clock %+d sky %+d purse %+d | %s" % [p.tick() - t0, p.sky_played - s0, p.purse() - c0, p.card_text()], "click")
			if want == "wait_dusk":
				r = await press_e(p, "(rest %d, after waiting to dusk)" % (n + 1))
				ids = rq.choice_ids() if rq.card_open() else p.card_ids()
				if ids.has("sleep"):
					if rq.card_open():
						rq._card.choice_selected.emit("sleep")
					else:
						await p.press_card("sleep")
					await p.frames(12)
		await p.close_all()
		p.log_row("REST %d" % (n + 1), "clock %s, +%d min (sky %+d), purse %+d, needs '%s'" % [p.clock_str(), p.tick() - t0, p.sky_played - s0, p.purse() - c0, p.needs()])

	# ---------------- the forge the next morning
	via = await p.go(sm, 4.5)
	pr = await ring(p, sm, 4.5, "Work at the Smithy")
	r = await press_e(p, "(forge, next morning)")
	await p.close_all()
	p.log_row("END", "played %d | GOAL '%s' | followers %s" % [p.played_min(), p.goal(), str(p.followers)])
	print("  stuck spots: %s" % str(p.stuck_spots))
	print("  hitches: %s" % str(p.hitches))
	print("  loads: %s" % str(p.loads))
	print("  keys: %s how: %s" % [str(p.keys_used), str(p.how)])
	print("  errors %d warn %d: %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.write_json()
	await p.finish()
	quit(0)
