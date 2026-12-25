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
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd of:38")
	if n is ValleySellswords:
		return n as ValleySellswords
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd of:40")
	var v := ValleySellswords.new()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd of:41")
	v.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd of:42")
	v.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd of:43")
	p_host.add_child(v)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd of:44")
	return v


func _session() -> Object:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _session:49")
	return s as Object if s != null and is_instance_valid(s) else null


func _wb() -> ValleyWarBand:
	var zzt := Time.get_ticks_usec()
	return ValleyWarBand.of(host) if host != null else null


func band() -> WarBand:
	var zzt := Time.get_ticks_usec()
	var wb := _wb()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd band:58")
	return wb.band() if wb != null else null


func local_slot() -> int:
	var zzt := Time.get_ticks_usec()
	var v: Variant = host.get(&"local_slot") if host != null else 0
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd local_slot:63")
	return int(v) if v != null else 0


## The company camped in the walked town now.
func company() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd company:69")
	if s == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd company:71")
	var seed_v: Variant = s.get(&"world_seed")
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd company:72")
	return SellswordContract.company_for(int(seed_v) if seed_v != null else 1, int(s.get(&"active_settlement_id")))


func camp_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var wb := _wb()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd camp_pos:77")
	var yard := (wb._yard_pos() - ValleyWarBand.MUSTER_OFFSET) if wb != null else ValleyWarBand.YARD_FALLBACK
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd camp_pos:78")
	var off: Array = (SellswordContract.doc().get("camp", {}) as Dictionary).get("offset_from_yard", [-9.0, 0.0, 7.5])
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd camp_pos:79")
	var p := yard + Vector3(float(off[0]), float(off[1]), float(off[2]))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd camp_pos:80")
	p.y = _ground(p.x, p.z, yard.y)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd camp_pos:81")
	return p


## Where the captain stands (the card's place): in front of the camp, facing the yard.
func captain_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return camp_pos()


func _ground(x: float, z: float, fallback: float) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _ground:91")
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _ground:93")
	return fallback


# ------------------------------------------------------------------ every frame

func frame(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if auto_tick:
		tick(dt)


func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var b := band()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd tick:105")
	if b == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd tick:107")
	if _bound != b:
		_bound = b
		if not b.contract_event.is_connected(_on_contract_event):
			b.contract_event.connect(_on_contract_event)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd tick:111")
	var in_dungeon := bool(host.get(&"_in_dungeon")) if host != null else false
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd tick:112")
	if camp != null:
		camp.visible = not in_dungeon
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd tick:114")
	if captain != null and is_instance_valid(captain) and not in_dungeon:
		captain.targets = []
		captain.move_speed_now = 0.0
		captain.encounter_tick(dt)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd tick:118")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd tick:119")
	if _acc >= 0.2:
		_acc = 0.0
		_sync_camp()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd tick:122")
	_sync_prompt()              # every frame: the words never lag the key (ValleyKeyGate.put_words)


## Another ground under the camp (ValleyWorld.ground_is_another): it is pitched again.
func _on_ground() -> void:
	var zzt := Time.get_ticks_usec()
	_pitched = false


func _sync_camp() -> void:
	var zzt := Time.get_ticks_usec()
	var w := host.get(&"world") as ValleyWorld if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:132")
	if w != null and not w.ground_is_another.is_connected(_on_ground):
		w.ground_is_another.connect(_on_ground)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:134")
	var co := company()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:135")
	var cid := String(co.get("id", ""))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:136")
	if cid == _camp_company and camp != null and _pitched:
		return
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:138")
	if camp != null:
		remove_child(camp)               # (its name is free for the next)
		camp.queue_free()
		camp = null
		captain = null
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:143")
	_camp_company = cid
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:144")
	_pitched = true
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:145")
	if cid == "" or host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:147")
	camp = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:148")
	camp.name = "SellswordCamp"
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:149")
	add_child(camp)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:150")
	var at := camp_pos()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:151")
	var wb := _wb()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:152")
	var yard := (wb._yard_pos() - ValleyWarBand.MUSTER_OFFSET) if wb != null else at
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:153")
	var face := atan2(yard.x - at.x, yard.z - at.z)           # the captain looks toward the yard
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:154")
	var fwd := Vector3(sin(face), 0.0, cos(face))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:155")
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:156")
	var cd: Dictionary = SellswordContract.doc().get("camp", {})
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:157")
	var n := clampi(int(cd.get("tents", 3)), 0, 6)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:158")
	for i in n:
		var p := at - fwd * 5.5 + side * ((float(i) - float(n - 1) * 0.5) * 4.2)
		p.y = _ground(p.x, p.z, at.y)
		ValleySiegeProps.camp_tent(camp, p, face, ScreenWords.w("valley.sellswords.tent", {"i": int(i)}))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:162")
	var rgb: Array = co.get("banner_rgb", [0.5, 0.5, 0.5])
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:163")
	var bp := at - fwd * 1.5 + side * 2.2
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:164")
	bp.y = _ground(bp.x, bp.z, at.y)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:165")
	ValleySiegeProps.camp_banner(camp, bp, face, Color(float(rgb[0]), float(rgb[1]), float(rgb[2])), "CompanyBanner")
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:166")
	CampGround.under(camp, w)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:167")
	var kit: Dictionary = co.get("kit", {})
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_camp:168")
	captain = ValleySiegeProps.figure(camp, "SellswordCaptain", absi(hash(cid)) % 100000 + 17, String(kit.get("gear_kit", "sergeant")),
		String(kit.get("archetype", "arming_sword")), "steel", String(kit.get("shield", "")), at, face)


# ------------------------------------------------------------------ the card

func _leader() -> Node3D:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.get(&"player_actor") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _leader:176")
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


func near_captain() -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _leader()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd near_captain:181")
	if a == null or (host != null and bool(host.get(&"_in_dungeon"))):
		return false
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd near_captain:183")
	var cp := captain_pos()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd near_captain:184")
	var reach := float((SellswordContract.doc().get("camp", {}) as Dictionary).get("reach_m", 2.4))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd near_captain:185")
	var d := Vector2(a.global_position.x - cp.x, a.global_position.z - cp.z).length()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd near_captain:186")
	return d <= reach and not company().is_empty() and not ValleyKeyGate.yields(host, d, "soldiers")   # cloud Z: one press, one owner


func _card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _sync_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	var txt := ("[@interact] %s" % SellswordContract.words("prompt")) if near_captain() and not _card_open() else ""
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_prompt:195")
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _sync_prompt:196")
	last_prompt = txt


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _unhandled_input:202")
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _unhandled_input:204")
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _unhandled_input:206")
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and near_captain():
		open_card(local_slot())
		get_viewport().set_input_as_handled()


func _coin(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _coin:213")
	return int(s.surfaces.coin_of(slot)) if s != null and s.surfaces.has_player(slot) else 0


func choices(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var b := band()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:218")
	var co := company()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:219")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:220")
	if b == null or co.is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:222")
	var cid := String(co.id)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:223")
	var nm := String(co.get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:224")
	var ct := SellswordContract.contract(b, slot)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:225")
	var row := SellswordContract.merc_row(b, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:226")
	var coin := _coin(slot)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:227")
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
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:237")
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
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:262")
	out.append({"id": "leave", "text": SellswordContract.words("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choices:263")
	return out


func open_card(slot: int, notice: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:268")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "SellswordCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:274")
	_card.bind(host.get(&"hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:275")
	var b := band()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:276")
	var co := company()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:277")
	var nm := String(co.get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:278")
	var ct := SellswordContract.contract(b, slot)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:279")
	var facts: Array = [{"k": ScreenWords.w("valley.sellswords.band"), "v": "%d of %d" % [b.living(slot).size(), b.cap_for(slot)]}, {"k": ScreenWords.w("valley.companion_life.purse"), "v": VoiceWords.money(_coin(slot))}]
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:280")
	if not ct.is_empty():
		facts.append({"k": ScreenWords.w("valley.sellswords.contract"), "v": ScreenWords.w("valley.sellswords.until_day", {"ct": PlayerWords.day_words(int(ct.end_day))})})
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:282")
	var debt := int(SellswordContract.merc_row(b, slot, String(co.get("id", ""))).debt_cp)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:283")
	if debt > 0:
		facts.append({"k": ScreenWords.w("valley.sellswords.owed_them"), "v": VoiceWords.money(debt)})
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:285")
	var body := SellswordContract.words("body") % [String(co.get("captain", "")), nm]
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:286")
	if not ct.is_empty() and String(ct.company) == String(co.get("id", "")):
		body = SellswordContract.words("on_contract") % [SellswordContract._cap(nm), int(ct.end_day)]
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:288")
	_card.present({"title": SellswordContract.words("title"), "subtitle": SellswordContract.words("subtitle") % [String(co.get("captain", "")), nm],
		"body": body, "facts": facts, "notice": notice, "choices": choices(slot), "show_hints": true, "realm_material": "forge_iron"})
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd open_card:290")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _on_card_choice:298")
	var r := choose(_card_slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _on_card_choice:299")
	open_card(_card_slot, {"title": SellswordContract.words("title"), "text": String(r.get("line", ""))})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## The card's choice for `slot`: only an enabled choice is acted on; each is a WarBand command.
func choose(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var enabled := false
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:310")
	for c: Dictionary in choices(slot):
		if String(c.id) == id:
			enabled = bool(c.enabled)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:313")
	if not enabled:
		return {"ok": false, "error": "not offered"}
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:315")
	var b := band()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:316")
	var wb := _wb()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:317")
	var lead := wb.leader(slot) if wb != null else null
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:318")
	var aid := lead.actor_id if lead != null else 0
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:319")
	var cid := String(company().get("id", ""))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:320")
	var r: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:321")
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
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd choose:334")
	return r


# ------------------------------------------------------------------ the world answers

func captain_person(company_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd captain_person:341")
	var dl: Variant = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd captain_person:342")
	if dl == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd captain_person:344")
	var st: Object = (dl as Object).call(&"ensure")
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd captain_person:345")
	if st == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd captain_person:347")
	var key := StringName("sellsword:" + company_id)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd captain_person:348")
	var pid := int(st.call(&"person_by_key", key))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd captain_person:349")
	if pid == 0:
		var nm := String(SellswordContract.company(company_id).get("captain", ScreenWords.w("valley.sellswords.the_captain")))
		pid = int(st.call(&"add_person", {"name": nm, "first": nm.split(" ")[0], "sex": "x", "role": "role.guard",
			"traits": [0, 0, 0, 0, 0, 0, 0, 0], "wealth": 20, "key": key, "location": int(st.get(&"venue")),
			"flags": E.P_ALIVE | E.P_PERMANENT}))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd captain_person:354")
	return pid


func _on_contract_event(slot: int, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var ev := String(rec.get("event", ""))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _on_contract_event:359")
	var cid := String(rec.get("company", ""))
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _on_contract_event:360")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _on_contract_event:361")
	var deed := ""
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _on_contract_event:362")
	var dl: Variant = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _on_contract_event:363")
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
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _on_contract_event:375")
	event_log.append({"slot": slot, "event": ev, "company": cid, "line": String(rec.get("line", "")), "deed": deed})
	# Dawn events are said by the band's wages line (ValleyWarBand._settle_wages); command events by the card's notice.
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _on_contract_event:377")
	if slot == local_slot() and ev in ["signed", "broken_by_you", "debt_paid"]:
		_say(String(rec.get("line", "")))


func _say(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "" or host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _say:384")
	caption_log.append(text)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _say:385")
	var cs: Variant = host.get(&"caption_strip")
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _say:386")
	if cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", &"sellswords", text, SoundBank.BUS_VOICE, "", false)
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _say:388")
	var h: Variant = host.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_sellswords.gd _say:389")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)
