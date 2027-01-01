class_name SpellTraces
extends RefCounted
## Cloud SK magic (docs/cloud/sk/reach/magic_traces.md): what a spell leaves in the country, and what people say of it.
##   scorch   Flame on dry growing ground burns the grass off (GroundCarpet.burn_ground) and leaves it black; it greens
##            again from the edge inward over some days. Not in rain or frost, not on a road, a yard or bare rock.
##   ford     Frost that laid a floe on open water (RiverIce). The ice goes by itself; who came by speaks of it for days.
##   beacon   Flame that comes down on the top of a high place (data `beacon.kinds`) lights a watch-fire: seen from far, warm, until morning.
## People speak of them as of any other place: `subjects` is asked by ValleyRumours, so what is told is true when he goes and
## looks, and no longer true once it is over.
##
## World state, for every player: rows of whole numbers in ValleyM9SpellBridge.world_traces, saved with the runes, wards
## and ice. Numbers: data/magic/walked.json "traces"; words: the theme's magic/walked.json "traces". Nothing is drawn at
## random; with no row a tick costs one test.

const META := &"spell_traces"
const LOOK_S := 0.5
const COL_M := 0.25                      # a column of the ground's plants (GroundCarpet)
const GROWS := ["open", "lush", "dry", "verge", "forest", "wheat"]     # GroundCarpet.habitat: what can burn
const MINUTES_PER_DAY := 1440
const GREEN_STEP_MIN := 360              # a patch greens four times a day
const OUT_M := 90.0                      # a burnt patch is drawn this near the player

var last: Dictionary = {}                # tests: the last trace laid, or why there was none {ok, kind, why, row}
var burnt: Dictionary = {}               # Vector2i column -> true, as the carpet was last told
var _lv: WeakRef = null
var _t := 0.0
var _patch: Dictionary = {}              # a burnt row's key -> {cols, black, step, view}: worked out one a step, never all at once
var _views: Dictionary = {}              # the fires that burn: key -> Node3D
var step_us := 0                         # tests: the dearest step so far
var _carpet := 0


static func of(lv: Node) -> SpellTraces:
	if lv == null:
		return null
	if not lv.has_meta(META):
		var t := SpellTraces.new()
		t._lv = weakref(lv)
		lv.set_meta(META, t)
	return lv.get_meta(META) as SpellTraces


static func rules(kind: String) -> Dictionary:
	return (SpellCraft.rules().get("traces", {}) as Dictionary).get(kind, {})


static func num(kind: String, k: String, d: float) -> float:
	return float(rules(kind).get(k, d))


func lv() -> Node:
	return _lv.get_ref() as Node if _lv != null else null


func _craft() -> SpellCraft:
	return ValleyMagicLife.craft(lv())


func _world() -> ValleyWorld:
	var w: Variant = lv().get(&"world") if lv() != null else null
	return w as ValleyWorld if is_instance_valid(w) and w is ValleyWorld else null


func _bridge() -> ValleyM9SpellBridge:
	return SpellField.of(lv()).bridge()


## The rows as they stand: [{kind, slot, tick, x_cm, z_cm, ..}], the oldest first.
func rows() -> Array:
	var br := _bridge()
	return br.world_traces if br != null else []


func now() -> int:
	var c := _craft()
	return c.now_tick() if c != null else 0


static func at(r: Dictionary) -> Vector2:
	return Vector2(float(r["x_cm"]), float(r["z_cm"])) * 0.01


static func days_old(r: Dictionary, tick: int) -> float:
	return maxf(0.0, float(tick - int(r["tick"])) / MINUTES_PER_DAY)


func _add(kind: String, slot: int, p: Vector3, more: Dictionary) -> Dictionary:
	var all := rows()
	var mine := all.filter(func(r: Dictionary) -> bool: return String(r["kind"]) == kind)
	while mine.size() >= maxi(1, int(num(kind, "keep", 8.0))):
		all.erase(mine.pop_front())
	var r := {"kind": kind, "slot": slot, "tick": now(), "since": now(), "x_cm": roundi(p.x * 100.0), "z_cm": roundi(p.z * 100.0)}
	r.merge(more)
	all.append(r)
	_t = LOOK_S
	last = {"ok": true, "kind": kind, "why": "", "row": r}
	return r


# ------------------------------------------------------------------ burnt grass

## A fire came down here. `form`: the spell's shape; `dir`: its way (a fan and a line lie along it).
func burn(slot: int, form: String, p: Vector3, dir: Vector3) -> bool:
	var w := _world()
	last = {"ok": false, "kind": "scorch", "why": "", "row": {}}
	var s: Dictionary = (rules("scorch").get("shapes", {}) as Dictionary).get(form, {})
	if w == null or s.is_empty() or not p.is_finite() or ValleyWorld.in_dungeon(p):
		last["why"] = "nowhere"
		return false
	if p.y > w.ground_y_at(p.x, p.z) + num("scorch", "low_m", 1.2):
		last["why"] = "air"
		return false
	last["why"] = _damp(p)
	if String(last["why"]) != "":
		return false
	var row := {"form": form, "yaw_mrad": roundi(atan2(dir.x, dir.z) * 1000.0)}
	var cols := columns({"x_cm": roundi(p.x * 100.0), "z_cm": roundi(p.z * 100.0)}.merged(row), s)
	var n := 0
	for c: Vector2i in cols:
		n += 1 if _grows(w, c) else 0
	if n * 4 < cols.size():
		last["why"] = "bare"
		return false
	for r: Dictionary in rows():                    # the same spot again: it is black already
		if String(r["kind"]) == "scorch" and String(r["form"]) == form and at(r).distance_to(Vector2(p.x, p.z)) < num("scorch", "same_m", 0.7):
			r["tick"] = now()
			_t = LOOK_S
			last = {"ok": true, "kind": "scorch", "why": "again", "row": r}
			return true
	_add("scorch", slot, p, row)
	return true


## Why fire does not take here now: "wet", "frost" or "".
func _damp(p: Vector3) -> String:
	if SpellField.of(lv()).rained_on(p):
		return "wet"
	var s: Object = lv().get(&"session") as Object
	var sky: Variant = s.get(&"weather_sim") if s != null else null
	return "frost" if sky is WeatherClimateSim and float((sky as WeatherClimateSim).ambient_temp_dc) <= num("scorch", "frost_dc", 0.0) else ""


static func _grows(w: ValleyWorld, c: Vector2i) -> bool:
	var x := (float(c.x) + 0.5) * COL_M
	var z := (float(c.y) + 0.5) * COL_M
	return GroundCarpet.habitat(w.ground_mat_at(x, z), 9.0) in GROWS


## The columns a burnt patch takes, with how near its middle each lies (0 the middle, 1 the edge). Its edge is ragged, the
## same for the same row. s: {r} a disc, {long, wide} a strip ahead of it, {reach, half_deg} a fan before it.
static func columns(r: Dictionary, s: Dictionary) -> Dictionary:
	var out := {}
	var o := at(r)
	var yaw := float(r.get("yaw_mrad", 0)) * 0.001
	var ahead := Vector2(sin(yaw), cos(yaw))
	var far := maxf(float(s.get("r", 0.0)), maxf(float(s.get("long", 0.0)), float(s.get("reach", 0.0)))) + 0.5
	var n := ceili(far / COL_M)
	var mid := Vector2i(floori(o.x / COL_M), floori(o.y / COL_M))
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var c := mid + Vector2i(dx, dz)
			var q := (Vector2(c) + Vector2(0.5, 0.5)) * COL_M - o
			var d := 9.0
			if s.has("r"):
				d = q.length() / float(s["r"])
			elif s.has("long"):
				var along := q.dot(ahead) / float(s["long"])
				if along >= 0.0:
					d = maxf(absf(along * 2.0 - 1.0), absf(q.dot(ahead.orthogonal())) / (float(s["wide"]) * 0.5))
			elif s.has("reach") and q.length() > 0.8:
				d = maxf(q.length() / float(s["reach"]), absf(q.angle_to(ahead)) / deg_to_rad(float(s["half_deg"])))
			if d + VoxelVolume.hash3(c.x, 7, c.y) * 0.35 <= 1.1:
				out[c] = minf(d, 1.0)
	return out


## What of a patch is still black after `days`: all of it at first, then it greens from the edge inward.
static func still_black(d: float, days: float) -> bool:
	var from := num("scorch", "green_from_days", 1.0)
	return d <= 1.0 - clampf((days - from) / maxf(0.01, num("scorch", "days", 5.0) - from), 0.0, 1.0)


static func _key(r: Dictionary) -> String:
	return "%d:%d:%s:%d" % [r["x_cm"], r["z_cm"], r["form"], r["yaw_mrad"]]


# ------------------------------------------------------------------ the ford

## Frost has taken so many square metres of open water here (SpellField._take).
func froze(slot: int, cells: Dictionary) -> void:
	if cells.size() < int(num("ford", "from_cells", 8.0)):
		return
	var o := Vector2.ZERO
	for c: Vector2i in cells:
		o += RiverIce.mid(c)
	o /= float(cells.size())
	for r: Dictionary in rows():
		if String(r["kind"]) == "ford" and at(r).distance_to(o) < num("ford", "same_m", 40.0):
			if now() - int(r["tick"]) >= int(num("ford", "again_min", 30.0)):      # one crossing lays many floes, a mantle one a step
				r["tick"] = now()
				r["casts"] = int(r["casts"]) + 1
			return
	_add("ford", slot, Vector3(o.x, 0.0, o.y), {"casts": 1})


# ------------------------------------------------------------------ the watch-fire

## A Flame that left a player's hand: did it come down on the top of a high place? {id, at: where the fire will stand}, {} for none.
func _high_place(from: Vector3, to: Vector3) -> Dictionary:
	var pl := _places()
	if pl == null:
		return {}
	var kinds: Dictionary = rules("beacon").get("kinds", {})
	for p: Dictionary in pl.plan_list:
		var o: Vector3 = p["pos"]
		var poi := String(p["poi"])
		if not kinds.has(poi) or Vector2(o.x - from.x, o.z - from.z).length() > OldRites.NEAR_M + PoiBody.half_of(poi).length():
			continue
		var top := top_of(pl, p)
		if not top.is_finite():
			continue
		var fell := _comes_down(from, to)
		if fell.is_finite() and Vector2(fell.x - top.x, fell.z - top.z).length() <= num("beacon", "near_m", 6.0) and absf(fell.y - top.y) <= num("beacon", "level_m", 1.2):
			return {"id": String(p["id"]), "at": fell}
	return {}


## Where a spell from hand to aim meets something one can lay a fire on; INF for a wall's face or the air.
func _comes_down(from: Vector3, to: Vector3) -> Vector3:
	var f := SpellField.of(lv())
	var way := (to - from).normalized()
	var hit := f._wall(from, to + way * 1.5)
	if hit.is_empty():                                        # a hand held out over the ground
		hit = f._wall(to, to + Vector3.DOWN * 1.8)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		return Vector3.INF
	return hit["position"]


func _places() -> ValleyPlaces:
	var vl := ValleyLife.of(lv())
	return vl.provider(ValleyPlaces.PROVIDER) as ValleyPlaces if vl != null else null


## The top of a high place: the hook its body has for the outlook. INF while no body stands.
static func top_of(pl: ValleyPlaces, p: Dictionary) -> Vector3:
	var id := String(p["id"])
	var hook := String((rules("beacon").get("kinds", {}) as Dictionary).get(String(p["poi"]), ""))
	if hook == "" or not is_instance_valid(pl.bodies) or not pl.bodies.is_up(id):
		return Vector3.INF
	for h: Dictionary in pl.bodies.hooks_of(id, hook):
		return h["pos"]
	return Vector3.INF


func _light(slot: int, from: Vector3, to: Vector3) -> bool:
	var h := _high_place(from, to)
	if h.is_empty():
		return false
	var p: Vector3 = h["at"]
	if SpellField.of(lv()).rained_on(p):
		last = {"ok": false, "kind": "beacon", "why": "wet", "row": {}}
		_say("rained")
		return true
	var out_at := burns_until(now())
	for r: Dictionary in rows():
		if String(r["kind"]) == "beacon" and String(r["place"]) == String(h["id"]):
			var was := is_lit(r, now())
			r["until"] = out_at
			r["nights"] = int(r["nights"]) + (0 if was else 1)
			r["tick"] = now()
			last = {"ok": true, "kind": "beacon", "why": "again", "row": r}
			_t = LOOK_S
			return true
	_add("beacon", slot, p, {"place": h["id"], "y_cm": roundi(p.y * 100.0), "until": out_at, "nights": 1})
	_say("lit")
	return true


## A fire laid after dark burns till morning, one laid by day for some hours.
static func burns_until(tick: int) -> int:
	var dawn := int(DayLight.clock_hour(num("beacon", "dawn_h", 6.0)) * 60.0)
	var minute := posmod(tick, MINUTES_PER_DAY)
	if minute >= int(DayLight.clock_hour(num("beacon", "dusk_h", 18.0)) * 60.0):
		return tick - minute + MINUTES_PER_DAY + dawn
	if minute < dawn - 60:
		return tick - minute + dawn
	return tick + int(num("beacon", "day_h", 3.0) * 60.0)


static func is_lit(r: Dictionary, tick: int) -> bool:
	return String(r["kind"]) == "beacon" and tick < int(r["until"])


## Is he warm by a watch-fire here? (LivingValley's hearth question.)
func warms(p: Vector3) -> bool:
	for r: Dictionary in rows():
		if is_lit(r, now()) and Vector3(at(r).x, float(r["y_cm"]) * 0.01, at(r).y).distance_to(p) < num("beacon", "warm_m", 4.5):
			return true
	return false


## The card of a high place says what a fire up here is good for (ValleyPlaces.open_card).
static func on_card(host: Node, p: Dictionary, card: Dictionary) -> void:
	if not (rules("beacon").get("kinds", {}) as Dictionary).has(String(p.get("poi", ""))) or not ValleyMagicLife._magic_on(host):
		return
	var t := of(host)
	var lit := t.rows().any(func(r: Dictionary) -> bool: return is_lit(r, t.now()) and String(r["place"]) == String(p["id"]))
	(card["facts"] as Array).append({"k": t._word("fire"), "v": t._word("burning" if lit else "said")})


# ------------------------------------------------------------------ a spell leaves a hand

## Told of every spell of a player (ValleyMagicLife.left_hand). What a bolt burns is told when it lands (`burn`).
func on_cast(slot: int, recipe: Dictionary, from: Vector3, to: Vector3) -> void:
	if String(recipe.get("substance", "")) != "heat" or not from.is_finite() or not to.is_finite() or ValleyWorld.in_dungeon(from):
		return
	var form := String(recipe.get("form", ""))
	if form in ["touch", "bolt", "cone"] and _light(slot, from, to):
		return
	if form in ["cone", "wave", "touch"]:
		var a := SpellField.of(lv())._actor(slot)
		var w := _world()
		var feet := a.global_position if a != null else from
		var dir := Vector3(to.x - from.x, 0.0, to.z - from.z)
		if form == "touch":
			feet = to
		if w != null:
			burn(slot, form, feet, dir)


# ------------------------------------------------------------------ what people say

## The traces somebody has come upon by now, as ValleyRumours' subjects are.
func subjects() -> Array:
	var out: Array = []
	var tick := now()
	var groups: Array[Dictionary] = []                 # burnt patches that lie together are one thing to talk about
	for r: Dictionary in rows():
		var kind := String(r["kind"])
		var age := tick - int(r["since"])            # renewed or not, it was found once
		var first := int(num(kind, "found_min", 120.0))
		if kind == "scorch":
			var mine := {}
			for g: Dictionary in groups:
				if (g["at"] as Vector2).distance_to(at(r)) < num("scorch", "together_m", 25.0):
					mine = g
			if mine.is_empty():
				mine = {"at": at(r), "n": 0, "old": 0}
				groups.append(mine)
			mine["n"] = int(mine["n"]) + 1
			mine["old"] = maxi(int(mine["old"]), age)
		elif age >= first:
			out.append(_subject(kind, at(r), clampi(int(r.get("casts", r.get("nights", 1))), 1, 3)))
	for g: Dictionary in groups:
		if int(g["old"]) >= int(num("scorch", "found_min", 120.0)):
			var steps: Array = rules("scorch").get("levels", [1, 3, 6])
			out.append(_subject("scorch", g["at"], steps.filter(func(s: Variant) -> bool: return int(g["n"]) >= int(s)).size()))
	return out


func _subject(kind: String, p: Vector2, level: int) -> Dictionary:
	return {"id": "trace:%s:%d:%d" % [kind, roundi(p.x), roundi(p.y)], "topic": "spell_" + kind, "level": level, "name": _word("name_" + kind),
		"pos": Vector3(p.x, 0.0, p.y), "source": "heard"}


func _word(id: String) -> String:
	var c := _craft()
	return c.word("traces", id) if c != null else ""


func _say(id: String) -> void:
	var hud: Variant = lv().get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast") and _word(id) != "":
		(hud as Object).call(&"show_toast", _word(id))


# ------------------------------------------------------------------ time, and the look

func tick(dt: float) -> void:
	_t += dt
	if _t < LOOK_S:
		return
	_t = 0.0
	var all := rows()
	if all.is_empty() and _patch.is_empty() and _views.is_empty():
		return
	var t := now()
	for i in range(all.size() - 1, -1, -1):
		var r: Dictionary = all[i]
		var ends := num(String(r["kind"]), "days", 3.0) * MINUTES_PER_DAY + float(r["until"] if String(r["kind"]) == "beacon" else r["tick"])
		if float(t) >= ends:
			all.remove_at(i)
	_dress_ground(all, t)
	_dress_fires(all, t)


## The burnt patches: at most one is worked out a step (new, or a quarter of a day greener), then the carpet hears of the
## columns that changed. Each is drawn by itself, while a player is near and the ground under it stands.
func _dress_ground(all: Array, t: int) -> void:
	var w := _world()
	if w == null:
		return
	var began := Time.get_ticks_usec()
	var want := {}
	for r: Dictionary in all:
		if String(r["kind"]) == "scorch":
			want[_key(r)] = r
	var changed := false
	for k: String in _patch.keys():
		if not want.has(k):
			_undraw(_patch[k])
			_patch.erase(k)
			changed = true
	for k: String in want:
		var r: Dictionary = want[k]
		var step := (t - int(r["tick"])) / GREEN_STEP_MIN
		var p: Dictionary = _patch.get(k, {})
		if not p.is_empty() and int(p["step"]) == step:
			continue
		if p.is_empty():
			p = {"cols": columns(r, (rules("scorch").get("shapes", {}) as Dictionary).get(String(r["form"]), {})), "at": at(r), "view": null}
			_patch[k] = p
		p["step"] = step
		p["days"] = float(step * GREEN_STEP_MIN) / MINUTES_PER_DAY
		var left := {}
		for c: Vector2i in p["cols"]:
			if still_black(float(p["cols"][c]), float(p["days"])):
				left[c] = true
		p["black"] = left
		_undraw(p)
		changed = true
		_t = LOOK_S                                  # the next one on the next frame
		break
	var carpet := int(w.ground_carpet.get_instance_id()) if is_instance_valid(w.ground_carpet) else 0
	if changed or carpet != _carpet:
		var is_now := {}
		for k: String in _patch:
			is_now.merge(_patch[k]["black"])
		var fresh := {}
		for c: Vector2i in is_now:
			if not burnt.has(c) or carpet != _carpet:
				fresh[c] = true
		var back := {}
		for c: Vector2i in burnt:
			if not is_now.has(c):
				back[c] = true
		_carpet = carpet
		burnt = is_now
		if carpet != 0:
			w.ground_carpet.burn_ground(burnt, fresh, back)
	else:
		_draw_one(w)
	step_us = maxi(step_us, Time.get_ticks_usec() - began)


func _undraw(p: Dictionary) -> void:
	if is_instance_valid(p["view"]):
		(p["view"] as Node).queue_free()
	p["view"] = null


## Draws one near patch that is not drawn yet, and lets go of those he has left behind.
func _draw_one(w: ValleyWorld) -> void:
	var a := SpellField.of(lv())._actor(int(lv().get(&"local_slot")))
	if a == null or DisplayServer.get_name() == "headless" or not lv().is_inside_tree():
		return
	for k: String in _patch:
		var p: Dictionary = _patch[k]
		var o: Vector2 = p["at"]
		var d := o.distance_to(Vector2(a.global_position.x, a.global_position.z))
		if is_instance_valid(p["view"]):
			if d > OUT_M * 1.25:
				_undraw(p)
		elif d < OUT_M and not (p["black"] as Dictionary).is_empty() and w.ground_live_at(o.x, o.y):
			var mi := MultiMeshInstance3D.new()
			mi.name = "SpellScorch"
			mi.multimesh = tiles(w, p["black"], float(p["days"]))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lv().add_child(mi)
			p["view"] = mi
			return


## The black on the ground: one flat square a column, a patch one MultiMesh. Dark at first, brown as it greens.
static func tiles(w: ValleyWorld, cols: Dictionary, days: float) -> MultiMesh:
	var tile := BoxMesh.new()
	tile.size = Vector3(COL_M, 0.03, COL_M)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	tile.material = mat
	var on: Array = cols.keys().filter(func(c: Vector2i) -> bool: return _grows(w, c))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tile
	mm.instance_count = on.size()
	var old := days / maxf(0.1, num("scorch", "days", 5.0))
	for i in on.size():
		var c: Vector2i = on[i]
		var p := Vector2(float(c.x) + 0.5, float(c.y) + 0.5) * COL_M
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, w.ground_y_at(p.x, p.y) + 0.004, p.y)))
		mm.set_instance_color(i, Color(0.035, 0.031, 0.028).lerp(Color(0.13, 0.095, 0.06), clampf(old + VoxelVolume.hash3(c.x, 3, c.y) * 0.25, 0.0, 1.0)))
	return mm


## The watch-fires that burn now: a pile of wood, the flame, its light and smoke. The node stands headless too (tests).
func _dress_fires(all: Array, t: int) -> void:
	var want := {}
	for r: Dictionary in all:
		if is_lit(r, t):
			want["fire:" + String(r["place"])] = r
	for k: String in _views.keys():
		if not want.has(k):
			if is_instance_valid(_views[k]):
				(_views[k] as Node).queue_free()
			_views.erase(k)
	for k: String in want:
		if is_instance_valid(_views.get(k)) or lv() == null or not lv().is_inside_tree():
			continue
		var r: Dictionary = want[k]
		var n := _fire()
		n.position = Vector3(at(r).x, float(r["y_cm"]) * 0.01, at(r).y)
		lv().add_child(n)
		_views[k] = n


static func _fire() -> Node3D:
	var n := Node3D.new()
	n.name = "WatchFire"
	var seen := num("beacon", "seen_m", 900.0)
	var o := OmniLight3D.new()
	o.position.y = 1.6
	o.light_color = Color(1.0, 0.58, 0.24)
	o.omni_range = num("beacon", "light_m", 26.0)
	o.light_energy = 3.0
	o.shadow_enabled = false
	n.add_child(o)
	if DisplayServer.get_name() == "headless":
		return n
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.09, 0.06, 0.04)
	for i in 6:
		var log_mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.125, 0.125, 1.25)
		b.material = wood
		log_mi.mesh = b
		log_mi.transform = Transform3D(Basis(Vector3.UP, TAU * float(i) / 6.0) * Basis(Vector3.RIGHT, 0.7), Vector3(0.0, 0.42, 0.0))
		log_mi.visibility_range_end = 160.0
		n.add_child(log_mi)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.62, 0.22)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.5, 0.15)
	glow.emission_energy_multiplier = 4.0
	for i in 9:                                       # tongues of flame, the tallest in the middle
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		var h := 1.5 - 0.35 * float(i % 3) - (0.5 if i > 2 else 0.0)
		b.size = Vector3(0.25, h, 0.25)
		b.material = glow
		mi.mesh = b
		var a := TAU * float(i) / 9.0
		mi.position = Vector3(cos(a), 0.0, sin(a)) * (0.12 + 0.12 * float(i % 3)) + Vector3.UP * (0.4 + h * 0.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_begin = PoiBodyStand.FLAME_M - 5.0       # from afar; near by the voxel flame burns
		mi.visibility_range_end = seen
		n.add_child(mi)
	for i in 3:
		var fl := VoxelFlame.new()
		fl.size = 3.2 - 0.6 * float(i)
		fl.cubes = 30
		fl.position = Vector3(0.28 * float(i - 1), 0.35, 0.16 * float(i % 2))
		fl.visibility_range_end = PoiBodyStand.FLAME_M
		n.add_child(fl)
	n.add_child(PoiBodyStand.air("smoke", PackedVector3Array([Vector3(0.0, 1.8, 0.0)]), seen))
	return n


# ------------------------------------------------------------------ the save

## Rows from a save, made whole again: whole numbers, known kinds only.
static func read(raw: Variant) -> Array:
	var out: Array = []
	for r: Variant in (raw as Array if raw is Array else []):
		if not (r is Dictionary) or not String((r as Dictionary).get("kind", "")) in ["scorch", "ford", "beacon"]:
			continue
		var d := (r as Dictionary).duplicate()
		if not ["slot", "tick", "x_cm", "z_cm"].all(func(k: String) -> bool: return d.get(k) is int or d.get(k) is float):
			continue
		d["since"] = d.get("since", d["tick"])
		for k: String in ["slot", "tick", "since", "x_cm", "z_cm", "y_cm", "yaw_mrad", "casts", "until", "nights"]:
			if d.has(k):
				d[k] = int(d[k])
		if String(d["kind"]) == "scorch" and not d.has("form") or String(d["kind"]) == "ford" and not d.has("casts") \
				or String(d["kind"]) == "beacon" and not (d.has("until") and d.has("place") and d.has("y_cm") and d.has("nights")):
			continue
		out.append(d)
	return out
