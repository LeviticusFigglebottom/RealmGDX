extends "res://world/dungeons/db/tests/test_db_lord_event.gd"
## The signs of a real fight on the real HUD: the pillar troll of a lair is fought through his parts, and what he does is told by the game's
## own lines (DungeonBestiary.notice, notice_sign, notice_back), joined as LivingValley joins them.
##   TS1  each sign is on the screen within half a second of the beginning of its move
##   TS2  none stands there after the move has ended (his wind-up over, or the time a roof was given)
##   TS4  each can be read while it stands: about 15 letters a second, 0.8 s at least; TS5 planted, the whole sentence as the sign, as it was
##   TS6  whoever steps out of a stroke rightly has its sign no more (light hints: once); planted: he has it for ever
##   TS7  the whole sentence of a stroke is said once in the journey, after its blow
##   TS9  the arc over his head goes as the words do: there until the stroke is learnt, gone after it; with no hints neither word nor arc
##   TS8  the few words stand under the foe's name
##   TS3  planted, a notice like any other: one comes late, or stands after its blow, or never comes
## godot --headless --path game --script res://tests/ui/test_troll_signs.gd   (exit = failures)

const DT := 1.0 / 30.0
const FIGHT_S := 150.0

var hud: ValleyHUD
var said: Array[String] = []      # every line of the last fight
var arcs := {}                     # {stroke: [wind-ups with the arc, without it]} of the last fight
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
		BossLessons.planted_long = true
		_ok(not _readable(_fight()).is_empty(), "TS5 planted, the whole sentence as the sign: it is gone before it is read")
		BossLessons.planted_long = false
		_learns()
		hud.free()
		world.release()
		root.remove_child(world)
		world.free()
		vs.release()
	LordEvent.has_clip = Callable()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


## The signs that did not stand long enough to be read, of blows that fell (one he is struck out of takes its sign with it).
func _readable(signs: Array[Dictionary]) -> Array:
	return signs.filter(func(s: Dictionary) -> bool: return is_finite(float(s.ends)) and float(s.ends) - float(s.at) > float(s.lands) - 0.12 and not BossLessons.readable(String(s.text), float(s.last) - float(s.at) + DT)).map(func(s: Dictionary) -> String:
		return "%s: %.2f s from %.2f s; then there stood '%s'" % [s.text, float(s.last) - float(s.at), s.at, s.get("after", "")])


func _learns() -> void:
	var save := SiteDungeonSave.of(vs)
	for planted: bool in [false, true]:
		for sid: String in save.site_ids():
			(save.slots.get(0, {}) as Dictionary).erase(sid)
		BossLessons.planted_always = planted
		var signs := _fight(true, 60.0)
		var most := 1 if BossLessons.hints(vs) == "light" else BossLessons.RIGHT
		var by := {}
		for s: Dictionary in signs:
			by[s.stroke] = int(by.get(s.stroke, 0)) + 1
		var over: Array = by.keys().filter(func(st: String) -> bool: return int(by[st]) > most + 1)      # (one more: a blow he was too far from, or was struck by)
		var learnt: Array = save.site_ids().map(func(sid: String) -> Array: return save.boss_strokes(0, sid)).filter(func(a: Array) -> bool: return not a.is_empty())
		print("  hints %s; signs by stroke %s; %s" % [BossLessons.hints(vs), by, learnt])
		print("  arcs [with, without] %s" % arcs)
		if planted:
			_ok(arcs.values().all(func(a: Array) -> bool: return a[1] == 0), "TS9 planted: the arc is there for ever", str(arcs))
			_ok(not over.is_empty(), "TS6 planted: he is told for ever", str(by))
		else:
			_ok(by.keys().all(func(st: String) -> bool: return arcs[st][0] >= 1 and arcs[st][0] <= most + 1 and arcs[st][1] >= 1), "TS9 the arc is there until the stroke is learnt, and then no more", str(arcs))
			_ok(not by.is_empty() and over.is_empty() and str(learnt).contains("|right1"), "TS6 a stroke he has answered is not told any more", str(by))
			var twice: Array = said.filter(func(l: String) -> bool: return said.count(l) > 1 and l.contains("Get clear"))
			var lessons: Array = said.filter(func(l: String) -> bool: return by.keys().any(func(st: String) -> bool: return l.begins_with(DbBossBook.line(DbBossBook.card(plan), "tells/%s" % st))))
			_ok(twice.is_empty() and lessons.size() == by.size(), "TS7 the whole sentence of each, once", str(said))
	BossLessons.planted_always = false
	for sid: String in save.site_ids():
		(save.slots.get(0, {}) as Dictionary).erase(sid)
	var was := BossLessons.hints(vs)
	vs.quest_director.apply_knobs({"quests.journal_hints": "none"})
	var none := _fight(true, 20.0).filter(func(s: Dictionary) -> bool: return bool(s.blow))
	_ok(BossLessons.hints(vs) == "none" and none.is_empty() and not arcs.is_empty() and arcs.values().all(func(a: Array) -> bool: return a[0] == 0), "TS9 with no hints neither word nor arc", "%s %s" % [none, arcs])
	vs.quest_director.apply_knobs({"quests.journal_hints": was})


## [{text, at, lands, blow (of a wind-up, not of a roof), seen, last, ends}]: every sign of one fight, in seconds of the fight.
func _fight(evades := false, secs := FIGHT_S) -> Array[Dictionary]:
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
			"stroke": String(bl.boss_rec().get("stroke", "")), "seen": INF, "last": -INF, "ends": INF}))
	bl.best.notice_back.connect(func(l: String, waiting_only: bool) -> void: hud.drop_toast(l, waiting_only))
	said.clear()
	arcs.clear()
	var wound := [-1.0]
	bl.said.connect(func(l: String) -> void: said.append(l))
	_tick(bl, secs, func() -> bool:
		var rec := bl.boss_rec()
		if not bool(rec.alive):
			return true
		t[0] = float(t[0]) + DT
		var now := float(t[0])
		var step := int(now / DT)
		if float(rec.hold_t) > 0.0 and float(rec.windup_at) != float(wound[0]):
			for row: Dictionary in bl.best.get_lock_on_candidates(0, false):
				if String(row.id) == bl.boss_id and DungeonBestiary.telegraph_shown(row):
					wound[0] = float(rec.windup_at)
					var st := String(rec.get("stroke", ""))
					if not arcs.has(st):
						arcs[st] = [0, 0]
					arcs[st][0 if DungeonBestiary.mark_shown(row) else 1] += 1
		var gap := (bl.best.cell_to_world(rec.cell as Vector3) - hero.global_position) * Vector3(1, 0, 1)
		if evades:                                              # he steps out of every blow just before it falls, and strikes nobody
			var hold := float(rec.hold_t)
			if hold > 0.0 and hold < 0.12 or bl.event.charging == "run":
				hero.global_position = bl.best.cell_to_world(rec.cell as Vector3) + Vector3(cos(float(rec.yaw)), 0.0, -sin(float(rec.yaw))) * 9.0
			elif hold <= 0.0 and gap.length() > 2.4:
				hero.global_position += gap.normalized() * minf(5.0 * DT, gap.length() - 2.4)
			gap = Vector3(99, 0, 0)
		if not evades and gap.length() > 2.0:                                  # he is on the troll's heels, and strikes twice in three seconds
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
				s.erase("after")
				s.where = String((hud.get("_status_toast_panel") as Control).get_meta(&"hud_region", &""))
			elif float(s.last) > 0.0 and not s.has("after"):
				s["after"] = said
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
		kinds["%s %s" % [s.stroke, s.text]] = true
	if planted:
		_ok(late > 0.5 or after > 0.5, "TS3 planted, a notice like any other: too late, too long, or never", "%.2f s late, %.2f s after" % [late, after])
	else:
		_ok(parts >= 1, "the fight goes past his first part", str(parts))
		_ok(kinds.size() >= 3, "the fight has signs of three kinds or more", "%d of %d kinds" % [signs.size(), kinds.size()])
		_ok(_readable(signs).is_empty(), "TS4 each stands long enough to be read", str(_readable(signs)))
		var aside: Array = signs.filter(func(s: Dictionary) -> bool: return String(s.text).length() <= ValleyHUD.SIGN_SHORT and String(s.get("where", "")) != "digest")
		_ok(aside.is_empty(), "TS8 the few words stand under his name, not in the column at the side", str(aside))
		_ok(late <= 0.5, "TS1 each sign is there within half a second of its move's beginning", "%.2f s" % late)
		_ok(after <= DT * 1.5, "TS2 none stands there after its move", "%.2f s" % after)
