class_name HamletTalk
extends ResidentTalk
## WS3: talk in the hamlet. The hamlet binds its own people (HamletPeople: a PersonStore built from the stamped
## residents, the way the scene binds its ItemLedger from the site) and a DialogueService on them; the interact key
## in front of a resident opens the same S09 DialoguePanel the valley uses, mounted on the hamlet's
## WorldHudOrchestrator. Per local slot: `HamletTalk.of(hamlet)`.

const NODE_NAME := "HamletTalk"
const SvcT := preload("res://dialogue/dialogue_service.gd")
const CastersT := preload("res://world/hamlet/hamlet_shadow_casters.gd")

var host: Node = null
var store: Object = null
var dialogue: Object = null
var player_person := 0
## talk-face: the resident this slot holds (HamletNpcActor.external_hold under "talk:<slot>").
var _held_npc: HamletNpcActor = null


static func of(hamlet: Node) -> HamletTalk:
	var n := hamlet.get_node_or_null(NODE_NAME)
	if n is HamletTalk:
		return n as HamletTalk
	var t := HamletTalk.new()
	t.name = NODE_NAME
	t.host = hamlet
	hamlet.add_child(t)
	t.mount(int(hamlet.get(&"local_slot")), hamlet.get(&"input_binder") as InputBinder, hamlet.get(&"world_hud") as Node,
		String(hamlet.get(&"active_culture_id")))
	return t


## (Re)builds the hamlet's people from the scene's residents; a rebuilt hamlet (another settlement or year) calls it
## again.
func bind_people() -> void:
	var info: Dictionary = host.get(&"residents_info") if host.get(&"residents_info") is Dictionary else {}
	var site: Dictionary = host.get(&"site_data") if host.get(&"site_data") is Dictionary else {}
	var tick := int(host.call(&"_compute_hamlet_tick")) if host.has_method(&"_compute_hamlet_tick") else 0
	var seed := int(host.get(&"hamlet_seed")) * 7919 + 0x4A31
	var shown: Variant = host.get(&"place_name")
	store = HamletPeople.build(seed, tick, info.get("residents", []) as Array, site, String(host.get(&"settlement_name")),
		String(host.get(&"active_culture_id")), String(shown) if shown != null else "")
	dialogue = SvcT.new(store)
	player_person = int(store.call(&"player_join", player_slot, "the wayfarer", {"location": store.get(&"venue")}))
	store.call(&"advance_ticks", 0)
	if panel != null:
		close()


func _store() -> Object:
	if store == null:
		bind_people()
	return store


func _service() -> Object:
	_store()
	return dialogue


func _player_person() -> int:
	_store()
	return player_person


## Residents drawn and present (a resident indoors or hidden is not there to talk to).
func _candidates() -> Array:
	var out: Array = []
	var actors: Variant = host.get(&"npc_actors")
	if not (actors is Array):
		return out
	for a: Variant in actors:
		if a == null or not is_instance_valid(a) or not (a as Node3D).is_visible_in_tree():
			continue
		var r: Dictionary = (a as Object).get(&"resident")
		out.append({"key": String(r.get("resident_id", "")), "name": String(r.get("name", "")),
			"pos": (a as Node3D).global_position, "role": String(r.get("role", ""))})
	return out


func _person_for(cand: Dictionary) -> int:
	return int(_store().call(&"person_by_key", StringName(String(cand.key))))


func _modal_changed(open: bool) -> void:
	var pc: Variant = host.get(&"player_ctrl") if host != null else null
	if pc != null and is_instance_valid(pc):
		(pc as Object).set(&"input_enabled", not open)
	var mo := MouseCaptureOwner.of(host, player_slot) if host != null and host.is_inside_tree() else null
	if mo != null:
		mo.set_reason(&"dialogue", self, open)


## The interact key's hook in HamletDemo._unhandled_input.
func interact_from_player() -> bool:
	var pa: Variant = host.get(&"player_actor")
	if pa == null or not is_instance_valid(pa):
		return false
	var p: Node3D = pa
	var yaw := float(p.get(&"face_yaw"))
	return try_interact(p.global_position, Vector3(sin(yaw), 0.0, cos(yaw)))


## The residents in talking reach of anyone, as InteractPick candidates (HamletDemo.interact_candidates).
func pick_candidates() -> Array:
	var out: Array = []
	for c: Dictionary in _candidates():
		out.append({"id": "talk:" + String(c.key), "kind": "talk", "key": String(c.key), "name": String(c.name),
			"pos": c.pos, "reach": TALK_REACH_M, "fixed": false})
	return out


## Talks to the resident `key` (chosen by InteractPick). True when a conversation opened or one is open.
func talk_to_key(key: String) -> bool:
	if is_open():
		return true
	for c: Dictionary in _candidates():
		if String(c.key) == key:
			var id := _person_for(c)
			if id == 0:
				return false
			talking_key = key
			return not talk_to(id).is_empty()
	return false


# ------------------------------------------------------------------ the portrait (TalkLens)

func _speaker() -> Dictionary:
	var a := _actor_for(talking_key)
	var me := _player_body()
	if a == null or a.rig == null or me == null:
		return {}
	var others: Array = []
	for o_v: Variant in host.get(&"npc_actors"):
		if o_v is HamletNpcActor and o_v != a and is_instance_valid(o_v) and (o_v as HamletNpcActor).is_visible_in_tree() \
				and (o_v as HamletNpcActor).rig != null and (o_v as HamletNpcActor).global_position.distance_to(a.global_position) < 5.0:
			others.append(TalkLens.face_of((o_v as HamletNpcActor).rig))
	return {"face": TalkLens.face_of(a.rig), "yaw": a.rotation.y if a.sitting != &"" else ResidentTalk.yaw_toward(a.global_position, me.global_position),
		"turn": ValleyResidents.HEAD_YAW_MAX, "others": others, "skip": [a.get_rid()] as Array[RID]}


func _speaker_rig(npc: int) -> VoxelRig:
	var a := _actor_for(_resident_key(npc))
	return a.rig if a != null else null


func _speaker_looks(yaw: float) -> void:
	for o_v: Variant in host.get(&"npc_actors"):
		if o_v is HamletNpcActor and is_instance_valid(o_v):
			var o := o_v as HamletNpcActor
			var mine := not is_nan(yaw) and String(o.resident.get("resident_id", "")) == talking_key
			o.anim.look_yaw = clampf(angle_difference(o.rotation.y, yaw), -ValleyResidents.HEAD_YAW_MAX, ValleyResidents.HEAD_YAW_MAX) if mine else 0.0


func host_node() -> Node:
	return host


# ------------------------------------------------------------------ talk-face: stop, face the player, resume

func _resident_key(npc: int) -> String:
	var st := _store()
	if st == null:
		return ""
	return String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", ""))


func _player_body() -> Node3D:
	if host == null or not is_instance_valid(host):
		return null
	var w: Variant = host.get(&"world")
	if w != null and is_instance_valid(w):
		var ps: Variant = (w as Object).get(&"players")
		if ps is Array:
			for p_v: Variant in (ps as Array):
				if p_v is RigActor and is_instance_valid(p_v) and (p_v as RigActor).slot == player_slot:
					return p_v as Node3D
	var pa: Variant = host.get(&"player_actor")
	return pa as Node3D if (pa != null and is_instance_valid(pa)) else null


func _actor_for(key: String) -> HamletNpcActor:
	var actors: Variant = host.get(&"npc_actors") if host != null else null
	if not (actors is Array):
		return null
	for a: Variant in actors:
		if a is HamletNpcActor and is_instance_valid(a) and String((a as HamletNpcActor).resident.get("resident_id", "")) == key:
			return a as HamletNpcActor
	return null


func _hold_tag() -> String:
	return "talk:%d" % player_slot


func _hold_begin() -> bool:
	var a := _actor_for(held_key)
	if a == null:
		return false
	a.external_hold[_hold_tag()] = true
	CastersT.wake(a)
	a.command(&"move", {dir = Vector3.ZERO, sprint = false})
	_held_npc = a
	return true


func _hold_tick(_dt: float) -> void:
	var a := _held_npc
	if a == null or not is_instance_valid(a) or not a.external_hold.has(_hold_tag()):
		_held_npc = null
		held_key = ""
		return
	a.command(&"move", {dir = Vector3.ZERO, sprint = false})
	# Two players talking to one resident: the lowest slot is faced.
	var tags := a.external_hold.keys()
	tags.sort()
	if String(tags[0]) != _hold_tag():
		return
	var p := _player_body()
	if p != null:
		a.command(&"look", {yaw = ResidentTalk.yaw_toward(a.global_position, p.global_position), rate = FACE_TURN_RAD_S})


func _hold_end() -> void:
	var a := _held_npc
	_held_npc = null
	if a == null or not is_instance_valid(a):
		return
	a.external_hold.erase(_hold_tag())
	if a.external_hold.is_empty():
		CastersT.let_go(a)
