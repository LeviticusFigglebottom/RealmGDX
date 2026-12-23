extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N (INBOX_N 2026-12-22 19:58 ET, item 3; docs/cloud/n/reach/market_habit.md): a week of mixed work, played by keys. New
## Journey, Needs: full, the start purse of 150. Mornings at the mill race, afternoons at the quarry face or in the wood
## by turns, a sale at the buyer, a meal, the well, a bed at the Flagon. The hero WALKS: the move key held with the camera
## turned to the place, so the hours of the roads are in the days; where the body sticks LifeJourney's stepping carries it
## on (counted). E opens, the cards' buttons do the work, the wait key waits.
##   MW01 FED      seven days, no need at its worst, every night in a bed
##   MW02 HORSE    the week's work buys the mare at Harrow's Stable (150)
##   MW03 WISH     and after her at least one wish of WISH_CP more, with something left in the purse
##   MW04 BOUNDED  it does not print money: at most MIXED_MAX_CP a day over the week
##   MW05 LESS     the second time he brings a good it fetches less than the first, and it never falls under about half
##   MW06 KEYS     most of the way is walked by the move key
##   WK06 ERRORS   0 script errors
## Minutes of real time: run it with --fixed-fps 60, which lets the headless game run as fast as the box can.
##   godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_mixed_week_e2e.gd

const MIXED_MAX_CP := 230.0
const WISH_CP := 60          # a war saddle, a caparison (40), a night's round
const STICK_FRAMES := 60

var by_key_m := 0.0
var by_step_m := 0.0
var _walk_frames := 0
var stuck_at: Array[String] = []
var met: Array[String] = []
var unit_seen := {}          # good -> the prices a unit fetched, in order
var horse_day := -1
var wish_cp := 0
var beds := 0


## Whatever the road puts in the way: a plain answer on its card.
func _answer() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		var ids := LJ.card_ids(v)
		var hit := false
		for want: String in ["leave", "pass", "refuse", "pay", "listen", "ride", "flee", "ok"]:
			if ids.has(want) and LJ.press_card(v, want):
				met.append("%s of %s" % [want, str(ids)])
				hit = true
				break
		if not hit:
			met.append("esc of %s" % str(ids))
			for down: bool in [true, false]:
				var ev := InputEventKey.new()
				ev.keycode = KEY_ESCAPE
				ev.physical_keycode = KEY_ESCAPE
				ev.pressed = down
				Input.parse_input_event(ev)
				await _frames(1)
		await _frames(3)


## Holds the move key toward `p` until within `stop` metres, or until the body sticks. True when it got there.
func _walk(p: Vector2, stop: float) -> bool:
	var best := INF
	var since := 0
	var last := v.player_actor.global_position
	Input.action_press(&"move_forward")
	var there := false
	for _i in 60 * 120:
		var at := v.player_actor.global_position
		by_key_m += Vector2(at.x - last.x, at.z - last.z).length()
		last = at
		var left := Vector2(p.x - at.x, p.y - at.z).length()
		if left <= stop:
			there = true
			break
		if v._is_any_modal_open():
			Input.action_release(&"move_forward")
			await _answer()
			Input.action_press(&"move_forward")
		if left < best - 0.3:
			best = left
			since = 0
		else:
			since += 1
			if since > STICK_FRAMES:
				break
		if v.player_ctrl != null:
			v.player_ctrl.cam_yaw = atan2(-(p.x - at.x), -(p.y - at.z))
		_walk_frames += 1
		await physics_frame
	Input.action_release(&"move_forward")
	return there


## Walks to `p` by the move key, round the houses by the way the townspeople themselves go (WalkRound.nav), and faces `to`.
func be_at(p: Vector3, to: Vector3) -> void:
	var at := v.player_actor.global_position
	var way := PackedVector2Array([Vector2(p.x, p.z)])
	if WalkRound.nav() != null:
		way = WalkRound.nav().find_path(Vector2(at.x, at.z), Vector2(p.x, p.z))
	for i in way.size():
		var stop := 0.5 if i == way.size() - 1 else 0.8
		if await _walk(way[i], stop):
			continue
		var a2 := v.player_actor.global_position
		var off := Vector2(way[i].x - a2.x, way[i].y - a2.z)
		# Stuck: a step to either side by the same key, as a player feels his way round a post; then on.
		var free := false
		for side: float in [1.0, -1.0]:
			var s2 := Vector2(a2.x, a2.z) + off.normalized().orthogonal() * side * 3.0
			await _walk(s2, 0.6)
			if await _walk(way[i], stop):
				free = true
				break
		if free:
			continue
		var a3 := v.player_actor.global_position
		var rest_m := Vector2(way[i].x - a3.x, way[i].y - a3.z).length()
		by_step_m += rest_m
		stuck_at.append("%s->%s" % [str(Vector2(a3.x, a3.z).round()), str(way[i].round())])
		await LJ.walk_to(self, v, Vector3(way[i].x, 0.0, way[i].y), 0.0)
	LJ.face(v, to)
	await _frames(3)
	if OS.get_environment("N_TRACE") != "":
		print("    [%.0f s] %.1f h at %s, %d frames, key %.0f m, step %.0f m, hp %.0f, prompt '%s', met %d, stuck %s" % [Time.get_ticks_msec() / 1000.0, hour(), str(p.round()), _walk_frames, by_key_m, by_step_m, v.player_actor.vitals.hp, v.interact_prompt(), met.size(), str(stuck_at)])


func sell_all() -> int:
	for g: String in goods().keys():
		if not unit_seen.has(g):
			unit_seen[g] = []
		await _frames(1)
		(unit_seen[g] as Array).append(int(v.session.surfaces.sell_price(StringName(g))))
	return await super.sell_all()


## Buys the mare when he can and still eat: E at the stable, her card's button.
func _stable() -> void:
	var mo := ValleyMounts.of(v)
	if horse_day >= 0 or purse() < ValleyMounts.price_cp("bramble") + 40:
		return
	var use: Vector3 = mo.stable["use"]
	await be_at(use, mo.stable["pos"])
	await _press()
	if LJ.card_ids(v).has("buy") and LJ.press_card(v, "buy"):
		await _frames(3)
		if mo.owns_horse(v.local_slot):
			horse_day = _day_no
	else:
		refuse("no mare to be had (HUD '%s', cards %s, %.1f h)" % [v.interact_prompt(), str(LJ.card_ids(v)), hour()])
	LJ.press_card(v, "leave")
	await _frames(3)


var _day_no := 0


func _morning_fish() -> void:
	if not land.has_tool(v.local_slot, "rod"):
		await trade("fishing", "buy:rod")
	var dry := 0
	while hour() < 11.0 and dry < 3:
		var r := await work("fishing", "cast", 6.0)
		if r.is_empty():
			break
		dry = 0 if int(r.get("caught", 0)) > 0 else dry + 1
	await leave()


func day_mixed(d: int) -> void:
	_day_no = d
	await _morning_fish()
	if d % 2 == 0:
		await day_quarry(d)
	else:
		await day_hunt(d)


func _run() -> void:
	print("test_n_mixed_week_e2e: a week of mixed work, by keys")
	var j := await _boot("mixed")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	var start := purse()
	var worst := {"hunger": 0.0, "thirst": 0.0, "fatigue": 0.0}
	await _answer()
	if await sleep():
		beds += 1
	var earned: Array[int] = []
	for d in DAYS:
		var c0 := purse()
		var h0 := hour()
		await drink()
		await day_mixed(d)
		var h1 := hour()
		var h_sell := h1
		if not goods().is_empty():
			await be_at(land.place_pos("buyer"), land.place_pos("buyer"))
			h_sell = hour()
		var inc := await sell_all()
		earned.append(inc)
		await _stable()
		await eat()
		await drink()
		for k: String in worst.keys():
			worst[k] = maxf(float(worst[k]), need(k))
		if await sleep():
			beds += 1
		print("  day %d: worked %.1f-%.1f h, at the buyer %.1f h, earned %d, purse %d -> %d, carried on %s, glut %s, hunger %.0f thirst %.0f fatigue %.0f" % [
			d + 1, h0, h1, h_sell, inc, c0, purse(), str(goods()), str(land.shared.get("glut", {})), need("hunger"), need("thirst"), need("fatigue")])
	var total := 0
	for e: int in earned:
		total += e
	if horse_day >= 0 and purse() >= WISH_CP + 20:
		var sd := ValleySaddle.find(v)
		var mo := ValleyMounts.of(v)
		await be_at(mo.stable["use"], mo.stable["pos"])
		await _press()
		var before := purse()
		if sd != null and LJ.press_card(v, "gear"):
			await _frames(4)
			for id: String in LJ.card_ids(v):
				if id.contains("war_saddle") and LJ.press_card(v, id):
					break
			await _frames(3)
			wish_cp = before - purse()
			LJ.press_card(v, "leave")
		await _frames(3)
	print("  week: earned %s = %d (%.1f a day), purse %d -> %d, mare on day %d, wish %d, %.0f m by key, %.0f m stepped, met %s, refused %s" % [str(earned), total, float(total) / DAYS, start, purse(), horse_day + 1, wish_cp, by_key_m, by_step_m, str(met), " | ".join(refused)])
	print("  a unit fetched: %s" % str(unit_seen))
	_ok("MW01", "fed, watered and rested all week, every night in a bed", worst.values().all(func(x: float) -> bool: return x < NEED_WORST) and beds == DAYS + 1, "%s, beds %d of %d" % [str(worst), beds, DAYS + 1])
	_ok("MW02", "the week's work buys the mare", horse_day >= 0, "day %d" % (horse_day + 1))
	_ok("MW03", "and a wish after her, with something left", wish_cp >= WISH_CP and purse() > 0, "wish %d, purse %d" % [wish_cp, purse()])
	_ok("MW04", "it does not print money", float(total) / DAYS <= MIXED_MAX_CP, "%.1f a day" % (float(total) / DAYS))
	var less := false
	var floor_ok := true
	for g: String in unit_seen.keys():
		var us: Array = unit_seen[g]
		less = less or (us.size() >= 2 and int(us[1]) < int(us[0]))
		for u: int in us:
			floor_ok = floor_ok and float(u) >= 0.35 * float(int(us[0]))      # half by the glut, the rest the board's own days
	_ok("MW05", "the same good fetches less the second time, never next to nothing", less and floor_ok, str(unit_seen))
	_ok("MW06", "most of the way is walked by the move key", by_key_m > 4.0 * by_step_m and by_key_m > 1000.0, "%.0f m by key, %.0f m stepped" % [by_key_m, by_step_m])
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_mixed_week_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
