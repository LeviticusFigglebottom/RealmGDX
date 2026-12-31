class_name DbBarrow
extends ValleySiteDungeons
## Cloud DB (docs/cloud/db/HOME_SITE.md): the one dungeon every journey has, dungeon slot 0, seen as a site dungeon, so
## that what the site dungeons have (a boss with his fight, the hoard, the trophy, the save) works there without a copy.
##
## Slot 0 is built by its own grammar with the valley and stands on no roster: it has no plan. This is a view of it with
## one slot, HERE, and a plan just large enough for DbBossBook, SiteLoot, SiteDungeonStory and SiteDungeonSave (`plan`,
## marked `hosted`: DbBossLive then asks nothing of a level's furnishing). What the grammar built is not touched.
##   survey()   on the worker that builds it: where the boss waits, the room before his, the floor of the two
##   guests()   before the bestiary is set up: the boss as one body more, never part of the faction's own save
##   stand()    when it stands: his fight (DbBossLive), what is laid out and drawn for it (DbBarrowThings), the place's
##              two traps with their signs (DbBarrowTraps) and its one secret (DbBarrowSecret)
##   words_at() / interact()   the interact key below ground (LivingValley.site_dungeon_prompt / _interact)
## Saved where every site dungeon is (SiteDungeonSave, DUNG "site_dungeons", under the id home_site.json gives): a save
## from before this has no row for it and finds the boss on his seat.

const REFUGE := preload("res://world/dungeons/db/db_barrow_refuge.gd")
const DATA := "dungeons/db/home_site.json"
const TEXT := "dungeons/home_site.json"
const HERE := 0
const BOSS_UID := 900                # his number among the bodies: no faction has so many

static var _rules := {}
static var _rules_lock := Mutex.new()        # (the worker that builds the place reads them too)

var things: DbBarrowThings = null
var traps: DbBarrowTraps = null
var secret: DbBarrowSecret = null
var refuge: REFUGE = null           # the chamber with a door off one of the first halls
var found := {}                      # survey's answer


static func rules() -> Dictionary:
	_rules_lock.lock()
	if _rules.is_empty():
		var v: Variant = DataRoot.load_json(DATA)
		_rules = v if v is Dictionary else {}
	var out: Dictionary = _rules
	_rules_lock.unlock()
	return out


static func text() -> Dictionary:
	return ThemeData.table(TEXT)


static func site_id_of() -> String:
	return String(rules().get("site_id", ""))


static func hall_of(built: Dictionary) -> String:
	var p: Variant = built.get("plan", null)
	return String((p as DungeonGrammar.Plan).hero_room_id) if p is DungeonGrammar.Plan else ""


# ------------------------------------------------------------------ what the site dungeons ask of a plan

## The plan of the place grown from `seed_v`, its boss in room `hall`.
static func plan_for(seed_v: int, hall: String) -> Dictionary:
	var D := rules()
	var fac := String(D.get("faction", ""))
	return {site_id = String(D.get("site_id", "")), kind = String(D.get("kind", "")), faction = fac, seed = seed_v, tier = int(D.get("tier", 1)),
		hosted = true, has_boss = true, digest = "hosted:%d" % seed_v, levels = [{}], words = text().get("words", {}),
		learnt_from = D.get("learnt_from", []), mission = {rewards = []}, laid = _laid(D), adds_out = int(D.get("adds_out", 99)), next_add_s = float(D.get("next_add_s", 6.0)),
		occupants = {faction = fac, packs = [
			{role = "boss", level = 0, room = hall, species = String(D.get("boss_species", ""))},
			# (his household is a pack too, and no kill of it is told to the save: the boss's fall alone does not clear the place)
			{role = "guard", level = 0, room = hall, species = String(D.get("household", ""))}]}}


## What lies behind the secret, as a slice of the loot's manifest under the secret's own id (SiteLoot.after_progress).
static func _laid(D: Dictionary) -> Dictionary:
	var K: Dictionary = D.get("secret", {})
	return {String(K.get("id", "")): {room = String(K.get("id", "")), finds = K.get("finds", []), cp = int(K.get("cp", 0)), goods = []}} if K.has("id") else {}


## The plan of `site_id` when it is this place, {} for any other (ValleySession.record_site_dungeon_progress).
static func plan_in(session: Object, site_id: String) -> Dictionary:
	if site_id == "" or site_id != site_id_of():
		return {}
	var map: Variant = session.get(&"valley_map") if session != null else null
	if not (map is Object) or not (map as Object).has_method(&"dungeon_zone"):
		return {}
	var dz: Dictionary = (map as Object).call(&"dungeon_zone")
	return plan_for(int(dz.get("dungeon_seed", 4001)), "hero_room")   # theme-lint: ok (the grammar's own name for its last room)


static func near_in(session: Object) -> Dictionary:
	if session == null or not session.has_method(&"settlement_name"):
		return {}
	var id: Variant = session.get(&"active_settlement_id")
	return {name = String(session.call(&"settlement_name")), settlement_id = int(id) if id != null else 0}


# ------------------------------------------------------------------ on the worker

## Where things are in the place the grammar built, from its rooms, its passages and the walkable floor: {hall, before (the
## room a player comes through last), floor (the stand cells of the two), rooms (keyed by String), seat: {cell, yaw}}.
## `others`: the bodies already placed (DungeonOccupants.plan's rows).
static func survey(built: Dictionary, reach: Dictionary, others: Array) -> Dictionary:
	var p: DungeonGrammar.Plan = built["plan"]
	var hall := String(p.hero_room_id)
	var rooms := {}
	for rid: Variant in p.rooms.keys():
		rooms[String(rid)] = p.rooms[rid]
	var before := _room_before(p, hall)
	var out := {hall = hall, before = before, rooms = rooms, floor = _floor_of([rooms[hall], rooms[before]], reach), seat = {}}
	out["seat"] = _seat(p, rooms[hall], reach, others)
	out["rest"] = _rest(rooms[hall], reach, out.seat)
	out["traps"] = DbBarrowTraps.survey(p, rooms, reach, others)
	out["secret"] = DbBarrowSecret.survey(p, rooms, reach)
	out["refuge"] = REFUGE.survey(p, reach)
	return out


## The last room on the shortest way from the entrance to `hall` (one that is nobody's lair, when two are as near).
static func _room_before(p: DungeonGrammar.Plan, hall: String) -> String:
	var next := {}
	for c: Dictionary in p.corridors:
		var a := String(c["from"])
		var b := String(c["to"])
		(next.get_or_add(a, []) as Array).append(b)
		(next.get_or_add(b, []) as Array).append(a)
	var lairs: Array = p.lairs.values().map(func(x: Variant) -> String: return String(x))
	var start := String(p.entrance_room_id)
	var far := {start: 0}
	var line: Array = [start]
	while not line.is_empty():
		var at := String(line.pop_front())
		for n: String in next.get(at, []):
			if n != hall and not far.has(n):
				far[n] = int(far[at]) + 1
				line.append(n)
	var best := start
	var bd := 1 << 20
	var ids: Array = next.get(hall, [])
	ids.sort()
	for n: String in ids:
		if far.has(n):
			var d := int(far[n]) * 2 + (1 if lairs.has(n) else 0)
			if d < bd:
				bd = d
				best = n
	return best


static func _floor_of(boxes: Array, reach: Dictionary) -> Dictionary:
	var out := {}
	for q_v: Variant in reach:
		var q: Vector3i = q_v
		for r: Dictionary in boxes:
			var lo: Vector3i = r["lo"]
			var hi: Vector3i = r["hi"]
			if q.x >= lo.x and q.x < hi.x and q.z >= lo.z and q.z < hi.z and absi(q.y - int(r["floor_y"])) <= 6:
				out[q] = true
				break
	return out


static func _stands(reach: Dictionary, q: Vector3i) -> bool:
	for dy in range(-2, 3):
		if reach.has(q + Vector3i(0, dy, 0)):
			return true
	return false


static func _open_round(reach: Dictionary, q: Vector3i, r: int) -> bool:
	for k in 8:
		var a := TAU * float(k) / 8.0
		for f: float in [0.5, 1.0]:
			if not _stands(reach, q + Vector3i(roundi(cos(a) * r * f), 0, roundi(sin(a) * r * f))):
				return false
	return true


## Where the boss waits: on open floor of his hall, as far from the ways in as from_ways_m, his face to the nearest of them.
## A bier in the room (another lane's hero lies on it) has him stand before it.
static func _seat(p: DungeonGrammar.Plan, r: Dictionary, reach: Dictionary, others: Array) -> Dictionary:
	var K: Dictionary = rules().get("seat", {})
	var ways: Array[Vector3i] = []
	for e: Variant in r.get("exits", []):
		ways.append(e as Vector3i)
	if ways.is_empty():
		ways.append(p.entrance_pos)
	var lo: Vector3i = r["lo"]
	var hi: Vector3i = r["hi"]
	var fy := int(r["floor_y"])
	var open := roundi(float(K.get("open_m", 1.0)) * 16.0)
	var far := float(K.get("from_ways_m", 9.0)) * 16.0
	var apart := float(K.get("from_others_m", 1.6)) * 16.0
	var bier: Dictionary = r.get("bier", {})
	var want := Vector3.INF
	if not bier.is_empty():
		want = Vector3(bier["at"] as Vector3i) - Vector3(bier["toward"] as Vector3i) * 40.0
	var mid := (Vector3(lo) + Vector3(hi)) * 0.5
	var best := {}
	var bs := -INF
	for z in range(lo.z + open, hi.z - open, 4):
		for x in range(lo.x + open, hi.x - open, 4):
			var q := Vector3i(x, fy, z)
			if not reach.has(q) or not _open_round(reach, q, open):
				continue
			var near := INF
			var to := Vector3.ZERO
			for w: Vector3i in ways:
				var d := Vector2(w.x - x, w.z - z).length()
				if d < near:
					near = d
					to = Vector3(w - q)
			if near < 48.0 or others.any(func(o: Dictionary) -> bool: return Vector3(o["cell"] as Vector3i).distance_to(Vector3(q)) < apart):
				continue
			var s := minf(near, far) - Vector2(x - mid.x, z - mid.z).length() * 0.05
			if want.is_finite():
				s = -Vector2(x - want.x, z - want.z).length()
			if s > bs:
				bs = s
				best = {cell = q, yaw = atan2(to.x, to.z), chair = bier.is_empty()}
	return best


## Where his name may be spoken to him: by his seat, but in a hall with a bier out of reach of the stone and the chest there,
## whose words the key has for its own while he lives.
static func _rest(r: Dictionary, reach: Dictionary, seat: Dictionary) -> Vector3i:
	if seat.is_empty():
		return Vector3i.ZERO
	var home: Vector3i = seat.cell
	var bier: Dictionary = r.get("bier", {})
	if bier.is_empty():
		return home
	var off := (maxf(BarrowEnd.STONE_REACH_M, BarrowEnd.CHEST_REACH_M) + POINT_REACH_M + 0.2) * 16.0
	var lo: Vector3i = r["lo"]
	var hi: Vector3i = r["hi"]
	var best := home
	var bd := INF
	for q_v: Variant in reach:
		var q: Vector3i = q_v
		if q.x < lo.x + 8 or q.x >= hi.x - 8 or q.z < lo.z + 8 or q.z >= hi.z - 8 or absi(q.y - int(r["floor_y"])) > 4:
			continue
		var s: Vector3i = bier["stone"]
		var c: Vector3i = bier["chest"]
		if Vector2(q.x - s.x, q.z - s.z).length() < off or Vector2(q.x - c.x, q.z - c.z).length() < off:
			continue
		var d := Vector3(q).distance_to(Vector3(home)) + float(posmod(q.x * 7 + q.z * 13, 97)) * 0.0001     # (ties: the same one each time)
		if d < bd:
			bd = d
			best = q
	return best


# ------------------------------------------------------------------ on the main thread

## The body the bestiary is given beside the faction's own ([] when he is slain or gone, unless he is fielded dead for the
## thing that still lies there: SiteTrophy.with_alone).
func guests(p_found: Dictionary, seed_v: int, md: MonsterData) -> Array:
	found = p_found
	if (found.get("seat", {}) as Dictionary).is_empty():
		return []
	var pl := plan_for(seed_v, String(found.hall))
	var sid := String(pl.site_id)
	var save := save_of(world.get(&"session"))
	if save != null and (int(save.site_state(sid).get("boss_slain", 0)) != 0 or save.boss_settled(sid)) \
			and SiteTrophy.with_alone([], save, sid, pl).is_empty():
		return []
	var own := DbBossBook.body_of(pl)
	var sp := own if own != "" else String(DbBossBook.boss_pack(pl).species)
	var res: Dictionary = md.resolve_species(sp) if is_instance_valid(md) and md.loaded else {}
	return [{id = "site_%s#0" % SiteDungeonSave.pack_key(DbBossBook.boss_pack(pl)), uid = BOSS_UID, species = sp,
		display_name = String(res.get("display_name", sp.capitalize())), room_id = String(found.hall), matter = "",
		hoard = DungeonOccupants._hoard_of(res), cell = found.seat.cell, yaw = float(found.seat.yaw)}]


## The place stands under `root`, its bodies in `best`: the slot is filled as ValleySiteDungeons._commit fills one.
func stand(root: Node3D, best: DungeonBestiary, built: Dictionary, off: Vector3, seed_v: int, visuals: bool) -> void:
	if found.is_empty() or (found.get("seat", {}) as Dictionary).is_empty():
		return
	var hall := String(found.hall)
	var pl := plan_for(seed_v, hall)
	var session: Object = world.get(&"session")
	var near := near_in(session)
	var view := {volume = built["volume"], origin = built.get("origin", Vector3i.ZERO), entrance_pos = built["entrance_pos"], entry = String((built["plan"] as DungeonGrammar.Plan).entrance_room_id),
		kind = String(pl.kind), rooms = found.rooms, mission_points = {"boss": {pos = found.seat.cell, room = hall}, "rest": {pos = found.rest, room = hall}}, link_points = {}}
	var bodies := {}
	for g: Dictionary in best.guests:
		bodies[String(g.species)] = [[SiteDungeonSave.pack_key(DbBossBook.boss_pack(pl)), 1]]
	slots[HERE] = {site_id = String(pl.site_id), plan = pl, near = near, level = 0, built = view, local_off = off, node = root, root = root,
		rel = Vector3.ZERO, bestiary = best, pack_bodies = bodies}
	for rec: Dictionary in best.occupants:
		if String(rec.species) == String(rules().get("household", "")) and String(rec.room_id) == hall:
			rec["db_household"] = true
	best.combat_hit.connect(_on_site_hit.bind(HERE))
	# the fight is shown the two rooms it needs: what teaches lies in the one before his
	var two := view.duplicate()
	two["rooms"] = {hall: found.rooms[hall], String(found.before): found.rooms[String(found.before)]}
	var boss := DbBossLive.make(self, HERE, {level = 0, built = two, reach = found.get("floor", {})}, {site_id = pl.site_id, plan = pl, near = near}, best, session)
	if boss != null:
		root.add_child(boss)
		slots[HERE]["boss"] = boss
	things = DbBarrowThings.new()
	things.setup(self, root, visuals)
	if not (found.get("traps", {}) as Dictionary).is_empty():
		traps = DbBarrowTraps.new()
		traps.setup(self, root, best, found.traps, visuals)
	if not (found.get("secret", {}) as Dictionary).is_empty():
		secret = DbBarrowSecret.new()
		secret.setup(self, root, found.secret, visuals)
	if not (found.get("refuge", {}) as Dictionary).is_empty():
		refuge = REFUGE.new()
		refuge.setup(self, root, found.refuge, visuals)
	hush()
	found.erase("floor")


## Whoever carries a thing that quiets some dwellers (SiteLoot.quiets) is noticed by them later here too.
func hush() -> void:
	var best: DungeonBestiary = slots[HERE].bestiary
	for q: Dictionary in SiteLoot.quiets(world.get(&"session")):
		for rec: Dictionary in best.occupants:
			if (q.get("species", []) as Array).has(String(rec.species)) and not rec.has("wake_m"):
				rec["wake_m"] = DungeonBestiary.WAKE_M * clampf(float(q.get("mult", 1.0)), 0.3, 1.0)


func boss_live() -> DbBossLive:
	var b: Variant = (slots.get(HERE, {}) as Dictionary).get("boss", null)
	return b as DbBossLive if b is DbBossLive and is_instance_valid(b) else null


func is_here(w: Vector3) -> bool:
	return slots.has(HERE) and ValleyWorld.dungeon_slot_at(w) == HERE


## What is in reach of `w`: the boss's points (his book, his other way out, what he left), as a site level's are; else
## the traps' ("t|") and the secret's ("n|").
func nearest_use(slot: int, w: Vector3, _player_slot := 0, _in_fight := false, _look := Vector3.ZERO) -> Dictionary:
	if slot != HERE or not is_here(w) or at_mouth(HERE, w):
		return {}
	var best := {}
	var bd := INF
	var bl := boss_live()
	var pts := bl.use_points() if bl != null else {}
	var ids: Array = pts.keys()
	ids.sort()
	for id: Variant in ids:
		var d := (pts[id] as Vector3).distance_to(w)
		if d <= POINT_REACH_M and d < bd:
			bd = d
			best = {kind = "b", id = "b|" + String(id), pos = pts[id]}
	for more: Array in [["t", traps.use_points(w) if traps != null and is_instance_valid(traps) else {}], ["n", secret.use_points(w, _slot_here()) if secret != null and is_instance_valid(secret) else {}],
			["r", refuge.use_points(w) if refuge != null and is_instance_valid(refuge) else {}]]:
		var here: Dictionary = more[1]
		for id: String in here:
			var d := ((here[id] as Dictionary).pos as Vector3).distance_to(w)
			if d < bd:
				bd = d
				best = {kind = String(more[0]), id = "%s|%s" % [more[0], id], pos = (here[id] as Dictionary).pos}
	return best


## The player whose keys and HUD this scene has.
func _slot_here() -> int:
	var lv := world.get_parent() if world != null else null
	return int(lv.get(&"local_slot")) if lv != null and lv.get(&"local_slot") != null else 0


## The HUD's words for what is in reach of `w` ("" when nothing is).
func words_at(w: Vector3) -> String:
	var u := nearest_use(HERE, w)
	match String(u.get("kind", "")):
		"t": return traps.prompt(String(u.id).substr(2), _slot_here())
		"n": return secret.prompt(String(u.id).substr(2))
		"r": return refuge.prompt(String(u.id).substr(2))
	return use_prompt(HERE, u)


## The interact key at `w` by `player_slot`; true when something was in reach. `lv`: the scene that shows what came of it.
func interact(lv: Node, w: Vector3, player_slot: int) -> bool:
	var u := nearest_use(HERE, w)
	if u.is_empty():
		return false
	var res := {}
	match String(u.kind):
		"t": res = {text = traps.use(String(u.id).substr(2), player_slot)}
		"n": res = {text = secret.use(String(u.id).substr(2), player_slot, lv)}
		"r": res = {text = refuge.use(String(u.id).substr(2), player_slot)}
		_: res = use_point(HERE, String(u.id), player_slot, room_at(HERE, w))
	var hud: Variant = lv.get(&"hud") if lv != null else null
	if hud is Object and is_instance_valid(hud) and String(res.get("text", "")) != "":
		(hud as Object).call(&"show_toast", String(res.text))
	return true
