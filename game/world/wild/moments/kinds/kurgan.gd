extends PlaceMoment
## The kurgan, the last ride: he held a second horse for me (GREAT_SIX.md 2). The guardian's face is washed three times, and looks at the first
## of nine border stones; whoever has laid a hand on it is expected. By night the lord of the hill rides out and lends him a horse, and
## they go round the nine, in their order, home to the guardian. Winning is an end, coming in second after all nine another, and
## holding the stirrup a third.
## Kept: `wash` (0 to 3), `seen` (she has a face), `found` (the first stone), `s0`..`s8` (how far out each stone lies). The ride is never kept.
## The race's rules ask for positions only (`rides_to`, `lord_at`): on foot, on a stage or in the saddle, they are the same.

enum {WAIT, COMES, MEET, RACE, HOME}

const STONES := 9
const OUTS := [88.0, 78.0, 68.0, 58.0, 50.0, 44.0, 36.0, 28.0]      # how far out a stone may lie, the furthest first
const GOAL := Vector2(0.0, 15.5)                         # before the guardian: the ride begins and ends here

var mode := WAIT
var began := 0.0
var next := 0                                            # the stone he has to come to; STONES: home
var lord_s := 0.0                                        # metres the lord has ridden
var lord_home := false
var _halt := -1                                          # the stone at which the empty horse stands and looks round
var _halted: Dictionary = {}
var _legs: PackedFloat32Array = []                       # metres from the start to each stone, and home
var _pts: PackedVector3Array = []
var _hoof := 0.0
var _side := 1.0
var _lent: HorseBody = null                              # the horse under him: this moment's own, in nobody's stable
var _wrong := -1


func ready() -> void:
	_let_him_down()
	mode = WAIT
	no_host("lord")
	no_host("lent")
	no_host("grey")
	var a := hook("act:respects")
	_side = signf(local(a["pos"]).x) if not a.is_empty() else 1.0
	if num("found") + num("seen") > 0 or ended() != 0:
		_set_stones()
	if ended() != 0:
		match String(end_row()["id"]):
			"won":
				host_of("grey", "horse", [{"pos": mound(), "yaw": yaw, "clip": "stand", "coat": 3, "tint": _tint(), "shown": false}])      # theme-lint: ok (a cue or a species)
			_:
				thing("saddle", guardian() + Vector3(0.0, 1.35, 0.0), yaw, Vector2(0.7, 0.6), 0.9, _draw_saddle)      # theme-lint: ok (this place's own thing)


# ------------------------------------------------------------------ where things are

func guardian() -> Vector3:
	return hook_at("act:respects", _side * 1.3, 11.0) + _off(_side * 0.6, -1.5)


func _off(x: float, z: float) -> Vector3:           # so far in the body's own axes
	var v := PoiBody.turn(Vector2(x, z), yaw)
	return Vector3(v.x, 0.0, v.y)


func by_guardian() -> Vector3:
	return hook_at("act:respects", _side * 1.3, 11.0)


func mound() -> Vector3:
	return hook_at("view", 0.0, -2.0)


func goal() -> Vector3:
	return at(GOAL.x, GOAL.y)


func lord_stands() -> Vector3:
	return at(-_side * 2.6, 14.6)


func lent_stands() -> Vector3:
	return at(-_side * 0.4, 16.4)


func _bearing(i: int) -> float:                          # of the nth stone, in the body's own turn: from beside its front all the way round
	var way := 1.0 if draw01("way round", false) < 0.5 else -1.0
	return way * (0.62 + (TAU - 1.24) * float(i) / float(STONES - 1))


const ASIDE := [0, 1, -1, 2, -2]                          # so many eighths of the way to its neighbour it may stand aside


## The nth stone `r` metres out; `aside`: an eighth of the way to its neighbour, so many times.
func _stone_at(i: int, r: float, aside := 0) -> Vector3:
	var b := _bearing(i) + float(aside) * (TAU - 1.24) / float(STONES - 1) / 8.0
	var q := mid + PoiBody.turn(Vector2(sin(b), cos(b)) * r, yaw)
	return Vector3(q.x, PlaceMoments.ground(lv, Vector3(q.x, floor_y, q.y)), q.y)


## Can one ride from here to there: nothing steeper than a horse goes, no ledge, no rock, no water. Asked as she asks it herself
## (HorseBody's refusals), a stride at a time: by three metres and a rise of one and a half a ledge passed, and she stood before it.
func _rideable(a: Vector3, b: Vector3) -> bool:
	var t := _terrain()
	var n := maxi(int(flat(a, b) / 1.25), 1)
	var by := flat(a, b) / float(n)
	var was := PlaceMoments.ground(lv, a)
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / float(n))
		var g := PlaceMoments.ground(lv, p)
		if g - was > MountData.max_climb_tan * by * 0.9 or was - g > MountData.max_drop_m * 0.9:
			return false
		was = g
		if t != null:
			if not t.inside(p.x, p.z) or t.rock(p.x, p.z):
				return false
			var w := t.water_y(Vector3(p.x, g, p.z))
			if is_finite(w) and w > g + 0.3:
				return false
	return _nothing_between(a, b)


## Does nothing solid stand in the straight way, as high as a horse's chest: a wall, a crag's foot, a house.
func _nothing_between(a: Vector3, b: Vector3) -> bool:
	var body := lv.get(&"player_actor") as Node3D
	if body == null or not body.is_inside_tree():
		return true
	var up := Vector3(0.0, 1.3, 0.0)
	var from := Vector3(a.x, PlaceMoments.ground(lv, a), a.z)
	var n := maxi(int(flat(a, b) / 8.0), 1)
	for i in range(1, n + 1):
		var to := a.lerp(b, float(i) / float(n))
		to.y = PlaceMoments.ground(lv, to)
		var q := PhysicsRayQueryParameters3D.create(from + up, to + up, 1)
		if body is CollisionObject3D:
			q.exclude = [(body as CollisionObject3D).get_rid()]
		var hit := body.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and (hit["normal"] as Vector3).y < 0.7:      # (a swell of the land is no wall)
			return false
		from = to
	return true


func _terrain() -> HorseTerrain:
	var vm := ValleyMounts.of(lv) if lv is LivingValley else null
	return vm.terrain if vm != null else null


## The nine lie where one can ride from each to the next, as far out as the land lets them. Chosen once, and kept.
func _set_stones() -> void:
	var was := goal()
	_pts = PackedVector3Array()
	for i in STONES:
		if num("s%d" % i) == 0:
			var best := float(OUTS[-1])
			var side := 0
			for k: int in ASIDE:
				var found := false
				for r: float in OUTS:
					if _rideable(was, _stone_at(i, r, k)) and (i < STONES - 1 or _rideable(_stone_at(i, r, k), goal())):      # (and home from the last)
						best = r
						side = k
						found = true
						break
				if found:
					break
				if k == int(ASIDE[-1]):                   # nowhere on that side of the hill: then a few steps on from the last one
					best = 0.0
					var near_by := _beside(was)
					put("x%d" % i, roundi((near_by.x - mid.x) * 4.0))
					put("z%d" % i, roundi((near_by.z - mid.y) * 4.0))
			put("s%d" % i, int(best) if best > 0.0 else -1)
			if side != 0:
				put("a%d" % i, side)
		if num("s%d" % i) == -1:
			var q := Vector3(mid.x + 0.25 * float(num("x%d" % i)), floor_y, mid.y + 0.25 * float(num("z%d" % i)))
			_pts.append(Vector3(q.x, PlaceMoments.ground(lv, q), q.z))
		else:
			_pts.append(_stone_at(i, float(num("s%d" % i)), num("a%d" % i)))
		was = _pts[i]
	_pts.append(goal())
	_legs = PackedFloat32Array()
	var m := 0.0
	var from := goal()
	for p in _pts:
		m += flat(from, p)
		_legs.append(m)
		from = p
	var xs: Array[Transform3D] = []
	for i in STONES:
		xs.append(Transform3D(Basis(Vector3.UP, _bearing(i) + yaw + 0.2 * float(i % 3)).scaled(Vector3(1.0, 0.85 + 0.12 * float(i % 4), 1.0)), _pts[i] + Vector3(0.0, -0.1, 0.0)))
	many("stones", xs, Vector2(0.5, 0.4), 1.7, func(c: PoiCanvas) -> void:
		lump(c, "stone", Vector3(0.0, 0.5, 0.0), Vector3(0.3, 0.95, 0.2), 0.15)
		box(c, "dark", Vector3(-0.12, 0.8, 0.14), Vector3(0.12, 0.86, 0.3))
		box(c, "dark", Vector3(-0.02, 0.55, 0.14), Vector3(0.04, 1.05, 0.3)))


## A place some strides from the last stone that one can ride to and from: rather towards home, and away from the stones that stand.
func _beside(was: Vector3) -> Vector3:
	var home := goal()
	var best := was.lerp(home, 0.35)
	var most := -INF
	for m: float in [22.0, 15.0, 10.0]:
		for q in 16:
			var a := TAU * float(q) / 16.0
			var p := was + Vector3(sin(a), 0.0, cos(a)) * m
			p.y = PlaceMoments.ground(lv, p)
			var clear := INF
			for o in _pts:
				clear = minf(clear, flat(o, p))
			var worth := minf(clear, 14.0) - 0.05 * flat(p, home)
			if worth > most and clear > 8.0 and flat(p, home) > 10.0 and _rideable(was, p) and _rideable(p, was):
				most = worth
				best = p
		if most > -INF:
			break
	return best


# ------------------------------------------------------------------ what he does

func spots() -> Array:
	if ended() != 0:
		return []
	if num("wash") < 3:
		return [{"key": "wash", "at": by_guardian(), "text": word("wash%d" % num("wash"))}]
	if num("found") == 0:
		return [{"key": "stone", "at": _pts[0] if not _pts.is_empty() else goal(), "text": word("stone"), "reach": 2.2}]
	match mode:
		MEET:
			return [{"key": "speak", "at": lord_stands() + _off(0.0, 1.0), "text": word("speak"), "reach": 2.6}]
		RACE:
			if _halt >= 0:
				var h := lord_at(lord_s)
				if flat(me(), h) < 9.0:
					return [{"key": "hand", "at": me(), "text": word("hand")}]
			return [{"key": "down", "at": me(), "text": word("down")}]
	return []


func use(key: String) -> void:
	match key:
		"wash":
			var n := num("wash") + 1
			put("wash", n)
			sound("hand_water", by_guardian())
			pass_minutes(5)
			say("washed%d" % n)
			if n == 3:
				put("seen", 1)
				_set_stones()
				sound("pl_stone_settle_1", guardian(), -4.0)
				say("looks", {"dir": pm.pl._dir_word(guardian(), _pts[0]), "dist": str(roundi(flat(guardian(), _pts[0]) / 10.0) * 10)})
		"stone":
			put("found", 1)
			sound("hand_wood_1", _pts[0], -6.0, 0.6)
			show(word("stone_title"), word("stone_text"))
		"speak":
			ask(word("meet_title"), word("meet_text"), [{"id": "ride", "text": word("ride")}, {"id": "stirrup", "text": word("stirrup")}, {"id": "leave", "text": word("not_yet")}])      # theme-lint: ok (this place's own word)
		"down":
			_break_off("got_down")
		"hand":
			_halt = -1
			sound("horse_nicker_1", lord_at(lord_s))      # theme-lint: ok (a cue or a species)
			say("goes_on")


func chose(id_c: String) -> void:
	if id_c == "stirrup":      # theme-lint: ok (this place's own word)
		_away()
		end("stirrup")      # theme-lint: ok (this place's own word)
	elif id_c == "ride":
		_start()


# ------------------------------------------------------------------ the night

func _tint() -> Color:
	var t: Array = doc["tint"]
	return Color(float(t[0]), float(t[1]), float(t[2]))


func _come_out() -> void:
	mode = COMES
	began = time
	var from := at(0.0, 7.0)
	host_of("lord", "horse", [{"pos": from, "yaw": yaw, "clip": "stand", "coat": int(rule("coat")), "tint": _tint()}], 160.0)      # theme-lint: ok (a cue or a species)
	host_of("lent", "horse", [{"pos": from, "yaw": yaw, "clip": "stand", "coat": 3, "tint": _tint(), "shown": false}])      # theme-lint: ok (a cue or a species)
	thing("door", at(0.0, 5.0), yaw, Vector2(0.9, 0.5), 2.4, func(c: PoiCanvas) -> void:
		box(c, "dark", Vector3(-0.6, 0.0, -0.1), Vector3(0.6, 2.0, 0.1)))
	lamp("inside", at(0.0, 6.0) + Vector3(0.0, 1.2, 0.0), "ember", 1.6, 7.0)
	lamp("pale", lord_stands() + Vector3(0.0, 2.4, 0.0), "bone", 0.9, 9.0)
	sound("pl_door_deep_1", at(0.0, 5.0), 2.0, 0.8, 80.0)
	sound("hoofs_under", mound(), 2.0, 1.0, 80.0)
	say("comes")


func _away() -> void:
	mode = WAIT
	no_host("lord")
	no_host("lent")
	for k: String in ["door", "inside", "pale", "rider", "mark", "mark_glow"]:
		gone(k)


func near(dt: float, p: Vector3) -> void:
	if ended() != 0:
		_grey(dt, p)
		return
	if num("found") == 0:
		return
	match mode:
		WAIT:
			if in_hours() and flat(p, goal()) < rule("near_m"):
				_come_out()
		COMES:
			var out := _walk("lord", lord_stands(), dt, 2.0)
			if time - began > 2.5:
				(host_rows("lent")[0] as Dictionary)["shown"] = true
				out = _walk("lent", lent_stands(), dt, 2.0) and out
			else:
				out = false
			if out:
				mode = MEET
				sound("horse_snort_1", lord_stands())      # theme-lint: ok (a cue or a species)
				say("waits")
		MEET:
			if not in_hours():
				_away()
				say("dawn")
		RACE:
			_race(dt, p)
	if mode in [COMES, MEET, RACE]:
		_seat_rider()


## Row 0 of a host walks to a point; true when it is there.
func _walk(name: String, to: Vector3, dt: float, mps: float) -> bool:
	var r: Dictionary = host_rows(name)[0]
	var q: Vector3 = r["pos"]
	var d := flat(q, to)
	_hoofs(q, dt, mps)
	if d < 0.15:
		r["yaw"] = lerp_angle(float(r["yaw"]), yaw, minf(dt * 3.0, 1.0))
		return true
	var on := q.lerp(to, minf(mps * dt / d, 1.0))
	r["yaw"] = lerp_angle(float(r["yaw"]), StandIns.yaw_to(q, to), minf(dt * 4.0, 1.0))
	r["pos"] = Vector3(on.x, PlaceMoments.ground(lv, on), on.z)
	return false


func _hoofs(p: Vector3, dt: float, mps: float) -> void:
	_hoof -= dt * maxf(mps, 0.5)
	if _hoof <= 0.0 and mps > 0.3:
		_hoof = 2.6
		sound("hoof_turf_1", p, 0.0, 0.85, 60.0)


## Whoever sits on it: astride, a felt coat, a cap with a rolled brim, no face one could describe. In one tale nobody.
func _seat_rider() -> void:
	if int(rule("empty")) == 1 or host_rows("lord").is_empty():
		return
	var r: Dictionary = host_rows("lord")[0]
	thing("rider", (r["pos"] as Vector3) + Vector3(0.0, 0.75, 0.0), float(r["yaw"]), Vector2(0.7, 0.6), 2.0, func(c: PoiCanvas) -> void:
		for s: float in [-1.0, 1.0]:
			bar(c, "hide", Vector3(s * 0.12, 0.75, 0.0), Vector3(s * 0.36, 0.5, 0.2), 1)
			bar(c, "hide", Vector3(s * 0.36, 0.5, 0.2), Vector3(s * 0.36, 0.05, 0.05), 1)
			bar(c, "cloth", Vector3(s * 0.26, 1.2, 0.0), Vector3(s * 0.15, 0.95, 0.4), 1)
		box(c, "cloth", Vector3(-0.25, 0.62, -0.16), Vector3(0.24, 1.3, 0.14))
		box(c, "accent", Vector3(-0.25, 0.86, -0.17), Vector3(0.24, 0.94, 0.16))
		box(c, "bone", Vector3(-0.12, 1.34, -0.1), Vector3(0.12, 1.6, 0.14))
		box(c, "hide", Vector3(-0.2, 1.6, -0.2), Vector3(0.2, 1.7, 0.2))
		box(c, "accent", Vector3(-0.12, 1.7, -0.12), Vector3(0.12, 1.85, 0.12)))


# ------------------------------------------------------------------ the ride

func _start() -> void:
	mode = RACE
	began = time
	next = 0
	lord_s = 0.0
	lord_home = false
	_halt = -1
	_halted = {}
	_wrong = -1
	gone("door")
	gone("pale")
	_mark()
	_lend()
	sound("horn_steppe", lord_stands(), 7.0, 1.0, 90.0)
	say("off" if num("late") == 0 else "off_wide")


## Metres of the course behind him: those of the stones he has touched, and what he is nearer to the next.
func rides_to(p: Vector3) -> float:
	var done := _legs[next - 1] if next > 0 else 0.0
	return clampf(_legs[next] - flat(p, _pts[next]), done, _legs[next])


## Where the lord is after so many metres: a length outside the stones, so that there is room for two.
func lord_at(s: float) -> Vector3:
	var i := 0
	while i < STONES and _legs[i] < s:
		i += 1
	var from := _pts[i - 1] if i > 0 else lord_stands()
	var to := _pts[i]
	var before := _legs[i - 1] if i > 0 else 0.0
	var q := from.lerp(to, clampf((s - before) / maxf(_legs[i] - before, 0.1), 0.0, 1.0))
	var out := Vector2(q.x, q.z) - mid
	var o := out.normalized() * 2.6
	return Vector3(q.x + o.x, PlaceMoments.ground(lv, q), q.z + o.y)


## How fast the lord rides: he holds back for whoever falls behind and presses whoever is ahead of him, but never on the last stretch.
func lord_pace(his: float, mine: float) -> float:
	if int(rule("waits")) == 0 or next >= STONES or his > _legs[STONES - 1]:
		return rule("mps")
	var lead := his - mine
	return rule("slow_mps") if lead > 14.0 else (rule("fast_mps") if lead < -10.0 else rule("mps"))


func _race(dt: float, p: Vector3) -> void:
	if time - began < 1.5:
		return
	# He.
	if next < STONES and flat(p, _pts[next]) < touch_m():
		next += 1
		_wrong = -1
		sound("pe_bell_small_1", p, -2.0, 0.8 + 0.05 * float(next))
		_mark()
		if next == STONES:
			say("homeward")
		elif next == 4:
			say("half_way")
	elif next < STONES:
		for i in range(next + 1, STONES):
			if flat(p, _pts[i]) < touch_m() and _wrong != i:
				_wrong = i
				say("missed", {"dir": pm.pl._dir_word(p, _pts[next])})
	# The lord.
	if not lord_home and _halt < 0:
		var was := lord_at(lord_s)
		var v := lord_pace(lord_s, rides_to(p))
		lord_s = minf(lord_s + v * dt, _legs[STONES])
		var q := lord_at(lord_s)
		var r: Dictionary = host_rows("lord")[0]
		r["pos"] = q
		if flat(was, q) > 0.001:
			r["yaw"] = lerp_angle(float(r["yaw"]), StandIns.yaw_to(was, q), minf(dt * 5.0, 1.0))
		_hoofs(q, dt, v)
		for i_v: Variant in tale_row().get("stops", []):
			var i := int(i_v)
			if not _halted.has(i) and lord_s >= _legs[i]:
				_halted[i] = true
				_halt = i
				sound("horse_neigh_1", q, 0.0, 0.8, 90.0)      # theme-lint: ok (a cue or a species)
				say("stops")
		if lord_s >= _legs[STONES] - 0.1:
			lord_home = true
			sound("horse_snort_1", q, 0.0, 0.8, 60.0)      # theme-lint: ok (a cue or a species)
			say("lord_home")
	if next == STONES and flat(p, _pts[STONES]) < 5.0:
		var how := outcome()
		_let_him_down()
		_away()
		end(how)
	elif time - began > rule("late_s"):
		put("late", mini(num("late") + 1, 4))
		_break_off("late")


## He is home, all nine behind him.
func outcome() -> String:
	return "beaten" if lord_home else "won"


## A light on the stone that comes next: by night one sees no stone at a hundred metres.
func _mark() -> void:
	gone("mark")
	var p := _pts[next]
	thing("mark", p + Vector3(0.0, 1.5 if next < STONES else 2.6, 0.0), 0.0, Vector2(0.4, 0.4), 0.7, func(c: PoiCanvas) -> void:
		lump(c, "lamp", Vector3(0.0, 0.25, 0.0), Vector3(0.16, 0.2, 0.16), 0.1), false, next)
	lamp("mark_glow", p + Vector3(0.0, 2.2, 0.0), "lamp", 1.6, 12.0)


## So near a stone counts. After a ride that the night has ended he is not so strict: the land may be bad there, and nobody rides for ever.
func touch_m() -> float:
	return rule("touch_m") + rule("wider_m", 7.0) * float(num("late"))


func _break_off(why: String) -> void:
	_let_him_down()
	_away()
	_come_out()
	(host_rows("lent")[0] as Dictionary)["shown"] = true
	say(why)


# ------------------------------------------------------------------ the horse the hill lends

## A HorseBody of this moment's own, under him: no stable, book or save knows of it, and it goes with the moment.
func _lend() -> void:
	(host_rows("lent")[0] as Dictionary)["shown"] = false
	var a := lv.get(&"player_actor") as RigActor
	var t := _terrain()
	if a == null or t == null or a.carrier != null:
		return                                           # a stage: he goes on his own feet
	var hb := HorseBody.new()
	hb.name = "LentHorse"      # theme-lint: ok (a cue or a species)
	node.add_child(hb)
	hb.setup("hill_grey", t, pm.pl.bodies.visuals)
	if hb.rig.skin != null:
		hb.rig.skin.set_instance_shader_parameter(&"coat_layer", float(hb.rig.model.coat_index("grey")))
	hb.place(lent_stands(), StandIns.yaw_to(goal(), _pts[0]))
	_lent = hb
	var layers := [a.collision_layer, a.collision_mask]
	var hips := ValleyMounts._hips_world(a)
	var looked := a.rotation.y
	a.collision_layer = 0
	a.collision_mask = 0
	a.command(&"sit", {"pose": &""})
	a.carrier = hb
	hb.rider = a
	hb.exclude = [a.get_rid()]
	hb.mode = &"ridden"
	hb._place_rider()
	a.begin_mount_clip(&"mount", hips, looked)
	var stays := func(cmd: GameCommand) -> void:         # both hands are full up there: a blow asked for is none
		if cmd.op in [&"attack_press", &"shove", &"dodge", &"block"] and a.fsm.state != ActionFSM.State.IDLE and a.fsm.state != ActionFSM.State.DEAD:
			a.fsm.set_block(false)
			a.fsm.call(&"_enter", ActionFSM.State.IDLE)
	a.executed.connect(stays)
	var aid := a.get_instance_id()                       # (a load frees him before her)
	var hid := hb.get_instance_id()
	hb.tree_exiting.connect(func() -> void:              # however it ends (the goal, his wish, a load, the place let go): he has his feet again
		var he := instance_from_id(aid) as RigActor
		if he == null:
			return
		if he.executed.is_connected(stays):
			he.executed.disconnect(stays)
		he.collision_layer = int(layers[0])
		he.collision_mask = int(layers[1])
		if he.carrier != null and he.carrier.get_instance_id() == hid:
			he.carrier = null
			he.velocity = Vector3.ZERO
			he.command(&"sit", {"pose": &""}))
	var pc := lv.get(&"player_ctrl") as PlayerController
	if pc != null:
		pc.swing_view(hb.heading)


func _let_him_down() -> void:
	if not is_instance_valid(_lent):
		_lent = null
		return
	var a := _lent.rider
	var f := _lent.forward()
	var by := foot(_lent.global_position + Vector3(f.z, 0.0, -f.x) * 1.2) + Vector3(0.0, 0.05, 0.0)
	var hb := _lent
	_lent = null
	hb.get_parent().remove_child(hb)
	hb.queue_free()
	if a != null and is_instance_valid(a):
		var w: Variant = lv.get(&"world")
		if w is ValleyWorld:
			(w as ValleyWorld).teleport_player(a, by)
		else:
			a.global_position = by


# ------------------------------------------------------------------ what is different for good

## The grey stands on the mound by night, and comes down to him.
func _grey(dt: float, p: Vector3) -> void:
	var rows := host_rows("grey")
	if rows.is_empty():
		return
	var r: Dictionary = rows[0]
	var on := PoiBodyStand.hour_in(hour(), 21.0, 5.0)
	if on and not bool(r["shown"]):
		r["pos"] = mound()
		sound("horse_nicker_2", mound(), 0.0, 0.8)      # theme-lint: ok (a cue or a species)
	r["shown"] = on
	var d := flat(p, r["pos"])
	if on and d < 30.0 and d > 3.0:
		var q: Vector3 = (r["pos"] as Vector3).move_toward(Vector3(p.x, r["pos"].y, p.z), minf(1.5 * dt, d - 2.9))
		q.y = foot(Vector3(q.x, r["pos"].y, q.z)).y
		r["yaw"] = lerp_angle(float(r["yaw"]), StandIns.yaw_to(r["pos"], p), minf(dt * 3.0, 1.0))
		r["pos"] = q


func _draw_saddle(c: PoiCanvas) -> void:                 # over her folded arm: two bows of wood, felt with a border, a strap
	box(c, "cloth", Vector3(-0.42, -0.0, 0.2), Vector3(0.4, 0.12, 0.42))
	box(c, "cloth", Vector3(-0.42, 0.0, 0.42), Vector3(0.4, 0.4, 0.5))
	box(c, "accent", Vector3(-0.42, 0.0, 0.5), Vector3(0.4, 0.08, 0.56))
	for s: float in [-0.3, 0.3]:
		bar(c, "timber", Vector3(s, 0.1, 0.22), Vector3(s, 0.45, 0.36), 1)
