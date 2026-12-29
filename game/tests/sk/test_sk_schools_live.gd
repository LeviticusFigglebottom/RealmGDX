extends SceneTree
## Cloud SK, the schools of the country, lived (docs/cloud/sk/reach/schools.md): New Journey by its buttons, the country on, then by the keys:
## E at a house, the card's buttons, his weapon, crouching, F5 and F9.
## Set, said here: the seed (1: two villages and a city; part=hamlet begins the Frontier Colonies, which have one); the purse is filled; he runs in a straight line (town_drive.gd) or is set down where a
## walk would be kilometres; the hours are let run by the wait's own rule; herbs are put in the pack as gathered; one theft nobody saw is
## told to the skill book as the theft itself tells it (lifting is test_life_thief_country's).
##   part=yard    SL0 the country has its teachers   SL1 the yard's house offers them, and the first thing asked is a proof: three heavy blows by
##                the button, light ones and blows far off do not count   SL2 a lesson: coin, hours, the level the card named; none more that day
##                SL3 after the second the step: three more, and from the last on a blow costs him less, in the very number the arm goes by
##                SL4 F5 and F9 keep pupil, lessons and step   SL5 the next day's greeting speaks of it; a counter names who teaches what
##   part=hamlet  SL6 the one person of a hamlet, by E in the street: herbs, a lesson; the hamlet's talk names them
##   part=night   SL7 the back room by day says nothing of it, by night with somebody by neither, alone it does; asks a theft nobody can name; then
##                teaches, wanted or not   SL8 the temple: three hours' work, then Sanctity is in his book
##   part=drills  the other drills, each begun as the card begins it and done by the keys: SL10 the bow: a shot let go too soon does not count,
##                three at full draw do   SL11 crouching along beside somebody; upright, or with nobody near, it does not count
##                SL12 a run   SL13 spells of the kind, out of town, by the cast key; and each time the step's number is his
##                SL14 what the library's card sells as a lesson teaches
##   part=saddle  SL15 the saddle: Bramble given and led out by the stable, mounted by E; the metres ridden with the keys held show him the quiet
##                seat, and she tires more slowly from then on, by the number her body goes by
##   SL9  the walk came to its end (a SCRIPT ERROR ends a part before it)
## Planted: SK_SCHOOL_FAULT as in test_sk_schools.gd; NOSTEP=1 gives the step no number.
## Run: godot --headless --path game --script res://tests/sk/test_sk_schools_live.gd -- part=yard   (each part some minutes, 3 GB)

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const FP := preload("res://tests/sk/test_sk_schools.gd")
const J := preload("res://tests/sk/sk_magic_journey.gd")
const LEAST := {"look": 2, "yard": 7, "hamlet": 5, "night": 5, "drills": 7, "saddle": 3}

var D: RefCounted
var v: LivingValley
var tl: TownLife
var sc: ValleySchools
var b: SkillBook
var slot := 0
var checks := 0
var fails := 0
var part := "yard"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(1100)])


func _end() -> void:
	await D.finish()
	print("SK schools live, %s: %d/%d checks passed" % [part, checks - fails, checks])
	quit(1 if fails > 0 or checks < int(LEAST[part]) else 0)


func _to(hour: float) -> void:
	ValleyOrientation.pass_minutes(v, int(fposmod(hour - TownLife.hour_of(v), 24.0) * 60.0))
	await D.frames(30)


func _coin() -> int:
	return TownLife.money_of(v.session, slot)


func _spec() -> Dictionary:
	return sc.last_spec if sc._card != null and is_instance_valid(sc._card) and sc._card.is_open() else {}


func _row(id: String) -> Dictionary:
	for c: Dictionary in _spec().get("choices", []):
		if String(c["id"]) == id:
			return c
	return {}


func _all() -> Array:
	var out: Array = []
	for e: Dictionary in tl.towns(v):
		out.append_array(sc.teachers(v, String(e["town"]["sid"])))
	return out


## The key at the door of `t`'s house, then the row that asks them. "" or what is wrong.
func _ask_at_house(t: Dictionary) -> String:
	var biz := tl.business(v, String(t["bid"]))
	var pr := ""
	for i in 4:
		await D.go_to(biz)
		pr = D.prompt()
		await D.press(&"interact")
		if tl.card_open() and String(tl._talk.get("bid", "")) == String(t["bid"]):
			break
		await _shut()
		await D.frames(40)
	if not tl.card_open():
		return "no card: '%s'" % pr
	var has := Array(D.card_ids()).has("school:ask")
	if not has:
		return "no row on the card: %s" % [D.card_ids()]
	if not await D.click("school:ask"):
		return "the row is shut: %s" % LJ.hint_of(v, "school:ask")
	return "" if not _spec().is_empty() else "the teacher's card did not open"


func _shut() -> void:
	for id: String in ["back", "leave"]:
		if not Array(D.card_ids()).is_empty():
			await D.click(id)
	if tl.card_open():
		await D.press(&"ui_cancel")


func _set_down(at: Vector3) -> void:
	LJ.stand(v, at)
	await D.wait_ground()
	await D.frames(20)
	LJ.stand(v, at)
	await D.frames(20)


## A weapon of `fam` in hand by its quick key.
func _take(fam: String) -> bool:
	for c in range(1, 8):
		if ValleySchools.family_in_hand(v) == fam:
			return true
		await D.press(QuickBar.action_of(c))
		await D.frames(20)
	return ValleySchools.family_in_hand(v) == fam


func _blow(heavy: bool) -> void:
	v.player_actor.vitals.stamina = 100.0
	await D.press(&"heavy_attack" if heavy else &"attack")
	for _i in 300:
		await physics_frame
		if _i > 20 and not v.player_actor.fsm.is_attack():
			break
	await D.frames(4)


func _left() -> int:
	return int(TownSchools.at_drill(b, slot).get("left", 0))


func _run() -> void:
	FP.plant()
	OS.set_environment("REALM_REGION", "1")
	var seed_v := 1
	var knobs := {}                              # hamlet: a country that has one
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.get_slice("=", 1)
		elif a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
	if part == "hamlet" and knobs.is_empty():
		knobs["preset"] = "frontier_colonies"
	D = TD.new(self, "sk_schools_" + part)
	var j: Dictionary = await D.boot("", seed_v, knobs)
	v = D.v
	if not bool(j.get("ok", false)):
		_gate("SL0", false, "New Journey boots", j)
		await _end()
		return
	slot = v.local_slot
	v.enable_autosave = false
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	sc = ValleySchools.of(v)
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(30)
	b = SkillBook.of(v.session)
	if OS.get_environment("NOSTEP") == "1":
		for s: String in b.steps:
			b.steps[s]["key"] = "nothing"
	tl.pay(v, 3000)
	var all := _all()
	var tiers := {}
	for e: Dictionary in tl.towns(v):
		if bool((e["town"] as Dictionary).get("own_people", false)):
			tiers["%s, %s" % [e["town"]["name"], e["town"]["tier"]]] = sc.teachers(v, String(e["town"]["sid"])).map(func(t: Dictionary) -> String: return "%s %s" % [t["school"], t["who"]])
	_gate("SL0", all.size() >= 3 and tiers.values().all(func(x: Array) -> bool: return not x.is_empty()), "every place of the country has somebody who teaches", tiers)
	if part != "look":
		await call("_" + part, all)
	_gate("SL9", true, "the walk came to its end")
	await _end()


func _of(all: Array, school: String) -> Dictionary:
	for t: Dictionary in all:
		if String(t["school"]) == school:
			return t
	return {}


func _yard(all: Array) -> void:
	var t := _of(all, "yard")
	if t.is_empty():
		_gate("SL1", false, "the town has a yard")
		return
	var door: Vector3 = tl.business(v, String(t["bid"]))["pos"]
	await _set_down(door + Vector3(6, 0, 6))
	await _to(10.0)
	var why := await _ask_at_house(t)
	var first := String(_spec().get("body", ""))
	var no_lesson := _row("lesson:blade").is_empty()
	var asked: bool = await D.click("ask")
	var begun := _left()
	var armed := await _take("blade")
	await _blow(false)
	var light := _left()
	await _blow(true)
	var one := _left()
	var here := v.player_actor.global_position
	await _set_down(here + Vector3(60, 0, 0))
	await _blow(true)
	var far := _left()
	await _set_down(here)
	await _blow(true)
	await _blow(true)
	_gate("SL1", why == "" and first != "" and no_lesson and asked and armed and [begun, light, one, far] == [3, 3, 2, 2] and ValleySchools.is_pupil(v, t),
		"taken on after three heavy blows before the yard", [why, first, "begun, light, heavy, far", [begun, light, one, far], sc.last_line, ValleySchools.family_in_hand(v)])
	var lv0 := b.level(slot, "blade")
	var c0 := _coin()
	why = await _ask_at_house(t)
	var h0 := TownLife.hour_of(v)
	var r := _row("lesson:blade")
	var c := TownSchools.check(b, slot, t, "blade", sc._terms(v, t))
	await D.click("lesson:blade")
	var took := fposmod(TownLife.hour_of(v) - h0, 24.0)
	var again := _row("lesson:heavy")
	_gate("SL2", why == "" and bool(r.get("enabled", false)) and b.level(slot, "blade") == int(c["after"]) and b.level(slot, "blade") > lv0 and c0 - _coin() == int(c["price_cp"]) and absf(took - 1.5) < 0.1
		and not again.is_empty() and not bool(again["enabled"]), "a lesson: his coin, an hour and a half, the level the card named, and no second that day", [why, r, lv0, b.level(slot, "blade"), c0 - _coin(), "hours", took, "said", c["after"], again])
	await _shut()
	sc.close_card()
	await _to(10.0)
	why = await _ask_at_house(t)
	await D.click("lesson:blade")
	var row := _row("step:blade")
	var cost0 := float(v.player_actor.skill_mods.get("stamina_mult", 1.0))
	await D.click("step:blade")
	await D.frames(20)
	for _i in 2:
		await _blow(true)
	var two := _left()
	var not_yet := b.has_step(slot, "blade")
	await _blow(true)
	await D.frames(40)
	var cost1 := float(v.player_actor.skill_mods.get("stamina_mult", 1.0))
	_gate("SL3", why == "" and not row.is_empty() and two == 1 and not not_yet and b.has_step(slot, "blade") and cost1 < cost0 - 0.05, "the step is his from the third blow on: his arm goes by the new number", [why, row, two, "a blow's wind", cost0, cost1, sc.last_line])
	await D.press(&"quick_save")
	await D.frames(60)
	b.state(slot).erase("steps")
	b.state(slot).erase("schools")
	await D.press(&"quick_load")
	await D.frames(120)
	b = SkillBook.of(v.session)
	await D.wait_ground()
	await D.frames(60)
	_gate("SL4", b.has_step(slot, "blade") and TownSchools.lessons_had(b, slot, t["id"]) == 2 and absf(float(v.player_actor.skill_mods.get("stamina_mult", 1.0)) - cost1) < 0.001, "saved and loaded: pupil, two lessons, the step in his arm", [b.state(slot).get("schools"), b.state(slot).get("steps"), v.player_actor.skill_mods.get("stamina_mult")])
	await _to(11.0)
	why = await _ask_at_house(t)
	var pupil := String(_spec().get("body", ""))
	var facts := str(_spec().get("facts", []))
	await _shut()
	sc.close_card()
	var mem := TownMemory.of(v.session).to_tell(slot, String(t["sid"]).trim_prefix("s").to_int(), String(t["who"]), TownMemory.tick_of(v.session))
	var told := mem.any(func(m: Dictionary) -> bool: return m["kind"] == "taught")
	var about: Array = TownAbout.about_lines(tl, v, tl.town_of(v, String(t["sid"])))
	_gate("SL5", why == "" and pupil == TownSchools.word("schools.yard.pupil") and facts.contains(TownSchools.word("steps.blade.name")) and told and about.any(func(l: String) -> bool: return l.contains(String(t["who"]))),
		"they know their pupil, and a counter says who teaches", [why, pupil, facts, mem, about])


func _hamlet(all: Array) -> void:
	var t := {}
	for x: Dictionary in all:
		if String(x["key"]) != "":
			t = x
	if t.is_empty():
		_gate("SL6", false, "the hamlet has its one person")
		return
	var crowd := SettlementTalk.crowd_of(v)
	var tw: SettlementCrowd.Town = null
	for w: SettlementCrowd.Town in crowd.towns:
		if "s%d" % int(w.rec["settlement_id"]) == String(t["sid"]):
			tw = w
	await _set_down(Vector3((tw.rec["pos"] as Vector2).x, 0, (tw.rec["pos"] as Vector2).y))
	var talk := SettlementTalk.of(v)
	StationCraft.take_flora(v.session, slot, "herbs", StationCraft.flora_count(v.session, slot, "herbs"))
	var opened := await _speak(t, talk)
	var had: bool = talk.last_response.get("menu", []).any(func(r: Dictionary) -> bool: return String(r["id"]) == ValleySchools.ASK) if opened else false
	if had:
		talk.choose(ValleySchools.ASK)
	await D.frames(10)
	var ask := _row("ask")
	var lines: Array = talk.books[String(tw.rec["id"])]["lines"] if talk.books.has(String(tw.rec["id"])) else []
	_gate("SL6a", opened and had and not ask.is_empty() and lines.any(func(l: String) -> bool: return l.contains(String(t["who"]))), "met in the street, asked by E; the hamlet's talk names them", [t["who"], t["school"], opened, had, ask, lines.slice(-2)])
	_gate("SL6b", String((t["ask"] as Dictionary)["kind"]) != "flora" or not bool(ask.get("enabled", true)), "without the herbs they are asked for", ask)
	if String((t["ask"] as Dictionary)["kind"]) == "flora":
		StationCraft.add_flora(v.session, slot, "herbs", 4)
	sc._show(v, "")
	await D.click("ask")
	var mine := ValleySchools.is_pupil(v, t)
	var s := String((t["skills"] as Array)[0])
	var l0 := b.level(slot, s)
	await D.click("lesson:" + s)
	_gate("SL6c", mine and b.level(slot, s) > l0, "taken on, and taught", [mine, s, l0, b.level(slot, s), StationCraft.flora_count(v.session, slot, "herbs"), _spec().get("facts")])
	sc.close_card()


func _shot(hold: int) -> void:
	v.player_actor.vitals.stamina = 100.0
	Input.parse_input_event(LJ.action_event(&"attack", true))
	for _i in hold:
		await physics_frame
	Input.parse_input_event(LJ.action_event(&"attack", false))
	for _i in 90:
		await physics_frame


## Holds `keys` for `n` physics frames.
func _hold(keys: Array[StringName], n: int) -> void:
	for k: StringName in keys:
		Input.action_press(k)
	for _i in n:
		v.player_actor.vitals.stamina = 100.0
		await physics_frame
	for k: StringName in keys:
		Input.action_release(k)
	await D.frames(4)


## The step of `skill` is his, and its number moved from `was`.
func _has(skill: String, was: float) -> bool:
	return b.has_step(slot, skill) and absf(b.fx(slot, String(b.steps[skill]["key"])) - was) > 0.0001


func _drills(all: Array) -> void:
	var t := _of(all, "yard")
	var mine := t.duplicate()
	var door: Vector3 = tl.business(v, String(t["bid"]))["pos"]
	await _set_down(door + Vector3(6, 0, 6))
	await _to(11.0)
	var fx := func(s: String) -> float: return b.fx(slot, String(b.steps[s]["key"]))
	# the bow
	v.action_equip_weapon_in_slot(v.weapon_loadout.get_active_slot(), "recurve_bow")
	await D.frames(20)
	var was: float = fx.call("ranged")
	TownSchools.begin_drill(b, slot, mine, "step", "ranged", "shots")
	await _shot(6)
	var soon := _left()
	for _i in 3:
		await _shot(150)
	_gate("SL10", soon == 3 and _has("ranged", was), "three shots at full draw, and the string comes back sooner", [ValleySchools.family_in_hand(v), "after a short draw", soon, "left", _left(), was, fx.call("ranged")])
	# crouching
	was = fx.call("roguery")
	TownSchools.begin_drill(b, slot, mine, "step", "roguery", "creep")
	var crowd := SettlementTalk.crowd_of(v)
	var upright := -1
	for _i in 30:
		if _left() == 0:
			break
		var near := crowd.drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool: return a.phase != SettlementCrowd.PH_INDOORS)
		near.sort_custom(func(x: SettlementCrowd.Agent, y: SettlementCrowd.Agent) -> bool: return x.pos.distance_to(v.player_actor.global_position) < y.pos.distance_to(v.player_actor.global_position))
		if near.is_empty():
			await _to(fposmod(TownLife.hour_of(v) + 0.5, 24.0))
			continue
		var at: Vector3 = near[0].pos
		await D.run_to(at + Vector3(3, 0, 0), at, 0.0)
		if upright < 0:
			await _hold([&"move_forward"] as Array[StringName], 40)
			upright = _left()
		await _hold([&"crouch", &"move_forward"] as Array[StringName], 160)
		await _hold([&"crouch", &"move_back"] as Array[StringName], 160)
	_gate("SL11", upright == 20 and _has("roguery", was), "twenty metres crouched beside somebody", ["upright", upright, "left", _left(), was, fx.call("roguery")])
	# a run
	was = fx.call("athletics")
	TownSchools.begin_drill(b, slot, mine, "step", "athletics", "run")
	await _set_down(Vector3(0, 0, 40))
	var ran := 0
	var metres := 0.0
	while _left() > 0 and ran < 40:
		var from := v.player_actor.global_position
		await J.look(self, v, from + Vector3(30.0 if ran % 2 == 0 else -30.0, 1.0, 0))
		await _hold([&"sprint", &"move_forward"] as Array[StringName], 240)
		metres += from.distance_to(v.player_actor.global_position)
		ran += 1
	_gate("SL12", _has("athletics", was), "a run, and his wind comes back sooner", ["turns", ran, "metres", metres, "left", _left(), was, fx.call("athletics")])
	# spells, out of the town
	var craft := ValleyMagicLife.craft(v)
	J.grant(v, 12, 500, [], [])
	craft.buy_staff(slot, v.valley_gear.gear)
	await D.frames(20)
	await _set_down(Vector3(0, 0, 150))
	var staff: bool = await J.staff(self, v)
	was = fx.call("elements")
	var flame: bool = await J.ready(self, v, "Flame")
	TownSchools.begin_drill(b, slot, mine, "step", "elements", "cast")
	var cast: Array = []
	for _i in 6:
		if _left() == 0:
			break
		J.fill(v)
		await J.look(self, v, v.player_actor.global_position + Vector3(8, 0, 8))
		var r: Dictionary = await J.cast(self, v, 8000)
		cast.append([r.get("ok", false), r.get("reason", "")])
		await create_timer(1.2).timeout
	# what a house sells as a lesson: the city's library, its old chronicles for three coppers
	var lib := {}
	for e: Dictionary in tl.towns(v):
		for bz: Dictionary in e["businesses"]:
			if String(bz["kind"]) == "library" and String(bz["sid"]) == String(t["sid"]):
				lib = bz
	await _set_down((lib["pos"] as Vector3) + Vector3(5, 0, 5))
	await _to(10.0)
	var x0 := b.xp(slot, "tactics")
	await D.go_to(lib)
	await D.press(&"interact")
	var bought: bool = await D.click("act:study_history")
	_gate("SL14", bought and b.xp(slot, "tactics") > x0, "a lesson bought at the library's card teaches", [lib.get("name"), bought, x0, b.xp(slot, "tactics")])
	await _shut()
	_gate("SL13", staff and flame and _has("elements", was), "three spells of the kind, and the next costs less", [staff, flame, cast, "left", _left(), was, fx.call("elements")])


func _saddle(all: Array) -> void:
	var t := _of(all, "saddle")
	var vm := ValleyMounts.of(v)
	vm.grant_horse(slot, "bramble", "earned")
	await _to(10.0)
	await _set_down(vm.stable_anchor())
	await D.press(&"interact")
	if not LJ.press_card(v, "saddle"):
		vm.choose(slot, "saddle")
	await D.frames(4)
	if vm._card != null and vm._card.is_open():
		vm._card.dismiss()
	var hb := vm.body(slot)
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0), PI)
	LJ.stand(v, hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
	await D.frames(4)
	await D.press(&"interact")
	var up := vm.is_mounted(slot)
	await D.frames(70)
	v.player_ctrl.set_view(&"tp")
	TownSchools.begin_drill(b, slot, t, "step", "riding", "ride")
	var was := 1.0
	var legs := 0
	while up and _left() > 0 and legs < 16:
		v.player_ctrl.cam_yaw = hb.heading + (PI if legs % 2 == 0 else 0.0)
		await _hold([&"move_forward", &"sprint"] as Array[StringName], 300)
		was = hb.rider_drain if _left() > 0 else was
		legs += 1
	v.player_ctrl.cam_yaw = hb.heading + PI
	await _hold([&"move_forward", &"sprint"] as Array[StringName], 60)
	_gate("SL15", up and _has("riding", 1.0) and absf(was - 1.0) < 0.001 and absf(hb.rider_drain - 0.88) < 0.001, "ridden far enough, and she tires more slowly under him", ["mounted", up, "legs", legs, "left", _left(), "her drain", was, hb.rider_drain])


## Walks up to the teacher where the day has them out of doors and presses E.
func _speak(t: Dictionary, talk: SettlementTalk) -> bool:
	var crowd := SettlementTalk.crowd_of(v)
	for h: float in [9.0, 10.5, 12.0, 14.0, 16.0, 17.5, 19.0]:
		await _to(h)
		for _i in 6:
			var a := crowd.agent(String(t["key"]))
			if a == null or a.phase == SettlementCrowd.PH_INDOORS:
				break
			await D.run_to(a.pos, a.pos, 1.1)
			LJ.face(v, crowd.agent(String(t["key"])).pos)
			await D.frames(3)
			await D.press(&"interact")
			await D.frames(6)
			if talk.is_open() and talk.talking_key == String(t["key"]):
				return true
			if talk.is_open():
				talk.close()
			await _shut()
	return false


func _night(all: Array) -> void:
	var t := _of(all, "back_room")
	var door: Vector3 = tl.business(v, String(t["bid"]))["pos"]
	await _set_down(door + Vector3(5, 0, 5))
	await _to(15.0)
	var day := await _ask_at_house(t)
	await _shut()
	await _to(23.0)
	var crowd := SettlementTalk.crowd_of(v)
	var night := "never alone"
	var seen := 0
	for _i in 24:                       # he waits till nobody is by
		await D.go_to(tl.business(v, String(t["bid"])))
		if ValleySchools.shy(v, t) == "seen":
			seen += 1
			ValleyOrientation.pass_minutes(v, 10)
			await D.frames(20)
			continue
		night = await _ask_at_house(t)
		if night == "":
			break
	var first := _row("ask")
	await D.click("ask")
	b.use(slot, "lift_seen")
	var named := _left()
	b.use(slot, "lift_unseen")
	var mine := ValleySchools.is_pupil(v, t)
	_gate("SL7", day.begins_with("no row") and night == "" and not first.is_empty() and named == 1 and mine, "the back room: nothing by day; by night, alone, a theft without a name is the way in", [day, night, "waited", seen, first, named, mine])
	var why := await _ask_at_house(t)
	var l0 := b.level(slot, "roguery")
	await D.click("lesson:roguery")
	_gate("SL7b", why == "" and b.level(slot, "roguery") > l0, "and they teach", [why, l0, b.level(slot, "roguery")])
	await _shut()
	sc.close_card()
	var m := _of(all, "temple")
	await _set_down((tl.business(v, String(m["bid"]))["pos"] as Vector3) + Vector3(5, 0, 5))
	await _to(9.0)
	b.practise(slot, "mysteries", 400.0)
	var craft := ValleyMagicLife.craft(v)
	var knew := craft.knows(slot, "schools", "sanctity")
	why = await _ask_at_house(m)
	var t0 := int(v.session.chronicle.get_tick())
	await D.click("ask")
	var worked := int(v.session.chronicle.get_tick()) - t0
	var r := _row("magic:sanctity")
	await D.click("magic:sanctity")
	_gate("SL8", why == "" and worked >= 175 and not knew and bool(r.get("enabled", false)) and craft.knows(slot, "schools", "sanctity"), "the temple: three hours' work, then Sanctity", [why, worked, r, sc.last_line])
