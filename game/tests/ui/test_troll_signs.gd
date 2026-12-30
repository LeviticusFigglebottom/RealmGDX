extends "res://world/dungeons/db/tests/test_db_lord_event.gd"
## The signs of a real fight on the real HUD: the pillar troll of a lair is fought through his parts, and what he does is told by the game's
## own lines (DungeonBestiary.notice, notice_sign, notice_back), joined as LivingValley joins them.
##   TS1  each sign is on the screen within half a second of the beginning of its move
##   TS2  none stands there after the move has ended (his wind-up over, or the time a roof was given)
##   TS3  planted, a notice like any other: one comes late, or stands after its blow, or never comes
## godot --headless --path game --script res://tests/ui/test_troll_signs.gd   (exit = failures)

const DT := 1.0 / 30.0
const FIGHT_S := 150.0

var hud: ValleyHUD
var parts := 0              # the part of his fight the last one came to


func _run() -> void:
	LordEvent.planted_cut_short = false
	plan = troll_place("ts")
	_ok(not plan.is_empty(), "a lair with a hall for him")
	if not plan.is_empty():
		vs = DelveBotRun.boot("")
		world = DelveBotWorld.new()
		root.add_child(world)
		world.setup(vs)
		hud = ValleyHUD.new()
		root.add_child(hud)
		await process_frame
		for planted: bool in [false, true]:
			ValleyHUD.planted_sign_waits = planted
			_judge(_fight(), planted)
		ValleyHUD.planted_sign_waits = false
		hud.free()
		world.release()
		root.remove_child(world)
		world.free()
		vs.release()
	LordEvent.has_clip = Callable()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


## [{text, at, lands, blow (of a wind-up, not of a roof), seen, last, ends}]: every sign of one fight, in seconds of the fight.
func _fight() -> Array[Dictionary]:
	hud.toasts_anew()
	hud.set("_status_toast_timer", 0.0)
	hud.set_blade(false, 99.0)
	var bl := _mount()
	var mid := bl.best.world_to_cell(bl._centre_world())
	bl = _begun(mid, mid + Vector3(40, 0, 0))
	var signs: Array[Dictionary] = []
	var t := [0.0]
	bl.best.notice.connect(func(l: String) -> void: hud.show_toast(l))
	bl.best.notice_sign.connect(func(l: String, lands_s: float) -> void:
		hud.show_sign(l, lands_s)
		signs.append({"text": VoiceWords.say(InputPrompt.fill(l.strip_edges())), "at": float(t[0]), "lands": lands_s, "blow": float(bl.boss_rec().hold_t) > 0.0 and is_equal_approx(lands_s, float(bl.boss_rec().hold_t)),
			"seen": INF, "last": -INF, "ends": INF}))
	bl.best.notice_back.connect(func(l: String, waiting_only: bool) -> void: hud.drop_toast(l, waiting_only))
	_tick(bl, FIGHT_S, func() -> bool:
		var rec := bl.boss_rec()
		if not bool(rec.alive):
			return true
		t[0] = float(t[0]) + DT
		var now := float(t[0])
		var step := int(now / DT)
		var gap := (bl.best.cell_to_world(rec.cell as Vector3) - hero.global_position) * Vector3(1, 0, 1)
		if gap.length() > 2.0:                                  # he is on the troll's heels, and strikes twice in three seconds
			hero.global_position += gap.normalized() * minf(4.0 * DT, gap.length() - 2.0)
		if gap.length() < 2.6 and step % 45 == 0:
			var ai := rec.ai as MonsterAI
			bl.best._damage_occupant(rec, ai.max_hp * 0.03 / maxf(ai.damage_multiplier("cut"), 0.05), "cut", 0, Vector3.FORWARD, 0, "melee")
		hud.set_blade(true, DT)
		hud.tick_hud_effects(DT)
		var lbl := hud.get("_status_toast_lbl") as Label
		var said := lbl.text if float(hud.get("_status_toast_timer")) > 0.0 else ""
		for i in signs.size():
			var s := signs[i]
			if is_inf(float(s.ends)) and (now >= float(s.at) + float(s.lands) if not bool(s.blow) else float(rec.hold_t) <= 0.0):
				s.ends = now
			if said.contains(String(s.text)) and not signs.slice(i + 1).any(func(o: Dictionary) -> bool: return o.text == s.text):
				s.seen = minf(float(s.seen), now)
				s.last = now
		return false)
	parts = bl.fight.phase
	print("  %.0f s of fight, part %d, %s" % [float(t[0]), bl.fight.phase, "he fell" if not bool(bl.boss_rec().alive) else "he stands"])
	return signs


func _judge(signs: Array[Dictionary], planted: bool) -> void:
	var late := 0.0
	var after := 0.0
	for s: Dictionary in signs:
		late = maxf(late, float(s.seen) - float(s.at))
		if is_finite(float(s.ends)):
			after = maxf(after, float(s.last) - float(s.ends))
		print("    %6.2f s  there after %.2f s, for %.2f s of its %.2f s; %d letters: %s" % [s.at, float(s.seen) - float(s.at), float(s.last) - float(s.seen), s.lands, String(s.text).length(), s.text])
	var kinds := {}
	for s: Dictionary in signs:
		kinds[s.text] = true
	if planted:
		_ok(late > 0.5 or after > 0.5, "TS3 planted, a notice like any other: too late, too long, or never", "%.2f s late, %.2f s after" % [late, after])
	else:
		_ok(parts >= 1, "the fight goes past his first part", str(parts))
		_ok(kinds.size() >= 3, "the fight has signs of three kinds or more", "%d of %d kinds" % [signs.size(), kinds.size()])
		_ok(late <= 0.5, "TS1 each sign is there within half a second of its move's beginning", "%.2f s" % late)
		_ok(after <= DT * 1.5, "TS2 none stands there after its move", "%.2f s" % after)
