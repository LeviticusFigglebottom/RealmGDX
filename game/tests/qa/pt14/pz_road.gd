extends "res://tests/qa/pt14/pz_street.gd"
## QA, the lead's letter of 30 December (the preview): an evening's hour by keys, from the start of a new journey: the road to Hollowbone Barrow on
## foot (or mounted: horse), down, foe after foe till none is left near or he falls, F5 and F9 below, up again, the road home, the Flagon's door.
## Each leg says how long it took, what was asked of him, what he was told, every stop, page and frame over a second.
## HARNESS: the walker finds its way by the town's own nets; nothing else is given, no health, no arms.
var bad := 0
var mark := 0


func leg_(name_: String) -> void:
	print("[road] %s | %s | %s | hp %d purse %d | %d s | goal '%s' | screen: %s" % [p.clock_str(), name_, p.place(), roundi(p.v.player_actor.hp), p.purse(), (Time.get_ticks_msec() - mark) / 1000, p.goal(), " | ".join(on_screen()).left(330)])
	mark = Time.get_ticks_msec()


func wrong(t: String) -> void:
	bad += 1
	print("[road] %s |    <<<<< %s; page '%s' %s" % [p.clock_str(), t, p.panel(), p.card_text().left(200)])


func can_walk(after: String) -> void:
	var a := p.v.player_actor
	var best := 0.0
	var f := a.global_position
	for q in 4:
		p.v.player_ctrl.cam_yaw = q * PI / 2.0
		p.raw_key(KEY_W, true)
		await p.idle(0.6)
		p.raw_key(KEY_W, false)
		best = maxf(best, f.distance_to(a.global_position))
	if best < 0.3:
		wrong("after %s he cannot walk (held by the ground %s, down %s)" % [after, w.is_held(a), a.is_down()])


func far(to: Vector3) -> float:
	var a := p.v.player_actor.global_position
	return Vector2(to.x - a.x, to.z - a.z).length()


func walk_to(name_: String, to: Vector3, stop: float) -> bool:
	for t in 14:
		if far(to) <= stop:
			break
		var d0 := far(to)
		await p.seek(to, stop, 45.0)
		if p.panel() != "" or p.v._is_any_modal_open():
			print("[road] %s |    a page on the way: '%s' %s %s" % [p.clock_str(), p.panel(), p.card_text().left(260), str(p.card_ids())])
			await p.close_all()
		if p.v.player_actor.is_down():
			print("[road] %s |    he is felled on the way" % p.clock_str())
			await p.idle(20.0)
		var f := p.nearest_foe(12.0)
		if not f.is_empty() and p.v._in_dungeon == false:
			var r: Dictionary = await p.duel("guard", 40.0, "on the road", 12.0)
			print("[road] %s |    a fight on the road: %s" % [p.clock_str(), str(r).left(300)])
		if d0 - far(to) < 1.0 and t > 3:
			break
	if far(to) > stop + 1.5:
		wrong("%s is not reached: %.1f m short; before him %s" % [name_, far(to), str(p._what_blocks(to)).left(160)])
		return false
	return true


func _run() -> void:
	what = "road"
	p = PT.new(self, "pz_road")
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	w = p.v.world
	mark = Time.get_ticks_msec()
	await p.idle(4.0)
	leg_("the start")
	await p.key("ENTER")
	await p.idle(1.5)
	await p.close_all()
	await can_walk("the first page")
	var gate := Vector3(-14.0, 0, 136.6)
	for m: Dictionary in p.markers().filter(func(x: Variant) -> bool: return x is Dictionary):
		if str(m).containsn("barrow"):
			print("[road] the map knows: %s" % str(m).left(200))
	await walk_to("the barrow", gate, 2.0)
	leg_("the road out")
	for round_ in 2:
		var below := false
		for _t in 8:
			p.look_at(Vector3(-14.0, p.v.player_actor.global_position.y, 130.0))
			await p.idle(0.4)
			var pr := p.hud_prompt()
			if pr.containsn("go down"):
				await p.key("E")
				for _w in 60:
					await p.idle(0.5)
					if p.v._in_dungeon or p.panel() != "":
						break
				print("[road] %s |    '%s' -> below %s, page '%s' %s" % [p.clock_str(), pr.left(200).replace("\\n", " / "), p.v._in_dungeon, p.panel(), p.card_text().left(200)])
				if p.panel() != "" and not p.v._in_dungeon:
					await p.close_all()
			else:
				await p.go(gate, 1.0, false)
			if p.v._in_dungeon:
				below = true
				break
		if not below:
			wrong("he does not come down")
			break
		await p.idle(2.0)
		var stair := p.v.player_actor.global_position
		await can_walk("the stair")
		leg_("below, round %d; foes known %d" % [round_ + 1, p.foes().size()])
		var said: String = await p.save_key()
		await p.idle(2.0)
		var at0 := p.v.player_actor.global_position
		var back: String = await load_key_()
		w = p.v.world
		await p.idle(3.0)
		if not p.v._in_dungeon or at0.distance_to(p.v.player_actor.global_position) > 2.0:
			wrong("F5 and F9 below: %s / %s, %.1f m from there, below %s" % [said, back, at0.distance_to(p.v.player_actor.global_position), p.v._in_dungeon])
		await can_walk("F9 below")
		leg_("F5 and F9 below")
		var felled := false
		var quiet := 0
		for k in 14:
			var f := p.nearest_foe(70.0)
			if f.is_empty() or quiet > 3:
				break
			var gap := far(f["pos"])
			await p.seek(f["pos"], 2.2, 25.0)
			var r: Dictionary = await p.duel("guard", 60.0, "below", 9.0)
			if int(r.get("swings", 0)) == 0 and far(f["pos"]) > 4.0:
				print("[road]    no nearer: he at %s, the foe at %s; before him %s; in hand %s" % [str(p.v.player_actor.global_position.snappedf(0.1)), str((f["pos"] as Vector3).snappedf(0.1)), str(p._what_blocks(f["pos"])).left(200), inhand()])
			quiet = quiet + 1 if int(r.get("foe_hits", 0)) == 0 else 0
			print("[road] %s |    foe %d ('%s', %.0f m off, then %.1f): swings %s, he hit %s times, killed %s; hp %s -> %s; downed %s" % [p.clock_str(), k + 1, f.get("name", f.get("id", "?")), gap, far(f["pos"]), r.get("swings"), r.get("foe_hits"), r.get("kills"), r.get("hp0"), r.get("hp1"), r.get("downed")])
			if bool(r.get("downed", false)) or p.v.player_actor.is_down():
				felled = true
				break
			await p.close_all()
			for _e in 2:                                                    # what lies there
				var pr2 := p.hud_prompt()
				if pr2 != "" and not pr2.containsn("go up"):
					await p.key("E")
					await p.idle(1.0)
					print("[road]    E on '%s': page '%s' %s" % [pr2.left(80), p.panel(), p.card_text().left(160)])
					await p.close_all()
		leg_("the fights, felled %s" % felled)
		if felled:
			var tt := Time.get_ticks_msec()
			while Time.get_ticks_msec() - tt < 90000 and (p.v.player_actor.is_down() or w.is_held(p.v.player_actor)):
				await p.idle(0.5)
			await p.idle(2.0)
			print("[road] %s |    he wakes: below %s, hp %d, %d s after; told %s" % [p.clock_str(), p.v._in_dungeon, roundi(p.v.player_actor.hp), (Time.get_ticks_msec() - tt) / 1000, str(p.toasts.slice(-3).map(func(x: Dictionary) -> String: return String(x.text).left(160)))])
			await p.close_all()
			await can_walk("waking")
		if p.v._in_dungeon:
			for _t in 6:
				await p.seek(stair, 0.8, 40.0)
				for q in 8:
					p.v.player_ctrl.cam_yaw += TAU / 8.0
					await p.idle(0.25)
					if p.hud_prompt().containsn("up"):
						break
				await p.key("E")
				await p.idle(5.0)
				if not p.v._in_dungeon:
					break
				await p.close_all()
			if p.v._in_dungeon:
				wrong("he does not come up again; %.1f m from the stair, the words '%s'" % [far(stair), p.hud_prompt()])
				await p.key("ESC")
				break
		await can_walk("the way up")
		leg_("above again")
		if not felled:
			break
	var door: Vector3 = FlagonDoor.of(p.v).entry()["door"]
	if not p.v._in_dungeon:
		await walk_to("the Flagon", door + (FlagonDoor.of(p.v).entry()["out_dir"] as Vector3) * 1.5, 1.6)
		await p.idle(1.0)
	leg_("the road home")
	for k: String in ["I", "J", "M"]:
		await p.key(k)
		await p.idle(1.5)
		print("[road]    %s: %s" % [k, " | ".join(on_screen()).left(600)])
		await p.close_all()
	await can_walk("the pages")
	print("[road] WRONG %d; hitches over a second %s; loads %s" % [bad, str(p.hitches).left(900), str(p.loads).left(300)])
	print("[road] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)
