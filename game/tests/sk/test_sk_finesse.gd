extends SceneTree
## Cloud SK part finesse: short blades, bows and riding lived in the walked valley, from New Journey, by the player's
## own commands (walk, face; the quick-bar / attack / interact / call-horse / move / sprint / quick save / quick load
## keys through Input.parse_input_event; E at the Flagon where its prompt says Rest; the cards' buttons by their
## pressed signal). Shortcuts, each said in its gate: skill levels are seeded near
## the tiers (book.seed_slot) to save hours of practice; the arrow, loosed by the attack key, is lodged in the
## post (its flight not simulated, as test_orientation_live's fallback); Bramble is given by the orientation quest's own reward (grant_horse:
## the start purse cannot pay her) and led out to the road as test_valley_mounts does. A dagger the start's quick bar
## lacks is bought at the yard's rack, a bow at a market stall's wares, by clicking (the purse topped up once to its
## price when short; printed). If no open stall has a bow on its boards this week, the rack's bow is put in hand
## (printed as "shortcut": true). Each shot's damage is checked against the bow in hand when it was loosed (the base's start kit and
## smith's boards changed which bow that is; the tree's numbers are what the gates compare).
##   FIN0  New Journey boots the valley; the skill book is bound
##   FIN1  short (a): dagger blows on the timber post raise short-blade XP (weapon_hit:short)
##   FIN2  ranged (a): an arrow loosed with the attack key that strikes the post raises bow XP (weapon_hit:ranged)
##   FIN3  riding (a): mounted by the interact key, forward and sprint held: metres ridden raise riding (riding:ride)
##   FIN4  riding baseline / planted fault: no perk, the whistle from 230 m is not heard; the horse runs at x1.0
##   FIN5  short / ranged baselines (the planted fault: no perk): a dagger stab 75 degrees off the post's back is a
##         plain blow; the arrow's speed, damage at its draw, armour pierce and head-shot bonus are the table's
##   FIN6  (b) a night at the Flagon (E where its prompt says Rest) opens the choice card at the next quiet moment;
##         its buttons choose short_1b..4b; ranged_1b, 2b, 3b, 4a; riding_1a, 2a (levels seeded to short 100,
##         ranged 100, riding 50 first); a tier of another skill shown first is answered with its side a
##   FIN7  short (c): the dagger's felt stamina falls by 4b's 15%; the stab 75 degrees off his back is now a stab in the
##         back (1b, +30 degrees) at x2 x1.3 (3b): the 75-degree blow against the blow from the front, after the perks
##         over before them
##   FIN8  ranged (c): the arrow leaves 1.2x faster (2b), does the snap share at its draw (1b), carries the legacy
##         War Bow's +0.2 armour pierce (4a: the bow's felt pierce made real on the arrow) and a x1.875 head shot (3b)
##         that lands as such
##   FIN9  riding (c): from the same spot the whistle now carries (2a, x2): she sets off; ridden, she runs at x1.12 (1a)
##         and her wind cost stays x1.0 (1b, the other side, not chosen)
##   FIN10 quick save and quick load keep every choice and its numbers
##   FIN11 zero orphan nodes at the end
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_finesse.gd

const SN := preload("res://tests/sk/sk_night.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var _base_orphans := 0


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


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _look(v: LivingValley, at: Vector3) -> void:
	LJ.face(v, at)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
		v.player_ctrl.cam_pitch = 0.0
	await _frames(3)


## Waits for full stamina, then one press of attack. {spent, tuned, swing, dmg (the post's last damage), hits}.
func _swing(v: LivingValley, post_id := "dummy_timber") -> Dictionary:
	var n := 0
	while v.player_actor.vitals.stamina < v.player_actor.vitals.max_stamina - 0.001 and n < 900:
		await process_frame
		n += 1
	await _frames(20)
	var h0 := int(v.combat_encounters.get_target_status(post_id).get("hits_taken", 0))
	var st0 := v.player_actor.vitals.stamina
	Input.parse_input_event(LJ.action_event(&"attack", true))
	await _frames(3)
	Input.parse_input_event(LJ.action_event(&"attack", false))
	var st1 := v.player_actor.vitals.stamina
	await _frames(45)
	var ts := v.combat_encounters.get_target_status(post_id)
	return {"spent": st0 - st1, "tuned": v.player_actor.fsm.tuned_stamina(false), "swing": v.last_melee_swing.duplicate(),
		"dmg": float(ts.get("last_damage", 0.0)), "hit": int(ts.get("hits_taken", 0)) > h0}


## One press and release of an action through Input.parse_input_event (the viewport routes it as a key would).
func _press(action: StringName, hold_frames := 2) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await _frames(hold_frames)
	Input.parse_input_event(LJ.action_event(action, false))
	await _frames(2)


func _hold_key(action: StringName, down: bool) -> void:
	Input.parse_input_event(LJ.action_event(action, down))


## The quick-bar cell holding a weapon of `fam` (0 = none).
func _cell_of(v: LivingValley, fam: String) -> int:
	var g := v.valley_gear.gear
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var it := g.item(int(g.quick(c).get("item_id", 0)))
		if it != null and SkWeaponFx.family_of(v, it.base_id) == fam:
			return c
	return 0


## E at the yard's rack opens the smith's boards; the cheapest thing of `fam` is clicked, then Buy (the purse topped
## up once to its price when short). {ok, base, paid, topped}.
func _buy(v: LivingValley, fam: String) -> Dictionary:
	var slot := v.local_slot
	var rack: Vector3 = v.combat_encounters._armory_rack_pos
	await LJ.walk_to(self, v, rack, 1.4)
	await _look(v, rack)
	await _press(&"interact")
	await _frames(5)
	var out := {"ok": false, "base": "", "paid": 0, "topped": 0}
	if not v.valley_gear.is_exchange_open():
		return out
	var w: ExchangeWindow = v.valley_gear._exchange
	var things := w.their_things()
	var best := -1
	for i in things.size():
		if SkWeaponFx.family_of(v, things[i].base_id) == fam and (best < 0 or w.shop.ask(things[i]) < w.shop.ask(things[best])):
			best = i
	if best >= 0 and w._socks.has("their:%d" % best):
		var it := things[best]
		var short_by := w.shop.ask(it) - v.session.surfaces.coin_of(slot)
		if short_by > 0:
			v.session.surfaces.credit_coin(slot, short_by)
			out["topped"] = short_by
		var c0 := v.session.surfaces.coin_of(slot)
		(w._socks["their:%d" % best] as ItemSocket).pressed.emit()
		await _frames(2)
		var act := w._acts.get_node_or_null("ActButton") as Button
		if act != null:
			act.pressed.emit()
		await _frames(3)
		out["base"] = it.base_id
		out["paid"] = c0 - v.session.surfaces.coin_of(slot)
		out["ok"] = int(out["paid"]) > 0 and _cell_of(v, fam) != 0
	w.win.close_button.pressed.emit()
	await _frames(5)
	return out


## A bow from the market's boards: each stall front in turn, E, the stall card's "Look over the wares", the cheapest
## short or long bow clicked, then Buy (the purse topped up once to its price when short). {ok, base, paid, topped,
## stalls} (ok false: no open stall had a bow on its boards this week).
func _buy_bow_at_market(v: LivingValley) -> Dictionary:
	var slot := v.local_slot
	var dp := v._deeds_presenter()
	var places: Object = v.ai_director.residents.get(&"places")
	var out := {"ok": false, "base": "", "paid": 0, "topped": 0, "stalls": 0}
	var n := int(places.call(&"anchor_count", "market", "stall_front")) if places != null else 0
	for i in n:
		var front := dp.stall_front_at(i, v.player_actor.global_position.y)
		await LJ.walk_to(self, v, front, 0.3)
		await _press(&"interact")
		await _frames(5)
		print("  stall %d at %s: minute %d prompt '%s' card %s" % [i, str(front), ValleyLawLife.of(v).minute_of_day(v), v.interact_prompt(), str(LJ.card_ids(v))])
		if not LJ.card_ids(v).has("wares"):
			if ValleyTalk.of(v).is_open():           # somebody stands before the stall and has the key: their talk is closed again
				ValleyTalk.of(v).close()
				await _frames(3)
			if not LJ.card_ids(v).is_empty():
				dp.close_card()
				await _frames(3)
			continue
		out["stalls"] = int(out["stalls"]) + 1
		LJ.press_card(v, "wares")
		await _frames(5)
		if not v.valley_gear.is_exchange_open():
			continue
		var w: ExchangeWindow = v.valley_gear._exchange
		var things := w.their_things()
		var best := -1
		for k in things.size():
			if things[k].base_id in ["wpn.ranged.shortbow", "wpn.ranged.longbow"] and (best < 0 or w.shop.ask(things[k]) < w.shop.ask(things[best])):
				best = k
		if best >= 0 and w._socks.has("their:%d" % best):
			var it := things[best]
			var short_by := w.shop.ask(it) - v.session.surfaces.coin_of(slot)
			if short_by > 0:
				v.session.surfaces.credit_coin(slot, short_by)
				out["topped"] = short_by
			var c0 := v.session.surfaces.coin_of(slot)
			(w._socks["their:%d" % best] as ItemSocket).pressed.emit()
			await _frames(2)
			var act := w._acts.get_node_or_null("ActButton") as Button
			if act != null:
				act.pressed.emit()
			await _frames(3)
			out["base"] = it.base_id
			out["paid"] = c0 - v.session.surfaces.coin_of(slot)
			out["ok"] = int(out["paid"]) > 0 and _cell_of(v, "ranged") != 0
		w.win.close_button.pressed.emit()
		await _frames(5)
		if bool(out["ok"]):
			break
	return out


## Takes a weapon of `fam` in hand with its quick-bar key (buying one first if the bar has none: a dagger at the
## yard's rack, a bow at the market). Returns what happened: {ok, bought, shortcut}.
func _take(v: LivingValley, fam: String) -> Dictionary:
	var out := {"ok": false, "bought": {}, "shortcut": false}
	if _cell_of(v, fam) == 0:
		if fam == "ranged":
			out["bought"] = await _buy_bow_at_market(v)
		else:
			out["bought"] = await _buy(v, fam)
	var c := _cell_of(v, fam)
	if c == 0:
		if fam == "ranged":
			# No bow on any open stall's boards this week: the yard rack's bow is put in hand (the test's shortcut).
			v.action_equip_weapon_in_slot(v.weapon_loadout.get_active_slot(), "recurve_bow")
			out["shortcut"] = true
			var m := 0
			while String(v.player_actor.skill_mods.get("family", "")) != fam and m < 300:
				await process_frame
				m += 1
			await _frames(5)
			out["ok"] = SkWeaponFx.family_in_hand(v, v.local_slot) == fam
		return out
	if SkWeaponFx.family_in_hand(v, v.local_slot) != fam:
		await _press(QuickBar.action_of(c))
	var n := 0
	while String(v.player_actor.skill_mods.get("family", "")) != fam and n < 300:
		await process_frame
		n += 1
	await _frames(5)
	out["ok"] = SkWeaponFx.family_in_hand(v, v.local_slot) == fam
	return out


## Holds attack with the bow for `hold` frames and lets go: the shot as fired ({} if none), lodged in the post.
## `head`: the arrow is lodged at the post's head height as a head shot.
func _loose(v: LivingValley, post: Vector3, hold: int, head := false) -> Dictionary:
	var n := 0
	while v.player_actor.vitals.stamina < v.player_actor.vitals.max_stamina - 0.001 and n < 900:
		await process_frame
		n += 1
	await _frames(20)
	var before: Variant = v.last_projectile_fired.get("projectile", null)
	var base_dmg := float(v.weapon_loadout.get_active_moveset().get("base_damage", 28.0))
	var vmax := maxf(46.0, float(v.weapon_loadout.get_active_moveset().get("projectile_speed_mps", 58.0)))
	_hold_key(&"attack", true)
	await _frames(hold)
	_hold_key(&"attack", false)
	n = 0
	while v.last_projectile_fired.get("projectile", null) == before and n < 120:
		await process_frame
		n += 1
	var shot := v.last_projectile_fired.duplicate()
	if shot.get("projectile", null) == before:
		return {}
	shot["base_damage"] = base_dmg
	shot["vmax"] = vmax
	var proj := shot.get("projectile", null) as RangedArrowProjectile
	var info: Dictionary = {}
	if proj != null and is_instance_valid(proj):
		# The flight is not simulated here: the arrow is lodged in the post (chest high, or at the head), as
		# test_orientation_live's fallback does; the impact goes the game's way (impacted -> register_projectile_hit).
		info = proj.lodge_at(post + Vector3(0.0, 1.5 if head else 1.0, 0.0), Vector3.BACK, null, "wood", head)
	shot["hit_info"] = info
	await _frames(4)
	return shot


## E where the Flagon's door prompt says Rest (looked for around the door, as test_sk_reach_player does).
func _rest(v: LivingValley) -> bool:
	var slot := v.local_slot
	var r0 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	var door := FlagonDoor.of(v).rest_point(v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	await LJ.walk_to(self, v, door, 0.5)
	var found: bool = FlagonDoor.of(v).own_hall() and await LJ.stand_for_rest(self, v)      # a journey of the town's own hall: the bed is asked for at the bar
	for r: float in ([] if found else [2.5, 3.5, 4.5, 5.5]):
		for k in 12:
			var a := TAU * float(k) / 12.0
			LJ.stand(v, door + Vector3(cos(a) * r, 0.0, sin(a) * r), door)
			await physics_frame
			await _frames(2)
			if v.interact_prompt().to_lower().contains("rest"):
				found = true
				break
		if found:
			break
	await _press(&"interact")
	await _frames(5)
	await SN.answer_inn(self, v)   # the inn asks first (lane N item 8): Sleep, or wait for dusk and then Sleep
	return int(v.session.surfaces.player_state(slot).get("rest_count", 0)) > r0


## The choice card's buttons: each perk in `want` when its tier is shown; a tier of another skill (or a finesse tier
## not wanted) is answered with its side a. Then "later". {pressed, others, missed}.
func _choose(v: LivingValley, want: Array[String]) -> Dictionary:
	var skl := ValleySkillBookLife.of(v)
	var out := {"pressed": [], "others": [], "missed": []}
	var guard := 0
	while guard < 40:
		guard += 1
		var t_end := Time.get_ticks_msec() + 4000
		while LJ.card_ids(v).is_empty() and Time.get_ticks_msec() < t_end:
			await process_frame
		var ids := LJ.card_ids(v)
		if ids.is_empty():
			break
		var pick := ""
		for pid: String in want:
			if ids.has("perk:" + pid):
				pick = pid
		if pick != "":
			(out["pressed"] as Array).append(pick)
		else:
			var a := String(skl.last_card.get("a", ""))
			if a == "" or not ids.has("perk:" + a):
				break
			pick = a
			(out["others"] as Array).append(pick)
		LJ.press_card(v, "perk:" + pick)
		await _frames(3)
		if (out["pressed"] as Array).size() == want.size():
			break
	for pid: String in want:
		if not (out["pressed"] as Array).has(pid):
			(out["missed"] as Array).append(pid)
	if not LJ.card_ids(v).is_empty():
		LJ.press_card(v, "later")
		await _frames(4)
	return out


## Where the player stands to strike the post from `deg` degrees off its back (0 = right behind it).
func _round(post: Vector3, yaw: float, deg: float, r: float) -> Vector3:
	var t_face := Vector3(sin(yaw), 0.0, cos(yaw))
	return post - t_face.rotated(Vector3.UP, deg_to_rad(deg)) * r


func _run() -> void:
	await _frames(2)
	_base_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "sk_finesse")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("FIN0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	var slot := v.local_slot
	var skl := ValleySkillBookLife.of(v)
	var n := 0
	while (skl == null or skl.book() == null) and n < 600:
		await process_frame
		skl = ValleySkillBookLife.of(v)
		n += 1
	var b: SkillBook = skl.book() if skl != null else null
	_gate("FIN0", b != null and skl.hook("finesse") != null, "New Journey boots the valley; the skill book and the finesse hooks are bound")
	if b == null:
		await _end(j)
		return
	var hk: Object = skl.hook("finesse")
	var enc := v.combat_encounters
	var post: Vector3 = enc.get_target_status("dummy_timber").get("pos")
	var post_yaw := 0.0
	for r_v: Variant in enc.get_lock_on_candidates(slot, false):
		if String((r_v as Dictionary).get("id", "")) == "dummy_timber":
			post_yaw = float((r_v as Dictionary).get("yaw", 0.0))

	print("  places: timber post %s (yaw %.2f), stable %s, Flagon rest point by its door" % [str(post), post_yaw, str(ValleyMounts.of(v).stable_anchor())])
	# ---- FIN1: dagger practice on the post
	var dag := await _take(v, "short")
	print("  dagger: %s" % str(dag))
	await LJ.walk_to(self, v, _round(post, post_yaw, 180.0, 1.1), 0.0)
	await _look(v, post)
	var sx0 := b.xp(slot, "short")
	var hits := 0
	for _k in 3:
		var sw := await _swing(v)
		hits += 1 if bool(sw["hit"]) else 0
	var sx1 := b.xp(slot, "short")
	_gate("FIN1", bool(dag["ok"]) and hits >= 2 and sx1 > sx0, "dagger blows on the timber post raise short blades (weapon_hit:short)",
		"hits %d xp %.1f -> %.1f level %d" % [hits, sx0, sx1, b.level(slot, "short")])

	# ---- FIN5a: the dagger's baselines (no perk): its felt stamina; the blow from the front and from 75 degrees
	var s_mods0: Dictionary = v.player_actor.skill_mods.duplicate()
	var front0 := await _swing(v)
	LJ.stand(v, _round(post, post_yaw, 75.0, 1.1))
	await _look(v, post)
	var side0 := await _swing(v)

	# ---- FIN2: a bow shot at the post
	var bow := await _take(v, "ranged")
	print("  bow: %s" % str(bow))
	LJ.stand(v, post + Vector3(sin(post_yaw), 0.0, cos(post_yaw)) * 7.0)
	await _look(v, post)
	v.player_actor.aim_pitch = -0.02
	var rx0 := b.xp(slot, "ranged")
	var eco := ValleyEconomyBinding.of(v)
	var shot0 := await _loose(v, post, 18)
	var rx1 := b.xp(slot, "ranged")
	_gate("FIN2", bool(bow["ok"]) and not shot0.is_empty() and rx1 > rx0 and String(eco.last_skill_use.get("family", "")) == "ranged",
		"an arrow loosed with the attack key strikes the post and raises the bow (weapon_hit:ranged)",
		"xp %.1f -> %.1f use %s shot %s" % [rx0, rx1, str(eco.last_skill_use.get("family", "")), str(shot0.get("speed_mps", "none"))])
	var r_mods0: Dictionary = v.player_actor.skill_mods.duplicate()
	var head0 := await _loose(v, post, 18, true)

	# ---- FIN3: riding
	var vm := ValleyMounts.of(v)
	vm.grant_horse(slot, "bramble", "earned")       # the orientation quest's reward (shortcut: see the header)
	await LJ.walk_to(self, v, vm.stable_anchor(), 0.5)
	await _press(&"interact")
	var saddled := LJ.press_card(v, "saddle")
	if not saddled:
		saddled = bool(vm.choose(slot, "saddle").get("ok", false))
	var hb := vm.body(slot)
	await _frames(4)
	if vm._card != null and vm._card.is_open():
		vm._card.dismiss()
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0), PI)  # led out to the road (as test_valley_mounts)
	LJ.stand(v, hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3, hb.global_position)   # and looks at her
	await _physics(2)
	await _press(&"interact")
	var mounted := vm.is_mounted(slot)
	if not mounted:
		print("  not in the saddle: the words '%s', the key is for %s, hers would be %s, what is new to him %s" % [v.hud.prompt_text(), v.interact_target().get("id", "nothing"), vm.interact_target(slot), ValleyFirstHour.of(v).met])
	await _frames(70)
	v.player_ctrl.set_view(&"tp")
	v.player_ctrl.cam_yaw = hb.heading + PI
	var dx0 := b.xp(slot, "riding")
	var m0 := float(hk.get(&"ridden_m"))
	_hold_key(&"move_forward", true)
	_hold_key(&"sprint", true)
	var top0 := 0.0
	var speed0 := 1.0
	for _f in 300:
		await physics_frame
		top0 = maxf(top0, hb.speed)
		if vm.is_mounted(slot):
			speed0 = hb.rider_speed
	_hold_key(&"sprint", false)
	_hold_key(&"move_forward", false)
	await _frames(60)
	var dx1 := b.xp(slot, "riding")
	_gate("FIN3", saddled and mounted and float(hk.get(&"ridden_m")) > m0 + 20.0 and dx1 > dx0,
		"mounted with the interact key, forward and sprint held: the metres ridden raise riding (riding:ride)",
		"saddled=%s mounted=%s ridden %.1f -> %.1f m, top %.2f m/s, xp %.2f -> %.2f" % [str(saddled), str(mounted), m0, float(hk.get(&"ridden_m")), top0, dx0, dx1])
	await _press(&"interact")                 # down from the saddle
	var off := not vm.is_mounted(slot)
	var far_dir := Vector3(-hb.global_position.x, 0.0, -hb.global_position.z).normalized()
	if far_dir.length() < 0.5:
		far_dir = Vector3(1.0, 0.0, 0.0)
	# Where she can stand and he can get up on her: by where the ride ended the spot lay in the river or not, and a swimmer mounts nobody.
	for k in 24:
		var way := far_dir.rotated(Vector3.UP, 0.13 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
		var there := hb.global_position + way * 232.0
		if [Vector3.ZERO, Vector3(2.0, 0.0, 0.0), Vector3(3.3, 0.0, 0.0)].all(func(o: Vector3) -> bool: return not hb.refuses_at(there + o, 0.0, true)):
			far_dir = way
			break
	await LJ.walk_to(self, v, hb.global_position + far_dir * 232.0, 0.0)
	var far_at := v.player_actor.global_position
	var d_far := hb.global_position.distance_to(far_at)
	await _press(&"call_horse")
	_gate("FIN4", off and d_far > MountData.rf("call_radius_m", 160.0) and d_far < 2.0 * MountData.rf("call_radius_m", 160.0)
		and hb.mode != &"called" and vm.last_toast.begins_with(MountData.prompt("call_far")) and is_equal_approx(speed0, 1.0),
		"planted fault (no riding perk): from %.0f m the whistle is not heard; ridden, she ran at x%.2f" % [d_far, speed0],
		"mode %s toast '%s'" % [String(hb.mode), vm.last_toast])

	# ---- FIN6: a night at the Flagon; the choice card
	b.seed_slot(slot, {"levels": {"short": 100, "ranged": 100, "riding": 50}})   # shortcut: levels near the tiers
	if v.session.surfaces.coin_of(slot) < 40:
		v.session.surfaces.credit_coin(slot, 40)                                 # a room's price, if the shopping spent it
	var rested := await _rest(v)
	n = 0
	while not skl.card_open() and n < 300:
		await process_frame
		n += 1
	var opened := skl.card_open()
	var want: Array[String] = ["short_1b", "short_2b", "short_3b", "short_4b", "ranged_1b", "ranged_2b", "ranged_3b", "ranged_4a",
		"riding_1a", "riding_2a"]
	var ch := await _choose(v, want)
	var have := true
	for pid: String in want:
		have = have and b.has_perk(slot, pid)
	_gate("FIN6", rested and opened and have and not skl.card_open(),
		"E at the Flagon (where its prompt says Rest) and a night: the choice card opens; its buttons choose ten finesse perks; 'decide later' closes it",
		"rested=%s opened=%s card %s chosen=%s" % [str(rested), str(opened), str(ch), str(b.chosen_perks(slot))])

	# ---- FIN8: the arrow
	await _take(v, "ranged")
	LJ.stand(v, post + Vector3(sin(post_yaw), 0.0, cos(post_yaw)) * 7.0)
	await _look(v, post)
	v.player_actor.aim_pitch = -0.02
	await _frames(30)
	var r_mods1: Dictionary = v.player_actor.skill_mods.duplicate()
	var shot1 := await _loose(v, post, 18)
	var head1 := await _loose(v, post, 18, true)
	var d0 := float(shot0.get("draw", 1.0))
	var d1 := float(shot1.get("draw", 1.0))
	var base_ok := absf(float(shot0.get("speed_mps", 0.0)) - BowDraw.speed_mps(d0, float(shot0.get("vmax", 0.0)))) < 0.05 \
		and absf(float(shot0.get("damage", 0.0)) - snappedf(float(shot0.get("base_damage", 0.0)) * BowDraw.damage_mult(d0), 0.1)) < 0.11 \
		and is_equal_approx(float(head0.get("headshot_mult", 0.0)), 1.5)
	_gate("FIN5", not bool(side0["swing"].get("backstab", true)) and bool(front0["hit"]) and bool(side0["hit"]) and base_ok,
		"planted fault (no perk): a dagger stab 75 degrees off the post's back is a plain blow; the arrow's speed, damage at its draw and head shot are the table's",
		"front %.1f side %.1f backstab=%s; arrow draw %.2f speed %.2f dmg %.1f ap %.2f head x%.2f" % [float(front0["dmg"]), float(side0["dmg"]),
			str(side0["swing"].get("backstab", "?")), d0, float(shot0.get("speed_mps", 0.0)), float(shot0.get("damage", 0.0)),
			float(shot0.get("armor_pierce", 0.0)), float(head0.get("headshot_mult", 0.0))])
	var hi1: Dictionary = head1.get("hit_info", {})
	var want_ap := clampf(float(shot0.get("armor_pierce", 0.0)) - float(r_mods0.get("pierce_add", 0.0)) + float(r_mods1.get("pierce_add", 0.0)), 0.0, 0.9)
	_gate("FIN8", absf(float(shot1.get("speed_mps", 0.0)) - BowDraw.speed_mps(d1, float(shot1.get("vmax", 0.0))) * 1.2) < 0.05
		and absf(float(shot1.get("damage", 0.0)) - snappedf(float(shot1.get("base_damage", 0.0)) * BowDraw.damage_mult(d1, 0.2), 0.1)) < 0.11
		and float(r_mods1.get("pierce_add", 0.0)) - float(r_mods0.get("pierce_add", 0.0)) >= 0.19
		and absf(float(shot1.get("armor_pierce", 0.0)) - want_ap) < 0.005
		and is_equal_approx(float(head1.get("headshot_mult", 0.0)), 1.875)
		and absf(float(hi1.get("damage", 0.0)) - float(head1.get("damage", 0.0)) * 1.875) < 0.05,
		"Flat Shot, Snap Shot, War Bow, Eye for the Head: the arrow is faster, bites at a short draw, carries the bow's pierce and lands a x1.875 head shot",
		"bow base %.1f -> %.1f; draw %.2f speed %.2f dmg %.1f ap %.2f -> %.2f (felt +%.2f) head x%.3f head dmg %.1f" % [float(shot0.get("base_damage", 0.0)),
			float(shot1.get("base_damage", 0.0)), d1, float(shot1.get("speed_mps", 0.0)),
			float(shot1.get("damage", 0.0)), float(shot0.get("armor_pierce", 0.0)), float(shot1.get("armor_pierce", 0.0)),
			float(r_mods1.get("pierce_add", 0.0)) - float(r_mods0.get("pierce_add", 0.0)), float(head1.get("headshot_mult", 0.0)), float(hi1.get("damage", 0.0))])

	# ---- FIN7: the dagger
	await _take(v, "short")
	var s_mods1: Dictionary = v.player_actor.skill_mods.duplicate()
	LJ.stand(v, _round(post, post_yaw, 180.0, 1.1))
	await _look(v, post)
	var front1 := await _swing(v)
	LJ.stand(v, _round(post, post_yaw, 75.0, 1.1))
	await _look(v, post)
	var side1 := await _swing(v)
	var ws_now := v.session.progression.weapon_skills.felt_combat_mods(slot, ValleySkillsLife.weapon_key(v))
	var want_stam := clampf(float(ws_now.get("stamina_mult", 1.0)) * 0.85, float(WeaponSkills.FELT_CAPS["stamina_mult_min"]), 1.0)
	# The stab from 75 degrees against the blow from the front, before and after (the dagger in hand may be another
	# one after the bow was taken: the ratio of ratios is what the perks change).
	var ratio := (float(side1["dmg"]) / maxf(0.1, float(front1["dmg"]))) / maxf(0.01, float(side0["dmg"]) / maxf(0.1, float(front0["dmg"])))
	_gate("FIN7", absf(float(s_mods1.get("stamina_mult", 0.0)) - want_stam) < 0.002 and bool(side1["swing"].get("backstab", false))
		and absf(ratio - 2.6) < 0.08 and float(side1["spent"]) < float(side0["spent"]) - 0.1,
		"Light Hands, From the Flank, Deep Cut: the dagger costs 15% less; 75 degrees off his back is now a stab in the back at x2.6",
		"stamina mult %.3f -> %.3f (want %.3f) spent %.2f -> %.2f; front %.1f -> %.1f; 75 deg %.1f -> %.1f (x%.2f against the front) backstab=%s" % [float(s_mods0.get("stamina_mult", 0.0)),
			float(s_mods1.get("stamina_mult", 0.0)), want_stam, float(side0["spent"]), float(side1["spent"]), float(front0["dmg"]), float(front1["dmg"]), float(side0["dmg"]), float(side1["dmg"]), ratio,
			str(side1["swing"].get("backstab", "?"))])

	# ---- FIN9: the whistle from the same spot, then her pace under the rider
	LJ.stand(v, far_at)
	await _physics(2)
	await _press(&"call_horse")
	var called := hb.mode == &"called"
	var t := 0.0
	while hb.mode == &"called" and t < 60.0:
		await physics_frame
		t += 1.0 / float(Engine.physics_ticks_per_second)
	var came := t
	var arrived := hb.mode != &"called" and hb.global_position.distance_to(v.player_actor.global_position) < 8.0
	if not arrived:
		hb.place(v.player_actor.global_position + Vector3(2.0, 0.0, 0.0), 0.0)   # she was slow on the ground: brought beside him
	LJ.stand(v, hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
	await _physics(2)
	t = 0.0
	while not bool(vm.can_mount(slot)["ok"]) and t < 10.0:      # (a blow or a stumble takes its time first)
		await physics_frame
		t += 1.0 / float(Engine.physics_ticks_per_second)
	var by := "can %s, key at %s, state %d, swims %s, hp %.0f" % [vm.can_mount(slot), v.interact_target(), v.player_actor.fsm.state, v.player_actor.is_swimming, v.player_actor.hp]
	await _press(&"interact")
	var up1 := vm.is_mounted(slot)
	t = 0.0
	while up1 and v.player_actor.anim.getting_on != null and t < 10.0:      # she stands until he sits
		await physics_frame
		t += 1.0 / float(Engine.physics_ticks_per_second)
	v.player_ctrl.cam_yaw = hb.heading + PI
	_hold_key(&"move_forward", true)
	_hold_key(&"sprint", true)
	var speed1 := 0.0
	var drain1 := 0.0
	var top1 := 0.0
	for _f in 120:
		await physics_frame
		top1 = maxf(top1, hb.speed)
		speed1 = hb.rider_speed
		drain1 = hb.rider_drain
	_hold_key(&"sprint", false)
	_hold_key(&"move_forward", false)
	await _frames(20)
	await _press(&"interact")
	await _frames(40)
	var down_in := 40
	while vm.is_mounted(slot) and down_in < 600:             # with no room beside her she takes the last steps first, and then he gets off
		await process_frame
		down_in += 1
	print("  off her back after %d frames" % down_in)
	_gate("FIN9", called and vm.is_mounted(slot) == false and is_equal_approx(speed1, 1.12) and is_equal_approx(drain1, 1.0)
		and is_equal_approx(hb.rider_speed, 1.0),
		"Far Whistle: from %.0f m she hears and sets off toward him; Long Stride: ridden she runs at x1.12; Easy on Her (1b, not chosen) leaves her wind x1.0; off the saddle x1.0" % d_far,
		"called=%s arrived=%s in %.1f s; mounted=%s (%s); rider_speed %.2f drain %.2f; top %.2f -> %.2f m/s" % [str(called), str(arrived), came, str(up1), by, speed1, drain1, top0, top1])

	# ---- FIN10: quick save, quick load
	var keys := {"short.backstab_arc_deg": b.fx(slot, "short.backstab_arc_deg"), "ranged.arrow_speed_mult": b.fx(slot, "ranged.arrow_speed_mult"),
		"riding.call_radius_mult": b.fx(slot, "riding.call_radius_mult")}
	await _press(&"quick_save")
	await _frames(6)
	await _press(&"quick_load")
	await _frames(40)
	skl = ValleySkillBookLife.of(v)
	var b2: SkillBook = skl.book() if skl != null else null
	var kept := b2 != null
	if b2 != null:
		for pid: String in want:
			kept = kept and b2.has_perk(slot, pid)
	var back := {}
	if b2 != null:
		for k: String in keys:
			back[k] = b2.fx(slot, k)
	_gate("FIN10", kept and str(back) == str(keys) and float(keys["riding.call_radius_mult"]) == 2.0,
		"quick save and quick load keep every finesse choice and its numbers", "%s -> %s" % [str(keys), str(back)])
	await _end(j)


func _end(j: Dictionary) -> void:
	var launcher: Node = j.get("launcher", null)
	if launcher != null and is_instance_valid(launcher):
		if launcher.has_method(&"return_to_menu"):
			launcher.call(&"return_to_menu")
			await _frames(3)
		if launcher.get_parent() != null:
			launcher.get_parent().remove_child(launcher)
		launcher.free()
		await _frames(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _base_orphans
	_gate("FIN11", orphans <= 0, "zero orphan nodes after the launcher is torn down", str(orphans))
	print("SK FINESSE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
