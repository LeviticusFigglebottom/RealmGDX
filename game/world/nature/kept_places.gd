class_name KeptPlaces
## A journey saved by a game with other plants is opened by this one: Belorgard's trees and shrubs may stand elsewhere than they did
## when he laid his things down. Where he stood, where his horse stood and where his things lie, no plant takes root in that
## journey, not later either (ValleySession.kept_places, in the save). One's own plants of today need none of it.
## Whoever changes where Belorgard's plants stand raises REV by one.

const REV := 1
const BODY_M := 0.4
const MOVED_M := 1.9             # as far as ValleyWorld.settled may set him down from where he was
const TREE_M := 2.6              # from the middle of a trunk: a metre to walk, and an old oak's foot
const SHRUB_M := 1.9


## Asked once a load, when the ground is there and the plants are not: takes up what the save says if its plants were older ones.
static func take_up(session: ValleySession, ground: Object) -> void:
	if session.plants_rev >= REV:
		return
	session.plants_rev = REV
	for p: Vector3 in of_save(session):
		var moved: bool = bool(ground.call(&"ground_moved_since", p.x, p.z))
		session.kept_places.append(Vector3(p.x, p.z, BODY_M + (MOVED_M if moved else 0.0)))


## Every place in the save where a hero, a horse or a laid-down thing is, in the valley.
static func of_save(session: ValleySession) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if session.player_save != null:
		for d: Dictionary in session.player_save.restored_slots.values():
			if not bool(d.get("in_dungeon", false)) and int(d.get("hamlet_idx", 0)) == 0:
				out.append(ValleyEconomySave.player_pos(d))
	var mounts := ValleyMountSave.adapter_of(session)
	if mounts != null:
		for m: Dictionary in mounts.restored.values():
			for h: Dictionary in m.get("horses", []):  # theme-lint: ok (the save's own key)
				if String(h.get("state", "")) != "stabled":
					out.append(ValleyMountSave.horse_pos(h))
	var ledger: ItemLedger = session.m9_world.item_ledger if session.m9_world != null else null
	for slot: int in (session.game_session.active_slot_ids() if ledger != null and session.game_session != null else []):
		var things: Dictionary = ledger.slot_state(slot).get("containers", {})
		for id: String in things:
			if id.begins_with("ground."):
				var mm: Variant = ((things[id] as Dictionary).get("place", {}) as Dictionary).get("mm", [])
				if mm is Array and (mm as Array).size() == 3:
					out.append(Vector3(float(mm[0]), float(mm[1]), float(mm[2])) / 1000.0)
	return out


static func bars(kept: Array[Vector3], x: float, z: float, tree: bool) -> bool:
	for k: Vector3 in kept:
		if Vector2(x - k.x, z - k.y).length() < k.z + (TREE_M if tree else SHRUB_M):
			return true
	return false


static func to_save(kept: Array[Vector3]) -> Array:
	return kept.map(func(k: Vector3) -> Array: return [roundi(k.x * 100.0), roundi(k.y * 100.0), roundi(k.z * 100.0)])


static func from_save(rows: Variant) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for r: Variant in (rows if rows is Array else []):
		if r is Array and (r as Array).size() == 3:
			out.append(Vector3(float(r[0]), float(r[1]), float(r[2])) / 100.0)
	return out
