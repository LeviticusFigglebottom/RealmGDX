extends SceneTree
## Cloud SK magic, live from New Journey (sk_magic_journey.gd): "Freeze the river, cross it, then thaw it under your
## pursuers" (spec row G111). The river north of the town, by the staff, the spell key, the cast key and the move key.
## Seeded, said here: Elements and Mysteries at 12, the purse at 400, Frost and the Line known (learning is
## test_sk_magic_core); he is stood on the east bank (the walk there is LifeJourney's stepping); his Will is filled before
## a cast and his health kept up; the hour is ten; two outlaws are put on the field by hand some way behind him, through the
## same door the road's own encounters use (ValleyCombatEncounters.spawn_battle_fighter), once the way over is laid.
## The river is crossed on his own feet: a cast ahead, the move key held, a cast ahead.
##   RV0  New Journey; two spells written; the river before him is deep and the bridge too far to go round by
##   RV1  Frost Darts and the move key take him over, dry, on ice in the middle of the river. Fault: ice.shapes.bolt
##   RV2  the outlaws hunt him and come after him over the same ice, neither in the water. Fault: ice.foes.wade_m=-1
##   RV3  the known Flame at the ice under them: they are in the water, soaked and chilled. Fault: ice.melt.bolt=0
##   RV4  the hunt is cut off: they come out on the bank they came from, none reaches his side, and they turn for home
##        Fault: ice.foes.wade_m=9 (they walk the bed, as they did before)
##   RV5  fresh ice, a quick save standing on it, a quick load: the ice is there and he stands on it. Fault: SK_RIVER_FAULT=save
##   RV6  when its time is up it goes from under him: he swims, he limps, and he can swim ashore. Fault: ice.dunk
##   RV7  the engine said no error in all of it
## SK_MAGIC_FAULT=<path>[=<json>] plants one (sk_magic_journey.gd plant).
## Run: godot --headless --path game --script res://tests/sk/test_sk_river.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_lib.gd")

var checks := 0
var fails := 0
var v: LivingValley
var field: SpellField
var p: Variant
var slot := 0
var keep_well := false
var z := 0.0                      # the crossing goes along this line, from east to west
var east := Vector3.ZERO
var west_x := 0.0
var fw: FoeWater


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1100.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 1100 s")
		quit(2))
	process_frame.connect(func() -> void:
		if keep_well and is_instance_valid(v) and is_instance_valid(v.player_actor) and not v.player_actor.is_down():
			v.player_actor.vitals.hp = v.player_actor.vitals.max_hp)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep_well = false
	await LJ.finish(self, j)
	print("sk_river: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 8 else 0)


func here() -> Vector3:
	return v.player_actor.global_position


func _secs(s: float, each := Callable()) -> void:
	var t0 := v.combat_encounters.sim_time
	var wall := Time.get_ticks_msec()
	while v.combat_encounters.sim_time - t0 < s and Time.get_ticks_msec() - wall < int(s * 8000.0) + 5000:
		if each.is_valid():
			each.call()
		await physics_frame


## A line across the river, well off the bridge, with walkable banks and nothing on them.
func _pick() -> bool:
	var best := INF
	for zz in range(-120, -40, 2):
		var mid := -INF
		for x in range(-100, -40):
			if _deep(x + 0.5, zz + 0.5):
				mid = x + 0.5
				break
		if mid == -INF:
			continue
		var e := mid
		while fw.depth(e, zz + 0.5) > 0.0:
			e += 1.0
		var w := mid
		while fw.depth(w, zz + 0.5) > 0.0:
			w -= 1.0
		var ok := e - w < best
		for q: float in [e + 1.0, e + 3.0, e + 6.0, e + 9.0, w - 1.0, w - 3.0, w - 6.0, w - 9.0]:
			var g := v.world.ground_y_at(q, zz + 0.5)
			ok = ok and v.world.is_walkable(Vector3(q, g, zz + 0.5)) and g < v.world.water_level + 4.5 and WalkRound.nav().box_index_at(Vector2(q, zz + 0.5), 0.6) < 0
		if ok and _open_line(Vector3(e + 7.0, 0, zz + 0.5), Vector3(w - 7.0, 0, zz + 0.5)):
			best = e - w
			z = zz + 0.5
			east = LJ.ground(v, Vector3(e + 1.0, 0.0, z))
			west_x = w
	return best < INF


func _open_line(a: Vector3, b: Vector3) -> bool:
	var sp := v.get_world_3d().direct_space_state
	for off in [-0.6, 0.0, 0.6]:
		var last := Vector3.INF
		for i in range(0, 41):
			var q := a.lerp(b, i / 40.0)
			q = Vector3(q.x, maxf(v.world.ground_y_at(q.x, q.z), v.world.water_level) + 0.9, q.z + off)
			if last != Vector3.INF and not sp.intersect_ray(PhysicsRayQueryParameters3D.create(last, q, 1)).is_empty():
				return false
			last = q
	return true


## Too deep to wade, by this test's own measure (the rule itself may be the planted one).
func _deep(x: float, zz: float) -> bool:
	return fw.depth(x, zz) > 0.85


## The first open water on his line west of him.
func _open_ahead() -> float:
	var x := here().x
	while x > west_x - 1.0:
		if fw.depth(x, z) > 0.05:
			return x
		x -= 0.5
	return -INF


func _hold(action: StringName, on: bool) -> void:
	Input.parse_input_event(LJ.action_event(action, on))


## Walks west along the line on the move key until the water is open before him (or `to`), then stops.
func _walk_on(to: float) -> void:
	_hold(&"move_forward", true)
	var end := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < end and here().x > to:
		p.look_at(Vector3(here().x - 5.0, 0.0, z + (z - here().z) * 1.5))
		if _deep(here().x - 1.3, z) or _deep(here().x - 0.7, here().z):
			break
		await physics_frame
	_hold(&"move_forward", false)
	await J.frames(self, 12)


func _cast_at(spell: String, at: Vector3) -> Dictionary:
	if not await J.staff(self, v) or not await J.ready(self, v, spell):
		print("INFO no %s in his hand" % spell)
		return {}
	J.fill(v)
	await J.look(self, v, at)
	var r := await J.cast(self, v, 5000)
	await _secs(0.8)
	return r


## This machine may take minutes over what a player does in half of one: the ice that lies keeps the time it would have left.
func _fresh_ice() -> void:
	for patch: Dictionary in field.ice.patches:
		patch["left"] = maxf(float(patch["left"]), 45.0)


func _over() -> Dictionary:
	var got := {"casts": 0, "on_ice": 0, "wet": false}
	var watch := func() -> void:
		if v.player_actor.in_water:
			got.wet = true
		if field.ice.top_at(here().x, here().z) > -INF and v.player_actor.is_on_floor():
			got.on_ice += 1
	physics_frame.connect(watch)
	for _i in 9:
		if here().x <= west_x - 1.0:
			break
		_fresh_ice()
		var x := _open_ahead()
		if x > -INF and here().x - x < 6.0:
			got.casts += 1
			await _cast_at("Frost Dart", Vector3(x - clampf((x - west_x) * 0.5, 0.2, 2.4), v.world.water_level, z))
		await _walk_on(west_x - 2.5)
		if field.ice.cells().size() > 0:
			var xs: Array = field.ice.cells().keys().map(func(c: Vector2i) -> int: return c.x)
			var zs: Array = field.ice.cells().keys().map(func(c: Vector2i) -> int: return c.y)
			print("INFO ice from x %d to %d, z %d to %d; he is at %s" % [xs.min(), xs.max(), zs.min(), zs.max(), here()])
		print("INFO he stands at x %.1f of %.1f, %d m2 of ice in %d patches, water %s" % [here().x, west_x, field.ice.cells().size(), field.ice.patches.size(), v.player_actor.in_water])
	physics_frame.disconnect(watch)
	return got


func _outlaw(i: int) -> Dictionary:
	var kit: Dictionary = (WildEncounterDirector.doc().get("fighter_kits", {}) as Dictionary).get("bandit_skirmisher", {})
	var at := LJ.ground(v, Vector3(east.x + 6.0, 0.0, z + (1.0 if i == 0 else -1.0)))
	var spec := kit.duplicate()
	spec.merge({"id": "river_%d" % i, "display_name": "Outlaw", "kind": "bandit", "faction": "river", "role": &"bandit", "gear_kit": &"outlaw", "hostile": true,
		"pos": at, "patrol_points": [at], "person_seed": 900 + i, "sex": &"m", "loot_index": 0, "with_trail": false, "side": "b", "friendly": false, "brain_id": "bandit_skirmisher"}, true)
	var f := v.combat_encounters.spawn_battle_fighter(spec)
	f["aggro"] = true
	f["state"] = "chase"
	return f


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_river")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("RV0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	await J.frames(self, 10)
	J.plant()
	p = QP.new(self, "sk_river")
	p.v = v
	slot = v.local_slot
	field = SpellField.of(v)
	keep_well = true
	J.grant(v, 12, 400, ["cold"], ["wave"])
	await J.write(self, v, [["cold", "bolt"], ["cold", "wave"]])
	v.ai_director.set_hour(10.0)
	fw = v.combat_encounters.water()
	var found := _pick()
	await LJ.walk_to(self, v, east, 0.0)
	await J.frames(self, 30)
	var bridge := ValleyLandscapeBuilder.BRIDGE_CENTER
	_gate("RV0", found and fw.way(Vector2(east.x, east.z), Vector2(west_x - 2.0, z)) == Vector2.INF and v._valley_spells().spells_of(slot).size() >= 5,
		"the river before him, no way over", "at %s, %.0f m wide, the bridge %.0f m off" % [east, east.x - west_x, Vector2(east.x, east.z).distance_to(bridge)])
	if not found:
		await _end(j)
		return
	var got := await _over()
	_gate("RV1", here().x < west_x and int(got.on_ice) > 60 and not bool(got.wet) and int(got.casts) <= 5, "over the river on his own feet, on his own ice",
		"%d casts, %d ticks on ice, wet %s, he stands at %.1f (bank %.1f)" % [got.casts, got.on_ice, got.wet, here().x, west_x])
	await _pursued()
	await _loaded()
	_gate("RV7", p.trap.count == 0, "no error in all of it", "%d %s" % [p.trap.count, p.trap.lines.slice(0, 3)])
	await _end(j)


func _pursued() -> void:
	await _walk_on(west_x - 3.5)
	# As a player lying in wait does: the Flame is in the hand before they come. And the ice is made as fresh as it is after
	# a crossing in real time (five casts take this machine most of the minute the ice lasts).
	await J.staff(self, v)
	await J.ready(self, v, "Flame")
	_fresh_ice()
	var two := [_outlaw(0), _outlaw(1)]
	var saw := {"ice": {}, "water": {}}
	var mid := (east.x + west_x) * 0.5
	var end := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < end:
		for f: Dictionary in two:
			if field.ice.top_at(f.pos.x, f.pos.z) > -INF:
				saw.ice[f.id] = true
			if bool(f.get("in_water", false)):
				saw.water[f.id] = true
		if two.all(func(f: Dictionary) -> bool: return field.ice.top_at(f.pos.x, f.pos.z) > -INF and f.pos.x < mid + 3.5):
			break
		if two.any(func(f: Dictionary) -> bool: return f.pos.x < west_x + 4.0):
			break
		await physics_frame
	print("INFO they stand at %s and %s (%s, %s)" % [two[0].pos, two[1].pos, two[0].state, two[1].state])
	_gate("RV2", (saw.ice as Dictionary).size() == 2 and (saw.water as Dictionary).is_empty(), "they come after him over the ice", str(saw))
	# the known Flame, as many times as it takes to clear the river between
	await J.staff(self, v)
	var fell := {}
	field.ice.melted.connect(func(_c: Dictionary) -> void:
		for id: String in field.ice.fell:
			fell[id] = true)
	field.ice.went_in.connect(func(_e: ValleyCombatEncounters, f: Dictionary) -> void: fell[String(f.id)] = true)      # (the bolt may throw one over the edge first)
	var wet := {}
	var look := func() -> void:
		for f: Dictionary in two:
			var st := field.statuses(String(f.id))
			if bool(f.get("in_water", false)) and st.has("wet") and st.has("chilled"):
				wet[f.id] = true
	physics_frame.connect(look)
	for _i in 6:
		if field.ice.is_empty():
			break
		var near := Vector3.INF
		for f: Dictionary in two:
			if field.ice.top_at(f.pos.x, f.pos.z) > -INF and (near == Vector3.INF or f.pos.x < near.x):
				near = Vector3(f.pos.x, field.ice.top_at(f.pos.x, f.pos.z), f.pos.z)
		if near == Vector3.INF:
			for c: Vector2i in field.ice.cells():
				if near == Vector3.INF or RiverIce.mid(c).distance_to(Vector2(here().x, here().z)) < Vector2(near.x, near.z).distance_to(Vector2(here().x, here().z)):
					near = Vector3(c.x + 0.5, field.ice.cells()[c], c.y + 0.5)
		await _cast_at("Flame", near)
		print("INFO Flame at %s: %d patches left, in the water %s" % [near, field.ice.patches.size(), fell.keys()])
	_gate("RV3", fell.has("river_0") and fell.has("river_1") and wet.size() == 2, "Flame takes the ice from under them", "fell %s, soaked and chilled in the water %s" % [fell.keys(), wet.keys()])
	physics_frame.disconnect(look)
	var most := [INF]
	var quit_hunt := {}
	await _secs(26.0, func() -> void:
		for f: Dictionary in two:
			most[0] = minf(most[0], f.pos.x)
			if String(f.state) == "return" or not bool(f.aggro):
				quit_hunt[f.id] = true)
	var out := two.all(func(f: Dictionary) -> bool: return bool(f.alive) and not bool(f.get("in_water", false)) and f.pos.x > mid)
	_gate("RV4", out and most[0] > west_x + 1.0 and quit_hunt.size() == 2, "the hunt is cut off", "they stand at %.1f and %.1f (%s, %s), came no nearer than %.1f, his bank is %.1f" % [two[0].pos.x, two[1].pos.x,
		two[0].state, two[1].state, most[0], west_x])
	for f: Dictionary in two:
		v.combat_encounters.remove_battle_fighter(String(f.id))


## Back out on the ice from the west bank, with the Line.
func _loaded() -> void:
	await J.staff(self, v)
	await J.ready(self, v, "Frost Tide-line")
	var bank := LJ.ground(v, Vector3(west_x - 0.6, 0.0, z))
	await LJ.walk_to(self, v, bank, 0.0)
	J.fill(v)
	await J.look(self, v, Vector3(west_x + 7.0, v.world.water_level, z))
	await J.cast(self, v, 5000)
	await _secs(0.5)
	_hold(&"move_forward", true)
	var end := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < end and not (field.ice.top_at(here().x, here().z) > -INF and fw_deep_under()):
		p.look_at(Vector3(here().x + 5.0, 0.0, z))
		await physics_frame
	_hold(&"move_forward", false)
	await J.frames(self, 20)
	var was := field.ice.pack()
	var at := here()
	await J.press(self, &"quick_save")
	field.ice.clear()                             # (what comes back comes from the file)
	if OS.get_environment("SK_RIVER_FAULT") == "save":
		field.bridge().world_ice = []
		v.action_quick_save(true)
	await J.press(self, &"quick_load")
	await J.frames(self, 30)
	field = SpellField.of(v)
	fw = v.combat_encounters.water()
	var top := field.ice.top_at(here().x, here().z)
	_gate("RV5", was.size() == 1 and field.ice.patches.size() == 1 and field.ice.pack()[0].cells == was[0].cells and top > -INF and here().y > top - 0.1 and not v.player_actor.in_water \
		and here().distance_to(at) < 1.0, "saved on the ice, he stands on it again", "%d m2, he is at %s (was %s), the ice at %.2f" % [field.ice.cells().size(), here(), at, top])
	if field.ice.is_empty():
		_gate("RV6", false, "no ice to go")
		return
	field.ice.patches[0].left = 1.0
	v.player_actor.vitals.limp = 0.0
	await _secs(3.0)
	var swims := v.player_actor.in_water
	var limps := v.player_actor.vitals.limp
	_hold(&"move_forward", true)
	_hold(&"jump", true)
	end = Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < end and here().x > west_x - 0.8:
		p.look_at(Vector3(west_x - 6.0, 0.0, z))
		await physics_frame
	_hold(&"jump", false)
	_hold(&"move_forward", false)
	await J.frames(self, 10)
	_gate("RV6", swims and limps > 1.0 and not v.player_actor.in_water and here().x < west_x + 0.5, "it goes from under him, and he swims ashore",
		"swims %s, limp %.1f s, then at %.1f, in water %s" % [swims, limps, here().x, v.player_actor.in_water])


func fw_deep_under() -> bool:
	return v.world.query_water_y(Vector3(here().x, -3.0, here().z)) - v.world.landscape.ground_y_at(here().x, here().z) > 1.2
