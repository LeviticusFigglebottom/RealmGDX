extends "res://tests/life/test_life_inheritance.gd"
## QA, SP's A42: he loses a loyal companion: is the house left to him, does anybody say so, can he go in?
## From New Journey by its buttons (seed=N, way sandbox). Ser Alden earned by grain given on two days (X's own helpers from
## test_life_bond.gd walk by steps and press E and the cards); then to the crag by keys, where the player stands back and lets the
## crag's men and Alden fight it out for `watch` seconds, again and again after F9 up to `tries` times: does Alden ever die by a
## foe's own blow? If not, the killing blow is AIMED BY THIS TEST (HARNESS, _kill_alden of X's test), and what follows is the game's:
## toasts, journal, map, the door, the claim, the bed, F5/F9. No coin is given; if the tenth is too much for him, that is said.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var pt: PT


func arg(k: String, d: String) -> String:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d


func say(what: String, x: Variant = "") -> void:
	print("[A42] %s | %s | %s" % [pt.clock_str(), what, str(x)])


func toasts_since(n: int) -> String:
	return str(pt.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text)))


func departed() -> Dictionary:
	return _cp().get_departed(v.local_slot).get(CID, {}) as Dictionary


func at_door(label: String) -> void:
	var hs := _homes().house(SITE)
	say("walks to the house", await pt.go(ValleyHomesLife.door_point(hs), 1.0))
	pt.look_at(hs["door"] as Vector3)
	await pt.idle(0.5)
	var hud := pt.hud_prompt()
	await pt.key("E")
	await pt.idle(0.8)
	var spec: Dictionary = (v.hud_orchestrator.interaction_card as Control).get(&"_spec") if not LJ.card_ids(v).is_empty() else {}
	say("the door (%s)" % label, "HUD '%s' | card '%s': %s | facts %s | buttons %s | told %s" % [hud, spec.get("title", ""), String(spec.get("body", "")).left(400), str(spec.get("facts", [])).left(400), str(LJ.card_ids(v)), _door_life().last_text])


func _run() -> void:
	pt = PT.new(self, "lostfriend")
	if not await pt.boot_clicks("sandbox", int(arg("seed", "11"))):
		quit(1)
		return
	v = pt.v
	v.enable_autosave = false
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	await _frames(40)
	say("purse", pt.purse())
	await at_door("while he lives")
	await pt.close_all()
	for day in 4:
		var g := await _town("give")
		if day == 0:
			say("grain given %s; Alden asked, joins" % g, await _town("join"))
		else:
			say("grain given", g)
		say("approval", "%d of %d" % [_approval(), CompanionParty.LOYAL_THRESHOLD])
		if _approval() >= CompanionParty.LOYAL_THRESHOLD:
			break
		say("night", await _town("sleep"))
	if _approval() < CompanionParty.LOYAL_THRESHOLD:
		say("NOT LOYAL", _approval())
	say("purse", pt.purse())
	var spec := await _open_card(CID)
	say("his card", str(spec).left(700))
	await pt.close_all()
	# to the crag, by keys; Alden follows
	var home: Vector3 = v.combat_encounters._bandit_home
	var town := v.player_actor.global_position
	var out := Vector3(town.x - home.x, 0.0, town.z - home.z).normalized()
	say("walks towards the crag", await pt.go(home + out * 38.0, 2.0))
	await pt.idle(4.0)
	say("F5 before the crag", await pt.save_key())
	var died := false
	for t in int(arg("tries", "4")):
		var n0 := pt.toasts.size()
		await pt.go(home + out * 12.0, 1.5, false)
		var a := _body()
		var t0 := Time.get_ticks_msec()
		var low := 999.0
		var downs := 0
		var was_down := false
		var hits: Array = []
		var last := ""
		while Time.get_ticks_msec() - t0 < int(arg("watch", "150")) * 1000 and is_instance_valid(v.player_actor):
			await pt.frames(1)
			a = _body()
			if a == null or a.dead or String(departed().get("status", "")) == "dead":
				died = String(departed().get("status", "")) == "dead" or (a != null and a.dead)
				break
			low = minf(low, a.hp)
			var d := a.is_down()
			if d and not was_down:
				downs += 1
			was_down = d
			var lh := str(a.last_hit) if a.last_hit is Dictionary else ""
			if lh != last:
				last = lh
				hits.append(str((a.last_hit as Dictionary).get("damage", (a.last_hit as Dictionary).get("dealt", "?"))).left(5))
			if pt.foes().filter(func(f: Dictionary) -> bool: return String(f.get("id", "")).begins_with("bandit") and bool(f.get("hostile", true))).is_empty() and Time.get_ticks_msec() - t0 > 20000:
				break
			# he keeps out of it: a step back when somebody comes for him
			var nf := pt.nearest_foe(4.0)
			if not nf.is_empty():
				await pt.walk_keys(v.player_actor.global_position + out * 6.0, 1.0, 2.0, true)
		say("try %d at the crag" % (t + 1), "Alden dead by a foe's own blow: %s; knocked down %d times, lowest health %.0f, blows on him %s; the player's health %.0f, defeats %d; foes left %s; told %s" % [died, downs, low, str(hits),
			v.player_actor.hp, int(v._defeat_seq), str(pt.foes().map(func(f: Dictionary) -> String: return "%s %s" % [f.get("name", ""), roundi(float(f.get("hp", 0)))])), toasts_since(n0).left(900)])
		if died:
			break
		say("F9", await pt.load_key())
		life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	var n1 := pt.toasts.size()
	var j0 := _written().length()
	if not died:
		await pt.go(home + out * 14.0, 1.5, false)
		say("HARNESS: the killing blow aimed by the test", await _kill_alden())
	await pt.idle(12.0)
	say("what he is told", toasts_since(n1))
	say("the roll of the departed", departed())
	say("written in the journal since", _written().substr(maxi(0, j0 - 60)).left(900))
	say("map marks", pt.markers())
	say("F5", await pt.save_key())
	await pt.go(home + out * 45.0, 2.0)
	await pt.go(town, 3.0)
	for k: String in ["J", "P"]:
		await pt.key(k)
		await pt.idle(0.8)
		say("page %s" % k, pt.screen_text(1500))
		await pt.close_all()
	# does anybody say a word about him?
	var res: Dictionary = v.ai_director.residents.by_key
	for who: String in ["marta_quillfeather", "orin_forge", "ser_aldric", "torwald_reed"]:
		if not res.has(who) or int(res[who].phase) != 0:
			continue
		await pt.go(res[who].pos, 1.4)
		pt.look_at(res[who].pos)
		await pt.idle(0.3)
		var hud := pt.hud_prompt()
		await pt.key("E")
		await pt.idle(1.2)
		var bits: Array = []
		if ValleyTalk.of(v).is_open():
			pt._collect_text(ValleyTalk.of(v).panel, bits)
		say("talk '%s'" % hud, " | ".join(bits).left(500))
		await pt.close_all()
	await at_door("after his death")
	var p0 := pt.purse()
	say("takes it", await pt.press_card("home_claim"))
	await pt.idle(1.0)
	say("after the claim", "purse %d -> %d | %s | standing at the door %s" % [p0, pt.purse(), _door_life().last_text, _homes().standing_at_door(v.local_slot, _bid())])
	await pt.close_all()
	var out_at := v.player_actor.global_position
	await at_door("as its owner")
	await pt.close_all()
	var hs := _homes().house(SITE)
	var dp := hs["door"] as Vector3
	var od := Vector3(out_at.x - dp.x, 0, out_at.z - dp.z).normalized()
	await pt.walk_keys(dp - od * 4.0, 0.5, 8.0)
	var q := v.player_actor.global_position
	say("walks in at the door by W", "ends %.1f m %s of the door line; scene '%s'" % [absf((q - dp).dot(od)), "outside" if (q - dp).dot(od) > 0.0 else "INSIDE", str((pt.j.launcher as RealmLauncher).get(&"active_scene_id"))])
	say("F5", await pt.save_key())
	say("F9", await pt.load_key())
	await at_door("after F9")
	print("[A42] errors %d %s" % [pt.trap.count, str(pt.trap.lines)])
	quit(0)
