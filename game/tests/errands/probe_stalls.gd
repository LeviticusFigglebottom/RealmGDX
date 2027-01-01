extends SceneTree
## Which stalls of the home market are kept, by whom, hour by hour, and what can be bought there at all. Not a test: it prints.
##   godot --headless --path game --script res://tests/errands/probe_stalls.gd -- seed=11 preset=dark_age [days=4]
const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var o := {"seed": "11", "preset": "dark_age", "days": "4"}
	for a: String in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var p := HL.new(self, "stalls" + String(o.preset))
	if not await p.boot(int(o.seed), "", KEY_1, true, String(o.preset)):
		quit(1)
		return
	ValleyOrientation.of(p.v).choose("skip")
	var lines: Array = ValleyDeedsPresenter.stall_cfg()["lines"]
	var seen := {}
	var hours := {}
	print("bare: ", ValleySiegeLook.bare_stalls(p.v.session))
	for _i in int(o.days) * 14:
		await p.close_all()
		var h := WildEncounters.hour_of(p.v)
		var dp := p.v.call(&"_deeds_presenter") as ValleyDeedsPresenter
		var kept: Array = dp.call(&"_kept_stalls")
		var who: Array = []
		for a: ValleyResidents.Agent in p.v.ai_director.residents.agents:
			if a.activity in ["stall_front", "closing_stall"] and a.phase == ValleyResidents.PH_AT:
				who.append(a.key)
		if h > 8.0 and h < 18.0:
			hours["all"] = int(hours.get("all", 0)) + 1
			for i: int in kept:
				seen[i] = int(seen.get(i, 0)) + 1
				for g: String in lines[i]:
					hours[g] = int(hours.get(g, 0)) + 1
			print("%s %.1f kept %s by %s" % [p.clock_str(), h, kept, who])
		await p.wait_for(["wait_hour"] if h > 6.0 and h < 18.0 else ["wait_dawn", "wait_hour"])
	print("STALLS %s %s: kept %s; hours a good could be bought %s" % [o.preset, o.seed, seen, hours])
	var st := {}
	for g: StringName in ValleySurfaces.BASE_PRICES:
		st[g] = int(p.v.session.surfaces.market.stock.get(g, 0))
	print("stock ", st)
	await p.finish()
	quit(0)
