class_name InnPresenter
extends RefCounted
## Turns the PersonStore's evening (schedule rows) into what the inn scene shows, re-using the existing reference
## patrons and VoxelNpc seated actions (no new art). Pure function of the store, so every client renders the same.
##
##   InnPresenter.patrons(store) -> [{person, pos (voxels), yaw, recipe, action, seat}]
##     The same shape as DungeonBuilder.anchors.patrons, plus `person` (the EntityId to bind dialogue / barks to).
##     Rebuild (or re-`setup`) a patron's VoxelNpc when its `action` changes (hourly; see `changed`).
##   InnPresenter.action_for(store, id) -> StringName      schedule activity -> VoxelNpc action
##   InnPresenter.changed(before, after) -> [person ids]   diff two patrons() lists
##
## Mapping (activities.json `action`): drink -> drink (mug), talk -> talk (mug), dice -> dice (dice),
## strum -> strum (lute), sleep -> sleep (eyes shut, head slumped, nothing held), serve -> wipe (the innkeeper,
## drawn by the scene's own bar code), watch -> drink-less standing watch (balcony guest, held none);
## patrol / go_home -> not present (absent from the list).

const NpcLookT := preload("res://world/plans/npc_look.gd")
const Layout := preload("res://people/inn_layout.gd")

const HELD := {&"drink": &"mug", &"talk": &"mug", &"dice": &"dice", &"strum": &"lute", &"sleep": &"none",
	&"wipe": &"mug", &"watch": &"none"}
## People whose body the scene already draws (the innkeeper behind the bar); listed with recipe {} so the
## integrator binds dialogue to the existing node instead of spawning a second one.
const SCENE_OWNED := [&"innkeeper"]


static func action_for(store: Object, id: int) -> StringName:
	var sc: Dictionary = store.schedule.get(id, {})
	if sc.is_empty() or int(store.persons[id].location) != int(store.venue):
		return &""
	var act := StringName(sc.get("activity", ""))
	for a: Dictionary in store.activities:
		if StringName(a.id) == act:
			return StringName(a.get("action", ""))
	return &""


static func patrons(store: Object) -> Array:
	var seats := Layout.seats()
	var out: Array = []
	var ids: Array = store.persons.keys()
	ids.sort()
	for id: int in ids:
		if store.is_player(id):
			continue
		var act := action_for(store, id)
		if act == &"":
			continue
		var ex: Dictionary = store.extra.get(id, {})
		var seat := StringName(ex.get("seat", ""))
		if not seats.has(seat):
			continue
		var look := StringName(ex.get("look", ""))
		var recipe := {}
		if not (look in SCENE_OWNED):
			recipe = NpcLookT.patron_recipe(look)
			if recipe.is_empty():
				continue
			recipe.action = act if act != &"watch" else &""
			recipe.held = HELD.get(act, recipe.get("held", &"none"))
			if act == &"sleep":
				recipe.eyes = &"shut"
				recipe.head_rest = recipe.get("head_rest", Vector3(1.05, 0.35, 0.1))
			else:
				recipe.erase("head_rest")
				if recipe.get("eyes", &"") == &"shut":
					recipe.erase("eyes")
		out.append({"person": id, "pos": seats[seat].pos, "yaw": seats[seat].yaw, "recipe": recipe, "action": act, "seat": seat})
	return out


static func changed(before: Array, after: Array) -> Array:
	var a := {}
	for e in before:
		a[int(e.person)] = e.action
	var out: Array = []
	for e in after:
		if a.get(int(e.person), &"<none>") != e.action:
			out.append(int(e.person))
		a.erase(int(e.person))
	for k in a:
		out.append(k)
	return out
