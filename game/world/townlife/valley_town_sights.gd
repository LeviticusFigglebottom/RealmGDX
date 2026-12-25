class_name ValleyTownSights
extends RefCounted
## Cloud PR: the ValleyLife provider "town_sights": the square's own things in the valley (TownSights says which and what they say).
##   seen     the kit's props and the one who minds them stand in the square and by the road (StandIns, only with a display)
##   read     E at a thing opens a card with what is written or told there
##   custom   at one of them, or with the one who minds it, he may take part: once a day, once for good, or tied before he goes
##            below and undone when he is home
##   answer   what he asked in writing is answered days later, on the screen and in the journal
## Per player slot (lv.local_slot).

const NAME := "town_sights"
const POLL_S := 1.0
const REACH_M := 2.4

var last_text := ""                # the last words a card told him (tests read it)
var fire: Node3D = null            # the kit's fire, for tests and pictures
var _t := 0.0
var _card: InteractionCardPresenter = null
var _lv_ref: WeakRef = null
var _at := ""                      # the open card's thing
var _after := ""
var _bodies: StandIns = null
var _sig := ""


static func of(lv: Node) -> ValleyTownSights:
	var _qt := ValleyLife.QB()
	var _qr: ValleyTownSights = of_q139(lv)
	ValleyLife.QE("valley_town_sights.of", _qt)
	return _qr


static func of_q139(lv: Node) -> ValleyTownSights:
	return ValleyLife.of(lv).provider(NAME) as ValleyTownSights if lv != null else null


static func _session(lv: Node) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q139(lv)
	ValleyLife.QE("valley_town_sights._session", _qt)
	return _qr


static func _session_q139(lv: Node) -> Object:
	return lv.get(&"session") as Object if lv != null else null


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q139(lv)
	ValleyLife.QE("valley_town_sights._slot", _qt)
	return _qr


static func _slot_q139(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


## Behind the veil: the history is read here, once in a journey, and not on his first step.
func on_loaded(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	on_loaded_q139(lv)
	ValleyLife.QE("valley_town_sights.on_loaded", _qt)


func on_loaded_q139(lv: Node) -> void:
	_sig = ""
	_after = ""
	if _session(lv) != null:
		TownSights.record(_session(lv), _slot(lv))


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q139(lv, dt)
	ValleyLife.QE("valley_town_sights.on_valley_tick", _qt)


func on_valley_tick_q139(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_t -= dt
	if _t > 0.0:
		return
	_t = POLL_S
	sync(lv)


func sync(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	sync_q139(lv)
	ValleyLife.QE("valley_town_sights.sync", _qt)


func sync_q139(lv: Node) -> void:
	var s := _session(lv)
	var rec := TownSights.record(s, _slot(lv)) if s != null else {}
	if rec.is_empty():
		return
	_stand(lv, rec)
	if bool(lv.get(&"_in_dungeon")):
		return
	var a := TownSights.answer_due(s, _slot(lv))
	if not a.is_empty():
		last_text = String(a["text"])
		WildEncounters._toast_to(lv, String(a["title"]), 6.0)
		_journal(s, _slot(lv), String(a["title"]), last_text)


## Everything of the kit that can be spoken with or read: [{id, pos, reach, row}].
static func things(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = things_q139(lv)
	ValleyLife.QE("valley_town_sights.things", _qt)
	return _qr


static func things_q139(lv: Node) -> Array:
	var rec := TownSights.record(_session(lv), _slot(lv)) if _session(lv) != null else {}
	var kit := TownSights.kit_row(String(rec.get("kit", "")))
	var out: Array = []
	for r: Dictionary in (kit.get("things", []) as Array) + (kit.get("people", []) as Array):
		if r.has("prompt") and TownSights.stands(_session(lv), r) and (not r.has("hours") or _in_hours(lv, r["hours"])):
			out.append({"id": String(r["id"]), "pos": Vector3(float(r["at"][0]), 0.0, float(r["at"][1])), "reach": float(r.get("reach", REACH_M)), "row": r})
	return out


static func _in_hours(lv: Node, h: Array) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _in_hours_q139(lv, h)
	ValleyLife.QE("valley_town_sights._in_hours", _qt)
	return _qr


static func _in_hours_q139(lv: Node, h: Array) -> bool:
	var now := WildEncounters.hour_of(lv)
	return now >= float(h[0]) and now < float(h[1])


func _stand(lv: Node, rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_stand_q139(lv, rec)
	ValleyLife.QE("valley_town_sights._stand", _qt)


func _stand_q139(lv: Node, rec: Dictionary) -> void:
	if not StandIns.shown():
		return
	var kit := TownSights.kit_row(String(rec["kit"]))
	var w: Object = lv.get(&"world")
	var there: Array = kit.get("things", []).filter(func(r: Dictionary) -> bool: return TownSights.stands(_session(lv), r))
	var sig := "%s|%s|%d" % [rec["kit"], w.get_instance_id() if w != null and is_instance_valid(w) else 0, there.size()]
	if sig != _sig or _bodies == null or not is_instance_valid(_bodies):
		_sig = sig
		fire = null
		if _bodies != null and is_instance_valid(_bodies):
			_bodies.queue_free()
		if kit.is_empty():
			return
		_bodies = StandIns.make(lv, "TownSights")
		for r: Dictionary in there:
			var at := StandIns.low_ground(w, Vector3(float(r["at"][0]), 0.0, float(r["at"][1])), float(r.get("half", 0.5)))
			var n := _bodies.prop(_model(r["model"]), at, deg_to_rad(float(r["at"][2])), true, float(r.get("scale", 1.0)))
			if n != null and bool(r.get("fire", false)):
				fire = _light(n)
		for p: Dictionary in kit.get("people", []):
			var look := {}
			for k: String in (p["look"] as Dictionary):
				look[StringName(k)] = StringName(String(p["look"][k]))
			_bodies.person(String(p["id"]), look, StandIns.low_ground(w, Vector3(float(p["at"][0]), 0.0, float(p["at"][1]))), deg_to_rad(float(p["at"][2])),
				StringName(String(p.get("pose", "idle_look"))), StringName(String(p.get("holds", ""))))
	for p: Dictionary in kit.get("people", []):
		if p.has("hours"):
			_bodies.set_person_shown(String(p["id"]), _in_hours(lv, p["hours"]))
	if fire != null and is_instance_valid(fire):       # his log burns high until the next day
		var high := TownSights.state(rec, TownSights.today(_session(lv))) == "done"
		(fire.get_node("Light") as OmniLight3D).light_energy = 3.2 if high else 2.0
		fire.scale = Vector3.ONE * (1.35 if high else 1.0)


## A model by its name, or several as one: [[name, [x, y, z] in metres, turn], ...].
static func _model(m: Variant) -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = _model_q139(m)
	ValleyLife.QE("valley_town_sights._model", _qt)
	return _qr


static func _model_q139(m: Variant) -> Variant:
	return (m as Array).map(func(p: Array) -> Array: return [String(p[0]), Vector3(float(p[1][0]), float(p[1][1]), float(p[1][2])), float(p[2])]) if m is Array else m


## Flames (a few glowing cubes that rise and die, as everything here is made of cubes) and their light.
static func _light(on: Node3D) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _light_q139(on)
	ValleyLife.QE("valley_town_sights._light", _qt)
	return _qr


static func _light_q139(on: Node3D) -> Node3D:
	var col: Dictionary = TownSights.doc()["fire"]
	var root := Node3D.new()
	root.name = "Fire"
	on.add_child(root)
	var li := OmniLight3D.new()
	li.name = "Light"
	li.light_color = Color(String(col["light"]))
	li.omni_range = 11.0
	li.position = Vector3(0.0, 1.2, 0.0)
	root.add_child(li)
	var p := CPUParticles3D.new()
	p.name = "Flames"
	p.amount = 40
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.38
	p.direction = Vector3.UP
	p.spread = 10.0
	p.gravity = Vector3(0.0, 1.2, 0.0)
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 2.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var cv := Curve.new()
	cv.add_point(Vector2(0.0, 1.0))
	cv.add_point(Vector2(1.0, 0.1))
	p.scale_amount_curve = cv
	var ramp := Gradient.new()
	ramp.set_color(0, Color(String(col["root"])))
	ramp.set_color(1, Color(String(col["tip"])))
	p.color_ramp = ramp
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.1875
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	bm.material = mat
	p.mesh = bm
	p.position = Vector3(0.0, 0.55, 0.0)
	root.add_child(p)
	return root


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q139(lv, pos, _fwd)
	ValleyLife.QE("valley_town_sights.interact_candidates", _qt)
	return _qr


func interact_candidates_q139(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	if bool(lv.get(&"_in_dungeon")):
		return out
	for t: Dictionary in things(lv):
		var at: Vector3 = t["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= float(t["reach"]) * 2.0:
			out.append({"id": NAME + ":" + String(t["id"]), "thing": String(t["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": float(t["reach"]), "fixed": true})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q139(lv, t)
	ValleyLife.QE("valley_town_sights.interact_prompt", _qt)
	return _qr


func interact_prompt_q139(lv: Node, t: Dictionary) -> String:
	return TownSights.say(String(_row(lv, String(t.get("thing", ""))).get("prompt", "")), TownSights.args_of(_session(lv), _slot(lv)))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q139(lv, t)
	ValleyLife.QE("valley_town_sights.use_interact_target", _qt)
	return _qr


func use_interact_target_q139(lv: Node, t: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	_at = String(t.get("thing", ""))
	_after = ""
	if _row(lv, _at).is_empty():
		return false
	var rec := TownSights.record(_session(lv), _slot(lv))
	if not (rec.get("read") is Dictionary):
		rec["read"] = {}
	rec["read"][_at] = int((rec["read"] as Dictionary).get(_at, 0)) + 1
	_present(lv)
	return true


static func _first_hour(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _first_hour_q139(lv)
	ValleyLife.QE("valley_town_sights._first_hour", _qt)
	return _qr


static func _first_hour_q139(lv: Node) -> bool:
	return lv is LivingValley and ValleyFirstHour.of(lv).played_min() < int(ValleyFirstHour.rules().get("first_hour_min", 60))


static func _row(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _row_q139(lv, id)
	ValleyLife.QE("valley_town_sights._row", _qt)
	return _qr


static func _row_q139(lv: Node, id: String) -> Dictionary:
	for t: Dictionary in things(lv):
		if String(t["id"]) == id:
			return t["row"]
	return {}


# ------------------------------------------------------------------ the card

func card_spec(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_spec_q139(lv)
	ValleyLife.QE("valley_town_sights.card_spec", _qt)
	return _qr


func card_spec_q139(lv: Node) -> Dictionary:
	var s := _session(lv)
	var rec := TownSights.record(s, _slot(lv))
	var args := TownSights.args_of(s, _slot(lv))
	var r := _row(lv, _at)
	var out := {"title": TownSights.say(String(r.get("title", "")), args), "subtitle": "", "show_hints": true, "realm_material": "manuscript"}
	var leave := {"id": "close", "text": TownSights.word("leave"), "hint": "", "enabled": true}
	if _after != "":
		return out.merged({"body": _after, "choices": [leave]})
	var more := TownSights.again(rec, r, TownSights.today(s))          # who comes back is known here
	var body := TownSights.say(TownSights.words_for(rec, r, _first_hour(lv)) if more.is_empty() else more, args)
	var end := TownSights.ended(s, r)                                  # how the town's own story ended is to be seen here
	var left := TownSights.say(((r.get("story", {}) as Dictionary).get("said", {}) as Dictionary).get(end, []), args) if end != "" else ""
	if left != "":
		body = left + " " + body
	var ch: Array = []
	if bool(r.get("custom", false)):
		var c := TownSights.custom(rec)
		var st := TownSights.state(rec, TownSights.today(s))
		if st != "open" and (more.is_empty() or st != "done"):
			body = TownSights.say(c.get(st + "_body_" + String(rec["did"]), c.get(st + "_body", "")), args)
		var mn := ValleyManor.of(s)
		var purse := mn.purse_of(_slot(lv)) if mn != null else -1
		for x: Dictionary in TownSights.choices(rec, TownSights.today(s)):
			var cost := int(x.get("cost", 0))
			ch.append({"id": String(x["id"]), "text": TownSights.say(String(x["text"]), args), "hint": VoiceWords.money(cost) if cost > 0 else TownSights.say(String(x.get("hint", "")), args),
				"enabled": cost <= maxi(0, purse)})
	ch.append(leave)
	return out.merged({"body": body, "choices": ch})


func _present(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_present_q139(lv)
	ValleyLife.QE("valley_town_sights._present", _qt)


func _present_q139(lv: Node) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "TownSightsCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(func() -> void: _after = "")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	var spec := card_spec(lv)
	last_text = String(spec["body"])
	_card.present(spec)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q139(id)
	ValleyLife.QE("valley_town_sights._on_choice", _qt)


func _on_choice_q139(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv != null:
		choose(lv, id)


## One choice of the open card for the local slot.
func choose(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q139(lv, id)
	ValleyLife.QE("valley_town_sights.choose", _qt)
	return _qr


func choose_q139(lv: Node, id: String) -> Dictionary:
	var s := _session(lv)
	var slot := _slot(lv)
	if id == "close":
		_after = ""
		_card.dismiss()
		if lv.has_method(&"sync_modal_input_state"):
			lv.call(&"sync_modal_input_state", false)
		return {"ok": true}
	var mn := ValleyManor.of(s)
	var r := TownSights.take(s, slot, id, mn.purse_of(slot) if mn != null else -1)
	if not bool(r["ok"]):
		return r
	var money := int(r["pay"]) - int(r["cost"])
	if money != 0 and mn != null:
		mn.purse_move(slot, money)
	if float(r["standing"]) > 0.0:
		WildEncounters.new()._standing(s, slot, "civic_service", float(r["standing"]))
	if String(r["journal"]) != "":
		_journal(s, slot, TownSights.say(String(_row(lv, _at).get("title", "")), TownSights.args_of(s, slot)), String(r["journal"]))
	_after = String(r["text"])
	_present(lv)
	sync(lv)
	return r


static func _journal(s: Object, slot: int, title: String, text: String) -> void:
	var _qt := ValleyLife.QB()
	_journal_q139(s, slot, title, text)
	ValleyLife.QE("valley_town_sights._journal", _qt)


static func _journal_q139(s: Object, slot: int, title: String, text: String) -> void:
	var sf: Variant = s.get(&"surfaces")
	if sf is Object and sf != null and bool((sf as Object).call(&"has_player", slot)):
		(sf as Object).call(&"submit", slot, &"add_journal", {"kind": &"road", "title": title, "body": text})
		(sf as Object).call(&"flush")
