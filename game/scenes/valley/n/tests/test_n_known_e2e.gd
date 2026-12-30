extends "res://scenes/valley/n/tests/test_n_evening_e2e.gd"
## Lane N: he is known, and what befalls a house is known (QA AUDIT_12, rows 3 and 4 of audit 11), by keys. From New Journey; he is set down before
## a place's inn and beside the people he asks (code: the road is other suites'), and E, the card's buttons, F5, F9, W and the crouch key are his.
##   KN1 GUEST   he stands the table a drink, gets up, and speaks with one who drank, the same evening: no greeting for a stranger; the same after F5 and F9
##   KN2 TALK    somebody he has only spoken with, after F5 and F9 (their talk is laid out anew): no stranger either. One he never met still says so
##   KN3 HOUSE   a house of the place takes fire after he has spoken with somebody there that day: of up to five asked within hours who have no matter of their own
##               on their heart at least three speak of it (both, where only two are to be found), in other words each
##   KN4 POND    he goes under in the pond until it has beaten him, wakes beside Osric Wade; of five neighbours asked the same day at least three have
##               heard, no two in the same words
## Planted: N_KNOWN_PLANT=stranger (nobody knows him the same day, nor after a load, as it was): KN1, KN2 red. =deaf (the day's matters are those of its first talk): KN3 red.
##   =one_told (one neighbour has heard): KN4 red.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_known_e2e.gd [-- seed=1 only=guest,house,pond]

const FIRST := ["new face", "Don't know you", "You startled me", "Welcome to ", "You'll be the traveller", "Another wanderer", "a customer!", "clearly someone worth meeting", "look of someone with stories",
	"If you're selling", "Strange times to be travelling", "Name's ", "By your boots", "Who's this, then", "State your business", "Are you lost", "stranger", "I don't know the face", "New in town", "You're new", "who are you", "Good day to you, traveller",
	"Not from round here", "You've come in by", "If you're looking for the inn", "You'll want feeding", "Have you come far", "I saw you come in at the gate", "deciding whether to stay", "You walked here", "Whose are you"]


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var plant := OS.get_environment("N_KNOWN_PLANT")
	SettlementTalk.planted = plant
	ValleyWater.planted = plant
	D = TD.new(self, "n_known_%d" % OS.get_process_id())
	var j := await LJ.begin(self, "n_known_%d" % OS.get_process_id(), String(args.get("preset", "old_empire")), int(args.get("seed", "1")))
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("KN0", false, "New Journey lays a country", str(j.get("error", "")))
		await _end()
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	v.session.surfaces.credit_coin(v.local_slot, 900)
	v.session.purse.reconcile(v.local_slot)
	_take()
	var only := String(args.get("only", "pond,guest,house"))
	if only.contains("pond"):
		await _pond()
	var recs := v.world.region.design.settlement_recs.filter(func(r: Dictionary) -> bool:
		return int(r["settlement_id"]) != 0 and (r["buildings"] as Array).any(func(b: Dictionary) -> bool: return String(b.get("role", "")) == "inn"))
	var small := recs.filter(func(r: Dictionary) -> bool: return VillageDay.has_day(r))
	if recs.is_empty():
		_ok("KN0", false, "the country has an inn")
	else:
		if only.contains("guest"):
			await _guest(small[0] if not small.is_empty() else recs[0])
		if only.contains("house"):
			await _house(small[-1] if not small.is_empty() else recs[-1])
	SettlementTalk.planted = ""
	ValleyWater.planted = ""
	await _end()


## Closes whatever stands open, by Esc.
func shut() -> void:
	if SettlementTalk.of(v).is_open():
		spoken[SettlementTalk.of(v).talking_key] = true
	for _i in 6:
		if not v._is_any_modal_open() and not v.back_is_taken():
			return
		await D.press(&"menu_back")
		await D.frames(8)


## In at the inn's door to the table. Somebody who stands nearer has the key: he shuts the talk, steps aside or waits, as a player does.
func sit_down(rec: Dictionary, bz: Dictionary) -> bool:
	for i in 8:
		await at_door(rec, bz)
		if i > 0:
			var dr: Dictionary = town(rec).doors[String(bz["building_id"])]
			var side: Vector3 = (dr["out_dir"] as Vector3).rotated(Vector3.UP, PI * 0.5) * float([0.0, 0.6, -0.6][i % 3])
			await D.run_to((dr["door"] as Vector3) + (dr["out_dir"] as Vector3) * 0.9 + side, dr["door"])
			await D.frames(60)
		if not (await to_table()).is_empty():
			return true
		for a: SettlementCrowd.Agent in out_of_doors(rec).slice(0, 2):
			print("NOTE at the door: %s, %s %s, %.1f m from him, hours %s" % [a.name, a.phase, a.place_kind, a.pos.distance_to(v.player_actor.global_position), str(Array(a.hours).slice(18, 24).map(func(e: int) -> String: return String(a.spots[e]["kind"])))])
		await shut()
	return false


func reload() -> void:
	await D.press(&"quick_save")
	await D.frames(120)
	ValleyOrientation.pass_minutes(v, 7)
	await D.frames(10)
	var old := v
	await D.press(&"quick_load")
	await D.frames(5)
	for _i in 9000:
		await physics_frame
		var w: Variant = launcher.get(&"active_world")
		if w is LivingValley and (w as LivingValley).world != null and (w as LivingValley).world.region != null and not (w as LivingValley).world.is_held((w as LivingValley).player_actor):
			v = w
			if _i > 200:
				break
	D.v = v
	print("NOTE loaded: %s" % ("the same scene" if old == v else "another scene"))
	_take()
	await D.frames(120)


## Up to one of a settlement's people, E, and what they say first: [[kind, text], ...], [] when they could not be spoken with.
## `any`: whoever stands nearer and answers will do (`answered` has who it was); else he tries again.
var answered := ""
var spoken := {}                   # whoever has had his ear already, meant or not


func ask(a_key: String, any := false) -> Array:
	for _t in 4:
		await shut()
		var a := SettlementTalk.crowd_of(v).agent(a_key)
		if a == null or not (a.drawn or ev.seated.has(a_key)):
			return []
		var at: Vector3 = ev.seated[a_key]["pos"] if ev.seated.has(a_key) else a.pos
		await D.run_to(Vector3(at.x, 0.0, at.z), at, 1.0)
		await D.frames(8)
		await D.press(&"interact")
		await D.frames(10)
		var talk := SettlementTalk.of(v)
		if talk.is_open() and (talk.talking_key == a_key or any):
			answered = talk.talking_key
			a = SettlementTalk.crowd_of(v).agent(answered)
			var strange := bool(talk._service().call(&"is_first_meeting", talk._player_person(), talk.talking))      # as the game itself has it, beside the words
			var out := (talk.last_response.get("lines", []) as Array).map(func(l: Dictionary) -> Array: return [String(l.get("kind", "")), String(l["text"])])
			print("SAYS %s | %s" % [a.name, " / ".join(PackedStringArray(out.map(func(l: Array) -> String: return "[%s] %s" % l)))])
			if strange:
				out.append(["first", ""])
			await shut()
			return out
		print("NOTE E beside %s (%.1f m) says \"%s\" and opens %s" % [a.name, at.distance_to(v.player_actor.global_position), v.interact_prompt(), talk.talking_key])
	return []


static func greets(said: Array) -> bool:
	return said.any(func(l: Array) -> bool: return String(l[0]) in ["greet", "remember"])


static func to_stranger(said: Array) -> bool:
	return said.any(func(l: Array) -> bool: return String(l[0]) == "first" or String(l[0]) in ["greet", "remember"] and FIRST.any(func(f: String) -> bool: return String(l[1]).contains(f)))


func _guest(rec: Dictionary) -> void:
	if not await go(rec):
		_ok("KN1", false, "%s has an inn with a door" % rec["name"])
		return
	var bz := biz_of(rec)
	await hour_to(20.0)
	await sit_down(rec, bz)
	var drank: bool = await D.click("evening:drinks")
	await D.frames(6)
	await leave()
	for _i in 600:
		if not ev.room.is_empty() and not ev.seated.is_empty():
			break
		await process_frame
	var keeper := func(k: String) -> bool: return TownEvening._keeps(SettlementTalk.crowd_of(v).agent(k), String(bz["building_id"]))
	var keys: Array = ev.seated.keys().filter(func(k: String) -> bool: return not keeper.call(k))
	var first: Array = []
	var who := ""
	for k: String in keys:
		await sit_down(rec, bz)
		await leave()
		if spoken.has(k):                               # (stopped him in the doorway: they have met)
			continue
		first = await ask(k)
		if greets(first):                               # (one with a matter of their own on their heart says that, and greets nobody)
			who = k
			break
	_ok("KN1", drank and greets(first) and not to_stranger(first), "the same evening, one he stood a drink does not greet a stranger", str(first).left(300))
	await reload()
	await hour_to(20.6)
	await sit_down(rec, bz)
	await leave()
	var after := await ask(who) if who != "" else []
	_ok("KN1", greets(after) and not to_stranger(after), "nor after F5 and F9", str(after).left(300))
	# ---- one he has only spoken with
	await hour_to(10.0)
	var met := ""
	for _r in 2:
		for a: SettlementCrowd.Agent in out_of_doors(rec):
			if met == "" and not (TownMemory.of(v.session).town(TownLife._slot(v), int(rec["settlement_id"])).has(a.name)):
				if to_stranger(await ask(a.key)) or _r == 1:
					met = a.key
	_ok("KN2", met != "" , "one he has never met speaks to him as to a stranger", met)
	if met == "":
		return
	await reload()
	var again := await ask(met)
	_ok("KN2", greets(again) and not to_stranger(again), "after F5 and F9 the same one knows him", str(again).left(300))


func out_of_doors(rec: Dictionary) -> Array:
	var p := v.player_actor.global_position
	var out := SettlementTalk.crowd_of(v).drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool: return a.town == town(rec) and not ev.seated.has(a.key))
	out.sort_custom(func(a: SettlementCrowd.Agent, b: SettlementCrowd.Agent) -> bool: return a.pos.distance_squared_to(p) < b.pos.distance_squared_to(p))
	return out


func _house(rec: Dictionary) -> void:
	if not await go(rec):
		_ok("KN3", false, "%s has an inn with a door" % rec["name"])
		return
	await hour_to(9.0)
	var c: Vector2 = rec["pos"]
	await D.run_to(Vector3(c.x, 0, c.y))
	await D.frames(120)
	var before: Array = []
	for a: SettlementCrowd.Agent in out_of_doors(rec):
		before = await ask(a.key, true)
		if greets(before):                              # (one with a matter on their heart does not read the day's news to him)
			break
	var sid := "s%d" % int(rec["settlement_id"])
	var day := TownLife.today(v)
	var lit := false
	for _i in 6:
		v.session.chronicle.call(&"debug_ignite", int(rec["settlement_id"]), 140, 0)      # (code: the Chronicle's own fire, as test_n_city_e2e lights it)
		ValleyOrientation.pass_minutes(v, 61)
		await D.frames(4)
		lit = "fire" in tl.crises_at(v, sid)
		if lit:
			break
	print("NOTE fire: %s, crises %s, day %d, hour %.1f" % [str(lit), str(tl.crises_at(v, sid)), TownLife.today(v), TownLife.hour_of(v)])
	await D.frames(120)
	var lines := {}
	var fire_rows := (SettlementVoice.doc()["rows"] as Array).filter(func(r: Dictionary) -> bool: return String(r.get("matter", "")) == "fire")
	var asked := 0
	for _round in 8:
		for a: SettlementCrowd.Agent in out_of_doors(rec):
			if asked >= 5 or lines.has("?" + a.key):
				continue
			var said := await ask(a.key, true)
			if said.is_empty() or lines.has("?" + answered):
				continue
			lines["?" + answered] = true
			if not greets(said):                          # a matter of their own weighs on them, and is said alone (the lead's rule)
				continue
			asked += 1
			for l: Array in said:
				for r: Dictionary in fire_rows:
					var part := ""                              # the longest piece of the row without a name in it
					for q: String in String(r["t"]).replace("{", "}").split("}"):
						part = q if q.length() > part.length() else part
					if String(l[1]).contains(part):
						lines[String(l[1])] = true
	var spoke := lines.keys().filter(func(k: String) -> bool: return not k.begins_with("?"))
	_ok("KN3", greets(before) and lit and TownLife.today(v) == day and asked >= 2 and spoke.size() >= mini(3, asked), "a house of %s burns, and the same day most of the %d asked who have no trouble of their own speak of it, each in other words" % [rec["name"], asked], str(spoke))


func secs(n: float) -> void:
	for _i in int(n * Engine.physics_ticks_per_second):
		await physics_frame


func _pond() -> void:
	var a := v.player_actor
	await hour_to(10.0)
	LJ.stand(v, Vector3(-52.0, 0, 18.0))
	await D.frames(30)
	var t := 0.0
	Input.action_press(&"move_forward")
	while t < 40.0 and a.global_position.x > -78.0:
		var to := Vector2(-82.0, 32.0) - Vector2(a.global_position.x, a.global_position.z)
		v.player_ctrl.cam_yaw = atan2(-to.x, -to.y)
		await secs(0.25)
		t += 0.25
	Input.action_release(&"move_forward")
	Input.action_press(&"crouch")
	t = 0.0
	while t < 90.0 and not a.is_down():
		await secs(0.25)
		t += 0.25
	Input.action_release(&"crouch")
	var down := a.is_down()
	t = 0.0
	while t < 60.0 and (a.is_down() or v.world.is_held(a) or ValleyWater.of(v).saved_row().is_empty()):
		await secs(0.25)
		t += 0.25
	await secs(3.0)
	await shut()
	_ok("KN4", down and not ValleyWater.of(v).saved_row().is_empty(), "the pond has beaten him and Osric Wade had him out", "at %s, %s" % [str(a.global_position.snappedf(0.1)), str(v.last_defeat).left(200)])
	var words: Dictionary = ValleyWater.section("boatwright")["heard"]
	var all: Array = (words["folk"] as Array) + (words["child"] as Array)
	var heard: Array = []
	var asked := {}
	var talk := v.get_node_or_null("ValleyTalk") as ResidentTalk
	for _round in 10:                                   # (people walk on while he comes up: he tries the next, and them again)
		var near: Array = talk._candidates()
		near.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return a.global_position.distance_squared_to(x["pos"]) < a.global_position.distance_squared_to(y["pos"]))
		for c: Dictionary in near:
			if asked.size() >= 5 or asked.has(String(c["key"])):
				continue
			await shut()
			var p: Vector3 = c["pos"]
			await D.run_to(Vector3(p.x, 0, p.z), p, 1.0)
			await D.frames(6)
			await D.press(&"interact")
			await D.frames(10)
			if talk.is_open() and not asked.has(talk.talking_key):
				asked[talk.talking_key] = true
				var said := PackedStringArray((talk.last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
				print("SAYS %s | %s" % [talk.talking_key, " / ".join(said)])
				for l: String in said:
					if all.has(l):
						heard.append(l)
			await shut()
	var uniq := {}
	for h: String in heard:
		uniq[h] = true
	_ok("KN4", asked.size() == 5 and heard.size() >= 3 and uniq.size() == heard.size(), "of %d neighbours asked the same day %d have heard, no two in the same words" % [asked.size(), heard.size()], str(heard))
