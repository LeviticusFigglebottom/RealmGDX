extends SceneTree
## Cloud SK magic, spec G117 (reagents): the pouch filled at the writing table from the pack, and the written spells it
## feeds, from New Journey (hybrid) by keys and card buttons. Helps, said here: practice at 12, 200 coppers, Frost known;
## two measures of stone in the pack as bought; Will filled before each cast; fine weather, ten in the morning.
##   PO0  before he has written a spell nobody speaks of powders; after, the row is there; without the stuff it is shut
##   PO1  one measure goes in: a stone less, six casts of Frost in the pouch, and the card says so
##   PO2  a fed Frost Dart hurts the same post a third more than a plain one, for the same Will, and one cast is gone
##   PO3  the known Flame takes nothing from the pouch
##   PO4  quick save and quick load keep what is in it
##   PO5  the last of it is said, and the next Dart is a plain one again
## Planted: SK_MAGIC_FAULT=pouch.strength=1.0 fails PO2; pouch.casts=0 fails PO1; pouch.level=99 fails PO1.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_pouch.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const POST := "dummy_timber"

var checks := 0
var fails := 0
var v: LivingValley
var field: SpellField


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(500)])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_magic_pouch: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 6 else 0)


func _row(id: String) -> Dictionary:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if c != null and bool(c.call(&"is_open")):
		for r: Dictionary in (c.get(&"_spec") as Dictionary).get("choices", []):
			if String(r.get("id", "")) == id:
				return r
	return {}


func _post() -> Dictionary:
	return v.combat_encounters._targets_by_id.get(POST, {})


## The spell at the post once what lay on it is over: {hurt, will}.
func _at(spell: String) -> Dictionary:
	var end := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < end and not field.statuses(POST).is_empty():
		await process_frame
	await J.staff(self, v)
	if not await J.ready(self, v, spell):
		return {"hurt": -1.0, "will": 0.0}
	J.fill(v)
	var will := v._valley_spells().will_of(v.player_actor.actor_id)
	var had := int(_post().hits_taken)
	var w0 := float(will.cur)
	await J.look(self, v, (_post().pos as Vector3) + Vector3(0.0, 1.0, 0.0))
	var r := await J.cast(self, v)
	end = Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < end and int(_post().hits_taken) == had:
		await process_frame
	return {"hurt": float(_post().last_damage) if int(_post().hits_taken) > had else 0.0, "will": w0 - float(r.get("will", w0))}


func _run() -> void:
	J.plant()
	var j: Dictionary = await J.begin(self, "sk_magic_pouch")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("PO", false, "New Journey boots the valley", j.get("error", ""))
		await _end(j)
		return
	field = SpellField.of(v)
	v.ai_director.set_hour(10.0)
	v.session.set_weather_mode("clear")
	await J.frames(self, 10)
	var slot := v.local_slot
	var c := ValleyMagicLife.craft(v)
	var ml := ValleyMagicLife.of(v)
	J.grant(v, 12, 200, ["cold"], [])
	await J.open_place(self, v, "table")
	var early := _row("pouch")
	ml.close_card()
	await J.write(self, v, [["cold", "bolt"]])
	await J.open_place(self, v, "table")
	var later := _row("pouch")
	await J.click(self, v, "pouch")
	var stones := int(v.session.surfaces.goods_of(slot, &"stone"))
	v.session.surfaces.credit_goods(slot, &"stone", -stones)
	await J.click(self, v, "back")
	await J.click(self, v, "pouch")
	var shut := _row("pouch:cold")
	_gate("PO0", early.is_empty() and not later.is_empty() and not shut.is_empty() and not bool(shut.enabled) and not await J.click(self, v, "pouch:cold"), "the row comes with the first written spell, and asks for the stuff", "%s | %s" % [early, shut])

	v.session.surfaces.credit_goods(slot, &"stone", 2)
	await J.click(self, v, "back")
	await J.click(self, v, "pouch")
	await J.click(self, v, "pouch:cold")
	_gate("PO1", c.pouch(slot, "cold") == 6 and int(v.session.surfaces.goods_of(slot, &"stone")) == 1 and "6" in ValleyMagicLife._pouch_line(c, slot), "one measure of stone, six casts of Frost",
		"pouch %s, stone left %d, said '%s'" % [ValleyMagicLife._pouch_line(c, slot), v.session.surfaces.goods_of(slot, &"stone"), ml.last_line])
	ml.close_card()

	await LJ.walk_to(self, v, (_post().pos as Vector3) + Vector3(0.0, 0.0, 6.0), 0.0)
	var strong := await _at("Frost Dart")
	var after_one := c.pouch(slot, "cold")
	(c._st(slot)["pouch"] as Dictionary).erase("cold")       # (the plain one, for the measure)
	var plain := await _at("Frost Dart")
	(c._st(slot)["pouch"] as Dictionary)["cold"] = after_one
	_gate("PO2", float(plain.hurt) > 0.0 and absf(float(strong.hurt) / float(plain.hurt) - 1.35) < 0.08 and is_equal_approx(float(strong.will), float(plain.will)) and after_one == 5,
		"a fed Dart hurts a third more for the same Will", "fed %s plain %s, %d casts left" % [strong, plain, after_one])
	var flame := await _at("Flame")
	_gate("PO3", float(flame.hurt) > 0.0 and c.pouch(slot, "cold") == 5 and c.pouch(slot, "heat") == 0, "the known Flame takes nothing from it", flame)

	(c._st(slot)["pouch"] as Dictionary)["cold"] = 1
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	c.from_dict(slot, {})
	await J.press(self, &"quick_load")
	await J.frames(self, 60)
	c = ValleyMagicLife.craft(v)
	field = SpellField.of(v)
	ml = ValleyMagicLife.of(v)
	_gate("PO4", c.pouch(slot, "cold") == 1, "a quick save and load keep it", ValleyMagicLife._pouch_line(c, slot))
	v.session.set_weather_mode("clear")
	await LJ.walk_to(self, v, (_post().pos as Vector3) + Vector3(0.0, 0.0, 6.0), 0.0)
	var last := await _at("Frost Dart")
	var line := ml.last_line
	var bare := await _at("Frost Dart")
	_gate("PO5", c.pouch(slot, "cold") == 0 and "gone" in line and float(last.hurt) > float(bare.hurt) * 1.2 and float(bare.hurt) > 0.0, "the last of it is said, and the next is plain", "last %s, then %s, said '%s'" % [last, bare, line])
	await _end(j)
