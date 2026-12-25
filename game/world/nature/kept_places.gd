class_name KeptPlaces
## A journey saved by a game with other plants is opened by this one: trees and shrubs, Belorgard's and the country's, may stand elsewhere than they did
## when he laid his things down. Where he stood, where his horse stood and where his things lie, no plant takes root in that
## journey, not later either (ValleySession.kept_places, in the save). One's own plants of today need none of it.
## Whoever changes where Belorgard's or the country's plants stand raises REV by one.

const REV := 2                    # 2 (25 December): the country asks too; clearings, reeds and bodies of places came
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
		_keep(session, Vector3(p.x, p.z, BODY_M + (MOVED_M if moved else 0.0)))
	for g: Vector3 in _grounds(session, int(ground.get(&"settlement_id"))):
		_keep(session, g)


## Once each, though the same thing has lain there since an older game took it up.
static func _keep(session: ValleySession, k: Vector3) -> void:
	for had: Vector3 in session.kept_places:
		if Vector2(had.x - k.x, had.y - k.y).length() + k.z <= had.z + 0.02:
			return
	session.kept_places.append(k)


## Every place in the save where a hero, a horse or a laid-down thing is, in the valley and in the country; for one who was saved down in
## a dungeon, where its mouth lets him out.
static func of_save(session: ValleySession) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if session.player_save != null:
		for d: Dictionary in session.player_save.restored_slots.values():
			if bool(d.get("in_dungeon", false)):
				var mm0: Variant = (d["mouth"] as Dictionary).get("pos_mm") if d.get("mouth") is Dictionary else null
				if mm0 is Array and (mm0 as Array).size() == 3:
					out.append(Vector3(float(mm0[0]), float(mm0[1]), float(mm0[2])) / 1000.0)
			elif int(d.get("hamlet_idx", 0)) == 0 or String(d.get("frame", "valley")) == "country":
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


## The ground of what he owns, [x, z, radius]: the stables his horse is kept in, the plot he bought (it stands in its own town's valley only).
static func _grounds(session: ValleySession, town: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var home := str(town)
	var mounts := ValleyMountSave.adapter_of(session)
	for m: Dictionary in (mounts.restored.values() if mounts != null else []):
		var at := {}
		var all: Array = []
		var known: Dictionary = m.get("stables", {})
		for t: String in known:                       # another town's own valley is not this ground, a stable out in the country is
			var p := Vector3(float(known[t][0]), 0.0, float(known[t][2])) / 1000.0
			if t == home or maxf(absf(p.x), absf(p.z)) > 256.0:
				all.append({"pos": p, "yaw": float(known[t][3]) / 1000.0})
		if known.is_empty():
			for h: Dictionary in m.get("horses", []):  # theme-lint: ok (the save's own key)
				if String(h.get("state", "")) == "stabled":
					at = ValleyMounts.stable_of_horse(h)
		if not at.is_empty():
			all.append(at)
		for st: Dictionary in all:
			var fp := ValleyGroundedProps.footprint_of(String(MountData.stable().get("prop", "belorgard_stable")))
			var c: Vector3 = Transform3D(Basis(Vector3.UP, float(st["yaw"])), st["pos"]) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
			out.append(Vector3(c.x, c.z, fp.size.length() * 0.5))
	var plots := ValleyHomesteadSave.adapter_of(session)
	for d: Dictionary in (plots.restored.values() if plots != null else []):
		if d.has("at") and int(d.get("settlement", 0)) == town:
			var sz: Array = (ValleyHomestead.cfg().get("plot", {}) as Dictionary).get("size", [13.0, 11.0])
			out.append(Vector3(float(d["at"][0]) / 1000.0, float(d["at"][2]) / 1000.0, Vector2(float(sz[0]), float(sz[1])).length() * 0.5))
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
