extends SceneTree
## Cloud SK magic, part foes, live (docs/cloud/sk/MAGIC.md "Foes by the same rules"): a hedge-caster met on the road from
## New Journey and fought with the player's own keys (move, block, attack, interact through Input; the encounter card's
## button). His rules without a valley, a ward, a wall, dodge frames and the lich are test_sk_magic_foes_keys.gd.
## Seeded and placed, said here:
##   - the slot's road log is given one earlier fight (the first is never against a caster; MF1 checks that first);
##   - toll-takers are put ahead on the road as test_wild_encounters_journey does (the draw of what waits there is that
##     test's), and the encounter's number is moved on to the next whose own draws put one among them who casts unprovoked;
##   - once he is met, his friends are taken off the field, so what lands is his;
##   - the hero is healed between the parts, and all through MF6.
##   MF0  New Journey (hybrid) boots
##   MF1  E and "Fight them" put a hedge-caster on the road, staff in hand, with two unlike spells (planted: with no fight
##        behind the player, or npc_casters set to none, the same encounter has none)
##   MF2  he winds up in the open: the lock-on row says "windup" for at least a second, its fraction climbs, the light at
##        his hand grows and its sound beats; then the bolt hits the hero who stands still, once, for its damage less what
##        his armour turned (planted: a bolt that reaches nobody costs him nothing)
##   MF3  the walk key pressed as the bolt leaves the hand: it misses, and it flew at the speed its row says (planted: a bolt eight times as fast does not)
##   MF4  the block key: the guard takes it for stamina (planted: with his back to it, it does not)
##   MF5  the attack key while he winds up: the spell breaks, its Will is spent, he is open (planted: a scratch breaks nothing)
##   MF6  he runs dry: no spell until his Will comes back (planted: a caster whose Will is topped up does not)
##   MF8  with part "bodies" in the tree (SpellField): a ward raised between them takes his bolt (planted: once it is gone
##        the bolt lands whole). Without that part it says NOTE and is not counted
##   MF7  he falls, and what he leaves is a staff
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_foes.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley
var ce: ValleyCombatEncounters
var f: Dictionary
var c: FoeCaster
var events: Array[Dictionary] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(520.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 520 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	for a: StringName in [&"move_right", &"move_forward", &"block", &"sprint"]:
		_hold(a, false)
	await LJ.finish(self, j)
	print("sk_magic_foes: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 8 else 0)


func _hold(action: StringName, on: bool) -> void:
	Input.parse_input_event(LJ.action_event(action, on))


func _heal() -> void:
	v.player_actor.vitals.reset()


## The camera and the hero turned on him, as a player keeps his foe in view.
func _watch(back := false) -> void:
	var at: Vector3 = f["pos"]
	var d := at - v.player_actor.global_position
	v.player_ctrl.cam_yaw = atan2(d.x, d.z) + (0.0 if back else PI)
	LJ.face(v, v.player_actor.global_position - d if back else at)


## Waits (the hero watching him) until `cond`, at most `secs` of play. True when it came.
func _until(cond: Callable, secs: float, back := false, each := Callable()) -> bool:
	var t0 := ce.sim_time
	var wall := Time.get_ticks_msec()
	while ce.sim_time - t0 < secs and Time.get_ticks_msec() - wall < 90000:
		_watch(back)
		if each.is_valid():
			each.call()
		if cond.call():
			return true
		await process_frame
	return false


func _bolt() -> Dictionary:
	for r: Dictionary in ce._enemy_arrows:
		if r.has("spell") and is_instance_valid(r.node) and (r.node as RangedArrowProjectile).is_flying():
			return r
	return {}


## Back to a good distance for a bolt, his hands empty, his Will whole: the next part starts clean.
func _fresh() -> void:
	_heal()
	await _until(func() -> bool: return _bolt().is_empty() and c.casting.is_empty() and c._touches.is_empty(), 12.0)
	_heal()
	c.will = c.will_max
	c.dry = false
	var p := v.player_actor.global_position
	var d := (f["pos"] as Vector3) - p
	d.y = 0.0
	LJ.stand(v, (f["pos"] as Vector3) - d.normalized() * 10.0, f["pos"])
	events.clear()
	await J.frames(self, 4)


## Waits for his next bolt to leave the hand; returns its record. `k`: its speed times this (planted faults).
func _next_bolt(k := 1.0, each := Callable()) -> Dictionary:
	if not await _until(func() -> bool: return not _bolt().is_empty(), 14.0, false, each):
		return {}
	var r := _bolt()
	if k != 1.0:
		(r.node as RangedArrowProjectile).velocity *= k
	return r


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_foes")
	v = j.get("v")
	_gate("MF0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	v.enable_autosave = false
	ce = v.combat_encounters
	ce.enemy_attack_resolved.connect(func(e: Dictionary) -> void:
		if String(e.get("source", "")) == "enemy_spell":
			events.append(e.duplicate()))
	if not await _meet():
		await _end(j)
		return
	await _stands()
	await _steps()
	await _guards()
	await _breaks()
	await _dry()
	await _warded()
	await _falls()
	await _end(j)


func _meet() -> bool:
	var slot := v.local_slot
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var roads := wild.roads(v)
	var best := ""
	for id: String in roads.keys():
		if best == "" or float(roads[id].s1) > float(roads[best].s1):
			best = id
	var xz: Vector2 = wild._road_xz(roads[best], minf(150.0, float(roads[best].s1) - 40.0))
	await LJ.walk_to(self, v, LJ.ground(v, Vector3(xz.x, 0.0, xz.y)), 0.0)
	if not wild.live_of(slot).is_empty():
		wild._clear(v, slot)
	var fs: Dictionary = (WildEncounterDirector.doc().kinds as Dictionary).highwaymen.fighters
	var sd := WildEncounters._seed(v.session)
	var log := WildEncounterLog.of(v.session)
	var st := log.slot(slot)
	var id := int(st["seq"])
	id = J.next_band(v, "highwaymen", "first", 3, id)      # (one who throws whatever he has: who does not is test_sk_magic_temper_live's)
	var never := FoeCaster.on_road(fs, 4, wild._fights_before(v, slot), sd, id, {}).is_empty() \
		and FoeCaster.on_road(fs, 4, 1, sd, id, {"magic.npc_casters": "none"}).is_empty()
	st["seq"] = id
	log.record(slot, {"id": 0, "kind": "highwaymen", "tick": 0, "road": best, "choice": "fight", "outcome": "", "trace": "fought", "money_delta": 0}, WildEncounters._pacing())
	var place := wild.place_info(v, v.player_actor.global_position)
	var e := wild._make(v, "highwaymen", wild.read_world(v, place), place, {}, 9001, WildEncounters.now_min(v))
	(e["cast"] as Dictionary)["count"] = 3
	wild._live[slot] = e
	await LJ.walk_to(self, v, e["pos"], 1.6)
	await LJ.press(self, v, &"interact")
	var pressed := LJ.press_card(v, "fight")
	await J.frames(self, 4)
	var ids: Array = wild.live_of(slot).get("fighters", [])
	for i: Variant in ids:
		var r: Dictionary = ce._targets_by_id.get(String(i), {})
		if r.has("caster"):
			f = r
	var ok := pressed and not f.is_empty()
	if ok:
		c = FoeCaster.of(f)
		for i: Variant in ids:
			if String(i) != String(f["id"]):
				ce.remove_battle_fighter(String(i))
	_gate("MF1", ok and never and ids.size() >= 2 and String(f["archetype"]) == "spell_staff" and f["weapon_node"] != null and c.spells.size() == 2 and c.spells[0].school != c.spells[1].school,
		"a hedge-caster is among the toll-takers, not in a first fight", "encounter %d, %d fighters, '%s' with %s" % [id, ids.size(), f.get("display_name", ""), str(c.spells.map(func(s: Dictionary) -> String: return s.id)) if ok else "-"])
	return ok


func _stands() -> void:
	await _fresh()
	var seen := {"s": 0.0, "last": ce.sim_time, "frac": [], "glow": 0.0, "wound": 0.0}
	c.stats.beats = 0
	var look := func() -> void:
		var now := ce.sim_time
		for r: Dictionary in v._lock_on_candidates():
			if String(r.id) == String(f["id"]) and String(r.state) == "windup":
				seen.s += now - float(seen.last)
				(seen.frac as Array).append(float(r.windup_frac))
				seen.wound = float(r.windup_sec)
				seen.glow = maxf(seen.glow, (f["actor"] as EncounterActor).anim.cast_charge)
		seen.last = now
	var rec := await _next_bolt(1.0, look)
	var beats := int(c.stats.beats)
	var climbs := true
	for i in range(1, (seen.frac as Array).size()):
		climbs = climbs and float(seen.frac[i]) >= float(seen.frac[i - 1])
	var hp0 := v.player_actor.hp
	await _until(func() -> bool: return not events.is_empty(), 4.0)
	var lost := hp0 - v.player_actor.hp
	await J.frames(self, 20)
	var sp: Dictionary = rec.get("spell", {})
	var turned := float(v.player_actor.last_hit.get("turned", 0.0))
	var want := float(sp.get("damage", 0.0)) * (1.0 - turned)
	var hits := events.size()
	var ev: Dictionary = events[0] if hits > 0 else {}
	await _fresh()
	var keep: float = FoeCaster.rules().hit_m
	FoeCaster.rules()["hit_m"] = -1.0                      # planted: it reaches nobody
	await _next_bolt()
	hp0 = v.player_actor.hp
	await _until(func() -> bool: return _bolt().is_empty(), 3.0)
	FoeCaster.rules()["hit_m"] = keep
	var planted := v.player_actor.hp >= hp0 and events.is_empty()
	_gate("MF2", float(seen.s) >= 1.0 and float(seen.wound) >= 1.0 and climbs and (seen.frac as Array).size() > 3 and float(seen.glow) > 0.8 and beats >= 3
		and hits == 1 and String(ev.get("result", "")) == "hit" and absf(float(ev.damage_applied) - want) < 0.1 and lost >= want - 0.2 and planted,
		"his wind-up is seen on the lock-on row and his bolt hits one who stands, once",
		"shown %.2f s of %.2f, light %.2f, %d beats; %s for %.1f of %.1f (armour turned %.0f%%), %d hits; planted: nothing lost %s" % [seen.s, seen.wound, seen.glow, beats,
			sp.get("id", ""), float(ev.get("damage_applied", 0.0)), float(sp.get("damage", 0.0)), turned * 100.0, hits, planted])


## Walks aside by the key from the frame the bolt is in the air; returns the hero's loss and how far he stood from it.
func _walk_off(k: float) -> Array:
	await _fresh()
	var rec := await _next_bolt(k)
	if rec.is_empty():
		return [-1.0, 0.0, "no bolt", 0, 0.0, 1.0]
	var hp0 := v.player_actor.hp
	var p0 := v.player_actor.global_position
	var far := p0.distance_to(rec.from)
	var node := rec.node as RangedArrowProjectile
	var b0 := node.global_position
	var t0 := ce.sim_time
	var mps := [0.0]
	_hold(&"move_right", true)
	await _until(func() -> bool:
		if is_instance_valid(node) and node.is_flying() and ce.sim_time > t0 + 0.2:
			mps[0] = node.global_position.distance_to(b0) / (ce.sim_time - t0)
		return _bolt().is_empty() or not events.is_empty(), 3.0)
	_hold(&"move_right", false)
	var out := [hp0 - v.player_actor.hp, v.player_actor.global_position.distance_to(p0), "%s from %.1f m: %s" % [(rec.spell as Dictionary).id, far, String(rec.get("result", "flew by"))], events.size(), mps[0], float((rec.spell as Dictionary).speed_mps)]
	await J.frames(self, 10)
	return out


func _steps() -> void:
	var a := await _walk_off(1.0)
	var b := await _walk_off(8.0)
	_gate("MF3", float(a[0]) <= 0.0 and float(a[0]) > -1.0 and int(a[3]) == 0 and float(a[1]) > 0.8 and absf(float(a[4]) - float(a[5])) < 0.5 and float(b[0]) > 0.0, "he walks out of its way by the key",
		"%s, at %.1f m/s (its row says %.1f), walked %.1f m; planted: %s, walked %.1f m, lost %.1f" % [a[2], a[4], a[5], a[1], b[2], b[1], b[0]])


func _guards() -> void:
	var got: Array = []
	for back: bool in [false, true]:
		await _fresh()
		await _next_bolt()
		var st0 := v.player_actor.vitals.stamina
		var hp0 := v.player_actor.hp
		_hold(&"block", true)
		await _until(func() -> bool: return not events.is_empty(), 3.0, back)
		got.append([String(events[0].result) if not events.is_empty() else "none", st0 - v.player_actor.vitals.stamina, hp0 - v.player_actor.hp])
		_hold(&"block", false)
		await J.frames(self, 10)
	_gate("MF4", got[0][0] == "blocked" and float(got[0][1]) > 0.0 and float(got[0][2]) < float(got[1][2]) and got[1][0] == "hit", "a raised guard takes it for stamina, one turned away does not",
		"[result, stamina, hp] %s; planted, back turned: %s" % [str(got[0]), str(got[1])])


func _breaks() -> void:
	await _fresh()
	# up to him, as he gathers, with the walk and run keys; the attack key at arm's length
	await _until(func() -> bool: return String(f["state"]) == "windup", 14.0)
	var n0 := int(c.stats.loosed)
	ce._apply_damage_to_target(f, {"raw_damage": 4.0, "poise_damage": 0.0, "attacker_slot": v.local_slot})
	await J.frames(self, 3)
	var scratch := String(f["state"]) == "windup" and not c.casting.is_empty()
	await _fresh()
	var b0 := int(c.stats.broken)
	var tries := 0
	var will_at := 0.0
	_hold(&"move_forward", true)
	_hold(&"sprint", true)
	var t0 := ce.sim_time
	var running := true
	while int(c.stats.broken) == b0 and ce.sim_time - t0 < 40.0 and tries < 12:
		_watch()
		_heal()
		c.will = maxf(c.will, 20.0)
		c.dry = false
		var d := Vector2(v.player_actor.global_position.x - (f["pos"] as Vector3).x, v.player_actor.global_position.z - (f["pos"] as Vector3).z).length()
		if running != (d > 1.5):
			running = d > 1.5
			_hold(&"move_forward", running)
			_hold(&"sprint", running)
		if d < 2.0 and String(f["state"]) == "windup" and not v.player_actor.fsm.is_attack():
			tries += 1
			will_at = c.will
			_hold(&"attack", true)
			await process_frame
			_hold(&"attack", false)
		await process_frame
	_hold(&"move_forward", false)
	_hold(&"sprint", false)
	var after := c.will
	var open := float(f.get("stagger_t", 0.0)) if String(f["state"]) == "staggered" else 0.0
	_gate("MF5", scratch and int(c.stats.broken) == b0 + 1 and open >= 0.8 and c.casting.is_empty() and after <= will_at + 2.0, "a blow of the attack key breaks his spell and opens him; a scratch does not",
		"%d swings, last hit %.1f, open %.2f s, Will %.1f of %.0f" % [tries, float(ce._last_hit_event.get("damage", 0.0)), open, after, c.will_max])


func _dry() -> void:
	f["hp"] = f["max_hp"]
	await _fresh()
	var topped := func() -> void:
		_heal()
		c.will = c.will_max
	var n0 := int(c.stats.begun)
	var never := not await _until(func() -> bool: return c.dry, 16.0, false, topped)
	var topped_casts := int(c.stats.begun) - n0
	await _fresh()
	n0 = int(c.stats.begun)
	var t0 := ce.sim_time
	var ran := await _until(func() -> bool: return c.dry and c.casting.is_empty(), 30.0, false, _heal)
	var took := ce.sim_time - t0
	var n1 := int(c.stats.begun)
	var had := c.will
	var again := await _until(func() -> bool: return int(c.stats.begun) > n1, 40.0, false, _heal)      # (he may begin in the very tick it is back)
	var pause := ce.sim_time - t0 - took
	_gate("MF6", never and ran and again and had < float(c.row.wake_frac) * c.will_max and pause > 5.0, "his Will runs dry; he casts nothing until it is back",
		"%d spells in %.1f s, then none for %.1f s, then again; planted, topped up: %d spells and not dry" % [n1 - n0, took, pause, topped_casts])


## The ward is laid by the bodies part's own strike (a written ward's recipe; the writing and the key are its tests').
func _warded() -> void:
	if not ResourceLoader.exists(FoeCaster.FIELD_PATH):
		print("NOTE MF8 no SpellField in this tree: the ward is proven with a stand-in only (test_sk_magic_foes_keys FK8e, FK11d)")
		return
	f["hp"] = f["max_hp"]
	var field: Object = (load(FoeCaster.FIELD_PATH) as Object).call(&"of", v)
	var got: Array = []
	for up: bool in [true, false]:
		await _fresh()
		await _next_bolt()
		if up:
			var p := v.player_actor.global_position
			var d := (f["pos"] as Vector3) - p
			d.y = 0.0
			field.call(&"strike", v.local_slot, {"substance": "heat", "form": "ward", "modifiers": [], "counters": []}, p, p + d.normalized() * 1.0)
		var hp0 := v.player_actor.hp
		await _until(func() -> bool: return _bolt().is_empty(), 4.0)
		got.append([bool(v.player_actor.last_hit.get("warded", false)), hp0 - v.player_actor.hp])
		v.session.m9_spell_bridge._wards.clear()
		await J.frames(self, 20)
	_gate("MF8", got[0][0] and float(got[0][1]) < float(got[1][1]) * 0.7 and not got[1][0] and float(got[1][1]) > 0.0, "a ward between them takes his bolt; without it the bolt lands",
		"[warded, lost] %s; planted, the ward gone: %s" % [str(got[0]), str(got[1])])


func _falls() -> void:
	var drops: Array[Dictionary] = []
	ce.loot_dropped.connect(func(d: Dictionary) -> void: drops.append(d))
	ce._apply_damage_to_target(f, {"raw_damage": 500.0, "poise_damage": 50.0, "attacker_slot": v.local_slot})
	await J.frames(self, 10)
	var plan: Array = ItemSources.foe_plan(String(drops[0].archetype), String(drops[0].material_tier), "", int(drops[0].foe_no), ce.world_seed) if not drops.is_empty() else []
	_gate("MF7", not bool(f["alive"]) and drops.size() == 1 and String(drops[0].archetype) == "spell_staff" and not plan.is_empty() and String(plan[0].base).contains("staff") and _bolt().is_empty(),
		"he falls and leaves his staff (a killing blow by the test)", str(plan.map(func(r: Dictionary) -> String: return r.base)))
