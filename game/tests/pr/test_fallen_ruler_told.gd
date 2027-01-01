extends SceneTree
## Cloud PR gate, spec ledger S07: a month after a ruler falls the town still tells of it, by name.
## A New Journey by its buttons, then days pass until the walked town's realm has lost its ruler; a month later:
##   FR01 the Chronicle's own notables hold it in mind (Chronicle.get_fates, SIM_CONTRACT 20.15)
##   FR02 the interact key before one of the townsfolk: somebody brings it up unasked, with the fallen ruler's name, and
##        not everybody does
##   FR03 asked "Heard any rumours?" by the choice's button, one who had not brought it up tells it by name
##   FR04 the same person does not tell it to him twice
##   FR05 F5 and F9: the town still remembers the same, and that person still does not repeat it
## The rule itself, on rows made up here:
##   FR06 a ruler since gone and the player's own crowning are left out; a fallen realm, a coup and a plague at the door
##        are told in lines of their own with every name filled in
##
##   godot --headless --path game --script res://tests/pr/test_fallen_ruler_told.gd [-- --plant]   (exit = failures)
## --plant: the talk is cut off from the Chronicle's memory; FR02 and FR03 must fail.

const U := preload("res://people/tests/t_util.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const Grammar := preload("res://dialogue/text_grammar.gd")
const MONTH := 30
const YEARS := 80

var d: RefCounted
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


## The newest throne of the town's own realm that changed hands and is still spoken of, or {}.
func _throne() -> Dictionary:
	for f: Dictionary in TownFates.of(v.session):
		if bool(f.home) and String(f.what) in ["heir", "coup", "claim"] and String(f.old_ruler) != "" and String(f.line) != "heir.sits":
			return f
	return {}


func _close_talk() -> void:
	for _i in 4:
		if not ValleyTalk.of(v).is_open():
			break
		await d.press(&"ui_cancel")
		await d.frames(3)
	ValleyTalk.of(v).close()
	v.hud_orchestrator.close_interaction_card()


## Stands before the resident and presses the interact key: the lines of the greeting ([] when nobody answered).
func _greet(key: String) -> Array:
	var talk := ValleyTalk.of(v)
	for a: ValleyResidents.Agent in talk._residents().agents:
		if a.key != key:
			continue
		var at := a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.4
		var y := float(v.world.landscape.ground_y_at(at.x, at.z)) + 0.1
		v.world.teleport_player(v.player_actor, Vector3(at.x, y, at.z))
		v.player_actor.face_yaw = atan2(a.pos.x - at.x, a.pos.z - at.z)
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		for _i in 2:
			await physics_frame
		await d.press(&"interact")
		await d.frames(3)
		return _said() if talk.is_open() else []
	return []


## What the open conversation's last answer said.
func _said() -> Array:
	return (_last.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.text))


var _last: Dictionary = {}


## The choice of that id, by its button in the panel.
func _ask(id: String) -> bool:
	if not _on_page(id) and _on_page("menu:questions"):          # what is only asked stands on the second page (the talk's menu of 31 Dec)
		await _ask("menu:questions")
	for _n in 4:                                                 # and some on the page after
		if _on_page(id) or not _on_page("menu:more") or id == "menu:more":
			break
		await _ask("menu:more")
	var i := (ValleyTalk.of(v).last_response.get("page", []) as Array).find_custom(func(m: Dictionary) -> bool: return String(m.id) == id)
	var btns: Array[Button] = ValleyTalk.of(v).panel.choice_buttons()
	if i < 0 or i >= btns.size():
		return false
	btns[i].pressed.emit()
	await d.frames(4)
	return true


var in_scene := false
var after_scene := []              # [who, the row he took, the question stands in the next talk]
var asks := [0, 0]                 # how many had news for him, and with how many of them the question stood there


func _there_is_a_question(who: String) -> bool:
	var talk := ValleyTalk.of(v)
	in_scene = false
	var news: bool = (talk._service() as DialogueService).has_news(talk._player_person(), talk.talking)
	if String(talk.last_response.get("scene", "")) != "":        # a matter of their own stands first and has the page to itself: the news waits for the next talk
		in_scene = true
		return false
	if not _on_page("topic:rumours") and _on_page("menu:questions"):
		await _ask("menu:questions")
	for _n in 4:
		if _on_page("topic:rumours") or not _on_page("menu:more"):
			break
		await _ask("menu:more")
	for _n in 4:                       # "What's the news?" is one row: what troubles the town is its first answer, and it stands there again for the next
		var other := (talk.last_response.get("page", []) as Array).filter(func(m: Dictionary) -> bool: return bool(TalkMenu.rule(String(m.id)).get("news", false)))
		if _on_page("topic:rumours") or other.is_empty():
			break
		await _ask(String(other[0].id))
		if _on_page("menu:questions"):
			await _ask("menu:questions")
	var there := _on_page("topic:rumours")
	asks[0] += int(news)
	asks[1] += int(news and there)
	if news and not there:
		print("has news and is not asked: %s | he may ask: %s | they may offer: %s" % [who, (talk.last_response.get("page", []) as Array).map(func(m: Dictionary) -> String: return String(m.id)), (_last.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m.id))])
	return there


## He puts the matter off, or says no, and speaks to them again: the usual talk is theirs again, and the question stands in it.
func _put_off(key: String, who: String) -> void:
	for id: String in ["scene:row:later", "scene:row:refuse", "scene:row:no", "scene:row:later_then"]:
		if _on_page(id) and await _ask(id):
			await _close_talk()
			if (await _greet(key)).is_empty():
				return
			var news: bool = (ValleyTalk.of(v)._service() as DialogueService).has_news(ValleyTalk.of(v)._player_person(), ValleyTalk.of(v).talking)
			if news:
				var ids := func() -> Array: return (ValleyTalk.of(v).last_response.get("page", []) as Array).map(func(m: Dictionary) -> String: return String(m.id))
				var opens := [String(ValleyTalk.of(v).last_response.get("scene", "")), ids.call(), _said()]
				after_scene = [who, id, await _there_is_a_question(who), opens, ids.call(), (_last.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m.id))]
			print("after the scene of %s (%s): news %s, the question %s" % [who, id, news, after_scene])
			return


func _on_page(id: String) -> bool:
	return (ValleyTalk.of(v).last_response.get("page", []) as Array).any(func(m: Dictionary) -> bool: return String(m.id) == id)


func _names(lines: Array, who: String) -> bool:
	return who != "" and lines.any(func(t: String) -> bool: return t.contains(who))


func _go() -> void:
	await process_frame
	var u = U.new("fallen_ruler_told")
	_rule(u)
	d = TD.new(self, "fallen_ruler")
	var j: Dictionary = await d.boot("sandbox", 11)
	v = d.v
	if not bool(j.get("ok", false)):
		u.check(false, "a journey starts", j)
		quit(u.finish())
		return
	await d.press(&"ui_cancel")
	await d.frames(6)
	v.hud_orchestrator.close_interaction_card()
	# ---- days pass until a ruler has fallen, and then a month
	var ch: Object = v.session.chronicle
	var f := {}
	for _m in YEARS * 12:
		ch.call(&"advance_days", MONTH)
		f = _throne()
		if not f.is_empty() and int(f.days) <= MONTH:
			var ev := int(f.event)
			ch.call(&"advance_days", MONTH)
			f = _throne()
			if not f.is_empty() and int(f.event) == ev:      # another fell within the month: a month after that one, then
				break
	v.session.sync_all()
	await d.frames(6)
	var row := {}
	for r: Dictionary in ch.call(&"get_fates", v.session.active_settlement_id, 90):
		if int(r.event) == int(f.get("event", 0)):
			row = r
	print("fallen: %s | held by %s, %s of them in town" % [str(f), str(row.get("holders", 0)), str(row.get("holders_here", 0))])
	u.check(int(row.get("holders", 0)) > 0 and int(f.get("days", 0)) >= 30 and int(f.get("days", 0)) <= 60, "FR01 notables of the realm remember it a month later", [f, row])
	if "--plant" in OS.get_cmdline_user_args():
		v.session.deeds.dialogue.fates_fn = Callable()
	# ---- the townsfolk
	var talk := ValleyTalk.of(v)
	talk.responded.connect(func(resp: Dictionary) -> void: _last = resp)
	# The fallen ruler's name: only this news has it (any talk of the realm may name the one who rules now).
	var who := String(f.get("old_ruler", "nobody"))
	var met := 0
	var told := 0
	var teller := ""
	var asked := ""
	for a: ValleyResidents.Agent in talk._residents().agents.duplicate():
		if met >= 24 or (told > 0 and asked != "" and asks[0] >= 2 and not after_scene.is_empty()):
			break
		if (a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK) or a.activity == "stall_front":
			continue
		var key := String(a.key)
		var hello: Array = await _greet(key)
		if hello.is_empty():
			await _close_talk()
			continue
		met += 1
		if _names(hello, who):
			told += 1
			teller = key
			print("unasked, %s: %s" % [a.speaker, " / ".join(hello)])
		elif asked != "" and asks[0] >= 2 and not after_scene.is_empty():
			pass
		elif not await _there_is_a_question(a.speaker):
			if in_scene and after_scene.is_empty():
				await _put_off(key, a.speaker)
		elif asked == "" and await _ask("topic:rumours"):
			var news := _said()
			if _names(news, who):
				asked = key
				print("asked, %s: %s" % [a.speaker, " / ".join(news)])
				var more: bool = await _ask("topic:rumours")
				var again := _said() if more else []
				talk = ValleyTalk.of(v)                  # (whoever has no more news is not asked for any: the question goes)
				u.check((not again.is_empty() and not _names(again, who)) if more else not (talk._service() as DialogueService).has_news(talk._player_person(), talk.talking), "FR04 not told twice", [more, again])
		await _close_talk()
	u.check(told > 0 and told < met, "FR02 somebody brings it up unasked", [told, met, teller])
	u.check(asks[0] >= 2 and asks[1] == asks[0], "FR04 while there is news the question stands there, with two at least", asks)
	u.check(after_scene.size() == 6 and after_scene[2], "FR04 whoever has a matter of their own can be asked as soon as he has put it off", after_scene)
	u.check(asked != "", "FR03 asked for news, a person tells it by name", met)
	# ---- the save
	var before := TownFates.of(v.session)
	await d.press(&"quick_save")
	await d.frames(10)
	await d.press(&"quick_load")
	await d.frames(40)
	v = d.launcher.active_world as LivingValley
	d.v = v
	var after := TownFates.of(v.session)
	var pid := ValleyTalk.of(v)._player_person()
	var npc: int = v.session.deeds.person_by_key(asked) if asked != "" else 0
	var kept: bool = npc != 0 and v.session.deeds.dialogue.memory(pid).was_told(npc, -int(f.event))
	print("after F9: %d fates as %d before, told is kept: %s" % [after.size(), before.size(), kept])
	u.check(not before.is_empty() and str(after) == str(before) and kept, "FR05 F5, F9: the same memory", [before, after, npc])
	await d.finish()
	quit(u.finish())


func _rule(u: RefCounted) -> void:
	var base := {"what": "heir", "how": "died", "days": 31, "realm": 5, "realm_name": "the Kingdom of Vale", "ruler": 7, "ruler_name": "Anselm",
		"old_ruler_name": "Berta", "conqueror_name": "", "here": false, "ruler_is_player": false}
	var rows: Array = [
		base.merged({"event": 9, "what": "coup", "how": "driven_out"}, true),
		base.merged({"event": 8, "realm": 6, "ruler": 11}, true),                                  # since gone: 6 is ruled by 12
		base.merged({"event": 7, "realm": 3, "ruler": 13, "ruler_is_player": true}, true),        # his own
		base.merged({"event": 6, "what": "fallen", "realm": 4, "realm_name": "Low Fen", "conqueror_name": "the Kingdom of Vale"}, true),
		base.merged({"event": 5}, true),                                                           # the ruler before the coup
		base.merged({"event": 4, "what": "plague", "here": true}, true),
		base.merged({"event": 3, "what": "plague", "here": false}, true)]
	var got := TownFates.pick(rows, 5, {5: 7, 6: 12, 3: 13})
	var ev := got.map(func(f: Dictionary) -> int: return int(f.event))
	u.check(ev == [9, 4, 6], "FR06 which are told, the town's own first", ev)
	var g := Grammar.new()
	var bad: Array = []
	for line: String in ["heir.died", "heir.battle", "heir.gallows", "heir.sits", "coup", "claim", "fallen", "fallen.here", "plague"]:
		for s in 12:
			var t: String = g.realise("fate.%s" % line, {"fate": {"realm": "the Kingdom of Vale", "ruler": "Anselm", "old_ruler": "Berta",
				"conqueror": "Low Fen", "ago": "a month ago"}}, s, {"transforms": false})
			if t == "" or t.contains("{") or t.contains("#") or not t.contains("a month ago"):
				bad.append([line, t])
	u.check(bad.is_empty() and TownFates.ago(31) == "a month ago", "FR06 every line has its names and its time", bad)
