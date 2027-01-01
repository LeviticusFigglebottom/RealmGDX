extends SceneTree
## Cloud SK magic, spec G125, the cards in the walked valley from New Journey (hybrid), by keys and card buttons. A help,
## said here: the journey's rules are set on the running journey (what New Journey's rows hand over at its start; that road
## is test_sk_magic_knobs), and the hour is moved on until the teacher is out of doors.
##   KL1  "a spell only with a teacher": the table's writing row is shut and says who teaches and where
##   KL2  the teacher's card has the row instead, and the spell written there is in the book, for ink and half an hour
##   KL3  "no magic": the table is no station, the teacher has no lesson, and the spell he wrote before does not answer
##   KL4  back at the usual rules the table writes again
## Planted: SK_KNOB_FAULT=1 leaves the rules unset: KL1 to KL3 fail.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_knobs_live.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(600)])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_magic_knobs_live: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 4 else 0)


func _rule(key: String, to: Variant) -> void:
	if OS.get_environment("SK_KNOB_FAULT") == "":
		v.session.game_session.config_overrides[key] = to


func _spec() -> Dictionary:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	return c.get(&"_spec") if c != null and bool(c.call(&"is_open")) else {}


func _row(id: String) -> Dictionary:
	for r: Dictionary in _spec().get("choices", []):
		if String(r.get("id", "")) == id:
			return r
	return {}


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_knobs_live")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("KL0", false, "New Journey boots the valley", j.get("error", ""))
		await _end(j)
		return
	await J.frames(self, 10)
	var slot := v.local_slot
	var c := ValleyMagicLife.craft(v)
	var ml := ValleyMagicLife.of(v)
	J.grant(v, 12, 200, [], [])
	var teacher := String(ValleyMagicLife.tutor_of(v).get("name", ""))

	_rule("magic.spellmaking", "tutor_only")
	await J.open_place(self, v, "table")
	var w := _row("write")
	_gate("KL1", not w.is_empty() and not bool(w.enabled) and teacher != "" and teacher in String(w.hint) and not await J.click(self, v, "write"),
		"alone at the table nothing is written, and it says whom to ask", w)
	ml.close_card()

	var met := await J.ask_tutor(self, v)
	var coin := c.coin(slot)
	var h0 := float(v.atmosphere_rig.get_hour())
	await J.click(self, v, "write")
	await J.click(self, v, "school:heat")
	await J.click(self, v, "form:touch")
	await J.frames(self, 3)
	var book := c.bridge().spellbook_of(slot)
	var ink: Dictionary = SpellCraft.rules()["write"]
	var ran := fposmod(float(v.atmosphere_rig.get_hour()) - h0, 24.0) * 60.0      # on the sky: the Chronicle counts whole hours
	_gate("KL2", met and book.size() == 1 and coin - c.coin(slot) == int(ink.price_cp) and ran >= float(ink.minutes) - 0.5 and ran < float(ink.minutes) + 15.0, "beside the teacher it is written, for ink and time",
		"met %s book %s coin %d -> %d, %.0f minutes, said '%s'" % [met, book.size(), coin, c.coin(slot), ran, ml.last_line])
	ml.close_card()

	_rule("magic.spellmaking", "free")
	_rule("magic.prevalence", "none")
	var sp := v._valley_spells()
	sp.knobs["magic.prevalence"] = SpellCraft.knob(v.session, "magic.prevalence", "common")      # (the caster takes its rules when the world is built)
	await J.open_place(self, v, "table")
	var rows: Array = (_spec().get("choices", []) as Array).map(func(r: Dictionary) -> String: return String(r.id))
	var res := sp.cast_composed(slot, v.player_actor.global_position + Vector3.UP, v.player_actor.global_position + Vector3(0, 1, 1), 0)
	var said := ValleySpellCaster.ScreenWords.w(ValleySpellCaster.NO_MAGIC)      # (the caster answers in the screen's own words; NO_MAGIC is their key)
	_gate("KL3", not rows.has("write") and ValleyMagicLife.tutor_of(v).is_empty() and not bool(res.ok) and String(res.why) == said and said != ValleySpellCaster.NO_MAGIC,
		"where there is no magic nothing teaches it and nothing answers", "%s %s" % [rows, res])
	ml.close_card()

	_rule("magic.prevalence", "common")
	sp.knobs["magic.prevalence"] = "common"
	await J.open_place(self, v, "table")
	_gate("KL4", bool(_row("write").get("enabled", false)) and not _row("learn:forms:cone").is_empty(), "at the usual rules the table writes and teaches again", _row("write"))
	await _end(j)
