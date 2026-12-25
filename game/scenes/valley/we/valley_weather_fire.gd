class_name ValleyWeatherFire
extends Node
## Weather and fire in the walked valley (cloud WE, docs/cloud/we/fire.md): the part that has a place in the scene.
##   sparks     ValleySpellCaster's ValleyFireWind says which roof they land on; here they are drawn flying, told to the
##              player, and a building burnt by a deed (no matter in it) is handed to it as a source.
##   lightning  in a storm a tree or a thatch near the player is struck, rarely (WeatherActs.lightning_chance_h). Hour by
##              hour the strike is drawn from the world's seed, so a reload does not move it and nothing is saved. The
##              bolt is LightningFX's, the crack is heard, nobody is blamed. A tree burns briefly, in the rain; a thatch
##              burns from inside, where the rain does not come.
## The sky's own state is asked of WeatherActs only.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "ValleyWeatherFire"
const NEAR_M := Vector2(14.0, 55.0)      # a strike is this far from the player: never on him, never out of sight
const SAFE_M := 8.0                      # nor this near anybody else
const THATCH_SHARE := 0.35               # of the strikes with a thatch in reach, how many take it
const TREE_S := Vector2(14.0, 50.0)      # a struck tree burns this long: in the heaviest rain, in none
const LATE_MIN := 10                     # minutes the clock may have leapt and the strike still be seen (sleep skips it)

var host: Node = null
var fx: LightningFX = null
var strikes: Array[Dictionary] = []      # {hour, kind "tree"|"thatch", at, id} of this sitting (tests)
var struck_trees: Array[Dictionary] = [] # {node, left, whole}
var _waiting := {}                       # {id, at, left, st}: a struck thatch whose building is still waking
var _sparks: ValleySparks = null
var _spark_rows := {}                    # building id -> {from, to, left}
var _prev_tick := -1
var _acc := 0.0
var _burnt: Array[Dictionary] = []       # deeds' fires whose sparks have found no roof yet: {id, left}


static func of(p_host: Node) -> ValleyWeatherFire:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWeatherFire = of_q97(p_host)
	ValleyLife.QE("valley_weather_fire.of", _qt)
	return _qr


static func of_q97(p_host: Node) -> ValleyWeatherFire:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyWeatherFire:
		return n as ValleyWeatherFire
	var nb := ValleyWeatherFire.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q97()
	ValleyLife.QE("valley_weather_fire._session", _qt)
	return _qr


func _session_q97() -> ValleySession:
	return host.get(&"session") as ValleySession if host != null else null


func _player_at() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _player_at_q97()
	ValleyLife.QE("valley_weather_fire._player_at", _qt)
	return _qr


func _player_at_q97() -> Vector3:
	var pa: Variant = host.get(&"player_actor") if host != null else null
	return (pa as Node3D).global_position if pa is Node3D and is_instance_valid(pa) and (pa as Node3D).is_inside_tree() else Vector3.INF


func _say(text: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q97(text)
	ValleyLife.QE("valley_weather_fire._say", _qt)


func _say_q97(text: String) -> void:
	var h: Variant = host.get(&"hud") if host != null else null
	if h is Object and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


func _plan() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _plan_q97()
	ValleyLife.QE("valley_weather_fire._plan", _qt)
	return _qr


func _plan_q97() -> Array:
	var w: Variant = host.get(&"world") if host != null else null
	if w is Object and is_instance_valid(w):
		var ls: Variant = (w as Object).get(&"landscape")
		if ls is Object and is_instance_valid(ls) and (ls as Object).get(&"site_plan") is Object:
			return ((ls as Object).get(&"site_plan") as Object).get(&"sites") as Array
	return []


# ------------------------------------------------------------------ sparks on the wind

func bind_caster(c: ValleySpellCaster) -> void:
	var _qt := ValleyLife.QB()
	bind_caster_q97(c)
	ValleyLife.QE("valley_weather_fire.bind_caster", _qt)


func bind_caster_q97(c: ValleySpellCaster) -> void:
	c.fire_wind.warned.connect(_on_warned)
	c.fire_wind.caught.connect(_on_caught)


## How many roofs lie where the wind would carry sparks from building `id` now.
func lee_roofs(id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = lee_roofs_q97(id)
	ValleyLife.QE("valley_weather_fire.lee_roofs", _qt)
	return _qr


func lee_roofs_q97(id: String) -> int:
	if WeatherActs.thatch_refuses(_session()) != &"":
		return 0
	return ValleyFireWind.lee_of(_plan(), id, WeatherActs.ember_reach(_session())).size()


## The town's own deed burnt building `id` (the granary's card): there is no matter in that fire, but its sparks fly.
func building_burnt(id: String) -> void:
	var _qt := ValleyLife.QB()
	building_burnt_q97(id)
	ValleyLife.QE("valley_weather_fire.building_burnt", _qt)


func building_burnt_q97(id: String) -> void:
	_burnt.append({"id": id, "left": ValleyFireWind.BLAZE_S})


func _tick_burnt(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_burnt_q97(dt)
	ValleyLife.QE("valley_weather_fire._tick_burnt", _qt)


func _tick_burnt_q97(dt: float) -> void:
	for i in range(_burnt.size() - 1, -1, -1):
		var b: Dictionary = _burnt[i]
		b["left"] = float(b["left"]) - dt
		if float(b["left"]) <= 0.0:
			_burnt.remove_at(i)
		elif lee_roofs(String(b["id"])) > 0:          # only now is matter woken for it: on most days no roof is in reach
			var c: ValleySpellCaster = host.call(&"_valley_spells")
			for st: Dictionary in c.plan_sites:
				if String(st["id"]) == String(b["id"]):
					var p: Vector2 = st["pos"]
					var pa := host.get(&"player_actor") as Node
					c.fire_wind.note_blaze(String(st["id"]), Vector3(p.x, c.site_xf(st).origin.y + 4.0, p.y), int(pa.get(&"actor_id")))
			_burnt.remove_at(i)


func _on_warned(row: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_warned_q97(row)
	ValleyLife.QE("valley_weather_fire._on_warned", _qt)


func _on_warned_q97(row: Dictionary) -> void:
	_spark_rows[String(row["id"])] = {"from": row["source"], "to": row["at"], "left": 60.0}
	_say(ThemeData.word("fire.sparks", ScreenWords.w("valley.weather_fire.the_wind_is_carrying_sparks")))


func _on_caught(row: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_caught_q97(row)
	ValleyLife.QE("valley_weather_fire._on_caught", _qt)


func _on_caught_q97(row: Dictionary) -> void:
	_spark_rows.erase(String(row["id"]))
	_say(ThemeData.word("fire.spread", ScreenWords.w("valley.weather_fire.the_next_roof_has_caught")))
	_sound(&"spread", row["at"])


func _sound(kind: StringName, at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_sound_q97(kind, at)
	ValleyLife.QE("valley_weather_fire._sound", _qt)


func _sound_q97(kind: StringName, at: Vector3) -> void:
	var ab: Variant = host.get(&"audio_bridge")
	if ab is WorldAudioBridge and is_instance_valid(ab):
		(ab as WorldAudioBridge).on_fire_event(kind, at, int(host.get(&"local_slot")))


# ------------------------------------------------------------------ every frame

func tick(dt: float) -> void:
	var _qt := ValleyLife.QB()
	tick_q97(dt)
	ValleyLife.QE("valley_weather_fire.tick", _qt)


func tick_q97(dt: float) -> void:
	_tick_trees(dt)
	_tick_sparks(dt)
	_acc += dt
	if _acc < 0.5:
		return
	var s := _session()
	if s != null and s.chronicle != null:
		if not _burnt.is_empty():
			_tick_burnt(_acc)
		_tick_waiting(_acc)
		_tick_sky(s)
	_acc = 0.0


func _tick_sparks(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_sparks_q97(dt)
	ValleyLife.QE("valley_weather_fire._tick_sparks", _qt)


func _tick_sparks_q97(dt: float) -> void:
	if _spark_rows.is_empty():
		if _sparks != null:
			_sparks.visible = false
		return
	var c: Variant = host.get(&"_spells")
	for id: String in _spark_rows.keys():
		var r: Dictionary = _spark_rows[id]
		r["left"] = float(r["left"]) - dt
		if float(r["left"]) <= 0.0 or not is_instance_valid(c) or not (c as ValleySpellCaster).fire_wind.heat.has(id):
			_spark_rows.erase(id)
	if _spark_rows.is_empty():
		return
	if _sparks == null:
		_sparks = ValleySparks.new()
		_sparks.name = "Sparks"
		add_child(_sparks)
	_sparks.visible = true
	_sparks.fly(dt, _spark_rows.values())


# ------------------------------------------------------------------ lightning

## The minute (0..59) of hour `hour` at which something near is struck, or -1. `chance` in the hour.
static func strike_minute(world_seed: int, hour: int, chance: float) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = strike_minute_q97(world_seed, hour, chance)
	ValleyLife.QE("valley_weather_fire.strike_minute", _qt)
	return _qr


static func strike_minute_q97(world_seed: int, hour: int, chance: float) -> int:
	if chance <= 0.0:
		return -1
	var eid := RealmRng.hash_string("lightning")
	if RealmRng.draw_f01(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, hour, 0) >= chance:
		return -1
	return RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, hour, 1, 0, 59)


@warning_ignore("integer_division")
func _tick_sky(s: ValleySession) -> void:
	var _qt := ValleyLife.QB()
	_tick_sky_q97(s)
	ValleyLife.QE("valley_weather_fire._tick_sky", _qt)


func _tick_sky_q97(s: ValleySession) -> void:
	var now := int(s.chronicle.call(&"get_tick"))
	var prev := _prev_tick
	_prev_tick = now
	if prev < 0 or now <= prev or now - prev > 1440:
		return
	var chance := WeatherActs.lightning_chance_h(s)
	if chance <= 0.0:
		return
	_ready_bolt()
	for h in range(prev / 60, now / 60 + 1):
		var m := strike_minute(s.world_seed, h, chance)
		var at := h * 60 + m
		if m >= 0 and at > prev and at <= now and now - at <= LATE_MIN:
			strike(h)
			return


## A bolt comes down near the player, on a thatch or a tree. `hour` picks which. {} when nothing stands in reach.
func strike(hour: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = strike_q97(hour)
	ValleyLife.QE("valley_weather_fire.strike", _qt)
	return _qr


func strike_q97(hour: int) -> Dictionary:
	var s := _session()
	var me := _player_at()
	if s == null or me == Vector3.INF:
		return {}
	var hit := pick(s.world_seed, hour, thatches(me), trees(me))
	if hit.is_empty():
		return {}
	hit["hour"] = hour
	strikes.append(hit)
	var at: Vector3 = hit["at"]
	_bolt(at)
	if String(hit["kind"]) == "thatch":
		_waiting = {"id": hit["id"], "at": at, "left": 60.0, "st": hit["st"]}
		_tick_waiting(0.0)
		_say(ThemeData.word("fire.bolt_thatch", ScreenWords.w("valley.weather_fire.lightning_strikes_a_thatch")))
	else:
		_burn_tree(at, float(hit["tall"]))
		_say(ThemeData.word("fire.bolt_tree", ScreenWords.w("valley.weather_fire.lightning_strikes_a_tree")))
	return hit


static func pick(world_seed: int, hour: int, roofs: Array[Dictionary], woods: Array[Dictionary]) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pick_q97(world_seed, hour, roofs, woods)
	ValleyLife.QE("valley_weather_fire.pick", _qt)
	return _qr


static func pick_q97(world_seed: int, hour: int, roofs: Array[Dictionary], woods: Array[Dictionary]) -> Dictionary:
	var eid := RealmRng.hash_string("lightning")
	var from := woods
	if not roofs.is_empty() and (woods.is_empty() or RealmRng.draw_f01(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, hour, 2) < THATCH_SHARE):
		from = roofs
	if from.is_empty():
		return {}
	return from[RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, hour, 3, 0, from.size() - 1)].duplicate()


## Where the drawn residents out of doors stand (world x, z).
func _people() -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = _people_q97()
	ValleyLife.QE("valley_weather_fire._people", _qt)
	return _qr


func _people_q97() -> PackedVector2Array:
	var out := PackedVector2Array()
	var ai: Variant = host.get(&"ai_director")
	var res: Variant = (ai as Object).get(&"residents") if ai is Object and is_instance_valid(ai) else null
	if res is ValleyResidents and is_instance_valid(res):
		for a: ValleyResidents.Agent in (res as ValleyResidents).agents:
			if a.phase == ValleyResidents.PH_WALK or a.phase == ValleyResidents.PH_AT:
				out.append(Vector2(a.pos.x, a.pos.z))
	return out


static func _clear_of(people: PackedVector2Array, at: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _clear_of_q97(people, at)
	ValleyLife.QE("valley_weather_fire._clear_of", _qt)
	return _qr


static func _clear_of_q97(people: PackedVector2Array, at: Vector2) -> bool:
	for p in people:
		if p.distance_squared_to(at) < SAFE_M * SAFE_M:
			return false
	return true


## The thatched buildings a bolt could fire near `me`: those matter can wake for (ValleySpellCaster.SITE_TYPES), not
## burnt already, while the caster has room for one.
func thatches(me: Vector3) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = thatches_q97(me)
	ValleyLife.QE("valley_weather_fire.thatches", _qt)
	return _qr


func thatches_q97(me: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var s := _session()
	var c: Variant = host.get(&"_spells")
	if is_instance_valid(c) and (c as ValleySpellCaster).sites.size() >= ValleySpellCaster.MAX_SITES \
			and not (c as ValleySpellCaster).sites.any(func(x: ValleyMatterSite) -> bool: return x.watch.fires.is_empty()):
		return out
	var people := _people()
	for st: Dictionary in _plan():
		if String(st.get("kind", "")) != "structure" or not ValleySpellCaster.SITE_TYPES.has(String(st.get("type", ""))):
			continue
		var p: Vector2 = st["pos"]
		var d := p.distance_to(Vector2(me.x, me.z))
		if d < NEAR_M.x or d > NEAR_M.y or not _clear_of(people, p):
			continue
		if String(st["type"]) == "granary" and bool(s.get_structure_state(0).get("granary_burned", false)):
			continue
		var y := float((host.get(&"world") as Object).get(&"landscape").call(&"ground_y_at", p.x, p.y))
		out.append({"kind": "thatch", "id": String(st["id"]), "at": Vector3(p.x, y + 6.5, p.y), "st": st})
	return out


## The trees near `me`: {kind, id (species), at (the crown's top), tall}.
func trees(me: Vector3) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = trees_q97(me)
	ValleyLife.QE("valley_weather_fire.trees", _qt)
	return _qr


func trees_q97(me: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var w: Variant = host.get(&"world")
	var ow: Variant = (w as Object).get(&"overworld") if w is Object and is_instance_valid(w) else null
	if not is_instance_valid(ow) or not (ow is VoxelOverworld):
		return out
	var v := ow as VoxelOverworld
	var people := _people()
	var names: Array = v._tree_hash.keys()
	names.sort()
	var cell := VoxelOverworld.SHADOW_CELL_M
	for nm: String in names:
		var cells: Dictionary = v._tree_hash[nm]
		var tall := 0.0
		for cz in range(floori((me.z - NEAR_M.y) / cell), floori((me.z + NEAR_M.y) / cell) + 1):
			for cx in range(floori((me.x - NEAR_M.y) / cell), floori((me.x + NEAR_M.y) / cell) + 1):
				for tx: Transform3D in cells.get(Vector2i(cx, cz), []):
					var d := Vector2(tx.origin.x - me.x, tx.origin.z - me.z).length()
					if d < NEAR_M.x or d > NEAR_M.y or not _clear_of(people, Vector2(tx.origin.x, tx.origin.z)):
						continue
					if tall <= 0.0:
						var mesh := v.bank.mesh_of(nm) if v.bank != null else null
						tall = mesh.get_aabb().end.y if mesh != null else 5.0
					var top := tall * tx.basis.y.length()
					out.append({"kind": "tree", "id": nm, "at": tx.origin + Vector3(0.0, top, 0.0), "tall": top})
	return out


## The bolt's own nodes, made when a storm begins, so that the strike itself costs no frame.
func _ready_bolt() -> void:
	var _qt := ValleyLife.QB()
	_ready_bolt_q97()
	ValleyLife.QE("valley_weather_fire._ready_bolt", _qt)


func _ready_bolt_q97() -> void:
	if fx == null:
		fx = LightningFX.new()
		fx.name = "Lightning"
		add_child(fx)


func _bolt(at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_bolt_q97(at)
	ValleyLife.QE("valley_weather_fire._bolt", _qt)


func _bolt_q97(at: Vector3) -> void:
	_ready_bolt()
	fx.strike_at(at)
	var ab: Variant = host.get(&"audio_bridge")
	if ab is WorldAudioBridge and is_instance_valid(ab):
		var b := ab as WorldAudioBridge
		var sl := int(host.get(&"local_slot"))
		b.play_layer(&"matter_electric_arc", at, sl, 0.5, 8.0)      # the crack, over the storm's own rolling
		b.play_layer(&"matter_ignite", at, sl, 0.45, 6.0)


## The struck building wakes on a worker thread (some seconds); then its roof is afire under the thatch.
func _tick_waiting(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_waiting_q97(dt)
	ValleyLife.QE("valley_weather_fire._tick_waiting", _qt)


func _tick_waiting_q97(dt: float) -> void:
	if _waiting.is_empty():
		return
	_waiting["left"] = float(_waiting["left"]) - dt
	var c: ValleySpellCaster = host.call(&"_valley_spells")
	var site: ValleyMatterSite = null
	for x in c.sites:
		if x.site_id == String(_waiting["id"]):
			site = x
	if site == null:
		c.wake_plan_site(_waiting["st"])
	else:
		c.join_step()
		ValleyFireWind.light(site, _waiting["at"], 0, &"environment", 4)
	if site != null or float(_waiting["left"]) <= 0.0:
		_waiting = {}


func _burn_tree(top: Vector3, tall: float) -> void:
	var _qt := ValleyLife.QB()
	_burn_tree_q97(top, tall)
	ValleyLife.QE("valley_weather_fire._burn_tree", _qt)


func _burn_tree_q97(top: Vector3, tall: float) -> void:
	var n := Node3D.new()
	n.name = "StruckTree"
	add_child(n)
	n.global_position = top - Vector3(0.0, tall * 0.28, 0.0)
	for k in 3:
		var f := VoxelFlame.new()
		f.size = [2.6, 1.9, 1.6][k]
		f.cubes = [26, 18, 16][k]
		f.voxel = 1.0 / 8.0
		f.position = [Vector3.ZERO, Vector3(0.5, -0.7, 0.3), Vector3(-0.45, -1.1, -0.35)][k]
		n.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.3)
	l.light_energy = 3.0
	l.omni_range = 12.0
	n.add_child(l)
	var whole := lerpf(TREE_S.y, TREE_S.x, WeatherActs.damp01(_session()))
	struck_trees.append({"node": n, "light": l, "left": whole, "whole": whole})
	_sound(&"ignite", n.global_position)


## The rain beats a struck tree's fire down, and it goes out.
func _tick_trees(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_trees_q97(dt)
	ValleyLife.QE("valley_weather_fire._tick_trees", _qt)


func _tick_trees_q97(dt: float) -> void:
	for i in range(struck_trees.size() - 1, -1, -1):
		var t: Dictionary = struck_trees[i]
		t["left"] = float(t["left"]) - dt
		var n := t["node"] as Node3D
		var k := clampf(float(t["left"]) / float(t["whole"]), 0.0, 1.0)
		n.scale = Vector3.ONE * maxf(0.15, sqrt(k))
		(t["light"] as OmniLight3D).light_energy = 3.0 * k
		if float(t["left"]) <= 0.0:
			_sound(&"douse", n.global_position)
			n.queue_free()
			struck_trees.remove_at(i)
