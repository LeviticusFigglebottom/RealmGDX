extends SceneTree
## What a player hears and meets in the nights and days after "The Iron Hand": every line of a greeting, the crier, the bell, the watch.
## Not a test: it prints. The ending is set by code.
const Play := preload("res://tests/hamlets/hamlet_play_lib.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var p := Play.new(self, "after")
	if not await p.boot(5, "", KEY_1, true, "dark_age"):
		quit(1)
		return
	var v := p.v as LivingValley
	var e := StoryEngine.of(v.session)
	var b := RealmLawBook.of(v.session)
	print("AFTER curfew before: %s, laws %s" % [b.stands("curfew"), b.here().map(func(l: Dictionary) -> String: return String(l["tag"]))])
	e._begin_run(ValleyStories.snapshot(v.session), 0, "crown", e.day)
	e.run_of(0, "crown")["state"] = "active"
	e._finish(0, e.run_of(0, "crown"), "iron", e.day)
	await p.idle(3.0)
	print("AFTER curfew now: %s '%s'" % [b.stands("curfew"), b.law("curfew").get("reason", "")])
	for d in 3:
		await p.wait_for(["wait_dusk", "wait_hour"])
		for _h in 4:
			var t: Variant = v.hud.get(&"_status_toast_lbl")
			print("AFTER %s told '%s' card '%s'" % [p.clock_str(), String(t.text) if t is Label else "", p.card_line().left(200)])
			if p.card_open():
				await p.close_all()
			await p.wait_for(["wait_hour"])
		await p.wait_for(["wait_dawn", "wait_hour"])
		await p.to_daytime(9.0, 16.0)
		for key: String in ["wendel_marsh", "rowan_ash", "orin_forge"]:
			var a := v.ai_director.residents.agent(key)
			if a == null or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
				continue
			var tk := ValleyTalk.of(v)
			var r: Dictionary = tk.open_by_key(key) if tk.has_method(&"open_by_key") else {}
			if r.is_empty():
				await p.go(a.pos, 1.7)
				p.look_at(a.pos)
				await p.frames(6)
				await p.key(KEY_E)
				await p.frames(12)
				r = tk.last_response
			print("AFTER %s %s: %s" % [p.clock_str(), key, (r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return "[%s] %s" % [l.get("kind", ""), l.get("text", "")])])
			await p.close_all()
	print("AFTER run %s, cried %s" % [e.run_of(0, "crown").get("town_n", 0), b.proclaimed.map(func(x: Dictionary) -> String: return String(x["text"]).left(200))])
	await p.finish()
	quit(0)
