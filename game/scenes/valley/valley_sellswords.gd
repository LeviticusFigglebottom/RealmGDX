class_name ValleySellswords
extends Node3D
## The sellsword company's camp in the walked town (part "war", round 2): a captain before two or three tents and
## the company's banner, a short walk from the training yard. The interact key by the captain opens the contract card;
## every choice is a WarBand command (warband_contract, warband_break, warband_merc_pay) with the player's slot, and
## the rules are SellswordContract's (data/combat/sellswords.json). The swords who sign are war band members: they
## take the four shouts, share the band's morale, fight by its rules and are paid by its wages each dawn.
##
## The living world answers: signing is a Recruit deed and breaking faith (the player breaking the contract, or the
## company walking off unpaid) a Betray deed against the captain in the valley's store (who saw it remembers);
## the caption strip and a toast say every turn of the contract.
## Ticked from ValleyWarBand.frame (one line). Saved with the war band (valley_warband); the camp is scenery,
## rebuilt from the data. MULTIPLAYER_READY: per slot (the card's slot; the band's slots). Draws: none.

const PlayerWords := preload("res://ui/kit/player_words.gd")
const NODE_NAME := "ValleySellswords"
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const E := preload("res://people/people_enums.gd")

var host: Node = null
var auto_tick := true
var last_prompt := ""
var caption_log: Array = []
var event_log: Array = []           # {slot, event, company, line, deed}
var camp: Node3D = null
var captain: EncounterActor = null
var _pitched := false                 # the camp stands on the ground of today
var _camp_company := ""
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _prompt_owned := false
var _acc := 0.0
var _bound: WarBand = null


static func of(p_host: Node) -> ValleySellswords:
	var _qt := ValleyLife.QB()
	var _qr: ValleySellswords = of_q88(p_host)
	ValleyLife.QE("valley_sellswords.of", _qt)
	return _qr


static func of_q88(p_host: Node) -> ValleySellswords:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleySellswords:
		return n as ValleySellswords
	var v := ValleySellswords.new()
	v.name = NODE_NAME
	v.host = p_host
	p_host.add_child(v)
	return v


func _session() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q88()
	ValleyLife.QE("valley_sellswords._session", _qt)
	return _qr


func _session_q88() -> Object:
	var s: Variant = host.get(&"session") if host != null else null
	return s as Object if s != null and is_instance_valid(s) else null


func _wb() -> ValleyWarBand:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWarBand = _wb_q88()
	ValleyLife.QE("valley_sellswords._wb", _qt)
	return _qr


func _wb_q88() -> ValleyWarBand:
	return ValleyWarBand.of(host) if host != null else null


func band() -> WarBand:
	var _qt := ValleyLife.QB()
	var _qr: WarBand = band_q88()
	ValleyLife.QE("valley_sellswords.band", _qt)
	return _qr


func band_q88() -> WarBand:
	var wb := _wb()
	return wb.band() if wb != null else null


func local_slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = local_slot_q88()
	ValleyLife.QE("valley_sellswords.local_slot", _qt)
	return _qr


func local_slot_q88() -> int:
	var v: Variant = host.get(&"local_slot") if host != null else 0
	return int(v) if v != null else 0


## The company camped in the walked town now.
func company() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = company_q88()
	ValleyLife.QE("valley_sellswords.company", _qt)
	return _qr


func company_q88() -> Dictionary:
	var s := _session()
	if s == null:
		return {}
	var seed_v: Variant = s.get(&"world_seed")
	return SellswordContract.company_for(int(seed_v) if seed_v != null else 1, int(s.get(&"active_settlement_id")))


func camp_pos() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = camp_pos_q88()
	ValleyLife.QE("valley_sellswords.camp_pos", _qt)
	return _qr


func camp_pos_q88() -> Vector3:
	var wb := _wb()
	var yard := (wb._yard_pos() - ValleyWarBand.MUSTER_OFFSET) if wb != null else ValleyWarBand.YARD_FALLBACK
	var off: Array = (SellswordContract.doc().get("camp", {}) as Dictionary).get("offset_from_yard", [-9.0, 0.0, 7.5])
	var p := yard + Vector3(float(off[0]), float(off[1]), float(off[2]))
	p.y = _ground(p.x, p.z, yard.y)
	return p


## Where the captain stands (the card's place): in front of the camp, facing the yard.
func captain_pos() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = captain_pos_q88()
	ValleyLife.QE("valley_sellswords.captain_pos", _qt)
	return _qr


func captain_pos_q88() -> Vector3:
	return camp_pos()


func _ground(x: float, z: float, fallback: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ground_q88(x, z, fallback)
	ValleyLife.QE("valley_sellswords._ground", _qt)
	return _qr


func _ground_q88(x: float, z: float, fallback: float) -> float:
	var w: Variant = host.get(&"world") if host != null else null
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	return fallback


# ------------------------------------------------------------------ every frame

func frame(dt: float) -> void:
	var _qt := ValleyLife.QB()
	frame_q88(dt)
	ValleyLife.QE("valley_sellswords.frame", _qt)


func frame_q88(dt: float) -> void:
	if auto_tick:
		tick(dt)


func tick(dt: float) -> void:
	var _qt := ValleyLife.QB()
	tick_q88(dt)
	ValleyLife.QE("valley_sellswords.tick", _qt)


func tick_q88(dt: float) -> void:
	var b := band()
	if b == null:
		return
	if _bound != b:
		_bound = b
		if not b.contract_event.is_connected(_on_contract_event):
			b.contract_event.connect(_on_contract_event)
	var in_dungeon := bool(host.get(&"_in_dungeon")) if host != null else false
	if camp != null:
		camp.visible = not in_dungeon
	if captain != null and is_instance_valid(captain) and not in_dungeon:
		captain.targets = []
		captain.move_speed_now = 0.0
		captain.encounter_tick(dt)
	_acc += dt
	if _acc >= 0.2:
		_acc = 0.0
		_sync_camp()
	_sync_prompt()              # every frame: the words never lag the key (ValleyKeyGate.put_words)


## Another ground under the camp (ValleyWorld.ground_is_another): it is pitched again.
func _on_ground() -> void:
	var _qt := ValleyLife.QB()
	_on_ground_q88()
	ValleyLife.QE("valley_sellswords._on_ground", _qt)


func _on_ground_q88() -> void:
	_pitched = false


func _sync_camp() -> void:
	var _qt := ValleyLife.QB()
	_sync_camp_q88()
	ValleyLife.QE("valley_sellswords._sync_camp", _qt)


func _sync_camp_q88() -> void:
	var w := host.get(&"world") as ValleyWorld if host != null else null
	if w != null and not w.ground_is_another.is_connected(_on_ground):
		w.ground_is_another.connect(_on_ground)
	var co := company()
	var cid := String(co.get("id", ""))
	if cid == _camp_company and camp != null and _pitched:
		return
	if camp != null:
		remove_child(camp)               # (its name is free for the next)
		camp.queue_free()
		camp = null
		captain = null
	_camp_company = cid
	_pitched = true
	if cid == "" or host == null:
		return
	camp = Node3D.new()
	camp.name = "SellswordCamp"
	add_child(camp)
	var at := camp_pos()
	var wb := _wb()
	var yard := (wb._yard_pos() - ValleyWarBand.MUSTER_OFFSET) if wb != null else at
	var face := atan2(yard.x - at.x, yard.z - at.z)           # the captain looks toward the yard
	var fwd := Vector3(sin(face), 0.0, cos(face))
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	var cd: Dictionary = SellswordContract.doc().get("camp", {})
	var n := clampi(int(cd.get("tents", 3)), 0, 6)
	for i in n:
		var p := at - fwd * 5.5 + side * ((float(i) - float(n - 1) * 0.5) * 4.2)
		p.y = _ground(p.x, p.z, at.y)
		ValleySiegeProps.camp_tent(camp, p, face, ScreenWords.w("valley.sellswords.tent", {"i": int(i)}))
	var rgb: Array = co.get("banner_rgb", [0.5, 0.5, 0.5])
	var bp := at - fwd * 1.5 + side * 2.2
	bp.y = _ground(bp.x, bp.z, at.y)
	ValleySiegeProps.camp_banner(camp, bp, face, Color(float(rgb[0]), float(rgb[1]), float(rgb[2])), "CompanyBanner")
	CampGround.under(camp, w)
	var kit: Dictionary = co.get("kit", {})
	captain = ValleySiegeProps.figure(camp, "SellswordCaptain", absi(hash(cid)) % 100000 + 17, String(kit.get("gear_kit", "sergeant")),
		String(kit.get("archetype", "arming_sword")), "steel", String(kit.get("shield", "")), at, face)


# ------------------------------------------------------------------ the card

func _leader() -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _leader_q88()
	ValleyLife.QE("valley_sellswords._leader", _qt)
	return _qr


func _leader_q88() -> Node3D:
	var a: Variant = host.get(&"player_actor") if host != null else null
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


func near_captain() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = near_captain_q88()
	ValleyLife.QE("valley_sellswords.near_captain", _qt)
	return _qr


func near_captain_q88() -> bool:
	var a := _leader()
	if a == null or (host != null and bool(host.get(&"_in_dungeon"))):
		return false
	var cp := captain_pos()
	var reach := float((SellswordContract.doc().get("camp", {}) as Dictionary).get("reach_m", 2.4))
	var d := Vector2(a.global_position.x - cp.x, a.global_position.z - cp.z).length()
	return d <= reach and not company().is_empty() and not ValleyKeyGate.yields(host, d, "soldiers")   # cloud Z: one press, one owner


func _card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _card_open_q88()
	ValleyLife.QE("valley_sellswords._card_open", _qt)
	return _qr


func _card_open_q88() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _sync_prompt() -> void:
	var _qt := ValleyLife.QB()
	_sync_prompt_q88()
	ValleyLife.QE("valley_sellswords._sync_prompt", _qt)


func _sync_prompt_q88() -> void:
	var txt := ("[@interact] %s" % SellswordContract.words("prompt")) if near_captain() and not _card_open() else ""
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _unhandled_input(event: InputEvent) -> void:
	var _qt := ValleyLife.QB()
	_unhandled_input_q88(event)
	ValleyLife.QE("valley_sellswords._unhandled_input", _qt)


func _unhandled_input_q88(event: InputEvent) -> void:
	if host == null or not is_inside_tree():
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and near_captain():
		open_card(local_slot())
		get_viewport().set_input_as_handled()


func _coin(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _coin_q88(slot)
	ValleyLife.QE("valley_sellswords._coin", _qt)
	return _qr


func _coin_q88(slot: int) -> int:
	var s := _session()
	return int(s.surfaces.coin_of(slot)) if s != null and s.surfaces.has_player(slot) else 0


func choices(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = choices_q88(slot)
	ValleyLife.QE("valley_sellswords.choices", _qt)
	return _qr


func choices_q88(slot: int) -> Array:
	var b := band()
	var co := company()
	var out: Array = []
	if b == null or co.is_empty():
		return out
	var cid := String(co.id)
	var nm := String(co.get("name", ""))
	var ct := SellswordContract.contract(b, slot)
	var row := SellswordContract.merc_row(b, slot, cid)
	var coin := _coin(slot)
	if not ct.is_empty():
		if String(ct.company) == cid:
			var owed := 0
			for m: Dictionary in SellswordContract.company_members(b, slot, cid):
				owed += int(m.get("owed_cp", 0))
			out.append({"id": "break", "text": SellswordContract.words("break") % int(ct.advance_cp),
				"hint": SellswordContract.words("break_hint") % owed, "enabled": true})
	elif int(row.debt_cp) > 0:
		out.append({"id": "pay_debt", "text": SellswordContract.words("pay_debt") % [int(row.debt_cp), nm], "hint": SellswordContract.words("short") % coin,
			"enabled": coin >= int(row.debt_cp)})
	if ct.is_empty():
		for d: int in SellswordContract.days_offered():
			var q := SellswordContract.quote(b, slot, cid, d)
			var text := ""
			var hint := ""
			var on := false
			if bool(q.ok):
				text = SellswordContract.words("sign") % [int(q.n), d, int(q.advance), int(q.wage) * int(q.n)]
				hint = SellswordContract.words("sign_hint") % [int(q.total), int(WarBand.wages_doc().get("desert_after_days", 3))]
				on = coin >= int(q.advance)
				if not on:
					hint = SellswordContract.words("short") % coin
			else:
				text = SellswordContract.words("sign_off") % [nm, d]
				match String(q.error):
					"full":
						hint = SellswordContract.words("full") % [int(q.room), int(q.min)]
					"refused":
						hint = SellswordContract.words("refuse") % [SellswordContract._cap(nm), int(q.refuse_until),
							(SellswordContract.words("refuse_debt") % int(q.debt)) if int(q.debt) > 0 else ""]
					"off":
						hint = SellswordContract.words("off") % SellswordContract._cap(nm)
					_:
						hint = String(q.error)
			out.append({"id": "sign:%d" % d, "text": text, "hint": hint, "enabled": on})
	out.append({"id": "leave", "text": SellswordContract.words("leave"), "hint": "", "enabled": true})
	return out


func open_card(slot: int, notice: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	open_card_q88(slot, notice)
	ValleyLife.QE("valley_sellswords.open_card", _qt)


func open_card_q88(slot: int, notice: Dictionary = {}) -> void:
	_card_slot = slot
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "SellswordCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get(&"hud_orchestrator"), slot)
	var b := band()
	var co := company()
	var nm := String(co.get("name", ""))
	var ct := SellswordContract.contract(b, slot)
	var facts: Array = [{"k": ScreenWords.w("valley.sellswords.band"), "v": "%d of %d" % [b.living(slot).size(), b.cap_for(slot)]}, {"k": ScreenWords.w("valley.companion_life.purse"), "v": VoiceWords.money(_coin(slot))}]
	if not ct.is_empty():
		facts.append({"k": ScreenWords.w("valley.sellswords.contract"), "v": ScreenWords.w("valley.sellswords.until_day", {"ct": PlayerWords.day_words(int(ct.end_day))})})
	var debt := int(SellswordContract.merc_row(b, slot, String(co.get("id", ""))).debt_cp)
	if debt > 0:
		facts.append({"k": ScreenWords.w("valley.sellswords.owed_them"), "v": VoiceWords.money(debt)})
	var body := SellswordContract.words("body") % [String(co.get("captain", "")), nm]
	if not ct.is_empty() and String(ct.company) == String(co.get("id", "")):
		body = SellswordContract.words("on_contract") % [SellswordContract._cap(nm), int(ct.end_day)]
	_card.present({"title": SellswordContract.words("title"), "subtitle": SellswordContract.words("subtitle") % [String(co.get("captain", "")), nm],
		"body": body, "facts": facts, "notice": notice, "choices": choices(slot), "show_hints": true, "realm_material": "forge_iron"})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_card_choice(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q88(choice_id)
	ValleyLife.QE("valley_sellswords._on_card_choice", _qt)


func _on_card_choice_q88(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	var r := choose(_card_slot, choice_id)
	open_card(_card_slot, {"title": SellswordContract.words("title"), "text": String(r.get("line", ""))})


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q88()
	ValleyLife.QE("valley_sellswords._on_card_dismissed", _qt)


func _on_card_dismissed_q88() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## The card's choice for `slot`: only an enabled choice is acted on; each is a WarBand command.
func choose(slot: int, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q88(slot, id)
	ValleyLife.QE("valley_sellswords.choose", _qt)
	return _qr


func choose_q88(slot: int, id: String) -> Dictionary:
	var enabled := false
	for c: Dictionary in choices(slot):
		if String(c.id) == id:
			enabled = bool(c.enabled)
	if not enabled:
		return {"ok": false, "error": "not offered"}
	var b := band()
	var wb := _wb()
	var lead := wb.leader(slot) if wb != null else null
	var aid := lead.actor_id if lead != null else 0
	var cid := String(company().get("id", ""))
	var r: Dictionary = {}
	if id.begins_with("sign:"):
		r = b.submit(slot, &"warband_contract", {"company": cid, "days": int(id.substr(5))}, aid)
		if bool(r.get("ok", false)) and wb != null:
			var at := camp_pos()
			var i := 0
			for m: Dictionary in r.get("added", []):
				wb._spawn_body(slot, m, at + Vector3(float(i % 3) * 1.4 - 1.4, 0.0, 1.5 + float(i / 3) * 1.4), 0.0)
				wb._bark(slot, String(m["id"]), WarBandData.pick(WarBandData.barks("joined"), b.world_seed, slot * 1000 + int(m["num"]), 1, 0))
				i += 1
	elif id == "break":
		r = b.submit(slot, &"warband_break", {}, aid)
	elif id == "pay_debt":
		r = b.submit(slot, &"warband_merc_pay", {"company": cid}, aid)
	return r


# ------------------------------------------------------------------ the world answers

func captain_person(company_id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = captain_person_q88(company_id)
	ValleyLife.QE("valley_sellswords.captain_person", _qt)
	return _qr


func captain_person_q88(company_id: String) -> int:
	var s := _session()
	var dl: Variant = s.get(&"deeds") if s != null else null
	if dl == null:
		return 0
	var st: Object = (dl as Object).call(&"ensure")
	if st == null:
		return 0
	var key := StringName("sellsword:" + company_id)
	var pid := int(st.call(&"person_by_key", key))
	if pid == 0:
		var nm := String(SellswordContract.company(company_id).get("captain", ScreenWords.w("valley.sellswords.the_captain")))
		pid = int(st.call(&"add_person", {"name": nm, "first": nm.split(" ")[0], "sex": "x", "role": "role.guard",
			"traits": [0, 0, 0, 0, 0, 0, 0, 0], "wealth": 20, "key": key, "location": int(st.get(&"venue")),
			"flags": E.P_ALIVE | E.P_PERMANENT}))
	return pid


func _on_contract_event(slot: int, rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_contract_event_q88(slot, rec)
	ValleyLife.QE("valley_sellswords._on_contract_event", _qt)


func _on_contract_event_q88(slot: int, rec: Dictionary) -> void:
	var ev := String(rec.get("event", ""))
	var cid := String(rec.get("company", ""))
	var s := _session()
	var deed := ""
	var dl: Variant = s.get(&"deeds") if s != null else null
	if dl != null:
		var victim := captain_person(cid)
		var at := captain_pos()
		match ev:
			"signed":
				deed = ScreenWords.w("valley.sellswords.recruit")
				(dl as Object).call(&"record", slot, &"Recruit", {"victim": victim, "pos": at, "magnitude": 0.4, "coin": int(rec.get("advance", 0)),
					"subkind": "sellsword_contract"})
			"broken_by_you", "walked":
				deed = ScreenWords.w("valley.sellswords.betray")
				(dl as Object).call(&"record", slot, &"Betray", {"victim": victim, "pos": at, "magnitude": 0.6, "coin": int(rec.get("debt", 0)),
					"subkind": "sellsword_contract"})
	event_log.append({"slot": slot, "event": ev, "company": cid, "line": String(rec.get("line", "")), "deed": deed})
	# Dawn events are said by the band's wages line (ValleyWarBand._settle_wages); command events by the card's notice.
	if slot == local_slot() and ev in ["signed", "broken_by_you", "debt_paid"]:
		_say(String(rec.get("line", "")))


func _say(text: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q88(text)
	ValleyLife.QE("valley_sellswords._say", _qt)


func _say_q88(text: String) -> void:
	if text == "" or host == null:
		return
	caption_log.append(text)
	var cs: Variant = host.get(&"caption_strip")
	if cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", &"sellswords", text, SoundBank.BUS_VOICE, "", false)
	var h: Variant = host.get(&"hud")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)
