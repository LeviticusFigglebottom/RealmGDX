extends SceneTree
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
##   W8  a blow at a clansman: the camp answers in its own way (no watch, no warrant, no coin), Nira takes a gift for it
##   W9  a clansman killed: the price of a life is asked, and paid
##   W10 the sweep: nothing drawn all the while speaks of the default theme, its law or its money
##   Planted: a camp that does not notice what falls has no stag to cut up; a word of the watch is caught by the sweep
##   godot --headless --path game --script res://themes/tests/test_camp_wild_e2e.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Drive := preload("res://themes/tests/camp_drive.gd")
const Words := preload("res://themes/tests/default_words.gd")
## The default town's law, house and trades, which its data names in ways the word list does not hold.
const LAW := "(?i)\\b(watch(man|men)?'s|the watch|of the watch|watchmen|warrant|arrest|gaol|jail|bailiff|assize|magistrate|constable|guards?|tavern|innkeeper|inn|granary|church|temple|knight|lord|crown|smithy|blacksmith|iron|steel)\\b"

var u: Object
var d: Drive


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _flag(f: String) -> bool:
	return ThemeLife.has(d.v.session, 0, f)


func _carried(good: String) -> float:
	return ThemeSitesLedger.of(d.v.session).carried(0, good)


func _quarry() -> ThemeQuarry:
	return (d.v.get_node(ThemeSites.NODE_NAME) as ThemeSites).quarry


func _hand() -> String:
	var it := d.v.valley_gear.gear.in_hand()
	return it.display_name if it != null else ""


func _enc() -> ValleyCombatEncounters:
	return d.v.combat_encounters


func _hp() -> float:
	return d.v.player_actor.vitals.hp


func _mouse(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = Vector2(640, 360)
	Input.parse_input_event(e)


func _click(hold := 3) -> void:
	_mouse(true)
	await d.frames(hold)
	_mouse(false)
	await d.frames(1)


## The arrow keys till the crosshair is on `to` (a function: it moves).
func _aim(to: Callable, tol := 0.02, most := 120) -> void:
	var held := {}
	for _i in most:
		var ray: Dictionary = d.v._player_aim_ray()
		var want := ((to.call() as Vector3) - (ray["origin"] as Vector3)).normalized()
		var f := (ray["forward"] as Vector3).normalized()
		var yaw := wrapf(atan2(-want.x, -want.z) - atan2(-f.x, -f.z), -PI, PI)
		var pitch := asin(clampf(want.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))
		if absf(yaw) <= tol and absf(pitch) <= tol:
			break
		d._hold(KEY_LEFT, yaw > tol, held)
		d._hold(KEY_RIGHT, yaw < -tol, held)
		d._hold(KEY_UP, pitch > tol, held)
		d._hold(KEY_DOWN, pitch < -tol, held)
		await physics_frame
	for k: Key in held:
		d._hold(k, false, held)
	await d.frames(1)


func _nearest(ids: Array) -> String:
	var best := ""
	var m := INF
	for id: String in ids:
		var b := _enc().get_target_status(id)
		if not b.is_empty() and bool(b["alive"]) and d.dist(b["pos"]) < m:
			m = d.dist(b["pos"])
			best = id
	return best


func _of(id: String) -> Vector3:
	return _enc().get_target_status(id)["pos"]


## The quick key that brings `what` to hand.
func _draw(what: String) -> bool:
	if _hand() == what:
		return true
	for c in range(1, 5):
		var it: ItemModel = d.v.valley_gear.gear.item(int(d.v.valley_gear.gear.quick(c).get("item_id", 0)))
		if it != null and it.display_name == what:
			await d.tap((KEY_0 + c) as Key)
			await d.frames(30)
			return _hand() == what
	return false


## C held and W: the last stretch, softly.
func _creep(to: Callable, stop: float, cap := 900) -> void:
	var held := {}
	d._hold(KEY_C, true, held)
	for _i in cap:
		var p: Vector3 = to.call()
		if d.dist(p) <= stop:
			break
		var err := d._err(p)
		d._hold(KEY_LEFT, err > 0.05, held)
		d._hold(KEY_RIGHT, err < -0.05, held)
		d._hold(KEY_W, absf(err) < 0.8, held)
		await physics_frame
	for k: Key in held:
		if k != KEY_C:
			d._hold(k, false, held)
	d._hold(KEY_C, false, held)


func _hunt(ids: Array, throws: int) -> int:
	for n in throws:
		if not await _draw("throwing-spear"):
			var t := d.v.interact_target()
			d.note("no throwing-spear in hand after %d throws (%s, %s)" % [n, _hand(), str(t.get("id", ""))])
			if not await _pick_up():
				return -1
			if not await _draw("throwing-spear"):
				return -1
		var id := _nearest(ids)
		await _creep(func() -> Vector3: return _of(id), 11.0)
		await _aim(func() -> Vector3: return _of(id) + Vector3(0.0, 0.8, 0.0))
		_mouse(true)
		await d.frames(40)
		await _aim(func() -> Vector3: return _of(id) + Vector3(0.0, 0.8, 0.0), 0.012, 30)
		_mouse(false)
		await d.frames(70)
		var hp := float(_enc().get_target_status(id)["hp"])
		d.note("throw %d at %s from %.1f m: it has %.0f left" % [n + 1, id, d.dist(_of(id)), hp])
		for x: String in ids:
			if not bool(_enc().get_target_status(x)["alive"]):
				return n + 1
	return -1


## A spear that lies about, by the key.
func _pick_up() -> bool:
	for h: Dictionary in d.v.valley_gear.gear.heaps():
		var at := ValleyGear._heap_at(h)
		await d.walk(at, 1.0, 60.0)
		await d.turn_to(at)
		if String(d.v.interact_target().get("id", "")).begins_with("heap:"):
			await d.tap(KEY_E)
			await d.frames(6)
			return true
	return false


func _use_body(id: String) -> bool:
	for _t in 4:
		var at := _of(id)
		await d.walk(at, 1.4, 60.0)
		await d.turn_to(at)
		if String(d.v.interact_target().get("id", "")) == ThemeQuarry.PREFIX + id:
			d.look()
			d.note("prompt: " + d.prompt())
			await d.tap(KEY_E)
			await d.frames(10)
			return true
	d.note("beside %s the key offers '%s'" % [id, d.prompt()])
	return false


## The long spear against whatever is alive of `ids`: he faces it, steps back when hurt, strikes when it is in reach.
func _fight(ids: Array, cap_s := 150.0) -> Dictionary:
	var end := Time.get_ticks_msec() + int(cap_s * 1000.0)
	var held := {}
	var blows := 0
	var lost := false
	while Time.get_ticks_msec() < end:
		var id := _nearest(ids)
		if id == "":
			break
		if d.v.player_actor.is_down():
			lost = true
			break
		var at := _of(id)
		var err := d._err(at)
		d._hold(KEY_LEFT, err > 0.08, held)
		d._hold(KEY_RIGHT, err < -0.08, held)
		d._hold(KEY_W, d.dist(at) > 2.6 and absf(err) < 0.6, held)
		if d.dist(at) < 2.9 and absf(err) < 0.3 and d.v.player_actor.fsm.state == ActionFSM.State.IDLE:
			await _click(2)
			blows += 1
		await physics_frame
		if Engine.get_physics_frames() % 20 == 0:
			d.look()
	for k: Key in held:
		d._hold(k, false, held)
	await d.frames(4)
	return {"blows": blows, "lost": lost, "left": ids.filter(func(i: String) -> bool: return bool(_enc().get_target_status(i)["alive"])), "hp": _hp()}


func _agent(keys: Array) -> ValleyResidents.Agent:
	var best: ValleyResidents.Agent = null
	for k: String in keys:
		var a: ValleyResidents.Agent = d.v.ai_director.residents.agent(k)
		if a != null and a.phase == ValleyResidents.PH_AT and (best == null or d.dist(a.pos) < d.dist(best.pos)):
			best = a
	return best


func _strike(a: ValleyResidents.Agent, until: Callable, most := 40) -> bool:
	for _i in most:
		if bool(until.call()):
			return true
		var r := d.v.town_fighters().row_of(a.key)
		var at: Vector3 = (r["f"] as Dictionary)["pos"] if not r.is_empty() else a.pos
		await d.walk(at, 1.7, 15.0)
		await d.turn_to(at, 0.1)
		await _click(2)
		await d.frames(45)
		d.look()
	return bool(until.call())


func _go() -> void:
	u = U.new("camp_wild_e2e")
	d = Drive.new(self)
	var r := await d.new_journey("prehistoric", "campwild", "9")
	u.check(bool(r.ok), "W1: into the camp by keys", r)
	if not bool(r.ok):
		quit(u.finish())
		return
	var words := Words.new("prehistoric")
	d.seen.clear()
	ThemeWording.overlaid.clear()
	var v := d.v
	# W1
	var s1 := await d.at_site("spear_stone", ["act:take_spears"])
	u.check(bool(s1.ok) and _hand() == "flint-tipped spear", "W1: spears from the knapping stone, the long one in his hand", [s1, _hand()])
	var own := v.valley_gear.gear.ledger.list_items(0).map(func(i: ItemModel) -> String: return "%s (%s)" % [i.display_name, i.maker_name])
	u.check(own.filter(func(n: String) -> bool: return n == "throwing-spear (unknown)").size() == 3, "W1: three to throw, no smith named", own)
	var again := (v.get_node(ThemeSites.NODE_NAME) as ThemeSites).card_spec("spear_stone")
	u.check((again.choices as Array).all(func(c: Dictionary) -> bool: return String(c.id) != "act:take_spears"), "W1: they are lent once", again.choices)
	await d.tap(KEY_I)
	await d.frames(12)
	d.look()
	await d.shut()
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
	# W4
	await _draw("flint-tipped spear")
	await d.walk(d.spot("wolf_stones"), 9.0, 120.0)
	await d.until(func() -> bool: return _flag("found:wolf_stones"), 4.0)
	u.check(_flag("found:wolf_stones"), "W4: he finds where the wolves lie up", d.at())
	var wolves := ["wolf_alpha", "wolf_stalker", "wolf_runner"]
	var f := await _fight(wolves)
	d.note("the fight: %s" % str(f))
	u.check(int(f["blows"]) > 0 and (bool(f["lost"]) or (f["left"] as Array).size() < 3), "W4: he fights the pack with the long spear", f)
	if bool(f["lost"]):
		await d.until(func() -> bool: return not d.v.player_actor.is_down(), 60.0)
		await d.frames(120)
		d.look()
		d.note("after the defeat at %s, hp %.0f, %s" % [d.at(), _hp(), _hand()])
	print("FIGHT %s" % str(f))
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
	await _home(words, took)


func _home(words: Object, took: int) -> void:
	var v := d.v
	# W7
	if took > 0:
		var k := await d.at_site("totem_ring", ["act:give_teeth"])
		u.check(bool(k.ok) and _carried("amber") == 1.0, "W7: Kael ties the teeth to the drum and gives his amber", k)
	var about := ["ser_aldric", "odile_vane", "rowan_ash", "garren_pike", "harl_tenpenny", "maelis_coin", "vela_loom", "torwald_reed", "lyra_fenwick", "dain_copper", "orin_forge"]
	u.check(ThemeLife.mention(v.session, 0, "maelis_coin", true) != "", "W7: people have something to say of it: %s" % ThemeLife.mention(v.session, 0, "maelis_coin", true))
	# W8
	var a := _agent(about)
	if a == null:
		await d.at_site("long_hearth", ["sleep"])
		await d.frames(60)
		a = _agent(about)
	u.check(a != null, "W8: somebody is about")
	if a != null:
		await _draw("flint-tipped spear")
		var hit := await _strike(a, func() -> bool: return _flag("struck_one"), 8)
		await d.until(func() -> bool: return d.seen.keys().any(func(t: String) -> bool: return t.contains("The talk at the fire has stopped")), 4.0)
		u.check(hit and d.seen.keys().any(func(t: String) -> bool: return t.contains("The talk at the fire has stopped")), "W8: a blow at %s, and the camp answers in its own words" % a.speaker)
		d.note("goal: %s" % v.hud.goal_text())
		# W9
		var killed := await _strike(a, func() -> bool: return _flag("killed_one"), 40)
		u.check(killed and v.hud.goal_text().contains("Four hides"), "W9: %s dies of it, and the goal line says what is asked" % a.speaker, [v.hud.goal_text(), v.town_fighters().dead.fallen()])
		await d.frames(120)
		d.look()
		if killed:
			var hides := _carried("mammoth_hide")
			var p := await d.at_site("bone_lodge", ["act:blood_price"])
			u.check(bool(p.ok) and _flag("blood_paid") and not _flag("killed_one") and _carried("mammoth_hide") == hides - 4.0, "W9: the hides are laid before the lodge", [p, hides, _carried("mammoth_hide")])
	# the night after, and the morning
	await d.at_site("long_hearth", ["dusk"])
	await d.at_site("long_hearth", ["sleep"])
	await d.frames(120)
	d.look()
	if a != null:
		u.check(d.v.town_fighters().dead.fallen().is_empty(), "W9: by morning the dead has been taken up", d.v.town_fighters().dead.fallen())
	# W10
	var law := RegEx.create_from_string(LAW)
	var bad := {}
	for t: String in d.seen:
		var f: Array = words.found_in(t)
		var m := law.search(t)
		if m != null:
			f.append(m.get_string())
		if not f.is_empty():
			bad[t.left(160)] = [f, String(d.seen[t]).left(90)]
	u.check(bad.is_empty(), "W10: %d different texts drawn, none speaks of the default theme, its law or its money" % d.seen.size(), bad)
	u.check(law.search("Enough! In the name of the watch!") != null, "planted: a word of the watch is caught")
	if OS.get_environment("CAMP_DUMP") != "":
		for t: String in d.seen:
			print("SEEN ", t.replace("\n", " / "), "   <", String(d.seen[t]).replace("\n", " / ").left(120), ">")
	print("%d key presses" % d.keys)
	quit(u.finish())
