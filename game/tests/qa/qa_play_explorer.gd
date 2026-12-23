extends SceneTree
## QA play audit, player 2: the EXPLORER. New Journey with every rule on (ZJ: needs full, crafting deep), then by keys
## only: opens the map, walks to the wayfarers' waystone, out along the mill road, round the valley's edges, to the
## shrine, the standing stones, the wolf den, Stag Hollow, the crag camp and the bandit lookout, down into the barrow,
## sleeps at the Flagon and takes a trip from the waystone. Never fights on purpose (picks talk/look/travel on cards).
## Samples at 1, 5 and 30 hours. Timeline printed; JSON to user://qa_play_explorer.json.
##
## Run: godot --headless --path game --script res://tests/qa/qa_play_explorer.gd   (about 20 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")

const WAYSTONE := Vector3(-53, 0, 0)
const BARROW := Vector3(12, 0, 16)
## The places PLAYTEST.md / PHOTOS.md say a player should find, in a walker's order (x, z metres).
const LEGS := [
	["mill road west", [Vector3(-95, 0, 15), Vector3(-150, 0, 30), Vector3(-200, 0, 48)]],
	["gibbet and boar wallow", [Vector3(-144, 0, 48), Vector3(-140, 0, 100)]],
	["bandit lookout and crag camp", [Vector3(-66, 0, 150), Vector3(-28, 0, 145)]],
	["deepwood trail, wolf den, standing stones", [Vector3(44, 0, 88), Vector3(118, 0, 138), Vector3(136, 0, 135)]],
	["Stag Hollow", [Vector3(132, 0, 92)]],
	["the shrine and the farm junction", [Vector3(96, 0, -18), Vector3(88, 0, -8)]],
	["the east highroad", [Vector3(170, 0, -12), Vector3(250, 0, -18)]],
	["north quarry road", [Vector3(15, 0, -100), Vector3(12, 0, -145)]],
	["the falls", [Vector3(-73, 0, -150)]],
]


static func pick(ids: PackedStringArray, _txt: String) -> String:
	return QP.choose(ids, ["kneel", "look", "inspect", "read", "listen", "ask", "talk", "pray", "travel", "trip", "follow", "rest"],
		["fight", "attack", "rob", "raid", "challenge", "buy", "pay", "hire", "steal", "join", "wed", "court"])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := QP.new(self, "explorer")
	var wall := Time.get_ticks_msec()
	if not await p.boot(true):
		quit(1)
		return
	print("== EXPLORER: boot %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.log_row("arrive (New Journey, every rule on)", "toasts so far: %s" % str(p.toasts))
	await p.peek_panel("M")
	var mk0 := p.markers()
	# The waystone first: what does it offer?
	p.doing = "to the waystone"
	var via := await p.go(WAYSTONE, 2.0)
	p.log_row("at the waystone", "", via)
	var ids_seen := await p.use_prompt(func(ids: PackedStringArray, t: String) -> String: return "", "(read the card only)", 1)
	p.log_row("waystone card choices", str(ids_seen))
	var leg_i := 0
	var sampled1 := false
	var sampled5 := false
	for leg: Array in LEGS:
		leg_i += 1
		var spots: Array = leg[1]
		for spot: Vector3 in spots:
			p.doing = "%s -> (%d,%d)" % [leg[0], roundi(spot.x), roundi(spot.z)]
			p.stop_on_prompt = true
			for _try in 6:
				var r := await p.go(spot, 3.0)
				if p.fresh_prompt() != "":
					await p.use_prompt(pick, "[%s]" % leg[0], 2)
					continue
				if p.foes().size() > 0 and p.nearest_foe(12.0).size() > 0:
					p.log_row("foes close (%d in sight), running on" % p.foes().size(), "hp %d" % roundi(p.v.player_actor.hp))
				break
			p.stop_on_prompt = false
			p.log_row("reached %s spot (%d,%d)" % [leg[0], roundi(spot.x), roundi(spot.z)], "%.0f m off" % Vector2(spot.x - p.v.player_actor.global_position.x, spot.z - p.v.player_actor.global_position.z).length(), "keys")
		if not sampled1 and p.played_min() >= 60:
			sampled1 = true
			p.log_row("SAMPLE 1h", "legs done %d" % leg_i)
		if not sampled5 and p.played_min() >= 300:
			sampled5 = true
			p.log_row("SAMPLE 5h", "legs done %d" % leg_i)
		if p.v.player_actor.hp <= 1.0 or p.v.player_actor.downed_t >= 0.0:
			p.log_row("explorer is down", str(p.v.get(&"last_defeat")).left(300))
			await p.frames(120)
	await p.peek_panel("M")
	p.log_row("markers gained on the walk", str(p.markers().filter(func(m: String) -> bool: return not mk0.has(m))))
	# The barrow.
	p.doing = "to the barrow"
	via = await p.go(BARROW, 1.0)
	p.log_row("at the barrow's stair", "HUD '%s'" % p.hud_prompt(), via)
	await p.key("E")
	await p.frames(30)
	p.log_row("E at the barrow", "in dungeon %s %s; foes in sight %d" % [str(p.v._in_dungeon), p.v.dungeon_place_name() if p.v._in_dungeon else "", p.foes().size()], "key")
	if p.v._in_dungeon:
		var p_in := p.v.player_actor.global_position
		for dir: Vector3 in [Vector3(0, 0, 8), Vector3(8, 0, 0), Vector3(0, 0, -8), Vector3(-8, 0, 0)]:
			await p.walk_keys(p.v.player_actor.global_position + dir, 1.0, 8.0)
			if p.hud_prompt() != "" or p.v.interact_prompt() != "":
				await p.interact("(in the barrow)")
				await p.close_all()
		p.log_row("walked about the barrow", "moved %.0f m, foes in sight %d, hp %d" % [p_in.distance_to(p.v.player_actor.global_position), p.foes().size(), roundi(p.v.player_actor.hp)], "keys")
		await p.walk_keys(p_in, 0.8, 20.0)
		await p.key("E")
		await p.frames(30)
		p.log_row("E at the barrow's stair to leave", "in dungeon %s" % str(p.v._in_dungeon), "key")
	if not sampled5:
		# Fill to 5 h by wandering the green (a player waits by walking about: there is no wait key in the valley).
		await p.roam([Vector3(-8.5, 0, 6.5), Vector3(6.5, 0, -20.5), Vector3(-20, 0, -14)], 300, pick, 240.0)
		p.log_row("SAMPLE 5h", "played %d" % p.played_min())
	# Sleep, then the waystone's trip.
	var guard := 0
	while p.played_min() < 1800 and guard < 6:
		guard += 1
		await p.sleep_flagon()
		var m := posmod(p.tick(), 1440)
		if m >= 6 * 60 and m < 19 * 60:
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
			await p.roam([p.v.player_actor.global_position + Vector3(20, 0, 0), p.v.player_actor.global_position + Vector3(0, 0, 20)], p.played_min() + 60, pick, 60.0)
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
