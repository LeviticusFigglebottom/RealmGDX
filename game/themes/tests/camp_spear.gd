extends SceneTree
## The hands of a player with a spear in the second theme's camp, for test_camp_wild_e2e.gd and test_camp_wrong_e2e.gd. Not a test.
## Real key and mouse events only (themes/tests/camp_drive.gd); state is read, never moved.

const U := preload("res://people/tests/t_util.gd")
const Drive := preload("res://themes/tests/camp_drive.gd")
const Words := preload("res://themes/tests/default_words.gd")
## The default town's law, house and trades, which its data names in ways the word list does not hold.
const LAW := "(?i)\\b(watch(man|men)?'s|the watch|of the watch|watchmen|warrant|arrest|gaol|jail|bailiff|assize|magistrate|constable|guards?|tavern|innkeeper|inn|granary|church|temple|knight|lord|crown|smithy|blacksmith|iron|steel)\\b"

const WOLVES := ["wolf_alpha", "wolf_stalker", "wolf_runner"]

var u: Object
var d: Drive
var words: Object


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	pass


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


func _click_with(b: MouseButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await d.frames(2)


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


func _saw(part: String) -> bool:
	return d.seen.keys().any(func(t: String) -> bool: return t.contains(part))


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


## C held and W: the last stretch, softly. He stays down: whoever calls lets C go.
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
		await d.walk(_of(id), 24.0, 60.0)
		await _creep(func() -> Vector3: return _of(id), 7.6, 1500)
		await _aim(func() -> Vector3: return _of(id) + Vector3(0.0, 0.8, 0.0))
		_mouse(true)
		await d.frames(40)
		await _aim(func() -> Vector3: return _of(id) + Vector3(0.0, 0.8, 0.0), 0.012, 30)
		_mouse(false)
		await d.frames(40)
		d._ev(KEY_C, false)
		await d.frames(30)
		var hp := float(_enc().get_target_status(id)["hp"])
		d.note("throw %d at %s from %.1f m: it has %.0f left" % [n + 1, id, d.dist(_of(id)), hp])
		for x: String in ids:
			if not bool(_enc().get_target_status(x)["alive"]):
				return n + 1
	return -1


## A spear that lies about, by the key.
func _pick_up() -> bool:
	await d.frames(60)
	var all: Array = d.v.valley_gear.gear.heaps()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return d.dist(ValleyGear._heap_at(a)) < d.dist(ValleyGear._heap_at(b)))
	for h: Dictionary in all:
		var at := ValleyGear._heap_at(h)
		for _t in 3:
			await d.walk(at, 0.7, 40.0)
			await d.turn_to(at)
			if String(d.v.interact_target().get("id", "")).begins_with("heap:"):
				await d.tap(KEY_E)
				await d.frames(6)
				return true
		d.note("a spear at %s, he at %s: the key offers '%s'" % [at, d.at(), d.prompt()])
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
	await _click_with(MOUSE_BUTTON_MIDDLE)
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


## After one of the camp with the spear, until `until` holds: he runs after them and strikes when they are in reach.
func _strike(a: ValleyResidents.Agent, until: Callable, cap_s := 60.0) -> bool:
	var end := Time.get_ticks_msec() + int(cap_s * 1000.0)
	var held := {}
	var blows := 0
	await d.walk(a.pos, 2.4, 60.0)
	while Time.get_ticks_msec() < end and not bool(until.call()):
		var r := d.v.town_fighters().row_of(a.key)
		if r.is_empty() and a.phase == ValleyResidents.PH_INDOORS:      # behind their own door: this one got away
			break
		var lies: bool = not r.is_empty() and String(r["f"]["state"]) == "floored"
		var at: Vector3 = TownDead.middle(r["f"]) if lies else ((r["f"]["pos"] as Vector3) if not r.is_empty() else a.pos)
		var err := d._err(at)
		d._hold(KEY_LEFT, err > 0.08, held)
		d._hold(KEY_RIGHT, err < -0.08, held)
		d._hold(KEY_W, d.dist(at) > (1.3 if lies else 1.9) and absf(err) < 0.6, held)
		d._hold(KEY_SHIFT, d.dist(at) > 4.0, held)
		d._hold(KEY_S, d.dist(at) < 1.0 and not lies, held)
		if d.dist(at) < 2.4 and absf(err) < 0.25 and d.v.player_actor.fsm.state == ActionFSM.State.IDLE:
			await _click(2)
			blows += 1
		await physics_frame
		if Engine.get_physics_frames() % 10 == 0:
			d.look()
	for k: Key in held:
		d._hold(k, false, held)
	if d.v._is_any_modal_open():
		d.note("a page is open")
	d.note("%d blows at %s, now %.1f m off, %s" % [blows, a.key, d.dist(a.pos), str(d.v.town_fighters().row_of(a.key).get("f", {}).get("state", a.phase))])
	return bool(until.call())


## New Journey under the theme by keys, and the spears from the knapping stone (W1). False: it did not begin.
func _begin(tag: String) -> bool:
	u = U.new(tag)
	d = Drive.new(self)
	words = Words.new("prehistoric")
	var r := await d.new_journey("prehistoric", tag, "9")
	u.check(bool(r.ok), "W1: into the camp by keys", r)
	if not bool(r.ok):
		return false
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
	return true


## W10: nothing drawn all the while speaks of the default theme, its law or its money.
func _sweep() -> void:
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
