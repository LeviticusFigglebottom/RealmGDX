extends SceneTree
## Cloud PR gate (PLAY_3DAYS, Dark Age: "few hearths are left alight, and the dark between them is hungry").
## New Journey, Dark Age, seed 11, by keys and card buttons.
##   HN01 what walks at night is decided by the rules: set by hand in any world they bring the same; The Old Empire has none
##   HN02 the journey begins in a small town, not the largest, and three of its five stalls stand bare and say so
##   HN03 the market has torches; he buys one at the stall's boards
##   HN04 the first evening: nothing comes before he has been told; then a sign is heard and said while they are still far
##        off, out of his sight and outside the lamps
##   HN05 what comes is real: it reaches him and hurts him
##   HN06 E lights the torch: they stand off its light, and nobody hurts him in it
##   HN07 F5 and F9 with them on the road: the same ones, as hurt, the dead dead, nobody twice, and his torch still burning
##   HN08 the town's lamps end it: they turn back, and nothing is set down in the streets
##   HN09 the road's wound is dealt to his body, not only told
##   HN10 dear food: two measures to a stranger, then no more that day; sold freely where nights are quiet
##   HN12 a torch burns down: it goes out, says so, and the stump is gone from his pack
##   HN13 in rain the key offers no torch, and the warning speaks of a lantern
##   HN11 planted fault: with the rules untold (the old hand-over) the same walk meets nothing
##
##   godot --headless --path game --script res://tests/pr/test_hungry_night.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const SP := preload("res://tests/stories/story_play_lib.gd")
const JK := preload("res://core/journey_knobs.gd")

var v: LivingValley
var said: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _said(part: String) -> bool:
	return part != "" and said.any(func(t: String) -> bool: return t.contains(part.left(40)))


func _hn() -> HungryNight:
	return HungryNight.of(v)


func _rec() -> Dictionary:
	return HungryNight.record(v.session, v.local_slot)


func _pack() -> HungryNight.Pack:
	return _hn()._packs.get(v.local_slot) as HungryNight.Pack


func _torches() -> int:
	var g := v.valley_gear.gear
	return g.ledger.list_items(g.slot).filter(func(it: ItemModel) -> bool: return it.base_id.ends_with("torch")).size()


## Up and down the highroad outside the town, at a walk, until `done` or `frames` have gone. Returns the frames walked.
var _s := 0.0
var _dir := 1.0

func _pace(done: Callable, frames: int) -> int:
	var road: Dictionary = (ValleyLife.of(v).provider("wild") as WildEncounters).roads(v)["east_caravan_highroad"]
	var lo := 0.0
	while WildEncounters._road_xz(road, lo).length() < 100.0:
		lo += 2.0
	var hi := float(road["s1"]) - 4.0
	_s = clampf(_s, lo, hi)
	for i in frames:
		if bool(done.call()):
			return i
		_s += _dir * LJ.WALK_MPS / 60.0
		if _s > hi or _s < lo:
			_dir = -_dir
			_s = clampf(_s, lo, hi)
		var q := WildEncounters._road_xz(road, _s)
		var to := WildEncounters._road_xz(road, _s + _dir * 3.0)
		LJ.stand(v, Vector3(q.x, 0.0, q.y), Vector3(to.x, 0.0, to.y))
		await physics_frame
	return frames


func _go() -> void:
	await process_frame
	var u = U.new("hungry_night")
	var by := {"none": HungryNight.kinds_for({}), "wild": HungryNight.kinds_for({"monsters.pressure": "very_high"}), "dead": HungryNight.kinds_for({"monsters.undead": "plentiful"}),
		"quiet": HungryNight.kinds_for({"monsters.pressure": "very_high", "monsters.night_bonus": 0.0}), "empire": HungryNight.kinds_for(JK.preset_rules("old_empire")), "dark": HungryNight.kinds_for(JK.preset_rules("dark_age"))}
	u.check(by["none"].is_empty() and by["empire"].is_empty() and by["quiet"].is_empty() and by["wild"] == ["hounds"] and by["dead"] == ["dead"] and by["dark"] == ["dead", "hounds"], "HN01 the rules decide what walks", by)
	var p := SP.new(self, "hungry_night")               # by the wizard's own buttons: the place he begins in is chosen there
	var ok: bool = await p.boot(11, "", KEY_1, true, "dark_age")
	v = p.v
	if not ok:
		u.check(false, "New Journey boots")
		quit(u.finish())
		return
	var hook := v.hud.shown_hook
	v.hud.shown_hook = func(t: String) -> void:
		said.append(t)
		if hook.is_valid():
			hook.call(t)
	await _town(u)
	await _night(u)
	await _wound(u)
	await p.finish()
	quit(u.finish())


## The sky and the Chronicle on together to `minute` of the day, as a stay behind a door does it (FlagonDoor.pass_time).
func _till(minute: int) -> void:
	var now := int(WildEncounters.hour_of(v) * 60.0)
	FlagonDoor.of(v).pass_time(now, posmod(minute - now, 1440))
	await _frames(20)


# ------------------------------------------------------------------ the town

func _town(u: Object) -> void:
	var ch: Object = v.session.chronicle
	var most := 0
	var here := {}
	for t: Dictionary in ch.call(&"get_settlements"):
		most = maxi(most, int(t["population"]))
		if int(t["id"]) == int(v.session.active_settlement_id):
			here = t
	await _till(10 * 60)
	await _frames(60)
	for _i in 600:                                      # the square is redrawn on worker threads
		if (ValleySiegeLook.of(v).look.get("stalls", []) as Array).size() == 3:
			break
		await _frames(1)
	var look := ValleySiegeLook.of(v)
	var dp: Object = v._deeds_presenter()
	var bare_lines := 0
	for i in 5:
		var at: Vector3 = dp.call(&"stall_front_at", i, 0.0)
		if ValleySiegeLook.bare_at(v, at):
			LJ.stand(v, at)
			bare_lines += 1 if String(dp.call(&"closed_stall_line")) == HungryNight._w("stall_bare") else 0
	u.check(int(here["population"]) >= JK.HOME_MIN_PEOPLE and int(here["population"]) <= JK.HARD_HOME_MOST and most > int(here["population"]) * 2 and look.bare.size() == 3 and bare_lines == 3,
		"HN02 a small town with bare stalls", [here.get("population"), most, look.bare, look.look.get("shutters", []), bare_lines])
	var shop := ItemTrade.open(v.session, v.local_slot, "market")
	var on: Array = shop.stock.filter(func(it: ItemModel) -> bool: return it.base_id.ends_with("torch"))
	v.session.surfaces.credit_coin(v.local_slot, 40)  # theme-lint: ok (existing one-purse API name)
	v.session.purse.adopt(v.local_slot)
	var had := _torches()
	var cost := shop.ask(on[0]) if not on.is_empty() else -1
	var got: Dictionary = shop.buy(on[0]) if not on.is_empty() else {}
	u.check(on.size() >= 1 and bool(got.get("ok", false)) and _torches() == had + 1 and cost <= 6, "HN03 a torch from the stall", [on.size(), cost, got, _torches()])
	# HN10: the stall's own purchase door.
	var mult: Dictionary = v.session.surfaces.market["price_mult_bp"]
	var was: Variant = mult.get(&"grain", 10000)
	mult[&"grain"] = 30000
	v.session.surfaces.credit_coin(v.local_slot, 200)  # theme-lint: ok (existing one-purse API name)
	var lines: Array = []
	for _i in 3:
		lines.append(String(dp.call(&"buy_good", &"grain")))
	var ov: Dictionary = v.session.game_session.config_overrides
	v.session.game_session.config_overrides = {}
	lines.append(str(dp.call(&"spoken_for", &"grain")))
	v.session.game_session.config_overrides = ov
	mult[&"grain"] = was
	u.check(lines[0].begins_with("You buy") and lines[1].begins_with("You buy") and lines[2] == HungryNight._w("spoken_for") and lines[3] == "false", "HN10 two measures to a stranger", lines)


# ------------------------------------------------------------------ the night

func _night(u: Object) -> void:
	var a := v.player_actor
	# HN11 first, while nobody has told him anything: the same road without its rules.
	await _till(ceili(DayLight.clock_hour(20.5) * 60.0) + 5)      # five minutes into the dark, whatever the season
	await _frames(20)
	var ov: Dictionary = v.session.game_session.config_overrides
	v.session.game_session.config_overrides = {}
	(WildEncounterLog.of(v.session).slot(v.local_slot) as Dictionary).erase("night")
	_hn().wood_on = false                               # cloud WE: a world without hungry nights has the wood's own (test_we_wood_night)
	var n0 := _hn().met.size()
	await _pace(func() -> bool: return _pack() != null, 2400)
	u.check(HungryNight.is_dark(WildEncounters.hour_of(v)) and _pack() == null and _hn().met.size() == n0 and not (WildEncounterLog.of(v.session).slot(v.local_slot) as Dictionary).has("night"), "HN11 planted fault: rules untold, an empty road", WildEncounters.hour_of(v))
	v.session.game_session.config_overrides = ov
	_hn().wood_on = true
	said.clear()
	v.set_live_weather("clear")                        # a dry night: HN13 is the wet one
	await _till(ceili(DayLight.clock_hour(20.5) * 60.0) + 5)      # five minutes into the dark, whatever the season
	await _frames(20)
	# HN04
	await _pace(func() -> bool: return int(_rec()["told"]) >= 0, 600)
	var told := int(_rec()["told"])
	var early := _pack() != null
	var told_away := not HungryNight.by_houses(v, a.global_position)       # cloud WE: no farm door is barred where no house is near; the same is said without one
	await _pace(func() -> bool: return _pack() != null, 7200)
	var b := _pack()
	if b == null:
		u.check(false, "HN04 somebody comes", _rec())
		return
	var kind := String(_rec()["live"]["kind"])
	var gap := b.nearest_m(a.global_position)
	var fwd := Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	var fair := b.occupants.all(func(r: Dictionary) -> bool:
		var p := b.cell_to_world(r.cell as Vector3)
		var to := Vector3(p.x - a.global_position.x, 0.0, p.z - a.global_position.z)
		return not HungryNight.in_the_lamps(v, p) and (to.length() >= 50.0 or fwd.dot(to.normalized()) < 0.35))
	await _frames(3)
	u.check(told >= 0 and (_said(HungryNight._w("told_far")) if told_away else _said(HungryNight._w("told_outside"))) and not early and int(_rec()["live"]["born"]) - told >= 18 and gap > 30.0 and fair and _said(HungryNight._kw(kind, "sign")),
		"HN04 told, then a sign, then they come from far off", [told, _rec(), gap, fair, said])
	print("the night brings: %s x%d, %.0f m off" % [kind, b.occupants.size(), gap])
	# HN05: he stands and lets them come.
	a.vitals.hp = a.vitals.max_hp
	var frames := 0
	while frames < 4200 and a.vitals.hp >= a.vitals.max_hp and is_instance_valid(b) and _pack() == b:
		frames += 1
		await physics_frame
	var hurt := a.vitals.max_hp - a.vitals.hp
	u.check(hurt > 4.0, "HN05 what comes bites", [hurt, frames, b.nearest_m(a.global_position) if is_instance_valid(b) else -1.0])
	# HN13: in rain no torch is offered, for none would catch.
	a.vitals.hp = a.vitals.max_hp
	v.set_live_weather("rain")
	var wet := v.interact_prompt()
	var wet_words := HungryNight._w("told_wet").contains("rain") and HungryNight._w("told_outside_wet").contains("torch won't hold") and HungryNight._w("told_far_wet").contains("lantern")
	v.set_live_weather("clear")
	u.check(not wet.contains("torch") and wet_words and v.interact_prompt().contains("torch"), "HN13 no torch in the rain", [wet, v.interact_prompt()])
	# HN06
	a.vitals.hp = a.vitals.max_hp
	var had := _torches()
	var prompt := v.interact_prompt()
	await LJ.press(self, v, &"interact")
	await _frames(40)
	var used := had - _torches()
	await _frames(120)                                  # what was already in the air lands
	a.vitals.hp = a.vitals.max_hp
	var near := INF
	for _i in 900:
		await physics_frame
		if _pack() == b:
			near = minf(near, b.nearest_m(a.global_position))
	u.check(prompt.contains("Light the pitch torch") and used == 0 and WeHandLight.burning(v) and _rec().get("lit") is Dictionary and _pack() == b and b.held and near > 3.0 and a.vitals.hp >= a.vitals.max_hp - 0.01 and _said(HungryNight._kw(kind, "held")),
		"HN06 a light keeps them off", [prompt, used, _rec().get("lit"), near, a.vitals.hp, said.slice(-4)])
	# HN07: one of them is dead, one is hurt; then F5 and F9.
	var r0: Dictionary = b.occupants[0]
	var r1: Dictionary = b.occupants[1]
	b._damage_occupant(r0, 9999.0, "crush", v.local_slot, Vector3.FORWARD, 0, "test")
	(r1.ai as MonsterAI).hp = 31.0
	r1.hurt_by_slot = -1
	await _frames(30)
	var before := b.rows()
	var count := b.occupants.size()
	await LJ.press(self, v, &"quick_save")
	await _frames(20)
	await _pace(func() -> bool: return false, 240)       # he walks on after the save: this is undone
	await LJ.press(self, v, &"quick_load")
	await _frames(60)
	a = v.player_actor
	var c := _pack()
	var after: Array = c.rows() if c != null else []
	var moved := 0.0
	for i in mini(after.size(), before.size()):
		if before[i].has("at") and after[i].has("at"):
			moved = maxf(moved, HungryNight._at(before[i]["at"]).distance_to(HungryNight._at(after[i]["at"])))
	var wm: WildMonsters = v.world.wild_monsters
	u.check(c != null and c != b and after.size() == count and bool(after[0].get("dead", false)) and int(after[1].get("hp_m", 0)) == int(before[1].get("hp_m", 0)) and wm.visitors.size() == 1 and moved < 9.0
		and _rec().get("lit") is Dictionary and WeHandLight.burning(v) and wm.find_children("Wild_night_*", "", false, false).size() == 1, "HN07 a load brings the same ones once", [before, after, wm.visitors.size(), moved, _rec()])
	# HN08
	LJ.stand(v, Vector3(6.5, 0.0, -20.0))
	await _frames(40)
	var ended := String((_hn().met[-1] as Dictionary)["how"]) if not _hn().met.is_empty() else ""
	for _i in 3600:
		if _pack() == null:
			break
		await physics_frame
	await _frames(1200)
	u.check(ended == "home" and _pack() == null and not _rec().has("live") and wm.visitors.is_empty(), "HN08 the lamps end it", [ended, _hn().met, _rec()])
	# HN12
	said.clear()
	var torches := _torches()
	var burnt := _rec().get("lit") is Dictionary
	if burnt:
		_rec()["lit"]["until"] = roundi(WildEncounters.now_min(v))
	await _frames(60)
	u.check(burnt and _torches() == torches - 1 and not WeHandLight.burning(v) and not _rec().has("lit") and _said("The torch gutters"), "HN12 a torch is used up", [burnt, torches, _torches(), _rec(), said])


## HN09: the beast on its kill, waited beside in the dark, by its card.
func _wound(u: Object) -> void:
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var a := v.player_actor
	a.vitals.hp = a.vitals.max_hp
	var e := {"kind": "beast_on_kill", "vars": {}, "pos": a.global_position, "id": 1}
	wild.apply_effects(v, v.local_slot, e, "wait", {"hp": -18})
	var one := a.vitals.max_hp - a.vitals.hp
	a.vitals.hp = 5.0
	wild.apply_effects(v, v.local_slot, e, "wait", {"hp": -18})
	u.check(is_equal_approx(one, 18.0) and is_equal_approx(a.vitals.hp, 1.0), "HN09 the road's wound is his body's", [one, a.vitals.hp])
	a.vitals.hp = a.vitals.max_hp
