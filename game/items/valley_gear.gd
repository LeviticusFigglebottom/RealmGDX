class_name ValleyGear
extends Node
## Items lane: the owning slot's things in the Living Valley scene. The ledger is the truth (PlayerGear's rules); this node
## makes the scene agree with it whenever its revision changes: what is in the hands, what is on the body, the quick bar
## in the HUD. It also carries out what a quick key asks of the body (eat, drink, bind, ready a spell), lays dropped
## things on the ground, and lets the player search the fallen. One per scene, for the scene's own player slot.

const HEAP_REACH_M := 1.9
const SPELLS: Array[String] = ["Flame", "Tide", "Storm"]

var host: Node                      # LivingValley
var slot := 0
var gear: PlayerGear
var _rev := -1
var _hand_sig := ""
var _look_sig := ""
var _want_look := {}
var _heap_nodes := {}               # container id -> Node3D
var _heap_rev := -1
var last_press := {}


func bind(p_host: Node, p_slot: int) -> ValleyGear:
	host = p_host
	slot = p_slot
	name = "ValleyGear"
	gear = PlayerGear.of(host.get("session"), slot)
	sync(false)
	return self


func ledger() -> ItemLedger:
	return gear.ledger if gear != null else null


## A load or a travel may have brought another ledger: this node always speaks for the session's own.
func _rebind() -> void:
	var s: Object = host.get("session")
	var m9: Object = s.get("m9_world") if s != null else null
	var led: ItemLedger = m9.get("item_ledger") as ItemLedger if m9 != null else null
	if led != null and (gear == null or gear.ledger != led):
		gear = PlayerGear.of(s, slot)
		_rev = -1
		_heap_rev = -1
		_hand_sig = ""
		_look_sig = ""


## Looks at the ledger again. `now` false only fills the loadout controller (the body does not exist yet).
func sync(now := true, sfx := false) -> void:
	_rebind()
	if gear == null or not gear.active():
		return
	_rev = gear.ledger.revision
	var lo: WeaponLoadoutController = host.get("weapon_loadout")
	gear.sync_loadout(lo)
	if not now:
		return
	var sig := _hand_signature()
	if sig != _hand_sig:
		_hand_sig = sig
		host.call(&"_apply_active_weapon_loadout_to_player", sfx)
	else:
		host.call(&"_sync_hud_weapon_bar")
	var look := WornLook.signature(gear)
	if look != _look_sig:
		_look_sig = look
		_want_look = WornLook.kit_of(gear)
	var actor: RigActor = host.get("player_actor")
	if actor != null and is_instance_valid(actor):
		actor.armour_turn = _armour_turn


func _hand_signature() -> String:
	var h := gear.in_hand()
	var o := gear.worn("off_hand")
	return "%d|%s|%d" % [h.item_id if h != null else 0, String(h.condition.get("state", "")) if h != null else "", o.item_id if o != null else 0]


func _armour_turn(zone: StringName, dtype: String) -> float:
	return gear.turned({&"head": "head", &"arm": "arms", &"leg": "legs"}.get(zone, "torso"), dtype)


## The body the hero spawns with already wears what he owns.
func spawn_desc(desc: Dictionary) -> Dictionary:
	if gear == null or not gear.active():
		return desc
	desc["worn_kit"] = WornLook.kit_of(gear)
	_look_sig = WornLook.signature(gear)
	return desc


func _process(_dt: float) -> void:
	if not is_instance_valid(host):
		return
	_rebind()
	if gear == null:
		return
	if gear.ledger.revision != _rev:
		sync(true, true)
	if not _want_look.is_empty():
		var actor: RigActor = host.get("player_actor")
		if actor != null and is_instance_valid(actor) and WornLook.dress(actor.rig, _want_look):
			_want_look = {}
			var pc: PlayerController = host.get("player_ctrl")
			if pc != null and is_instance_valid(pc) and pc.vm != null and is_instance_valid(pc.vm):
				pc.vm.queue_free()                     # new sleeves: the view model is made again from the same body
				pc.vm = null
				host.call_deferred(&"ensure_viewmodel_attached")
	if gear.ledger.revision != _heap_rev:
		_heap_rev = gear.ledger.revision
		_sync_heaps()


# ------------------------------------------------------------------------------------------- the quick bar

func press(cell: int) -> Dictionary:
	if gear == null:
		return {"ok": false}
	var actor: RigActor = host.get("player_actor")
	if actor != null and is_instance_valid(actor) and actor.is_down():
		return {"ok": false, "why": "down"}
	last_press = gear.press(cell)
	match String(last_press.get("do", "")):
		"use":
			_body_uses(last_press)
		"spell":
			var i := SPELLS.find(String(last_press.get("name", "")))
			if i >= 0:
				host.call(&"action_select_spell", i)
		"":
			_say("Nothing on %d. Put something there from your pack." % cell)
	if not bool(last_press.get("ok", false)) and String(last_press.get("error", "")) != "":
		_say(String(last_press["error"]))
	sync(true, true)
	return last_press


func use(iid: int) -> Dictionary:
	var r := gear.use_item(iid)
	if bool(r.get("ok", false)):
		_body_uses(r)
	elif String(r.get("error", "")) != "":
		_say(String(r["error"]))
	return r


## Food gives a little health back, a dressing or a draught more; the body shows it by the bars.
func _body_uses(r: Dictionary) -> void:
	if not bool(r.get("ok", false)):
		return
	var actor: RigActor = host.get("player_actor")
	if actor != null and is_instance_valid(actor) and actor.vitals != null:
		var v := actor.vitals
		var heal := float(r.get("heal", 0.0)) + float(r.get("food", 0.0)) * 0.25
		v.hp = minf(v.max_hp, v.hp + heal)
		if float(r.get("food", 0.0)) > 0.0:
			v.stamina = minf(v.max_stamina, v.stamina + float(r["food"]))
	var words := {"eat": "You eat: %s.", "drink": "You drink: %s.", "bind": "You bind your wounds with a %s.", "whet": "You whet the edge."}
	var w := String(words.get(String(r.get("use", "")), ""))
	if w != "":
		_say(w % String(r.get("title", "")).to_lower() if w.contains("%s") else w)


func _say(line: String) -> void:
	var h: Variant = host.get("hud")
	if line != "" and h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


# ------------------------------------------------------------------------------------------- wear in the fight

## One landed blow blunts what struck it a little. A weapon that breaks is let go of.
func on_blow_landed() -> void:
	_wear(gear.in_hand() if gear != null else null, "It breaks in your hand: %s.")


## A blow taken wears the piece it met: the shield when it was caught, else what covers the zone.
func on_blow_taken(caught: bool, zone: String) -> void:
	if gear == null:
		return
	if caught and gear.worn("off_hand") != null:
		_wear(gear.worn("off_hand"), "Your %s splits.")
		return
	for s: String in ["%s:over" % zone, "%s:mid" % zone, "%s:under" % zone]:
		var it := gear.worn(s) if s in ItemLedger.EQUIP_SLOTS else null
		if it != null and GearCatalog.kind(it) == &"armour":
			_wear(it, "Your %s is ruined.")
			return


func _wear(it: ItemModel, broke: String) -> void:
	if it == null:
		return
	var r := gear.ledger.submit_command(slot, "wear_item", {"item_id": it.item_id, "hits_lost": 1})
	if String(r.get("state", "")) == "broken" and String(r.get("prev_state", "")) != "broken":
		gear.unequip(gear.slot_of(it.item_id))
		_say(broke % it.display_name)
	elif String(r.get("state", "")) != String(r.get("prev_state", "")):
		_hand_sig = ""


## Struck from his hand: it lies at his feet until he takes it up again.
func disarmed() -> void:
	var it := gear.in_hand() if gear != null else null
	if it != null:
		drop(it.item_id)
		_say("Your %s is struck from your hand!" % it.display_name)


# ------------------------------------------------------------------------------------------- on the ground

func drop(iid: int) -> Dictionary:
	var actor: RigActor = host.get("player_actor")
	if actor == null or not is_instance_valid(actor) or gear == null:
		return {"ok": false}
	var at := actor.global_position + Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw)) * 0.8
	var heap := ""
	for h: Dictionary in gear.heaps():
		if _heap_at(h).distance_to(at) < 0.9 and (h["items"] as Array).size() < 12:
			heap = String(h["id"])
	var s: ValleySession = host.get("session")
	return gear.drop(iid, {"settlement": RealmRng.to_hex64(s.active_settlement_id) if s != null else "", "mm": [roundi(at.x * 1000.0), roundi(at.y * 1000.0), roundi(at.z * 1000.0)]}, heap)


static func _heap_at(h: Dictionary) -> Vector3:
	var mm: Variant = (h.get("place", {}) as Dictionary).get("mm", [])
	return Vector3(float(mm[0]), float(mm[1]), float(mm[2])) / 1000.0 if mm is Array and (mm as Array).size() == 3 else Vector3(INF, 0.0, 0.0)


func heap_near(pos: Vector3) -> Dictionary:
	var best := {}
	var best_d := HEAP_REACH_M
	for h: Dictionary in (gear.heaps() if gear != null else []):
		var d := _heap_at(h).distance_to(pos)
		if d < best_d:
			best_d = d
			best = h
	return best


func candidate(pos: Vector3) -> Dictionary:
	var h := heap_near(pos)
	if h.is_empty() or (h["items"] as Array).is_empty():
		return {}
	var items: Array = h["items"]
	var words := (items[0] as ItemModel).display_name if items.size() == 1 else "your things"
	var at := _heap_at(h)
	return {"id": "heap:" + String(h["id"]), "kind": "gear_heap", "ref": String(h["id"]), "pos": Vector3(at.x, pos.y, at.z),
		"reach": HEAP_REACH_M, "fixed": true, "name": words}


func take_heap(heap_id: String) -> int:
	var n := 0
	for it: ItemModel in gear.ledger.list_away(slot, heap_id):
		if bool(gear.take_up(it.item_id).get("ok", false)):
			n += 1
			if GearCatalog.kind(it) == &"weapon" and gear.in_hand() == null:
				gear.equip(it.item_id)
	if n > 0:
		_say("You take up %s." % ("it" if n == 1 else "your things"))
	return n


## Dropped things lie where they fell, drawn with their own models; cloth and small things as a tied bundle.
func _sync_heaps() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var world: Node3D = host.get("world")
	if world == null or not is_instance_valid(world):
		return
	var seen := {}
	for h: Dictionary in gear.heaps():
		var id := String(h["id"])
		var sig := ",".join((h["items"] as Array).map(func(it: ItemModel) -> String: return str(it.item_id)))
		seen[id] = true
		var old: Node3D = _heap_nodes.get(id, null)
		if old != null and is_instance_valid(old) and String(old.get_meta(&"sig", "")) == sig:
			continue
		if old != null and is_instance_valid(old):
			old.queue_free()
		var n := heap_node(h["items"])
		n.set_meta(&"sig", sig)
		world.add_child(n)
		n.global_position = _heap_at(h)
		_heap_nodes[id] = n
	for id: String in _heap_nodes.keys():
		if not seen.has(id):
			if is_instance_valid(_heap_nodes[id]):
				(_heap_nodes[id] as Node3D).queue_free()
			_heap_nodes.erase(id)


## Things laid on the ground: weapons and shields flat on their sides, each a little turned from the last.
static func heap_node(items: Array) -> Node3D:
	var root := Node3D.new()
	root.name = "DroppedThings"
	var loose := 0
	for i in items.size():
		var it: ItemModel = items[i]
		var n: Node3D = null
		match GearCatalog.kind(it):
			&"weapon":
				var v := GearCatalog.weapon_view(it)
				if String(v["archetype"]) != WeaponLoadoutController.UNARMED:
					n = WeaponMeshFactory.build_item(String(v["model"]), String(v["archetype"]), String(v["material_tier"]))
			&"shield":
				n = WeaponMeshFactory.build_shield_item(it.base_id, WeaponMeshFactory.map_shield_id_to_kind(it.base_id), GearCatalog.tier_of(it))
		if n == null:
			loose += 1
			continue
		var flat := Basis(Vector3.RIGHT, PI * 0.5) if GearCatalog.kind(it) == &"weapon" else Basis(Vector3.RIGHT, -PI * 0.5)
		if GearCatalog.kind(it) == &"weapon":
			flat = flat * Basis(Vector3.UP, PI * 0.5)       # the flat of the blade on the grass
		var turn := Basis(Vector3.UP, 0.55 * float(i) + float(it.look_seed % 100) * 0.03)
		n.transform = Transform3D(turn * flat, Vector3(0.12 * float(i % 3), 0.035 + 0.03 * float(i), 0.10 * float(i / 3)))
		root.add_child(n)
	if loose > 0:
		root.add_child(bundle_mesh())
	return root


static func bundle_mesh() -> MeshInstance3D:
	var vol := VoxelVolume.new()
	var pal := VoxelPalette.new(&"people")
	GearLayers.register_groups(pal)
	vol.create(Vector3i(8, 6, 7))
	pal.apply_to(vol)
	var cloth: Array = pal.groups[&"gear_undyed"]
	var cord: Array = pal.groups[&"gear_leather"]
	for z in 7:
		for y in 6:
			for x in 8:
				var d := Vector3((x - 3.5) / 3.6, (y - 2.0) / 2.6, (z - 3.0) / 3.2).length()
				if y == 5:
					if absi(x * 2 - 7) <= 1 and absi(z - 3) <= 1:
						vol.set_voxel(x, y, z, int(cloth[0]))
				elif d <= 1.0:
					vol.set_voxel(x, y, z, int(cord[1]) if y == 4 or x == 3 else int(cloth[(x + z) % 3]))
	var m := MeshInstance3D.new()
	m.name = "Bundle"
	m.mesh = vol.build_mesh(Vector2i.ZERO, Vector2i(8, 7), 1.0 / 24.0, Vector3(-4.0, 0.0, -3.5))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	m.material_override = mat
	return m
