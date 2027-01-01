class_name LandHorn
extends RefCounted
## A small place looks after itself (cloud U, docs/cloud/u/KILLING.md). Somebody of it has been struck, and was seen to be: one
## runs to the well and raises the alarm as their people do (a horn, a drum, pipes, a cry); at that the children and the old go in and the doors
## shut, and a few grown neighbours who have the heart come with what is at hand and stand up to him. When he lowers his hands, or kneels, or
## the thing is over, the oldest of the place speaks for it: what it costs him, whether he goes with them, or that he is to go; and after a killing
## that the seat will hear of it. Nothing here is saved: what lasts is in LandDead, ValleyLaw and TownMemory.

const MEN := 3
const COME_FROM_M := 60.0
const ENDS_S := 45.0                  # so long after the last blow nobody stands about for it any more
const SPEAKS_M := 14.0
const SPEAK_AFTER_S := 2.0
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PeopleVoice := preload("res://audio/world/people_voice.gd")
const E := preload("res://people/people_enums.gd")

static var planted_deaf := false       # op_lint: static ok, tests only (test_land_horn LH2): nobody raises an alarm

var lf: WeakRef = null
var on := {}                           # {sid, tw, key (who runs to raise it), blown, killed, spoken, quiet, ev}
var men: Array[int] = []               # eids of the neighbours who came
var _card: InteractionCardPresenter = null
var last_said := ""                    # tests


func _init(p_lf: LandFighters) -> void:
	lf = weakref(p_lf)


func _f() -> LandFighters:
	return lf.get_ref() as LandFighters


## Somebody of `tw` was struck, or (`killing`) killed, and it was seen.
func raise(tw: SettlementCrowd.Town, victim: ValleyResidents.Agent, ev: int, killing: bool) -> void:
	var f := _f()
	if planted_deaf or f.laws() == null or not (String(tw.rec.get("tier", "")) in ((LandDead.doc()["own_law"] as Dictionary)["horn"] as Array)):
		return
	if not on.is_empty() and on["tw"] == tw:
		on["killed"] = bool(on["killed"]) or killing
		on["quiet"] = 0.0
		if killing:
			on["spoken"] = false
		(on["evs"] as Array).append(ev)
		if bool(on["blown"]) or f.runs.has(int(on["eid"])):
			_knows(f.folk.agent(String(on.get("key", ""))))
			return
	else:
		on = {"tw": tw, "guard": f.book().on_guard(String(tw.rec["id"]), tw.cast, _today()), "eid": 0, "blown": false, "killed": killing, "spoken": false, "quiet": 0.0, "evs": [ev], "known": victim == null or f.named_now, "who": ""}
		men.clear()
	var best: ValleyResidents.Agent = null
	var at := spot(tw)
	for a: ValleyResidents.Agent in _free(tw):          # who only runs from him runs there instead; whoever is within has heard the cry
		if a != victim and a.age != "child" and (best == null or a.pos.distance_squared_to(at) < best.pos.distance_squared_to(at)):
			best = a
	if best == null:
		return
	on["eid"] = best.eid
	on["who"] = best.speaker
	on["key"] = best.key
	_knows(best)
	f._run(best, Vector2(at.x, at.z), "horn")


func _today() -> int:
	@warning_ignore("integer_division")
	return TownMemory.tick_of(_f().valley().session) / LandDead.DAY


const SEES_M := 18.0
var _sight_t := 0.0
var _met := {}                         # rec id -> the day it last came out at the sight of him


## A place where too many were killed raises the alarm when he only shows himself, once a day, until he has answered for it.
func _on_sight(dt: float) -> void:
	_sight_t -= dt
	if _sight_t > 0.0:
		return
	_sight_t = 1.0
	var f := _f()
	var lv := f.valley()
	var law := ValleyLaw.of(lv.session)
	if f.book().fell.is_empty() or law == null or law.disguised(lv.local_slot):
		return
	for a: ValleyResidents.Agent in f.folk.agents:
		var c: SettlementCrowd.Agent = f.folk.figures.get(a.key)
		if a.phase == ValleyResidents.PH_INDOORS or a.age == "child" or c == null or c.town == null or a.pos.distance_to(lv.player_actor.global_position) > SEES_M:
			continue
		var id := String(c.town.rec["id"])
		var blood: Array = (TownMemory.of(lv.session).town(lv.local_slot, int(c.town.rec.get("settlement_id", 0))).get(TownMemory.ALL, {}) as Dictionary).get("blood", [])
		if int(_met.get(id, -1)) == _today() or blood.is_empty() or int(blood[3]) == TownMemory.PAID or not f.book().on_guard(id, c.town.cast, _today()):
			continue
		_met[id] = _today()
		raise(c.town, null, 0, true)
		return


## Whoever of `tw` is in nobody's hand: out of doors, running from him, on the way home from the alarm before this one, or at home within hearing.
func _free(tw: SettlementCrowd.Town) -> Array:
	var f := _f()
	return f.folk.agents.filter(func(a: ValleyResidents.Agent) -> bool:
		var c: SettlementCrowd.Agent = f.folk.figures.get(a.key)
		return c != null and c.town == tw and not a.summoned and not f.rows.has(a.eid) and not f.folk.hides(a.key) \
				and (not f.runs.has(a.eid) or String(f.runs[a.eid]["what"]) in ["away", "home"]) and (a.phase != ValleyResidents.PH_INDOORS or not _lost(c)))


## Whoever is nowhere today (dead, or missing) is not at home either.
static func _lost(c: SettlementCrowd.Agent) -> bool:
	return c.place_kind in ["lost", "abroad", "lodging"]


## Where they raise it: the well, else the middle of the place.
func spot(tw: SettlementCrowd.Town) -> Vector3:
	var p: Vector2 = tw.rec["pos"]
	for pc: Dictionary in tw.rec.get("centre_pieces", []):
		if String(pc["type"]) in SettlementCrowd.WELLS:
			p = Vector2(pc["pos"]) + Vector2(1.6, 0.0)
	return _f().folk.places.ground(p)


## `a` has run from him, and knows what he ran from: they can say it to whoever asks (the law's sheet is made of what people know).
func _knows(a: ValleyResidents.Agent) -> void:
	var f := _f()
	if a == null or not bool(on["known"]):
		return
	for ev: int in on["evs"]:
		if ev != 0:
			tell_law(a, ev)


## `a` knows of deed `ev`, and the law's sheet has it.
func tell_law(a: ValleyResidents.Agent, ev: int) -> void:
	var f := _f()
	f._enter(a)
	var lv := f.valley()
	lv.session.deeds._tell(a.key, ev, lv.session.deeds.person_of(lv.local_slot))
	ValleyLaw.of(lv.session).charge_known(lv.local_slot)


## The one who ran is there.
func blown() -> void:
	if on.is_empty() or bool(on["blown"]):
		return
	on["blown"] = true
	var f := _f()
	var tw: SettlementCrowd.Town = on["tw"]
	var lv := f.valley()
	var how := WorldSoundAlarm.of(String(tw.rec.get("culture", "")))
	WorldSound.tell(lv, "alarm", spot(tw))
	_toast("horn_" + how, {"name": on["who"]})
	var hero := lv.player_actor.global_position
	var free := _free(tw)
	free.sort_custom(func(x: ValleyResidents.Agent, y: ValleyResidents.Agent) -> bool: return x.pos.distance_squared_to(hero) < y.pos.distance_squared_to(hero))
	for a: ValleyResidents.Agent in free:
		if a.age == "adult" and men.size() < (int((LandDead.doc()["toll"] as Dictionary)["men"]) if bool(on.get("guard", false)) else MEN) and a.pos.distance_to(hero) <= COME_FROM_M and _has_heart(a):
			a.held_r = &"spear"                  # what is at hand: the boar spear behind the door
			var r := f._step_in(a)
			if not r.is_empty():
				r["told"] = true
				r["neighbour"] = true
				men.append(a.eid)
				f._turn_on_him(r)
				f._say(a, "neighbour", 3)
				continue
		if a.phase == ValleyResidents.PH_INDOORS:
			continue
		var door: Vector2 = f.folk.places.home(String(a.person["home"]))["door"]
		f._run(a, door, "home")


func _has_heart(a: ValleyResidents.Agent) -> bool:
	var f := _f()
	f._enter(a)
	var id := f._pid(a)
	return id != 0 and E.pole(f._store().persons[id].traits, &"bold") >= 0


func tick(dt: float) -> void:
	if on.is_empty():
		_on_sight(dt)
		return
	var f := _f()
	var lv := f.valley()
	var hero := lv.player_actor
	var tw: SettlementCrowd.Town = on["tw"]
	if not tw.live:
		on = {}
		men.clear()
		return
	var still := f._still_s > TownFighters.STILL_S or hero.yielded
	var fighting := false
	var near: ValleyResidents.Agent = null
	for e: int in men.duplicate():
		var r: Dictionary = f.rows.get(e, {})
		if r.is_empty():
			men.erase(e)
			continue
		if String(r["f"]["state"]) == "floored":
			continue
		if still and bool(r["f"]["aggro"]):
			r["f"]["aggro"] = false
			r["f"]["state"] = "idle"
			r["f"]["state_t"] = 0.0
			r["last_at"] = f._t                   # they stand by till the word is said
		fighting = fighting or bool(r["f"]["aggro"])
		if near == null or (r["a"] as ValleyResidents.Agent).pos.distance_to(hero.global_position) < near.pos.distance_to(hero.global_position):
			near = r["a"]
	on["quiet"] = 0.0 if fighting else float(on["quiet"]) + dt
	var gone := Vector2(hero.global_position.x, hero.global_position.z).distance_to(tw.rec["pos"]) > float(tw.rec.get("radius", 60.0)) + ValleyLawTowns.EDGE_M
	if not ValleyLawTowns.has_watch(tw) and not bool(on["spoken"]) and bool(on["blown"]) and not fighting and near != null and near.pos.distance_to(hero.global_position) <= SPEAKS_M \
			and float(on["quiet"]) >= SPEAK_AFTER_S and not hero.is_down() and not lv._is_any_modal_open():
		on["spoken"] = true
		_speak(tw)
	elif gone or float(on["quiet"]) > ENDS_S:
		if bool(on["killed"]) and not bool(on["spoken"]) and not ValleyLawTowns.has_watch(tw):
			_toast("sends", _words(tw))
		on = {}
		men.clear()


# ------------------------------------------------------------------ the word of the place

## Who speaks for a place without a lord of its own: the oldest who lives there.
static func speaker_of(tw: SettlementCrowd.Town, gone := {}) -> Dictionary:
	var best := {}
	for r: Dictionary in tw.cast["residents"]:
		if r.has("visitor") or gone.has(String(r["id"])):
			continue
		if best.is_empty() or int(r.get("age", 0)) > int(best["age"]):
			best = r
	return best


func _words(tw: SettlementCrowd.Town) -> Dictionary:
	var lv := _f().valley()
	@warning_ignore("integer_division")
	var gone := _f().book().gone_of(tw.cast["residents"], TownMemory.tick_of(lv.session) / LandDead.DAY)
	var seat := seat_name(tw)
	return {"speaker": String(speaker_of(tw, gone).get("name", "")), "place": SettlementServices.place_name(tw.rec),
		"seat": seat if seat != "" else ScreenWords.w("valley.land_dead.the_seat")}


## The town the lord of this land sits in, "" when nobody holds it.
func seat_name(tw: SettlementCrowd.Town) -> String:
	var lv := _f().valley()
	var law := ValleyLaw.of(lv.session)
	var rid := law.realm_of(int(tw.rec["settlement_id"])) if law != null else 0
	var ch: Object = lv.session.chronicle
	if rid == 0 or ch == null:
		return ""
	for p: Variant in ch.call(&"get_realms"):
		if p is Dictionary and int((p as Dictionary).get("id", 0)) == rid:
			for s: Variant in ch.call(&"get_settlements"):
				if int((s as Dictionary).get("id", 0)) == int((p as Dictionary).get("capital", 0)):
					return String((s as Dictionary).get("name", ""))
	return ""


func due() -> int:
	var lv := _f().valley()
	var law := ValleyLaw.of(lv.session)
	law.charge_known(lv.local_slot)
	var n := 0
	for ch: Dictionary in law.charges_here(lv.local_slot):
		n += law.fine_for(int(ch.ev)) if int(ch.ev) != 0 else 0
	return n


func _speak(tw: SettlementCrowd.Town) -> void:
	var lv := _f().valley()
	var law := ValleyLaw.of(lv.session)
	var w := _words(tw)
	var cp := due()
	var life := law.past_fining(lv.local_slot)
	w["money"] = VoiceWords.money(cp)
	var choices: Array = []
	if cp > 0 and not life:
		var can := law.purse(lv.local_slot) >= cp
		choices.append({"id": "pay", "text": _w("pay", w), "enabled": can, "hint": "" if can else _w("pay_short", w)})
	if bool(on["killed"]):
		choices.append({"id": "yield", "text": _w("yield", w), "enabled": true, "hint": _w("yield_hint", w)})
	choices.append({"id": "go", "text": _w("go", w), "enabled": true, "hint": _w("go_hint_killed" if bool(on["killed"]) else "go_hint", w)})
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "LandHornCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
	_card.bind(lv.hud_orchestrator, lv.local_slot)
	last_said = _w("says_killed" if bool(on["killed"]) else "says_struck", w)
	_card.present({"title": String(w["speaker"]), "subtitle": _w("speaks_for", w), "body": last_said, "choices": choices, "show_hints": true})
	lv.sync_modal_input_state(true)


func card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _on_choice(id: String) -> void:
	var f := _f()
	if f == null or on.is_empty():
		return
	var lv := f.valley()
	var law := ValleyLaw.of(lv.session)
	var tw: SettlementCrowd.Town = on["tw"]
	var w := _words(tw)
	var cp := due()
	_card.dismiss()
	lv.sync_modal_input_state(false)
	match id:
		"pay":
			var here := law.charges_here(lv.local_slot)
			if cp > 0 and law.purse(lv.local_slot) >= cp and law.pay(lv.local_slot, -cp) >= 0:
				law.answer_charges(lv.local_slot, here)
				w["money"] = VoiceWords.money(cp)
				_toast("paid", w)
		"yield":
			ValleyLawLife.of(lv).taken(lv, String(w["speaker"]))
		_:
			if not bool(on["killed"]):       # where the word goes, the oldest has just said
				_toast("goes", w)
	for e: int in men:
		if f.rows.has(e) and String(f.rows[e]["f"]["state"]) != "floored":
			f._run_home(f.rows[e], TownFighters.WALK_MPS)
	on = {}
	men.clear()


func close() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
		_card.queue_free()
	_card = null
	on = {}
	men.clear()


static func _w(key: String, with := {}) -> String:
	return ScreenWords.w("valley.land_dead." + key, with)


func _toast(key: String, with: Dictionary) -> void:
	last_said = _w(key, with)
	_f().valley().hud.show_toast(last_said)


## How a people raises an alarm (data/cultures/<id>.json fire_customs.alarm), as a word for the line that tells it.
class WorldSoundAlarm:
	static func of(culture: String) -> String:
		var how := PeopleVoice.alarm_of(culture)
		return how if how in (LandDead.doc()["alarms"] as Array) else "voice"
