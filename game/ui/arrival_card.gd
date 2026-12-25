extends Node
## B1 safety (docs/slice/b1/SAFETY.md): the loading card over a long arrival hold. ValleyWorld.arrive holds a body
## over country whose ground is not live yet (most holds last a few frames; one whose page's field must be built first
## lasts seconds). Once a local player's hold has lasted SHOW_AFTER_S the perf lane's loading card (LoadingVeil) says
## why; it goes when the world lets him down (`arrival_released`).
##
## Per local player: the clock runs per held body, and the card is up while ANY local player's hold is past the mark.
## The card is one full-screen layer, so in split screen it covers every view while one player waits (see SAFETY.md).
## Remote players' holds never raise it. No class_name (a new global class needs an editor import): preload it.
##
## Created once per host (`of`); it follows the host's `world`, so a rebuilt or reloaded world needs no new wiring.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const LoadingVeilT := preload("res://ui/loading_veil.gd")
const NODE_NAME := "ArrivalCard"
const SHOW_AFTER_S := 0.4
const TITLE := "arrival.the_way_ahead"
const LINE := "arrival.the_country_there_is_still"


## The timing, apart from any node: body id -> when its hold began (seconds). Pure, for headless tests.
class Clock extends RefCounted:
	var since: Dictionary = {}

	func held(id: int, t: float) -> void:
		if not since.has(id):            # a second arrival while held goes on with the same wait
			since[id] = t

	func released(id: int) -> void:
		since.erase(id)

	## The longest hold now running (0 with none).
	func longest(t: float) -> float:
		var m := 0.0
		for s: float in since.values():
			m = maxf(m, t - s)
		return m

	func showing(t: float) -> bool:
		return not since.is_empty() and longest(t) >= SHOW_AFTER_S


var host: Node = null
## Which bodies are local players (body -> bool). Default: the host's `player_actor`; a host with more
## players on one screen sets this.
var is_local := Callable()
var clock := Clock.new()
var veil: CanvasLayer = null
var _world: Node = null
var _bodies: Dictionary = {}             # id -> the held body (to drop holds the world ended without a signal)
var _place := ""


static func of(p_host: Node) -> Node:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n != null:
		return n
	var c: Node = (load("res://ui/arrival_card.gd") as GDScript).new()
	c.name = NODE_NAME
	c.set(&"host", p_host)
	p_host.add_child(c)
	return c


func _ready() -> void:
	veil = LoadingVeilT.new()
	veil.set(&"sweep_on_lower", false)   # no pipeline sweep: the world behind it is the same world
	add_child(veil)


## Listens to `world`'s arrivals (and lets go of the last world's).
func watch(world: Node) -> void:
	if world == _world:
		return
	if _world != null and is_instance_valid(_world):
		if _world.has_signal(&"arrival_moved") and _world.is_connected(&"arrival_moved", _on_moved):
			_world.disconnect(&"arrival_moved", _on_moved)
		if _world.is_connected(&"arrival_held", _on_held):
			_world.disconnect(&"arrival_held", _on_held)
		if _world.is_connected(&"arrival_released", _on_released):
			_world.disconnect(&"arrival_released", _on_released)
	_world = world
	clock.since.clear()
	_bodies.clear()
	if world != null and world.has_signal(&"arrival_moved"):
		world.connect(&"arrival_moved", _on_moved)
	if world != null and world.has_signal(&"arrival_held"):
		world.connect(&"arrival_held", _on_held)
		world.connect(&"arrival_released", _on_released)


func _local(body: Node) -> bool:
	if body == null or not is_instance_valid(body):
		return false
	if is_local.is_valid():
		return bool(is_local.call(body))
	if host == null:
		return false
	return host.get(&"player_actor") == body


func _on_held(body: Node3D, at: Vector3) -> void:
	if not _local(body):
		return
	clock.held(body.get_instance_id(), _now())
	_bodies[body.get_instance_id()] = body
	_place = _place_name(at)


func _on_released(body: Node3D, _at: Vector3, _corrected: bool) -> void:
	if body == null:
		return
	clock.released(body.get_instance_id())
	_bodies.erase(body.get_instance_id())
	update(_now())


const TOLD_S := 9.0
var last_told := ""                      # what the last one who was moved was told ...
var _to_tell := ""                       # ... once the card is down


## He was set down elsewhere: he is told where he stands and why.
func _on_moved(body: Node3D, wanted: Vector3, to: Vector3, _why: StringName) -> void:
	if not _local(body):
		return
	last_told = moved_words(_place_name(wanted), wanted, to)
	_to_tell = last_told


## "The ground near Belabrook would not hold. You were set down on firm land, some 40 paces north-east of it."
static func moved_words(place: String, wanted: Vector3, to: Vector3) -> String:
	var by := Vector2(to.x - wanted.x, to.z - wanted.z)
	var ways := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	var way: String = ways[posmod(roundi(by.angle() / (PI / 4.0)), 8)]
	var paces := maxi(10, roundi(by.length() / 10.0) * 10)
	return ScreenWords.w("arrival.the_ground_near_would_not_hold" if place != "" else "arrival.the_ground_would_not_hold",
		{"place": place.trim_prefix("Near "), "paces": paces, "way": ScreenWords.w("arrival.way." + way.replace("-", "_"))})


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _process(_dt: float) -> void:
	if host != null:
		var w: Variant = host.get(&"world")
		if w is Node and w != _world:
			watch(w as Node)
	update(_now())


## Raises or lowers the card for time `t` (seconds). A hold the world ended without a release (another arrival set
## the body down at once, the world was rebuilt, the body is gone) stops counting here.
func update(t: float) -> void:
	for id: int in _bodies.keys():
		var b: Variant = _bodies[id]
		if not is_instance_valid(b) or _world == null or not is_instance_valid(_world) or not bool(_world.call(&"is_held", b)):
			clock.released(id)
			_bodies.erase(id)
	if veil == null:
		return
	var up := bool(veil.call(&"is_up"))
	if not up and _to_tell != "" and not clock.showing(t):
		if host != null and host.has_method(&"say_over_page"):
			host.call(&"say_over_page", _to_tell, TOLD_S)
		_to_tell = ""
	if clock.showing(t) and not up:
		var orch: Variant = host.get(&"hud_orchestrator") if host != null else null
		if orch is Object and is_instance_valid(orch) and (orch as Object).get(&"text_scale") is float:
			veil.call(&"set_text_scale", (orch as Object).get(&"text_scale"))
		veil.call(&"raise", ScreenWords.w(TITLE), ScreenWords.w(LINE), _place)
	elif not clock.showing(t) and up:
		veil.call(&"lower", 0)
	elif up and _world.has_method(&"arrival_words"):
		for b2: Variant in _bodies.values():
			veil.call(&"tell", String(_world.call(&"arrival_words", b2)))
			break


func is_showing() -> bool:
	return veil != null and bool(veil.call(&"is_up"))


## The hamlet the wait is at (its name from the session's roster), or "" when the world cannot say.
func _place_name(at: Vector3) -> String:
	if _world == null or not _world.has_method(&"hamlet_index_at") or host == null:
		return ""
	var s: Variant = host.get(&"session")
	if not (s is Object) or (s as Object).get(&"valley_map") == null:
		return ""
	var hs: Array = ((s as Object).get(&"valley_map") as Object).get(&"hamlets")
	var i := int(_world.call(&"hamlet_index_at", at))
	return ScreenWords.w("arrival.near", {"name": String((hs[i] as Dictionary).get("name", ""))}) if i >= 0 and i < hs.size() else ""
