class_name ValleyCaptive
extends RefCounted
## Cloud X (G106): taken by outlaws, he is held at their camp, and what comes next is his to choose. One in four falls to
## the crag's men ended in one line, "held until a ransom was paid". A ValleyLife provider:
##   pay       the ransom out of his purse, now
##   slip      by night only: the ropes hold or they do not; caught, he is beaten and hours are gone, and the next try is
##             likelier (nobody is held for ever)
##   friend    with a companion in his party: they buy him off after dark for part of the sum
##   work      whoever has not the ransom hauls water and wood until they are tired of him
##   wait      an hour, or till dark; when the hold runs out they take what a robber takes and turn him loose
## However he goes, he is set down clear of them (LivingValley's one rule, `_wake_clear_of_foes`) and they stand down.
## Numbers: data/combat/defeat.json `captive`. Words: themes/<theme>/realm/captive_words.json. Kept in the journey:
## session.journey.captive {slot: {since, until, ransom, tries, tried_day}}; an old save has none.

const KEY := "captive"
const WORDS := "realm/captive_words.json"
const HOLD_R := 1.4                 # the rope's length
const REACH_M := 3.0
const DRAW_SLIP := 4
const _Defeat := preload("res://scenes/valley/valley_defeat.gd")

var last_line := ""                 # tests: what was last said
var last_way := ""                  # tests: how he came free
var _card: InteractionCardPresenter = null
var _shown := false                 # the card has come up by itself once
var _busy := false                  # hours are passing for a choice made


static func rules() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rules_q67()
	ValleyLife.QE("valley_captive.rules", _qt)
	return _qr


static func rules_q67() -> Dictionary:
	return CombatData.defeat().get("captive", {}) as Dictionary


static func of(lv: Node) -> ValleyCaptive:
	var _qt := ValleyLife.QB()
	var _qr: ValleyCaptive = of_q67(lv)
	ValleyLife.QE("valley_captive.of", _qt)
	return _qr


static func of_q67(lv: Node) -> ValleyCaptive:
	return ValleyLife.of(lv).provider("captive") as ValleyCaptive


static func _all(session: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _all_q67(session)
	ValleyLife.QE("valley_captive._all", _qt)
	return _qr


static func _all_q67(session: Object) -> Dictionary:
	var j: Variant = session.get(&"journey") if session != null else null
	var v: Variant = (j as Dictionary).get(KEY, {}) if j is Dictionary else {}
	return v as Dictionary if v is Dictionary else {}


## What is kept of `slot`'s captivity; {} for a free man.
static func state(session: Object, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = state_q67(session, slot)
	ValleyLife.QE("valley_captive.state", _qt)
	return _qr


static func state_q67(session: Object, slot: int) -> Dictionary:
	var v: Variant = _all(session).get(str(slot), {})
	return v as Dictionary if v is Dictionary else {}


static func holds(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = holds_q67(lv)
	ValleyLife.QE("valley_captive.holds", _qt)
	return _qr


static func holds_q67(lv: Node) -> bool:
	return not state(lv.get(&"session") as Object, int(lv.get(&"local_slot"))).is_empty()


## The crag's men who live and keep the camp.
static func keepers(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = keepers_q67(lv)
	ValleyLife.QE("valley_captive.keepers", _qt)
	return _qr


static func keepers_q67(lv: Node) -> int:
	var ce: Variant = lv.get(&"combat_encounters")
	var n := 0
	if ce is ValleyCombatEncounters and is_instance_valid(ce):
		for f: Dictionary in (ce as ValleyCombatEncounters).get(&"_fighters"):
			n += int(String(f["kind"]) == "bandit" and bool(f["alive"]) and not f.has("side"))
	return n


static func post(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = post_q67(lv)
	ValleyLife.QE("valley_captive.post", _qt)
	return _qr


static func post_q67(lv: Node) -> Vector3:
	var home: Vector3 = (lv.get(&"combat_encounters") as Object).get(&"_bandit_home")
	var off: Array = rules().get("post_off_m", [2.5, 2.5])
	var p := home + Vector3(float(off[0]), 0.0, float(off[1]))
	p.y = float((lv.get(&"world") as Object).call(&"ground_y_at", p.x, p.z)) + 0.1
	return p


## The plan of a defeat (ValleyDefeat.resolve) that ends in the camp: hours to be dragged there, and the purse untouched
## until he pays. Any other plan comes back as it is: another outcome, a fall below ground (the place's own story), a camp
## too far off or with nobody left in it.
static func plan(lv: Node, p: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = plan_q67(lv, p)
	ValleyLife.QE("valley_captive.plan", _qt)
	return _qr


static func plan_q67(lv: Node, p: Dictionary) -> Dictionary:
	if StringName(p.get("outcome", &"")) != &"captured" or StringName(p.get("victor", &"")) != &"bandit" or bool(lv.get(&"_in_dungeon")) \
			or keepers(lv) == 0:
		return p
	var at := (lv.get(&"player_actor") as Node3D).global_position
	if _flat(at, post(lv)) > float(rules().get("reach_m", 400.0)):
		return p
	var out := p.duplicate(true)
	out["held"] = true
	out["hours"] = int(rules().get("hours_there", 4))
	out["coin_taken"] = 0
	out["text"] = String(ThemeData.table(WORDS).get("taken", ""))
	return out


## He wakes at the post. The ransom is a share of the purse he fell with, between the bounds.
func begin(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	begin_q67(lv)
	ValleyLife.QE("valley_captive.begin", _qt)


func begin_q67(lv: Node) -> void:
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	var R := rules()
	var now := _now(s)
	var coin := _coin(s, slot)
	var all := _all(s)
	all[str(slot)] = {"since": now, "until": now + int(R.get("hold_hours", 24)) * 60, "tries": 0, "tried_day": -1,
		"ransom": clampi(roundi(float(coin) * float(R.get("ransom_share", 0.25))), int(R.get("ransom_min", 20)), int(R.get("ransom_max", 400)))}
	(s.get(&"journey") as Dictionary)[KEY] = all
	_shown = false
	_to_post(lv)


func _to_post(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_to_post_q67(lv)
	ValleyLife.QE("valley_captive._to_post", _qt)


func _to_post_q67(lv: Node) -> void:
	var a := lv.get(&"player_actor") as RigActor
	(lv.get(&"world") as Object).call(&"teleport_player", a, post(lv))
	a.velocity = Vector3.ZERO


static func _now(s: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _now_q67(s)
	ValleyLife.QE("valley_captive._now", _qt)
	return _qr


static func _now_q67(s: Object) -> int:
	return int((s.get(&"chronicle") as Object).call(&"get_tick"))


static func _coin(s: Object, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _coin_q67(s, slot)
	ValleyLife.QE("valley_captive._coin", _qt)
	return _qr


static func _coin_q67(s: Object, slot: int) -> int:
	return int((s.get(&"surfaces") as Object).call(&"coin_of", slot))


static func _flat(a: Vector3, b: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _flat_q67(a, b)
	ValleyLife.QE("valley_captive._flat", _qt)
	return _qr


static func _flat_q67(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func is_night(minute: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_night_q67(minute)
	ValleyLife.QE("valley_captive.is_night", _qt)
	return _qr


static func is_night_q67(minute: int) -> bool:
	var R := rules()
	return minute >= int(R.get("night_from", 20)) * 60 or minute < int(R.get("night_to", 5)) * 60


static func _minute(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _minute_q67(lv)
	ValleyLife.QE("valley_captive._minute", _qt)
	return _qr


static func _minute_q67(lv: Node) -> int:
	return posmod(ValleyOrientation.visible_minute(lv), 1440)


static func _to_dark(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _to_dark_q67(lv)
	ValleyLife.QE("valley_captive._to_dark", _qt)
	return _qr


static func _to_dark_q67(lv: Node) -> int:
	return posmod(int(rules().get("night_from", 20)) * 60 + 30 - _minute(lv), 1440)


## The companion who could come for him, "" with nobody at his side.
static func friend(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = friend_q67(lv)
	ValleyLife.QE("valley_captive.friend", _qt)
	return _qr


static func friend_q67(lv: Node) -> String:
	var pw: Variant = (lv.get(&"session") as Object).get(&"progression")
	var cp: Variant = (pw as Object).get(&"companion_party") if pw is Object else null
	var slot := int(lv.get(&"local_slot"))
	if cp is CompanionParty and (cp as CompanionParty).has_slot(slot):
		for m: Dictionary in (cp as CompanionParty).get_party(slot):
			if String(m.get("name", "")) != "":
				return String(m["name"])
	return ""


static func slip_chance(st: Dictionary) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = slip_chance_q67(st)
	ValleyLife.QE("valley_captive.slip_chance", _qt)
	return _qr


static func slip_chance_q67(st: Dictionary) -> float:
	var R := rules()
	return clampf(float(R.get("slip_base", 0.45)) + float(R.get("slip_step", 0.25)) * float(int(st.get("tries", 0))), 0.0, 1.0)


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q67(lv, pos, _fwd)
	ValleyLife.QE("valley_captive.interact_candidates", _qt)
	return _qr


func interact_candidates_q67(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	if not holds(lv):
		return []
	return [{"id": "captive:post", "pos": Vector3(pos.x, pos.y, pos.z), "reach": REACH_M, "fixed": true}]


func interact_prompt(_lv: Node, _t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q67(_lv, _t)
	ValleyLife.QE("valley_captive.interact_prompt", _qt)
	return _qr


func interact_prompt_q67(_lv: Node, _t: Dictionary) -> String:
	return String(ThemeData.table(WORDS).get("prompt", ""))


func use_interact_target(lv: Node, _t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q67(lv, _t)
	ValleyLife.QE("valley_captive.use_interact_target", _qt)
	return _qr


func use_interact_target_q67(lv: Node, _t: Dictionary) -> bool:
	open_card(lv)
	return true


func open_card(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_card_q67(lv)
	ValleyLife.QE("valley_captive.open_card", _qt)
	return _qr


func open_card_q67(lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	var st := state(s, slot)
	if st.is_empty():
		return {}
	var W: Dictionary = ThemeData.table(WORDS)
	var C: Dictionary = W.get("choices", {})
	var R := rules()
	var ransom := int(st["ransom"])
	var coin := _coin(s, slot)
	var pal := friend(lv)
	var dark := is_night(_minute(lv))
	var tried := int(st.get("tried_day", -1)) == floori(float(_now(s) + 1440 - int(R.get("night_to", 5)) * 60) / 1440.0)
	var args := {"ransom": ransom, "coin": coin, "friend": pal, "share": _friend_sum(st), "hours": ceili(float(int(st["until"]) - _now(s)) / 60.0),
		"work": int(R.get("work_hours", 10))}
	var rows: Array = []
	var add := func(id: String, on: bool, why := "") -> void:
		var c: Dictionary = C.get(id, {})
		rows.append({"id": id, "text": VoiceWords.fill(String(c.get("text", "")), args), "enabled": on,
			"hint": VoiceWords.fill(String(c.get("hint" if on else why, c.get("hint", ""))), args)})
	add.call("pay", coin >= ransom, "poor")
	add.call("slip", dark and not tried, "tried" if tried else "day")
	if pal != "":
		add.call("friend", true)
	if coin < ransom:
		add.call("work", true)
	if not dark:
		add.call("dark", true)
	add.call("hour", true)
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CaptiveCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch as Object if orch is Object and is_instance_valid(orch) else null, slot)
	return _card.present({"title": String(W.get("title", "")), "subtitle": String(W.get("subtitle", "")), "body": String(W.get("body", "")),
		"facts": [{"k": String(W.get("fact_ransom", "")), "v": VoiceWords.money(ransom)}, {"k": String(W.get("fact_purse", "")), "v": VoiceWords.money(coin)},
			{"k": String(W.get("fact_left", "")), "v": VoiceWords.count(int(args["hours"]), "hour")}],
		"choices": rows, "show_hints": true, "realm_material": "forge_iron"})


static func _friend_sum(st: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _friend_sum_q67(st)
	ValleyLife.QE("valley_captive._friend_sum", _qt)
	return _qr


static func _friend_sum_q67(st: Dictionary) -> int:
	return ceili(float(int(st["ransom"])) * float(rules().get("friend_share", 0.5)))


func is_card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_card_open_q67()
	ValleyLife.QE("valley_captive.is_card_open", _qt)
	return _qr


func is_card_open_q67() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _on_choice(id: String, ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q67(id, ref)
	ValleyLife.QE("valley_captive._on_choice", _qt)


func _on_choice_q67(id: String, ref: WeakRef) -> void:
	var lv := ref.get_ref() as Node
	if lv == null or not is_instance_valid(lv):
		return
	_card.dismiss()
	choose(lv, id)


## What he does about it. Hours pass behind the card where long hours do (ValleyLawLife.pass_hours).
func choose(lv: Node, id: String) -> void:
	var _qt := ValleyLife.QB()
	choose_q67(lv, id)
	ValleyLife.QE("valley_captive.choose", _qt)


func choose_q67(lv: Node, id: String) -> void:
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	var st := state(s, slot)
	if st.is_empty() or _waiting(lv):
		return
	var R := rules()
	match id:
		"pay":
			if _coin(s, slot) >= int(st["ransom"]):
				_free(lv, "pay", int(st["ransom"]))
		"slip":
			if is_night(_minute(lv)):
				_slip(lv, st)
		"friend":
			var pal := friend(lv)
			var wait := 0 if is_night(_minute(lv)) else _to_dark(lv)
			_pass(lv, maxi(wait, int(R.get("friend_hours", 2)) * 60), func() -> void:
				_free(lv, "friend", _friend_sum(st), {"friend": pal}))
		"work":
			_pass(lv, int(R.get("work_hours", 10)) * 60, func() -> void: _free(lv, "work", 0))
		"dark":
			_pass(lv, _to_dark(lv), func() -> void: _still_held(lv))
		"hour":
			_pass(lv, 60, func() -> void: _still_held(lv))


## Hours are passing for a choice made. A journey loaded in the middle of them drops the passage, and what was to follow.
func _waiting(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _waiting_q67(lv)
	ValleyLife.QE("valley_captive._waiting", _qt)
	return _qr


func _waiting_q67(lv: Node) -> bool:
	_busy = _busy and ValleyPassage.is_running(lv)
	return _busy


func _pass(lv: Node, minutes: int, then: Callable) -> void:
	var _qt := ValleyLife.QB()
	_pass_q67(lv, minutes, then)
	ValleyLife.QE("valley_captive._pass", _qt)


func _pass_q67(lv: Node, minutes: int, then: Callable) -> void:
	_busy = true
	ValleyLawLife.pass_hours(lv, minutes, func() -> void:
		_busy = false
		then.call())


func _still_held(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_still_held_q67(lv)
	ValleyLife.QE("valley_captive._still_held", _qt)


func _still_held_q67(lv: Node) -> void:
	if not _hold_over(lv):
		_say(lv, "waited", {})


## By night, once: the draw is the journey's own (a load does not throw it again).
func _slip(lv: Node, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_slip_q67(lv, st)
	ValleyLife.QE("valley_captive._slip", _qt)


func _slip_q67(lv: Node, st: Dictionary) -> void:
	var s: Object = lv.get(&"session")
	var R := rules()
	var p := slip_chance(st)
	var key := RealmRng.hash_string("captive|%d|%d|%d|%d" % [int(s.get(&"world_seed")), int(lv.get(&"local_slot")), int(st["since"]), int(st["tries"])])
	st["tries"] = int(st["tries"]) + 1
	st["tried_day"] = floori(float(_now(s) + 1440 - int(R.get("night_to", 5)) * 60) / 1440.0)
	if RealmRng.draw_f01(key, 0, RealmRng.STREAM_PLR_DEFEAT, DRAW_SLIP) < p:
		_free(lv, "slip", 0)
		return
	var a := lv.get(&"player_actor") as RigActor
	a.hp = maxf(a.max_hp * float(R.get("beaten_floor", 0.15)), a.hp - a.max_hp * float(R.get("beaten_hp", 0.15)))
	_pass(lv, int(R.get("beaten_hours", 3)) * 60, func() -> void:
		if not _hold_over(lv):
			_say(lv, "caught", {}))


## The hold has run out, or nobody is left to keep him.
func _hold_over(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _hold_over_q67(lv)
	ValleyLife.QE("valley_captive._hold_over", _qt)
	return _qr


func _hold_over_q67(lv: Node) -> bool:
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	var st := state(s, slot)
	if keepers(lv) == 0:
		_free(lv, "empty", 0)
		return true
	if _now(s) >= int(st.get("until", 0)):
		_free(lv, "over", floori(float(_coin(s, slot)) * float(rules().get("over_share", 0.5))))
		return true
	return false


func _free(lv: Node, way: String, cost: int, args := {}) -> void:
	var _qt := ValleyLife.QB()
	_free_q67(lv, way, cost, args)
	ValleyLife.QE("valley_captive._free", _qt)


func _free_q67(lv: Node, way: String, cost: int, args := {}) -> void:
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	var paid := mini(cost, _coin(s, slot))
	_Defeat.pay({"coin_taken": paid}, s, slot)
	_all(s).erase(str(slot))
	last_way = way
	lv.call(&"set_hands_stowed", &"captive", false)
	lv.set(&"last_defeat", {"outcome": "loose", "coin_taken": paid})
	lv.call(&"_foes_stand_down")
	lv.call(&"_wake_clear_of_foes")
	var a := args.duplicate()
	a["paid"] = paid
	_say(lv, way, a)
	var law := ValleyLaw.of(s)
	if law != null:
		law._journal(slot, String(ThemeData.table(WORDS).get("journal", "")), last_line)


func _say(lv: Node, key: String, args: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_say_q67(lv, key, args)
	ValleyLife.QE("valley_captive._say", _qt)


func _say_q67(lv: Node, key: String, args: Dictionary) -> void:
	last_line = VoiceWords.fill(String((ThemeData.table(WORDS).get("told", {}) as Dictionary).get(key, "")), args)
	var hud: Variant = lv.get(&"hud")
	if hud is Object and is_instance_valid(hud):
		(hud as Object).call(&"show_toast", last_line)


# ------------------------------------------------------------------ every frame

func on_valley_tick(lv: Node, _dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q67(lv, _dt)
	ValleyLife.QE("valley_captive.on_valley_tick", _qt)


func on_valley_tick_q67(lv: Node, _dt: float) -> void:
	var held := holds(lv)
	lv.call(&"set_hands_stowed", &"captive", held)
	if not held or _waiting(lv) or ValleyPassage.is_running(lv):
		return
	var a := lv.get(&"player_actor") as RigActor
	if a == null or a.is_down():
		return
	if _flat(a.global_position, post(lv)) > HOLD_R:
		_to_post(lv)
	if _hold_over(lv):
		return
	if not _shown and not bool(lv.call(&"_is_any_modal_open")):
		_shown = true
		open_card(lv)
