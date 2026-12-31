extends SceneTree
## What the first hour's gate says, and when (scenes/valley/valley_first_hour.gd), in the live valley.
##   HF1  the first time he is badly hurt one line says what mends him, with what he carries: on the bar by its key, in the pack, or nothing
##   HF2  not while blades are out; once in a journey, and it is kept by the guided road's save
##   HF3  "X is asking for you" waits while he fights and is told after; planted, it comes in the middle of it
##   godot --headless --path game --script res://tests/ui/test_hurt_and_fight.gd

const Host := preload("res://tests/ui/text_fit_host.gd")

var h: Host
var v: LivingValley


func _initialize() -> void:
	_go.call_deferred()


func _fight(on: bool) -> void:
	v.hud.set_blade(on, 0.0 if on else 60.0)


func _go() -> void:
	h = Host.new(self)
	v = await h.open_valley("hurt_and_fight")
	ValleyTalk.of(v).close()
	v.hud_orchestrator.close_interaction_card()
	v.hud_orchestrator.close_screens()
	v.sync_modal_input_state(true)
	await h.settle(20)
	var fh := ValleyFirstHour.of(v)
	var gear := PlayerGear.of(v.session, 0)
	# HF1 the words
	for it: ItemModel in gear.ledger.list_items(0):
		if ValleyFirstHour._mends(it):
			gear.use_item(it.item_id)
	var none := ValleyFirstHour.hurt_words(gear)
	h.ok(none.contains("bed") and none.contains("healer"), "HF1 with nothing on him: %s" % none)
	var roll := GearMaker.make(gear.ledger.data, "bandages", GearMaker.context(v.session, int(gear.ledger.slot_state(0)["person_id"]), "middling", 3))
	gear.take_new(roll, false)
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		if int(gear.quick(c).get("item_id", 0)) == roll.item_id:
			gear.set_quick(c, {})
	var pack := ValleyFirstHour.hurt_words(gear)
	h.ok(pack.contains("bandages") and pack.contains("pack"), "HF1 in the pack: %s" % pack)
	gear.set_quick(5, {"kind": "item", "item_id": roll.item_id})
	var bar := ValleyFirstHour.hurt_words(gear)
	h.ok(bar.contains("bandages") and bar.contains("[@spell_slot_1]"), "HF1 on the bar: %s" % bar)
	# HF2 when
	fh.met.erase(ValleyFirstHour.HURT_KEY)
	var vit := v.player_actor.vitals
	vit.hp = vit.max_hp * 0.2
	_fight(true)
	fh._hurt_hint(v.hud)
	h.ok(not fh.met.has(ValleyFirstHour.HURT_KEY), "HF2 nothing while blades are out")
	_fight(false)
	v.hud.forget_toasts()
	fh._hurt_hint(v.hud)
	var said := v.hud._status_toast_lbl.text
	h.ok(said.contains("badly hurt") and not said.contains("[@"), "HF2 after it: %s" % said)
	v.hud.forget_toasts()
	v.hud._status_toast_lbl.text = ""
	fh._hurt_hint(v.hud)
	h.ok(v.hud._status_toast_lbl.text == "", "HF2 once in a journey")
	var o := v.get_node_or_null("ValleyOrientation") as ValleyOrientation
	h.ok(o != null and o.line() != null and o.line().first_met(0).has(ValleyFirstHour.HURT_KEY), "HF2 the journey keeps it")
	vit.hp = vit.max_hp
	# HF3
	for planted: bool in [true, false]:
		ValleyFirstHour.planted_in_a_fight = planted
		fh.shown.clear()
		fh.ambient_log.clear()
		fh.name_log.clear()
		fh.queue.clear()
		fh.arrived_at = -1
		_fight(true)
		var may := fh.may_show("Someone is asking for you.", "story")
		h.ok(may == planted, "HF3 in a fight %s" % ("planted, as it was: told" if planted else "it waits"))
	ValleyFirstHour.planted_in_a_fight = false
	_fight(false)
	h.ok(fh.may_show("Someone is asking for you.", "story"), "HF3 it is told after")
	quit(await h.finish("HURT_SUMMARY"))
