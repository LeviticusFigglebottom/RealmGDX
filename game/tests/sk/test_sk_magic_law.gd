extends SceneTree
## Cloud SK magic, part law (docs/cloud/sk/MAGIC.md "Law"; game/magic/magic_law.gd): casters under the town's law in the
## walked valley, from New Journey (hybrid) by the player's own keys and card buttons. Said here, what is helped: the
## purse is topped up before the fine and the licence; for ML12 elements and mysteries are seeded to 12 and Rot is learned
## and written through SpellCraft at its prices (the alley and the table by hand are test_sk_magic_core's kind of walk).
## The test walks to where people are and asks CrimeWitness, the game's sight rule, who would see the cast; a cast
## nobody happened to notice (its notice roll) is cast again.
##   ML0  New Journey; the valley's town holds heat, cold, charge by licence, bans rot, leaves the rest free
##   ML1  the writing table's card says so before anyone casts. Fault: no "law" choice on the card
##   ML2  Tide before eyes: nothing. Fault: a verdict that ignores the school's regime
##   ML3  Flame where nobody sees it: nothing. Fault: charging without asking for witnesses
##   ML4  Flame in the training yard: nothing. Fault: in_yard always false
##   ML5  Flame seen in the street: one warning in words, no deed, no bounty. Fault: warn() dropped charges at once
##   ML6  quick save and load keep the warning. Fault: "warned" left out of SpellCraft.to_dict
##   ML7  seen again: one deed, one charge the sheet names, a fine inside the band. Fault: recording twice, or
##        IllegalCasting missing from DeedJudge.CRIMES (no charge at all)
##   ML8  the assize refuses a licence while the charge stands. Fault: _charged always false
##   ML9  the watch comes and names it; the fine paid answers it. Fault: as ML7
##   ML10 the licence is bought at the assize for coin and its days are said. Fault: grant_licence left out
##   ML11 Flame seen again: nothing more; and a quick save and load keep the licence
##   ML12 Rot seen: forbidden magic at once, licence or not, a cry, and the witness thinks less of the caster.
##        Fault: verdict treating "banned" as "licensed"
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_law.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var slot := 0
var toasts: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_magic_law: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 13 else 0)


func craft() -> SpellCraft:
	return ValleyMagicLife.craft(v)


func ml() -> ValleyMagicLife:
	return ValleyMagicLife.of(v)


func law() -> ValleyLaw:
	return ValleyLaw.of(v.session)


func dp() -> ValleyDeedsPresenter:
	return v._deeds_presenter()


func here() -> Vector3:
	return v.player_actor.global_position


func casts_logged() -> Array:
	return v.session.deeds.log.filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "IllegalCasting")


## Who would see a bolt cast from here now, by the game's own rule.
func eyes_now() -> int:
	var dl: ValleyDeeds = v.session.deeds
	dl.ensure()
	return CrimeWitness.witnesses(dl.store, dl.join_slot(slot), 0, here() + Vector3(0.0, 1.3, 0.0), dp().observers(), dp()._los).size()


func esc() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		await J.press(self, &"dialogue_close")
		await J.press(self, &"ui_cancel")


func _clear(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [v.player_actor.get_rid()]
	return v.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Open ground: nothing overhead, and nothing within three metres on the level.
func _open(p: Vector3) -> bool:
	var c := LJ.ground(v, p) + Vector3(0.0, 1.3, 0.0)
	if MagicLaw.in_yard(v, p) or Vector2(p.x, p.z).length() > 55.0 or not _clear(c, c + Vector3(0.0, 12.0, 0.0)):
		return false
	for a in 8:
		if not _clear(c, c + Vector3(sin(TAU * a / 8.0), 0.35, cos(TAU * a / 8.0)) * 3.0):
			return false
	return true


## The sky with nothing at arm's length: a bolt, not a touch.
func aim_sky() -> bool:
	for a in 8:
		await J.look(self, v, here() + Vector3(sin(TAU * a / 8.0) * 14.0, 12.0, cos(TAU * a / 8.0) * 14.0))
		if not v.spell_touch_wanted():
			return true
	return false


## Walks onto open ground before people who look that way; true when somebody would see a cast there.
func find_street(timeout_s := 150.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout_s * 1000.0):
		var obs: Array = dp().observers()
		var best := Vector3.INF
		var n := 0
		for o: Dictionary in obs:
			var p: Vector3 = (o["pos"] as Vector3) + (o["facing"] as Vector3) * 5.0
			var k := obs.filter(func(q: Dictionary) -> bool: return (q["pos"] as Vector3).distance_to(p) < 12.0).size()
			if k > n and _open(p):
				n = k
				best = p
		if n > 0:
			await LJ.walk_to(self, v, best, 0.0)
			await esc()
			if eyes_now() > 0 and await aim_sky():
				return true
		await J.frames(self, 30)
	print("  no street found, at %s" % here())
	return false


## The readied spell into the open sky (no roof, nobody hit), once Will is back. `want` != "": again until the law has
## made that of it (a street where nobody noticed is walked to again).
func cast_up(want := "") -> Dictionary:
	for _try in 6:
		await esc()
		if want != "" and eyes_now() == 0:
			await find_street()
		var t0 := Time.get_ticks_msec()
		var pool: Dictionary = v._valley_spells().will_of(v.player_actor.actor_id)
		while float(pool.cur) < 30.0 and Time.get_ticks_msec() - t0 < 60000:
			await J.frames(self, 10)
		if not await J.staff(self, v):
			continue
		if not await aim_sky():
			await find_street()
		ml().last_law = {}
		toasts.clear()
		var r := await J.cast(self, v)
		if not bool(r.get("ok", false)):
			print("  cast refused: %s" % [r.get("why", "")])
			continue
		if String(ml().last_law.get("form", "")) == "touch":
			print("  something stepped before the staff at %s: a touch, cast again" % here())
			continue
		if want != "" and String(ml().last_law.get("what", "")) != want:
			print("  wanted '%s', the law says '%s' at %s, eyes %d, the street: %s" % [want, ml().last_law.get("what", ""), here(), eyes_now(), StreetEyes.of(v).last])
		if want == "" or String(ml().last_law.get("what", "")) != "unseen":
			return ml().last_law
	return ml().last_law


func quick_save_load(between: Callable) -> void:
	await esc()
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	between.call()
	await J.press(self, &"quick_load")
	await J.frames(self, 60)


func court() -> void:
	await esc()
	await LJ.walk_to(self, v, ValleyLawLife.of(v).places(v).court, 1.0)
	await esc()
	await J.press(self, &"interact")
	await J.frames(self, 3)


func card_spec() -> Dictionary:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	return c.get(&"_spec") if c != null and bool(c.call(&"is_open")) else {}


static func choice(spec: Dictionary, id: String) -> Dictionary:
	for c: Dictionary in spec.get("choices", []):
		if String(c["id"]) == id:
			return c
	return {}


static func fact(spec: Dictionary, k: String) -> String:
	for f: Dictionary in spec.get("facts", []):
		if String(f["k"]) == k:
			return String(f["v"])
	return ""


func top_up(cp: int) -> void:
	v.session.surfaces.credit_coin(slot, maxi(0, cp - craft().coin(slot)))
	v.session.purse.reconcile(slot)


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_law")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("ML0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	slot = v.local_slot
	var held := {}
	for sc: String in M9SpellComposer.M9_SCHOOLS:
		held[sc] = MagicLaw.regime(v, sc)
	_gate("ML0", held == {"heat": "licensed", "cold": "licensed", "charge": "licensed", "water": "free", "earth": "free", "rot": "banned", "sanctity": "free"},
		"the town holds each school as its culture does", "%s at %02d:%02d" % [held, posmod(craft().now_tick(), 1440) / 60, posmod(craft().now_tick(), 1440) % 60])

	# ---- ML1: the rule can be read before it is broken
	await J.open_place(self, v, "table")
	var hint := String(choice(card_spec(), "law").get("hint", ""))
	var asked := await J.click(self, v, "law")
	var page := card_spec()
	_gate("ML1", asked and hint.contains("Flame") and hint.contains("Rot") and fact(page, "Flame").contains("licence") and fact(page, "Rot").begins_with("banned")
		and fact(page, "Tide") == "free to all" and (page.get("facts", []) as Array).size() == 8, "the writing table says how each school is held", "'%s' %s" % [hint, page.get("facts", [])])
	ml().close_card()

	var fh := ValleyFirstHour.of(v)
	v.hud.shown_hook = func(t: String) -> void:      # the HUD's own count of what it said; not the cast's: the watch's later word, the beginner's hint
		if not t.contains("of the watch is asking") and t != craft().word("hint", ""):
			toasts.append(t)
		fh._on_line_shown(t)

	# ---- ML2: a free school before eyes
	var street := await find_street()
	await J.staff(self, v)
	await J.ready(self, v, "Tide")
	var seen2 := eyes_now()
	var r2 := await cast_up()
	_gate("ML2", street and seen2 > 0 and String(r2.get("what", "")) == "lawful" and casts_logged().is_empty() and not craft().warned(slot),
		"Tide before eyes costs nothing", "eyes %d %s" % [seen2, r2])

	# ---- ML3: nobody sees it
	await J.ready(self, v, "Flame")
	var far := Vector3.ZERO
	var far_d := -1.0
	for i in 24:
		var p := Vector3(cos(TAU * i / 24.0), 0.0, sin(TAU * i / 24.0)) * 57.0
		var d := INF
		for o: Dictionary in dp().observers():
			d = minf(d, Vector2(p.x - (o["pos"] as Vector3).x, p.z - (o["pos"] as Vector3).z).length())
		if d > far_d and not MagicLaw.in_yard(v, p):
			far_d = d
			far = p
	await LJ.walk_to(self, v, far, 0.0)
	var r3 := await cast_up()
	_gate("ML3", String(r3.get("what", "")) == "unseen" and MagicLaw.in_town(v, here()) and casts_logged().is_empty() and not craft().warned(slot) and toasts.is_empty(),
		"Flame nobody sees costs nothing", "%s at %s, nearest %.0f m, said %s" % [r3, here(), far_d, toasts])

	# ---- ML4: the training yard
	var yard: Vector3 = v.world.get_combat_anchors()["village_training_yard"]["center"]
	await LJ.walk_to(self, v, yard + Vector3(-3.0, 0.0, 3.0), 0.0)
	var r4 := await cast_up()
	_gate("ML4", String(r4.get("what", "")) == "practice" and not craft().warned(slot) and casts_logged().is_empty(), "the training yard is open ground", "eyes %d %s" % [eyes_now(), r4])

	# ---- ML5: the first one seen
	await find_street()
	var r5 := await cast_up("warned")
	var said5 := toasts.filter(func(t: String) -> bool: return t.contains("licence"))
	_gate("ML5", String(r5.get("what", "")) == "warned" and craft().warned(slot) and casts_logged().is_empty() and law().bounty(slot) == 0 and said5.size() == 1 and toasts.size() == 1,
		"the first Flame seen is a warning in words", "%s said %s" % [r5, toasts])

	# ---- ML6: the warning is kept
	await quick_save_load(func() -> void: craft().from_dict(slot, {}))
	_gate("ML6", craft().warned(slot) and not craft().licensed(slot), "a quick save and load keep the warning")

	# ---- ML7: the next one is a charge
	await find_street()
	await J.ready(self, v, "Flame")
	var r7 := await cast_up("charged")
	var rec: Dictionary = r7.get("rec", {})
	var sheet := law().open_charges(slot)
	_gate("ML7", String(r7.get("what", "")) == "charged" and casts_logged().size() == 1 and sheet.size() == 1 and String(sheet[0]["kind"]) == "IllegalCasting"
		and int(sheet[0]["bounty"]) >= ValleyLaw.FINE_MIN_CP and int(sheet[0]["bounty"]) <= ValleyLaw.FINE_MAX_CP
		and law().charge_words(slot) == "casting without a licence" and not (rec.get("witnesses", []) as Array).is_empty(),
		"the next one seen is one deed and one charge the sheet names", "sheet %s '%s' witnesses %s said %s" % [sheet, law().charge_words(slot), rec.get("witnesses", []), toasts])

	# ---- ML8: no licence while it stands
	top_up(120)
	await court()
	var c8 := choice(card_spec(), "buy_licence")
	_gate("ML8", not c8.is_empty() and not bool(c8.get("enabled", true)) and String(c8.get("hint", "")).contains("charge") and fact(card_spec(), "Charges").begins_with("casting without a licence")
		and not bool(MagicLaw.buy_licence(v, slot)["ok"]), "the assize sells no licence while a charge stands", "%s charges '%s'" % [c8, fact(card_spec(), "Charges")])

	# ---- ML9: the watch
	await find_street()
	var t9 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t9 < 240000 and not (dp().is_card_open() and "arrest:pay" in LJ.card_ids(v)):
		await J.frames(self, 5)
	var facts9 := fact(card_spec(), "Charged with")
	var coin9 := craft().coin(slot)
	var paid := LJ.press_card(v, "arrest:pay")
	await J.frames(self, 6)
	_gate("ML9", facts9 == "casting without a licence" and paid and craft().coin(slot) < coin9 and law().open_charges(slot).is_empty() and not bool(law().record(slot)["wanted"]),
		"the watch comes, names it, and the fine paid answers it", "'%s' after %.0f s, coin %d -> %d" % [facts9, (Time.get_ticks_msec() - t9) / 1000.0, coin9, craft().coin(slot)])

	# ---- ML10: the licence
	top_up(90)
	await court()
	var c10 := craft().coin(slot)
	var before := fact(card_spec(), "Casting licence")
	var bought := LJ.press_card(v, "buy_licence")
	await J.frames(self, 6)
	var line10 := ValleyLawLife.of(v).last_line
	await court()
	var after := fact(card_spec(), "Casting licence")
	_gate("ML10", bought and craft().licensed(slot) and craft().coin(slot) == c10 - MagicLaw.price() and before.contains("none") and after.contains("90 more days")
		and choice(card_spec(), "buy_licence").is_empty(), "the licence is bought at the assize and its days are said", "'%s' -> '%s' said '%s' coin %d -> %d" % [before, after, line10, c10, craft().coin(slot)])

	# ---- ML11: licensed
	var until := craft().licence_until(slot)
	await quick_save_load(func() -> void: craft().from_dict(slot, {}))
	var kept := craft().licence_until(slot) == until and craft().licensed(slot)
	await find_street()
	await J.ready(self, v, "Flame")
	var seen11 := eyes_now()
	var r11 := await cast_up()
	_gate("ML11", kept and seen11 > 0 and String(r11.get("what", "")) == "lawful" and law().bounty(slot) == 0, "a licensed Flame costs nothing, and the licence is saved",
		"kept %s eyes %d %s" % [kept, seen11, r11])

	# ---- ML12: rot
	SkillBook.of(v.session).seed_slot(slot, {"levels": {"elements": 12, "mysteries": 12}})
	top_up(200)
	var learned := craft().learn(slot, "schools", "rot", "alley")
	var wrote := craft().write(slot, "rot", "bolt")
	var nm := ValleyMagicLife.spell_name(wrote.get("recipe", {}))
	await find_street()
	await J.staff(self, v)
	var readied := await J.ready(self, v, nm)
	var store: Object = v.session.deeds.store
	var pid: int = v.session.deeds.person_of(slot)
	var op0 := {}
	for id: int in store.persons:
		op0[id] = int(store.opinion(id, pid))
	var n12 := casts_logged().size()
	var r12 := await cast_up("charged")
	for _i in 600:                  # what is said while the staff is at work waits until it rests (ValleyHud._toast_waits)
		if not toasts.is_empty():
			break
		await physics_frame
	var wit12: Array = r12.get("witnesses", [])
	var fell := wit12.filter(func(id: int) -> bool: return int(store.opinion(id, pid)) < int(op0.get(id, 0)))
	_gate("ML12", bool(learned["ok"]) and bool(wrote["ok"]) and readied and String(r12.get("what", "")) == "charged" and String(r12.get("crime", "")) == "forbidden" and casts_logged().size() == n12 + 1
		and law().charge_words(slot) == "forbidden magic" and law().bounty(slot) <= ValleyLaw.FINE_MAX_CP and not fell.is_empty() and toasts.size() == 1,
		"Rot seen is forbidden magic at once, and people think less of the caster", "%s '%s' bounty %d, %d of %d think less, said %s" % [nm, law().charge_words(slot), law().bounty(slot), fell.size(), wit12.size(), toasts])
	await _end(j)
