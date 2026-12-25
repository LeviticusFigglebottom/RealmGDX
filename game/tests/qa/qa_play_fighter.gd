extends SceneTree
## QA play audit, player 3: the FIGHTER. New Journey with every rule on (ZJ), then by keys only: the training yard
## (Bram, the timber post: swing the sword, then the dagger), the drill-master's lesson, the armory; out to hunt the
## mill road's encounters, the wolf den, the crag camp and the bandit lookout (picking "fight" on every card), down
## into the barrow to fight what lives there until he wins or goes down, then the healer and sleep. Samples at 1, 5
## and 30 hours. Timeline printed; JSON to user://qa_play_fighter.json.
##
## Run: godot --headless --path game --script res://tests/qa/qa_play_fighter.gd   (about 20 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")

const YARD := Vector3(34.75, 0, 16.5)
const POST := Vector3(31.4, 0, 13.3)
const BRAM := Vector3(28.75, 0, 11.5)
const DRILL := Vector3(43.5, 0, 17.4)
const BARROW := Vector3(12, 0, 16)
const HEALER := Vector3(-22.5, 0, 11.5)
const HUNTS := [
	["the mill road", [Vector3(-95, 0, 15), Vector3(-150, 0, 30), Vector3(-200, 0, 48)]],
	["the crag camp and the bandit lookout", [Vector3(-28, 0, 145), Vector3(-66, 0, 150)]],
	["the wolf den", [Vector3(118, 0, 138)]],
	["Stag Hollow", [Vector3(132, 0, 92)]],
]


static func pick(ids: PackedStringArray, _txt: String) -> String:
	return QP.choose(ids, ["fight", "challenge", "raid", "attack", "lesson", "blade", "train", "spar", "duel", "hunt", "stalk"],
		["join", "hire", "wed", "court", "adopt", "dismiss", "buy_house"])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := QP.new(self, "fighter")
	var wall := Time.get_ticks_msec()
	if not await p.boot(true):
		quit(1)
		return
	print("== FIGHTER: boot %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.log_row("arrive (New Journey, every rule on)", "toasts so far: %s" % str(p.toasts))
	await p.peek_panel("K")
	# The training yard.
	p.doing = "to the training yard"
	var via := await p.go(BRAM, 1.5)
	p.log_row("at the yard (Bram's spot)", "HUD '%s'" % p.hud_prompt(), via)
	if p.hud_prompt() != "":
		await p.use_prompt(pick, "(Bram)", 1)
	via = await p.go(POST, 1.4)
	p.log_row("at the timber post", "HUD '%s'" % p.hud_prompt(), via)
	var sk0 := p.skills()
	for i in 8:
		await p.click_left(3)
		await p.frames(20)
	p.log_row("8 swings at the post (left mouse)", "skills %s" % p.diff_state({"skills": sk0}, {"skills": p.skills()}), "keys")
	await p.key("2")
	await p.frames(10)
	for i in 8:
		await p.click_left(3)
		await p.frames(20)
	await p.frames(150)
	p.log_row("key 2 (dagger?) and 8 more swings", "skills %s" % p.diff_state({"skills": sk0}, {"skills": p.skills()}), "keys")
	await p.key("1")
	via = await p.go(DRILL, 1.2)
	p.log_row("at the drill-master's ground", "HUD '%s'" % p.hud_prompt(), via)
	if p.hud_prompt() != "":
		await p.use_prompt(pick, "(drill-master)", 2)
		await p.go(DRILL + Vector3(0.3, 0, 0), 1.0)
		if p.hud_prompt() != "":
			await p.use_prompt(pick, "(drill-master again)", 2)
	# The forge shift, pressed again and again (is there a cap, does the clock move?).
	await p.go(Vector3(16, 0, 18), 1.0)
	for i in 5:
		var c0 := p.tick()
		var p0 := p.purse()
		var hp_s := p.hud_prompt()
		await p.key("E")
		await p.frames(20)
		p.log_row("E #%d at the smithy (HUD '%s')" % [i + 1, hp_s], "purse %+d clock %+d panel '%s'" % [p.purse() - p0, p.tick() - c0, p.panel()], "key")
		await p.close_all()
	# Round the yard for whatever else answers (armory rack, muster, sellswords).
	await p.roam([YARD + Vector3(0, 0, 7), YARD + Vector3(-9, 0, 7.5), Vector3(23.2, 0, 13.6), YARD], p.played_min() + 15, pick, 40.0)
	var sampled1 := false
	var sampled5 := false
	# The hunts.
	for hunt: Array in HUNTS:
		for spot: Vector3 in hunt[1]:
			p.stop_on_prompt = true
			for _try in 6:
				p.doing = "hunting %s -> (%d,%d)" % [hunt[0], roundi(spot.x), roundi(spot.z)]
				await p.go(spot, 3.0)
				if p.nearest_foe(25.0).size() > 0:
					await p.fight(40.0, "at " + String(hunt[0]))
				if p.fresh_prompt() != "":
					await p.use_prompt(pick, "[%s]" % hunt[0], 2)
					if p.nearest_foe(30.0).size() > 0:
						await p.fight(50.0, "after the card at " + String(hunt[0]))
					continue
				break
			p.stop_on_prompt = false
			p.log_row("reached %s (%d,%d)" % [hunt[0], roundi(spot.x), roundi(spot.z)], "foes in sight %d, hp %d" % [p.foes().size(), roundi(p.v.player_actor.hp)], "keys")
			if p.v.player_actor.downed_t >= 0.0 or int(p.v.get(&"_defeat_seq")) > 0:
				p.log_row("DOWN", str(p.v.get(&"last_defeat")).left(400))
				await p.idle(6.0)
				p.log_row("after going down", "place %s hp %d" % [p.place(), roundi(p.v.player_actor.hp)])
		if not sampled1 and p.played_min() >= 60:
			sampled1 = true
			p.log_row("SAMPLE 1h", "")
		if not sampled5 and p.played_min() >= 300:
			sampled5 = true
			p.log_row("SAMPLE 5h", "")
	# The barrow: fight to the end, win or lose.
	p.doing = "to the barrow"
	via = await p.go(BARROW, 1.0)
	p.log_row("at the barrow's stair", "HUD '%s'" % p.hud_prompt(), via)
	await p.key("E")
	await p.frames(30)
	p.log_row("E at the barrow", "in dungeon %s, foes in sight %d" % [str(p.v._in_dungeon), p.foes().size()], "key")
	if p.v._in_dungeon:
		for round_i in 8:
			if p.foes().is_empty():
				await p.walk_keys(p.v.player_actor.global_position + Vector3(6 * ((round_i % 3) - 1), 0, 8), 1.0, 6.0)
				continue
			var r := await p.fight(45.0, "in the barrow, round %d" % (round_i + 1))
			if bool(r.downed):
				break
		p.log_row("barrow done", "in dungeon %s hp %d defeats %d last_defeat %s" % [str(p.v._in_dungeon), roundi(p.v.player_actor.hp), int(p.v.get(&"_defeat_seq")), str(p.v.get(&"last_defeat")).left(300)])
		await p.idle(8.0)
		p.log_row("8 s after", "in dungeon %s place %s hp %d" % [str(p.v._in_dungeon), p.place(), roundi(p.v.player_actor.hp)])
		if p.v._in_dungeon:
			await p.key("E")
			await p.frames(30)
	if not sampled1:
		p.log_row("SAMPLE 1h (late)", "played %d" % p.played_min())
	# Healing: the healer, then sleep.
	p.doing = "to the healer"
	via = await p.go(HEALER, 1.5)
	p.log_row("at the healer's step", "HUD '%s' hp %d" % [p.hud_prompt(), roundi(p.v.player_actor.hp)], via)
	if p.hud_prompt() != "":
		await p.use_prompt(func(ids: PackedStringArray, _t: String) -> String: return QP.choose(ids, ["heal", "treat", "tend", "cure", "bind"], ["leave"]), "(healer)", 1)
	if not sampled5:
		await p.roam([YARD, Vector3(-95, 0, 15)], 300, pick, 240.0)
		p.log_row("SAMPLE 5h", "played %d" % p.played_min())
	var guard := 0
	while p.played_min() < 1800 and guard < 6:
		guard += 1
		await p.sleep_flagon()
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
	p.log_row("SAMPLE 30h", "played %d min" % p.played_min())
	p.print_bins()
	print("  toast repeats: " + str(p.summary().toast_repeats))
	print("  prompts seen: " + str(p.prompts_seen))
	print("  keys: " + str(p.keys_used) + " panels: " + str(p.panels_seen) + " how: " + str(p.how))
	print("  errors %d: %s" % [p.trap.count, str(p.trap.lines)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.write_json()
	await p.finish()
	quit(0)
