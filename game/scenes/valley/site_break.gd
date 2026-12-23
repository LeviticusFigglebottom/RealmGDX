class_name SiteBreak
extends RefCounted
## Doors, crates and barrels of a site dungeon under the hero's blows (data/combat/destruction.json `places`). An axe, a
## hammer or a halberd breaks a shut wooden door that wants a key or is barred from the other side; a sword does not. Every
## blow is heard, and who hears it comes: that is the price of having no key. Crates and barrels give to anything, and some
## hold a small thing. What is broken stays broken for everyone, over the CommandBus and in the save.
## DungeonFight asks `row_near` when no foe is in reach of the swing, and hands the landed blow to `blow`.

const NEAR_COS := 0.6             # how far off the line of his face a thing may stand
const SEEN_M := 0.25              # the row's body: this far into the wood, so that the edge stops at its face


static func rules() -> Dictionary:
	return CombatData.combat("destruction").get("places", {})


## What one blow does to a thing of `cls` (vs_type classes) with weapon `wid`: `dir` &"thrust" uses its thrust.
static func work(wid: String, dir: StringName, cls: String) -> float:
	var w := CombatData.weapon(wid)
	if w.is_empty():
		w = CombatData.weapon("wpn.unarmed.fists")
	var prof: Dictionary = w.get("thrust", {}) if dir == &"thrust" and w.has("thrust") else w.get("swing", w.get("thrust", {}))
	var vs: Dictionary = CombatData.combat("destruction").get("vs_type", {})
	var sum := 0.0
	var got := 0.0
	for t: Variant in prof:
		var share := float(prof[t])
		var k: Variant = (vs.get(String(t), {}) as Dictionary).get(cls, 0.0)
		sum += share
		got += share * (float(k) if k is float or k is int else 0.0)
	return float(w.get("voxel_power", 0.2)) * got / sum if sum > 0.0 else 0.0


## The things of slot `slot` still whole that a blow may break: [{id, kind, lo, hi}] (absolute cells, hi exclusive).
static func things(sd: ValleySiteDungeons, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not sd.slots.has(slot):
		return out
	var st: Dictionary = sd.slots[slot]
	var cleared: Dictionary = st.cleared
	for b: Dictionary in (st.built as Dictionary).get("blockers", []):
		if String(b.kind) == "door" and not cleared.has(String(b.id)):
			out.append(b)
	for b: Dictionary in (st.built as Dictionary).get("breakables", []):
		if not cleared.has(String(b.id)):
			out.append(b)
	return out


## The nearest of them before the hero, as DungeonFight's target rows are ({} = none): a slim body at the face of the wood.
static func row_near(sd: ValleySiteDungeons, slot: int, hero: Vector3, face: Vector3, reach: float) -> Dictionary:
	var best := {}
	var best_d := reach
	for b: Dictionary in things(sd, slot):
		var origin: Vector3i = ((sd.slots[slot] as Dictionary).built as Dictionary).get("origin", Vector3i.ZERO)
		var lo := sd.cell_world(slot, Vector3((b.lo as Vector3i) - origin))
		var hi := sd.cell_world(slot, Vector3((b.hi as Vector3i) - origin))
		if hero.y > hi.y or hero.y + 1.6 < lo.y:
			continue
		var at := Vector3(clampf(hero.x, lo.x, hi.x), lo.y, clampf(hero.z, lo.z, hi.z))
		var to := Vector3(at.x - hero.x, 0.0, at.z - hero.z)
		var d := to.length()
		var dir := to / d if d > 0.05 else face
		if d > best_d or dir.dot(face) < NEAR_COS:
			continue
		best_d = d
		var h := minf(hi.y - lo.y, 1.9)
		best = {id = String(b.id), thing = String(b.kind), valid = true, feet = at + dir * SEEN_M, point = at + Vector3(0.0, minf(h * 0.7, 1.1), 0.0),
			radius = SEEN_M, height = h, yaw = 0.0, name = ""}
	return best


## A blow of weapon `wid` lands on thing `row` at `at`. Returns {bites, broken, first, found, share (of it still whole)}.
static func blow(sd: ValleySiteDungeons, slot: int, player_slot: int, row: Dictionary, wid: String, dir: StringName, heavy: bool) -> Dictionary:
	var R := rules()
	var kind := String(row.get("thing", ""))
	var T: Dictionary = R.get(kind, {})
	var out := {bites = false, broken = false, found = "", share = 1.0}
	if T.is_empty() or not sd.slots.has(slot):
		return out
	var st: Dictionary = sd.slots[slot]
	var id := String(row.id)
	if (st.cleared as Dictionary).has(id):
		return out
	var w := work(wid, dir, String(T.get("class", "timber")))
	hear(st, sd, slot, row.point as Vector3, player_slot, float(T.get("noise_m", 6.0)))
	if w < float(T.get("bites", 0.0)):
		return out
	out.bites = true
	var whole := float(T.get("whole", 1.0))
	var dents: Dictionary = st.get_or_add("dents", {})
	var done := w * (float(R.get("heavy", 1.5)) if heavy else 1.0)
	if kind != "door":
		done = maxf(done, whole * float(R.get("least_blows_share", 0.25)))
	dents[id] = float(dents.get(id, 0.0)) + done
	out.share = clampf(1.0 - float(dents[id]) / whole, 0.0, 1.0)
	if float(dents[id]) < whole - 0.001:
		return out
	out.broken = _break(sd, st, slot, player_slot, id, kind)
	if bool(out.broken):
		hear(st, sd, slot, row.point as Vector3, player_slot, float(T.get("noise_broken_m", 12.0)))
		if kind != "door":
			out.found = _found(sd, String(st.site_id), player_slot, id)
	return out


## Over the bus, as the key would have done it; then the wood is gone from the level.
static func _break(sd: ValleySiteDungeons, st: Dictionary, slot: int, player_slot: int, id: String, kind: String) -> bool:
	var session: Object = sd.world.get(&"session")
	var steps: Array = [["break_thing", id]]
	if kind == "door":
		var what := id.get_slice(":", 0)
		var ref := id.substr(what.length() + 1)
		if what == "oneway":
			steps = [["open_oneway", ref]]
			if String(((st.plan as Dictionary).get("mission", {}) as Dictionary).get("shortcut", {}).get("edge", "")) == ref:
				steps.append(["open_shortcut", ""])
		else:
			steps = [["open_lock", ref]]
	for s: Array in steps:
		var r: Variant = session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress", {site_id = String(st.site_id), action = String(s[0]), arg = s[1]})
		if not (r is Dictionary) or not bool((r as Dictionary).get("ok", false)):
			return false
	return sd.sync_blockers(slot).has(id)


## Whoever stands within `m` of it and has not noticed anybody yet comes to see.
static func hear(st: Dictionary, sd: ValleySiteDungeons, slot: int, at: Vector3, player_slot: int, m: float) -> int:
	var foes: Variant = st.get("bestiary", null)
	if not (foes is DungeonBestiary) or not is_instance_valid(foes):
		return 0
	var n := 0
	for rec: Dictionary in (foes as DungeonBestiary).occupants:
		if bool(rec.alive) and not bool(rec.awake) and int(rec.get("called_slot", -1)) < 0 and (foes as DungeonBestiary).cell_to_world(rec.cell).distance_to(at) <= m:
			rec.called_slot = player_slot
			n += 1
	return n


## What lay in it: the same thing for the same crate in the same world. "" for nothing.
static func _found(sd: ValleySiteDungeons, site_id: String, player_slot: int, id: String) -> String:
	var H: Dictionary = rules().get("holds", {})
	var session := sd.world.get(&"session") as ValleySession
	var pool: Array = H.get("things", [])
	if session == null or pool.is_empty() or session.m9_world == null:
		return ""
	var who := RealmRng.hash_string("%s|%s|%d" % [site_id, id, session.world_seed]) & 0x7FFFFFFFFFFF
	if who % 100 >= int(H.get("share_pct", 0)):
		return ""
	var ctx := GearMaker.context(session, who, "poor")
	var b := LootBody.new()
	b.session = session
	b.items = ItemSources.make_all([{"base": String(pool[(who / 100) % pool.size()]), "opts": {}, "salt": 0}], session.m9_world.item_ledger.data, ctx)
	for it: ItemModel in b.items:
		it.owner_of_record = 0
	var names: Array = b.take_all(player_slot).get("names", [])
	return String(names[0]) if not names.is_empty() else ""
