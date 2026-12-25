extends SceneTree
## Cloud SK magic, live from New Journey (sk_magic_journey.gd): "Rot the prison bars" (spec row G111). The road watch's
## lock-up, by the interact key and the cards' buttons.
## Seeded, said here: the sentence itself (twenty hours, as the arrest's "go quietly" begins it: that way in is
## test_life_law's) with three measures of grain in the pack; Rot is put into his hand after the first look at the card
## (learning it is test_sk_magic_places); his Will is filled and his health made whole before each cast on the bars; where
## the guard's hours are not the wanted ones (or he would be back early) he waits by the card's own "Wait an hour".
##   BR0  New Journey; locked up, hands empty; the cell's card offers no way out to one who does not know rot
##   BR1  knowing it: the card shows the guard, the bars and the choice; with too little Will it is shut. Fault: bars
##   BR2  laid on with the guard at the rail: seen; the bars are mended, more hours are put on, he stays at the rail
##        Fault: bars.more_hours=0
##   BR3  a bar at a time while the guard is on his round: Will, health and the clock pay, the bars go, he is outside
##        Fault: bars.bite_hp=0; bars.stages=1; bars.minutes=0
##   BR4  out: hands his own, the breakout on the one wanted record with its bounty and a warrant, the rest and his grain
##        owed; the arrest card does not take coin for it. Fault: SK_RIVER_FAULT=owed
##   BR5  the same after a quick save and a quick load
##   BR6  back of his own will at the lock-up's door: the rest is served, the charge is answered, the grain comes back
##   BR7  the engine said no error in all of it
## Run: godot --headless --path game --script res://tests/sk/test_sk_bars.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_lib.gd")

var checks := 0
var fails := 0
var v: LivingValley
var life: ValleyLawLife
var slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 900 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_bars: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 8 else 0)


func law() -> ValleyLaw:
	return ValleyLaw.of(v.session)


func _fact(k: String) -> String:
	var card: Variant = life._card
	if card == null or not is_instance_valid(card):
		return ""
	for f: Dictionary in (life.last_spec.get("facts", []) as Array):
		if String(f.k) == k:
			return String(f.v)
	return ""


func _row(id: String) -> Dictionary:
	for c: Dictionary in (life.last_spec.get("choices", []) as Array):
		if String(c.id) == id:
			return c
	return {}


## The cell's card by the key (open already after a cast on the bars).
func _card() -> bool:
	if life.card_kind() != "cell":
		LJ.face(v, life.places(v).cell)
		await J.frames(self, 3)
		await J.press(self, &"interact")
		await J.frames(self, 4)
	return life.card_kind() == "cell"


func _guard_now() -> String:
	return PrisonBars.guard_does(PrisonBars._seed(law()), law().now_tick(), int(law().bars(slot).watched))


## Waits by the card until the guard does `what` (and is not back early from it). False when the time runs out first.
func _wait_for(what: String) -> bool:
	for _i in 30:
		if _guard_now() == what and (what == "rail" or PrisonBars.finds(PrisonBars._seed(law()), slot, law().now_tick(), what, true) == ""):
			return true
		if law().minutes_left(slot) <= 60 or not await _card():
			return false
		if not await J.choose(self, v, "wait_hour"):
			return false
		await J.frames(self, 6)
	return false


func _well() -> void:
	J.fill(v)
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_bars")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("BR0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	await J.frames(self, 10)
	J.plant()
	var p: Variant = QP.new(self, "sk_bars")
	p.v = v
	slot = v.local_slot
	life = ValleyLawLife.of(v)
	v.session.surfaces.credit_goods(slot, &"grain", 3 - v.session.surfaces.goods_of(slot, &"grain"))
	law().start_sentence(slot, 20, "taken up on the road")
	await J.frames(self, 6)
	var cell: Vector3 = life.places(v).cell
	var in_cell := ValleyLawLife._flat(v.player_actor.global_position, cell) <= ValleyLawLife.CELL_R + 0.3
	var open := await _card()
	_gate("BR0", in_cell and open and v.session.surfaces.goods_of(slot, &"grain") == 0 and _row(PrisonBars.CHOICE).is_empty() and not _row("wait_hour").is_empty(), "locked up, and nothing said of rot",
		"in the cell %s, choices %s" % [in_cell, LJ.card_ids(v)])
	life.close_card()

	J.grant(v, 0, 0, ["rot"], [])
	var w := v._valley_spells().will_of(v.player_actor.actor_id)
	w["cur"] = 3.0
	await _card()
	var shut := _row(PrisonBars.CHOICE)
	life.close_card()
	_well()
	await _card()
	var row := _row(PrisonBars.CHOICE)
	_gate("BR1", not shut.is_empty() and not bool(shut.enabled) and bool(row.get("enabled", false)) and _fact(PrisonBars.word("guard")) == PrisonBars.word(_guard_now()) and _fact(PrisonBars.word("bars")) != "",
		"one who knows rot is offered the bars", "guard: %s; bars: %s; '%s'" % [_fact(PrisonBars.word("guard")), _fact(PrisonBars.word("bars")), row.get("text", "")])

	# ---- caught
	var rail := await _wait_for("rail")
	var left := law().minutes_left(slot)
	_well()
	await _card()
	await J.choose(self, v, PrisonBars.CHOICE)
	await J.frames(self, 4)
	_gate("BR2", rail and law().serving(slot) and int(law().bars(slot).eaten) == 0 and law().minutes_left(slot) >= left + 120 and _guard_now() == "rail" and life.last_line.contains("mended"),
		"seen at it by the guard at the rail", "%d -> %d minutes left; '%s'" % [left, law().minutes_left(slot), life.last_line])

	# ---- and not caught
	var stages := int(PrisonBars.rules().get("stages", 0))
	var paid := true
	var n := 0
	while law().serving(slot) and n < 6:
		if not await _wait_for("round"):
			print("INFO no round long enough: %d minutes left, guard %s" % [law().minutes_left(slot), _guard_now()])
			break
		_well()
		var hp := v.player_actor.vitals.hp
		var t := law().now_tick()
		await _card()
		if not await J.choose(self, v, PrisonBars.CHOICE):
			break
		n += 1
		var w2 := v._valley_spells().will_of(v.player_actor.actor_id)
		print("INFO bar %d: Will %.0f of %.0f, health %.0f -> %.0f, %d minutes; '%s'" % [n, w2.cur, w2.max, hp, v.player_actor.vitals.hp, law().now_tick() - t, life.last_line])
		paid = paid and float(w2.cur) < float(w2.max) - 5.0 and v.player_actor.vitals.hp <= hp - 5.0 and law().now_tick() >= t + 60
		await J.frames(self, 2)
	await J.frames(self, 10)
	var off := ValleyLawLife._flat(v.player_actor.global_position, cell)
	_gate("BR3", n == 3 and stages == 3 and paid and not law().serving(slot) and off > ValleyLawLife.CELL_R + 0.5, "bar by bar, and out", "%d casts, he stands %.1f m from the cell's middle" % [n, off])
	if law().serving(slot):
		await _end(j)
		return

	# ---- wanted
	await J.frames(self, 30)
	if OS.get_environment("SK_RIVER_FAULT") == "owed":
		law()._st(slot)["owed"] = {}
	var rec := law().record(slot)
	var words := law().charge_words(slot)
	var owed := law().owed_hours(slot)
	var stowed: bool = v.hands_stowed_by.has(&"lockup")
	var card := v._deeds_presenter().open_arrest()
	await J.frames(self, 4)
	var pay := {}
	for i in 12:
		var b: Button = v.hud_orchestrator.interaction_card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == "arrest:pay":
			pay = {"off": b.disabled}
	v._deeds_presenter().close_card()
	_gate("BR4", bool(rec.wanted) and bool(rec.warrant) and int(rec.bounty) > 0 and words == PrisonBars.word("crime") and owed > 0 and not stowed and bool(pay.get("off", false)) \
		and v.session.surfaces.goods_of(slot, &"grain") == 0, "an escaped prisoner on the one record", "%s, bounty %d, warrant with %s; %d hours owed; fine shut %s; card %s" % [words, rec.bounty, rec.guard_name, owed, pay, card.keys()])

	var at := v.player_actor.global_position
	await J.press(self, &"quick_save")
	law()._st(slot)["owed"] = {}
	await J.press(self, &"quick_load")
	await J.frames(self, 30)
	life = ValleyLawLife.of(v)
	_gate("BR5", not law().serving(slot) and law().owed_hours(slot) == owed and law().charge_words(slot) == words and v.player_actor.global_position.distance_to(at) < 2.0, "the same after a save and a load",
		"%d hours owed, %s" % [law().owed_hours(slot), law().charge_words(slot)])

	# ---- back
	var door: Vector3 = life.places(v).cell_door
	await LJ.walk_to(self, v, door, 0.3)
	await J.frames(self, 4)
	var pr := LJ.prompt(v)
	await J.press(self, &"interact")
	await J.frames(self, 4)
	var kind := life.card_kind()
	await J.choose(self, v, "go_back")
	await J.frames(self, 6)
	var in_again := law().serving(slot)
	var mins := law().minutes_left(slot)
	var clean := law().open_charges(slot).is_empty()
	await _card()
	await J.choose(self, v, "wait_out")
	await J.frames(self, 10)
	_gate("BR6", kind == "back" and in_again and absi(mins - owed * 60) <= 60 and clean and not law().serving(slot) and v.session.surfaces.goods_of(slot, &"grain") == 3 and law().owed_hours(slot) == 0,
		"back of his own will, and the rest served", "prompt '%s', %d minutes, charges answered %s, grain %d" % [pr, mins, clean, v.session.surfaces.goods_of(slot, &"grain")])
	_gate("BR7", p.trap.count == 0, "no error in all of it", "%d %s" % [p.trap.count, p.trap.lines.slice(0, 3)])
	await _end(j)
