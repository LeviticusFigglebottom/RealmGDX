class_name HamletTalk
extends ResidentTalk
## WS3: talk in the hamlet. The hamlet binds its own people (HamletPeople: a PersonStore built from the stamped
## residents, the way the scene binds its ItemLedger from the site) and a DialogueService on them; the interact key
## in front of a resident opens the same S09 DialoguePanel the valley uses, mounted on the hamlet's
## WorldHudOrchestrator. Per local slot: `HamletTalk.of(hamlet)`.

const NODE_NAME := "HamletTalk"
const SvcT := preload("res://dialogue/dialogue_service.gd")

var host: Node = null
var store: Object = null
var dialogue: Object = null
var player_person := 0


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
	store = HamletPeople.build(seed, tick, info.get("residents", []) as Array, site, String(host.get(&"settlement_name")),
		String(host.get(&"active_culture_id")))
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
