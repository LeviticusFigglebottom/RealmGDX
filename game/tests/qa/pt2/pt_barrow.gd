extends SceneTree
## QA playtest 2: the Hollowbone Barrow to its end by keys: walks in at the mouth, follows the level's own ways from room
## to room with W held (the camera turned as a mouse would), fights whoever comes in the style given, reads every prompt,
## goes on after a defeat, and comes up again. Run: ... --script res://tests/qa/pt2/pt_barrow.gd [-- style=guard]
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT
var style := "guard"
var seen_prompts := {}
var downs := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func note_prompt() -> void:
	var pr := p.hud_prompt()
	if pr != "" and not seen_prompts.has(pr):
		seen_prompts[pr] = p.place()
		print("    PROMPT below: '%s' at %s" % [pr, p.place()])


## Along the level's way toward `to`, W held; stops for a fight. "there", "fight", "down", "stuck", "no way".
func walk_way(b: DungeonBestiary, to: Vector3, max_s := 60.0) -> String:
	var a := p.v.player_actor
	var t := Time.get_ticks_msec()
	var way := b.paths.way(b.world_to_cell(a.global_position), b.world_to_cell(to))
	if way.is_empty():
		return "no way"
	for pt: Vector3 in way:
		var w := b.cell_to_world(pt)
		if Vector2(w.x - a.global_position.x, w.z - a.global_position.z).length() < 0.7:
			continue
		var left := await p.walk_keys(w, 0.6, 12.0)
		note_prompt()
		if a.is_down():
			return "down"
		var nf := p.nearest_foe(7.0)
		if not nf.is_empty() and bool(nf.get("aggro", false)):
			return "fight"
		if left > 1.6:
			return "stuck %.1f m short of a way point at (%.1f,%.1f,%.1f): %s" % [left, a.global_position.x, a.global_position.y, a.global_position.z, p._what_blocks(w)]
		if Time.get_ticks_msec() - t > int(max_s * 1000.0):
			return "slow"
	return "there"


func after_down() -> void:
	downs += 1
	var t := Time.get_ticks_msec()
	var n0 := p.toasts.size()
	while Time.get_ticks_msec() - t < 9000:
		await p.idle(0.5)
	p.log_row("after DOWN %d" % downs, "said %s | %s" % [str(p.toasts.slice(maxi(0, n0 - 2)).map(func(x: Dictionary) -> String: return String(x.text))), str(p.body_state())])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("style="):
			style = s.trim_prefix("style=")
	p = PT.new(self, "barrow_" + style)
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var mouth: Vector3 = p.v.world.world_pos(Vector3(p.v.world.anchors.get("barrow_mouth", p.v.world.anchors.dungeon_portal)))
	var via := await p.go(mouth, 2.0)
	p.log_row("at the barrow's mouth", "HUD '%s'" % p.hud_prompt(), via)
	await p.key("E")
	await p.frames(40)
	p.log_row("E", str(p.body_state()), "key")
	if not p.v._in_dungeon:
		p.write_json()
		quit(1)
		return
	var b: DungeonBestiary = p.v.world.dungeon_bestiary
	for r: Dictionary in b.occupants:
		print("   lives here: %s %s hp %.0f at cell %s lurk %s" % [r.id, r.display_name, (r.ai as MonsterAI).hp, str(r.cell), str(r.get("lurk", false))])
	var plan: DungeonGrammar.Plan = p.v.world.dungeon_built.plan
	var rooms: Array = []
	for id: Variant in plan.rooms:
		var r: Dictionary = plan.rooms[id]
		var c := b._stand_at(Vector3((r.lo.x + r.hi.x) / 2, r.floor_y, (r.lo.z + r.hi.z) / 2))
		if c.x >= 0:
			rooms.append({"id": String(id), "at": b.cell_to_world(Vector3(c)), "kind": str(r.get("kind", r.get("role", "")))})
	var here := p.v.player_actor.global_position
	rooms.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return here.distance_to(x.at) < here.distance_to(y.at))
	var t0 := Time.get_ticks_msec()
	var descents := 1
	while descents <= 6 and b.alive_count() > 0:              # a defeat may set him down in the village: he goes in again
		for rm: Dictionary in rooms:
			if not p.v._in_dungeon:
				p.log_row("no longer in the barrow", str(p.body_state()))
				break
			if b.alive_count() == 0:
				break
			p.doing = "to room " + rm.id
			var out := ""
			for _try in 8:
				out = await walk_way(b, rm.at)
				if p.v.player_actor.is_down() or out == "down":
					await after_down()
					if not p.v._in_dungeon:
						break
				elif out == "fight":
					var r := await p.duel(style, 60.0, "in the barrow (start)", 9.0)
					if bool(r.downed):
						await after_down()
						if not p.v._in_dungeon:
							break
				elif out != "slow":
					break
			p.log_row("room %s (%s)" % [rm.id, rm.kind], "%s | %.0f s below | alive %d | %s" % [out, (Time.get_ticks_msec() - t0) / 1000.0, b.alive_count(), str(p.body_state())], "keys")
			if p.hud_prompt() != "" and p.v._in_dungeon and not p.hud_prompt().containsn("climb") and not p.hud_prompt().containsn("leave") and not p.hud_prompt().containsn("up"):
				var h := p.hud_prompt()
				await p.key("E")
				await p.frames(20)
				p.log_row("E on '%s'" % h, "in dungeon %s panel '%s' %s" % [str(p.v._in_dungeon), p.panel(), p.card_text()], "key")
				await p.close_all()
		if b.alive_count() > 0:
			if p.v._in_dungeon:
				p.log_row("all rooms walked, %d left" % b.alive_count(), str(p.body_state()))
				break
			var up := p.clock_str()
			await p.idle(20.0)                           # a breath, as somebody hurt takes
			await p.go(mouth, 2.0)
			await p.key("E")
			await p.frames(60)
			descents += 1
			p.log_row("DESCENT %d (up at %s)" % [descents, up], "alive %d, %s" % [b.alive_count(), str(p.body_state())], "keys")
			if not p.v._in_dungeon:
				break
			b = p.v.world.dungeon_bestiary
	p.log_row("THE BARROW'S END", "alive %d of %d, downs %d, prompts %s, %.0f s below" % [b.alive_count(), b.occupants.size(), downs, str(seen_prompts), (Time.get_ticks_msec() - t0) / 1000.0])
	if p.v._in_dungeon:
		p.log_row("far from the stair: E", "HUD '%s' at %.0f m from the way in" % [p.hud_prompt(), p.v.player_actor.global_position.distance_to(p.v.world.dungeon_entrance_world())])
		await p.key("E")
		await p.frames(40)
		p.log_row("E to go up", str(p.body_state()), "key")
	print("\nDUELS")
	for d: Dictionary in p.duels:
		print("  %s %s | %.0f s | hp %d -> %d%s | swings %d, hits %d, foe hp -%.0f, kills %d | tells %d, hurt %d | guards %d dodges %d | staggered %d | met %s" % [d.style, str((d.foes as Dictionary).size()),
			d.secs, d.hp0, d.hp1, " DOWN" if d.downed else "", d.swings, d.foe_hits, d.foe_hp_taken, d.kills, d.blows_seen, d.hurt_times, d.guards, d.dodges, d.staggered_foes, str(d.blows_met)])
	print("errors %d warnings %d %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	p.write_json()
	await p.finish()
	quit(0)
