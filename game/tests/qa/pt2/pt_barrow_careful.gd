extends "res://tests/qa/pt2/pt_barrow.gd"
## QA playtest 2: a careful beginner in the Hollowbone Barrow, by keys. He guards while a blow is coming, cuts when it is
## past, gives ground when two are close or he is badly hurt, and between fights eats and binds his wounds from the quick
## bar. `arm=sword` (default) or `arm=staff`: with a staff he keeps his distance, readies a spell when there is room and
## guards or gives ground when there is none. `arm=own` keeps what the quick start gives (a warrior's sword and coat);
## `arm=wayfarer bandages=0` is a traveller nobody has described: tunic, cloak, knife and bread.
## His purse: `bandages=N` (default 4, 5 copper each at any stall) are put on the quick bar beside what he was born with.
## Prints one line `CAREFUL {json}`: downs, downs by foe, health on coming in and after each fight, what he used, and for
## the staff the casts begun, left the staff, broken by a blow, given up, and the longest time in a fight without one.
##   ... --script res://tests/qa/pt2/pt_barrow_careful.gd -- arm=staff bandages=4

const BANDAGE_CELL := 5
const FOOD_CELL := 6
var arm := "sword"
var bandages := 4
var still := false                   # `still=1`: he never gives ground
var out := {"downs_by": {}, "hurt_by": {}, "used": {"bandages": 0, "food": 0}, "fights": [], "casts": 0, "left": 0, "broken": 0,
	"given_up": 0, "blows_with_staff": 0, "longest_without_s": 0.0, "stood_back": 0}
var _cast := -1                      # the swing that is being readied as a spell
var _spelling := false               # the attack is held for a spell, not for a blow
var _was := -1                       # the state of his hands a tick ago
var _since_spell := 0.0
var _told := 0
var _last_blow := {}                 # foe id -> {t, name}: whose strike came down last


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("arm="):
			arm = s.trim_prefix("arm=")
		elif s.begins_with("bandages="):
			bandages = int(s.trim_prefix("bandages="))
		elif s.begins_with("still="):
			still = s == "still=1"
	p = PT.new(self, "careful_" + arm)
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	_pack()
	var mouth: Vector3 = p.v.world.world_pos(Vector3(p.v.world.anchors.get("barrow_mouth", p.v.world.anchors.dungeon_portal)))
	await p.go(mouth, 2.0)
	await p.key("E")
	await p.frames(40)
	if not p.v._in_dungeon:
		print("CAREFUL did not get in")
		quit(1)
		return
	var b: DungeonBestiary = p.v.world.dungeon_bestiary
	p.v._valley_spells().cast_submitted.connect(func(_s: int, r: Dictionary) -> void:
		if bool(r.get("ok", false)):
			out.left += 1
			_cast = -1
			_since_spell = 0.0)
	var rooms: Array = []
	var plan: DungeonGrammar.Plan = p.v.world.dungeon_built.plan
	for id: Variant in plan.rooms:
		var r: Dictionary = plan.rooms[id]
		var c := b._stand_at(Vector3((r.lo.x + r.hi.x) / 2, r.floor_y, (r.lo.z + r.hi.z) / 2))
		if c.x >= 0:
			rooms.append({"id": String(id), "at": b.cell_to_world(Vector3(c))})
	var here := p.v.player_actor.global_position
	rooms.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return here.distance_to(x.at) < here.distance_to(y.at))
	var t0 := Time.get_ticks_msec()
	out["foes"] = b.occupants.size()
	out["arm"] = arm
	out["bandages"] = bandages
	out["still"] = still
	_roll_call("on coming in")
	for rm: Dictionary in rooms:
		for _try in 10:
			if not p.v._in_dungeon:
				break
			var got := await walk_way(b, rm.at)
			if p.v.player_actor.is_down() or got == "down":
				await _went_down()
			elif got == "fight":
				await _fight(75.0)
			elif got != "slow":
				if got != "there":
					print("   room %s: %s" % [rm.id, got])
				break
			await _tend()
	_roll_call("after the round of the rooms")
	out["alive_after_round"] = b.alive_count()
	# Whoever would clear the barrow goes to every one that is left, where it stands: can it be reached, does it fight, does it die?
	if p.v._in_dungeon:
		await _to_the_hoard(b)
	out["last_ones"] = []
	for _again in 2:                     # (twice: bones may have risen behind him)
		for r: Dictionary in b.occupants:
			var res := ""
			for _try in 8:
				if not bool(r.alive) or not p.v._in_dungeon:
					break
				res = await walk_way(b, b.cell_to_world(Vector3(r.cell)))
				if p.v.player_actor.is_down() or res == "down":
					await _went_down()
				elif res != "slow" and bool(r.alive):
					await _fight(75.0)
				await _tend()
			if res != "":
				out.last_ones.append("%s: %s, %s" % [r.id, res, "alive" if bool(r.alive) else "dead"])
	_roll_call("at the end")
	out["alive"] = b.alive_count()
	out["downs"] = downs
	out["secs"] = (Time.get_ticks_msec() - t0) / 1000.0
	out["errors"] = p.trap.count
	print("   worn at the end %s; still alive %s" % [str(p.v.valley_gear.gear.ledger.list_items(p.v.local_slot).map(func(x: ItemModel) -> String: return x.base_id)), str(b.occupants.filter(func(r: Dictionary) -> bool: return bool(r.alive)).map(func(r: Dictionary) -> String: return "%s awake %s" % [r.id, str(r.get("awake"))]))])
	print("CAREFUL " + JSON.stringify(out))
	await p.finish()
	quit(0)


func _pack() -> void:
	var lv: LivingValley = p.v
	var g := lv.valley_gear.gear
	if arm == "wayfarer":                # all he has is taken away, and he gets what a traveller nobody has described walks in with
		for it0: ItemModel in g.ledger.list_items(lv.local_slot).duplicate():
			g.ledger.remove_item(lv.local_slot, it0.item_id)
		StartGear.grant_into(g.ledger, lv.local_slot, StartGear.plan_wayfarer(), GearMaker.context(lv.session, 0, "poor", 3))
		lv.valley_gear.sync(true, true)
	elif arm != "own":
		lv.action_equip_weapon_in_slot(1, "spell_staff" if arm == "staff" else "arming_sword", "iron")
	if int(lv.weapon_loadout.get(&"active_slot")) != 1 or String(lv.weapon_loadout.get_active_loadout().get("weapon_id", "")).begins_with("wpn.unarmed"):
		lv.action_select_weapon_slot(1)
	var ctx := GearMaker.context(lv.session, 0, "middling", 3)
	for i in bandages:
		var c := ctx.duplicate()
		c["salt"] = 900 + i
		var it := GearMaker.make(g.ledger.data, "bandages", c, {})
		var iid := int(g.ledger.add_item(lv.local_slot, it).get("item_id", 0)) if it != null else 0
		if i == 0 and iid != 0:
			g.set_quick(BANDAGE_CELL, {"kind": "item", "item_id": iid})
	for it2: ItemModel in g.ledger.list_items(lv.local_slot):
		if GearCatalog.use_of(it2) == "eat":
			g.set_quick(FOOD_CELL, {"kind": "item", "item_id": it2.item_id})
			break
	lv.valley_gear.sync(true, true)
	print("   in hand %s, bar %s" % [lv.weapon_loadout.get_active_loadout().get("weapon_id", ""), str(QuickBar.cells(g).map(func(x: Dictionary) -> String: return "%s x%d" % [x.title, x.count]))])


## Between fights, nobody near: binds until he is well enough, then eats.
func _tend() -> void:
	var a := p.v.player_actor
	if a.is_down() or not p.v._in_dungeon:
		return
	var nf := p.nearest_foe(9.0)
	if not nf.is_empty() and bool(nf.get("aggro", false)):
		return
	for row: Array in [["5", "bandages", 80.0], ["6", "food", 95.0]]:
		for _i in 6:
			if a.hp > float(row[2]):
				break
			var before := a.hp
			await p.key(String(row[0]))
			await p.idle(0.8)
			if a.hp <= before + 0.1:
				break
			out.used[row[1]] += 1


func _went_down() -> void:
	var who := _blame()
	out.downs_by[who] = int(out.downs_by.get(who, 0)) + 1
	downs += 1
	await _up_again()


## He gets up, and does what the words tell him, whoever stands about: unless he never gives ground he walks off from the
## nearest foe, and he binds what he has rolls for, as long as nobody strikes him. Notes what he had when he stood up and
## what he had when the next blow fell or six seconds were over (`after`).
func _up_again() -> void:
	var a := p.v.player_actor
	var t := Time.get_ticks_msec()
	while a.is_down() and Time.get_ticks_msec() - t < 9000:
		await p.idle(0.1)
	var up := a.hp
	var low := a.hp
	var bound := 0
	t = Time.get_ticks_msec()
	var next := t + 400                   # (he reads, and finds the key)
	while Time.get_ticks_msec() - t < 6000 and not a.is_down() and a.hp > low - 0.5:
		low = a.hp
		var near := p.nearest_foe(6.0)
		if not still and not near.is_empty():
			var me := a.global_position
			p.look_at(me * 2.0 - (near["pos"] as Vector3))
			_press(&"move_forward", true)
		if Time.get_ticks_msec() >= next and a.hp < 80.0 and bound < 4:
			next = Time.get_ticks_msec() + 900
			var had := a.hp
			await p.key("5")
			await p.idle(0.1)
			if a.hp > had + 0.5:
				bound += 1
				out.used.bandages += 1
			low = a.hp
		await physics_frame
	_press(&"move_forward", false)
	if not out.has("after"):
		out["after"] = []
	out.after.append("up %d, %d rolls, %d after %.1f s%s" % [roundi(up), bound, roundi(a.hp), (Time.get_ticks_msec() - t) / 1000.0, ", down" if a.is_down() else ""])


## Whose strike came down last (the health falls in the same tick or the next few): inferred, not told by the game.
func _blame() -> String:
	var best := -1.0
	var name := "?"
	for id: String in _last_blow:
		if float(_last_blow[id].t) > best:
			best = float(_last_blow[id].t)
			name = String(_last_blow[id].name)
	return name


func _fight(max_s: float) -> void:
	var a := p.v.player_actor
	var fsm := a.fsm
	var hp0 := a.hp
	var hp := a.hp
	var start := Time.get_ticks_msec()
	var guard := false
	var held := 0                       # when he pressed the attack for a spell; 0 = not held
	var next := 0
	var quiet := Time.get_ticks_msec()
	var touched := quiet                # when a blow last landed on either side
	var foes_hp := 0.0
	_since_spell = 0.0
	_was = fsm.state
	while Time.get_ticks_msec() - start < int(max_s * 1000.0) and not a.is_down() and p.v._in_dungeon and not p.v._is_any_modal_open():
		var now := Time.get_ticks_msec()
		var near := {}
		var bd := 12.0
		var close := 0
		var coming := false
		var sum := 0.0
		for r: Dictionary in p.foes():
			var d := a.global_position.distance_to(r["pos"])
			if not bool(r.get("aggro", false)) and d > 6.0:
				continue
			sum += float(r.get("hp", 0.0))
			var st := String(r.get("state", ""))
			if st in ["active", "attack"] and d < 5.0:
				coming = true
				_last_blow[String(r.id)] = {"t": float(now), "name": String(r.get("name", r.id))}
			close += int(d < 3.0)
			if d < bd:
				bd = d
				near = r
		if near.is_empty():
			break
		if a.hp < hp - 0.01 or not is_equal_approx(sum, foes_hp):
			touched = now
		foes_hp = sum
		if a.hp < hp - 0.01:
			var who := _blame()
			out.hurt_by[who] = snappedf(float(out.hurt_by.get(who, 0.0)) + hp - a.hp, 0.1)
		hp = a.hp
		p.look_at(near["pos"])
		var tell := p.blow_in(5.0)
		coming = coming or (float(tell.t) < 90.0 and float(tell.get("seen", 0.0)) >= 0.2)
		var reach := 1.9 + float(near.get("radius", 0.45)) * 0.5
		var badly := a.hp < a.vitals.max_hp * 0.35
		var bold := now - touched > 12000   # nobody has struck for long: he takes heart and goes in
		var back := false
		var on := false
		var strike := false
		if arm == "staff":
			back = bd < 4.0 and not coming and not bold
			on = bd > 9.0
			if held == 0 and not coming and bd > 2.4 and now >= next and _sees(near):
				held = now
				_spelling = true
				p.mouse(MOUSE_BUTTON_LEFT, true)
			elif held != 0 and (now - held > 550 or fsm.state in [ActionFSM.State.HITSTUN, ActionFSM.State.STAGGER]):
				p.mouse(MOUSE_BUTTON_LEFT, false)
				held = 0
				next = now + 450
			strike = held == 0 and not coming and bd <= 2.0 and now >= next
		else:
			back = not coming and (close >= 2 or badly) and String(near.get("state", "")) not in ["recover", "staggered", "reel"] and now - quiet < 6000 and not bold
			on = bd > reach and not back
			strike = not coming and bd <= reach + 0.2 and now >= next and (String(near.get("state", "")) in ["recover", "staggered", "reel"] or now - quiet > 3000)
		back = back and not still
		if coming != guard and held == 0:
			guard = coming
			p.mouse(MOUSE_BUTTON_RIGHT, guard)
			if not guard:
				quiet = now
		_press(&"move_back", back and not guard)
		_press(&"move_forward", on and not guard)
		out.stood_back += int(back and not guard)
		if strike and not guard:
			_spelling = false
			p.mouse(MOUSE_BUTTON_LEFT, true)
			await physics_frame
			_watch()
			await physics_frame
			_watch()
			p.mouse(MOUSE_BUTTON_LEFT, false)
			next = now + 420
			quiet = now
		await physics_frame
		_watch()
		p.observe()
		if now - _told > 1500:           # what he and the nearest do, every second and a half
			_told = now
			print("   . hp %d %s back %s on %s guard %s held %s sees %s | %s %s %s %.1f m, at %s, he at %s" % [a.hp, ActionFSM.State.keys()[fsm.state], back, on, guard, held != 0, _sees(near), near.get("name"), near.get("state"), roundi(float(near.get("hp", 0.0))), bd, (near["pos"] as Vector3).snappedf(0.1), a.global_position.snappedf(0.1)])
	_press(&"move_back", false)
	_press(&"move_forward", false)
	if held != 0:
		p.mouse(MOUSE_BUTTON_LEFT, false)
	if guard:
		p.mouse(MOUSE_BUTTON_RIGHT, false)
	_watch()
	await p.frames(4)
	if Time.get_ticks_msec() - start > 20000:
		_roll_call("after a long fight")
	out.fights.append({"hp0": roundi(hp0), "hp1": roundi(a.hp), "secs": snappedf((Time.get_ticks_msec() - start) / 1000.0, 0.1), "down": a.is_down()})
	if a.is_down():
		_roll_call("going down")
		await _went_down()


## Goes to the hero's chest and opens it, striking nobody, and notes what the leader at the hoard does meanwhile: how far he
## stands, when he woke, whether he came. (`hoard` in the CAREFUL line; empty when he was dead already.)
func _to_the_hoard(b: DungeonBestiary) -> void:
	var chief := {}
	for r: Dictionary in b.occupants:
		if bool(r.alive) and String(r.get("room_id", "")) == "hero_room" and bool(r.get("leads", false)):
			chief = r
	var end: BarrowEnd = p.v.world.barrow_end
	if chief.is_empty() or end == null or not end.chest_at.is_finite():
		out["hoard"] = {"chief": "dead" if chief.is_empty() else "alive", "chest": end != null}
		return
	var a := p.v.player_actor
	var h := {"post_to_chest_m": snappedf(b.cell_to_world(Vector3(chief.cell)).distance_to(end.chest_at), 0.1), "woke_at_m": -1.0, "opened": false, "hp0": roundi(a.hp)}
	var woke := func() -> void:
		if bool(chief.awake) and float(h.woke_at_m) < 0.0:
			h["woke_at_m"] = snappedf(b.cell_to_world(Vector3(chief.cell)).distance_to(a.global_position), 0.1)
	for pt: Vector3 in b.paths.way(b.world_to_cell(a.global_position), b.world_to_cell(end.chest_at)):
		var w := b.cell_to_world(pt)
		if end.use_at(a.global_position) == "chest" or a.is_down():
			break
		if Vector2(w.x - a.global_position.x, w.z - a.global_position.z).length() >= 0.7:
			await p.walk_keys(w, 0.6, 12.0)
		woke.call()
	h["prompt"] = p.hud_prompt()
	h["awake_when_he_reaches_for_it"] = bool(chief.awake)
	await p.key("E")
	await p.frames(20)
	h["opened"] = end.opened()
	h["leader_m"] = []
	for _i in 8:                         # he stands over it for eight seconds
		woke.call()
		h.leader_m.append(snappedf(b.cell_to_world(Vector3(chief.cell)).distance_to(a.global_position), 0.1))
		await p.idle(1.0)
	h["hp1"] = roundi(a.hp)
	if p.v._is_any_modal_open():
		await p.key("ESC")
		await p.frames(10)
	h["still_open"] = p.v._is_any_modal_open()
	out["hoard"] = h
	print("   HOARD ", h)
	if a.is_down():
		await _went_down()


## Every foe that lives: where he is, what he does, how far on foot, and whether a wall is between.
func _roll_call(when: String) -> void:
	var b: DungeonBestiary = p.v.world.dungeon_bestiary
	var me := p.v.player_actor.global_position
	print("   ROLL %s, he stands at %s in cell %s" % [when, me.snappedf(0.1), b.world_to_cell(me).snappedf(0.1)])
	for r: Dictionary in b.occupants:
		if not bool(r.alive):
			continue
		var c := Vector3(r.cell)
		var way := b.paths.way(b.world_to_cell(me), c)
		var st := "not among the foes"
		for f: Dictionary in p.foes():
			if String(f.id) == String(r.id):
				st = "%s aggro %s" % [f.get("state"), f.get("aggro")]
		print("      %s %s room %s cell %s, %.1f m off, way of %d points, wall between %s, %s, true: %s" % [r.id, r.get("species"), str(r.get("room", r.get("arena"))), c.snappedf(0.1), b.cell_to_world(c).distance_to(me), way.size(),
			b.wall_between(b.world_to_cell(me), c), st, str(r.keys().filter(func(k: Variant) -> bool: return r[k] is bool and r[k]))])


func _press(action: StringName, on: bool) -> void:
	if on != Input.is_action_pressed(action):
		if on:
			Input.action_press(action)
		else:
			Input.action_release(action)


## Nothing solid between his eyes and the middle of the foe.
func _sees(r: Dictionary) -> bool:
	var a := p.v.player_actor
	var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0.0, 1.5, 0.0), (r["pos"] as Vector3) + Vector3(0.0, 0.6, 0.0), 1, [a.get_rid()])
	return a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## One physics tick of the staff: a spell begun, and how it ended when none left the staff.
func _watch() -> void:
	if arm != "staff":
		return
	var fsm := p.v.player_actor.fsm
	_since_spell += 1.0 / float(Engine.physics_ticks_per_second)
	out.longest_without_s = maxf(float(out.longest_without_s), snappedf(_since_spell, 0.1))
	if _spelling and fsm.state == ActionFSM.State.WINDUP and fsm.swing_id != _cast and _was != ActionFSM.State.WINDUP:
		_cast = fsm.swing_id
		out.casts += 1
	elif _cast >= 0 and not fsm.state in [ActionFSM.State.WINDUP, ActionFSM.State.ACTIVE]:
		if fsm.state in [ActionFSM.State.HITSTUN, ActionFSM.State.STAGGER, ActionFSM.State.DOWNED, ActionFSM.State.DEAD]:
			out.broken += 1
		elif p.v._staff_blow and p.v._staff_blow_id == _cast:
			out.blows_with_staff += 1
		else:
			out.given_up += 1
		_cast = -1
	_was = fsm.state
