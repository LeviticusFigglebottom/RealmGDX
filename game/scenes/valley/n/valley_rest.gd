class_name ValleyRest
extends Node
## Lane N time and sleep (QA audit 1 item 8; docs/cloud/n/reach/fix_time.md). One node under LivingValley
## (`ValleyRest.of(valley)`, built by the lane-N hook in ValleyEconomyBinding.after_world_ready).
##   wait   the `rest_wait` key (N) opens a card anywhere in the walked valley out of a fight: wait an hour, or until
##          the next of midday, dusk (the sun's), the evening the beds are let from and the morning (at most 15 hours a press). Waiting rests nobody: the needs of
##          player.needs = full keep draining on the clock.
##   inn    the interact key at the Sunken Flagon (LivingValley.legacy_key_action &"rest") asks first: by night a room
##          until first light at the inn's rate; by day the rooms are not let (one sleep a night), and the card offers
##          to wait in the common room until dusk instead.
## Time moves only through ValleyOrientation.pass_minutes (the sky with the Chronicle); sleep only through
## LivingValley.action_rest_tavern when ValleyOrientation.may_sleep. Words in data/ai/valley_weave.json `rest`.
## Per player slot (the scene's local slot); no RNG; nothing to save (the clock and the purse save themselves).

const NODE_NAME := "ValleyRest"
const MAX_WAIT_MIN := 15 * 60          # from a midwinter dusk (16:15) to the morning (07:00): who has no bed can wait out the night
const APART_MIN := 60                  # dusk and the hour the beds are let from are two waits when they lie so far apart
const MIDDAY_HOUR := 12

## Planted fault for the tests: the rule as it was, blind to an open battle.
static var planted_no_battle_rule := false
## Planted fault: dusk and first light are the clock's in every season, as they were.
static var planted_clock := false

var host: Node = null
var _card: InteractionCardPresenter = null
var _mode := ""                       # "wait" | "inn"
var card_choices: Array = []          # the choices on the card now (tests read the ids)
var last_line := ""
var last_result: Dictionary = {}


static func of(p_host: Node) -> ValleyRest:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyRest:
		return n as ValleyRest
	var r := ValleyRest.new()
	r.name = NODE_NAME
	r.host = p_host
	p_host.add_child(r)
	return r


static func word(key: String, args: Dictionary = {}) -> String:
	var w: Dictionary = (ValleyWeave.doc().get("rest", {}) as Dictionary).get("words", {}) as Dictionary
	return String(w.get(key, key)).format(args)


static func clock_text(minute: int) -> String:
	var m := posmod(minute, 1440)
	return "%02d:%02d" % [int(m / 60), m % 60]


## Minutes from `now` (an absolute minute) to the next time the hour of the day is `hour` (never 0: a full day).
static func minutes_until(now: int, hour: int) -> int:
	return minutes_to(now, hour * 60)


static func minutes_to(now: int, minute: int) -> int:
	var d := posmod(minute - posmod(now, 1440), 1440)
	return d if d > 0 else 1440


## Dusk by the sun of the day the world stands at (DayLight), to five minutes; the hour the beds are let from while no world stands.
static func dusk_minute() -> int:
	return ValleyOrientation.SLEEP_FROM_HOUR * 60 if is_nan(DayLight.today) or planted_clock else roundi(DayLight.set_h() * 12.0) * 5


## The waits the card offers at `now`: [{id, minutes, until, words (the key of its words, where not its id)}]: an hour, then the next of
## midday, dusk, the evening (when the beds are let, where dusk is another hour) and morning that is more than an hour and at most
## MAX_WAIT_MIN away, in the order they come. The morning is the clock's (WAKE_HOUR) and is called first light only when it is light then.
static func wait_options(now: int) -> Array:
	var out: Array = [{"id": "wait_hour", "minutes": 60, "until": ""}]
	var beds := ValleyOrientation.SLEEP_FROM_HOUR * 60
	var marks: Array = [["wait_midday", MIDDAY_HOUR * 60], ["wait_dusk", dusk_minute()], ["wait_dawn", ValleyOrientation.WAKE_HOUR * 60]]
	if absi(dusk_minute() - beds) > APART_MIN:
		marks.append(["wait_beds", beds])
	marks.sort_custom(func(a: Array, b: Array) -> bool: return minutes_to(now, int(a[1])) < minutes_to(now, int(b[1])))
	for mk: Array in marks:
		var d := minutes_to(now, int(mk[1]))
		if d > 60 and d <= MAX_WAIT_MIN:
			var o := {"id": String(mk[0]), "minutes": d, "until": clock_text(now + d)}
			if String(mk[0]) == "wait_dawn" and not is_nan(DayLight.today) and DayLight.rise_h() > float(ValleyOrientation.WAKE_HOUR) + 0.25 and not planted_clock:
				o["words"] = "wait_morning"
			out.append(o)
	return out


func _slot() -> int:
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _toast(text: String, only_now := false) -> void:
	last_line = text
	var hud: Variant = host.get(&"hud") if host != null else null
	if only_now and hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast_now"):
		(hud as Object).call(&"show_toast_now", text)
		return
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


## Why waiting is not possible now ("" when it is): a fight, below ground, no world.
func wait_refusal() -> String:
	if host == null or _session() == null:
		return "no_world"
	if bool(host.get("_in_dungeon")):
		return word("no_wait_below")
	return fight_refusal(host, _slot())


## The one rule for passing time and for every bed while there is fighting ("" when there is none): the slot's own fight
## (the valley's foes, the wild ones), or a battle open on the field (ValleyBattle: a war's hosts, a siege's assault),
## wherever in the valley he stands: the lines are not left to fight on through an hour nobody sees (QA on dd651c6cb).
static func fight_refusal(p_host: Node, slot: int) -> String:
	if p_host == null:
		return ""
	var vb := p_host.get_node_or_null(ValleyBattle.NODE_NAME) as ValleyBattle
	if vb != null and vb.is_active() and not planted_no_battle_rule:
		return word("no_wait_battle")
	var ce: Variant = p_host.get(&"combat_encounters")
	if ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat") and bool((ce as Object).call(&"is_player_in_combat", slot)):
		return word("no_wait_fight")
	if p_host.has_method(&"_wild_foes"):
		var wf: Variant = p_host.call(&"_wild_foes")
		if wf is Object and is_instance_valid(wf) and bool((wf as Object).call(&"is_player_in_combat", slot)):
			return word("no_wait_fight")
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if host == null or not is_inside_tree():
		return
	if not event.is_action_pressed(&"rest_wait", false, true):
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	get_viewport().set_input_as_handled()
	open_wait()


# ------------------------------------------------------------------ the cards

func card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func choice_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for c: Dictionary in card_choices:
		out.append(String(c["id"]))
	return out


## The wait card (the rest_wait key). False when waiting is refused now (a toast says why).
func open_wait() -> bool:
	var why := wait_refusal()
	if why != "":
		if why != "no_world":
			_toast(why)
		return false
	_mode = "wait"
	_present()
	return true


## The Flagon's question (the interact key on "Rest at the Tavern"): never sleeps without a click.
func ask_inn() -> bool:
	if host == null or _session() == null:
		return false
	var why := fight_refusal(host, _slot())
	if why != "":
		_toast(why)
		return false
	_mode = "inn"
	_present()
	return true


func _ensure_card() -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RestCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(host.get("hud_orchestrator"), _slot())


static var planted_paid_again := false      # tests: as it was

func card_spec() -> Dictionary:
	var now := ValleyOrientation.visible_minute(host)
	var choices: Array = []
	var facts: Array = [{"k": word("fact_time"), "v": clock_text(now)}]
	var title := ""
	var body := ""
	if _mode == "inn":
		var s := _session()
		var rate := int(s.surfaces.room_rate(&"sunken_flagon", _slot())) if s != null and s.surfaces != null else 0
		var hall := FlagonHall.of(host)
		var paid := hall != null and hall.has_rooms() and hall.has_key() and not planted_paid_again      # Marta gave him the key: LivingValley.action_rest_tavern takes nothing then
		if paid:
			rate = 0
		var purse := int(s.surfaces.coin_of(_slot())) if s != null and s.surfaces != null and s.surfaces.has_player(_slot()) else 0
		facts.append({"k": word("fact_purse"), "v": "%d" % purse})
		title = word("inn_title")
		if ValleyOrientation.may_sleep(host):
			body = word("inn_night_paid" if paid else ("inn_night" if rate > 0 else "inn_night_free"), {"rate": rate, "wake": clock_text(ValleyOrientation.WAKE_HOUR * 60)})
			# Lane X law (AUDIT_1 item 9): no quiet night while the watch holds a warrant. The card says so on the button
			# instead of offering a room action_rest_tavern would refuse (one rule, ValleyLaw.refuses_rest).
			var law := ValleyLaw.of(s) if s != null else null
			var wanted := law != null and law.refuses_rest(_slot())
			var terms := ValleyRegard.room_words(s, _slot(), "room_card") if s != null else ""   # cloud X rank: said at the door
			if terms != "":
				body += " " + terms
			choices.append({"id": "sleep", "text": word("inn_sleep" if rate > 0 else "inn_sleep_free", {"rate": rate, "wake": clock_text(ValleyOrientation.WAKE_HOUR * 60)}),
				"enabled": purse >= rate and not wanted,
				"hint": word("inn_wanted") if wanted else ("" if purse >= rate else word("inn_short", {"rate": rate, "purse": purse}))})
		else:
			body = word("inn_day", {"from": clock_text(ValleyOrientation.SLEEP_FROM_HOUR * 60), "now": clock_text(now)})
		for o: Dictionary in wait_options(now):
			if String(o["id"]) == "wait_hour" or String(o["id"]) in ["wait_dusk", "wait_beds"]:
				choices.append(_wait_choice(o, true))
		choices.append_array(_meeting_choice(now))
		var house := _house()
		if not house.is_empty():
			choices.append({"id": "house", "text": word("inn_house"), "enabled": true, "hint": word("inn_house_hint")})
	else:
		title = word("wait_title")
		body = word("wait_body")
		var roof := ValleyShelter.of(host)       # cloud WE: how he sits here in this weather, and until it has gone by
		var sky := roof.card_rows(host, now) if roof != null else {}
		if not sky.is_empty():
			body = body if String(sky["body"]) == "" else String(sky["body"])
			facts.append_array(sky["facts"])
			choices.append_array(sky["choices"])
		for o: Dictionary in wait_options(now):
			choices.append(_wait_choice(o, false))
		choices.append_array(_meeting_choice(now))
	for c: Dictionary in choices:            # a row that names a moment (dusk, a meeting, the end of the rain) keeps it: see choose
		if c.has("minutes") and String(c["id"]) != "wait_hour":
			c["till"] = now + int(c["minutes"])
	choices.append({"id": "leave", "text": word("leave"), "enabled": true})
	return {"title": title, "subtitle": "", "body": body, "facts": facts, "choices": choices}


## What the Flagon has besides its beds is on its page among the town's houses; from its own bar it is a row of this card.
func _house() -> Dictionary:
	var tl := ValleyLife.of(host).provider("townlife") as TownLife
	var b := tl.flagon(host) if tl != null else {}
	return b if not b.is_empty() and TownLife.asked_at_its_bar(host, b) else {}


func _wait_choice(o: Dictionary, inn: bool) -> Dictionary:
	var key := String(o.get("words", o["id"])) + ("_inn" if inn else "")
	return {"id": String(o["id"]), "text": word(key, {"until": String(o["until"])}), "enabled": true, "minutes": int(o["minutes"])}


## Cloud MQ (QA ROWS_5: fourteen waits of an hour for a meeting after dark): one wait until the next meeting of a great line he
## has agreed to is held, when that is within MAX_WAIT_MIN. [] when none is.
func _meeting_choice(now: int) -> Array:
	var m := ValleyStories.next_meeting_in(host)
	if m.is_empty() or int(m["minutes"]) > MAX_WAIT_MIN:
		return []
	return [{"id": "wait_meeting", "text": word("wait_meeting", {"who": String(m["who"]), "until": clock_text(now + int(m["minutes"]))}), "enabled": true, "minutes": int(m["minutes"])}]


func _present() -> void:
	_ensure_card()
	var spec := card_spec()
	card_choices = spec["choices"]
	_card.present(spec)
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	last_result = choose(id)
	if card_open():
		_card.dismiss()
	if id == "house":                      # the other page comes up when this one is down
		var b := _house()
		if not b.is_empty():
			(ValleyLife.of(host).provider("townlife") as TownLife).open_card(host, b)


## Carries out choice `id` of the card now (the card's buttons call this).
func choose(id: String) -> Dictionary:
	if id == "leave" or id == "" or id == "house":
		return {"ok": true, "id": id if id != "" else "leave"}
	if id == "sleep":
		if _mode != "inn" or not ValleyOrientation.may_sleep(host):
			return {"ok": false, "error": "not_night"}
		var why := fight_refusal(host, _slot())     # the card may have stood open when the fighting began
		if why != "":
			_toast(why)
			return {"ok": false, "error": why}
		var r: Variant = host.call(&"action_rest_tavern") if host.has_method(&"action_rest_tavern") else {}
		return {"ok": r is Dictionary and bool((r as Dictionary).get("ok", true)), "id": "sleep"}
	if id == "shelter_fire" and ValleyShelter.of(host) != null:
		return ValleyShelter.of(host).make_fire(host)
	for c: Dictionary in card_choices:
		if String(c["id"]) == id and c.has("minutes"):
			# The sky goes on while the card stands open: "until dusk" is dusk, not dusk and as long as he looked at the card.
			return wait(maxi(1, int(c["till"]) - ValleyOrientation.visible_minute(host)) if c.has("till") else int(c["minutes"]))
	return {"ok": false, "error": "unknown_choice"}


## Waits `minutes` (at most MAX_WAIT_MIN) where the player stands. The needs keep draining; nobody rests.
func wait(minutes: int) -> Dictionary:
	var why := wait_refusal()
	if why != "":
		_toast(why)
		return {"ok": false, "error": why}
	var m := clampi(minutes, 0, MAX_WAIT_MIN)
	if _mode != "inn":
		var broken := ValleyWaking.of(host).break_wait(_slot(), m)     # lane N waking: a night waited out in the open
		if broken.has("ok"):
			broken["id"] = "wait"
			return broken
		m -= int(broken.get("passed", 0))
	var roof := ValleyShelter.of(host) if _mode != "inn" else null      # cloud WE: what these hours do to him and his horse
	var before := roof.before_hours(host, m) if roof != null else {}
	var res := ValleyOrientation.pass_then(host, m, ValleyOrientation.WAIT_TITLE, ValleyOrientation.WAIT_LINE, func() -> void:
		_waited(minutes)
		if roof != null:
			roof.after_hours(host, before))
	res["id"] = "wait"
	return res


## Waits `minutes` under somebody's roof in any town (ValleyTownHouse): the Flagon's common room, wherever it stands.
func wait_indoors(minutes: int) -> Dictionary:
	_mode = "inn"
	return wait(minutes)


func _waited(m: int) -> void:
	var now := ValleyOrientation.visible_minute(host)
	_toast(word("waited", {"h": m / 60, "m": m % 60, "now": clock_text(now)}) if m % 60 != 0 else word("waited_h", {"h": m / 60, "now": clock_text(now)}), true)
	var hud: Variant = host.get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"refresh") and host.has_method(&"current_camera_label"):
		(hud as Object).call(&"refresh", _session(), host.get(&"world"), host.call(&"current_camera_label"), bool(host.get("_in_dungeon")))


func _on_dismissed() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
