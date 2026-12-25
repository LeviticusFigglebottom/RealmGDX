extends "res://tests/qa2/qa_play_family.gd"
## QA, SP's V95: rule past one succession. "Rule a Realm" by its card and a crown's card, then the ruler courts, weds, has a child and
## hands the family's road on (the only way out of a crown the game offers a player), by the talk's own buttons and the green's E.
## Before and after: whose the realm is in the Chronicle, the treasury, his purse, the war table's own page, what people call him;
## then a decree as the heir, F5 and F9, a night. seed=N crown=great|small way=ruler. No coin is given (he is a ruler).
var told := 0


func realm(label: String) -> Dictionary:
	var ch: Object = p.v.session.chronicle
	var me := 0
	for pl: Variant in ch.call(&"players"):
		if int((pl as Dictionary).get("slot", -1)) == p.v.local_slot:
			me = int((pl as Dictionary).get("person", 0))
	var out := {"clock": p.clock(), "me": p._who(me), "me_id": me, "purse": p.purse(), "realm": "none led by him"}
	for r: Variant in ch.call(&"get_realms"):
		var d := r as Dictionary
		if int(d.get("leader", 0)) == me or int(d.get("id", 0)) == int(get_meta(&"rid", 0)):
			if int(d.get("leader", 0)) == me:
				set_meta(&"rid", int(d.get("id", 0)))
			out["realm"] = {"name": d.get("name", ""), "leader_is_me": int(d.get("leader", 0)) == me, "leader": p._who(int(d.get("leader", 0))), "heir": p._who(int(d.get("heir", 0))),
				"treasury": d.get("treasury", ""), "troops": d.get("army_troops", ""), "wars": str(d.get("wars", "")), "legitimacy": d.get("legitimacy", ""), "alive": d.get("alive", "")}
	var st: Dictionary = p.v.session.livelihoods.family.state_of(p.v.local_slot)
	out["family"] = {"full_name": st.get("full_name", ""), "generation": st.get("generation", ""), "coin_cp": st.get("coin_cp", ""), "children": (st.get("children", []) as Array).map(func(c: Dictionary) -> String: return "%s born day %s age %s" % [c.get("given_name", ""), c.get("born_day", "?"), c.get("age", "?")])}
	out["town calls him"] = String(p.v.session.deeds.store.call(&"display_name", p.v.session.deeds.person_of(p.v.local_slot)))
	print("[V95] REALM %s %s" % [label, JSON.stringify(out)])
	return out


func table(label: String, click := []) -> void:
	await p.close_all()
	await p.run_to(Vector3(-31.5, 0.0, -23.7), 1.2)
	var to := Vector3(-31.5, 0.0, -23.7) - p.v.player_actor.global_position
	p.v.player_actor.face_yaw = atan2(to.x, to.z)
	await p.frames(6)
	var hud := p.hud_prompt()
	await p.press(&"interact")
	await p.frames(10)
	print("[V95] TABLE %s HUD '%s' card %s" % [label, hud, JSON.stringify(p.read_card()).left(1500)])
	for c: String in click:
		var got := await p.click_choice([c])
		await p.frames(12)
		print("[V95] TABLE %s click %s => '%s' card %s | toasts %s" % [label, c, got, JSON.stringify(p.read_card()).left(1300), str(p.new_toasts())])
	await p.close_all()


func people(label: String) -> void:
	for k: String in ["orin_forge", "ser_aldric", "marta_quillfeather", "torwald_reed"]:
		var r := await with(k, [])
		if bool(r.get("ok", false)):
			await p.press(&"interact")
			await p.frames(40)
			print("[V95] PEOPLE %s %s: %s" % [label, k, str(words().filter(func(w: String) -> bool: return not w.begins_with("["))).right(500)])
			await p.close_all()


func pages(label: String) -> void:
	for a: StringName in [&"open_character", &"open_council", &"open_journal", &"open_chronicle"]:
		if InputMap.has_action(a):
			var got: Variant = await p.open_panel(a)
			print("[V95] PAGE %s %s %s" % [label, a, str(got).left(900)])
			await p.close_all()


func morning() -> void:
	for _h in 4:
		if p.hour() >= 9.0:
			break
		await p.press(&"rest_wait")
		await p.frames(10)
		var rq := ValleyRest.of(p.v)
		if rq != null and rq.card_open():
			rq._card.choice_selected.emit("wait_hour")
		await p.frames(20)
		await p.close_all()


func _run() -> void:
	p = QP.new(self, "heir")
	var b: Dictionary = await p.boot("ruler", int(arg("seed", "11")), arg("crown", "great"))
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(60)
	realm("on arrival")
	await table("on arrival", ["realm_decrees"])
	var key := ""
	var vf := ValleyFamily.of(p.v)
	await morning()
	for k: String in ["orin_forge", "vela_loom", "dain_copper", "maelis_coin", "tessa_road", "ser_aldric", "torwald_reed", "lyra_fenwick", "marta_quillfeather", "harl_tenpenny", "garren_pike", "odile_vane", "wendel_marsh"]:
		var r0 := await with(k, ["court"])
		print("[V95] asks %s | %s" % [k, str(r0).left(420)])
		if bool(r0.get("ok", false)) and str(r0.get("menu", "")).containsn("walk"):
			key = k
			break
	var wed_day := -1
	var proposed := false
	for day in int(arg("days", "20")):
		await morning()
		if wed_day < 0 and not proposed:
			await with(key, ["court", "walk"])
			var r2 := await with(key, ["court", "marry"])
			proposed = (r2.get("did", []) as Array).any(func(x: String) -> bool: return x.begins_with("marry => 'Ask") or x.contains("to marry you' |"))
			var r3 := await with(key, ["court", "give"])
			print("[V95] day %d %s courts %s | %s | %s" % [day + 1, p.clock(), key, str(r2).left(420), str(r3).left(300)])
		elif wed_day < 0:
			await p.run_to(vf.green_pos, 0.5)
			await p.frames(10)
			var h := p.hud_prompt()
			await p.press(&"interact")
			await p.frames(20)
			var got := await p.click_choice(["vows"])
			await p.frames(60)
			print("[V95] day %d %s the green: HUD '%s' clicked '%s' told %s" % [day + 1, p.clock(), h, got, str(p.new_toasts())])
			if got != "":
				wed_day = day
		elif vf.births > 0:
			break
		await p.sleep_flagon()
		var nt := p.new_toasts()
		if not nt.is_empty():
			print("[V95] day %d told %s" % [day + 1, str(nt).left(500)])
	await morning()
	realm("before he hands on")
	await people("before")
	if vf.births == 0:
		print("[V95] NOT REACHED: no child")
		quit(0)
		return
	print("[V95] F5/F9 before: %s" % str(await p.quick_save_load()))
	vf = ValleyFamily.of(p.v)
	var r5 := {}
	for _t in 6:                                      # the spouse may be on an errand: an hour by the rest key, and again
		r5 = await with(key, ["family"])
		if bool(r5.get("ok", false)):
			break
		await p.press(&"rest_wait")
		await p.frames(10)
		if ValleyRest.of(p.v).card_open():
			ValleyRest.of(p.v)._card.choice_selected.emit("wait_hour")
		await p.frames(20)
		await p.close_all()
	print("[V95] 'Our family': %s" % str(r5).left(1200))
	r5 = await with(key, ["family", "hand"])
	for _t in 4:
		if vf.successions > 0:
			break
		r5 = await with(key, ["family", "hand"])
	await p.frames(60)
	print("[V95] HANDS ON: %s | told %s | successions %d" % [str(r5).left(1200), str(p.new_toasts()), vf.successions])
	realm("after he handed on")
	await table("as the heir", ["realm_decrees", "decree_levy", "decree_tax"])
	await people("after")
	await pages("after")
	realm("after a decree")
	print("[V95] F5/F9 after: %s" % str(await p.quick_save_load()))
	realm("after F9")
	await p.sleep_flagon()
	await p.sleep_flagon()
	print("[V95] two nights on, told %s" % str(p.new_toasts()).left(800))
	realm("two nights on")
	await table("two nights on", ["realm_decrees", "decree_declare_war"])
	realm("after the war decree")
	quit(0)
