class_name ValleyHamletPeople
extends Node3D
## Lane DG hamlet: the people of the slot's place in the walked valley. Who they are is the Chronicle's (get_places: each
## household with its members' ages, trades and why it came); their names, faces and spots are pure functions of the
## household's id and the world's seed. By the clock they are at their door, at work round the houses, at the fire in the
## evening, and indoors by night (not drawn). They walk with PathWalk round the houses. A household that came today walks
## in from the road. Drawn as crowd figures by the AI director's CrowdRigFactory, at most `people_max`, none past
## `draw_m`; with visuals off only the places and the walking are kept (tests).

class Folk extends RefCounted:
	var key := ""
	var full_name := ""
	var first := ""
	var hid := 0
	var reason := ""
	var from_name := ""
	var role := ""
	var kind := "other"          # the row of data work{}
	var age := "adult"
	var sex := "m"
	var seed_v := 0
	var home: Dictionary = {}    # the house's {centre, half}
	var pos := Vector3.ZERO
	var yaw := 0.0
	var phase := ""              # in | door | work | fire
	var target := Vector2.ZERO
	var walk: PathWalk = null
	var t := 0.0
	var rig: CrowdRig = null
	var anim: RigAnimator = null
	var look: NpcLook = null
	var held := false
	var fights := false          # out with the raiders (ValleyHamletStand): another body has his place
	var eid := 0                 # their number among those who fight a fire (ValleySpellCaster.residents)
	var water := ""              # what the fire has them do: "", fetch, throw, flee
	var pose_accum := 0.0

const REFRESH_S := 1.0
const TALK_KEY := "hamlet:"

var hamlet: ValleyHamlet = null
var visuals := true
var folk: Array[Folk] = []
var _by_key: Dictionary = {}
var _houses: Array = []
var _fire := Vector3.ZERO
var _refresh_t := 0.0
var _souls := 0
var _sig := ""
var _style: RigStyle = null
var _mat: Material = null


func setup(p_hamlet: ValleyHamlet, p_visuals: bool) -> void:
	hamlet = p_hamlet
	visuals = p_visuals
	_sig = ""
	_refresh_t = 0.0
	if visuals and _style == null:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle


func _exit_tree() -> void:
	for f: Folk in folk:
		_drop_rig(f)
	folk.clear()
	_by_key.clear()
	hamlet = null


func _process(dt: float) -> void:
	tick(dt)


func tick(dt: float) -> void:
	if hamlet == null or hamlet.host == null or not is_instance_valid(hamlet.host) or hamlet.world == null:
		return
	_refresh_t -= dt
	if _refresh_t <= 0.0:
		_refresh_t = REFRESH_S
		refresh()
	var me: Variant = hamlet.host.get(&"player_actor")
	var eye := (me as Node3D).global_position if me is Node3D and is_instance_valid(me) else Vector3.INF
	var talk_key := ValleyTalk.of(hamlet.host).talking_key if not folk.is_empty() else ""
	_fire_crew()
	for f: Folk in folk:
		f.held = f.key == talk_key
		_move(f, dt, eye)
		if visuals:
			_draw(f, dt, eye)


# ------------------------------------------------------------------ who

## Brings the people in line with the Chronicle's row and the hour.
func refresh() -> void:
	var slot := hamlet._slot()
	var p := hamlet.place(slot)
	var here := not p.is_empty() and hamlet._in_this_valley(slot)
	var rows: Array = p["people"] if here else []
	var souls := 0
	for h0: Dictionary in rows:
		souls += (h0["members"] as Array).size()
	if here and souls < _souls and hamlet._dirty and hamlet.is_processing():
		return                                   # somebody is gone and the news not told yet (ValleyHamlet.tell_news, this same half second): who it was says who keeps which name
	_souls = souls
	var sig := "%d|" % (hamlet.fallen.of_slot(slot).size() if here else 0)      # a dead one keeps his name: those after him must not take it
	for h_v: Variant in rows:
		sig += "%d:%d;" % [int((h_v as Dictionary)["id"]), ((h_v as Dictionary)["members"] as Array).size()]
	if here:
		sig += "|%d" % HandBars.version          # a wall more or less: their houses and doors are looked up anew
	if sig != _sig or (here and _houses.is_empty()):
		_sig = sig
		_rebuild(slot, p, rows)
	var hour := float(posmod(ValleyOrientation.visible_minute(hamlet.host), 1440)) / 60.0
	var hide := hamlet.raid.on_now(slot)            # robbers at the door: everybody is indoors
	for f: Folk in folk:
		if not f.fights:
			_plan(f, "in" if hide else phase_at(hour, f.age))


func _rebuild(slot: int, p: Dictionary, rows: Array) -> void:
	var sv := hamlet.survey(slot) if not rows.is_empty() else {}
	_houses = sv.get("houses", [])
	_fire = sv.get("hearth", hamlet._hearth_of(slot) if hamlet.state.has(slot) else Vector3.ZERO)
	var let: Array = sv.get("let", [])
	var next: Array[Folk] = []
	var cap := int(ValleyHamlet.rule("people_max"))
	for hi in rows.size():
		var h: Dictionary = rows[hi]
		var hid := int(h["id"])
		var ms: Array = h["members"]
		var newcomer := hamlet._now() - int(h["since"]) < ValleyHamlet.TICKS_PER_DAY and int(h["from"]) != 0
		for mi in ms.size():
			if next.size() >= cap:
				break
			var m: Dictionary = ms[mi]
			if int(m["age"]) < 4:
				continue                         # carried, asleep, or under the table
			var first_mi := hamlet.fallen.first_place(slot, hid, mi)
			var key := "%s%d:%d" % [TALK_KEY, hid & 0xFFFFFFFF, first_mi]
			var f: Folk = _by_key.get(key, null)
			if f == null:
				f = Folk.new()
				f.key = key
				f.hid = hid
				f.seed_v = AiData.key_id(key)
				f.sex = "f" if int(m["sex"]) == 1 else "m"
				f.full_name = full_name(hid, first_mi, f.sex)
				f.first = f.full_name.get_slice(" ", 0)
				f.pos = _come_from(f) if newcomer else Vector3(_fire.x, _fire.y, _fire.z)
				f.phase = "" if newcomer else "?"
			f.role = String(m["role"])
			f.age = age_band(int(m["age"]))
			f.kind = work_kind(f.role, f.age)
			f.reason = String(h["reason"]) if int(h["from"]) != 0 else "born"
			f.from_name = hamlet.town_name(int(h["from"]))
			f.home = let[hi % let.size()] if not let.is_empty() else (_houses[0] if not _houses.is_empty() else {})
			next.append(f)
	var keep := {}
	for f2: Folk in next:
		keep[f2.key] = f2
	for f3: Folk in folk:
		if not keep.has(f3.key):
			_drop_rig(f3)
	folk = next
	_by_key = keep


## The name of whoever is the `mi`-th of the household `hid`, the same for good.
func full_name(hid: int, mi: int, sex: String) -> String:
	var s := hamlet._session()
	var sd := int(s.get(&"world_seed")) if s != null else 1
	return "%s %s" % [HamletPeople.generate(hamlet._culture(), "given_f" if sex == "f" else "given_m", sd, AiData.key_id("%s%d:%d" % [TALK_KEY, hid & 0xFFFFFFFF, mi])), hamlet.family_name(hid)]


static func age_band(years: int) -> String:
	return "child" if years < 13 else ("youth" if years < 20 else ("adult" if years < 58 else "elder"))


static func work_kind(role: String, age: String) -> String:
	if age == "child":
		return "child"
	if age == "elder":
		return "elder"
	return role if (ValleyHamlet.data().get("work", {}) as Dictionary).has(role) else "other"


## Where the hour finds them: in (by night), door, work, fire.
static func phase_at(hour: float, age: String) -> String:
	var d: Dictionary = ValleyHamlet.data().get("day", {})
	var bed := float(d.get("bed", 21.0)) - (1.5 if age == "child" else 0.0)
	if hour < float(d.get("up", 6.0)) or hour >= bed:
		return "in"
	if hour < float(d.get("work", 7.0)):
		return "door"
	if (hour >= float(d.get("noon", 12.0)) and hour < float(d.get("back", 13.0))) or hour >= float(d.get("eve", 17.5)):
		return "fire"
	return "work"


# ------------------------------------------------------------------ where

func _door(f: Folk) -> Vector2:
	if f.home.is_empty():
		return Vector2(_fire.x, _fire.z + 2.0)
	if f.home.has("door_out"):
		return f.home["door_out"]                # a house the player raised: its own door (HandBars leads through it)
	var c: Vector3 = f.home["centre"]
	var h: Vector2 = f.home["half"]
	var to := Vector2(_fire.x - c.x, _fire.z - c.z)
	var out := Vector2(signf(to.x) * (h.x + 1.0), 0.0) if absf(to.x) * h.y > absf(to.y) * h.x else Vector2(0.0, signf(to.y) * (h.y + 1.0))
	return Vector2(c.x, c.z) + out


## A newcomer's first spot: out toward the road, where the cart was left.
func _come_from(f: Folk) -> Vector3:
	var best := Vector2(_fire.x, _fire.z) + Vector2(0.0, 42.0)
	var best_e := INF
	for i in 16:
		var a := TAU * float(i) / 16.0
		var q := Vector2(_fire.x, _fire.z) + Vector2(cos(a), sin(a)) * 42.0
		var e := absf(hamlet.world.road_edge_at(q.x, q.y))
		if e < best_e:
			best_e = e
			best = q
	best += Vector2(float(f.seed_v % 5) - 2.0, float((f.seed_v / 7) % 5) - 2.0)
	return _on_ground(best)


func _on_ground(q: Vector2) -> Vector3:
	return Vector3(q.x, hamlet.world.ground_y_at(q.x, q.y), q.y)


## A spot on a ring round the fire: dry, near the fire's height, off the road and outside every house.
func _spot(f: Folk, ring: Array, salt: int) -> Vector2:
	var s := hamlet._session()
	var sd := int(s.get(&"world_seed")) if s != null else 1
	var mid := Vector2(_fire.x, _fire.z)
	for i in 16:
		var a := TAU * RealmRng.draw_f01(sd, f.seed_v, RealmRng.STREAM_PPL_SCHEDULE, salt, i * 2)
		var r := lerpf(float(ring[0]), float(ring[1]), RealmRng.draw_f01(sd, f.seed_v, RealmRng.STREAM_PPL_SCHEDULE, salt, i * 2 + 1))
		var q := mid + Vector2(cos(a), sin(a)) * r
		if spot_ok(q):
			return q
	return _door(f)


func spot_ok(q: Vector2) -> bool:
	if absf(hamlet.world.ground_y_at(q.x, q.y) - _fire.y) > 3.0 or hamlet.world.road_edge_at(q.x, q.y) < 0.5:
		return false
	if hamlet.world.water_level_at(q.x, q.y) > hamlet.world.ground_y_at(q.x, q.y):
		return false
	return not inside_house(q, 0.7) and not HandBars.barred(q)


func inside_house(q: Vector2, grow: float) -> bool:
	for b: Dictionary in _houses:
		var c: Vector3 = b["centre"]
		var h: Vector2 = b["half"]
		if absf(q.x - c.x) < h.x + grow and absf(q.y - c.z) < h.y + grow:
			return true
	return false


func _plan(f: Folk, phase: String) -> void:
	if phase == f.phase:
		return
	var first_look := f.phase == "?"
	f.phase = phase
	match phase:
		"work":
			f.target = _spot(f, (((ValleyHamlet.data()["work"] as Dictionary)[f.kind] as Dictionary)["ring"]) as Array, 1)
		"fire":
			f.target = _spot(f, [2.0, 3.8], 2)
		"in":
			f.target = f.home["door_in"] if f.home.has("door_in") else _door(f)
		_:
			f.target = _door(f)
	if first_look:
		f.pos = _on_ground(f.target)
		f.walk = null
		return
	f.walk = PathWalk.new()
	f.walk.start(route(Vector2(f.pos.x, f.pos.z), f.target), Vector2(f.pos.x, f.pos.z))


## A way from `a` to `b` round the houses: at each house in the line, by the nearer of the corners that is free.
func route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var from := a
	for _i in 6:
		var hit := _first_house(from, b)
		if hit.is_empty():
			break
		var c: Vector3 = hit["centre"]
		var h: Vector2 = (hit["half"] as Vector2) + Vector2(1.0, 1.0)
		var best := Vector2.INF
		var best_d := INF
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var k := Vector2(c.x + h.x * sx, c.z + h.y * sy)
				if k.distance_to(from) < 0.3 or out.has(k) or not _clear(from, k, hit) or inside_house(k, 0.3):
					continue
				var d := from.distance_to(k) + k.distance_to(b)
				if d < best_d:
					best_d = d
					best = k
		if best == Vector2.INF:
			break
		out.append(best)
		from = best
	out.append(b)
	return out


func _first_house(a: Vector2, b: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for h: Dictionary in _houses:
		if h.has("door_out"):
			continue                             # its walls are HandBars' own: PathWalk goes round them, and in at the door
		if not _clear(a, b, h):
			var c: Vector3 = h["centre"]
			var d := a.distance_to(Vector2(c.x, c.z))
			if d < best_d:
				best_d = d
				best = h
	return best


## True when the line a-b keeps out of the house (its walls and a shoulder's width).
static func _clear(a: Vector2, b: Vector2, h: Dictionary) -> bool:
	var c: Vector3 = h["centre"]
	var e: Vector2 = (h["half"] as Vector2) + Vector2(0.4, 0.4)
	var lo := 0.0
	var hi := 1.0
	var d := b - a
	for axis in 2:
		var o := (a.x - c.x) if axis == 0 else (a.y - c.z)
		var v := d.x if axis == 0 else d.y
		var w := e.x if axis == 0 else e.y
		if absf(v) < 0.0001:
			if absf(o) > w:
				return true
			continue
		var t0 := (-w - o) / v
		var t1 := (w - o) / v
		lo = maxf(lo, minf(t0, t1))
		hi = minf(hi, maxf(t0, t1))
	return lo >= hi


## When a house burns near them, the settlers answer it as the town's people do: the same brain (FireResponse, one a
## site) says who fetches, who throws and who runs, and they walk where it walks them.
func _fire_crew() -> void:
	var fire: ValleyWorksFire = ValleyWorks.of(hamlet.host).fire if not folk.is_empty() else null
	var c := fire.caster if fire != null and is_instance_valid(fire.caster) else null
	var burning := false
	if c != null:
		for s: ValleyMatterSite in c.sites:
			burning = burning or not s.watch.fires.is_empty()
	for f: Folk in folk:
		if not burning:
			if f.water != "":
				f.water = ""
				f.phase = ""                     # and back to what the hour asks
				f.walk = null
				refresh.call_deferred()
			continue
		if f.eid == 0:
			f.eid = (1 << 41) + (f.seed_v & 0xFFFFFFF)
		var st := c.resident_state(f.eid)
		if st.is_empty():
			for s2: ValleyMatterSite in c.sites:
				if not s2.watch.fires.is_empty() and s2.xf.origin.distance_to(f.pos) < ValleySpellCaster.RESIDENT_REACH_M:
					c.add_resident(f.eid, f.pos, {"bold": 0 if f.age == "child" else (40 if f.age == "elder" else 65)})
					break
			continue
		f.water = String(st["kind"]) if StringName(st["state"]) != &"idle" else ""
		if f.water == "":
			c.set_resident_position(f.eid, f.pos)
			continue
		f.walk = null
		f.target = Vector2((st["pos"] as Vector3).x, (st["pos"] as Vector3).z)


func _move(f: Folk, dt: float, eye: Vector3) -> void:
	f.t += dt
	if f.fights:
		return
	if f.water != "":
		var here := Vector2(f.pos.x, f.pos.z)
		var to := HandBars.slide(here, here.move_toward(f.target, 3.2 * dt), dt)
		if to.distance_to(here) > 0.001:
			f.yaw = PathWalk.turn(f.yaw, atan2(to.x - here.x, to.y - here.y), dt)
		f.pos = _on_ground(to)
		return
	if f.held:
		if eye != Vector3.INF:
			f.yaw = PathWalk.turn(f.yaw, atan2(eye.x - f.pos.x, eye.z - f.pos.z), dt, 5.0)
		return
	if f.walk == null:
		if f.phase != "in" and HandBars.barred(Vector2(f.pos.x, f.pos.z)):
			var q := HandBars.slide(Vector2(f.pos.x, f.pos.z), Vector2(f.pos.x, f.pos.z), dt)
			f.pos = _on_ground(q)
		if f.phase == "fire" or f.phase == "door":
			f.yaw = PathWalk.turn(f.yaw, atan2(_fire.x - f.pos.x, _fire.z - f.pos.z), dt, 4.0)
		return
	var going := f.walk.step(dt, ValleyHamlet.rule("walk_mps"))
	var y := f.pos.y
	f.pos = _on_ground(f.walk.pos)
	f.pos.y = HandBars.height(y, f.pos.y, f.walk.pos, dt)
	if f.walk.dir != Vector2.ZERO:
		f.yaw = PathWalk.turn(f.yaw, atan2(f.walk.dir.x, f.walk.dir.y), dt)
	if not going:
		f.walk = null


## Out of doors: not asleep, or still on the way in.
func out_of_doors(f: Folk) -> bool:
	return not f.fights and (f.phase != "in" or f.walk != null or f.water != "")


# ------------------------------------------------------------------ talk (ValleyTalk)

## Rows for ValleyTalk._candidates: those who can be walked up to.
func talk_candidates() -> Array:
	var out: Array = []
	for f: Folk in folk:
		if out_of_doors(f):
			out.append({"key": f.key, "name": f.full_name, "pos": f.pos, "role": "merchant" if f.role == "merchant" else "commoner", "age": f.age,
				"activity": "hamlet_" + f.phase})
	return out


func by_key(key: String) -> Folk:
	return _by_key.get(key, null) as Folk


## Their own words in a talk: a greeting that knows whose place it is, and two things to ask them.
func decorate_talk(talk: ValleyTalk, resp: Dictionary, npc: int, opening: bool) -> Dictionary:
	var f := by_key(talk._resident_key(npc))
	if f == null or bool(resp.get("closed", false)):
		return resp
	var place := String(hamlet.place(hamlet._slot()).get("name", ""))
	if place == "":
		return resp
	if opening:
		var lines: Array = resp.get("lines", [])
		var thanks := hamlet.fallen.thanks(hamlet._slot(), f.hid)
		if thanks != "":
			lines.append({"who": npc, "text": thanks, "kind": "hamlet"})
		lines.append({"who": npc, "text": ValleyHamlet.word("child_greet" if f.age == "child" else "greet", {"place": place}, f.seed_v), "kind": "hamlet"})
		resp["lines"] = lines
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	menu.insert(0, {"id": "hamlet:life", "label": ValleyHamlet.word("ask_place", {"place": place})})
	if f.age != "child":
		menu.insert(0, {"id": "hamlet:why", "label": ValleyHamlet.word("ask_why", {"place": place})})
	resp["menu"] = menu
	return resp


func answer(npc_key: String, choice: String) -> String:
	var f := by_key(npc_key)
	var p := hamlet.place(hamlet._slot())
	if f == null or p.is_empty():
		return ""
	if choice == "hamlet:why":
		return ValleyHamlet.why("say", f.reason, {"town": f.from_name, "place": p["name"]})
	var mood := "life_hungry" if float(p["food_days"]) < 8.0 else ("life_afraid" if float(p["safety"]) < 0.4 else "life_good")
	return ValleyHamlet.word(mood, {"place": p["name"]}, f.seed_v)


# ------------------------------------------------------------------ bodies

func _rigs() -> CrowdRigFactory:
	var a: Variant = hamlet.host.get(&"ai_director") if hamlet != null and hamlet.host != null and is_instance_valid(hamlet.host) else null
	var r: Variant = (a as Object).get(&"rigs") if a is Object and is_instance_valid(a) else null
	return r as CrowdRigFactory if r is CrowdRigFactory else null


func _draw(f: Folk, dt: float, eye: Vector3) -> void:
	var seen := out_of_doors(f) and (eye == Vector3.INF or eye.distance_to(f.pos) < ValleyHamlet.rule("draw_m"))
	if f.rig == null:
		if not seen:
			return
		_build(f)
		if f.rig == null:
			return
	f.rig.visible = seen
	if not seen:
		return
	f.rig.position = f.pos
	f.rig.rotation.y = f.yaw
	var walking := f.walk != null and not f.held
	f.pose_accum += dt
	if eye != Vector3.INF and f.pose_accum < ValleyResidents.pose_step(eye.distance_to(f.pos), walking):
		if walking:
			f.anim.legs_on(f.rig, dt)
		return
	var pdt := f.pose_accum
	f.pose_accum = 0.0
	var spd := f.walk.speed if walking else 0.0
	f.anim.speed = spd
	f.anim.local_vel = Vector3(0.0, 0.0, spd)
	f.anim.on_floor = true
	f.anim.heading = f.yaw
	var pose := f.anim.evaluate(pdt)
	if f.look != null:
		pose = NpcAssembler.apply_posture(pose, f.look, false, 7.0)
	if not walking:
		var kind := StringName(String(((ValleyHamlet.data()["work"] as Dictionary)[f.kind] as Dictionary)["pose"])) if f.phase == "work" and not f.held else &"idle_look"
		ResidentPoses.apply(pose, kind, f.t, f.rig.leg_drop_m)
	f.rig.set_pose(pose)


func _build(f: Folk) -> void:
	var rigs := _rigs()
	if rigs == null:
		return
	var s := hamlet._session()
	var sd := int(s.get(&"world_seed")) if s != null else 1
	var culture := StringName(hamlet._culture())
	if not rigs.is_requested(f.key):
		rigs.request(f.key, {person_seed = sd * 4099 + f.seed_v, lineage_seed = f.hid & 0xFFFFFF, culture = culture, role = &"commoner",
			wealth = &"poor", sex = StringName(f.sex), age_band = StringName(f.age)}, {culture = culture, wealth = &"poor", variety = 1.0, gore = "off"})
	if _mat == null:
		_mat = RigBake.material()
	var got := rigs.take(f.key, _mat, null)
	var rig: CrowdRig = got.get("rig", null) as CrowdRig if not got.is_empty() else null
	if rig == null:
		return
	rig.name = "Settler_" + f.key.replace(":", "_")
	rig.set_meta(&"speaker", f.full_name)
	add_child(rig)
	var prop := String(((ValleyHamlet.data()["work"] as Dictionary)[f.kind] as Dictionary)["prop"])
	if prop != "":
		var node := AiProps.make_prop(StringName(prop))
		if node != null:
			rig.hold(&"weapon_r", node)
	f.rig = rig
	f.look = got["look"] as NpcLook
	f.anim = RigAnimator.new(_style).fit(rig)
	f.anim.walk = WalkStyle.of(f.look, f.seed_v, 0.0)
	f.anim.on_floor = true
	f.anim.ready = false


func _drop_rig(f: Folk) -> void:
	var rigs := _rigs()
	if rigs != null:
		rigs.forget(f.key)
	if f.rig != null and is_instance_valid(f.rig):
		if f.rig.get_parent() != null:
			f.rig.get_parent().remove_child(f.rig)
		f.rig.free()
	f.rig = null
