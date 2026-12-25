class_name ValleyFactionHall
extends RefCounted
## B2 cloud X factions: the realm's hall in the walked town, a ValleyLife provider ("factions") on the interact key.
## The hall stands at one of the town's own doors (data/progression/faction_hall.json hall.door, a ValleyWorld.doors
## name), marked by the realm's banner. Its card (the shared interaction card):
##   ask to join / be raised   ValleyCouncil.ask_rank: requirements in the hint, refusals with the reason, an oath, dues
##   put a motion              ValleyCouncil.propose (an Elder's); the motions with a real effect in town
##   speak to a councillor     ValleyCouncil.lobby (Sworn and up), once a councillor a motion
##   cast your vote            ValleyCouncil.vote (a Councillor's)
##   the members' rooms        ValleyCouncil.door_check: shut with the reason below rank / standing / in ill name;
##                             inside, a free bunk until morning, sleep until the council sits, the council's records
## On the frame (on_valley_tick): the council is bound to the living clock (it sits there, weekly), the effects are
## pushed into the town, and each new outcome is cried in town (a toast; the notice board carries the proclamation).
## Per player slot: the valley's local_slot. No singletons; no RNG.

const NAME := "factions"
const CARD_NODE := "FactionHallCard"
const PROPS_NODE := "FactionHallBanner"

var lv: Node = null
var _card: InteractionCardPresenter = null
var _card_kind := ""                 # hall | motion | lobby | vote | room
var _notice: Dictionary = {}
var _seen_seq := -1
var last_crier := ""                 # the last outcome cried in town (tests and the PC's photo list read it)
var last_result: Dictionary = {}     # the last choice's result
var _props_built := false


func _slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q74()
	ValleyLife.QE("valley_faction_hall._slot", _qt)
	return _qr


func _slot_q74() -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


func _session() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q74()
	ValleyLife.QE("valley_faction_hall._session", _qt)
	return _qr


func _session_q74() -> Object:
	return lv.get(&"session") as Object if lv != null else null


func council() -> ValleyCouncil:
	var _qt := ValleyLife.QB()
	var _qr: ValleyCouncil = council_q74()
	ValleyLife.QE("valley_faction_hall.council", _qt)
	return _qr


func council_q74() -> ValleyCouncil:
	var s := _session()
	return ValleyCouncil.of(s) if s != null else null


static func W(key: String, args: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = W_q74(key, args)
	ValleyLife.QE("valley_faction_hall.W", _qt)
	return _qr


static func W_q74(key: String, args: Dictionary = {}) -> String:
	return ValleyCouncil.word(key, args)


## Where the hall's door stands (Vector3.INF when the valley has no such door).
func hall_pos(v: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = hall_pos_q74(v)
	ValleyLife.QE("valley_faction_hall.hall_pos", _qt)
	return _qr


func hall_pos_q74(v: Node) -> Vector3:
	var world: Variant = v.get(&"world") if v != null else null
	if world == null:
		return Vector3.INF
	var want := String((ValleyCouncil.data().get("hall", {}) as Dictionary).get("door", ""))
	for d: Variant in (world as Object).get(&"doors"):
		if d is Dictionary and String((d as Dictionary).get("name", "")) == want:
			return (d as Dictionary)["pos"]
	return Vector3.INF


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(v: Node, _pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q74(v, _pos, _fwd)
	ValleyLife.QE("valley_faction_hall.interact_candidates", _qt)
	return _qr


func interact_candidates_q74(v: Node, _pos: Vector3, _fwd: Vector3) -> Array:
	lv = v
	var at := hall_pos(v)
	if at == Vector3.INF or council() == null or AwayTown.is_away(v):   # cloud Y: the hall stands in the home town
		return []
	var reach := float((ValleyCouncil.data().get("hall", {}) as Dictionary).get("reach_m", 2.6))
	return [{"id": "faction_hall", "pos": at, "reach": reach, "fixed": true}]


func interact_prompt(v: Node, _t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q74(v, _t)
	ValleyLife.QE("valley_faction_hall.interact_prompt", _qt)
	return _qr


func interact_prompt_q74(v: Node, _t: Dictionary) -> String:
	lv = v
	var c := council()
	var fid := c.home(_slot()) if c != null else ""
	var words := "[@interact] %s" % W("title", {"realm": c.realm_name(fid) if c != null else ""})
	return words + W("prompt_sits") if TownCouncilHall.state_of(v) == "sitting" else words


func use_interact_target(v: Node, _t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q74(v, _t)
	ValleyLife.QE("valley_faction_hall.use_interact_target", _qt)
	return _qr


func use_interact_target_q74(v: Node, _t: Dictionary) -> bool:
	lv = v
	if council() == null:
		return false
	_notice = {}
	open_hall()
	return true


func on_valley_tick(v: Node, _dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q74(v, _dt)
	ValleyLife.QE("valley_faction_hall.on_valley_tick", _qt)


func on_valley_tick_q74(v: Node, _dt: float) -> void:
	lv = v
	var c := council()
	if c == null:
		return
	if not c.is_clock_bound():
		c.bind_clock(v.get(&"living_clock") as Object)
	c.apply_effects()
	var rv := c.rank_verbs()
	if rv != null:
		rv.regard_row(_slot())          # cloud X rank: what the town knows of him begins with the rank he comes with
	var w := v.get(&"world") as ValleyWorld
	if w != null and not w.ground_is_another.is_connected(_on_ground):
		w.ground_is_another.connect(_on_ground)
	if not _props_built:
		_build_banner(v)
	if _seen_seq < 0 or c.outcome_seq < _seen_seq:
		_seen_seq = c.outcome_seq
	for o: Variant in c.outcomes:
		var od: Dictionary = o
		if int(od.get("seq", 0)) > _seen_seq:
			_seen_seq = int(od["seq"])
			last_crier = String(od.get("text", ""))
			_toast(last_crier)


# ------------------------------------------------------------------ the card

func _ensure_card() -> void:
	var _qt := ValleyLife.QB()
	_ensure_card_q74()
	ValleyLife.QE("valley_faction_hall._ensure_card", _qt)


func _ensure_card_q74() -> void:
	var orch: Object = lv.get(&"hud_orchestrator") as Object
	if _card == null or not is_instance_valid(_card):
		_card = lv.get_node_or_null(CARD_NODE) as InteractionCardPresenter
	if _card == null:
		_card = InteractionCardPresenter.new()
		_card.name = CARD_NODE
		lv.add_child(_card)
	if not _card.choice_selected.is_connected(_on_choice):
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(orch, _slot())


func _on_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q74()
	ValleyLife.QE("valley_faction_hall._on_dismissed", _qt)


func _on_dismissed_q74() -> void:
	_card_kind = ""
	if lv != null and lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q74()
	ValleyLife.QE("valley_faction_hall.close_card", _qt)


func close_card_q74() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_card_kind = ""


func is_card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_card_open_q74()
	ValleyLife.QE("valley_faction_hall.is_card_open", _qt)
	return _qr


func is_card_open_q74() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _present(spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_q74(spec)
	ValleyLife.QE("valley_faction_hall._present", _qt)
	return _qr


func _present_q74(spec: Dictionary) -> Dictionary:
	_ensure_card()
	spec["notice"] = _notice
	spec["show_hints"] = true
	spec["realm_material"] = "manuscript"
	var r := _card.present(spec)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)
	return r


func _toast(text: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q74(text)
	ValleyLife.QE("valley_faction_hall._toast", _qt)


func _toast_q74(text: String) -> void:
	if text == "" or lv == null:
		return
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


func _say(title: String, text: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q74(title, text)
	ValleyLife.QE("valley_faction_hall._say", _qt)


func _say_q74(title: String, text: String) -> void:
	_notice = {"title": title, "text": text} if text != "" else {}
	if text != "":
		_toast(text)


func open_hall() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_hall_q74()
	ValleyLife.QE("valley_faction_hall.open_hall", _qt)
	return _qr


func open_hall_q74() -> Dictionary:
	var c := council()
	var slot := _slot()
	var fid := c.home(slot)
	var fl := c.ledger()
	var realm := c.realm_name(fid)
	_card_kind = "hall"
	if fid == "" or fl == null or not fl.has_slot(slot):
		return _present({"title": W("title", {"realm": realm}), "subtitle": W("subtitle", {"place": c.place_name()}),
			"body": W("body_no_realm"), "choices": [{"id": "leave", "text": W("leave"), "enabled": true}]})
	var r := fl.get_faction_rep(slot, fid)
	var ridx := int(r.get("rank_index", 0))
	var facts: Array = [{"k": W("fact_you"), "v": W("fact_you_v", {"rank": ValleyCouncil.rank_label(ridx), "standing": int(r.get("standing", 0)),
		"trust": int(r.get("trust", 0)), "infamy": int(r.get("infamy", 0)), "realm": realm})}]
	var choices: Array = []
	if ridx + 1 < FactionLedger.RANK_LADDER.size():
		var nx: Dictionary = FactionLedger.RANK_LADDER[ridx + 1]
		var req := {"rank": String(nx["label"]), "standing": int(nx["min_standing"]), "trust": int(nx["min_trust"]),
			"deeds": int(nx["min_deeds"]), "dues": ValleyCouncil.dues_for(ridx + 1), "realm": realm}
		facts.append({"k": W("fact_next"), "v": W("fact_next_v", req)})
		choices.append(_row("rank", W("join" if ridx == 0 else "promote", req), W("join_hint" if ridx == 0 else "promote_hint", req), c.rank_check(slot)))
	else:
		choices.append({"id": "rank", "text": W("promote_max", {"realm": realm}), "hint": "", "enabled": false})
	facts.append({"k": W("fact_council"), "v": W("fact_council_v", {"when": c.sits_when()})})
	var open := c.open_motions(fid)
	for m: Dictionary in open:
		facts.append({"k": W("fact_motion"), "v": W("fact_motion_v", {"title": String(m.get("title", "")),
			"sponsor": c.sponsor_of(m, slot)})})
	for line: String in c.effect_lines(fid):
		facts.append({"k": W("fact_policy"), "v": line})
	var elder := ValleyCouncil.rank_label(int((FactionLedger.RANK_VERBS["sponsor_decree"] as Dictionary)["min_rank"]))
	var sworn := ValleyCouncil.rank_label(int((FactionLedger.RANK_VERBS["petition_council"] as Dictionary)["min_rank"]))
	choices.append(_row("motion", W("motion"), W("motion_hint", {"rank": elder, "when": c.sits_when()}), c.any_motion_refusal(slot)))
	choices.append(_row("lobby", W("lobby"), W("lobby_hint", {"rank": sworn}), c.lobby_refusal(slot, String(open[0]["motion_id"])) if not open.is_empty()
		else {"ok": false, "text": W("lobby_none")}))
	if not open.is_empty() and ridx >= int((FactionLedger.RANK_VERBS["cast_council_vote"] as Dictionary)["min_rank"]):
		choices.append(_row("vote", W("vote", {"title": String(open[0].get("title", ""))}), W("vote_hint"), c.vote_refusal(slot, String(open[0]["motion_id"]))))
	choices.append(_row("door", W("door"), W("door_hint_open"), c.door_check(slot)))
	if ridx > 0:          # cloud X rank: the realm's bread for its own, once a day (page K's requisition, made real)
		choices.append(_row("rations", W("rations"), W("rations_hint"), c.rank_verbs().refusal(slot, "draw_rations")))
	if not TownCouncilHall.is_inside(lv):
		choices.push_front(TownCouncilHall.way_in(lv))
	choices.append({"id": "leave", "text": W("leave"), "enabled": true})
	var rg := ValleyRegard.of(_session(), slot)
	var body := String({"ruler": "body_ruler", "fallen": "body_fallen", "wanted": "body_wanted"}.get(rg, "body_member" if ridx > 0 else ("body_served" if int(r.get("standing", 0)) > 0 else "body_outsider")))
	return _present({"title": W("title", {"realm": realm}), "subtitle": W("subtitle", {"place": c.place_name()}),
		"body": W(body, {"standing": int(r.get("standing", 0)), "need": RankPrivileges.rank_min_standing(ridx), "rank": ValleyCouncil.rank_label(ridx), "realm": realm}),
		"facts": facts, "choices": choices})


## A choice of the hall: shut, with the hall's own refusal under it, when `check` (what the deed itself asks: {} or
## {ok true} for yes, else {ok false, text or reason_text}) says no (S12).
static func _row(id: String, text: String, hint: String, check: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _row_q74(id, text, hint, check)
	ValleyLife.QE("valley_faction_hall._row", _qt)
	return _qr


static func _row_q74(id: String, text: String, hint: String, check: Dictionary) -> Dictionary:
	var ok := bool(check.get("ok", check.is_empty()))
	return {"id": id, "text": text, "hint": hint if ok else String(check.get("text", check.get("reason_text", ""))), "enabled": ok}


func _open_motions_card() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _open_motions_card_q74()
	ValleyLife.QE("valley_faction_hall._open_motions_card", _qt)
	return _qr


func _open_motions_card_q74() -> Dictionary:
	var c := council()
	var fid := c.home(_slot())
	_card_kind = "motion"
	var choices: Array = []
	for k: String in ValleyCouncil.wired_motions():
		var md: Dictionary = FactionLedger.MOTION_CATALOG[k]
		choices.append(_row("motion:" + k, W("motion_choice", {"title": String(md["title"])}), c.motion_summary(k), c.propose_refusal(_slot(), k)))
	choices.append({"id": "back", "text": W("leave"), "enabled": true})
	return _present({"title": W("motion_pick_title"), "subtitle": W("title", {"realm": c.realm_name(fid)}),
		"body": W("motion_pick_body", {"realm": c.realm_name(fid)}), "choices": choices})


func _open_lobby_card() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _open_lobby_card_q74()
	ValleyLife.QE("valley_faction_hall._open_lobby_card", _qt)
	return _qr


func _open_lobby_card_q74() -> Dictionary:
	var c := council()
	var slot := _slot()
	var fid := c.home(slot)
	var open := c.open_motions(fid)
	if open.is_empty():
		_say("", W("lobby_none"))
		return open_hall()
	var n_c := ((c.ledger().factions[fid] as Dictionary).get("councillors", []) as Array).size()
	var m: Dictionary = open[0]
	for om: Dictionary in open:   # the first motion the slot has not yet lobbied every councillor on
		if c.lobbied(slot, String(om["motion_id"])).size() < n_c:
			m = om
			break
	var mid := String(m["motion_id"])
	var done := c.lobbied(slot, mid)
	_card_kind = "lobby"
	var choices: Array = []
	for cd_v: Variant in (c.ledger().factions[fid] as Dictionary).get("councillors", []):
		var cd: Dictionary = cd_v
		var cid := int(cd.get("id", 0))
		choices.append({"id": "lobby:%s:%d" % [mid, cid], "text": W("lobby_choice", {"name": String(cd.get("name", "")),
			"role": String(cd.get("role", "")).capitalize()}), "hint": "", "enabled": not done.has(cid)})
	choices.append({"id": "back", "text": W("leave"), "enabled": true})
	return _present({"title": W("lobby_pick_title", {"realm": c.realm_name(fid)}), "subtitle": c.place_name(),
		"body": W("lobby_pick_body", {"title": String(m.get("title", ""))}), "choices": choices})


func _open_vote_card() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _open_vote_card_q74()
	ValleyLife.QE("valley_faction_hall._open_vote_card", _qt)
	return _qr


func _open_vote_card_q74() -> Dictionary:
	var c := council()
	var open := c.open_motions(c.home(_slot()))
	if open.is_empty():
		return open_hall()
	_card_kind = "vote"
	var mid := String(open[0]["motion_id"])
	return _present({"title": W("vote", {"title": String(open[0].get("title", ""))}), "subtitle": c.place_name(), "body": W("vote_hint"),
		"choices": [{"id": "vote:%s:aye" % mid, "text": W("vote_aye"), "enabled": true},
			{"id": "vote:%s:nay" % mid, "text": W("vote_nay"), "enabled": true},
			{"id": "back", "text": W("leave"), "enabled": true}]})


func _open_room() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _open_room_q74()
	ValleyLife.QE("valley_faction_hall._open_room", _qt)
	return _qr


func _open_room_q74() -> Dictionary:
	var c := council()
	_card_kind = "room"
	var days := c.sits_in_days()
	return _present({"title": W("room_title"), "subtitle": W("title", {"realm": c.realm_name(c.home(_slot()))}), "body": W("room_body"),
		"choices": [{"id": "sleep", "text": W("room_sleep"), "hint": W("room_sleep_hint"), "enabled": true},
			{"id": "wait", "text": W("room_wait"), "hint": W("room_wait_hint", {"days": days}), "enabled": true},
			{"id": "records", "text": W("room_records"), "hint": "", "enabled": true},
			{"id": "back", "text": W("leave"), "enabled": true}]})


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q74(id)
	ValleyLife.QE("valley_faction_hall._on_choice", _qt)


func _on_choice_q74(id: String) -> void:
	var c := council()
	var slot := _slot()
	if c == null:
		close_card()
		return
	if id == "leave":
		close_card()
		return
	if id == "back":
		open_hall()
		return
	if id == TownCouncilHall.WAY_IN:
		close_card()
		TownCouncilHall.step(lv, true)
		return
	match id:
		"rank":
			last_result = c.ask_rank(slot)
			_say(W("title", {"realm": c.realm_name(c.home(slot))}), String(last_result.get("text", "")) +
				((" " + String(last_result.get("oath", ""))) if String(last_result.get("oath", "")) != "" else ""))
			open_hall()
			return
		"motion":
			last_result = c.any_motion_refusal(slot)
			if not last_result.is_empty():
				_say("", String(last_result.get("text", "")))
				open_hall()
				return
			_open_motions_card()
			return
		"lobby":
			_open_lobby_card()
			return
		"vote":
			_open_vote_card()
			return
		"rations":
			last_result = c.rank_verbs().perform("draw_rations", slot)
			_say("", String(last_result.get("detail", last_result.get("reason_text", ""))))
			open_hall()
			return
		"door":
			last_result = c.door_check(slot)
			if not bool(last_result.get("ok", false)):
				_say("", String(last_result.get("text", "")))
				open_hall()
				return
			_notice = {}
			_open_room()
			return
		"sleep":
			last_result = sleep_until(_next_morning_tick(), func() -> void:
				_say(W("room_title"), W("slept"))
				_open_room())
			return
		"wait":
			last_result = sleep_until(_sitting_morning_tick(), func() -> void:
				_say(W("room_title"), W("waited") + (" " + last_crier if last_crier != "" else ""))
				_open_room())
			return
		"records":
			var lines: PackedStringArray = []
			for o: Variant in c.outcomes:
				lines.append(String((o as Dictionary).get("text", "")))
			_say(W("room_records"), "\n".join(lines.slice(maxi(0, lines.size() - 3))) if not lines.is_empty() else W("room_records_none"))
			_open_room()
			return
	if id.begins_with("motion:"):
		last_result = c.propose(slot, id.trim_prefix("motion:"))
		_say("", String(last_result.get("text", "")))
		open_hall()
	elif id.begins_with("lobby:"):
		var parts := id.split(":")
		last_result = c.lobby(slot, parts[1], String(parts[2]).to_int())
		_say("", String(last_result.get("text", "")))
		_open_lobby_card()
	elif id.begins_with("vote:"):
		var vp := id.split(":")
		last_result = c.vote(slot, vp[1], vp[2])
		_say("", String(last_result.get("text", "")))
		open_hall()


# ------------------------------------------------------------------ sleeping in the members' rooms

func _wake_minute() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _wake_minute_q74()
	ValleyLife.QE("valley_faction_hall._wake_minute", _qt)
	return _qr


func _wake_minute_q74() -> int:
	return ValleyOrientation.WAKE_HOUR * 60


func _next_morning_tick() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _next_morning_tick_q74()
	ValleyLife.QE("valley_faction_hall._next_morning_tick", _qt)
	return _qr


func _next_morning_tick_q74() -> int:
	var t := council().now_tick()
	var target := t - posmod(t, 1440) + _wake_minute()
	if target <= t:
		target += 1440
	return target


## First light on the day the council next sits.
func _sitting_morning_tick() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _sitting_morning_tick_q74()
	ValleyLife.QE("valley_faction_hall._sitting_morning_tick", _qt)
	return _qr


func _sitting_morning_tick_q74() -> int:
	var c := council()
	var day := c.today() + c.sits_in_days()
	return day * 1440 + _wake_minute()


## Runs the living clock on to `target` (the sky follows), as a night's rest does (ValleyOrientation.pass_then), then
## calls `then`: at once, or when the hours have passed behind the card.
func sleep_until(target: int, then := Callable()) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = sleep_until_q74(target, then)
	ValleyLife.QE("valley_faction_hall.sleep_until", _qt)
	return _qr


func sleep_until_q74(target: int, then := Callable()) -> Dictionary:
	var minutes := target - ValleyOrientation.visible_minute(lv)
	if minutes <= 0:
		if then.is_valid():
			then.call()
		return {"ok": true, "advanced_min": 0}
	return ValleyOrientation.pass_then(lv, minutes, ValleyOrientation.SLEEP_TITLE, ValleyOrientation.SLEEP_LINE, _slept.bind(then))


func _slept(then: Callable) -> void:
	var _qt := ValleyLife.QB()
	_slept_q74(then)
	ValleyLife.QE("valley_faction_hall._slept", _qt)


func _slept_q74(then: Callable) -> void:
	var s := _session()
	if s.has_method(&"flush_p5_day"):
		s.call(&"flush_p5_day")
	on_valley_tick(lv, 0.0)
	if then.is_valid():
		then.call()


# ------------------------------------------------------------------ the banner at the door

## The door stands on another ground (ValleyWorld.ground_is_another): the banner is set there again.
func _on_ground() -> void:
	var _qt := ValleyLife.QB()
	_on_ground_q74()
	ValleyLife.QE("valley_faction_hall._on_ground", _qt)


func _on_ground_q74() -> void:
	var old := lv.get_node_or_null(PROPS_NODE) if lv != null and is_instance_valid(lv) else null
	if old != null:
		lv.remove_child(old)
		old.queue_free()
	_props_built = false


func _build_banner(v: Node) -> void:
	var _qt := ValleyLife.QB()
	_build_banner_q74(v)
	ValleyLife.QE("valley_faction_hall._build_banner", _qt)


func _build_banner_q74(v: Node) -> void:
	_props_built = true
	var at := hall_pos(v)
	if at == Vector3.INF or v.get_node_or_null(PROPS_NODE) != null:
		return
	var out_dir := Vector3.FORWARD
	var want := String((ValleyCouncil.data().get("hall", {}) as Dictionary).get("door", ""))
	var world: Object = v.get(&"world") as Object
	var ls: Object = world.get(&"landscape") as Object if world != null else null
	if ls != null:
		for b: Variant in ls.get(&"building_records"):
			if b is Dictionary and String((b as Dictionary).get("name", "")) == want:
				var cen: Vector3 = (b as Dictionary)["pos"]
				var d := Vector3(at.x - cen.x, 0.0, at.z - cen.z)
				if d.length() > 0.01:
					out_dir = d.normalized()
	var side := out_dir.cross(Vector3.UP).normalized()
	var root := Node3D.new()
	root.name = PROPS_NODE
	v.add_child(root)
	var pole := AiVoxelModels.make("banner_blue", true)      # the realm's colours by the door, facing whoever comes
	if pole != null:
		root.add_child(pole)
		pole.global_position = StandIns.low_ground(world, at + out_dir * 0.55 + side * 2.5)
		pole.scale = Vector3.ONE * 0.72                          # by the door, not over the front of the house
		pole.rotation.y = atan2(out_dir.x, out_dir.z)
