class_name ResidentTalk
extends Node
## WS3: walk up to a resident, press the interact key, and talk (topic dialogue, GAME_PLAN M2 "topic dialogue with 6
## NPCs"). One controller per local player slot (no singletons). It owns that slot's DialoguePanel (UI spec S09),
## mounts it through the slot's WorldHudOrchestrator (`connect_dialogue_panel`, so the HUD, cards and screens step
## aside while it is open), and runs every choice through a DialogueService on a PersonStore, as the inn does
## (scenes/inn/inn_bubble.gd): the grammar's greeting, deed lines, request hooks, rumours and the arrest flow.
##
## Scenes subclass it (ValleyTalk on Belorgard's people, HamletTalk on the hamlet's own people) and supply:
##   _store() / _service()          the PersonStore and its DialogueService
##   _player_person()               this slot's Person id in that store
##   _candidates()                  who is about: [{key, name, pos: Vector3, role}] (present, awake, outdoors)
##   _person_for(cand)              the candidate's Person id (a scene may add a generated resident on first talk)
##   _decorate(resp, opening)       scene lines on top (the OPENING tie first, a quest giver's hook)
##   _scene_choice(choice)          a choice the scene answers itself ("hook:accept"); {} when not
##   _modal_changed(open)           the scene's input / cursor bookkeeping
## The panel never calls the sim; the controller does, for this slot only.

signal responded(resp: Dictionary)
signal closed

const Ctx := preload("res://dialogue/dialogue_context.gd")
const PanelT := preload("res://dialogue/ui/dialogue_panel.gd")
## Reach for the interact key: the nearest resident within TALK_REACH_M in front of the player (a 110° cone), or
## anyone within CLOSE_REACH_M whichever way the player faces.
const TALK_REACH_M := 2.8
const CLOSE_REACH_M := 1.3
const FRONT_DOT := 0.34

var player_slot := 0
var panel: DialoguePanel = null
var orchestrator: Node = null
## The Person id being talked to (0 when the panel is shut) and the last response shown.
var talking := 0
var talking_key := ""
var last_response: Dictionary = {}
## Every response shown this session, newest last (tests and captures read it); capped.
var history: Array = []


## Builds this slot's panel and mounts it on the slot's HUD orchestrator.
func mount(slot: int, binder: InputBinder, orch: Node, culture: String = "hearthfolk") -> void:
	player_slot = slot
	if panel == null:
		panel = PanelT.new()
		panel.name = "DialoguePanel"
		panel.default_culture = culture
		panel.place_culture = culture
		add_child(panel)
		panel.choice_selected.connect(_on_choice)
		panel.visibility_changed.connect(_on_panel_visibility)
	if binder != null:
		panel.bind_input(binder, slot)
	orchestrator = orch
	if orch != null and is_instance_valid(orch) and orch.has_method(&"connect_dialogue_panel"):
		orch.call(&"connect_dialogue_panel", panel)


func is_open() -> bool:
	return panel != null and panel.visible


# ------------------------------------------------------------------ for subclasses

func _store() -> Object:
	return null


func _service() -> Object:
	return null


func _player_person() -> int:
	return 0


func _candidates() -> Array:
	return []


func _person_for(_cand: Dictionary) -> int:
	return 0


func _decorate(resp: Dictionary, _opening: bool) -> Dictionary:
	return resp


func _scene_choice(_choice: String) -> Dictionary:
	return {}


func _modal_changed(_open: bool) -> void:
	pass


# ------------------------------------------------------------------ who is in reach

## The candidate the interact key would talk to from `pos` facing `fwd` (flat), {} when nobody is in reach.
func nearest(pos: Vector3, fwd: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	var f2 := Vector2(fwd.x, fwd.z)
	f2 = f2.normalized() if f2.length() > 0.01 else Vector2.ZERO
	for c: Dictionary in _candidates():
		var p: Vector3 = c.pos
		var to := Vector2(p.x - pos.x, p.z - pos.z)
		var d := to.length()
		if absf(p.y - pos.y) > 2.5 or d > TALK_REACH_M:
			continue
		var in_front := f2 == Vector2.ZERO or d < 0.05 or to.normalized().dot(f2) >= FRONT_DOT
		if d > CLOSE_REACH_M and not in_front:
			continue
		if d < best_d or (is_equal_approx(d, best_d) and String(c.key) < String(best.get("key", ""))):
			best_d = d
			best = c
	if not best.is_empty():
		best = best.duplicate()
		best["distance_m"] = best_d
	return best


## The interact key: talk to whoever is in reach. True when it was used (a conversation opened, or one is open:
## the key does nothing more then); false when nobody is there, so the scene's other interactions run.
func try_interact(pos: Vector3, fwd: Vector3) -> bool:
	if is_open():
		return true
	var c := nearest(pos, fwd)
	if c.is_empty():
		return false
	var id := _person_for(c)
	if id == 0:
		return false
	talking_key = String(c.get("key", ""))
	return not talk_to(id).is_empty()


# ------------------------------------------------------------------ the conversation

## Opens a conversation with Person `npc` and shows the greeting.
func talk_to(npc: int) -> Dictionary:
	var svc := _service()
	var pid := _player_person()
	if svc == null or pid == 0 or npc == 0:
		return {}
	talking = npc
	var resp: Dictionary = svc.call(&"choose", pid, npc, "open")
	return _show(resp, true)


## Runs one choice (the panel's signal, or a test). Farewell ends the conversation once its line is read.
func choose(choice: String) -> Dictionary:
	if talking == 0:
		return {}
	var own := _scene_choice(choice)
	if not own.is_empty():
		return _show(own, false)
	var svc := _service()
	var resp: Dictionary = svc.call(&"choose", _player_person(), talking, choice)
	return _show(resp, false)


func close() -> void:
	if panel != null:
		panel.close()
	talking = 0
	talking_key = ""


func _on_choice(npc: int, choice: String) -> void:
	if npc != talking or talking == 0:
		return
	choose(choice)


func _show(resp: Dictionary, opening: bool) -> Dictionary:
	var out := resp.duplicate(true)
	if opening:
		_own_tic(out)
	out = _decorate(out, opening)
	last_response = out
	history.append(out)
	if history.size() > 32:
		history.remove_at(0)
	if panel != null:
		panel.player_id = int(out.get("player", _player_person()))
		panel.show_response(out)
	responded.emit(out)
	if bool(out.get("closed", false)):
		talking = 0
	return out


## The first meeting's quirk tic is the speaker's own (TextGrammar `conditioned_only`): Marta hums, Orin whistles,
## Wendel whittles, and not "*fidgets*" for half the town, so two residents are told apart in their first lines.
func _own_tic(resp: Dictionary) -> void:
	var svc := _service()
	var st := _store()
	if svc == null or st == null:
		return
	var npc := int(resp.get("npc", 0))
	var pid := _player_person()
	for l: Dictionary in resp.get("lines", []):
		if String(l.get("kind", "")) != "tic":
			continue
		var c: Dictionary = Ctx.build(st, npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		var seed: int = svc.call(&"_seed", npc, "tic")
		var own: String = svc.get(&"grammar").call(&"realise", "quirk.tic", c, seed, {"transforms": false, "conditioned_only": true})
		if own.strip_edges() != "":
			l["text"] = own
			l["quirk"] = true


func _on_panel_visibility() -> void:
	if panel != null and not panel.visible:
		talking = 0
		talking_key = ""
		closed.emit()
	_modal_changed(panel != null and panel.visible)


func _exit_tree() -> void:
	talking = 0
