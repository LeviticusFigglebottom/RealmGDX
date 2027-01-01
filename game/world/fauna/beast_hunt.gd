class_name BeastHunt
extends Node3D
## Hunting the wild beasts of the open country: the herds RegionFaunaView draws and the valley's own (WildlifeHerds). It
## knows which beast an arrow, a thrown spear or a blade meets, what the wound does, and draws the fallen. The rules of
## what a beast is worth, the dressed meat and hides, who was killed where, and what is saved of it all are ForageHunt's
## (game/gather): there is one hunting system, and this is its hand in the world.
##
## An unwary beast is hurt worse than one that has seen the hunter, a shot in the neck or behind the shoulder worse than
## one in the haunch. A beast hurt badly runs with the rest and bleeds; it falls where its strength ends, and has to be
## followed. The herd remembers: where it is hunted it breaks sooner, and a land hunted hard is thin for some weeks.
##
## Nothing here costs anything while no arrow flies and nothing lies dead: no frame call but draw_fallen(), which returns
## at once with no carcass near.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const WHIRR_M := 2.6              # so near a missile goes by a beast before it runs from the sound of it
const SCARE_M := 9.0              # an arrow in the ground this near sends a herd off
const DRESS_M := 2.3
const DRAW_M := 110.0
const BLEEDS_UNDER := 0.6         # of its life: under this it goes on bleeding ...
const BLEED_S := 14.0             # ... all of what it has left in this many seconds
const WARY_K := 1.0
const UNAWARE_K := 1.85           # ForageHunt.WEAPON_PROFILES: a clean stalk with the bow
const NET_M := 0.9                # how wide a casting net falls, when its own data does not say
const SOW_K := 1.45               # one with young warns from this much further off
const LEAVE_M := 14.0             # past where it warned, and it is one of its herd again
const FALL_S := 1.6               # the fight's body lies down in this, then the carcass takes its place
const LAND_CELLS := 4             # a land of the herd's memory: this many fauna cells (48 m) a side

var view: RegionFaunaView = null
var herds: WildlifeHerds = null
var store_fn := Callable()        # () -> ForageHunt (the session's; made when first asked for)
var day_fn := Callable()          # () -> int
var wild_fn := Callable()         # () -> WildMonsters, who fields a beast that stands and fights
var _out := {}                    # herd id -> {b: WildBestiary, i, kind, dead_t, hits}: beasts that left their herd to face him
var packs_fn := Callable()        # () -> the valley's own stags and wolves (ValleyCombatEncounters), or null
var on_kill := Callable()         # (row: Dictionary) -> void, for whoever counts such things
var _store: ForageHunt = null
var _bloody := {}                 # fallen beast -> how bloody its hide is; only seen, never saved
var _hurt := {}                   # beast key -> {hp, max, n, bleeds, slot}
var _look_wait := 0.0
var _tidy_day := -1
var _plays := {}                  # carcass id -> CreatureCrowd.Play


func setup(p_view: RegionFaunaView, p_herds: WildlifeHerds, p_store_fn: Callable, p_day_fn: Callable) -> void:
	name = "BeastHunt"
	view = p_view
	herds = p_herds
	store_fn = p_store_fn
	day_fn = p_day_fn
	add_to_group(RangedArrowProjectile.TARGET_GROUP)
	if view != null:
		view.hunt = self
	if herds != null:
		herds.gone_fn = is_fallen
	store(false)


## The rules' own store. `make` false: only if the session has one already, or a save that holds one.
func store(make := true) -> ForageHunt:
	if _store == null and store_fn.is_valid():
		_store = store_fn.call(make) as ForageHunt
	return _store


## The session's own hunting rules, saved with it (GATH).
static func store_of(make: bool, session: Variant) -> ForageHunt:
	if not session is ValleySession or not is_instance_valid(session):
		return null
	var s := session as ValleySession
	if s.gather_sim == null and not make and ValleyExtendedSave._staged_of(s, "gather_shared").is_empty():
		return null
	return s.ensure_gather_sim().forage_hunt


func day() -> int:
	return int(day_fn.call()) if day_fn.is_valid() else 0


# ------------------------------------------------------------------ which beast

## The rules' row for a beast of `kind` (a kind of fauna.json or a species of WildlifeHerds), {} when it is no game.
static func profile(kind: String) -> Dictionary:
	return ForageHunt.GAME_PROFILES.get(String(ForageHunt.GAME_OF_KIND.get(kind, kind)), {}) as Dictionary


static func key_of(gid: int, i: int) -> String:
	return "%d:%d" % [gid, i]


## Whether member `i` of a herd is not there to be drawn or met: dead, or facing somebody (its young stay where they are).
func is_out(gid: int, i: int, kid := false) -> bool:
	if _out.has(gid) and int(_out[gid].i) == i and not kid:       # the others of its herd stay and look on
		return true
	return _store != null and not _store.fallen.is_empty() and _store.is_fallen(key_of(gid, i), day())


func bleeds(gid: int, i: int) -> bool:
	return not _hurt.is_empty() and bool((_hurt.get(key_of(gid, i), {}) as Dictionary).get("bleeds", false))


## The valley's own stags and wolves have their fights elsewhere (ValleyCombatEncounters); dead, they are game like the rest.
func _packs() -> void:
	var p: Variant = packs_fn.call() if packs_fn.is_valid() else null
	if p is Object and is_instance_valid(p) and (p as Object).has_method(&"leave_out"):
		(p as Object).set(&"beast_fallen", fell)
		(p as Object).call(&"leave_out", func(id: String) -> bool: return is_fallen("v:" + id))


func fell(t: Dictionary, burnt: bool) -> bool:
	var st := store()
	var kind := String(t.get("kind", ""))
	if st == null or view == null or not ForageHunt.GAME_PROFILES.has("red_deer" if kind == "stag" else kind):
		return false
	var at: Vector3 = t["pos"]
	var row := {"kind": "red_deer" if kind == "stag" else kind, "game": "red_deer" if kind == "stag" else kind, "creature": kind, "wounds": maxi(1, int(t.get("hits_taken", 1))), "burnt": burnt,
		"yaw": float(t.get("yaw", 0.0)), "s": float(t.get("scale", 1.0)), "day": day(), "slot": maxi(0, int(t.get("hurt_by_slot", 0))), "land": land_of(at)}
	row["id"] = st.beast_down("v:" + String(t.get("id", "")), at, row)
	if on_kill.is_valid():
		on_kill.call(row)
	return true


func is_fallen(key: String) -> bool:
	return _store != null and _store.is_fallen(key, day())


## One that somebody else has hurt already, before he comes on it (cloud SK: Warden Lyra's stag): so much of its life is left.
func weaken(key: String, life: float) -> void:
	if not _hurt.has(key):
		_hurt[key] = {"hp": life, "max": maxf(life, float(profile("deer").get("hp", life))), "n": 0, "bleeds": false, "fire": false}


## Every beast near the line from `a` to `b`: [{key, kind, at: Vector3, face: float, size: Vector2 (long, high), aware}].
func beasts_near(a: Vector3, b: Vector3, grow := 3.0) -> Array:
	var out: Array = []
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	if view != null:
		for g: Dictionary in view.near_ground:
			var hs := view.herd_state(int(g["id"]))
			var off: Vector2 = hs.get("off", Vector2.ZERO)
			var c := (g["c"] as Vector2) + off
			if Geometry2D.get_closest_point_to_segment(c, a2, b2).distance_to(c) > 14.0 + grow:
				continue
			var kind := String(g["kind"])
			var prof := profile(kind)
			if prof.is_empty():
				continue
			var mem: Array = g["m"]
			for i in mem.size():
				var m: Dictionary = mem[i]
				var p := (m["p"] as Vector2) + off
				if Geometry2D.get_closest_point_to_segment(p, a2, b2).distance_to(p) > grow or is_out(int(g["id"]), i, bool(m.get("kid", false))):
					continue
				var s := float(m["s"]) * (0.5 if bool(m.get("kid", false)) else 1.0)
				out.append({"key": key_of(int(g["id"]), i), "kind": kind, "at": Vector3(p.x, view.stand_y(g, p), p.y), "face": float(m.get("face", m["yaw"])),
					"size": Vector2(float(prof.long_m), float(prof.high_m)) * s, "s": s, "aware": bool(hs.get("wary", false)) or bool(hs.get("moving", false)), "g": g, "i": i})
	if herds != null:
		for w: WildlifeHerds.Animal in herds.animals:
			if Geometry2D.get_closest_point_to_segment(w.pos, a2, b2).distance_to(w.pos) > grow:
				continue
			var prof := profile(w.species)
			if not prof.is_empty():
				out.append({"key": "v%d" % w.id, "kind": w.species, "at": Vector3(w.pos.x, w.y + w.lift, w.pos.y), "face": w.yaw,
					"size": Vector2(float(prof.long_m), float(prof.high_m)), "s": 1.0, "aware": w.state != WildlifeHerds.GRAZE, "w": w})
	return out


## RangedArrowProjectile's swept test, against a body that lies along the way the beast faces.
func projectile_sweep(from: Vector3, to: Vector3, proj: Object = null) -> Dictionary:
	var best := {}
	var seg := to - from
	var n := seg.length()
	if n < 1.0e-5:
		return best
	var valley := ValleyHunt.here(self)
	for b: Dictionary in beasts_near(from, to):
		if b.has("w") and valley != null and not ValleyHunt.kind(String(b.kind)).is_empty():
			continue                      # the home valley's deer, boar and rabbits: their ground's count, the lord's claim and the trail hang on that hunt
		var hit := _meets(b, from, seg, n)
		if not hit.is_empty() and (best.is_empty() or float(hit.t) < float(best.t)):
			best = hit
		elif hit.is_empty() and is_instance_valid(proj) and not _whirred.has(b.key):
			var mid := (b.at as Vector3) + Vector3(0.0, (b.size as Vector2).y * 0.62, 0.0)
			if Geometry3D.get_closest_point_to_segment(mid, from, to).distance_to(mid) < WHIRR_M:
				_whirred[b.key] = {"b": b, "from": Vector2(from.x, from.z), "in_s": WHIRR_S}
	return best


## A missile went close by and struck nothing of theirs: they run from where it came. Only when it is well past, or the herd
## would start from under an arrow that is still on its way to one of them.
const WHIRR_S := 0.3
var _whirred := {}                  # key -> {b, from, in_s}

func _tick_whirred(dt: float) -> void:
	for key: String in _whirred.keys():
		var w: Dictionary = _whirred[key]
		w.in_s = float(w.in_s) - dt
		if float(w.in_s) > 0.0:
			continue
		_whirred.erase(key)
		var b: Dictionary = w.b
		if b.has("g") and view != null:
			view.startle(b.g, w.from)
		elif b.has("w") and herds != null and is_instance_valid(b.w) and (b.w as WildlifeHerds.Animal).state == WildlifeHerds.GRAZE:
			herds.scare(b.w, w.from)


static func _meets(b: Dictionary, from: Vector3, seg: Vector3, n: float) -> Dictionary:
	var size: Vector2 = b.size
	var f := Vector3(sin(float(b.face)), 0.0, cos(float(b.face)))
	var mid := (b.at as Vector3) + Vector3(0.0, size.y * 0.62, 0.0)
	var r := size.y * 0.27
	var cp := Geometry3D.get_closest_points_between_segments(from, from + seg, mid - f * maxf(size.x * 0.5 - r, 0.0), mid + f * maxf(size.x * 0.5 - r, 0.0))
	var dd := (cp[0] as Vector3).distance_to(cp[1] as Vector3)
	if dd > r:
		return {}
	var t := clampf((from.distance_to(cp[0] as Vector3) - sqrt(maxf(0.0, r * r - dd * dd))) / n, 0.0, 1.0)
	var at := from + seg * t
	var out := at - (cp[1] as Vector3)
	return {"t": t, "position": at, "normal": out.normalized() if out.length_squared() > 1.0e-8 else -seg / n, "target_id": "beast:" + String(b.key),
		"impact_material": "flesh", "is_headshot": (at - mid).dot(f) > size.x * 0.12}      # neck, heart and lungs lie before the middle


## Told of every impact in the world. One on a beast is ours; one in the ground beside a herd sends it off.
func register_projectile_hit(info: Dictionary) -> Dictionary:
	var at: Vector3 = info.get("position", Vector3.ZERO)
	var tid := String(info.get("target_id", ""))
	if String(info.get("variant", "")) == "casting_net":
		return cast_net(at, float(((Throwing.row("casting_net").get("net", {})) as Dictionary).get("spread_m", NET_M)), int(info.get("attacker_slot", 0)))
	if tid.begins_with("beast:"):
		for b: Dictionary in beasts_near(at, at, 4.0):
			if "beast:" + String(b.key) == tid:
				var v: Variant = info.get("dir", Vector3.FORWARD)
				return strike(b, float(info.get("damage", 22.0)), v as Vector3 if v is Vector3 else Vector3.FORWARD, int(info.get("attacker_slot", 0)),
					"fire" if String(info.get("element", "")) in ["fire", "flame", "heat"] and String(info.get("variant", "")) == "spell_bolt" else String(info.get("variant", "arrow")))
		return {"hit": false, "target_id": tid, "damage": 0.0}
	if view != null:
		for g: Dictionary in view.near_ground:
			var c := (g["c"] as Vector2) + (view.herd_state(int(g["id"])).get("off", Vector2.ZERO) as Vector2)
			if c.distance_to(Vector2(at.x, at.z)) < SCARE_M:
				view.startle(g, Vector2(at.x, at.z))
	return {"hit": false, "target_id": "", "damage": 0.0}


## A blade or a spear in the hand: the nearest beast inside `reach` and the cone before `dir`.
func melee(from: Vector3, dir: Vector3, reach: float, damage: float, slot: int) -> Dictionary:
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var best := {}
	var bd := INF
	for b: Dictionary in beasts_near(from, from + flat * reach, 1.5):
		var to := (b.at as Vector3) - from
		to.y = 0.0
		var d := to.length() - (b.size as Vector2).x * 0.3
		if d < reach and d < bd and (to.length() < 0.7 or flat.dot(to.normalized()) > 0.75):
			bd = d
			best = b
	return strike(best, damage, flat, slot, "blade") if not best.is_empty() else {"hit": false, "target_id": "", "damage": 0.0}


# ------------------------------------------------------------------ the wound

func strike(b: Dictionary, damage: float, dir: Vector3, slot: int, how: String) -> Dictionary:
	var prof := profile(String(b.kind))
	var h: Dictionary = _hurt.get(b.key, {})
	if h.is_empty():
		var life := float(prof.hp) * maxf(0.35, float(b.s) * float(b.s))
		h = {"hp": life, "max": life, "n": 0, "bleeds": false, "fire": false}
		_hurt[b.key] = h
	var dealt := damage * (UNAWARE_K if not bool(b.aware) and how != "fire" else WARY_K)
	h.hp = float(h.hp) - dealt
	h.n = int(h.n) + 1
	h.slot = slot
	h.fire = bool(h.fire) or how == "fire"
	var from := Vector2((b.at as Vector3).x, (b.at as Vector3).z) - Vector2(dir.x, dir.z).normalized() * 12.0
	var down := float(h.hp) <= 0.0
	if not down and float(h.hp) < float(h.max) * BLEEDS_UNDER:
		h.bleeds = true
	_bleed(b, h, dealt, dir, how, down)
	if down:
		_fall(b, h)
	elif b.has("g") and _stands(b) and _face_him(b.g, view.fauna.kinds[String(b.kind)], int(b.i), dealt, slot):
		_hurt.erase(b.key)                # it does not run from this
		return {"hit": true, "target_id": "beast:" + String(b.key), "damage": dealt, "defeated": false, "species": String(b.kind), "clean": false}
	if not down and b.has("g"):
		(((b.g as Dictionary)["m"] as Array)[int(b.i)] as Dictionary)["jolt"] = [0.0, Vector2(dir.x, dir.z).normalized()]
	if b.has("g") and view != null:
		view.startle(b.g, from)
	elif b.has("w") and herds != null:
		herds.scare(b.w, from)
	return {"hit": true, "target_id": "beast:" + String(b.key), "damage": dealt, "defeated": down, "species": String(b.kind), "clean": down and int(h.n) == 1 and not bool(h.fire)}


const WAYS := {"arrow": "pierce", "bolt": "pierce", "blade": "cut"}      # what opens a hide; fire and spells do not

## The drops that fly and what they leave on the ground (Blood, the one of the scene), and the hide that stays bloody.
func _bleed(b: Dictionary, h: Dictionary, dealt: float, dir: Vector3, how: String, down: bool) -> void:
	var way := String(WAYS.get(how, ""))
	if way == "" or Blood.kind_of(_creature(b)) == "":
		return
	var share := clampf(dealt / maxf(1.0, float(h.max)), 0.02, 1.0)
	h["blood"] = minf(1.0, float(h.get("blood", 0.0)) + 0.18 + share)
	if b.has("g"):
		(((b.g as Dictionary)["m"] as Array)[int(b.i)] as Dictionary)["blood"] = h.blood
	var host: Node = self
	while host.get_parent() != null and not host.get(&"prefs_store") is ClientPrefsStore:
		host = host.get_parent()
	var blood := Blood.on(host if host.get(&"prefs_store") is ClientPrefsStore else self)
	if blood != null:
		blood.blow({"at": (b.at as Vector3) + Vector3(0.0, (b.size as Vector2).y * 0.55, 0.0), "dir": dir, "way": way, "species": _creature(b), "share": share, "kill": down})


## What a blow does to the body that takes it and runs on: thrown over away from it in a moment, and caught again within half
## a second, whatever its legs are doing. `m`: its row in the herd, which keeps the clock.
const JOLT_S := 0.5
const JOLT_LEAN := 0.21                # radians
static func jolt(m: Dictionary, dt: float) -> Basis:
	var j: Array = m["jolt"]
	var t := float(j[0]) + dt
	var way: Vector2 = j[1]
	if t >= JOLT_S or way == Vector2.ZERO:
		m.erase("jolt")
		return Basis()
	j[0] = t
	var k := smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.1, JOLT_S, t))
	return Basis(Vector3(way.y, 0.0, -way.x), JOLT_LEAN * k)


# ------------------------------------------------------------------ the net

## A net comes down at `at`: what is small enough under it is caught, alive; a big one throws it off and is gone.
func cast_net(at: Vector3, spread: float, slot: int) -> Dictionary:
	var best := {}
	var bd := INF
	for b: Dictionary in beasts_near(at, at, spread + 1.0):
		var d := Vector2((b.at as Vector3).x - at.x, (b.at as Vector3).z - at.z).length()
		if d < spread + (b.size as Vector2).x * 0.3 and absf((b.at as Vector3).y - at.y) < 1.5 and d < bd:
			bd = d
			best = b
	if best.is_empty():
		return {"hit": false, "target_id": "", "damage": 0.0}
	var res := {"hit": true, "netted": false, "target_id": "beast:" + String(best.key), "damage": 0.0, "species": String(best.kind)}
	var st := store()
	if bool(profile(String(best.kind)).get("net", false)) and st != null:
		var row := {"kind": String(best.kind), "game": String(ForageHunt.GAME_OF_KIND.get(String(best.kind), String(best.kind))), "alive": true,
			"yaw": float(best.face), "s": float(best.s), "day": day(), "slot": slot, "land": land_of(best.at), "creature": _creature(best)}
		st.beast_down(String(best.key), best.at, row)
		if best.has("w") and herds != null:
			herds.take_away(best.w)
		res.netted = true
	if best.has("g") and view != null:
		view.startle(best.g, Vector2(at.x, at.z))
	elif best.has("w") and herds != null:
		herds.scare(best.w, Vector2(at.x, at.z))
	return res


# ------------------------------------------------------------------ those that stand and fight

static func foe_of(kd: Dictionary) -> String:
	return String((kd.get("life", {}) as Dictionary).get("foe", ""))


func _wild() -> WildMonsters:
	var w: Variant = wild_fn.call() if wild_fn.is_valid() else null
	return w as WildMonsters if w is WildMonsters and is_instance_valid(w) else null


func _stands(b: Dictionary) -> bool:
	return view != null and foe_of(view.fauna.kinds[String(b.kind)]) != "" and float(b.s) > 0.6 and not _out.has(int((b.g as Dictionary)["id"]))


## Asked by the view for a herd of a kind that fights when somebody is `near` metres from it. True: it has gone to face him,
## and the herd stays where it is.
func approach(g: Dictionary, kd: Dictionary, near: float) -> bool:
	if _out.has(int(g["id"])):
		return true
	var w := _wild()
	if w == null or bool(view.herd_state(int(g["id"])).get("moving", false)):
		return false
	var rule := w.warning_of(foe_of(kd))
	if near > float(rule.get("warn_m", 0.0)) * (SOW_K if int(g.get("kids", 0)) > 0 and FaunaLife.young_now(kd) else 1.0) + 2.0:
		return false
	for i in (g["m"] as Array).size():
		if not bool(((g["m"] as Array)[i] as Dictionary).get("kid", false)) and not is_fallen(key_of(int(g["id"]), i)):
			return _face_him(g, kd, i, 0.0, -1)
	return false


## Member `i` becomes a foe of the open country: the same body on the same spot, with the rules all foes have. `hurt` by
## `slot` already, it does not warn.
func _face_him(g: Dictionary, kd: Dictionary, i: int, hurt: float, slot: int) -> bool:
	var w := _wild()
	if w == null:
		return false
	var m: Dictionary = (g["m"] as Array)[i]
	var p := (m["p"] as Vector2) + (view.herd_state(int(g["id"])).get("off", Vector2.ZERO) as Vector2)
	var b := w.raise_at(foe_of(kd), 1, Vector3(p.x, view.stand_y(g, p), p.y), int(g["id"]) * 64 + i + 1)
	if b == null or b.occupants.is_empty():
		return false
	if int(g.get("kids", 0)) > 0 and FaunaLife.young_now(kd) and not b.warn.is_empty():
		b.warn = b.warn.duplicate()
		b.warn["warn_m"] = float(b.warn["warn_m"]) * SOW_K
		b.warn["patience_s"] = float(b.warn["patience_s"]) * 0.6
	b.stand_as(Vector3(p.x, view.stand_y(g, p), p.y), float(m.get("face", m["yaw"])), float(m["s"]))
	_out[int(g["id"])] = {"b": b, "g": g, "i": i, "kind": String(g["kind"]), "dead_t": 0.0, "hits": 0}
	b.combat_hit.connect(func(_h: Dictionary) -> void:
		if _out.has(int(g["id"])):
			_out[int(g["id"])].hits += 1)
	if hurt > 0.0:
		b.hurt_before(hurt, slot)
		_out[int(g["id"])].hits = 1
	return true


## Those out of their herds: back again when nobody is near, or dead and then a carcass like any other.
func _tick_out(dt: float) -> void:
	for gid: int in _out.keys():
		var o: Dictionary = _out[gid]
		if not is_instance_valid(o.b):
			_out.erase(gid)               # its lair was let go: nobody is near
			continue
		var b := o.b as WildBestiary
		var rec: Dictionary = b.occupants[0]
		if not bool(rec.alive):
			o.dead_t = float(o.dead_t) + dt
			if float(o.dead_t) < FALL_S:
				continue
			var st := store()
			if st != null:
				var at := b.cell_to_world(rec.cell)
				var life := float(profile(String(o.kind)).hp)
				var row := {"kind": String(o.kind), "game": String(ForageHunt.GAME_OF_KIND.get(String(o.kind), String(o.kind))), "yaw": float(rec.yaw), "day": day(),
					"wounds": maxi(1, int(o.hits) - int(life / 30.0)), "creature": String(rec.figure), "s": float(rec.size_k), "slot": maxi(0, int(rec.hurt_by_slot)), "land": land_of(at)}
				row["id"] = st.beast_down(key_of(gid, int(o.i)), at, row)
				(st.down[int(row.id)] as Dictionary)["seen"] = true
				if on_kill.is_valid():
					on_kill.call(row)
			_let_go(gid, b)
		elif b.mood == "" and b.lone_s > 1.0:
			_let_go(gid, b)


func _let_go(gid: int, b: WildBestiary) -> void:
	_out.erase(gid)
	var w := _wild()
	if w != null:
		w.send_away(b)


## The wounded lose what they have left, a share a second, wherever the herd has run to. Called with the frame's time.
func tick(dt: float) -> void:
	_look_wait -= dt
	if _look_wait <= 0.0:
		_look_wait = 2.0
		if _tidy_day != day():
			_tidy_day = day()
			if store(false) != null:
				_store.tidy(_tidy_day)
			_packs()
	if not _out.is_empty():
		_tick_out(dt)
	if not _whirred.is_empty():
		_tick_whirred(dt)
	if _hurt.is_empty():
		return
	for key: String in _hurt.keys():
		var h: Dictionary = _hurt[key]
		if not bool(h.bleeds):
			continue
		h.hp = float(h.hp) - float(h.max) * BLEEDS_UNDER / BLEED_S * dt
		if float(h.hp) > 0.0:
			continue
		var b := _find(key)
		if b.is_empty():
			_hurt.erase(key)              # it got away out of the world we keep; it is not ours to say where it fell
		else:
			_fall(b, h)


func _find(key: String) -> Dictionary:
	if key.begins_with("v"):
		if herds != null:
			for w: WildlifeHerds.Animal in herds.animals:
				if "v%d" % w.id == key:
					for b: Dictionary in beasts_near(Vector3(w.pos.x, w.y, w.pos.y), Vector3(w.pos.x, w.y, w.pos.y), 0.5):
						if String(b.key) == key:
							return b
		return {}
	if view == null:
		return {}
	var gid := int(key.get_slice(":", 0))
	for g: Dictionary in view.near_ground:
		if int(g["id"]) == gid:
			var p := ((g["m"] as Array)[int(key.get_slice(":", 1))]["p"] as Vector2) + (view.herd_state(gid).get("off", Vector2.ZERO) as Vector2)
			for b: Dictionary in beasts_near(Vector3(p.x, 0.0, p.y), Vector3(p.x, 0.0, p.y), 0.5):
				if String(b.key) == key:
					return b
	return {}


func _fall(b: Dictionary, h: Dictionary) -> void:
	_hurt.erase(b.key)
	var st := store()
	if st == null:
		return
	var at: Vector3 = b.at
	if b.has("w"):
		at.y = (b.w as WildlifeHerds.Animal).y
	var row := {"kind": String(b.kind), "game": String(ForageHunt.GAME_OF_KIND.get(String(b.kind), String(b.kind))), "wounds": int(h.n), "burnt": bool(h.fire),
		"yaw": float(b.face), "s": float(b.s), "day": day(), "slot": int(h.get("slot", 0)), "land": land_of(at)}
	row["creature"] = _creature(b)
	row["id"] = st.beast_down(String(b.key), at, row)
	_bloody[int(row["id"])] = float(h.get("blood", 0.0))
	if b.has("w") and herds != null:
		herds.take_away(b.w)
	if view != null:
		view.forget_near()                # the herd is one fewer, and those near it are bolder no more
	if on_kill.is_valid():
		on_kill.call(row)


func _creature(b: Dictionary) -> String:
	if b.has("w"):
		return String(WildlifeHerds.CREATURE.get(String(b.kind), String(b.kind)))
	var kd: Dictionary = view.fauna.kinds.get(String(b.kind), {})
	if bool(((b.g["m"] as Array)[int(b.i)] as Dictionary).get("kid", false)):
		return String((FaunaLife.life(kd).get("young", {}) as Dictionary).get("creature", kd.get("creature", "")))
	return String(kd.get("creature", ""))


# ------------------------------------------------------------------ what the herd remembers

func land_of(at: Vector3) -> String:
	var c := 48.0 * LAND_CELLS
	return "%d,%d" % [floori(at.x / c), floori(at.z / c)]


## How much further off a herd breaks where it is hunted: 1 (never) to 2.2.
func fear(at: Vector2) -> float:
	if _store == null or _store.hunted.is_empty():
		return 1.0
	return 1.0 + 0.2 * minf(_store.hunted_now(land_of(Vector3(at.x, 0.0, at.y)), day()), 6.0)


## Whether a herd keeps away for now: a land hunted hard loses up to two herds in three. Its own draw `u` says which.
func keeps_away(g: Dictionary) -> bool:
	if _store == null or _store.hunted.is_empty():
		return false
	var c: Vector2 = g["c"]
	var n := _store.hunted_now(land_of(Vector3(c.x, 0.0, c.y)), day())
	return n > 5.0 and fposmod(float(g["u"]) * 7.31, 1.0) < minf((n - 5.0) * 0.12, 0.66)


# ------------------------------------------------------------------ the fallen

## Draws the dead near a viewer into the view's own crowds (called between their begin() and finish()).
const GroundLean := preload("res://creatures/ground_lean.gd")
var leans: Dictionary = {}                                        # id -> how it lies on its slope

func draw_fallen(pts: Array[Vector3], dt: float) -> void:
	if _store == null or _store.down.is_empty():
		return
	for id: int in _store.down:
		var r: Dictionary = _store.down[id]
		var at: Vector3 = r.pos
		var near := false
		for p in pts:
			near = near or p.distance_to(at) < DRAW_M
		if not near:
			_plays.erase(id)
			leans.erase(id)
			continue
		var cr := view.crowd_of(String(r.creature))
		if cr == null:
			continue
		var play: CreatureCrowd.Play = _plays.get(id)
		if play == null:
			play = CreatureCrowd.Play.new()
			_plays[id] = play
			if bool(r.get("seen", false)):
				cr.advance(play, "dead", 60.0, 0.0, 0.0)          # it lay there already
			r["seen"] = true
		var b := Basis(Vector3.UP, float(r.yaw))
		if not leans.has(id):
			leans[id] = {}
		b = b * GroundLean.follow(leans[id] as Dictionary, Vector2(at.x, at.z), float(r.yaw), 0.0, true, dt, view.fauna.design.sample_height)
		play.blood = float(_bloody.get(id, 0.0))
		if bool(r.get("alive", false)):                           # under the net: it keeps low and watches
			cr.advance(play, "sit" if cr.has_clip("sit") else ("alert" if cr.has_clip("alert") else "stand"), dt, 0.0, 0.1)
		elif cr.has_clip("dead"):
			cr.advance(play, "dead", dt, 0.0, 0.1)
		else:                                                     # a bird of the older sort: on its side
			cr.advance(play, "perch" if cr.has_clip("perch") else "stand", 0.0, 0.0, 0.0)
			b = b * Basis(Vector3.BACK, PI * 0.5)
		cr.add(Transform3D(b.scaled(Vector3.ONE * float(r.s)), at + (Vector3(0.0, 0.08, 0.0) if not cr.has_clip("dead") and not bool(r.get("alive", false)) else Vector3.ZERO)), play, 0,
			BeastTracks.colour("dressed") if bool(r.dressed) else Color.WHITE)


## The interact rule's candidates: what lies within reach and is not dressed yet.
func candidates(pos: Vector3) -> Array:
	var out: Array = []
	if _store == null:
		return out
	for id: int in _store.down:
		var r: Dictionary = _store.down[id]
		var at: Vector3 = r.pos
		if not bool(r.dressed) and absf(at.y - pos.y) < 2.5 and Vector2(at.x - pos.x, at.z - pos.z).length() < DRESS_M:
			out.append({"id": "beast:%d" % id, "kind": "beast_down", "ref": id, "name": name_of(String(r.kind)), "alive": bool(r.get("alive", false)), "pos": Vector3(at.x, pos.y, at.z), "reach": DRESS_M, "fixed": true})
	return out


static func name_of(kind: String) -> String:
	return String(ForageHunt.NAME_OF_KIND.get(kind, kind.replace("_", " ")))


## Dresses it: what it gives goes into the hunter's bags the way any found goods do. {ok, text, drops}
func dress(id: int, slot: int, session: ValleySession, pos: Vector3) -> Dictionary:
	var st := store()
	if st == null:
		return {"ok": false, "text": ""}
	var res := st.dress_down(id, slot, pos)
	if not bool(res.ok):
		return {"ok": false, "text": ""}
	var bag := LootBody.new()
	bag.session = session
	var words: PackedStringArray = []
	for d: Dictionary in res.drops:
		bag.goods.append({"id": String(d.item_id), "count": int(d.qty)})
		words.append("%d %s" % [int(d.qty), String(ForageHunt.GOOD_NAMES.get(String(d.item_id), String(d.item_id)))])
	if session != null:
		bag.take_purse(slot)
	var text := "You dress the %s: %s." % [name_of(String(res.kind)), ", ".join(words)]
	if bool(res.get("alive", false)):
		text = ScreenWords.w("hunt.dress.out_of_the_net", {"beast": name_of(String(res.kind))})
	if String(res.hide) == "torn":
		text += " " + ScreenWords.w("hunt.dress.hide_torn")
	elif String(res.hide) == "burnt":
		text += " " + ScreenWords.w("hunt.dress.hide_burnt")
	return {"ok": true, "text": text, "drops": res.drops}
