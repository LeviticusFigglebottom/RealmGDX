extends SceneTree
## Cloud X rank (docs/cloud/x/rank.md; QA, INBOX_X 2026-12-23 04:20): whoever begins as a person of this place is that
## person to the people here, from the first word. Four New Journeys that take up a life already lived here; in each the
## player walks up to people (E) and reads what they say:
##   RS1 a realm's own ruler: greeted as the ruler   RS2 his hall knows him
##   RS4 planted fault: the regard fixed at nobody, and the ruler is a stranger: RS1's rule is red
##   RS6 a noble without a crown: an Elder of the realm, not an Outsider   RS7 one of the watch: Sworn
##   RS3 a merchant: no rank, greeted as a neighbour
##   In RS1, RS3, RS6, RS7 nobody asks who he is and nobody calls him commoner or stranger.
##   RS5 0 script errors, 0 orphans
## Run: godot --headless --path game --script res://tests/life/test_life_regard_station.gd

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const Main := preload("res://tests/life/test_life_regard.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var _log := Main._Log.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(_log)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## New Journey as somebody already here: the ruler of a realm ("ruler"), else the first of that role who rules nothing.
## {ok, launcher, who}.
func _begin(tag: String, want: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("life_tmp_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, tag)
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	if not bool(menu.start_watch_world(5).get("ok", false)):
		return {"ok": false, "launcher": launcher}
	var ch: Object = menu.watch_mode.ch
	var leaders := {}
	for r: Dictionary in ch.call(&"get_realms"):
		leaders[int(r.get("leader", 0))] = true
	for row: Dictionary in menu.spawn_picker.inspect_settlements(ch):
		var sid := int(row["id"])
		menu.spawn_picker.generate_backgrounds(ch, sid, 0)
		var people: Array = menu.spawn_picker.takeover_candidates(ch, sid, 0)
		for p: Dictionary in people:
			var pid := int(p["id"])
			if leaders.has(pid) if want == "ruler" else (String(p["role"]) == want and not leaders.has(pid)):
				menu.choose_takeover(pid)
				var cfg := menu.launch_new_world()
				await _frames(8)
				v = launcher.active_world as LivingValley
				if v != null:                  # he wakes at six and somebody of his life comes first (ValleyOwnLife, test_own_life); here the town is asked at eleven, when it is about
					await create_timer(1.5).timeout
					ValleyOwnLife.record(v)["state"] = "told"
					ValleyLawLife.pass_minutes(v, 300)
					v.world.teleport_player(v.player_actor, TownDuty._spot(v, {"at": ["well", "stand", 0]}) + Vector3(0.0, 0.05, 0.0))      # STAGED: out of his house; the driver walks in straight lines and no door is in them
					await create_timer(2.0).timeout
				return {"ok": bool(cfg.get("ok", false)) and v != null, "launcher": launcher, "who": "%s (%s)" % [p.get("name", ""), p.get("role", "")]}
	return {"ok": false, "launcher": launcher, "who": "nobody fits"}


## What up to `n` residents say to him first: {greets: [their greeting lines], bad: [words said to a stranger]}.
func _first_words(n: int) -> Dictionary:
	var talk := ValleyTalk.of(v)
	var out := {"greets": [], "bad": []}
	var met := {}
	for _i in 40:
		for key: String in ["lyra_fenwick", "ser_aldric"] + v.ai_director.residents.agents.map(func(x: ValleyResidents.Agent) -> String: return x.key):
			var a := v.ai_director.residents.agent(key)
			if a == null or met.has(key) or (a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK) or a.activity == "stall_front":
				continue
			await LJ.walk_to(self, v, a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.1, 0.0)
			LJ.face(v, a.pos)
			await LJ.press(self, v, &"interact")
			await _frames(1)
			if v.hud_orchestrator.is_interaction_card_open():      # the key was somebody's counter beside them: put away
				v.hud_orchestrator.interaction_card.close()
				await _frames(2)
			if talk.is_open():
				met[talk.talking_key] = true
				for l: Dictionary in talk.last_response.get("lines", []):
					var t := String(l.get("text", ""))
					if String(l.get("kind", "")) == "greet":
						(out["greets"] as Array).append(l)
					for w: String in ["commoner", "stranger", "new face", "not from round here", "outsider", "don't know you", "outlander"]:
						if t.to_lower().contains(w):
							(out["bad"] as Array).append("%s: %s" % [talk.talking_key, t])
				talk.close()
			await _frames(2)
			if (out["greets"] as Array).size() >= n:
				return out
		await _frames(30)
	return out


func _all_say(w: Dictionary, regard: String, n: int) -> bool:
	return (w["greets"] as Array).size() >= n and (w["bad"] as Array).is_empty() \
		and (w["greets"] as Array).all(func(l: Dictionary) -> bool: return String(l.get("regard", "")) == regard)


func _words(j: Dictionary, w: Dictionary) -> String:
	return "%s: %s%s" % [j["who"], " / ".join(PackedStringArray((w["greets"] as Array).map(func(l: Dictionary) -> String: return String(l["text"])))),
		"" if (w["bad"] as Array).is_empty() else " BAD " + str(w["bad"])]


func _rank() -> int:
	return int(ValleyRankVerbs.of(v.session).rep(v.local_slot).get("rank_index", -1))


func _run() -> void:
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j := await _begin("regard_ruler", "ruler")
	if bool(j["ok"]):
		var g := await _first_words(3)
		_gate("RS1", _all_say(g, "ruler", 3), "the ruler is greeted as the ruler", _words(j, g))
		var hall := ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall
		await LJ.walk_to(self, v, hall.hall_pos(v), 1.0)
		await LJ.press(self, v, &"interact")
		await _frames(2)
		var body := String((v.hud_orchestrator.interaction_card.get(&"_spec") as Dictionary).get("body", ""))
		_gate("RS2", LJ.card_ids(v).has("door") and body.contains("Your own hall"), "his own hall knows him", body.left(120))
		LJ.press_card(v, "leave")
		await _frames(2)
		ValleyRegard.planted_nobody = true
		var gp := await _first_words(3)
		ValleyRegard.planted_nobody = false
		_gate("RS4", (gp["greets"] as Array).size() >= 3 and not _all_say(gp, "ruler", 3), "planted fault: the ruler is a stranger, and RS1's rule is red", _words(j, gp))
	else:
		_gate("RS1", false, "a journey as the ruler begins", str(j.get("who", "")))
	await LJ.finish(self, j)
	for row: Array in [["RS6", "noble", "elder", 4, "a noble is an Elder of his realm"], ["RS7", "guard", "sworn", 2, "one of the watch has sworn"],
			["RS3", "merchant", "born", 0, "a merchant of the place is greeted as a neighbour"]]:
		var k := await _begin("regard_" + String(row[1]), String(row[1]))
		if bool(k["ok"]):
			var w := await _first_words(3)
			_gate(row[0], _all_say(w, row[2], 3) and _rank() == int(row[3]), row[4], "rank %d | %s" % [_rank(), _words(k, w)])
		else:
			_gate(row[0], false, "a journey as a %s begins" % row[1], str(k.get("who", "")))
		v = null
		await LJ.finish(self, k)
	v = null
	await _frames(4)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base
	_gate("RS5", _log.errs.is_empty() and orphans <= 0, "no script error, no orphan node", "%d errors, %d orphans %s" % [_log.errs.size(), orphans, str(_log.errs.slice(0, 4))])
	print("test_life_regard_station: %d checks, %d failed" % [checks, fails])
	quit(mini(fails, 125))
