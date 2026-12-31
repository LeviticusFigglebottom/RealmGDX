extends SceneTree
## Cloud PR: finds worlds for test_town_riot: where one of the near country's places rises for bread soon after the player has come. A tool, NOT
## a CI test. The world is grown as the test grows it and he is joined, without a valley; a journey's first days differ a little, so a world
## found here is a good guess, not a promise.
##   godot --headless --path game --script res://tests/pr/pr_riot_seeds.gd -- preset=dark_age from=1 to=20 years=50 days=200 [town=1]
##   town=1: only places that keep a watch (a town), for the sides

const F := preload("res://tests/pr/pr_first_seeds.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var opt := {"preset": "dark_age", "from": "1", "to": "20", "years": "50", "days": "200", "town": "0"}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	var menu := await F.menu_of(self, "riot_seeds_%s" % opt["from"])
	menu.select_preset(String(opt["preset"]))
	for sd in range(int(opt["from"]), int(opt["to"]) + 1):
		menu.set_world_seed(sd)
		if not bool(menu.start_watch_world(int(opt["years"])).get("ok", false)):
			continue
		var ch: Object = menu.watch_mode.ch
		var home := int((menu.spawn_picker.inspect_settlements(ch)[0] as Dictionary)["id"])
		var plan := RegionDesign.make_plan(sd, ch.call(&"get_settlements"), home, {}, "?", RegionSwitch.NEW_JOURNEYS)
		var near := {}
		for h: Dictionary in plan.get("hamlets", []):
			if opt["town"] == "0" or str(h.get("tier", h.get("size", ""))) in ["town", "city"]:
				near[int(h.get("settlement_id", 0))] = str(h.get("tier", h.get("kind", "?")))
		ch.call(&"player_join", 0, home, 0)
		var t0 := int(ch.call(&"get_tick"))
		var n0 := int(ch.call(&"event_count"))
		ch.call(&"run_to_tick", t0 + int(opt["days"]) * 1440)
		var found: Array = []
		for e: Dictionary in ch.call(&"events_since", n0, 0.0, false):
			if int(e["kind"]) == TownRiot.KIND and int(e.get("subkind", 0)) == TownRiot.ROSE and near.has(int(e["place"])):
				found.append([(int(e["tick"]) - t0) / 1440, near[int(e["place"])]])
		print("SEED %s %d near=%s rises=%s" % [opt["preset"], sd, near.values(), found])
		await process_frame
	quit(0)
