extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N (docs/cloud/n/reach/hunt.md): the valley's own deer can be hunted. New Journey; real arrows (RangedArrowProjectile,
## the bow's own shot) at the living herds; the interact key at what lies there. Code places the hero and looses the arrow.
##   HU01 RULES    (pure) a shot through the body hits, one over the back or behind it does not; unseen it costs more
##   HU02 CLEAN    a grazing deer hit once falls; the herd is one less; E dresses it: meat in the pack, time spent, the
##                 wood's stock one less; nothing is left to dress
##   HU03 HURT     a fleeing deer hit once runs on and falls some way off, where E finds it
##   HU04 GONE     F5 and F9: the beasts killed do not stand there again; when their days are over they do
##   HU05 SMALL    three rabbits fill one measure
##   HU06 OTHERS   the rest of the herd takes fright; a songbird is no game
##   WK06 ERRORS   0 script errors
## Planted (N_HUNT_PLANT=air): the beasts are air to an arrow, as they were: HU02 must go red.
## Planted (N_HUNT_PLANT=two): BeastHunt takes the arrow too, as it did until 1 January: HU02 must go red.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_hunt_e2e.gd


func _pure() -> void:
	var foot := Vector3(10.0, 2.0, 5.0)
	var hit := ValleyHunt.sweep(Vector3(0, 2.8, 5), Vector3(20, 2.8, 5), foot, 0.42, 1.25)
	var over := ValleyHunt.sweep(Vector3(0, 4.0, 5), Vector3(20, 4.0, 5), foot, 0.42, 1.25)
	var past := ValleyHunt.sweep(Vector3(0, 2.8, 6), Vector3(20, 2.8, 6), foot, 0.42, 1.25)
	var short := ValleyHunt.sweep(Vector3(0, 2.8, 5), Vector3(8, 2.8, 5), foot, 0.42, 1.25)
	_ok("HU01", "through the body it hits, over, beside and short of it not; unseen costs most", hit > 0.4 and hit < 0.6 and over < 0.0 and past < 0.0 and short < 0.0
		and ValleyHunt.hurt(22.0, WildlifeHerds.GRAZE) > ValleyHunt.hurt(22.0, WildlifeHerds.WARY) and ValleyHunt.hurt(22.0, WildlifeHerds.WARY) > ValleyHunt.hurt(22.0, WildlifeHerds.FLEE), "%.2f %.2f %.2f %.2f" % [hit, over, past, short])


const CROSSING := 1 << 40       # from here on: a herd that only trots across the road and is let go again (WildlifeHerds.add_crossing)


## A beast of `species` with nobody near it and open ground round it.
func _beast(species: String, not_ids: Array = []) -> WildlifeHerds.Animal:
	for a: WildlifeHerds.Animal in land.hunt.herds().animals:
		if a.species == species and not (a.id in not_ids) and a.lift <= 0.0 and a.id < CROSSING and v.world.world_bounds.grow(-20.0).has_point(a.pos):
			return a
	return null


## One arrow from seven metres off, from whichever side is open. True when it struck that beast.
func _shoot(a: WildlifeHerds.Animal, state: int) -> bool:
	# The hunter is there too: with the country on, a herd lives only near somebody (WildlifeHerds._stream_cells), and a beast shot by
	# code half the land away was let go with its cell, hit or not (HU03, HU04 red on batch 7).
	var hero := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	if hero.distance_to(a.pos) > 45.0:
		await be_at(Vector3(a.pos.x + 24.0, a.y, a.pos.y), Vector3(a.pos.x, a.y, a.pos.y))
	for k in 8:
		if not land.hunt.herds().animals.has(a):
			return true
		a.state = state
		var from := Vector3(a.pos.x, a.y + 1.3, a.pos.y) + Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0)) * 7.0
		var to := Vector3(a.pos.x, a.y + float(ValleyHunt.kind(a.species)["tall"]) * 0.55, a.pos.y)
		land.hunt.last_hit = {}
		var shot := RangedArrowProjectile.new("arrow", "steel")
		v.world.add_child(shot)
		shot.launch(from, (to - from).normalized() * 58.0)
		for _i in 20:
			await physics_frame
			if int(land.hunt.last_hit.get("id", -1)) == a.id:
				return true
	return false


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


## Walks up (code) to what lies there and presses the key; the result.
func _dress(id: int) -> Dictionary:
	var pid := ValleyHunt.PREFIX + str(id)
	var at := land.place_pos(pid)
	if not at.is_finite():
		return {}
	for k in 8:
		await be_at(at + Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0)) * 1.2, at)
		if v.interact_prompt().contains("Dress the"):
			land.last_result = {}
			await _press()
			return land.last_result
	return {}


func _run() -> void:
	print("test_n_hunt_e2e: the valley's own beasts")
	_pure()
	var j := await _boot("hunt")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	var sl := v.local_slot
	if OS.get_environment("N_HUNT_PLANT") == "air":
		land.hunt.remove_from_group(RangedArrowProjectile.TARGET_GROUP)
	ValleyHunt.planted_two_hunts = OS.get_environment("N_HUNT_PLANT") == "two"
	await _frames(30)
	var w := land.hunt.herds()
	var deer := _beast("deer")
	var n0 := w.animals.size() if w != null else 0
	var fright0 := w.flee_events
	var stock0 := land.stock("hunt")
	var did := deer != null and await _shoot(deer, WildlifeHerds.GRAZE)
	await _frames(10)
	var id0 := deer.id if deer != null else 0
	var fell := land.hunt.carcasses.has(id0)
	var m0 := ValleyOrientation.visible_minute(v)
	var meat0 := land._goods(sl, &"meat_fish")
	var r := await _dress(id0)
	_ok("HU02", "a grazing deer hit once falls, and E dresses it", did and fell and not w.animals.has(deer) and int(r.get("qty", 0)) in [3, 4] and land._goods(sl, &"meat_fish") - meat0 == int(r["qty"])
		and land.stock("hunt") == stock0 - 1 and ValleyOrientation.visible_minute(v) - m0 >= 40 and not land.places.has(ValleyHunt.PREFIX + str(id0)), "%d beasts; %s" % [n0, String(r.get("line", ""))])
	_ok("HU06", "the rest of the herd is off; a songbird is no game", w.flee_events > fright0 and ValleyHunt.kind("birds").is_empty() and ValleyHunt.kind("fox").is_empty(), "%d frights" % (w.flee_events - fright0))

	var second := _beast("deer", [id0])
	var at0 := second.pos if second != null else Vector2.ZERO
	var hurt := second != null and await _shoot(second, WildlifeHerds.FLEE)
	var alive := second != null and w.animals.has(second)
	for _i in 60 * 40:
		if second == null or land.hunt.carcasses.has(second.id):
			break
		await physics_frame
		await process_frame
	var far := 0.0
	var r2 := {}
	if second != null and land.hunt.carcasses.has(second.id):
		far = second.pos.distance_to(at0)
		r2 = await _dress(second.id)
	_ok("HU03", "a deer hit on the run goes on, and falls some way off, where it is found", hurt and alive and far > 5.0 and int(r2.get("qty", 0)) >= 2, "%.0f m off; %s" % [far, String(r2.get("line", ""))])

	var ids := [str(id0), str(second.id if second != null else 0)]
	await _key(KEY_F5)
	await _frames(20)
	land.shared["culled"] = {}
	await _key(KEY_F9)
	await _frames(60)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	await _frames(40)
	w = land.hunt.herds()
	var here := w.animals.map(func(a: WildlifeHerds.Animal) -> String: return str(a.id))
	var back := ids.all(func(i: String) -> bool: return (land.shared.get("culled", {}) as Dictionary).has(i) and not here.has(i))
	for i2: String in ids:                             # code: their days are over
		if (land.shared.get("culled", {}) as Dictionary).has(i2):
			land.shared["culled"][i2] = land._day()
	var ghost := WildlifeHerds.Animal.new()            # the herd is placed again: the same beast, by its number
	ghost.id = id0
	ghost.species = "deer"
	w.animals.append(ghost)
	w.counts["deer"] = int(w.counts["deer"]) + 1
	await _frames(40)
	var again := w.animals.has(ghost) and not (land.shared.get("culled", {}) as Dictionary).has(str(id0))
	w.animals.erase(ghost)
	_ok("HU04", "killed, they do not stand there again after a load; their days over, they do", back and again, "%s of %d beasts" % [str(ids), here.size()])

	land.slots[sl]["scraps"] = 0
	var got: Array[int] = []
	var had: Array = []
	for _r in 3:
		var rabbit := _beast("rabbit", had)
		if rabbit == null:
			break
		had.append(rabbit.id)
		if await _shoot(rabbit, WildlifeHerds.GRAZE):
			await _frames(4)
			got.append(int((await _dress(rabbit.id)).get("qty", -1)))
	_ok("HU05", "three rabbits fill one measure", got == ([0, 0, 1] as Array[int]), str(got))
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_hunt_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
