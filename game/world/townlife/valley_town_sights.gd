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
	var zzt := Time.get_ticks_usec()
	return ValleyLife.of(lv).provider(NAME) as ValleyTownSights if lv != null else null


static func _session(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as Object if lv != null else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


## Behind the veil: the history is read here, once in a journey, and not on his first step.
func on_loaded(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	_sig = ""
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd on_loaded:41")
	_after = ""
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd on_loaded:42")
	if _session(lv) != null:
		TownSights.record(_session(lv), _slot(lv))


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd on_valley_tick:48")
	_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd on_valley_tick:49")
	if _t > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd on_valley_tick:51")
	_t = POLL_S
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd on_valley_tick:52")
	sync(lv)


func sync(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd sync:57")
	var rec := TownSights.record(s, _slot(lv)) if s != null else {}
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd sync:58")
	if rec.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd sync:60")
	_stand(lv, rec)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd sync:61")
	if bool(lv.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd sync:63")
	var a := TownSights.answer_due(s, _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd sync:64")
	if not a.is_empty():
		last_text = String(a["text"])
		WildEncounters._toast_to(lv, String(a["title"]), 6.0)
		_journal(s, _slot(lv), String(a["title"]), last_text)


## Everything of the kit that can be spoken with or read: [{id, pos, reach, row}].
static func things(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var rec := TownSights.record(_session(lv), _slot(lv)) if _session(lv) != null else {}
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd things:73")
	var kit := TownSights.kit_row(String(rec.get("kit", "")))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd things:74")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd things:75")
	for r: Dictionary in (kit.get("things", []) as Array) + (kit.get("people", []) as Array):
		if r.has("prompt") and TownSights.stands(_session(lv), r) and (not r.has("hours") or _in_hours(lv, r["hours"])):
			out.append({"id": String(r["id"]), "pos": Vector3(float(r["at"][0]), 0.0, float(r["at"][1])), "reach": float(r.get("reach", REACH_M)), "row": r})
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd things:78")
	return out


static func _in_hours(lv: Node, h: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	var now := WildEncounters.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _in_hours:83")
	return now >= float(h[0]) and now < float(h[1])


func _stand(lv: Node, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _stand:89")
	var kit := TownSights.kit_row(String(rec["kit"]))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _stand:90")
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _stand:91")
	var there: Array = kit.get("things", []).filter(func(r: Dictionary) -> bool: return TownSights.stands(_session(lv), r))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _stand:92")
	var sig := "%s|%s|%d" % [rec["kit"], w.get_instance_id() if w != null and is_instance_valid(w) else 0, there.size()]
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _stand:93")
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
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _stand:112")
	for p: Dictionary in kit.get("people", []):
		if p.has("hours"):
			_bodies.set_person_shown(String(p["id"]), _in_hours(lv, p["hours"]))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _stand:115")
	if fire != null and is_instance_valid(fire):       # his log burns high until the next day
		var high := TownSights.state(rec, TownSights.today(_session(lv))) == "done"
		(fire.get_node("Light") as OmniLight3D).light_energy = 3.2 if high else 2.0
		fire.scale = Vector3.ONE * (1.35 if high else 1.0)


## A model by its name, or several as one: [[name, [x, y, z] in metres, turn], ...].
static func _model(m: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return (m as Array).map(func(p: Array) -> Array: return [String(p[0]), Vector3(float(p[1][0]), float(p[1][1]), float(p[1][2])), float(p[2])]) if m is Array else m


## Flames (a few glowing cubes that rise and die, as everything here is made of cubes) and their light.
static func _light(on: Node3D) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var col: Dictionary = TownSights.doc()["fire"]
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:129")
	var root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:130")
	root.name = "Fire"
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:131")
	on.add_child(root)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:132")
	var li := OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:133")
	li.name = "Light"
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:134")
	li.light_color = Color(String(col["light"]))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:135")
	li.omni_range = 11.0
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:136")
	li.position = Vector3(0.0, 1.2, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:137")
	root.add_child(li)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:138")
	var p := CPUParticles3D.new()
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:139")
	p.name = "Flames"
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:140")
	p.amount = 40
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:141")
	p.lifetime = 0.9
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:142")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:143")
	p.emission_sphere_radius = 0.38
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:144")
	p.direction = Vector3.UP
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:145")
	p.spread = 10.0
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:146")
	p.gravity = Vector3(0.0, 1.2, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:147")
	p.initial_velocity_min = 0.9
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:148")
	p.initial_velocity_max = 2.0
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:149")
	p.scale_amount_min = 0.5
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:150")
	p.scale_amount_max = 1.5
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:151")
	var cv := Curve.new()
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:152")
	cv.add_point(Vector2(0.0, 1.0))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:153")
	cv.add_point(Vector2(1.0, 0.1))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:154")
	p.scale_amount_curve = cv
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:155")
	var ramp := Gradient.new()
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:156")
	ramp.set_color(0, Color(String(col["root"])))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:157")
	ramp.set_color(1, Color(String(col["tip"])))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:158")
	p.color_ramp = ramp
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:159")
	var bm := BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:160")
	bm.size = Vector3.ONE * 0.1875
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:161")
	var mat := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:162")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:163")
	mat.vertex_color_use_as_albedo = true
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:164")
	bm.material = mat
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:165")
	p.mesh = bm
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:166")
	p.position = Vector3(0.0, 0.55, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:167")
	root.add_child(p)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _light:168")
	return root


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd interact_candidates:175")
	if bool(lv.get(&"_in_dungeon")):
		return out
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd interact_candidates:177")
	for t: Dictionary in things(lv):
		var at: Vector3 = t["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= float(t["reach"]) * 2.0:
			out.append({"id": NAME + ":" + String(t["id"]), "thing": String(t["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": float(t["reach"]), "fixed": true})
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd interact_candidates:181")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return TownSights.say(String(_row(lv, String(t.get("thing", ""))).get("prompt", "")), TownSights.args_of(_session(lv), _slot(lv)))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd use_interact_target:190")
	_at = String(t.get("thing", ""))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd use_interact_target:191")
	_after = ""
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd use_interact_target:192")
	if _row(lv, _at).is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd use_interact_target:194")
	var rec := TownSights.record(_session(lv), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd use_interact_target:195")
	if not (rec.get("read") is Dictionary):
		rec["read"] = {}
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd use_interact_target:197")
	rec["read"][_at] = int((rec["read"] as Dictionary).get(_at, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd use_interact_target:198")
	_present(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd use_interact_target:199")
	return true


static func _first_hour(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return lv is LivingValley and ValleyFirstHour.of(lv).played_min() < int(ValleyFirstHour.rules().get("first_hour_min", 60))


static func _row(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for t: Dictionary in things(lv):
		if String(t["id"]) == id:
			return t["row"]
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _row:210")
	return {}


# ------------------------------------------------------------------ the card

func card_spec(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:217")
	var rec := TownSights.record(s, _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:218")
	var args := TownSights.args_of(s, _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:219")
	var r := _row(lv, _at)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:220")
	var out := {"title": TownSights.say(String(r.get("title", "")), args), "subtitle": "", "show_hints": true, "realm_material": "manuscript"}
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:221")
	var leave := {"id": "close", "text": TownSights.word("leave"), "hint": "", "enabled": true}
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:222")
	if _after != "":
		return out.merged({"body": _after, "choices": [leave]})
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:224")
	var more := TownSights.again(rec, r, TownSights.today(s))          # who comes back is known here
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:225")
	var body := TownSights.say(TownSights.words_for(rec, r, _first_hour(lv)) if more.is_empty() else more, args)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:226")
	var end := TownSights.ended(s, r)                                  # how the town's own story ended is to be seen here
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:227")
	var left := TownSights.say(((r.get("story", {}) as Dictionary).get("said", {}) as Dictionary).get(end, []), args) if end != "" else ""
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:228")
	if left != "":
		body = left + " " + body
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:230")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:231")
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
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:242")
	ch.append(leave)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd card_spec:243")
	return out.merged({"body": body, "choices": ch})


func _present(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "TownSightsCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(func() -> void: _after = "")
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _present:253")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _present:254")
	var spec := card_spec(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _present:255")
	last_text = String(spec["body"])
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _present:256")
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _present:257")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _on_choice:263")
	if lv != null:
		choose(lv, id)


## One choice of the open card for the local slot.
func choose(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:270")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:271")
	if id == "close":
		_after = ""
		_card.dismiss()
		if lv.has_method(&"sync_modal_input_state"):
			lv.call(&"sync_modal_input_state", false)
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:277")
	var mn := ValleyManor.of(s)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:278")
	var r := TownSights.take(s, slot, id, mn.purse_of(slot) if mn != null else -1)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:279")
	if not bool(r["ok"]):
		return r
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:281")
	var money := int(r["pay"]) - int(r["cost"])
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:282")
	if money != 0 and mn != null:
		mn.purse_move(slot, money)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:284")
	if float(r["standing"]) > 0.0:
		WildEncounters.new()._standing(s, slot, "civic_service", float(r["standing"]))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:286")
	if String(r["journal"]) != "":
		_journal(s, slot, TownSights.say(String(_row(lv, _at).get("title", "")), TownSights.args_of(s, slot)), String(r["journal"]))
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:288")
	_after = String(r["text"])
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:289")
	_present(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:290")
	sync(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd choose:291")
	return r


static func _journal(s: Object, slot: int, title: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var sf: Variant = s.get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "valley_town_sights.gd _journal:296")
	if sf is Object and sf != null and bool((sf as Object).call(&"has_player", slot)):
		(sf as Object).call(&"submit", slot, &"add_journal", {"kind": &"road", "title": title, "body": text})
		(sf as Object).call(&"flush")
