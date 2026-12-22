extends SceneTree
## Cloud SK magic, part core: the other ways in, from New Journey by the player's own keys and card buttons. Seeded, said
## here: mysteries to level 12 and the purse to 200 after MP1; the clock is let run to dark by the alley's own card.
##   MP0  New Journey with the default discipline (a blade and no staff)
##   MP1  the writing table sells him a staff with the coin he starts with, his quick bar holds it and the cast key casts;
##        planted fault: before that the cast key casts nothing
##   MP1b after five casts he is told once where more is learned (SpellCraft.note_cast); planted fault: not once he
##        has learned something
##   MP2  the wayside shrine teaches sanctity for an offering and a vigil
##   MP3  the alley's pages are not there by day; after dark they teach rot
##   MP4  a hand that used rot today is not heard at the shrine (the rule), and is tomorrow
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_places.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0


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
	print("sk_magic_places: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 6 else 0)


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_places", "blade")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MP0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	var slot := v.local_slot
	var c := ValleyMagicLife.craft(v)
	var ml := ValleyMagicLife.of(v)
	_gate("MP0", v.valley_gear.gear.spells().is_empty(), "the default start carries no staff", "purse %d" % c.coin(slot))

	var by_day := ml.open_now(v, "alley")
	var before := await J.cast(self, v, 1500)
	var coin0 := c.coin(slot)
	await J.open_place(self, v, "table")
	var bought := await J.click(self, v, "staff")
	var held := await J.staff(self, v)
	var after := await J.cast(self, v)
	_gate("MP1", before.is_empty() and bought and held and c.coin(slot) == coin0 - c.staff_price() and bool(after.get("ok", false)),
		"a staff is bought from the starting purse and casts", "coin %d -> %d, held %s, cast %s, said '%s'" % [coin0, c.coin(slot), held, after.get("spell", ""), ml.last_line])

	var tells := 0
	for _i in 8:
		tells += 1 if c.note_cast(7) else 0
	(c._st(8)["forms"] as Array).append("cone")
	for _i in 8:
		tells += 10 if c.note_cast(8) else 0
	c.on_leave_slot(7)
	c.on_leave_slot(8)
	_gate("MP1b", tells == 1 and c.word("hint", "") != "", "told once where to learn, and only a beginner", str(tells))

	SkillBook.of(v.session).seed_slot(slot, {"levels": {"mysteries": 12}})
	v.session.surfaces.credit_coin(slot, 200 - c.coin(slot))
	v.session.purse.reconcile(slot)
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	var shrine: Vector3 = v.world.shrine_pos
	await LJ.walk_to(self, v, shrine + Vector3(-3.0, 0.0, 0.0), 0.0)
	LJ.face(v, shrine)
	await J.frames(self, 5)
	var words := LJ.prompt(v)
	await J.press(self, &"interact")
	var t0 := c.now_tick()
	var knelt := LJ.press_card(v, "magic_vigil:sanctity")
	await J.frames(self, 5)
	var ids := LJ.card_ids(v)
	LJ.press_card(v, "leave")
	await J.frames(self, 3)
	_gate("MP2", knelt and c.knows(slot, "schools", "sanctity") and c.now_tick() - t0 >= 110 and not ids.has("magic_vigil:sanctity"),
		"a vigil at the wayside shrine teaches sanctity, once", "prompt '%s', %d minutes, said '%s', card after %s" % [words, c.now_tick() - t0, pl.last_outcome.get("text", ""), ids])

	var alley: Vector3 = ml.places(v)["alley"]
	if not ml.open_now(v, "alley"):
		await LJ.walk_to(self, v, ValleyLawLife.of(v).places(v)["fence"] as Vector3, 1.0)
		await J.frames(self, 3)
		var ll := ValleyLawLife.of(v)
		await J.press(self, &"interact")
		LJ.press_card(v, "wait_dark")
		await J.frames(self, 10)
		ll.close_card()
	var dark := ml.open_now(v, "alley")
	var opened := await J.open_place(self, v, "alley")
	var took := await J.click(self, v, "learn:schools:rot")
	ml.close_card()
	_gate("MP3", not by_day and dark and opened and took and c.knows(slot, "schools", "rot"), "the alley teaches rot after dark only",
		"day %s dark %s opened %s took %s prompt '%s'" % [by_day, dark, opened, took, LJ.prompt(v)])

	(c._st(slot)["schools"] as Array).erase("sanctity")
	c.note_rot(slot)
	var shut := String(c.check(slot, "schools", "sanctity", "shrine").reason)
	c._st(slot)["rot_day"] = c.today() - 1
	_gate("MP4", shut == "rot_today" and bool(c.check(slot, "schools", "sanctity", "shrine").ok), "rot today shuts the shrine, not tomorrow", shut)
	await _end(j)
