extends SceneTree
## QA play audit, round 3 (AUDIT_2): the EXPLORER again, for AUDIT_1 item 10 ("every place on the map has at least
## one act with a consequence, clear in one look") and the waystone stuck spot. New Journey by button clicks (Title ->
## New Journey -> Begin Journey, seed typed 11), then keys only: the map, the waystone (the round 1 walker stuck ~40 m
## short: where, on what), then every place the valley planned (wild places, nests and grounds, the lookout), nearest
## first, by keys. At each: the HUD's words, E, every choice on its card that is not a fight or a leave, one by one,
## and what changed (purse, pack, skills, hp, markers, toasts). Fresh prompts on the way (travellers, a caravan) are
## pressed too. Then nights at the Flagon under the rest's words, the waystone's trip, toward 30 hours.
## Where a place stands is read from the game's plan (the player sees it or its pin); getting there is by keys.
##
## Run: godot --headless --path game --script res://tests/qa/qa_play_explorer3.gd   (about 40 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const WAYSTONE := Vector3(-53, 0, 0)
const SKIP := ["fight", "raid", "attack", "leave", "go_on", "walk_on", "hurry", "slip", "turn_back", "close", "go", "back", "rob"]

var report: Array = []   # one row a place


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


static func pick(ids: PackedStringArray, _txt: String) -> String:
	return QP.choose(ids, ["meet", "kneel", "look", "inspect", "read", "listen", "ask", "talk", "pray", "greet", "follow"],
		["fight", "attack", "rob", "raid", "challenge", "buy", "pay", "hire", "steal", "join", "wed", "court", "trip"])


static func is_skip(id: String) -> bool:
	for s: String in SKIP:
		if id == s or id.begins_with(s + "_") or id.ends_with("_" + s) or id.findn(s) >= 0 and s.length() > 3:
			return true
	return false


func places_of(p: QP) -> Array:
	var pl := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	pl.ensure_plan(p.v)
	var out: Array = []
	for r: Dictionary in pl.plan_list:
		out.append({"id": String(r["id"]), "name": String(r["poi"]), "pos": r["pos"]})
	for n: Dictionary in pl.nest_list:
		out.append({"id": String(n["id"]), "name": String(n["id"]) + " (" + String(n["kind"]) + ")", "pos": n["pos"]})
	for vv: Variant in pl.wp.valley.get("vantages", []):
		var vt: Dictionary = vv
		out.append({"id": "vantage:" + String(vt["id"]), "name": "vantage " + String(vt["id"]), "pos": Vector3(float(vt["xz"][0]), 0, float(vt["xz"][1]))})
	return out


func snap(p: QP) -> Dictionary:
	return {"purse": p.purse(), "hp": roundi(p.v.player_actor.hp), "items": p.items(), "skills": p.skills(), "markers": p.markers(), "t": p.tick(), "toasts": p.toasts.size(),
		"needs": p.needs()}


func change(p: QP, a: Dictionary) -> String:
	var out: Array = []
	if p.purse() != int(a.purse):
		out.append("purse %+d" % (p.purse() - int(a.purse)))
	if roundi(p.v.player_actor.hp) != int(a.hp):
		out.append("hp %d->%d" % [int(a.hp), roundi(p.v.player_actor.hp)])
	var d := QP._dict_diff(a.items, p.items())
	if d != "":
		out.append("pack{%s}" % d)
	d = QP._dict_diff(a.skills, p.skills())
	if d != "":
		out.append("skills{%s}" % d)
	var mk: Array = p.markers().filter(func(m: String) -> bool: return not (a.markers as Array).has(m))
	if not mk.is_empty():
		out.append("pins+%s" % str(mk))
	if p.needs() != String(a.needs):
		out.append("needs '%s'->'%s'" % [String(a.needs), p.needs()])
	if p.tick() - int(a.t) > 3:
		out.append("clock +%d" % (p.tick() - int(a.t)))
	var ts: Array = []
	for i in range(int(a.toasts), p.toasts.size()):
		ts.append(String((p.toasts[i] as Dictionary).text))
	if not ts.is_empty():
		out.append("toasts %s" % str(ts))
	return "; ".join(out) if not out.is_empty() else "NOTHING CHANGED"


## Walk to a place by keys and find its prompt (round it by keys if needed). Returns the prompt ("" = none).
func approach(p: QP, at: Vector3) -> String:
	p.stop_on_prompt = true
	for _try in 6:
		var via := await p.go(at, 3.0)
		var fp := p.fresh_prompt()
		var d := Vector2(at.x - p.v.player_actor.global_position.x, at.z - p.v.player_actor.global_position.z).length()
		if fp != "" and d > 6.0:
			# a prompt on the way (a traveller, a caravan, a vignette): a curious walker presses it
			p.doing = "pressing E on the way: " + fp
			await p.use_prompt(pick, "[on the way]", 2)
			continue
		break
	p.stop_on_prompt = false
	if p.hud_prompt() != "":
		return p.hud_prompt()
	for k in 8:
		var a := TAU * float(k) / 8.0
		await p.walk_keys(at + Vector3(sin(a), 0, cos(a)) * 3.0, 0.6, 4.0)
		p.look_at(at)
		await p.frames(4)
		if p.hud_prompt() != "":
			return p.hud_prompt()
	return ""


func visit(p: QP, pl: Dictionary) -> void:
	var at: Vector3 = pl.pos
	p.doing = "to %s (%d,%d)" % [String(pl.name), roundi(at.x), roundi(at.z)]
	var t_arr := p.clock_str()
	var pr := await approach(p, at)
	var here := p.v.player_actor.global_position
	var row := {"place": String(pl.name), "id": String(pl.id), "at": "(%d,%d)" % [roundi(at.x), roundi(at.z)], "arrived": t_arr + " -> " + p.clock_str(),
		"off_m": snappedf(Vector2(at.x - here.x, at.z - here.z).length(), 0.1), "prompt": pr, "acts": []}
	if pr == "":
		p.log_row("PLACE %s: no prompt within reach" % String(pl.name), str(row))
		report.append(row)
		return
	var s0 := snap(p)
	await p.key("E")
	await p.frames(10)
	var ids := p.card_ids()
	row["card"] = p.card_text().left(300)
	row["ids"] = str(ids)
	row["e_result"] = change(p, s0)
	p.log_row("PLACE %s: E under '%s'" % [String(pl.name), pr], "card %s ids %s | %s" % [p.card_text(), str(ids), row["e_result"]], "key")
	var tried := {}
	for _n in 5:
		ids = p.card_ids()
		var want := ""
		for id: String in ids:
			if not tried.has(id) and not is_skip(id):
				want = id
				break
		if want == "":
			break
		tried[want] = true
		var s1 := snap(p)
		var ok := await p.press_card(want)
		await p.frames(12)
		var ch := change(p, s1)
		(row["acts"] as Array).append("%s => %s" % [want, ch])
		p.log_row("PLACE %s: click '%s'" % [String(pl.name), want], "ok=%s | %s | card now: %s" % [str(ok), ch, p.card_text().left(200)], "click")
		if not p.v._is_any_modal_open():
			# the card closed: open it again by E for the next choice, if the words are still up
			if p.hud_prompt() == "":
				break
			await p.key("E")
			await p.frames(10)
			if p.card_ids().is_empty():
				break
	row["skipped"] = str(Array(p.card_ids()).filter(func(i: String) -> bool: return not tried.has(i)))
	await p.close_all()
	report.append(row)


func _run() -> void:
	var p := QP.new(self, "explorer3")
	var wall := Time.get_ticks_msec()
	if not await p.boot_clicks(""):
		quit(1)
		return
	p.log_row("arrive (clicks: New Journey, Begin Journey)", "GOAL '%s' | toasts %s" % [p.goal(), str(p.toasts)])
	await p.peek_panel("M")
	# The waystone, by keys from the arrival spot (round 1: stuck about 40 m short).
	p.doing = "to the waystone"
	var st0 := p.stuck_spots.size()
	var via := await p.go(WAYSTONE, 2.0)
	p.log_row("WAYSTONE walk", "%s | stuck spots on the way: %s" % [via, str(p.stuck_spots.slice(st0))], via)
	await p.use_prompt(func(_ids: PackedStringArray, _t: String) -> String: return "", "(read the waystone card)", 1)
	var todo := places_of(p)
	p.log_row("the valley's places (read from the plan, as pins/landmarks)", str(todo.map(func(x: Dictionary) -> String: return "%s@(%d,%d)" % [x.name, roundi((x.pos as Vector3).x), roundi((x.pos as Vector3).z)])))
	var s1 := false
	var s5 := false
	while not todo.is_empty() and Time.get_ticks_msec() - wall < 2400000:
		var me := p.v.player_actor.global_position
		var bi := 0
		for i in todo.size():
			if me.distance_to(todo[i].pos) < me.distance_to(todo[bi].pos):
				bi = i
		var pl: Dictionary = todo[bi]
		todo.remove_at(bi)
		await visit(p, pl)
		if not s1 and p.played_min() >= 60:
			s1 = true
			p.log_row("SAMPLE 1h", "places done %d | purse %d hp %d | GOAL '%s'" % [report.size(), p.purse(), roundi(p.v.player_actor.hp), p.goal()])
		if not s5 and p.played_min() >= 300:
			s5 = true
			p.log_row("SAMPLE 5h", "places done %d | purse %d hp %d | GOAL '%s'" % [report.size(), p.purse(), roundi(p.v.player_actor.hp), p.goal()])
		if p.v.player_actor.downed_t >= 0.0:
			p.log_row("explorer is down", str(p.v.get(&"last_defeat")).left(300))
			await p.idle(10.0)
			await p.close_all()
		var m := posmod(p.tick(), 1440)
		if m >= 23 * 60 or m < 5 * 60:
			# Night: back to the Flagon and the rest's words.
			var slept := await p.sleep_flagon("(night, explorer)")
			p.log_row("night", "slept %d min" % slept)
	await p.peek_panel("M")
	p.log_row("all places done", "played %d" % p.played_min())
	# Nights and the waystone's trip, toward 30 hours.
	var guard := 0
	while p.played_min() < 1800 and guard < 6 and Time.get_ticks_msec() - wall < 3000000:
		guard += 1
		var m := posmod(p.tick(), 1440)
		if m >= 20 * 60 or m < 6 * 60:
			await p.sleep_flagon("(night)")
			continue
		p.doing = "to the waystone for a trip"
		await p.go(WAYSTONE, 2.0)
		var trip_pick := func(ids: PackedStringArray, _t: String) -> String:
			for id: String in ids:
				if id.begins_with("trip_"):
					return id
			return ""
		await p.use_prompt(trip_pick, "(take the first trip)", 1)
		await p.frames(120)
		p.log_row("after the trip", "settlement %d, place %s" % [p.v.session.active_settlement_id, p.place()])
		await p.roam([p.v.player_actor.global_position + Vector3(20, 0, 0), p.v.player_actor.global_position + Vector3(0, 0, 20)], p.played_min() + 120, pick, 150.0)
		await p.sleep_flagon("(after the trip)")
	p.log_row("SAMPLE end", "played %d | purse %d hp %d needs '%s'" % [p.played_min(), p.purse(), roundi(p.v.player_actor.hp), p.needs()])
	print("  PLACES REPORT:")
	for r: Dictionary in report:
		print("   %s" % JSON.stringify(r))
	p.print_bins()
	print("  stuck spots: %s" % JSON.stringify(p.stuck_spots))
	print("  hitches (%d): %s" % [p.hitches.size(), JSON.stringify(p.hitches)])
	print("  loads: %s" % JSON.stringify(p.loads))
	print("  toast repeats: " + str(p.summary().toast_repeats))
	print("  keys: " + str(p.keys_used) + " how: " + str(p.how))
	print("  errors %d warn %d: %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.write_json()
	await p.finish()
	quit(0)
