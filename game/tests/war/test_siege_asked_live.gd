extends "res://tests/war/test_siege_seen.gd"
## Cloud U: a siege somebody asks him to help with, from New Journey, in a town of the open country; by keys alone.
##   LA1  the siege comes: one notice tells it, not two (planted: two)
##   LA2  at the town's works the serjeant asks: how many they are, why the host came, why him, and his two answers; not the besiegers' two
##   LA3  at the besiegers' banner are their two, and not the town's
##   LA4  he says yes: the fight is on; the journal and the goal line have it, with size; no pop-up repeats it
##   LA5  the wall fought for, the serjeant speaks of it, and says how long the town has; the journal has that day
##   LA6  a quick save and load keep the task and what he did
##   LA7  the host goes: told once; the serjeant is still there, thanks him by what he did, and then he is gone
##   planted: with nobody asking, LA2's row is red
##   godot --headless --path game --script res://tests/war/test_siege_asked_live.gd

const DT := 0.05


## Every card of the journal that comes up for a siege from now on.
func _listen() -> void:
	var on := func(_sl: int, kind: StringName, e: Dictionary, _text: String) -> void:
		if String(e.get("quest_id", "")).begins_with(SiegeWatch.QUEST):
			popped.append(kind)
	v.session.quest_log.told.connect(on)


func _task() -> Dictionary:
	for t: Dictionary in v.session.quest_log.tasks(v.local_slot, ValleyRumours.today(v)):
		if String(t.quest_id).begins_with(SiegeWatch.QUEST):
			return t
	return {}


## The row `id` of the open card, by its number key. (Not by the mouse: the headless root window is two pixels wide, and nothing is ever
## under the pointer; test_mouse_business has the mouse on such cards.) A card heeds nothing in its first half second.
func _pick(id: String) -> bool:
	var b := _card_button(v, id)
	if b == null or b.disabled:
		return false
	var n := int(b.text.get_slice(".", 0))
	await create_timer(0.7).timeout
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = (KEY_0 + n) as Key
		ev.physical_keycode = ev.keycode
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)
	await _frames(6)
	return n > 0


## At the serjeant, by the key: what his card says, "" when none opens.
func _serjeant() -> String:
	await _esc_out(v)
	var at := _vs().asks.post()
	if at == Vector3.INF:
		return ""
	for k in 8:
		var a := TAU * float(k) / 8.0
		await _stand(v, at + Vector3(sin(a), 0.0, cos(a)) * 1.5, at)
		await _frames(6)
		if v.interact_prompt().contains("serjeant") or _vs().last_prompt.contains("serjeant"):
			await _press_action(&"interact")
			await _frames(4)
			if _vs()._card_open():
				return _said()
	print("  no serjeant: prompt '%s' / '%s', at %s" % [v.interact_prompt(), _vs().last_prompt, str(at)])
	return ""


func _said() -> String:
	var out: PackedStringArray = []
	for n: Node in v.hud_orchestrator.interaction_card.find_children("*", "", true, false):
		if n is Control and not (n as Control).is_visible_in_tree():
			continue
		if n is Label or n is Button:
			out.append(String(n.get(&"text")))
		elif n is RichTextLabel:
			out.append((n as RichTextLabel).get_parsed_text())
	return " / ".join(Array(out).filter(func(x: String) -> bool: return x != ""))


func _fight_out() -> void:
	var vb := ValleyBattle.of(v)
	var wb := ValleyWarBand.of(v)
	wb.auto_tick = false
	vb.auto_tick = false
	await _stand(v, (vb.battle.center as Vector3) - (vb.battle.dir as Vector3) * 4.0, vb.battle.center)
	await _frames(4)
	var steps := 0
	while vb.is_active() and steps < 7000:
		v.combat_encounters.set_player_targets([{"slot": v.local_slot, "actor": v.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
		v.combat_encounters.tick_encounters(DT, v.player_actor.global_position, false, false, false)
		wb.tick(DT)
		vb.tick(DT)
		steps += 1
		if steps % 300 == 0:
			await _frames(1)
	wb.auto_tick = true
	vb.auto_tick = true
	await _frames(10)


func _far() -> void:
	var s := v.session
	var ch: Object = s.chronicle
	v.enable_autosave = false
	_set_purse(v, 3000)
	for i in range(1, s.valley_map.hamlets.size()):
		if int((s.valley_map.hamlets[i] as Dictionary).get("settlement_id", 0)) == at:
			await _trip_via_waystone(v, i)
			await _settle_road(v, ValleyRoadTravel.find(v), v.local_slot)
	sid = int(s.active_settlement_id)
	_gate("LA0", sid == at, "he is in the town it will be about", s.settlement_name(sid))
	if sid != at:
		return
	_listen()
	print("  SETUP: besieged after %d days" % WW.besiege(ch, sid, 900, DAYS))
	s.sync_all()
	await _frames(90)
	await _hour_to(10)
	for _i in 200:
		if _besieged() and _vs().props != null:
			break
		await _frames(1)
	var told := _heard_of_it()
	_gate("LA1", _besieged() and told.size() == 1, "the siege is told once", str(told).left(700))
	if not _besieged():
		return

	SiegeWatch.planted = "mute"
	var mute := await _serjeant()
	SiegeWatch.planted = ""
	_gate("LA2p", mute == "", "planted: nobody asks, and the row is red", mute.left(120))
	var ask := await _serjeant()
	var ids := _card_ids(v)
	print("  THE SERJEANT: %s" % ask)
	_gate("LA2", ask.contains("You carry a blade") and (ask.contains("You want to know why?") or ask.contains("nobody has come to the wall")) and "defend" in ids and "sneak" in ids and not "attack" in ids and not "bargain" in ids,
		"the serjeant asks him, and says why", str(ids))
	await _esc_out(v)
	var lines := await _lines_card()
	var theirs := _card_ids(v)
	print("  THE BANNER: %s" % _said())
	_gate("LA3", lines and "attack" in theirs and "bargain" in theirs and not "defend" in theirs and not "sneak" in theirs, "the besiegers' two answers are at their banner", str(theirs))
	await _esc_out(v)

	await _serjeant()
	var cards0 := _pops()
	var clicked := await _pick("defend")
	var on := ValleyBattle.of(v).is_active()
	var t := _task()
	print("  THE TASK: %s" % str(t))
	_gate("LA4", clicked and on and String(t.get("why", "")) != "" and int(t.get("scale", 0)) == PlayerQuestLog.SCALE_TOWN and _pops() == cards0, "his key pressed, the fight is on; the journal has the task, and nothing pops up", "clicked %s, fight %s, pops %d" % [clicked, on, _pops() - cards0])
	if on:
		await _fight_out()
	print("  THE FIGHT: %s" % str((ValleyBattle.of(v).history.back() as Dictionary).get("text", "")) if not ValleyBattle.of(v).history.is_empty() else "")
	ValleyBattle.of(v).clear_field()
	await _hour_to(10)
	for _i in 12:                                    # an hour at a time, as it goes when he walks about
		ValleyOrientation.pass_minutes(v, 60)
		await _frames(4)
	await _hour_to(10)
	await _frames(20)
	if not _besieged():
		_gate("LA5", false, "the siege still stands the next day")
		return
	_gate("LA4", v.hud.goal_text().contains("works of"), "the goal line has it", v.hud.goal_text())
	var again := await _serjeant()
	t = _task()
	print("  AGAIN: %s\n  THE TASK: %s\n  THE GOAL LINE: %s" % [again, str(t), v.hud.goal_text()])
	_gate("LA5", (again.contains("because of you") or again.contains("stood with us")) and again.contains("fingers") and int(t.get("due", -1)) > ValleyRumours.today(v) and String(t.get("if_late", "")) != "",
		"he speaks of what was done, and the journal has the day", "siege %s" % str(_vs().state().siege))
	await _esc_out(v)

	await _press_action(&"quick_save")
	await _frames(6)
	await _press_action(&"quick_load")
	await _frames(60)
	if v.session.quest_log.told.get_connections().size() < 2:          # the load made a new one
		_listen()
	var u := _task()
	_gate("LA6", not u.is_empty() and int(u.due) == int(t.due) and String(u.aim) == String(t.aim) and _vs().asks.helped(v.local_slot), "a quick save and load keep it", str(u).left(300))

	# SETUP: the hosts of their enemies shrink to forty, the town's own realm's is strong: it comes and drives them off.
	ch = v.session.chronicle
	var owner := int(ValleySiege.town_row(v.session, sid).get("owner", 0))
	_vs().caption_log.clear()
	var pops := _pops()
	for d in 160:
		if not _besieged():
			print("  SETUP: the host has gone after %d quarter days" % d)
			break
		for p: Dictionary in ch.call(&"get_parties"):
			if String(p.get("kind", "")) == "army":
				ch.call(&"debug_set_host_troops", int(p.id), 6000 if int(p.owner) == owner else 40)
		ValleyOrientation.pass_minutes(v, 360)
		await _frames(6)
	await _hour_to(10)
	await _frames(60)
	var ended := str(_vs().caption_log.filter(func(x: String) -> bool: return x != ""))
	var bye := await _serjeant()
	print("  THE END: notices %s; pop-ups %d; %s" % [ended, _pops() - pops, bye])
	var gone := await _pick("leave")
	await _frames(40)
	_gate("LA7", not _besieged() and ended == "[]" and _pops() - pops == 1 and (bye.contains("to your face") or bye.contains("nobody here forgets it")), "told once, and the serjeant thanks him", "%s, %d" % [ended, _pops() - pops])
	_gate("LA7", gone and _vs().asks.post() == Vector3.INF, "and then his work there is done")


## Cards of the journal shown or waiting since the start.
func _pops() -> int:
	return popped.size()


var popped: Array = []


## What was said of the siege's beginning, by the siege itself and by the realm's herald to this slot.
func _heard_of_it() -> Array:
	var out: Array = _vs().caption_log.filter(func(x: String) -> bool: return x.contains("siege"))
	var town := v.session.settlement_name(sid)
	for n: Variant in _feed():
		if str(n).contains(town) and str(n).contains("besieged by"):
			out.append(str(n))
	return out


func _feed() -> Array:
	return v.session.notice_feed.get_toasts(v.local_slot) + v.session.notice_feed.get_pending_toasts(v.local_slot)
