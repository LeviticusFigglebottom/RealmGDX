extends SceneTree
## Play review item 22 (INBOX_Z): outlaws met on the road must strike. Fighters spawned by the road encounter have
## kind "bandit"; the crag camp's leash (40 m from the crag) used to send them home the moment they noticed the
## player, so nobody met on the road ever struck a blow. Now they are leashed to their own ground
## (valley_combat_encounters.gd, `f.has("side")`), and their kits (wild_encounters.json fighter_kits) strike for
## 20 (bandit_cleaver) and 12 (bandit_skirmisher).
##
## As a player: New Journey (LifeJourney.begin), the journey's encounter-rate setting at 3 (travel.encounter_rate,
## the journey settings' knob, as test_wild_encounters_journey does) so the walk is short; walk out along the
## longest road until toll-takers wait ahead, walk up, E (a key event through Input.parse_input_event), press
## "Fight them" on the card, then stand still and do nothing.
##   TT1  toll-takers wait on the road (two of them)
##   TT2  E opens their card and "Fight them" puts them on the road as fighters
##   TT3  ten seconds standing still beside them costs health
##   TT4  a new hero who keeps standing still falls (the time is printed: MEASURE time_to_fall_s)
## Planted faults that make TT3 fail: the old leash (`is_bandit` without `not f.has("side")`), or attack_damage 0
## in the two kits.
##
## Run: godot --headless --path game --script res://tests/wild/test_toll_takers_strike.gd

const LJ := preload("res://tests/life/life_journey.gd")
const STEP_M := 8.0
const MAX_LEGS := 40
const SEEDS := [12, 13, 14]           # New Journey seeds (the wizard's own setting); 12 meets two toll-takers on its first highwaymen

var checks := 0
var _last_seen: Variant = null
var _t0 := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		for _i in (3 if pressed else 4):
			await process_frame


## Walks the longest road out of town, to and fro, until toll-takers wait ahead ({} if none in MAX_LEGS legs).
## Anything else met on the way is gone round, as a player would: E, then the card's "Go round" (avoid).
func _find_toll_takers(v: LivingValley, wild: WildEncounters) -> Dictionary:
	var roads := wild.roads(v)
	var best := ""
	var best_len := 0.0
	for id: String in roads.keys():
		var span := float((roads[id] as Dictionary)["s1"]) - 95.0
		if span > best_len:
			best_len = span
			best = id
	if best == "":
		return {}
	var r0: Dictionary = roads[best]
	var s_lo := 95.0
	var s_hi := float(r0["s1"]) - 4.0
	await LJ.walk_to(self, v, _road_pt(v, wild, r0, s_lo), 0.0)
	var sc := s_lo
	var dir := 1.0
	var legs := 0
	while legs < MAX_LEGS:
		sc += dir * STEP_M
		if sc >= s_hi or sc <= s_lo:
			dir = -dir
			legs += 1
			sc = clampf(sc, s_lo, s_hi)
		await LJ.walk_to(self, v, _road_pt(v, wild, r0, sc), 0.0)
		var e := wild.live_of(v.local_slot)
		if not e.is_empty() and String(e.get("state", "")) == "waiting":
			var n := int((e.get("cast", {}) as Dictionary).get("count", 0))
			if e.get("id") != _last_seen:
				_last_seen = e.get("id")
				print("INFO leg %d, %.0f s: %s (%d) waits ahead" % [legs, (Time.get_ticks_msec() - _t0) / 1000.0, String(e["kind"]), n])
			if String(e["kind"]) == "highwaymen":
				return e
			# Anything else: walk up, E, "Go round" (every kind's card offers "avoid"), and on down the road.
			await LJ.walk_to(self, v, e["pos"], 1.6)
			await _key(KEY_E)
			if not LJ.press_card(v, "avoid"):
				await _key(KEY_ESCAPE)
			for _i in 4:
				await process_frame
	return {}


func _road_pt(v: LivingValley, wild: WildEncounters, r: Dictionary, s: float) -> Vector3:
	var xz: Vector2 = wild._road_xz(r, s)
	return LJ.ground(v, Vector3(xz.x, 0.0, xz.y))


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	var j: Dictionary = {}
	var v: LivingValley = null
	var wild: WildEncounters = null
	var e: Dictionary = {}
	var seed_used := 0
	for sd: int in SEEDS:
		j = await LJ.begin(self, "toll_takers_%d" % sd, "old_empire", sd)
		v = j.get("v")
		if not bool(j.get("ok", false)):
			break
		v.enable_autosave = false
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 3.0
		wild = ValleyLife.of(v).provider("wild") as WildEncounters
		e = {}
		if wild != null:
			e = await _find_toll_takers(v, wild)
		var n := int((e.get("cast", {}) as Dictionary).get("count", 0))
		print("INFO seed %d: %s" % [sd, ("toll-takers, %d of them" % n) if not e.is_empty() else "no toll-takers on the road"])
		if n == 2:
			seed_used = sd
			break
		await LJ.finish(self, j)
		e = {}
	_gate("TT0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	_gate("TT1", not e.is_empty(), "walking the road, two toll-takers wait ahead (seed %d)" % seed_used)
	if e.is_empty():
		await _end(j)
		return
	var slot := v.local_slot
	var hero := v.player_actor
	# ---- walk up, E, "Fight them"
	await LJ.walk_to(self, v, e["pos"], 1.6)
	await _key(KEY_E)
	var ids := LJ.card_ids(v)
	var pressed := LJ.press_card(v, "fight")
	for _i in 4:
		await physics_frame
	var fids: Array = wild.live_of(slot).get("fighters", [])
	_gate("TT2", "fight" in Array(ids) and pressed and fids.size() == 2 and String(wild.live_of(slot).get("state", "")) == "fighting",
		"E opens their card and 'Fight them' puts both on the road as fighters", "card %s, fighters %s" % [str(ids), str(fids)])
	# ---- stand still: no key, no block, no dodge
	var hz := Engine.physics_ticks_per_second
	var hp0 := float(hero.hp)
	var hp_max := float(hero.get(&"max_hp")) if hero.get(&"max_hp") != null else hp0
	var hp10 := hp0
	var fall_frame := -1
	var frame := 0
	while frame < hz * 60:
		await physics_frame
		frame += 1
		if frame == hz * 10:
			hp10 = float(hero.hp)
		if hero.is_down():
			fall_frame = frame
			if frame < hz * 10:
				hp10 = float(hero.hp)
			break
	var near := []
	for fid: Variant in fids:
		var f: Dictionary = v.combat_encounters._targets_by_id.get(String(fid), {})
		if not f.is_empty():
			near.append("%s %.1f m %s" % [String(fid), Vector2((f["pos"] as Vector3).x - hero.global_position.x, (f["pos"] as Vector3).z - hero.global_position.z).length(), String(f.get("state", ""))])
	_gate("TT3", hp10 < hp0, "ten seconds of standing still beside two toll-takers costs health",
		"hp %.0f -> %.0f (of %.0f)%s" % [hp0, hp10, hp_max, "" if hp10 < hp0 else ", fighters: " + str(near)])
	var t_fall := float(fall_frame) / float(hz) if fall_frame >= 0 else -1.0
	print("MEASURE time_to_fall_s %.2f (hp %.0f of %.0f at the first blow's start, two toll-takers: skirmisher + cleaver)" % [t_fall, hp0, hp_max])
	_gate("TT4", fall_frame >= 0, "a new hero who keeps standing still falls", "%.2f s" % t_fall)
	await _end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("TOLL-TAKERS STRIKE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
