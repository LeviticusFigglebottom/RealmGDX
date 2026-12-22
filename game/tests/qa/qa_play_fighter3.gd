extends SceneTree
## QA play audit, round 3 (AUDIT_2): the FIGHTER again, from New Journey by button clicks (Title -> New Journey ->
## Begin Journey, seed typed 11; round 2 used every rule on through menu calls, not clicks). Adds: the bandit captain
## at the lookout fought by keys first (round 1's win), the defeat's words against both clocks (sky and Chronicle) and
## a count of downs per defeat (round 2: every defeat double), and nights under the rest's words to 30 h. Otherwise
## by keys: a quick yard (8 sword swings at the post, the drill-master's lesson), straight down into the barrow to
## fight to the end, out to the wolf den, the roads for an encounter (fight on the card), losing a fight on purpose at
## the bandit lookout (standing still among them: what does defeat cost), Matron Edyth the healer, and nights at the
## Flagon with the yard and the drill-master by day, to the 30-hour sample. Timeline printed; JSON to
## user://qa_play_fighter3.json.
##
## Run: godot --headless --path game --script res://tests/qa/qa_play_fighter3.gd   (about 40 min)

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


func sky_min(p: QP) -> int:
	var rig: Variant = p.v.get(&"atmosphere_rig")
	return int(float(rig.call(&"get_hour")) * 60.0) if rig != null else -1


var defeats: Array = []   # one row a defeat episode


## Called once a down is seen: watches 40 s (the wake, the grace, a second down?) and reads both clocks at each
## step of _defeat_seq (the lib records the frame before and the frame of each).
func after_down(p: QP, where: String, seq0: int) -> void:
	p.log_row("DOWN at %s" % where, "seq %d->%d | last_defeat %s" % [seq0, int(p.v.get(&"_defeat_seq")), str(p.v.get(&"last_defeat")).left(600)])
	var ts0 := p.toasts.size()
	var t_real := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_real < 40000:
		await p.idle(1.0)
	var downs := int(p.v.get(&"_defeat_seq")) - seq0
	var words: Array = []
	for i in range(maxi(0, ts0 - 4), p.toasts.size()):
		words.append("[%s] %s" % [String((p.toasts[i] as Dictionary).at), String((p.toasts[i] as Dictionary).text)])
	var evs: Array = p.defeat_events.filter(func(e: Dictionary) -> bool: return int(e.seq) > seq0)
	var first: Dictionary = evs[0] if not evs.is_empty() else {}
	var row := {"where": where, "downs_in_40s": downs, "events": evs, "words": words, "last_defeat": str(p.v.get(&"last_defeat")).left(300),
		"sky_now": sky_min(p), "chron_now_daymin": posmod(p.chron(), 1440), "hp": roundi(p.v.player_actor.hp), "downed": p.v.player_actor.downed_t >= 0.0, "place": p.place()}
	if not first.is_empty():
		row["sky_moved_since_down"] = posmod(sky_min(p) - int(first.sky_before) + 720, 1440) - 720
		row["chron_moved_since_down"] = p.chron() - int(first.chron_before)
		row["real_s_since_down"] = (Time.get_ticks_msec() - int(first.real_ms)) / 1000
	defeats.append(row)
	p.log_row("DEFEAT EPISODE at %s" % where, JSON.stringify(row))
	await p.close_all()


func _run() -> void:
	var p := QP.new(self, "fighter3")
	var wall := Time.get_ticks_msec()
	if not await p.boot_clicks(""):
		quit(1)
		return
	print("== FIGHTER3: boot %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.log_row("arrive (clicks: New Journey, Begin Journey)", "GOAL '%s' | %s" % [p.goal(), full(p)])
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
	var seq_b := int(p.v.get(&"_defeat_seq"))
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
		if int(p.v.get(&"_defeat_seq")) > seq_b:
			await after_down(p, "the barrow", seq_b)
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
		await after_down(p, "the wolf den", d0)
	p.log_row("SAMPLE after the wolf den", full(p))
	# The bandit captain at the lookout, by keys (round 1's win): fight what is in sight, then search the fallen.
	p.doing = "to the bandit lookout, to fight"
	var mk0 := p.markers()
	via = await p.go(LOOKOUT, 3.0)
	p.log_row("at the bandit lookout (to fight)", full(p), via)
	var d1 := int(p.v.get(&"_defeat_seq"))
	for k in 6:
		if p.nearest_foe(50.0).is_empty() or p.v.player_actor.downed_t >= 0.0:
			break
		var nf := p.nearest_foe(50.0)
		await p.seek(nf["pos"], 2.5, 20.0)
		await p.fight(60.0, "at the bandit lookout %d" % (k + 1))
	if int(p.v.get(&"_defeat_seq")) != d1:
		await after_down(p, "the bandit lookout (fighting)", d1)
	p.log_row("CAPTAIN: lookout fight done", "markers gained %s | %s" % [str(p.markers().filter(func(m: String) -> bool: return not mk0.has(m))), full(p)])
	for k in 4:
		var hp_s := p.hud_prompt()
		if hp_s.findn("Search") < 0 and hp_s.findn("take") < 0:
			# look round the fallen by keys for a "Search" prompt
			var me := p.v.player_actor.global_position
			for a in 8:
				await p.walk_keys(me + Vector3(sin(TAU * a / 8.0), 0, cos(TAU * a / 8.0)) * 3.0, 0.5, 3.0)
				if p.hud_prompt().findn("Search") >= 0 or p.hud_prompt().findn("take") >= 0:
					break
		if p.hud_prompt().findn("Search") >= 0 or p.hud_prompt().findn("take") >= 0:
			await p.use_prompt(pick, "(loot)", 1)
		else:
			break
	# The roads: walk the mill road and the east highroad; stop on every fresh prompt, "fight" on the cards.
	p.doing = "the roads"
	var met: Array = []
	p.stop_on_prompt = true
	var leg := 0
	var road_start := Time.get_ticks_msec()
	var road_cap := 0 if OS.get_environment("QA_SKIP_ROADS") == "1" else 300000
	while leg < ROADS.size() and Time.get_ticks_msec() - road_start < road_cap:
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
		await after_down(p, "the bandit lookout (on purpose)", d0)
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
	# Nights at the Flagon under the rest's words; by day the post, the drill-master and one forge shift; then the
	# evening in town (a wait key? N is tried once and logged) until the night.
	var guard := 0
	var tried_wait := false
	var wall_cap := 3300000
	while p.sky_played < 1800 and guard < 30 and Time.get_ticks_msec() - wall < wall_cap:
		guard += 1
		var m := posmod(p.tick(), 1440)
		if m >= 21 * 60 or m < 6 * 60:
			var slept := await p.sleep_flagon("(night)")
			if slept <= 0:
				# Broke or no words: the forge (if it has work), else stand about an hour.
				via = await p.go(p.v.world.smithy_pos, 4.5)
				var p0 := p.purse()
				var hp_s := p.hud_prompt()
				if hp_s.contains("Work at the Smithy"):
					await p.key("E")
					await p.frames(20)
				p.log_row("could not sleep: E at the smithy (HUD '%s')" % hp_s, "purse %+d | %s" % [p.purse() - p0, full(p)], "key")
				await p.idle(60.0)
			continue
		if not tried_wait:
			tried_wait = true
			var t0 := p.tick()
			await p.key("N")
			await p.frames(10)
			var rq := ValleyRest.of(p.v)
			var wids: PackedStringArray = rq.choice_ids() if rq.card_open() else p.card_ids()
			p.log_row("WAIT KEY: N (rest_wait) in the valley", "clock %+d | ValleyRest card %s ids %s | panel '%s' %s" % [p.tick() - t0, str(rq.card_open()), str(wids), p.panel(), p.card_text()], "key")
			var want := ""
			for id: String in wids:
				if id == "wait_hour":
					want = id
			if want != "":
				var t1 := p.tick()
				var s1 := p.sky_played
				rq._card.choice_selected.emit(want)
				await p.frames(10)
				p.log_row("WAIT: clicked '%s'" % want, "clock %+d, sky %+d" % [p.tick() - t1, p.sky_played - s1], "click")
			await p.close_all()
		if m < 12 * 60:
			await p.go(POST, 1.4)
			var sk1 := p.skills()
			for i in 6:
				await p.click_left(3)
				await p.frames(20)
			p.log_row("morning drill at the post, 6 swings", "skills %s" % p.diff_state({"skills": sk1}, {"skills": p.skills()}), "keys")
			await p.go(DRILL, 1.2)
			if p.hud_prompt() != "":
				await p.use_prompt(pick, "(drill-master, next day)", 2)
		via = await p.go(p.v.world.smithy_pos, 4.5)
		var hp2 := p.hud_prompt()
		if hp2.contains("Work at the Smithy") and not hp2.contains("worked today"):
			var c0 := p.purse()
			var t2 := p.tick()
			await p.key("E")
			await p.frames(20)
			p.log_row("forge shift (HUD '%s')" % hp2, "purse %+d clock %+d | %s" % [p.purse() - c0, p.tick() - t2, full(p)], "key")
		else:
			# the evening in town: stand by the Flagon until the night (no wait key in the valley in round 2)
			p.doing = "standing about by the Flagon until night"
			var e2 := FlagonDoor.of(p.v).entry()
			await p.go((e2["door"] as Vector3) + (e2["out_dir"] as Vector3) * 4.0, 1.0, false)
			var t3 := Time.get_ticks_msec()
			while posmod(p.tick(), 1440) < 21 * 60 and posmod(p.tick(), 1440) >= 6 * 60 and Time.get_ticks_msec() - t3 < 700000:
				await p.idle(5.0)
			p.log_row("stood about until %s" % p.clock_str(), full(p))
	p.log_row("DEFEATS", JSON.stringify(defeats))
	p.log_row("SAMPLE 30h", "sky-played %d (Chronicle-played %d) | %s | skills %s | markers %s" % [p.sky_played, p.played_min(), full(p), str(p.skills()), str(p.markers())])
	p.print_bins()
	print("  toast repeats: " + str(p.summary().toast_repeats))
	print("  prompts seen: " + str(p.prompts_seen))
	print("  keys: " + str(p.keys_used) + " panels: " + str(p.panels_seen) + " how: " + str(p.how))
	print("  errors %d warn %d: %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.write_json()
	await p.finish()
	quit(0)
