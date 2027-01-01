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
##   _hold_begin() / _hold_tick(dt) / _hold_end()
##                                  talk-face: the resident stops, turns to face this slot's player while the panel
##                                  is open, and goes back to their schedule from where they stand once it shuts
##                                  (the valley through ValleyResidents.external_hold, the hamlet through
##                                  HamletNpcActor.external_hold; the controller writes the held body's facing)
## The panel never calls the sim; the controller does, for this slot only.

signal responded(resp: Dictionary)
signal closed

const Ctx := preload("res://dialogue/dialogue_context.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")
const PanelT := preload("res://dialogue/ui/dialogue_panel.gd")
## Reach for the interact key: the nearest resident within TALK_REACH_M in front of the player (a 110° cone), or
## anyone within CLOSE_REACH_M whichever way the player faces.
const TALK_REACH_M := 2.8
const CLOSE_REACH_M := 1.3
const FRONT_DOT := 0.34
## talk-face: how fast a held resident turns to face the player (rad/s): a smooth turn, half a circle in about 0.7 s.
const FACE_TURN_RAD_S := 4.5

var player_slot := 0
var panel: DialoguePanel = null
var orchestrator: Node = null
## The Person id being talked to (0 when the panel is shut) and the last response shown.
var talking := 0
var talking_key := ""
var last_response: Dictionary = {}
## Every response shown this session, newest last (tests and captures read it); capped.
var history: Array = []
## talk-face: the resident key this slot holds still while the panel is open ("" when none).
var held_key := ""
## The conversation's camera (TalkLens), and the place it chose for this speaker.
var lens: TalkLens = null
const STOOD_IN_S := 0.7                          # one who only walks through is let pass
var _stood_in := 0.0
var _last_away := 0.0
var shot: Dictionary = {}
var shot_why := ""                               # why the lens took its place last: speaker, face, he, stood (somebody before it), turned
var shot_told := ""                              # ...and what it had counted until then (tests)
var _slowest := 0.0
var _in_way := false
var _away_from := 360.0                         # the least it has been since they began to come round
var _shot_key := ""
## Whoever speaks first (TalkScenes): what they have called to him, and whether he has answered.
var first := TalkFirst.new()


## Builds this slot's panel and mounts it on the slot's HUD orchestrator.
func mount(slot: int, binder: InputBinder, orch: Node, culture: String = "hearthfolk") -> void:
	player_slot = slot
	if panel == null:
		panel = PanelT.new()
		panel.name = "DialoguePanel"
		panel.default_culture = culture
		panel.place_culture = culture
		panel.sits_low = true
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


## The resident key for Person `npc` (a conversation opened by id, not by the interact key); "" when unknown.
func _resident_key(_npc: int) -> String:
	return ""


## Holds the resident `held_key` still (their schedule waits); false when the scene cannot (someone else walks them).
func _hold_begin() -> bool:
	return false


## One frame of the hold: turn the held resident toward this slot's player.
func _hold_tick(_dt: float) -> void:
	pass


## Lets the held resident go back to their schedule from where they stand.
func _hold_end() -> void:
	pass


## The speaker as the camera needs them: {face: Vector3 (the middle of it), yaw: how the body stands or will stand,
## turn: how far the head goes from it, others: heads of everyone near, skip: Array[RID]}; {} when they are not drawn.
func _speaker() -> Dictionary:
	return {}


## The speaker looks this way (yaw); NAN lets them look where they like.
func _speaker_looks(_yaw: float) -> void:
	pass


## This slot's own camera, which comes back when the talk ends.
func _own_camera() -> Camera3D:
	var c: Variant = host_node().get(&"player_ctrl") if host_node() != null else null
	return (c as Object).get(&"cam") as Camera3D if c != null and is_instance_valid(c) else null


func host_node() -> Node:
	return get_parent()


## This slot's player body: the world's player of this slot, else the scene's own player actor.
func _player_body() -> Node3D:
	return null


## The yaw that faces `to` from `from` (forward = +z rotated by yaw, as RigActor and ValleyResidents use).
static func yaw_toward(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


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
		if absf(p.y - pos.y) > 2.5 or d > float(c.get("reach", TALK_REACH_M)):
			continue
		var in_front := f2 == Vector2.ZERO or d < 0.05 or to.normalized().dot(f2) >= FRONT_DOT
		if d > CLOSE_REACH_M and not in_front:
			continue
		var e := KeyChoice.eyed(Vector3(to.x, 0.0, to.y), fwd)          # of two in reach the one he looks at, not the nearer
		if e < best_d or (is_equal_approx(e, best_d) and String(c.key) < String(best.get("key", ""))):
			best_d = e
			best = c
	if not best.is_empty():
		best = best.duplicate()
		best["distance_m"] = Vector2(best.pos.x - pos.x, best.pos.z - pos.z).length()
	return best


## The key on somebody the prompt names: a talk with `key` and nobody else (no second search: whoever walks between, and whichever
## way his body stands while the lens looks at them, it is them). He turns to them. True when a talk opened or one is open.
func use_key(key: String) -> bool:
	if is_open():
		return true
	for c: Dictionary in _candidates():
		if String(c["key"]) != key:
			continue
		var id := _person_for(c)
		if id == 0:
			return false
		talking_key = key
		if talk_to(id).is_empty():
			return false
		var me := _player_body()
		if me != null and me.get(&"face_yaw") != null and not bool(me.call(&"is_riding") if me.has_method(&"is_riding") else false):
			me.set(&"face_yaw", yaw_toward(me.global_position, c["pos"]))
		return true
	return false


## Whether `key` still stands where the key of `pos` reaches them.
func reaches(key: String, pos: Vector3) -> bool:
	return _candidates().any(func(c: Dictionary) -> bool: return String(c["key"]) == key and absf((c["pos"] as Vector3).y - pos.y) <= 2.5 \
		and Vector2((c["pos"] as Vector3).x - pos.x, (c["pos"] as Vector3).z - pos.z).length() <= TALK_REACH_M)


## By the look given, without a prompt (tools, tests): talk to whoever is in reach. True when it was used (a conversation opened, or one is open:
## the key does nothing more then); false when nobody is there, so the scene's other interactions run.
func try_interact(pos: Vector3, fwd: Vector3) -> bool:
	if is_open():
		return true
	var c := nearest(pos, fwd)
	if c.is_empty():
		return false
	if bool(c.get("placed", false)):
		return not talk_to_placed(String(c["key"])).is_empty()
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
	if talking_key == "":
		talking_key = _resident_key(npc)
	var sc := scenes()
	var resp: Dictionary = {}
	if sc != null and sc.speaks(player_slot, talking_key) and not bool(svc.call(&"takes_him", pid, npc)):
		resp = sc.open(player_slot, talking_key, npc, pid, _speaker_name(npc))
	if resp.is_empty():
		resp = svc.call(&"choose", pid, npc, "open")
	first.opened(talking_key, _here())
	BarkLabel.hush(talking_key.hash())          # what was called over the lane is on the page now
	var out := _show(resp, true)
	_start_hold()
	return out


# ------------------------------------------------------------------ a scene that owns the talk (TalkScenes)

## The journey's scenes; null where there is no journey.
func scenes() -> TalkScenes:
	var h := host_node()
	var s: Variant = h.get(&"session") if h != null and is_instance_valid(h) else null
	return TalkScenes.of(s as Object) if s is ValleySession else null


## Somebody a story has put here, who is in no town's book.
func talk_to_placed(key: String) -> Dictionary:
	var sc := scenes()
	var p := sc.placed(player_slot, key) if sc != null else {}
	if p.is_empty():
		return {}
	var npc := TalkScenes.placed_id(key)
	var resp := sc.open(player_slot, key, npc, _player_person(), String(p["name"]))
	if resp.is_empty():
		return {}
	talking = npc
	talking_key = key
	first.opened(key, (p["body"] as Node3D).global_position)
	BarkLabel.hush(key.hash())
	return _show(resp, true)


func _speaker_name(npc: int) -> String:
	if npc < 0:
		var sc := scenes()
		return String(sc.placed(player_slot, talking_key).get("name", "")) if sc != null else ""
	var st := _store()
	return String(st.call(&"display_name", npc)) if st != null else ""


func _here() -> Vector3:
	var me := _player_body()
	return me.global_position if me != null and me.is_inside_tree() else Vector3.ZERO


## His row while a scene runs with this person, or a row kept for them; {} when the choice is not the scene's.
func _scene_owns(choice: String) -> Dictionary:
	var sc := scenes()
	if sc == null or talking_key == "":
		return {}
	if choice == "farewell" and (talking < 0 or last_response.has("after") or sc.running(player_slot, talking_key) != ""):
		var bye := {"npc": talking, "player": _player_person(), "speaker": _speaker_name(talking), "lines": [], "menu": [], "closed": true, "outcome": ""}
		close()                            # she keeps her place in it: nothing is said over his shoulder
		return bye
	if not choice.begins_with(TalkScenes.PREFIX):
		return {}
	var npc := talking
	var r := sc.choose(player_slot, talking_key, npc, _player_person(), _speaker_name(npc), choice)
	if r.has("service"):
		var ask := String(r["service"])
		var own := _scene_choice(ask)
		if own.is_empty() and _service() != null:
			own = _service().call(&"choose", _player_person(), npc, ask)
		if not own.is_empty():
			own = own.duplicate(true)
			own["lines"] = (own.get("lines", []) as Array) + (r["lines"] as Array)
			r = own
	elif r.has("after"):
		r["menu"] = r["after"]
	elif bool(r.get("scene_over", false)):
		r["menu"] = _service().call(&"resume", _player_person(), npc) if npc > 0 and _service() != null else [TalkScenes._goodbye()]
	return _show(r, false)


func first_hero() -> Dictionary:
	var me := _player_body()
	if is_open() or me == null or not me.is_inside_tree() or _not_now():
		return {}
	return {"pos": me.global_position, "fwd": _looks()}


func first_folk() -> Array:
	return _candidates()


func first_sees(pos: Vector3) -> bool:
	var me := _player_body()
	if me == null or not me.is_inside_tree():
		return false
	var q := PhysicsRayQueryParameters3D.create(me.global_position + Vector3.UP * 1.5, pos + Vector3.UP * 1.5, 1)
	return me.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _person_of_first(who: Dictionary) -> int:
	return _person_for(who)


func first_open(who: Dictionary) -> void:
	if bool(who.get("placed", false)):
		talk_to_placed(String(who["key"]))
		return
	var id := _person_of_first(who)
	if id != 0:
		talking_key = String(who["key"])
		talk_to(id)


## They turn to him and say `text` aloud.
func first_call(who: Dictionary, text: String) -> void:
	var sc := scenes()
	var body: Node3D = sc.placed(player_slot, String(who["key"])).get("body", null) if bool(who.get("placed", false)) else null
	var at: Vector3 = who["pos"]
	var id := _person_of_first(who) if body == null else 0
	var rig := _speaker_rig(id) if id != 0 else null
	if rig != null and is_instance_valid(rig):
		rig.say([[text, String(FacePlay.mood_of(text, 0))]])
		rig.glance(_here() + Vector3.UP * 1.6, 4.0)
	BarkLabel.spawn(body.get_parent() if body != null else host_node(), at + Vector3(0.0, 1.45, 0.0), text, 3.4, 90, String(who["key"]).hash())


## Which way he looks; and what keeps anybody from speaking to him now: a fight, a page open, the saddle, lying down.
func _looks() -> Vector3:
	var me := _player_body()
	var yaw: Variant = me.get(&"face_yaw") if me != null else null
	return Vector3(sin(float(yaw)), 0.0, cos(float(yaw))) if yaw != null else Vector3.ZERO


func _not_now() -> bool:
	var h := host_node()
	if h == null or not h.has_method(&"_is_any_modal_open"):
		return false
	var me := _player_body() as RigActor
	return ValleyKeyGate.fight_on(h) != &"" or bool(h.call(&"_is_any_modal_open")) or (me != null and (me.is_down() or me.is_riding()))


## Runs one choice (the panel's signal, or a test). Farewell ends the conversation once its line is read.
func choose(choice: String) -> Dictionary:
	if talking == 0:
		return {}
	var turned := _turn_page(choice)
	if not turned.is_empty():
		return turned
	var scene := _scene_owns(choice)
	if not scene.is_empty():
		return scene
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
	_stop_hold()


## The light of the hour, where the talk is under the sky (else null).
func _suns() -> Array:
	return []


const SHOT_RECOMPOSE_M := 0.75
const AWAY_DEG := 55.0
var _shot_speaker_key := ""
var _shot_face := Vector3.INF
var _shot_me := Vector3.INF


## The speaker's portrait while the panel is open (TalkLens). Presentation only.
func _tick_lens() -> void:
	var me := _player_body() if is_open() and (talking != 0 or talking_key != "") else null      # (their last words too are said to one's face)
	var sp := _speaker() if me != null else {}
	if sp.is_empty():
		if _shot_key != "":
			_shot_key = ""
			_shot_speaker_key = ""
			_shot_face = Vector3.INF
			_shot_me = Vector3.INF
			shot = {}
			_speaker_looks(NAN)
			var own := _own_camera()
			if lens != null:
				lens.leave(own)
		return
	if lens == null:
		lens = TalkLens.new()
		add_child(lens)
	(sp.others as Array).append_array(_bodies_by(sp.face, me).filter(func(f: Vector3) -> bool: return f.distance_to(sp.face) > 0.2))      # (not the speaker's own)
	var face: Vector3 = sp.face
	var mine := TalkLens.face_of((me as RigActor).rig) if me is RigActor and (me as RigActor).rig != null else me.global_position + Vector3(0.0, 1.5, 0.0)
	var speaker_changed := _shot_key == "" or _shot_speaker_key != talking_key
	var moved_far := speaker_changed or face.distance_to(_shot_face) > SHOT_RECOMPOSE_M or me.global_position.distance_to(_shot_me) > SHOT_RECOMPOSE_M or _stood_in > STOOD_IN_S
	if moved_far:
		shot_why = "speaker" if speaker_changed else "turned" if _stood_in > STOOD_IN_S and not _in_way else "stood" if _stood_in > STOOD_IN_S else "face" if face.distance_to(_shot_face) > SHOT_RECOMPOSE_M else "he"
		shot_told = "%s: %.2f s, slowest frame %.0f ms, turned %.0f at least %.0f degrees, somebody before it %s; %s" % [shot_why, _stood_in, _slowest * 1000.0, _last_away, _away_from, _in_way, _body_told()]
		_slowest = 0.0
		if speaker_changed:
			lens.cut()
		_shot_speaker_key = talking_key
		_shot_face = face
		_shot_me = me.global_position
		_shot_key = "%s %s %s" % [talking_key, face.snapped(Vector3.ONE * 0.4), me.global_position.snapped(Vector3.ONE * 0.4)]
		var skip: Array[RID] = sp.get("skip", [] as Array[RID])
		if me is CollisionObject3D:
			skip.append((me as CollisionObject3D).get_rid())
		_away_from = 360.0
		_stood_in = 0.0
		shot = TalkLens.compose(lens.get_world_3d().direct_space_state, face, mine, float(sp.yaw), float(sp.turn), sp.others, skip)
		lens.skip = skip
		lens.suns = _suns()
		lens.skin = TalkLens.skin_of(_speaker_rig(talking))
	if not lens.current:
		lens.enter(_own_camera(), me)
	var who := _speaker_rig(talking)
	_in_way = TalkLens.in_the_way(shot.at, face, sp.others)
	var away := _away_deg(who, face)
	_last_away = away
	_slowest = maxf(_slowest, get_process_delta_time())
	if away < _away_from - 3.0 or away <= AWAY_DEG or who.in_gesture():          # they are still coming round to the lens: it waits for them
		_away_from = away
		_stood_in = _stood_in if _in_way else 0.0
	_stood_in = _stood_in + get_process_delta_time() if _in_way or (away > AWAY_DEG and not who.in_gesture()) else 0.0      # somebody has come and stands there, or they have been turned from the lens
	_speaker_looks(float(shot.face_yaw))
	if who != null:
		who.glance(lens.global_position.lerp(mine, 0.25), 0.4)      # the eyes too: near the lens, a little to his side
	var r := panel.panel_rect()
	var h := lens.get_viewport().get_visible_rect().size.y
	lens.frame(shot.at, face, float(shot.face_yaw), clampf(r.position.y / maxf(h, 1.0), 0.4, 0.9) if r.size.y > 1.0 else 0.57)


## What the speaker's body is about (tests: why a face did not come round).
func _body_told() -> String:
	return ""


## How far (degrees) the drawn face is turned from the lens: past AWAY_DEG it is no portrait, another matter has hold of their body.
func _away_deg(rig: VoxelRig, face: Vector3) -> float:
	return absf(rad_to_deg(angle_difference(TalkLens.gaze_of(rig), atan2(shot.at.x - face.x, shot.at.z - face.z)))) if rig != null else 0.0


## The heads of those with a body of their own near `face` (a companion, a wayfarer): the places' own crowds are in _speaker()'s list.
func _bodies_by(face: Vector3, me: Node3D) -> Array:
	return get_tree().get_nodes_in_group(&"rig_actors").filter(func(n: Node) -> bool: return n != me and n is RigActor and (n as RigActor).rig != null \
		and (n as RigActor).is_visible_in_tree() and (n as RigActor).global_position.distance_to(face) < 5.0).map(func(n: Node) -> Vector3: return TalkLens.face_of((n as RigActor).rig))


## Where one who stands turns to while he talks: the way the picture has the face, which is at the lens and a little to the listener.
func _stand_yaw(at: Vector3, listener: Vector3) -> float:
	return float(shot["face_yaw"]) if shot.has("face_yaw") and _shot_speaker_key == held_key else ResidentTalk.yaw_toward(at, listener)


static var planted_mute := false           # planted fault: who is taken from a talk runs off without a word, and the window stands open
const AWAY_M := 0.75                       # the hold moves nobody: who is so far from where they stood has been taken by others
var parted := ""                           # what the last one who was called away said (tests)
var _stood := Vector3.INF


## Whoever he talks with stays until the talk ends. Only a fire, blows or a call for help end it, and then they say so.
func called_away(key: String, why: String) -> void:
	if planted_mute or key == "" or key != talking_key or not is_open():
		return
	var at := _head_of(key)
	close()
	var says: Array = TalkMenu.doc()["called_away"][why]
	parted = String(says[posmod(key.hash() + int(Time.get_ticks_msec() / 1000), says.size())])
	if at != Vector3.INF:
		BarkLabel.spawn(self, at, parted, 3.4, 90, key.hash())


## Above the head of whom he talks with (INF: no body).
func _head_of(_key: String) -> Vector3:
	return Vector3.INF


func _start_hold() -> void:
	if held_key != "" and held_key != talking_key:
		_stop_hold()
	if held_key != "" or talking_key == "" or not is_open():
		return
	held_key = talking_key
	_stood = Vector3.INF
	if not _hold_begin():
		held_key = ""


func _stop_hold() -> void:
	if held_key == "":
		return
	_hold_end()
	held_key = ""


func _process(dt: float) -> void:
	_tick_lens()
	first.tick(scenes(), player_slot, self, dt)
	if held_key == "":
		return
	if not is_open():
		_stop_hold()
		return
	_hold_tick(dt)


func _on_choice(npc: int, choice: String) -> void:
	if npc != talking or talking == 0:
		return
	choose(choice)


## The rig of who speaks as Person `npc`, null when they are not drawn (scenes with bodies say).
func _speaker_rig(_npc: int) -> VoxelRig:
	return null


## The speaker's face says the lines: each in the mood it is meant (the service's `feel`), else in what its words and how
## the speaker feels (-100 .. 100) make of it, with the eyes on whoever is spoken to. The inn uses it too.
static func play_lines(rig: VoxelRig, npc: int, lines: Array, feeling: int, to: Node3D) -> void:
	if rig == null or not is_instance_valid(rig):
		return
	var said: Array = []
	var secs := 0.0
	for l: Dictionary in lines:
		if int(l.get("who", 0)) != npc:
			continue
		var text := String(l.get("text", ""))
		var feel := String(l.get("feel", ""))
		said.append([text, feel if feel != "" else String(FacePlay.mood_of(text, feeling))])
		secs += VoxelRig.speech_secs(text)
	if said.is_empty():
		return
	rig.say(said, true)
	if to != null:
		rig.glance(to.global_position + Vector3.UP * 1.6, secs + 2.6)


func _show(resp: Dictionary, opening: bool) -> Dictionary:
	var out := resp.duplicate(true)
	var staged := String(out.get("scene", "")) != "" or int(out.get("npc", 0)) < 0 or out.has("after")      # a scene's page is said alone, too
	if opening and not staged:
		_own_tic(out)
	if not staged:
		out = _decorate(out, opening)
	if not staged and not bool(out.get("grave", false)):                          # lane N: what weighs on them is said alone (SettlementTalk.grave_only)
		out = ValleyErrands.talk_decorate(self, out, opening)      # the word an errand of a mod's carries to them
		out = SiteAfterLive.talk_decorate(self, out, opening)   # cloud DB life after: the town's news of a changed site
		out["menu"] = QuestGoal.sent_first(host_node(), player_slot, out.get("menu", []))      # what he came for stands first, whoever added a row last
	if scenes() != null and talking_key != "" and not bool(out.get("closed", false)):
		out = scenes().dress(player_slot, talking_key, out)
	return _put(out, opening)


## The page's own rows ("I have some questions.", "Never mind.", the way to the inn): the talk goes on, and nobody adds anything to it.
func _turn_page(choice: String) -> Dictionary:
	var tm := menus()
	var said := tm.choose(menu_ctx(), choice) if tm != null and talking > 0 and _store() != null else {}
	if said.is_empty():
		return {}
	var out := last_response.duplicate(true)
	out["lines"] = said["lines"]
	out["menu"] = said.get("menu", out.get("menu", []))              # what was won may change what is offered (TalkStakes)
	out["closed"] = bool(said.get("closed", false))
	out["turned"] = true
	return _put(out, false)


## The rule for the page (TalkMenu); null for nobody's journey.
func menus() -> TalkMenu:
	var h := host_node()
	var s: Variant = h.get(&"session") if h != null and is_instance_valid(h) else null
	if s is ValleySession:
		return TalkMenu.register(s as Object)
	if _own_menus == null:
		_own_menus = TalkMenu.new()
	return _own_menus


var _own_menus: TalkMenu = null        # a scene without a journey (the hamlet by itself)


## Who speaks and where, as TalkMenu asks for it.
func menu_ctx() -> Dictionary:
	var st := _store()
	var h := host_node()
	var s: Variant = h.get(&"session") if h != null and is_instance_valid(h) else null
	var key := talking_key if talking_key != "" else _resident_key(talking)
	return {"slot": player_slot, "npc": talking, "key": key, "place": _place_id(), "place_name": String((st.get(&"settlement_info") as Dictionary).get("name", "")) if st != null else "", "store": st,
		"svc": _service(), "pid": _player_person(), "trade": TalkMenu.trade(st, talking) if talking > 0 else "", "world": h, "rec": _place_rec(), "folk": _candidates(),
		"session": s if s is ValleySession else null, "log": (s as Object).get(&"quest_log") if s is ValleySession else null, "hero": _here(), "working": _at_work(key), "outside": true, "asleep": _asleep(key), "now": _journey_now()}


## The journey's own minute, as the sky shows it.
func _journey_now() -> int:
	var h := host_node()
	var s: Variant = h.get(&"session") if h != null and is_instance_valid(h) else null
	if s is ValleySession and (s as ValleySession).chronicle != null:
		return ValleyOrientation.visible_minute(h)
	return int(_store().get(&"tick")) if _store() != null else 0


## Whether he has roused them from bed.
func _asleep(_key: String) -> bool:
	return false


## Whether they are at their work now: what they say of it is true then (TalkWords).
func _at_work(_key: String) -> bool:
	return false


## The town whose people these are; its record where it is a settlement of the country.
func _place_id() -> String:
	return "belorgard"        # theme-lint: ok (the hub's id in a save)


func _place_rec() -> Dictionary:
	return {}


## Says and shows `out`: its lines and the page (TalkMenu) made of all that it offers. `menu` stays what is offered; `page` is what he reads.
func _put(out: Dictionary, opening: bool) -> Dictionary:
	var tm := menus()
	if tm != null and _store() != null and int(out.get("npc", 0)) > 0:
		talking = int(out["npc"])
		var pg := tm.page(menu_ctx(), out, opening)
		if opening and host_node() is LivingValley and PlaceWord.put_back(host_node(), out.get("lines", []), pg.get("lines", [])):      # cloud Y: somebody else tells it, not this one tomorrow
			tm.forget_kept(menu_ctx(), PlaceWord.KIND)
		if opening and host_node() is LivingValley and SiteAfterLive.put_back(host_node().get(&"session") as Object, out.get("lines", []), pg.get("lines", [])):      # cloud DB: the same with what the town says of a dungeon
			tm.forget_kept(menu_ctx(), "site_after")
		out["lines"] = pg.get("lines", [])
		out["page"] = pg.get("menu", [])
	else:
		out["page"] = out.get("menu", [])
	last_response = out
	history.append(out)
	var who := int(out.get("npc", 0))
	if who != 0:
		SaidGestures.fit(out.get("lines", []), who, _speaker_rig(who))
		var st := _store()
		var feeling := int((st.call(&"person", who) as Dictionary).get("mood", 0)) if st != null and who > 0 and st.has_method(&"person") else 0
		play_lines(_speaker_rig(who), who, out.get("lines", []), feeling, _player_body())
	if history.size() > 32:
		history.remove_at(0)
	if panel != null:
		panel.player_id = int(out.get("player", _player_person()))
		if orchestrator != null and is_instance_valid(orchestrator) and orchestrator.get(&"text_scale") is float:
			panel.text_scale = float(orchestrator.get(&"text_scale"))      # this slot's text size (Settings)
		panel.show_response(out.merged({"menu": out["page"]}, true))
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
		var rig := _speaker_rig(npc)
		var own := ""
		for i in 8:                      # one whose gesture this body can do now, sitting or with a hoe in the hand
			own = svc.get(&"grammar").call(&"realise", "quirk.tic", c, seed + i * 7919, {"transforms": false, "conditioned_only": true, "memory": svc.call(&"memory", pid)})
			if SaidGestures.can(rig, own):
				break
		if not SaidGestures.can(rig, own):       # what he says of it himself
			var told: String = svc.get(&"grammar").call(&"realise", "quirk.self", c, seed, {"transforms": false, "conditioned_only": true})
			own = told if told.strip_edges() != "" else own
		if own.strip_edges() != "":
			l["text"] = own
			l["quirk"] = true


func _on_panel_visibility() -> void:
	if panel != null and not panel.visible:
		var rig := _speaker_rig(talking) if talking != 0 else null
		if rig != null:
			rig.stop_talking()
		talking = 0
		talking_key = ""
		_stop_hold()
		closed.emit()
	_modal_changed(panel != null and panel.visible)


func _exit_tree() -> void:
	if lens != null and lens.current:
		lens.leave(_own_camera())
	_stop_hold()
	talking = 0
