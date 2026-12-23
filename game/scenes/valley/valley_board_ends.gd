class_name ValleyBoardEnds
extends RefCounted
## The ValleyLife provider "board_ends" (cloud MQ, docs/cloud/mq/ENDS.md): a matter taken from the notice board is ended by
## going to somebody. BoardEnds says who waits where for the slot's taken matters and what may be said there; this puts
## them in the walked town, names them on the HUD, opens their card, and fights the fight where there is one. What the
## player does elsewhere (the outlaws' captain, the wolf den) is looked at now and then (BoardEnds.sweep).
## Everything is for lv.local_slot; the state is the board's (ValleyQuestBoard.ends_state).

const NAME := "board_ends"
const REACH_M := 2.6
const POLL_S := 1.0
const FIGHT_HP := 80.0
const FIGHT_DAMAGE := 11.0
const FIGHT_GIVE_UP_M := 45.0

var _poll_t := 0.0
var _card: InteractionCardPresenter = null
var _lv_ref: WeakRef = null
var _ctx: Dictionary = {}                 # the open card: {qid, stop}
var _fight: Dictionary = {}               # {qid, stop, choice, fid, slot, at}
var _bodies: Node3D = null
var _body_sig := ""
var last_result: Dictionary = {}


static func _model(lv: Node) -> BoardEnds:
	var s: Variant = lv.get(&"session") if lv != null else null
	var bd: Variant = (s as Object).get(&"quest_board") if s is Object and s != null else null
	return (bd as ValleyQuestBoard).ends_book() if bd is ValleyQuestBoard else null


## Who waits now: [{qid, title, stop}], none twice at one place.
func spots(lv: Node) -> Array:
	var out: Array = []
	var m := _model(lv)
	if m == null:
		return out
	for o: Dictionary in m.open(int(lv.get(&"local_slot"))):
		for st: Dictionary in o["stops"]:
			if String(_fight.get("qid", "")) != String(o["qid"]):
				out.append({"qid": String(o["qid"]), "title": String(((o["q"] as Dictionary)["surfaces"] as Dictionary).get("title", "")), "stop": st})
	return out


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	for s: Dictionary in spots(lv):
		var at: Vector3 = s["stop"]["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= REACH_M * 3.0:
			out.append({"id": "%s:%s:%s" % [NAME, s["qid"], s["stop"]["id"]], "qid": s["qid"], "stop": String(s["stop"]["id"]), "say": String(s["stop"]["prompt"]),
				"pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})
	return out


func interact_prompt(_lv: Node, t: Dictionary) -> String:
	return "[@interact] " + String(t.get("say", ""))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	_ctx = {"qid": String(t.get("qid", "")), "stop": String(t.get("stop", ""))}
	last_result = {}
	return _present(lv)


func _spot(lv: Node) -> Dictionary:
	for s: Dictionary in spots(lv):
		if s["qid"] == _ctx.get("qid", "") and String(s["stop"]["id"]) == _ctx.get("stop", ""):
			return s
	return {}


func _present(lv: Node) -> bool:
	var s := _spot(lv)
	if s.is_empty():
		return false
	var st: Dictionary = s["stop"]
	var choices: Array = (st["choices"] as Array).duplicate()
	choices.append({"id": "close", "text": BoardEnds.word("leave"), "hint": "", "enabled": true})
	var facts: Array = [{"k": BoardEnds.word("facts_where"), "v": WildPlaces.cap(String(st["name"]))},
		{"k": BoardEnds.word("facts_purse"), "v": VoiceWords.money(lv.get(&"session").surfaces.coin_of(int(lv.get(&"local_slot"))))}]  # theme-lint: ok (a word key and the ValleySurfaces API name)
	_show(lv, {"title": String(st["title"]), "subtitle": String(s["title"]), "body": String(st["body"]), "facts": facts, "choices": choices, "show_hints": true})
	return true


func _show(lv: Node, spec: Dictionary) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "BoardEndsCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(_lv_ref.get_ref() as Node, id))
		_card.dismissed.connect(func() -> void: _ctx = {})
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	_card.present(spec)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _close(lv: Node) -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_ctx = {}
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", false)


## One card choice for the local slot (the card's buttons call this).
func choose(lv: Node, id: String) -> Dictionary:
	if lv == null or id == "close" or _ctx.is_empty():
		if lv != null:
			_close(lv)
		return {"ok": true, "closed": false}
	var s := _spot(lv)
	if s.is_empty():
		_close(lv)
		return {"ok": false, "closed": false}
	var slot := int(lv.get(&"local_slot"))
	var ctx := _ctx.duplicate()
	var r := _model(lv).pick(slot, String(ctx["qid"]), String(ctx["stop"]), id, _witness(lv))
	last_result = r
	if not bool(r.get("ok", false)):
		return r
	if bool(r.get("fight", false)):
		_close(lv)
		ctx.merge({"choice": id, "slot": slot})
		start_fight(lv, ctx, s["stop"])
		return r
	_show(lv, {"title": String(s["stop"]["title"]), "subtitle": String(s["title"]), "body": String(r["text"]),
		"choices": [{"id": "close", "text": BoardEnds.word("close"), "hint": "", "enabled": true}], "show_hints": true})
	_sync_bodies(lv)
	return r


## Where it happened and who stood by: the town remembers a good turn it saw (ValleyDeeds.record).
static func _witness(lv: Node) -> Dictionary:
	var p: Node3D = lv.get(&"player_actor") as Node3D
	var dp: ValleyDeedsPresenter = lv.get(&"deeds_presenter") as ValleyDeedsPresenter
	return {"pos": p.global_position if p != null else Vector3.ZERO, "observers": dp.observers() if dp != null else []}


func on_valley_tick(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_watch_fight(lv)
	_poll_t -= dt
	if _poll_t > 0.0:
		return
	_poll_t = POLL_S
	var m := _model(lv)
	if m == null:
		return
	m.sweep(int(lv.get(&"local_slot")))
	_sync_bodies(lv)


# ------------------------------------------------------------------ the fight

func fight_id() -> String:
	return String(_fight.get("fid", ""))


## Puts the one who leads them on the ground before the player as a real fighter (as ValleyStories.start_fight).
func start_fight(lv: Node, ctx: Dictionary, stop: Dictionary) -> void:
	var enc: Object = lv.get(&"combat_encounters")
	var player: Node3D = lv.get(&"player_actor") as Node3D
	if enc == null or not is_instance_valid(enc) or player == null:
		return
	var yaw := float(player.get(&"face_yaw"))
	var at := player.global_position + Vector3(sin(yaw), 0.0, cos(yaw)) * 2.4
	at.y = float(lv.get(&"world").landscape.ground_y_at(at.x, at.z))
	var fid := "board_ends_%s" % String(ctx["qid"])
	var fr: Dictionary = enc.call(&"spawn_battle_fighter", {"id": fid, "display_name": String(stop["title"]), "kind": "chief", "faction": "matter", "role": &"bandit",
		"gear_kit": &"outlaw", "archetype": "falchion", "material_tier": "iron", "shield_kind": "", "armor_type": "leather", "armor_dr": 0.1,  # theme-lint: ok (combat spec keys and material tier ids)
		"impact_material": "flesh", "hp": FIGHT_HP, "poise": 30.0, "attack_damage": FIGHT_DAMAGE, "attack_poise": 12.0, "windup_sec": 0.55, "active_sec": 0.15,
		"recover_sec": 0.55, "guard_break": false, "move_speed": 3.0, "hostile": true, "pos": at, "patrol_points": [at],
		"person_seed": absi(String(ctx["qid"]).hash()) % 1000003, "loot_index": 0, "with_trail": false, "side": "b", "brain_id": "bandit_cleaver"})
	if fr.is_empty():
		return
	fr["aggro"] = true
	fr["state"] = "chase"
	_fight = ctx.merged({"fid": fid, "at": at, "fall": lv.get(&"last_defeat")})


func _watch_fight(lv: Node) -> void:
	if _fight.is_empty():
		return
	var enc: Object = lv.get(&"combat_encounters")
	if enc == null or not is_instance_valid(enc):
		_fight = {}
		return
	var st: Dictionary = enc.call(&"get_target_status", fight_id())
	var won := not st.is_empty() and not bool(st.get("alive", true))
	var player: Node3D = lv.get(&"player_actor") as Node3D
	var gone := st.is_empty() or (player != null and player.global_position.distance_to(_fight["at"]) > FIGHT_GIVE_UP_M)
	if not won and not gone and is_same(lv.get(&"last_defeat"), _fight.get("fall")):      # a fall is a new record, wherever he wakes
		return
	var f := _fight
	_fight = {}
	if not won:
		enc.call(&"remove_battle_fighter", String(f["fid"]))      # they are at their fire again; he may come back
		return
	last_result = _model(lv).pick(int(f["slot"]), String(f["qid"]), String(f["stop"]), String(f["choice"]), _witness(lv).merged({"won": true}))
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and String(last_result.get("text", "")) != "":
		(hud as Object).call(&"show_toast", String(last_result["text"]))
	_sync_bodies(lv)


# ------------------------------------------------------------------ bodies (visuals on only)

func _sync_bodies(lv: Node) -> void:
	var enc: Object = lv.get(&"combat_encounters")
	if not StandIns.shown() or enc == null or not is_instance_valid(enc) or not bool(enc.get(&"visuals_built")):
		return
	var sp := spots(lv)
	var sig := ""
	for s: Dictionary in sp:
		sig += "%s:%s|" % [s["qid"], s["stop"]["id"]]
	if sig == _body_sig and (sig == "" or (_bodies != null and is_instance_valid(_bodies))):
		return
	_body_sig = sig
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	if sig == "":
		return
	var si := StandIns.make(lv, "BoardEndsBodies%d" % (Time.get_ticks_msec() % 100000))
	_bodies = si
	var world: Object = lv.get(&"world")
	for s: Dictionary in sp:
		var st: Dictionary = s["stop"]
		var at := StandIns.low_ground(world, st["pos"])
		var yaw := StandIns.yaw_to(at, st["face"])
		var who := String(st["who"])
		var look := {"role": &"commoner", "person_seed": absi((who if who != "" else String(s["qid"])).hash()) % 1000003}
		for k: String in (st["look"] as Dictionary):
			look[k] = StringName(String(st["look"][k]))
		si.person("%s_%s" % [s["qid"], st["id"]], look, at, yaw)
		if not (st["prop"] as Array).is_empty():
			var parts: Array = []
			for p: Array in st["prop"]:
				parts.append([String(p[0]), Vector3(float(p[1]), float(p[2]), float(p[3])), 0.0])
			var side := Vector3(cos(yaw), 0.0, -sin(yaw))
			si.prop(parts, StandIns.low_ground(world, at + side * 2.6 - Vector3(sin(yaw), 0.0, cos(yaw)) * 1.5, 1.0), yaw, true)
