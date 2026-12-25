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
	var zzt := Time.get_ticks_usec()
	return CombatData.defeat().get("captive", {}) as Dictionary


static func of(lv: Node) -> ValleyCaptive:
	var zzt := Time.get_ticks_usec()
	return ValleyLife.of(lv).provider("captive") as ValleyCaptive


static func _all(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var j: Variant = session.get(&"journey") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _all:39")
	var v: Variant = (j as Dictionary).get(KEY, {}) if j is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _all:40")
	return v as Dictionary if v is Dictionary else {}


## What is kept of `slot`'s captivity; {} for a free man.
static func state(session: Object, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = _all(session).get(str(slot), {})
	zzt = LoadTrace.zz(zzt, "valley_captive.gd state:46")
	return v as Dictionary if v is Dictionary else {}


static func holds(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return not state(lv.get(&"session") as Object, int(lv.get(&"local_slot"))).is_empty()


## The crag's men who live and keep the camp.
static func keepers(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var ce: Variant = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd keepers:56")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_captive.gd keepers:57")
	if ce is ValleyCombatEncounters and is_instance_valid(ce):
		for f: Dictionary in (ce as ValleyCombatEncounters).get(&"_fighters"):
			n += int(String(f["kind"]) == "bandit" and bool(f["alive"]) and not f.has("side"))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd keepers:60")
	return n


static func post(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var home: Vector3 = (lv.get(&"combat_encounters") as Object).get(&"_bandit_home")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd post:65")
	var off: Array = rules().get("post_off_m", [2.5, 2.5])
	zzt = LoadTrace.zz(zzt, "valley_captive.gd post:66")
	var p := home + Vector3(float(off[0]), 0.0, float(off[1]))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd post:67")
	p.y = float((lv.get(&"world") as Object).call(&"ground_y_at", p.x, p.z)) + 0.1
	zzt = LoadTrace.zz(zzt, "valley_captive.gd post:68")
	return p


## The plan of a defeat (ValleyDefeat.resolve) that ends in the camp: hours to be dragged there, and the purse untouched
## until he pays. Any other plan comes back as it is: another outcome, a fall below ground (the place's own story), a camp
## too far off or with nobody left in it.
static func plan(lv: Node, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if StringName(p.get("outcome", &"")) != &"captured" or StringName(p.get("victor", &"")) != &"bandit" or bool(lv.get(&"_in_dungeon")) \
			or keepers(lv) == 0:
		return p
	zzt = LoadTrace.zz(zzt, "valley_captive.gd plan:78")
	var at := (lv.get(&"player_actor") as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "valley_captive.gd plan:79")
	if _flat(at, post(lv)) > float(rules().get("reach_m", 400.0)):
		return p
	zzt = LoadTrace.zz(zzt, "valley_captive.gd plan:81")
	var out := p.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd plan:82")
	out["held"] = true
	zzt = LoadTrace.zz(zzt, "valley_captive.gd plan:83")
	out["hours"] = int(rules().get("hours_there", 4))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd plan:84")
	out["coin_taken"] = 0
	zzt = LoadTrace.zz(zzt, "valley_captive.gd plan:85")
	out["text"] = String(ThemeData.table(WORDS).get("taken", ""))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd plan:86")
	return out


## He wakes at the post. The ransom is a share of the purse he fell with, between the bounds.
func begin(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd begin:92")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd begin:93")
	var R := rules()
	zzt = LoadTrace.zz(zzt, "valley_captive.gd begin:94")
	var now := _now(s)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd begin:95")
	var coin := _coin(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd begin:96")
	var all := _all(s)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd begin:97")
	all[str(slot)] = {"since": now, "until": now + int(R.get("hold_hours", 24)) * 60, "tries": 0, "tried_day": -1,
		"ransom": clampi(roundi(float(coin) * float(R.get("ransom_share", 0.25))), int(R.get("ransom_min", 20)), int(R.get("ransom_max", 400)))}
	zzt = LoadTrace.zz(zzt, "valley_captive.gd begin:99")
	(s.get(&"journey") as Dictionary)[KEY] = all
	zzt = LoadTrace.zz(zzt, "valley_captive.gd begin:100")
	_shown = false
	zzt = LoadTrace.zz(zzt, "valley_captive.gd begin:101")
	_to_post(lv)


func _to_post(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _to_post:106")
	(lv.get(&"world") as Object).call(&"teleport_player", a, post(lv))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _to_post:107")
	a.velocity = Vector3.ZERO


static func _now(s: Object) -> int:
	var zzt := Time.get_ticks_usec()
	return int((s.get(&"chronicle") as Object).call(&"get_tick"))


static func _coin(s: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int((s.get(&"surfaces") as Object).call(&"coin_of", slot))


static func _flat(a: Vector3, b: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(a.x - b.x, a.z - b.z).length()


static func is_night(minute: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var R := rules()
	zzt = LoadTrace.zz(zzt, "valley_captive.gd is_night:124")
	return minute >= int(R.get("night_from", 20)) * 60 or minute < int(R.get("night_to", 5)) * 60


static func _minute(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return posmod(ValleyOrientation.visible_minute(lv), 1440)


static func _to_dark(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return posmod(int(rules().get("night_from", 20)) * 60 + 30 - _minute(lv), 1440)


## The companion who could come for him, "" with nobody at his side.
static func friend(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var pw: Variant = (lv.get(&"session") as Object).get(&"progression")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd friend:138")
	var cp: Variant = (pw as Object).get(&"companion_party") if pw is Object else null
	zzt = LoadTrace.zz(zzt, "valley_captive.gd friend:139")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd friend:140")
	if cp is CompanionParty and (cp as CompanionParty).has_slot(slot):
		for m: Dictionary in (cp as CompanionParty).get_party(slot):
			if String(m.get("name", "")) != "":
				return String(m["name"])
	zzt = LoadTrace.zz(zzt, "valley_captive.gd friend:144")
	return ""


static func slip_chance(st: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var R := rules()
	zzt = LoadTrace.zz(zzt, "valley_captive.gd slip_chance:149")
	return clampf(float(R.get("slip_base", 0.45)) + float(R.get("slip_step", 0.25)) * float(int(st.get("tries", 0))), 0.0, 1.0)


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	if not holds(lv):
		return []
	zzt = LoadTrace.zz(zzt, "valley_captive.gd interact_candidates:157")
	return [{"id": "captive:post", "pos": Vector3(pos.x, pos.y, pos.z), "reach": REACH_M, "fixed": true}]


func interact_prompt(_lv: Node, _t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String(ThemeData.table(WORDS).get("prompt", ""))


func use_interact_target(lv: Node, _t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	open_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd use_interact_target:166")
	return true


func open_card(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:171")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:172")
	var st := state(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:173")
	if st.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:175")
	var W: Dictionary = ThemeData.table(WORDS)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:176")
	var C: Dictionary = W.get("choices", {})
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:177")
	var R := rules()
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:178")
	var ransom := int(st["ransom"])
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:179")
	var coin := _coin(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:180")
	var pal := friend(lv)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:181")
	var dark := is_night(_minute(lv))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:182")
	var tried := int(st.get("tried_day", -1)) == floori(float(_now(s) + 1440 - int(R.get("night_to", 5)) * 60) / 1440.0)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:183")
	var args := {"ransom": ransom, "coin": coin, "friend": pal, "share": _friend_sum(st), "hours": ceili(float(int(st["until"]) - _now(s)) / 60.0),
		"work": int(R.get("work_hours", 10))}
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:185")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:186")
	var add := func(id: String, on: bool, why := "") -> void:
		var c: Dictionary = C.get(id, {})
		rows.append({"id": id, "text": VoiceWords.fill(String(c.get("text", "")), args), "enabled": on,
			"hint": VoiceWords.fill(String(c.get("hint" if on else why, c.get("hint", ""))), args)})
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:190")
	add.call("pay", coin >= ransom, "poor")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:191")
	add.call("slip", dark and not tried, "tried" if tried else "day")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:192")
	if pal != "":
		add.call("friend", true)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:194")
	if coin < ransom:
		add.call("work", true)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:196")
	if not dark:
		add.call("dark", true)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:198")
	add.call("hour", true)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:199")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CaptiveCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:204")
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:205")
	_card.bind(orch as Object if orch is Object and is_instance_valid(orch) else null, slot)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd open_card:206")
	return _card.present({"title": String(W.get("title", "")), "subtitle": String(W.get("subtitle", "")), "body": String(W.get("body", "")),
		"facts": [{"k": String(W.get("fact_ransom", "")), "v": VoiceWords.money(ransom)}, {"k": String(W.get("fact_purse", "")), "v": VoiceWords.money(coin)},
			{"k": String(W.get("fact_left", "")), "v": VoiceWords.count(int(args["hours"]), "hour")}],
		"choices": rows, "show_hints": true, "realm_material": "forge_iron"})


static func _friend_sum(st: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return ceili(float(int(st["ransom"])) * float(rules().get("friend_share", 0.5)))


func is_card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _on_choice(id: String, ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _on_choice:222")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _on_choice:224")
	_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _on_choice:225")
	choose(lv, id)


## What he does about it. Hours pass behind the card where long hours do (ValleyLawLife.pass_hours).
func choose(lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd choose:231")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd choose:232")
	var st := state(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd choose:233")
	if st.is_empty() or _waiting(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_captive.gd choose:235")
	var R := rules()
	zzt = LoadTrace.zz(zzt, "valley_captive.gd choose:236")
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
	var zzt := Time.get_ticks_usec()
	_busy = _busy and ValleyPassage.is_running(lv)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _waiting:259")
	return _busy


func _pass(lv: Node, minutes: int, then: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	_busy = true
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _pass:264")
	ValleyLawLife.pass_hours(lv, minutes, func() -> void:
		_busy = false
		then.call())


func _still_held(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if not _hold_over(lv):
		_say(lv, "waited", {})


## By night, once: the draw is the journey's own (a load does not throw it again).
func _slip(lv: Node, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _slip:277")
	var R := rules()
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _slip:278")
	var p := slip_chance(st)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _slip:279")
	var key := RealmRng.hash_string("captive|%d|%d|%d|%d" % [int(s.get(&"world_seed")), int(lv.get(&"local_slot")), int(st["since"]), int(st["tries"])])
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _slip:280")
	st["tries"] = int(st["tries"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _slip:281")
	st["tried_day"] = floori(float(_now(s) + 1440 - int(R.get("night_to", 5)) * 60) / 1440.0)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _slip:282")
	if RealmRng.draw_f01(key, 0, RealmRng.STREAM_PLR_DEFEAT, DRAW_SLIP) < p:
		_free(lv, "slip", 0)
		return
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _slip:285")
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _slip:286")
	a.hp = maxf(a.max_hp * float(R.get("beaten_floor", 0.15)), a.hp - a.max_hp * float(R.get("beaten_hp", 0.15)))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _slip:287")
	_pass(lv, int(R.get("beaten_hours", 3)) * 60, func() -> void:
		if not _hold_over(lv):
			_say(lv, "caught", {}))


## The hold has run out, or nobody is left to keep him.
func _hold_over(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _hold_over:295")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _hold_over:296")
	var st := state(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _hold_over:297")
	if keepers(lv) == 0:
		_free(lv, "empty", 0)
		return true
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _hold_over:300")
	if _now(s) >= int(st.get("until", 0)):
		_free(lv, "over", floori(float(_coin(s, slot)) * float(rules().get("over_share", 0.5))))
		return true
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _hold_over:303")
	return false


func _free(lv: Node, way: String, cost: int, args := {}) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:308")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:309")
	var paid := mini(cost, _coin(s, slot))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:310")
	_Defeat.pay({"coin_taken": paid}, s, slot)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:311")
	_all(s).erase(str(slot))
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:312")
	last_way = way
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:313")
	lv.call(&"set_hands_stowed", &"captive", false)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:314")
	lv.set(&"last_defeat", {"outcome": "loose", "coin_taken": paid})
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:315")
	lv.call(&"_foes_stand_down")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:316")
	lv.call(&"_wake_clear_of_foes")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:317")
	var a := args.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:318")
	a["paid"] = paid
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:319")
	_say(lv, way, a)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:320")
	var law := ValleyLaw.of(s)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _free:321")
	if law != null:
		law._journal(slot, String(ThemeData.table(WORDS).get("journal", "")), last_line)


func _say(lv: Node, key: String, args: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	last_line = VoiceWords.fill(String((ThemeData.table(WORDS).get("told", {}) as Dictionary).get(key, "")), args)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _say:327")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_captive.gd _say:328")
	if hud is Object and is_instance_valid(hud):
		(hud as Object).call(&"show_toast", last_line)


# ------------------------------------------------------------------ every frame

func on_valley_tick(lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var held := holds(lv)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd on_valley_tick:336")
	lv.call(&"set_hands_stowed", &"captive", held)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd on_valley_tick:337")
	if not held or _waiting(lv) or ValleyPassage.is_running(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_captive.gd on_valley_tick:339")
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_captive.gd on_valley_tick:340")
	if a == null or a.is_down():
		return
	zzt = LoadTrace.zz(zzt, "valley_captive.gd on_valley_tick:342")
	if _flat(a.global_position, post(lv)) > HOLD_R:
		_to_post(lv)
	zzt = LoadTrace.zz(zzt, "valley_captive.gd on_valley_tick:344")
	if _hold_over(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_captive.gd on_valley_tick:346")
	if not _shown and not bool(lv.call(&"_is_any_modal_open")):
		_shown = true
		open_card(lv)
