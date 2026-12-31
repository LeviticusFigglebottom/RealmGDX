class_name FlagonHall
extends Node3D
## What the Flagon's own hall has besides its bar, its dice and its songs (FLAGON_PLAN, 29 December): the pot over the fire
## (a warm, a bowl of stew), the cask (a mug, a round for the house) and the guest book. In the old inn room they were
## InnHearthActivities and InnPatronTalesAndGear. Only in a journey whose evening is in the hall (FlagonDoor.own_hall).
## What lasts (who signed, the day a round was stood) rides in the people's store, `lives.hall`, and saves with it.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const KIND := "flagon_hall"
const NODE_NAME := "FlagonHall"

var host: Node = null
var last_result := {}
static var planted := ""                        # tests: "stranger" (a round makes him known to nobody, as it was)
var _card: InteractionCardPresenter = null
var _open := ""


static func of(p_host: Node) -> FlagonHall:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is FlagonHall:
		return n as FlagonHall
	var nb := FlagonHall.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func num(key: String) -> float:
	return float(AiData.load_doc("flagon_hall").get(key, 0.0))


func _lv() -> LivingValley:
	return host as LivingValley


func _slot() -> int:
	return _lv().local_slot


func _store() -> Object:
	var s := _lv().session
	return s.deeds.store if s != null and s.deeds != null else null


## {"signed": [[day, name, line]], "round_day": day}; made when it is first written.
func state() -> Dictionary:
	var st := _store()
	return (st.lives as Dictionary).get("hall", {}) if st != null else {}


func _own_state() -> Dictionary:
	var lives: Dictionary = _store().lives
	if not lives.has("hall"):
		lives["hall"] = {"signed": [], "round_day": -1}
	return lives["hall"]


func _day() -> int:
	return int(_store().tick) / 1440


## The thing's place, on the hall's floor.
func at(id: String) -> Vector3:
	var fd := FlagonDoor.of(host)
	var e := fd.entry()
	if e.is_empty() or not fd.own_hall():
		return Vector3.INF
	var out := (e["out_dir"] as Vector3).normalized()
	var o: Array = ((AiData.load_doc("flagon_hall").get("things", {}) as Dictionary)[id] as Dictionary)["at"]
	return (e["door"] as Vector3) + out * float(o[0]) + Vector3(-out.z, 0.0, out.x) * float(o[1])


func interact_candidates(pos: Vector3) -> Array:
	var out: Array = []
	if _store() == null or _lv()._in_dungeon or AwayTown.is_away(host) or not FlagonDoor.of(host).own_hall():
		return out
	out.append_array(FlagonRooms.candidates(self, pos))
	for id: String in AiData.load_doc("flagon_hall")["things"]:
		var p := at(id)
		if absf(p.y - pos.y) < 2.0 and Vector2(p.x - pos.x, p.z - pos.z).length() <= num("reach_m") + 0.5:
			out.append({"id": "hall:" + id, "kind": KIND, "ref": id, "pos": Vector3(p.x, pos.y, p.z), "reach": num("reach_m"), "fixed": true})
	return out


func prompt_for(t: Dictionary) -> String:
	if FlagonRooms.has(String(t.get("ref", ""))):
		return FlagonRooms.prompt(String(t["ref"]))
	match String(t.get("ref", "")):
		"bed":
			return "[@interact] " + ScreenWords.w("valley.hall.prompt_bed")
		"kettle":
			return "[@interact] " + ScreenWords.w("valley.hall.prompt_kettle")
		"cask":
			return "[@interact] " + ScreenWords.w("valley.hall.prompt_cask")
		"book":
			return "[@interact] " + ScreenWords.w("valley.hall.prompt_book")
	return ""


func interact(t: Dictionary) -> bool:
	if String(t.get("ref", "")) == "bed":        # at the bar's end by the door: the room is asked for on its own card
		ValleyRest.of(host).ask_inn()
		return true
	return open_card(String(t.get("ref", "")))


# ------------------------------------------------------------------ the card

func open_card(id: String) -> bool:
	if not (id in ["kettle", "cask", "book"] or FlagonRooms.has(id)):
		return false
	_open = id
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HallCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_sync)
	_card.bind(host.get(&"hud_orchestrator"), _slot())
	_show("")
	_sync()
	return true


func card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _sync() -> void:
	_lv().sync_modal_input_state(true)


func _show(said: String) -> void:
	var spec := card_spec(_open)
	if said != "":
		spec["notice"] = {"title": spec["title"], "text": said}
	spec["show_hints"] = true
	_card.present(spec)


func _on_choice(id: String) -> void:
	if id == "leave" or id == "":
		_card.dismiss()
		return
	last_result = choose(id)
	_show(String(last_result.get("line", "")))


func _coin() -> int:
	var sf := _lv().session.surfaces
	return sf.coin_of(_slot()) if sf.has_player(_slot()) else 0


## Everybody in the hall with him, whatever they are at.
func company() -> Array:
	var e := FlagonDoor.of(host).entry()
	var res := _lv().ai_director.residents if _lv().ai_director != null else null
	var out: Array = []
	if res == null or e.is_empty():
		return out
	var dir := (e["out_dir"] as Vector3).normalized()
	for a: ValleyResidents.Agent in res.agents:
		var rel := a.pos - (e["door"] as Vector3)
		var depth := -rel.dot(dir)
		if depth > 0.0 and depth < num("hall_m") and absf(rel.dot(Vector3(-dir.z, 0.0, dir.x))) < 6.0 and absf(rel.y) < 1.5 \
				and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK):
			out.append(a)
	return out


func card_spec(id: String) -> Dictionary:
	if FlagonRooms.has(id):
		return FlagonRooms.card(id)
	var have := _coin()
	var rows: Array = []
	var title := ""
	var body := ""
	match id:
		"kettle":
			title = ScreenWords.w("valley.hall.kettle_title")
			body = ScreenWords.w("valley.hall.kettle_body")
			rows.append({"id": "warm", "text": ScreenWords.w("valley.hall.warm"), "hint": ScreenWords.w("valley.hall.warm_hint"), "enabled": true})
			rows.append({"id": "stew", "text": ScreenWords.w("valley.hall.stew", {"money": VoiceWords.money(ValleyNeeds.MEAL_PRICE)}),
				"hint": ScreenWords.w("valley.hall.stew_hint"), "enabled": have >= ValleyNeeds.MEAL_PRICE})
		"cask":
			title = ScreenWords.w("valley.hall.cask_title")
			body = ScreenWords.w("valley.hall.cask_body")
			rows.append({"id": "ale", "text": ScreenWords.w("valley.hall.ale", {"money": VoiceWords.money(int(num("ale_cp")))}),
				"hint": ScreenWords.w("valley.hall.ale_hint"), "enabled": have >= int(num("ale_cp"))})
			var stood := int(state().get("round_day", -1)) == _day()
			var alone := company().is_empty()
			var hint := ScreenWords.w("valley.hall.round_hint")
			if stood:
				hint = ScreenWords.w("valley.hall.round_stood")
			elif alone:
				hint = ScreenWords.w("valley.hall.round_alone")
			rows.append({"id": "round", "text": ScreenWords.w("valley.hall.round", {"money": VoiceWords.money(int(num("round_cp")))}), "hint": hint,
				"enabled": have >= int(num("round_cp")) and not stood and not alone})
		"book":
			title = ScreenWords.w("valley.hall.book_title")
			var signed: Array = state().get("signed", [])
			var said: PackedStringArray = [ScreenWords.w("valley.hall.book_body")]
			for i in range(maxi(0, signed.size() - int(num("book_shows"))), signed.size()):
				said.append(ScreenWords.w("valley.hall.book_row", {"name": String(signed[i][1]), "line": _line(int(signed[i][2]))}))
			body = "\n\n".join(said)
			var today := not signed.is_empty() and int(signed[-1][0]) == _day()
			rows.append({"id": "sign", "text": ScreenWords.w("valley.hall.sign"), "hint": ScreenWords.w("valley.hall.sign_done" if today else "valley.hall.sign_hint"),
				"enabled": not today})
	rows.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": "", "enabled": true})
	return {"title": title, "subtitle": ScreenWords.w("valley.needs.the_sunken_flagon"), "body": body, "choices": rows}


static func _line(i: int) -> String:
	match posmod(i, 4):
		0:
			return ScreenWords.w("inn.patron_tales_and_gear.arrived_dry_cloaked_at_dusk")
		1:
			return ScreenWords.w("valley.hall.line_ale")
		2:
			return ScreenWords.w("valley.hall.line_stair")
	return ScreenWords.w("valley.hall.line_road")


# ------------------------------------------------------------------ what he does

func choose(id: String) -> Dictionary:
	if id == FlagonRooms.THROW:
		return FlagonRooms.throw_dice(self)
	for r: Dictionary in card_spec("cask" if id in ["ale", "round"] else ("book" if id == "sign" else "kettle"))["choices"]:
		if String(r["id"]) == id and not bool(r["enabled"]):
			return {"ok": false, "line": String(r["hint"])}
	var needs := ValleyNeeds.of(host)
	var slot := _slot()
	var hero := _lv().player_actor
	match id:
		"warm":
			ValleyOrientation.pass_minutes(host, int(num("warm_min")))
			_lv().session.surfaces.needs.warm_and_dry(slot)
			_lv().session.needs.warm_and_dry(slot)
			needs._dry_clothes(slot)
			return {"ok": true, "line": ScreenWords.w("valley.hall.warmed")}
		"stew":
			if not needs._charge(slot, ValleyNeeds.MEAL_PRICE):
				return {"ok": false, "line": needs.say("short")}
			needs.serve_stew(slot)
			hero.vitals.hp = minf(hero.vitals.max_hp, hero.vitals.hp + num("stew_mends"))
			WorldAudioBridge.told(_lv(), "hand.mug")
			return {"ok": true, "line": ScreenWords.w("valley.hall.stew_eaten")}
		"ale":
			if not needs._charge(slot, int(num("ale_cp"))):
				return {"ok": false, "line": needs.say("short")}
			_lv().session.submit_sim_command(slot, &"needs_consume", {"kind": "drink", "amount": 40.0})
			hero.vitals.stamina = minf(hero.vitals.max_stamina, hero.vitals.stamina + num("ale_wind"))
			WorldAudioBridge.told(_lv(), "hand.drinks")
			return {"ok": true, "line": ScreenWords.w("valley.hall.ale_drunk")}
		"round":
			if not needs._charge(slot, int(num("round_cp"))):
				return {"ok": false, "line": needs.say("short")}
			var with := company()
			var dl: ValleyDeeds = _lv().session.deeds
			var me := int(dl.person_of(slot))
			var mem: DialogueMemory = dl.dialogue.memory(me)
			var at_home := KnownHere.greeting(dl.store, me) != ""      # (who has always lived here is met by name anyway)
			for a: ValleyResidents.Agent in with:
				var pid := int(dl.person_by_key(a.key))
				if pid != 0:
					dl.store.nudge_rel(pid, me, int(num("round_goodwill_pm")), 10, 0)
					if not mem.last_talk.has(pid) and not at_home and planted != "stranger":      # whoever drank on him tonight does not greet "a new face" (QA AUDIT_12 row 3)
						mem.mark_talk(pid, int(dl.store.day_of(int(dl.store.tick))))
			_own_state()["round_day"] = _day()
			WorldAudioBridge.told(_lv(), "hand.mug")
			return {"ok": true, "heads": with.size(), "line": ScreenWords.w("valley.hall.round_drunk", {"who": String((with[0] as ValleyResidents.Agent).speaker)})}
		"sign":
			var signed: Array = _own_state()["signed"]
			var who := String(_store().display_name(int(_lv().session.deeds.person_of(slot))))
			signed.append([_day(), who, int(signed[-1][2]) + 1 if not signed.is_empty() else 0])
			WorldAudioBridge.told(_lv(), "hand.writes")
			while signed.size() > int(num("book_keeps")):
				signed.pop_front()
			return {"ok": true, "line": ScreenWords.w("valley.hall.signed")}
	return {"ok": false}
