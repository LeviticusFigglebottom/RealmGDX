extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N, V118 (docs/cloud/n/reach/home_inside.md): his homestead is a house one lives in. New Journey, Needs: full; the
## plot, the plan, the builders and the furniture by keys and card buttons (coin, the stuff on site and the spouse are
## given by code: other tests earn and court them); then in at the door by E.
##   HI01 DOOR     on the step the HUD says "Go in"; shut, the door stops a walker; E leads him in, the door falls shut
##   HI02 CARD     two strides off the step the old card answers as before, with "Go in" its first row
##   HI03 ROOMS    every slot of the plan has its place, reached on foot (held movement key) from the door; an empty one is
##                 pegged out, E there says what could stand in it and opens the card that sells it
##   HI04 CHEST    a good, coin and a thing go in and come out by its rows: the pack, the ledger and the purse agree
##   HI05 HEARTH   wet and cold are gone after half an hour by it; a cooked supper takes a measure and the hunger
##   HI06 FAMILY   the spouse stands within at the hours the schedule keeps them in, and is spoken to by E; so is the child;
##                 at an hour they are out, nobody stands there
##   HI07 SAVE     F5 inside, some change, F9: he is inside at the same place, the furniture and the chest as they were
##                 (not a coin or a measure more or less)
##   HI12 AGAIN    F5 in the house, the title, Continue: he, the furniture, the chest and the child as they were
##   HI11 SET      a piece is set in the house's second place for it by E there, and stands there, solid
##   HI08 BED      by night E at the bed sleeps till first light, and he wakes in his house
##   HI09 OUT      E at the door leaves him before it, on the ground, and the family is behind the door again
##   HI10 DRY      under his roof no rain wets him
##   WK06 ERRORS   0 script errors
## Planted (N_INSIDE_PLANT=..., several with commas): box (the finished house one solid block again: HI01, HI03 red), nohold (the spouse is
## left to the schedule: HI06 red), nochest (what goes in the chest is not kept in the ledger: HI04 or HI07 red),
## twochest (the chest lies outside the save: what was moved after F5 stays moved: HI07 red), unset (the save forgets where
## he set his furniture: HI07 red), stay (E at the door inside does nothing: HI09 red),
## firewithin (the fire outside answers him at his own door, as it did: HI09 red).
## With a plant N_INSIDE_FAST=1 may stand for the nights of building (the sim's own deliveries): the plants are about the house.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_home_inside_e2e.gd

var hs: ValleyHomestead = null
var hi: ValleyHouseInside = null
var sl := 0
var launcher: RealmLauncher = null


func _plant(p: String) -> bool:
	return p in OS.get_environment("N_INSIDE_PLANT").split(",", false)


func _bind() -> void:
	hs = ValleyHomestead.of(v)
	hi = ValleyHouseInside.of(v)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	sl = v.local_slot
	ValleyHamlet.planted = "fire_within" if _plant("firewithin") else ""


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


func words() -> String:
	return v.hud.prompt_text() if v.hud != null else ""


func _until(f: Callable, frames: int) -> bool:
	for _i in frames:
		if bool(f.call()):
			return true
		await _frames(1)
	return bool(f.call())


## Walks by the held forward key, the view turned to each point in turn. True when he got there.
func walk(to: Vector3, near := 0.45, most := 420) -> bool:
	var a := v.player_actor
	var ok := false
	Input.parse_input_event(LJ.action_event(&"move_forward", true))
	for _i in most:
		var d := Vector2(to.x - a.global_position.x, to.z - a.global_position.z)
		if d.length() < near and absf(to.y - a.global_position.y) < 0.9:
			ok = true
			break
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
		await physics_frame
	Input.parse_input_event(LJ.action_event(&"move_forward", false))
	await _frames(4)
	return ok


## Set down in the house's own hall (code), facing `to`.
func at_place(k: String) -> void:
	var p := hi.place_at(k)
	v.player_actor.global_position = (p["use"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	v.player_actor.velocity = Vector3.ZERO
	face(p["at"])
	await _frames(8)


func face(to: Vector3) -> void:
	var a := v.player_actor
	a.face_yaw = atan2(to.x - a.global_position.x, to.z - a.global_position.z)
	v.player_ctrl.cam_yaw = wrapf(a.face_yaw + PI, -PI, PI)


func table_card() -> bool:
	var t: Vector3 = hs.sites[hs.site_of(sl)]["table"]
	await be_at(t + Vector3(0.0, 0.0, 1.4), t)
	await _press()
	return hs.card_open()


func hs_pick(id: String) -> void:
	hs._card.choice_selected.emit(id)
	await _frames(2)


func hi_pick(id: String) -> bool:
	if not hi.rows().any(func(r: Dictionary) -> bool: return String(r["id"]) == id and bool(r["enabled"])):
		return false
	hi._card.choice_selected.emit(id)
	await _frames(2)
	return true


func coin(n_cp: int) -> void:
	v.session.surfaces.credit_coin(sl, n_cp)
	v.session.purse.reconcile(sl)


func front(m: float) -> Vector3:
	var dw := ValleyHouseInside.doorway(hi.geo())
	var p: Vector3 = (dw["at"] as Vector3) + (dw["out"] as Vector3) * m
	return Vector3(p.x, v.world.terrain_y_at(p.x, p.z), p.z)


func door_at() -> Vector3:
	return ValleyHouseInside.doorway(hi.geo())["at"]


func build_house(plan: String) -> bool:
	coin(4000)
	if not await table_card():
		return false
	await hs_pick("buy_plot")
	await hs_pick("plan:" + plan)
	await hs_pick("leave")
	if OS.get_environment("N_INSIDE_FAST") != "":          # for the plants: the four stages built by the sim's own op
		for stg in ValleyHomestead.stage_count(plan):
			v.session.livelihoods.homesteads.deliver_materials(sl, ValleyHomestead.HOME_ID, ValleyHomestead.stage_bill(plan, stg))
		hs._refresh_house(sl)
		await _frames(4)
		return hs.phase(sl) == "home"
	for stg in ValleyHomestead.stage_count(plan):
		for g: String in hs.missing(sl).keys():
			hs._add_pile(sl, g, int(hs.missing(sl)[g]))      # code: the carter has been
		if not await table_card():
			return false
		await hs_pick("hire")
		await hs_pick("leave")
		for _d in ValleyHomestead.stage_days(plan, stg):
			var d0 := hs.days_seen
			var guard := 0
			while hs.days_seen == d0 and guard < 4:
				guard += 1
				ValleyRest.of(v).wait(maxi(60, int((float(ValleyOrientation.SLEEP_FROM_HOUR) + 1.0 - hour()) * 60.0)) if hour() > 5.0 and hour() < float(ValleyOrientation.SLEEP_FROM_HOUR) else 1)
				await _frames(2)
				if await table_card():
					await hs_pick("camp")
				if hs.card_open():
					await hs_pick("leave")
				await _frames(4)
	return hs.phase(sl) == "home"


func _run() -> void:
	print("test_n_home_inside_e2e: a house one lives in%s" % (" [PLANT %s]" % OS.get_environment("N_INSIDE_PLANT") if OS.get_environment("N_INSIDE_PLANT") != "" else ""))
	launcher = (await _boot("inside"))["launcher"]
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	_bind()
	var plan := OS.get_environment("N_INSIDE_PLAN")
	plan = plan if plan != "" else "plot_shopfront"
	var built := await build_house(plan)
	_ok("BOOT", "the plot is bought, the %s built by the table's card" % plan, built, "%s stage %d %s" % [hs.phase(sl), hs.stage(sl), hs.last_toast])
	if not built:
		quit(1)
		return
	hs.finish_house(sl)
	await _frames(4)
	if _plant("box"):
		var cs := hs.get_node("HomesteadWalls_%d" % sl).get_child(0) as CollisionShape3D
		var bx := BoxShape3D.new()
		var rb := ValleyHouseInside.roof_box(v)
		bx.size = rb.size
		cs.shape = bx
		cs.global_position = rb.get_center()
	await _door()
	await _rooms()
	await _set_places()
	await _chest()
	await _hearth()
	await _people()
	await _save()
	await _bed()
	await _continue()
	await _out()
	_ok("WK06", "0 script errors", trap.count == 0, str(trap.lines))
	print("N_HOME_INSIDE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


func _door() -> void:
	await be_at(front(1.5), door_at())
	_ok("HI02", "two strides off the step the words are the card's", words().ends_with(ValleyHomestead.word("prompt_door")), words())
	await _press()
	var ids: Array = hs.door_choices(sl).map(func(r: Dictionary) -> String: return String(r["id"]))
	_ok("HI02", "the old card answers: go in, sleep, furnish", hs.card_open() and hs._card_kind == "door" and ids[0] == "go_in" and ids.has("sleep") and ids.has("furnish:bed"), str(ids))
	await hs_pick("leave")
	await be_at(front(1.0), door_at())
	await walk(front(-1.2), 0.2, 90)
	_ok("HI01", "the shut door stops a walker", not hi.is_in, "door open %s at %s" % [str(hi.door_open), str(ValleyHouseInside.at_doorway(ValleyHouseInside.doorway(hi.geo()), v.player_actor.global_position))])
	await be_at(front(0.9), door_at())
	_ok("HI01", "on the step the HUD says Go in", words() == "[@interact] " + ValleyHomestead.word("go_in"), words())
	await _press()
	var walked := await _until(func() -> bool: return hi.is_in and not hi.going(), 200)
	await _frames(20)
	var floor_y: float = door_at().y
	_ok("HI01", "from the ground to the sill no step is higher than he climbs", _climb() <= 0.26, "%.2f m" % _climb())
	_ok("HI01", "E leads him in: he stands on his own floor", walked and v.player_actor.is_on_floor() and absf(v.player_actor.global_position.y - floor_y) < 0.12 and hi.is_in,
		"in %s floor %s y %.2f of %.2f at %s" % [str(hi.is_in), str(v.player_actor.is_on_floor()), v.player_actor.global_position.y, floor_y, str(ValleyHouseInside.at_doorway(ValleyHouseInside.doorway(hi.geo()), v.player_actor.global_position))])


## The highest single step on the straight way from the ground to the sill (solid faces, by rays).
func _climb() -> float:
	var last := v.world.terrain_y_at(front(2.4).x, front(2.4).z)
	var most := 0.0
	for i in range(48, -1, -1):
		var p := front(float(i) * 0.05)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, door_at().y + 0.6, p.z), Vector3(p.x, door_at().y - 2.0, p.z), 1)
		q.exclude = [v.player_actor.get_rid()]
		var hit := v.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			most = maxf(most, (hit["position"] as Vector3).y - last)
			last = (hit["position"] as Vector3).y
	return most


## Every place of the plan by foot: a way over the hall's walkable cells, walked with the held key.
func _rooms() -> void:
	var slots: Array = (hs.home(sl)["furnishings"] as Dictionary).keys()
	var lost: Array = slots.filter(func(k: String) -> bool: return hi.place_state(k) != "pegs")
	_ok("HI03", "every slot of the plan has its place, pegged out while empty", lost.is_empty() and slots.size() >= 4, "%s without %s" % [str(slots), str(lost)])
	await at_place("bed")
	var said_so := words()
	await _press()
	_ok("HI03", "an empty place says what could stand there, and E opens the card that sells it", said_so.contains(ValleyHomestead.word("straw_bed")) and hs.card_open() and hs._card_kind == "door", said_so)
	for k: String in slots:
		if hs.card_open():
			await hs_pick("furnish:" + k)
	await hs_pick("leave")
	await _frames(6)
	_ok("HI03", "what he buys stands in its place", slots.all(func(k: String) -> bool: return hi.place_state(k) == "piece"), str(slots.map(func(k: String) -> String: return hi.place_state(k))))
	var missed: Array[String] = []
	for k: String in slots:
		await inside_again()
		var way := path_to(k)
		var got := not way.is_empty()
		for p: Vector3 in way:
			got = got and await walk(p, 0.22 if p != way[-1] else 0.5)
			if not got:
				break
		face(hi.place_at(k)["at"])
		await _frames(4)
		var want := hi.words_for(k)
		if not got or (want != "" and words() != "[@interact] " + want):
			missed.append("%s (way %d, walked %s, HUD '%s', at %s of %s)" % [k, way.size(), str(got), words(), str(v.player_actor.global_position.round()), str((hi.place_at(k)["use"] as Vector3).round())])
	_ok("HI03", "each place is walked to from the door by the movement key, and has its own words", missed.is_empty(), str(missed))


func inside_again() -> void:
	v.player_actor.global_position = front(-1.15) * Vector3(1, 0, 1) + Vector3(0.0, door_at().y + 0.05, 0.0)
	await _frames(4)


## A way for the capsule through the house's voxels, from the door to where the place is used: cells he can stand on, a
## step of 4 at most (stairs too), read off the voxels and the pieces.
func path_to(k: String, other := false) -> Array[Vector3]:
	var g := hi.geo()
	var c: CottageBuilder = g["c"]
	var vol: VoxelVolume = (g["pf"] as Dictionary)["vol"]
	var solid := {}
	for key: String in ((g["home"] as Dictionary)["slots"] as Dictionary):
		if key == "hearth":
			continue
		var rec := hi._place_rec(g, key)
		var pv: VoxelVolume = rec["vol"]
		var lo: Vector3i = rec["lo"]
		for z in pv.get_size().z:
			for x in pv.get_size().x:
				for y in range(1, mini(26, pv.get_size().y)):
					if pv.get_voxel(x, y, z) != 0:
						solid[Vector3i(lo.x + x, lo.y / 32, lo.z + z)] = true
	var stand := func(x: int, y0: int, z: int) -> int:      # the height he stands at there, from y0; -1: none
		for y: int in [y0, y0 + 1, y0 + 2, y0 + 3, y0 + 4, y0 - 1, y0 - 2, y0 - 3, y0 - 4]:
			if vol.get_voxel(x, y - 1, z) != 0 and vol.get_voxel(x, y, z) == 0:
				for u in range(y + 4, y + 28):
					if vol.get_voxel(x, u, z) != 0:
						return -1
				return y
		return -1
	var free := func(x: int, y: int, z: int) -> bool:
		for d: Vector2i in [Vector2i(0, 0), Vector2i(5, 0), Vector2i(-5, 0), Vector2i(0, 5), Vector2i(0, -5), Vector2i(4, 4), Vector2i(-4, 4), Vector2i(4, -4), Vector2i(-4, -4)]:
			if solid.has(Vector3i(x + d.x, (y + 2) / 32, z + d.y)):
				return false
			for u in range(y + 9, y + 26, 2):      # (lower than that it may be the next treads of a stair)
				if vol.get_voxel(x + d.x, u, z + d.y) != 0:
					return false
		return true
	var s := ValleyHouseInside.to_vox(g, v.player_actor.global_position)
	var goal: Vector3i = hi._place_rec(g, k, other)["use"]
	var start := Vector3i(floori(s.x), c.y0 + 7, floori(s.z))
	var from := {start: start}
	var q: Array[Vector3i] = [start]
	var hit := Vector3i(-1, -1, -1)
	var i := 0
	while i < q.size() and i < 60000:
		var p := q[i]
		i += 1
		if Vector2(p.x - goal.x, p.z - goal.z).length() < 6.0 and absi(p.y - goal.y) <= 2:
			hit = p
			break
		for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var y: int = stand.call(p.x + d.x, p.y, p.z + d.y)
			if y < 0:
				continue
			var nx := Vector3i(p.x + d.x, y, p.z + d.y)
			if from.has(nx) or not bool(free.call(nx.x, nx.y, nx.z)):
				continue
			from[nx] = p
			q.append(nx)
	if hit.x < 0:
		return []
	var back: Array[Vector3] = []
	var cells := 0
	while hit != start:
		if cells % 3 == 0:
			back.push_front(ValleyHouseInside.to_world(g, Vector3(hit) + Vector3(0.5, 0.0, 0.5)))
		cells += 1
		hit = from[hit]
	return back


## Where the pieces stand in the world: their nodes, and whether something solid is there.
func stands() -> Dictionary:
	var out := {}
	for k: String in hi._pieces:
		var n3 := (hi._pieces[k] as Dictionary)["node"] as Node3D
		out[k] = [n3.global_position.snappedf(0.01), n3.has_node("Body")]
	return out


func solid_at(at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 1.4, 0.0), at + Vector3(0.0, 0.1, 0.0), 1)
	q.exclude = [v.player_actor.get_rid()]
	return not v.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## The bed and the chest set in their second places, walked to by the movement key.
func _set_places() -> void:
	var can: Array = (hs.home(sl)["furnishings"] as Dictionary).keys().filter(func(k: String) -> bool: return not hi.place_at(k, true).is_empty())
	_ok("HI11", "the house has a second place for some of his furniture", can.has("bed") or can.has("chest"), str(can))
	for k: String in can:
		await inside_again()
		var way := path_to(k, true)
		var got := not way.is_empty()
		for p: Vector3 in way:
			got = got and await walk(p, 0.22 if p != way[-1] else 0.5)
			if not got:
				break
		var old: Vector3 = hi.place_at(k)["at"]
		var new_at: Vector3 = hi.place_at(k, true)["at"]
		face(new_at)
		await _frames(4)
		var said := words()
		await _press()
		await _frames(6)
		_ok("HI11", "the %s is set in its other place by E there" % k, got and said == "[@interact] " + ValleyHomestead.word("set_here", {"item": ValleyHomestead.word(k)}) and old.distance_to(new_at) > 0.6
			and (hi.place_at(k)["at"] as Vector3).distance_to(new_at) < 0.01 and solid_at(new_at) and not solid_at(old),
			"way %d walked %s, HUD '%s', %s -> %s (there %s, left %s)" % [way.size(), str(got), said, str(old), str(new_at), str(solid_at(new_at)), str(solid_at(old))])
		if hs.card_open():
			await hs_pick("leave")
	# with everything in its second place each is still walked to and used
	var missed: Array[String] = []
	for k: String in (hs.home(sl)["furnishings"] as Dictionary).keys():
		await inside_again()
		if path_to(k).is_empty():
			missed.append(k)
	_ok("HI11", "and all is still reached from the door", missed.is_empty(), str(missed))


func _chest() -> void:
	var led := hi._ledger()
	v.session.surfaces.credit_goods(sl, &"grain", 3)
	v.session.purse.reconcile(sl)
	var items: Array = led.list_items(sl).filter(func(it: ItemModel) -> bool:
		return not led.is_away(sl, it.item_id) and not it.item_id in (led.slot_state(sl).get("equipment", {}) as Dictionary).values())
	if items.is_empty():
		v.valley_gear.gear.unequip_all() if v.valley_gear.gear.has_method(&"unequip_all") else null
	await at_place("chest")
	await _press()
	_ok("HI04", "E opens the chest", hi.card_open() and hi._card_kind == "chest", words())
	var g0 := int(v.session.surfaces.goods_of(sl, &"grain"))
	var p0 := purse()
	await chest_row("put:grain")
	await chest_row("put:grain")
	await chest_row("put:" + PropertyDeeds.STASH_COIN_ID)
	var thing := -1
	if not items.is_empty():
		thing = (items[0] as ItemModel).item_id
		await chest_row("put_item:%d" % thing)
	var lies := hi.chest_goods(sl)
	var step := ValleyHomes.num("stash_step", 10)
	_ok("HI04", "two measures, coin and a thing go in: out of the pack and the purse, into the ledger's chest",
		int(v.session.surfaces.goods_of(sl, &"grain")) == g0 - 2 and int(lies.get("grain", 0)) == 2 and purse() == p0 - step and int(lies.get(PropertyDeeds.STASH_COIN_ID, 0)) == step
			and (thing < 0 or hi.chest_items(sl).any(func(it: ItemModel) -> bool: return it.item_id == thing)),
		"grain %d -> %d, purse %d -> %d, chest %s, thing %d of %s" % [g0, v.session.surfaces.goods_of(sl, &"grain"), p0, purse(), str(lies), thing, str(hi.chest_items(sl).size())])
	await chest_row("take:grain")
	_ok("HI04", "one comes out again", int(v.session.surfaces.goods_of(sl, &"grain")) == g0 - 1 and int(hi.chest_goods(sl).get("grain", 0)) == 1)
	await hi_pick("leave")
	if _plant("nochest"):
		led.take_goods(sl, "grain", 1, hi.chest_id(sl))


## A row of the chest, whatever page it lies on.
func chest_row(id: String) -> bool:
	for _i in 12:
		if await hi_pick(id):
			return true
		if not await hi_pick("more"):
			return false
	return false


func _hearth() -> void:
	var st: Dictionary = v.session.needs.ensure_slot(sl)
	st["wetness"] = 0.8
	st["cold"] = 0.6
	await at_place("hearth")
	await _press()
	_ok("HI05", "E sits him down at the hearth", hi.card_open() and hi._card_kind == "hearth", words())
	var h0 := hour()
	await hi_pick("warm")
	_ok("HI05", "half an hour by it: dry and warm", float(v.session.needs.ensure_slot(sl)["wetness"]) < 0.02 and float(v.session.needs.ensure_slot(sl)["cold"]) < 0.02 and fposmod(hour() - h0, 24.0) > 0.4,
		"%.1f -> %.1f h, wet %.2f" % [h0, hour(), float(v.session.needs.ensure_slot(sl)["wetness"])])
	v.session.livelihoods.needs_disease.ensure_slot(sl)["hunger"] = 60.0      # code: a long day
	var g0 := int(v.session.surfaces.goods_of(sl, &"grain"))
	var hu := need("hunger")
	var cooked := await hi_pick("cook:grain")
	_ok("HI05", "a pot of porridge takes a measure of grain and the hunger", cooked and int(v.session.surfaces.goods_of(sl, &"grain")) == g0 - 1 and need("hunger") < hu - 20.0, "hunger %.0f -> %.0f, %s" % [hu, need("hunger"), str(hi.last_result)])
	await hi_pick("leave")
	# rain over the roof
	v.session.weather_sim.weather_state = "storm"
	v.session.weather_sim.precipitation_bps = 10000
	v.session.needs.ensure_slot(sl)["wetness"] = 0.0
	await _frames(200)
	var dry := float(v.session.needs.ensure_slot(sl)["wetness"])
	_ok("HI10", "a storm outside, and he stays dry", dry < 0.01 and float(n._env(sl, 1.0)["rain"]) == 0.0 and bool(n._env(sl, 1.0)["near_hearth"]), "wet %.3f" % dry)


## A spouse of the town's people and a child (code: the sim's own ops, as the wedding and the birth give them).
func _people() -> void:
	var vf := ValleyFamily.of(v)
	var w := ValleyWeave.of(v)
	var r := hi._residents()
	var npc := 0
	var ag: ValleyResidents.Agent = null
	for key: String in ["elspeth_marsh", "tessa_road", "rowan_ash", "marta_quillfeather"]:
		ag = r.agent(key)
		npc = v.session.deeds.person_by_key(key) if ag != null else 0
		if npc != 0:
			break
	if npc == 0:
		for a: ValleyResidents.Agent in r.agents:
			npc = v.session.deeds.person_by_key(a.key)
			ag = a
			if npc != 0 and a.age == "adult":
				break
	var live := vf._live_state(sl)
	live["spouse"] = {"npc_id": npc, "name": ag.speaker, "key": ag.key, "wed_day": vf.day(), "approval": 90}
	(live["children"] as Array).append({"heir_id": "heir_t1", "given_name": "Wren", "surname": String(live.get("surname", "Vale")), "born_day": vf.day() - 5, "traits": {}, "skill_bonuses": {}})
	((live["children"] as Array)[-1] as Dictionary)["person"] = vf._add_child_person(sl, (live["children"] as Array)[-1])
	await _frames(60)
	_ok("HI06", "%s lives in the house" % ag.speaker, vf.spouse_home(sl) == w.lot_id(sl), vf.spouse_home(sl))
	# to an hour the schedule has them out, then to one it has them in (in this order: the talk below wants them in)
	var met := {"out": false, "in": false}
	var seen_out := ""
	var seen_in := ""
	for _i in 30:
		await _frames(50)
		var indoors := bool(ag.act.get("indoors", false))
		if not indoors and not met["out"]:
			met["out"] = true
			seen_out = "%.1f h %s within %s" % [hour(), ag.activity, str(hi.within.keys())]
			_ok("HI06", "at an hour they are about, nobody stands in the hall", hi.within.is_empty() and not ValleyHouseInside.in_house(hi.geo(), ag.pos), seen_out)
		if indoors and met["out"] and hi.is_in and (hi.within.has(ag.key) or _plant("nohold")):
			if _plant("nohold"):
				hi._release(r, ag.key)
			met["in"] = true
			seen_in = "%.1f h %s at %s" % [hour(), ag.activity, str(ag.pos)]
		if met["in"] and met["out"]:
			break
		ValleyRest.of(v).wait(60)
	_ok("HI06", "at an hour they are home, they stand in the hall", met["in"] and hi.within.has(ag.key) and ValleyHouseInside.in_house(hi.geo(), ag.pos) and absf(ag.pos.y - v.player_actor.global_position.y) < 3.2, "%s | %s" % [seen_in, seen_out])
	var talk := ValleyTalk.of(v)
	await beside(ag.pos)
	var said_words := words()
	await _press()
	_ok("HI06", "E speaks with them, by the town's own talk", said_words.contains(ag.speaker) and talk.is_open() and talk.talking == npc and _has_row(talk.last_response, "family:household"), "%s | %s" % [said_words, str(talk.last_response).left(200)])
	talk.close()
	await _frames(10)
	_ok("HI06", "and when the talk ends they stay", hi.within.has(ag.key) and ValleyHouseInside.in_house(hi.geo(), ag.pos))
	_ok("HI06", "the child is at home too", hi.children_within.size() == 1, str(hi.children_within))
	if hi.children_within.size() == 1:
		await beside(hi.children_within[0]["pos"])
		said_words = words()
		await _press()
		_ok("HI06", "and is spoken to by E", said_words.contains("Wren") and talk.is_open() and talk.talking == int(hi.children_within[0]["person"]), said_words)
		talk.close()
		await _frames(6)


func _has_row(resp: Dictionary, id: String) -> bool:
	return ValleyFamily.has_menu_row(resp, id)


func beside(p: Vector3) -> void:
	var a := v.player_actor
	for k in 16:
		var at := p + Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0)) * 0.95
		if not ValleyHouseInside.in_house(hi.geo(), at + Vector3(0, 0.1, 0)):
			continue
		a.global_position = at + Vector3(0.0, 0.05, 0.0)
		a.velocity = Vector3.ZERO
		face(p)
		await _frames(8)
		if words().contains("Talk to"):
			return


func _save() -> void:
	await at_place("chest")
	var at := v.player_actor.global_position
	var furn: Dictionary = (hs.home(sl)["furnishings"] as Dictionary).duplicate()
	var lies := hi.chest_goods(sl).duplicate()
	if _plant("nochest"):
		lies["grain"] = 1
	var things := hi.chest_items(sl).size()
	var stood := stands()
	var p0 := purse()
	var g0 := int(v.session.surfaces.goods_of(sl, &"grain"))
	await _key(KEY_F5)
	await _frames(20)
	await _press()
	var moved := await chest_row("take:" + PropertyDeeds.STASH_COIN_ID)
	moved = await chest_row("put:grain") and moved
	await hi_pick("leave")
	_ok("HI07", "after F5 he moves coin and grain", moved and purse() != p0 and int(hi.chest_goods(sl).get("grain", 0)) != int(lies.get("grain", 0)), str(hi.chest_goods(sl)))
	var after := hi.chest_goods(sl).duplicate()
	for k: String in stood:
		hs.set_place(sl, k, 1 - hs.place_of(sl, k))
	(hs.home(sl)["furnishings"] as Dictionary)["bed"] = ""
	var a := v.player_actor
	a.global_position = front(3.0)
	await _frames(20)
	await _key(KEY_F9)
	await _frames(90)
	_bind()
	if _plant("twochest"):
		_lay(after)
	if _plant("unset"):
		(hs.state[sl] as Dictionary).erase("places")
		await _frames(4)
	var now := v.player_actor.global_position
	_ok("HI07", "F9 finds him in his house, where he stood", hi.is_in and now.distance_to(at) < 0.25 and v.player_actor.is_on_floor(), "%s -> %s in %s, toast %s" % [str(at), str(now), str(hi.is_in), hs.last_toast])
	_ok("HI07", "every piece in its place", hs.home(sl)["furnishings"] == furn and furn.keys().all(func(k: String) -> bool: return hi.place_state(k) == "piece"), str(hs.home(sl)["furnishings"]))
	_ok("HI07", "and stands where he had set it, in the room itself", stands() == stood and hs.state[sl].has("places"), "%s of %s" % [str(stands()), str(stood)])
	_ok("HI07", "no coin and no measure lost or doubled", purse() == p0 and int(v.session.surfaces.goods_of(sl, &"grain")) == g0
		and int(hi.chest_goods(sl).get(PropertyDeeds.STASH_COIN_ID, 0)) + purse() == int(lies.get(PropertyDeeds.STASH_COIN_ID, 0)) + p0
		and int(hi.chest_goods(sl).get("grain", 0)) + int(v.session.surfaces.goods_of(sl, &"grain")) == int(lies.get("grain", 0)) + g0, "purse %d of %d, grain %d of %d, chest %s" % [purse(), p0, v.session.surfaces.goods_of(sl, &"grain"), g0, str(hi.chest_goods(sl))])
	_ok("HI07", "the chest holds what it held", hi.chest_goods(sl) == lies and hi.chest_items(sl).size() == things, "%s of %s, things %d of %d" % [str(hi.chest_goods(sl)), str(lies), hi.chest_items(sl).size(), things])


## Makes the chest hold `want` whatever the save says (a chest that lies outside the save).
func _lay(want: Dictionary) -> void:
	var led := hi._ledger()
	for id: String in ["grain", PropertyDeeds.STASH_COIN_ID]:
		var d := int(want.get(id, 0)) - int(hi.chest_goods(sl).get(id, 0))
		if d > 0:
			led.add_goods(sl, id, d, {}, hi.chest_id(sl))
		elif d < 0:
			led.take_goods(sl, id, -d, hi.chest_id(sl))


## The journey saved in the house, the title, Continue: the house, its furniture and its chest as they were left.
func _continue() -> void:
	await at_place("chest")
	await _press()
	await chest_row("put:" + PropertyDeeds.STASH_COIN_ID)
	await hi_pick("leave")
	var at := v.player_actor.global_position
	var stood := stands()
	var lies := hi.chest_goods(sl).duplicate()
	var things := hi.chest_items(sl).size()
	var p0 := purse()
	var g0 := int(v.session.surfaces.goods_of(sl, &"grain"))
	var kids := hi.children_within.size()
	await _key(KEY_F5)
	await _frames(20)
	v.request_return_to_menu()
	var end := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < end and not (launcher.active_scene_id == "menu" and launcher.menu_node != null and String(launcher.menu_node.get("current_screen")) == "title"):
		await process_frame
	var cont: Dictionary = launcher.menu_node.call(&"trigger_continue") if launcher.menu_node != null else {}
	end = Time.get_ticks_msec() + 300000
	while Time.get_ticks_msec() < end and not (launcher.active_scene_id == "valley" and launcher.active_world is LivingValley and bool(launcher.active_world.get("_ready_done"))):
		await process_frame
	v = launcher.active_world as LivingValley
	_ok("HI12", "title, Continue: the valley again", bool(cont.get("ok", false)) and v != null, str(cont.get("error", "")))
	v.enable_autosave = false
	_bind()
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	await _frames(60)
	if _plant("unset"):
		(hs.state[sl] as Dictionary).erase("places")
		await _frames(4)
	if _plant("twochest"):
		_lay({})
	var now := v.player_actor.global_position
	_ok("HI12", "he stands in his house where he stood", hi.is_in and now.distance_to(at) < 0.25 and v.player_actor.is_on_floor(), "%s -> %s in %s" % [str(at), str(now), str(hi.is_in)])
	_ok("HI12", "his furniture where he set it", stands() == stood and stood.size() >= 4, "%s of %s" % [str(stands()), str(stood)])
	_ok("HI12", "the chest, the purse and the pack as they were", hi.chest_goods(sl) == lies and hi.chest_items(sl).size() == things and purse() == p0 and int(v.session.surfaces.goods_of(sl, &"grain")) == g0,
		"%s of %s, purse %d of %d, grain %d of %d" % [str(hi.chest_goods(sl)), str(lies), purse(), p0, v.session.surfaces.goods_of(sl, &"grain"), g0])
	_ok("HI12", "the child is within", hi.children_within.size() == kids and kids == 1, str(hi.children_within.size()))
	await _press()
	_ok("HI12", "and E opens the chest", hi.card_open() and hi._card_kind == "chest", words())
	await hi_pick("leave")


func _bed() -> void:
	for _i in 26:
		if ValleyOrientation.may_sleep(v):
			break
		ValleyRest.of(v).wait(60)
		await _frames(2)
	await at_place("bed")
	var at := v.player_actor.global_position
	var r0 := int(v.session.surfaces.player_state(sl).get("rest_count", 0))
	var t0 := int(v.session.chronicle.call(&"get_tick"))
	var said_words := words()
	await _press()
	await _frames(30)
	_ok("HI08", "E at the bed: the night passes and he wakes at first light in his own house", said_words == "[@interact] " + ValleyHomestead.word("use_bed") and int(v.session.surfaces.player_state(sl).get("rest_count", 0)) == r0 + 1
		and int(v.session.chronicle.call(&"get_tick")) > t0 + 60 and hour() >= 4.0 and hour() < 9.0 and hi.is_in and v.player_actor.global_position.distance_to(at) < 0.5, "%s, %.1f h, %s" % [said_words, hour(), hi.last_toast])


func _out() -> void:
	await inside_again()
	face(door_at())
	await _frames(4)
	var said_words := words()
	var within := ValleyHamlet.of(v).interact_candidates(v.player_actor.global_position)
	ValleyHamlet.planted = "fire_within"
	var through := ValleyHamlet.of(v).interact_candidates(v.player_actor.global_position)
	ValleyHamlet.planted = "fire_within" if _plant("firewithin") else ""
	_ok("HI09", "the hamlet's fire before his door does not answer him through the wall; planted: it does", within.is_empty() and through.size() == 1, "%d, planted %d" % [within.size(), through.size()])
	if not _plant("stay"):
		await _press()
	await _until(func() -> bool: return not hi.is_in and not hi.going(), 200)
	await _frames(60)
	var a := v.player_actor
	var r := ValleyHouseInside.at_doorway(ValleyHouseInside.doorway(hi.geo()), a.global_position)
	_ok("HI09", "E at the door leaves him before it, on his feet", said_words == "[@interact] " + ValleyHomestead.word("go_out") and not hi.is_in and r.x > 0.6 and r.x < 2.3 and a.is_on_floor() and absf(a.global_position.y - v.world.terrain_y_at(a.global_position.x, a.global_position.z)) < 0.7, "%s at %s" % [said_words, str(r)])
	a.global_position = front(4.0)
	await _frames(40)
	_ok("HI09", "the door falls shut and the family is behind it", not hi.door_open and hi.within.is_empty() and hi.children_within.is_empty(), "open %s within %s" % [str(hi.door_open), str(hi.within)])
