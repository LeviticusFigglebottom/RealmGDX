extends SceneTree
## Cloud SK magic, part core (docs/cloud/sk/MAGIC.md): a spell learned, written, readied and cast in the walked valley
## from New Journey, by the player's own keys and card buttons. One help, said here: elements and mysteries are seeded
## to level 12 once MC2 has seen a beginner refused (a few dozen casts otherwise), and the purse is raised to 200.
##   MC0  New Journey (hybrid) boots; the three staff spells and the two plain shapes are known, nothing else
##   MC1  the writing table answers the interact key and its words are on the HUD
##   MC2  a beginner is refused what needs practice (the button is shut and says why)
##   MC3  Frost is learned of the one who teaches, met in talk (the hour is moved on until they are out of doors), and the
##        Fan is copied at the table: coin goes, the clock runs, what he knows grows
##   MC4  Frost Fan is written: ink is paid and it is in the book; planted fault: the bridge refuses to write away
##        from a table, and refuses a school he has not learned
##   MC5  the spell key brings it to the hand after the known ones and the HUD names it
##   MC6  the cast key casts it in third person and in first, for its own Will
##   MC7  quick save and quick load keep what he knows and his book, and it still casts
##   MC7b after every one of three more loads the first press of the cast key casts (a new body counts its swings from one:
##        with the valley's old count kept, every other load swallowed it)
##   MC8  it can be struck out again
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_core.gd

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
	print("sk_magic_core: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 10 else 0)


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_core")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MC0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	var slot := v.local_slot
	var c := ValleyMagicLife.craft(v)
	var ml := ValleyMagicLife.of(v)
	_gate("MC0", c.known(slot, "schools").size() == 3 and c.known(slot, "forms") == (["touch", "bolt"] as Array[String])
		and c.bridge().spellbook_of(slot).is_empty(), "a beginner knows three schools and two shapes",
		"%s %s" % [c.known(slot, "schools"), c.known(slot, "forms")])

	var opened := await J.open_place(self, v, "table")
	_gate("MC1", opened, "the writing table answers the interact key", "prompt '%s' places %s at %s" % [LJ.prompt(v), ml.places(v), v.player_actor.global_position])
	_gate("MC2", not await J.click(self, v, "learn:forms:aura") and not c.knows(slot, "forms", "aura") and String(c.check(slot, "forms", "aura", "table").reason) == "level", "a beginner is refused what needs practice")
	ml.close_card()

	var b := SkillBook.of(v.session)
	b.seed_slot(slot, {"levels": {"elements": 12, "mysteries": 12}})
	v.session.surfaces.credit_coin(slot, 200 - c.coin(slot))
	v.session.purse.reconcile(slot)
	var coin0 := c.coin(slot)
	var t0 := c.now_tick()
	var tutor := await J.ask_tutor(self, v)
	var lesson := int(c.check(slot, "schools", "cold", "tutor", ValleyMagicLife.terms_of(v, ValleyMagicLife.tutor_of(v)))["price_cp"])
	t0 = c.now_tick()
	var l1 := tutor and await J.click(self, v, "learn:schools:cold")
	await J.frames(self, 5)
	await J.open_place(self, v, "table")
	var l2 := await J.click(self, v, "learn:forms:cone")
	await J.frames(self, 5)
	_gate("MC3", l1 and l2 and c.knows(slot, "schools", "cold") and c.knows(slot, "forms", "cone") and c.coin(slot) == coin0 - 25 - lesson and lesson > 0
		and c.now_tick() - t0 >= 100, "Frost and the Fan are learned for coin and time",
		"levels %d coin %d -> %d, %d minutes" % [b.level(slot, "elements"), coin0, c.coin(slot), c.now_tick() - t0])

	await J.click(self, v, "write")
	await J.click(self, v, "school:cold")
	await J.click(self, v, "form:cone")
	var book := c.bridge().spellbook_of(slot)
	var away := c.bridge().compose_for_slot(slot, "cold", "bolt")
	var unknown := c.write(slot, "rot", "bolt")
	_gate("MC4", book.size() == 1 and String(book[0].form) == "cone" and c.coin(slot) == coin0 - 31 - lesson
		and String(away.get("error", "")) == "needs_table" and String(unknown.reason) == "unknown_school"
		and c.bridge().spellbook_of(slot).size() == 1, "a Frost Fan is written; not away from a table, nor of an unknown school",
		"book %d, away '%s', unknown '%s', said '%s'" % [book.size(), away.get("error", ""), unknown.reason, ml.last_line])
	ml.close_card()

	var staffed := await J.staff(self, v)
	var readied := await J.ready(self, v, "Frost Fan")
	await J.frames(self, 3)
	var hud_name := v.spell_hud.selected_name() if v.spell_hud != null else ""
	_gate("MC5", staffed and readied and hud_name == "Frost Fan" and v.spell_hud._written.visible, "the spell key brings it to the hand and the HUD names it",
		"staff %s, hud '%s'" % [staffed, hud_name])

	var cost := int(c.bridge().spellbook_of(slot)[0].will_cost)
	var views := {}
	for view: StringName in [&"tp", &"fp"]:
		if v.player_ctrl.view != view:
			await J.press(self, &"toggle_view")
			await J.frames(self, 20)
		var had := float(v._valley_spells().will_of(v.player_actor.actor_id).cur)
		var r := await J.cast(self, v)
		views[view] = {"view": v.player_ctrl.view, "ok": bool(r.get("ok", false)), "form": String(r.get("form", "")), "cost": had - float(r.get("will", had)), "why": String(r.get("why", ""))}
	_gate("MC6", views[&"tp"].ok and views[&"fp"].ok and views[&"tp"].view == &"tp" and views[&"fp"].view == &"fp" and views[&"fp"].form == "cone"
		and absf(views[&"tp"].cost - cost) < 1.5, "the cast key casts it in both views for its Will", "cost %d %s" % [cost, views])

	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	c.from_dict(slot, {})
	c.bridge().forget_composed(slot, 0)
	await J.press(self, &"quick_load")
	await J.frames(self, 60)
	c = ValleyMagicLife.craft(v)
	var kept := c.knows(slot, "schools", "cold") and c.knows(slot, "forms", "cone") and c.bridge().spellbook_of(slot).size() == 1
	await J.staff(self, v)
	var again := await J.ready(self, v, "Frost Fan")
	var r2 := await J.cast(self, v)
	_gate("MC7", kept and again and bool(r2.get("ok", false)), "a quick save and load keep it and it casts", "kept %s ready %s cast %s" % [kept, again, r2.get("why", "")])

	var firsts: Array = []
	for _i in 3:
		await J.press(self, &"quick_load")
		await J.frames(self, 30)
		await J.staff(self, v)
		var fr := await J.cast(self, v, 4000)
		firsts.append(bool(fr.get("ok", false)))
	c = ValleyMagicLife.craft(v)
	_gate("MC7b", firsts == [true, true, true], "the first cast after a load leaves the hand", str(firsts))

	await J.ready(self, v, "Frost Fan")
	await J.open_place(self, v, "table")
	await J.click(self, v, "strike")
	await J.click(self, v, "strike:0")
	_gate("MC8", c.bridge().spellbook_of(slot).is_empty() and String(v._valley_spells().spell_of(slot).name) == "Flame", "a spell is struck out again",
		"said '%s'" % ml.last_line)
	ml.close_card()
	await _end(j)
