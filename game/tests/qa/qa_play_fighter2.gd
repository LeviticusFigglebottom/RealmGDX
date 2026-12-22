extends SceneTree
## QA play audit, round 2: the FIGHTER past what round 1 logged. New Journey with every rule on (ZJ, seed 11), then
## by keys: a quick yard (8 sword swings at the post, the drill-master's lesson), straight down into the barrow to
## fight to the end, out to the wolf den, the roads for an encounter (fight on the card), losing a fight on purpose at
## the bandit lookout (standing still among them: what does defeat cost), Matron Edyth the healer, and nights at the
## Flagon with the yard and the drill-master by day, to the 30-hour sample. Timeline printed; JSON to
## user://qa_play_fighter2.json.
##
## Run: godot --headless --path game --script res://tests/qa/qa_play_fighter2.gd   (about 30 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")

const POST := Vector3(31.4, 0, 13.3)
const DRILL := Vector3(43.5, 0, 17.4)
const BARROW := Vector3(12, 0, 16)
const WOLF_DEN := Vector3(118, 0, 138)
const LOOKOUT := Vector3(-66, 0, 150)
const ROADS := [Vector3(-95, 0, 15), Vector3(-150, 0, 30), Vector3(-200, 0, 48), Vector3(-150, 0, 30), Vector3(-95, 0, 15),
	Vector3(60, 0, -10), Vector3(150, 0, -15), Vector3(247, 0, -18), Vector3(150, 0, -15), Vector3(60, 0, -10)]


static func pick(ids: PackedStringArray, _txt: String) -> String:
	return QP.choose(ids, ["fight", "challenge", "raid", "attack", "lesson", "blade", "train", "spar", "duel", "hunt", "stalk"],
		["join", "hire", "wed", "court", "adopt", "dismiss", "buy_house", "sign"])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func full(p: QP) -> String:
	var a := p.v.player_actor
	return "place %s | %s (chron day-min %d) | purse %d hp %d downed %s | needs '%s' | quests %s | items %d kinds | defeats %d | foes %d | panel '%s' | HUD '%s'" % [
		p.place(), p.clock_str(), posmod(p.chron(), 1440), p.purse(), roundi(a.hp), str(a.downed_t >= 0.0), p.needs(), str(p.quests()), p.items().size(),
		int(p.v.get(&"_defeat_seq")), p.foes().size(), p.panel(), p.hud_prompt()]


func edyth(p: QP) -> Dictionary:
	var ai: Variant = p.v.get(&"ai_director")
	if ai == null or ai.residents == null:
		return {}
	var ed: Variant = ai.residents.by_key.get("edyth_barrow")
	if ed == null:
		return {}
	return {"pos": Vector3(ed.pos.x, 0, ed.pos.z), "phase": int(ed.phase)}


func after_down(p: QP, where: String) -> void:
	p.log_row("DOWN at %s" % where, "last_defeat %s" % str(p.v.get(&"last_defeat")).left(600))
	var t0 := p.tick()
	await p.idle(10.0)
	p.log_row("10 s after going down at %s" % where, "clock %+d | last_defeat %s | %s" % [p.tick() - t0, str(p.v.get(&"last_defeat")).left(600), full(p)])
	await p.close_all()


func _run() -> void:
	var p := QP.new(self, "fighter2")
	var wall := Time.get_ticks_msec()
	if not await p.boot(true):
		quit(1)
		return
	print("== FIGHTER2: boot %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.log_row("arrive (every rule on)", full(p))
	# The yard, quickly (round 1 logged it): 8 sword swings at the post, the drill-master's lesson.
	p.doing = "the yard"
	var via := await p.go(POST, 1.4)
	var sk0 := p.skills()
	for i in 8:
		await p.click_left(3)
		await p.frames(20)
	p.log_row("8 sword swings at the post", "skills %s | HUD '%s'" % [p.diff_state({"skills": sk0}, {"skills": p.skills()}), p.hud_prompt()], via)
	via = await p.go(DRILL, 1.2)
	p.log_row("at the drill-master's ground", "HUD '%s'" % p.hud_prompt(), via)
	if p.hud_prompt() != "":
		await p.use_prompt(pick, "(drill-master)", 2)
	# The barrow, to the end.
	p.doing = "to the barrow"
	via = await p.go(BARROW, 1.0)
	p.log_row("at the barrow's stair", "HUD '%s'" % p.hud_prompt(), via)
	await p.key("E")
	await p.frames(30)
	p.log_row("E at the barrow", full(p), "key")
	if p.v._in_dungeon:
		var w0 := p.trap.warn
		for round_i in 10:
			if p.v.player_actor.downed_t >= 0.0 or not p.v._in_dungeon:
				break
			if p.nearest_foe(80.0).is_empty():
				await p.walk_keys(p.v.player_actor.global_position + Vector3(6 * ((round_i % 3) - 1), 0, 8), 1.0, 6.0)
				p.log_row("barrow: no foe within 60 m, a leg by keys", full(p), "keys")
				continue
			var nf := p.nearest_foe(80.0)
			var left := await p.seek(nf["pos"], 2.5, 25.0)
			p.log_row("barrow: seek the nearest foe by keys round the walls", "%.1f m still to go | %s" % [left, full(p)], "keys")
			var r := await p.fight(45.0, "in the barrow, round %d" % (round_i + 1))
			if bool(r.downed):
				break
		p.log_row("barrow done", "warnings +%d | %s" % [p.trap.warn - w0, full(p)])
		if int(p.v.get(&"_defeat_seq")) > 0:
			await after_down(p, "the barrow")
		if p.v._in_dungeon:
			await p.key("E")
			await p.frames(30)
			p.log_row("E to go up", full(p), "key")
	# The wolf den.
	p.doing = "to the wolf den"
	p.stop_on_prompt = false
	via = await p.go(WOLF_DEN, 3.0)
	p.log_row("at the wolf den", full(p), via)
	if p.hud_prompt() != "":
		await p.use_prompt(pick, "[wolf den]", 2)
	var d0 := int(p.v.get(&"_defeat_seq"))
	for k in 4:
		if p.nearest_foe(40.0).is_empty() or p.v.player_actor.downed_t >= 0.0:
			break
		await p.fight(50.0, "at the wolf den %d" % (k + 1))
	if int(p.v.get(&"_defeat_seq")) != d0:
		await after_down(p, "the wolf den")
	p.log_row("SAMPLE after the wolf den", full(p))
	# The roads: walk the mill road and the east highroad; stop on every fresh prompt, "fight" on the cards.
	p.doing = "the roads"
	var met: Array = []
	p.stop_on_prompt = true
	var leg := 0
	var road_start := Time.get_ticks_msec()
	while leg < ROADS.size() and Time.get_ticks_msec() - road_start < 420000:
		var to: Vector3 = ROADS[leg]
		p.doing = "the roads -> (%d,%d)" % [roundi(to.x), roundi(to.z)]
		await p.go(to, 3.0)
		var fp := p.fresh_prompt()
		if fp != "":
			met.append("%s %s" % [p.clock_str(), fp])
			await p.use_prompt(pick, "[road]", 2)
			for k in 3:
				if p.nearest_foe(30.0).is_empty() or p.v.player_actor.downed_t >= 0.0:
					break
				await p.fight(45.0, "on the road after '%s'" % fp)
			continue
		leg += 1
	p.stop_on_prompt = false
	p.log_row("roads done", "met %s | %s" % [str(met), full(p)])
	# Losing on purpose: stand still among the bandits at the lookout.
	p.doing = "to the bandit lookout, to lose"
	via = await p.go(LOOKOUT, 3.0)
	p.log_row("at the bandit lookout", full(p), via)
	var pre := {"purse": p.purse(), "items": p.items(), "tick": p.tick(), "place": p.place()}
	d0 = int(p.v.get(&"_defeat_seq"))
	var stand_start := Time.get_ticks_msec()
	p.doing = "standing still among the bandits"
	while Time.get_ticks_msec() - stand_start < 150000 and int(p.v.get(&"_defeat_seq")) == d0 and p.v.player_actor.downed_t < 0.0:
		var f := p.nearest_foe(60.0)
		if not f.is_empty() and p.v.player_actor.global_position.distance_to(f["pos"]) > 3.0:
			await p.walk_keys(f["pos"], 2.5, 5.0)
		else:
			await p.idle(2.0)
	p.log_row("LOSE on purpose: stood %d s" % ((Time.get_ticks_msec() - stand_start) / 1000), full(p))
	if int(p.v.get(&"_defeat_seq")) != d0 or p.v.player_actor.downed_t >= 0.0:
		var t_down := p.tick()
		var waited := 0
		while waited < 30 and str(p.v.get(&"last_defeat")) == "{}":
			await p.idle(1.0)
			waited += 1
		await after_down(p, "the bandit lookout (on purpose)")
		p.log_row("DEFEAT COST", "purse %d -> %d | clock %+d | place %s -> %s | items %s" % [int(pre.purse), p.purse(), p.tick() - int(pre.tick), String(pre.place), p.place(),
			p._dict_diff(pre.items, p.items())])
	# The healer.
	p.doing = "to Matron Edyth"
	for attempt in 3:
		var ed := edyth(p)
		p.log_row("where is Matron Edyth", str(ed))
		if ed.is_empty():
			break
		via = await p.go(ed["pos"], 1.6)
		p.log_row("at Matron Edyth", "HUD '%s' | %s" % [p.hud_prompt(), full(p)], via)
		if p.hud_prompt().findn("Edyth") >= 0 or p.hud_prompt().findn("healer") >= 0:
			await p.use_prompt(func(ids: PackedStringArray, _t: String) -> String: return QP.choose(ids, ["heal", "treat", "tend", "cure", "bind", "remedy", "buy"], ["leave", "close"]), "(healer)", 2)
			break
	p.log_row("SAMPLE 5h-ish", "played %d | %s" % [p.played_min(), full(p)])
	# Nights at the Flagon, the yard and the drill-master by day, to 30 hours.
	var guard := 0
	while p.played_min() < 1800 and guard < 10:
		guard += 1
		var slept := await p.sleep_flagon()
		if slept <= 0:
			# Broke (the room is 12): a player who found the forge earns the room there, then tries again.
			await p.go(Vector3(17.5, 0, 18), 0.4, false)
			for i in 2:
				var p0 := p.purse()
				var hp_s := p.hud_prompt()
				await p.key("E")
				await p.frames(20)
				p.log_row("broke: E at the smithy for the room (HUD '%s')" % hp_s, "purse %+d | %s" % [p.purse() - p0, full(p)], "key")
			continue
		var m := posmod(p.tick(), 1440)
		if m >= 6 * 60 and m < 19 * 60:
			await p.go(POST, 1.4)
			var sk1 := p.skills()
			for i in 6:
				await p.click_left(3)
				await p.frames(20)
			p.log_row("morning drill at the post, 6 swings", "skills %s" % p.diff_state({"skills": sk1}, {"skills": p.skills()}), "keys")
			await p.go(DRILL, 1.2)
			if p.hud_prompt() != "":
				await p.use_prompt(pick, "(drill-master, next day)", 2)
	p.log_row("SAMPLE 30h", "played %d | %s | skills %s | markers %s" % [p.played_min(), full(p), str(p.skills()), str(p.markers())])
	p.print_bins()
	print("  toast repeats: " + str(p.summary().toast_repeats))
	print("  prompts seen: " + str(p.prompts_seen))
	print("  keys: " + str(p.keys_used) + " panels: " + str(p.panels_seen) + " how: " + str(p.how))
	print("  errors %d warn %d: %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.write_json()
	await p.finish()
	quit(0)
