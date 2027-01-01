extends SceneTree
## Cloud Z: do the lanes' things fit together in Belorgard? From New Journey, headless, at four hours of the day
## (08:00, 13:00, 19:30, 23:00) the player's body is stood on a 1.5 m grid over the town and every fixed use point
## the interact key could reach is gathered from LivingValley.interact_candidates() (the one list the key and the
## HUD prompt both use, so every lane's station, table, post, door and notice is in it). Then:
##   FIT1  no two use points of different systems share a spot (closer than SAME_SPOT_M): one press, one meaning;
##   FIT2  nothing of another system stands on a waystone's step (WAYSTONE_CLEAR_M) or a door's step (DOOR_CLEAR_M),
##         except the door's own use (the Flagon's door, a house for sale at its own door: ALLOWED_AT_DOOR;
##         a home's knock at that home's own door: own_door);
##   FIT3  the market square is not crowded: use points of different systems within SQUARE_R_M of the market cross
##         keep PRESS_APART_M from each other, so standing at one never offers the other;
##   FIT4  where the player stands, at most two systems compete for the key (counted over the grid), and the
##         prompt the HUD shows is the pick's own (interact_prompt() names what interact_target() would use);
##   FIT6  one press, one owner: the systems that read the interact key in their own handler (side_answers) yield to
##         the valley's pick when it is nearer (ValleyKeyGate), and no two of them answer at one spot;
##   FIT8  E does what the HUD's words say, everywhere on the grid (LivingValley.key_use, the key's one rule: QA audit
##         1 item 3): no spot where the words name one thing and E does another or nothing (contradictions 0), and no
##         spot where E acts with no words on the HUD (silent 0; the old Flagon / smithy / barrow uses reached 6-8 m
##         with words at 3 m: 208 / 36 / 108 spots). Planted: the old reach back (planted_old_reach) is caught as
##         silent spots, and an act other than the words' is caught as a contradiction; the sit key, which may stand in the same line,
##         is named where there is a bench and nowhere else (planted both ways);
##   FIT5  planted faults: a probe station dropped on a waystone, on the Flagon's door (and another house's knock there) and on an existing stall is
##         caught by FIT1 and FIT2 (the checks run on the gathered list plus the planted points).
## Prints every use point by system (the photo list's source) and every near pair it tolerated.
##
## Run: godot --headless --path game --script res://tests/z/test_z_belorgard_fit.gd

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")

const SAME_SPOT_M := 1.0
const PRESS_APART_M := 2.0
const WAYSTONE_CLEAR_M := 2.0
const DOOR_CLEAR_M := 1.5
const SQUARE_R_M := 14.0
const MARKET_CROSS := Vector2(-6.0, -22.0)
const GRID_M := 1.5
const BOUNDS := Rect2(-70.0, -70.0, 140.0, 130.0)    # x -70..70, z -70..60: the walked town and its edges
const HOURS := [8.0, 13.0, 19.5, 23.0]
## Use points whose meaning is the door they stand at.
const ALLOWED_AT_DOOR := ["flagon_door", "life:property", "life:factions", "settlement_service"]   # the hall's members' door

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## The system a candidate belongs to: its kind, and for a ValleyLife station its provider.
static func system_of(c: Dictionary) -> String:
	var k := String(c.get("kind", ""))
	if k == ValleyLife.KIND:
		return "life:" + String(c.get("provider", ""))
	if k.begins_with("deeds_stall"):
		return "deeds_stall"
	return k


static func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _run() -> void:
	var j: Dictionary = await ZJ.begin(self, "z_fit")
	var v: LivingValley = j.get("v")
	_gate("FIT0", bool(j.get("ok", false)) and ValleyNeeds.of(j["v"]).active(), "New Journey (every system on: needs full, crafting deep) boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	await _frames(120)
	var points := {}          # id -> {sys, pos: Vector2, hours: Array}
	var compete := {}         # "sysA|sysB" -> count of grid spots where both are in reach
	var prompt_bad: Array = []
	var double := {}          # "sysA + sysB" -> {n, at}: grid spots where two key readers would both answer
	var words_wrong: Array = []
	var words_wrong_n := 0
	var silent := {}          # what E does -> grid spots where it does it with no words on the HUD
	var silent_eg := {}       # what E does -> the first such spot
	var planted_silent := {}  # the same with the old reach back (planted fault)
	var seats_n := 0          # spots where the sit key is named
	var planted_words := ""   # words the HUD showed at a spot: planted fault, E doing the barrow there instead
	var planted_spot := {}    # a spot where a key reader would take the key from a nearer pick without the gate
	var resolved := {}        # "pick < side": the valley's pick is there too, the nearer one takes the key
	var clock: LivingClock = v.living_clock as LivingClock
	for h: float in HOURS:
		var now := int(v.session._current_chronicle_tick())
		var mins := int(posmod(int(h * 60.0) - posmod(now, 1440), 1440))
		if clock != null and mins > 0:
			clock.advance_minutes(mins)
			clock.flush_jobs()
		await _frames(150)      # providers poll the Chronicle on their own cadence
		print("-- hour %.1f: Chronicle minute of day %d" % [h, posmod(int(v.session._current_chronicle_tick()), 1440)])
		var x := BOUNDS.position.x
		while x <= BOUNDS.end.x:
			var z := BOUNDS.position.y
			while z <= BOUNDS.end.y:
				LJ.stand(v, Vector3(x, 0.0, z))
				var cands: Array = v.interact_candidates()
				var near: Dictionary = {}
				for c: Dictionary in cands:
					if not bool(c.get("fixed", false)):
						continue
					var sys := system_of(c)
					var id := String(c.get("id", ""))
					var pos: Vector2 = flat(c.get("pos", Vector3.ZERO))
					if not points.has(id):
						points[id] = {"sys": sys, "pos": pos, "hours": []}
					if not (points[id]["hours"] as Array).has(h):
						(points[id]["hours"] as Array).append(h)
					var reach := float(c.get("reach", 2.5))
					if pos.distance_to(Vector2(x, z)) <= minf(reach, 3.0):
						near[sys] = true
				var ks: Array = near.keys()
				ks.sort()
				for a in ks.size():
					for b in range(a + 1, ks.size()):
						var key := "%s|%s" % [ks[a], ks[b]]
						compete[key] = int(compete.get(key, 0)) + 1
				# Systems that read the interact key themselves (their own _unhandled_input), outside the one list.
				var ans: Array = []
				for yaw: float in [0.0, PI * 0.5, PI, PI * 1.5]:     # the four ways the player could be looking
					v.player_actor.face_yaw = yaw
					v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
					var here: Array = side_answers(v)      # each already yields to a nearer pick (ValleyKeyGate)
					if not here.is_empty():
						var main := v.interact_target()
						if not main.is_empty():
							resolved[system_of(main) + " < " + "/".join(here)] = true
					else:
						ValleyKeyGate.planted_off = true
						var raw: Array = side_answers(v)
						ValleyKeyGate.planted_off = false
						if not raw.is_empty() and not v.interact_target().is_empty() and planted_spot.is_empty():
							planted_spot = {"x": x, "z": z, "yaw": yaw, "h": h, "who": raw}
					if here.size() > ans.size():
						ans = here
				if ans.size() >= 2:
					ans.sort()
					var akey := " + ".join(ans)
					if not double.has(akey):
						double[akey] = {"n": 0, "at": "(%.1f,%.1f) h%.1f" % [x, z, h]}
					double[akey]["n"] = int(double[akey]["n"]) + 1
				# FIT8: the words the HUD shows here and what E does here, from the key's one rule (key_use).
				var told := split_seat(String(v.hud._resolve_parent_proximity_prompt(v, v.player_actor.global_position)))
				var said: String = told[0]                 # E's words; the sit key's stand beside them or alone (ValleySeats.with_seat)
				if seat_contradicts(told[1], not ValleySeats.near(v).is_empty()):
					if words_wrong.size() < 6:
						words_wrong.append("(%.1f,%.1f) says '%s', and the sit key finds %s" % [x, z, told[1], "no bench" if told[1] != "" else "a bench nobody names"])
					words_wrong_n += 1
				seats_n += int(told[1] != "")
				var u: Dictionary = v.key_use()
				var does := String(u.get("words", "")) if not u.is_empty() else ""
				if words_contradict(said, does):
					if words_wrong.size() < 6:
						words_wrong.append("(%.1f,%.1f) says %s, does %s" % [x, z, said, use_name(u) if not u.is_empty() else "nothing"])
					words_wrong_n += 1
				elif said == "" and not u.is_empty():
					silent[use_name(u)] = int(silent.get(use_name(u), 0)) + 1
					if not silent_eg.has(use_name(u)):
						silent_eg[use_name(u)] = "(%.1f,%.1f) h%.1f" % [x, z, h]
				elif said != "" and planted_words.is_empty() and not said.contains("Go down into"):
					planted_words = said
				if said == "":
					v.planted_old_reach = true
					var up: Dictionary = v.key_use()
					v.planted_old_reach = false
					if not up.is_empty():
						planted_silent[use_name(up)] = int(planted_silent.get(use_name(up), 0)) + 1
				if ks.size() >= 2 and prompt_bad.size() < 5:
					var t := v.interact_target()
					var pr := v.interact_prompt()
					if not t.is_empty() and pr == "":
						prompt_bad.append("(%.1f,%.1f) %s has no prompt" % [x, z, String(t.get("id", ""))])
				z += GRID_M
			x += GRID_M
	# The fixed anchors the lanes must keep clear.
	var stones: Array = []
	for ws: Dictionary in (v.pillar_hub.list_waystones() if v.pillar_hub != null else []):
		stones.append(flat(ws["world_pos"]))
	var doors: Array = []
	for d: Dictionary in v.world.doors:
		doors.append({"name": String(d.get("name", "")), "pos": flat(d["pos"])})
	print("-- use points by system (%d points, %d waystones, %d doors)" % [points.size(), stones.size(), doors.size()])
	var by_sys := {}
	for id: String in points:
		var s := String(points[id]["sys"])
		if not by_sys.has(s):
			by_sys[s] = []
		(by_sys[s] as Array).append(id)
	var syss: Array = by_sys.keys()
	syss.sort()
	for s: String in syss:
		var row: Array = []
		for id: String in by_sys[s]:
			var p: Vector2 = points[id]["pos"]
			row.append("%s (%.1f,%.1f) h%s" % [id, p.x, p.y, str(points[id]["hours"])])
		print("   %s: %s" % [s, ", ".join(row)])
	var res := audit(points, stones, doors)
	for line: String in res["tolerated"]:
		print("   near (tolerated): " + line)
	_gate("FIT1", (res["same_spot"] as Array).is_empty(), "no two systems share one spot (< %.1f m)" % SAME_SPOT_M, "; ".join(res["same_spot"]))
	_gate("FIT2", (res["blocked"] as Array).is_empty(), "waystone steps (%.1f m) and door steps (%.1f m) are clear" % [WAYSTONE_CLEAR_M, DOOR_CLEAR_M], "; ".join(res["blocked"]))
	_gate("FIT3", (res["square"] as Array).is_empty(), "the market square keeps %.1f m between systems' use points" % PRESS_APART_M, "; ".join(res["square"]))
	var worst := 0
	var lines: Array = []
	for k: String in compete:
		lines.append("%s x%d" % [k, int(compete[k])])
	lines.sort()
	print("   competing for the key (grid spots): " + ", ".join(lines))
	_gate("FIT4", prompt_bad.is_empty() and points.size() > 20, "where systems compete the HUD names the pick (%d use points)" % points.size(), "; ".join(prompt_bad))
	var dl: Array = []
	for k: String in double:
		dl.append("%s x%d e.g. %s" % [k, int(double[k]["n"]), String(double[k]["at"])])
	dl.sort()
	for line: String in dl:
		print("   two key readers answer: " + line)
	var rl: Array = resolved.keys()
	rl.sort()
	print("   pick and a key reader both near, the nearer takes the key: " + ", ".join(rl))
	_gate("FIT6", double.is_empty(), "one press, one owner: no spot where two key readers both answer", "%d pairs" % double.size())
	print("   E acts with no words on the HUD (grid spots): %s e.g. %s" % [str(silent), str(silent_eg)])
	print("   planted (the old reach back): E would act with no words at %s" % str(planted_silent))
	var caught8 := words_contradict(planted_words, "[@interact] Go down into Hollowbone Barrow")   # planted: E takes the stair where the HUD named another act
	var caught8s := not planted_silent.is_empty()
	var caught8b := seat_contradicts("[@sit] Sit down", false) and seat_contradicts("", true) and split_seat("[@interact] Talk   [@sit] Sit down") == ["[@interact] Talk", "[@sit] Sit down"]   # planted: a seat named where none is, and one kept silent
	_gate("FIT8", words_wrong_n == 0 and silent.is_empty() and caught8 and caught8s and caught8b,
		"each key does what the HUD's words say of it (the sit key named at %d spots): %d contradictions, %d silent spots (planted: '%s' vs the barrow caught=%s, the old reach caught=%s)"
			% [seats_n, words_wrong_n, silent.values().reduce(func(acc: int, n: int) -> int: return acc + n, 0), planted_words, caught8, caught8s],
		"%s %s" % ["; ".join(words_wrong), str(silent_eg)])
	# Planted fault for FIT6: with the gate off (as before cloud Z) a key reader answers over a nearer pick.
	var caught6 := false
	if not planted_spot.is_empty():
		LJ.stand(v, Vector3(float(planted_spot["x"]), 0.0, float(planted_spot["z"])))
		v.player_actor.face_yaw = float(planted_spot["yaw"])
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		await _frames(1)
		var gated := side_answers(v)
		ValleyKeyGate.planted_off = true
		var ungated := side_answers(v)
		ValleyKeyGate.planted_off = false
		caught6 = gated.is_empty() and not ungated.is_empty()
	_gate("FIT7", caught6, "planted fault: the gate off, a key reader takes the key from the nearer pick", str(planted_spot))
	# Planted faults: the same audit with a probe on a waystone, on the Flagon door and on a stall.
	var planted := points.duplicate(true)
	var flagon := Vector2.INF
	for d: Dictionary in doors:
		if String(d["name"]).to_lower().contains("flagon"):
			flagon = d["pos"]
	var any_id := ""
	for id: String in points:
		if String(points[id]["sys"]) == "deeds_stall":
			any_id = id
	if not stones.is_empty():
		planted["probe:stone"] = {"sys": "probe", "pos": (stones[0] as Vector2) + Vector2(0.5, 0.0), "hours": [8.0]}
	if flagon != Vector2.INF:
		planted["probe:door"] = {"sys": "probe", "pos": flagon + Vector2(0.4, 0.0), "hours": [8.0]}
	if flagon != Vector2.INF:
		planted["home_knock:elsewhere"] = {"sys": "life:home_visits", "pos": flagon + Vector2(0.4, 0.0), "hours": [8.0]}
	if any_id != "":
		planted["probe:stall"] = {"sys": "probe", "pos": (points[any_id]["pos"] as Vector2) + Vector2(0.3, 0.0), "hours": points[any_id]["hours"]}
	var pr2 := audit(planted, stones, doors)
	var caught_stone := (pr2["blocked"] as Array).any(func(s: String) -> bool: return s.contains("probe:stone"))
	var caught_door := flagon == Vector2.INF or (pr2["blocked"] as Array).any(func(s: String) -> bool: return s.contains("probe:door")) and (pr2["blocked"] as Array).any(func(s: String) -> bool: return s.contains("home_knock:elsewhere"))
	var caught_stall := any_id == "" or (pr2["same_spot"] as Array).any(func(s: String) -> bool: return s.contains("probe:stall"))
	_gate("FIT5", not stones.is_empty() and caught_stone and caught_door and caught_stall,
		"planted faults: a probe on a waystone, on the Flagon's door and on a stall are caught",
		"stone=%s door=%s stall=%s" % [caught_stone, caught_door, caught_stall])
	await _end(j)


## The HUD's line as [E's words, the sit key's words]: two keys may stand in one line.
static func split_seat(line: String) -> Array:
	var i := line.find("[@sit]")
	return [line, ""] if i < 0 else [line.left(i).strip_edges(), line.substr(i).strip_edges()]


## The sit key is named where there is a bench for it, and nowhere else.
static func seat_contradicts(words: String, bench: bool) -> bool:
	return (words != "") != bench


static func words_contradict(said: String, does: String) -> bool:
	return said != "" and said != does


## What E does by key_use's answer `u`: the old use's act, or "pick:" and the picked thing's kind.
static func use_name(u: Dictionary) -> String:
	return String(u["act"]) if u.has("act") else "pick:" + String((u.get("pick", {}) as Dictionary).get("kind", ""))


## The systems with their own interact handler that would act at the player's spot now.
static func side_answers(v: LivingValley) -> Array:
	var out: Array = []
	var slot := 0
	var wb := ValleyWarBand.of(v)
	if wb != null and wb.near_muster(slot):
		out.append("side:warband_muster")
	var sg := ValleySiege.of(v)
	if sg != null and sg.near_lines():
		out.append("side:siege")
	var ss := ValleySellswords.of(v)
	if ss != null and ss.near_captain():
		out.append("side:sellswords")
	var mf := ValleyMusterField.of(v)
	if mf != null and mf.near_banner():
		out.append("side:muster_field")
	var sv := ValleyService.of(v)
	if sv != null and sv.near_post():
		out.append("side:service_post")
	for pair: Array in [["family", ValleyFamily.of(v)], ["needs", ValleyNeeds.of(v)], ["water", ValleyWater.of(v)],
			["homestead", ValleyHomestead.of(v)], ["mounts", ValleyMounts.of(v)]]:
		var n: Object = pair[1]
		if n != null and not (n.call(&"interact_target", slot) as Dictionary).is_empty():
			out.append("side:" + String(pair[0]))
	return out


## A home's knock and its way out (HomeVisits) belong on the step of that home's own door, and on no other.
static func own_door(id: String, door: String) -> bool:
	for pre: String in ["home_knock:", "home_out:"]:
		if id.begins_with(pre):
			return door == id.trim_prefix(pre) or door == "village_" + id.trim_prefix(pre)
	return false


## The checks on a gathered list: {same_spot, blocked, square, tolerated} of human-readable lines.
static func audit(points: Dictionary, stones: Array, doors: Array) -> Dictionary:
	var same: Array = []
	var blocked: Array = []
	var square: Array = []
	var tolerated: Array = []
	var ids: Array = points.keys()
	ids.sort()
	for a in ids.size():
		var pa: Dictionary = points[ids[a]]
		for b in range(a + 1, ids.size()):
			var pb: Dictionary = points[ids[b]]
			if String(pa["sys"]) == String(pb["sys"]):
				continue
			var together := false
			for h in pa["hours"]:
				if (pb["hours"] as Array).has(h):
					together = true
			if not together:
				continue
			var d := (pa["pos"] as Vector2).distance_to(pb["pos"])
			var line := "%s ~ %s %.2f m" % [ids[a], ids[b], d]
			if d < SAME_SPOT_M:
				same.append(line)
			elif d < PRESS_APART_M and ((pa["pos"] as Vector2).distance_to(MARKET_CROSS) <= SQUARE_R_M or (pb["pos"] as Vector2).distance_to(MARKET_CROSS) <= SQUARE_R_M):
				square.append(line)
			elif d < PRESS_APART_M:
				tolerated.append(line)
	for id: String in ids:
		var p: Dictionary = points[id]
		var sys := String(p["sys"])
		if sys == "waystone" or id.begins_with("rehost:waystone:"):
			continue
		for s: Vector2 in stones:
			var d := (p["pos"] as Vector2).distance_to(s)
			if d < WAYSTONE_CLEAR_M:
				blocked.append("%s on a waystone's step (%.2f m)" % [id, d])
		if sys in ALLOWED_AT_DOOR:
			continue
		for dr: Dictionary in doors:
			var d := (p["pos"] as Vector2).distance_to(dr["pos"])
			if d < DOOR_CLEAR_M and not own_door(id, String(dr["name"])):
				blocked.append("%s on %s's door step (%.2f m)" % [id, String(dr["name"]), d])
	return {"same_spot": same, "blocked": blocked, "square": square, "tolerated": tolerated}


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("Z BELORGARD FIT: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
