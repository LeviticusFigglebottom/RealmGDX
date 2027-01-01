class_name InnTalkScenes
extends RefCounted
## TalkScenes in the Flagon's own room, which speaks through its own panel and has its own book of people: the scenes are the
## journey's (the valley parked behind the door), and a person of the room is known there by their valley key (marta is
## marta_quillfeather). Whoever speaks first does so here too (TalkFirst).

const NOT_FOR_A_TALK: Array[StringName] = [&"hold", &"flee", &"kneel", &"calls", &"fight"]   # the room fights or runs: nobody calls him over

var first := TalkFirst.new()
var _inn: WeakRef


func _init(inn: Node) -> void:
	_inn = weakref(inn)


func inn() -> Node:
	return _inn.get_ref() as Node


func scenes() -> TalkScenes:
	var i := inn()
	if i == null:
		return null
	var v: Node = i.get_meta(&"_parked_valley_override") as Node if i.has_meta(&"_parked_valley_override") else ValleyStories._behind_the_door(i)
	var s: Variant = v.get(&"session") if v != null else null
	return TalkScenes.of(s as Object) if s is ValleySession else null


## A person a story has put into this room (TalkScenes.place_person), {} for the room's own.
func placed(npc: int) -> Dictionary:
	var sc := scenes() if npc < 0 else null
	return sc.placed(_slot(), sc.placed_key(_slot(), npc)) if sc != null else {}


## The placed people's places for the interact key, as InnEvening.interaction_candidates' rows.
func candidates() -> Array:
	var sc := scenes()
	if sc == null:
		return []
	return sc.placed_candidates(_slot(), inn()).map(func(c: Dictionary) -> Dictionary: return {"id": "npc:" + String(c["key"]), "pos": c["pos"], "reach": c["reach"], "fixed": false,
		"out": {kind = "npc", id = TalkScenes.placed_id(String(c["key"])), name = c["name"], placed = true}})


func key_of(npc: int) -> String:
	if npc < 0:
		var sc := scenes()
		return sc.placed_key(_slot(), npc) if sc != null else ""
	var k := ValleyErrandTalk._inn_npc_key(inn(), npc)
	return String(ValleyErrandTalk.INN_VALLEY_KEYS.get(k, k))


func _slot() -> int:
	return int(inn().get(&"local_slot"))


func _pid() -> int:
	return int((inn().get(&"panel") as Object).get(&"player_id"))


func _svc() -> DialogueService:
	return inn().get(&"bubble").dialogue


func _name(npc: int) -> String:
	if npc < 0:
		return String(placed(npc).get("name", ""))
	return String(inn().get(&"bubble").store.display_name(npc))


## Opens the talk on a scene; {} when none is theirs, and the room's own talk opens.
func open(npc: int) -> Dictionary:
	var sc := scenes()
	var key := key_of(npc)
	var out := {}
	if sc != null and key != "" and sc.speaks(_slot(), key) and (npc < 0 or not _svc().takes_him(_pid(), npc)):
		out = sc.open(_slot(), key, npc, _pid(), _name(npc))
	var n: Node3D = inn().get(&"bubble").npcs.get(npc) if npc > 0 else placed(npc).get("body", null)
	first.opened(key, n.global_position if n != null else Vector3.ZERO)
	BarkLabel.hush(npc)
	return out


## His row, while a scene runs with this person or one is kept for them; {} when it is not the scene's.
## {"service": id} when the room has to do something for it; {"scene_over"} with the usual menu when the scene is done.
func choose(npc: int, choice: String) -> Dictionary:
	var sc := scenes()
	var key := key_of(npc)
	if sc == null or key == "":
		return {}
	if choice == "farewell" and (npc < 0 or sc.running(_slot(), key) != ""):
		sc.put_by(_slot(), key)
		return {"npc": npc, "player": _pid(), "speaker": _name(npc), "lines": [], "menu": [], "closed": true, "outcome": ""}
	if not choice.begins_with(TalkScenes.PREFIX):
		return {}
	var out := sc.choose(_slot(), key, npc, _pid(), _name(npc), choice)
	if bool(out.get("scene_over", false)) or out.has("service"):
		out["menu"] = _svc().resume(_pid(), npc) if npc > 0 else [TalkScenes._goodbye()]
	return out


func dress(resp: Dictionary) -> Dictionary:
	var sc := scenes()
	var key := key_of(int(resp.get("npc", 0)))
	return sc.dress(_slot(), key, resp) if sc != null and key != "" else resp


# ------------------------------------------------------------------ the page (TalkMenu)

func menus() -> TalkMenu:
	var i := inn()
	var v: Node = null
	if i != null:
		v = i.get_meta(&"_parked_valley_override") as Node if i.has_meta(&"_parked_valley_override") else ValleyStories._behind_the_door(i)
	var s: Variant = v.get(&"session") if v != null else null
	if s is ValleySession:
		return TalkMenu.register(s as Object)
	if _own_menus == null:
		_own_menus = TalkMenu.new()
	return _own_menus


var _own_menus: TalkMenu = null        # an evening without a journey


func menu_ctx(npc: int) -> Dictionary:
	var st: Object = inn().get(&"bubble").store
	var sc := scenes()
	var v: Node = ValleyStories._behind_the_door(inn()) if sc != null else null
	var s: Variant = v.get(&"session") if v != null else null
	return {"slot": _slot(), "npc": npc, "key": key_of(npc), "place": "belorgard", "place_name": String((st.get(&"settlement_info") as Dictionary).get("name", "")), "store": st,        # theme-lint: ok (the hub's id in a save)
		"svc": _svc(), "pid": _pid(), "trade": TalkMenu.trade(st, npc) if npc > 0 else "", "world": null, "rec": {}, "folk": [], "session": s if s is ValleySession else null,
		"log": (s as Object).get(&"quest_log") if s is ValleySession else null, "hero": Vector3.ZERO, "working": npc > 0 and TalkMenu.trade(st, npc) == "innkeeper", "outside": false,
		"now": TalkStakes._now(s as Object) if s is ValleySession else int(st.get(&"tick"))}


## What the panel shows of all that is offered.
func page(resp: Dictionary, opening: bool) -> Dictionary:
	var npc := int(resp.get("npc", 0))
	return menus().page(menu_ctx(npc), resp, opening) if npc > 0 else resp


## The page's own rows; {} when the choice is somebody else's to answer.
func turn_page(npc: int, choice: String, offered: Dictionary) -> Dictionary:
	var said := menus().choose(menu_ctx(npc), choice) if npc > 0 else {}
	return offered.merged({"lines": said["lines"], "menu": said.get("menu", offered.get("menu", [])), "closed": bool(said.get("closed", false)), "turned": true}, true) if not said.is_empty() else {}


# ------------------------------------------------------------------ who speaks first

func tick(dt: float) -> void:
	first.tick(scenes(), _slot(), self, dt)


func first_hero() -> Dictionary:
	var i := inn()
	var pc: Object = i.get(&"pc")
	var a: RigActor = pc.get(&"actor") as RigActor if pc != null else null
	var panel: Object = i.get(&"panel")
	var menu: Object = i.get(&"menu")
	if a == null or a.is_down() or panel == null or bool(panel.get(&"visible")) or (menu != null and bool(menu.get(&"visible"))) or bool(i.call(&"_is_world_hud_modal_open")) \
			or bool(i.call(&"is_inn_activity_open")) or bool(i.call(&"is_inn_tales_gear_open")) or bool(i.get(&"bubble").resting):
		return {}
	return {"pos": a.global_position, "fwd": -(pc.get(&"cam") as Camera3D).global_basis.z}


func first_folk() -> Array:
	var out: Array = []
	for id: int in inn().get(&"bubble").npcs:
		var n: RigActor = inn().get(&"bubble").npcs[id]
		if n.mode in NOT_FOR_A_TALK:
			return []
		var key := key_of(id)
		if key != "" and n.is_present() and not n.is_down() and n.mode != &"out":
			out.append({"key": key, "name": _name(id), "pos": n.global_position, "id": id})
	if scenes() != null:
		for c: Dictionary in scenes().placed_candidates(_slot(), inn()):
			out.append(c.merged({"id": TalkScenes.placed_id(String(c["key"]))}))
	return out


func first_sees(pos: Vector3) -> bool:
	var a: RigActor = inn().get(&"pc").actor
	var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3.UP * 1.5, pos + Vector3.UP * 1.5, 1)
	return a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func first_open(who: Dictionary) -> void:
	inn().call(&"talk_to", int(who["id"]))


func first_call(who: Dictionary, text: String) -> void:
	var rig := rig_of(int(who["id"]))
	if rig != null:
		rig.say([[text, String(FacePlay.mood_of(text, 0))]])
		rig.glance((inn().get(&"pc").actor as RigActor).global_position + Vector3.UP * 1.6, 4.0)
	BarkLabel.spawn(inn(), (who["pos"] as Vector3) + Vector3(0.0, 1.7, 0.0), text, 3.4, 60, int(who["id"]))


func rig_of(npc: int) -> VoxelRig:
	if npc < 0:
		return placed(npc).get("rig", null) as VoxelRig
	var n: RigActor = inn().get(&"bubble").npcs.get(npc)
	return n.rig if n != null else null


## The portrait of somebody a story has put here, as InnEvening.compose_shot makes the room's own: {} without a face to show.
func portrait(npc: int, listener: Vector3, me: RID) -> Dictionary:
	var p := placed(npc)
	if p.is_empty() or p["rig"] == null or bool((p["opts"] as Dictionary).get("through_door", false)):
		return {}
	var body: Node3D = p["body"]
	var skip: Array[RID] = [me]
	if body is CollisionObject3D:
		skip.append((body as CollisionObject3D).get_rid())
	var rig: VoxelRig = p["rig"]
	return TalkLens.compose(body.get_world_3d().direct_space_state, TalkLens.face_of(rig), listener, rig.global_rotation.y, deg_to_rad(85.0), [], skip)
