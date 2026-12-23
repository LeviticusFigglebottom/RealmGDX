extends SceneTree
## QA playtest 2 (claude/trial-s4b): ten fights with people and beasts from New Journey, by keys: Ser Aldric's spar in
## the yard four times (mash, guard, parry, dodge), the crag's outlaws, wolves on the way, and standing still among them.
## Run: godot --headless --path game --script res://tests/qa/pt2/pt_fights.gd [-- only=yard|crag|wolves|idle]
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func pos_of(id: String) -> Vector3:
	var t: Dictionary = p.v.combat_encounters.get_target_status(id)
	return t.get("pos", Vector3.INF)


func rest_up() -> void:
	# Stands still until the hero has his health back or 60 s are over: what a player would do between fights.
	var h0 := p.v.player_actor.hp
	var t := Time.get_ticks_msec()
	while p.v.player_actor.hp < p.v.player_actor.max_hp - 1.0 and Time.get_ticks_msec() - t < 60000:
		await p.idle(1.0)
	p.log_row("stand still to recover", "hp %.0f -> %.0f in %.0f s" % [h0, p.v.player_actor.hp, (Time.get_ticks_msec() - t) / 1000.0])


func after_down(where: String) -> void:
	var n0 := p.toasts.size()
	var from := p.v.player_actor.global_position
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 12000:
		await p.idle(0.5)
	var said := p.toasts.slice(maxi(0, n0 - 3)).map(func(x: Dictionary) -> String: return String(x.text))
	p.log_row("after going DOWN at %s" % where, "said %s | moved %.0f m | %s" % [str(said), from.distance_to(p.v.player_actor.global_position), str(p.body_state())])


func _run() -> void:
	var only := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("only="):
			only = s.trim_prefix("only=")
	p = PT.new(self, "fights_" + (only if only != "" else "all"))
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	for r: Dictionary in p.foes():
		print("   on the lock-on list: %s '%s' at %s hostile %s state %s hp %.0f" % [r.id, r.name, str(r.pos), str(r.hostile), r.state, r.hp])
	if only in ["", "yard"]:
		# Ser Aldric keeps daylight hours: the night first, at the Flagon, as a player would.
		var fe := FlagonDoor.of(p.v).entry()
		await p.go((fe["door"] as Vector3) + (fe["out_dir"] as Vector3) * 4.0, 0.8)
		p.log_row("4 m before the Flagon's door", "HUD '%s'" % p.hud_prompt())
		ValleyOrientation.sleep_until_morning(p.v)       # HARNESS (E from here no longer sleeps, rightly)
		await p.idle(3.0)
		while p.v.atmosphere_rig.get_hour() < 8.6:
			await p.idle(2.0)
		for style: String in (["parry", "parry", "dodge", "mash"] if OS.get_cmdline_user_args().has("order=2") else ["mash", "guard", "parry", "dodge"]):
			var at := pos_of("duelist_ser_aldric")
			var via := await p.go(at, 2.0)
			p.look_at(at)
			await p.frames(5)
			p.log_row("at Ser Aldric", "HUD '%s'" % p.hud_prompt(), via)
			await p.key("E")
			await p.frames(20)
			p.log_row("E to spar", "panel '%s' card '%s' ids %s" % [p.panel(), p.card_text(), str(p.card_ids())], "key")
			for _k in 3:
				var ids := p.card_ids()
				if ids.is_empty():
					break
				await p.press_card(PT.choose(ids, ["spar", "fight", "train"], ["leave"]))
				await p.frames(10)
			await p.close_all()
			var r := await p.duel(style, 75.0, "Ser Aldric (start)", 14.0)
			if bool(r.downed):
				await after_down("the yard")
			await p.idle(6.0)
			await rest_up()
	if only in ["", "crag", "idle"]:
		var crag: Vector3 = p.v.world.watchtower_pos
		p.doing = "to the crag"
		var via2 := await p.go(Vector3(crag.x, 0, crag.z), 24.0)
		p.log_row("near the crag", "foes %d, hostile near %s" % [p.foes().size(), str(p.nearest_foe(60.0).get("name", ""))], via2)
		if only == "idle":
			await p.go(Vector3(crag.x, 0, crag.z), 4.0)
			var t := Time.get_ticks_msec()
			var hp0 := p.v.player_actor.hp
			while Time.get_ticks_msec() - t < 90000 and not p.v.player_actor.is_down():
				await p.idle(0.25)
			p.log_row("stood still among the outlaws", "%.1f s, hp %.0f -> %.0f, down %s" % [(Time.get_ticks_msec() - t) / 1000.0, hp0, p.v.player_actor.hp, str(p.v.player_actor.is_down())])
			if p.v.player_actor.is_down():
				await after_down("the crag, standing still")
				await after_down("the crag, 12 s later")
		else:
			for style2: String in ["guard", "dodge", "parry", "mash"]:
				await p.go(Vector3(crag.x, 0, crag.z), 6.0)
				var r2 := await p.duel(style2, 80.0, "the crag's outlaws (start)", 30.0)
				if bool(r2.downed):
					await after_down("the crag")
				if p.nearest_foe(40.0).is_empty():
					break
			for _s in 3:
				if p.hud_prompt() != "":
					await p.use_prompt(PT.first_choice, "(what the fallen left)", 1)
	if only in ["", "wolves"]:
		var wolves: Array = p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == "wolf")
		p.log_row("wolves on the list", str(wolves.map(func(r: Dictionary) -> String: return "%s %s" % [r.id, str(r.pos)])))
		for style3: String in ["mash", "guard", "parry"]:
			wolves = p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == "wolf")
			if wolves.is_empty():
				break
			var via3 := await p.go(wolves[0]["pos"], 5.0)
			p.log_row("at the wolves", "", via3)
			var r3 := await p.duel(style3, 60.0, "wolves (start)", 30.0)
			if bool(r3.downed):
				await after_down("the wolves")
	print("\nDUELS")
	for d: Dictionary in p.duels:
		print("  %s vs %s | %.0f s | hp %d -> %d%s | swings %d, hits %d, foe hp -%.0f, kills %d | tells %d, hurt %d times | guards %d dodges %d | staggered %d | met %s" % [d.style, d.note,
			d.secs, d.hp0, d.hp1, " DOWN" if d.downed else "", d.swings, d.foe_hits, d.foe_hp_taken, d.kills, d.blows_seen, d.hurt_times, d.guards, d.dodges, d.staggered_foes, str(d.blows_met)])
	print("errors %d warnings %d %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	p.write_json()
	await p.finish()
	quit(0)
