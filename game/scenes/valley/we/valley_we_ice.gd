class_name ValleyWeIce
extends Node3D
## Ice on the still water (cloud WE; docs/cloud/we/roads.md): the millpond. The river above and below it runs and stays
## open. Nothing is kept here but how far the ice he stands on has cracked: whether there is ice, and how thick, is the
## weather's own saved ground (WeatherActs), so a save made standing on it opens standing on it.
##   thick enough for a man (ice_bears): a floor he walks on, pale, hard under foot, and it groans while it is young
##   thin (`ice.shows` up to that): it is there to be seen and heard; it cracks under him for `ice.warn_s` and says so,
##   and then goes: he is in cold water beside the hole and can swim and climb out as from any water
## A horse and a cart go by the ground's own water (HorseTerrain): the ice never carries them.

const NODE_NAME := "ValleyWeIce"
const RADIUS := 17.0
const CELL := 0.5
const THICK := 0.3
const COLD_BATH := 55.0
const PALETTE: Array[Color] = [Color("#9cc8da"), Color("#b8dcea"), Color("#82b2c8")]

var host: Node = null
var floor_body: StaticBody3D = null
var skin: MeshInstance3D = null
var broken_until := -1             # the valley's minute the hole freezes over again
var cracked := 0.0                 # seconds thin ice has been cracking under him
var creaks := 0
var breaks := 0
var last_word := ""
var _creak_in := 0.0
var _said := -1000000
var _white := -1
var _made_us := 0
var _open_s := 0.0


static func of(p_host: Node) -> ValleyWeIce:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWeIce = of_q79(p_host)
	ValleyLife.QE("valley_we_ice.of", _qt)
	return _qr


static func of_q79(p_host: Node) -> ValleyWeIce:
	var n := p_host.get_node_or_null(NODE_NAME) as ValleyWeIce if p_host != null else null
	if n != null:
		return n
	n = ValleyWeIce.new()
	n.name = NODE_NAME
	n.host = p_host
	p_host.add_child(n)
	n.settle(true)
	return n


static func centre() -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = centre_q79()
	ValleyLife.QE("valley_we_ice.centre", _qt)
	return _qr


static func centre_q79() -> Vector2:
	return ValleyLandscapeBuilder.MILLPOND_CENTER


static func over_pond(p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = over_pond_q79(p)
	ValleyLife.QE("valley_we_ice.over_pond", _qt)
	return _qr


static func over_pond_q79(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(centre()) <= RADIUS


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q79()
	ValleyLife.QE("valley_we_ice._session", _qt)
	return _qr


func _session_q79() -> ValleySession:
	return host.get(&"session") as ValleySession if host != null and is_instance_valid(host) else null


func _world() -> ValleyWorld:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWorld = _world_q79()
	ValleyLife.QE("valley_we_ice._world", _qt)
	return _qr


func _world_q79() -> ValleyWorld:
	return host.get(&"world") as ValleyWorld if host != null and is_instance_valid(host) else null


static func _num(key: String, d: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _num_q79(key, d)
	ValleyLife.QE("valley_we_ice._num", _qt)
	return _qr


static func _num_q79(key: String, d: float) -> float:
	return float((WeatherActs.rules().get("ice", {}) as Dictionary).get(key, d))


## "" no ice, "thin", or "sound" (it bears a man).
static func state(from: Variant) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = state_q79(from)
	ValleyLife.QE("valley_we_ice.state", _qt)
	return _qr


static func state_q79(from: Variant) -> String:
	if WeatherActs.ice_bears(from, &"man"):
		return "sound"
	var ws := WeatherActs.sim_of(from)
	if ws == null or WeatherActs.strength(ws) <= 0.0 or float(ws.ground_ice_bps) / 10000.0 < _num("shows", 0.12):
		return ""
	return "thin"


## Whether he stands on the ice at `p` (his feet at its top).
func carries(p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = carries_q79(p)
	ValleyLife.QE("valley_we_ice.carries", _qt)
	return _qr


func carries_q79(p: Vector3) -> bool:
	return is_whole() and over_pond(p) and p.y > _top() - 0.12 and p.y < _top() + 0.5 and _world() != null \
		and is_finite(_world().query_water_y(Vector3(p.x, _top() - 0.3, p.z)))


func is_whole() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_whole_q79()
	ValleyLife.QE("valley_we_ice.is_whole", _qt)
	return _qr


func is_whole_q79() -> bool:
	return floor_body != null and floor_body.collision_layer != 0


func _top() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _top_q79()
	ValleyLife.QE("valley_we_ice._top", _qt)
	return _qr


func _top_q79() -> float:
	var w := _world()
	return (w.water_level if w != null else 0.0) + 0.03


func _physics_process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_physics_process_q79(dt)
	ValleyLife.QE("valley_we_ice._physics_process", _qt)


func _physics_process_q79(dt: float) -> void:
	if host == null or not bool(host.get(&"_ready_done")):
		return
	settle()
	var a := host.get(&"player_actor") as RigActor
	if a == null or not is_instance_valid(a) or not is_whole() or a.carrier != null or not over_pond(a.global_position) or not carries(a.global_position):
		cracked = 0.0
		return
	_under(a, dt)


## The ice as the weather has it now: there, gone, or the hole he made. `at_once`: a journey just opened.
func settle(at_once := false) -> void:
	var _qt := ValleyLife.QB()
	settle_q79(at_once)
	ValleyLife.QE("valley_we_ice.settle", _qt)


func settle_q79(at_once := false) -> void:
	var s := _session()
	var w := _world()
	if s == null or w == null or w.landscape == null:
		return
	var st := state(s)
	var hole := s.weather_sim != null and broken_until > s.weather_sim.current_tick
	if st == "" or hole:
		if floor_body != null:
			floor_body.collision_layer = 0
			skin.visible = hole and st != ""
		if st == "":
			broken_until = -1
		return
	var a := host.get(&"player_actor") as RigActor
	var boats := host.get_node_or_null(ValleyWater.NODE_NAME) as ValleyWater
	if boats != null and not boats.aboard.is_empty() and not is_whole():
		return                                   # nor under a boat that is being rowed
	if a != null and is_instance_valid(a) and over_pond(a.global_position) and a.global_position.y < _top() - 0.12 and not is_whole() \
			and is_finite(w.query_water_y(a.global_position)):
		if st != "sound" or not (at_once or _opened()):
			return                               # it does not close over a swimmer's head
		a.global_position.y = _top() + 0.05      # he had stood on it when the journey was saved; the ground's height is the pond's bed
		a.velocity = Vector3.ZERO
	if floor_body == null:
		_make()
	floor_body.collision_layer = 1
	skin.visible = true
	skin.scale = Vector3.ONE
	var white := int(WeatherActs.snow01(s) * 4.0)
	if white != _white:
		_white = white
		(skin.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.82 if st == "thin" else 0.95).lerp(Color(1.25, 1.22, 1.18, 1.0), white * 0.2)


## A journey was opened in the same valley: the hole he made in the one before is not in this one.
func on_loaded() -> void:
	var _qt := ValleyLife.QB()
	on_loaded_q79()
	ValleyLife.QE("valley_we_ice.on_loaded", _qt)


func on_loaded_q79() -> void:
	broken_until = -1
	cracked = 0.0
	_said = -1000000
	_open_s = 0.0
	settle(true)


## The first moments after the valley stands (a load puts him where he was).
func _opened() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _opened_q79()
	ValleyLife.QE("valley_we_ice._opened", _qt)
	return _qr


func _opened_q79() -> bool:
	return _open_s < 3.0


func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q79(dt)
	ValleyLife.QE("valley_we_ice._process", _qt)


func _process_q79(dt: float) -> void:
	if host != null and bool(host.get(&"_ready_done")):
		_open_s += dt


func _under(a: RigActor, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_under_q79(a, dt)
	ValleyLife.QE("valley_we_ice._under", _qt)


func _under_q79(a: RigActor, dt: float) -> void:
	var s := _session()
	var thick := float(s.weather_sim.ground_ice_bps) / 10000.0
	var bears := WeatherActs.ice_bears(s, &"man")
	_creak_in -= dt
	if bears:
		cracked = 0.0
		if thick < _num("groans", 0.45) and _creak_in <= 0.0:
			_creak(a, -8.0, 0.8)
			_creak_in = 3.5
		_say("ice_holds", s)
		return
	if cracked == 0.0:
		_say("ice_thin", s, true)
	cracked += dt
	if _creak_in <= 0.0:
		_creak(a, -2.0 + cracked * 2.0, 1.0 + cracked * 0.1)
		_creak_in = 0.55
	if cracked >= _num("warn_s", 2.5):
		_break(a, s)


## It goes under him: cold water, never a silent end. The hole stays open for some hours.
func _break(a: RigActor, s: ValleySession) -> void:
	var _qt := ValleyLife.QB()
	_break_q79(a, s)
	ValleyLife.QE("valley_we_ice._break", _qt)


func _break_q79(a: RigActor, s: ValleySession) -> void:
	breaks += 1
	cracked = 0.0
	broken_until = s.weather_sim.current_tick + int(_num("hole_min", 180.0))
	floor_body.collision_layer = 0
	_sound(&"splash", a.global_position, 0.0, 1.0)
	_sound(&"clink_glass", a.global_position, -2.0, 0.6)
	s.needs.chill(a.slot, COLD_BATH)
	_say("ice_breaks", s, true)


func _creak(a: RigActor, db: float, pitch: float) -> void:
	var _qt := ValleyLife.QB()
	_creak_q79(a, db, pitch)
	ValleyLife.QE("valley_we_ice._creak", _qt)


func _creak_q79(a: RigActor, db: float, pitch: float) -> void:
	creaks += 1
	_sound(&"clink_glass", a.global_position, db, 0.42 * pitch)
	_sound(&"impact_wood", a.global_position, db - 6.0, 0.55 * pitch)


func _sound(cue: StringName, p: Vector3, db: float, pitch: float) -> void:
	var _qt := ValleyLife.QB()
	_sound_q79(cue, p, db, pitch)
	ValleyLife.QE("valley_we_ice._sound", _qt)


func _sound_q79(cue: StringName, p: Vector3, db: float, pitch: float) -> void:
	var br: Variant = host.get(&"audio_bridge")
	if br is WorldAudioBridge and is_instance_valid(br):
		(br as WorldAudioBridge).on_mount_sound(cue, p, int(host.get(&"local_slot")), db, 30.0, pitch)


func _say(key: String, s: ValleySession, always := false) -> void:
	var _qt := ValleyLife.QB()
	_say_q79(key, s, always)
	ValleyLife.QE("valley_we_ice._say", _qt)


func _say_q79(key: String, s: ValleySession, always := false) -> void:
	if not always and s.weather_sim.current_tick - _said < 1440 and s.weather_sim.current_tick >= _said:
		return
	_said = s.weather_sim.current_tick
	last_word = ValleyRoadTravel.word(key)
	ValleyRoadTravel.of(host)._toast(last_word)


func _make() -> void:
	var _qt := ValleyLife.QB()
	_make_q79()
	ValleyLife.QE("valley_we_ice._make", _qt)


func _make_q79() -> void:
	var t0 := Time.get_ticks_usec()
	var w := _world()
	var c := centre()
	var top := _top()
	floor_body = StaticBody3D.new()
	floor_body.name = "IceFloor"
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS
	cyl.height = THICK
	cs.shape = cyl
	floor_body.add_child(cs)
	floor_body.position = Vector3(c.x, top - THICK * 0.5, c.y)
	add_child(floor_body)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := int(RADIUS / CELL)
	for i in range(-n, n):
		for j in range(-n, n):
			var x := (float(i) + 0.5) * CELL
			var z := (float(j) + 0.5) * CELL
			if x * x + z * z > RADIUS * RADIUS or w.landscape.sample_grid_height(c.x + x, c.y + z) >= w.water_level + 0.05:
				continue
			var h := absi((i * 73856093) ^ (j * 19349663))
			st.set_color(PALETTE[(h >> 3) % 3].lightened(float((h >> 7) % 5) * 0.03))
			var y := float((h >> 11) % 3) * 0.008
			var x0 := x - CELL * 0.5
			var z0 := z - CELL * 0.5
			for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.add_vertex(Vector3(x0 + v.x * CELL, y, z0 + v.y * CELL))
	skin = MeshInstance3D.new()
	skin.name = "IceSkin"
	skin.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.16
	m.metallic_specular = 0.7
	skin.material_override = m
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skin.position = Vector3(c.x, top, c.y)
	add_child(skin)
	_made_us = Time.get_ticks_usec() - t0
