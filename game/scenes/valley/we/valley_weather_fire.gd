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
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd of:34")
	if n is ValleyWeatherFire:
		return n as ValleyWeatherFire
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd of:36")
	var nb := ValleyWeatherFire.new()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd of:37")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd of:38")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd of:39")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd of:40")
	return nb


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return host.get(&"session") as ValleySession if host != null else null


func _player_at() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var pa: Variant = host.get(&"player_actor") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _player_at:49")
	return (pa as Node3D).global_position if pa is Node3D and is_instance_valid(pa) and (pa as Node3D).is_inside_tree() else Vector3.INF


func _say(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var h: Variant = host.get(&"hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _say:54")
	if h is Object and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


func _plan() -> Array:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _plan:60")
	if w is Object and is_instance_valid(w):
		var ls: Variant = (w as Object).get(&"landscape")
		if ls is Object and is_instance_valid(ls) and (ls as Object).get(&"site_plan") is Object:
			return ((ls as Object).get(&"site_plan") as Object).get(&"sites") as Array
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _plan:64")
	return []


# ------------------------------------------------------------------ sparks on the wind

func bind_caster(c: ValleySpellCaster) -> void:
	var zzt := Time.get_ticks_usec()
	c.fire_wind.warned.connect(_on_warned)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd bind_caster:71")
	c.fire_wind.caught.connect(_on_caught)


## How many roofs lie where the wind would carry sparks from building `id` now.
func lee_roofs(id: String) -> int:
	var zzt := Time.get_ticks_usec()
	if WeatherActs.thatch_refuses(_session()) != &"":
		return 0
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd lee_roofs:78")
	return ValleyFireWind.lee_of(_plan(), id, WeatherActs.ember_reach(_session())).size()


## The town's own deed burnt building `id` (the granary's card): there is no matter in that fire, but its sparks fly.
func building_burnt(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	_burnt.append({"id": id, "left": ValleyFireWind.BLAZE_S})


func _tick_burnt(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	_spark_rows[String(row["id"])] = {"from": row["source"], "to": row["at"], "left": 60.0}
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _on_warned:104")
	_say(ThemeData.word("fire.sparks", ScreenWords.w("valley.weather_fire.the_wind_is_carrying_sparks")))


func _on_caught(row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_spark_rows.erase(String(row["id"]))
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _on_caught:109")
	_say(ThemeData.word("fire.spread", ScreenWords.w("valley.weather_fire.the_next_roof_has_caught")))
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _on_caught:110")
	_sound(&"spread", row["at"])


func _sound(kind: StringName, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var ab: Variant = host.get(&"audio_bridge")
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _sound:115")
	if ab is WorldAudioBridge and is_instance_valid(ab):
		(ab as WorldAudioBridge).on_fire_event(kind, at, int(host.get(&"local_slot")))


# ------------------------------------------------------------------ every frame

func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_tick_trees(dt)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd tick:123")
	_tick_sparks(dt)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd tick:124")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd tick:125")
	if _acc < 0.5:
		return
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd tick:127")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd tick:128")
	if s != null and s.chronicle != null:
		if not _burnt.is_empty():
			_tick_burnt(_acc)
		_tick_waiting(_acc)
		_tick_sky(s)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd tick:133")
	_acc = 0.0


func _tick_sparks(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _spark_rows.is_empty():
		if _sparks != null:
			_sparks.visible = false
		return
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sparks:141")
	var c: Variant = host.get(&"_spells")
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sparks:142")
	for id: String in _spark_rows.keys():
		var r: Dictionary = _spark_rows[id]
		r["left"] = float(r["left"]) - dt
		if float(r["left"]) <= 0.0 or not is_instance_valid(c) or not (c as ValleySpellCaster).fire_wind.heat.has(id):
			_spark_rows.erase(id)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sparks:147")
	if _spark_rows.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sparks:149")
	if _sparks == null:
		_sparks = ValleySparks.new()
		_sparks.name = "Sparks"
		add_child(_sparks)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sparks:153")
	_sparks.visible = true
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sparks:154")
	_sparks.fly(dt, _spark_rows.values())


# ------------------------------------------------------------------ lightning

## The minute (0..59) of hour `hour` at which something near is struck, or -1. `chance` in the hour.
static func strike_minute(world_seed: int, hour: int, chance: float) -> int:
	var zzt := Time.get_ticks_usec()
	if chance <= 0.0:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike_minute:163")
	var eid := RealmRng.hash_string("lightning")
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike_minute:164")
	if RealmRng.draw_f01(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, hour, 0) >= chance:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike_minute:166")
	return RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, hour, 1, 0, 59)


@warning_ignore("integer_division")
func _tick_sky(s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var now := int(s.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sky:172")
	var prev := _prev_tick
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sky:173")
	_prev_tick = now
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sky:174")
	if prev < 0 or now <= prev or now - prev > 1440:
		return
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sky:176")
	var chance := WeatherActs.lightning_chance_h(s)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sky:177")
	if chance <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sky:179")
	_ready_bolt()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_sky:180")
	for h in range(prev / 60, now / 60 + 1):
		var m := strike_minute(s.world_seed, h, chance)
		var at := h * 60 + m
		if m >= 0 and at > prev and at <= now and now - at <= LATE_MIN:
			strike(h)
			return


## A bolt comes down near the player, on a thatch or a tree. `hour` picks which. {} when nothing stands in reach.
func strike(hour: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:191")
	var me := _player_at()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:192")
	if s == null or me == Vector3.INF:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:194")
	var hit := pick(s.world_seed, hour, thatches(me), trees(me))
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:195")
	if hit.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:197")
	hit["hour"] = hour
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:198")
	strikes.append(hit)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:199")
	var at: Vector3 = hit["at"]
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:200")
	_bolt(at)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:201")
	if String(hit["kind"]) == "thatch":
		_waiting = {"id": hit["id"], "at": at, "left": 60.0, "st": hit["st"]}
		_tick_waiting(0.0)
		_say(ThemeData.word("fire.bolt_thatch", ScreenWords.w("valley.weather_fire.lightning_strikes_a_thatch")))
	else:
		_burn_tree(at, float(hit["tall"]))
		_say(ThemeData.word("fire.bolt_tree", ScreenWords.w("valley.weather_fire.lightning_strikes_a_tree")))
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd strike:208")
	return hit


static func pick(world_seed: int, hour: int, roofs: Array[Dictionary], woods: Array[Dictionary]) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var eid := RealmRng.hash_string("lightning")
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd pick:213")
	var from := woods
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd pick:214")
	if not roofs.is_empty() and (woods.is_empty() or RealmRng.draw_f01(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, hour, 2) < THATCH_SHARE):
		from = roofs
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd pick:216")
	if from.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd pick:218")
	return from[RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, hour, 3, 0, from.size() - 1)].duplicate()


## Where the drawn residents out of doors stand (world x, z).
func _people() -> PackedVector2Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _people:224")
	var ai: Variant = host.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _people:225")
	var res: Variant = (ai as Object).get(&"residents") if ai is Object and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _people:226")
	if res is ValleyResidents and is_instance_valid(res):
		for a: ValleyResidents.Agent in (res as ValleyResidents).agents:
			if a.phase == ValleyResidents.PH_WALK or a.phase == ValleyResidents.PH_AT:
				out.append(Vector2(a.pos.x, a.pos.z))
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _people:230")
	return out


static func _clear_of(people: PackedVector2Array, at: Vector2) -> bool:
	var zzt := Time.get_ticks_usec()
	for p in people:
		if p.distance_squared_to(at) < SAFE_M * SAFE_M:
			return false
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _clear_of:237")
	return true


## The thatched buildings a bolt could fire near `me`: those matter can wake for (ValleySpellCaster.SITE_TYPES), not
## burnt already, while the caster has room for one.
func thatches(me: Vector3) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd thatches:244")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd thatches:245")
	var c: Variant = host.get(&"_spells")
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd thatches:246")
	if is_instance_valid(c) and (c as ValleySpellCaster).sites.size() >= ValleySpellCaster.MAX_SITES \
			and not (c as ValleySpellCaster).sites.any(func(x: ValleyMatterSite) -> bool: return x.watch.fires.is_empty()):
		return out
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd thatches:249")
	var people := _people()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd thatches:250")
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
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd thatches:261")
	return out


## The trees near `me`: {kind, id (species), at (the crown's top), tall}.
func trees(me: Vector3) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:267")
	var w: Variant = host.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:268")
	var ow: Variant = (w as Object).get(&"overworld") if w is Object and is_instance_valid(w) else null
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:269")
	if not is_instance_valid(ow) or not (ow is VoxelOverworld):
		return out
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:271")
	var v := ow as VoxelOverworld
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:272")
	var people := _people()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:273")
	var names: Array = v._tree_hash.keys()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:274")
	names.sort()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:275")
	var cell := VoxelOverworld.SHADOW_CELL_M
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:276")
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
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd trees:290")
	return out


## The bolt's own nodes, made when a storm begins, so that the strike itself costs no frame.
func _ready_bolt() -> void:
	var zzt := Time.get_ticks_usec()
	if fx == null:
		fx = LightningFX.new()
		fx.name = "Lightning"
		add_child(fx)


func _bolt(at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	_ready_bolt()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _bolt:303")
	fx.strike_at(at)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _bolt:304")
	var ab: Variant = host.get(&"audio_bridge")
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _bolt:305")
	if ab is WorldAudioBridge and is_instance_valid(ab):
		var b := ab as WorldAudioBridge
		var sl := int(host.get(&"local_slot"))
		b.play_layer(&"matter_electric_arc", at, sl, 0.5, 8.0)      # the crack, over the storm's own rolling
		b.play_layer(&"matter_ignite", at, sl, 0.45, 6.0)


## The struck building wakes on a worker thread (some seconds); then its roof is afire under the thatch.
func _tick_waiting(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _waiting.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_waiting:316")
	_waiting["left"] = float(_waiting["left"]) - dt
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_waiting:317")
	var c: ValleySpellCaster = host.call(&"_valley_spells")
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_waiting:318")
	var site: ValleyMatterSite = null
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_waiting:319")
	for x in c.sites:
		if x.site_id == String(_waiting["id"]):
			site = x
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_waiting:322")
	if site == null:
		c.wake_plan_site(_waiting["st"])
	else:
		c.join_step()
		ValleyFireWind.light(site, _waiting["at"], 0, &"environment", 4)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _tick_waiting:327")
	if site != null or float(_waiting["left"]) <= 0.0:
		_waiting = {}


func _burn_tree(top: Vector3, tall: float) -> void:
	var zzt := Time.get_ticks_usec()
	var n := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:333")
	n.name = "StruckTree"
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:334")
	add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:335")
	n.global_position = top - Vector3(0.0, tall * 0.28, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:336")
	for k in 3:
		var f := VoxelFlame.new()
		f.size = [2.6, 1.9, 1.6][k]
		f.cubes = [26, 18, 16][k]
		f.voxel = 1.0 / 8.0
		f.position = [Vector3.ZERO, Vector3(0.5, -0.7, 0.3), Vector3(-0.45, -1.1, -0.35)][k]
		n.add_child(f)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:343")
	var l := OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:344")
	l.light_color = Color(1.0, 0.62, 0.3)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:345")
	l.light_energy = 3.0
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:346")
	l.omni_range = 12.0
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:347")
	n.add_child(l)
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:348")
	var whole := lerpf(TREE_S.y, TREE_S.x, WeatherActs.damp01(_session()))
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:349")
	struck_trees.append({"node": n, "light": l, "left": whole, "whole": whole})
	zzt = LoadTrace.zz(zzt, "valley_weather_fire.gd _burn_tree:350")
	_sound(&"ignite", n.global_position)


## The rain beats a struck tree's fire down, and it goes out.
func _tick_trees(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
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
