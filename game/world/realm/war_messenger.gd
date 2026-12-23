class_name WarMessenger
extends Node
## The messenger who finds the lord (cloud U, the lead's slice plan 2026-12-22): a battle the ruler was not in is told
## to him by a man from the host, on foot, before the notice board has it.
##
##   SENT     ValleyWarCampaign.send_word: the words, and the hour. Until he is heard the screen only says that a runner is
##            on the road.
##   COMING   a body on the road in (the wayfarers' stone side, SPAWN_M from the player and not in view), running round the
##            houses (TownNav) to wherever the lord is; he follows a lord who walks on, and waits outside a door.
##   HEARD    the interact key within REACH_M: a card with what he saw, and what to do for him: bread and a tip, or the road
##            back. Then he goes, walking, until out of sight.
##   LATE     not heard within LATE_MIN of the valley's time: he leaves his word at the board, and the notice says so.
## Nothing here changes the war; the envoys' cards wait for him (holds_terms) for at most HOLD_S of play.
## SAVE       the word and its hour ride in WarCampaignLog (`word`); his body is not saved: after a load he sets out again.
## MULTIPLAYER_READY: one word a slot; the body is the local slot's. No draws.

const NODE_NAME := "WarMessenger"
const SPAWN_M := 46.0
const RUN_MPS := 3.3
const WALK_MPS := 1.4
const STOP_M := 1.9
const REACH_M := 3.0
const LATE_MIN := 180
const HOLD_S := 75.0
const REPATH_S := 1.5
const TIP_CP := 10
static var planted_two := false     # tests only (test_valley_matters VM16): nobody waits for the other, as before

var campaign: ValleyWarCampaign = null
var state := ""                     # "" | coming | here | leaving
var pos := Vector3.ZERO
var yaw := 0.0
var last_prompt := ""
var _t := 0.0                       # seconds since he set out
var _path: PackedVector2Array = PackedVector2Array()
var _path_t := 0.0
var _view: RoadLifeView = null
var _card: InteractionCardPresenter = null
var _prompt_owned := false
var _id := 0


static func make(c: ValleyWarCampaign) -> WarMessenger:
	var m := WarMessenger.new()
	m.name = NODE_NAME
	m.campaign = c
	c.add_child(m)
	return m


func _host() -> Node:
	return campaign.host


func _word(slot: int) -> Dictionary:
	return campaign.slot_state(slot).get("word", {})


func _leader() -> Node3D:
	var a: Variant = _host().get(&"player_actor") if _host() != null else null
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


## Terms wait while he is on his way or stands before the lord unheard.
func holds_terms(slot: int) -> bool:
	return not _word(slot).is_empty() and _t < HOLD_S


## A word from the war is waiting or being told: nobody of the town runs up to him then (ValleyMatters). One messenger at a
## time, and the war's goes first; a runner of the town who is on his way already finishes, and the host's man waits for him.
static func afoot(p_host: Node, slot: int) -> bool:
	if planted_two:
		return false
	var n := p_host.get_node_or_null(ValleyWarCampaign.NODE_NAME) as ValleyWarCampaign
	if n == null:
		return false
	return not (n.slot_state(slot).get("word", {}) as Dictionary).is_empty() or (n.messenger != null and n.messenger.is_card_open())


func send(slot: int, text: String) -> void:
	campaign.slot_state(slot)["word"] = {"text": text, "since": campaign._now()}
	if slot == campaign.local_slot():
		state = ""
		_t = 0.0


func frame(dt: float) -> void:
	var slot := campaign.local_slot()
	var w := _word(slot)
	if w.is_empty():
		if state == "coming" or state == "here":
			state = "leaving"
	elif campaign._now() - int(w.get("since", 0)) >= LATE_MIN:
		_leave_word(slot, String(w.text))
	elif (state == "" or state == "leaving") and not ValleyMatters.runner_out(_host()):
		_set_out()
	if state != "" and not campaign.away_below():
		_walk(dt)
	_draw(dt)
	_sync_prompt()


## He comes into being where the road enters the town, out of the lord's sight.
func _set_out() -> void:
	var a := _leader()
	if a == null:
		return
	var me := a.global_position
	var fwd := Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y))
	var best := Vector3.INF
	var best_s := INF
	for i in 16:
		var ang := TAU * float(i) / 16.0
		var p := me + Vector3(sin(ang), 0.0, cos(ang)) * SPAWN_M
		if WalkRound.nav().box_index_at(Vector2(p.x, p.z)) >= 0 or not _stands(p):
			continue
		var road := _road_in()
		var s := Vector2(p.x - road.x, p.z - road.z).length() + (60.0 if (p - me).normalized().dot(fwd) > 0.2 else 0.0)
		if s < best_s:
			best_s = s
			best = p
	if best == Vector3.INF:
		return
	pos = _on_ground(best)
	yaw = atan2(me.x - pos.x, me.z - pos.z)
	state = "coming"
	_t = 0.0
	_path_t = 0.0
	_id += 1
	campaign._caption(ValleyWarCampaign.words("messenger.coming"))


func _road_in() -> Vector3:
	var stone: Variant = ValleyWaystoneStones.stone_of(_host(), ValleyRoadTravel.TRAVEL_WAYSTONE)
	return stone if stone is Vector3 else Vector3.ZERO


func _stands(p: Vector3) -> bool:
	var w: Variant = _host().get(&"world")
	if w == null or not is_instance_valid(w):
		return true
	if (w as Object).has_method(&"river_edge_at") and float((w as Object).call(&"river_edge_at", p.x, p.z)) < 1.5:
		return false
	return not (w as Object).has_method(&"is_walkable") or bool((w as Object).call(&"is_walkable", _on_ground(p)))


func _on_ground(p: Vector3) -> Vector3:
	var w: Variant = _host().get(&"world")
	var y := float((w as Object).call(&"ground_y_at", p.x, p.z)) if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at") else p.y
	return Vector3(p.x, y, p.z)


func _walk(dt: float) -> void:
	var a := _leader()
	if a == null:
		return
	_t += dt
	_path_t -= dt
	var goal := a.global_position
	if state == "leaving":
		goal = _road_in()
		if pos.distance_to(goal) < 2.0 or pos.distance_to(a.global_position) > 90.0:
			state = ""
			return
	var d := Vector2(goal.x - pos.x, goal.z - pos.z).length()
	if state != "leaving" and d <= STOP_M:
		if state != "here":
			state = "here"
			campaign._caption(ValleyWarCampaign.words("messenger.here"))
		yaw = lerp_angle(yaw, atan2(goal.x - pos.x, goal.z - pos.z), minf(1.0, dt * 8.0))
		return
	if state == "here":
		if d <= REACH_M:
			return
		state = "coming"
		_path_t = 0.0
	if _path_t <= 0.0 or _path.is_empty():
		_path = WalkRound.nav().find_path(Vector2(pos.x, pos.z), Vector2(goal.x, goal.z))
		_path_t = REPATH_S
	var here := Vector2(pos.x, pos.z)
	while _path.size() > 1 and here.distance_to(_path[0]) < 0.6:
		_path.remove_at(0)
	if _path.is_empty():
		return
	var to := _path[0] - here
	var speed := WALK_MPS if state == "leaving" or d < 5.0 else RUN_MPS
	var step := to.limit_length(speed * dt)
	yaw = lerp_angle(yaw, atan2(to.x, to.y), minf(1.0, dt * 8.0))
	pos = _on_ground(Vector3(pos.x + step.x, pos.y, pos.z + step.y))


## His body: one party of one, by the road's own view (a gait, a lantern at night, no popping in view).
func _draw(dt: float) -> void:
	if not StandIns.shown():
		return
	if _view == null or not is_instance_valid(_view):
		if state == "":
			return
		var ad: Variant = _host().get(&"ai_director")
		if not (ad is AiDirector) or not is_instance_valid(ad) or (ad as AiDirector).rigs == null:
			return
		_view = RoadLifeView.new()
		(ad as AiDirector).add_child(_view)
		var w: Variant = _host().get(&"world")
		_view.setup((ad as AiDirector).rigs, {"world_seed": (ad as AiDirector).world_seed, "culture": String(w.get(&"culture_id")) if w != null else "hearthfolk",
			"npc_mat": w.get(&"_npc_mat") if w != null else null, "npc_glow": w.get(&"_npc_glow") if w != null else null,
			"ground": func(x: float, z: float) -> float: return _on_ground(Vector3(x, 0.0, z)).y})
	var a := _leader()
	var eye := a.global_position if a != null else pos
	var fwd := Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y)) if a != null else Vector3.FORWARD
	var hour := (campaign._now() / 60) % 24
	var rows: Array = [] if state == "" else [{"sid": "messenger%d" % _id, "id": 90000 + _id, "kind": "courier", "role": "guard", "people": 1, "pos": pos, "yaw": yaw,
		"state": "halt" if state == "here" else "moving", "speed_mps": WALK_MPS if state == "leaving" else RUN_MPS, "night": hour < 6 or hour >= 19, "lantern": true}]
	_view.update(dt, rows, eye, fwd)


func _exit_tree() -> void:
	if _view != null and is_instance_valid(_view):
		_view.queue_free()


# ------------------------------------------------------------------ hearing him

func _near() -> bool:
	var a := _leader()
	if a == null or not (state == "here" or state == "coming") or _word(campaign.local_slot()).is_empty():
		return false
	var d := Vector2(a.global_position.x - pos.x, a.global_position.z - pos.z).length()
	return d <= REACH_M and not ValleyKeyGate.yields(_host(), d)


func is_card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _sync_prompt() -> void:
	var txt := "[@interact] %s" % ValleyWarCampaign.words("messenger.prompt") if _near() and not is_card_open() else ""
	_prompt_owned = ValleyKeyGate.put_words(_host(), txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _unhandled_input(event: InputEvent) -> void:
	if campaign == null or _host() == null or not is_inside_tree():
		return
	if _host().has_method(&"_is_any_modal_open") and bool(_host().call(&"_is_any_modal_open")):
		return
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and _near():
		hear()
		get_viewport().set_input_as_handled()


func hear() -> void:
	var slot := campaign.local_slot()
	var w := _word(slot)
	if w.is_empty():
		return
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "MessengerCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(_host().get(&"hud_orchestrator"), slot)
	var s := campaign._session()
	var purse := int(s.surfaces.coin_of(slot)) if s.surfaces.has_player(slot) else 0
	_card.present({"title": ValleyWarCampaign.words("messenger.title"), "subtitle": "", "body": ValleyWarCampaign.words("messenger.body") % String(w.text), "facts": [],
		"choices": [{"id": "messenger_tip", "text": ValleyWarCampaign.words("messenger.tip") % TIP_CP, "hint": ValleyWarCampaign.words("messenger.tip_hint"), "enabled": purse >= TIP_CP},
			{"id": "messenger_go", "text": ValleyWarCampaign.words("messenger.go"), "hint": "", "enabled": true}],
		"show_hints": true, "realm_material": ValleyWarCampaign.words("card_material")})
	if _host().has_method(&"sync_modal_input_state"):
		_host().call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var slot := campaign.local_slot()
	if id == "messenger_tip":
		var s := campaign._session()
		s.surfaces.credit_coin(slot, -TIP_CP)
		if s.purse != null:
			s.purse.reconcile(slot)
		if s.deeds != null:
			s.deeds.reconcile_purse(slot)
			s.deeds.call(&"record", slot, &"Gift", {"magnitude": 0.2, "subkind": "messenger", "amount": TIP_CP})
	_card.dismiss()
	_on_dismissed()                      # a card closed by its own choice does not say so


func _on_dismissed() -> void:
	var slot := campaign.local_slot()
	var w := _word(slot)
	if not w.is_empty():
		campaign.word_out(slot, String(w.text), true)
	campaign.slot_state(slot)["word"] = {}
	state = "leaving"
	_path_t = 0.0
	if _host() != null and _host().has_method(&"sync_modal_input_state"):
		_host().call(&"sync_modal_input_state", true)


func _leave_word(slot: int, text: String) -> void:
	campaign.slot_state(slot)["word"] = {}
	if state != "":
		state = "leaving"
	campaign.word_out(slot, text, false)
