class_name SiteDoors
extends RefCounted
## A wooden door he has opened can be shut behind him again, and opened again, from either side and in a fight as well
## (lead: "shutting one behind you is a tactic"). The leaf goes back into the level as it stood, with every gash in it. It
## never closes on anybody or anything: hero, companion, foe, body or dropped thing in the frame, and it stays open and says
## so. What the door cuts off finds its way round it, or comes to it: who has hands opens it after a moment, a heavy beast
## beats it down, a wolf gives him up (DungeonBestiary asks `worked` through its `door_hand`; how each kind meets a door is
## in data/combat/destruction.json `places.shut`). An unlocked door is never locked by this, so nobody is ever shut in.
##
## `in_the_way` and `leaf_kept`/`leaf_back` know nothing of dungeons but a volume and a box: a house door may use them too.

const REACH_M := 1.7             # flat, from the wood
const ASIDE_M := 0.7             # out of a fight, whatever else is in reach goes first by this much: he walks through doors all day
const LEDGER_SLOTS := 8            # players whose heaps are asked for
const CLEAR_M := 0.06            # of air wanted round the leaf


static func rules() -> Dictionary:
	return SiteBreak.rules().get("shut", {})


static func words(what: String) -> String:
	return String((rules().get("text", {}) as Dictionary).get(what, ""))


# ------------------------------------------------------------------ the leaf

## The voxels of the box, z then y then x; empty when nothing stands in it.
static func leaf_kept(vol: VoxelVolume, lo: Vector3i, hi: Vector3i) -> PackedInt32Array:
	var out := PackedInt32Array()
	var any := false
	for z in range(lo.z, hi.z):
		for y in range(lo.y, hi.y):
			for x in range(lo.x, hi.x):
				var v := vol.get_voxel(x, y, z)
				any = any or v != 0
				out.append(v)
	return out if any else PackedInt32Array()


## Puts it back, only where there is air now.
static func leaf_back(vol: VoxelVolume, lo: Vector3i, hi: Vector3i, leaf: PackedInt32Array) -> void:
	var i := 0
	for z in range(lo.z, hi.z):
		for y in range(lo.y, hi.y):
			for x in range(lo.x, hi.x):
				if i < leaf.size() and leaf[i] != 0 and vol.get_voxel(x, y, z) == 0:
					vol.set_voxel(x, y, z, leaf[i])
				i += 1


## Does a body of `radius` and `height` whose feet are at `feet` stand in box lo..hi (metres)?
static func stands_in(feet: Vector3, radius: float, height: float, lo: Vector3, hi: Vector3) -> bool:
	if feet.y >= hi.y or feet.y + height <= lo.y:
		return false
	return Vector2(feet.x - clampf(feet.x, lo.x, hi.x), feet.z - clampf(feet.z, lo.z, hi.z)).length() < radius + CLEAR_M


## Whether any solid body but `but` touches the box lo..hi (metres).
static func in_the_way(space: PhysicsDirectSpaceState3D, lo: Vector3, hi: Vector3, but: Array[RID]) -> bool:
	if space == null:
		return false
	var box := BoxShape3D.new()
	box.size = (hi - lo).abs() + Vector3(CLEAR_M, -0.12, CLEAR_M) * 2.0          # (not the floor it stands on)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = Transform3D(Basis.IDENTITY, (lo + hi) * 0.5)
	q.collision_mask = 0xFFFFFFFF
	q.exclude = but
	return not space.intersect_shape(q, 1).is_empty()


# ------------------------------------------------------------------ the doors of a level

static func is_door(b: Dictionary) -> bool:
	return String(b.get("kind", "")) == "door"


static func _site(sd: ValleySiteDungeons, slot: int) -> Dictionary:
	var save := ValleySiteDungeons.save_of(sd.world.get(&"session"))
	return save.site_state(String((sd.slots[slot] as Dictionary).site_id)) if save != null else {}


## Has the door been unlocked (or lifted from its far side), and is it still a door?
static func may_swing(site: Dictionary, id: String) -> bool:
	var ref := id.get_slice(":", 1)
	var set_name := {"lock": "locks_opened", "oneway": "oneways_opened"}.get(id.get_slice(":", 0), "") as String
	return set_name != "" and (site.get(set_name, []) as Array).has(ref) and not (site.get("broken", []) as Array).has(id)


static func is_shut(site: Dictionary, id: String) -> bool:
	return (site.get("shut", []) as Array).has(id) and may_swing(site, id)


## [lo, hi] of blocker `b` in the world (m).
static func box_of(sd: ValleySiteDungeons, slot: int, b: Dictionary) -> Array[Vector3]:
	var origin: Vector3i = ((sd.slots[slot] as Dictionary).built as Dictionary).get("origin", Vector3i.ZERO)
	var a := sd.cell_world(slot, Vector3((b.lo as Vector3i) - origin))
	var z := sd.cell_world(slot, Vector3((b.hi as Vector3i) - origin))
	return [a.min(z), a.max(z)]


static func door(sd: ValleySiteDungeons, slot: int, id: String) -> Dictionary:
	for b: Dictionary in ((sd.slots[slot] as Dictionary).built as Dictionary).get("blockers", []):
		if String(b.id) == id and is_door(b):
			return b
	return {}


## The nearest door in reach of somebody at `w` that swings, as ValleySiteDungeons.nearest_use rows are, with how far it is.
static func near(sd: ValleySiteDungeons, slot: int, w: Vector3, reach := REACH_M) -> Dictionary:
	var best := {}
	var best_d := reach
	var site := _site(sd, slot)
	for b: Dictionary in ((sd.slots[slot] as Dictionary).built as Dictionary).get("blockers", []):
		if not is_door(b) or not may_swing(site, String(b.id)):
			continue
		var box := box_of(sd, slot, b)
		if w.y >= box[1].y or w.y + 1.7 <= box[0].y:
			continue
		var at := Vector3(clampf(w.x, box[0].x, box[1].x), w.y, clampf(w.z, box[0].z, box[1].z))
		var d := Vector2(at.x - w.x, at.z - w.z).length()
		var shut := is_shut(site, String(b.id))
		if d < best_d and (shut or d > 0.2):                 # (in the frame himself he is offered nothing)
			best_d = d
			best = {kind = "d", id = "d|" + String(b.id), pos = at, shut = shut, d = d}
	return best


## Does something shut that one cannot see through (a door, a seal, a secret wall) stand between `from` and `to`? No word
## for what lies behind it (lead: "Make it safe" stood on the screen before a shut door). `own`: the point's own blocker.
static func barred(sd: ValleySiteDungeons, slot: int, from: Vector3, to: Vector3, own := "") -> bool:
	var st: Dictionary = sd.slots[slot]
	for b: Dictionary in (st.built as Dictionary).get("blockers", []):
		if not (String(b.get("kind", "")) in ["door", "seal", "secret"]) or String(b.id) == own or (st.cleared as Dictionary).has(String(b.id)):
			continue
		var box := box_of(sd, slot, b)
		if AABB(box[0], box[1] - box[0]).intersects_segment(from + Vector3.UP * 0.9, Vector3(to.x, maxf(to.y, box[0].y) + 0.3, to.z)) != null:
			return true
	return false


## Why the door cannot shut now: "" | "somebody" | "something".
static func held_open(sd: ValleySiteDungeons, slot: int, id: String) -> String:
	var b := door(sd, slot, id)
	var st: Dictionary = sd.slots[slot]
	var box := box_of(sd, slot, b)
	var foes: Variant = st.get("bestiary", null)
	if foes is DungeonBestiary and is_instance_valid(foes):
		for rec: Dictionary in (foes as DungeonBestiary).occupants:
			var alive := bool(rec.alive)
			if stands_in((foes as DungeonBestiary).cell_to_world(rec.cell), maxf(float(rec.radius), 0.35), 1.8 if alive else 0.5, box[0], box[1]):
				return "somebody" if alive else "something"
	for at: Vector3 in _dropped(sd):
		if stands_in(at, 0.3, 0.3, box[0], box[1]):
			return "something"
	var n: Node3D = st.node
	if n.is_inside_tree():
		var own: Array[RID] = []
		var level := n.get_node_or_null(^"DungeonCollision") as CollisionObject3D
		if level != null:
			own.append(level.get_rid())
		if in_the_way(n.get_world_3d().direct_space_state, box[0], box[1], own):
			return "somebody"
	return ""


## Where the heaps lie that anybody has put down.
static func _dropped(sd: ValleySiteDungeons) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var session := sd.world.get(&"session") as ValleySession
	if session == null or session.m9_world == null or session.m9_world.item_ledger == null:
		return out
	for who in LEDGER_SLOTS:
		if not session.m9_world.item_ledger.is_slot_active(who):
			continue
		var s: Dictionary = session.m9_world.item_ledger.slot_state(who)
		for cid: String in s.get("containers", {}):
			if cid.begins_with("ground."):
				var mm: Variant = (((s["containers"] as Dictionary)[cid] as Dictionary).get("place", {}) as Dictionary).get("mm", [])
				if mm is Array and (mm as Array).size() == 3:
					out.append(Vector3(float(mm[0]), float(mm[1]), float(mm[2])) / 1000.0)
	return out


## Shuts the door that stands open, or opens the one that was shut, for `player_slot` or whoever else has hands (a
## companion, a foe: `player_slot` is then the player whose dungeon it is). As ValleySiteDungeons.use_point answers.
static func work(sd: ValleySiteDungeons, slot: int, player_slot: int, id: String, by_foe := false) -> Dictionary:
	var out := {ok = false, why = "no_such_point", opened = [], events = [], results = [], text = "", shut = false}
	if not sd.slots.has(slot) or door(sd, slot, id).is_empty():
		return out
	var site := _site(sd, slot)
	if not may_swing(site, id):
		return out
	var shut := is_shut(site, id)
	if not shut:
		var why := held_open(sd, slot, id)
		if why != "":
			out.why = "held_open"
			out.text = words(why)
			return out
	if not SiteBreak._said(sd, sd.slots[slot], player_slot, "open_door" if shut else "shut_door", id):
		out.why = "refused"
		return out
	out.opened = sd.sync_blockers(slot)
	out.ok = true
	out.why = ""
	out.shut = not shut
	var box := box_of(sd, slot, door(sd, slot, id))
	if not by_foe:
		SiteBreak.hear(sd.slots[slot], sd, slot, (box[0] + box[1]) * 0.5, player_slot, float(rules().get("noise_m", 0.0)))
	sd.door_worked.emit(slot, id, "shut" if out.shut else "open", (box[0] + box[1]) * 0.5)
	return out


## A foe at a shut door: he opens it, or the beast throws itself at it. True when the way is free.
static func worked(sd: ValleySiteDungeons, slot: int, id: String, rec: Dictionary, act: StringName, force: float) -> bool:
	var st: Dictionary = sd.slots.get(slot, {})
	var b := door(sd, slot, id) if not st.is_empty() else {}
	if b.is_empty() or not is_shut(_site(sd, slot), id):
		return true
	var player_slot := maxi(int((rec.ai as MonsterAI).target_slot), 0)
	if act == &"open":
		return bool(work(sd, slot, player_slot, id, true).ok)
	var box := box_of(sd, slot, b)
	var mid := (box[0] + box[1]) * 0.5
	var dents: Dictionary = st.get_or_add("dents", {})
	var whole := float((SiteBreak.rules().get("door", {}) as Dictionary).get("whole", 6.0))
	dents[id] = float(dents.get(id, 0.0)) + force
	if float(dents[id]) < whole - 0.001:
		var foe := (st.bestiary as DungeonBestiary).cell_to_world(rec.cell)
		var at := Vector3(clampf(foe.x, box[0].x, box[1].x), box[0].y, clampf(foe.z, box[0].z, box[1].z))
		var into := Vector3(at.x - foe.x, 0.0, at.z - foe.z).normalized()
		SiteBreak.notch(sd, slot, {id = id, point = at + Vector3.UP * 1.0, feet = at + Vector3.UP * 1.0 + into * 0.2}, 1.0 - float(dents[id]) / whole)
		sd.door_worked.emit(slot, id, "beaten", mid)
		return false
	if not SiteBreak._break(sd, st, slot, player_slot, id, "door"):
		return false
	sd.door_worked.emit(slot, id, "broken", mid)
	return true


## The people of the level learn which doors stand shut now that they may open.
static func tell(sd: ValleySiteDungeons, slot: int, shut_now: Array) -> void:
	var st: Dictionary = sd.slots[slot]
	var foes: Variant = st.get("bestiary", null)
	if not (foes is DungeonBestiary) or not is_instance_valid(foes):
		return
	var best := foes as DungeonBestiary
	var origin: Vector3i = (st.built as Dictionary).get("origin", Vector3i.ZERO)
	if not best.door_hand.is_valid():
		best.door_hand = func(id: String, rec: Dictionary, act: StringName, force: float) -> bool: return worked(sd, slot, id, rec, act, force)
	for id: String in shut_now:
		if not best.shut_by_hand.has(id):
			var b := door(sd, slot, id)
			best.door_shut(id, (b.lo as Vector3i) - origin, (b.hi as Vector3i) - origin, bool(b.get("bound", false)))
