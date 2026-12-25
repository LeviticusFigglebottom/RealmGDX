class_name ValleyRest
extends Node
## Lane N time and sleep (QA audit 1 item 8; docs/cloud/n/reach/fix_time.md). One node under LivingValley
## (`ValleyRest.of(valley)`, built by the lane-N hook in ValleyEconomyBinding.after_world_ready).
##   wait   the `rest_wait` key (N) opens a card anywhere in the walked valley out of a fight: wait an hour, or until
##          the next of midday, dusk and first light (at most 13 hours a press). Waiting rests nobody: the needs of
##          player.needs = full keep draining on the clock.
##   inn    the interact key at the Sunken Flagon (LivingValley.legacy_key_action &"rest") asks first: by night a room
##          until first light at the inn's rate; by day the rooms are not let (one sleep a night), and the card offers
##          to wait in the common room until dusk instead.
## Time moves only through ValleyOrientation.pass_minutes (the sky with the Chronicle); sleep only through
## LivingValley.action_rest_tavern when ValleyOrientation.may_sleep. Words in data/ai/valley_weave.json `rest`.
## Per player slot (the scene's local slot); no RNG; nothing to save (the clock and the purse save themselves).

const NODE_NAME := "ValleyRest"
const MAX_WAIT_MIN := 13 * 60          # from dusk (18:00) to first light (07:00): who has no bed can wait out the night
const MIDDAY_HOUR := 12

## Planted fault for the tests: the rule as it was, blind to an open battle.
static var planted_no_battle_rule := false

var host: Node = null
var _card: InteractionCardPresenter = null
var _mode := ""                       # "wait" | "inn"
var card_choices: Array = []          # the choices on the card now (tests read the ids)
var last_line := ""
var last_result: Dictionary = {}


static func of(p_host: Node) -> ValleyRest:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd of:32")
	if n is ValleyRest:
		return n as ValleyRest
	zzt = LoadTrace.zz(zzt, "valley_rest.gd of:34")
	var r := ValleyRest.new()
	zzt = LoadTrace.zz(zzt, "valley_rest.gd of:35")
	r.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_rest.gd of:36")
	r.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_rest.gd of:37")
	p_host.add_child(r)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd of:38")
	return r


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = (ValleyWeave.doc().get("rest", {}) as Dictionary).get("words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_rest.gd word:43")
	return String(w.get(key, key)).format(args)


static func clock_text(minute: int) -> String:
	var zzt := Time.get_ticks_usec()
	var m := posmod(minute, 1440)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd clock_text:48")
	return "%02d:%02d" % [int(m / 60), m % 60]


## Minutes from `now` (an absolute minute) to the next time the hour of the day is `hour` (never 0: a full day).
static func minutes_until(now: int, hour: int) -> int:
	var zzt := Time.get_ticks_usec()
	var d := posmod(hour * 60 - posmod(now, 1440), 1440)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd minutes_until:54")
	return d if d > 0 else 1440


## The waits the card offers at `now`: [{id, minutes, until}] (an hour, then the next of midday, dusk, first light
## that is more than an hour and at most MAX_WAIT_MIN away), in the order they come.
static func wait_options(now: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = [{"id": "wait_hour", "minutes": 60, "until": ""}]
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait_options:61")
	var marks: Array = [["wait_midday", MIDDAY_HOUR], ["wait_dusk", ValleyOrientation.SLEEP_FROM_HOUR], ["wait_dawn", ValleyOrientation.WAKE_HOUR]]
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait_options:62")
	marks.sort_custom(func(a: Array, b: Array) -> bool: return minutes_until(now, int(a[1])) < minutes_until(now, int(b[1])))
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait_options:63")
	for mk: Array in marks:
		var d := minutes_until(now, int(mk[1]))
		if d > 60 and d <= MAX_WAIT_MIN:
			out.append({"id": String(mk[0]), "minutes": d, "until": clock_text(now + d)})
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait_options:67")
	return out


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _session:76")
	return s as ValleySession if s is ValleySession else null


func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	last_line = text
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _toast:81")
	var hud: Variant = host.get(&"hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _toast:82")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


## Why waiting is not possible now ("" when it is): a fight, below ground, no world.
func wait_refusal() -> String:
	var zzt := Time.get_ticks_usec()
	if host == null or _session() == null:
		return "no_world"
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait_refusal:90")
	if bool(host.get("_in_dungeon")):
		return word("no_wait_below")
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait_refusal:92")
	return fight_refusal(host, _slot())


## The one rule for passing time and for every bed while there is fighting ("" when there is none): the slot's own fight
## (the valley's foes, the wild ones), or a battle open on the field (ValleyBattle: a war's hosts, a siege's assault),
## wherever in the valley he stands: the lines are not left to fight on through an hour nobody sees (QA on dd651c6cb).
static func fight_refusal(p_host: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if p_host == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_rest.gd fight_refusal:101")
	var vb := p_host.get_node_or_null(ValleyBattle.NODE_NAME) as ValleyBattle
	zzt = LoadTrace.zz(zzt, "valley_rest.gd fight_refusal:102")
	if vb != null and vb.is_active() and not planted_no_battle_rule:
		return word("no_wait_battle")
	zzt = LoadTrace.zz(zzt, "valley_rest.gd fight_refusal:104")
	var ce: Variant = p_host.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_rest.gd fight_refusal:105")
	if ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat") and bool((ce as Object).call(&"is_player_in_combat", slot)):
		return word("no_wait_fight")
	zzt = LoadTrace.zz(zzt, "valley_rest.gd fight_refusal:107")
	if p_host.has_method(&"_wild_foes"):
		var wf: Variant = p_host.call(&"_wild_foes")
		if wf is Object and is_instance_valid(wf) and bool((wf as Object).call(&"is_player_in_combat", slot)):
			return word("no_wait_fight")
	zzt = LoadTrace.zz(zzt, "valley_rest.gd fight_refusal:111")
	return ""


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _unhandled_input:117")
	if not event.is_action_pressed(&"rest_wait", false, true):
		return
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _unhandled_input:119")
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _unhandled_input:121")
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _unhandled_input:123")
	get_viewport().set_input_as_handled()
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _unhandled_input:124")
	open_wait()


# ------------------------------------------------------------------ the cards

func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func choice_ids() -> PackedStringArray:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_rest.gd choice_ids:135")
	for c: Dictionary in card_choices:
		out.append(String(c["id"]))
	zzt = LoadTrace.zz(zzt, "valley_rest.gd choice_ids:137")
	return out


## The wait card (the rest_wait key). False when waiting is refused now (a toast says why).
func open_wait() -> bool:
	var zzt := Time.get_ticks_usec()
	var why := wait_refusal()
	zzt = LoadTrace.zz(zzt, "valley_rest.gd open_wait:143")
	if why != "":
		if why != "no_world":
			_toast(why)
		return false
	zzt = LoadTrace.zz(zzt, "valley_rest.gd open_wait:147")
	_mode = "wait"
	zzt = LoadTrace.zz(zzt, "valley_rest.gd open_wait:148")
	_present()
	zzt = LoadTrace.zz(zzt, "valley_rest.gd open_wait:149")
	return true


## The Flagon's question (the interact key on "Rest at the Tavern"): never sleeps without a click.
func ask_inn() -> bool:
	var zzt := Time.get_ticks_usec()
	if host == null or _session() == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_rest.gd ask_inn:156")
	var why := fight_refusal(host, _slot())
	zzt = LoadTrace.zz(zzt, "valley_rest.gd ask_inn:157")
	if why != "":
		_toast(why)
		return false
	zzt = LoadTrace.zz(zzt, "valley_rest.gd ask_inn:160")
	_mode = "inn"
	zzt = LoadTrace.zz(zzt, "valley_rest.gd ask_inn:161")
	_present()
	zzt = LoadTrace.zz(zzt, "valley_rest.gd ask_inn:162")
	return true


func _ensure_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RestCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _ensure_card:172")
	_card.bind(host.get("hud_orchestrator"), _slot())


func card_spec() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := ValleyOrientation.visible_minute(host)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd card_spec:177")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_rest.gd card_spec:178")
	var facts: Array = [{"k": word("fact_time"), "v": clock_text(now)}]
	zzt = LoadTrace.zz(zzt, "valley_rest.gd card_spec:179")
	var title := ""
	zzt = LoadTrace.zz(zzt, "valley_rest.gd card_spec:180")
	var body := ""
	zzt = LoadTrace.zz(zzt, "valley_rest.gd card_spec:181")
	if _mode == "inn":
		var s := _session()
		var rate := int(s.surfaces.room_rate(&"sunken_flagon", _slot())) if s != null and s.surfaces != null else 0
		var purse := int(s.surfaces.coin_of(_slot())) if s != null and s.surfaces != null and s.surfaces.has_player(_slot()) else 0
		facts.append({"k": word("fact_purse"), "v": "%d" % purse})
		title = word("inn_title")
		if ValleyOrientation.may_sleep(host):
			body = word("inn_night", {"rate": rate, "wake": clock_text(ValleyOrientation.WAKE_HOUR * 60)})
			# Lane X law (AUDIT_1 item 9): no quiet night while the watch holds a warrant. The card says so on the button
			# instead of offering a room action_rest_tavern would refuse (one rule, ValleyLaw.refuses_rest).
			var law := ValleyLaw.of(s) if s != null else null
			var wanted := law != null and law.refuses_rest(_slot())
			var terms := ValleyRegard.room_words(s, _slot(), "room_card") if s != null else ""   # cloud X rank: said at the door
			if terms != "":
				body += " " + terms
			choices.append({"id": "sleep", "text": word("inn_sleep", {"rate": rate, "wake": clock_text(ValleyOrientation.WAKE_HOUR * 60)}),
				"enabled": purse >= rate and not wanted,
				"hint": word("inn_wanted") if wanted else ("" if purse >= rate else word("inn_short", {"rate": rate, "purse": purse}))})
		else:
			body = word("inn_day", {"from": clock_text(ValleyOrientation.SLEEP_FROM_HOUR * 60), "now": clock_text(now)})
		for o: Dictionary in wait_options(now):
			if String(o["id"]) == "wait_hour" or String(o["id"]) == "wait_dusk":
				choices.append(_wait_choice(o, true))
		choices.append_array(_meeting_choice(now))
	else:
		title = word("wait_title")
		body = word("wait_body")
		for o: Dictionary in wait_options(now):
			choices.append(_wait_choice(o, false))
		choices.append_array(_meeting_choice(now))
	zzt = LoadTrace.zz(zzt, "valley_rest.gd card_spec:211")
	choices.append({"id": "leave", "text": word("leave"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_rest.gd card_spec:212")
	return {"title": title, "subtitle": "", "body": body, "facts": facts, "choices": choices}


func _wait_choice(o: Dictionary, inn: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var key := String(o["id"]) + ("_inn" if inn else "")
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _wait_choice:217")
	return {"id": String(o["id"]), "text": word(key, {"until": String(o["until"])}), "enabled": true, "minutes": int(o["minutes"])}


## Cloud MQ (QA ROWS_5: fourteen waits of an hour for a meeting after dark): one wait until the next meeting of a great line he
## has agreed to is held, when that is within MAX_WAIT_MIN. [] when none is.
func _meeting_choice(now: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var m := ValleyStories.next_meeting_in(host)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _meeting_choice:224")
	if m.is_empty() or int(m["minutes"]) > MAX_WAIT_MIN:
		return []
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _meeting_choice:226")
	return [{"id": "wait_meeting", "text": word("wait_meeting", {"who": String(m["who"]), "until": clock_text(now + int(m["minutes"]))}), "enabled": true, "minutes": int(m["minutes"])}]


func _present() -> void:
	var zzt := Time.get_ticks_usec()
	_ensure_card()
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _present:231")
	var spec := card_spec()
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _present:232")
	card_choices = spec["choices"]
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _present:233")
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _present:234")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	last_result = choose(id)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _on_choice:240")
	if card_open():
		_card.dismiss()


## Carries out choice `id` of the card now (the card's buttons call this).
func choose(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if id == "leave" or id == "":
		return {"ok": true, "id": "leave"}
	zzt = LoadTrace.zz(zzt, "valley_rest.gd choose:248")
	if id == "sleep":
		if _mode != "inn" or not ValleyOrientation.may_sleep(host):
			return {"ok": false, "error": "not_night"}
		var why := fight_refusal(host, _slot())     # the card may have stood open when the fighting began
		if why != "":
			_toast(why)
			return {"ok": false, "error": why}
		var r: Variant = host.call(&"action_rest_tavern") if host.has_method(&"action_rest_tavern") else {}
		return {"ok": r is Dictionary and bool((r as Dictionary).get("ok", true)), "id": "sleep"}
	zzt = LoadTrace.zz(zzt, "valley_rest.gd choose:257")
	for c: Dictionary in card_choices:
		if String(c["id"]) == id and c.has("minutes"):
			return wait(int(c["minutes"]))
	zzt = LoadTrace.zz(zzt, "valley_rest.gd choose:260")
	return {"ok": false, "error": "unknown_choice"}


## Waits `minutes` (at most MAX_WAIT_MIN) where the player stands. The needs keep draining; nobody rests.
func wait(minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var why := wait_refusal()
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait:266")
	if why != "":
		_toast(why)
		return {"ok": false, "error": why}
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait:269")
	var m := clampi(minutes, 0, MAX_WAIT_MIN)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait:270")
	if _mode != "inn":
		var broken := ValleyWaking.of(host).break_wait(_slot(), m)     # lane N waking: a night waited out in the open
		if broken.has("ok"):
			broken["id"] = "wait"
			return broken
		m -= int(broken.get("passed", 0))
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait:276")
	var res := ValleyOrientation.pass_then(host, m, ValleyOrientation.WAIT_TITLE, ValleyOrientation.WAIT_LINE, _waited.bind(minutes))
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait:277")
	res["id"] = "wait"
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait:278")
	return res


## Waits `minutes` under somebody's roof in any town (ValleyTownHouse): the Flagon's common room, wherever it stands.
func wait_indoors(minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_mode = "inn"
	zzt = LoadTrace.zz(zzt, "valley_rest.gd wait_indoors:284")
	return wait(minutes)


func _waited(m: int) -> void:
	var zzt := Time.get_ticks_usec()
	var now := ValleyOrientation.visible_minute(host)
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _waited:289")
	_toast(word("waited", {"h": m / 60, "m": m % 60, "now": clock_text(now)}) if m % 60 != 0 else word("waited_h", {"h": m / 60, "now": clock_text(now)}))
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _waited:290")
	var hud: Variant = host.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_rest.gd _waited:291")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"refresh") and host.has_method(&"current_camera_label"):
		(hud as Object).call(&"refresh", _session(), host.get(&"world"), host.call(&"current_camera_label"), bool(host.get("_in_dungeon")))


func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
