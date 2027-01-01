extends "res://themes/tests/camp_spear.gd"
## The second theme outside its camp, by real key and mouse events only (themes/tests/camp_drive.gd): what a player does with an
## afternoon and a spear.
##   W1  the knapping stone lends him spears; they are in his hand and his pack under the theme's names, no smith and no metal
##   W2  he walks out to the deer hollow and finds it: told once, remembered
##   W3  the hunt: he goes softly, throws, and a stag falls; it lies there, the key cuts it up, the time passes, he carries the meat
##   W4  the wolves: he finds where they lie up, and fights them with the long spear till none is left or he is brought down; what
##       he is told of either is the theme's
##   W5  their teeth are taken; the old stones are found, and something is left there
##   W6  F5 and F9: what he killed is dead still, what he found is found, what he carries he carries
##   W7  back in the camp: Kael takes the teeth for amber, and people speak of the hunt
##   W10 the sweep: nothing drawn all the while speaks of the default theme, its law or its money
##   Planted: a camp that does not notice what falls has no stag to cut up; a word of the watch is caught by the sweep
##   godot --headless --path game --script res://themes/tests/test_camp_wild_e2e.gd   (exit = failures)

func _go() -> void:
	if not await _begin("camp_wild_e2e"):
		quit(u.finish())
		return
	var v := d.v
	# W2
	var hollow := d.spot("deer_hollow")
	await d.walk(hollow, 12.0, 120.0)
	await d.until(func() -> bool: return _flag("found:deer_hollow"), 4.0)
	u.check(_flag("found:deer_hollow") and d.seen.keys().any(func(t: String) -> bool: return t.contains("found the deer hollow")), "W2: he finds the hollow, and is told so", d.at())
	await d.at_site("deer_hollow", [])
	# W3
	ThemeQuarry.planted_deaf = true
	u.check(_quarry().candidates(d.at()).is_empty(), "planted: before anything fell there is nothing to cut up")
	ThemeQuarry.planted_deaf = false
	var stags := ["stag_hart", "stag_buck", "stag_yearling"]
	var n := await _hunt(stags, 14)
	u.check(n > 0 and _flag("felled:stag"), "W3: a stag falls to a thrown spear, the %d. throw" % n, _quarry().felled())
	var meat := _carried("smoked_meat")
	var dead := ""
	for id: String in _quarry().felled():
		dead = id
	if dead != "":
		var t0 := ThemeLife.now(v.session)
		var used := await _use_body(dead)
		u.check(used and _carried("smoked_meat") == meat + 3.0 and ThemeLife.now(v.session) - t0 >= 60, "W3: cut up by the key: three bundles, and the time it took", [_carried("smoked_meat"), ThemeLife.now(v.session) - t0])
		u.check(_quarry().candidates(_of(dead)).is_empty(), "W3: it is cut up once")
	while v.valley_gear.gear.heaps().size() > 0 and await _pick_up():
		pass
	var wolves := WOLVES
	await _wolves()
	# W5
	var took := 0
	for id: String in _quarry().felled().keys():
		if wolves.has(id) and await _use_body(id):
			took += 1
	u.check(took == 0 or _flag("took_teeth"), "W5: the teeth of %d wolves" % took)
	await d.walk(d.spot("old_stones"), 9.0, 120.0)
	await d.until(func() -> bool: return _flag("found:old_stones"), 4.0)
	await d.shut()
	var st := await d.at_site("old_stones", ["act:leave_meat"])
	u.check(_flag("found:old_stones") and _flag("fed_stones"), "W5: the old stones are found, and he leaves them something", [st, d.prompt(), d.at()])
	# W6
	var keep := [JSON.stringify(_quarry().felled()), _carried("smoked_meat"), (ThemeLife.state(v.session, 0).flags as Dictionary).size()]
	await d.tap(KEY_F5)
	await d.frames(40)
	ThemeLife.state(v.session, 0).flags.clear()
	ThemeLife.state(v.session, 0).erase("felled")
	await d.tap(KEY_F9)
	await d.until(func() -> bool: return _flag("fed_stones"), 60.0)
	await d.frames(60)
	u.check(JSON.stringify(_quarry().felled()) == keep[0] and _carried("smoked_meat") == keep[1] and (ThemeLife.state(v.session, 0).flags as Dictionary).size() >= keep[2], "W6: the save knows the dead, the meat and the places", [keep, JSON.stringify(_quarry().felled())])
	u.check(_quarry().felled().keys().all(func(i: String) -> bool: return not bool(_enc().get_target_status(i)["alive"])), "W6: and they do not stand again")
	# W7
	if took > 0:
		var k := await d.at_site("totem_ring", ["act:give_teeth"])
		u.check(bool(k.ok) and _carried("amber") == 1.0, "W7: Kael ties the teeth to the drum and gives his amber", k)
	u.check(ThemeLife.mention(v.session, 0, "maelis_coin", true) != "", "W7: people have something to say of it: %s" % ThemeLife.mention(v.session, 0, "maelis_coin", true))
	_sweep()
	quit(u.finish())


func _wolves() -> void:
	# W4
	await _draw("flint-tipped spear")
	await d.walk(d.spot("wolf_stones"), 9.0, 120.0)
	await d.until(func() -> bool: return _flag("found:wolf_stones"), 4.0)
	u.check(_flag("found:wolf_stones"), "W4: he finds where the wolves lie up", d.at())
	var f := await _fight(WOLVES)
	d.note("the fight: %s" % str(f))
	u.check(int(f["blows"]) > 0 and (bool(f["lost"]) or (f["left"] as Array).size() < 3), "W4: he fights the pack with the long spear", f)
	if bool(f["lost"]):
		await d.until(func() -> bool: return not d.v.player_actor.is_down(), 60.0)
		await d.frames(120)
		d.look()
		d.note("after the defeat at %s, hp %.0f, %s" % [d.at(), _hp(), _hand()])
	print("FIGHT %s" % str(f))
