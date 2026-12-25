extends SceneTree
## SIM_CONTRACT §20.12, docs/VISION.md section 2.1 (owner direction 2026-12-21): a player can overturn a ruler, and
## how far they reach grows with their standing. Real valley sessions (ValleySession, Chronicle in the loop, the
## session's CommandBus and router) are driven through three plots, each saved and reloaded in the middle:
##   PL1  the war-council table offers "Plots against the ruler"; its acts list with their odds and refusals in
##        plain words; starting a plot from the card tells the player (the card's notice, the journal), and the
##        table shows the plot's line (LivingValley, old_empire seed 42, an official of the valley's realm adopted)
##   PL2  a plot that succeeds: a lord backs a claimant, wins the court with persuasion and gifts until the blow is
##        certain, saves, reloads, and strikes: the claimant (or the lord) holds the seat of the SAME realm, the
##        Succession reads as a coup, why() leads back to the player's plot, the old ruler is driven out, and the
##        player and everyone in the realm hear of it (notice, journal, rumour)
##   PL3  a plot that fails: a lone lord strikes against a firm ruler (odds 0) after a reload: the plot is crushed,
##        the player is judged by standing (prison for a year at standing 2, or the gallows under a cruel ruler), and
##        a prisoner walks free after the year
##   PL4  a plot that is betrayed: the lord sounds out the ruler's own kin, who always tell: the plot is uncovered,
##        the approach is its cause, the player is judged (free_cities seed 42, whose court holds the ruler's spouse)
##   godot --headless --path game --script res://world/realm/tests/test_plot_live.gd   (exit = failures)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const U := preload("res://people/tests/t_util.gd")
const DAY := 1440
## Worlds whose valley realm is small enough for a lord to win its court (searched in order for PL2).
const SUCCESS_WORLDS: Array = [["free_cities", 3], ["shattered_provinces", 42], ["free_cities", 42], ["shattered_provinces", 7], ["dark_age", 42]]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _tmp(name: String) -> String:
	var d := OS.get_user_data_dir().path_join("plot_live_" + name)
	DirAccess.make_dir_recursive_absolute(d)
	return d


func _boot(preset: String, seed: int, adopt: int, coin := 120) -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot({"preset": preset, "seed": seed, "jump_in_year": 2, "player_slots": [0], "threads": 2, "adopt_person": adopt,
		"starting_coin": coin})
	return s if bool(r.get("ok", false)) else null


## The valley's realm and its lords (officials and nobles, not the ruler), from a session's Chronicle.
func _lords(preset: String, seed: int) -> Dictionary:
	var probe := ValleySession.new()
	var r := probe.boot({"preset": preset, "seed": seed, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	var out := {"realm": 0, "lords": [], "official": 0}
	if bool(r.get("ok", false)):
		var ch: Object = probe.chronicle
		for s_v: Variant in ch.call(&"get_settlements"):
			if int((s_v as Dictionary)["id"]) == probe.active_settlement_id:
				out["realm"] = int((s_v as Dictionary)["owner"])
		for n_v: Variant in ch.call(&"get_notables", 0):
			var n: Dictionary = n_v
			if int(n["liege"]) == int(out["realm"]) and String(n["role"]) in ["official", "noble"]:
				(out["lords"] as Array).append(int(n["id"]))
	probe.release()
	return out


## Saves the session and loads the save into a fresh one (the plot lives in Chronicle's save).
func _reload(s: ValleySession, name: String) -> ValleySession:
	var path := _tmp(name).path_join("mid_plot.rlmsav")
	var sv := s.save_valley(path)
	if not bool(sv.get("ok", false)):
		return null
	s.release()
	var re := ValleySession.new()
	var ld := re.load_valley(path)
	return re if bool(ld.get("ok", false)) else null


func _events_of(s: ValleySession, since: int, kind: String) -> Array:
	var out := []
	for e_v: Variant in s.chronicle.call(&"events_since", since, 0.0, false):
		if String(DirectiveDesk._event_kind_name(int((e_v as Dictionary).get("kind", 0)))) == kind:
			out.append(e_v)
	return out


func _rumours(s: ValleySession, slot: int) -> Array:
	var st: Dictionary = s.quest_log.call(&"ensure_slot", slot)
	return st.get("discovered_rumors", []) as Array


func _choice(lv: LivingValley, prefix: String) -> Button:
	var card: Control = lv.hud_orchestrator.interaction_card
	for i in 32:
		var b: Button = card.call(&"choice_button_at", i) as Button if card != null else null
		if b != null and String(b.get_meta(&"choice_id", "")).begins_with(prefix):
			return b
	return null


func _run() -> void:
	var u = U.new("plot_live")
	root.size = Vector2i(1600, 900)
	await _settle(2)
	await _pl1(u)
	_pl2(u)
	_pl3(u)
	_pl4(u)
	quit(u.finish())


# ---------------------------------------------------------------- PL1: the war-council table
func _pl1(u) -> void:
	var pick := _lords("old_empire", 42)
	var lord := int((pick["lords"] as Array)[0]) if not (pick["lords"] as Array).is_empty() else 0
	u.check(lord != 0, "PL1: the valley's realm has a lord to take over", pick)
	var tmp := _tmp("pl1")
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"seed": 42, "adopt_person": lord, "saves_root": tmp, "prefs_dir": tmp, "enable_autosave": false})
	root.add_child(lv)
	await _settle(6)
	var s: ValleySession = lv.session
	var desk := s.plot_desk()
	u.check(desk.person_of(0) == lord, "PL1: slot 0 plays the lord", desk.person_of(0))
	var opened := lv.action_open_activity_station("war_council_table")
	await _settle(2)
	var page := false
	var start_btn: Button = null
	if bool(opened.get("ok", false)) and lv.hud_orchestrator.is_interaction_card_open():
		var b := _choice(lv, "realm_plots")
		if b != null:
			b.pressed.emit()
			await _settle(2)
			page = true
			start_btn = _choice(lv, "plot_start")
	u.check(page and start_btn != null and not start_btn.disabled, "PL1: the table's plots page offers to start a plot (standing %.1f)" % float(desk.state(0).get("standing", 0.0)))
	var opts := desk.options(0)
	var backs := opts.filter(func(o: Dictionary) -> bool: return String(o["id"]).begins_with("back:"))
	u.check(not backs.is_empty() and String(backs[0]["hint"]).contains("Would stand:") and String(backs[0]["hint"]).contains("%"),
		"PL1: each claimant is listed with the odds that they stand and that they tell (%s)" % (String(backs[0]["hint"]) if not backs.is_empty() else ""))
	var ql0 := _rumours(s, 0).size()
	if start_btn != null:
		start_btn.pressed.emit()
		await _settle(2)
	var st := desk.state(0)
	var last := desk.last_result(0)
	u.check(bool(st.get("in_plot", false)) and String(last.get("outcome", "")) == "formed", "PL1: pressing it starts the plot (%s)" % String(last.get("text", "")))
	u.check(_rumours(s, 0).size() > ql0 and String(last.get("notice_text", "")).contains("plot"), "PL1: the journal and the notice tell it")
	var tile := desk.tile(0)
	u.check(String(tile.get("v", "")).contains("strike"), "PL1: the table shows the plot's line (%s)" % String(tile.get("v", "")))
	var strike_opt := desk.options(0).filter(func(o: Dictionary) -> bool: return String(o["id"]) == "strike")
	u.check(not strike_opt.is_empty() and not bool(strike_opt[0]["enabled"]) and String(strike_opt[0]["reason_text"]).contains("carry"),
		"PL1: a lord of standing 2 cannot take the seat himself: the refusal is in plain words (%s)" % (String(strike_opt[0]["reason_text"]) if not strike_opt.is_empty() else ""))
	lv.queue_free()
	await _settle(2)


# ---------------------------------------------------------------- PL2: a plot that succeeds
## Wins the court: backs a claimant who is not of the ruler's blood until one agrees, then wins the most willing
## (least likely to tell) with gifts until the blow is certain. Saves and reloads after the first person is won.
func _campaign(s: ValleySession, name: String) -> Dictionary:
	var desk := s.plot_desk()
	var pid := desk.person_of(0)
	var log := []
	var reloaded := false
	for i in 24:
		var st := desk.state(0)
		if not bool(st.get("alive", true)) or bool(st.get("captive", false)) or int(st.get("realm", 0)) == 0:
			break
		if bool(st.get("in_plot", false)) and float(st.get("strike", 0.0)) >= 0.9999 and int(st.get("seat", 0)) != pid:
			return {"session": s, "ready": true, "log": log, "reloaded": reloaded}
		var res := {}
		if not bool(st.get("in_plot", false)) or int(st.get("claimant", 0)) == 0 or int(st.get("seat", 0)) == pid:
			var cl := 0
			for c: Dictionary in s.chronicle.call(&"plot_targets", pid, 3, 0):
				if not bool(c["kin"]) and bool(c["ok"]) and float(c["tell"]) < 0.5:
					cl = int(c["person"])
					break
			if cl == 0:
				break
			res = desk.issue(0, "back:%d" % cl)
		else:
			var best := {}
			for t: Dictionary in s.chronicle.call(&"plot_targets", pid, 5, PlotDesk.GIFT_CP):
				if bool(t["ok"]) and not bool(t["kin"]) and (best.is_empty() or float(t["accept"]) - float(t["tell"]) > float(best["accept"]) - float(best["tell"])):
					best = t
			if best.is_empty():
				break
			res = desk.issue(0, "win_pay:%d" % int(best["person"]))
		if String(res.get("reason", "")) == "asked_today":      # cloud U: one try a person a day; the next day he may be asked again
			s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + DAY)
		log.append(String(res.get("outcome", res.get("reason", ""))))
		if String(res.get("outcome", "")) in ["won", "backed"] and not reloaded and log.size() >= 2:
			var re := _reload(s, name)
			if re == null:
				return {"session": null, "ready": false, "log": log, "reloaded": false}
			s = re
			desk = s.plot_desk()
			reloaded = true
	return {"session": s, "ready": false, "log": log, "reloaded": reloaded}


func _pl2(u) -> void:
	var done := false
	var tried := []
	for w: Array in SUCCESS_WORLDS:
		var pick := _lords(String(w[0]), int(w[1]))
		for lord_v: Variant in (pick["lords"] as Array).slice(0, 3):
			var s := _boot(String(w[0]), int(w[1]), int(lord_v), 12000)
			if s == null:
				continue
			var c := _campaign(s, "pl2")
			s = c["session"] as ValleySession
			tried.append("%s/%d %s" % [w[0], w[1], str(c["log"])])
			if not bool(c["ready"]) or s == null:
				if s != null:
					s.release()
				continue
			var desk := s.plot_desk()
			var pid := desk.person_of(0)
			var before := desk.state(0)
			var realm := int(before.get("realm", 0))
			var old_ruler := int(before.get("ruler", 0))
			var seat := int(before.get("seat", 0))
			u.check(bool(c["reloaded"]) and bool(before.get("in_plot", false)) and int(before.get("members", 0)) >= 2,
				"PL2: the plot survived a save and reload (%s %d, %d sworn, strike %.2f)" % [w[0], w[1], int(before.get("members", 0)), float(before.get("strike", 0.0))])
			var formed := 0
			for e: Dictionary in _events_of(s, 0, "PlotFormed"):
				var acts: Array = e.get("actors", [])
				if not acts.is_empty() and int((acts[0] as Dictionary).get("id", 0)) == pid:
					formed = int(e.get("id", 0))
			var ev0 := int(s.chronicle.call(&"event_count"))
			var res := desk.issue(0, "strike")
			var after := desk.state(0)
			var ruler_now := 0
			for rl: Dictionary in s.chronicle.call(&"get_realms"):
				if int(rl.get("id", 0)) == realm:
					ruler_now = int(rl.get("leader", 0))
			u.check(String(res.get("outcome", "")) == "coup" and ruler_now == seat and ruler_now != old_ruler,
				"PL2: the strike takes the seat of the same realm (%s)" % String(res.get("text", "")))
			var su := _events_of(s, ev0, "Succession")
			var why_ok := false
			if not su.is_empty():
				for wy: Dictionary in s.chronicle.call(&"why_events", int((su[0] as Dictionary).get("id", 0))):
					why_ok = why_ok or int(wy.get("id", 0)) == formed
			u.check(not su.is_empty() and int((su[0] as Dictionary).get("subkind", 0)) == 1 and String((su[0] as Dictionary).get("text", "")).contains("seizes"),
				"PL2: the Succession reads as a coup (%s)" % (String((su[0] as Dictionary).get("text", "")) if not su.is_empty() else ""))
			u.check(why_ok, "PL2: asking why leads back to the player's plot")
			u.check(not _events_of(s, ev0, "Exile").is_empty(), "PL2: the old ruler is driven out")
			u.check(String(res.get("notice_text", "")) != "" and String(res.get("rumour_text", "")).contains("by force"),
				"PL2: the player hears of it, and the realm talks of it (%s)" % String(res.get("rumour_text", "")))
			u.check(not bool(after.get("in_plot", false)) and int(after.get("plot", 0)) == 0, "PL2: the plot is over")
			s.release()
			done = true
			break
		if done:
			break
	u.check(done, "PL2: a lord could win a court and take its seat in one of the worlds", tried)


# ---------------------------------------------------------------- PL3: a plot that fails
func _pl3(u) -> void:
	var pick := _lords("old_empire", 42)
	var lord := int((pick["lords"] as Array)[1]) if (pick["lords"] as Array).size() > 1 else 0
	var s := _boot("old_empire", 42, lord)
	u.check(s != null, "PL3: the session boots with a lord")
	if s == null:
		return
	var desk := s.plot_desk()
	var r1 := desk.issue(0, "start")
	u.check(String(r1.get("outcome", "")) == "formed", "PL3: the lord starts a plot alone", r1.get("reason", ""))
	s = _reload(s, "pl3")
	u.check(s != null and bool(s.plot_desk().state(0).get("in_plot", false)), "PL3: the plot survives a save and reload")
	if s == null:
		return
	desk = s.plot_desk()
	var st := desk.state(0)
	var strike_opt := desk.options(0).filter(func(o: Dictionary) -> bool: return String(o["id"]) == "strike")
	u.check(float(st.get("strike", 1.0)) == 0.0, "PL3: alone against a firm ruler the odds are nil (might %.2f, guard %.2f)" % [float(st.get("might", 0)), float(st.get("guard", 0))])
	# A lord of standing 2 may only strike for a claimant: name one who agrees, then strike at once.
	var backed := false
	var cands: Array = (s.chronicle.call(&"plot_targets", desk.person_of(0), 3, 0) as Array).filter(func(c: Dictionary) -> bool: return bool(c["ok"]) and not bool(c["kin"]))
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["tell"]) < float(b["tell"]))
	for c: Dictionary in cands:
		if not bool(desk.state(0).get("in_plot", false)):
			break
		var rb := desk.issue(0, "back:%d" % int(c["person"]))
		if String(rb.get("outcome", "")) == "backed":
			backed = true
			break
	st = desk.state(0)
	u.check(backed and float(st.get("strike", 1.0)) < 0.05, "PL3: a claimant stands; the blow is still hopeless (%.2f)" % float(st.get("strike", 1.0)))
	var ev0 := int(s.chronicle.call(&"event_count"))
	var res := desk.issue(0, "strike")
	var fate := String(res.get("fate", ""))
	u.check(String(res.get("outcome", "")) == "crushed" and not _events_of(s, ev0, "PlotRevealed").is_empty(),
		"PL3: the blow fails and the plot is crushed (%s)" % String(res.get("notice_text", "")))
	u.check(fate in ["prison", "executed"], "PL3: the lord is judged by standing (%s)" % fate)
	u.check(String(res.get("rumour_text", "")).contains("crushed"), "PL3: the realm talks of it (%s)" % String(res.get("rumour_text", "")))
	if fate == "prison":
		var after := desk.state(0)
		u.check(bool(after.get("captive", false)) and int(after.get("release_tick", -1)) > int(s.chronicle.call(&"get_tick")) + 300 * DAY,
			"PL3: a year in the ruler's prison (free at tick %d)" % int(after.get("release_tick", -1)))
		var no := desk.options(0)
		u.check(no.is_empty() or not bool(no[0]["enabled"]), "PL3: a prisoner can plot nothing")
		s.chronicle.call(&"run_to_tick", int(after.get("release_tick", 0)) + 2 * DAY)
		u.check(not bool(desk.state(0).get("captive", true)), "PL3: the prisoner walks free after the year")
	s.release()


# ---------------------------------------------------------------- PL4: a plot that is betrayed
func _pl4(u) -> void:
	var pick := _lords("free_cities", 42)          # a small court: the ruler's spouse sits in it
	var lord := int((pick["lords"] as Array)[0]) if not (pick["lords"] as Array).is_empty() else 0
	var s := _boot("free_cities", 42, lord, 2000)
	u.check(s != null, "PL4: the session boots with a lord")
	if s == null:
		return
	var desk := s.plot_desk()
	desk.issue(0, "start")
	s = _reload(s, "pl4")
	u.check(s != null and bool(s.plot_desk().state(0).get("in_plot", false)), "PL4: the plot survives a save and reload")
	if s == null:
		return
	desk = s.plot_desk()
	var kin := {}
	for t: Dictionary in s.chronicle.call(&"plot_targets", desk.person_of(0), 4, 0):
		if bool(t["kin"]):
			kin = t
	if kin.is_empty():
		for t: Dictionary in s.chronicle.call(&"plot_targets", desk.person_of(0), 3, 0):
			if bool(t["kin"]):
				kin = t
	u.check(not kin.is_empty() and float(kin.get("tell", 0.0)) == 1.0 and float(kin.get("accept", 1.0)) == 0.0,
		"PL4: the ruler's own kin are listed as certain to tell (%s)" % String(kin.get("name", "")))
	if kin.is_empty():
		s.release()
		return
	var ev0 := int(s.chronicle.call(&"event_count"))
	var res := desk.issue(0, "win_persuade:%d" % int(kin["person"])) if String(kin.get("reason", "")) != "bad_target" else desk.issue(0, "back:%d" % int(kin["person"]))
	var rv := _events_of(s, ev0, "PlotRevealed")
	var cause_ok := false
	if not rv.is_empty():
		var deeds := _events_of(s, ev0, "Deed")
		for wy: Dictionary in s.chronicle.call(&"why_events", int((rv[0] as Dictionary).get("id", 0))):
			for d: Dictionary in deeds:
				cause_ok = cause_ok or int(wy.get("id", 0)) == int(d.get("id", 0))
	u.check(String(res.get("outcome", "")) == "betrayed" and not rv.is_empty() and int((rv[0] as Dictionary).get("subkind", 0)) == 2,
		"PL4: %s tells the ruler and the plot is uncovered (%s)" % [String(kin.get("name", "")), String(res.get("notice_text", ""))])
	u.check(cause_ok, "PL4: the approach is the cause of the uncovering (why)")
	u.check(String(res.get("fate", "")) in ["prison", "executed", "exile"], "PL4: the lord is judged (%s)" % String(res.get("fate", "")))
	u.check(not bool(desk.state(0).get("in_plot", true)), "PL4: the plot is over")
	s.release()
