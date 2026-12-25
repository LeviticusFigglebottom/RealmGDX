class_name PlotDesk
extends RefCounted
## Plots against a ruler (SIM_CONTRACT §20.12; docs/VISION.md section 2.1, owner direction 2026-12-21): the levers a
## player has to overturn a ruler, scaled by standing. Per player slot it says which plot acts the slot's person may
## take, with the odds Chronicle draws against, and submits them as commands; Chronicle is the authority
## (OP_P_PLOT, chronicle/src/players.cpp), this desk explains, routes and tells what came of it.
##
## Acts (PlotAction, core_tokens.h): start a plot (standing 2), join the realm's plot (if you know of it), back a
## claimant for the seat (standing 2), win a person over by persuasion or a gift from the purse, strike for the seat
## (the organiser; standing 3 to take it yourself, 2 to seat a claimant), raise a rising (the plotters' lands break
## away), expose the plot to the ruler for favour, leave. Failure is judged by standing in Chronicle: the gallows for a
## nobody, a year in prison, or exile with a price on your head (the price also reaches the walked town's watch as a
## bounty, TrialSim.record_crime).
##
## What a player sees: the war-council table's "Plots against the ruler" page (options()), the plot's line on the
## table (tile()), a notice and a journal line for each act (issue()), and a rumour for everyone in the realm when the
## plot comes into the open (a coup, a crushed plot, a betrayal, a rising). Words: game/ui/strings/en_ui.json `plot.*`.
##
## MULTIPLAYER_READY: every call names a player slot; the command goes through the session's CommandBus (slot owns
## actor, client_seq), the session's router (ValleySimCommandRouter `realm_plot`) and on to Chronicle.submit_plot with
## the slot's Chronicle client_seq. No singletons, no state
## of its own beyond the last result per slot (the plot lives in Chronicle's save).

const OP := &"realm_plot"
## PlotAction tokens in Chronicle order (index = PlotAction).
const ACTIONS: Array[String] = ["none", "start", "join", "back", "win_persuade", "win_pay", "strike", "revolt", "expose", "leave", "hear", "served", "ransom", "friend", "escape", "plead", "pardon"]
## A gift offered from the purse when none is named (copper pennies).
const GIFT_CP := 500
## How many people each "win" or "back" act lists (the most willing first).
const TARGETS_SHOWN := 4
## Winning somebody over at the map table: how long it takes to find them and speak alone, and the hours nobody can be spoken to.
const ASK_MIN := 60
const ABED_FROM_H := 23
const ABED_TO_H := 6
## Kinds whose people are named in the realm's talk once the plot is out (a rumour for every slot in the realm).
const PUBLIC_OUTCOMES: Array[String] = ["coup", "crushed", "betrayed", "exposed", "taken", "revolt"]

var session: Object = null              # ValleySession (duck-typed: chronicle, game_session, notice_feed, quest_log)
var _routed: int = 0                    # bus commands the session's router handed to route_to_chronicle
var _results: Dictionary = {}           # player_slot -> last issue() result
var _names: Dictionary = {}             # person id -> name (from the binding's rows)
var _strings: UiStrings = null


func _init(p_session: Object = null) -> void:
	var zzt := Time.get_ticks_usec()
	session = p_session
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _init:47")
	CommandOps.register(OP, CommandOps.Route.SIM, ["action", "target", "amount"])


func _chronicle() -> Object:
	var zzt := Time.get_ticks_usec()
	return session.get(&"chronicle") as Object if session != null else null


func text(key: String, params: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	if _strings == null:
		_strings = UiStrings.new()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd text:57")
	return _strings.tr_key(key, params, key)


## The Chronicle person of `player_slot` (0 if the slot has not joined).
func person_of(player_slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd person_of:63")
	if ch == null:
		return 0
	zzt = LoadTrace.zz(zzt, "plot_desk.gd person_of:65")
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == player_slot and bool(row.get("active", false)):
			return int(row.get("person", 0))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd person_of:69")
	return 0


func _chronicle_seq(player_slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	for row_v: Variant in _chronicle().call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == player_slot:
			return int(row.get("last_client_seq", 0)) + 1
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _chronicle_seq:77")
	return 1


func _bound() -> bool:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _bound:82")
	return ch != null and ch.has_method(&"submit_plot")


## The slot's plot as Chronicle reads it (Chronicle.plot_state): realm, ruler, plot, leader, claimant, seat, members,
## officers in it, standing (1..4), court regard, strike and rising odds (0..1), captive/outlaw.
func state(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd state:89")
	if not _bound() or pid == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "plot_desk.gd state:91")
	var st: Dictionary = _chronicle().call(&"plot_state", pid)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd state:92")
	for k: String in ["ruler", "leader", "claimant", "seat"]:
		if int(st.get(k, 0)) != 0:
			_names[int(st[k])] = String(st.get(k + "_name", ""))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd state:95")
	return st


static func _pct(v: float) -> String:
	var zzt := Time.get_ticks_usec()
	return "%d%%" % int(round(clampf(v, 0.0, 1.0) * 100.0))


## The war-council table's line for the slot's plot: {k, v}.
func tile(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := state(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd tile:105")
	if st.is_empty() or int(st.get("realm", 0)) == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "plot_desk.gd tile:107")
	var v := ""
	zzt = LoadTrace.zz(zzt, "plot_desk.gd tile:108")
	if bool(st.get("in_plot", false)):
		v = text("plot.tile.line", {"members": int(st.get("members", 0)), "officers_in": int(st.get("officers_in", 0)),
			"officers": int(st.get("officers", 0)), "strike": _pct(float(st.get("strike", 0.0))), "revolt": _pct(float(st.get("revolt", 0.0)))})
	else:
		v = text("plot.tile.none", {"standing": "%.1f" % float(st.get("standing", 1.0))})
	zzt = LoadTrace.zz(zzt, "plot_desk.gd tile:113")
	return {"k": text("plot.tile.title"), "v": v}


func _reason_text(why: String) -> String:
	var zzt := Time.get_ticks_usec()
	return text("plot.reason." + why) if why != "" else ""


func _row(id: String, label: String, hint: String, why: String, extra: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row := {"id": id, "label": label, "hint": hint, "enabled": why == "", "reason": why, "reason_text": _reason_text(why)}
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _row:122")
	row.merge(extra, true)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _row:123")
	return row


## Every plot act for `player_slot`: {id, label, hint, enabled, reason, reason_text, [target, accept, tell, odds]}.
## ids: "start", "join", "back:<person>", "win_persuade:<person>", "win_pay:<person>", "strike", "revolt", "expose", "leave".
func options(player_slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:130")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:131")
	if not _bound():
		out.append(_row("start", text("plot.opt.start", {"ruler": ""}), "", "no_binding"))
		return out
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:134")
	if pid == 0:
		out.append(_row("start", text("plot.opt.start", {"ruler": ""}), "", "no_slot"))
		return out
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:137")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:138")
	var st := state(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:139")
	var names := {"ruler": String(st.get("ruler_name", "")), "leader": String(st.get("leader_name", "")),
		"seat": String(st.get("seat_name", "")), "realm": String(st.get("realm_name", ""))}
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:141")
	var in_plot := bool(st.get("in_plot", false))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:142")
	if is_ruler(player_slot):
		# The ruler is offered no plot against their own seat and no claimant for it: only word of a plot against them.
		if int(st.get("plot", 0)) != 0 and PlotThread.of(session).knows(player_slot, int(st.plot)):      # somebody has warned him (PlotLife)
			var chk: Dictionary = ch.call(&"plot_check", pid, ACTIONS.find("expose"), 0, 0)
			out.append(_row("expose", text("plot.opt.expose", names), text("plot.opt.expose.hint", names),
				"" if bool(chk.get("ok", false)) else String(chk.get("reason", "bad_action"))))
		else:
			out.append(_row("none", text("plot.opt.none_ruler", names), "", "unknown_plot"))
		return out
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:151")
	var simple := func(action: String, target: int = 0, amount: int = 0) -> String:
		var chk: Dictionary = ch.call(&"plot_check", pid, ACTIONS.find(action), target, amount)
		return "" if bool(chk.get("ok", false)) else String(chk.get("reason", "bad_action"))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:154")
	var risk := text("plot.risk." + String(st.get("fate", "gallows")))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:155")
	if not in_plot:
		out.append(_row("start", text("plot.opt.start", names), text("plot.opt.start.hint", names) + " " + risk, simple.call("start")))
		if int(st.get("plot", 0)) != 0:
			out.append(_row("join", text("plot.opt.join", names), text("plot.opt.join.hint", names) + " " + risk, simple.call("join")))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:159")
	for t: Dictionary in _targets(pid, 3, 0, TARGETS_SHOWN):
		var nm := {"name": String(t.get("name", "")), "role": String(t.get("role", "")), "accept": _pct(float(t.get("accept", 0.0))),
			"tell": _pct(float(t.get("tell", 0.0)))}
		out.append(_row("back:%d" % int(t["person"]), text("plot.opt.back", nm), text("plot.opt.back.hint", nm),
			"" if bool(t.get("ok", false)) else String(t.get("reason", "bad_target")),
			{"target": int(t["person"]), "accept": float(t.get("accept", 0.0)), "tell": float(t.get("tell", 0.0))}))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:165")
	if in_plot:
		var purse := _purse(player_slot)
		for kind: int in [4, 5]:
			for t: Dictionary in _targets(pid, kind, GIFT_CP if kind == 5 else 0, TARGETS_SHOWN):
				var nm := {"name": String(t.get("name", "")), "role": String(t.get("role", "")), "amount": VoiceWords.money(GIFT_CP),
					"accept": _pct(float(t.get("accept", 0.0))), "tell": _pct(float(t.get("tell", 0.0)))}
				var why := "" if bool(t.get("ok", false)) else String(t.get("reason", "bad_target"))
				if why == "" and kind == 5 and purse >= 0 and purse < GIFT_CP:
					why = "funds"
				out.append(_row("%s:%d" % [ACTIONS[kind], int(t["person"])], text("plot.opt." + ACTIONS[kind], nm), text("plot.opt.win.hint", nm), why,
					{"target": int(t["person"]), "accept": float(t.get("accept", 0.0)), "tell": float(t.get("tell", 0.0))}))
		var so := names.duplicate()
		so["odds"] = _pct(float(st.get("strike", 0.0)))
		out.append(_row("strike", text("plot.opt.strike", so), text("plot.opt.strike.hint", so) + " " + risk, simple.call("strike"), {"odds": float(st.get("strike", 0.0))}))
		var ro := names.duplicate()
		ro["odds"] = _pct(float(st.get("revolt", 0.0)))
		out.append(_row("revolt", text("plot.opt.revolt", ro), text("plot.opt.revolt.hint", ro) + " " + risk, simple.call("revolt"), {"odds": float(st.get("revolt", 0.0))}))
		out.append(_row("leave", text("plot.opt.leave", names), text("plot.opt.leave.hint", names), simple.call("leave")))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:183")
	if int(st.get("plot", 0)) != 0:
		out.append(_row("expose", text("plot.opt.expose", names), text("plot.opt.expose.hint", names), simple.call("expose")))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd options:185")
	return out


## True when the slot's person rules the realm they are sworn to (the plots page then speaks of plots against them).
func is_ruler(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd is_ruler:191")
	return pid != 0 and _bound() and int(state(player_slot).get("ruler", 0)) == pid


func _targets(pid: int, action: int, amount: int, limit: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var rows: Array = _chronicle().call(&"plot_targets", pid, action, amount)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _targets:196")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _targets:197")
	var s := _slot_of(pid)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _targets:198")
	for r0: Dictionary in rows:
		if bool(r0.get("ok", false)) and PlotThread.of(session).tried_today(s, int(r0.person), int(_chronicle().call(&"get_tick"))):
			r0["ok"] = false
			r0["reason"] = "asked_today"
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _targets:202")
	rows = rows.filter(func(r: Dictionary) -> bool: return String(r.get("reason", "")) != "asked_today") + rows.filter(func(r: Dictionary) -> bool: return String(r.get("reason", "")) == "asked_today")
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _targets:203")
	for r_v: Variant in rows:
		var r: Dictionary = r_v
		_names[int(r.get("person", 0))] = String(r.get("name", ""))
		if out.size() < limit:
			out.append(r)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _targets:208")
	return out


func _slot_of(pid: int) -> int:
	var zzt := Time.get_ticks_usec()
	for row: Dictionary in _chronicle().call(&"players"):
		if int(row.get("person", 0)) == pid:
			return int(row.get("slot", 0))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _slot_of:215")
	return 0


func _purse(player_slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var mn := ValleyManor.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _purse:220")
	return mn.purse_of(player_slot) if mn != null else -1


func _purse_move(player_slot: int, delta: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var mn := ValleyManor.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _purse_move:225")
	return mn.purse_move(player_slot, delta) if mn != null else false


## Takes plot act `option_id` for `player_slot` (an id from options()). CommandBus -> Chronicle.submit_plot; with
## opts.apply_now (default true) Chronicle runs one minute so P0 applies it and the outcome is read at once.
## opts.amount_cp: the gift for win_pay (default GIFT_CP). Returns {ok, outcome, action, text, fate, fate_text,
## event_id, reason, reason_text, state}. outcome: formed | backed | joined | won | refused | betrayed | coup |
## crushed | revolt | exposed | left | pending.
func issue(player_slot: int, option_id: String, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var action := option_id.get_slice(":", 0)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:235")
	var target := int(option_id.get_slice(":", 1)) if option_id.contains(":") else 0
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:236")
	var a := ACTIONS.find(action)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:237")
	if a <= 0:
		return _fail(player_slot, "bad_action")
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:239")
	if not _bound():
		return _fail(player_slot, "no_binding")
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:241")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:242")
	if pid == 0:
		return _fail(player_slot, "no_slot")
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:244")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:245")
	var amount := int(opts.get("amount_cp", GIFT_CP)) if action == "win_pay" else (1 if action == "expose" and bool(opts.get("hang", false)) else 0)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:246")
	var chk: Dictionary = ch.call(&"plot_check", pid, a, target, amount)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:247")
	if not bool(chk.get("ok", false)):
		return _fail(player_slot, String(chk.get("reason", "bad_action")))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:249")
	if action in ["back", "win_persuade", "win_pay"]:
		if PlotThread.of(session).tried_today(player_slot, target, int(ch.call(&"get_tick"))):
			return _fail(player_slot, "asked_today")
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:252")
	if action == "win_pay" and not _purse_move(player_slot, -amount):
		return _fail(player_slot, "funds")
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:254")
	var before := state(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:255")
	if target != 0 and not _names.has(target):
		_targets(pid, a if a in [3, 4, 5] else 4, amount, 64)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:257")
	if action in ["back", "win_persuade", "win_pay"]:
		PlotThread.of(session).note_try(player_slot, target, int(ch.call(&"get_tick")))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:259")
	var ev_before := int(ch.call(&"event_count"))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:260")
	var rej_before: int = (ch.call(&"plot_rejections", 0) as Array).size()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:261")
	var gs: Object = session.get(&"game_session") as Object
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:262")
	var bus: CommandBus = gs.get(&"bus") as CommandBus if gs != null else null
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:263")
	var bus_slots: PlayerSlots = bus.slots if bus != null else null
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:264")
	var routed0 := _routed
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:265")
	if bus != null and bus_slots != null and bus_slots.is_active(player_slot):
		var seq := int(bus_slots.row(player_slot).get("last_client_seq", 0)) + 1
		var cmd := GameCommand.make(bus_slots.person_of(player_slot), OP, {"action": a, "target": target, "amount": amount}, player_slot, seq)
		var err := bus.submit(cmd)
		if err != "":
			if action == "win_pay":
				_purse_move(player_slot, amount)
			return _fail(player_slot, err)
		bus.flush()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:274")
	if _routed == routed0:
		_to_chronicle(player_slot, a, target, amount)     # no router on this bus (a bare Chronicle test host)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:276")
	if bool(opts.get("apply_now", true)):
		# The command arrives at the Chronicle's next step (an hour at most): run until P0 has taken it.
		var want := _chronicle_seq(player_slot)
		var t0 := int(ch.call(&"get_tick"))
		for step: int in [1, 60, 120, 240, 1440]:
			ch.call(&"run_to_tick", t0 + step)
			if _chronicle_seq(player_slot) > want or (ch.call(&"plot_rejections", 0) as Array).size() > rej_before:
				break
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:284")
	var res := _read_outcome(player_slot, pid, action, target, before, ev_before)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:285")
	if String(res.get("outcome", "")) == "pending":
		var rej: Array = ch.call(&"plot_rejections", 0)
		if rej.size() > rej_before:
			var why := String((rej.back() as Dictionary).get("reason", "pending"))
			if action == "win_pay":
				_purse_move(player_slot, amount)
			return _fail(player_slot, why)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:292")
	if action == "win_pay" and String(res.get("outcome", "")) in ["refused", "betrayed"]:
		_purse_move(player_slot, amount)               # a gift refused stays in the purse
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:294")
	res["quiet"] = bool(opts.get("quiet", false))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:295")
	if not bool(res.quiet):                            # quiet: somebody will come and tell him, and bring his reward (PlotLife)
		if String(res.get("outcome", "")) == "exposed":    # what the Chronicle's treasury paid him is in his purse
			res["paid_cp"] = pay(player_slot, reward_cp(before))
		_surface(player_slot, res)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:299")
	_results[player_slot] = res
	zzt = LoadTrace.zz(zzt, "plot_desk.gd issue:300")
	return res


## The reward `st` (state()) promises, in copper pennies.
static func reward_cp(st: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return int(st.get("reward", 0)) * int(st.get("cp_per_unit", 10))


func pay(player_slot: int, cp: int) -> int:
	var zzt := Time.get_ticks_usec()
	return cp if cp != 0 and _purse_move(player_slot, cp) else 0


## Somebody told the slot of the realm's plot (PA_HEAR): it may join or expose it from now on. Nothing is said about it.
func hear(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _quiet_act(player_slot, "hear")


static func abed(tick: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return PlotThread.in_hours(tick, ABED_FROM_H, ABED_TO_H)


func refuse_abed(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _fail(player_slot, "abed")


## The slot has sat out the walked world's cell (PA_SERVED): the Chronicle holds its person no longer.
func served(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _quiet_act(player_slot, "served") and not bool(state(player_slot).get("captive", false))


## One of a sentenced plotter's ways out (ransom | friend | escape | plead | pardon), at the Chronicle's odds; `cp` is paid from the purse.
## {ok, before, after}: state() on either side of it; what came of it is the difference.
func way_out(player_slot: int, act: String, target := 0, cp := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var before := state(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd way_out:334")
	if cp > 0 and not _purse_move(player_slot, -cp):
		return {"ok": false, "before": before, "after": before}
	zzt = LoadTrace.zz(zzt, "plot_desk.gd way_out:336")
	var done := _quiet_act(player_slot, act, target, cp)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd way_out:337")
	if not done and cp > 0:
		_purse_move(player_slot, cp)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd way_out:339")
	return {"ok": done, "before": before, "after": state(player_slot)}


func _quiet_act(player_slot: int, act: String, target := 0, amount := 0) -> bool:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _quiet_act:344")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _quiet_act:345")
	if not _bound() or pid == 0 or not bool((ch.call(&"plot_check", pid, ACTIONS.find(act), target, amount) as Dictionary).get("ok", false)):
		return false
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _quiet_act:347")
	var want := _chronicle_seq(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _quiet_act:348")
	_to_chronicle(player_slot, ACTIONS.find(act), target, amount)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _quiet_act:349")
	var t0 := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _quiet_act:350")
	for step: int in [1, 60]:
		ch.call(&"run_to_tick", t0 + step)
		if _chronicle_seq(player_slot) > want:
			break
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _quiet_act:354")
	return true


## The price on the slot's head reaches the walked town's watch as a bounty.
func post_price(player_slot: int, price: int, now: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyCausalRipples._record_trial_crime(session, player_slot, {"deed_kind": "Betray", "subtype": "plot",
		"bounty_delta": price * 10, "confidence": 255, "traced": true, "witness_ids": [], "tick": now})


func last_result(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_results.get(player_slot, {}) as Dictionary).duplicate(true)


func _fail(player_slot: int, why: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := {"ok": false, "outcome": "refused_by_rule", "reason": why, "reason_text": _reason_text(why)}
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _fail:369")
	_results[player_slot] = r
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _fail:370")
	return r


func _name(pid: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(_names.get(pid, ""))


func _actor(e: Dictionary, i: int) -> int:
	var zzt := Time.get_ticks_usec()
	var acts: Array = e.get("actors", [])
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _actor:379")
	return int((acts[i] as Dictionary).get("id", 0)) if i < acts.size() else 0


## Reads what the act did from the events it raised (and the slot's own fate: prison, exile and a price, the gallows).
func _read_outcome(player_slot: int, pid: int, action: String, target: int, before: Dictionary, ev_before: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:385")
	var after := state(player_slot)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:386")
	var res := {"ok": true, "action": action, "outcome": "pending", "event_id": 0, "events": [], "fate": "", "fate_text": ""}
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:387")
	var vars := {"ruler": String(before.get("ruler_name", "")), "realm": String(before.get("realm_name", "")),
		"leader": String(before.get("leader_name", "")), "name": _name(target), "seat": String(after.get("ruler_name", "")),
		"old": String(before.get("ruler_name", "")), "place": "", "price": 0, "new_realm": ""}
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:390")
	for e_v: Variant in ch.call(&"events_since", ev_before, 0.0, false):
		var e: Dictionary = e_v
		var kname := String(DirectiveDesk._event_kind_name(int(e.get("kind", 0))))
		(res["events"] as Array).append({"id": int(e.get("id", 0)), "kind": kname, "text": DirectiveDesk._body(String(e.get("text", "")), int(e.get("tick", 0)))})
		var sub := int(e.get("subkind", 0))
		match kname:
			"PlotFormed":
				if _actor(e, 0) == pid:
					res["outcome"] = "formed"
					res["event_id"] = int(e.get("id", 0))
			"PlotJoined":
				if _actor(e, 0) == pid:
					res["outcome"] = "joined" if action == "join" else "backed"
				elif _actor(e, 0) == target:
					res["outcome"] = "backed" if action == "back" else "won"
				res["event_id"] = int(e.get("id", 0))
			"Deed":
				if _actor(e, 0) == pid and int(e.get("payload0", -1)) == 0 and String(res["outcome"]) in ["pending", "formed"]:
					res["outcome"] = "refused"
					res["event_id"] = int(e.get("id", 0))
			"PlotRevealed":   # PlotReveal: 1 a member told (exposed), 2 an approached person told (betrayed), else crushed
				res["outcome"] = "exposed" if sub == 1 else ("betrayed" if sub == 2 else ("taken" if sub == 4 else "crushed"))
				res["event_id"] = int(e.get("id", 0))
			"Succession":
				if sub == 1:
					res["outcome"] = "coup"
					res["event_id"] = int(e.get("id", 0))
					vars["seat"] = String(after.get("ruler_name", ""))
			"Revolt":
				res["outcome"] = "revolt"
				res["event_id"] = int(e.get("id", 0))
				vars["new_realm"] = String(after.get("realm_name", ""))
			"PlotAbandoned":
				res["outcome"] = "left"
			"Verdict":
				if _actor(e, 0) == pid:
					res["fate"] = "executed" if sub == 2 else "prison"       # PlotSentence: condemned, or a year
			"Exile":
				if _actor(e, 0) == pid:
					res["fate"] = "exile"
			"BountyPosted":
				if _actor(e, 0) == pid:
					vars["price"] = int(e.get("payload0", 0))
			"Execution":
				if _actor(e, 0) == pid:
					res["fate"] = "executed"
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:436")
	if action == "leave" and String(res["outcome"]) == "pending" and not bool(after.get("in_plot", false)):
		res["outcome"] = "left"
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:438")
	if String(res["outcome"]) == "pending" and action == "back" and bool(after.get("in_plot", false)) and int(after.get("claimant", 0)) == target:
		res["outcome"] = "backed"
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:440")
	vars["place"] = _place_name(int(before.get("realm", 0)))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:441")
	var o := String(res["outcome"])
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:442")
	res["text"] = text("plot.result." + o, vars)
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:443")
	if String(res["fate"]) != "":
		res["fate_text"] = text("plot.fate." + String(res["fate"]), vars)
		res["price"] = int(vars["price"])
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:446")
	res["vars"] = vars
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:447")
	res["state"] = after
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _read_outcome:448")
	return res


func _place_name(realm: int) -> String:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _place_name:453")
	for r_v: Variant in ch.call(&"get_realms"):
		var r: Dictionary = r_v
		if int(r.get("id", 0)) == realm:
			var cap := int(r.get("capital", 0))
			for s_v: Variant in ch.call(&"get_settlements"):
				if int((s_v as Dictionary).get("id", 0)) == cap:
					return String((s_v as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _place_name:460")
	return ""


## Tells the slot (a notice and a journal line), the walked town's watch (a price on the slot's head becomes a bounty
## there), and everyone in the realm when the plot is out in the open (a rumour each).
func _surface(player_slot: int, res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var now := int(_chronicle().call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:467")
	var line := String(res.get("text", ""))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:468")
	if String(res.get("fate_text", "")) != "":
		line = "%s %s" % [line, String(res["fate_text"])]
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:470")
	res["notice_text"] = line
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:471")
	var o := String(res.get("outcome", ""))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:472")
	var key := "event.PlotRevealed" if o in ["crushed", "betrayed", "exposed", "taken"] else ("event.Succession" if o == "coup" else ("event.Revolt" if o == "revolt" else "event.PlotJoined"))
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:473")
	var sid := int(session.get(&"active_settlement_id")) if session != null else 0
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:474")
	var nf: Object = session.get(&"notice_feed") if session != null else null
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:475")
	if nf != null and nf.has_method(&"push_notice") and line != "":
		res["notice"] = nf.call(&"push_notice", player_slot, key, {"text": line, "settlement_id": sid, "player_settlement_id": sid,
			"in_settlement": true, "tick": now, "importance": 0.8, "event_id": int(res.get("event_id", 0))})
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:478")
	var ql: Object = session.get(&"quest_log") if session != null else null
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:479")
	if ql != null and line != "":
		ql.call(&"record_rumor", player_slot, {"rumor_id": "plot_%d_%d" % [now, player_slot], "settlement_id": sid, "tick": now, "text": line})
		if o in PUBLIC_OUTCOMES:
			var talk := text("plot.rumour." + o, res.get("vars", {}) as Dictionary)
			res["rumour_text"] = talk
			for row_v: Variant in _chronicle().call(&"players"):
				var row: Dictionary = row_v
				var s := int(row.get("slot", -1))
				if s >= 0 and s != player_slot and bool(row.get("active", false)):
					ql.call(&"record_rumor", s, {"rumor_id": "plot_talk_%d_%d" % [now, s], "settlement_id": sid, "tick": now, "text": talk})
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _surface:489")
	if int(res.get("price", 0)) > 0:
		res["bounty"] = post_price(player_slot, int(res["price"]), now)


## The session's command router (ValleySimCommandRouter, `realm_plot`) hands the desk's bus command here; it goes on
## to Chronicle with the slot's Chronicle client_seq. The desk never replaces the bus's sink (no chain to loop).
func route_to_chronicle(cmd: GameCommand) -> void:
	var zzt := Time.get_ticks_usec()
	if cmd == null or cmd.op != OP:
		return
	zzt = LoadTrace.zz(zzt, "plot_desk.gd route_to_chronicle:498")
	_routed += 1
	zzt = LoadTrace.zz(zzt, "plot_desk.gd route_to_chronicle:499")
	_to_chronicle(cmd.slot, int(cmd.args.get("action", 0)), int(cmd.args.get("target", 0)), int(cmd.args.get("amount", 0)))


func _to_chronicle(player_slot: int, action: int, target: int, amount: int) -> void:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _to_chronicle:504")
	if ch == null or not ch.has_method(&"submit_plot"):
		return
	zzt = LoadTrace.zz(zzt, "plot_desk.gd _to_chronicle:506")
	ch.call(&"submit_plot", person_of(player_slot), player_slot, action, target, amount, _chronicle_seq(player_slot))
